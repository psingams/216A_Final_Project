################################################################################
# Cadence Genus: BASELINE synthesis of Project_Top
# Run beside the RTL after the power workload:  vsim -c -do run_power_workload_base.do
################################################################################
set DESIGN     Project_Top
set REPORT_DIR reports_base
set OUTPUT_DIR outputs_base
file mkdir $REPORT_DIR $OUTPUT_DIR

#------------------------------------------------------------------------------
# 1. Library: nominal TT corner (0.80 V, 25 C)
#------------------------------------------------------------------------------
set LIB_PATH /w/apps4/Synopsys/TSMC/CAD_TSMC-16-ADFP-FFC_Muse/Executable_Package/Collaterals/IP/stdcell/N16ADFP_StdCell/NLDM
# Needed to map the ALU flop with an async preset (MAP-2); set before loading the library.
set_db lbr_seq_in_out_phase_opto true
set_db init_lib_search_path $LIB_PATH
set_db library N16ADFP_StdCelltt0p8v25c.lib

#------------------------------------------------------------------------------
# 2. RTL. Baseline adder = full_adder_64_unopt.v (behavioral +).
#------------------------------------------------------------------------------
set_db auto_ungroup none   ;# keep hierarchy for per-block reporting
read_hdl -language v2001 {
    Project_Top.v dispatcher.v fifo.v full_adder_64_unopt.v
    Lab2_ALU.v power_controller.v reg_file.v response_selector.v
}
elaborate $DESIGN
check_design -unresolved

#------------------------------------------------------------------------------
# 3. Constraints and boundary conditions (identical in the optimized script)
#------------------------------------------------------------------------------
#   Clock 600 ps, uncertainty 20 ps (580 ps logic budget), ideal clock.
#   Course Lab 1 convention: no external I/O budget, drive or load, so
#   input/output delay = 0 ps, ideal input transition, 0 fF output load.
#   All I/O paths are therefore constrained to the clock period.
#   No false or multicycle paths. reset_n is held at 1 by set_case_analysis
#   AFTER synthesis only (step 5), so reset logic is not optimized away.
set_time_unit -picoseconds
set_load_unit -femtofarads
create_clock -name sys_clk -period 600 -waveform {0 300} [get_ports clk]
set_clock_uncertainty 20 [get_clocks sys_clk]

set DATA_INPUTS [get_ports {reset_n req_valid req_unit* req_opcode* req_a* req_b* req_addr* req_cin req_write}]
set_input_delay -clock sys_clk 0 $DATA_INPUTS
set_input_transition 0 $DATA_INPUTS
set_output_delay -clock sys_clk 0 [all_outputs]
set_load 0 [all_outputs]

#------------------------------------------------------------------------------
# 4. Synthesis: medium effort, hierarchy preserved
#------------------------------------------------------------------------------
set_db syn_generic_effort   medium
set_db syn_map_effort       medium
set_db syn_opt_effort       medium
set_db leakage_power_effort medium
syn_generic
syn_map
syn_opt

#------------------------------------------------------------------------------
# 5. Analysis setup: reset case analysis, then simulation activity
#------------------------------------------------------------------------------
set_case_analysis 1 [get_ports reset_n]

# Workload manifest: MEAS_START_PS / MEAS_END_PS bound the measurement (reset excluded).
source power_workload_base.tcl
# The read_vcd log includes the annotation-coverage table the spec asks for.
redirect [file join $REPORT_DIR Project_Top.power] {
    read_vcd -static -vcd_scope tb_power_workload/dut \
        -start_time $MEAS_START_PS -end_time $MEAS_END_PS power_workload_base.vcd
}

#------------------------------------------------------------------------------
# 6. Reports and outputs
#------------------------------------------------------------------------------
report_area                        >  [file join $REPORT_DIR Project_Top.area]
report_gates                       >  [file join $REPORT_DIR Project_Top.resources]
check_design -all                  >  [file join $REPORT_DIR Project_Top.check_design]
report_power -by_hierarchy -unit uW >> [file join $REPORT_DIR Project_Top.power]
report_timing -max_paths 20 -nworst 2 > [file join $REPORT_DIR Project_Top.timing]
check_timing_intent -verbose       >  [file join $REPORT_DIR Project_Top.timing_intent]
write_hdl > [file join $OUTPUT_DIR ${DESIGN}.vg]
write_sdc > [file join $OUTPUT_DIR ${DESIGN}.sdc]

# Block delay = worst full path through the block's pins (can include logic
# outside the block); it is not an isolated block delay.
set BLOCKS {Adder64 u_adder ALU8 u_alu REG16x16 u_reg_file FIFO u_fifo
            Dispatcher u_dispatcher Power_Controller u_power_ctrl}
foreach {label inst} $BLOCKS {
    report_timing -max_paths 20 -nworst 2 -hpins \
        -through [concat [get_db hpins $inst/*] [get_db pins $inst/*]] \
        > [file join $REPORT_DIR $label.timing]
}

# Other Logic = every mapped pin outside the six blocks (response selector + glue).
set OTHER_PINS {}
foreach pin [get_db pins] {
    if {![regexp {^pin:Project_Top/(u_adder|u_alu|u_reg_file|u_fifo|u_dispatcher|u_power_ctrl)/} $pin]} {
        lappend OTHER_PINS $pin
    }
}
report_timing -max_paths 20 -nworst 2 -hpins -through $OTHER_PINS \
    > [file join $REPORT_DIR Other_Logic.timing]

exit
