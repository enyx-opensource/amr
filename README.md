##### Copyright (C) 2025 - 2026 Advanced Micro Devices, Inc.  All rights reserved.

##### SPDX-License-Identifier: MIT

# AMR - Adaptive Management Runtime

[![License](https://img.shields.io/badge/license-MIT-green)](./LICENSE)
[![Introduction](https://img.shields.io/badge/-1._Introduction-informational)](#1-introduction)
[![Test](https://img.shields.io/badge/-2._Test-important)](#2-test)
[![Glossary](https://img.shields.io/badge/-3._Glossary-yellow)](#3-glossary)
[![References](https://img.shields.io/badge/-4._References-lightgrey)](#4-references)
[![Fork](https://img.shields.io/badge/-5._About_this_fork-orange)](#5-about-this-fork)

> **Fork notice.** This is a fork of [Xilinx/amr](https://github.com/Xilinx/amr) with a V80LL profile, build and packaging improvements and a few
> changes specific to our designs. It is not an official AMD release. See [About this fork](#5-about-this-fork).

### 1. Introduction

Adaptive Management Runtime (AMR) is the next-generation platform software stack for Alveo V80 and RAVE product lines designed to enable a more modular, software-defined approach to system bring-up and device management. In contrast to the legacy AVED model (for V80) - where platform initialization, management functions, and programmable logic (PL) were tightly coupled within a single, static configuration - AMR decouples control, configuration, and application layers through a lightweight runtime and mailbox-based communication model. This allows the platform to boot with minimal dependencies and dynamically load or reconfigure functionality (such as PL images) at runtime. The result is improved flexibility for partial and segmented configurations, more robust system control without reliance on PL-based mechanisms, and a clearer separation between infrastructure and application logic. For users, this translates into faster iteration, easier integration into automated workflows, and a more scalable foundation for deploying and managing Alveo V80 and RAVE systems in production environments.


For more detailed information on architecture, APIs, and usage guides, see **[AMR Docs](https://xilinx.github.io/amr-docs/)**.

### 2. Test

**Usage:**

The following table lists available AMI commands. Use `--help` with any command for detailed usage information.


| #  | Category | Operation      | Command                                                                   | Description                       |
|:---|:---------|:---------------|:--------------------------------------------------------------------------|:----------------------------------|
| 1  | AMI      | Help           | `ami_tool --help`                                                         | Display AMI help                  |
| 2  | AMI      | Version        | `ami_tool --version`                                                      | Display AMI version               |
| 3  | AMI      | Overview       | `ami_tool overview`                                                       | Display AMI overview              |
| 4  | AMI      | PCIe Info      | `ami_tool pcieinfo -d <b:d.f>`                                            | Display PCIe information          |
| 5  | AMI      | Reload         | `sudo ami_tool reload -d 1 -t driver`                                     | Reload driver/pci/sbr             |
| 6  | EEPROM   | Read           | `ami_tool eeprom_rd -d <b:d.f> -a 0 -l 4`                                 | Read bytes from EEPROM            |
| 7  | EEPROM   | Mfg Info       | `ami_tool mfg_info -d <b:d.f>`                                            | Read manufacturing information    |
| 8  | OSPI     | CfgMem Info    | `ami_tool cfgmem_info -d <b:d.f> -t primary`                              | Read config memory information    |
| 9  | OSPI     | CfgMem Flags   | `ami_tool cfgmem_flags_rd -d <b:d.f> -t primary -p 2`                     | Read config memory information    |
| 10 | OSPI     | CfgMem Flags   | `ami_tool cfgmem_flags_wr -d <b:d.f> -t primary -p 2 -i <on/off>`         | Write config memory information   |
| 11 | OSPI     | CfgMem Program | `sudo ami_tool cfgmem_program -d <b:d.f> -i <OSPI image> -p 1 -t primary` | Program PDI bitstream onto device |
| 12 | OSPI     | CfgMem FPT     | `sudo ami_tool cfgmem_fpt -d <b:d.f> -t primary -i <fpt_file>`            | Program FPT onto OSPI             |
| 13 | OSPI     | CfgMem Copy    | `sudo ami_tool cfgmem_copy -d 1 -i primary:0 -p primary:1`                | Copy partition to another         |
| 14 | OSPI     | Device Boot    | `sudo ami_tool device_boot -d <b:d.f> -p 0`                               | Set device boot partition         |
| 15 | PL       | PDI Program    | `sudo ami_tool pdi_program -d <b:d.f> -i <pdi>`                           | Program partial PDI               |
| 16 | APU      | PDI Program    | `sudo ami_tool pdi_program -d <b:d.f> -i <apu_linux.pdi> -a`              | Download APU image                |
| 17 | RPU      | PDI Program    | `sudo ami_tool pdi_program -d <b:d.f> -i <rpu1.pdi> -r`                   | Download RPU1 image               |
| 18 | Sensor   | Read Sensors   | `ami_tool sensors -d <b:d.f>`                                             | Get sensor values                 |
| 19 | Debug    | Verbosity      | `ami_tool debug_verbosity -d <b:d.f> -l debug`                            | Set log level                     |

### 3. Glossary

| Name | Description                             |
| :----| :---------------------------------------|
| AMC  | Adaptive Management Controller          |
| AMI  | Adaptive Management Interface           |
| AMR  | Adapative Management Runtime            |
| BDF  | Bus Device Function                     |
| FPT  | Flash Partition Table                   |
| OSPI | Octal SPI (Serial Peripheral Interface) |
| RPU  | Realtime Processing Unit                |
| PF   | PCIe Physical Function                  |
| PL   | Programmable Logic                      |
| UUID | Universal Unique Identifier             |


### 4. References

1. [Versal ACAP Technical Reference Manual](https://docs.xilinx.com/r/en-US/am011-versal-acap-trm/Introduction)
2. [AMD Embedded+](https://www.amd.com/en/products/embedded/embedded-plus.html)
3. [AMR Docs](https://xilinx.github.io/amr-docs/)
4. [AVED: For legacy AVED solution for Alveo V80, please refer to this link](https://github.com/Xilinx/AVED)

### 5. About this fork

This repository is a fork of [Xilinx/amr](https://github.com/Xilinx/amr), based on the upstream tag `xilinx_v2026.2`.
The changes are kept as small, separate commits on top of the upstream history, so that they can be reviewed one by one and proposed upstream.
Commits that only make sense for our own designs are prefixed with `[EXEGY specific]`: skip them with
`git log --invert-grep --grep='EXEGY specific'` or leave them out when cherry-picking.

#### What differs from upstream

| Area | Change |
|:-----|:-------|
| AMC firmware | `v80ll` profile (same device and OSPI flash as the V80). Its hardware comes from an XSA you provide: build with `-xsa` or `-sdt` |
| AMC firmware | The temperature of a module is read according to its type (QSFP, SFP with or without diagnostics), so a SFP in a QSA no longer reads as 105 C |
| Build script | `-designs <path or url>` (alias `-internal`), `-output <dir>`, `-jobs <n>`; Vivado, Vitis and the R5 compiler are taken from the environment |
| AMI packages | `build_driver.sh` builds the `ami`, `amitool` and `libami` packages without the hardware and firmware stages; `-format <deb\|rpm\|all>` and `-release <string>` select the format and the release |
| AMI DKMS module | Built for the kernel DKMS asks for, not the running one; built without the verbose logging (`AMI_DEBUG=0`) |
| `[EXEGY specific]` | The AMC writes the MAC base address, the FPGA temperature and the FPGA DNA to registers of the PL, enabled by `HAL_PL_MAC_REGS_FEATURE` in the `v80` and `v80ll` profiles. Set it to `0` if your design has no such registers |

#### Build the AMI packages

```bash
# deb packages (default), rpm packages, or both; needs the kernel headers of the running kernel
./build_driver.sh -format deb -output /tmp/ami
./build_driver.sh -format rpm -output /tmp/ami

# or call the script directly, for another kernel and a fixed release
KERNEL_DIR=/usr/src/linux-headers-<version> sw/AMI/scripts/build.sh -driver ami -format deb -release 1
```

The packages are `ami` (kernel driver, built by DKMS at install time), `amitool` and `libami`, named `ami_<version>-0.<git hash>.<release>`.
Without `-release`, the release is the build date. The driver can be loaded with `sudo modprobe ami` once the DKMS module is built.

#### Build the firmware

```bash
./build.sh -profile v80 -xsa /path/to/design.xsa      # or -sdt <path>
./build.sh -profile v80ll -xsa /path/to/design.xsa    # the v80ll profile needs an XSA or an SDT
./build.sh -profile v80 --designs ../amr_vivado_designs   # build the hardware from a designs repository
```

#### Licenses

The repository is under the MIT license (see `LICENSE.md`). The AMI kernel driver files carry their own `GPL-2.0-only` SPDX identifier.

#### Contributing

Open an issue or a pull request on this repository. Changes that are not specific to our designs are good candidates to be proposed to [Xilinx/amr](https://github.com/Xilinx/amr).

