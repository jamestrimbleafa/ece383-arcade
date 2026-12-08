set_param general.maxThreads 2
set root [file normalize [file join [file dirname [info script]] ..]]
create_project snes_arcade $root/build/project -part xc7a200tsbg484-1 -force
set_property target_language Verilog [current_project]
create_ip -name mig_7series -vendor xilinx.com -library ip -module_name arcade_ddr3
set_property CONFIG.XML_INPUT_FILE $root/rtl/mig.prj [get_ips arcade_ddr3]
generate_target all [get_ips arcade_ddr3]
close_project
exit
