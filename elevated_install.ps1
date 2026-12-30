#Requires -Version 5.1
# Elevated one-shot installer: writes N95 OpenCore EFI (+ WhateverXe pkg) directly to the
# EFI volume by volume GUID path (no drive letter needed, no letter conflicts).
# ASCII only. Logs everything to elevated_install.log
param([int]$DiskNo = -1, [int]$PartNo = -1)

$ErrorActionPreference = 'Stop'
$log = Join-Path $scriptDir 'elevated_install.log'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcEfi = Join-Path $scriptDir 'EFI'
$srcPkg = Join-Path $scriptDir 'WhateverXe-Graphics-0.4.6.pkg'

function L([string]$m) {
    try { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding UTF8 } catch {}
}

Set-Content -LiteralPath $log -Value ("[{0}] === elevated install start ===" -f (Get-Date -Format 'HH:mm:ss')) -Encoding UTF8
try {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    L ("IsAdmin={0}" -f $isAdmin)

    if ($DiskNo -lt 0 -or $PartNo -lt 0) {
        $found = $null
        foreach ($d in @(Get-Disk | Sort-Object Number)) {
            L ("Disk {0}: {1} | {2:N1} GB | Bus={3} | {4} | System={5}" -f $d.Number, $d.FriendlyName, ($d.Size / 1GB), $d.BusType, $d.PartitionStyle, $d.IsSystem)
            if ($d.IsSystem -or $d.IsBoot) { continue }
            if ($d.Size -gt 128GB) { continue }
            if ($d.PartitionStyle -ne 'GPT') { continue }
            foreach ($q in @(Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue)) {
                $sz = [double]$q.Size / 1MB
                if ($q.GptType -eq '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}' -and $sz -ge 100 -and $sz -le 400) {
                    $found = $q
                    break
                }
            }
            if ($found) { break }
        }
        if (-not $found) { throw 'No 100-400 MB EFI system partition found on non-system disk' }
        $DiskNo = $found.DiskNumber
        $PartNo = $found.PartitionNumber
    }
    $diskNo = $DiskNo
    $partNo = $PartNo
    L ("Selected: Disk {0} Partition {1}" -f $diskNo, $partNo)
    $p = Get-Partition -DiskNumber $diskNo -PartitionNumber $partNo
    $rawGuid = ([string]$p.Guid).Trim()
    if (-not $rawGuid -and $p.AccessPaths) {
        $rawGuid = [string](@($p.AccessPaths)[0])
    }
    $guid = $rawGuid.Trim('{', '}').Trim()
    if ($guid -notmatch '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') {
        throw ("Could not determine EFI volume GUID. raw='{0}'" -f $rawGuid)
    }
    L ("Partition: Disk {0} Part {1} | {2} MB | GptType={3} | Guid={{{4}}} | Letter='{5}'" -f $diskNo, $partNo, [math]::Round($p.Size / 1MB), $p.GptType, $guid, $p.DriveLetter)

    # 1) Remove the stale Z: assignment (Z: is the user's network share 20tb; the volume must not claim it)
    if ($p.DriveLetter) {
        $dl = ([string]$p.DriveLetter).Trim()
        L ("Removing existing access path {0}: from EFI partition (user's network drive keeps its mapping)" -f $dl)
        try {
            Remove-PartitionAccessPath -DiskNumber $diskNo -PartitionNumber $partNo -AccessPath "${dl}:\" -ErrorAction Stop
            L "Remove-PartitionAccessPath OK"
        } catch {
            L ("Remove-PartitionAccessPath failed: " + $_.Exception.Message)
            try { & mountvol.exe "${dl}:" /d | Out-Null; L "mountvol /d ran" } catch { L ("mountvol /d failed: " + $_.Exception.Message) }
        }
        Start-Sleep -Seconds 1
    }
    $p2 = Get-Partition -DiskNumber $diskNo -PartitionNumber $partNo
    L ("After cleanup: Letter='{0}'" -f $p2.DriveLetter)

    # 2) Direct volume-GUID path (no drive letter needed)
    $vol = '\\?\Volume{' + $guid + '}\'
    $dst = $vol + 'EFI'
    L ("Volume path: {0}" -f $vol)

    $directOk = $false
    try {
        Get-ChildItem -LiteralPath $vol -Force -ErrorAction Stop | Out-Null
        $directOk = $true
    } catch {
        L ("Direct volume path not accessible: " + $_.Exception.Message)
    }
    if (-not $directOk) {
        # Fallback: mount to a free letter that is NOT used by any local disk or network mapping
        $used = @()
        foreach ($ld in @(Get-CimInstance Win32_LogicalDisk -ErrorAction SilentlyContinue)) { $used += ([string]$ld.DeviceID).TrimEnd(':') }
        foreach ($drv in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) { $used += [string]$drv.Name }
        $used = @($used | ForEach-Object { ([string]$_).ToUpper() } | Sort-Object -Unique)
        L ("Used drive letters: " + ($used -join ','))
        $free = $null
        foreach ($l in @('E','F','G','H','I','J','K','L','M','N','O','P','Q','R','S','T','U','V','W','X','Y')) {
            if ($used -notcontains $l) { $free = $l; break }
        }
        if (-not $free) { throw 'No free drive letter for fallback mount' }
        L ("Fallback: assigning letter {0}: to EFI partition" -f $free)
        Set-Partition -DiskNumber $diskNo -PartitionNumber $partNo -NewDriveLetter $free -ErrorAction Stop | Out-Null
        Start-Sleep -Seconds 2
        $vol = "${free}:\"
        $dst = $vol + 'EFI'
        L ("Fallback root: {0}" -f $vol)
    }

    L '--- EFI partition contents before ---'
    try {
        $before = @(Get-ChildItem -LiteralPath $vol -Force -ErrorAction Stop)
        if ($before.Count -eq 0) { L '  (empty)' }
        foreach ($it in $before) { L ("  {0}  {1}" -f $it.Mode, $it.Name) }
    } catch {
        L ("  list failed: " + $_.Exception.Message)
    }

    try {
        $v = Get-CimInstance Win32_Volume -ErrorAction SilentlyContinue | Where-Object { $_.DeviceID -eq $vol.TrimEnd('\') -or $_.Label -eq 'EFI' } | Select-Object -First 1
        if ($v) { L ("Win32_Volume: Label={0} FS={1} Capacity={2}MB Free={3}MB" -f $v.Label, $v.FileSystem, [math]::Round($v.Capacity/1MB), [math]::Round($v.FreeSpace/1MB)) }
    } catch { L ("Win32_Volume query failed: " + $_.Exception.Message) }

    # 2.5) Rescue previous OpenCore debug logs (opencore-*.txt / panic-*.txt) from the USB root
    $ocLogDir = Join-Path $scriptDir 'oclogs'
    try {
        [void][System.IO.Directory]::CreateDirectory($ocLogDir)
        $note = @(Get-ChildItem -LiteralPath $vol -Force -ErrorAction SilentlyContinue | Where-Object { -not $_.PSIsContainer -and ($_.Name -like 'opencore-*.txt' -or $_.Name -like 'panic-*.txt' -or $_.Name -like 'SysReport*') })
        L ("Previous OC logs found at USB root: {0}" -f $note.Count)
        foreach ($f in $note) {
            try {
                $target = Join-Path $ocLogDir ('usb-' + $f.Name)
                $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
                [System.IO.File]::WriteAllBytes($target, $bytes)
                L ("  saved {0} ({1} bytes) -> {2}" -f $f.Name, $bytes.Length, $target)
            } catch { L ("  could not save {0}: {1}" -f $f.Name, $_.Exception.Message) }
        }
    } catch { L ("Log rescue failed (non-fatal): " + $_.Exception.Message) }

    # 3) Clean old EFI and copy
    # NOTE: PowerShell's Copy-Item cannot handle \\?\Volume{...} destinations (it parses them as UNC
    # and throws "path2 is empty"), so use System.IO directly which supports device paths.
    function Copy-Tree {
        param([string]$Src, [string]$DstRoot)
        $srcRoot = (Resolve-Path -LiteralPath $Src).ProviderPath.TrimEnd('\')
        $srcLen = $srcRoot.Length
        [void][System.IO.Directory]::CreateDirectory($DstRoot)
        foreach ($d in @(Get-ChildItem -LiteralPath $srcRoot -Recurse -Directory -Force)) {
            $rel = $d.FullName.Substring($srcLen).TrimStart('\')
            [void][System.IO.Directory]::CreateDirectory($DstRoot + '\' + $rel)
        }
        $n = 0
        foreach ($f in @(Get-ChildItem -LiteralPath $srcRoot -Recurse -File -Force)) {
            $rel = $f.FullName.Substring($srcLen).TrimStart('\')
            [System.IO.File]::Copy($f.FullName, ($DstRoot + '\' + $rel), $true)
            $n++
        }
        return $n
    }

    if (Test-Path -LiteralPath $dst) {
        $old = @(Get-ChildItem -LiteralPath $dst -Force -ErrorAction SilentlyContinue)
        L ("Existing dest EFI folder: {0} items -> removing" -f $old.Count)
        Remove-Item -LiteralPath $dst -Recurse -Force
    }

    L ("Copying {0} -> {1}" -f $srcEfi, $dst)
    $copied = -1
    try {
        $copied = Copy-Tree -Src $srcEfi -DstRoot $dst
        L ("Copy OK: {0} files" -f $copied)
    } catch {
        L ("Copy FAILED on volume path: " + $_.Exception.Message)
        if ($_.Exception.InnerException) { L ("  inner: " + $_.Exception.InnerException.Message) }
        # Fallback: assign a free drive letter (never Z) and retry
        $used = @()
        foreach ($ld in @(Get-CimInstance Win32_LogicalDisk -ErrorAction SilentlyContinue)) { $used += ([string]$ld.DeviceID).TrimEnd(':') }
        foreach ($drv in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) { $used += [string]$drv.Name }
        $used = @($used | ForEach-Object { ([string]$_).ToUpper() } | Sort-Object -Unique)
        L ("Used letters: " + ($used -join ','))
        $free = $null
        foreach ($l in @('E','F','G','H','I','J','K','L','M','N','O','P','Q','R','S','T','U','V','W','X','Y')) {
            if ($used -notcontains $l) { $free = $l; break }
        }
        if (-not $free) { throw 'Copy failed and no free drive letter for fallback' }
        L ("Retry via drive letter {0}:" -f $free)
        Set-Partition -DiskNumber $diskNo -PartitionNumber $partNo -NewDriveLetter $free -ErrorAction Stop | Out-Null
        Start-Sleep -Seconds 2
        $vol = "${free}:\"
        $dst = $vol + 'EFI'
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
        $copied = Copy-Tree -Src $srcEfi -DstRoot $dst
        L ("Copy OK via {0}: {1} files" -f $free, $copied)
    }

    # 4) Verify
    $cfg = [System.IO.File]::Exists($dst + '\OC\config.plist')
    $boot = [System.IO.File]::Exists($dst + '\BOOT\BOOTx64.efi')
    $files = @(Get-ChildItem -LiteralPath $dst -Recurse -File -Force -ErrorAction SilentlyContinue)
    $sum = ($files | Measure-Object -Property Length -Sum).Sum
    L ("Verify: config.plist={0} BOOTx64.efi={1} files={2} totalMB={3:N2}" -f $cfg, $boot, $files.Count, ($sum / 1MB))

    # 4.5) Prove the USB copy matches the source config byte-for-byte, and show what SMBIOS/boot-args it carries
    try {
        $srcCfg = Join-Path $srcEfi 'OC\config.plist'
        $srcHash = (Get-FileHash -LiteralPath $srcCfg -Algorithm SHA256).Hash
        $sb = [System.IO.File]::ReadAllBytes($dst + '\OC\config.plist')
        $sha = [System.Security.Cryptography.SHA256]::Create()
        $dstHash = ([BitConverter]::ToString($sha.ComputeHash($sb)) -replace '-', '')
        L ("config hash: src={0} dst={1} match={2}" -f $srcHash.Substring(0, 16), $dstHash.Substring(0, 16), ($srcHash -eq $dstHash))
        $txt = [System.Text.Encoding]::UTF8.GetString($sb)
        if ($txt -match '<key>SystemProductName</key>\s*<string>([^<]+)</string>') { L ("USB config SMBIOS=" + $Matches[1]) }
        if ($txt -match '<key>boot-args</key>\s*<string>([^<]*)</string>') { L ("USB config boot-args=" + $Matches[1]) }
        if ($txt -match '<key>DmgLoading</key>\s*<string>([^<]+)</string>') { L ("USB config DmgLoading=" + $Matches[1]) }
    } catch { L ("config fingerprint check failed: " + $_.Exception.Message) }

    # 5) Optional pkg
    if ([System.IO.File]::Exists($srcPkg)) {
        try {
            $pkgDst = $vol + 'WhateverXe-Graphics-0.4.6.pkg'
            $srcLen = (Get-Item -LiteralPath $srcPkg).Length
            if ([System.IO.File]::Exists($pkgDst) -and ([System.IO.FileInfo]::new($pkgDst)).Length -eq $srcLen) {
                L ("pkg already on USB with matching size ({0} bytes) - skipping copy" -f $srcLen)
            } else {
                L ("Copying pkg ({0:N1} MB)..." -f ($srcLen / 1MB))
                [System.IO.File]::Copy($srcPkg, $pkgDst, $true)
                L ("pkg copied: {0} bytes" -f ([System.IO.FileInfo]::new($pkgDst)).Length)
            }
        } catch {
            L ("pkg copy failed (non-fatal): " + $_.Exception.Message)
        }
    }

    # 6) Final listing
    L '--- EFI partition contents after ---'
    foreach ($it in @(Get-ChildItem -LiteralPath $vol -Force -ErrorAction SilentlyContinue)) {
        $sz = ''
        if (-not $it.PSIsContainer) { $sz = ("  {0:N0} B" -f $it.Length) }
        L ("  {0}  {1}{2}" -f $it.Mode, $it.Name, $sz)
    }

    if ($cfg -and $boot) { L '=== RESULT: SUCCESS ===' } else { L '=== RESULT: FAILED (verify) ===' }
} catch {
    L ("FATAL: " + $_.Exception.Message)
    if ($_.Exception.InnerException) { L ("  inner: " + $_.Exception.InnerException.Message) }
    L ("  at: " + $_.InvocationInfo.PositionMessage)
    L '=== RESULT: FAILED ==='
}
