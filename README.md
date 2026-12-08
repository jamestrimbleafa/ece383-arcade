# SNES for the ECE383 arcade / Nexys Video

Standalone Artix-7 port of [SNESTang](https://github.com/nand2mario/snestang),
which derives from srg320/gyurco's SNES FPGA implementation. Pinned upstream:
`58bb70aba31eb3055aceba910dc1d5c407da853b` (v0.9). The upstream checkout is
unmodified. Board-specific replacements live in `rtl/`; reproducible generators
live in `scripts/`. Preserve the upstream GPL-3.0 license and source when
distributing this derived implementation.

## Operation

The bitstream includes the PicoRV32 menu firmware and an original SNES diagnostic
ROM. No debugger, external boot firmware, or commercial game ROM is needed.
After a short startup message, the diagnostic executes on the actual 65C816 and
PPU HDL. It draws text on a blue background; SNES A turns it green and B red.

NES player 1 is on JA1/JA2/JA3 (latch/clock/data), player 2 on JA7/JA8/JA9.
NES A maps to SNES A, NES B to SNES B. D-pad, Select, and Start retain their
functions. SNES X/Y/L/R remain released. Press **Select+Start** to toggle the
menu. Use Up/Down and A or B to select a ROM or rerun the diagnostic.

The onboard directional buttons also supply player 1 D-pad input. Center is
A/B/Start/Select for SW1:SW0 = 00/01/10/11, respectively.
With switches at `10`, press Center+Up briefly to toggle the menu.
The separate USB UART port also supports menu controls at 115200 baud: `m`
toggles the menu, `w`/`s` move Up/Down, `a`/`d` change pages, and `e` confirms.
Serial keys navigate menus only; gameplay uses physical controller/buttons.

For ROM selection, insert a FAT-formatted microSD card into the Nexys Video.
Choose **Load ROM from SD card**, then open `SNES` to select a `.sfc` or `.smc` file.
An adjacent `NES` folder is harmless; this bitstream runs SNES software only.
The FPGA powers the card slot and initializes SPI at approximately 335kHz before
switching to 5.36MHz transfers. The current port is NTSC, with 720p60 HDMI output.
Cartridge storage uses the onboard DDR3 through a 4KB cache; console work RAM,
VRAM, audio RAM, save RAM, and firmware use block RAM.

## Scope and validation

This first port targets standard cartridges up to 8MiB and save RAM up to 128KiB.
Enhancement-chip cartridges are rejected by the loader; DSP/GSU/SA-1/CX4 and
other special-chip game support is not claimed. No commercial ROM is included.
The upstream scaler samples 256-wide video; full high-resolution/interlaced and
PAL fidelity are not claimed. DDR cache misses pause the console, so timing and
performance across games remain to be characterized.

Validation performed during development covered all 256 NES button combinations, embedded
firmware boot and every diagnostic-loader byte with backpressure, cartridge-cache
byte lanes/collisions and independent AXI stalls, and actual diagnostic execution
on the SNES CPU/PPU, including variable cartridge-response delays. A cache
refill keeps the CPU paused for an extra cycle so its ROM input register settles.
The console clock stops on a cache miss, including graphics timing and sprite
processing. External-memory input registers retain a free-running clock to
settle the fetched data before execution resumes.
Build reports stay under `build/`. Commercial-ROM test fixtures and captures are not part of this source branch.
The routed build meets setup/hold timing (WNS 0.913 ns, WHS 0.008 ns), with
zero failing endpoints and zero DRC errors. Warnings remain in the reports.
SD-card browsing and loading the original diagnostic have been verified on the
board, as have onboard A/B input and the corresponding green/red screens.
Super Mario World loaded from SD and ran its title animation through multiple
jumps and Yoshi scenes for more than two minutes in HDMI captures. HDMI audio
contains a non-silent signal; audio fidelity has not been evaluated. A physical
NES controller, extended interactive gameplay, and save persistence remain
unverified. Enhancement-chip games, including Yoshi’s Island, are unsupported.

## Rebuild

Tools used: Vivado 2024.2 and the RISC-V GNU compiler bundled with Vitis 2024.2.
Only run one hardware build at a time; the Tcl limits Vivado to two threads.

1. Run `git submodule update --init` to obtain the pinned SNESTang source,
   then `mkdir -p build`.
2. Run `python3 scripts/prepare_port.py`, `python3 scripts/make_diagnostic.py`,
   and `python3 scripts/prepare_firmware.py`.
3. Build the menu firmware (set `RISCV` to your compiler prefix):

   ```sh
   make -C firmware RISCV=/path/to/riscv64-unknown-elf \
     CFLAGS='-Wall -Os -mabi=ilp32 -march=rv32i -ffreestanding -ffunction-sections -fdata-sections' \
     LFLAGS='-mabi=ilp32 -march=rv32i -Wl,--build-id=none,--gc-sections,-Bstatic,-T,baremetal.ld -nostdlib'
   ```
4. Run Vivado batch with `scripts/create_mig.tcl` once to create the board DDR3 IP.
5. Run `python3 scripts/generate_top.py` and `python3 scripts/configure_build.py`.
6. Run Vivado batch with `scripts/build.tcl`. Review timing/DRC reports.

The firmware ELF is converted to an initialized BRAM image during synthesis.
This is a PicoRV32 design, not MicroBlaze, so the MicroBlaze-specific
`ELFintoBIT.tcl`/MMI workflow is not applicable. The final `.bit` contains the
complete firmware and diagnostic. Outputs default to the directory where the
packaging task began, not Downloads.

## Primary references

- [SNESTang design](https://github.com/nand2mario/snestang/blob/v0.9/doc/design.md)
- [Nexys Video reference manual](https://digilent.com/reference/programmable-logic/nexys-video/reference-manual)
- [Arcade JA pin map](https://github.com/USAFA-ECE/ece383-arcade/blob/main/design/README.md#ja-pin-map)
- [Digilent master XDC](https://github.com/Digilent/digilent-xdc/blob/master/Nexys-Video-Master.xdc)

The new diagnostic machine code is CC0; its font is derived from the SNESTang
font under the upstream license. New integration RTL/scripts are GPL-3.0.
