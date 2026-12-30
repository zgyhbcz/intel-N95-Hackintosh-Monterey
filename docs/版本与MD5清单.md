# 版本与 MD5 校验清单

> 最后核对：2026-12-31 01:20（本机实测计算）　|　MD5 均为 32 位小写十六进制。
> 用途：换电脑或重新下载时核对镜像、工具、驱动包与最终 EFI 是否与本项目一致。
> 说明：第三方发布页同时提供 SHA256 的（WhateverXe、WhateverXe-Graphics、Etcher），一并列出以便双重核对。

## 1. 安装镜像

| 文件 | 版本 | 大小（字节） | MD5 | 备注 |
|---|---|---|---|---|
| `Hackintosh.club macOS Monterey 12.7.6.dmg` | macOS 12.7.6（21H1320），hackintosh.club 集成版 | 13,141,689,630 | `328d3efc94c3842bcffba1e0c203bc55` | 与作者随附的 MD5 文本一致 ✅（原文件名为 `.dmg.pdf` 防和谐，已改回 `.dmg`） |
| `macOS-12.7.6-raw.img` | 同上，经 dmg2img 1.6.7 转换 | 15,000,020,480 | `baeff5e7f85d3f3a1429d2efbaea632c` | Etcher 实际写入 U 盘的未压缩镜像；由 DMG 转换可复现 |

镜像自带通用 OpenCore EFI，**不能直接给 N95 用**，需替换为本仓库 `EFI/`。

## 2. 写盘 / 转换 / 配置工具

| 工具 | 版本 | 文件 | 大小（字节） | MD5 | 备注 |
|---|---|---|---|---|---|
| balenaEtcher | 2.1.12 | `Etcher-2.1.12.Setup.exe` | 273,744,536 | `b7fd5b2d34e3431ada882bb02f04bd1c` | SHA256 `6d05593b1b08ae886ff85c4bb70db494d7c628538b18aecd54a436fcb19c078e` |
| dmg2img | 1.6.7 (win32) | `dmg2img.exe` | 112,128 | `50a34ebcd775a373ad1a0d52949199e6` | 发布包 `dmg2img-win32.zip`（64,462 B）MD5 `1fef7e5e9c69dd2268561d61e126310b` |
| ocvalidate | OpenCorePkg 1.0.8 | `ocvalidate.exe` | 633,979 | `e8c5aed7519de1c721730c135498a1dd` | 来自 `OpenCore-1.0.8-RELEASE.zip` 的 `Utilities/ocvalidate/` |
| macserial | OpenCorePkg 1.0.8 | `macserial.exe` | 378,407 | `3bd7d2add65d8de922dcd12e8d2d136a` | 来自同一 zip 的 `Utilities/macserial/`，用于生成 / 校验 `Macmini8,1` 四码 |

## 3. OpenCore 与最终 EFI 核心文件

| 文件 | 版本 | 大小（字节） | MD5 |
|---|---|---|---|
| `OpenCore-1.0.8-RELEASE.zip` | 1.0.8 RELEASE | 10,544,084 | `c8dcc4061c00f291070cac52f87a0ce9` |
| `OpenCore-1.0.8-DEBUG.zip` | 1.0.8 DEBUG | 11,931,199 | `5ea286e9034948386be165409274d383` |
| `EFI/BOOT/BOOTx64.efi` | 1.0.8 RELEASE | 24,576 | `700d07461eaa8b34ba28fc429f10ca09` |
| `EFI/OC/OpenCore.efi` | 1.0.8 RELEASE | 626,688 | `d5533fad9aec1cfc42cf8ec15df75dfa` |
| `EFI/OC/config.plist`（仓库内，SMBIOS 已打码为占位符） | — | 24,625 | `1798971bb1aef1038f241e588d77431d` |
| `EFI/OC/Drivers/OpenRuntime.efi` | 1.0.8 | 24,576 | `30607dbed88a220610cf659c371000bf` |
| `EFI/OC/Drivers/OpenHfsPlus.efi` | 1.0.8 | 40,960 | `6f1f71914b71b82bcc50af75ff6b4c5f` |
| `EFI/OC/Drivers/ResetNvramEntry.efi` | 1.0.8 | 45,056 | `597fb9adea3b90728673d251768610a3` |
| `EFI/OC/ACPI/SSDT-AWAC.aml` | OpenCore 1.0.8 样例 | 78 | `b185947031e364ca05249f2e2d406969` |
| `EFI/OC/ACPI/SSDT-EC-USBX.aml` | OpenCore 1.0.8 样例 | 306 | `0200150266086b321a3217ff48a0994d` |
| `EFI/OC/ACPI/SSDT-PLUG-ALT.aml` | OpenCore 1.0.8 样例（Alder Lake-N 必需） | 4,121 | `d73483b77eec0a9e67dbd10dda4009d3` |
| `N95-EFI.zip`（工作目录打包，含上述全部 40 个文件） | 2026-12-31 00:55 重建 | 28,048,339 | `60352ac6358e98c908bf00c196231046` |

