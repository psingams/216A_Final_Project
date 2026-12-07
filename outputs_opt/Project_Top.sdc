# ####################################################################

#  Created by Genus(TM) Synthesis Solution 21.19-s055_1 on Mon Dec 07 15:31:30 PST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design Project_Top

set_case_analysis 1 [get_ports reset_n]
create_clock -name "sys_clk" -period 0.484 -waveform {0.0 0.242} [get_ports clk]
group_path -weight 1.000000 -name cg_enable_group_sys_clk -through [list \
  [get_pins u_adder/RC_CG_HIER_INST0/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST0/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST1/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST1/RC_CGIC_INST/E]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/enable]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/RC_CGIC_INST/E]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/enable]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/RC_CGIC_INST/E]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/enable]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST0/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST0/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST1/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST1/RC_CGIC_INST/E]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/enable]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/RC_CGIC_INST/E]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/enable]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/RC_CGIC_INST/E]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/enable]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST0/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST0/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST1/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST1/RC_CGIC_INST/E]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/enable]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/RC_CGIC_INST/E]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/enable]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/RC_CGIC_INST/E]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/enable]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST0/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST0/RC_CGIC_INST/E]  \
  [get_pins u_adder/RC_CG_HIER_INST1/enable]  \
  [get_pins u_adder/RC_CG_HIER_INST1/RC_CGIC_INST/E]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/enable]  \
  [get_pins u_dispatcher/RC_CG_HIER_INST2/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST3/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST4/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST5/RC_CGIC_INST/E]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/enable]  \
  [get_pins u_fifo/RC_CG_HIER_INST6/RC_CGIC_INST/E]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/enable]  \
  [get_pins u_power_ctrl/RC_CG_HIER_INST7/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST8/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST9/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST10/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST11/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST12/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST13/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST14/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST15/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST16/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST17/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST18/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST19/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST20/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST21/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST22/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST23/RC_CGIC_INST/E]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/enable]  \
  [get_pins u_reg_file/RC_CG_HIER_INST24/RC_CGIC_INST/E]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/enable]  \
  [get_pins u_resp_selector/RC_CG_HIER_INST25/RC_CGIC_INST/E] ]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports reset_n]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports req_valid]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_unit[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_unit[0]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_opcode[2]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_opcode[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_opcode[0]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[63]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[62]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[61]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[60]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[59]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[58]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[57]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[56]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[55]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[54]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[53]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[52]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[51]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[50]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[49]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[48]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[47]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[46]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[45]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[44]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[43]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[42]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[41]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[40]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[39]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[38]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[37]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[36]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[35]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[34]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[33]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[32]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[31]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[30]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[29]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[28]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[27]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[26]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[25]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[24]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[23]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[22]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[21]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[20]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[19]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[18]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[17]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[16]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[15]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[14]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[13]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[12]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[11]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[10]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[9]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[8]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[7]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[6]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[5]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[4]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[3]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[2]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_a[0]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_addr[3]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_addr[2]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_addr[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_addr[0]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[63]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[62]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[61]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[60]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[59]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[58]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[57]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[56]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[55]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[54]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[53]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[52]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[51]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[50]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[49]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[48]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[47]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[46]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[45]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[44]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[43]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[42]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[41]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[40]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[39]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[38]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[37]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[36]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[35]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[34]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[33]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[32]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[31]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[30]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[29]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[28]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[27]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[26]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[25]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[24]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[23]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[22]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[21]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[20]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[19]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[18]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[17]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[16]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[15]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[14]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[13]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[12]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[11]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[10]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[9]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[8]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[7]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[6]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[5]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[4]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[3]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[2]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[1]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {req_b[0]}]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports req_cin]
set_input_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports req_write]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports req_ready]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports resp_valid]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[64]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[63]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[62]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[61]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[60]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[59]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[58]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[57]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[56]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[55]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[54]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[53]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[52]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[51]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[50]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[49]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[48]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[47]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[46]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[45]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[44]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[43]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[42]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[41]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[40]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[39]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[38]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[37]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[36]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[35]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[34]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[33]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[32]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[31]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[30]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[29]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[28]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[27]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[26]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[25]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[24]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[23]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[22]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[21]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[20]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[19]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[18]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[17]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[16]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[15]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[14]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[13]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[12]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[11]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[10]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[9]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[8]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[7]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[6]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[5]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[4]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[3]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[2]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[1]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_data[0]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_unit[1]}]
set_output_delay -clock [get_clocks sys_clk] -add_delay 0.0 [get_ports {resp_unit[0]}]
set_max_fanout 16.000 [current_design]
set_input_transition 0.0 [get_ports reset_n]
set_input_transition 0.0 [get_ports req_valid]
set_input_transition 0.0 [get_ports {req_unit[1]}]
set_input_transition 0.0 [get_ports {req_unit[0]}]
set_input_transition 0.0 [get_ports {req_opcode[2]}]
set_input_transition 0.0 [get_ports {req_opcode[1]}]
set_input_transition 0.0 [get_ports {req_opcode[0]}]
set_input_transition 0.0 [get_ports {req_a[63]}]
set_input_transition 0.0 [get_ports {req_a[62]}]
set_input_transition 0.0 [get_ports {req_a[61]}]
set_input_transition 0.0 [get_ports {req_a[60]}]
set_input_transition 0.0 [get_ports {req_a[59]}]
set_input_transition 0.0 [get_ports {req_a[58]}]
set_input_transition 0.0 [get_ports {req_a[57]}]
set_input_transition 0.0 [get_ports {req_a[56]}]
set_input_transition 0.0 [get_ports {req_a[55]}]
set_input_transition 0.0 [get_ports {req_a[54]}]
set_input_transition 0.0 [get_ports {req_a[53]}]
set_input_transition 0.0 [get_ports {req_a[52]}]
set_input_transition 0.0 [get_ports {req_a[51]}]
set_input_transition 0.0 [get_ports {req_a[50]}]
set_input_transition 0.0 [get_ports {req_a[49]}]
set_input_transition 0.0 [get_ports {req_a[48]}]
set_input_transition 0.0 [get_ports {req_a[47]}]
set_input_transition 0.0 [get_ports {req_a[46]}]
set_input_transition 0.0 [get_ports {req_a[45]}]
set_input_transition 0.0 [get_ports {req_a[44]}]
set_input_transition 0.0 [get_ports {req_a[43]}]
set_input_transition 0.0 [get_ports {req_a[42]}]
set_input_transition 0.0 [get_ports {req_a[41]}]
set_input_transition 0.0 [get_ports {req_a[40]}]
set_input_transition 0.0 [get_ports {req_a[39]}]
set_input_transition 0.0 [get_ports {req_a[38]}]
set_input_transition 0.0 [get_ports {req_a[37]}]
set_input_transition 0.0 [get_ports {req_a[36]}]
set_input_transition 0.0 [get_ports {req_a[35]}]
set_input_transition 0.0 [get_ports {req_a[34]}]
set_input_transition 0.0 [get_ports {req_a[33]}]
set_input_transition 0.0 [get_ports {req_a[32]}]
set_input_transition 0.0 [get_ports {req_a[31]}]
set_input_transition 0.0 [get_ports {req_a[30]}]
set_input_transition 0.0 [get_ports {req_a[29]}]
set_input_transition 0.0 [get_ports {req_a[28]}]
set_input_transition 0.0 [get_ports {req_a[27]}]
set_input_transition 0.0 [get_ports {req_a[26]}]
set_input_transition 0.0 [get_ports {req_a[25]}]
set_input_transition 0.0 [get_ports {req_a[24]}]
set_input_transition 0.0 [get_ports {req_a[23]}]
set_input_transition 0.0 [get_ports {req_a[22]}]
set_input_transition 0.0 [get_ports {req_a[21]}]
set_input_transition 0.0 [get_ports {req_a[20]}]
set_input_transition 0.0 [get_ports {req_a[19]}]
set_input_transition 0.0 [get_ports {req_a[18]}]
set_input_transition 0.0 [get_ports {req_a[17]}]
set_input_transition 0.0 [get_ports {req_a[16]}]
set_input_transition 0.0 [get_ports {req_a[15]}]
set_input_transition 0.0 [get_ports {req_a[14]}]
set_input_transition 0.0 [get_ports {req_a[13]}]
set_input_transition 0.0 [get_ports {req_a[12]}]
set_input_transition 0.0 [get_ports {req_a[11]}]
set_input_transition 0.0 [get_ports {req_a[10]}]
set_input_transition 0.0 [get_ports {req_a[9]}]
set_input_transition 0.0 [get_ports {req_a[8]}]
set_input_transition 0.0 [get_ports {req_a[7]}]
set_input_transition 0.0 [get_ports {req_a[6]}]
set_input_transition 0.0 [get_ports {req_a[5]}]
set_input_transition 0.0 [get_ports {req_a[4]}]
set_input_transition 0.0 [get_ports {req_a[3]}]
set_input_transition 0.0 [get_ports {req_a[2]}]
set_input_transition 0.0 [get_ports {req_a[1]}]
set_input_transition 0.0 [get_ports {req_a[0]}]
set_input_transition 0.0 [get_ports {req_b[63]}]
set_input_transition 0.0 [get_ports {req_b[62]}]
set_input_transition 0.0 [get_ports {req_b[61]}]
set_input_transition 0.0 [get_ports {req_b[60]}]
set_input_transition 0.0 [get_ports {req_b[59]}]
set_input_transition 0.0 [get_ports {req_b[58]}]
set_input_transition 0.0 [get_ports {req_b[57]}]
set_input_transition 0.0 [get_ports {req_b[56]}]
set_input_transition 0.0 [get_ports {req_b[55]}]
set_input_transition 0.0 [get_ports {req_b[54]}]
set_input_transition 0.0 [get_ports {req_b[53]}]
set_input_transition 0.0 [get_ports {req_b[52]}]
set_input_transition 0.0 [get_ports {req_b[51]}]
set_input_transition 0.0 [get_ports {req_b[50]}]
set_input_transition 0.0 [get_ports {req_b[49]}]
set_input_transition 0.0 [get_ports {req_b[48]}]
set_input_transition 0.0 [get_ports {req_b[47]}]
set_input_transition 0.0 [get_ports {req_b[46]}]
set_input_transition 0.0 [get_ports {req_b[45]}]
set_input_transition 0.0 [get_ports {req_b[44]}]
set_input_transition 0.0 [get_ports {req_b[43]}]
set_input_transition 0.0 [get_ports {req_b[42]}]
set_input_transition 0.0 [get_ports {req_b[41]}]
set_input_transition 0.0 [get_ports {req_b[40]}]
set_input_transition 0.0 [get_ports {req_b[39]}]
set_input_transition 0.0 [get_ports {req_b[38]}]
set_input_transition 0.0 [get_ports {req_b[37]}]
set_input_transition 0.0 [get_ports {req_b[36]}]
set_input_transition 0.0 [get_ports {req_b[35]}]
set_input_transition 0.0 [get_ports {req_b[34]}]
set_input_transition 0.0 [get_ports {req_b[33]}]
set_input_transition 0.0 [get_ports {req_b[32]}]
set_input_transition 0.0 [get_ports {req_b[31]}]
set_input_transition 0.0 [get_ports {req_b[30]}]
set_input_transition 0.0 [get_ports {req_b[29]}]
set_input_transition 0.0 [get_ports {req_b[28]}]
set_input_transition 0.0 [get_ports {req_b[27]}]
set_input_transition 0.0 [get_ports {req_b[26]}]
set_input_transition 0.0 [get_ports {req_b[25]}]
set_input_transition 0.0 [get_ports {req_b[24]}]
set_input_transition 0.0 [get_ports {req_b[23]}]
set_input_transition 0.0 [get_ports {req_b[22]}]
set_input_transition 0.0 [get_ports {req_b[21]}]
set_input_transition 0.0 [get_ports {req_b[20]}]
set_input_transition 0.0 [get_ports {req_b[19]}]
set_input_transition 0.0 [get_ports {req_b[18]}]
set_input_transition 0.0 [get_ports {req_b[17]}]
set_input_transition 0.0 [get_ports {req_b[16]}]
set_input_transition 0.0 [get_ports {req_b[15]}]
set_input_transition 0.0 [get_ports {req_b[14]}]
set_input_transition 0.0 [get_ports {req_b[13]}]
set_input_transition 0.0 [get_ports {req_b[12]}]
set_input_transition 0.0 [get_ports {req_b[11]}]
set_input_transition 0.0 [get_ports {req_b[10]}]
set_input_transition 0.0 [get_ports {req_b[9]}]
set_input_transition 0.0 [get_ports {req_b[8]}]
set_input_transition 0.0 [get_ports {req_b[7]}]
set_input_transition 0.0 [get_ports {req_b[6]}]
set_input_transition 0.0 [get_ports {req_b[5]}]
set_input_transition 0.0 [get_ports {req_b[4]}]
set_input_transition 0.0 [get_ports {req_b[3]}]
set_input_transition 0.0 [get_ports {req_b[2]}]
set_input_transition 0.0 [get_ports {req_b[1]}]
set_input_transition 0.0 [get_ports {req_b[0]}]
set_input_transition 0.0 [get_ports {req_addr[3]}]
set_input_transition 0.0 [get_ports {req_addr[2]}]
set_input_transition 0.0 [get_ports {req_addr[1]}]
set_input_transition 0.0 [get_ports {req_addr[0]}]
set_input_transition 0.0 [get_ports req_cin]
set_input_transition 0.0 [get_ports req_write]
set_wire_load_mode "segmented"
set_clock_uncertainty -setup 0.02 [get_clocks sys_clk]
set_clock_uncertainty -hold 0.02 [get_clocks sys_clk]
