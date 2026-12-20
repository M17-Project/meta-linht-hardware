# Custom Kernel Modules
IMAGE_INSTALL += "\
    matrix-keypad-module \
"

# Stable /dev/input/keypad symlink for the matrix keypad
IMAGE_INSTALL += "\
    linht-input-rules \
"

# eMMC layout with a root partition of a fixed size and room behind it for
# /home (wic/linht-mcm-imx93.wks.in). In the recipe, not in the machine
# configuration: meta-compulab-uefi sets WKS_FILE in its layer.conf.
WKS_FILE = "linht-mcm-imx93.wks.in"

# boot.scr in /boot, and with that on the boot partition: starts slot A or B
IMAGE_INSTALL += "linht-boot-script"
