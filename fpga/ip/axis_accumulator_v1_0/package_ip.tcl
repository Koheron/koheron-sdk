# Imported as an XCI; output products are regenerated for the parent target.
set_property top axis_accumulator [current_fileset]
file mkdir $output_path/axis_accumulator_vendor
create_ip -name floating_point -vendor xilinx.com -library ip \
    -module_name axis_accumulator_add -dir $output_path/axis_accumulator_vendor
set accumulator_props {
    CONFIG.Operation_Type Add_Subtract
    CONFIG.Add_Sub_Value Add
    CONFIG.A_Precision_Type Single
    CONFIG.Result_Precision_Type Single
    CONFIG.Flow_Control NonBlocking
    CONFIG.Maximum_Latency false
    CONFIG.C_Latency 8
    CONFIG.C_Rate 1
    CONFIG.C_Mult_Usage No_Usage
    CONFIG.Has_ACLKEN false
    CONFIG.Has_ARESETn true
}
# Floating-Point 7.2 removed C_Optimization. Both versions use eight stages.
set accumulator_ip [get_ips axis_accumulator_add]
if {"CONFIG.C_Optimization" in [list_property $accumulator_ip]} {
    lappend accumulator_props CONFIG.C_Optimization Low_Latency
}
set_property -dict $accumulator_props $accumulator_ip
if {[get_property CONFIG.C_Latency $accumulator_ip] != 8} {
    error "axis_accumulator requires an eight-cycle floating-point adder"
}
