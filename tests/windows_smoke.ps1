# Smoke test of a Windows build on Windows: installs it silently and starts the installed game,
# which must quit by itself. With -Playtest it also starts the installed game in a window, then
# plays the installed game data with each scripted playtest given (with mouse and keyboard, by
# touch), rendered by Windows. The playtests run through the Godot editor binary given as -Godot, the same version the game is
# built with, because export templates don't run command-line scripts (since Godot 4.8). Then it
# starts the game from the no-install zip, uninstalls, and checks that the game files and the
# Settings > Apps entry are gone. The Release workflow runs it on x64 and ARM64 before anything is
# published.
#   pwsh tests/windows_smoke.ps1 -Setup dist/IslesOfResistance-Setup-x64.exe -Zip dist/IslesOfResistance-Windows-x64.zip [-Playtest tests/input_playtest.gd,tests/touch_playtest.gd -Godot <Godot editor .exe>]
param(
	[Parameter(Mandatory = $true)] [string] $Setup,
	[Parameter(Mandatory = $true)] [string] $Zip,
	[string[]] $Playtest = @(),
	[string] $Godot = ''
)
$ErrorActionPreference = 'Stop'
$work = Join-Path ([IO.Path]::GetTempPath()) "ior-smoke-$PID"
$installDir = Join-Path $work 'installed'
$zipDir = Join-Path $work 'zip'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\IslesOfResistance'
$gameFiles = 'IslesOfResistance.exe', 'IslesOfResistance.pck', 'LICENSE.txt', 'THIRD-PARTY-NOTICES.txt'
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Step([string] $text) { Write-Host "== $text" }

# Starts the game and lets it quit by itself. Without -Windowed it runs without a window for about
# ten seconds (the main menu loads and the music starts rendering in the background); with
# -Windowed it opens a window and renders 300 frames of the title screen (on a runner without a
# graphics card, through Direct3D's software renderer). It must exit cleanly, in time, and print
# no script errors.
function Test-Game([string] $exe, [string] $name, [switch] $Windowed) {
	$log = Join-Path $work "$name.log"
	$run = if ($Windowed) { @('--resolution', '1600x900', '--quit-after', '300') } else { @('--headless', '--max-fps', '60', '--quit-after', '600') }
	$watch = [Diagnostics.Stopwatch]::StartNew()
	$p = Start-Process -FilePath $exe -PassThru -NoNewWindow `
		-ArgumentList ($run + @('--log-file', "`"$log`"", '--', '--sandbox'))
	$null = $p.Handle  # keeps the exit code readable after WaitForExit
	if (-not $p.WaitForExit(180000)) {
		$p.Kill()
		if (Test-Path $log) { Get-Content -Tail 40 $log | Write-Host }
		throw "$name did not quit within 3 minutes (the end of its log is above)"
	}
	$text = if (Test-Path $log) { Get-Content -Raw $log } else { '' }
	Write-Host $text
	if ($p.ExitCode -ne 0) { throw "$name exited with code $($p.ExitCode)" }
	if ($text -notmatch 'Godot Engine') { throw "$name wrote no log, so it may not have started" }
	if ($text -match 'SCRIPT ERROR') { throw "$name printed script errors" }
	Write-Host ("{0} ran and quit cleanly in {1:n1} s" -f $name, $watch.Elapsed.TotalSeconds)
}

Step 'Checking signatures'
# Unsigned is expected until code signing is set up; a signature that doesn't verify is a broken build.
foreach ($f in @($Setup)) {
	$sig = Get-AuthenticodeSignature -FilePath $f
	Write-Host "$f : $($sig.Status) $($sig.SignerCertificate.Subject)"
	if ($sig.Status -ne 'Valid' -and $sig.Status -ne 'NotSigned') { throw "the signature on $f is $($sig.Status)" }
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

$sig = Get-AuthenticodeSignature -FilePath (Join-Path $installDir 'IslesOfResistance.exe')
Write-Host "installed IslesOfResistance.exe : $($sig.Status)"
if ($sig.Status -ne 'Valid' -and $sig.Status -ne 'NotSigned') { throw "the installed game's signature is $($sig.Status)" }

Step 'Starting the installed game'
Test-Game (Join-Path $installDir 'IslesOfResistance.exe') 'installed'
if (-not (Test-Path (Join-Path $env:APPDATA 'Isles of Resistance'))) { throw 'the game made no folder in %APPDATA%' }

if ($Playtest.Count -gt 0) {
	# Export templates ignore -s (since Godot 4.8), so the installed executable gets a windowed
	# start here and the playtest drives the installed game data (.pck) through the editor binary.
	if ($Godot -eq '') { throw '-Playtest needs -Godot, the Godot editor binary that runs it' }
	if (Get-Command Set-DisplayResolution -ErrorAction SilentlyContinue) {
		Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction SilentlyContinue
	}
	Step 'Starting the installed game in a window'
	Test-Game (Join-Path $installDir 'IslesOfResistance.exe') 'installed-windowed' -Windowed

	# The installed game data, rendered by Windows (on a runner without a graphics card, through
	# Direct3D's software renderer), driven by injected events.
	$pck = Join-Path $installDir 'IslesOfResistance.pck'
	foreach ($file in $Playtest) {
		$name = [IO.Path]::GetFileNameWithoutExtension($file)
		Step "Playing the installed game data: $name"
		$log = Join-Path $work "$name.log"
		$script = (Resolve-Path $file).Path
		$watch = [Diagnostics.Stopwatch]::StartNew()
		$p = Start-Process -FilePath $Godot -PassThru -NoNewWindow `
			-ArgumentList '--main-pack', "`"$pck`"", '--resolution', '1600x900', '--log-file', "`"$log`"", '-s', "`"$script`"", '--', '--sandbox'
		$null = $p.Handle  # keeps the exit code readable after WaitForExit
		if (-not $p.WaitForExit(1800000)) {
			$p.Kill()
			if (Test-Path $log) { Get-Content -Tail 60 $log | Write-Host }
			throw "$name did not finish within 30 minutes (the end of its log is above)"
		}
		$text = if (Test-Path $log) { Get-Content -Raw $log } else { '' }
		Write-Host $text
		$summary = ($text -split "`n" | Where-Object { $_ -match '\d+ \w+ checks, ' } | Select-Object -Last 1)
		if ($p.ExitCode -ne 0 -or "$summary" -notmatch ' 0 failures') { throw "$name failed (exit code $($p.ExitCode)): $summary" }
		if ($text -match 'SCRIPT ERROR') { throw "$name printed script errors" }
		# A playtest only counts if it ran on the engine build the game ships with.
		$engineOf = { param([string] $file) (Select-String -Path $file -Pattern 'Godot Engine v\S+' | Select-Object -First 1).Matches.Value }
		$gameEngine = & $engineOf (Join-Path $work 'installed.log')
		$testEngine = & $engineOf $log
		if (-not $gameEngine -or $gameEngine -ne $testEngine) { throw "$name ran on '$testEngine', but the game is built on '$gameEngine'" }
		Write-Host ("$name passed in {0:n0} s on {1}: {2}" -f $watch.Elapsed.TotalSeconds, $testEngine, $summary.Trim())
	}
}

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
