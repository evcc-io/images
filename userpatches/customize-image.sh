#!/usr/bin/env bash
set -euo pipefail

# This script runs inside the Armbian chroot during image creation.
# It installs and configures evcc, cockpit, and caddy in a single consolidated script.

echo "[customize-image] starting"

# Load environment variables
echo "[customize-image] loading environment variables"

# Load parameters injected by outer build script
ENV_FILE="/evcc-image.env"
if [[ -f /userpatches/evcc-image.env ]]; then
  cp /userpatches/evcc-image.env "$ENV_FILE"
elif [[ -f /etc/evcc-image.env ]]; then
  cp /etc/evcc-image.env "$ENV_FILE"
fi

if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

# Set defaults
export EVCC_HOSTNAME=${EVCC_HOSTNAME:-evcc}
export TIMEZONE=${TIMEZONE:-Europe/Berlin}
export DEBIAN_FRONTEND=noninteractive

echo "[customize-image] hostname=$EVCC_HOSTNAME tz=$TIMEZONE"

# ============================================================================
# SYSTEM SETUP
# ============================================================================
echo "[customize-image] setting up system"

# Update system packages
apt-get update
apt-get -y upgrade

# Install base utils and mdns (avahi)
apt-get install -y --no-install-recommends \
  curl ca-certificates gnupg apt-transport-https \
  avahi-daemon avahi-utils libnss-mdns \
  sudo python3-gi python3-dbus

# Set timezone
apt-get install -y --no-install-recommends tzdata
echo "$TIMEZONE" >/etc/timezone
ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
dpkg-reconfigure -f noninteractive tzdata >/dev/null 2>&1 || true

# Set hostname and mdns
echo "$EVCC_HOSTNAME" > /etc/hostname
sed -i "s/127.0.1.1\s\+.*/127.0.1.1\t$EVCC_HOSTNAME/" /etc/hosts || true

# SSH hardening (Armbian/Debian): use drop-in to override defaults
mkdir -p /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/99-evcc.conf <<'SSHD'
# Disable SSH login for root
PermitRootLogin no
SSHD

# Lock the root account to prevent any login
passwd -l root

# Disable Armbian interactive first login wizard
systemctl disable armbian-firstlogin.service || true
rm -f /root/.not_logged_in_yet || true

# Create admin user with initial password and require password change on first login
if ! id -u admin >/dev/null 2>&1; then
  useradd -M -s /bin/bash admin  # -M to skip home directory creation
fi
echo 'admin:admin' | chpasswd
chage -d 0 admin || true
usermod -aG sudo,netdev admin || true

# Create home directory on first boot (since it doesn't persist during build)
cat >/etc/systemd/system/admin-home-setup.service <<'EOF'
[Unit]
Description=Create admin home directory on first boot
ConditionPathExists=!/home/admin
Before=getty@tty1.service ssh.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c 'mkdir -p /home/admin && cp -r /etc/skel/. /home/admin/ 2>/dev/null || true && chown -R admin:admin /home/admin && chmod 755 /home/admin'

[Install]
WantedBy=multi-user.target
EOF

systemctl enable admin-home-setup.service

# Enable mDNS service
systemctl enable avahi-daemon || true

# Ensure root home exists for Cockpit terminal (normally present)
test -d /root || mkdir -p /root
chown -R root:root /root

# ============================================================================
# COMITUP WIFI SETUP
# ============================================================================
echo "[customize-image] setting up comitup for wifi configuration"

# Install comitup from Debian trixie main (1.43+ includes the device-type/primary_wifi_device fix)
apt-get install -y --no-install-recommends comitup
# Started on demand by evcc-wifi-setup; enabled by default it crash-loops on boards without WiFi
systemctl disable comitup.service || true

# Clean up any potential interface conflicts
rm -f /etc/network/interfaces || true

# Mask conflicting services per official comitup documentation
systemctl mask dhcpcd.service || true
systemctl mask wpa-supplicant.service || true

# Configure systemd-resolved to not conflict with dnsmasq (needed for DHCP)
mkdir -p /etc/systemd/resolved.conf.d
cat >/etc/systemd/resolved.conf.d/comitup.conf <<'RESOLVEDCONF'
[Resolve]
# Don't bind to port 53 - let dnsmasq use it for AP mode DHCP
DNSStubListener=no
RESOLVEDCONF

# Ensure dnsmasq is available for comitup DHCP functionality
apt-get install -y --no-install-recommends dnsmasq
# Keep dnsmasq disabled - comitup will manage it when needed  
systemctl stop dnsmasq.service || true
systemctl disable dnsmasq.service || true
systemctl mask dnsmasq.service || true

