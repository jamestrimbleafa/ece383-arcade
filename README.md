# NES for the ECE383 arcade / Nexys Video

Standalone Artix-7 port of [NEStang](https://github.com/nand2mario/nestang), pinned
to v0.12, commit `869140ca36953e6f0395de357a86c90823f84585`.
NEStang includes the MiSTer NES core and its cartridge mappers. Board support
reuses the ECE383 SNESTang port: DDR3/AXI bridge, cartridge cache, clocks, HDMI
serializer, SD power and SPI initialization, PicoRV32 firmware RAM, controller
polling, and onboard controls. The upstream checkout is unmodified; local
replacements are in `rtl/`. Preserve GPL-3.0 and corresponding source when
distributing this derivative. No commercial ROM is included.

## Operation

`NES_Arcade.bit` contains the menu firmware and an original diagnostic ROM. It
boots without an SD card into a blue screen drawn by the NES 6502 and PPU HDL.
A turns it green; B turns it red. This is actual console execution, not a static
HDMI test pattern.

Insert a FAT-formatted microSD card, press **Select+Start**, select **Load ROM
from SD card**, open `NES`, then select a `.nes` file. Use Up/Down to navigate
and A or B to confirm. The adjacent SNES directory is harmless.

Player 1 NES latch/clock/data use JA1/JA2/JA3 (AB22/AB21/AB20); player 2 uses
JA7/JA8/JA9 (Y21/AA21/AA20). Signals are LVCMOS33 with input pull-ups. NES A, B,
Select, Start and D-pad retain their functions. The onboard directional buttons
also supply player 1 D-pad. Center supplies A/B/Start/Select with SW2:SW1 set to
00/01/10/11. With switches at 10, briefly press Center+Up to toggle the menu.
Optional USB UART at 115200 baud supports menu keys m, w/s, a/d, e; no extra
USB connection is required for normal use.

## Audio output selection

**SW0 off (0): analog stereo line-out (green jack). SW0 on (1): HDMI audio.**
The unselected output receives silence. Switching works during gameplay without
resetting the console. SW2:SW1 selects Center = A/B/Start/Select (00/01/10/11);
SW0 no longer participates in the Center-button selector.

The ADAU1761 receives a 12 MHz MCLK and is initialized over I2C at address 0x3B.
Its PLL is programmed for 49.152 MHz and polled for lock before enabling the
core. It generates 64-bit stereo I2S frames at 48 kHz. The FPGA supplies signed
16-bit samples padded to 32-bit slots; both channels are latched together, and
output selection takes effect on a stereo-frame boundary for analog playback.
The line outputs run at 0 dB with pop suppression enabled; headphones are unused.
NACKs/timeouts retry initialization while audio stays muted. HDMI operation and
game execution do not depend on codec initialization succeeding.

The new audio path passes simulation for codec initialization and PLL polling,
I2C retry/timeout, stereo I2S ordering, switching and reset mute, coherent sample
transfer, and both actual HDMI video modules. The user tested the rebuilt consoles through the local arcade server and
reported that they look good. Detailed listening/fidelity measurements have
not been recorded. The
codec and HDMI sample clocks differ slightly; the latest-sample transfer may
occasionally repeat or skip a sample. Audio fidelity has not been characterized.

## Architecture and scope

The NES core runs from a 21.428571 MHz master clock (approximately 0.23% below
NTSC), with 720p60 HDMI output and NES pixel aspect scaling. CPU and PPU have
independent 4 KiB ROM caches sharing the proven SNES DDR3 mailbox. A cache miss
pauses the full NES core. Writable CPU, nametable, CHR and cartridge RAM use
block RAM, cleared on each load. The firmware stays on a free-running clock.
The video framebuffer crosses into the independent HDMI clock domain.

The loader accepts ordinary iNES and compatible NES 2.0 headers, up to 2 MiB
PRG and 1 MiB CHR. Declared RAM banks are limited to 256 KiB. Trainers, extended
size/mapper encodings and VS/PlayChoice variants are rejected. Mapper support
comes from pinned NEStang; compatibility across all games is not claimed.
FDS, NSF, mapper EEPROM, persistent SD saves, PAL timing and color-emphasis
fidelity are not implemented in this port. RAM saves are lost on reload or
power-off. DDR stalls can affect execution speed and audio timing.

Development validation so far: actual diagnostic CPU/PPU execution through
variable DDR response delays; A/B color transitions; compiled PicoRV32 firmware
boot and all 24,592 diagnostic bytes with loader backpressure. Super Mario Bros. 3 also ran for 120 simulated frames and rendered its opening
curtain with intact sprites through the MMC3 mapper and variable DDR delays.
The previous HDMI-only routed build meets setup/hold timing: WNS 0.913 ns, WHS 0.026 ns,
zero failing endpoints, zero unconstrained internal endpoints, and zero DRC
errors. DRC reset/control warnings and structural CDC findings remain; the
DDR mailbox holds payloads stable through synchronized request/acknowledgement.
The previous HDMI-only bitstream was loaded into Nexys Video SRAM with OpenFPGALoader, and a fresh
HDMI capture verified a clear 720p diagnostic executing on the NES core.
The USB capture stream needed reopening after programming to clear a duplicated
image. The user subsequently loaded Super Mario Bros. 3, and a fresh HDMI
capture verified its clear title screen; that capture is the arcade menu cover.
Onboard input and audio checks remain pending; no NES controller is connected.
Extended gameplay and broad mapper compatibility are not yet verified.

The SW0 audio-selection build meets setup/hold timing: WNS 0.869 ns and
WHS 0.012 ns, zero failing endpoints, zero unconstrained internal endpoints,
and zero DRC errors. The codec MCLK is 12 MHz; the audio sample buses meet
their 10 ns delay/skew limits, and the audio output takes 7.127 ns against 20 ns.
Warnings and structural CDC findings remain in the reports.

## Rebuild

Vivado 2024.2 and the RISC-V compiler bundled with Vitis 2024.2 were used.
Only one hardware build should run at a time; Tcl limits it to two threads.

1. Initialize the pinned `upstream/nestang` submodule and create `build/`.
2. Run `python3 scripts/make_diagnostic.py` and `python3 scripts/generate_top.py`.
3. Compile firmware:

   ```sh
   make -C firmware RISCV=/path/to/riscv64-unknown-elf \
     CFLAGS='-Wall -Os -mabi=ilp32 -march=rv32i -ffreestanding -ffunction-sections -fdata-sections' \
     LFLAGS='-mabi=ilp32 -march=rv32i -Wl,--build-id=none,--gc-sections,-Bstatic,-T,baremetal.ld -nostdlib'
   ```

4. Run `python3 scripts/configure_build.py`.
5. Run Vivado batch with `scripts/create_mig.tcl`, then `scripts/build.tcl`.
6. Review `build/timing.rpt`, `build/drc.rpt` and `build/cdc.rpt` before using
   `build/NES_Arcade.bit`.

The firmware ELF becomes initialized BRAM during synthesis. This is PicoRV32,
not MicroBlaze; `ELFintoBIT.tcl` does not apply. The generated `.bit` contains
the complete firmware and original diagnostic. Deliverables default to the
working directory where packaging began, not Downloads.

`python3 scripts/prepare_sim.py` generates a Verilator full-core bench.
`scripts/run_firmware_test.py` runs the compiled firmware with Vivado Simulator.
The optional game simulation accepts ROM/SIZE/FRAMES plusargs; keep private ROM
fixtures outside this source tree. Build products and logs belong in `build/`.

## References and licensing

- [NEStang v0.12](https://github.com/nand2mario/nestang/tree/v0.12)
- [Reusable ECE383 SNES board port](https://github.com/jimmitt/ece383-arcade/tree/1a8c83b646c19fb54d7a7a80729d8afa79bcc64f)
- [Canonical arcade JA pin map](https://github.com/USAFA-ECE/ece383-arcade/blob/main/design/README.md#ja-pin-map)
- [Digilent Nexys Video reference manual](https://digilent.com/reference/programmable-logic/nexys-video/reference-manual)

New integration RTL/scripts are GPL-3.0. Diagnostic machine code is CC0; its
font is derived from the upstream GPL menu font. Upstream files retain their
original notices and licenses.
