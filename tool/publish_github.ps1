# Загрузка проекта на GitHub: создаёт репозиторий geoquest и отправляет код.
# При первом запуске Git Credential Manager попросит войти в GitHub в браузере.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Project = Split-Path $PSScriptRoot -Parent
Set-Location $Project
$Log = Join-Path $PSScriptRoot 'publish_log.txt'
"Старт $(Get-Date)" | Set-Content $Log -Encoding UTF8
function L($t) { Write-Host $t; Add-Content $Log $t -Encoding UTF8 }
function Run($title, [scriptblock]$cmd) {
  L "`n=== $title ==="
  & $cmd 2>&1 | ForEach-Object { L "$_" }
  L "exit: $LASTEXITCODE"
}
$RepoName = 'geoquest'

# 1. Токен GitHub через Git Credential Manager (откроется окно входа, если нужно)
L 'Получаю доступ к GitHub (если откроется окно — войдите и нажмите Authorize)...'
L ("credential.helper: " + (git config --get-all credential.helper | Out-String).Trim())
$env:GCM_INTERACTIVE = 'always'
$env:GIT_TERMINAL_PROMPT = '1'
function Fill {
  # Ввод для git credential через файл в ASCII: при передаче через конвейер
  # PowerShell 5 может добавить BOM, и git не видит поле protocol.
  $in = Join-Path $env:TEMP 'gq_cred_in.txt'
  [IO.File]::WriteAllText($in, "protocol=https`nhost=github.com`n`n", [Text.Encoding]::ASCII)
  $c = cmd /c "git credential fill < `"$in`"" 2>&1
  $c | Where-Object { $_ -notlike 'password=*' } | ForEach-Object { L "  $_" }
  return $c
}
$cred = Fill
$token = ($cred | Where-Object { $_ -like 'password=*' }) -replace '^password=', ''
if (-not $token) {
  L 'Вход через Git Credential Manager (откроется окно браузера)...'
  git credential-manager github login 2>&1 | ForEach-Object { L "  $_" }
  $cred = Fill
  $token = ($cred | Where-Object { $_ -like 'password=*' }) -replace '^password=', ''
}
$user = ($cred | Where-Object { $_ -like 'username=*' }) -replace '^username=', ''
if (-not $token) { L 'НЕТ ТОКЕНА — вход в GitHub не выполнен'; exit 1 }
$headers = @{ Authorization = "Bearer $token"; 'User-Agent' = 'geoquest-publish'; Accept = 'application/vnd.github+json' }
$me = Invoke-RestMethod -Uri 'https://api.github.com/user' -Headers $headers
$Owner = $me.login
L "GitHub: $Owner"
$ap = Join-Path $env:TEMP 'gq_cred_ap.txt'
[IO.File]::WriteAllText($ap, "protocol=https`nhost=github.com`nusername=$user`npassword=$token`n`n", [Text.Encoding]::ASCII)
cmd /c "git credential approve < `"$ap`"" 2>&1 | Out-Null
Remove-Item $ap, (Join-Path $env:TEMP 'gq_cred_in.txt') -ErrorAction SilentlyContinue

# 2. Репозиторий
try {
  Invoke-RestMethod -Uri "https://api.github.com/repos/$Owner/$RepoName" -Headers $headers | Out-Null
  L "Репозиторий уже существует: $Owner/$RepoName"
} catch {
  $body = @{ name = $RepoName; description = 'GeoQuest — справочник стран и викторины (Flutter, Firebase). Индивидуальный проект, тема №21 Country Explorer & Quiz'; private = $false } | ConvertTo-Json
  Invoke-RestMethod -Method Post -Uri 'https://api.github.com/user/repos' -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8' | Out-Null
  L "Создан репозиторий: $Owner/$RepoName"
}

# 3. Коммит и push
if (-not (Test-Path '.git')) { Run 'git init' { git init -b main } }
Run 'git add' { git add -A }
$msgFile = Join-Path $PSScriptRoot 'commit_msg.txt'
Run 'git commit' { git commit -F $msgFile }
Run 'git branch' { git branch -M main }
git remote remove origin 2>$null
Run 'git remote' { git remote add origin "https://github.com/$Owner/$RepoName.git" }
Run 'git push' { git push -u origin main }
L "URL: https://github.com/$Owner/$RepoName"
L 'DONE'
