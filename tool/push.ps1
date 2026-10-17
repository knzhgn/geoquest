# Коммит изменений и отправка на GitHub (сообщение — tool\commit_msg.txt).
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Split-Path $PSScriptRoot -Parent)
$Log = Join-Path $PSScriptRoot 'push_log.txt'
& { git add -A; git commit -F tool/commit_msg.txt; git push } 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $Log
