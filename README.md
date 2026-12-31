# intel-N95-Hackintosh-Monterey

Intel **N95**（Alder Lake-N，UHD 16EU）小主机运行 **macOS Monterey 12.7.6** 的完整 OpenCore EFI、安装脚本与踩坑记录（**单盘单 macOS**，不含 Windows 双系统内容）。核显由 **WhateverXe 0.9.0 + WhateverXe-Graphics 0.4.6** 驱动（带 Metal 加速与 HiDPI），**不使用 WhateverGreen**。

> 仓库：<https://github.com/zgyhbcz/intel-N95-Hackintosh-Monterey> ｜ 移植到其他 Alder Lake-N 主板时请重新生成 SMBIOS 四码（见第 5 节）。

> 仅用于学习、研究与自己动手的自用折腾。本项目**不包含** macOS 镜像、第三方 pkg 与任何 Apple 版权内容；kext 版权归各上游项目所有（见 [NOTICE.md](NOTICE.md)）。

---

## 1. 这套 EFI 是什么状态

> **范围说明**：本机现为 **480G SATA SSD 单盘 + 单 macOS**（原预装 Windows 已删除，重装 Windows 双系统未成功，仓库不含任何双系统内容）。主机 **M.2 接口物理损坏**，未安装过 M.2 硬盘，NVMe 相关路径未做测试。

**已验证可用（装好并日常使用）**

| 功能 | 状态 |
|---|---|
| OpenCore 1.0.8 RELEASE 引导，开机倒计时 2 秒自动进 macOS | ✅ |
| 核显加速：Intel UHD Graphics（`0x46d2`），VRAM 1536 MB，Metal GPUFamily macOS 2 | ✅ |
| 32 寸 4K 显示器直插**主机 DP 口**：4K HiDPI（"看起来像 2560×1440 @ 60Hz"） | ✅ 固定接法 |
| 有线网卡 RTL8168（RealtekRTL8111 驱动） | ✅ |
| 关机、重启 | ✅（睡眠未实测；BIOS 中 ACPI Sleep 设为 Suspend Disabled） |
| 默认启动项 = macOS（`AllowSetDefault=true` + `RequestBootVarRouting=true`） | ✅ |

**已知不可用 / 有缺陷（上游驱动限制，非配置问题）**

