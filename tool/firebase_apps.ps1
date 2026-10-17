# Неделя 8 (шаг 2): приложения Android/Web, SHA-1, Firestore и правила — без интерактивных вопросов.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Project = Split-Path $PSScriptRoot -Parent
Set-Location $Project
$Log = Join-Path $PSScriptRoot 'firebase2_log.txt'
"Старт $(Get-Date)" | Set-Content $Log -Encoding UTF8
function L($t) { Write-Host $t; Add-Content $Log $t -Encoding UTF8 }
function Run($title, [scriptblock]$cmd) {
  L "`n=== $title ==="
  $out = & $cmd 2>&1 | ForEach-Object { "$_" }
  $out | ForEach-Object { L $_ }
  L "exit: $LASTEXITCODE"
  return ($out -join "`n")
}

$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') +
            ";C:\flutter\bin;$env:APPDATA\npm;$env:LOCALAPPDATA\Pub\Cache\bin"
$env:CI = 'true'

# Останавливаем зависший первый скрипт (flutterfire ждал ответа в консоли)
Get-CimInstance Win32_Process | Where-Object {
  $_.ProcessId -ne $PID -and $_.CommandLine -and ($_.CommandLine -match 'flutterfire' -or $_.CommandLine -match 'firebase_setup\.ps1')
} | ForEach-Object { L "Останавливаю: $($_.Name) $($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

$ProjectId = (Get-Content (Join-Path $PSScriptRoot 'firebase_project.txt') -Raw).Trim()
L "PROJECT_ID=$ProjectId"

function AppId($platform) {
  $raw = firebase apps:list $platform --project $ProjectId --json 2>$null | Out-String
  try { $j = $raw | ConvertFrom-Json; if ($j.result.Count -gt 0) { return $j.result[0].appId } } catch {}
  return $null
}

$android = AppId 'ANDROID'
if (-not $android) {
  Run 'create android app' { firebase apps:create ANDROID 'GeoQuest Android' --package-name kz.almau.geoquest --project $ProjectId --non-interactive } | Out-Null
  $android = AppId 'ANDROID'
}
$web = AppId 'WEB'
if (-not $web) {
  Run 'create web app' { firebase apps:create WEB 'GeoQuest Web' --project $ProjectId --non-interactive } | Out-Null
  $web = AppId 'WEB'
}
L "ANDROID_APP_ID=$android"
L "WEB_APP_ID=$web"

# SHA-1 отладочного ключа (вход через Google на Android)
$keystore = "$env:USERPROFILE\.android\debug.keystore"
$keytool = @("$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe",
             "$env:ProgramFiles\Android\Android Studio\jre\bin\keytool.exe") |
           Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $keytool) { $k = Get-Command keytool -ErrorAction SilentlyContinue; if ($k) { $keytool = $k.Source } }
if ($keytool -and -not (Test-Path $keystore)) {
  # Такой же отладочный ключ создаёт Android Gradle при первой сборке.
  New-Item -ItemType Directory -Force -Path (Split-Path $keystore) | Out-Null
  & $keytool -genkeypair -keystore $keystore -storepass android -alias androiddebugkey -keypass android `
    -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Android Debug,O=Android,C=US' 2>&1 | Out-Null
}
L "keystore exists: $(Test-Path $keystore); keytool: $keytool"
if ((Test-Path $keystore) -and $keytool -and $android) {
  $info = & $keytool -list -v -keystore $keystore -alias androiddebugkey -storepass android -keypass android 2>&1 | Out-String
  $sha1 = ([regex]'SHA1:\s*([0-9A-F:]+)').Match($info).Groups[1].Value
  L "SHA1=$sha1"
  if ($sha1) { Run 'add sha1' { firebase apps:android:sha:create $android $sha1 --project $ProjectId --non-interactive } | Out-Null }
}

# Конфигурация SDK (из неё собирается lib/firebase_options.dart)
if ($android) {
  firebase apps:sdkconfig ANDROID $android --project $ProjectId 2>$null | Out-String |
    Set-Content (Join-Path $PSScriptRoot 'sdk_android.json') -Encoding UTF8
}
if ($web) {
  firebase apps:sdkconfig WEB $web --project $ProjectId 2>$null | Out-String |
    Set-Content (Join-Path $PSScriptRoot 'sdk_web.txt') -Encoding UTF8
}

Run 'firestore create' { firebase firestore:databases:create '(default)' --location=eur3 --project $ProjectId --non-interactive } | Out-Null
Run 'deploy rules' { firebase deploy --only firestore:rules --project $ProjectId --non-interactive } | Out-Null
L "`nDONE"
