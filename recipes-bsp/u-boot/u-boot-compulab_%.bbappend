FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# Faster boot: no autoboot delay (a key held during power-on still stops
# autoboot), eMMC first with the backup SD card as fallback, no USB scan
SRC_URI += "file://0001-compulab-imx93-boot-from-eMMC-first-skip-USB.patch"
SRC_URI += "file://bootdelay.cfg"

# No U-Boot video/splash: the CompuLab default initializes an LCDIF/LVDS
# panel that LinHT does not have
SRC_URI += "file://no-video.cfg"

# Boot splash on the ST7735R SPI display, image converted from a PNG
SRC_URI += "file://0002-mcm-imx93-LinHT-boot-splash-on-the-ST7735R-SPI-display.patch"
SRC_URI += "file://linht-splash.cfg"
SRC_URI += "file://linht-splash.png"
SRC_URI += "file://png2rgb565.py"

# DDR frequency scaling: a timing with three setpoints (3733, 1866 and
# 625 MT/s) for the Kingston 2 GB LPDDR4X of the LinHT Rev C, so that
# imx93-lpm can lower the DDR rate with the run mode. Other DRAM entries
# keep the CompuLab timing with one setpoint.
SRC_URI += "file://0003-compulab-imx93-three-DDR-setpoints-for-the-Kingston-LPDDR4X.patch"

# fsl_lpspi: write the TCR command once per transfer. The CompuLab driver
# wrote one after each FIFO-sized block, which dropped a data word and made
# every transfer over 8 bytes time out (the splash's gamma tables and image)
SRC_URI += "file://0004-spi-fsl_lpspi-write-TCR-once-per-transfer.patch"

# SPL: include the declaration of imx9_probe_mu(), an error with GCC 14
SRC_URI += "file://0005-compulab-imx93-spl-include-the-declaration-of-imx9_probe_mu.patch"

# The callsign under the splash picture, centered at the bottom, in the
# font of linht-menu: settings: callsign of /usr/share/linht/settings.yaml
SRC_URI += "file://0006-mcm-imx93-LinHT-splash-the-callsign-under-the-picture.patch"

# After drawing, st7735r.bootloader_init=1 on the kernel command line (in
# RAM only): Linux keeps the picture instead of a white reset (kernel 0004)
SRC_URI += "file://0007-mcm-imx93-LinHT-splash-tell-Linux-to-keep-the-picture.patch"

# Boot timing: bootstage records in the kernel device tree
# (/proc/device-tree/bootstage), with marks of the splash (0008)
SRC_URI += "file://bootstage.cfg"
SRC_URI += "file://0008-mcm-imx93-LinHT-splash-bootstage-marks.patch"

# No Ethernet on the LinHT: its init took 146 ms of every boot
SRC_URI += "file://0010-mcm-imx93-LinHT-no-Ethernet-in-U-Boot.patch"

# Boot time: no CPU and board information on the console (print_cpuinfo
# waited 151 ms for the temperature sensor), and the panel's 120 ms after
# Sleep Out pass while U-Boot does other things (0011)
SRC_URI += "file://boottime.cfg"
SRC_URI += "file://0011-mcm-imx93-LinHT-splash-wake-the-panel-early.patch"

# eMMC in HS400 enhanced strobe, as in Linux: the kernel loads in about
# 110 ms instead of 720 ms. The pads need SION for it (ERR052021)
SRC_URI += "file://0012-mcm-imx93-LinHT-eMMC-with-1.8-V-signalling-in-U-Boot.patch"

# MMU and caches on in U-Boot's early init too (before the relocation):
# board_init_f takes 46 ms instead of 482 ms
SRC_URI += "file://0014-imx9-LinHT-MMU-and-caches-on-before-the-relocation.patch"

# No white flash before the splash: the panel on in the dark, the backlight
# 60 ms later
SRC_URI += "file://0015-mcm-imx93-LinHT-splash-no-white-flash-before-the-picture.patch"

# root_opt with "quiet" in the default environment: the first-boot script
# set it and rebooted for it, now there is no such script (0016)
SRC_URI += "file://0016-compulab-imx93-a-quiet-kernel-console-by-default.patch"

do_configure:prepend() {
    python3 ${WORKDIR}/png2rgb565.py ${WORKDIR}/linht-splash.png \
        ${S}/board/compulab/mcm-imx93/linht_splash_img.h 160 128
}