| 问题 | 说明 |
|---|---|
| 板载 **HDMI** 输出颜色错乱 | WhateverXe 0.9.0 的 HDMI(TMDS) 路径未处理 YCbCr / DeepColor，显示器声明 >8bpc 时必花；**不要用 HDMI，固定用 DP** |
| **USB-C（DP Alt Mode）** 无加速 | 落到固件 framebuffer（VRAM 31 MB、无 Metal、无 HiDPI），上游 [#368](https://github.com/b00t0x/WhateverXe/issues/368) |
| 显示器偏好里勾 **HDR** 立刻黑屏 | WhateverXe 只支持 8bpc SDR，HDR 会切 10bit/EDR 管线；**不要开 HDR** |
| **DP / HDMI 音频**无输出 | WhateverXe 0.9.0 未实现显示音频（上游 [#124](https://github.com/b00t0x/WhateverXe/issues/124)、[#165](https://github.com/b00t0x/WhateverXe/issues/165) 进行中）；请用 USB 声卡 / 蓝牙 |
| 3.5mm 模拟音频 | 本机接口物理损坏，已移除 AppleALC（如你的机器接口正常，可自行加回 AppleALC + `alcid`） |
| 偶发多次重启才能进系统 | WhateverXe 上游已知问题（[#250](https://github.com/b00t0x/WhateverXe/issues/250) 类），黑屏时按 CapsLock 判活、等 2–3 分钟 |

**屏幕/显示黑屏后的自救**（分辨率/刷新率/HDR 设错导致）：U 盘安装器（或 Recovery）→ 实用工具 → 终端：

```sh
find /Volumes -maxdepth 7 -iname "com.apple.windowserver*" -delete 2>/dev/null
reboot
```

---

## 2. 硬件与 BIOS

**整机硬件**（本机为杂牌 N95 迷你主机，硬件 ID 均来自装机前采集的原始硬件报告与本机日志）

| 项 | 值 |
|---|---|
| 机型 / BIOS | 主板 `ADL-N Prod`；AMI BIOS 5.27（2023-04-13）；纯 UEFI 启动 |
| CPU | Intel N95（Alder Lake-N，**4 核 4 线程纯 E 核**，基频 1.7 GHz，无超线程；CPUID `B06E0`） |
| 内存 | 8 GB LPDDR5-4800（Micron，板载 4×2 GB） |
| 核显 | Intel UHD Graphics，16 EU；**PCI `8086:46D2`**，PCI 路径 `PciRoot(0x0)/Pci(0x2,0x0)` |
| 硬盘 | **480G SATA SSD**（SATA 控制器 `8086:54D3`，AHCI，无 VMD）；GPT：314.6 MB ESP + 134.2 MB MSR + APFS 容器（单 macOS）。**M.2 接口物理损坏，未安装 M.2/NVMe 硬盘、未做相关测试** |
| 有线网卡 | Realtek **RTL8168 ×2**（`10EC:8168`），驱动 `RealtekRTL8111.kext` |
| 无线网卡 | Intel Dual Band Wireless-AC **7265**（`8086:095A`），驱动 `AirportItlwm 2.3.0`（Monterey 版）；客户端 HeliPort 需自行安装 |
| 蓝牙 | Intel 蓝牙 `8087:0A2A`（IntelBluetoothFirmware 2.4.0 + IntelBTPatcher 2.4.0 + BlueToolFixup 2.7.2） |
| USB 控制器 | 单颗 Intel USB 3.10 xHCI **`8086:54ED`**（`XHCI@14`，设备路径 `_SB.PCI0.XHC`）；USB 2.0 口可用（安装阶段 U 盘插黑色 USB 2.0 口） |
| 声卡 | Realtek ALC269（`HDAUDIO VEN_10EC&DEV_0269`）；**3.5mm 接口物理损坏**，不安装 AppleALC |
| 视频输出 | ① 原生 **DP 口**：加速 + HiDPI 正常，**唯一推荐接法**；② 板载 **HDMI**：WhateverXe 下颜色错乱，不用；③ **USB-C（DP Alt Mode）**：无加速，不用 |
| 显示器 | 32 寸 4K（EDID 名 `U320U`），DP 线接主机 DP 口，HiDPI“看起来像 2560×1440 @ 60Hz”；另有一台 34 寸带鱼屏 TTR P34UG PLUS 用于早前 HDMI 测试 |
| SMBIOS | **Macmini8,1**（最后一代 Intel Mac mini） |

**BIOS 关键项**（若 BIOS 被重置，按此核对）

| 设置 | 值 |
|---|---|
| Secure Boot / CSM | Disabled / Disabled（纯 UEFI） |
| VT-d / VMD | Disabled / 无此选项（SATA 走 AHCI） |
| Above 4G Decoding | Enabled |
| DVMT Pre-Allocated | **96 MB**（原 128 MB，手工改为 96 MB） |
| Resizable BAR | Disabled |
| XHCI Hand-off | Enabled |
| ACPI Sleep State | Suspend Disabled |
| CPU | Turbo Mode Enabled、Boot Performance Mode = Turbo Performance、C-States Enabled、CPU Fan = Full On Mode |

更细的原始硬件 ID（PCI 设备、USB 路径、原始硬件报告等）见 `docs/N95黑苹果-配置与进展.md` 第二节。

---

## 3. ⚠️ 使用前必读：SMBIOS 已打码

仓库里 `EFI/OC/config.plist` 的 SMBIOS 四码已替换为**占位符**：

```text
SystemSerialNumber : XXXXXXXXXXXX
MLB                : XXXXXXXXXXXXXXXXX
SystemUUID         : 00000000-0000-0000-0000-000000000000
ROM                : 000000000000
SystemProductName  : Macmini8,1
```

直接拿这份 config 开机可以进系统，但**必须**换成你自己生成的四码再长期使用，否则：

- Apple 服务（iCloud、App Store、iMessage 等）不可用或冲突；
- 多人共用同一套序列号会被 Apple 限流。

生成方式（用 OpenCore 自带 `macserial`，随 OpenCorePkg RELEASE 发布）：

```text
macserial -m Macmini8,1 -n 1 -s 1 --generate
```

把输出的 `SystemSerialNumber`、`BoardSerialNumber`（即 MLB）填回 `PlatformInfo → Generic`，`SystemUUID` 用新的 `uuidgen` 结果，`ROM` 可填本机有线网卡 MAC 的 6 字节（或随机保持全 0 也可开机）。如需更省事，用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 生成。

---

## 4. 目录结构

```text
.
├── EFI/                        OpenCore 1.0.8 RELEASE，直接放到 ESP 的 \EFI 即可
│   ├── BOOT/
│   │   ├── BOOTx64.efi
│   │   └── .contentVisibility  内容 Disabled，隐藏本 ESP 产生的 "NO NAME" 菜单项
│   └── OC/
│       ├── config.plist        SMBIOS 占位符；Timeout=2；AllowSetDefault=true
│       ├── OpenCore.efi        1.0.8 RELEASE（626,688 B）
│       ├── .contentVisibility  同上
│       ├── ACPI/               SSDT-AWAC / SSDT-EC-USBX / SSDT-PLUG-ALT
│       ├── Drivers/            OpenRuntime / OpenHfsPlus / ResetNvramEntry
│       ├── Kexts/              见下节
│       └── Resources/ Tools/
├── docs/
│   ├── N95黑苹果-配置与进展.md  完整参数、踩坑时间线、换机操作手册（约 41 KB）
│   ├── 使用说明.md              写盘脚本与日常使用说明
│   ├── 下载清单与校验.md        所需镜像/工具来源与 SHA256
│   ├── 版本与MD5清单.md         镜像/工具/驱动包/EFI 的版本与 MD5（含 kext 逐个二进制）
│   ├── hardware-report/         原始硬件报告（已脱敏）+ 采集脚本
│   └── 烧录U盘步骤.md           写安装 U 盘流程
├── install_efi_to_usb.bat      双击 → 自动提权 → 把 EFI 写入 U 盘 ESP（按卷 GUID，无需盘符）
├── install_efi_to_usb.ps1
├── elevated_install.ps1        实际执行者，日志 elevated_install.log
├── NOTICE.md                   第三方 kext 归属与版本
└── LICENSE
```

脚本已改为相对路径（`$PSScriptRoot`），把仓库解压到任意目录、保持 `EFI/` 与三个脚本同级，即可直接双击 `install_efi_to_usb.bat` 写入 U 盘（会跳过没有的 pkg 文件，非致命）。

---

## 5. EFI 要点

**Kernel.Add（顺序即加载顺序）**

| # | Kext | 版本 | 用途 |
|---|---|---|---|
| 1 | Lilu | 1.7.2 | 补丁加载器（≥1.7.2 为 WhateverXe 要求） |
| 2 | VirtualSMC | 1.3.8 | SMC 模拟 |
| 3 | SMCProcessor | 1.3.8 | CPU 传感器 |
| 4 | AMFIAnchor | 0.1.2 | 配合 WhateverXe 所需 |
| 5 | AMFIAnchorInjector | 1.0.0 | 同上 |
| 6 | WhateverXe | 0.9.0 | 核显驱动（**不是 WhateverGreen**） |
| 7 | RealtekRTL8111 | 3.0.200 | 有线网卡 |
| 8 | AirportItlwm | 2.3.0 | Intel 7265 Wi-Fi（Monterey 版，配 HeliPort） |
| 9 | IntelBluetoothFirmware | 2.4.0 | 蓝牙固件 |
| 10 | IntelBTPatcher | 2.4.0 | 蓝牙补丁 |
| 11 | BlueToolFixup | 2.7.2 | 蓝牙 |
| 12 | XHCI-unsupported | 0.9.2 | USB 控制器 |
| 13 | USBToolBox | 1.2.0 | USB 定制 |
| 14 | UTBDefault | 1.0 | 通用 USB 映射（建议换成自己的 UTBMap） |
| 15 | USBInjectAll | 0.8.1 | 已 **Disabled** |

**关键 config 值**

- `boot-args`：`-v -allow3d -disablegfxfirmware keepsyms=1 debug=0x100`
- `csr-active-config`：`03080000`（SIP 关闭部分；`NVRAM → Delete` 含 `csr-active-config`、`secure-boot-model`）
- `Misc → Security`：`SecureBootModel=Disabled`、`DmgLoading=Any`、`ScanPolicy=0`、`AllowSetDefault=true`
- `Misc → Boot`：`Timeout=2`、`HideAuxiliary=false`（显示 Recovery 与 Reset NVRAM）
- `Misc → Debug`：`Target=3`、`SysReport=false`、`AppleDebug/ApplePanic=false`
- `Booter → Quirks`：`EnableWriteUnprotector=true`、`SetupVirtualMap=true`、`RebuildAppleMemoryMap=true`、`SyncRuntimePermissions=true`、`FixupAppleEfiImages=true`、`ProvideCustomSlide=true`、`AvoidRuntimeDefrag=true`、`ResizeAppleGpuBars=-1`；`DevirtualiseMmio=false`、`ProtectUefiServices=false`
- `Kernel → Emulate`：`Cpuid1Data=55060A00000000000000000000000000`、`Cpuid1Mask=FFFFFFFF000000000000000000000000`
- `Kernel → Quirks`：`ProvideCurrentCpuInfo/AppleXcpmCfgLock/AppleCpuPmCfgLock/LapicKernelPanic/DisableIoMapper/DisableLinkeditJettison/PanicNoKextDump/PowerTimeoutKernelPanic=true`，`XhciPortLimit=false`
- `UEFI → Quirks`：`ReleaseUsbOwnership/RequestBootVarRouting/EnableVectorAcceleration=true`
- `UEFI → APFS`：`JumpstartHotPlug=true`
- `PlatformInfo`：`Automatic=true`、`UpdateSMBIOSMode=Create`、`SystemProductName=Macmini8,1`

**ACPI**：`SSDT-AWAC.aml`、`SSDT-EC-USBX.aml`、`SSDT-PLUG-ALT.aml`（Alder Lake-N 不能用普通 SSDT-PLUG）。

**没有的东西（别加回来）**：`WhateverGreen.kext`、`AppleALC.kext`、`WhateverXe-Graphics` 各组件不进 EFI（那是系统 `/Library/Extensions` 里的 pkg）；`DeviceProperties` 为空（WhateverXe 不需要 `ig-platform-id` 注入）；`Kernel.Patch` 为空。

---

## 6. 装好系统后还要做的一步

核显加速需要一个系统级 pkg（EFI 里不含）：

1. 下载 **WhateverXe-Graphics-0.4.6.pkg**（与 WhateverXe 0.9.0 严格配对，不要混用版本；来源：<https://github.com/b00t0x/WhateverXe/releases>）。
2. 拷到 U 盘或放 macOS 系统盘，双击安装，重启。
3. 装完接 **主机 DP 口**：系统报告里应显示 `VRAM 1536 MB`、`Metal GPUFamily macOS 2`，显示器偏好出现 HiDPI 档位（选"看起来像 2560×1440"）。

如果误开 HDR 或分辨率设错黑屏，用第 1 节的终端命令删除 `com.apple.windowserver*.plist` 恢复。

---

## 7. 踩坑速查（详细见 docs/）

| 现象 | 根因 / 解决 |
|---|---|
| 卡 `EXITBS:START` | Booter quirk 要：`SetupVirtualMap=true`、`EnableWriteUnprotector=true`、`DevirtualiseMmio=false`、`ProtectUefiServices=false`；`DmgLoading=Any` 且 `csr-active-config` 进 `NVRAM→Delete` |
| 卡 `still waiting for a root device` | USB 映射：USBToolBox + UTBDefault（本仓库已处理） |
| 菜单里多一个 `NO NAME` 项 | 是 SSD 的 ESP 卷标为空 → OpenCore 扫描它的 `BOOTx64.efi` 生成通用条目。在 `EFI\BOOT`、`EFI\OC` 放 `.contentVisibility`（**内容严格写 `Disabled`**）即可隐藏 |
| Ctrl+Enter 设默认没反应 | `config.plist` 的 `Misc→Security→AllowSetDefault` 必须为 `true`（同时 `RequestBootVarRouting=true`）；键盘 `=` 键等效 |
| 启动菜单出现很慢 | 用 OpenCore RELEASE 版 + `Debug.Target=3`、`SysReport=false`、`AppleDebug/ApplePanic=false`（DEBUG 版会写日志拖慢） |
| 显示器分辨率/HDR 设错黑屏 | 删 `com.apple.windowserver*.plist`（见上） |
| HDMI 颜色错乱 | 用 DP 口；不要插 HDMI |
| USB-C 口字很小、无缩放 | USB-C DP Alt 无加速，换 DP 口 |
| 声音出不来 | DP/HDMI 音频 WhateverXe 未实现；用 USB 声卡或蓝牙 |
| OpenCore 菜单中文/用 UEFI Shell 清 NVRAM 项 | `bcfg boot dump` / `bcfg boot rm <N>` |

> 写 U 盘脚本（`elevated_install.ps1`）会：按卷 GUID 直写 ESP、不占用盘符、写前备份 U 盘根目录的 `opencore-*.txt` 到 `oclogs/`、写后比对 config 的 SHA256。需要管理员权限（双击 bat 后点 UAC 的"是"）。

---

## 8. 过程参考的同类案例（N100 / N97）

Alder Lake-N 平台的 N95/N97/N100 小主机在固件、纯 E 核 CPU 和 UHD 核显上与 N95 高度同源，因此本项目在早期定参阶段参考了社区中 N100、N97 的黑苹果案例，再结合本机日志逐项实测收敛，没有直接套用任何一份现成 EFI：

- **N100 案例（`udonsari0101/t8plus-n100-hackintosh`）**：其 `config.plist` 与文档是本项目调整 Booter quirk 的主要参照。`SetupVirtualMap=true`、`EnableWriteUnprotector=true`、`DevirtualiseMmio=false`、`ProtectUefiServices=false` 以及 `LapicKernelPanic`、`AppleCpuPmCfgLock` 等组合来自该机型的 N100 实测配置，解决了本机卡 `EXITBS:START` 的问题（此前照搬 Z690 桌面教程的 quirk 组合不适用）。
- **N97 等 N100 同级小主机案例**：用于交叉验证 Alder Lake-N 的通用做法——纯 E 核需要 `ProvideCurrentCpuInfo` 与 `AppleXcpmCfgLock`/`AppleCpuPmCfgLock`，ACPI 用 `SSDT-PLUG-ALT.aml` 而非普通 `SSDT-PLUG.aml`，核显走 WhateverXe 路线而禁用 WhateverGreen，SMBIOS 选末代 Intel Mac mini（`Macmini8,1`）。
- **取舍原则**：参考案例只提供起点。不同 N95/N97/N100 主板的 BIOS、端口和 ACPI 均有差异，本仓库最终值以本机 DEBUG 日志（`opencore-*.txt`）、`ocvalidate` 和实物测试为准；与参考案例的逐项差异见 `docs/N95黑苹果-配置与进展.md` 第九节。
