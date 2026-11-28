# One-click setup for the Catz static recompilation.
# Run it by double-clicking Setup.cmd in the repo folder; the README's "Step by
# step" is the same thing by hand, command for command.
#
# It checks the tools, copies your Catz install into game\, lifts CATZDLL.DLL
# and CATZ.WAD to C (work\) with pcrecomp's own code map (no IDA), builds
# build\catz.exe with MinGW gcc and leaves a shortcut. Each step is skipped
# when its output already exists (-Force redoes them). Everything it does goes
# to setup.log, except your serial number, which goes only into game\catz.ini.
#
#   -GameDir <your Catz folder>   skip the question (-Game works too)
#   -Serial <your serial>         the serial, when game\catz.ini has none yet
#   -Yes                          answer yes to every install question
#
# Under recomp-launcher (RECOMP_LAUNCHER=1) it never waits for Enter.
param([switch]$Force, [switch]$Yes, [Alias('Game')][string]$GameDir = "", [string]$Serial = "")

# ---------------------------------------------------------------- this game
$Title     = 'Catz'
$Exe       = 'catz.exe'
$Branch    = 'main'
$Shortcut  = 'Catz.cmd'
$NeedMB    = 300
# Your install: the engine (CATZDLL.DLL), the host shell (CATZ.WAD) and the
# data tree (PTZFILES, PLAYPENZ, SOUNDS), in one folder.
function Is-Source([string]$d) {
  return $d -and (Test-Path (Join-Path $d 'CATZDLL.DLL')) -and (Test-Path (Join-Path $d 'CATZ.WAD')) -and (Test-Path (Join-Path $d 'PTZFILES'))
}
$GameMarker = 'game\CATZDLL.DLL'
# ----------------------------------------------------------------

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Parent = Split-Path -Parent $Root
$Toolkit = if ($env:PCRECOMP_DIR) { $env:PCRECOMP_DIR } else { Join-Path $Parent 'pcrecomp' }
$Log = Join-Path $Root 'setup.log'
Set-Location $Root
function Log($t) { try { Add-Content -Path $Log -Value $t -Encoding UTF8 -ErrorAction Stop } catch {} }
Log "==== setup $(Get-Date -Format s)"

function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c; Log $t }
function Step($n, $t) { Write-Host ""; Say "[$n/7] $t" 'Cyan' }
function Pause-End { if (-not $env:RECOMP_LAUNCHER -and -not $Yes) { Read-Host "Press Enter to close" | Out-Null } }
function Fail($t) {
  Say "" ; Say "Setup stopped: $t" 'Red'
  Say "The details are in $Log. Fix that and run Setup.cmd again; finished steps are skipped." 'Yellow'
  Pause-End; exit 1
}
trap { Fail "$_" }
function Ask($q) { if ($Yes) { Say "$q yes"; return $true }; $a = Read-Host "$q [Y/n]"; return -not ($a -match '^[nN]') }
function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}
# Run a program with its output in the log. Windows PowerShell turns a native
# program's stderr into errors, so 'Stop' is off while it runs.
function Exec([string[]]$cmd) {
  $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  $rest = @($cmd | Select-Object -Skip 1)
  & $cmd[0] @rest 2>&1 | ForEach-Object { Log "$_" }
  $code = $LASTEXITCODE
  $ErrorActionPreference = $old
  return $code
}
function Run($what, [string[]]$cmd) {
  Say "  $what..."
  $code = Exec $cmd
  if ($code -ne 0) { Fail "$what failed (exit code $code)." }
}
# Not "Winget": PowerShell finds a function before a program, so the winget call
# inside it would call the function again, forever.
function Install-WithWinget($id, $what) {
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { Fail "winget is missing. Install 'App Installer' from the Microsoft Store, or install $what yourself." }
  Exec @('winget', 'install', '-e', '--id', $id, '--accept-package-agreements', '--accept-source-agreements') | Out-Null
  Refresh-Path
}

if (-not $Yes -and -not $env:RECOMP_LAUNCHER) { Clear-Host }
Say "$Title - static recompilation setup" 'White'
Say "You need your own Catz install, its serial number, and about $NeedMB MB free. Nothing of the game is downloaded."

