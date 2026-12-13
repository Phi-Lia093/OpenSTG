#!/usr/bin/env python3
"""Convert the textual .end ending scripts to th07-end/1 JSON."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / ".tools/th07.archive"
OUT = ROOT / "assets/end"

PATH_COMMANDS = {"m": "music", "b": "background", "F": "load"}
NUM_COMMANDS = {
    "s": ("delays", 2),
    "V": ("scroll", 2),
    "v": ("background_y", 1),
    "M": ("music_fade", 1),
    "c": ("text_color", 1),
    "r": ("reset_wait", 2),
    "w": ("wait", 2),
    "0": ("fade", 1),
    "1": ("fade", 1),
    "2": ("fade", 1),
    "3": ("fade", 1),
    "a": ("anm", 3),
}
NOARG_COMMANDS = {"R": "reset", "z": "end"}


def skip_separators(data: bytes, pos: int) -> int:
    while pos < len(data) and data[pos] in (0, 10, 13):
        pos += 1
    return pos


def parse(path: Path) -> dict:
    data = path.read_bytes()
    events = []
    pos = 0
    while pos < len(data):
        if data[pos] == 0x40:  # '@'
            if pos + 1 >= len(data):
                raise ValueError(f"{path.name}: trailing @")
            command = chr(data[pos + 1])
            pos += 2
            if command in PATH_COMMANDS:
                end = data.find(b"\0", pos)
                if end < 0:
                    raise ValueError(f"{path.name}: unterminated path command {command}")
                path_text = data[pos:end].decode("cp932", errors="replace")
                if command == "b":
                    path_text = "image/" + Path(path_text).stem + ".png"
                elif command == "F":
                    path_text = "end/" + Path(path_text).stem + ".json"
                events.append({"op": PATH_COMMANDS[command], "path": path_text})
                pos = end + 1
            elif command in NUM_COMMANDS:
                name, count = NUM_COMMANDS[command]
                newline = data.find(b"\n", pos)
                if newline < 0:
                    newline = len(data)
                tokens = [t for t in data[pos:newline].split(b"\0") if t]
                if len(tokens) < count:
                    raise ValueError(f"{path.name}: command @{command} needs {count} args")
                values = [int(t.decode("ascii")) for t in tokens[:count]]
                event = {"op": name}
                if name == "delays":
                    event.update(line_delay=values[0], top_delay=values[1])
                elif name == "scroll":
                    event.update(distance=values[0], duration=values[1])
                elif name == "reset_wait":
                    event.update(frames=values[0], min_reset=values[1])
                elif name == "wait":
                    event.update(frames=values[0], min_frames=values[1])
                elif name == "anm":
                    event.update(vm=values[0], script=values[1], sprite=values[2])
                elif name == "fade":
                    event.update(mode=int(command), frames=values[0])
                else:
                    event["value"] = values[0]
                events.append(event)
                pos = newline + 1
            elif command in NOARG_COMMANDS:
                events.append({"op": NOARG_COMMANDS[command]})
                newline = data.find(b"\n", pos)
                pos = (newline + 1) if newline >= 0 else len(data)
            else:
                raise ValueError(f"{path.name}: unknown command @{command} at {pos}")
        else:
            end = pos
            while end < len(data) and data[end] not in (0, 10, 13):
                end += 1
            line = data[pos:end]
            if line:
                events.append({"op": "text", "text": line.decode("cp932", errors="replace")})
            pos = skip_separators(data, end)
    return {"format": "th07-end/1", "events": events}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    files = sorted(ARCHIVE.glob("*.end"))
    if not files:
        raise SystemExit(f"no *.end in {ARCHIVE}")
    for path in files:
        converted = parse(path)
        target = OUT / (path.stem + ".json")
        target.write_text(json.dumps(converted, ensure_ascii=False, indent=2) + "\n",
                          encoding="utf-8")
        text = sum(1 for e in converted["events"] if e["op"] == "text")
        print(f"{path.name} -> {target.relative_to(ROOT)} "
              f"({len(converted['events'])} events, {text} text lines)")


if __name__ == "__main__":
    main()
