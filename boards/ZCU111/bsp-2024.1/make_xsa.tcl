# Build a PS-only ZCU111 hardware platform with Vivado 2024.1 for a PetaLinux
# 2024.1 BSP. The PS configuration (DDR, MIO, clocks, PL-facing ports) is AMD's
# own, from the xilinx-zcu111-v2022.1 BSP design; the PL is left empty because
# PYNQ loads all PL logic at runtime through the FPGA manager.
#
#   vivado -mode batch -source make_xsa.tcl -tclargs <work dir>
#
# writes <work dir>/outputs/zcu111.xsa (with a bitstream of the empty PL).
set here [file dirname [file normalize [info script]]]
set work [file normalize [lindex $argv 0]]
source $here/ps_props.tcl

create_project zcu111 $work/vivado -part xczu28dr-ffvg1517-2-e -force
set_property board_part [get_board_parts "*:zcu111:*" -latest_file_version] [current_project]
puts "BOARD_PART: [get_property board_part [current_project]]"
create_bd_design zcu111

set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config {apply_board_preset "1"} $ps

set failed {}
foreach {k v} $ps_props {
    if {[catch {set_property CONFIG.$k $v $ps} err]} { lappend failed $k }
}
puts "PS_PROPS_FAILED ([llength $failed]): $failed"
# Report any property the 2024.1 IP resolved to a different value.
set changed {}
foreach {k v} $ps_props {
    if {[lsearch $failed $k] >= 0} continue
    set now [get_property CONFIG.$k $ps]
    if {$now ne $v} { lappend changed "$k=$v->$now" }
}
puts "PS_PROPS_CHANGED ([llength $changed]): $changed"

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] \
    [get_bd_pins zynq_ultra_ps_e_0/maxihpm0_fpd_aclk] [get_bd_pins zynq_ultra_ps_e_0/maxihpm1_fpd_aclk]

validate_bd_design
save_bd_design
make_wrapper -files [get_files zcu111.bd] -top -import
generate_target all [get_files zcu111.bd]
# Implement the (empty) PL so the XSA carries a bitstream: PetaLinux takes
# system.bit from it for BOOT.BIN when the board has no base overlay.
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "implementation failed" }
file mkdir $work/outputs
write_hw_platform -fixed -include_bit -force -file $work/outputs/zcu111.xsa
puts "XSA_WRITTEN"
