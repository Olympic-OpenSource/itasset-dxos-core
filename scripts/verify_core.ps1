# SPDX-License-Identifier: Apache-2.0

[CmdletBinding()]
param(
    [string]$GatewayBaseUrl = "http://localhost:9080",
    [int]$TimeoutSec = 10
)

$ErrorActionPreference = "Stop"

$CoreDir = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $CoreDir ".env"

# Load POSTGRES_USER and POSTGRES_DB from .env if present
$PgUser = "itasset_admin"
$PgDb = "itasset_dxos"
if (Test-Path $EnvFile) {
    Get-Content $EnvFile | ForEach-Object {
        if ($_ -match '^\s*POSTGRES_USER=(.+)$') { $PgUser = $Matches[1].Trim() }
        if ($_ -match '^\s*POSTGRES_DB=(.+)$') { $PgDb = $Matches[1].Trim() }
    }
}

function Get-HttpStatusCode {
    param([string]$Uri)
    try {
        $resp = Invoke-WebRequest -Uri $Uri -Method Get -TimeoutSec $TimeoutSec -UseBasicParsing
        return [int]$resp.StatusCode
    }
    catch {
        if ($_.Exception.Response) {
            return [int]$_.Exception.Response.StatusCode
        }
        throw
    }
}

$Failures = 0

Write-Host "=== ITAsset DX-OS Core E2E-01 Verification ===" -ForegroundColor Cyan

# Check 1: GET /health -> 200
$HealthUrl = "$GatewayBaseUrl/health"
try {
    $HealthCode = Get-HttpStatusCode -Uri $HealthUrl
    if ($HealthCode -eq 200) {
        Write-Host "[PASS] GET $HealthUrl returned HTTP $HealthCode" -ForegroundColor Green
    }
    else {
        Write-Host "[FAIL] GET $HealthUrl expected HTTP 200, got HTTP $HealthCode" -ForegroundColor Red
        $Failures++
    }
}
catch {
    Write-Host "[FAIL] GET $HealthUrl failed: $($_.Exception.Message)" -ForegroundColor Red
    $Failures++
}

# Check 2: GET /api/v1/assets without token -> 401
$AssetsUrl = "$GatewayBaseUrl/api/v1/assets"
try {
    $AssetsCode = Get-HttpStatusCode -Uri $AssetsUrl
    if ($AssetsCode -eq 401) {
        Write-Host "[PASS] GET $AssetsUrl (unauthenticated) returned HTTP $AssetsCode" -ForegroundColor Green
    }
    else {
        Write-Host "[FAIL] GET $AssetsUrl expected HTTP 401, got HTTP $AssetsCode" -ForegroundColor Red
        $Failures++
    }
}
catch {
    Write-Host "[FAIL] GET $AssetsUrl failed: $($_.Exception.Message)" -ForegroundColor Red
    $Failures++
}

# Check 3: DELETE FROM asset_audit_trail must be blocked by PostgreSQL trigger
Push-Location $CoreDir
try {
    $null = & docker compose exec -T postgres psql -U $PgUser -d $PgDb -v ON_ERROR_STOP=1 -c "SELECT 1;" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] Cannot connect to PostgreSQL container to test audit trail immutability." -ForegroundColor Red
        $Failures++
    }
    else {
        $PrevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $DeleteOutput = & docker compose exec -T postgres psql -U $PgUser -d $PgDb -v ON_ERROR_STOP=1 -c "DELETE FROM asset_audit_trail;" 2>&1
        $DeleteExit = $LASTEXITCODE
        $ErrorActionPreference = $PrevEap

        $DeleteText = ($DeleteOutput | Out-String)
        if ($DeleteExit -ne 0 -and $DeleteText -match "immutable|forbidden|ERROR") {
            Write-Host "[PASS] DELETE FROM asset_audit_trail blocked by immutability trigger." -ForegroundColor Green
        }
        else {
            Write-Host "[FAIL] DELETE FROM asset_audit_trail was NOT blocked as expected (exit=$DeleteExit): $DeleteText" -ForegroundColor Red
            $Failures++
        }
    }
}
finally {
    Pop-Location
}

if ($Failures -gt 0) {
    Write-Host "`n[RESULT] E2E-01 FAILED ($Failures check(s) failed)." -ForegroundColor Red
    exit 1
}

Write-Host "`n[RESULT] E2E-01 PASSED (all 3 checks passed)." -ForegroundColor Green
exit 0
