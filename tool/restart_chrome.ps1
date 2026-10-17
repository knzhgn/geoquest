# Перезапуск: останавливает запущенный flutter run, проверяет код и снова открывает приложение в Chrome.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Project = Split-Path $PSScriptRoot -Parent
Set-Location $Project
$Log = Join-Path $PSScriptRoot 'restart_log.txt'
"Старт $(Get-Date)" | Set-Content $Log -Encoding UTF8
function L($t) { Write-Host $t; Add-Content $Log $t -Encoding UTF8 }
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\flutter\bin'

Get-CimInstance Win32_Process | Where-Object {
  $_.ProcessId -ne $PID -and $_.CommandLine -and (
    $_.CommandLine -match 'run_chrome\.ps1' -or $_.CommandLine -match 'RUN_CHROME\.bat' -or
    ($_.CommandLine -match 'flutter_tools' -and $_.CommandLine -match ' run'))
} | ForEach-Object { L "Останавливаю $($_.Name) $($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

L '=== flutter analyze ==='
flutter analyze --no-fatal-infos 2>&1 | ForEach-Object { L "$_" }
L '=== flutter test ==='
flutter test --reporter expanded 2>&1 | Select-Object -Last 15 | ForEach-Object { L "$_" }
L '=== flutter run -d chrome ==='
flutter run -d chrome 2>&1 | ForEach-Object { L "$_" }
