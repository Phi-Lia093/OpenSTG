"""Turn an ECL subroutine into Lua, expressing its jumps as Lua control flow.

ECL moves a cursor: a jump sets the script clock and moves the cursor, and the interpreter carries
on immediately. Lua has no cursor to move -- a coroutine suspends and resumes where it left off, and
there is no way to make it continue somewhere else. So a jump has to become a construct:

  * A jump backwards, with a counter, is a loop. `DEC_JUMP` counts a register down and goes back
    until it reaches zero, which is a `for` over the count.
  * A jump backwards with no counter is a loop that does not end.
  * A jump forwards is the end of a conditional branch, which is an `if`.

The one thing that does not translate is a loop whose body has more than one way out, or a jump
into the middle of another loop's body. Those are reported rather than converted: a wrong guess
about control flow produces a script that runs and does something plausible, which is the worst
possible outcome to debug.

    python test/ecl_to_lua_flow.py build/run/th07.data/ecldata1.ecl 1
"""

from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

END = -1
JUMP = 2
DEC_JUMP = 3
# A return ends the subroutine it is in, like END does -- but it is reached from a call rather than
# from the top of a script.
SUB_RET = 42

# Arguments read as floats, by opcode. The interpreter decides this per instruction and the word
# has to be written so a reader can tell which it is.
FLOAT_ARG_COUNT = {
    5: 3,    # SET_FLOAT: register, value -- but the value is a float
    19: 3,   # ADD_FLOAT
    20: 3,   # SUB_FLOAT
    54: 4,   # MOVE_DIR_TIME: duration, angle register, angle, speed (and accel)
    64: 8,   # SPAWN_BULLET_PATTERN_SPREAD_AIMED: sprite, counts, speeds, angles, delay
    101: 3,  # SET_HITBOX_SIZE
    140: 4,  # SET_GLOBAL_EFFECT_COLOR_MUL
}

# Which arguments of an opcode are floats, when they are not a leading run.
FLOAT_INDICES = {
    64: {3, 4, 5, 6},
}

# How many of the leading arguments of each of those are floats.
FLOAT_FROM = {
    5: 1,
    19: 1,
    20: 1,
    54: 2,   # the duration and the angle register are integers
    101: 0,
    140: 0,
}

# Instructions whose first argument is a register that gets written, so the mask bit that marks a
# register says which argument to name rather than which to read.
REGISTER_FIRST = {4, 5, 19, 20}

# The conditional jumps: two values compared, then a clock and a distance. In the binary the jump
# happens when the condition holds, so the instructions it skips are the ones that run when it does
# not -- an `if` around them reads the other way round.
#
# The comparison, and whether it reads the two arguments as ints or as floats.
CONDITIONS = {
    28: ('==', False),   # JUMP_IF_EQ
    29: ('==', True),    # JUMP_IF_EQ_FLOAT
    30: ('~=', False),   # JUMP_IF_NEQ
    31: ('~=', True),    # JUMP_IF_NEQ_FLOAT
    32: ('<', False),    # JUMP_IF_LT
    33: ('<', True),     # JUMP_IF_LT_FLOAT
    34: ('<=', False),   # JUMP_IF_LEQ
    35: ('<=', True),    # JUMP_IF_LEQ_FLOAT
    36: ('>', False),    # JUMP_IF_GT
    37: ('>', True),     # JUMP_IF_GT_FLOAT
    38: ('>=', False),   # JUMP_IF_GEQ
    39: ('>=', True),    # JUMP_IF_GEQ_FLOAT
}

# The inverse of each comparison, which is what the skipped block runs under.
INVERSE = {'==': '~=', '~=': '==', '<': '>=', '<=': '>', '>': '<=', '>=': '<'}


def opcode_names() -> dict[int, str]:
    header = (ROOT / 'src/script/EclManager.hpp').read_text(encoding='utf-8')
    block = header[header.find('enum EclOpcode'):]
    block = block[:block.find('};')]
    names = {}
    value = 0
    for match in re.finditer(r'^\s*(ECL_\w+)\s*(?:=\s*(-?\d+))?\s*,', block, re.M):
        if match.group(2) is not None:
            value = int(match.group(2))
        names[value] = match.group(1)[4:]
        value += 1
    return names


