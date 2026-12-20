SUMMARY = "U-Boot script of the LinHT: starts system slot A or B"
DESCRIPTION = "boot.scr for the boot partition. U-Boot's bsp_bootcmd runs it \
when it is there. It starts the system of partition 2 (slot A) or, when the \
file linht-slot-b is on the boot partition, of partition 3 (slot B), with \
the kernel and the device tree from /boot of that slot. linht-update \
(meta-linht-software) writes the slots and the file. The boot partition is \
made from /boot of the image (wic/linht-mcm-imx93.wks.in), so the script is \
installed there."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://boot.cmd"

S = "${WORKDIR}"

DEPENDS = "u-boot-tools-native"

inherit deploy

do_compile() {
    mkimage -A arm64 -O linux -T script -C none -n "LinHT boot script" \
        -d ${WORKDIR}/boot.cmd ${B}/boot.scr
}

do_install() {
    install -d ${D}/boot
    install -m 0644 ${B}/boot.scr ${D}/boot/boot.scr
}

do_deploy() {
    install -m 0644 ${B}/boot.scr ${DEPLOYDIR}/boot.scr
}
addtask deploy after do_compile before do_build

FILES:${PN} = "/boot/boot.scr"
PACKAGE_ARCH = "${MACHINE_ARCH}"
