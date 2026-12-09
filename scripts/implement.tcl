set_param general.maxThreads 2
set root [file normalize [file join [file dirname [info script]] ..]]
cd $root/build
open_checkpoint synth.dcp
# Explicit launching clock is required for datapath-only output constraints.
set_max_delay -datapath_only 20 -from [get_clocks sys_clk] -to [get_ports {ac_dac_sdata scl sda}]
# Check actual synthesized TMDS connectivity: all four lanes must be driven by
# the hardware serializers, including the forwarded clock lane.
set f [open hdmi_netlist_check.rpt w]
foreach name {tmds_d_p[0] tmds_d_p[1] tmds_d_p[2] tmds_clk_p} {
    set drivers [get_cells -quiet -of_objects [all_fanin -flat -levels 4 -to [get_ports $name]] -filter {REF_NAME == OSERDESE2}]
    puts $f "$name : $drivers"
    if {[llength $drivers] == 0} {close $f; error "No serializer driving $name"}
}
close $f
# The audio divider is an actual clock, not a clock-enable.
create_generated_clock -name audio_clk -source [get_pins clocks/hbuf/O] -divide_by 1546 [get_pins video/clk_audio_reg/Q]
# Bundled request payload is held until acknowledgement, after two control syncs.
foreach pattern {{.*memory/req_(addr|data|write)_reg.*} {.*bridge/response_reg.*} {.*memory/(cr|pr)_reg.*}} {
    if {![llength [get_cells -hier -regexp $pattern]]} {error "Missing NES mailbox timing endpoint: $pattern"}
}
set_max_delay -datapath_only 20 -from [get_cells -hier -regexp {.*memory/req_(addr|data|write)_reg.*}] -to [get_cells -hier -filter {NAME =~ *bridge* && IS_SEQUENTIAL}]
set_max_delay -datapath_only 40 -from [get_cells -hier -regexp {.*bridge/response_reg.*}] -to [get_cells -hier -regexp {.*memory/(cr|pr)_reg.*}]
# Firmware BRAM inference disables cascades to avoid REQP-1962.
opt_design -retarget -propconst -sweep -remap
report_drc -file preplace_drc.rpt
place_design
phys_opt_design
route_design
write_checkpoint -force routed.dcp
report_timing_summary -report_unconstrained -file timing.rpt
report_clock_interaction -file clock_interaction.rpt
report_cdc -details -file cdc.rpt
report_io -file io.rpt
report_bus_skew -file audio_bus_skew.rpt
report_timing -from [get_clocks sys_clk] -to [get_ports {ac_dac_sdata scl sda}] -max_paths 8 -file audio_output_timing.rpt
report_timing -from [get_cells -hier -regexp {.*(samples|nes_samples)/held_reg.*}] -to [get_cells -hier -regexp {.*(samples|nes_samples)/sample_out_reg.*}] -max_paths 8 -file audio_mailbox_timing.rpt
set f [open audio_clock_check.rpt w]
set codec_clock [get_clocks -of_objects [get_pins clocks/codecbuf/O]]
puts $f "Codec MCLK: $codec_clock period [get_property PERIOD $codec_clock] ns"
close $f
if {abs([get_property PERIOD $codec_clock] - 83.333) > 0.01} {error "Codec MCLK is not 12 MHz"}
report_drc -file drc.rpt
report_utilization -file utilization.rpt
set setup [get_timing_paths -delay_type max -max_paths 1]
set hold [get_timing_paths -delay_type min -max_paths 1]
if {[llength $setup] && [get_property SLACK $setup] < 0} {error "Setup timing failed; inspect timing.rpt"}
if {[llength $hold] && [get_property SLACK $hold] < 0} {error "Hold timing failed; inspect timing.rpt"}
write_bitstream -force NES_Arcade.bit
exit