def read_sub(data: bytes, index: int) -> list[dict]:
    sub_count = struct.unpack_from('<h', data, 0)[0]
    offsets = struct.unpack_from(f'<{sub_count}I', data, 0x44)
    start = offsets[index]
    later = sorted(o for o in offsets if o > start)
    end = later[0] if later else len(data)

    instructions = []
    pos = start
    while pos + 12 <= end:
        time, opcode, size, _u, skip, mask = struct.unpack_from('<IhhBBH', data, pos)
        if size < 12:
            break
        count = (size - 12) // 4
        words = list(struct.unpack_from(f'<{count}I', data, pos + 12)) if count else []
        instructions.append({'offset': pos - start, 'time': time, 'opcode': opcode,
                             'size': size, 'mask': mask, 'skip': skip, 'args': words})
        pos += size
        if opcode == END:
            break
    return instructions


def as_int(word: int) -> int:
    return struct.unpack('<i', struct.pack('<I', word))[0]


def as_float(word: int) -> str:
    value = struct.unpack('<f', struct.pack('<I', word))[0]
    text = repr(value)
    if '.' not in text and 'e' not in text and 'inf' not in text and 'nan' not in text:
        text += '.0'
    return text


def argument_text(ins: dict, index: int, names: dict[int, str]) -> str:
    opcode = ins['opcode']
    word = ins['args'][index]

    if index in FLOAT_INDICES.get(opcode, ()):
        is_float = True
    else:
        is_float = (opcode in FLOAT_ARG_COUNT and index >= FLOAT_FROM.get(opcode, 99))

    if ins['mask'] & (1 << index):
        # A register reference. The first argument of the instructions that write is the register
        # being written -- a destination, named plainly. Every other argument that carries the bit
        # is a register being read, and has to be dereferenced, so it is marked as such.
        #
        # Which view of the word holds the number depends on the instruction. `GetVarValue` takes
        # `args[argIdx].i` for an int instruction and `GetFloatVarValue` takes `args[argIdx].f` for
        # a float one -- the same word, read as the type the instruction works in. Taking the int
        # view of a float instruction's register reads a bit pattern: 10018 stored as a float is
        # 0x461c8800, which as an integer is 1176274944, and a look-up for that finds nothing.
        number = as_int(word)
        if index == 0:
            # A destination, and marked as one. Writing it plainly would be indistinguishable from a
            # literal at the other end: the game decides whether an argument names a register from
            # the instruction's mask, and the mask is rebuilt from what the script passes -- so a
            # bare number is a literal and the register is never touched.
            return f'{{w = {number}}}'
        return f'{{r = {number}}}'
    if is_float:
        return as_float(word)
    return str(as_int(word))


def read_argument(ins: dict, index: int) -> str:
    """An argument read rather than written: a register among them is dereferenced."""
    if ins['mask'] & (1 << index):
        return f'{{r = {as_int(ins["args"][index])}}}'
    return argument_text(ins, index, {})