> `N95-EFI.zip` 内含文件时间戳，重新打包后 MD5 会变化；请以解压后逐个文件的 MD5 为准。DEBUG 版 OpenCore 仅用于排查启动问题（本项目卡 `EXITBS:START` 时使用），日常配置为 RELEASE。

`EFI/` 合计 32,390,748 字节（约 30.9 MiB），共 40 个文件；另外 `EFI/BOOT/.contentVisibility`、`EFI/OC/.contentVisibility` 各 8 字节，内容为 `Disabled`。

## 4. 核显驱动（WhateverXe 套件）

| 文件 | 版本 | 大小（字节） | MD5 | 上游 SHA256 |
|---|---|---|---|---|
| `WhateverXe-0.9.0-RELEASE.zip`（进 EFI） | 0.9.0 | 2,332,586 | `684e9271d210f1bd1fa0bfa0fb4b016d` | `cd360df8065b0a4a2ee360885f3b4eff20736e8a9a4dccc229e9bafc14c33e28` ✅ |
| `WhateverXe-Graphics-0.4.6.pkg`（装进系统 `/Library/Extensions`） | 0.4.6 | 95,417,440 | `651f448440060e7f28cda428afe565d8` | `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933` ✅ |
| `AMFIAnchor-0.1.2-Release.zip` | 0.1.2 | 26,547 | `a1e8d9f1c5d4372d0ad41a8ebb403fd4` | 上游未提供 SHA256 |

版本配对关系：WhateverXe **0.9.0** ↔ WhateverXe-Graphics **0.4.6** ↔ Lilu ≥ **1.7.2** ↔ AMFIAnchor **0.1.2** + AMFIAnchorInjector **1.0.0**。不要混用其他版本组合。

## 5. 最终 EFI 内的 kext（逐个主二进制 MD5）

`MD5` 列为该 kext 的 `Contents/MacOS/<CFBundleExecutable>` 主二进制（Info.plist 内的版本号一并列出）；仅含 Info.plist 的 injector 类 kext 无二进制，标注「—」。

| Kext | Bundle ID | 版本 | 主二进制大小（字节） | 主二进制 MD5 | 来源包 |
|---|---|---|---|---|---|
| Lilu.kext | `as.vit9696.Lilu` | 1.7.2 | 527,456 | `0c2564f8fe0e189a651a5b29412197f4` | `Lilu-1.7.2-RELEASE.zip` |
| VirtualSMC.kext | `as.vit9696.VirtualSMC` | 1.3.8 | 245,408 | `1b94336aabfa09db66d70cee3ac6cd5f` | `VirtualSMC-1.3.8-RELEASE.zip` |
| SMCProcessor.kext | `as.vit9696.SMCProcessor` | 1.3.8 | 49,968 | `02fcf365ab75bc6cd1c7e9c72bf35a19` | `VirtualSMC-1.3.8-RELEASE.zip` |
| AMFIAnchor.kext | `org.b00t0x.AMFIAnchor` | 0.1.2 | 56,136 | `e60149c538c4e332dda62c164c6b57f4` | `AMFIAnchor-0.1.2-Release.zip` |
| AMFIAnchorInjector.kext | `org.b00t0x.AMFIAnchorInjector` | 1.0.0 | — | —（仅 Info.plist） | AMFIAnchor 0.1.2 源码树 `Injectors/` |
| WhateverXe.kext | `org.b00t0x.WhateverXe` | 0.9.0 | 1,865,936 | `385e37e012902041c2789aa98e4bfe53` | `WhateverXe-0.9.0-RELEASE.zip` |
| RealtekRTL8111.kext | `com.insanelymac.RealtekRTL8111` | 3.0.200 | 582,304 | `ab40b84c5b472ba1b567dbc4d7f52c66` | `RealtekRTL8111-V3.0.2.zip` |
| AirportItlwm.kext | `com.zxystd.AirportItlwm` | 2.3.0（Monterey 版） | 16,132,696 | `ccd6107f59e7c9cf32882e1433241142` | `AirportItlwm_v2.3.0_Monterey.kext.zip` |
| IntelBluetoothFirmware.kext | `com.zxystd.IntelBluetoothFirmware` | 2.4.0 | 11,513,952 | `5b87f80c54ae7ed3dc8273966f5c3003` | `IntelBluetooth-v2.4.0.zip` |
| IntelBTPatcher.kext | `com.zxystd.IntelBTPatcher` | 2.4.0 | 57,864 | `e84ec14cace16a4d7d46ad8571d9f340` | `IntelBluetooth-v2.4.0.zip` |
| BlueToolFixup.kext | `as.acidanthera.BlueToolFixup` | 2.7.2 | 41,296 | `2e4c0d25da74455dfa6522d1496ae0d3` | `BrcmPatchRAM-2.7.2-RELEASE.zip` |
| XHCI-unsupported.kext | `org.rehabman.injector.XHCI.unsupported` | 0.9.2 | — | —（仅 Info.plist） | `xhci_unsup.zip` |
| USBToolBox.kext | `com.dhinakg.USBToolBox.kext` | 1.2.0 | 39,360 | `85c6c6fd531dac9d58861603b8f70a0c` | `USBToolBox-1.2.0-RELEASE.zip` |
| UTBDefault.kext | `com.dhinakg.USBToolBox.injector` | 1.0 | — | —（仅 Info.plist） | `USBToolBox-1.2.0-RELEASE.zip` |
| USBInjectAll.kext（**Disabled**） | `com.rehabman.driver.USBInjectAll` | 0.8.1 | 204,944 | `d7a715376aa38de9366073dab0d4d30a` | `usbinjectall.zip` |

