FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# Let the Cortex-M33 execute code in 0x204d0000-0x204dffff, the 64 KiB of
# OCRAM below BL31. The stock TRDC table gives the M33 read and write
# access to the OCRAM but no execute right, so an M33 firmware can run
# code only from its TCMs.
SRC_URI += "file://0001-imx93-let-the-M33-execute-in-the-top-64-KiB-of-OCRAM.patch"
