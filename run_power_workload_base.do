# Questa/ModelSim power workload for the BASELINE (behavioral adder, full_adder_64_unopt.v) design.
# Run from the RTL directory:  vsim -c -do run_power_workload_base.do
# Writes power_workload_base.tcl (manifest), power_workload_base.vcd and
# power_requests_base.csv / power_responses_base.csv. Uses its own work library,
# so the base and opt runs can share this directory without overwriting each other.
onerror {quit -f -code 1}
set WL_LIB work_power_base
if {[file isdirectory $WL_LIB]} {
    vmap $WL_LIB $WL_LIB
    vdel -lib $WL_LIB -all
}
vlib $WL_LIB
vmap $WL_LIB $WL_LIB
foreach name {power_workload_base.tcl power_workload_base.vcd power_requests_base.csv power_responses_base.csv} {
    if {[file isfile $name]} {file delete $name}
}
vlog -work $WL_LIB +define+WORKLOAD_BASE Project_Top.v dispatcher.v fifo.v full_adder_64_unopt.v Lab2_ALU.v power_controller.v reg_file.v response_selector.v tb_power_workload.v
vsim -t 1ps -voptargs=+acc -onfinish stop $WL_LIB.tb_power_workload
run -all
if {![file isfile power_workload_base.tcl]} {puts "FAILED: no workload manifest"; quit -f -code 1}
source power_workload_base.tcl
if {![info exists MEAS_SUCCESS] || !$MEAS_SUCCESS} {puts "FAILED: workload checks did not pass"; quit -f -code 1}
puts "PASS: base power workload, $MEAS_COMPLETED completed requests in $MEAS_CYCLES cycles"
quit -f -code 0
