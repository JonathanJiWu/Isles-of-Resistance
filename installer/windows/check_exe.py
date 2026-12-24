"""Checks an exported Windows game executable before it is packed: the right processor type, the
game's version information instead of Godot's, and the game's icon. Godot writes both itself
(export option application/modify_resources); this makes sure it did.

    python3 check_exe.py <game.exe> <icon.ico> <version> <x64|arm64>

Standard library only. Exits 1 with a message if anything is wrong.
"""
import struct
import sys

MACHINE = {"x64": 0x8664, "arm64": 0xAA64}
RT_ICON, RT_VERSION = 3, 16


def fail(msg):
    print(f"check_exe: {sys.argv[1]}: {msg}", file=sys.stderr)
    sys.exit(1)


def resources(data):
    """(machine, {resource type: [bytes, ...]}) for a PE image."""
    if data[:2] != b"MZ":
        fail("not a Windows executable")
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        fail("not a Windows executable")
    machine, sections = struct.unpack_from("<HH", data, pe + 4)
    optional = pe + 24
    magic = struct.unpack_from("<H", data, optional)[0]
    directories = optional + (112 if magic == 0x20B else 96)
    rsrc_rva = struct.unpack_from("<I", data, directories + 2 * 8)[0]
    table = optional + struct.unpack_from("<H", data, pe + 20)[0]
    base = None
    for i in range(sections):
        size, rva, raw_size, raw = struct.unpack_from("<IIII", data, table + 40 * i + 8)
        if rva <= rsrc_rva < rva + max(size, raw_size):
            base = raw + (rsrc_rva - rva)
            section_rva, section_raw = rva, raw
    if base is None:
        fail("no resource section")

    def entries(offset):
        count = sum(struct.unpack_from("<HH", data, base + offset + 12))
        for i in range(count):
            yield struct.unpack_from("<II", data, base + offset + 16 + 8 * i)

    found = {}
    for kind, ptr in entries(0):
        for _, ptr2 in entries(ptr & 0x7FFFFFFF):
            for _, ptr3 in entries(ptr2 & 0x7FFFFFFF):
                rva, size = struct.unpack_from("<II", data, base + ptr3)
                start = section_raw + rva - section_rva
                found.setdefault(kind, []).append(data[start:start + size])
    return machine, found


def main():
    if len(sys.argv) != 5 or sys.argv[4] not in MACHINE:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    exe, ico_path, version, arch = sys.argv[1:]
    machine, found = resources(open(exe, "rb").read())
    if machine != MACHINE[arch]:
        fail(f"expected a {arch} executable, found machine 0x{machine:x}")

    info = b"".join(found.get(RT_VERSION, []))
    for text in ("Isles of Resistance", "JonathanJiWu", f"{version}.0"):
        if text.encode("utf-16-le") not in info:
            fail(f"the version information doesn't say {text!r} (is application/modify_resources on?)")
    if "Godot Engine".encode("utf-16-le") in info:
        fail("the version information still names Godot Engine")

    ico = open(ico_path, "rb").read()
    images = []
    for i in range(struct.unpack_from("<H", ico, 4)[0]):
        size, offset = struct.unpack_from("<II", ico, 6 + 16 * i + 8)
        images.append(ico[offset:offset + size])
    icons = found.get(RT_ICON, [])
    ours = sum(1 for icon in icons if icon in images)
    if not icons or ours != len(icons):
        fail(f"{len(icons) - ours} of its {len(icons)} icon images aren't the game's icon")
    print(f"checked {exe.split('/')[-1]} ({arch}): version {version}.0, {ours} icon images from {ico_path.split('/')[-1]}")


main()
