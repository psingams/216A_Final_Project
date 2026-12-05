################################################################################
# CADENCE GENUS COMMON UI: BASELINE SYNTHESIS OF Project_Top
# Place this script beside the synthesizable Verilog files. No helpers required.
################################################################################

set SCRIPT_DIR [file dirname [file normalize [info script]]]
cd $SCRIPT_DIR
set DESIGN_NAME Project_Top
set REPORT_DIR [file join $SCRIPT_DIR reports_base]
set OUTPUT_DIR [file join $SCRIPT_DIR outputs_base]
file mkdir $REPORT_DIR $OUTPUT_DIR

#------------------------------------------------------------------------------
# 1. Technology Library: single SS corner, shared by both default runs
#------------------------------------------------------------------------------
set LIB_PATH /w/apps4/Synopsys/TSMC/CAD_TSMC-16-ADFP-FFC_Muse/Executable_Package/Collaterals/IP/stdcell/N16ADFP_StdCell/NLDM
set LIB_SLOW [file join $LIB_PATH N16ADFP_StdCellss0p72v125c.lib]
set LIB_FAST [file join $LIB_PATH N16ADFP_StdCellff0p88vm40c.lib]
set LIB_TYPICAL [file join $LIB_PATH N16ADFP_StdCelltt0p8v25c.lib]
set SELECTED_LIB $LIB_TYPICAL
set CORNER_NOTE "TT, 0.80 V, 25 C"
# FF is available for a separate corner run; it is not an MMMC view here.
if {![file isfile $SELECTED_LIB]} {error "Library not found: $SELECTED_LIB"}
# This PDK needs sequential phase mapping for async preset/reset compatibility.
# MAP-2 in the supplied log identifies an ALU bit requiring an async preset.
# Must be set BEFORE loading the library; rerun in a fresh Genus process.
set_db lbr_seq_in_out_phase_opto true
set_db init_lib_search_path $LIB_PATH
set_db library [list $SELECTED_LIB]

#------------------------------------------------------------------------------
# 2. Read Verilog-2001 from this directory and elaborate
#------------------------------------------------------------------------------
# Exact synthesizable filenames from your directory listing.
# The top-level module Project_Top is defined in Project_Top.v.
set RTL_FILES {
    Project_Top.v
    dispatcher.v
    fifo.v
    full_adder_64.v
    Lab2_ALU.v
    power_controller.v
    reg_file.v
    response_selector.v
}
# Optional fallback: clear RTL_FILES above to select *.v automatically.
if {[llength $RTL_FILES] == 0} {
    foreach source [lsort [glob -nocomplain -directory $SCRIPT_DIR *.v]] {
        set name [file tail $source]
        if {![regexp -nocase {(^tb[_\.]|_tb\.v$|^test[_\.]|_test\.v$|testbench)} $name]} {
            lappend RTL_FILES $source
        }
    }
}
if {[llength $RTL_FILES] == 0} {error "No synthesizable Verilog sources selected."}
foreach source $RTL_FILES {
    if {![file isfile $source]} {
        error "RTL file not found: $source"
    }
}
set_db init_hdl_search_path [list $SCRIPT_DIR]
set_db auto_ungroup none
read_hdl -language v2001 $RTL_FILES
elaborate $DESIGN_NAME
current_design $DESIGN_NAME
check_design -all

#------------------------------------------------------------------------------
# 3. Clock and I/O Constraints: explicitly use ps and fF
#------------------------------------------------------------------------------
set_time_unit -picoseconds
set_load_unit -femtofarads
set CLOCK_PERIOD_PS 600.0
set CLOCK_UNCERTAINTY_PS 20.0

create_clock -name sys_clk -period $CLOCK_PERIOD_PS \
    -waveform [list 0 [expr {$CLOCK_PERIOD_PS / 2.0}]] [get_ports clk]
set_clock_uncertainty $CLOCK_UNCERTAINTY_PS [get_clocks sys_clk]
# If the lab specifies a library driving cell, replace set_input_transition
# with its prescribed set_driving_cell command. Add any other course settings
# here identically in both scripts. No reset false path or multicycle is added.
check_timing_intent -verbose

#------------------------------------------------------------------------------
# 4. Optional full-system simulation activity, excluding reset
#------------------------------------------------------------------------------
set ACTIVITY_VCD ""
set ACTIVITY_SCOPE "tb_Project_Top/dut"
set ACTIVITY_START_PS ""
set ACTIVITY_END_PS ""
set POWER_KIND VECTORLESS
if {$ACTIVITY_VCD ne ""} {
    if {![file isfile $ACTIVITY_VCD]} {error "VCD not found: $ACTIVITY_VCD"}
    if {![string is double -strict $ACTIVITY_START_PS] ||
        ![string is double -strict $ACTIVITY_END_PS]} {
        error "Set the VCD measurement interval in ps."
    }
    if {$ACTIVITY_START_PS < 0 || $ACTIVITY_END_PS <= $ACTIVITY_START_PS} {
        error "The VCD interval must have 0 <= start < end."
    }
    read_vcd -static -vcd_scope $ACTIVITY_SCOPE \
        -start_time $ACTIVITY_START_PS -end_time $ACTIVITY_END_PS $ACTIVITY_VCD
    set POWER_KIND ACTIVITY_INPUT
}

