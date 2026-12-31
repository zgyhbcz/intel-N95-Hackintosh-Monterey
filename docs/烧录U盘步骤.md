# 用 balenaEtcher 把 Monterey 12.7.6 镜像烧录到 U 盘（Windows 详细步骤）

适用镜像：`D:\macOS-N95\来自分享\Hackintosh.club macOS Monterey 12.7.6.dmg`
（阿里云盘上的文件名是 `...dmg.pdf`，`.pdf` 只是防和谐后缀，写盘前要去掉）
官方 MD5：`328d3efc94c3842bcffba1e0c203bc55`

> ⚠️ 烧录会**彻底清空**目标 U 盘上的所有数据，无法恢复。开始前先把 U 盘里要保留的文件拷走。

---

## 0. 准备

| 项目 | 要求 / 路径 |
|---|---|
| U 盘 | 16 GB 或更大，建议 USB 3.0（镜像 12.24 GiB，16GB 标称盘可用约 14.6–14.9 GiB，足够） |
| 镜像 | `D:\macOS-N95\来自分享\Hackintosh.club macOS Monterey 12.7.6.dmg`（确认已改名前是 `.dmg.pdf`） |
| 烧录工具 | `D:\macOS-N95\Etcher-2.1.12.Setup.exe`（已下载并核对过 SHA256） |
| 接口 | 插主板后置 USB 3.0 口（蓝色/带 SS 标识），不要用 USB Hub、延长线 |
| 电源 | 关闭 Windows 的睡眠/休眠；接上电源线，别让电脑中途睡眠 |
| 其他 | 关掉会扫描 U 盘的杀毒/安全软件（可选） |

---

## 1. 下载完成后的两条核对（✅ 已由我完成，可直接跳到第 2 步）

核对结果（2026-12-30 04:55–05:00）：

1. **已改名**：`Hackintosh.club macOS Monterey 12.7.6.dmg`（原 `.dmg.pdf`，防和谐后缀已去掉）
2. **MD5 已核对通过**：
   ```
   certutil -hashfile "D:\macOS-N95\来自分享\Hackintosh.club macOS Monterey 12.7.6.dmg" MD5
   → 328d3efc94c3842bcffba1e0c203bc55   ✅ 与官方值完全一致
   ```
   临时标记 `.aliyunpan-downloading` 已消失，文件大小 13,141,689,630 B，尾部 `koly` v4 标识确认是有效 DMG。

> 如果你以后重新下载了镜像，仍需自己按上面的命令复核 MD5；不符就**不要写盘**。

---

## 2. 安装并打开 Etcher

1. 双击 `D:\macOS-N95\Etcher-2.1.12.Setup.exe`。
2. 如弹出「用户账户控制」点 **是**；如出现 SmartScreen 蓝框，点 **更多信息 → 仍要运行**。
3. 按提示安装（默认即可），装完会自动启动 balenaEtcher（开始菜单/桌面也有图标）。

---

## 3. 选择镜像

