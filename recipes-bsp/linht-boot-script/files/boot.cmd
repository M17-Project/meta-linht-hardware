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
#
# A new system is on trial: linht-update sets linht_try to its slot and
# linht_tries to 0 in the environment, and linht-update --boot-ok clears
# linht_try when the system is up. Each start of the slot on trial counts.
# The 4th start goes to the other slot instead, with linht.fallback=1, and
# linht_bad says which one did not start: it is not chosen again until an
# update writes it. A kernel panic restarts the unit after 10 s (panic=10),
# a hang after systemd has started the watchdog after 30 s, and a system that
# is not up after 5 minutes on trial is restarted by linht-update
# --boot-watch. Not caught: a hang of the kernel before systemd runs (this
# U-Boot has no wdt command to start the watchdog). The values are compared,
# fw_setenv leaves an empty one where it deletes. setexpr gives hex, the
# same as decimal up to 9.
setenv linht_slot a
setenv linht_part 2
if test -e ${iface} ${dev}:${part} linht-slot-b; then setenv linht_slot b; setenv linht_part 3; fi
setenv linht_fb
if test "${linht_bad}" = "${linht_slot}"; then
    echo LinHT: slot ${linht_slot} did not start before, the other one
    if test ${linht_slot} = b; then setenv linht_slot a; setenv linht_part 2; else setenv linht_slot b; setenv linht_part 3; fi
    setenv linht_fb " linht.fallback=1"
elif test "${linht_try}" = "${linht_slot}"; then
    if test "${linht_tries}" = ""; then setenv linht_tries 0; fi
    setexpr linht_tries ${linht_tries} + 1
    if test ${linht_tries} -gt 3; then
        echo LinHT: slot ${linht_slot} did not start 3 times, back to the other one
        setenv linht_bad ${linht_slot}
        setenv linht_try
        setenv linht_tries
        if test ${linht_slot} = b; then setenv linht_slot a; setenv linht_part 2; else setenv linht_slot b; setenv linht_part 3; fi
        setenv linht_fb " linht.fallback=1"
    else
        echo LinHT: slot ${linht_slot} on trial, start ${linht_tries} of 3
    fi
    saveenv
fi

setenv linht_boot 'echo LinHT: slot ${linht_slot}; setenv bootargs console=${console} root=/dev/mmcblk${dev}p${linht_part} ${root_opt} panic=10 linht.slot=${linht_slot}${linht_fb}; env exists boot_opt && setenv bootargs ${bootargs} ${boot_opt}; if load ${iface} ${dev}:${linht_part} ${loadaddr} boot/${image}; then if load ${iface} ${dev}:${linht_part} ${fdt_addr_r} boot/${fdtfile}; then booti ${loadaddr} - ${fdt_addr_r}; fi; fi'

run linht_boot
if test ${linht_slot} = b; then echo LinHT: slot b did not start; setenv linht_slot a; setenv linht_part 2; run linht_boot; fi

echo LinHT: no slot started, the kernel of the boot partition
setenv bootargs console=${console} root=/dev/mmcblk${dev}p2 ${root_opt}
env exists boot_opt && setenv bootargs ${bootargs} ${boot_opt}
if load ${iface} ${dev}:${part} ${loadaddr} ${image}; then if load ${iface} ${dev}:${part} ${fdt_addr_r} ${fdtfile}; then booti ${loadaddr} - ${fdt_addr_r}; fi; fi