# ---------------------------------------------------------------- tools
Step 1 "Checking the tools the pipeline needs"
function Find-Python {
  $user = @(Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | ForEach-Object { ,@($_.FullName) })
  foreach ($c in (@(@('py', '-3'), @('python'), @('python3')) + $user)) {
    if (-not (Get-Command $c[0] -ErrorAction SilentlyContinue)) { continue }
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $rest = @($c | Select-Object -Skip 1)
    $v = (& $c[0] @rest --version 2>&1 | Out-String).Trim()
    $ErrorActionPreference = $old
    if ($v -match '^Python 3\.(\d+)' -and [int]$Matches[1] -ge 10) { return ,$c }
  }
  return $null
}
$pyargs = Find-Python
if (-not $pyargs) {
  Say "  Python 3.10 or newer is not installed."
  if (-not (Ask "  Install Python 3.12 now (winget, about 30 MB)?")) { Fail "Python 3 is required." }
  Install-WithWinget 'Python.Python.3.12' 'Python'
  $pyargs = Find-Python
  if (-not $pyargs) { Fail "Python installed, but Windows has not picked it up yet: close this window and run Setup.cmd again." }
}
Say "  Python: $($pyargs -join ' ')"
if ((Exec ($pyargs + @('-c', 'import capstone'))) -ne 0) {
  Say "  The Python package capstone is missing (about 10 MB)."
  if (-not (Ask "  Install it now (pip, for your user only)?")) { Fail "capstone is required." }
  Run "Installing capstone" ($pyargs + @('-m', 'pip', 'install', '--user', 'capstone'))
}
foreach ($tool in @(@('cmake', 'Kitware.CMake', '30 MB'), @('ninja', 'Ninja-build.Ninja', '1 MB'))) {
  if (Get-Command $tool[0] -ErrorAction SilentlyContinue) { continue }
  Say "  $($tool[0]) is not installed."
  if (-not (Ask "  Install $($tool[0]) now (winget, about $($tool[2]))?")) { Fail "$($tool[0]) is required." }
  Install-WithWinget $tool[1] $tool[0]
  if (-not (Get-Command $tool[0] -ErrorAction SilentlyContinue)) { Fail "$($tool[0]) installed, but Windows has not picked it up yet: close this window and run Setup.cmd again." }
}
# MinGW-w64 gcc (MSYS2). The host and the lifted C are built with gcc: the
# CMake file uses GNU flags (-O2 sibling calls, a 256 MB stack, no ASLR).
$Gcc = 'C:\msys64\mingw64\bin\gcc.exe'
if (-not (Test-Path $Gcc)) {
  $g = Get-Command gcc -ErrorAction SilentlyContinue
  if ($g) { $Gcc = $g.Source }
}
if (-not (Test-Path $Gcc)) {
  Say "  MinGW-w64 gcc is not installed."
  if (-not (Ask "  Install MSYS2 and its mingw64 gcc now (winget then pacman, about 1 GB)?")) { Fail "MinGW-w64 gcc is required." }
  Install-WithWinget 'MSYS2.MSYS2' 'MSYS2'
  if (-not (Test-Path 'C:\msys64\usr\bin\bash.exe')) { Fail "MSYS2 did not install to C:\msys64. Install it from msys2.org, then run Setup.cmd again." }
  Run "Installing gcc" @('C:\msys64\usr\bin\bash.exe', '-lc', 'pacman -S --needed --noconfirm mingw-w64-x86_64-gcc')
  $Gcc = 'C:\msys64\mingw64\bin\gcc.exe'
  if (-not (Test-Path $Gcc)) { Fail "gcc is still missing from C:\msys64\mingw64\bin. Open MSYS2 and run: pacman -S mingw-w64-x86_64-gcc" }
}
Say "  gcc: $Gcc"
if (-not (Test-Path (Join-Path $Toolkit 'tools\ne\ne_link.py'))) {
  Say "  The pcrecomp toolkit is not beside this folder ($Toolkit)."
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail "git is needed to fetch pcrecomp. Install Git for Windows, then run Setup.cmd again." }
  if (-not (Ask "  Download it now (git, branch $Branch, about 50 MB)?")) { Fail "pcrecomp is required at $Toolkit." }
  Run "Cloning pcrecomp" @('git', 'clone', '--depth', '1', '-b', $Branch, 'https://github.com/sp00nznet/pcrecomp', $Toolkit)
}
# An existing checkout is the user's: say what is wrong, never switch it.
$cur = (& git -C $Toolkit branch --show-current 2>$null)
if ($cur -and $cur -ne $Branch) {
  Fail "your pcrecomp at $Toolkit is on branch '$cur'; this game needs '$Branch'. Run: git -C `"$Toolkit`" checkout $Branch (or set PCRECOMP_DIR to a checkout of it)."
}
Say "  pcrecomp: $Toolkit"

# ---------------------------------------------------------------- the game
# Copied: Catz writes its settings and your cat back into its folder, and
# your own install stays as it was.
Step 2 "Copying your copy of the game into game\"
if ((Test-Path $GameMarker) -and -not $Force) { Say "  Already in game\ (skipping)." }
else {
  $src = $GameDir.Trim('"', ' ').TrimEnd('\')
  if (-not (Is-Source $src)) {
    $src = ""
    foreach ($d in @('C:\CATZ', 'C:\PFMAGIC\CATZ', 'C:\Program Files (x86)\PF.Magic\Catz')) { if (Is-Source $d) { $src = $d; break } }
    if ($src) { Say "  Found it in $src" }
  }
  if (-not (Is-Source $src) -and ($Yes -or $env:RECOMP_LAUNCHER)) { Fail "Catz was not found. Run Setup.cmd -GameDir <your Catz folder> (the one with CATZDLL.DLL, CATZ.WAD and PTZFILES)." }
  while (-not (Is-Source $src)) {
    $src = (Read-Host "  Paste your Catz folder (the one with CATZDLL.DLL, CATZ.WAD and PTZFILES)").Trim('"', ' ').TrimEnd('\')
    if (-not (Is-Source $src)) { Say "  That folder is missing CATZDLL.DLL, CATZ.WAD or PTZFILES. An install that keeps CATZDLL.DLL in WINDOWS\SYSTEM: copy it in beside CATZ.WAD." 'Yellow' }
  }
  Say "  Copying $src into game\..."
  $code = Exec @('robocopy', $src, 'game', '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/R:1', '/W:1', '/XD', $Root)
  if ($code -ge 8) { Fail "copying the game from $src failed (robocopy code $code)." }
  Get-ChildItem game -Recurse -File | ForEach-Object { $_.IsReadOnly = $false }   # files off a CD are read-only
}

# ---------------------------------------------------------------- the serial
# The game's own place for it: catz.ini in its folder. Only you have it; it is
# never logged, and nothing here gets around it.
Step 3 "Checking for your serial number"
$ini = 'game\catz.ini'
$hasSerial = (Test-Path $ini) -and (Select-String -Path $ini -Pattern '^\s*Serial Number\s*=\s*\S' -Quiet)
if ($hasSerial) { Say "  game\catz.ini has it." }
else {
  if (-not $Serial -and -not ($Yes -or $env:RECOMP_LAUNCHER)) {
    $Serial = (Read-Host "  Your Catz serial number (on the CD case or your registration)").Trim()
  }
  if (-not $Serial) { Fail "Catz needs your serial number. Run Setup.cmd -Serial <your serial>, or add 'Serial Number=...' under [Catz] in game\catz.ini." }
  $lines = @(if (Test-Path $ini) { Get-Content $ini })
  if (-not ($lines -match '^\s*\[Catz\]')) { $lines = @('[Catz]') + $lines }
  $out = foreach ($l in $lines) { $l; if ($l -match '^\s*\[Catz\]') { "Serial Number=$Serial" } }
  Set-Content -Path $ini -Encoding ASCII -Value $out
  Say "  Written to game\catz.ini."
}

# ---------------------------------------------------------------- lift
Step 4 "Lifting the game to C (a few minutes)"
if ((Test-Path 'work\mem_image.bin') -and -not $Force) { Say "  Already done (skipping)." }
else {
  $env:PCRECOMP_DIR = $Toolkit
  Run "Lifting" ($pyargs + @('tools\relift.py'))
}

# ---------------------------------------------------------------- build
Step 5 "Configuring the build"
# gcc needs its own bin folder on PATH for cc1, as and ld.
$env:Path = (Split-Path -Parent $Gcc) + ';' + $env:Path
if ((Test-Path 'build\build.ninja') -and -not $Force) { Say "  Already done (skipping)." }
else {
  Run "Configuring" @('cmake', '-S', '.', '-B', 'build', '-G', 'Ninja', "-DCMAKE_C_COMPILER=$($Gcc -replace '\\','/')",
                      "-DPCRECOMP_DIR=$($Toolkit -replace '\\','/')", "-DCATZ_DATA_DIR=$((Join-Path $Root 'game') -replace '\\','/')")
}
Step 6 "Building build\$Exe (several minutes)"
# Always runs: Ninja makes it seconds when nothing changed.
Run "Compiling" @('cmake', '--build', 'build')

# ---------------------------------------------------------------- shortcut
Step 7 "Making the shortcut"
$lnk = Join-Path $Root $Shortcut
Set-Content -Path $lnk -Encoding ASCII -Value @('@echo off', 'cd /d "%~dp0"', "start `"`" build\$Exe %*")
Say "  $lnk"
Write-Host ""
Say "Done. Double-click '$Shortcut' to play." 'Green'
Pause-End
exit 0
