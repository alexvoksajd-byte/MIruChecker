<# :
@echo off
chcp 65001 >nul
title MiruChecker v1.0
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText('%~f0', [System.Text.Encoding]::UTF8))"
pause
exit /b
#>

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "MiruChecker v1.0"

$CheatKeywords = @(
    "celestial", "nursultan", "expensive", "wexside", "akrien", "deadcode",
    "meteor", "baritone", "aristois", "wurst", "impact", "liquidbounce",
    "doomsday", "cortex", "exloader", "minced", "richclient", "excellent",
    "delta", "catlavan", "bober", "arbuz", "killaura", "hitbox", "aimassist",
    "autoclicker", "xray", "wallhack", "freecam", "jesus", "nofall", "velocity",
    "vape", "drip", "antic", "monoton", "haruka", "newcode"
)

Clear-Host
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "                        MIRUCHECKER v1.0                         " -ForegroundColor White
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. ПРОВЕРКА СЛУЖБ WINDOWS (Детект очистки Prefetch / EventLog / BAM)
Write-Host "[1/4] Проверка времени запуска служб Windows (Анти-очистка):" -ForegroundColor Yellow
$Services = @("EventLog", "SysMain", "PcaSvc", "DiagTrack")
$BootTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
Write-Host "  Время включения ПК: $($BootTime.ToString('dd.MM.yyyy HH:mm:ss'))" -ForegroundColor Gray

foreach ($SvcName in $Services) {
    $Svc = Get-Service -Name $SvcName -ErrorAction SilentlyContinue
    if ($Svc) {
        if ($Svc.Status -ne "Running") {
            Write-Host "  [!] Служба $SvcName ОТКЛЮЧЕНА! (Возможна попытка скрыть следы)" -ForegroundColor Red
        } else {
            $Proc = Get-CimInstance Win32_Service -Filter "Name='$SvcName'"
            $SvcProc = Get-Process -Id $Proc.ProcessId -ErrorAction SilentlyContinue
            if ($SvcProc) {
                $StartTime = $SvcProc.StartTime
                $Diff = ($StartTime - $BootTime).TotalMinutes
                if ($Diff -gt 5) {
                    Write-Host "  [!] Служба $SvcName перезапущена в $($StartTime.ToString('HH:mm:ss')) (позже запуска ПК!)" -ForegroundColor Red
                } else {
                    Write-Host "  [OK] $SvcName работает штатно с $($StartTime.ToString('HH:mm:ss'))" -ForegroundColor Green
                }
            }
        }
    }
}
Write-Host ""

# 2. ПРОВЕРКА ЗАПУЩЕННОГО ПРОЦЕССА MINECRAFT
Write-Host "[2/4] Проверка запущенных процессов Java (Minecraft):" -ForegroundColor Yellow
$JavaProcs = Get-CimInstance Win32_Process -Filter "Name='javaw.exe' OR Name='java.exe'"
if ($JavaProcs) {
    foreach ($Jp in $JavaProcs) {
        Write-Host "  [+] Найден процесс PID $($Jp.ProcessId)" -ForegroundColor Green
        if ($Jp.CommandLine -match "-javaagent:") {
            Write-Host "  [!] ВНИМАНИЕ: Обнаружен -javaagent в аргументах запуска!" -ForegroundColor Red
        }
        foreach ($Kw in $CheatKeywords) {
            if ($Jp.CommandLine -match "(?i)$([regex]::Escape($Kw))") {
                Write-Host "  [!] ВНИМАНИЕ: В аргументах запуска найдено слово '$Kw'!" -ForegroundColor Red
            }
        }
    }
} else {
    Write-Host "  [-] Активный процесс javaw.exe не найден (игра закрыта)." -ForegroundColor DarkGray
}
Write-Host ""

# 3. ПРОВЕРКА ПРЕФЕТЧА И НЕДАВНИХ ФАЙЛОВ (Prefetch & Recent)
Write-Host "[3/4] Проверка системных папок Prefetch и Recent:" -ForegroundColor Yellow
$SysFolders = @("$env:SystemRoot\Prefetch", "$env:APPDATA\Microsoft\Windows\Recent")
$SysHits = 0
foreach ($Folder in $SysFolders) {
    if (Test-Path $Folder) {
        Get-ChildItem -Path $Folder -ErrorAction SilentlyContinue | ForEach-Object {
            foreach ($Kw in $CheatKeywords) {
                if ($_.Name -match "(?i)$([regex]::Escape($Kw))") {
                    Write-Host "  [!] Найдено в системе: $($_.Name) (Изменён: $($_.LastWriteTime))" -ForegroundColor Red
                    $SysHits++
                }
            }
        }
    }
}
if ($SysHits -eq 0) { Write-Host "  [OK] Совпадений в Prefetch и Recent не найдено." -ForegroundColor Green }
Write-Host ""

# 4. ПРОВЕРКА ПАПОК MINECRAFT И ЛОГОВ
Write-Host "[4/4] Проверка директорий Minecraft и latest.log:" -ForegroundColor Yellow
$McPaths = @(
    "$env:APPDATA\.minecraft",
    "$env:APPDATA\.tlauncher\legacy\Minecraft\game",
    "$env:USERPROFILE\.lunarclient\offline\multiver",
    "$env:APPDATA\PrismLauncher\instances",
    "$env:APPDATA\ModrinthApp\profiles"
)

$McHits = 0
foreach ($Dir in $McPaths) {
    if (Test-Path $Dir) {
        Write-Host "  -> Сканирование: $Dir" -ForegroundColor Gray
        $CheckDirs = @("mods", "versions", "config", "resourcepacks")
        foreach ($Sub in $CheckDirs) {
            $FullSub = Join-Path $Dir $Sub
            if (Test-Path $FullSub) {
                Get-ChildItem -Path $FullSub -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
                    foreach ($Kw in $CheatKeywords) {
                        if ($_.Name -match "(?i)$([regex]::Escape($Kw))") {
                            Write-Host "  [!] ФАЙЛ ($Kw): $($_.FullName)" -ForegroundColor Red
                            $McHits++
                        }
                    }
                }
            }
        }

        $LatestLog = Join-Path $Dir "logs\latest.log"
        if (Test-Path $LatestLog) {
            $LogContent = Get-Content -Path $LatestLog -Raw -ErrorAction SilentlyContinue
            foreach ($Kw in $CheatKeywords) {
                if ($LogContent -match "(?i)\b$([regex]::Escape($Kw))\b") {
                    Write-Host "  [!] НАЙДЕНО В latest.log: '$Kw'" -ForegroundColor Red
                    $McHits++
                }
            }
        }
    }
}
if ($McHits -eq 0) { Write-Host "  [OK] В папках Minecraft и latest.log совпадений не найдено." -ForegroundColor Green }

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " [MiruChecker] Проверка завершена." -ForegroundColor White
Write-Host "=================================================================" -ForegroundColor Cyan
