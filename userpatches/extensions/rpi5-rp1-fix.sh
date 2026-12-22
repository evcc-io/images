# Backport of armbian/build#11510, which is missing from the v26.11 branch: with MISC_RP1 enabled,
# Pi 5 hangs at boot since rpi-6.18.62 (#45). Delete once ARMBIAN_REF moves past v26.11.
function custom_kernel_config__rpi5_disable_misc_rp1() {
	[[ "${LINUXFAMILY}" == bcm2711 ]] || return 0
	kernel_config_force_n MISC_RP1
	opts_y+=(COMMON_CLK_RP1 PINCTRL_RP1) # default to MISC_RP1, so they must be set explicitly
}
