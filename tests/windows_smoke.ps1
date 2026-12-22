# Smoke test of a Windows build on Windows: installs it silently, starts the installed game and
# lets it quit by itself, does the same from the no-install zip, then uninstalls and checks that
# the game files and the Settings > Apps entry are gone. The Release workflow runs it on x64 and
# ARM64 before anything is published.
#   pwsh tests/windows_smoke.ps1 -Setup dist/IslesOfResistance-Setup-x64.exe -Zip dist/IslesOfResistance-Windows-x64.zip
param(
	[Parameter(Mandatory = $true)] [string] $Setup,
	[Parameter(Mandatory = $true)] [string] $Zip
)
$ErrorActionPreference = 'Stop'
$work = Join-Path ([IO.Path]::GetTempPath()) "ior-smoke-$PID"
$installDir = Join-Path $work 'installed'
$zipDir = Join-Path $work 'zip'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\IslesOfResistance'
$gameFiles = 'IslesOfResistance.exe', 'IslesOfResistance.pck', 'LICENSE.txt', 'THIRD-PARTY-NOTICES.txt'
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Step([string] $text) { Write-Host "== $text" }

# Starts the game without a window, lets it run for about ten seconds (the main menu loads and the
# music starts rendering in the background), then lets it quit. It must exit cleanly, in time,
# and print no script errors.
function Test-Game([string] $exe, [string] $name) {
	$log = Join-Path $work "$name.log"
	$watch = [Diagnostics.Stopwatch]::StartNew()
	$p = Start-Process -FilePath $exe -PassThru -NoNewWindow `
		-ArgumentList '--headless', '--max-fps', '60', '--quit-after', '600', '--log-file', "`"$log`"", '--', '--sandbox'
	$null = $p.Handle  # keeps the exit code readable after WaitForExit
	if (-not $p.WaitForExit(180000)) {
		$p.Kill()
		throw "$name did not quit within 3 minutes"
	}
	$text = if (Test-Path $log) { Get-Content -Raw $log } else { '' }
	Write-Host $text
	if ($p.ExitCode -ne 0) { throw "$name exited with code $($p.ExitCode)" }
	if ($text -notmatch 'Godot Engine') { throw "$name wrote no log, so it may not have started" }
	if ($text -match 'SCRIPT ERROR') { throw "$name printed script errors" }
	Write-Host ("{0} ran and quit cleanly in {1:n1} s" -f $name, $watch.Elapsed.TotalSeconds)
}

Step "Installing $Setup silently"
$p = Start-Process -FilePath $Setup -ArgumentList '/S', "/D=$installDir" -Wait -PassThru
if ($p.ExitCode -ne 0) { throw "the installer exited with code $($p.ExitCode)" }
foreach ($f in $gameFiles + 'Uninstall.exe') {
	if (-not (Test-Path (Join-Path $installDir $f))) { throw "$f is missing after the install" }
}
if (-not (Test-Path $uninstallKey)) { throw 'the install added no entry to Settings > Apps' }
$entry = Get-ItemProperty $uninstallKey
Write-Host "Installed $($entry.DisplayName) $($entry.DisplayVersion) in $installDir"

Step 'Starting the installed game'
Test-Game (Join-Path $installDir 'IslesOfResistance.exe') 'installed'
if (-not (Test-Path (Join-Path $env:APPDATA 'Isles of Resistance'))) { throw 'the game made no folder in %APPDATA%' }

Step "Starting the game from $Zip"
Expand-Archive -Path $Zip -DestinationPath $zipDir
$zipGame = Join-Path $zipDir 'Isles of Resistance'
foreach ($f in $gameFiles) {
	if (-not (Test-Path (Join-Path $zipGame $f))) { throw "$f is missing from the zip" }
}
Test-Game (Join-Path $zipGame 'IslesOfResistance.exe') 'zip'

Step 'Uninstalling silently'
# _?= runs the uninstaller in place, so this waits for it; it then can't delete itself.
$p = Start-Process -FilePath (Join-Path $installDir 'Uninstall.exe') -ArgumentList '/S', "_?=$installDir" -Wait -PassThru
if ($p.ExitCode -ne 0) { throw "the uninstaller exited with code $($p.ExitCode)" }
foreach ($f in $gameFiles) {
	if (Test-Path (Join-Path $installDir $f)) { throw "$f is still there after the uninstall" }
}
if (Test-Path $uninstallKey) { throw 'the Settings > Apps entry is still there after the uninstall' }
if (-not (Test-Path (Join-Path $env:APPDATA 'Isles of Resistance'))) { throw 'the uninstall removed saved data it was not asked to remove' }

# Tidy up. Windows can keep the uninstaller's own file locked for a moment after it exits, and the
# runner is thrown away anyway, so this is best effort and never fails the test.
for ($i = 0; $i -lt 10 -and (Test-Path $work); $i++) {
	Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
	if (Test-Path $work) { Start-Sleep -Milliseconds 500 }
}
Step 'Windows smoke test passed'
