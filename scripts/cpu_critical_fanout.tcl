# Select physical replication candidates from current CPU data paths rather
# than unstable synthesis-generated names. Call before unrouting a checkpoint
# to retain the measured critical-path ordering. Replication itself must run
# after unrouting and before routing, as required by phys_opt_design.
proc n64_cpu_critical_fanout_targets {} {
 set counts [dict create]
 set loads_by_name [dict create]
 set objects_by_name [dict create]
 foreach path [get_timing_paths -group r93 -max_paths 40 -nworst 2] {
  foreach net [get_nets -quiet -of_objects $path] {
   set driver [get_pins -quiet -leaf -of_objects $net -filter {DIRECTION == OUT}]
   if {[llength $driver] != 1} {continue}
   set cell [get_cells -quiet -of_objects $driver]
   if {![llength $cell]} {continue}
   set ref [get_property REF_NAME $cell]
   if {![regexp {^(LUT[1-6]|FD[A-Z]+)$} $ref]} {continue}
    set name [get_property NAME $net]
    if {![string match "core/core/icpu/*" $name]} {continue}
    set loads [llength [get_pins -quiet -leaf -of_objects $net -filter {DIRECTION == IN}]]
    if {$loads < 16} {continue}
    dict incr counts $name
    dict set loads_by_name $name $loads
    dict set objects_by_name $name $net
  }
 }
 set ranked {}
 dict for {name count} $counts {lappend ranked [list $count $name]}
 set selected {}
 set seen_drivers [dict create]
 foreach item [lrange [lsort -integer -decreasing -index 0 $ranked] 0 23] {
  lassign $item count name
  set net [dict get $objects_by_name $name]
  set driver_name [get_property NAME [get_pins -quiet -leaf -of_objects $net -filter {DIRECTION == OUT}]]
  # A net can appear through multiple hierarchical aliases in timing paths.
  if {[dict exists $seen_drivers $driver_name]} {continue}
  dict set seen_drivers $driver_name 1
  puts "N64_CPU_CRITICAL_FANOUT $name loads=[dict get $loads_by_name $name] paths=$count"
  lappend selected $net
 }
 puts "N64_CPU_CRITICAL_FANOUT_COUNT [llength $selected]"
 return $selected
}
