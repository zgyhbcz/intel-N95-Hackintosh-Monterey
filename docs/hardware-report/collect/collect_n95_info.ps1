# ============================================================
# N95 迷你主机硬件信息采集脚本 (Windows PowerShell 5.1+)
# 用法：双击同目录的 collect_n95_info.bat
#      或 powershell -ExecutionPolicy Bypass -File .\collect_n95_info.ps1
# 输出：脚本同目录 N95-HardwareReport-yyyyMMdd-HHmmss.txt
# ============================================================

$ErrorActionPreference = 'SilentlyContinue'

# --- 非管理员时自动提权重启（设 N95_NOELEVATE=1 可跳过，用于无 UAC 的测试环境）---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $env:N95_NOELEVATE) {
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"") | Out-Null
        exit
    } catch {
        # 提权被拒绝或失败，继续以当前权限采集
    }
}

$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$outFile = Join-Path $scriptDir ("N95-HardwareReport-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")

$script:Lines = New-Object System.Collections.Generic.List[string]
function W { param([string]$s = '') $script:Lines.Add($s) }
function Sec { param([string]$t) W ''; W ('=' * 76); W ('## ' + $t); W ('=' * 76) }
function Sub { param([string]$t) W ''; W ('-- ' + $t + ' --') }
function Section {
    param([string]$Title, [scriptblock]$Body)
    Sec $Title
    try { & $Body } catch { W ('  [本节采集出错] ' + $_.Exception.Message) }
}

function MemTypeName {
    param($t)
    switch ([int]$t) {
        20 { 'DDR' } 21 { 'DDR2' } 24 { 'DDR3' } 26 { 'DDR4' } 27 { 'LPDDR' }
        28 { 'LPDDR2' } 29 { 'LPDDR3' } 30 { 'LPDDR4' } 31 { 'LPDDR4X' }
        34 { 'DDR5' } 35 { 'LPDDR5' } 36 { 'LPDDR5X' }
        default { '类型代码 ' + $t }
    }
}

