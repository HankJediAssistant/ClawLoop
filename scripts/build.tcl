# CMOD S7 Verilog Build Script
# Usage: vivado -mode batch -source scripts/build.tcl

# ============================================
# Configuration
# ============================================
set design_name "my_design"
set top_module "top"
set fpga_part "xc7s25csga225-1"

set src_dir "src"
set constraints_dir "constraints"
set output_dir "output"

# ============================================
# Read Design Sources
# ============================================
puts "Reading Verilog sources..."

# Read all .v files in src directory
foreach vfile [glob -nocomplain ${src_dir}/*.v] {
    puts "  Reading: $vfile"
    read_verilog $vfile
}

# Also support SystemVerilog (.sv)
foreach svfile [glob -nocomplain ${src_dir}/*.sv] {
    puts "  Reading: $svfile"
    read_verilog -sv $svfile
}

# ============================================
# Read Constraints
# ============================================
puts "Reading constraints..."
read_xdc "${constraints_dir}/cmod_s7.xdc"

# ============================================
# Synthesize
# ============================================
puts "Synthesizing design..."
synth_design -top $top_module -part $fpga_part

# Report utilization after synthesis
report_utilization -file "${output_dir}/${design_name}_utilization_synth.rpt"

# ============================================
# Place and Route
# ============================================
puts "Optimizing design..."
opt_design

puts "Placing design..."
place_design

puts "Routing design..."
route_design

# Report timing
report_timing_summary -file "${output_dir}/${design_name}_timing.rpt"

# Report utilization after implementation
report_utilization -file "${output_dir}/${design_name}_utilization_impl.rpt"

# ============================================
# Generate Bitstream
# ============================================
puts "Generating bitstream..."
write_bitstream -force "${output_dir}/${design_name}.bit"

puts "============================================"
puts "Build complete!"
puts "Bitstream: ${output_dir}/${design_name}.bit"
puts "============================================"
