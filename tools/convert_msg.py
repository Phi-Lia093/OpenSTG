#!/usr/bin/env python3
"""Convert msg*.dat to th07-msg/1 JSON."""

from __future__ import annotations

import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / ".tools/th07.archive"
OUT = ROOT / "assets/msg"

OPS = {
    0: "delete",
    1: "show_portrait",
    2: "change_face",
    3: "dialogue",
    4: "pause",
    5: "switch",
    6: "appear_enemy",
    7: "music",
    8: "text_introduce",
    9: "stage_results",
    10: "freeze",
    11: "next_level",
    12: "fadeout_music",
    13: "allow_skip",
    14: "fade_in_effect",
}


def parse(path: Path) -> dict:
    data = path.read_bytes()
    count, = struct.unpack_from("<i", data, 0)
    if count < 0 or 4 + count * 4 > len(data):
        raise ValueError(f"{path.name}: bad message count {count}")
    offsets = struct.unpack_from("<%dI" % count, data, 4)
    messages = []
    for msg_idx, offset in enumerate(offsets):
        instructions = []
        cursor = offset
        while True:
            if cursor + 4 > len(data):
                raise ValueError(f"{path.name} msg {msg_idx}: instruction past EOF")
            time, opcode, arg_size = struct.unpack_from("<HBB", data, cursor)
            raw = data[cursor + 4:cursor + 4 + arg_size]
            if len(raw) != arg_size:
                raise ValueError(f"{path.name} msg {msg_idx}: truncated args")
            name = OPS.get(opcode)
            if name is None:
                raise ValueError(f"{path.name} msg {msg_idx}: unknown opcode {opcode}")
            instruction = {"time": time, "op": name, "arg_size": arg_size}
            if name in ("show_portrait", "change_face"):
                portrait, script = struct.unpack("<hh", raw[:4])
                instruction.update(portrait=portrait, script=script)
            elif name in ("dialogue", "text_introduce"):
                color, line = struct.unpack("<hh", raw[:4])
                text_bytes = raw[4:].split(b"\0", 1)[0]
                instruction.update(color=color, line=line,
                                   text=text_bytes.decode("cp932", errors="replace"))
            elif name == "pause":
                instruction["duration"] = struct.unpack("<i", raw[:4])[0]
            elif name == "switch":
                unk, interrupt = struct.unpack("<hB", raw[:3])
                instruction.update(unk=unk, interrupt=interrupt)
            elif name == "music":
                instruction["music"] = struct.unpack("<i", raw[:4])[0]
            elif name == "stage_results":
                instruction["value"] = struct.unpack("<i", raw[:4])[0]
            elif name == "allow_skip":
                instruction["allow"] = raw[0] if raw else 0
            instructions.append(instruction)
            cursor += 4 + arg_size
            if opcode == 0:
                break
        messages.append({"index": msg_idx, "instructions": instructions})
    return {"format": "th07-msg/1", "messages": messages}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    files = sorted(ARCHIVE.glob("msg*.dat"))
    if not files:
        raise SystemExit(f"no msg*.dat in {ARCHIVE}")
    for path in files:
        converted = parse(path)
        target = OUT / (path.stem + ".json")
        target.write_text(json.dumps(converted, ensure_ascii=False, indent=2) + "\n",
                          encoding="utf-8")
        print(f"{path.name} -> {target.relative_to(ROOT)} "
              f"({len(converted['messages'])} messages, "
              f"{sum(len(m['instructions']) for m in converted['messages'])} instructions)")


if __name__ == "__main__":
    main()
