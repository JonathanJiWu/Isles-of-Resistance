# TEMPORARY diagnostic, to be removed once the Godot 4.8 Windows hang is understood.
# Starts the windowed game from the zip build in several ways, each for at most two minutes, and
# reports which ways reach and pass the first frames. For a run that hangs it records CPU time,
# thread states, the process's windows and a screenshot, then kills it.
#   pwsh tests/windows_probe.ps1 -Zip dist/IslesOfResistance-Windows-x64.zip -Out probe
param(
	[Parameter(Mandatory = $true)] [string] $Zip,
	[string] $Out = 'probe'
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$dir = Join-Path ([IO.Path]::GetTempPath()) "ior-probe-$PID"
Expand-Archive -Path $Zip -DestinationPath $dir
$exe = Join-Path $dir 'Isles of Resistance\IslesOfResistance.exe'
if (Get-Command Set-DisplayResolution -ErrorAction SilentlyContinue) {
	Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction SilentlyContinue
}

$probeScript = Join-Path $Out 'probe.gd'
Set-Content -Path $probeScript -Value "extends SceneTree`n`nfunc _init() -> void:`n`tprint('probe: script started')`n`tawait process_frame`n`tprint('probe: first frame done')`n`tfor i in 30:`n`t`tawait process_frame`n`tprint('probe: 30 more frames done')`n`tquit(0)`n"

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class ProbeWin {
	public delegate bool EnumProc(IntPtr h, IntPtr p);
	[DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr p);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
	[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
	[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
	public static List<string> Windows(uint pid) {
		var r = new List<string>();
		EnumWindows((h, p) => {
			uint q;
			GetWindowThreadProcessId(h, out q);
			if (q == pid) {
				var t = new StringBuilder(512);
				var c = new StringBuilder(256);
				GetWindowText(h, t, 512);
				GetClassName(h, c, 256);
				r.Add(String.Format("'{0}' class={1} visible={2}", t, c, IsWindowVisible(h)));
			}
			return true;
		}, IntPtr.Zero);
		return r;
	}
}
'@

function Save-Screen([string] $path) {
	try {
		$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
		$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
		$g = [System.Drawing.Graphics]::FromImage($bmp)
		$g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
		$bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
		$g.Dispose(); $bmp.Dispose()
		Write-Host "   screenshot: $path"
	} catch {
		Write-Host "   screenshot failed: $_"
	}
}

function Probe([string] $name, [string[]] $extra) {
	$log = Join-Path $Out "$name.log"
	$argv = @('--resolution', '1600x900', '--verbose', '--log-file', "`"$log`"") + $extra + @('--', '--sandbox')
	Write-Host "== probe $name : $($extra -join ' ')"
	$watch = [Diagnostics.Stopwatch]::StartNew()
	$p = Start-Process -FilePath $exe -PassThru -NoNewWindow -ArgumentList $argv
	$null = $p.Handle
	$cpu = @()
	for ($t = 0; $t -lt 4; $t++) {
		if ($p.WaitForExit(30000)) { break }
		$p.Refresh()
		$cpu += ('{0:n1}' -f $p.TotalProcessorTime.TotalSeconds)
	}
	if ($p.HasExited) {
		Write-Host ("   quit by itself in {0:n1} s, exit code {1}" -f $watch.Elapsed.TotalSeconds, $p.ExitCode)
	} else {
		Write-Host "   STILL RUNNING after 120 s. CPU seconds used at 30/60/90/120 s: $($cpu -join ', ')"
		$p.Refresh()
		$threads = $p.Threads | ForEach-Object { "$($_.Id):$($_.ThreadState)/$(if ($_.ThreadState -eq 'Wait') { $_.WaitReason } else { '-' })" }
		Write-Host "   threads: $($threads -join ' ')"
		[ProbeWin]::Windows([uint32]$p.Id) | ForEach-Object { Write-Host "   window: $_" }
		Save-Screen (Join-Path $Out "$name.png")
		$p.Kill()
		$null = $p.WaitForExit(10000)
	}
	if (Test-Path $log) {
		Write-Host '   --- end of log ---'
		Get-Content -Tail 30 $log | ForEach-Object { Write-Host "   $_" }
	} else {
		Write-Host '   (no log file)'
	}
}

Probe 'p1-default' @('--quit-after', '300')
Probe 'p2-no-accessibility' @('--quit-after', '300', '--accessibility', 'disabled')
Probe 'p3-no-vsync' @('--quit-after', '300', '--disable-vsync')
Probe 'p4-neither' @('--quit-after', '300', '--accessibility', 'disabled', '--disable-vsync')
Probe 'p5-script' @('-s', "`"$probeScript`"")
Probe 'p6-script-no-accessibility' @('-s', "`"$probeScript`"", '--accessibility', 'disabled')
Write-Host '== probes done'
