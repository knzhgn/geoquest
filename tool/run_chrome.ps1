# Запуск в Chrome (быстрее всего проверить без эмулятора).
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Split-Path $PSScriptRoot -Parent)
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\flutter\bin;C:\src\flutter\bin'
flutter run -d chrome
