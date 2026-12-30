# Touches the screen the way a finger does, as far as Windows is concerned: the touches go in at the
# system's own touch input (InjectTouchInput), so the game's window gets everything a real screen
# would send it, Windows' made-up mouse events included. Points are screen pixels.
#   powershell -File tests/touch_inject.ps1 tap <x> <y>
#   powershell -File tests/touch_inject.ps1 hold <x> <y> <milliseconds>
#   powershell -File tests/touch_inject.ps1 drag <x> <y> <to x> <to y> <milliseconds>
#   powershell -File tests/touch_inject.ps1 pinch <centre x> <centre y> <from radius> <to radius> <milliseconds>
#   powershell -File tests/touch_inject.ps1 click <x> <y>          (the mouse, for comparison)
#   powershell -File tests/touch_inject.ps1 look <x> <y> <picture>  (says which window is there, and
#                                                                    saves a picture of the screen)
#   powershell -File tests/touch_inject.ps1 clear <x> <y> <process>  (hides windows of other programs
#                                                                    that lie over that process' there)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class Finger
{
	[StructLayout(LayoutKind.Sequential)] public struct Point { public int X, Y; }
	[StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }

	// POINTER_INFO and POINTER_TOUCH_INFO from winuser.h.
	[StructLayout(LayoutKind.Sequential)]
	public struct PointerInfo
	{
		public uint PointerType, PointerId, FrameId, PointerFlags;
		public IntPtr SourceDevice, HwndTarget;
		public Point PixelLocation, HimetricLocation, PixelLocationRaw, HimetricLocationRaw;
		public uint Time, HistoryCount;
		public int InputData;
		public uint KeyStates;
		public ulong PerformanceCount;
		public uint ButtonChangeType;
	}

	[StructLayout(LayoutKind.Sequential)]
	public struct TouchInfo
	{
		public PointerInfo Pointer;
		public uint TouchFlags, TouchMask;
		public Rect Contact, ContactRaw;
		public uint Orientation, Pressure;
	}

	[DllImport("user32.dll", SetLastError = true)] static extern bool InitializeTouchInjection(uint maxCount, uint mode);
	[DllImport("user32.dll", SetLastError = true)] static extern bool InjectTouchInput(uint count, [In] TouchInfo[] contacts);
	[DllImport("user32.dll")] static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
	[DllImport("user32.dll")] static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);

	[DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point p);
	[DllImport("user32.dll")] static extern bool ShowWindow(IntPtr window, int command);
	[DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr window, uint flags);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder text, int max);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr window, StringBuilder text, int max);
	[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);

	// Class, title and process id of the top-level window at a point.
	public static string[] WindowAt(int x, int y)
	{
		SetProcessDPIAware();
		var w = GetAncestor(WindowFromPoint(new Point { X = x, Y = y }), 2);
		var cls = new StringBuilder(256);
		var title = new StringBuilder(256);
		uint process;
		GetClassName(w, cls, 256);
		GetWindowText(w, title, 256);
		GetWindowThreadProcessId(w, out process);
		return new[] { cls.ToString(), title.ToString(), process.ToString() };
	}

	public static void HideWindowAt(int x, int y)
	{
		ShowWindow(GetAncestor(WindowFromPoint(new Point { X = x, Y = y }), 2), 0);
	}

	const uint InRange = 0x2, InContact = 0x4, Down = 0x10000, Update = 0x20000, Up = 0x40000;

	static TouchInfo At(uint id, double x, double y, uint flags)
	{
		var t = new TouchInfo();
		t.Pointer.PointerType = 2;   // touch
		t.Pointer.PointerId = id;
		t.Pointer.PointerFlags = flags;
		t.Pointer.PixelLocation.X = (int)Math.Round(x);
		t.Pointer.PixelLocation.Y = (int)Math.Round(y);
		t.TouchMask = 1 | 2 | 4;     // contact area, orientation, pressure
		t.Orientation = 90;
		t.Pressure = 32000;
		t.Contact.Left = t.Pointer.PixelLocation.X - 4;
		t.Contact.Right = t.Pointer.PixelLocation.X + 4;
		t.Contact.Top = t.Pointer.PixelLocation.Y - 4;
		t.Contact.Bottom = t.Pointer.PixelLocation.Y + 4;
		return t;
	}

	static void Send(TouchInfo[] fingers)
	{
		if (!InjectTouchInput((uint)fingers.Length, fingers)) throw new Win32Exception(Marshal.GetLastWin32Error(), "InjectTouchInput");
	}

	// Each finger goes from (a, b) to (c, d) over `ms`, reported every 15 ms or so.
	public static void Move(double[][] paths, int ms)
	{
		SetProcessDPIAware();
		if (!InitializeTouchInjection(10, 3)) throw new Win32Exception(Marshal.GetLastWin32Error(), "InitializeTouchInjection");
		var f = new TouchInfo[paths.Length];
		for (uint i = 0; i < f.Length; i++) f[i] = At(i, paths[i][0], paths[i][1], Down | InRange | InContact);
		Send(f);
		var steps = Math.Max(1, ms / 15);
		for (var k = 1; k <= steps; k++)
		{
			Thread.Sleep(15);
			var at = k / (double)steps;
			for (uint i = 0; i < f.Length; i++)
			{
				var p = paths[i];
				f[i] = At(i, p[0] + (p[2] - p[0]) * at, p[1] + (p[3] - p[1]) * at, Update | InRange | InContact);
			}
			Send(f);
		}
		for (uint i = 0; i < f.Length; i++) f[i] = At(i, paths[i][2], paths[i][3], Up);
		Send(f);
	}

	public static void Click(int x, int y)
	{
		SetProcessDPIAware();
		SetCursorPos(x, y);
		Thread.Sleep(60);
		mouse_event(0x1, 1, 0, 0, UIntPtr.Zero);   // a little movement, as a hand makes
		Thread.Sleep(60);
		mouse_event(0x2, 0, 0, 0, UIntPtr.Zero);
		Thread.Sleep(60);
		mouse_event(0x4, 0, 0, 0, UIntPtr.Zero);
	}
}
'@
$gesture = $args[0]
if ($gesture -eq 'look') {
	$w = [Finger]::WindowAt([int]$args[1], [int]$args[2])
	Write-Output "at $($args[1]), $($args[2]): $((Get-Process -Id $w[2]).ProcessName), window class '$($w[0])', title '$($w[1])'"
	Add-Type -AssemblyName System.Windows.Forms, System.Drawing
	$screen = [System.Windows.Forms.SystemInformation]::VirtualScreen
	$picture = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
	[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
	$picture.Save($args[3])
	exit 0
}
if ($gesture -eq 'clear') {
	for ($i = 0; $i -lt 5; $i++) {
		$w = [Finger]::WindowAt([int]$args[1], [int]$args[2])
		if ($w[2] -eq "$($args[3])") { Write-Output 'the game is on top'; exit 0 }
		Write-Output "hiding $((Get-Process -Id $w[2]).ProcessName), window class '$($w[0])', title '$($w[1])'"
		[Finger]::HideWindowAt([int]$args[1], [int]$args[2])
		Start-Sleep -Milliseconds 700
	}
	Write-Output 'something is still in the way'
	exit 1
}
$n = @($args | Select-Object -Skip 1 | ForEach-Object { [double]$_ })
switch ($gesture) {
	'tap' { [Finger]::Move(@(, [double[]]@($n[0], $n[1], $n[0], $n[1])), 60) }
	'hold' { [Finger]::Move(@(, [double[]]@($n[0], $n[1], $n[0], $n[1])), [int]$n[2]) }
	'drag' { [Finger]::Move(@(, [double[]]@($n[0], $n[1], $n[2], $n[3])), [int]$n[4]) }
	'pinch' {
		$left = [double[]]@(($n[0] - $n[2]), $n[1], ($n[0] - $n[3]), $n[1])
		$right = [double[]]@(($n[0] + $n[2]), $n[1], ($n[0] + $n[3]), $n[1])
		[Finger]::Move(@($left, $right), [int]$n[4])
	}
	'click' { [Finger]::Click([int]$n[0], [int]$n[1]) }
	default { throw "unknown gesture '$gesture'" }
}
Write-Host "$gesture $($n -join ' ') sent"
