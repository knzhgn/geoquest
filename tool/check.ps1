# Проверка проекта: pub get, генерация JSON-кода, analyze, test.
# Лог пишется в tool\check_log.txt (его читает Claude).
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Project = Split-Path $PSScriptRoot -Parent
$Log     = Join-Path $PSScriptRoot 'check_log.txt'
Set-Location $Project

foreach ($name in 'PUB_CACHE', 'GRADLE_USER_HOME', 'ANDROID_HOME') {
    $value = [Environment]::GetEnvironmentVariable($name, 'User')
    if ($value) { Set-Item "Env:$name" $value }
}
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\flutter\bin;C:\src\flutter\bin'

function Log($text) {
    Write-Host $text -ForegroundColor Cyan
    Add-Content -Path $Log -Value $text -Encoding UTF8
}

function Run($title, [scriptblock]$command) {
    Log "`n=== $title ==="
    $output = & $command 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $output | ForEach-Object { Write-Host $_ }
    Add-Content -Path $Log -Value $output -Encoding UTF8
    Log "exit code: $code"
    return $code
}

Set-Content -Path $Log -Value "Проверка $(Get-Date)" -Encoding UTF8

$version = Run 'flutter --version' { flutter --version }
$pub     = Run 'flutter pub get' { flutter pub get }
$gen     = Run 'build_runner' { dart run build_runner build --delete-conflicting-outputs }
$format  = Run 'dart format' { dart format lib test integration_test tool }
$analyze = Run 'flutter analyze' { flutter analyze --no-fatal-infos }
$test    = Run 'flutter test --coverage' { flutter test --coverage }
$cov     = Run 'coverage' { dart run tool/coverage.dart coverage/lcov.info 40 }

if ($pub -eq 0 -and $analyze -eq 0 -and $test -eq 0 -and $cov -eq 0) {
    Write-Host "`nВСЁ ХОРОШО: анализ и тесты прошли." -ForegroundColor Green
    Add-Content -Path $Log -Value 'RESULT: OK' -Encoding UTF8
} else {
    Write-Host "`nЕсть ошибки. Напиши Claude «проверил» — он сам прочитает лог." -ForegroundColor Yellow
    Add-Content -Path $Log -Value 'RESULT: FAIL' -Encoding UTF8
}
