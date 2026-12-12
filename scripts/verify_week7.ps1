param([switch]$BuildApk, [switch]$BuildWeb)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    function Run-Flutter {
        & flutter @args
        if ($LASTEXITCODE -ne 0) { throw "Flutter command failed: $args" }
    }
    Run-Flutter pub get
    Run-Flutter analyze
    Run-Flutter test
    if ($BuildApk) { Run-Flutter build apk --debug }
    if ($BuildWeb) {
        & "$PSScriptRoot\prepare_web.ps1"
        Run-Flutter build web
    }
    Write-Host 'Requested validation commands completed successfully.' -ForegroundColor Green
} finally { Pop-Location }
