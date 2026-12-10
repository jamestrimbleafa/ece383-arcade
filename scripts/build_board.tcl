set_param general.maxThreads 2
set root [file normalize [file join [file dirname [info script]] ..]]
set inputs $root
file mkdir $root/build
cd $root/build
if {![file exists project/n64_arcade.xpr]} {source $root/scripts/create_mig.tcl}
open_project project/n64_arcade.xpr
# Vivado persists source additions in the project. Keep generated MIG products,
# but remove the previous run's user sources before adding the frozen snapshot.
foreach f [get_files] {
 if {[string first "$root/build/project/" [file normalize $f]] != 0} {remove_files $f}
}
set_property XPM_LIBRARIES {XPM_MEMORY XPM_FIFO XPM_CDC} [current_project]
source $inputs/board_sources.tcl
add_files -norecurse $rtl_files
set_property file_type SystemVerilog [get_files $rtl_files]
foreach f [glob $inputs/core/*.vhd] {read_vhdl -vhdl2008 $f}
read_vhdl -vhdl2008 $inputs/rtl/n64_board_core.vhd
add_files -norecurse [list $inputs/rtl/menu.hex $inputs/rtl/firmware.hex]
set_property file_type {Memory Initialization Files} [get_files *.hex]
add_files -fileset constrs_1 [list $inputs/rtl/nexys_video.xdc $inputs/rtl/audio.xdc]
set_property top n64_arcade_top [current_fileset]
set_property verilog_define {SYNTHESIS} [current_fileset]
update_compile_order -fileset sources_1
set_property generate_synth_checkpoint false [get_files *arcade_ddr3.xci]
synth_design -top n64_arcade_top -part xc7a200tsbg484-1 -flatten_hierarchy rebuilt -directive PerformanceOptimized
write_checkpoint -force board_synth.dcp
report_utilization -file board_synth_utilization.rpt
report_timing_summary -file board_synth_timing.rpt
report_timing -max_paths 30 -nworst 2 -file board_synth_paths.rpt
opt_design
set incremental [file exists $inputs/incremental_reference.dcp]
if {$incremental} {
 read_checkpoint -incremental -directive TimingClosure $inputs/incremental_reference.dcp
}
# TimingClosure overrides these directives when incremental reuse is active.
# Keep Explore explicit so a rejected incremental reference also gets the
# intended timing effort instead of silently falling back to Default.
place_design -directive Explore
if {$incremental} {report_incremental_reuse -file board_incremental_reuse.rpt}
write_checkpoint -force board_placed.dcp
report_timing_summary -file board_placed_timing.rpt
source $inputs/scripts/opt_cpu_fanout.tcl
phys_opt_design -directive AggressiveExplore
route_design -directive Explore
write_checkpoint -force board_pre_postroute_opt.dcp
report_timing_summary -file board_pre_postroute_opt_timing.rpt
set routed_setup [get_timing_paths -delay_type max -max_paths 1]
if {[llength $routed_setup] && [get_property SLACK $routed_setup]<0} {
 phys_opt_design -directive AggressiveExplore
}
report_timing_summary -file board_timing.rpt -report_unconstrained
report_timing -max_paths 30 -nworst 2 -file board_routed_paths.rpt
report_drc -file board_drc.rpt
report_bus_skew -file board_bus_skew.rpt
report_clock_interaction -file board_clock_interaction.rpt
report_cdc -details -file board_cdc.rpt
report_io -file board_io.rpt
write_checkpoint -force board_routed.dcp
# Never emit a package with violated setup/hold or error-level DRC.
set setup [get_timing_paths -delay_type max -max_paths 1]
set hold [get_timing_paths -delay_type min -max_paths 1]
if {![llength $setup] || ![llength $hold]} {error "Missing timing paths"}
if {[get_property SLACK $setup]<0 || [get_property SLACK $hold]<0} {error "Timing did not close"}
set_property BITSTREAM.GENERAL.COMPRESS FALSE [current_design]
write_bitstream -force N64_Arcade.bit
puts "N64_BOARD_BUILD_COMPLETE"
