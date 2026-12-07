# Questa/ModelSim power workload for the OPTIMIZED (Kogge-Stone adder, full_adder_64.v) design.
# Run from the RTL directory:  vsim -c -do run_power_workload_opt.do
# Writes power_workload_opt.tcl (manifest), power_workload_opt.vcd and
# power_requests_opt.csv / power_responses_opt.csv. Uses its own work library,
# so the base and opt runs can share this directory without overwriting each other.
onerror {quit -f -code 1}
set WL_LIB work_power_opt
if {[file isdirectory $WL_LIB]} {
    vmap $WL_LIB $WL_LIB
    vdel -lib $WL_LIB -all
}
vlib $WL_LIB
vmap $WL_LIB $WL_LIB
foreach name {power_workload_opt.tcl power_workload_opt.vcd power_requests_opt.csv power_responses_opt.csv} {
    if {[file isfile $name]} {file delete $name}
}
vlog -work $WL_LIB +define+WORKLOAD_OPT Project_Top.v dispatcher.v fifo.v full_adder_64.v Lab2_ALU.v power_controller.v reg_file.v response_selector.v tb_power_workload.v
vsim -t 1ps -voptargs=+acc -onfinish stop $WL_LIB.tb_power_workload
run -all
if {![file isfile power_workload_opt.tcl]} {puts "FAILED: no workload manifest"; quit -f -code 1}
source power_workload_opt.tcl
if {![info exists MEAS_SUCCESS] || !$MEAS_SUCCESS} {puts "FAILED: workload checks did not pass"; quit -f -code 1}
puts "PASS: opt power workload, $MEAS_COMPLETED completed requests in $MEAS_CYCLES cycles"
quit -f -code 0
