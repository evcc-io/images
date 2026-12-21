![evcc image](evcc-image.webp)

# evcc Linux Images for Raspberry Pi and other SBCs

[![Built with Depot](https://depot.dev/badges/built-with-depot.svg)](https://depot.dev/?utm_source=evcc)

**✨ This is the recommended way for beginners to install evcc.**

Repository for ready-to-use [evcc](https://evcc.io) linux images for popular single-board computers like Raspberry Pi and NanoPi.

## Image contents

- ☀️🚗 [evcc](https://evcc.io) for smart energy management (stable version)
- 🔒 Secure by default with HTTPS ([Caddy](https://caddyserver.com))
- 📶 WiFi setup hotspot (via [comitup](https://github.com/davesteele/comitup)), optional
- 🛠️ System management UI ([Cockpit](https://cockpit-project.org))
  - Terminal
  - Package updates
  - Network configuration
  - User management
  - File navigator
  - System logs
- 💾 USB drives are mounted automatically and writable for evcc, e.g. for backups
- 🛡️ Automatic security updates (Debian patches, checked daily)
- 🐧 Based on [Armbian](https://www.armbian.com)

## Getting Started

1. Download the latest image for [Raspberry Pi](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.zip) (and [other boards](#supported-boards)).
2. Flash your image to an SD card using [Raspberry Pi Imager](https://www.raspberrypi.com/software/), [Armbian Imager](https://imager.armbian.com/#downloads), [balenaEtcher](https://www.balena.io/etcher/) or [Rufus](https://rufus.ie/) (Windows).
3. Insert your SD card and connect your device with power and ethernet.
4. Navigate to [`https://evcc.local/`](https://evcc.local/) in your browser. Accept the self-signed certificate.
5. You should see the evcc web interface.
6. Alternatively: Use the [evcc iOS/Android app](https://docs.evcc.io/docs/features/app) to connect to your evcc instance.

For more detailed instructions, see the [full documentation](https://docs.evcc.io/docs/installation/linux-image).

## Supported Boards

The links below always point to the latest release. Older versions and build logs are on the [releases page](https://github.com/evcc-io/images/releases).

| Board                                    | Image                                                                                                                                                                                                          | WiFi setup                              | [eMMC](#installing-to-internal-emmc) | Notes                              |
| ---------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- | ------------------------------------ | ---------------------------------- |
| Raspberry&nbsp;Pi&nbsp;5                 | [raspberry-pi](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.sha))             | built-in                                | —                                    | fast, but overkill and expensive   |
| NanoPi&nbsp;R76S                         | [nanopi-r76s](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r76s.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r76s.img.sha))                | [USB adapter](#network-recommendations) | 32GB built-in                        | fast, more than evcc needs         |
| **Raspberry&nbsp;Pi&nbsp;4**&nbsp;🌟     | [raspberry-pi](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.sha))             | built-in                                | —                                    | popular choice, widely available   |
| **NanoPi&nbsp;NEO3&nbsp;Plus**&nbsp;🌟🧪 | [nanopi-neo3-plus](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-neo3-plus.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-neo3-plus.img.sha)) | [USB adapter](#network-recommendations) | optional                             | cheap, good performance            |
| **NanoPi&nbsp;R28S**&nbsp;🌟🧪           | [nanopi-r28s](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r28s.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r28s.img.sha))                | built-in                                | optional                             | cheap, built-in WiFi               |
| **NanoPi&nbsp;R3S**&nbsp;🌟              | [nanopi-r3s](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r3s.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-r3s.img.sha))                   | [USB adapter](#network-recommendations) | optional                             | cheap, good performance            |
| **NanoPi&nbsp;Zero2**&nbsp;🌟            | [nanopi-zero2](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-zero2.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_nanopi-zero2.img.sha))             | [USB adapter](#network-recommendations) | optional                             | cheap, good performance, compact   |
| Raspberry&nbsp;Pi&nbsp;Zero&nbsp;2W      | [raspberry-pi](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.sha))             | built-in                                | —                                    | cheap, but WiFi only (no ethernet) |
| Raspberry&nbsp;Pi&nbsp;3B+               | [raspberry-pi](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.zip) ([SHA](https://github.com/evcc-io/images/releases/latest/download/evcc_raspberry-pi.img.sha))             | built-in                                | —                                    | slow, fine if you already have one |

All boards boot from SD card, the easiest way to get started. eMMC is more durable.
The NanoPi boards are available with a metal case.

🌟 Our recommendation for running evcc: fast enough, good value.  
🧪 Beta: built from Armbian's development branch until the board is part of a stable Armbian release.

## Hardware Comparison

CPU performance is not critical for evcc operation as it's not CPU-intensive. These benchmarks are provided for reference and future-proofing considerations.

![CPU Performance Chart](<https://quickchart.io/chart?w=800&h=320&c={type:'horizontalBar',data:{labels:['Raspberry%20Pi%205','NanoPi%20R76S','Raspberry%20Pi%204','NanoPi%20NEO3%20Plus','NanoPi%20R3S','NanoPi%20R28S','NanoPi%20Zero2','Raspberry%20Pi%20Zero%202%20W','Raspberry%20Pi%203%20B%2B'],datasets:[{label:'CPU%20Single',data:[1041.75,861.41,583.00,398.15,370.98,369.88,350.75,196.27,21.78],backgroundColor:'rgba(54,162,235,0.8)',borderWidth:0},{label:'CPU%20Multi',data:[4165.05,3427.36,2330.16,1558.41,1466.78,1432.45,1356.49,783.68,83.41],backgroundColor:'rgba(255,99,132,0.8)',borderWidth:0}]},options:{responsive:false,maintainAspectRatio:false,plugins:{title:{display:false},legend:{display:true,position:'bottom',labels:{boxWidth:12,padding:8,font:{size:10}}}},scales:{x:{beginAtZero:true,grid:{display:false},ticks:{display:false}},y:{grid:{display:false},ticks:{font:{size:10}}}}}}>)

Benchmark methodology: Results obtained using sysbench with the following commands:

```bash
# CPU Single
sysbench cpu --cpu-max-prime=20000 --threads=1 --time=200 run
# CPU Multi
sysbench cpu --cpu-max-prime=20000 --threads=4 --time=200 run
```

## Hardware Recommendations

### SD Card / Storage

16GB storage should be enough when only using evcc.
We recommend eMMC over SD card for your system, as it is faster and more durable.

If you use an SD card, pick a quality one from a known brand, rated **A1/A2** and **U3/V30**.
High-endurance cards (for dashcams/CCTV) last longer.

See [Armbian's SD card guide](https://docs.armbian.com/getting-started/sd-cards/) for details.

### CPU and RAM

All above boards have plenty of CPU and RAM for evcc.
1GB RAM should be enough.
Pick 2GB if you want to be on the safe side.

### Power Supply

Use the power supply recommended by the board manufacturer.
Weak or cheap power supplies are a common cause of crashes and SD card corruption.

## Available Services

| Service    | Port | Protocol | URL                                 | Note                           |
| ---------- | ---- | -------- | ----------------------------------- | ------------------------------ |
| evcc UI    | 443  | HTTPS    | `https://evcc.local/`               | self-signed cert **(default)** |
|            | 7070 | HTTP     | `http://evcc.local:7070/`           | unencrypted                    |
| OCPP       | 8888 | WSS      | `wss://evcc.local:8888/<stationid>` | self-signed cert               |
|            | 8887 | WS       | `ws://evcc.local:8887/<stationid>`  | unencrypted **(default)**      |
| Cockpit UI | 9090 | HTTPS    | `https://evcc.local:9090/`          | self-signed cert               |

The image offers an encrypted version for all services. We recommend using encrypted connections even in local networks. For OCPP, some EV chargers don't support self-signed certificates. Use unencrypted WS as a fallback.

## Administration

### Cockpit UI

Login to the Cockpit web console on [`https://evcc.local:9090/`](https://evcc.local:9090/)

- username `admin`
- password `admin`

You'll be prompted to change your password. **Remember the new password.** There is no reset.

You can see system health, update packages and run terminal commands.

Alternatively: connect via SSH `ssh admin@evcc.local`

### USB Drives

A USB stick or USB disk is mounted automatically when it is plugged in, also at boot.
It appears as `/media/usb/<label>`, named after the label of the drive.
Drives without a label use their ID instead.

- FAT, exFAT and NTFS drives are fully writable for evcc.
- Linux file systems (ext4, btrfs, xfs, f2fs) keep their own permissions. Create a folder owned by the `evcc` user once: `sudo install -d -o evcc -g evcc /media/usb/<label>/evcc`
- Files on the drive are only readable by evcc and by administrators.
- The folder disappears when the drive is unplugged. A backup to a missing drive fails instead of filling the SD card.
- The drive the system boots from is never touched.

### Updating evcc

Login to Cockpit ([`https://evcc.local:9090/`](https://evcc.local:9090/)) and click on **Software updates** in the left navigation.
Update evcc (and other packages) as needed.

### Nightly Builds

The image uses the stable evcc version by default.
To switch to nightly builds, login to Cockpit ([`https://evcc.local:9090/`](https://evcc.local:9090/)), click on **Terminal** in the left navigation, and run these commands:

```bash
# Add the nightly repository
curl -1sLf 'https://dl.evcc.io/public/evcc/unstable/setup.deb.sh' | sudo -E bash

# Update and upgrade to nightly
sudo apt update
sudo apt upgrade -y
```

To switch back to stable:

```bash
# Remove nightly repository
sudo rm /etc/apt/sources.list.d/evcc-unstable.list

# Reinstall stable version
sudo apt update
sudo apt install --reinstall evcc
```

For more details, see the [Linux installation documentation](https://docs.evcc.io/docs/installation/linux).

### Installing to Internal eMMC

For boards with internal eMMC storage (like NanoPi R3S), you can migrate your system from SD card to eMMC for better performance and reliability.

1. Flash and boot from SD card ([see Getting Started](#getting-started))
2. Login to [Cockpit](#cockpit-ui) and click on **Terminal** in the left navigation
3. Run the command `armbian-install`
4. Enter your password when prompted
5. Select **"Boot from eMMC"** and follow the steps
6. Select **ext4** file system when asked
7. The system will copy everything from SD card to internal eMMC
8. After completion, power off the device, eject the SD card, and reboot
9. The system will now boot from eMMC

For more details, see the [Armbian Getting Started Guide](https://docs.armbian.com/User-Guide_Getting-Started/#installation).

## Network Recommendations

For reliability we **strongly suggest** using a **wired ethernet connection**.

### Wireless Setup

If a wired setup is not possible this image also includes a wireless onboarding process.
The device will create a WiFi setup hotspot **if no internet connection is detected after 30 seconds of boot**.

1. Power your device
2. Connect to `evcc-setup` network from your phone or laptop
3. Select your WiFi network and enter the password
4. Connect back to your home network
5. Continue with step 4 from [Getting Started](#getting-started)

**Note**: WiFi setup is a one-time process. To reconfigure WiFi at a new location, simply reboot the device and `evcc-setup` will appear again.

For ethernet-only boards like the NanoPi, you can use WiFi USB dongles. The following adapters have been tested successfully:

- Anadol Ixuss AWL150 (Ralink RT5370)
- BrosTrend AX900 / AX7 (WiFi 6, dual-band)
- EDUP EP-B8508GS
- EDUP EP-N8508GS
- TP-Link Archer T3U Nano (AC1300, dual-band)
- _add your's here ..._

## Building Images Locally

### Requirements

- **macOS:** [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running
- **Linux (x86_64):** Docker Engine with QEMU binfmt support for cross-architecture builds. See the [Armbian Build Preparation Guide](https://docs.armbian.com/Developer-Guide_Build-Preparation/) for details.
- ~50GB free disk space and 8GB RAM

```bash
# Clone and enter the repository
git clone https://github.com/evcc-io/images.git
cd images

# Build for Raspberry Pi
./build-local.sh --board rpi
```

The image will be at `dist/evcc_local_rpi.img.zip`.

## Contributing

- [Report issues](https://github.com/evcc-io/images/issues)
- [Submit pull requests](https://github.com/evcc-io/images/pulls)

## License

- [MIT](LICENSE)

## Thanks 💚

Huge thanks to the [Armbian](https://www.armbian.com) project for making building these images easy!
They also accept [donations](https://www.armbian.com/donate/). Wink wink.
