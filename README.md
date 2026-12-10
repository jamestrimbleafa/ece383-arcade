# MiSTer N64 port for Nexys Video — test95 source

Corresponding HDL, constraints, embedded firmware and build scripts for
`N64_Arcade_Test95.bit` (SHA256
`ed61b40eff0977f95bc6fa218718b46e4efa6365dde2553b6ce66de1be56e301`).
This source branch is separate from the arcade package PR. No PIF boot ROM or
commercial game ROM is included.

## Hardware and operation

Target: Digilent Nexys Video, xc7a200tsbg484-1. Canonical ECE383 JA controller
pins support two players. Joystick maps to analog +/-80; A/B/Start retain their
functions; Select is Z. B+direction sends C buttons and suppresses B/stick.
Select+Start opens the ROM menu. N64 L/R and D-pad are not mapped. Board
center selects A/B/Start/Select using SW2:SW1 = 00/01/10/11.
SW0 off selects analog line out; on selects HDMI audio.

Use a FAT SD card with `/N64`, `.z64/.v64/.n64` games, and 1984-byte
`/N64/boot.rom` (NTSC) or `/N64/boot1.rom` (PAL), supplied separately.
Save memory is volatile. Video is 720p60; interlaced fields are bob-deinterlaced,
PAL is converted to 60 Hz, and a single field buffer may tear.

The host/graphics, CPU and doubled core clocks are 59.375, 89.0625 and
118.75 MHz: 5% below original rates. HDMI, VI, codec and DDR reference clocks
are unchanged. Controller/menu constants remain referenced to 62.5 MHz,
so their intervals are 5.263% longer. UART divider is 515 for 115200 baud.

## Build from source

Install Vivado/Vitis 2024.2. Run from this directory:

```sh
make -C firmware
python3 scripts/firmware_hex.py
vivado -mode batch -source scripts/build_board.tcl
```

The firmware Makefile defaults to the Vitis RISC-V toolchain under
`/tools/Xilinx/Vitis/2024.2`; override `RISCV=/path/to/riscv64-unknown-elf`
if needed. It builds RV32I/ILP32 at -O2. The 128 KiB firmware BRAM image
contains the menu and SD loader; no separate MicroBlaze ELF injection is used.
The firmware occupies 47,128 binary bytes, with BSS/stack in the remaining RAM.

Vivado creates the MIG from `rtl/mig.prj`, then synthesizes the 79 VHDL core
files, board RTL and bundled dependencies. The script keeps reports under
`build/` and refuses to emit a bitstream if setup/hold timing fails.
Placement is not deterministic: a fresh implementation must pass its own
routing, timing, DRC, CDC, pin and SD checks before use.

The distributed bitstream used a preserved routed full-speed layout, changed
the core MMCM multiplier 7.5 to 7.125, and patched one UART instruction from
0x21f00713 to 0x20300713. This source tree expresses those same changes directly
in `rtl/n64_clocks.sv` and `rtl/firmware.hex`; all other RTL/core/vendor files
match the frozen inputs. It does not promise a byte-identical or timing-passing
fresh route. Routed checkpoint caches are not included here.

## Evidence and limitations

The distributed layout passes setup (+0.097 ns), hold (+0.012 ns), pulse width,
bus skew and routing checks; all 96 implemented pins match the constraints.
It retains 422 DRC warnings and existing CDC findings. Full-speed timing did
not close. The user confirmed the N64 menu appears on the physical board and
subsequently reported that the game seems to work. Complete controls, both
audio routes and extended gameplay stability are not yet confirmed.

## Source and licensing

Core: https://github.com/MiSTer-devel/N64_MiSTer at
5725381706e0710c1eb6d38b46f6675fc05a12ce, GPL-3.0.
`upstream-revisions.json` pins the ROM metadata database, NEStang and SNESTang
sources used for the loader, PicoRV32, UART, menu and HDMI encoder.
The core includes Xilinx RAM wrappers and port-specific alpha-combiner,
instruction-TLB, texture-index and fetch/cache-address optimizations.
Board integration and firmware changes in this tree are provided under GPL-3.0;
retain the upstream copyright/license notices and the texts under `licenses/`.
PicoRV32 and FatFs retain their embedded permissive notices.
AMD primitives and generated MIG require the separately installed Vivado tools.
