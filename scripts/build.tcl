set_param general.maxThreads 2
set root [file normalize [file join [file dirname [info script]] ..]]
cd $root/build
open_project project/snes_arcade.xpr
source sources.tcl
set old_serializer [get_files -quiet */upstream/snestang/src/hdmi2/serializer.sv]
if {[llength $old_serializer]} {remove_files $old_serializer}
add_files -norecurse $rtl_files
set_property file_type SystemVerilog [get_files $rtl_files]
set_property include_dirs [list $root/upstream/snestang/src $root/upstream/snestang/src/65C816 $root/upstream/snestang/src/spc700] [get_filesets sources_1]
add_files -norecurse [list $root/rtl/menu.hex $root/rtl/firmware.hex]
set_property file_type {Memory Initialization Files} [get_files *.hex]
add_files -fileset constrs_1 [list $root/rtl/nexys_video.xdc $root/rtl/audio.xdc]
set_property top snes_arcade_top [current_fileset]
set_property verilog_define {SYNTHESIS} [current_fileset]
update_compile_order -fileset sources_1
set_property generate_synth_checkpoint false [get_files *arcade_ddr3.xci]
synth_design -top snes_arcade_top -part xc7a200tsbg484-1 -flatten_hierarchy rebuilt
write_checkpoint -force synth.dcp
report_utilization -file synth_utilization.rpt
close_project
source $root/scripts/implement.tcl
