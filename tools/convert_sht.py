"""Convert the original player shot data (`*.sht`) into TOML.

    python tools/convert_sht.py

Each archive file becomes `assets/sht/<name>.toml`. The binary layout is the one described by
`ShtRawData` / `ShtRawLevel` / `ShtRawEntry` in `src/game/Player.hpp`:

    ShtRawData   0x34 bytes: two 16-bit header words (the loader treats the second as the
                level count), then floats and an array of levels
    ShtRawLevel  8 bytes: entry offset + required power
    ShtRawEntry  0x34 bytes: fields, then four callback indices; a level's list ends at the
                first record whose fireInterval is negative (a 4-byte sentinel, not a full
                record, so it must not be read as one)

The TOML keeps every value the loader uses. Floats are written with nine significant digits,
which is enough to round-trip an IEEE-754 single exactly; the converter checks that claim for
every value it writes.
"""

from __future__ import annotations

import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / '.tools/th07.archive'
TARGET = ROOT / 'assets/sht'

ROOT_FLOATS = (
    'hitbox_radius',
    'grab_item_radius',
    'item_collect_speed',
    'item_collect_radius',
    'cherry_penalty_multiplier',
    'poc_y',
    'speed',
    'speed_focus',
    'speed_diagonal',
    'speed_diagonal_focus',
)


def f32(value: float) -> float:
    return struct.unpack('<f', struct.pack('<f', value))[0]


def fmt_float(value: float) -> str:
    value = f32(value)
    text = format(value, '.9g')
    if f32(float(text)) != value:
        raise SystemExit(f'float does not round-trip: {value!r} -> {text}')
    if text in ('nan', 'inf', '-inf'):
        raise SystemExit(f'non-finite float in shot data: {value!r}')
    return text


def parse_sht(data: bytes):
    _first_word, level_count = struct.unpack_from('<hh', data, 0)
    initial_bombs, respawn = struct.unpack_from('<fi', data, 4)
    fields = struct.unpack_from('<10f', data, 12)

    levels = []
    level_offset = 0x34
    for index in range(level_count):
        entry_offset, required_power = struct.unpack_from('<Ii', data, level_offset + index * 8)
        entries = []
        offset = entry_offset
        while True:
            fire_interval, fire_offset = struct.unpack_from('<hh', data, offset)
            if fire_interval < 0:
                break
            (
                _fire_interval, _fire_offset, offset_x, offset_y, hitbox_x, hitbox_y,
                angle, speed, damage, option, bullet_state2, anm_file_idx, sound_idx,
                fire_callback, update_callback, draw_callback, hit_callback,
            ) = struct.unpack_from('<hhffffffhbbhhIIII', data, offset)
            entries.append({
                'fire_interval': fire_interval,
                'fire_offset': fire_offset,
                'offset_x': offset_x,
                'offset_y': offset_y,
                'hitbox_x': hitbox_x,
                'hitbox_y': hitbox_y,
                'angle': angle,
                'speed': speed,
                'damage': damage,
                'option': option,
                'bullet_state2': bullet_state2,
                'anm_file_idx': anm_file_idx,
                'sound_idx': sound_idx,
                'fire_callback': fire_callback,
                'update_callback': update_callback,
                'draw_callback': draw_callback,
                'hit_callback': hit_callback,
            })
            offset += 0x34
        levels.append({'required_power': required_power, 'entries': entries})

    return {
        'initial_bombs': initial_bombs,
        'initial_respawn_timer': respawn,
        **dict(zip(ROOT_FLOATS, fields)),
        'levels': levels,
    }


def emit(name: str, shot) -> str:
    lines = [
        f'# Player shot data, converted from {name}.',
        '#',
        '# One [[level]] per power threshold and one [[entry]] per bullet fired at that level.',
        '# Callback fields are indices into the function tables in src/game/Player.cpp.',
        '',
        f'initial_bombs = {fmt_float(shot["initial_bombs"])}',
        f'initial_respawn_timer = {shot["initial_respawn_timer"]}',
    ]
    for key in ROOT_FLOATS:
        lines.append(f'{key} = {fmt_float(shot[key])}')
    lines.append('')

    for level in shot['levels']:
        lines.append('[[level]]')
        lines.append(f'required_power = {level["required_power"]}')
        lines.append('')

    for index, level in enumerate(shot['levels']):
        for entry in level['entries']:
            lines.append('[[entry]]')
            lines.append(f'level = {index}')
            lines.append(f'fire_interval = {entry["fire_interval"]}')
            lines.append(f'fire_offset = {entry["fire_offset"]}')
            lines.append(f'offset_x = {fmt_float(entry["offset_x"])}')
            lines.append(f'offset_y = {fmt_float(entry["offset_y"])}')
            lines.append(f'hitbox_x = {fmt_float(entry["hitbox_x"])}')
            lines.append(f'hitbox_y = {fmt_float(entry["hitbox_y"])}')
            lines.append(f'angle = {fmt_float(entry["angle"])}')
            lines.append(f'speed = {fmt_float(entry["speed"])}')
            lines.append(f'damage = {entry["damage"]}')
            lines.append(f'option = {entry["option"]}')
            lines.append(f'bullet_state2 = {entry["bullet_state2"]}')
            lines.append(f'anm_file_idx = {entry["anm_file_idx"]}')
            lines.append(f'sound_idx = {entry["sound_idx"]}')
            lines.append(f'fire_callback = {entry["fire_callback"]}')
            lines.append(f'update_callback = {entry["update_callback"]}')
            lines.append(f'draw_callback = {entry["draw_callback"]}')
            lines.append(f'hit_callback = {entry["hit_callback"]}')
            lines.append('')
    return '\n'.join(lines)


def main() -> int:
    TARGET.mkdir(parents=True, exist_ok=True)
    sources = sorted(ARCHIVE.glob('*.sht'))
    if not sources:
        print(f'no .sht files in {ARCHIVE}')
        return 1

    for source in sources:
        shot = parse_sht(source.read_bytes())
        path = TARGET / (source.stem + '.toml')
        path.write_text(emit(source.name, shot), encoding='utf-8', newline='\n')
        entries = sum(len(level['entries']) for level in shot['levels'])
        print(f'{source.name}: {len(shot["levels"])} levels, {entries} entries -> {path.name}')

    return 0


if __name__ == '__main__':
    raise SystemExit(main())
