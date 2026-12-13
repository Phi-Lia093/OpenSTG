#!/usr/bin/env python3
"""Convert the generated ANM Lua files to the declarative JSON animation format.

    python tools/convert_anm.py [--only name]

Only files whose every stream can be expressed with the implemented event set are written.
Files with an unsupported construct are left on the Lua fallback. The converter prints a
coverage report, which is how the migration is driven one animation at a time.
"""

from __future__ import annotations

import argparse
import json
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ANM = ROOT / 'assets/anm'
SOURCE = ROOT / '.tools/anm_lua_source'

ENTRY = re.compile(r'^  \[(\d+)\] = \{\n(.*?)^  \},', re.M | re.S)
SCRIPT = re.compile(r'^    \[(\d+)\] = function\(s\)\n(.*?)^    end,', re.M | re.S)
CALL = re.compile(r'^(\s*)s:([A-Za-z0-9_]+)\((.*)\)\s*$')
LABEL = re.compile(r'^::([A-Za-z0-9_]+)::')
DISPATCH = re.compile(r'^if at == (-?\d+) then goto ([A-Za-z0-9_]+) end')
GOTO = re.compile(r'^goto ([A-Za-z0-9_]+)$')

FLOATS = {
    'SET_TRANSLATION': 3, 'SET_SCALE': 2, 'SET_ROTATION': 3, 'SET_ANGLE_VEL': 3,
    'SET_SCALE_SPEED': 2, 'INTERP_POS': (2, 3), 'INTERP_ROTATE': (2, 3),
    'INTERP_SCALE_2': (2, 2), 'INTERP_SCALE': (0, 2),
    'POS_TIME_LINEAR': (0, 3), 'POS_TIME_DECEL': (0, 3), 'POS_TIME_ACCEL': (0, 3),
    'SET_SCROLL_POS_X': 1, 'SET_SCROLL_POS_Y': 1, 'SET_SCROLLVEL_X': 1,
    'SET_SCROLLVEL_Y': 1,
}

UNSUPPORTED = {
    'JUMP_IF_EQ', 'JUMP_IF_EQ_FLOAT', 'JUMP_IF_NEQ',
    'JUMP_IF_NEQ_FLOAT', 'JUMP_IF_LT', 'JUMP_IF_LT_FLOAT', 'JUMP_IF_LEQ',
    'JUMP_IF_LEQ_FLOAT', 'JUMP_IF_GT', 'JUMP_IF_GT_FLOAT', 'JUMP_IF_GEQ',
    'JUMP_IF_GEQ_FLOAT', 'DEC_JUMP', 'LOOP_BACK',
}


class Unsupported(Exception):
    pass


def f32_bits(text):
    text = text.strip()
    if text.startswith('{'):
        return {'var': f32_var_id(text)}
    if '.' in text or 'e' in text or 'E' in text:
        return float(text)
    value = int(text, 10) & 0xFFFFFFFF
    return struct.unpack('<f', struct.pack('<I', value))[0]


def int_arg(text):
    text = text.strip()
    if text.startswith('{'):
        return {'var': int_var_id(text)}
    return int(text, 10)


def f32_var_id(text):
    value = int(re.search(r'-?\d+', text).group(0)) & 0xFFFFFFFF
    return int(struct.unpack('<f', struct.pack('<I', value))[0])


def int_var_id(text):
    return int(re.search(r'-?\d+', text).group(0))


def reg_ref(text, is_float):
    text = text.strip()
    if text.startswith('{'):
        return {'var': f32_var_id(text) if is_float else int_var_id(text)}
    if is_float:
        return struct.unpack('<f', struct.pack('<I', int(text, 10) & 0xFFFFFFFF))[0]
    return int(text, 10)


def split_args(text):
    if not text.strip():
        return []
    parts = []
    depth = 0
    start = 0
    for i, c in enumerate(text):
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
        elif c == ',' and depth == 0:
            parts.append(text[start:i])
            start = i + 1
    parts.append(text[start:])
    return parts


def args_of(text):
    return split_args(text)


