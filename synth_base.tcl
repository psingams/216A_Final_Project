# Cadence Genus Stylus Common UI: baseline Project_Top synthesis.
# Run in a FRESH Genus process:
#   genus -no_gui -files synth_base.tcl -log baseline.log

set script_dir [file dirname [file normalize [info script]]]
source [file join $script_dir setup.tcl]
source [file join $script_dir common.tcl]

load_project baseline

# A normal baseline, including the standard mapped optimization stage.
set_db / .syn_generic_effort medium
set_db / .syn_map_effort medium
set_db / .syn_opt_effort medium
set_db / .leakage_power_effort medium

syn_generic
syn_map
syn_opt

write_results
exit
