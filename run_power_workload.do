# Run in the RTL directory with tb_power_workload.v copied beside the RTL.
# Use a fresh directory per design to keep the same Project_Top module name.
onerror {quit -f -code 1}
if {[file isdirectory work_power]} {
    vmap work_power work_power
    vdel -lib work_power -all
}
vlib work_power
vmap work_power work_power
foreach name {power_workload.tcl power_workload.vcd power_requests.csv power_responses.csv} {
    if {[file isfile $name]} {file delete $name}
}
vlog -work work_power Project_Top.v dispatcher.v fifo.v full_adder_64.v Lab2_ALU.v power_controller.v reg_file.v response_selector.v tb_power_workload.v
vsim -t 1ps -voptargs=+acc -onfinish stop work_power.tb_power_workload
run -all
if {![file isfile power_workload.tcl]} {puts "FAILED: no workload manifest"; quit -f -code 1}
source power_workload.tcl
if {![info exists MEAS_SUCCESS] || !$MEAS_SUCCESS} {puts "FAILED: workload checks did not pass"; quit -f -code 1}
puts "PASS: power workload, $MEAS_COMPLETED completed requests in $MEAS_CYCLES cycles"
quit -f -code 0
