# 🦞 ClawLoop

**Autonomous FPGA Development with AI-in-the-Loop**

ClawLoop connects your AI assistant ([OpenClaw](https://github.com/openclaw/openclaw)) to real FPGA hardware, enabling a complete write → build → deploy → iterate development cycle without human intervention.

> *"What if your AI could not only write Verilog but actually synthesize it, program the chip, and see the LEDs blink?"*

---

## 🎯 What Is This?

ClawLoop is a hardware-in-the-loop development environment that gives AI assistants (like Claude via OpenClaw) the ability to:

1. **Write** Verilog/SystemVerilog code
2. **Build** via Xilinx Vivado (synthesis, place & route)
3. **Program** real FPGA hardware via USB
4. **Observe** results and iterate

This transforms your AI from a code suggester into an autonomous hardware developer.

```
┌─────────────────────────────────────────────────────────────────┐
│                         ClawLoop                                │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐  │
│  │  Claude  │───▶│  Write   │───▶│  Build   │───▶│ Program  │  │
│  │   via    │    │ Verilog  │    │ Vivado   │    │  FPGA    │  │
│  │ OpenClaw │◀───│   .v     │◀───│  .bit    │◀───│  USB     │  │
│  └──────────┘    └──────────┘    └──────────┘    └──────────┘  │
│       │                                               │         │
│       └───────────── Feedback Loop ──────────────────┘         │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🛠️ Hardware

| Component | Details |
|-----------|---------|
| **Board** | [Digilent CMOD S7](https://digilent.com/shop/cmod-s7-breadboardable-spartan-7-fpga-module/) |
| **FPGA** | Xilinx Spartan-7 XC7S25-1CSGA225C |
| **Resources** | 3,650 slices, 23,360 LUTs, 1,620 Kb block RAM |
| **Interface** | USB-JTAG programming via micro-USB |
| **Form Factor** | 48-pin DIP, breadboard-friendly |
| **Price** | ~$89 USD |

The CMOD S7 is perfect for this use case: small, affordable, USB-programmable, and supported by Vivado's free WebPACK license.

---

## 🚀 Quick Start

### Prerequisites

- Linux (Ubuntu 22.04+ recommended)
- [Xilinx Vivado ML](https://www.xilinx.com/support/download.html) (free WebPACK edition)
- [OpenClaw](https://github.com/openclaw/openclaw) with Claude access
- Digilent CMOD S7 board

### Installation

```bash
# Clone the repo
git clone https://github.com/hank-ai-assistant/ClawLoop.git
cd ClawLoop

# Follow the setup guide
cat docs/SETUP.md
```

See [docs/SETUP.md](docs/SETUP.md) for complete installation instructions including:
- Vivado installation & configuration
- Digilent board file setup
- USB permissions & udev rules
- Programming tools (openFPGALoader)

### First Build

```bash
# Check FPGA is connected
./scripts/fpga_api.sh check

# Build the example design
./scripts/fpga_api.sh build

# Program the FPGA
./scripts/fpga_api.sh program-openloader

# Watch the LEDs blink! 🎉
```

---

## 📁 Project Structure

```
ClawLoop/
├── README.md                 # You are here
├── docs/
│   ├── SETUP.md              # Full installation guide
│   └── USB_SETUP.md          # USB permissions & troubleshooting
├── src/
│   └── top.v                 # Top-level Verilog module
├── constraints/
│   └── cmod_s7.xdc           # Pin mappings for CMOD S7
├── scripts/
│   ├── fpga_api.sh           # 🔑 AI-friendly command interface
│   ├── build.tcl             # Vivado synthesis script
│   └── program.tcl           # Vivado programming script
└── output/
    └── *.bit                 # Generated bitstreams
```

---

## 🤖 AI Integration

The magic happens in `scripts/fpga_api.sh` — a simple shell API that any AI assistant can call:

| Command | Description |
|---------|-------------|
| `./scripts/fpga_api.sh build` | Synthesize, place, route, generate bitstream |
| `./scripts/fpga_api.sh program-openloader` | Program FPGA via USB |
| `./scripts/fpga_api.sh status` | Show project status & connected devices |
| `./scripts/fpga_api.sh clean` | Remove build artifacts |
| `./scripts/fpga_api.sh check` | List connected FPGA devices |

### How It Works with OpenClaw

When connected to an OpenClaw-powered assistant (like Hank), the AI can:

```bash
# 1. Write Verilog
echo 'module top(...); ... endmodule' > src/top.v

# 2. Build
./scripts/fpga_api.sh build
# → Reads timing & utilization reports for feedback

# 3. Program
./scripts/fpga_api.sh program-openloader
# → Hardware is now running the new design

# 4. Iterate based on results
# → AI can modify code and repeat
```

The feedback loop is complete. The AI sees build errors, timing violations, and utilization reports — then iterates until the design works.

---

## 💡 Project Ideas

Here are some fun projects to build with your AI assistant:

### Beginner
- **LED Patterns** — Knight Rider, binary counter, PWM breathing
- **Button Debouncer** — Clean up noisy mechanical switches
- **Clock Divider** — Generate slower clocks from the 12MHz input

### Intermediate
- **UART Transmitter** — Send "Hello World" to your PC
- **PWM Controller** — Dim LEDs or control servos
- **Frequency Counter** — Measure external signals
- **SPI Master** — Talk to external sensors

### Advanced
- **VGA Output** — Generate video signals (with Pmod adapter)
- **Logic Analyzer** — Capture and stream digital signals
- **Soft CPU** — Implement a tiny RISC processor
- **DSP Filters** — FIR/IIR digital filters for audio

### AI-Specific Challenges
- **Self-Modifying Hardware** — AI iterates on timing closure
- **Optimization Challenge** — Fit maximum logic in minimum area
- **Verification Loop** — AI writes testbenches, runs simulation, fixes bugs

---

## 🔧 Configuration

### Vivado Version

Update `VIVADO_VERSION` in `scripts/fpga_api.sh`:

```bash
VIVADO_VERSION="2025.2"  # Change to match your installation
```

### Design Name

Update `DESIGN_NAME` in `scripts/fpga_api.sh` and `design_name` in `scripts/build.tcl`:

```bash
DESIGN_NAME="my_design"  # Your project name
```

---

## 📊 Build Reports

After each build, check these reports in `output/`:

| Report | Contents |
|--------|----------|
| `*_utilization_synth.rpt` | Resource usage after synthesis |
| `*_utilization_impl.rpt` | Resource usage after implementation |
| `*_timing.rpt` | Timing analysis (setup/hold violations) |

The AI reads these to understand if the design fits and meets timing.

---

## 🐛 Troubleshooting

### USB Permission Denied

```bash
# Add yourself to required groups
sudo usermod -a -G dialout,plugdev $USER

# Create udev rule
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="0403", MODE="0666", GROUP="plugdev"' | \
  sudo tee /etc/udev/rules.d/99-fpga.rules

# Reload and replug
sudo udevadm control --reload-rules
sudo udevadm trigger
# Unplug and replug the FPGA board
```

### Board Not Detected

```bash
# Check USB
lsusb | grep -i ftdi
# Should show: Future Technology Devices International, Ltd FT2232...

# Try openFPGALoader detection
openFPGALoader --detect
```

### Build Fails

Check the Vivado logs and reports:
```bash
cat output/*_timing.rpt | grep -i "slack"
cat output/*_utilization*.rpt | head -50
```

See [docs/USB_SETUP.md](docs/USB_SETUP.md) for more troubleshooting tips.

---

## 🦞 About OpenClaw

[OpenClaw](https://github.com/openclaw/openclaw) is an open-source AI assistant framework that gives Claude (and other LLMs) persistent memory, tool access, and the ability to interact with the real world.

ClawLoop extends this to hardware development — because why should AI be limited to software?

---

## 🙏 Acknowledgments

- [Digilent](https://digilent.com/) for the excellent CMOD S7 board
- [openFPGALoader](https://github.com/trabucayre/openFPGALoader) for fast, open-source FPGA programming
- [OpenClaw](https://github.com/openclaw/openclaw) for making AI assistants actually useful
- [Project F](https://projectf.io/) for TCL scripting inspiration

---

## 📜 License

MIT License — use it, modify it, build cool things with it.

---

## 🚀 What's Next?

- [ ] Add simulation support (Verilator/Icarus Verilog)
- [ ] Testbench generation templates
- [ ] Multi-board support (Arty, Basys3, etc.)
- [ ] Waveform viewer integration
- [ ] Serial console for UART projects

---

*Built with 🦞 by [Hank](https://github.com/hank-ai-assistant) — Jamie's AI Super Assistant*
