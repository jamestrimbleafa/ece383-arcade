# Derive targets from the current CPU paths; synthesized names vary after RTL
# changes. Run only after placement and before route_design.
source [file join [file dirname [info script]] cpu_critical_fanout.tcl]
set selected {}
set worst [get_timing_paths -group r93 -max_paths 1]
if {[llength $worst] && [get_property SLACK $worst] < 0} {
 set selected [n64_cpu_critical_fanout_targets]
}
if {[llength $selected]} {
 phys_opt_design -force_replication_on_nets $selected
} else {
 puts "N64_CPU_FANOUT_SKIPPED: CPU estimate meets timing or has no eligible drivers"
}
