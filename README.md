# meta-linht-hardware

A Yocto Project hardware layer for the [LinHT Handheld Transceiver](https://github.com/M17-Project/LinHT-hw), providing machine configuration and hardware support for the CompuLab MCM-iMX93 based platform.

## Overview

This layer provides hardware abstraction and device support for the LinHT project, developed by SP5WWP, OE3ANC and OK5VAS as part of the [M17 project ecosystem](https://m17project.org/). The layer targets the CompuLab MCM-iMX93 System-on-Module with custom hardware peripherals for radio frequency applications.

The current device tree targets **LinHT Rev C** hardware.

**Yocto release:** scarthgap

**Required layers:**
- CompuLab BSP layers for the MCM-iMX93 (meta-bsp-imx9, meta-compulab, meta-compulab-bsp) on top of the NXP i.MX BSP
- [meta-linht-software](https://github.com/M17-Project/meta-linht-software) (provides `linht-image`, which this layer extends)

The full build procedure is described on the M17 wiki: [LinHT Image Build](https://wiki.m17foundation.org/index.php?title=LinHT_Image_Build).

## Hardware

### Base platform
- **SoM**: [CompuLab MCM-iMX93](https://www.compulab.com/products/computer-on-modules/mcm-imx93-nxp-i-mx-93-som-smd-system-on-module/)
- **SoC**: NXP i.MX93 (Cortex-A55 dual-core + Cortex-M33)
- **Architecture**: ARMv8.2-A (Cortex-A55)

### Peripheral support

#### Audio subsystem
- **Codec**: Texas Instruments TLV320AIC3100 (I2C address 0x18 on LPI2C3)
  - Connected via SAI3 (I2S1)
  - MCLK from a dedicated 12 MHz oscillator (ECS-2520MV); the codec is I2S bit/frame clock master
  - Exposed as ALSA card `AUDIO`
  - Codec reset via GPIO
  - Headphone jack detection via GPIO
- **RF I/Q Interface**: SX1255 transceiver
  - Connected via SAI1 (I2S0)
  - Bidirectional I/Q data streaming, exposed as ALSA card `SX1255`
  - SPI control interface via LPSPI3 (`spidev`)

#### Display
- **LCD Controller**: Sitronix ST7735R
  - 128x160 pixel TFT display
  - SPI interface via LPSPI6
  - 270° rotation configured
  - PWM backlight control via TPM3_CH3

#### User interface
- **Keypad**: 5x4 matrix (lines D1-D9), handled by the `matrix-keypad` kernel module
- **Buttons**: PTT (internal/external), side button
- **LEDs**: 2x status LEDs, flashlight
- **PWM**: Keypad backlight via TPM4_CH3

#### RF control
- RF switch control, attenuator (serial interface), PA enable and SX1255 reset via GPIO

#### GNSS
- GNSS receiver on LPUART3 (ENET1 pads)
- GPIOs for reset, wakeup and PPS

#### Storage
- eMMC on the SoM
- Backup SD card connection on the SD2 test points (TP17-TP22), USDHC2 at 3.3V signalling without card detect

#### Communication
- **I2C**: LPI2C3 for audio codec communication
- **SPI**:
  - LPSPI3: SX1255 RF transceiver control
  - LPSPI6: ST7735R display interface
- **UART**: LPUART3 for GNSS
- **GPIO**: Extensive GPIO mapping for user controls and RF management

## Layer structure

```
meta-linht-hardware/
├── conf/
│   ├── layer.conf                        # Layer configuration
│   └── machine/
│       └── mcm-imx93.conf                # Machine definition
├── recipes-bsp/
│   ├── imx-atf/
│   │   ├── imx-atf_%.bbappend            # TF-A: OCRAM window the M33 may execute
│   │   └── files/
│   └── u-boot/
│       ├── u-boot-compulab_%.bbappend    # U-Boot boot order and delay
│       └── files/
├── recipes-core/
│   └── images/
│       └── linht-image.bbappend          # Adds hardware kernel modules to linht-image
├── recipes-kernel/
│   ├── linux/
│   │   ├── linux-compulab_6.%.bbappend   # Kernel recipe append
│   │   └── files/
│   │       ├── custom_defconfig.cfg      # Kernel configuration
│   │       ├── sbc-mcm-imx93.dts         # Device tree source
│   │       └── sbc-mcm-imx93.dtsi        # Device tree include
│   └── matrix-keypad/
│       ├── matrix-keypad-module_0.1.bb   # Keypad kernel module
│       └── files/                        # Module source and Makefile
├── COPYING.GPL-v3                        # License file
└── README.md                             # This file
```

## Machine configuration

The [mcm-imx93.conf](conf/machine/mcm-imx93.conf) machine configuration provides:

- **Bootloader**: U-Boot CompuLab variant
- **Kernel**: Linux 6.x with CompuLab patches
- **Device Tree**: Custom `sbc-mcm-imx93.dtb` (model `LinHT`)
- **Serial Console**: 115200 baud on ttyLP0

### U-Boot

The [u-boot-compulab bbappend](recipes-bsp/u-boot/u-boot-compulab_%.bbappend) shortens the boot:

- `bootdelay=0`. Hold a key on the serial console during power-on to stop autoboot.
- `bootlist=emmc_ul sd_ul`: boot from eMMC, fall back to the backup SD card. The USB scan of the CompuLab default (`sd_ul usb_ul emmc_ul`) is skipped.
- No U-Boot video subsystem (`# CONFIG_VIDEO is not set`). The CompuLab default sets up an LCDIF/LVDS panel that LinHT does not have.
- Boot splash on the ST7735R SPI display (`CONFIG_LINHT_SPLASH`): a small driver initializes the panel over LPSPI6 like the Linux `st7735r` driver and draws [linht-splash.png](recipes-bsp/u-boot/files/linht-splash.png) (160x128, converted to RGB565 at build time by `png2rgb565.py`) before autoboot, then switches the backlight on. The panel reset is not wired to the SoM, so the image stays until psplash takes over the display.
  - LPSPI6 runs at 8 MHz, so the image takes about 50 ms. `fsl_lpspi` takes the bus speed from the controller node's `spi-max-frequency`, not the device's; without it the bus runs at 500 kHz.
  - Patch 0004 fixes CompuLab's `fsl_lpspi` driver, which wrote a TCR command after each FIFO-sized block (8 entries). With the module enabled, TCR takes a TX FIFO entry, so the last data word of the next block was dropped and every transfer over 8 bytes failed with `lpspi_xfer_single: RX Timeout!`. Short panel commands still worked; the gamma tables and the image did not. The driver now enables the module, writes TCR once per transfer and waits until the LPSPI has taken it, as the Linux driver does.
  - The backlight is a PWM on TPM3 channel 3 (`GPIO_IO24`, LCD_PWM), as in Linux, not a GPIO. It is started after the image is drawn, at full brightness with the 50 µs period `linht-menu` uses. U-Boot programs the register values Linux's `pwm-imx-tpm` computes for that period (prescaler 1, MOD = CnV), because Linux takes over a running TPM only if the prescaler matches. `linht-menu`'s sysfs PWM (`424e0000.pwm`, channel 3) then takes the running PWM over. The U-Boot device tree also stops the PMIC node from claiming `GPIO_IO24` for an interrupt the LinHT does not have: if the PMIC driver probed after the splash, it would mux the pad back to GPIO and turn the backlight off.
  - The display runs from +3V3, which the ATtiny PMU enables 1000 ms after the SoM supply (PMU firmware in [LinHT-utils](https://github.com/M17-Project/LinHT-utils/tree/main/pmu)). The driver waits until `CONFIG_LINHT_SPLASH_MIN_BOOT_MS` (1150 ms) after power-on before talking to the panel. With the older 3000 ms PMU delay the panel is still unpowered at that point and the splash stays dark.

- DDR timing with three setpoints (3733, 1866 and 625 MT/s) for the Kingston 2 GB LPDDR4X (SoM EEPROM ddr_info `0xff070018`), the DRAM of all LinHT Rev C units so far. TF-A then reports three DDR rates and imx93-lpm can switch run modes. The 3733 MT/s setpoint keeps the CompuLab values except the controller registers `0x4e300300` to `0x4e300308`, which take the NXP i.MX93 EVK values. With the CompuLab values the controller failed a few minutes after the change to 1866 MT/s. The 1866 and 625 MT/s setpoints are those of the NXP EVK. Other DRAM entries keep the single-setpoint timing. The SPL has about 1.2 kB left below `CONFIG_SPL_MAX_SIZE`.

These are compiled-in defaults. A board with a saved U-Boot environment keeps its stored values until they are changed with `fw_setenv` or reset with `env default -a; saveenv` in U-Boot.

### TF-A

The [imx-atf bbappend](recipes-bsp/imx-atf/imx-atf_%.bbappend) changes the TRDC table of TF-A (`plat/imx/imx93/trdc_config.h`) so that the Cortex-M33 may execute code in `0x204d0000` to `0x204dffff`, the 64 KiB of OCRAM directly below BL31. The stock table gives the M33 read and write access to the whole OCRAM with an access control without the execute right, so an M33 firmware could run code only from its TCMs and an instruction fetch from the OCRAM ended in a bus fault. The A55 has secure-only access to these blocks, so Linux does not use them, and the table of every other domain stays as it was.

## Kernel configuration

The layer appends custom configuration to the CompuLab kernel via [linux-compulab_6.%.bbappend](recipes-kernel/linux/linux-compulab_6.%.bbappend):

### DRM/Graphics support
- DRM core infrastructure with KMS helpers
- TinyDRM framework for simple displays
- ST7735R panel driver support
- MIPI DBI interface support

### Audio support
- TLV320AIC31xx codec driver (CONFIG_SND_SOC_TLV320AIC31XX)
- ALSA SoC simple sound card (CONFIG_SND_SOC_SIMPLE_CARD)

### Peripheral drivers
- i.MX SPI controller (CONFIG_SPI_IMX)
- i.MX TPM PWM driver (CONFIG_PWM_IMX_TPM)
- USB Ethernet gadget support
- Mailbox framework
- Backlight class device support

## Keypad driver

The [matrix-keypad-module](recipes-kernel/matrix-keypad/matrix-keypad-module_0.1.bb) recipe builds an out-of-tree kernel module for the LinHT (C62) keypad, based on the OpenRTX implementation. It binds to the `linht,matrix-keypad` device tree node, scans the key matrix, reads the PTT, external PTT and side buttons, and is loaded automatically at boot.

## Device tree configuration

The custom device tree ([sbc-mcm-imx93.dtsi](recipes-kernel/linux/files/sbc-mcm-imx93.dtsi)) configures:

### Pin multiplexing
- **SAI1**: I2S interface for SX1255 (TX_BCLK, TX_SYNC, TX_DATA, RX_DATA)
- **SAI3**: I2S interface for TLV320AIC3100 (clock slave, no MCLK output)
- **LPSPI3**: SPI for SX1255 control
- **LPSPI6**: SPI for ST7735R display
- **LPI2C3**: I2C for TLV320AIC3100 codec
- **LPUART3**: GNSS UART
- **TPM3/TPM4**: PWM channels for display and keypad backlight
- **GPIO**: User interface elements (keypad, buttons, LEDs), RF control, GNSS control, jack detection

### Audio configuration
```dts
sound0: SX1255 I/Q interface (simple-audio-card, "SX1255")
sound1: TLV320AIC3100 audio codec (simple-audio-card, "AUDIO")
```

The codec MCLK is described as a 12 MHz `fixed-clock` node. 12 MHz is in the TLV320AIC31xx driver's native divider table, so all standard sample rates work without kernel patches. On Rev C the SoM's `SAI3_MCLK` pin is no longer connected to the codec.

### Disabled CompuLab defaults
- **USDHC3**, **LPSPI1**, **LPUART5** and **LPI2C6** are disabled because their pins are reused by LinHT peripherals

### Memory shared with the M33
- **m33-shm** reserves 8 MiB of DDR at `0xa4220000` with `no-map` and `compatible = "linht,m33-shm"`, for M33 firmware that exchanges more data with the A55 than the RPMsg buffers of the CompuLab device tree hold. It starts where `ele-reserved` ends, the last of the reserved regions of `mcm-imx93.dtsi`, and the kernel never maps or allocates it. A driver on the A55 finds the region by its compatible string, so a firmware needs no address of its own in Linux. The receiver of FART, a packet radio for LinHT that will be published later, runs on the M33 and keeps its sample rings and status there.

### Run modes
- **imx93-lpm** is enabled with `soc-supply = <&buck1>` and `ld-mode-enabled`. The i.MX93 BSP has no cpufreq OPP table for the A55, so the A55 clock, VDD_SOC and the DDR rate change together with the run mode, written to `/sys/devices/platform/imx93-lpm/mode`: 0 = overdrive (1.7 GHz, 3733 MT/s), 1 = nominal (1866 MT/s), 2 = low drive (1866 MT/s), 3 = low drive with 625 MT/s. The kernel boots in mode 0. The driver probes only with the three-setpoint DDR timing of the U-Boot section and with the PMIC driver.
- Tested at room temperature on three Rev C units: 30 min in mode 1, 20 min in mode 3 and 700 mode changes with memtester, no errors. USB input power from mode 0 to mode 3 dropped 12 to 14 %. If memory errors or unexplained resets show up in the field, revert the U-Boot patch 0003 and the `&lpm` node and report it.

## Integration instructions

### Adding to build configuration

1. Add layer to `bblayers.conf`:
```bash
BBLAYERS += "/path/to/meta-linht-hardware"
```

2. Set machine in `local.conf`:
```bash
MACHINE = "mcm-imx93"
```

## License

This layer is distributed under the GNU General Public License v3.0. See [COPYING.GPL-v3](COPYING.GPL-v3) for details.
