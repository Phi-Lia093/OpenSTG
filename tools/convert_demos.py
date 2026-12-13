"""Convert the binary demo replays into the text replay format.

    python tools/convert_demos.py

The three attract-mode demos in `.tools/th07.archive/` are the only replay samples in the
repository. They are written to `assets/demo/demorpyN.rpy` in the same schema the game writes
for a new replay (see docs/11-replay-score-design.md): TOML metadata plus run-length encoded
input streams per stage. The binary demo files are then pruned from `th07.data/`.

This is a one-time conversion; the game writes only the text form.
"""

from __future__ import annotations

import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / '.tools/th07.archive'
TARGET = ROOT / 'assets/demo'
FORMAT = 'th07-replay/1'
STAGE_COUNT = 7
STAGE_PREFIX = 0x2c


class Bits:
    def __init__(self, data):
        self.data = data
        self.pos = 0
        self.mask = 0x80
        self.cur = 0

    def _fetch(self):
        if self.mask == 0x80:
            self.cur = self.data[self.pos] if self.pos < len(self.data) else 0
            self.pos += 1

    def flag(self):
        self._fetch()
        bit = 1 if (self.cur & self.mask) else 0
        self.mask >>= 1
        if self.mask == 0:
            self.mask = 0x80
        return bit

    def bits(self, count):
        value = 0
        for _ in range(count):
            self._fetch()
            value = (value << 1) | (1 if (self.cur & self.mask) else 0)
            self.mask >>= 1
            if self.mask == 0:
                self.mask = 0x80
        return value


def lzss_decompress(src, size):
    dictionary = bytearray(8192)
    head = 1
    out = bytearray()
    bits = Bits(src)

    def write(value):
        nonlocal head
        out.append(value)
        dictionary[head] = value
        head = (head + 1) & 0x1fff

    while True:
        if bits.flag():
            write(bits.bits(8))
        else:
            offset = bits.bits(13)
            if offset == 0:
                break
            length = bits.bits(4) + 2
            for i in range(length + 1):
                write(dictionary[(offset + i) & 0x1fff])
    return bytes(out)


def deobfuscate(raw):
    body = bytearray(raw)
    key = body[13]
    off = key
    for i in range(0x10, len(body)):
        body[i] = (body[i] - off) & 0xff
        off = (off + 7) & 0xff
    return bytes(body)


def fixed_string(raw):
    end = raw.find(b'\x00')
    if end < 0:
        end = len(raw)
    return raw[:end].decode('ascii', errors='replace')


def parse_config(raw):
    # Original layout: version, pad axes, 11 setting bytes (no resolution field -- that one
    # was added to the in-memory struct later), 13 padding bytes, opts.
    fields = struct.unpack_from('<i h h 11B 13s I', raw, 20)
    version, pad_x, pad_y = fields[0], fields[1], fields[2]
    (life, bombs, color16, music, sounds, diff, windowed, frameskip,
     quality, slow_mode, shot_slow) = fields[3:14]
    opts = fields[15]
    return {
        'version': version,
        'pad_axis_x': pad_x,
        'pad_axis_y': pad_y,
        'life_count': life,
        'bomb_count': bombs,
        'color_mode_16bit': color16,
        'music_mode': music,
        'play_sounds': sounds,
        'default_difficulty': diff,
        'windowed': windowed,
        'resolution': 1,
        'frameskip': frameskip,
        'effect_quality': quality,
        'slow_mode': slow_mode,
        'shot_slow': shot_slow,
        'opts': opts,
    }


def fmt_float(value):
    text = format(value, '.9g')
    if struct.unpack('<f', struct.pack('<f', float(text)))[0] != struct.unpack('<f', struct.pack('<f', value))[0]:
        raise SystemExit(f'float does not round-trip: {value!r}')
    return text


