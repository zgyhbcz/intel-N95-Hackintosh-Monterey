# NOTICE / 第三方组件归属

本仓库只分发「配置、文档、脚本」以及按原样打包的 kext / 驱动二进制。所有第三方组件的版权、许可与源码均归上游项目所有；本仓库中的副本仅用于复现这套特定硬件（Intel N95）的 EFI，请以各上游发布页为准。

| 组件 | 版本 | 上游 | 在本 EFI 中的位置 |
|---|---|---|---|
| OpenCorePkg（OpenCore.efi / BOOTx64.efi / OpenRuntime / OpenHfsPlus / ResetNvramEntry / Resource / SSDT 样例） | 1.0.8 RELEASE | <https://github.com/acidanthera/OpenCorePkg> | `EFI/BOOT`、`EFI/OC` |
| Lilu | 1.7.2 | <https://github.com/acidanthera/Lilu> | `EFI/OC/Kexts/Lilu.kext` |
| VirtualSMC / SMCProcessor | 1.3.8 | <https://github.com/acidanthera/VirtualSMC> | `EFI/OC/Kexts` |
| WhateverXe | 0.9.0 | <https://github.com/b00t0x/WhateverXe> | `EFI/OC/Kexts/WhateverXe.kext` |
| AMFIAnchor / AMFIAnchorInjector | 0.1.2 / 1.0.0 | <https://github.com/b00t0x/AMFIAnchor> | `EFI/OC/Kexts` |
| RealtekRTL8111 | 3.0.200 | <https://github.com/Mieze/RTL8111_driver_for_OS_X> | `EFI/OC/Kexts/RealtekRTL8111.kext` |
| AirportItlwm | 2.3.0（Monterey 版） | <https://github.com/OpenIntelWireless/itlwm> | `EFI/OC/Kexts/AirportItlwm.kext` |
| IntelBluetoothFirmware / IntelBTPatcher | 2.4.0 | <https://github.com/OpenIntelWireless/IntelBluetoothFirmware> | `EFI/OC/Kexts` |
| BlueToolFixup | 2.7.2 | <https://github.com/acidanthera/BrcmPatchRAM> | `EFI/OC/Kexts/BlueToolFixup.kext` |
| XHCI-unsupported | 0.9.2 | <https://github.com/RehabMan/OS-X-USB-Inject-All> / acidanthera | `EFI/OC/Kexts/XHCI-unsupported.kext` |
| USBToolBox / UTBDefault | 1.2.0 / 1.0 | <https://github.com/USBToolBox/kext> | `EFI/OC/Kexts` |
| USBInjectAll（已 Disabled） | 0.8.1 | <https://github.com/RehabMan/OS-X-USB-Inject-All> | `EFI/OC/Kexts/USBInjectAll.kext` |

**未包含在本仓库中、需要自行获取的组件**

- **WhateverXe-Graphics 0.4.6 pkg**（装进系统 `/Library/Extensions` 的核显加速包，与 WhateverXe 0.9.0 严格配对）：<https://github.com/b00t0x/WhateverXe/releases>
- macOS Monterey 12.7.6 安装镜像（Apple 版权）：请通过 Apple 官方渠道或自备镜像，本仓库不提供。
- HeliPort（AirportItlwm 客户端）：<https://github.com/OpenIntelWireless/HeliPort>
- Etcher、dmg2img 等写盘/转换工具：见 `docs/下载清单与校验.md`。

本仓库的文档、脚本与配置（其余原创部分）采用 MIT License，见 [LICENSE](LICENSE)。