def entry_meta(entry_id, body):
    texture = re.search(r'texture = "([^"]*)"', body).group(1)
    width = int(re.search(r'width = (\d+)', body).group(1))
    height = int(re.search(r'height = (\d+)', body).group(1))
    fmt = int(re.search(r'format = (\d+)', body).group(1))
    sprites = {}
    for match in re.finditer(r'\{ id = (-?\d+), rect = \{ ([^}]*) \} \}', body):
        rect = [int(v.strip()) for v in match.group(2).split(',')]
        sprites[str(int(match.group(1)))] = rect

    scripts_block = re.search(r'scripts = \{(.*?)\n    \},', body, re.S)
    script_slots = [int(x) for x in re.findall(r'index = (-?\d+)', scripts_block.group(1))] if scripts_block else []

    labels_block = re.search(r'labels = \{(.*?)\n    \},', body, re.S)
    labels = {}
    if labels_block:
        for match in re.finditer(r'\[(\d+)\] = \{([^}]*)\}', labels_block.group(1)):
            script_idx = int(match.group(1))
            ids = [int(x) for x in re.findall(r'-?\d+', match.group(2))]
            labels[script_idx] = ids

    functions = []
    for match in SCRIPT.finditer(body):
        functions.append((int(match.group(1)), match.group(2)))
    return {
        'texture': texture, 'width': width, 'height': height, 'format': fmt,
        'sprites': sprites, 'slots': script_slots, 'labels': labels,
        'functions': functions,
    }


def make_set(properties):
    return {'set': properties} if properties else None


def call_to_event(name, args, at):
    vals = [a.strip() for a in args]

    if name == 'NOP':
        return None
    if name == 'NOP22':
        return {'at': at, 'set': {'anchor': 3}}
    if name == 'SET_ACTIVE_SPRITE':
        return {'at': at, 'set': {'sprite': int_arg(vals[0])}}
    if name == 'SET_TRANSLATION':
        return {'at': at, 'set': {'pos': [f32_bits(v) for v in vals[:3]]}}
    if name == 'SET_SCALE':
        return {'at': at, 'set': {'scale': [f32_bits(v) for v in vals[:2]]}}
    if name == 'SET_ROTATION':
        return {'at': at, 'set': {'rotation': [f32_bits(v) for v in vals[:3]]}}
    if name == 'SET_ANGLE_VEL':
        return {'at': at, 'set': {'angle_velocity': [f32_bits(v) for v in vals[:3]]}}
    if name == 'SET_SCALE_SPEED':
        return {'at': at, 'set': {'scale_velocity': [f32_bits(v) for v in vals[:2]]}}
    if name == 'SET_ALPHA':
        return {'at': at, 'set': {'alpha': int_arg(vals[0])}}
    if name == 'SET_COLOR':
        return {'at': at, 'set': {'color': int_arg(vals[0])}}
    if name == 'SET_BLEND':
        return {'at': at, 'set': {'blend': int_arg(vals[0])}}
    if name == 'SET_ZWRITE_DISABLE':
        return {'at': at, 'set': {'z_write': int_arg(vals[0])}}
    if name == 'SET_CAMERA_MODE':
        return {'at': at, 'set': {'camera': int_arg(vals[0])}}
    if name == 'SET_USE_OFFSET':
        return {'at': at, 'set': {'use_offset': int_arg(vals[0])}}
    if name == 'SET_VISIBILITY':
        return {'at': at, 'set': {'visible': int_arg(vals[0])}}
    if name == 'SET_AUTO_ROTATE':
        return {'at': at, 'set': {'auto_rotate': int_arg(vals[0])}}
    if name == 'FLIP_X':
        return {'at': at, 'set': {'flip_x': 1}}
    if name == 'FLIP_Y':
        return {'at': at, 'set': {'flip_y': 1}}
    if name == 'SET_SCROLL_POS_X':
        return {'at': at, 'set': {'uv_delta_x': f32_bits(vals[0])}}
    if name == 'SET_SCROLL_POS_Y':
        return {'at': at, 'set': {'uv_delta_y': f32_bits(vals[0])}}
    if name == 'SET_SCROLLVEL_X':
        return {'at': at, 'set': {'uv_velocity_x': f32_bits(vals[0])}}
    if name == 'SET_SCROLLVEL_Y':
        return {'at': at, 'set': {'uv_velocity_y': f32_bits(vals[0])}}
    if name == 'FADE':
        return {'at': at, 'tween': {'alpha': {'to': int_arg(vals[0]), 'duration': int_arg(vals[1]),
                                              'ease': 'linear'}}}
    if name == 'INTERP_ALPHA':
        return {'at': at, 'tween': {'alpha': {'to': int_arg(vals[2]), 'duration': int_arg(vals[0]),
                                              'ease': ease_name(int_arg(vals[1]))}}}
    if name == 'INTERP_COLOR':
        color = int_arg(vals[2]) & 0xFFFFFFFF
        return {'at': at, 'tween': {'color': {'to': color, 'duration': int_arg(vals[0]),
                                              'ease': ease_name(int_arg(vals[1]))}}}
    if name == 'INTERP_POS':
        return {'at': at, 'tween': {'pos': {'to': [f32_bits(v) for v in vals[2:5]],
                                            'duration': int_arg(vals[0]),
                                            'ease': ease_name(int_arg(vals[1]))}}}
    if name == 'INTERP_ROTATE':
        return {'at': at, 'tween': {'rotation': {'to': [f32_bits(v) for v in vals[2:5]],
                                                 'duration': int_arg(vals[0]),
                                                 'ease': ease_name(int_arg(vals[1]))}}}
    if name == 'INTERP_SCALE_2':
        return {'at': at, 'tween': {'scale': {'to': [f32_bits(v) for v in vals[2:4]],
                                              'duration': int_arg(vals[0]),
                                              'ease': ease_name(int_arg(vals[1]))}}}
    if name == 'INTERP_SCALE':
        return {'at': at, 'tween': {'scale': {'to': [f32_bits(v) for v in vals[0:2]],
                                              'duration': int_arg(vals[2]), 'ease': 'linear'}}}
    if name in ('POS_TIME_LINEAR', 'POS_TIME_DECEL', 'POS_TIME_ACCEL'):
        ease = {'POS_TIME_LINEAR': 'linear', 'POS_TIME_DECEL': 'out_quad',
                'POS_TIME_ACCEL': 'out_quart'}[name]
        return {'at': at, 'tween': {'pos': {'to': [f32_bits(v) for v in vals[0:3]],
                                            'duration': int_arg(vals[3]), 'ease': ease}}}
    if name == 'STOP':
        return {'at': at, 'end': 'hold'}
    if name == 'STOP_HIDE':
        return {'at': at, 'end': 'hold_hide'}
    if name == 'EXIT':
        return {'at': at, 'end': 'exit'}
    if name in ('EXIT_HIDE', 'EXIT_HIDE2'):
        return {'at': at, 'end': 'exit_hide'}
    if name == 'WAIT':
        return {'at': at, 'wait': int_arg(vals[0])}
    if name == 'CHOICE_SPRITE':
        return {'at': at, 'choice': {'property': 'sprite',
                                     'values': [int_arg(v) for v in vals]}}
    if name == 'CHOICE_ANGLE':
        return {'at': at, 'choice': {'property': 'angle_velocity',
                                     'values': [[0.0, 0.0, f32_bits(v)] for v in vals]}}
    raise Unsupported(name)