# Enable NetworkManager (comitup manages dnsmasq and hostapd automatically)
systemctl enable NetworkManager.service || true

# Configure comitup with minimal settings
cat >/etc/comitup.conf <<'COMITUPCONF'
ap_name: evcc-setup
enable_appliance_mode: false
COMITUPCONF

# One-time WiFi setup check: only start AP if no internet at boot
cat >/usr/local/bin/evcc-wifi-setup.sh <<'WIFISETUP'
#!/bin/bash
# Start WiFi setup AP only if no internet connection after boot

# Give ethernet/network 45 seconds to establish (increased for reliability)
sleep 45

# Multiple internet connectivity checks for reliability
INTERNET_AVAILABLE=false

# Check 1: NetworkManager connectivity (accept both 'full' and 'portal')
CONNECTIVITY=$(nmcli networking connectivity check 2>/dev/null)
if echo "$CONNECTIVITY" | grep -qE 'full|portal'; then
    INTERNET_AVAILABLE=true
    echo "NetworkManager reports connectivity: $CONNECTIVITY"
fi

# Check 2: Ping test as fallback
if [[ "$INTERNET_AVAILABLE" == "false" ]]; then
    if ping -c 1 -W 5 8.8.8.8 >/dev/null 2>&1; then
        INTERNET_AVAILABLE=true
        echo "Ping test confirms internet connectivity"
    fi
fi

# Start AP only if no internet detected AND WiFi hardware exists
if [[ "$INTERNET_AVAILABLE" == "false" ]]; then
    # Check if WiFi hardware exists
    if ls /sys/class/net/wl* >/dev/null 2>&1 || iwconfig 2>/dev/null | grep -q "IEEE 802.11"; then
        # Set WiFi regulatory domain (required for AP mode on rtw88 and similar drivers)
        iw reg set DE 2>/dev/null || true
        sleep 1
        # Unmask comitup first in case it was masked from previous boot
        systemctl unmask comitup.service >/dev/null 2>&1 || true
        systemctl enable comitup.service >/dev/null 2>&1 || true
        systemctl start comitup.service >/dev/null 2>&1 || true
        echo "No internet detected - WiFi setup AP started"
    else
        echo "No internet detected but no WiFi hardware found - skipping WiFi setup"
    fi
else
    # Internet available - ensure comitup is stopped and cleanup hotspot
    echo "Stopping comitup service..."
    
    # First try graceful stop with timeout
    timeout 10 systemctl stop comitup.service 2>&1 || {
        echo "Graceful stop failed, forcing kill..."
        systemctl kill comitup.service 2>&1 || true
        sleep 2
    }
    
    # Reset any failed state before disabling
    systemctl reset-failed comitup.service 2>&1 || true
    
    # Just disable, don't mask - this prevents "failed" status in Cockpit
    systemctl disable comitup.service 2>&1 || echo "Disable failed"
    
    # Clean up any active hotspot connections
    HOTSPOT_CONN=$(nmcli -t -f NAME connection show --active | grep "evcc-setup" || true)
    if [[ -n "$HOTSPOT_CONN" ]]; then
        echo "Cleaning up hotspot connection: $HOTSPOT_CONN"
        nmcli connection down "$HOTSPOT_CONN" 2>/dev/null || true
        nmcli connection delete "$HOTSPOT_CONN" 2>/dev/null || true
    fi
    
    echo "Internet available - WiFi setup stopped"
fi
WIFISETUP

chmod +x /usr/local/bin/evcc-wifi-setup.sh

# Create systemd service for one-time WiFi setup check
cat >/etc/systemd/system/evcc-wifi-setup.service <<'WIFISERVICE'
[Unit]
Description=Start WiFi setup if no internet at boot
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/evcc-wifi-setup.sh

[Install]
WantedBy=multi-user.target
WIFISERVICE

# Enable the one-time WiFi setup check
systemctl enable evcc-wifi-setup.service || true

# Create NetworkManager configuration for comitup compatibility
cat >/etc/NetworkManager/conf.d/comitup.conf <<'NMCONF'
[main]
unmanaged-devices=interface-name:comitup-*,type:wifi-p2p

[device]
wifi.scan-rand-mac-address=no

[connectivity]
uri=http://detectportal.firefox.com/canonical.html
interval=300
NMCONF


# ============================================================================
# EVCC SETUP
# ============================================================================
echo "[customize-image] setting up evcc"

# Install evcc via APT repository per docs
curl -1sLf 'https://dl.evcc.io/public/evcc/stable/setup.deb.sh' | bash -E

apt-get update
apt-get install -y evcc

