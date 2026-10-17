# Проверка + сборка web-версии и локальный сервер http://localhost:8080
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Project = Split-Path $PSScriptRoot -Parent
Set-Location $Project
$Log = Join-Path $PSScriptRoot 'verify_log.txt'
"Старт $(Get-Date)" | Set-Content $Log -Encoding UTF8
function L($t) { Write-Host $t; Add-Content $Log $t -Encoding UTF8 }
function Run($title, [scriptblock]$cmd) {
  L "`n=== $title ==="
  & $cmd 2>&1 | ForEach-Object { L "$_" }
  L "exit: $LASTEXITCODE"
}
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\flutter\bin'

Run 'flutter analyze' { flutter analyze --no-fatal-infos }
Run 'flutter test' { flutter test --reporter compact }
Run 'flutter build web' { flutter build web --release }
L 'SERVER: http://localhost:8080'

# Простейший статический сервер (окно должно оставаться открытым)
$root = Join-Path $Project 'build\web'
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:8080/')
$listener.Start()
$types = @{ '.html'='text/html'; '.js'='application/javascript'; '.mjs'='application/javascript'; '.json'='application/json';
  '.css'='text/css'; '.png'='image/png'; '.ico'='image/x-icon'; '.wasm'='application/wasm'; '.svg'='image/svg+xml'; '.otf'='font/otf'; '.ttf'='font/ttf' }
Write-Host 'Сервер запущен: http://localhost:8080 (закройте окно, чтобы остановить)' -ForegroundColor Green
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $path = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
  if ([string]::IsNullOrEmpty($path)) { $path = 'index.html' }
  $file = Join-Path $root $path
  if (-not (Test-Path $file -PathType Leaf)) { $file = Join-Path $root 'index.html' }
  $ext = [IO.Path]::GetExtension($file).ToLower()
  $ctx.Response.ContentType = $(if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' })
  $bytes = [IO.File]::ReadAllBytes($file)
  $ctx.Response.ContentLength64 = $bytes.Length
  $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $ctx.Response.Close()
}
