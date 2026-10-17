# Первый запуск: создаёт папки платформ (android, ios, web, windows),
# не трогая уже написанный код, и добавляет разрешение INTERNET для Android.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Project = Split-Path $PSScriptRoot -Parent
Start-Transcript -Path (Join-Path $PSScriptRoot 'setup_log.txt') -Force | Out-Null
Set-Location $Project
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\flutter\bin;C:\src\flutter\bin'

Write-Host '=== flutter create (только недостающие файлы) ===' -ForegroundColor Cyan
flutter create . --project-name geoquest --org kz.almau --platforms android,ios,web,windows

$manifest = Join-Path $Project 'android\app\src\main\AndroidManifest.xml'
if (Test-Path $manifest) {
    $xml = Get-Content $manifest -Raw -Encoding UTF8
    if ($xml -notmatch 'android.permission.INTERNET') {
        $xml = $xml -replace '(<manifest[^>]*>)', "`$1`r`n    <uses-permission android:name=`"android.permission.INTERNET`"/>"
        Set-Content -Path $manifest -Value $xml -Encoding UTF8
        Write-Host 'Добавлено разрешение INTERNET в AndroidManifest.xml' -ForegroundColor Green
    }
}


Write-Host "`nГотово. Дальше запусти CHECK.bat" -ForegroundColor Green
Stop-Transcript | Out-Null
