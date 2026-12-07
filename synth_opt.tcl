################################################################################
# Cadence Genus: OPTIMIZED synthesis of Project_Top
# Run beside the RTL after the power workload:  vsim -c -do run_power_workload_opt.do
#
# Changes from synth_base.tcl:
#   1. Kogge-Stone adder (full_adder_64.v) instead of the behavioral adder
#   2. Tighter synthesis clock to mimic a lower supply (see step 3)
#   3. High effort for syn_generic / syn_map / syn_opt / leakage
#   4. Max fanout limit
#   5. Extra incremental syn_opt pass
################################################################################
set DESIGN     Project_Top
set REPORT_DIR reports_opt
set OUTPUT_DIR outputs_opt
file mkdir $REPORT_DIR $OUTPUT_DIR

#------------------------------------------------------------------------------
# 1. Library: nominal TT corner (0.80 V, 25 C), same as the baseline
#------------------------------------------------------------------------------
set LIB_PATH /w/apps4/Synopsys/TSMC/CAD_TSMC-16-ADFP-FFC_Muse/Executable_Package/Collaterals/IP/stdcell/N16ADFP_StdCell/NLDM
# Needed to map the ALU flop with an async preset (MAP-2); set before loading the library.
set_db lbr_seq_in_out_phase_opto true
set_db init_lib_search_path $LIB_PATH
set_db library N16ADFP_StdCelltt0p8v25c.lib

#------------------------------------------------------------------------------
# 2. RTL. Optimized adder = full_adder_64.v (Kogge-Stone).
#------------------------------------------------------------------------------
set_db auto_ungroup none   ;# keep hierarchy for per-block reporting
read_hdl -language v2001 {
    Project_Top.v dispatcher.v fifo.v full_adder_64.v
    Lab2_ALU.v power_controller.v reg_file.v response_selector.v
}
elaborate $DESIGN
check_design -unresolved

#------------------------------------------------------------------------------
# 3. Constraints and boundary conditions
#------------------------------------------------------------------------------
#   Same I/O boundary conditions as the baseline (0 ps I/O delay, ideal input
#   transition, 0 fF load, 20 ps uncertainty, no false/multicycle paths,
#   reset_n case-analysed to 1 after synthesis only).
#
#   Low-VDD equivalent clock (FO4 delay vs Vdd/Vdd_ref curve, Vdd_ref = 0.80 V,
#   alpha-power model with Von = 0.37 V, alpha_d = 1.53):
#     delay x1.25 at Vdd/Vref = 0.84  ->  VDD = 0.84 * 0.80 = 0.672 V
#     logic budget = 580 ps / 1.25 = 464 ps  ->  period = 464 + 20 = 484 ps
#   Synthesizing at 484 ps with the 0.80 V library leaves room for the gates to
#   slow down by 1.25x at 0.672 V and still meet the 600 ps operating clock.
#   (2x point: Vdd/Vref = 0.63 -> 0.504 V, period = 290 + 20 = 310 ps.)
set SYN_PERIOD 484
set_time_unit -picoseconds
set_load_unit -femtofarads
create_clock -name sys_clk -period $SYN_PERIOD -waveform [list 0 [expr {$SYN_PERIOD / 2.0}]] [get_ports clk]
set_clock_uncertainty 20 [get_clocks sys_clk]

set DATA_INPUTS [get_ports {reset_n req_valid req_unit* req_opcode* req_a* req_b* req_addr* req_cin req_write}]
set_input_delay -clock sys_clk 0 $DATA_INPUTS
set_input_transition 0 $DATA_INPUTS
set_output_delay -clock sys_clk 0 [all_outputs]
set_load 0 [all_outputs]

# Fanout limit: Genus buffers/duplicates drivers above this many loads.
set_max_fanout 16 [current_design]

#------------------------------------------------------------------------------
# 4. Synthesis: high effort, then an incremental optimization pass
#------------------------------------------------------------------------------
set_db lp_insert_clock_gating true
set_db design_power_effort    high    
set_db syn_generic_effort   high
set_db syn_map_effort       high
set_db syn_opt_effort       high
set_db leakage_power_effort high
syn_generic
syn_map
syn_opt
syn_opt -incremental

#------------------------------------------------------------------------------
# 5. Timing at the low-VDD-equivalent clock
#------------------------------------------------------------------------------
set_case_analysis 1 [get_ports reset_n]

report_area                        >  [file join $REPORT_DIR Project_Top.area]
report_gates                       >  [file join $REPORT_DIR Project_Top.resources]
check_design -all                  >  [file join $REPORT_DIR Project_Top.check_design]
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

#------------------------------------------------------------------------------
# 6. Power at the 600 ps operating clock
#------------------------------------------------------------------------------
# Restore the real 600 ps clock so power is normalized to the same operating
# frequency as the baseline. These numbers are at the nominal 0.80 V library.
# Modeled 0.672 V power (done in the results table, not here):
#   dynamic (internal + switching) x (0.672/0.80)^2 = x0.7056; leakage reported separately.
create_clock -name sys_clk -period 600 -waveform {0 300} [get_ports clk]
set_clock_uncertainty 20 [get_clocks sys_clk]

# Workload manifest: MEAS_START_PS / MEAS_END_PS bound the measurement (reset excluded).
source power_workload_opt.tcl
# The read_vcd log includes the annotation-coverage table the spec asks for.
redirect [file join $REPORT_DIR Project_Top.power] {
    read_vcd -static -vcd_scope tb_power_workload/dut \
        -start_time $MEAS_START_PS -end_time $MEAS_END_PS power_workload_opt.vcd
}
report_power -by_hierarchy -unit uW >> [file join $REPORT_DIR Project_Top.power]

exit
