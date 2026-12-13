[CmdletBinding()]
param([string]$GodotPath = $env:GODOT_BIN)
$ErrorActionPreference = 'Stop'
$projectPath = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $GodotPath = Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.6-stable_win64_console.exe'
}
if (-not (Test-Path -LiteralPath $GodotPath)) { throw "Godot not found: $GodotPath" }
& $GodotPath --headless --path $projectPath --script res://tests/HeadlessSmokeTest.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase01Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase02Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase03Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase04Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase05Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/Phase06Test.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/JustificationShuffleTest.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/BusinessLessonsTest.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $GodotPath --headless --path $projectPath --script res://tests/VisualLayoutTest.gd
exit $LASTEXITCODE
