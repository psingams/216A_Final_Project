################################################################################
# CADENCE GENUS COMMON UI: BASELINE SYNTHESIS OF Project_Top
# Place this script beside the synthesizable Verilog files. No helpers required.
################################################################################

set SCRIPT_DIR [file dirname [file normalize [info script]]]
cd $SCRIPT_DIR
set DESIGN_NAME Project_Top
# Default: reports only, with a separate timing file per module. Enable for netlist exports.
set WRITE_MAPPED_OUTPUTS 0
set REPORT_DIR [file join $SCRIPT_DIR reports_base]
set OUTPUT_DIR [file join $SCRIPT_DIR outputs_base]
file mkdir $REPORT_DIR

#------------------------------------------------------------------------------
# 1. Technology Library: nominal TT corner from your latest Genus log
#------------------------------------------------------------------------------
set LIB_PATH /w/apps4/Synopsys/TSMC/CAD_TSMC-16-ADFP-FFC_Muse/Executable_Package/Collaterals/IP/stdcell/N16ADFP_StdCell/NLDM
set LIB_SLOW [file join $LIB_PATH N16ADFP_StdCellss0p72v125c.lib]
set LIB_FAST [file join $LIB_PATH N16ADFP_StdCellff0p88vm40c.lib]
set LIB_TYPICAL [file join $LIB_PATH N16ADFP_StdCelltt0p8v25c.lib]
set SELECTED_LIB $LIB_TYPICAL
set CORNER_NOTE "TT, 0.80 V, 25 C"
# SS and FF are defined for additional corner analysis; this is a single-corner run.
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
# 3. Clock-only constraints, matching your revised baseline script
#------------------------------------------------------------------------------
set_time_unit -picoseconds
set_load_unit -femtofarads
set CLOCK_PERIOD_PS 600.0
set CLOCK_UNCERTAINTY_PS 20.0

create_clock -name sys_clk -period $CLOCK_PERIOD_PS \
    -waveform [list 0 [expr {$CLOCK_PERIOD_PS / 2.0}]] [get_ports clk]
set_clock_uncertainty $CLOCK_UNCERTAINTY_PS [get_clocks sys_clk]
# No explicit input/output delays, input drive, clock slew or output loads.
# Final I/O timing still requires the course lab boundary conditions.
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
# 6. Optional mapped outputs before reports
#------------------------------------------------------------------------------
# Exports are optional; the default run writes only reports.
if {$WRITE_MAPPED_OUTPUTS} {
    file mkdir $OUTPUT_DIR
    write_hdl > [file join $OUTPUT_DIR ${DESIGN_NAME}.vg]
    write_sdf > [file join $OUTPUT_DIR ${DESIGN_NAME}.sdf]
    write_sdc > [file join $OUTPUT_DIR ${DESIGN_NAME}.sdc]
    write_db $DESIGN_NAME -to_file [file join $OUTPUT_DIR ${DESIGN_NAME}.db]
}
#------------------------------------------------------------------------------
# 7. Requested PPA reports: area, delay, internal/switching/leakage power
#------------------------------------------------------------------------------
# Separate timing files per module; area, checks, resources and power stay consolidated.
# Remove only obsolete report filenames generated by earlier script versions.
# No recursive deletion, broad directory clearing, or user files are used here.
foreach OLD_REPORT_NAME {
    Project_Top.power_VECTORLESS Project_Top.power_ACTIVITY_INPUT
    Project_Top.setup_timing Project_Top.hold_timing
    Project_Top.recovery_timing Project_Top.removal_timing
    Project_Top.unconstrained_timing Project_Top.qor Project_Top.messages
    Project_Top.timing_intent Project_Top.clock_gating
    elaborated.check_design timing_intent_initial.rpt
    before_incremental.qor before_incremental.area run_settings.txt
} {
    set OLD_REPORT_PATH [file join $REPORT_DIR $OLD_REPORT_NAME]
    if {[file isfile $OLD_REPORT_PATH]} {file delete $OLD_REPORT_PATH}
}


