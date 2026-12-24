#!/usr/bin/env bash
# Builds the Windows release of Isles of Resistance for x64 and ARM64:
#   dist/IslesOfResistance-Setup-x64.exe     installer, Intel/AMD 64-bit
#   dist/IslesOfResistance-Setup-ARM64.exe   installer, Windows on ARM
#   dist/IslesOfResistance-Windows-x64.zip   no-install zip
#   dist/IslesOfResistance-Windows-ARM64.zip no-install zip
#   dist/SHA256SUMS.txt
#
# usage: GODOT=/path/to/godot installer/build_windows.sh [version]
#
# Needs: Godot 4.8 with its export templates installed, makensis (NSIS 3), zip
# and python3. Runs on Linux, macOS, or Windows with Git Bash.
# The version defaults to application/config/version in project.godot.
#
# Code signing: set SIGN_CMD to a command that signs, in place, the Windows
# executable whose path it gets as its last argument (osslsigncode, jsign, or
# your signing service's tool; see docs/DEVELOPING.md). It runs through bash,
# so quoting works as in a shell: SIGN_CMD='"/opt/my tools/sign.sh" --flag'. Each game executable is
# signed after its icon and version are stamped and before it is packed, and
# each installer after it is built. Without SIGN_CMD nothing is signed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WIN="$ROOT/installer/windows"
BUILD="$ROOT/build"
DIST="$ROOT/dist"
GODOT="${GODOT:-godot}"
GODOT_VERSION="${GODOT_VERSION:-4.8}"
VERSION="${1:-$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$ROOT/project.godot")}"
VERSION="${VERSION#v}"

say() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
sign() {
	[[ -n "${SIGN_CMD:-}" ]] || return 0
	local before
	before="$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1")"
	# SIGN_CMD is a command line written by whoever runs the build; the file is passed as an
	# argument, never pasted into the command.
	bash -c "$SIGN_CMD \"\$1\"" sign "$1" || die "signing $(basename "$1") failed"
	[[ "$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1")" != "$before" ]] \
		|| die "SIGN_CMD left $(basename "$1") unchanged; it must sign the file in place"
	echo "signed $(basename "$1")"
}

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like 1.2.3 (got '$VERSION')"
for tool in "$GODOT" makensis zip python3; do
	command -v "$tool" >/dev/null || die "'$tool' not found"
done
GODOT_FOUND="$("$GODOT" --version)"
[[ "$GODOT_FOUND" == "$GODOT_VERSION".stable* ]] || die "needs Godot $GODOT_VERSION (found $GODOT_FOUND)"

say "Isles of Resistance $VERSION for Windows (Godot $GODOT_FOUND)"
rm -rf "$BUILD" "$DIST"
mkdir -p "$BUILD" "$DIST"

say "Importing project"
# Godot's first import of a fresh checkout now and then stops partway; a second run finishes it.
if ! "$GODOT" --headless --path "$ROOT" --import >"$BUILD/import.log" 2>&1 \
	&& ! "$GODOT" --headless --path "$ROOT" --import >>"$BUILD/import.log" 2>&1; then
	tail -40 "$BUILD/import.log"; die "importing the project failed twice"
fi

say "Writing license notices"
"$GODOT" --headless --path "$ROOT" -s "$WIN/notices.gd" -- \
	"$BUILD/THIRD-PARTY-NOTICES.txt" "$ROOT/Assets/fonts/OFL.txt" "$ROOT/Assets/fonts/OFL-Barlow.txt" \
	"$ROOT/Assets/fonts/OFL-NotoSansSymbols2.txt" >"$BUILD/notices.log" 2>&1 || true
for part in "Godot Engine" "Third-party components of the Godot Engine" "Mesa 3D Graphics Library" "SIL Open Font License" \
		"Chakra Petch typeface" "Barlow typeface" "Noto Sans Symbols 2 typeface"; do
	grep -q "$part" "$BUILD/THIRD-PARTY-NOTICES.txt" 2>/dev/null || { cat "$BUILD/notices.log"; die "the license notices have no \"$part\" section"; }
done

build_arch() {
	local arch="$1" archname="$2" preset="$3"
	local out="$BUILD/windows-$arch"
	mkdir -p "$out"

	say "Exporting $preset"
	local log="$BUILD/export-$arch.log"
	if ! "$GODOT" --headless --path "$ROOT" --export-release "$preset" "$out/IslesOfResistance.exe" >"$log" 2>&1; then
		tail -40 "$log"; die "export of $preset failed"
	fi
	if grep -E "^(ERROR|SCRIPT ERROR)" "$log"; then die "export of $preset reported errors (see $log)"; fi
	[[ -s "$out/IslesOfResistance.exe" && -s "$out/IslesOfResistance.pck" ]] || die "export of $preset produced no game files"

	# Godot writes the game's icon and version information into the executable itself
	# (export option application/modify_resources); make sure it did before signing and packing.
	python3 "$WIN/check_exe.py" "$out/IslesOfResistance.exe" "$WIN/icon.ico" "$VERSION" "$arch"
	sign "$out/IslesOfResistance.exe"
	cp "$ROOT/LICENSE" "$out/LICENSE.txt"
	cp "$BUILD/THIRD-PARTY-NOTICES.txt" "$out/THIRD-PARTY-NOTICES.txt"

	say "Building installer ($archname)"
	makensis -V2 -INPUTCHARSET UTF8 \
		-DARCH="$arch" -DVERSION="$VERSION" -DSRCDIR="$out" \
		-DOUTFILE="$DIST/IslesOfResistance-Setup-$archname.exe" \
		"$WIN/IslesOfResistance.nsi"
	sign "$DIST/IslesOfResistance-Setup-$archname.exe"

	say "Packing zip ($archname)"
	local stage="$BUILD/zip-$arch/Isles of Resistance"
	mkdir -p "$stage"
	cp "$out"/IslesOfResistance.exe "$out"/IslesOfResistance.pck "$out"/LICENSE.txt "$out"/THIRD-PARTY-NOTICES.txt "$stage/"
	(cd "$BUILD/zip-$arch" && zip -q -9 -r "$DIST/IslesOfResistance-Windows-$archname.zip" "Isles of Resistance")
}

build_arch x64 x64 "Windows x64"
build_arch arm64 ARM64 "Windows ARM64"

say "Checksums"
(cd "$DIST" && python3 - <<'EOF'
import hashlib, os
names = sorted(n for n in os.listdir(".") if n != "SHA256SUMS.txt")
with open("SHA256SUMS.txt", "w", newline="\n") as f:
    for n in names:
        h = hashlib.sha256(open(n, "rb").read()).hexdigest()
        f.write(f"{h}  {n}\n")
EOF
)
cat "$DIST/SHA256SUMS.txt"
ls -lh "$DIST"
