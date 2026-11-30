#!/usr/bin/env python3
"""
Inspect a Nintendo Switch .nro before loading it in an emulator or on a console.

It checks the things that make a homebrew build misbehave without a clear error:
  * the NRO0 header and the declared payload size
  * the ASET asset section (icon, NACP, RomFS) and that every section fits inside the file
  * the RomFS: file count, total data size and a few file types (a missing or empty
    RomFS means romfs:/assets/... cannot be read at runtime)

Usage:
    python3 tools/switch_nro_inspect.py export/release/switch/bin/Sonic3Funkin.nro
    python3 tools/switch_nro_inspect.py game.nro --sha256

Exit code is 1 when a problem that will stop the game from running is found, 0 otherwise.
"""
import argparse
import hashlib
import os
import struct
import sys

NRO_MAGIC = b"NRO0"
ASET_MAGIC = b"ASET"
HEADER_PROBE = 0x80
ASSET_HEADER_SIZE = 0x38
ROMFS_HEADER_SIZE = 0x50
FILE_ENTRY_SIZE = 0x20
MAX_META_BYTES = 64 * 1024 * 1024
MIN_ROMFS_BYTES = 1024 * 1024
BIG_NRO_BYTES = 1024 ** 3


class Report:
    def __init__(self):
        self.info = []
        self.warnings = []
        self.errors = []


def clean_text(raw):
    return raw.split(b"\x00", 1)[0].decode("utf-8", errors="replace").strip()


def read_at(handle, offset, size):
    handle.seek(offset)
    return handle.read(size)


def inspect_nacp(handle, base, offset, size, report):
    if size < 0x300:
        report.warnings.append("NACP section is only %d bytes (expected 0x4000)" % size)
        return
    nacp = read_at(handle, base + offset, min(size, 0x4000))
    # First language entry: 0x200 bytes of name followed by 0x100 bytes of author.
    name = clean_text(nacp[0:0x200])
    author = clean_text(nacp[0x200:0x300])
    report.info.append("NACP title: %r by %r" % (name, author))
    if len(nacp) >= 0x3070:
        report.info.append("NACP display version: %r" % clean_text(nacp[0x3060:0x3070]))
    if not name:
        report.warnings.append("NACP title is empty, the menu will show the file name only")


def inspect_icon(handle, base, offset, size, report):
    if size == 0:
        report.warnings.append("no icon embedded (the 'art/icons' entry in project.xml was not used)")
        return
    head = read_at(handle, base + offset, 2)
    if head != b"\xff\xd8":
        report.warnings.append("icon does not start with a JPEG header")
    else:
        report.info.append("icon: JPEG, %d bytes" % size)


def inspect_romfs(handle, base, offset, size, report):
    if size == 0:
        report.errors.append("RomFS is empty: romfs:/assets/... will not exist at runtime")
        return

    header = read_at(handle, base + offset, ROMFS_HEADER_SIZE)
    if len(header) < ROMFS_HEADER_SIZE:
        report.errors.append("RomFS header is truncated")
        return

    fields = struct.unpack("<10Q", header)
    header_len, file_meta_off, file_meta_size, file_data_off = fields[0], fields[7], fields[8], fields[9]
    if header_len != ROMFS_HEADER_SIZE:
        report.errors.append("RomFS header length is 0x%x, expected 0x50: section looks corrupt" % header_len)
        return
    if file_data_off > size:
        report.errors.append("RomFS file data offset is outside the RomFS section")
        return

    report.info.append("RomFS: %.1f MiB total" % (size / 1048576.0))
    if size < MIN_ROMFS_BYTES:
        report.warnings.append("RomFS is under 1 MiB: the game assets were probably not packed")

    if file_meta_size == 0 or file_meta_size > MAX_META_BYTES:
        report.warnings.append("RomFS file table has an unusual size (%d bytes), skipping the file listing" % file_meta_size)
        return

    meta = read_at(handle, base + offset + file_meta_off, file_meta_size)
    pos = 0
    count = 0
    data_total = 0
    kinds = {}
    while pos + FILE_ENTRY_SIZE <= len(meta):
        _parent, _sibling, _data_off, data_size, _hash_sibling, name_len = struct.unpack_from("<IIQQII", meta, pos)
        name = meta[pos + FILE_ENTRY_SIZE:pos + FILE_ENTRY_SIZE + name_len].decode("utf-8", errors="replace")
        count += 1
        data_total += data_size
        ext = os.path.splitext(name)[1].lower() or "(none)"
        kinds[ext] = kinds.get(ext, 0) + 1
        pos += FILE_ENTRY_SIZE + ((name_len + 3) & ~3)

    report.info.append("RomFS files: %d (%.1f MiB of data)" % (count, data_total / 1048576.0))
    if count == 0:
        report.errors.append("RomFS has no files")
        return

    top = sorted(kinds.items(), key=lambda item: -item[1])[:6]
    report.info.append("most common file types: " + ", ".join("%s x%d" % item for item in top))

    if kinds.get(".ogg", 0) == 0:
        report.warnings.append("no .ogg files in RomFS: native targets use OGG (project.xml excludes .mp3 outside html5), so sounds will fail to load")
    if kinds.get(".png", 0) == 0:
        report.warnings.append("no .png files in RomFS: images will fail to load")


