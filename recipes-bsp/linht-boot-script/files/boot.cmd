# LinHT: which system to boot (boot.scr on the boot partition).
#
# The eMMC has two system partitions: 2 is slot A, the one in the image, and
# 3 is slot B, which the unit adds on its first boot. linht-update writes a
# new system into the slot that is not running and then says which one to
# boot with a file on this partition: linht-slot-b is there for B, not there
# for A. Flashing the image with uuu writes this partition again, without
# the file: after a flash it is slot A.
#
# The kernel and the device tree come from /boot of the slot, so they always
# belong to the system that is started. Linux gets linht.slot=a or b.
#
# U-Boot's bsp_bootcmd loads and runs this script, with iface, dev and part
# set for the eMMC (or an SD card). If a slot cannot be loaded, the other
# things are tried in turn: slot A, then the kernel on this partition as
# before this script.
setenv linht_slot a
setenv linht_part 2
if test -e ${iface} ${dev}:${part} linht-slot-b; then setenv linht_slot b; setenv linht_part 3; fi

setenv linht_boot 'echo LinHT: slot ${linht_slot}; setenv bootargs console=${console} root=/dev/mmcblk${dev}p${linht_part} ${root_opt} linht.slot=${linht_slot}; env exists boot_opt && setenv bootargs ${bootargs} ${boot_opt}; if load ${iface} ${dev}:${linht_part} ${loadaddr} boot/${image}; then if load ${iface} ${dev}:${linht_part} ${fdt_addr_r} boot/${fdtfile}; then booti ${loadaddr} - ${fdt_addr_r}; fi; fi'

run linht_boot
if test ${linht_slot} = b; then echo LinHT: slot b did not start; setenv linht_slot a; setenv linht_part 2; run linht_boot; fi

echo LinHT: no slot started, the kernel of the boot partition
setenv bootargs console=${console} root=/dev/mmcblk${dev}p2 ${root_opt}
env exists boot_opt && setenv bootargs ${bootargs} ${boot_opt}
if load ${iface} ${dev}:${part} ${loadaddr} ${image}; then if load ${iface} ${dev}:${part} ${fdt_addr_r} ${fdtfile}; then booti ${loadaddr} - ${fdt_addr_r}; fi; fi