W 'N95 迷你主机硬件信息采集报告'
W ('采集时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
W ('计算机名: ' + $env:COMPUTERNAME)
W ('当前权限: ' + $(if ($isAdmin) { '管理员' } else { '普通用户（部分项目可能缺失）' }))

# ------------------------------------------------------------
Section '0. 系统与固件概览' {
    $cs = Get-CimInstance Win32_ComputerSystem
    $csp = Get-CimInstance Win32_ComputerSystemProduct
    $bb = Get-CimInstance Win32_BaseBoard
    $bios = Get-CimInstance Win32_BIOS
    $os = Get-CimInstance Win32_OperatingSystem
    W ('厂商 / 型号 : ' + $cs.Manufacturer + ' / ' + $cs.Model)
    W ('产品名称    : ' + $csp.Name + '   (Version ' + $csp.Version + ')')
    W ('系统 UUID   : ' + $csp.UUID)
    W ('主板        : ' + $bb.Manufacturer + ' ' + $bb.Product + ' ' + $bb.Version)
    W ('BIOS        : ' + $bios.Manufacturer + ' ' + $bios.SMBIOSBIOSVersion + '   日期: ' + $bios.ReleaseDate)
    W ('操作系统    : ' + $os.Caption + '  ' + $os.Version + '  Build ' + $os.BuildNumber + '  (' + $os.OSArchitecture + ')')
    W ('物理内存    : ' + [math]::Round($cs.TotalPhysicalMemory / 1GB, 2) + ' GB')

    $bcd = (& bcdedit /enum '{current}' 2>$null | Out-String)
    if ($bcd -match 'winload\.efi') { W '启动方式    : UEFI' }
    elseif ($bcd -match 'winload\.exe') { W '启动方式    : Legacy / BIOS' }
    else { W '启动方式    : 未知（bcdedit 无输出）' }

    try {
        $sb = Confirm-SecureBootUEFI
        W ('Secure Boot : ' + $sb)
    } catch { W 'Secure Boot : 未启用 / 不支持 UEFI / cmdlet 不可用' }

    try {
        $tpm = Get-Tpm
        W ('TPM         : 存在=' + $tpm.TpmPresent + '  就绪=' + $tpm.TpmReady + '  启用=' + $tpm.TpmEnabled)
    } catch { W 'TPM         : 无法查询（可能无 TPM 或系统不支持）' }

    try {
        $bl = Get-BitLockerVolume -ErrorAction Stop
        foreach ($v in $bl) {
            W ('BitLocker   : ' + $v.MountPoint + '  状态=' + $v.VolumeStatus + '  保护=' + $v.ProtectionStatus + '  加密=' + $v.EncryptionPercentage + '%')
        }
    } catch {
        $mb = & manage-bde -status 2>$null | Out-String
        if ($mb.Trim()) { W 'BitLocker (manage-bde):'; W $mb.Trim() } else { W 'BitLocker   : 未启用或无法查询' }
    }
}

# ------------------------------------------------------------
Section '1. 处理器 CPU' {
    $cpus = Get-CimInstance Win32_Processor
    foreach ($c in $cpus) {
        W ('名称      : ' + $c.Name)
        W ('厂商      : ' + $c.Manufacturer + '   插槽: ' + $c.SocketDesignation)
        W ('核心/线程 : ' + $c.NumberOfCores + ' 核 / ' + $c.NumberOfLogicalProcessors + ' 线程')
        W ('频率      : 当前 ' + $c.CurrentClockSpeed + ' MHz / 最高 ' + $c.MaxClockSpeed + ' MHz')
        W ('架构      : ' + $c.Architecture + '   系列/型号/步进: ' + $c.Family + '/' + $c.Model + '/' + $c.Stepping)
        W ('ProcessorId: ' + $c.ProcessorId)
        W ('L2 缓存   : ' + $c.L2CacheSize + ' KB   L3 缓存: ' + $c.L3CacheSize + ' KB')
    }
}

# ------------------------------------------------------------
Section '2. 内存（插槽、类型、频率）' {
    $arr = Get-CimInstance Win32_PhysicalMemoryArray
    foreach ($a in $arr) { W ('内存插槽总数: ' + $a.MemoryDevices + '   最大容量: ' + [math]::Round($a.MaxCapacity / 1048576.0, 1) + ' GB') }
    $mems = Get-CimInstance Win32_PhysicalMemory
    foreach ($m in $mems) {
        W ('条: ' + $m.DeviceLocator + ' | 容量 ' + [math]::Round($m.Capacity / 1GB, 2) + ' GB | 类型 ' + (MemTypeName $m.SMBIOSMemoryType) + ' | 标称 ' + $m.Speed + ' MT/s | 实际 ' + $m.ConfiguredClockSpeed + ' MT/s | 厂商 ' + $m.Manufacturer + ' | 型号 ' + $m.PartNumber + ' | 位宽 ' + $m.DataWidth + ' | 形态 ' + $m.FormFactor)
    }
}

# ------------------------------------------------------------
Section '3. 显卡 / 显示' {
    Sub 'Win32_VideoController'
    foreach ($v in (Get-CimInstance Win32_VideoController)) {
        W ('名称: ' + $v.Name)
        W ('  PNPDeviceID: ' + $v.PNPDeviceID)
        W ('  驱动: ' + $v.DriverVersion + '  日期: ' + $v.DriverDate + '  状态: ' + $v.Status)
        W ('  当前分辨率: ' + $v.CurrentHorizontalResolution + 'x' + $v.CurrentVerticalResolution + ' @ ' + $v.CurrentRefreshRate + 'Hz   显存(报告值): ' + $v.AdapterRAM)
    }
    Sub '显示类 PnP 设备'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Display' })) {
        W ($d.Status + ' | ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
    Sub '显示器 EDID 信息'
    try {
        $mons = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID
        foreach ($m in $mons) {
            $name = ($m.UserFriendlyName | Where-Object { $_ -gt 0 } | ForEach-Object { [char]$_ }) -join ''
            $man = ($m.ManufacturerName | Where-Object { $_ -gt 0 } | ForEach-Object { [char]$_ }) -join ''
            $ser = ($m.SerialNumberID | Where-Object { $_ -gt 0 } | ForEach-Object { [char]$_ }) -join ''
            W ('显示器: ' + $man + ' ' + $name + '  序列: ' + $ser + '  年份: ' + $m.YearOfManufacture + '  实例: ' + $m.InstanceName)
        }
    } catch { W '  [WmiMonitorID 不可用] ' + $_.Exception.Message }
    foreach ($dm in (Get-CimInstance Win32_DesktopMonitor)) {
        W ('桌面显示器: ' + $dm.Name + ' | PNPDeviceID: ' + $dm.PNPDeviceID + ' | 分辨率: ' + $dm.ScreenWidth + 'x' + $dm.ScreenHeight)
    }
}

# ------------------------------------------------------------
Section '4. 全部 PCI 设备（VEN/DEV/SUBSYS 是 OpenCore 配置的关键）' {
    $pci = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'PCI\*' } | Sort-Object Class, FriendlyName
    foreach ($d in $pci) {
        $extra = ''
        if ($d.ConfigManagerErrorCode -and [int]$d.ConfigManagerErrorCode -ne 0) { $extra = '  [错误码 ' + [int]$d.ConfigManagerErrorCode + ']' }
        W ('[' + $d.Class + '] ' + $d.FriendlyName + ' || ' + $d.InstanceId + $extra)
    }
}

# ------------------------------------------------------------
Section '5. 声卡 / 音频编解码器' {
    Sub 'HDAUDIO 音频编解码器（决定 AppleALC layout-id）'
    $hda = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'HDAUDIO\*' }
    if (-not $hda) { W '  （未发现 HDAUDIO 设备）' }
    foreach ($d in $hda) { W ($d.Status + ' | ' + $d.FriendlyName + ' | ' + $d.InstanceId) }
    Sub '音频类设备 / 控制器'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -in @('MEDIA', 'AudioEndpoint', 'SoftwareDevice') -and $_.FriendlyName -match '音频|Audio|声|Realtek|Intel|HDMI' })) {
        W ($d.Status + ' | [' + $d.Class + '] ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
}

# ------------------------------------------------------------
Section '6. 网络（有线 / 无线 / 蓝牙）' {
    Sub 'Win32_NetworkAdapter (物理网卡)'
    foreach ($n in (Get-CimInstance Win32_NetworkAdapter | Where-Object { $_.PhysicalAdapter })) {
        W ($n.Name + ' | ' + $n.PNPDeviceID + ' | MAC ' + $n.MACAddress + ' | 连接名 ' + $n.NetConnectionID)
    }
    Sub 'PnP Net 类设备'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Net' })) {
        W ($d.Status + ' | ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
    Sub '蓝牙设备'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Bluetooth' })) {
        W ($d.Status + ' | ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
}

# ------------------------------------------------------------
Section '7. 存储（控制器 / 硬盘 / 分区 / EFI 分区）' {
    Sub '存储控制器（SCSIAdapter / HDC / 含 RAID、VMD 线索）'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -in @('SCSIAdapter', 'HDC') })) {
        W ($d.Status + ' | [' + $d.Class + '] ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
    Sub 'Win32_DiskDrive'
    foreach ($dd in (Get-CimInstance Win32_DiskDrive)) {
        W ('磁盘 ' + $dd.Index + ': ' + $dd.Model + ' | 接口 ' + $dd.InterfaceType + ' | 大小 ' + [math]::Round($dd.Size / 1GB, 2) + ' GB | ' + $dd.PNPDeviceID + ' | 序列 ' + $dd.SerialNumber)
    }
    Sub 'Get-Disk（分区表类型、总线类型）'
    try {
        foreach ($dk in (Get-Disk)) {
            W ('磁盘 ' + $dk.Number + ': ' + $dk.FriendlyName + ' | 分区表 ' + $dk.PartitionStyle + ' | 总线 ' + $dk.BusType + ' | 大小 ' + [math]::Round($dk.Size / 1GB, 2) + ' GB | 状态 ' + $dk.OperationalStatus + ' | 序列 ' + $dk.SerialNumber)
        }
    } catch { W '  [Get-Disk 不可用] ' + $_.Exception.Message }
    Sub 'Get-Partition（各磁盘分区，含 EFI 分区）'
    try {
        foreach ($p in (Get-Partition)) {
            $t = ''
            if ($p.GptType) { $t = $p.GptType }
            W ('磁盘 ' + $p.DiskNumber + ' 分区 ' + $p.PartitionNumber + ': 盘符=' + $(if ($p.DriveLetter) { $p.DriveLetter } else { '-' }) + ' | 类型=' + $t + ' | 大小=' + [math]::Round($p.Size / 1MB, 1) + ' MB | 偏移=' + [math]::Round($p.Offset / 1GB, 2) + ' GB | IsBoot=' + $p.IsBoot + ' IsSystem=' + $p.IsSystem)
        }
    } catch { W '  [Get-Partition 不可用] ' + $_.Exception.Message }
    Sub 'Get-Volume（各卷容量与剩余空间）'
    try {
        foreach ($v in (Get-Volume)) {
            W ('盘符 ' + $(if ($v.DriveLetter) { $v.DriveLetter } else { '-' }) + ': 文件系统=' + $v.FileSystem + ' | 卷标=' + $v.FileSystemLabel + ' | 总大小=' + [math]::Round($v.Size / 1GB, 2) + ' GB | 剩余=' + [math]::Round($v.SizeRemaining / 1GB, 2) + ' GB')
        }
    } catch { W '  [Get-Volume 不可用] ' + $_.Exception.Message }
}

# ------------------------------------------------------------
Section '8. USB 控制器' {
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.Class -in @('USB', 'USB4') })) {
        W ($d.Status + ' | [' + $d.Class + '] ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
}

# ------------------------------------------------------------
Section '9. ACPI 设备（判断需要哪些 SSDT / 补丁）' {
    Sub 'ACPI\* 设备列表'
    foreach ($d in (Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'ACPI\*' } | Sort-Object InstanceId)) {
        W ($d.Status + ' | ' + $d.FriendlyName + ' | ' + $d.InstanceId)
    }
    Sub '固件 ACPI 表签名（DSDT / SSDT / FADT 等）'
    try {
        foreach ($t in @('DSDT', 'SSDT', 'FADT', 'FACS', 'RSDT', 'XSDT', 'MCFG', 'BGRT')) {
            $k = 'HKLM:\HARDWARE\ACPI\' + $t
            if (Test-Path $k) {
                $subs = Get-ChildItem $k -ErrorAction SilentlyContinue | Select-Object -ExpandProperty PSChildName
                W ($t + ': ' + ($subs -join ', '))
            }
        }
    } catch { W '  [读取 ACPI 注册表失败] ' + $_.Exception.Message }
}

# ------------------------------------------------------------
Section '10. 异常设备（有黄色感叹号 / 未装驱动）' {
    $bad = Get-PnpDevice -PresentOnly | Where-Object { $_.Status -ne 'OK' }
    if (-not $bad) { W '  （无异常设备，全部正常）' }
    foreach ($d in $bad) {
        W ($d.Status + ' | [' + $d.Class + '] ' + $d.FriendlyName + ' | ' + $d.InstanceId + ' | 错误码 ' + [int]$d.ConfigManagerErrorCode)
    }
}

# ------------------------------------------------------------
W ''
W '（报告结束）'
$script:Lines | Set-Content -Path $outFile -Encoding UTF8

Write-Host ''
Write-Host ('报告已保存到: ' + $outFile) -ForegroundColor Green
Write-Host '请把这个 txt 文件拷回 U 盘并带回来；也可以把全文粘贴到对话里。'
if (-not $env:N95_NOPAUSE) { Read-Host '按回车键退出' | Out-Null }
