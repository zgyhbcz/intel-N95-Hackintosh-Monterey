# 原始硬件报告（已脱敏）

本目录是 N95 主机装机前在原 Windows 10（19045）环境下用 `collect_n95_info.ps1` 采集的原始硬件报告，是 `README.md` 硬件表与 `docs/N95黑苹果-配置与进展.md` 第二节的**一手依据**。

| 文件 | 说明 |
|---|---|
| `N95-HardwareReport-20261230-105221.txt` | 采集于 2026-12-30 10:52:21 的完整报告（10 个大项，225 行），已脱敏 |
| `collect/collect_n95_info.ps1` | 采集脚本（PowerShell，UTF-8 BOM），可在任意 Windows / PE 上重新运行 |
| `collect/collect_n95_info.bat` | 双击启动器（自动请求管理员权限） |
| `collect/使用说明.txt` | 脚本自带的使用说明 |

## 脱敏了哪些内容

| 原字段 | 处理 |
|---|---|
| 计算机名（原为中文主机名） | → `<HOSTNAME>` |
| 系统 UUID | → `<REDACTED-UUID>` |
| 两张有线网卡、无线网卡、蓝牙 PAN 的 MAC | → `XX:XX:XX:XX:XX:01` ~ `04`（保留顺序，可区分设备） |
| SSD 具体型号 | → `<480G SATA SSD>`（只保留容量与接口，设备实例 ID 同步替换） |
| SSD 序列号（SMART / 设备序列） | → `<REDACTED-SSD-SERIAL>` |
| U 盘（JMicron 桥）序列号与设备实例 ID | → `<REDACTED-USB-SERIAL>` |
| 读卡器 USB 序列号 | → `<REDACTED-READER-SERIAL>` |
| 音频端点 GUID（`SWD\MMDEVAPI\{...}`） | → `<REDACTED-AUDIO-ENDPOINT-GUID>` |

**保留未动的**：主板 / BIOS 版本（`ADL-N`、`ADL-N Prod`、AMI 5.27）、CPU 与 CPUID（`BFEBFBFF000B06E0`）、内存与频率、全部 PCI ID 与 SUBSYS（`8086:46D2`、`54ED`、`54D3`、`10EC:8168`、`8086:095A` 等）、HDAUDIO codec ID（`10EC:0269`、`8086:281C`）、显示器 EDID 型号（`TTR P34UG PLUS`，序列字段原本即为全 0）、ACPI 设备列表与表签名、分区结构。这些是配置 OpenCore 所需、且不指向个人的信息。

## 报告中的关键结论（与文档对应）

- **核显**：`PCI\VEN_8086&DEV_46D2`（UHD 16EU）→ WhateverXe 目标设备。
- **USB**：仅一颗 xHCI `8086:54ED`（USB 3.10）→ 需要 USBToolBox + UTBDefault 映射。
- **SATA**：`8086:54D3`，AHCI，无 VMD / RAID → 不需要 VMD 相关补丁。
- **网卡**：RTL8168 ×2（`10EC:8168`）+ 无线 AC 7265（`8086:095A`）→ RealtekRTL8111、AirportItlwm。
- **蓝牙**：`USB\VID_8087&PID_0A2A` → IntelBluetoothFirmware + IntelBTPatcher + BlueToolFixup。
- **声卡**：HDAUDIO `VEN_10EC&DEV_0269`（Realtek ALC269）→ 本机 3.5mm 口坏，未用 AppleALC。
- **ACPI**：表签名为 `ALASKA`，4 个同构 N95 处理器对象；配合 `SSDT-PLUG-ALT.aml` / `SSDT-AWAC.aml` / `SSDT-EC-USBX.aml`。
- **内存**：LPDDR5-4800，Micron 4×2 GB 板载（报告显示 8 个插槽位，其中 4 个有值）。
- **启动环境**：报告采集时 Secure Boot=False、UEFI 启动、BitLocker 已解密。

> 报告采集于装机之前（当时机器上还是原预装 Windows 10），其中"磁盘 1 / D: 卷标 WEPE128G"是当时挂着的 PE U 盘；当前为 **480G SATA SSD 单盘 + 单 macOS（EFI + MSR + APFS 容器），无 Windows 分区与双系统**。另：主机 **M.2 接口物理损坏**，未安装 M.2 硬盘测试。详细以 `docs/N95黑苹果-配置与进展.md` 为准。