#------------------------------------------------------------------------------
# 5. Baseline synthesis: normal medium effort, hierarchy preserved
#------------------------------------------------------------------------------
set_db syn_generic_effort medium
set_db syn_map_effort medium
set_db syn_opt_effort medium
set_db leakage_power_effort medium
syn_generic
syn_map
syn_opt

#------------------------------------------------------------------------------
# 6. Requested PPA reports: area, delay, internal/switching/leakage power
#------------------------------------------------------------------------------
# report_area prints the hierarchy; use Cell Area, not estimated Net Area.
report_area > [file join $REPORT_DIR Project_Top.area]
# These options are confirmed by your installed report_power -help output.
report_power -by_hierarchy -unit uW > [file join $REPORT_DIR Project_Top.power_${POWER_KIND}]
# Keep the exact timing-report options from your working adder script.
report_timing -max_paths 20 -nworst 2 > [file join $REPORT_DIR Project_Top.timing]

# One parent instance per main block. Do NOT also count u_alu/u_lab2_alu.
# Response Selector is part of Other Logic; remaining top-level glue is also
# included in the Other Logic area/power residual, not omitted from the total.
foreach {BLOCK_LABEL INSTANCE_NAME} {
    Adder64            u_adder
    ALU8               u_alu
    REG16x16           u_reg_file
    FIFO               u_fifo
    Dispatcher         u_dispatcher
    Power_Controller   u_power_ctrl
    Response_Selector  u_resp_selector
} {
    set BLOCK_INSTANCE [get_db hinsts $INSTANCE_NAME]
    if {[llength $BLOCK_INSTANCE] != 1} {
        error "Expected one hierarchy instance '$INSTANCE_NAME'; found [llength $BLOCK_INSTANCE]."
    }

    # Append a per-instance subtotal with the three power components in uW.
    set report [open [file join $REPORT_DIR Project_Top.power_${POWER_KIND}] a]
    puts $report "\n===== BLOCK: $BLOCK_LABEL | INSTANCE: $INSTANCE_NAME ====="
    close $report
    report_power -inst $BLOCK_INSTANCE -unit uW >> [file join $REPORT_DIR Project_Top.power_${POWER_KIND}]

    # A: paths with start/endpoints selected within this block.
    set report [open [file join $REPORT_DIR Project_Top.timing] a]
    puts $report "\n===== BLOCK: $BLOCK_LABEL | INSTANCE: $INSTANCE_NAME ====="
    puts $report "A. Endpoint-restricted paths: inspect data-path delay and boundary attribution."
    close $report
    report_timing -max_paths 20 -nworst 2 -hpins \
        -from $BLOCK_INSTANCE -to $BLOCK_INSTANCE \
        >> [file join $REPORT_DIR Project_Top.timing]

    # B: full top-level paths through the block, including outside logic.
    # This supplies context for combinational blocks/crossing paths. A whole
    # through-path delay must NOT be relabeled as isolated block delay.
    set report [open [file join $REPORT_DIR Project_Top.timing] a]
    puts $report "B. Full paths THROUGH this block: TOP-LEVEL CONTEXT, not isolated block delay."
    close $report
    report_timing -max_paths 20 -nworst 2 -hpins \
        -through $BLOCK_INSTANCE >> [file join $REPORT_DIR Project_Top.timing]
}

# Preserve integrity checks in the session log without extra metric report files.
check_design -all
check_timing_intent -verbose

#------------------------------------------------------------------------------
# 7. Output Files
#------------------------------------------------------------------------------
write_hdl > [file join $OUTPUT_DIR ${DESIGN_NAME}.vg]
write_sdf > [file join $OUTPUT_DIR ${DESIGN_NAME}.sdf]
write_sdc > [file join $OUTPUT_DIR ${DESIGN_NAME}.sdc]
write_db $DESIGN_NAME -to_file [file join $OUTPUT_DIR ${DESIGN_NAME}.db]
puts $record "lbr_seq_in_out_phase_opto = true"
close $record
puts "GENUS BASELINE RUN FINISHED: $DESIGN_NAME"
puts "Clock: $CLOCK_PERIOD_PS ps; uncertainty: $CLOCK_UNCERTAINTY_PS ps"
puts "Library corner: $CORNER_NOTE; power mode: $POWER_KIND"
puts "Review design checks, timing, and activity coverage in $REPORT_DIR"
exit

