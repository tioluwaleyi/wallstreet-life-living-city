<#
.SYNOPSIS
  Runs the Wallstreet Life verification suites safely.

.DESCRIPTION
  - Every Godot process gets APPDATA redirected to a fresh temp folder, and every suite
    also isolates itself through tests/test_guard.gd (two independent layers).
  - Real profile folders are fingerprinted before and after; any change fails the run.
  - A suite fails on a non-zero exit, a timeout, a missing RESULT line, any "FAIL " line,
    any SCRIPT ERROR / Parse Error, or a SAFETY ABORT.
  - Leftover wl_test_ folders after a run are reported as failures (cleanup check).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\run_tests.ps1
  powershell -ExecutionPolicy Bypass -File tools\run_tests.ps1 -Repeat 5 -Suites verify_living
  powershell -ExecutionPolicy Bypass -File tools\run_tests.ps1 -Startup -Visual
#>
param(
  [string[]]$Suites = @('verify','verify_appearance','verify_gameplay','verify_living','verify_movement','verify_town','verify_foundation'),
  [int]$Repeat = 1,
  [int]$TimeoutSec = 240,
  [switch]$Startup,
  [switch]$Visual,
  [string]$Godot = $env:WL_GODOT,
  [string]$OutDir = ''
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $Godot) { $Godot = 'C:\Users\olaju\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path $Godot)) { throw "Godot console binary not found: $Godot (set WL_GODOT or pass -Godot)" }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if (-not $OutDir) { $OutDir = Join-Path $env:TEMP "wallstreet_life_test_runs\$stamp" }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$isolatedAppData = Join-Path $OutDir 'appdata'
$testRoot = Join-Path $OutDir 'data'
New-Item -ItemType Directory -Force $isolatedAppData, $testRoot | Out-Null

# Real profile folders that must not change.
$realAppData = [Environment]::GetFolderPath('ApplicationData')
$protected = @(
  (Join-Path $realAppData 'Godot\app_userdata\Wallstreet Life - Living City v6'),
  (Join-Path $realAppData 'Godot\app_userdata\Wallstreet Life - Realistic v5')
)
function Get-Fingerprint {
  $lines = foreach ($dir in $protected) {
    if (Test-Path $dir) {
      Get-ChildItem $dir -Recurse -File -Force | Sort-Object FullName | ForEach-Object {
        '{0}|{1}|{2}' -f $_.FullName, $_.Length, $_.LastWriteTimeUtc.Ticks
      }
    } else { "$dir|absent" }
  }
  return ($lines -join "`n")
}
$before = Get-Fingerprint

function Invoke-Godot([string[]]$GodotArgs, [string]$LogName) {
  $out = Join-Path $OutDir "$LogName.out.txt"
  $err = Join-Path $OutDir "$LogName.err.txt"
  $saved = $env:APPDATA
  $env:APPDATA = $isolatedAppData
  try {
    $quoted = $GodotArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $p = Start-Process -FilePath $Godot -ArgumentList $quoted -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $p.Handle   # keep the handle so ExitCode is available after exit
    $finished = $p.WaitForExit($TimeoutSec * 1000)
    if (-not $finished) { $p.Kill(); $p.WaitForExit() }
    $p.WaitForExit()
    $code = if ($finished) { $p.ExitCode } else { -999 }
  } finally { $env:APPDATA = $saved }
  $text = ((Get-Content $out -Raw -ErrorAction SilentlyContinue) + "`n" + (Get-Content $err -Raw -ErrorAction SilentlyContinue))
  return @{ Code = $code; TimedOut = (-not $finished); Text = $text }
}

$results = New-Object System.Collections.Generic.List[object]
function Add-Result($Name, $Run, $Ok, $Detail, $Seconds) {
  $results.Add([pscustomobject]@{ Name = $Name; Run = $Run; Result = $(if ($Ok) { 'PASS' } else { 'FAIL' }); Seconds = $Seconds; Detail = $Detail })
}

Invoke-Godot @('--headless', '--path', $project, '--import') 'import' | Out-Null

foreach ($suite in $Suites) {
  for ($i = 1; $i -le $Repeat; $i++) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $r = Invoke-Godot @('--headless', '--path', $project, '--script', "res://$suite.gd", '--', "--wl-test-root=$testRoot") "$suite.run$i"
    $sw.Stop()
    $passes = ([regex]::Matches($r.Text, '(?m)^PASS ')).Count
    $fails = ([regex]::Matches($r.Text, '(?m)^FAIL ')).Count
    $problems = @()
    if ($r.TimedOut) { $problems += 'timeout' }
    if ($r.Code -ne 0) { $problems += "exit $($r.Code)" }
    if ($fails -gt 0) { $problems += "$fails FAIL line(s)" }
    if ($r.Text -cmatch 'SCRIPT ERROR|Parse Error|Failed to load script') { $problems += 'script error' }
    if ($r.Text -cmatch 'SAFETY ABORT') { $problems += 'safety abort' }
    if ($r.Text -cnotmatch 'RESULT: 0 failures') { $problems += 'no clean RESULT line' }
    $detail = if ($problems) { $problems -join '; ' } else { "$passes assertions" }
    Add-Result $suite $i ($problems.Count -eq 0) $detail ([int]$sw.Elapsed.TotalSeconds)
  }
}

if ($Startup) {
  $dataDir = Join-Path $OutDir 'startup_profile'
  $r = Invoke-Godot @('--headless', '--path', $project, '--quit-after', '600', '--', "--wl-data-dir=$dataDir") 'startup'
  $bad = $r.Code -ne 0 -or $r.Text -cmatch 'SCRIPT ERROR|Parse Error|ERROR:'
  Add-Result 'headless startup (600 frames)' 1 (-not $bad) $(if ($bad) { "exit $($r.Code) / errors in log" } else { 'no errors' }) 0
}

if ($Visual) {
  $shots = Join-Path $OutDir 'screenshots'
  New-Item -ItemType Directory -Force $shots | Out-Null
  $r = Invoke-Godot @('--path', $project, '--windowed', '--resolution', '1280x720', '--script', 'res://tools/visual_check.gd', '--', "--wl-test-root=$testRoot", "--wl-shots=$shots") 'visual'
  $count = (Get-ChildItem $shots -Filter *.png -ErrorAction SilentlyContinue).Count
  $bad = $r.Code -ne 0 -or $r.Text -cmatch 'SCRIPT ERROR|Parse Error' -or $count -eq 0
  Add-Result 'visual launch' 1 (-not $bad) "$count screenshot(s) in $shots" 0
}

$leftovers = @(Get-ChildItem $testRoot -Directory -Filter 'wl_test_*' -ErrorAction SilentlyContinue)
Add-Result 'test folders cleaned up' 1 ($leftovers.Count -eq 0) "$($leftovers.Count) left in $testRoot" 0
$after = Get-Fingerprint
Add-Result 'real profile folders unchanged' 1 ($before -eq $after) ($protected -join ' ; ') 0

$results | Format-Table -AutoSize | Out-String -Width 220 | Tee-Object -FilePath (Join-Path $OutDir 'summary.txt')
"Logs: $OutDir"
if ($results | Where-Object Result -eq 'FAIL') { exit 1 } else { exit 0 }
