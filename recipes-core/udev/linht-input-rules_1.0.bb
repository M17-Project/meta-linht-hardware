SUMMARY = "Stable /dev/input symlink for the LinHT keypad"
DESCRIPTION = "udev rule that gives the matrix-keypad input device a fixed \
name, so applications do not depend on /dev/input/eventN allocation order."
LICENSE = "GPL-3.0-only"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-3.0-only;md5=c79ff39f19dfec6d293b95dea7b07891"

inherit allarch

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI = "file://70-linht-input.rules"

S = "${WORKDIR}"

RDEPENDS:${PN} = "udev"

do_install() {
    install -Dm 0644 ${WORKDIR}/70-linht-input.rules \
        ${D}${nonarch_base_libdir}/udev/rules.d/70-linht-input.rules
}

FILES:${PN} = "${nonarch_base_libdir}/udev/rules.d/70-linht-input.rules"
