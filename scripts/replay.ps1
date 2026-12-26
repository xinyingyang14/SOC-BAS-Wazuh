param([Parameter(Mandatory=$true)][string]$LabPath)
$ErrorActionPreference='Stop'
$project = Split-Path -Parent $PSScriptRoot
$lab = (Resolve-Path -LiteralPath $LabPath).Path
$stage = '.soc-replay-' + [Guid]::NewGuid().ToString('N')
$active = 'wazuh.manager:/var/ossec/etc/rules/ain_rules.xml'
$backup = $false
$restored = $false
function Assert-NativeSuccess([string]$Step) {
    if ($LASTEXITCODE -ne 0) { throw "$Step failed (exit $LASTEXITCODE)" }
}
function Run-LogTest([string]$InputFile,[string]$OutputFile) {
    cmd.exe /d /c "docker compose exec -T wazuh.manager /var/ossec/bin/wazuh-logtest < $stage\$InputFile > $stage\$OutputFile 2>&1"
    Assert-NativeSuccess "logtest $OutputFile"
    Copy-Item -LiteralPath "$stage\$OutputFile" -Destination (Join-Path $project "results\$OutputFile") -Force
}
function Assert-Rules([string]$File,[string]$Expected) {
    $content = Get-Content -LiteralPath (Join-Path $project "results\$File") -Raw -Encoding UTF8
    $ids = @([regex]::Matches($content,"(?m)^\s*id:\s*'(\d+)'") | ForEach-Object { $_.Groups[1].Value }) -join ','
    Write-Host "$File : $ids"
    if ($ids -ne $Expected) { throw "Unexpected rule IDs in $File" }
}
Push-Location -LiteralPath $lab
try {
    New-Item -ItemType Directory -Path $stage | Out-Null
    Copy-Item (Join-Path $project 'rules\ain_rules-before.xml') "$stage\before.xml"
    Copy-Item (Join-Path $project 'rules\ain_rules-after.xml') "$stage\after.xml"
    Copy-Item (Join-Path $project 'data\bas-test-input.txt') "$stage\bas.txt"
    Copy-Item (Join-Path $project 'data\personal-test-input.txt') "$stage\personal.txt"
    docker compose cp $active "$stage\original.xml"
    Assert-NativeSuccess 'backup'
    $backup = $true
    docker compose cp "$stage\before.xml" $active
    Assert-NativeSuccess 'copy original rules'
    docker compose exec -T wazuh.manager /var/ossec/bin/wazuh-analysisd -t
    Assert-NativeSuccess 'check original rules'
    Run-LogTest 'bas.txt' 'rerun-before.txt'
    docker compose cp "$stage\after.xml" $active
    Assert-NativeSuccess 'copy improved rules'
    docker compose exec -T wazuh.manager /var/ossec/bin/wazuh-analysisd -t
    Assert-NativeSuccess 'check improved rules'
    Run-LogTest 'bas.txt' 'rerun-after.txt'
    Run-LogTest 'personal.txt' 'rerun-personal.txt'
    Assert-Rules 'rerun-before.txt' '100102,100100,100100,100100'
    Assert-Rules 'rerun-after.txt' '100102,100102,100100,100100'
    Assert-Rules 'rerun-personal.txt' '100102,100100'
} finally {
    if ($backup) {
        docker compose cp "$stage\original.xml" $active
        if ($LASTEXITCODE -eq 0) { $restored = $true; Write-Host 'Original active rule file restored.' }
        else { Write-Warning "Restore failed. Backup retained at $lab\$stage\original.xml" }
    }
    if ($restored -or -not $backup) {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
    Pop-Location
    if ($backup -and -not $restored) { throw 'Rule restoration failed; inspect retained backup.' }
}
Write-Host 'REPLAY PASS'
