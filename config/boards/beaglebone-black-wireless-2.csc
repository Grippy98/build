# Texas Instruments AM6254 quad core 512MB DDR4 eMMC GbE WiFi HDMI
BOARD_NAME="BeagleBone Black Wireless 2"
BOARD_VENDOR="beagleboard"
BOARDFAMILY="k3"
BOARD_MAINTAINER="Grippy98"
INTRODUCED="2026"
BOOT_SOC="am62"
BOOTCONFIG="am6254_bbw2_a53_defconfig"
TIBOOT3_BOOTCONFIG="am6254_bbw2_r5_defconfig"
TIBOOT3_FILE="tiboot3-am62x-hs-fs-evm.bin"
BOOTFS_TYPE="fat"
BOOT_FDT_FILE="ti/k3-am6254-bbw2.dtb"
SRC_EXTLINUX="yes"
SRC_CMDLINE="rootwait console=ttyS2,115200n8"
DEFAULT_CONSOLE="serial"
SERIALCON="ttyS2"
KERNEL_TARGET="vendor,vendor-rt"
KERNEL_TEST_TARGET="vendor"
ATF_PLAT="k3"
ATF_BOARD="lite"
OPTEE_ARGS="CFG_TEE_CORE_LOG_LEVEL=1"
OPTEE_PLATFORM="k3-am62x"
CC33XX_SUPPORT="yes"

function post_family_config__bbw2_gpu() {
	[[ "${RELEASE}" == "trixie" || "${RELEASE}" == "noble" ]] || return 0

	TI_PACKAGES+=(
		"ti-img-rogue-driver-am62-dkms"
		"ti-img-rogue-umlibs-am62"
		"ti-img-rogue-tools-am62"
		"ti-img-rogue-firmware-am62"
	)
	# Both drivers match the AM625 GPU. Use TI's driver with its EGL libraries.
	declare -g MODULES_BLACKLIST="powervr"
	declare -g MODULES="pvrsrvkm"
}

function post_repo_customize_image__zz_bbw2_gpu() {
	[[ "${RELEASE}" == "trixie" || "${RELEASE}" == "noble" ]] || return 0

	local kernel="${IMAGE_INSTALLED_KERNEL_VERSION}-${BRANCH}-${LINUXFAMILY}"
	chroot_sdcard dkms autoinstall -k "${kernel}"
	chroot_sdcard modinfo -k "${kernel}" -n pvrsrvkm
}

function post_family_tweaks__bbw2_gnome() {
	[[ "${BUILD_DESKTOP}" == "yes" && "${DESKTOP_ENVIRONMENT}" == "gnome" ]] || return 0

	# Prefer OpenGL ES for Mutter on the AM625.
	echo "CLUTTER_DRIVER=gles2,gl3" >> "${SDCARD}/etc/environment"

	# Keep zram and add disk swap after the first filesystem resize.
	install -Dm755 "${SRC}/packages/bsp/armbian-lowmem/lowmem-mkswap.sh" "${SDCARD}/usr/bin/lowmem-mkswap.sh"
	install -Dm644 "${SRC}/packages/bsp/armbian-lowmem/lowmem-mkswap.service" "${SDCARD}/usr/lib/systemd/system/lowmem-mkswap.service"
	echo "SWAPFILE_SIZE_MB=1024" > "${SDCARD}/etc/default/armbian-lowmem"
	chroot_sdcard systemctl --no-reload enable lowmem-mkswap.service
}

function post_family_config__bbw2_uboot() {
	# The TI SDK lacks the BBW2 defconfigs. Pin Lesords' feat/BeagleBoneWireless2 port.
	declare -g BOOTSOURCE="https://github.com/Lesords/u-boot"
	declare -g BOOTBRANCH="commit:77244128b9a45ebd4861670c50b994bc5bbf7452"
	declare -g UBOOT_HASH_EXTRA="${TIBOOT3_FILE} ${TI_LINUX_FIRMWARE_BRANCH} ${OPTEE_BRANCH}"
}

function add_host_dependencies__bbw2_toolchains() {
	# K3 uses GCC 13 for the R5 SPL and the hard-float toolchain for OP-TEE.
	EXTRA_BUILD_DEPS+=("gcc-13-arm-linux-gnueabi" "gcc-arm-linux-gnueabihf")
}

function post_config_uboot_target__bbw2_uinitrd() {
	# Armbian wraps the initramfs in a legacy U-Boot header.
	run_host_command_logged scripts/config --enable CONFIG_LEGACY_IMAGE_FORMAT
}
