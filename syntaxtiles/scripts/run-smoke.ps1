[CmdletBinding()]
param(
    [string]$GodotPath = $env:GODOT_BIN
)

$ErrorActionPreference = 'Stop'
$projectPath = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $GodotPath = Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.6-stable_win64_console.exe'
}

if (-not (Test-Path -LiteralPath $GodotPath)) {
    throw "Godot executable was not found. Set GODOT_BIN or pass -GodotPath. Checked: $GodotPath"
}

& $GodotPath --headless --path $projectPath --script res://tests/HeadlessSmokeTest.gd
exit $LASTEXITCODE
