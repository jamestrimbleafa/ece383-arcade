# Codec is the I2S clock master. BCLK/LRCLK are sampled by synchronizers,
# not used as FPGA clocks. 48 kHz * 64 bits gives >=162 ns half-bit period;
# synchronizer/edge detection costs <=40 ns, output routing budget is 20 ns.
set_false_path -from [get_ports {ac_bclk ac_lrclk scl sda}] -to [get_cells -hier -filter {ASYNC_REG == TRUE}]
set_max_delay -datapath_only 20 -from [get_clocks sys_clk] -to [get_ports {ac_dac_sdata scl sda}]
set_property PULLUP true [get_ports {scl sda}]
# Audio mailboxes hold the payload through a two-flop request and ack round trip.
# Bound bundled-data skew even across the existing asynchronous video clock groups.
set_false_path -to [get_cells -hier -regexp {.*(samples|nes_samples)/(req_sync|ack_sync)_reg\[0\]}]
set_max_delay -datapath_only 10 -from [get_cells -hier -regexp {.*(samples|nes_samples)/held_reg.*}] -to [get_cells -hier -regexp {.*(samples|nes_samples)/sample_out_reg.*}]
set_bus_skew 10 -from [get_cells -hier -regexp {.*(samples|nes_samples)/held_reg.*}] -to [get_cells -hier -regexp {.*(samples|nes_samples)/sample_out_reg.*}]
# Reset asserts asynchronously and deasserts through local two-stage reset pipes.
set_false_path -to [get_pins -hier -regexp {.*(samples|nes_samples)/(src_reset|dst_reset)_reg.*/CLR}]
# Preserve the existing asynchronous video exceptions except for the new
# sample mailbox. A blanket clock group would override its maximum delay.
set core_clock [get_clocks -of_objects [get_pins clocks/mbuf/O]]
set video_clocks [get_clocks -of_objects [get_pins {clocks/hbuf/O clocks/h5buf/O}]]
set core_regs [filter [all_registers -clock $core_clock] {NAME !~ video/nes_samples/*}]
set video_regs [filter [all_registers -clock $video_clocks] {NAME !~ video/nes_samples/*}]
set_false_path -from $core_clock -to $video_regs
set_false_path -from $video_clocks -to $core_regs
