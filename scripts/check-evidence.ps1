$ErrorActionPreference='Stop'
$project = Split-Path -Parent $PSScriptRoot
$expected = @{
    'before-improvement-replay.txt' = '100102,100100,100100,100100'
    'after-improvement-replay.txt' = '100102,100102,100100,100100'
    'personal-test-replay.txt' = '100102,100100'
}
foreach ($name in $expected.Keys) {
    $txt = Get-Content (Join-Path $project "results\$name") -Encoding UTF8 -Raw
    $ids = @([regex]::Matches($txt,"(?m)^\s*id:\s*'(\d+)'") | ForEach-Object {$_.Groups[1].Value}) -join ','
    if ($ids -ne $expected[$name]) { throw "Unexpected rule IDs: $name" }
    Write-Output "$name PASS ($ids)"
}
$e = Get-Content (Join-Path $project 'docs\evidence\live-ws01-alert.json') -Raw | ConvertFrom-Json
if ("$($e.id)" -ne '1798286934.2367734' -or $e.agent.name -ne 'ws01' -or "$($e.rule.id)" -ne '100102' -or $e.data.command -ne 'hostname' -or $e.rule.level -ne 3) { throw 'Unexpected saved alert fields.' }
Write-Output "Alert ID: $($e.id) | Host: $($e.agent.name) | Rule: $($e.rule.id) | Level: $($e.rule.level) | Command: $($e.data.command) | Time: $($e.timestamp)"
$raw = Get-Content (Join-Path $project 'docs\evidence\live-ws01-source.txt') -Raw
Write-Output '--- ALERT FULL LOG ---'
Write-Output $e.full_log
Write-Output '--- WS01 SOURCE EXCERPT ---'
Write-Output $raw
if ($e.full_log -and $raw.Contains([string]$e.full_log)) { Write-Output 'SOURCE EXACT TEXT MATCH: PASS' }
else { Write-Output 'SOURCE EXACT TEXT MATCH: NOT VERIFIED; manually compare timestamp, PID, hostname and command.' }
foreach ($base in @('personal-comparison','live-ws01-alert')) {
    $found = @(Get-ChildItem (Join-Path $project 'docs\evidence') -File | Where-Object { $_.BaseName -eq $base -and $_.Extension -in '.png','.webp','.jpg','.jpeg' })
    if ($found.Count -gt 0) { Write-Output "Screenshot present: $base" }
    else { Write-Warning "Screenshot missing or differently named: $base" }
}
Write-Output 'Automated field checks only. The student must compare the original source and record the final conclusion.'
