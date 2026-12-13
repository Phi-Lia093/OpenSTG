#!/usr/bin/env python3
"""Convert the original TH07 .std stage files into the declarative th07-std/1 JSON.

The source archive is expected at .tools/th07.archive/ (unpacked by tools/build.sh).
Output goes to assets/std/.

Format notes are in docs/dev/std/; the loader is src/game/StdModern.cpp.
"""

from __future__ import annotations

import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / ".tools/th07.archive"
OUT = ROOT / "assets/std"

HEADER_SIZE = 0x490
OBJECT_SIZE = 0x38
QUAD_SIZE = 0x1C
INSTANCE_SIZE = 0x10
INSTR_SIZE = 0x14

# opcode -> (json name, argument kind)
# Argument kinds tell the loader how to put the values back into AnyArg unions.
OPS = [
    ("camera_pos_key", "vec3"),
    ("fog", "fog"),
    ("fog_interp", "int"),
    ("halt", "none"),
    ("jump", "int_int"),
    ("camera_pos", "vec3"),
    ("camera_pos_interp", "int_int"),
    ("camera_look_at", "vec3"),
    ("camera_look_at_interp", "int_int"),
    ("camera_up", "vec3"),
    ("camera_up_interp", "int_int"),
    ("camera_fov", "float"),
    ("camera_fov_interp", "int_int"),
    ("color", "color"),
    ("camera_pos_interp_start", "vec3"),
    ("camera_pos_interp_end", "vec3"),
    ("camera_pos_interp_tan_start", "vec3"),
    ("camera_pos_interp_tan_end", "vec3"),
    ("camera_pos_interp_bezier", "int"),
    ("camera_look_at_interp_start", "vec3"),
    ("camera_look_at_interp_end", "vec3"),
    ("camera_look_at_interp_tan_start", "vec3"),
    ("camera_look_at_interp_tan_end", "vec3"),
    ("camera_look_at_interp_bezier", "int"),
    ("camera_up_interp_start", "vec3"),
    ("camera_up_interp_end", "vec3"),
    ("camera_up_interp_tan_start", "vec3"),
    ("camera_up_interp_tan_end", "vec3"),
    ("camera_up_interp_bezier", "int"),
    ("bg_script1", "int"),
    ("bg_script2", "int"),
    ("unknown_31", "int"),
]


def cstr(raw: bytes) -> str:
    return raw.split(b"\0", 1)[0].decode("cp932", errors="replace")


def unpack(fmt: str, data: bytes, offset: int):
    return struct.unpack_from("<" + fmt, data, offset)


def decode_args(kind: str, raw_args) -> list:
    values = list(raw_args)
    if kind == "vec3":
        return list(struct.unpack("<3f", struct.pack("<3I", *values)))
    if kind == "fog":
        return [values[0], struct.unpack("<f", struct.pack("<I", values[1]))[0],
                struct.unpack("<f", struct.pack("<I", values[2]))[0]]
    if kind == "int_int":
        return [struct.unpack("<i", struct.pack("<I", values[0]))[0],
                struct.unpack("<i", struct.pack("<I", values[1]))[0]]
    if kind == "int":
        return [struct.unpack("<i", struct.pack("<I", values[0]))[0]]
    if kind == "float":
        return [struct.unpack("<f", struct.pack("<I", values[0]))[0]]
    if kind == "color":
        return [values[0]]
    if kind == "none":
        return []
    raise ValueError(kind)


def parse(path: Path) -> dict:
    data = path.read_bytes()
    objects_count, quad_count, faces_offset, script_offset, unused = unpack("hhIII", data, 0)
    bgm_paths = [cstr(data[656 + 128 * i:656 + 128 * (i + 1)]) for i in range(4)]

    offsets = unpack("%dI" % objects_count, data, HEADER_SIZE)
    objects = []
    total_quads = 0
    for off in offsets:
        oid, z_level, flags = unpack("hbb", data, off)
        pos = list(unpack("3f", data, off + 4))
        size = list(unpack("3f", data, off + 16))
        quads = []
        qoff = off + 28
        while True:
            qtype, qsize, anm_script, vm_index = unpack("hhhh", data, qoff)
            if qtype < 0:
                break
            if qsize != QUAD_SIZE:
                raise ValueError(f"{path.name}: unsupported quad byte size {qsize}")
            quads.append({
                "type": qtype,
                "anm_script": anm_script,
                "pos": list(unpack("3f", data, qoff + 8)),
                "size": list(unpack("2f", data, qoff + 20)),
            })
            total_quads += 1
            qoff += qsize
        objects.append({
            "id": oid,
            "z_level": z_level,
            "flags": flags,
            "pos": pos,
            "size": size,
            "quads": quads,
        })
    if total_quads != quad_count:
        raise ValueError(f"{path.name}: quad count {total_quads} != header {quad_count}")

    instances = []
    off = faces_offset
    while True:
        oid, field = unpack("hh", data, off)
        if oid < 0:
            break
        instances.append({"object": oid, "field": field,
                          "pos": list(unpack("3f", data, off + 4))})
        off += INSTANCE_SIZE

    script = []
    off = script_offset
    while True:
        frame, opcode, isize = unpack("ihh", data, off)
        if frame == -1:
            break
        if opcode < 0 or opcode >= len(OPS):
            raise ValueError(f"{path.name}: unknown opcode {opcode}")
        name, kind = OPS[opcode]
        raw_args = unpack("3I", data, off + 8)
        args = decode_args(kind, raw_args)
        script.append({"frame": frame, "op": name, "args": args})
        off += INSTR_SIZE

    return {
        "format": "th07-std/1",
        # The original header also carries stageName/bgmNames, but the game never reads
        # them; they contain leftover placeholder strings. Keep only the paths the audio
        # loader actually uses.
        "bgm": [{"path": bgm_paths[i]} for i in range(4)],
        "objects": objects,
        "instances": instances,
        "script": script,
    }


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    files = sorted(ARCHIVE.glob("stage*.std"))
    if not files:
        raise SystemExit(f"no stage*.std in {ARCHIVE}; run bash tools/build.sh first")
    for path in files:
        data = parse(path)
        target = OUT / (path.stem + ".json")
        target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n",
                          encoding="utf-8")
        print(f"{path.name} -> {target.relative_to(ROOT)} "
              f"({len(data['objects'])} objects, {sum(len(o['quads']) for o in data['objects'])} quads, "
              f"{len(data['instances'])} instances, {len(data['script'])} script events)")


if __name__ == "__main__":
    main()
