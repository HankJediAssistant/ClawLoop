#!/bin/bash
# FPGA Build & Deploy API for Claude Code
# Usage: ./scripts/fpga_api.sh <command>

set -e

# Configuration
VIVADO_VERSION="2025.2"
VIVADO_PATH="/opt/Xilinx/${VIVADO_VERSION}/Vivado"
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