加载顺序（`Kernel.Add`）：Lilu → VirtualSMC → SMCProcessor → AMFIAnchor → AMFIAnchorInjector → WhateverXe → RealtekRTL8111 → AirportItlwm → IntelBluetoothFirmware → IntelBTPatcher → BlueToolFixup → XHCI-unsupported → USBToolBox → UTBDefault → USBInjectAll（Disabled）。

## 6. 源包 MD5（下载归档原件）

| 源包 | 版本 | 大小（字节） | MD5 |
|---|---|---|---|
| `Lilu-1.7.2-RELEASE.zip` | 1.7.2 | 781,360 | `4fb17f6914d49f3fd3c8e678a926717d` |
| `WhateverXe-0.9.0-RELEASE.zip` | 0.9.0 | 2,332,586 | `684e9271d210f1bd1fa0bfa0fb4b016d` |
| `AMFIAnchor-0.1.2-Release.zip` | 0.1.2 | 26,547 | `a1e8d9f1c5d4372d0ad41a8ebb403fd4` |
| `VirtualSMC-1.3.8-RELEASE.zip` | 1.3.8 | 1,400,933 | `3c4cc411373a4becaae56c10287c7f5a` |
| `RealtekRTL8111-V3.0.2.zip` | 3.0.2（bundle 3.0.200） | 179,405 | `20ab2902970c0f6a2dc518246a9c0b85` |
| `AirportItlwm_v2.3.0_Monterey.kext.zip` | 2.3.0 | 15,112,645 | `376a67b9eb0de737f59d0b1f0d8c9b78` |
| `IntelBluetooth-v2.4.0.zip` | 2.4.0 | 11,440,164 | `328be5757ddd2a86970180c25e86e6ca` |
| `BrcmPatchRAM-2.7.2-RELEASE.zip` | 2.7.2 | 5,422,378 | `b8db7e752c620180281ef0e5f11a38a5` |
| `usbinjectall.zip` | 0.8.1 | 33,526 | `6829ff5cb5ebb9711595c66cd906eac8` |
| `xhci_unsup.zip` | 0.9.2 | 2,206 | `a9d1e3d327cf92c32dab5af99d4e341c` |
| `USBToolBox-1.2.0-RELEASE.zip` | 1.2.0 | 60,756 | `cd2f14a7f2e0f2b9f39ce385567c636c` |
| `AppleALC-1.9.8-RELEASE.zip`（**已移除，不加载**） | 1.9.8 | 3,780,656 | `18502b532b9efcad8dd68f672ded033f` |

`AppleALC`：本机 3.5mm 接口硬件损坏，且 DP/HDMI 音频不依赖它，因此最终 EFI 不含 AppleALC（当时曾装过 1.9.8，后连同 `alcid=29` 一起删除）。

## 7. 备用 EDID 工具（已下载，最终未使用）

| 文件 | 用途 | 大小（字节） | MD5 |
|---|---|---|---|
| `ForceRGB.zip`（corpnewt/ForceRGB master） | 强制 HDMI 输出 RGB 8bpc，需 Ruby | 24,106 | `0726fb18914df92247bebae1a7dc52f4` |
| `patch-edid.rb`（adaugherity gist） | 解析 / 生成 EDID override | 3,071 | `91206abdee591ce66d96660bea64d56f` |

最终确认 HDMI 路径存在缺陷、改走原生 DP 口后无需使用；仅作日后若必须用 HDMI 时的备选。

## 8. 不在本清单内的内容

- **系统镜像**（13 GB DMG / 15 GB raw img）：版权归 Apple，仓库不收录；请按第 1 节 MD5 自行核对来源。
- **`WhateverXe-Graphics-0.4.6.pkg`**（95 MB）：仓库不收录，按第 4 节 MD5/SHA256 从 WhateverXe 发布页核对。
- **`N95-EFI.zip` / `OpenCore-1.0.8-*.zip` / 各 kext 源包**：仓库以解包后的 `EFI/` 形式提供，逐个文件 MD5 见第 3、5 节。

## 9. 校验方法

- Windows cmd：`certutil -hashfile <文件> MD5`（SHA256 用 `certutil -hashfile <文件> SHA256`）
- Windows PowerShell：`Get-FileHash -Algorithm MD5 <文件>`（7.x 可加 `-Path`）
- macOS：`md5 <文件>`；Linux：`md5sum <文件>`

换机器 / 重新下载后的最小核对集：`config.plist`、`EFI/OC/OpenCore.efi`、`EFI/BOOT/BOOTx64.efi`、`WhateverXe.kext` 主二进制、`WhateverXe-Graphics-0.4.6.pkg`、安装镜像；全部一致即可认为环境与本项目完全相同。
