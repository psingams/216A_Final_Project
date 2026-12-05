# Cadence Genus Stylus Common UI: optimized Project_Top synthesis.
# Run in a FRESH Genus process:
#   genus -no_gui -files synth_opt.tcl -log optimized.log

set script_dir [file dirname [file normalize [info script]]]
source [file join $script_dir setup.tcl]
source [file join $script_dir common.tcl]

# Uses RTL_OPTIMIZED when provided; otherwise uses the same RTL as baseline.
# This is a complete synthesis run, independent of the baseline database.
load_project optimized

set_db / .syn_generic_effort high
set_db / .syn_map_effort high
set_db / .syn_opt_effort high
set_db / .leakage_power_effort high

syn_generic
syn_map
syn_opt

# Save reports before the additional pass so its effect can be inspected.
report_qor > [file join $::report_dir before_incremental_qor.rpt]
report_area -depth 2 > [file join $::report_dir before_incremental_area.rpt]
for {set pass 0} {$pass < $OPT_INCREMENTAL_PASSES} {incr pass} {
    syn_opt -incremental
}

write_results
exit
