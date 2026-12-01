# SPDX-License-Identifier: Apache-2.0

[CmdletBinding()]
param(
    [switch]$WithFinOps,
    [switch]$Down
)

$ErrorActionPreference = "Stop"

$CoreDir = Split-Path -Parent $PSScriptRoot
$WorkspaceDir = Split-Path -Parent $CoreDir
$BackendDir = Join-Path $WorkspaceDir "itasset-dxos-backend"
$FrontendDir = Join-Path $WorkspaceDir "itasset-dxos-frontend"

function Get-ComposeFile {
    param([string]$RepoDir)
    foreach ($name in @("docker-compose.yml", "docker-compose.yaml", "compose.yml", "compose.yaml")) {
        $candidate = Join-Path $RepoDir $name
        if (Test-Path $candidate) { return $candidate }
    }
    return $null
}

function Ensure-EnvFile {
    param([string]$RepoDir)
    $envPath = Join-Path $RepoDir ".env"
    $examplePath = Join-Path $RepoDir ".env.example"
    if (-not (Test-Path $envPath) -and (Test-Path $examplePath)) {
        Copy-Item -Path $examplePath -Destination $envPath
        Write-Host "[INFO] Created .env from .env.example in $RepoDir" -ForegroundColor Cyan
    }
}

function Invoke-Compose {
    param(
        [string]$RepoDir,
        [string[]]$ComposeArgs
    )
    Push-Location $RepoDir
    try {
        & docker compose @ComposeArgs
        if ($LASTEXITCODE -ne 0) {
            throw "docker compose $($ComposeArgs -join ' ') failed in $RepoDir with exit code $LASTEXITCODE"
        }
    }
    finally {
        Pop-Location
    }
}

if ($Down) {
    Write-Host "[STEP] Stopping ITAsset DX-OS stack..." -ForegroundColor Yellow

    if (Get-ComposeFile $FrontendDir) {
        Write-Host "[INFO] Stopping itasset-dxos-frontend..."
        Invoke-Compose -RepoDir $FrontendDir -ComposeArgs @("down")
    }

    if (Get-ComposeFile $BackendDir) {
        Write-Host "[INFO] Stopping itasset-dxos-backend (including plugin-finops)..."
        Invoke-Compose -RepoDir $BackendDir -ComposeArgs @("--profile", "plugin-finops", "down")
    }

    if (Get-ComposeFile $CoreDir) {
        Write-Host "[INFO] Stopping itasset-dxos-core..."
        Invoke-Compose -RepoDir $CoreDir -ComposeArgs @("down")
    }

    Write-Host "[OK] All available services stopped." -ForegroundColor Green
    exit 0
}

Write-Host "[STEP] Starting ITAsset DX-OS stack on network dxos-net..." -ForegroundColor Cyan

# 1. Core (Layer 1)
Ensure-EnvFile $CoreDir
Write-Host "[INFO] Starting itasset-dxos-core..."
Invoke-Compose -RepoDir $CoreDir -ComposeArgs @("up", "-d")

# 2. Backend (Layer 3)
if (Get-ComposeFile $BackendDir) {
    Ensure-EnvFile $BackendDir
    if ($WithFinOps) {
        Write-Host "[INFO] Starting itasset-dxos-backend with profile 'plugin-finops'..."
        Invoke-Compose -RepoDir $BackendDir -ComposeArgs @("--profile", "plugin-finops", "up", "-d")
    }
    else {
        Write-Host "[INFO] Starting itasset-dxos-backend..."
        Invoke-Compose -RepoDir $BackendDir -ComposeArgs @("up", "-d")
    }
}
else {
    Write-Host "[INFO] Skipping itasset-dxos-backend (no compose file found yet)." -ForegroundColor DarkGray
}

# 3. Frontend (Layer 2)
if (Get-ComposeFile $FrontendDir) {
    Ensure-EnvFile $FrontendDir
    Write-Host "[INFO] Starting itasset-dxos-frontend..."
    Invoke-Compose -RepoDir $FrontendDir -ComposeArgs @("up", "-d")
}
else {
    Write-Host "[INFO] Skipping itasset-dxos-frontend (no compose file found yet)." -ForegroundColor DarkGray
}

Write-Host "[OK] ITAsset DX-OS startup orchestration completed." -ForegroundColor Green
