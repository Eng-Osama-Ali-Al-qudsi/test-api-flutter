# Download ONLY the pinned, official Drift release assets; verify SHA-256.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$release = 'https://github.com/simolus3/drift/releases/download/drift-2.35.4'
$files = @{
    'drift_worker.js' = '48c950cd8e3bc3cddb34816c860e228be8832bef07a297c27e9907c057ff8162'
    'sqlite3.wasm' = 'e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9'
}
foreach ($name in $files.Keys) {
    $dest = Join-Path (Join-Path $root 'web') $name
    if ((Test-Path $dest) -and ((Get-FileHash $dest -Algorithm SHA256).Hash -eq $files[$name])) {
        Write-Host "Already verified: $name" -ForegroundColor Green
        continue
    }
    $tmp = "$dest.download"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "$release/$name" -OutFile $tmp
        if ((Get-FileHash $tmp -Algorithm SHA256).Hash -ne $files[$name]) { throw "Checksum mismatch: $name" }
        Move-Item $tmp $dest -Force
        Write-Host "Verified: $name" -ForegroundColor Green
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Force }
    }
}
