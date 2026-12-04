# Неделя 14: подписанная release-сборка.
#   1) создаёт ключ подписи android\app\upload-keystore.jks и android\key.properties (один раз);
#   2) генерирует иконку и splash-экран;
#   3) собирает AAB (для Google Play) и APK с обфускацией;
#   4) кладёт всё в папку release\.
# Лог: tool\release_log.txt
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$Project = Split-Path $PSScriptRoot -Parent
$Log     = Join-Path $PSScriptRoot 'release_log.txt'
Set-Location $Project

foreach ($name in 'PUB_CACHE', 'GRADLE_USER_HOME', 'ANDROID_HOME', 'JAVA_HOME') {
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

Set-Content -Path $Log -Value "Release $(Get-Date)" -Encoding UTF8

# --- 1. Ключ подписи ---
$KeyProps = Join-Path $Project 'android\key.properties'
$Keystore = Join-Path $Project 'android\app\upload-keystore.jks'
if (-not (Test-Path $KeyProps)) {
    Log "`n=== Создание ключа подписи (один раз) ==="
    Write-Host "Придумайте пароль ключа (минимум 6 символов) и СОХРАНИТЕ его:" -ForegroundColor Yellow
    $secure = Read-Host -AsSecureString 'Пароль'
    $password = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))

    $keytool = 'keytool'
    if ($env:JAVA_HOME) { $keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe' }
    $studioJbr = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
    if (-not (Get-Command $keytool -ErrorAction SilentlyContinue) -and (Test-Path $studioJbr)) {
        $keytool = $studioJbr
    }

    & $keytool -genkeypair -v -keystore $Keystore -storetype JKS -keyalg RSA -keysize 2048 `
        -validity 10000 -alias upload -storepass $password -keypass $password `
        -dname 'CN=GeoQuest, OU=AlmaU, O=AlmaU, L=Almaty, C=KZ' 2>&1 |
        ForEach-Object { "$_" } | Tee-Object -FilePath $Log -Append

    @(
        "storePassword=$password",
        "keyPassword=$password",
        'keyAlias=upload',
        'storeFile=upload-keystore.jks'
    ) | Set-Content -Path $KeyProps -Encoding ASCII
    Log 'Ключ создан: android\app\upload-keystore.jks (в git не попадает). Сделайте резервную копию!'
} else {
    Log 'Ключ подписи уже есть — android\key.properties'
}

# --- 2. Иконка и splash ---
$pub    = Run 'flutter pub get' { flutter pub get }
$icons  = Run 'Иконка' { dart run flutter_launcher_icons }
$splash = Run 'Splash' { dart run flutter_native_splash:create }

# --- 3. Сборка ---
$aab = Run 'flutter build appbundle' {
    flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
}
$apk = Run 'flutter build apk' {
    flutter build apk --release --obfuscate --split-debug-info=build/symbols
}

# --- 4. Результат ---
$Out = Join-Path $Project 'release'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
Copy-Item 'build\app\outputs\bundle\release\app-release.aab' (Join-Path $Out 'geoquest.aab') -ErrorAction SilentlyContinue
Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' (Join-Path $Out 'geoquest.apk') -ErrorAction SilentlyContinue

# Проверка подписи APK
$apksigner = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Recurse -Filter apksigner.bat -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1
if ($apksigner -and (Test-Path (Join-Path $Out 'geoquest.apk'))) {
    Run 'Подпись APK' { & $apksigner.FullName verify --print-certs (Join-Path $Out 'geoquest.apk') } | Out-Null
}

if ($aab -eq 0 -and $apk -eq 0) {
    Write-Host "`nГОТОВО: release\geoquest.aab и release\geoquest.apk" -ForegroundColor Green
    Write-Host "Символы для Crashlytics: build\symbols (см. docs\release.md)" -ForegroundColor Green
    Add-Content -Path $Log -Value 'RESULT: OK' -Encoding UTF8
} else {
    Write-Host "`nЕсть ошибки. Напиши Claude «проверил» — он прочитает tool\release_log.txt" -ForegroundColor Yellow
    Add-Content -Path $Log -Value 'RESULT: FAIL' -Encoding UTF8
}