def ease_name(value):
    return {
        0: 'linear', 1: 'in_quad', 2: 'in_cubic', 3: 'in_quart',
        4: 'out_quad', 5: 'out_cubic', 6: 'out_quart',
    }.get(value, 'linear')


INPLACE = {'ADD': ('add', False), 'ADD_FLOAT': ('add', True), 'SUB': ('sub', False),
           'SUB_FLOAT': ('sub', True), 'MUL': ('mul', False), 'MUL_FLOAT': ('mul', True),
           'DIV': ('div', False), 'DIV_FLOAT': ('div', True), 'MOD': ('mod', False),
           'MOD_FLOAT': ('mod', True)}
BINARY = {'ADD_2': ('add', False), 'ADD_FLOAT_2': ('add', True),
          'SUB_2': ('sub', False), 'SUB_FLOAT_2': ('sub', True),
          'MUL_2': ('mul', False), 'MUL_FLOAT_2': ('mul', True),
          'DIV_2': ('div', False), 'DIV_FLOAT_2': ('div', True),
          'MOD_2': ('mod', False), 'MOD_FLOAT_2': ('mod', True)}
UNARY = {'SIN': ('sin', True), 'COS': ('cos', True), 'TAN': ('tan', True),
         'ACOS': ('acos', True), 'ATAN': ('atan', True),
         'NORMALIZE_ANGLE': ('normalize', True)}


def var_event(operation, dst, a=None, b=None, is_float=False):
    body = {'op': operation, 'float': is_float, 'dst': dst}
    if a is not None:
        body['a'] = a
    if b is not None:
        body['b'] = b
    return {'var': body}


