# USB & Programming Setup for CMOD S7

This documents the USB configuration required to program the Digilent CMOD S7 FPGA on Linux.

---

## Hardware Detection

The CMOD S7 uses an **FTDI FT2232** USB-to-JTAG chip. When plugged in, it appears as:

```bash
$ lsusb | grep -i ftdi
Bus 001 Device 010: ID 0403:6010 Future Technology Devices International, Ltd FT2232C/D/H Dual UART/FIFO IC
```

---

## One-Time Setup (Already Done ✅)

### 1. Add User to Required Groups

```bash
sudo usermod -a -G dialout,plugdev $USER
```

**Note:** Logout/login required for group changes to take effect.

### 2. Create udev Rules for FTDI Devices

```bash
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="0403", MODE="0666", GROUP="plugdev"' | sudo tee /etc/udev/rules.d/99-fpga.rules
```

### 3. Reload udev Rules

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

### 4. Unplug and Replug the FPGA Board

---

## Persistence

| Setting | Location | Persists? |
|---------|----------|-----------|
| Group membership | `/etc/group` | ✅ Yes |
| udev rules | `/etc/udev/rules.d/99-fpga.rules` | ✅ Yes |

**Everything persists across reboots.** No re-configuration needed.

---

## Programming Tools

### openFPGALoader (Recommended)

Installed from source at: `~/openFPGALoader/`

**Program FPGA memory (volatile):**
```bash
openFPGALoader -b cmod_s7 output/my_design.bit
```

**Program SPI flash (persistent across power cycles):**
```bash
openFPGALoader -b cmod_s7 -f output/my_design.bit
```

### Vivado Hardware Manager (Alternative)

Requires Xilinx cable drivers. Use if openFPGALoader has issues:

```bash
source /opt/Xilinx/2025.2/Vivado/settings64.sh
vivado -mode batch -source scripts/program.tcl
```

---

## Troubleshooting

### "unable to open ftdi device: -4"

**Cause:** USB permissions not set correctly.

**Fix:**
```bash
# Check groups
groups $USER  # Should show: dialout plugdev

# Check udev rules
cat /etc/udev/rules.d/99-fpga.rules

# Reload if needed
sudo udevadm control --reload-rules
sudo udevadm trigger

# Unplug/replug board
```

### Board not detected

```bash
# Check USB connection
lsusb | grep -i ftdi

# Check kernel messages (if available)
dmesg | tail -20 | grep -i usb
```

### Vivado can't find hardware target

The Xilinx cable drivers may not be installed. Use openFPGALoader instead, or install drivers:

```bash
cd /opt/Xilinx/2025.2/Vivado/data/xicom/cable_drivers/lin64/install_script/install_drivers
sudo ./install_drivers
```

---

## Quick Reference

```bash
# Build design
cd ~/Development/fpga_dev
./scripts/fpga_api.sh build

# Program FPGA (RAM - clears on power cycle)
openFPGALoader -b cmod_s7 output/my_design.bit

# Program FPGA (Flash - persists across power cycles)
openFPGALoader -b cmod_s7 -f output/my_design.bit

# Check connected devices
lsusb | grep -i ftdi
```

---

## Verified Working Configuration

- **Date:** 2026-02-20
- **OS:** Ubuntu Linux (kernel 6.8.0-94-generic)
- **Vivado:** 2025.2
- **openFPGALoader:** Built from source
- **Board:** Digilent CMOD S7 (XC7S25-1CSGA225C)

---

*First successful build & program: LED blink demo at 4:34 PM EST* 🎉