1. 主界面点 **Flash from file**（不同版本文案可能是 **Select image**）。
2. 打开 `D:\macOS-N95\来自分享\`，选中
   `Hackintosh.club macOS Monterey 12.7.6.dmg` → **打开**。
   - 看不到文件时：把右下角文件类型改成「所有文件」；确认后缀已经是 `.dmg` 而不是 `.dmg.pdf`。
3. 选好后 Etcher 会显示镜像名和大小 **12.2 GB** 左右，然后出现 **Select target**。

---

## 4. 选择目标 U 盘（最关键，别选错盘）

1. 点 **Select target**，列出的是当前接上的可移动磁盘。
2. **只勾选你的 U 盘**：核对容量（约 **14.9 GB / 16 GB**）与品牌/型号。
3. **绝对不要勾任何内置硬盘**（例如 D 盘 257 GB、C 盘等）。Etcher 默认会隐藏系统盘，但还会显示其他内置数据盘，必须逐项看清容量和盘符。
4. 点 **Continue / Select**。
5. 如果 Etcher 弹出「该设备可能包含系统/重要数据」之类警告或多个盘被选中，**立刻取消**，拔掉 U 盘重新插上再来。

> 建议此刻把其他 USB 存储设备、移动硬盘都拔掉，避免误选。

---

## 5. 开始烧录与校验

1. 点 **Flash!** → 若弹「将擦除目标盘全部数据」提示点确认 → Windows 再弹 UAC 时点 **是**（写盘需要管理员权限）。
2. 进入 **Flashing** 写入阶段：显示百分比与剩余时间。
   - 速度参考：USB 3.0 U 盘约 8–20 分钟（写 12.24 GB）；USB 2.0 老盘或低速盘可能 40–90 分钟。
   - 期间**不要拔 U 盘**、不要关电脑、不要同时拷大文件。
3. 写完后 Etcher 自动进入 **Validating**（逐字节回读校验），还需 5–20 分钟。
   **不要点跳过、不要拔盘**，一直等到绿色完成画面：
   **「Flash Complete! / 1 Successful target」**。
4. 只有看到这个画面才算烧录成功。中途出现错误请按第 9 节处理。

---

## 6. Windows 弹窗：不要格式化！

烧录结束后 Windows 很可能弹：

> 「使用驱动器 X: 中的光盘之前需要将其格式化」「需要格式化才能使用」

或者资源管理器里 U 盘显示「无法访问」、容量只有几百 MB。

**都点「取消」，不要格式化！** 这是正常现象：U 盘上现在是 macOS 的 APFS/HFS 分区，Windows 不认识，不影响 OpenCore 引导。

---

## 7. 检查并替换 U 盘的 EFI（为 N95 准备）

镜像自带的是通用 OpenCore EFI，要在 N95（WhateverXe 0.9.0 方案）上正常亮屏进安装器，需要把 U 盘 EFI 分区里的内容换成 N95 专用 EFI。步骤：

1. 右键开始菜单 → **磁盘管理**（或 Win+X → 磁盘管理）。
2. 在下半部分找到你的 U 盘（可按容量辨认：有一个 **约 200–350 MB 的 FAT32 分区**，通常是 EFI 分区；旁边还有约 12 GB 的未分配/其他格式分区）。
3. 右键那个约 200–350 MB 的 FAT32 分区 → **更改驱动器号和路径** → **添加** → 选一个空闲盘符（例如 `E:`）→ 确定。
4. 打开「此电脑」中的 E 盘，应能看到 `EFI` 文件夹。
5. 先把原版备份：把整个 `EFI` 文件夹复制到 `D:\macOS-N95\EFI原版备份\`（重命名成 `EFI-镜像自带的通用版`）。
6. 把 E 盘里的 `EFI` 文件夹内容替换为 N95 专用版（N95 专用版需包含 `EFI\BOOT\BOOTx64.efi` 以及 `EFI\OC\...` 配置、Lilu/WhateverXe/AMFIAnchor 等 kext）。
7. **只动 E 盘 EFI 分区里的 EFI 文件夹**，不要碰 U 盘上的其他分区/文件。
8. 完成后在任务栏右下角「安全删除硬件」弹出 U 盘。

> 若一时没有组装好 N95 专用 EFI，也可以先保留原版 EFI 直接试启动；但原版 EFI 没有 WhateverXe，N95 核显大概率黑屏，不能作为最终方案。

---

## 8. 在 N95 上从 U 盘启动（简要）

1. U 盘插到 N95 的 **USB 2.0** 口（黑色，优先，兼容性最好）。
2. 开机立刻连按启动菜单键（这类 N95 小主机通常是 **Esc** 或 **F7**，屏幕底部会有提示），选 **UEFI: 你的U盘型号** 回车。
3. 看到 OpenCore 图标菜单 → 选 **Install macOS Monterey**。
   - 没出现安装项：先选 **Reset NVRAM** 重启一次再进；或在 config 中开启 ShowPicker。
4. 进到「macOS 实用工具」→ 先选语言 → **磁盘工具** 抹掉整块 480G SATA SSD（APFS / GUID 分区图，单 macOS），再回到主界面选 **安装 macOS Monterey**。
5. 若黑屏/卡住：先确认 U 盘 EFI 已经是 N95 专用版（含 WhateverXe 0.9.0、Lilu 1.7.2、AMFIAnchor 0.1.2 + Injector，且无 WhateverGreen，`boot-args=-allow3d -disablegfxfirmware`、`csr-active-config=03080000`）；再确认 BIOS 已关闭 Secure Boot、DVMT 设为 96MB。

---

## 9. 常见问题

| 现象 | 处理 |
|---|---|
| Etcher 选镜像时看不到 dmg | 确认后缀已由 `.dmg.pdf` 改成 `.dmg`；文件类型选「所有文件」；别解压镜像 |
| Etcher 提示镜像不是 bootable / 分区表警告 | 这类提示可忽略，继续烧录；最终以 Flash Complete 和 MD5 为准 |
| 写入到一半失败 / Validation failed | 换一个 USB 口（优先后置 USB3）、换 U 盘；先在磁盘管理把 U 盘全部分区删掉再重试；劣质扩容盘最常见 |
| Etcher 白屏/打不开 | 右键以管理员运行；升级显卡驱动；或换一台电脑 |
| 烧完 U 盘只剩几百 MB、提示格式化 | 正常，**点取消**；APFS/HFS 分区 Windows 不识别，不影响启动。不要点格式化，否则会毁掉镜像 |
| 烧完后想把 U 盘恢复普通用途 | 磁盘管理里删除该 U 盘所有分区 → 新建简单卷 → 格式化 exFAT/FAT32 |
| Etcher 始终不认这个 dmg | 备用方案：用 `dmg2img` 转成 `.img` 再写；或借一台 Mac 用「磁盘工具 → 恢复」把 dmg 恢复到 U 盘 |

---

## 10. 烧录核对清单

- [x] 下载已真正完成（无 `.aliyunpan-downloading`，日志显示完成）
- [x] 文件已改名为 `Hackintosh.club macOS Monterey 12.7.6.dmg`
- [x] `certutil` MD5 = `328d3efc94c3842bcffba1e0c203bc55`
- [ ] Etcher 目标只勾选了 16GB U 盘（没有选到任何内置硬盘）
- [ ] 看到 **Flash Complete!**（含 Validating 通过）
- [ ] 格式化弹窗点了「取消」
- [ ] EFI 分区已备份原版、替换为 N95 专用 EFI
- [ ] U 盘已安全弹出，准备上 N95 启动