# Configure evcc via systemd environment variables
mkdir -p /etc/systemd/system/evcc.service.d
cat >/etc/systemd/system/evcc.service.d/override.conf <<EVCCCONF
[Service]
Environment="EVCC_NETWORK_HOST=${EVCC_HOSTNAME}.local"
EVCCCONF

# Enable evcc service
systemctl enable evcc || true

# ============================================================================
# GPIO PERMISSIONS
# ============================================================================
echo "[customize-image] setting up GPIO permissions"

# Create gpio group and add evcc user
groupadd -f gpio
usermod -aG gpio evcc

# Create udev rule for GPIO access
cat >/etc/udev/rules.d/99-gpio-permissions.rules <<'GPIORULE'
SUBSYSTEM=="gpio*", ACTION=="add", PROGRAM="/bin/sh -c 'chgrp -R gpio /sys/${DEVPATH} && chmod -R g+w /sys/${DEVPATH}'"
GPIORULE

# ============================================================================
# ENABLE I2C AND SET UP PERMISSIONS
# ============================================================================
echo "[customize-image] enable i2c and setup permissions"

# Uncomment dtparam=i2c_arm=on in config.txt (RPi only)
if [[ -f /boot/firmware/config.txt ]]; then
  sed -i 's/^[[:space:]]*#[[:space:]]*dtparam=i2c_arm=on/dtparam=i2c_arm=on/' /boot/firmware/config.txt
fi

# Add evcc user to i2c group for device access
groupadd -f i2c
usermod -aG i2c evcc

# Create udev rule for i2c access
cat >/etc/udev/rules.d/99-i2c-permissions.rules <<'I2CRULE'
SUBSYSTEM=="i2c-dev", KERNEL=="i2c*", GROUP="i2c", MODE="0660"
I2CRULE

# ============================================================================
# USB DRIVE AUTOMOUNT
# ============================================================================
echo "[customize-image] setting up USB drive automount"

# Mount helper: USB drives appear below /media/usb, writable for the evcc user
cat >/usr/local/sbin/evcc-usb-mount <<'USBMOUNT'
#!/usr/bin/env bash
set -euo pipefail

BASE=/media/usb
action=$1
kname=$2
dev=/dev/$kname

