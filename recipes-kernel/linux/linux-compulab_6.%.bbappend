FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://sbc-mcm-imx93.dts"
SRC_URI += "file://sbc-mcm-imx93.dtsi"
SRC_URI += "file://custom_defconfig.cfg"

# imx93_adc: load the calibration values even when the calibration fails
# (reference noise on some modules), instead of failing the probe. Without
# it, such a module has no iio:device0 and the volume knob does nothing.
# Upstream 12c9b09e981a, 6.6.y backport 9e2c2d3e7209. Drop it with a kernel
# that already has it.
SRC_URI += "file://0001-iio-adc-imx93_adc-load-calibrated-values-even-calibration-failed.patch"

# pca9450: probe without an IRQ. The PMIC on the MCM-iMX93 has no
# interrupt on the module connector, and GPIO_IO24, which the CompuLab
# device tree gives it, is LCD_PWM on the LinHT (see sbc-mcm-imx93.dtsi).
# Upstream 83808c54064e. Drop it with a kernel that already has it.
SRC_URI += "file://0002-regulator-pca9450-Make-IRQ-optional.patch"

# pwm-imx-tpm: read the period of a PWM that U-Boot left running (the
# backlight after the boot splash) instead of reporting 0. Without it the
# PWM core refuses every change to the backlight, so the display can be
# neither dimmed nor switched off. Our own, not upstream yet.
SRC_URI += "file://0003-pwm-imx-tpm-take-over-a-PWM-that-the-bootloader-left-running.patch"

# st7735r: with st7735r.bootloader_init=1, which the U-Boot splash adds
# after drawing (U-Boot 0007), the first enable keeps the splash instead of
# a soft reset that showed a white panel until psplash drew. Our own.
SRC_URI += "file://0004-drm-tiny-st7735r-keep-the-bootloader-s-picture-at-the-first-enable.patch"

# spi-fsl-lpspi: DMA segments that end on a word boundary. Without it the
# eDMA stops in the second segment of a display frame ("Source Address
# Error") and the lower part of the picture never arrives. Needed for the
# DMA of LPSPI6 in sbc-mcm-imx93.dtsi. Our own, not upstream yet.
SRC_URI += "file://0005-spi-spi-fsl-lpspi-keep-the-DMA-segments-word-aligned.patch"

# The panel keeps its setup while no program uses the display: no reset and
# no 0.9 s of a black panel at each change between the menu, the FART field
# UI and the games (needs 0004).
SRC_URI += "file://0006-drm-tiny-st7735r-no-reset-when-the-panel-is-already-set-up.patch"

do_configure:append() {
    cp ${WORKDIR}/sbc-mcm-imx93.dts ${S}/arch/${ARCH}/boot/dts/compulab/
    cp ${WORKDIR}/sbc-mcm-imx93.dtsi ${S}/arch/${ARCH}/boot/dts/compulab/

    cat ${WORKDIR}/custom_defconfig.cfg >>  ${B}/.config
}
