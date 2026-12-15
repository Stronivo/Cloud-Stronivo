# Static checks: format, lint, Luau strict type-check, Rojo build.
# Usage (from steal-a-papa-frita/):  .\scripts\check.ps1
$ErrorActionPreference = "Continue"
$env:Path += ";$env:USERPROFILE\.rokit\bin"
Set-Location (Split-Path $PSScriptRoot -Parent)

$defs = ".luau-types\globalTypes.d.luau"
if (-not (Test-Path $defs)) {
    New-Item -ItemType Directory -Force ".luau-types" | Out-Null
    Invoke-WebRequest "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau" -OutFile $defs
}

Write-Host "== stylua" -ForegroundColor Cyan
stylua src
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== selene" -ForegroundColor Cyan
selene src
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "== luau-lsp analyze" -ForegroundColor Cyan
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --sourcemap=sourcemap.json --definitions=$defs --base-luaurc=.luaurc --no-strict-dm-types src
$typeExit = $LASTEXITCODE

Write-Host "== rojo build" -ForegroundColor Cyan
New-Item -ItemType Directory -Force "build" | Out-Null
rojo build -o build\StealAPapaFrita.rbxl
if ($LASTEXITCODE -ne 0) { exit 1 }

if ($typeExit -ne 0) { Write-Host "Type errors found" -ForegroundColor Red; exit 1 }
Write-Host "All checks passed" -ForegroundColor Green