case "$action" in
  add)
    # already mounted
    if findmnt -rn -S "$dev" >/dev/null; then exit 0; fi

    # never touch the drive the system runs from
    disk=$(lsblk -ndo PKNAME "$dev" || true)
    if lsblk -nro MOUNTPOINTS "/dev/${disk:-$kname}" | grep -qx /; then exit 0; fi

    fstype=$(blkid -o value -s TYPE "$dev" || true)
    opts=rw,nosuid,nodev,noexec,noatime
    # these file systems store no owner, hand the whole drive to evcc
    owner="uid=$(id -u evcc),gid=$(id -g evcc),fmask=0177,dmask=0077"
    case "$fstype" in
      vfat) opts+=",$owner,flush,utf8" ;;
      exfat) opts+=",$owner" ;;
      ntfs) fstype=ntfs3; opts+=",$owner" ;;
      ext2 | ext3 | ext4 | btrfs | xfs | f2fs) ;;
      *) exit 0 ;;
    esac

    # folder name from the label, the UUID or the device name
    name=""
    for candidate in "$(blkid -o value -s LABEL "$dev" || true)" "$(blkid -o value -s UUID "$dev" || true)" "$kname"; do
      name=$(printf '%s' "$candidate" | tr -c 'A-Za-z0-9._-' '_')
      if [[ -n "${name//[._]/}" ]]; then break; fi
    done

    target=$BASE/$name
    # an empty folder is left over from an unclean shutdown and reused
    if [[ -e "$target" ]] && ! rmdir "$target" 2>/dev/null; then target=$BASE/$name-$kname; fi

    mkdir -p "$target"
    if ! mount -t "$fstype" -o "$opts" "$dev" "$target"; then
      rmdir "$target"
      exit 1
    fi
    ;;
  remove)
    # the folder disappears with the drive, so a backup to a missing drive fails instead of filling the system disk
    findmnt -rn -o TARGET -S "$dev" | while read -r target; do
      case "$target" in
        "$BASE"/*)
          umount -l "$target"
          rmdir "$target" || true
          ;;
      esac
    done
    ;;
esac
USBMOUNT
chmod 755 /usr/local/sbin/evcc-usb-mount

# One service instance per drive, stopped by systemd when the drive is unplugged
cat >/etc/systemd/system/evcc-usb-mount@.service <<'USBUNIT'
[Unit]
Description=Mount USB drive %I for evcc
BindsTo=dev-%i.device
After=dev-%i.device

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/evcc-usb-mount add %I
ExecStop=/usr/local/sbin/evcc-usb-mount remove %I
USBUNIT

cat >/etc/udev/rules.d/99-evcc-usb-mount.rules <<'USBRULE'
ACTION=="add", SUBSYSTEM=="block", ENV{ID_BUS}=="usb", ENV{ID_FS_USAGE}=="filesystem", TAG+="systemd", ENV{SYSTEMD_WANTS}+="evcc-usb-mount@%k.service"
USBRULE

# ============================================================================
# COCKPIT SETUP
# ============================================================================
echo "[customize-image] setting up cockpit"

# Add AllStarLink repository for cockpit-wifimanager (deb13 = trixie)
curl -L -o /tmp/asl-apt-repos.deb13_all.deb \
  "https://repo.allstarlink.org/public/asl-apt-repos.deb13_all.deb"
dpkg -i /tmp/asl-apt-repos.deb13_all.deb || apt-get install -f -y
apt-get update
rm -f /tmp/asl-apt-repos.deb13_all.deb

# Install Cockpit and related packages from Debian trixie main (cockpit 337+)
# Note: cockpit-pcp functionality is now built into cockpit-bridge in version 337+
apt-get install -y --no-install-recommends \
  cockpit \
  packagekit cockpit-packagekit \
  cockpit-networkmanager

# File manager: cockpit-files is the official successor to 45drives' cockpit-navigator.
# It lives in trixie-backports (already enabled by Armbian); needs cockpit-bridge >= 318.
# This replaces the 45Drives repo, whose setup script refuses to run on trixie.
apt-get install -y --no-install-recommends -t trixie-backports \
  cockpit-files

# WiFi management UI from AllStarLink repo (general-purpose plugin, no ASL deps)
apt-get install -y --no-install-recommends \
  cockpit-wifimanager

# Cockpit configuration
mkdir -p /etc/cockpit
cat >/etc/cockpit/cockpit.conf <<'COCKPITCONF'
[WebService]
LoginTo = false
LoginTitle = "evcc"
COCKPITCONF

# Simple PolicyKit rule - admin user can do everything without authentication
mkdir -p /etc/polkit-1/rules.d
cat >/etc/polkit-1/rules.d/10-admin.rules <<'POLKIT'
// Admin user has full system access without password prompts
polkit.addRule(function(action, subject) {
    if (subject.user == "admin") {
        return polkit.Result.YES;
    }
});
POLKIT

# Enable services
systemctl enable cockpit.socket || true
systemctl enable packagekit || true

# ============================================================================
# CADDY SETUP
# ============================================================================
echo "[customize-image] setting up caddy"

# Install Caddy
apt-get install -y --no-install-recommends caddy

# Caddy configuration with internal TLS and reverse proxy to evcc:80
mkdir -p /etc/caddy
cat >/etc/caddy/Caddyfile <<CADDY
{
  email admin@example.com
  auto_https disable_redirects
  skip_install_trust
}

# HTTPS on 443 with Caddy internal TLS
https:// {
  tls internal {
    on_demand
  }
  encode zstd gzip
  log
  reverse_proxy 127.0.0.1:7070
}

# OCPP secure alternative: 8887 (WS) -> 8888 (WSS)
:8888 {
  tls internal {
    protocols tls1.2 tls1.3
  }
  log
  reverse_proxy 127.0.0.1:8887
}

CADDY

# Enable Caddy service
systemctl enable caddy || true

# ============================================================================
# UNATTENDED SECURITY UPDATES
# ============================================================================
echo "[customize-image] setting up unattended security updates"

# Install and enable unattended-upgrades (defaults to security-only in Debian)
apt-get install -y --no-install-recommends unattended-upgrades
echo 'APT::Periodic::Unattended-Upgrade "1";' > /etc/apt/apt.conf.d/20auto-upgrades

echo "[customize-image] unattended security updates enabled"

# ============================================================================
# BRANDING
# ============================================================================
echo "[customize-image] customizing branding"

if [[ -f /etc/os-release ]]; then
  sed -i 's/Armbian-unofficial/Armbian/g' /etc/os-release
fi

# ============================================================================
# CLEANUP
# ============================================================================
echo "[customize-image] cleaning up"

# Mask noisy console setup units on headless images
systemctl mask console-setup.service || true
systemctl mask keyboard-setup.service || true

# Clean caddy runtime state so it generates fresh PKI certificates on first boot
rm -rf /var/lib/caddy/.local /var/lib/caddy/.config /var/lib/caddy/.step

# Clean apt caches to keep image small and silence Armbian warnings about non-empty apt dirs
apt-get -y autoremove --purge || true
apt-get clean || true
rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb /var/cache/apt/* || true

echo "[customize-image] done"