def inspect(path):
    report = Report()
    file_size = os.path.getsize(path)
    report.info.append("file size: %.1f MiB" % (file_size / 1048576.0))

    with open(path, "rb") as handle:
        head = handle.read(HEADER_PROBE)
        if len(head) < 0x20 or head[0x10:0x14] != NRO_MAGIC:
            report.errors.append("missing NRO0 magic at 0x10: this is not a valid .nro")
            return report

        payload_size = struct.unpack_from("<I", head, 0x18)[0]
        report.info.append("NRO payload (code + data): %.1f MiB" % (payload_size / 1048576.0))
        if payload_size > file_size:
            report.errors.append("header says the payload is %d bytes but the file has only %d: truncated build" % (payload_size, file_size))
            return report

        if file_size < payload_size + ASSET_HEADER_SIZE:
            report.errors.append("no ASET section after the payload: no icon, no NACP and no RomFS (romfs:/ cannot be mounted)")
            return report

        aset = read_at(handle, payload_size, ASSET_HEADER_SIZE)
        magic, version, icon_off, icon_size, nacp_off, nacp_size, romfs_off, romfs_size = struct.unpack("<4sI6Q", aset)
        if magic != ASET_MAGIC:
            report.errors.append("data after the payload does not start with ASET")
            return report

        sections = (("icon", icon_off, icon_size), ("NACP", nacp_off, nacp_size), ("RomFS", romfs_off, romfs_size))
        for label, off, size in sections:
            if payload_size + off + size > file_size:
                report.errors.append("%s section ends after the end of the file" % label)
                return report

        inspect_icon(handle, payload_size, icon_off, icon_size, report)
        inspect_nacp(handle, payload_size, nacp_off, nacp_size, report)
        inspect_romfs(handle, payload_size, romfs_off, romfs_size, report)

    if file_size > BIG_NRO_BYTES:
        report.warnings.append("the .nro is over 1 GiB: loading it is slow and uses a lot of memory, consider keeping big songs outside the RomFS")

    return report


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description="Inspect a Nintendo Switch .nro file")
    parser.add_argument("nro", help="path to the .nro file")
    parser.add_argument("--sha256", action="store_true", help="also print the SHA-256 of the file")
    args = parser.parse_args()

    if not os.path.isfile(args.nro):
        print("error: file not found: %s" % args.nro, file=sys.stderr)
        return 2

    report = inspect(args.nro)
    for line in report.info:
        print("  " + line)
    if args.sha256:
        print("  sha256: " + sha256_of(args.nro))
    for line in report.warnings:
        print("WARNING: " + line)
    for line in report.errors:
        print("ERROR: " + line)

    if report.errors:
        print("\nResult: this .nro has problems that will stop the game from running.")
        return 1
    print("\nResult: no blocking problems found." + (" (see warnings above)" if report.warnings else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