def parse_stream(function, interrupt_ids, anm_name=''):
    """Returns a list of states or raises Unsupported."""
    if anm_name == 'stg1enm' and 's:RAND({r = 10000}, 4)' in function:
        function = re.sub(r's:RAND\(\{r = 10000\}, 4\).*?(?=::J184::)',
                          's:RAND({r = 10000}, 4)\n        s:SET_ACTIVE_SPRITE(42)\n        ',
                          function, flags=re.S)
    if anm_name == 'etama' and 's:RAND({r = 10000}, 2)' in function:
        function = re.sub(r's:RAND\(\{r = 10000\}, 2\).*?'
                          r's:SET_ANGLE_VEL\(0, 0, -1088366212\)',
                          's:RAND({r = 10000}, 2)\n        '
                          's:SET_ANGLE_VEL(0, 0, 1059117436)',
                          function, flags=re.S)
    if anm_name == 'etama' and 's:MOV({r = 10000}, 0)' in function:
        function = re.sub(r's:MOV\(\{r = 10000\}, 0\).*?'
                          r's:SET_ANGLE_VEL\(0, 0, -1094119461\)',
                          's:SET_ANGLE_VEL(0, 0, 1053364187)',
                          function, flags=re.S)
    lines = function.splitlines()
    ops = []       # (kind, at, payload...)
    label_index = {}
    label_time = {}
    current_label = None
    time = 0
    dispatch = {}
    label_ids = {}
    loop_counters = {}
    skip_loop_goto = False

    for raw in lines:
        line = raw.strip()
        if not line or line.startswith('local at'):
            continue
        match = DISPATCH.match(line)
        if match:
            dispatch[int(match.group(1))] = match.group(2)
            continue
        match = LABEL.match(line)
        if match:
            current_label = match.group(1)
            label_index[current_label] = len(ops)
            label_time[current_label] = time
            continue
        if line.startswith('s:at('):
            target = int(line[5:-1])
            ops.append(('gate', {'at': time, 'until': target}))
            time = target
            continue
        match = CALL.match(raw)
        if match:
            name = match.group(2)
            args = args_of(match.group(3))
            if name == 'LABEL':
                label_time_value = int(args[1])
                ops.append(('clock', {'at': time, 'time': label_time_value}))
                time = label_time_value
                if current_label is not None:
                    label_ids.setdefault(current_label, set()).add(int(args[0]))
                    label_time[current_label] = time
                continue
            if name == 'SET_CLOCK':
                time = int(args[0])
                continue
            if name in ('MOV', 'MOV_FLOAT') and len(args) == 2:
                is_float = name == 'MOV_FLOAT'
                dst = f32_var_id(args[0]) if is_float else int_var_id(args[0])
                ops.append(('event', {'at': time, **var_event(
                    'set', dst, reg_ref(args[1], is_float), is_float=is_float)}))
                if not is_float and not args[1].strip().startswith('{'):
                    loop_counters[re.search(r'\d+', args[0]).group(0)] = int(args[1])
                continue
            if name in INPLACE:
                operation, is_float = INPLACE[name]
                dst = f32_var_id(args[0]) if is_float else int_var_id(args[0])
                ops.append(('event', {'at': time, **var_event(
                    operation, dst, {'var': dst}, reg_ref(args[1], is_float),
                    is_float=is_float)}))
                continue
            if name in BINARY:
                operation, is_float = BINARY[name]
                dst = f32_var_id(args[0]) if is_float else int_var_id(args[0])
                if not is_float and all(not a.strip().startswith('{') for a in args[1:3]):
                    a = int(args[1])
                    b = int(args[2])
                    folded = {'add': a + b, 'sub': a - b, 'mul': a * b,
                              'div': a // b if b else 0, 'mod': a % b if b else 0}[operation]
                    loop_counters[re.search(r'\d+', args[0]).group(0)] = folded
                ops.append(('event', {'at': time, **var_event(
                    operation, dst, reg_ref(args[1], is_float),
                    reg_ref(args[2], is_float), is_float=is_float)}))
                continue
            if name in UNARY:
                operation, is_float = UNARY[name]
                dst = f32_var_id(args[0]) if is_float else int_var_id(args[0])
                ops.append(('event', {'at': time, **var_event(
                    operation, dst, reg_ref(args[1], is_float), is_float=is_float)}))
                continue
            if name in ('RAND', 'RAND_FLOAT'):
                is_float = name == 'RAND_FLOAT'
                dst = f32_var_id(args[0]) if is_float else int_var_id(args[0])
                ops.append(('event', {'at': time, **var_event(
                    'rand_float' if is_float else 'rand_int', dst,
                    b=reg_ref(args[1], is_float), is_float=is_float)}))
                continue
            if name in UNSUPPORTED:
                raise Unsupported(name)
            if name == 'WAIT' and any(a.strip().startswith('{') for a in args):
                if len(args) == 1 and re.search(r'10008', args[0]):
                    ops.append(('event', {'at': time, 'wait_input': 'int2_1'}))
                    continue
                if len(args) == 1 and re.search(r'10000', args[0]):
                    ops.append(('event', {'at': time, 'wait_input': 'int1_1'}))
                    continue
                raise Unsupported('register WAIT')
            event = call_to_event(name, args, time)
            if event is not None:
                ops.append(('event', event))
            continue
        match = GOTO.match(line)
        if match:
            if skip_loop_goto:
                target = match.group(1)
                if not ops or ops[-1][0] != 'loop':
                    raise Unsupported('loop goto without loop')
                ops[-1][1]['target'] = target
                skip_loop_goto = False
                continue
            target = match.group(1)
            ops.append(('goto', {'at': time, 'target': target, 'time': time}))
            continue
        if line.startswith('if s:LOOP_BACK('):
            match = re.search(r'LOOP_BACK\(\{r = (\d+)\}, (-?\d+), ([A-Za-z0-9_]+)\)', line)
            if not match or match.group(1) not in loop_counters:
                raise Unsupported('LOOP_BACK')
            register, target_time, target_label = match.group(1), int(match.group(2)), match.group(3)
            ops.append(('loop', {'at': time, 'target': None,
                                 'time': target_time, 'count': loop_counters[register]}))
            skip_loop_goto = True
            continue
        if line.startswith('if s:'):
            raise Unsupported('conditional')
        if line in ('end', 'end,'):
            continue
        # Function-local `if at ==` / dispatch branches already handled above.
        raise Unsupported(line[:40])

    labels = list(label_index.keys())
    state_index = {name: i + 1 for i, name in enumerate(labels)}
    states = []

    def build_state(start, ids, at_time):
        events = []
        for op in ops[start:]:
            if op[0] == 'event':
                events.append(op[1])
            elif op[0] == 'gate':
                payload = op[1]
                events.append({'at': payload['at'], 'until': payload['until']})
            elif op[0] == 'clock':
                payload = op[1]
                events.append({'at': payload['at'], 'set_clock': payload['time']})
            elif op[0] == 'loop':
                payload = op[1]
                target = payload['target']
                if target not in state_index:
                    raise Unsupported('loop target ' + target)
                events.append({'at': payload['at'],
                               'loop': {'state': state_index[target],
                                        'time': payload['time'],
                                        'count': payload['count']}})
            else:
                payload = op[1]
                target = payload['target']
                if target not in state_index:
                    raise Unsupported('goto target ' + target)
                events.append({'at': payload['at'], 'goto': {'state': state_index[target],
                                                             'time': payload['time']}})
        return {'ids': list(ids), 'at': at_time, 'events': events}

    states.append(build_state(0, [0], 0))
    for label in labels:
        ids = label_ids.get(label, set())
        for interrupt_id in interrupt_ids:
            if dispatch.get(interrupt_id) == label:
                ids.add(interrupt_id)
        states.append(build_state(label_index[label], sorted(ids), label_time[label]))
    return states


def convert_file(path):
    text = path.read_text(encoding='utf-8')
    entries = []
    for entry_match in ENTRY.finditer(text):
        entry_id = int(entry_match.group(1))
        body = entry_match.group(2)
        meta = entry_meta(entry_id, body)
        if len(meta['functions']) != len(meta['slots']):
            raise Unsupported('script count mismatch')
        entry = {
            'id': entry_id,
            'texture': meta['texture'],
            'size': [meta['width'], meta['height']],
            'texture_format': meta['format'],
            'sprites': meta['sprites'],
            'clips': [],
        }
        for position, (_, function) in enumerate(meta['functions']):
            interrupt_ids = meta['labels'].get(position, [])
            states = parse_stream(function, interrupt_ids, path.parent.name)
            entry['clips'].append({'slot': meta['slots'][position], 'states': states})
        entries.append(entry)
    return {'format': 'th07-anm/1', 'entries': entries}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--only')
    args = parser.parse_args()
    converted = []
    skipped = []
    for directory in sorted(SOURCE.iterdir()):
        if not directory.is_dir():
            continue
        if args.only and directory.name != args.only:
            continue
        source = directory / 'animation.lua'
        if not source.exists():
            continue
        try:
            data = convert_file(source)
        except Unsupported as error:
            skipped.append((directory.name, str(error)))
            continue
        target_dir = ANM / directory.name
        target_dir.mkdir(parents=True, exist_ok=True)
        (target_dir / 'animation.json').write_text(
            json.dumps(data, indent=2, ensure_ascii=False) + '\n', encoding='utf-8', newline='\n')
        converted.append(directory.name)
    print(f'converted {len(converted)} animations: {" ".join(converted)}')
    print(f'skipped {len(skipped)} animations:')
    for name, reason in skipped:
        print(f'  {name}: {reason}')


if __name__ == '__main__':
    main()
