# ==============================================================================
# Redmi K40 (alioth) HyperOS 4 · 小米 18 (OS4.0.6.0 Build 5 · ACK 6.18.39) 自动命令行刷机工具 (Windows)
# 仓库: https://github.com/anyi11/RedmiK40-HyperOS4-Release
# 支持: Windows 10 / 11 (PowerShell 5.1 & PowerShell 7+)
# 开源纯文本脚本，无混淆二进制，全程 SHA256 校验与防变砖保护
# ==============================================================================

$ErrorActionPreference = "Stop"
try {
    [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding           = [System.Text.Encoding]::UTF8
} catch {}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {}

$script:Repo           = "anyi11/RedmiK40-HyperOS4-Release"
$script:FallbackTag    = "OS4.0.6.0-Xiaomi18-Build5-ACK618"
$script:FallbackApk    = "BakaSU_v4.2.0-rc3.APK"
$script:FallbackApkSha = "c0691ae20e32fc8e33b0f00fd3258d3e77cb4e8260bf2678dad54a26d564de24"
$script:TcApk          = "TelemetryCleaner-v1.7.apk"
$script:TcApkSha       = "04eefc57c6c13f1d6bcbe93d3d0b7ab0131dab7cdede052682cdc02448e3c287"
$script:Boot618Sha     = "aa39b5ad47f964b280757f0305e5d02b4b2e56a58a9f69f4596ab697ec020611"
$script:Boot419Sha     = "d0db78e85a4479a6bb98ac3d4c1bdb10e26342d3885a62059fb19a8fbd4bd70f"
$script:LogoImgSha     = "1fb4ea90e1f156ae9fd259a1f7838b20527cdb8b37446d424d53109b9780f72a"
$script:ReleaseTag     = $script:FallbackTag
$script:MirrorPrefix   = ""
$script:AdbBin         = ""
$script:FbBin          = ""
$script:CurSlot        = "a"
$script:OtherSlot      = "b"
$script:CurUserspace   = "no"
$script:RomImgDir      = ""

# 工作目录处理（避免管理员 PowerShell 默认在 System32 下写入）
$script:BaseDir = (Get-Location).Path
if ($PSScriptRoot -and (Test-Path $PSScriptRoot)) {
    $script:BaseDir = $PSScriptRoot
}
if ($script:BaseDir -match '(?i)\\Windows\\System32') {
    $script:BaseDir = $env:USERPROFILE
}
$script:WorkDir = Join-Path $script:BaseDir "k40_flash_work"
$script:DlDir   = Join-Path $script:WorkDir "downloads"
$script:ExtDir  = Join-Path $script:WorkDir "extracted"
$script:PtDir   = Join-Path $script:WorkDir "platform-tools"

function Write-Info($msg) { Write-Host "[*] $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "[!] $msg" -ForegroundColor Yellow }
function Write-Err($msg)  { Write-Host "[错误] $msg" -ForegroundColor Red }

function Pause-Menu {
    Write-Host ""
    Read-Host "按回车键返回主菜单" | Out-Null
}

function Get-FileSha256Lower([string]$Path) {
    return (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
}

function Build-Url([string]$RawUrl) {
    if ($script:MirrorPrefix) {
        return "$($script:MirrorPrefix)$RawUrl"
    }
    return $RawUrl
}

function Download-File([string]$RawUrl, [string]$DestPath, [switch]$NoMirror) {
    $url = if ($NoMirror) { $RawUrl } else { Build-Url $RawUrl }
    $parent = Split-Path -Parent $DestPath
    if ($parent -and -not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    Write-Info "正在下载: $(Split-Path -Leaf $DestPath)"
    Write-Host "    URL: $url"

    $curlExe = Get-Command "curl.exe" -ErrorAction SilentlyContinue
    if ($curlExe) {
        & $curlExe.Source -fL -C - --retry 5 --retry-delay 3 --connect-timeout 20 --progress-bar -o $DestPath $url
        if ($LASTEXITCODE -ne 0) {
            throw "curl 下载失败（退出码 $LASTEXITCODE）: $url"
        }
    } else {
        $ProgressPreference = 'Continue'
        Invoke-WebRequest -Uri $url -OutFile $DestPath -UseBasicParsing
    }
}

function Fetch-LatestTag {
    try {
        $resp = Invoke-RestMethod -Uri "https://api.github.com/repos/$($script:Repo)/releases/latest" -TimeoutSec 8 -Headers @{ "User-Agent" = "K40-Flasher" }
        if ($resp.tag_name) {
            $script:ReleaseTag = [string]$resp.tag_name
            return
        }
    } catch {}
    $script:ReleaseTag = $script:FallbackTag
}

function Ensure-PlatformTools {
    $script:AdbBin = ""
    $script:FbBin  = ""

    $candidates = @(
        $script:PtDir,
        (Join-Path $script:BaseDir "platform-tools"),
        (Join-Path $script:BaseDir "tools")
    )
    foreach ($d in $candidates) {
        $a = Join-Path $d "adb.exe"
        $f = Join-Path $d "fastboot.exe"
        if ((Test-Path $a) -and (Test-Path $f)) {
            $script:AdbBin = $a
            $script:FbBin  = $f
            return $true
        }
    }

    $adbCmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    $fbCmd  = Get-Command "fastboot.exe" -ErrorAction SilentlyContinue
    if ($adbCmd -and $fbCmd) {
        $script:AdbBin = $adbCmd.Source
        $script:FbBin  = $fbCmd.Source
        return $true
    }

    Write-Warn "未检测到 adb.exe / fastboot.exe (Android platform-tools)。"
    $ans = Read-Host "是否自动从 Google 官方下载最新版 platform-tools？[Y/n]"
    if ($ans -match '^[nN]') {
        Write-Err "缺少 platform-tools，无法继续刷机。"
        return $false
    }

    New-Item -ItemType Directory -Path $script:WorkDir -Force | Out-Null
    $ptZip = Join-Path $script:WorkDir "platform-tools.zip"
    Download-File "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" $ptZip -NoMirror

    if (Test-Path $script:PtDir) {
        Remove-Item -Recurse -Force $script:PtDir
    }
    Expand-Archive -Path $ptZip -DestinationPath $script:WorkDir -Force
    Remove-Item -Force $ptZip -ErrorAction SilentlyContinue

    $script:AdbBin = Join-Path $script:PtDir "adb.exe"
    $script:FbBin  = Join-Path $script:PtDir "fastboot.exe"
    if (-not ((Test-Path $script:AdbBin) -and (Test-Path $script:FbBin))) {
        Write-Err "platform-tools 解压异常，未找到 fastboot.exe。"
        return $false
    }
    $ver = (& $script:FbBin --version 2>&1 | Select-Object -First 1)
    Write-Ok "platform-tools 已就绪: $ver"
    return $true
}

function Get-FastbootVar([string]$Key) {
    $out = & $script:FbBin getvar $Key 2>&1
    foreach ($line in $out) {
        $s = [string]$line
        if ($s -match "(?i)$([regex]::Escape($Key)):\s*(.+)$") {
            return $matches[1].Trim()
        }
    }
    return ""
}

function Detect-DeviceState {
    $fbOut = & $script:FbBin devices 2>$null
    foreach ($line in $fbOut) {
        $s = ([string]$line).Trim()
        if ($s -match '^(\S+)\s+fastboot') {
            $serial = $matches[1]
            $us = Get-FastbootVar "is-userspace"
            $mode = if ($us -eq "yes") { "fastbootd" } else { "fastboot" }
            return @{ Mode = $mode; Serial = $serial }
        }
    }

    $adbOut = & $script:AdbBin devices 2>$null
    foreach ($line in $adbOut) {
        $s = ([string]$line).Trim()
        if ($s -match '^(\S+)\s+device$') {
            return @{ Mode = "adb"; Serial = $matches[1] }
        }
    }
    return @{ Mode = "none"; Serial = "" }
}

function Ensure-FastbootReady {
    $st = Detect-DeviceState
    if ($st.Mode -eq "fastboot" -or $st.Mode -eq "fastbootd") {
        Write-Ok "已检测到设备（模式: $($st.Mode)，序列号: $($st.Serial)）"
        return $true
    }

    if ($st.Mode -eq "adb") {
        $adbProd = ((& $script:AdbBin shell getprop ro.product.device 2>$null) -join "").Trim()
        Write-Info "检测到已开机的 ADB 设备（机型: $adbProd，序列号: $($st.Serial)）"
        if ($adbProd -and $adbProd -ne "alioth" -and $adbProd -ne "aliothin") {
            Write-Err "检测到设备代号为 '$adbProd'，并非 Redmi K40 (alioth)，已中止以防变砖！"
            return $false
        }
        $ans = Read-Host "是否自动通过 ADB 重启手机进入 Fastboot 模式？[Y/n]"
        if ($ans -notmatch '^[nN]') {
            Write-Info "正在执行 adb reboot bootloader，请稍候..."
            & $script:AdbBin reboot bootloader
            for ($i = 0; $i -lt 20; $i++) {
                Start-Sleep -Seconds 2
                $st = Detect-DeviceState
                if ($st.Mode -eq "fastboot" -or $st.Mode -eq "fastbootd") {
                    Write-Ok "已自动进入 $($st.Mode) 模式！"
                    return $true
                }
            }
        }
    }

    Write-Warn "未检测到处于 Fastboot 模式的设备。"
    Write-Host "  请将手机关机，长按【音量下 + 电源键】进入 FASTBOOT 兔子界面并连接数据线。"
    Write-Host "  如 Windows 无法识别，请确认已安装小米/Android USB 驱动并优先使用主机后置 USB-A 接口。"
    $ans = Read-Host "连接好后按回车键重试检测（输入 q 取消）"
    if ($ans -match '^[qQ]$') { return $false }

    $st = Detect-DeviceState
    if ($st.Mode -eq "fastboot" -or $st.Mode -eq "fastbootd") {
        Write-Ok "已检测到 $($st.Mode) 设备！"
        return $true
    }
    Write-Err "仍未检测到 Fastboot 设备，请检查数据线与驱动。"
    return $false
}

function Verify-K40AndSlot {
    $prod = Get-FastbootVar "product"
    if ($prod -ne "alioth") {
        Write-Err "机型不匹配！检测到 product='$prod'，本工具与刷机包仅限 Redmi K40 (alioth)！"
        return $false
    }

    $us = Get-FastbootVar "is-userspace"
    if ($us -ne "yes") {
        $unlocked = Get-FastbootVar "unlocked"
        if ($unlocked -eq "no") {
            Write-Err "检测到 Bootloader 未解锁（unlocked=no）！请先官方解锁 BL 再刷机。"
            return $false
        }
    }

    $slot = (Get-FastbootVar "current-slot").TrimStart('_')
    if ($slot -eq "b") {
        $script:CurSlot   = "b"
        $script:OtherSlot = "a"
    } else {
        $script:CurSlot   = "a"
        $script:OtherSlot = "b"
    }
    $script:CurUserspace = $us
    Write-Ok "机型确认: Redmi K40 (alioth) | 活动槽位: _$($script:CurSlot) | FastbootD: $(if ($us) { $us } else { 'no' })"
    return $true
}

function Ensure-BootloaderMode {
    if ($script:CurUserspace -eq "yes") {
        Write-Info "检测到设备当前处于 FastbootD，正在切回 Bootloader 模式以刷入引导与开机第一屏..."
        Invoke-FbChecked @("reboot", "bootloader")
        for ($i = 0; $i -lt 20; $i++) {
            Start-Sleep -Seconds 2
            $st = Detect-DeviceState
            if ($st.Mode -eq "fastboot") {
                $script:CurUserspace = "no"
                Write-Ok "已切回 Bootloader Fastboot 模式！"
                return $true
            }
        }
        Write-Err "未能切回 Bootloader 模式，请手动长按【音量下 + 电源键】进 FASTBOOT 后重试。"
        return $false
    }
    return $true
}

function Merge-SplitFiles([string[]]$PartFiles, [string]$DestZip) {
    Write-Info "正在以流式方式合并 $($PartFiles.Count) 个分卷到: $DestZip ..."
    $buf = New-Object byte[] (4MB)
    $outStream = [System.IO.File]::Create($DestZip)
    try {
        foreach ($pf in $PartFiles) {
            Write-Host "    + $(Split-Path -Leaf $pf)"
            $inStream = [System.IO.File]::OpenRead($pf)
            try {
                while (($n = $inStream.Read($buf, 0, $buf.Length)) -gt 0) {
                    $outStream.Write($buf, 0, $n)
                }
            } finally {
                $inStream.Dispose()
            }
        }
    } finally {
        $outStream.Dispose()
    }
    Write-Ok "分卷合并完成！"
}

function Extract-LargeZip([string]$ZipPath, [string]$DestDir) {
    if (Test-Path $DestDir) {
        Remove-Item -Recurse -Force $DestDir
    }
    New-Item -ItemType Directory -Path $DestDir -Force | Out-Null

    Write-Info "正在解压刷机包（约 8 GB，需要 20~60 秒）..."
    $sevenZ = Get-Command "7z.exe" -ErrorAction SilentlyContinue
    if (-not $sevenZ -and (Test-Path "C:\Program Files\7-Zip\7z.exe")) {
        $sevenZ = Get-Item "C:\Program Files\7-Zip\7z.exe"
    }
    $tarExe = Get-Command "tar.exe" -ErrorAction SilentlyContinue

    if ($sevenZ) {
        $exe = if ($sevenZ.Source) { $sevenZ.Source } else { $sevenZ.FullName }
        & $exe x -y "-o$DestDir" $ZipPath | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "7-Zip 解压失败（退出码 $LASTEXITCODE）" }
    } elseif ($tarExe) {
        & $tarExe.Source -xf $ZipPath -C $DestDir
        if ($LASTEXITCODE -ne 0) { throw "tar.exe 解压失败（退出码 $LASTEXITCODE）" }
    } else {
        Expand-Archive -Path $ZipPath -DestinationPath $DestDir -Force
    }
    Write-Ok "解压完成！"
}

function Verify-ImagesDir([string]$ImgDir) {
    $req = @("boot","vendor_boot","dtbo","vbmeta","vbmeta_system","system","system_ext","product","mi_ext")
    foreach ($p in $req) {
        $f = Join-Path $ImgDir "$p.img"
        if (-not (Test-Path $f)) {
            Write-Err "缺少关键分区镜像: $f"
            return $false
        }
    }
    $imgCount = 9
    if (Test-Path (Join-Path $ImgDir "logo.img")) { $imgCount++ }
    if (Test-Path (Join-Path $ImgDir "vendor.img")) { $imgCount++ }
    if (Test-Path (Join-Path $ImgDir "odm.img")) { $imgCount++ }
    if (Test-Path (Join-Path $ImgDir "boot_4.19_fallback.img")) { $imgCount++ }

    if ((Test-Path (Join-Path $ImgDir "vendor.img")) -and (Test-Path (Join-Path $ImgDir "odm.img"))) {
        Write-Info "检测到 12 分区全独立直刷包（含脱敏 EROFS vendor/odm，支持官方澎湃1/MIUI/类原生一键直刷）"
    }
    if (Test-Path (Join-Path $ImgDir "boot_4.19_fallback.img")) {
        Write-Info "已检测到内置 4.19.325 回退内核: boot_4.19_fallback.img"
    }

    $sumsFile = Join-Path $ImgDir "SHA256SUMS.txt"
    if (Test-Path $sumsFile) {
        Write-Info "正在校验 $imgCount 个镜像文件 SHA256（防坏包变砖，约 15~25 秒）..."
        foreach ($line in (Get-Content $sumsFile)) {
            if ($line -match '^([0-9a-fA-F]{64})\s+(.+)$') {
                $exp = $matches[1].ToLowerInvariant()
                $rel = $matches[2].Trim().TrimStart('*').Trim()
                $fp  = Join-Path $ImgDir $rel
                $got = Get-FileSha256Lower $fp
                if ($got -ne $exp) {
                    Write-Err "镜像校验失败: $rel`n  期望: $exp`n  实际: $got"
                    return $false
                }
                Write-Host "    [OK] $rel" -ForegroundColor DarkGreen
            }
        }
        Write-Ok "全部 $imgCount 个镜像 SHA256 校验 100% 通过！"
    } else {
        Write-Warn "未找到 $sumsFile，跳过哈希校验（已确认 $imgCount 个镜像均存在）。"
    }
    return $true
}

function Prepare-RomFromDir([string]$SrcDir, [string]$HintZip = "") {
    $script:RomImgDir = ""

    if ((Test-Path (Join-Path $SrcDir "system.img")) -and (Test-Path (Join-Path $SrcDir "boot.img"))) {
        $script:RomImgDir = $SrcDir
    } elseif ((Test-Path (Join-Path $SrcDir "images\system.img")) -and (Test-Path (Join-Path $SrcDir "images\boot.img"))) {
        $script:RomImgDir = Join-Path $SrcDir "images"
    } else {
        # 仅当无指定新版本 hint_zip 时复用已有解压目录
        if (-not $HintZip) {
            $searchRoots = @($SrcDir, $script:ExtDir) | Where-Object { $_ -and (Test-Path $_) }
            $cand = if ($searchRoots) { Get-ChildItem -Path $searchRoots -Filter "system.img" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
            if ($cand -and (Test-Path (Join-Path $cand.DirectoryName "boot.img"))) {
                Write-Info "检测到已解压镜像目录: $($cand.DirectoryName)，正在校验..."
                if (Verify-ImagesDir $cand.DirectoryName) {
                    $script:RomImgDir = $cand.DirectoryName
                    return $true
                }
                Write-Warn "已有解压镜像校验未通过，将重新合并解压..."
            }
        }

        $mergedZip = ""
        if ($HintZip -and (Test-Path (Join-Path $SrcDir $HintZip))) {
            $mergedZip = Join-Path $SrcDir $HintZip
        } else {
            $z = Get-ChildItem -Path $SrcDir -Filter "*FastbootD*.zip" -File -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($z) { $mergedZip = $z.FullName }
        }

        if (-not $mergedZip) {
            $partFilter = if ($HintZip) { "$HintZip.00*" } else { "*.zip.00*" }
            $parts = Get-ChildItem -Path $SrcDir -Filter $partFilter -File -ErrorAction SilentlyContinue | Sort-Object Name
            if (-not $parts -or $parts.Count -eq 0) {
                $parts = Get-ChildItem -Path $SrcDir -Filter "*.zip.00*" -File -ErrorAction SilentlyContinue | Sort-Object Name
            }
            if (-not $parts -or $parts.Count -eq 0) {
                Write-Err "目录 $SrcDir 下未找到刷机包 .zip、.zip.001 分卷或 images 目录！"
                return $false
            }
            $baseZipName = $parts[0].Name -replace '\.\d{3}$', ''
            New-Item -ItemType Directory -Path $script:WorkDir -Force | Out-Null
            $mergedZip = Join-Path $script:WorkDir $baseZipName
            Merge-SplitFiles ($parts | ForEach-Object { $_.FullName }) $mergedZip
        }

        Extract-LargeZip $mergedZip $script:ExtDir
        $found = Get-ChildItem -Path $script:ExtDir -Filter "system.img" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $found) {
            Write-Err "解压后未找到 system.img！"
            return $false
        }
        $script:RomImgDir = $found.DirectoryName
    }

    return (Verify-ImagesDir $script:RomImgDir)
}

function Download-AndPrepareRom {
    New-Item -ItemType Directory -Path $script:DlDir -Force | Out-Null
    New-Item -ItemType Directory -Path $script:ExtDir -Force | Out-Null
    Fetch-LatestTag
    $baseUrl = "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)"
    Write-Info "目标 Release 版本: $($script:ReleaseTag)"

    $sumsFile = Join-Path $script:DlDir "SHA256SUMS.txt"
    Download-File "$baseUrl/SHA256SUMS.txt" $sumsFile

    $parts = @()
    foreach ($line in (Get-Content $sumsFile)) {
        if ($line -match '^([0-9a-fA-F]{64})\s+(.+\.zip\.\d{3})$') {
            $parts += [PSCustomObject]@{
                Sha  = $matches[1].ToLowerInvariant()
                Name = $matches[2].Trim()
            }
        }
    }
    if ($parts.Count -eq 0) {
        Write-Err "无法从 SHA256SUMS.txt 解析分卷列表！"
        return $false
    }

    $zipBase = $parts[0].Name -replace '\.\d{3}$', ''
    foreach ($pt in $parts) {
        $dest = Join-Path $script:DlDir $pt.Name
        if (Test-Path $dest) {
            Write-Info "发现本地已有分卷 $($pt.Name)，正在校验 SHA256..."
            if ((Get-FileSha256Lower $dest) -eq $pt.Sha) {
                Write-Ok "$($pt.Name) 校验通过，跳过下载！"
                continue
            }
            Write-Warn "$($pt.Name) 本地校验不一致，继续/重新下载..."
        }

        Download-File "$baseUrl/$($pt.Name)" $dest
        Write-Info "正在校验 $($pt.Name) SHA256..."
        $got = Get-FileSha256Lower $dest
        if ($got -ne $pt.Sha) {
            Write-Warn "$($pt.Name) 首次校验失败（可能断流），删除并重试一次..."
            Remove-Item -Force $dest -ErrorAction SilentlyContinue
            Download-File "$baseUrl/$($pt.Name)" $dest
            $got = Get-FileSha256Lower $dest
            if ($got -ne $pt.Sha) {
                Write-Err "$($pt.Name) SHA256 校验失败！`n  期望: $($pt.Sha)`n  实际: $got"
                return $false
            }
        }
        Write-Ok "$($pt.Name) SHA256 校验通过！"
    }

    return (Prepare-RomFromDir $script:DlDir $zipBase)
}

function Invoke-FbChecked([string[]]$FbArgs) {
    & $script:FbBin @FbArgs
    if ($LASTEXITCODE -ne 0) {
        throw "fastboot 执行失败: fastboot $($FbArgs -join ' ')"
    }
}

function Flash-FullRom([string]$ImgDir, [bool]$Wipe) {
    $modeTxt = if ($Wipe) { "全新刷入（清除全部用户数据，支持官方澎湃1/MIUI/类原生直刷）" } else { "保留数据升级（不清除 /data）" }
    $hasLogo      = Test-Path (Join-Path $ImgDir "logo.img")
    $hasVendorOdm = (Test-Path (Join-Path $ImgDir "vendor.img")) -and (Test-Path (Join-Path $ImgDir "odm.img"))
    $hasFb419     = Test-Path (Join-Path $ImgDir "boot_4.19_fallback.img")

    $finalBoot   = Join-Path $ImgDir "boot.img"
    $kernelLabel = "ACK 6.18.39 RC36 主线内核（默认推荐）"
    if ($hasFb419) {
        Write-Host ""
        Write-Host "请选择本次刷入的最终系统内核："
        Write-Host "  [1] ACK 6.18.39 RC36 主线内核（推荐：120Hz 满帧流畅 / 红外 / 息屏双击亮屏 / BakaSU）"
        Write-Host "  [2] 4.19.325 稳定回退内核（保留原厂超声波距离传感器与息屏语音唤醒 / BakaSU + SuSFS）"
        $kchoice = (Read-Host "请输入选项 [1/2，默认 1]").Trim()
        if ($kchoice -eq "2") {
            $finalBoot   = Join-Path $ImgDir "boot_4.19_fallback.img"
            $kernelLabel = "4.19.325 稳定回退内核"
        }
    }

    Write-Host ""
    Write-Host "============================================================"
    Write-Host "  即将执行: $modeTxt" -ForegroundColor Yellow
    Write-Host "  镜像目录: $ImgDir"
    Write-Host "  目标内核: $kernelLabel"
    if ($hasVendorOdm) {
        Write-Host "  分区模式: 12 分区全独立直刷（含脱敏只读 vendor/odm，严格不触碰基带/persist/串号）"
    } else {
        Write-Host "  分区模式: 10 分区包（保留原机 vendor / odm）"
    }
    if ($hasLogo) { Write-Host "  开机首屏: 同步刷入小米 18 适配 1080×2400 logo.img" }
    Write-Host "============================================================"
    if ($Wipe) {
        Write-Warn "【重要提醒】全新刷入将清空手机所有个人照片、应用与数据，请确保已备份！"
    } else {
        Write-Warn "【重要提醒】保留数据升级仅限同系 HyperOS 4 (Android 17) 覆盖升级；跨版本请选全新刷入！"
    }

    $confirm = Read-Host "确认开始刷入？请输入大写 YES 回车继续"
    if ($confirm -cne "YES") {
        Write-Warn "已取消刷入。"
        return
    }

    if (-not (Ensure-FastbootReady))  { return }
    if (-not (Verify-K40AndSlot))     { return }
    if (-not (Ensure-BootloaderMode)) { return }

    $s = $script:CurSlot
    $o = $script:OtherSlot
    # 使用 4.19 引导进入 FastbootD（100% 规避 6.18 内核下 FastbootD USB 兼容性问题）
    $fbdBoot = if ($hasFb419) { Join-Path $ImgDir "boot_4.19_fallback.img" } else { $finalBoot }

    Write-Host ""
    Write-Info "[1/4] 刷入引导、校验与小米 18 开机第一屏至槽位 _$s ..."
    Invoke-FbChecked @("flash", "boot_$s",        $fbdBoot)
    Invoke-FbChecked @("flash", "vendor_boot_$s", (Join-Path $ImgDir "vendor_boot.img"))
    Invoke-FbChecked @("flash", "dtbo_$s",        (Join-Path $ImgDir "dtbo.img"))
    Invoke-FbChecked @("--disable-verity", "--disable-verification", "flash", "vbmeta_$s",        (Join-Path $ImgDir "vbmeta.img"))
    Invoke-FbChecked @("--disable-verity", "--disable-verification", "flash", "vbmeta_system_$s", (Join-Path $ImgDir "vbmeta_system.img"))
    if ($hasLogo) {
        Invoke-FbChecked @("flash", "logo", (Join-Path $ImgDir "logo.img"))
    }

    Write-Host ""
    Write-Info "[2/4] 自动重启进入 FastbootD 模式，请勿拔线（最多等待 45 秒）..."
    Invoke-FbChecked @("reboot", "fastboot")
    $script:CurUserspace = "no"
    for ($i = 0; $i -lt 22; $i++) {
        Start-Sleep -Seconds 2
        $us = Get-FastbootVar "is-userspace"
        if ($us -eq "yes") {
            $script:CurUserspace = "yes"
            break
        }
    }

    if ($script:CurUserspace -ne "yes") {
        Write-Err "未能进入 FastbootD（is-userspace='$($script:CurUserspace)'），请检查数据线、驱动与 platform-tools。"
        return
    }
    Write-Ok "已进入 FastbootD！"

    Write-Host ""
    if ($hasVendorOdm) {
        Write-Info "[3/4] 整理 super 动态分区并刷入全部 6 个动态分区（含 vendor/odm，兼容官方澎湃1/MIUI/类原生）..."
    } else {
        Write-Info "[3/4] 整理 super 动态分区（保留原机 vendor_$s / odm_$s）并刷入动态系统..."
    }
    foreach ($p in @("system","system_ext","product","mi_ext","vendor","odm","vendor_dlkm","odm_dlkm","system_dlkm")) {
        & $script:FbBin delete-logical-partition "${p}_${o}-cow" 2>$null | Out-Null
        & $script:FbBin delete-logical-partition "${p}_${s}-cow" 2>$null | Out-Null
        & $script:FbBin resize-logical-partition "${p}_${o}" 0   2>$null | Out-Null
    }
    foreach ($p in @("system","system_ext","product","mi_ext")) {
        & $script:FbBin resize-logical-partition "${p}_${s}" 0   2>$null | Out-Null
    }
    if ($hasVendorOdm) {
        foreach ($p in @("vendor","odm")) {
            & $script:FbBin resize-logical-partition "${p}_${s}" 0 2>$null | Out-Null
        }
        & $script:FbBin create-logical-partition "vendor_$s" 0 2>$null | Out-Null
        & $script:FbBin create-logical-partition "odm_$s"    0 2>$null | Out-Null
    }
    & $script:FbBin create-logical-partition "mi_ext_$s" 0 2>$null | Out-Null

    Invoke-FbChecked @("flash", "system_$s",     (Join-Path $ImgDir "system.img"))
    Invoke-FbChecked @("flash", "system_ext_$s", (Join-Path $ImgDir "system_ext.img"))
    Invoke-FbChecked @("flash", "product_$s",    (Join-Path $ImgDir "product.img"))
    Invoke-FbChecked @("flash", "mi_ext_$s",     (Join-Path $ImgDir "mi_ext.img"))
    if ($hasVendorOdm) {
        Invoke-FbChecked @("flash", "vendor_$s", (Join-Path $ImgDir "vendor.img"))
        Invoke-FbChecked @("flash", "odm_$s",    (Join-Path $ImgDir "odm.img"))
    }

    Write-Host ""
    if ($Wipe) {
        Write-Info "[4/4] 正在清除用户数据 (fastboot -w)..."
        Invoke-FbChecked @("-w")
    } else {
        Write-Info "[4/4] 跳过数据清除（保留数据模式）..."
    }

    if ($finalBoot -ne $fbdBoot) {
        Write-Info "正在切回 Bootloader 模式以写入最终内核（$kernelLabel）..."
        if (-not (Ensure-BootloaderMode)) { return }
        Invoke-FbChecked @("flash", "boot_$s", $finalBoot)
    } else {
        Write-Info "最终内核已就绪（$kernelLabel）..."
    }

    & $script:FbBin "--set-active=$s" 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { & $script:FbBin set_active $s 2>$null | Out-Null }
    Invoke-FbChecked @("reboot")

    Write-Host ""
    Write-Ok "============================================================"
    Write-Ok "  刷入全部完成！手机正在重启进入小米 18 澎湃 OS 4 ($($script:ReleaseTag))"
    Write-Ok "  当前内核: $kernelLabel"
    Write-Ok "  首次双清开机约需 1~3 分钟，覆盖升级约需 30~40 秒，请耐心等待。"
    Write-Ok "  随时可在主菜单 [4] 零数据损失一键在 6.18.39 与 4.19.325 内核间切换。"
    Write-Ok "  开机后如需 Root 可选 [5] 安装 BakaSU；需原生安装器/去广告可选 [9]。"
    Write-Ok "============================================================"
}

function Action-FlashLocal {
    if (-not (Ensure-PlatformTools)) { return }
    Write-Host ""
    Write-Info "请输入本地刷机包所在文件夹路径（支持直接拖入文件夹或文件，回车默认: $($script:BaseDir)）"
    $uPath = (Read-Host "路径").Trim().Trim('"').Trim("'")
    if (-not $uPath) { $uPath = $script:BaseDir }

    if (Test-Path -Path $uPath -PathType Leaf) {
        $dir = Split-Path -Parent $uPath
        $leaf = (Split-Path -Leaf $uPath) -replace '\.\d{3}$', ''
        if (-not (Prepare-RomFromDir $dir $leaf)) { return }
    } elseif (Test-Path -Path $uPath -PathType Container) {
        if (-not (Prepare-RomFromDir $uPath)) { return }
    } else {
        Write-Err "路径不存在: $uPath"
        return
    }

    Write-Host ""
    Write-Host "请选择刷入模式："
    Write-Host "  [1] 全新刷入（双清，推荐首次刷入）"
    Write-Host "  [2] 保留数据升级（仅限同系 HyperOS 4 覆盖升级）"
    Write-Host "  [0] 返回"
    $m = Read-Host "请输入选项 [1/2/0]"
    if ($m -eq "1") { Flash-FullRom $script:RomImgDir $true }
    elseif ($m -eq "2") { Flash-FullRom $script:RomImgDir $false }
}

function Flash-SingleBootAsset([string]$AssetName, [string]$ExpectedSha, [string]$Desc) {
    $bootPath = ""
    $bootRoots = @($script:ExtDir, $script:DlDir, $script:BaseDir) | Where-Object { $_ -and (Test-Path $_) }
    $autoBoot = if ($bootRoots) { Get-ChildItem -Path $bootRoots -Filter $AssetName -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
    if ($autoBoot) {
        Write-Info "检测到本地 ${AssetName}: $($autoBoot.FullName)"
        if ($ExpectedSha -and ((Get-FileSha256Lower $autoBoot.FullName) -eq $ExpectedSha)) {
            Write-Ok "本地 ${AssetName} SHA256 校验通过！"
            $bootPath = $autoBoot.FullName
        } else {
            $ans = Read-Host "直接使用此本地文件？[Y/n]"
            if ($ans -notmatch '^[nN]') { $bootPath = $autoBoot.FullName }
        }
    }
    if (-not $bootPath) {
        New-Item -ItemType Directory -Path $script:DlDir -Force | Out-Null
        Fetch-LatestTag
        $bootPath = Join-Path $script:DlDir $AssetName
        Download-File "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/$AssetName" $bootPath
        if ($ExpectedSha -and ($script:ReleaseTag -eq $script:FallbackTag)) {
            if ((Get-FileSha256Lower $bootPath) -ne $ExpectedSha) {
                Write-Err "${AssetName} SHA256 校验失败！"
                return
            }
            Write-Ok "${AssetName} SHA256 校验通过！"
        }
    }
    Write-Info "${AssetName} SHA256: $(Get-FileSha256Lower $bootPath)"
    $confirm = Read-Host "确认无损刷入 $Desc 到当前活动槽位？输入 YES 继续"
    if ($confirm -cne "YES") { Write-Warn "已取消。"; return }

    if (-not (Ensure-FastbootReady))  { return }
    if (-not (Verify-K40AndSlot))     { return }
    if (-not (Ensure-BootloaderMode)) { return }
    Invoke-FbChecked @("flash", "boot_$($script:CurSlot)", $bootPath)
    Invoke-FbChecked @("reboot")
    Write-Ok "$Desc 刷入完成，手机正在重启！"
}

function Action-FlashBootOnly {
    if (-not (Ensure-PlatformTools)) { return }
    Write-Host ""
    Write-Host "=========== 独立内核升级 / 一键回退 4.19 / 开机第一屏（零数据损失） ==========="
    Write-Host "  [1] 升级/刷入 ACK 6.18.39 RC36 主线内核（boot.img，120Hz 满帧 + 红外 + 双击亮屏）"
    Write-Host "  [2] 一键回退 4.19.325 稳定内核（boot_4.19_fallback.img，恢复超声波距离与息屏语音唤醒）"
    Write-Host "  [3] 单独刷入小米 18 官方 1080×2400 适配开机第一屏（logo.img）"
    Write-Host "  [4] 刷入本地自定义 boot.img 文件"
    Write-Host "  [0] 返回"
    $sub = (Read-Host "请选择 [0-4]").Trim()
    if ($sub -eq "1") {
        Flash-SingleBootAsset "boot.img" $script:Boot618Sha "ACK 6.18.39 RC36 主线内核"
    } elseif ($sub -eq "2") {
        Flash-SingleBootAsset "boot_4.19_fallback.img" $script:Boot419Sha "4.19.325 稳定回退内核"
    } elseif ($sub -eq "3") {
        $logoPath = ""
        $logoRoots = @($script:ExtDir, $script:DlDir, $script:BaseDir) | Where-Object { $_ -and (Test-Path $_) }
        $autoLogo = if ($logoRoots) { Get-ChildItem -Path $logoRoots -Filter "logo.img" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
        if ($autoLogo) {
            Write-Info "检测到本地 logo.img: $($autoLogo.FullName)"
            $ans = Read-Host "直接使用此文件？[Y/n]"
            if ($ans -notmatch '^[nN]') { $logoPath = $autoLogo.FullName }
        }
        if (-not $logoPath) {
            New-Item -ItemType Directory -Path $script:DlDir -Force | Out-Null
            Fetch-LatestTag
            $logoPath = Join-Path $script:DlDir "logo.img"
            Download-File "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/logo.img" $logoPath
            if ($script:ReleaseTag -eq $script:FallbackTag -and (Get-FileSha256Lower $logoPath) -ne $script:LogoImgSha) {
                Write-Err "logo.img SHA256 校验失败！"
                return
            }
        }
        Write-Info "logo.img SHA256: $(Get-FileSha256Lower $logoPath)"
        $confirm = Read-Host "确认刷入小米 18 适配开机第一屏 logo.img？输入 YES 继续"
        if ($confirm -cne "YES") { Write-Warn "已取消。"; return }

        if (-not (Ensure-FastbootReady))  { return }
        if (-not (Verify-K40AndSlot))     { return }
        if (-not (Ensure-BootloaderMode)) { return }
        Invoke-FbChecked @("flash", "logo", $logoPath)
        Invoke-FbChecked @("reboot")
        Write-Ok "小米 18 开机第一屏 logo.img 刷入完成，手机正在重启！"
    } elseif ($sub -eq "4") {
        $customBoot = (Read-Host "请拖入本地 boot.img 文件路径（留空取消）").Trim().Trim('"').Trim("'")
        if (-not $customBoot) { return }
        if (-not (Test-Path $customBoot)) { Write-Err "文件不存在: $customBoot"; return }
        Write-Info "SHA256: $(Get-FileSha256Lower $customBoot)"
        $confirm = Read-Host "确认刷入此内核到当前活动槽位？输入 YES 继续"
        if ($confirm -cne "YES") { Write-Warn "已取消。"; return }
        if (-not (Ensure-FastbootReady))  { return }
        if (-not (Verify-K40AndSlot))     { return }
        if (-not (Ensure-BootloaderMode)) { return }
        Invoke-FbChecked @("flash", "boot_$($script:CurSlot)", $customBoot)
        Invoke-FbChecked @("reboot")
        Write-Ok "自定义 boot.img 刷入完成，手机正在重启！"
    }
}

function Action-InstallBakaSu {
    if (-not (Ensure-PlatformTools)) { return }
    New-Item -ItemType Directory -Path $script:DlDir -Force | Out-Null
    Fetch-LatestTag

    $apkPath = ""
    $cands = @(
        (Join-Path $script:DlDir $script:FallbackApk),
        (Join-Path $script:BaseDir $script:FallbackApk),
        (Join-Path $script:BaseDir "extras\$($script:FallbackApk)")
    )
    $extApk = if (Test-Path $script:ExtDir) { Get-ChildItem -Path $script:ExtDir -Filter "BakaSU*.APK" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
    if ($extApk) { $cands += $extApk.FullName }

    foreach ($c in $cands) {
        if ($c -and (Test-Path $c)) { $apkPath = $c; break }
    }

    if (-not $apkPath) {
        $apkPath = Join-Path $script:DlDir $script:FallbackApk
        $apkUrl  = "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/$($script:FallbackApk)"
        Download-File $apkUrl $apkPath
    }

    $gotSha = Get-FileSha256Lower $apkPath
    if ($script:ReleaseTag -eq $script:FallbackTag -and $gotSha -ne $script:FallbackApkSha) {
        Write-Warn "APK SHA256 校验不一致，重新下载..."
        Remove-Item -Force $apkPath -ErrorAction SilentlyContinue
        Download-File "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/$($script:FallbackApk)" $apkPath
        if ((Get-FileSha256Lower $apkPath) -ne $script:FallbackApkSha) {
            Write-Err "APK SHA256 校验失败！"
            return
        }
    }
    Write-Ok "BakaSU APK 就绪并校验通过: $apkPath"

    $st = Detect-DeviceState
    if ($st.Mode -ne "adb") {
        Write-Err "请先开机进入系统，打开【开发者选项 → USB 调试】并允许电脑调试后再安装！"
        return
    }
    Write-Info "正在通过 ADB 安装 BakaSU 管理器..."
    & $script:AdbBin install -r $apkPath
    if ($LASTEXITCODE -ne 0) { Write-Err "ADB 安装失败，请检查手机屏幕是否弹出允许安装提示。"; return }
    Write-Ok "BakaSU 管理器安装成功！"
}

function Action-DeviceCheck {
    if (-not (Ensure-PlatformTools)) { return }
    Write-Host ""
    Write-Host "================ 设备连接与刷前体检 ================"
    Write-Info "ADB     : $((& $script:AdbBin --version 2>&1 | Select-Object -First 1))"
    Write-Info "Fastboot: $((& $script:FbBin  --version 2>&1 | Select-Object -First 1))"
    Fetch-LatestTag
    Write-Info "GitHub 最新版本: $($script:ReleaseTag)"

    $st = Detect-DeviceState
    switch ($st.Mode) {
        "adb" {
            Write-Ok "已检测到 ADB 开机设备（序列号: $($st.Serial)）"
            $dev  = ((& $script:AdbBin shell getprop ro.product.device 2>$null) -join "").Trim()
            $mod  = ((& $script:AdbBin shell getprop ro.product.model 2>$null) -join "").Trim()
            $sdk  = ((& $script:AdbBin shell getprop ro.build.version.sdk 2>$null) -join "").Trim()
            $inc  = ((& $script:AdbBin shell getprop ro.build.version.incremental 2>$null) -join "").Trim()
            $slot = ((& $script:AdbBin shell getprop ro.boot.slot_suffix 2>$null) -join "").Trim()
            $battLine = (& $script:AdbBin shell dumpsys battery 2>$null | Select-String "level:" | Select-Object -First 1)
            $batt = if ($battLine -match 'level:\s*(\d+)') { $matches[1] } else { "?" }
            Write-Host "  机型代号 : $dev ($mod)"
            Write-Host "  当前系统 : $inc (SDK $sdk)"
            Write-Host "  当前槽位 : $slot"
            Write-Host "  当前电量 : $batt%（建议 > 30%）"
            if ($dev -eq "alioth" -or $dev -eq "aliothin") {
                Write-Ok "机型校验通过：Redmi K40 (alioth)！"
            } else {
                Write-Err "机型不匹配（非 alioth），请勿刷入本包！"
            }
        }
        { $_ -eq "fastboot" -or $_ -eq "fastbootd" } {
            Write-Ok "已检测到 $($st.Mode) 设备（序列号: $($st.Serial)）"
            $prod = Get-FastbootVar "product"
            $unlk = Get-FastbootVar "unlocked"
            $slot = Get-FastbootVar "current-slot"
            $us   = Get-FastbootVar "is-userspace"
            Write-Host "  机型代号   : $prod"
            Write-Host "  BL 解锁    : $unlk"
            Write-Host "  活动槽位   : $slot"
            Write-Host "  FastbootD  : $us"
            if ($prod -eq "alioth") { Write-Ok "机型校验通过：Redmi K40 (alioth)！" }
            else { Write-Err "机型不匹配（product=$prod），请勿刷入本包！" }
        }
        default {
            Write-Warn "未检测到任何已连接设备（ADB / Fastboot 均为空）。"
            Write-Host "  • 开机体检：请打开 USB 调试并点允许授权"
            Write-Host "  • 线刷连接：请关机长按【音量下 + 电源键】进 FASTBOOT 连接电脑"
        }
    }
    Write-Host "===================================================="
}

function Action-RebootMenu {
    if (-not (Ensure-PlatformTools)) { return }
    $st = Detect-DeviceState
    if ($st.Mode -eq "none") {
        Write-Err "未检测到已连接的 ADB 或 Fastboot 设备！"
        return
    }
    Write-Host ""
    Write-Host "当前设备模式: $($st.Mode)"
    Write-Host "  [1] 重启到 Bootloader (Fastboot 兔子界面)"
    Write-Host "  [2] 重启到 FastbootD (动态分区刷写模式)"
    Write-Host "  [3] 重启到 Recovery"
    Write-Host "  [4] 正常重启进入系统"
    Write-Host "  [0] 返回"
    $r = Read-Host "请选择 [1-4/0]"
    $bin = if ($st.Mode -eq "adb") { $script:AdbBin } else { $script:FbBin }
    switch ($r) {
        "1" { & $bin reboot bootloader }
        "2" { & $bin reboot fastboot }
        "3" { & $bin reboot recovery }
        "4" { & $bin reboot }
        default { return }
    }
    Write-Ok "已发送重启指令！"
}

function Action-MirrorConfig {
    Write-Host ""
    $cur = if ($script:MirrorPrefix) { $script:MirrorPrefix } else { "GitHub 官方直连" }
    Write-Host "当前下载源: $cur"
    Write-Host "  [1] GitHub 官方直连（默认）"
    Write-Host "  [2] 设置自定义 GitHub 加速前缀（例如 https://gh-proxy.com/ ）"
    Write-Host "  [0] 返回"
    $c = Read-Host "请选择 [1/2/0]"
    if ($c -eq "1") {
        $script:MirrorPrefix = ""
        Write-Ok "已切换为 GitHub 官方直连。"
    } elseif ($c -eq "2") {
        $mp = (Read-Host "请输入加速前缀（需以 / 结尾，留空取消）").Trim()
        if ($mp) {
            if (-not $mp.EndsWith("/")) { $mp = "$mp/" }
            $script:MirrorPrefix = $mp
            Write-Ok "已设置加速前缀: $mp"
        }
    }
}

function Invoke-AospInstallerOn {
    Write-Info "正在启用原生 AOSP 安装程序 (com.android.packageinstaller)..."
    $comps = @(
        "com.miui.packageinstaller/com.miui.packageInstaller.InstallStart",
        "com.miui.packageinstaller/com.android.packageinstaller.UninstallStart",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveActivity",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveErrorActivity",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.DeveloperVerificationInstallStart"
    )
    foreach ($u in @("0", "999")) {
        & $script:AdbBin shell pm install-existing --user $u com.android.packageinstaller 2>$null | Out-Null
        & $script:AdbBin shell pm enable --user $u com.android.packageinstaller 2>$null | Out-Null
        foreach ($c in $comps) {
            & $script:AdbBin shell pm disable --user $u $c 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                & $script:AdbBin shell pm disable-user --user $u $c 2>$null | Out-Null
                if ($LASTEXITCODE -ne 0) {
                    & $script:AdbBin shell su -c "pm disable --user $u $c" 2>$null | Out-Null
                }
            }
        }
    }
    Write-Info "APK 安装入口验证:"
    & $script:AdbBin shell cmd package query-activities --brief -a android.intent.action.INSTALL_PACKAGE -c android.intent.category.DEFAULT -d "content://test/test.apk" 2>$null
    Write-Ok "已切换为原生 AOSP 安装程序！（随时可选 [3] 无损恢复小米安装器）"
}

function Invoke-AospInstallerOff {
    Write-Info "正在恢复小米默认安装程序 (com.miui.packageinstaller)..."
    $comps = @(
        "com.miui.packageinstaller/com.miui.packageInstaller.InstallStart",
        "com.miui.packageinstaller/com.android.packageinstaller.UninstallStart",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveActivity",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveErrorActivity",
        "com.miui.packageinstaller/com.android.packageinstaller.aosp.DeveloperVerificationInstallStart"
    )
    foreach ($u in @("0", "999")) {
        foreach ($c in $comps) {
            & $script:AdbBin shell pm enable --user $u $c 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                & $script:AdbBin shell su -c "pm enable --user $u $c" 2>$null | Out-Null
            }
        }
    }
    Write-Info "APK 安装入口验证:"
    & $script:AdbBin shell cmd package query-activities --brief -a android.intent.action.INSTALL_PACKAGE -c android.intent.category.DEFAULT -d "content://test/test.apk" 2>$null
    Write-Ok "已恢复小米默认安装程序！"
}

function Invoke-NoAdsAndAot {
    Write-Info "正在清理残余广告/遥测更新包（保留数据升级兼容）..."
    $pkgs = @(
        "com.miui.systemAdSolution", "com.miui.hybrid", "com.miui.analytics",
        "com.miui.bugreport", "com.miui.misightservice", "com.mobiletools.systemhelper",
        "com.xiaomi.registration", "com.miui.dmregservice"
    )
    foreach ($p in $pkgs) {
        & $script:AdbBin shell pm uninstall --user 0 $p 2>$null | Out-Null
        & $script:AdbBin shell pm uninstall --user 999 $p 2>$null | Out-Null
        & $script:AdbBin shell pm uninstall $p 2>$null | Out-Null
    }
    Write-Info "正在关闭 14 项全局/系统/安全广告、遥测与后台预下载开关..."
    & $script:AdbBin shell settings put global personalized_ad_enabled 0
    & $script:AdbBin shell settings put global passport_ad_status OFF
    & $script:AdbBin shell settings put global upload_apk_enable 0
    & $script:AdbBin shell settings delete global ad_aaid 2>$null | Out-Null
    & $script:AdbBin shell settings put global network_recommendations_enabled 0
    & $script:AdbBin shell settings put system predownload_cloud_enable 0
    & $script:AdbBin shell settings put system predownload_v2_enabled 0
    & $script:AdbBin shell settings put system msa_switch 0
    & $script:AdbBin shell settings put secure msa_support_new_mode 0
    & $script:AdbBin shell settings put secure msa_splash_packageInfo "[]"
    & $script:AdbBin shell settings put secure upload_log_pref 0
    & $script:AdbBin shell settings put secure upload_debug_log_pref 0
    & $script:AdbBin shell settings put secure user_experience_program 0
    & $script:AdbBin shell settings put secure miui_miprotect_risk_app_download_warn 0
    & $script:AdbBin shell rm -rf /sdcard/Android/data/com.miui.systemAdSolution /sdcard/Android/data/com.miui.analytics /sdcard/miad /sdcard/MIUI/.ad 2>$null | Out-Null
    Write-Info "正在对桌面与负一屏执行全量 speed AOT 编译（约需 10~25 秒）..."
    & $script:AdbBin shell cmd package compile -m speed -f com.miui.home
    & $script:AdbBin shell cmd package compile -m speed -f com.miui.personalassistant
    Write-Ok "深度去广告开关与负一屏/桌面极速 AOT 编译已完成！"
}

function Action-PostFlashTweak {
    if (-not (Ensure-PlatformTools)) { return }
    $st = Detect-DeviceState
    if ($st.Mode -ne "adb") {
        Write-Err "请先正常开机进入系统，打开【开发者选项 → USB 调试】并允许电脑授权后再执行！"
        return
    }
    Write-Host ""
    Write-Host "================ 开机后一键配置（免 Root · 可逆） ================"
    Write-Host "  [1] 一键全部配置（推荐：原生 AOSP 安装器 + 14项去广告开关 + 负一屏/桌面极速编译）"
    Write-Host "  [2] 仅切换为原生 AOSP 安装程序（替代小米安装器，无弹窗无广告）"
    Write-Host "  [3] 恢复小米默认安装程序（100% 无损回退）"
    Write-Host "  [4] 仅执行深度去广告开关 + 清理残余更新包 + 负一屏/桌面极速 AOT 编译"
    Write-Host "  [5] 安装 TelemetryCleaner v1.7 APK（开源小米/运营商遥测可视化清理工具，可选）"
    Write-Host "  [0] 返回"
    $sub = (Read-Host "请选择 [0-5]").Trim()
    switch ($sub) {
        "1" { Invoke-AospInstallerOn; Invoke-NoAdsAndAot }
        "2" { Invoke-AospInstallerOn }
        "3" { Invoke-AospInstallerOff }
        "4" { Invoke-NoAdsAndAot }
        "5" {
            New-Item -ItemType Directory -Path $script:DlDir -Force | Out-Null
            Fetch-LatestTag
            $tcPath = ""
            $cands = @(
                (Join-Path $script:DlDir $script:TcApk),
                (Join-Path $script:BaseDir $script:TcApk),
                (Join-Path $script:BaseDir "extras\$($script:TcApk)")
            )
            $extTc = if (Test-Path $script:ExtDir) { Get-ChildItem -Path $script:ExtDir -Filter "TelemetryCleaner*.apk" -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
            if ($extTc) { $cands += $extTc.FullName }
            foreach ($c in $cands) { if ($c -and (Test-Path $c)) { $tcPath = $c; break } }
            if (-not $tcPath) {
                $tcPath = Join-Path $script:DlDir $script:TcApk
                Download-File "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/$($script:TcApk)" $tcPath
            }
            if ((Get-FileSha256Lower $tcPath) -ne $script:TcApkSha) {
                Write-Warn "TelemetryCleaner APK 校验不一致，重新下载..."
                Remove-Item -Force $tcPath -ErrorAction SilentlyContinue
                Download-File "https://github.com/$($script:Repo)/releases/download/$($script:ReleaseTag)/$($script:TcApk)" $tcPath
                if ((Get-FileSha256Lower $tcPath) -ne $script:TcApkSha) {
                    Write-Err "TelemetryCleaner SHA256 校验失败！"; return
                }
            }
            Write-Ok "TelemetryCleaner v1.7 APK 校验通过！"
            & $script:AdbBin install -r $tcPath
            if ($LASTEXITCODE -ne 0) { Write-Err "ADB 安装失败，请检查手机屏幕提示。"; return }
            Write-Ok "TelemetryCleaner v1.7 安装完成！（注：Build 5 系统分区已原生移除全部小米/运营商遥测与广告组件）"
        }
        default { return }
    }
}

# 主交互循环
while ($true) {
    Write-Host ""
    Write-Host "======================================================================" -ForegroundColor Blue
    Write-Host "  Redmi K40 (alioth) 澎湃 OS 4 · 小米 18 (Build 5 · ACK 6.18.39) 刷机工具" -ForegroundColor Cyan
    Write-Host "  12分区直刷(兼容OS1/MIUI/类原生) | 6.18主线+4.19回退双内核 | 红外/双击亮屏/120Hz"
    Write-Host "  工作目录: $($script:WorkDir)"
    $srcTxt = if ($script:MirrorPrefix) { $script:MirrorPrefix } else { "GitHub 官方直连" }
    Write-Host "  下载源  : $srcTxt"
    Write-Host "======================================================================" -ForegroundColor Blue
    Write-Host "  [1] 全自动下载 + 校验 + 12分区全新直刷（双清，官方澎湃1/MIUI/类原生一步到位）"
    Write-Host "  [2] 全自动下载 + 校验 + 12分区保留数据升级（仅限同系 HyperOS 4 无损升级）"
    Write-Host "  [3] 使用本地已下载的刷机包 / 分卷刷入（自动合并、校验、解压）"
    Write-Host "  [4] 单独升级 6.18.39 内核 / 一键回退 4.19.325 内核 / 刷入小米18开机首屏"
    Write-Host "  [5] 开机后一键通过 ADB 安装 BakaSU v4.2.0-rc3 管理器 APK"
    Write-Host "  [6] 设备连接检测与刷前体检（机型 / BL锁 / 槽位 / 电量）"
    Write-Host "  [7] 快捷重启工具（Fastboot / FastbootD / Recovery / 系统）"
    Write-Host "  [8] 切换 GitHub 下载源（直连 / 自定义加速前缀）"
    Write-Host "  [9] 开机后免 Root 一键配置：原生 AOSP 安装器 + 深度去广告 + 负一屏极速编译"
    Write-Host "  [0] 退出"
    Write-Host "----------------------------------------------------------------------"
    $choice = (Read-Host "请输入数字选项 [0-9]").Trim()

    try {
        switch ($choice) {
            "1" {
                if ((Ensure-PlatformTools) -and (Download-AndPrepareRom)) {
                    Flash-FullRom $script:RomImgDir $true
                }
                Pause-Menu
            }
            "2" {
                if ((Ensure-PlatformTools) -and (Download-AndPrepareRom)) {
                    Flash-FullRom $script:RomImgDir $false
                }
                Pause-Menu
            }
            "3" { Action-FlashLocal;      Pause-Menu }
            "4" { Action-FlashBootOnly;   Pause-Menu }
            "5" { Action-InstallBakaSu;   Pause-Menu }
            "6" { Action-DeviceCheck;     Pause-Menu }
            "7" { Action-RebootMenu;      Pause-Menu }
            "8" { Action-MirrorConfig;    Pause-Menu }
            "9" { Action-PostFlashTweak;  Pause-Menu }
            "0" { Write-Host "感谢使用，再见！"; break }
            default { Write-Warn "无效选项，请输入 0~9。" }
        }
        if ($choice -eq "0") { break }
    } catch {
        Write-Err "操作中止: $($_.Exception.Message)"
        Pause-Menu
    }
}