def parse_demo(path):
    body = deobfuscate(path.read_bytes())
    (_magic, _version, _pad, _csum, _rng1, _key, _pad2, _replay_size,
     compressed, size_without_header) = struct.unpack_from('<I H 2s i 2B 2s i i i', body, 0)
    stage_offsets = struct.unpack_from('<7I', body, 28)
    fps_offsets = struct.unpack_from('<7I', body, 56)
    payload = lzss_decompress(body[0x54:0x54 + compressed], size_without_header)
    data = payload[:0x94]
    replay = {
        'shot_type': data[2],
        'difficulty': data[3],
        'date': fixed_string(data[4:10]),
        'name': fixed_string(data[10:22]),
        'score': struct.unpack_from('<i', data, 24)[0],
        'slowdown_rate': struct.unpack_from('<f', data, 120)[0],
        'config': parse_config(data[28:84]),
        'stages': [],
    }
    stage_spans = []
    for i in range(STAGE_COUNT):
        if not stage_offsets[i]:
            continue
        stage_end = len(payload) + 0x54
        for j in range(i + 1, STAGE_COUNT):
            if stage_offsets[j]:
                stage_end = stage_offsets[j]
                break
        else:
            for j in range(STAGE_COUNT):
                if fps_offsets[j]:
                    stage_end = min(stage_end, fps_offsets[j])
                    break
        start = stage_offsets[i] - 0x54
        end = stage_end - 0x54
        stage_bytes = payload[start:end]
        frames = (len(stage_bytes) - STAGE_PREFIX) // 4
        prefix = stage_bytes[:STAGE_PREFIX]
        (score, point_items, cherry, cherry_max, cherry_plus, graze, extends,
         next_needed, rng_seed) = struct.unpack_from('<Iiiiiiiih', prefix, 0)
        (power, lives, bombs, rank, power_items, spells) = struct.unpack_from('<6B', prefix, 34)
        records = struct.unpack_from(f'<{frames * 2}H', stage_bytes, STAGE_PREFIX)
        stage_spans.append({
            'slot': i,
            'score': score,
            'point_items_collected_for_extend': point_items,
            'cherry': cherry,
            'cherry_max': cherry_max,
            'cherry_plus': cherry_plus,
            'graze_in_total': graze,
            'extends_from_point_items': extends,
            'next_needed_point_items_for_extend': next_needed,
            'rng_seed': rng_seed,
            'current_power': power,
            'lives_remaining': lives,
            'bombs_remaining': bombs,
            'rank': rank,
            'power_item_count_for_score': power_items,
            'spell_cards_captured': spells,
            'records': list(zip(records[0::2], records[1::2])),
            'fps': b'',
        })
    # FPS streams are addressed independently of the stage list.
    for i in range(STAGE_COUNT):
        if not fps_offsets[i]:
            continue
        end = len(payload) + 0x54
        for j in range(i + 1, STAGE_COUNT):
            if fps_offsets[j]:
                end = fps_offsets[j]
                break
        fps = payload[fps_offsets[i] - 0x54:end - 0x54]
        for stage in stage_spans:
            if stage['slot'] == i:
                stage['fps'] = fps
                break
    replay['stages'] = stage_spans
    return replay


def emit(name, replay):
    lines = [
        f'# TH07 replay, text form. Converted from {name}.',
        f'format = "{FORMAT}"',
        f'shot_type = {replay["shot_type"]}',
        f'difficulty = {replay["difficulty"]}',
        f'score = {replay["score"]}',
        f'slowdown_rate = {fmt_float(replay["slowdown_rate"])}',
        f'name = "{replay["name"]}"',
        f'date = "{replay["date"]}"',
        '',
        '[config]',
    ]
    for key, value in replay['config'].items():
        lines.append(f'{key} = {value}')
    for stage in replay['stages']:
        slot = stage['slot']
        lines.append('')
        lines.append('[[stage]]')
        lines.append(f'slot = {slot}')
        for key in (
            'score', 'point_items_collected_for_extend', 'cherry', 'cherry_max',
            'cherry_plus', 'graze_in_total', 'extends_from_point_items',
            'next_needed_point_items_for_extend', 'rng_seed', 'current_power',
            'lives_remaining', 'bombs_remaining', 'rank', 'power_item_count_for_score',
            'spell_cards_captured',
        ):
            lines.append(f'{key} = {stage[key]}')
        runs = []
        run_start = 0
        records = stage['records']
        for frame in range(1, len(records) + 1):
            if frame == len(records) or records[frame] != records[run_start]:
                runs.extend((frame - run_start, records[run_start][0], records[run_start][1]))
                run_start = frame
        lines.append('runs = [' + ', '.join(str(value) for value in runs) + ']')
        lines.append('fps = [' + ', '.join(str(byte) for byte in stage['fps']) + ']')
    return '\n'.join(lines) + '\n'


def main():
    TARGET.mkdir(parents=True, exist_ok=True)
    demos = sorted(ARCHIVE.glob('demorpy*.rpy'))
    if not demos:
        print(f'no demo replays in {ARCHIVE}')
        return 1
    for demo in demos:
        replay = parse_demo(demo)
        target = TARGET / demo.name
        target.write_text(emit(demo.name, replay), encoding='utf-8', newline='\n')
        frames = sum(len(stage['records']) for stage in replay['stages'])
        print(f'{demo.name}: {len(replay["stages"])} stage(s), {frames} frames -> {target.name}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