report_area > [file join $REPORT_DIR Project_Top.area]
check_design -all > [file join $REPORT_DIR Project_Top.check_design]
report_gates > [file join $REPORT_DIR Project_Top.resources]
report_power -by_hierarchy -unit uW > [file join $REPORT_DIR Project_Top.power]
set report [open [file join $REPORT_DIR Project_Top.power] a]
puts $report "\nPOWER_MODE: $POWER_KIND (check activity annotation before final power evaluation)"
close $report
report_timing -max_paths 20 -nworst 2 > [file join $REPORT_DIR Project_Top.timing]
set BLOCK_TIMING_REPORT_ERRORS 0

# Parent scopes are non-overlapping; do not also count u_alu/u_lab2_alu.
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
    set report [open [file join $REPORT_DIR Project_Top.power] a]
    puts $report "\n===== BLOCK: $BLOCK_LABEL | INSTANCE: $INSTANCE_NAME ====="
    close $report
    # A hierarchical instance is valid for report_power -inst.
    report_power -inst $BLOCK_INSTANCE -unit uW >> [file join $REPORT_DIR Project_Top.power]

    # A hierarchical instance is NOT a valid report_timing -from startpoint
    # in Genus 21.19. Select actual boundary/leaf PINS as through points instead.
    # Leaf pins also cover internal register paths that do not cross a boundary.
    set BLOCK_PINS [concat \
        [get_db hpins ${INSTANCE_NAME}/*] \
        [get_db pins ${INSTANCE_NAME}/*]]
    if {[llength $BLOCK_PINS] == 0} {
        # Accommodate sessions that qualify object names with the design name.
        set BLOCK_PINS [concat \
            [get_db hpins ${DESIGN_NAME}/${INSTANCE_NAME}/*] \
            [get_db pins ${DESIGN_NAME}/${INSTANCE_NAME}/*]]
    }
    set BLOCK_TIMING_FILE [file join $REPORT_DIR ${BLOCK_LABEL}.timing]
    set report [open $BLOCK_TIMING_FILE w]
    puts $report "\n===== BLOCK: $BLOCK_LABEL | INSTANCE: $INSTANCE_NAME ====="
    puts $report "Full data paths through this block's actual pins; inspect in-block delay attribution."
    puts $report "Outside logic can be included: this is not automatic isolated block delay."
    close $report

    if {[llength $BLOCK_PINS] == 0} {
        set BLOCK_REPORT_ERROR "No boundary/leaf pins found for $INSTANCE_NAME; block delay is unavailable, not zero."
        incr BLOCK_TIMING_REPORT_ERRORS
    } elseif {[catch {
        report_timing -max_paths 20 -nworst 2 -hpins \
            -through $BLOCK_PINS >> $BLOCK_TIMING_FILE
    } BLOCK_REPORT_ERROR]} {
        incr BLOCK_TIMING_REPORT_ERRORS
    } else {
        continue
    }
    puts "WARNING: $BLOCK_REPORT_ERROR"
    set report [open $BLOCK_TIMING_FILE a]
    puts $report "BLOCK TIMING REPORT INCOMPLETE: $BLOCK_REPORT_ERROR"
    close $report
}

check_timing_intent -verbose

puts "GENUS BASELINE RUN FINISHED: $DESIGN_NAME"
puts "Clock: $CLOCK_PERIOD_PS ps; uncertainty: $CLOCK_UNCERTAINTY_PS ps"
puts "Library corner: $CORNER_NOTE; power mode: $POWER_KIND"
puts "Review design checks, timing, and activity coverage in $REPORT_DIR"
if {$BLOCK_TIMING_REPORT_ERRORS > 0} {
    puts "SYNTHESIS COMPLETED, BUT $BLOCK_TIMING_REPORT_ERRORS BLOCK TIMING FILE(S) ARE INCOMPLETE."
    if {$WRITE_MAPPED_OUTPUTS} {puts "Mapped outputs were saved in $OUTPUT_DIR"}
    puts "Review the individual module .timing files; no missing block delay should be reported as zero."
    exit 1
}
exit