class Converter:
    def __init__(self, instructions: list[dict], names: dict[int, str]):
        self.instructions = instructions
        self.names = names
        self.by_offset = {ins['offset']: i for i, ins in enumerate(instructions)}
        # Loops are found before anything is written, because a loop's body has to be emitted once
        # and the instructions inside it must not also be emitted where they sit.
        self.loops = self.find_loops()
        self.consumed = set()
        # How many instructions have been written, which is what a runaway expansion grows. It is
        # bounded rather than the memory being allowed to run out.
        self.emitted = 0
        # Ranges a forward jump passes over, for the report at the end.
        self.skipped = []

    def jump_target(self, ins: dict) -> int:
        if ins['opcode'] == JUMP:
            return ins['offset'] + as_int(ins['args'][1])
        return ins['offset'] + as_int(ins['args'][1])

    def find_loops(self) -> dict[int, dict]:
        """Backwards jumps, keyed by the offset they jump to."""
        loops = {}
        for ins in self.instructions:
            if ins['opcode'] not in (JUMP, DEC_JUMP):
                continue
            target = self.jump_target(ins)
            if target > ins['offset']:
                continue
            if target not in self.by_offset:
                continue
            loops.setdefault(target, []).append(ins)
        return loops

    def emit(self) -> list[str]:
        lines = []
        index = 0
        count = len(self.instructions)
        # The time the emitted code is currently at. A run of instructions sharing a time is one
        # `at` followed by all of them, the same way the binary has a run of same-time
        # instructions after a single clock value.
        current_time = None

        while index < count:
            ins = self.instructions[index]
            offset = ins['offset']

            if ins['opcode'] in CONDITIONS:
                condition_lines, next_index = self.emit_condition(ins, index)
                lines.extend(condition_lines)
                current_time = None
                index = next_index
                continue

            if offset in self.loops:
                jumps = self.loops[offset]
                if len(jumps) > 1:
                    lines.append(f'      -- WARNING: {len(jumps)} jumps land on +{offset}; '
                                 f'only the first is turned into a loop')
                jump = jumps[0]
                end_index = self.by_offset[jump['offset']]
                lines.extend(self.emit_loop(jump, index, end_index))
                # A loop's jump sets the clock, so the code after it starts from that clock.
                current_time = as_int(jump['args'][0])
                index = end_index + 1
                continue

            if ins['opcode'] in (JUMP, DEC_JUMP):
                if current_time != ins['time']:
                    lines.append(f'      e:at({ins["time"]})')
                    current_time = ins['time']

                target = self.jump_target(ins)
                clock = as_int(ins['args'][0])
                if target not in self.by_offset:
                    lines.append(f'      -- UNRESOLVED jump at +{offset} to +{target}: the target '
                                 f'is not an instruction boundary')
                    index += 1
                    continue

                # A forward jump skips whatever sits between here and its target. What it skips is
                # dropped from the output -- the script cannot reach it by this path, and Lua has
                # no way to have it present but passed over.
                skipped_start = offset
                skipped_end = target
                lines.append(f'      -- jump +{offset} -> +{target}, clock {clock}: skips '
                             f'+{skipped_start}..+{skipped_end}')
                lines.append(f'      e:at({clock})')
                self.skipped.append((skipped_start, skipped_end))
                current_time = clock
                index = self.by_offset[target]
                continue

            if current_time != ins['time'] and ins['opcode'] != END:
                lines.append(f'      e:at({ins["time"]})')
                current_time = ins['time']

            if ins['opcode'] == END:
                # The terminator carries no time of its own -- its time word is set to -1 so that
                # nothing in the script can match it. Emitting an `at` for it would be a wait for
                # a time that is not a time.
                lines.append('      e:END()')
                index += 1
                continue

            lines.append(self.emit_instruction(ins))
            index += 1

            # A return ends the subroutine: what follows it in the file is reached from somewhere
            # else, never from here. Writing it would run it inside the call, which is the one
            # place it does not belong.
            if ins['opcode'] == SUB_RET:
                lines.append('      return')
                break

        return [line for line in lines if line]

    def condition_end_index(self, ins: dict) -> int:
        """The index of the instruction a conditional jump lands on."""
        target = ins['offset'] + as_int(ins['args'][3])
        return self.by_offset.get(target, len(self.instructions))

    def emit_condition(self, ins: dict, index: int, depth: int = 0) -> list[str]:
        """A conditional jump and the block it skips, as an `if`.

        The jump happens when the comparison holds, so the block between here and the target runs
        when it does *not*: that is the condition the `if` carries, inverted.

        A jump whose target is behind it cannot be written this way -- the block would have to wrap
        around the earlier code -- and is reported instead.

        `depth` bounds the descent, and a budget bounds the whole subroutine. A condition whose
        block contains a condition that jumps back to the first is a cycle rather than a nesting:
        each level doubles the work, so a limit on depth alone still lets one subroutine expand to
        hundreds of megabytes before the limit is reached. The budget is what stops that, and it is
        counted in instructions emitted rather than in bytes because that is what grows.
        """
        if depth > 8 or self.emitted > 20000:
            raise RecursionError(
                f'condition nesting at +{ins["offset"]} does not terminate '
                f'(depth {depth}, {self.emitted} instructions so far)')
        compare, is_float = CONDITIONS[ins['opcode']]
        target = ins['offset'] + as_int(ins['args'][3])

        if target <= ins['offset']:
            return [f'      -- UNRESOLVED conditional jump at +{ins["offset"]} to +{target}: '
                    f'the target is behind it, which an `if` cannot express'], index + 1

        if target not in self.by_offset:
            return [f'      -- UNRESOLVED conditional jump at +{ins["offset"]} to +{target}: '
                    f'the target is not an instruction boundary'], index + 1

        # Both arguments of a comparison are read, so a register among them is dereferenced -- the
        # instruction compares the values the script holds, not the numbers that name them. The
        # plain form argument_text gives names the first register as a destination, which is right
        # for the instructions that write and wrong here.
        left = read_argument(ins, 0)
        right = read_argument(ins, 1)
        # What the block runs under is the opposite of the comparison.
        test = INVERSE[compare]

        # The clock the jump sets is the clock the block after it runs at.
        clock = as_int(ins['args'][2])

        first = self.by_offset[target]
        body = self.instructions[index + 1:first]

        lines = [f'      -- condition +{ins["offset"]}: jumps to +{target} when {left} {compare} '
                 f'{right}, so this block runs otherwise']
        # The condition is an instruction with a time of its own, and it is reached at that time --
        # a chain of conditions at 120, 240 and 360 has to wait between them, and the recorded line
        # for each carries the time it ran at.
        lines.append(f'      e:at({ins["time"]})')
        opcode_name = self.names.get(ins['opcode'], f'OP{ins["opcode"]}')
        # The last two words are the time the jump sets and where it goes. Neither decides this
        # comparison, but the original writes them down and the two sides are compared line by
        # line, so they are passed through to be recorded.
        trailing = ', '.join(str(as_int(ins['args'][index]))
                             for index in range(2, len(ins['args'])))
        trailing = f', {trailing}' if trailing else ''
        # Whether the comparison is of floats decides which of the two register tables is read --
        # an int and a float can share a number, and reading the wrong one compares a bit pattern
        # against a value. It is a property of the opcode, and the opcode is what says it.
        lines.append(f'      if e:compare({left}, "{test}", {right}, "{opcode_name}", '
                     f'{"true" if is_float else "false"}{trailing}) then')

        # The block runs when the jump does not, so it starts at the time of its own first
        # instruction -- not at the clock the jump would have set. The jump's clock only takes
        # effect on the path that skips this block, and that path is described after it.
        previous_time = None
        else_at = None
        for position, item in enumerate(body):
            if item['opcode'] in (JUMP, DEC_JUMP):
                if item['offset'] in self.loops:
                    break
                # A separate name: `target` above is the condition's own destination, and
                # overwriting it here made the else branch start where the block's jump landed
                # instead of where the condition did -- which is the same place, so the branch came
                # out empty.
                jump_to = item['offset'] + as_int(item['args'][1])
                if jump_to > item['offset']:
                    # A forward jump inside the block is the middle of an if/else: what follows it
                    # up to its target runs on the other path, and what follows the target runs on
                    # both. That is exactly the shape of `else`.
                    else_at = (position, jump_to)
                    break
                break
            if item['time'] != previous_time:
                lines.append(f'        e:at({item["time"]})')
                previous_time = item['time']
            lines.append('  ' + self.emit_instruction(item))

        if else_at is not None:
            position, join_offset = else_at
            # The else branch is what sits between the condition's target and where the block's
            # jump lands: the path that skips the block runs it, and it is the other half of the
            # if/else. What lies past the jump's target is run by both paths, so it is not part of
            # either and is written after the whole thing.
            else_first = self.by_offset[target]
            else_end = self.by_offset.get(join_offset, len(self.instructions))
            else_body = self.instructions[else_first:else_end]
            # The jump that ended the block still ran, and the trace has a line for it: it is the
            # last instruction of the then-path, and it is what sends that path past the else.
            jump_instruction = body[position]
            jump_name = self.names.get(jump_instruction['opcode'], 'JUMP')
            jump_args = ', '.join(read_argument(jump_instruction, index)
                                  for index in range(len(jump_instruction['args'])))
            lines.append(f'        e:jumped("{jump_name}", {jump_instruction["time"]}, '
                         f'{jump_args})')
            lines.append(f'      else')
            # The else is the path the jump took, so its first instruction is at the clock the
            # jump set; `else_time` starts empty so that instruction's own `at` is written.
            else_time = None
            position_index = else_first
            while position_index < else_end:
                item = self.instructions[position_index]
                if item['opcode'] in (JUMP, DEC_JUMP):
                    break
                if item['opcode'] in CONDITIONS:
                    # A condition inside the else is written the same way as one outside, and it
                    # consumes the instructions it guards.
                    inner_lines, next_index = self.emit_condition(item, position_index, depth + 1)
                    lines.extend('    ' + line for line in inner_lines)
                    position_index = next_index
                    else_time = None
                    continue
                if item['time'] != else_time:
                    lines.append(f'        e:at({item["time"]})')
                    else_time = item['time']
                lines.append('  ' + self.emit_instruction(item))
                position_index += 1
            lines.append('      end')
            return [line for line in lines if line], else_end

        lines.append('      end')

        # After the block, the clock is the jump's, for the path that skipped it.
        lines.append(f'      e:at({clock})')
        return [line for line in lines if line], first

    def emit_instruction(self, ins: dict) -> str:
        # Counted against the subroutine's budget, which is what stops an expansion that never ends.
        self.emitted += 1
        name = self.names.get(ins['opcode'], f'OP{ins["opcode"]}')
        args = [argument_text(ins, i, self.names) for i in range(len(ins['args']))]
        # A line that exists on some difficulties only.
        #
        # The game records every instruction it reaches, including the ones it then skips for the
        # difficulty -- the trace line is written before the test. So the instruction is reported
        # either way; the difficulty decides only whether it takes effect, which is what the
        # runner's `only` wrapper does.
        skip = ins.get('skip', 255)
        if skip != 255:
            arguments = ', '.join(args)
            return f'      e:only({skip})' + f'.{name}({arguments})'
        return f'      e:{name}({", ".join(args)})'

    def emit_loop(self, jump: dict, start_index: int, end_index: int) -> list[str]:
        """A loop from `start_index` up to and including the jump at `end_index`."""
        body = self.instructions[start_index:end_index]
        clock = as_int(jump['args'][0])
        target = self.jump_target(jump)

        lines = []
        lines.append(f'      -- loop +{target}..+{jump["offset"]}: jumps back with clock {clock}')

        if jump['opcode'] == DEC_JUMP:
            counter = jump['args'][2]
            register = as_int(counter)
            # The body runs before the count is tested, so it runs at least once whatever the
            # register held. A `for` of zero passes would skip it -- and a script whose counter was
            # never set, which is every script entered on its own rather than by its caller, would
            # then do nothing at all where the game does one pass. `repeat` says what the binary
            # says: run, decrement, and go round again while the count is still positive.
            lines.append(f'      repeat')
            lines.append(f'        -- the count is taken after the body runs, as the jump does')
            decrement = True
        else:
            # A loop with no exit never returns to the runner, and the runner is what advances the
            # clock -- so the clock would never move and the loop would spin forever inside one
            # call. `tick` is a point where it always gives up its turn.
            lines.append(f'      while true do')
            lines.append(f'        e:tick()')
            decrement = False

        # The body, minus the instructions that belong to the loop's own bookkeeping.
        #
        # Every pass starts at the clock the jump sets, so the wait is written at the top of the
        # body even when the first instruction is already at that clock: by the second pass the
        # clock has moved on, and a body that only waited when its first instruction's time
        # differed from the loop's would carry on from the last time it reached instead.
        lines.append(f'        e:setClock({clock})')
        body_time = clock
        for item in body:
            if item['opcode'] in (JUMP, DEC_JUMP):
                continue
            if item['time'] != body_time:
                lines.append(f'        e:at({item["time"]})')
                body_time = item['time']
            lines.append('  ' + self.emit_instruction(item))

        # The jump itself still happens, once per pass, and is still an instruction the game runs
        # and the trace records. A loop written by hand would not need this; a conversion that is
        # compared instruction for instruction does.
        jump_name = self.names.get(jump['opcode'], 'JUMP')
        jump_args = ', '.join(read_argument(jump, index) for index in range(len(jump['args'])))
        lines.append(f'        e:jumped("{jump_name}", {jump["time"]}, {jump_args})')
        if decrement:
            # The decrement belongs to the jump, so it happens after the body and before the test --
            # which is the order the binary has.
            lines.append(f'        e:setIntRegister({register}, e:intRegister({register}) - 1)')
            lines.append(f'      until e:intRegister({register}) <= 0')
        else:
            lines.append(f'      end')
        return lines


def main() -> int:
    path = Path(sys.argv[1])
    index = int(sys.argv[2])
    data = path.read_bytes()

    names = opcode_names()
    instructions = read_sub(data, index)
    converter = Converter(instructions, names)

    print(f'-- {path.name} sub {index}: {len(instructions)} instructions')
    print(f'-- from test/ecl_to_lua_flow.py; jumps are expressed as Lua loops')
    print()
    print('return {')
    print(f'  [{index}] = function(e)')
    for line in converter.emit():
        print(line)
    print('  end,')
    print('}')

    if converter.skipped:
        print()
        print('-- skipped ranges, which the script cannot reach by any path:')
        for start, end in converter.skipped:
            print(f'--   +{start}..+{end}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
