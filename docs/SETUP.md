# FPGA Development Setup: CMOD S7 + Claude Code Automation

A complete guide to setting up FPGA development on Ubuntu Linux with the Digilent CMOD S7, enabling Claude Code to write and deploy Verilog code via command-line automation.

---

## Hardware

| Component | Details |
|-----------|---------|
| **Board** | Digilent CMOD S7 |
| **FPGA** | Xilinx Spartan-7 **XC7S25-1CSGA225C** |
| **Specs** | 3,650 slices, 4x 6-input LUTs + 8 flip-flops per slice |
| **Interface** | USB-JTAG programming via micro-USB |
| **Form Factor** | 48-pin DIP, breadboard-friendly |

---

## Step 1: Install Vivado ML (Free WebPACK Edition)

### 1.1 Download

1. Go to: https://www.xilinx.com/support/download.html
2. Create a free AMD/Xilinx account if you don't have one
3. Download **Vivado ML Standard** — Linux Self-Extracting Web Installer
4. The WebPACK edition (free) fully supports Spartan-7

### 1.2 Install Ubuntu Dependencies

```bash
sudo apt update
sudo apt install -y libtinfo5 libncurses5 libstdc++6 libgtk2.0-0 \
    dpkg-dev build-essential libc6-dev libc6-dev-i386 \
    libxrender1 libxtst6 libxi6 libfreetype6
```

### 1.3 Run Installer

```bash
# Make installer executable
chmod +x Xilinx_Unified_*_Lin64.bin

# Run installer
./Xilinx_Unified_*_Lin64.bin
```

**Installation options:**
- Install location: `/opt/Xilinx/2025.2/Vivado` (or latest version)
- Select: **Vivado ML Standard** (includes Spartan-7 support, no license needed)
- Disk space required: ~50GB

### 1.4 Add Vivado to PATH

Add to your `~/.bashrc`:

```bash
# Xilinx Vivado
export PATH="/opt/Xilinx/2025.2/Vivado/bin:$PATH"
source /opt/Xilinx/2025.2/Vivado/settings64.sh
```

Then reload:

```bash
source ~/.bashrc
```

---

## Step 2: Install Digilent Board Files

```bash
# Navigate to Vivado board files directory
cd /opt/Xilinx/2025.2/Vivado/data/boards/board_files

# Clone Digilent board files
sudo git clone https://github.com/Digilent/vivado-boards.git

# Copy board files to correct location
sudo cp -r vivado-boards/new/board_files/* .

# Verify CMOD S7 is present
ls | grep -i cmod
```

---

## Step 3: Install Programming Tools

### Option A: Digilent Adept2 (Official)

Download from: https://digilent.com/reference/software/adept/start

```bash
# Install Runtime (download .deb first)
sudo dpkg -i digilent.adept.runtime_2.27.9-amd64.deb

# Install Utilities (download .deb first)
sudo dpkg -i digilent.adept.utilities_2.7.1-amd64.deb

# Fix any dependency issues
sudo apt --fix-broken install

# Add udev rules for USB access
sudo usermod -a -G dialout $USER
sudo usermod -a -G plugdev $USER

# Reboot or re-login for group changes to take effect
```

**Test connection:**

```bash
djtgcfg enum
# Should show: Found 1 device(s)
# Device: CmodS7
```

### Option B: openFPGALoader (Lightweight, Open-Source)

```bash
# Install from package manager
sudo apt install -y openfpgaloader

# Or build from source for latest board support
git clone https://github.com/trabucayre/openFPGALoader.git
cd openFPGALoader
mkdir build && cd build
cmake ..
make -j$(nproc)
sudo make install
```

---

## Step 4: USB/JTAG Permissions

Create udev rules for non-root access:

```bash
sudo tee /etc/udev/rules.d/52-digilent.rules << 'EOF'
# Digilent USB devices
SUBSYSTEM=="usb", ATTR{idVendor}=="1443", MODE="0666", GROUP="plugdev"
SUBSYSTEM=="usb", ATTR{idVendor}=="0403", MODE="0666", GROUP="plugdev"
EOF

sudo udevadm control --reload-rules
sudo udevadm trigger
```

---

## Step 5: Project Structure

Create the standard project layout:

```bash
mkdir -p ~/fpga_dev/{src,constraints,output,scripts}
```

```
~/fpga_dev/
├── SETUP.md              # This file
├── src/
│   ├── top.v             # Top-level Verilog module
│   └── *.v               # Other Verilog modules
├── constraints/
│   └── cmod_s7.xdc       # Pin mappings for CMOD S7
├── output/
│   └── *.bit             # Generated bitstreams
└── scripts/
    ├── build.tcl         # Vivado synthesis script
    ├── program.tcl       # Vivado programming script
    └── fpga_api.sh       # Claude Code interface
```

---

## Step 6: TCL Build Script

Create `scripts/build.tcl`:

```tcl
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
```

---

## Step 7: TCL Programming Script

Create `scripts/program.tcl`:

```tcl
# CMOD S7 JTAG Programming Script
# Usage: vivado -mode batch -source scripts/program.tcl

set bitstream "output/my_design.bit"

puts "Opening hardware manager..."
open_hw_manager

puts "Connecting to hardware server..."
connect_hw_server

puts "Opening hardware target..."
open_hw_target

puts "Programming device with: $bitstream"
set_property PROGRAM.FILE $bitstream [current_hw_device]
program_hw_devices [current_hw_device]

puts "Closing connection..."
close_hw_target
disconnect_hw_server
close_hw_manager

puts "============================================"
puts "Programming complete!"
puts "============================================"
```

---

## Step 8: Shell API for Claude Code

Create `scripts/fpga_api.sh`:

```bash
#!/bin/bash
# FPGA Build & Deploy API for Claude Code
# Usage: ./scripts/fpga_api.sh <command>

set -e

# Configuration
VIVADO_VERSION="2025.2"
VIVADO_PATH="/opt/Xilinx/Vivado/${VIVADO_VERSION}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DESIGN_NAME="my_design"

# Source Vivado environment
if [ -f "${VIVADO_PATH}/settings64.sh" ]; then
    source "${VIVADO_PATH}/settings64.sh"
else
    echo "ERROR: Vivado not found at ${VIVADO_PATH}"
    echo "Please update VIVADO_VERSION in this script"
    exit 1
fi

cd "$PROJECT_DIR"

case "$1" in
    build)
        echo "Building FPGA design..."
        vivado -mode batch -nolog -nojournal -source scripts/build.tcl
        echo "Build complete: output/${DESIGN_NAME}.bit"
        ;;
    
    program)
        echo "Programming FPGA via Vivado..."
        vivado -mode batch -nolog -nojournal -source scripts/program.tcl
        ;;
    
    program-adept)
        echo "Programming FPGA via Digilent Adept..."
        djtgcfg prog -d CmodS7 -i 0 -f "output/${DESIGN_NAME}.bit"
        ;;
    
    program-openloader)
        echo "Programming FPGA via openFPGALoader..."
        openFPGALoader -b cmod_s7 "output/${DESIGN_NAME}.bit"
        ;;
    
    check)
        echo "Checking for connected FPGA devices..."
        djtgcfg enum
        ;;
    
    clean)
        echo "Cleaning build artifacts..."
        rm -rf output/*.bit output/*.rpt
        rm -rf .Xil vivado*.jou vivado*.log
        echo "Clean complete"
        ;;
    
    status)
        echo "=== FPGA Project Status ==="
        echo "Project: $PROJECT_DIR"
        echo "Design: $DESIGN_NAME"
        echo ""
        echo "Source files:"
        ls -la src/*.v src/*.sv 2>/dev/null || echo "  (none)"
        echo ""
        echo "Bitstreams:"
        ls -la output/*.bit 2>/dev/null || echo "  (none)"
        echo ""
        echo "Connected devices:"
        djtgcfg enum 2>/dev/null || echo "  (check connection)"
        ;;
    
    *)
        echo "FPGA Build & Deploy API"
        echo ""
        echo "Usage: $0 <command>"
        echo ""
        echo "Commands:"
        echo "  build            - Synthesize, place, route, generate bitstream"
        echo "  program          - Program FPGA via Vivado hardware manager"
        echo "  program-adept    - Program FPGA via Digilent Adept (faster)"
        echo "  program-openloader - Program via openFPGALoader"
        echo "  check            - List connected FPGA devices"
        echo "  clean            - Remove build artifacts"
        echo "  status           - Show project status"
        exit 1
        ;;
esac
```

Make it executable:

```bash
chmod +x ~/fpga_dev/scripts/fpga_api.sh
```

---

## Step 9: CMOD S7 Constraints File

Create `constraints/cmod_s7.xdc`:

```tcl
## CMOD S7 Master Constraints File
## For Digilent CMOD S7 (XC7S25-1CSGA225C)

## Clock Signal (12 MHz)
set_property -dict { PACKAGE_PIN M9  IOSTANDARD LVCMOS33 } [get_ports { clk }]
create_clock -period 83.333 -name sys_clk_pin -waveform {0.000 41.667} [get_ports { clk }]

## LEDs
set_property -dict { PACKAGE_PIN E2  IOSTANDARD LVCMOS33 } [get_ports { led[0] }]
set_property -dict { PACKAGE_PIN K1  IOSTANDARD LVCMOS33 } [get_ports { led[1] }]
set_property -dict { PACKAGE_PIN J1  IOSTANDARD LVCMOS33 } [get_ports { led[2] }]
set_property -dict { PACKAGE_PIN E1  IOSTANDARD LVCMOS33 } [get_ports { led[3] }]

## RGB LED (accent near USB)
set_property -dict { PACKAGE_PIN F2  IOSTANDARD LVCMOS33 } [get_ports { led_r }]
set_property -dict { PACKAGE_PIN D3  IOSTANDARD LVCMOS33 } [get_ports { led_g }]
set_property -dict { PACKAGE_PIN F1  IOSTANDARD LVCMOS33 } [get_ports { led_b }]

## Buttons
set_property -dict { PACKAGE_PIN D2  IOSTANDARD LVCMOS33 } [get_ports { btn[0] }]
set_property -dict { PACKAGE_PIN D1  IOSTANDARD LVCMOS33 } [get_ports { btn[1] }]

## Pmod Header JA (active accent pins accent accent accent accent accent accent)
set_property -dict { PACKAGE_PIN J2  IOSTANDARD LVCMOS33 } [get_ports { ja[0] }]
set_property -dict { PACKAGE_PIN H2  IOSTANDARD LVCMOS33 } [get_ports { ja[1] }]
set_property -dict { PACKAGE_PIN H4  IOSTANDARD LVCMOS33 } [get_ports { ja[2] }]
set_property -dict { PACKAGE_PIN F3  IOSTANDARD LVCMOS33 } [get_ports { ja[3] }]
set_property -dict { PACKAGE_PIN H3  IOSTANDARD LVCMOS33 } [get_ports { ja[4] }]
set_property -dict { PACKAGE_PIN H1  IOSTANDARD LVCMOS33 } [get_ports { ja[5] }]
set_property -dict { PACKAGE_PIN G1  IOSTANDARD LVCMOS33 } [get_ports { ja[6] }]
set_property -dict { PACKAGE_PIN F4  IOSTANDARD LVCMOS33 } [get_ports { ja[7] }]

## GPIO Header Accent (accent accent accent accent accent accent accent accent accent pins accent accent accent accent accent accent accent accent accent accent accent accent accent accent accent accent accent)
## accent accent pins accent 1-48 accent (accent see reference manual for full pinout)

## Configuration
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
```

---

## Step 10: Example Verilog - LED Blink

Create `src/top.v`:

```verilog
// LED Blink Example for CMOD S7
// Blinks all 4 LEDs at ~1Hz using 12MHz clock

module top (
    input  wire       clk,      // 12 MHz clock
    input  wire [1:0] btn,      // 2 buttons
    output reg  [3:0] led,      // 4 LEDs
    output wire       led_r,    // RGB LED red
    output wire       led_g,    // RGB LED green
    output wire       led_b     // RGB LED blue
);

    // Counter for clock division
    // 12MHz / 2^23 ≈ 1.43 Hz
    reg [23:0] counter = 0;
    
    // RGB LED accent off (accent active low on some boards)
    assign led_r = 1'b1;
    assign led_g = 1'b1;
    assign led_b = 1'b1;
    
    always @(posedge clk) begin
        counter <= counter + 1;
        
        // Use top bits of counter for LED pattern
        if (btn[0]) begin
            // Button 0 pressed: all LEDs on
            led <= 4'b1111;
        end else if (btn[1]) begin
            // Button 1 pressed: all LEDs off
            led <= 4'b0000;
        end else begin
            // Normal operation: cycling pattern
            led <= counter[23:20];
        end
    end

endmodule
```

---

## Quick Start Commands

Once everything is installed:

```bash
cd ~/fpga_dev

# Check FPGA is connected
./scripts/fpga_api.sh check

# Build the design
./scripts/fpga_api.sh build

# Program the FPGA
./scripts/fpga_api.sh program-adept

# Or use openFPGALoader (faster)
./scripts/fpga_api.sh program-openloader
```

---

## Claude Code Workflow

With this setup, Claude Code can:

1. **Write Verilog** → Create/edit files in `src/`
2. **Build** → Run `./scripts/fpga_api.sh build`
3. **Program** → Run `./scripts/fpga_api.sh program-adept`
4. **Check status** → Run `./scripts/fpga_api.sh status`
5. **View reports** → Read `output/*_timing.rpt` and `output/*_utilization*.rpt`

---

## Troubleshooting

### Vivado not found
```bash
# Verify installation
ls /opt/Xilinx/Vivado/
# Update VIVADO_VERSION in fpga_api.sh to match
```

### USB permission denied
```bash
# Add user to required groups
sudo usermod -a -G dialout,plugdev $USER
# Logout and login again
```

### Device not found
```bash
# Check USB connection
lsusb | grep -i digilent
# Should show Digilent device

# Check dmesg for errors
dmesg | tail -20
```

### Build fails on timing
- Check `output/*_timing.rpt` for failing paths
- Consider adding `phys_opt_design` before `route_design` in build.tcl

---

## Resources

- [CMOD S7 Reference Manual](https://digilent.com/reference/programmable-logic/cmod-s7/reference-manual)
- [Vivado TCL Scripting Guide (UG894)](https://www.xilinx.com/support/documents/sw_manuals/xilinx2022_2/ug894-vivado-tcl-scripting.pdf)
- [Digilent GitHub - CMOD S7 Examples](https://github.com/Digilent/Cmod-S7)
- [Project F - Vivado TCL Build Scripts](https://projectf.io/posts/vivado-tcl-build-script/)
- [openFPGALoader Documentation](https://trabucayre.github.io/openFPGALoader/)

---

*Last updated: 2026-02-20*
