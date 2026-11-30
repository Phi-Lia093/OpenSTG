"""Write a subroutine as a transcription of the binary, one line per instruction.

This replaces the earlier approach, which decided how control flow should be expressed in Lua -- a
`while` for a backwards jump, an `if` for a conditional, an `else` for the block a jump skips. That
is a rewrite of the program in another language, and it could not be made to agree with the
interpreter: the interpreter runs every instruction belonging to one clock value in one pass, while a
Lua structure decides for itself when to look at the clock. Every place it decided differently was a
behaviour change, and a Lua structure does not say which instruction is at which offset, so a
difference could not be traced back to an instruction.

What is written instead is what the binary has, in the order the binary has it:

    e:at(0)
    e:SET_ANM(0)
    e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
    e:at(60)
    e:SET_CLOCK(3)
    goto J244
    ::J268::
    e:SPAWN_PARTICLES(20, 2, -1)

A jump is Lua's own `goto`, to a label named after the instruction it targets, so the coroutine's
position is the program's position and no cursor exists on either side. A conditional jump is an
instruction like any other: the game evaluates it and moves the cursor if it holds, and when it does
not, execution simply continues to the next line.

Nothing is folded, merged, reordered, or skipped. A run of instructions sharing a time becomes one
`at` and then all of them, because that is what the binary has.
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'test'))

import ecl_to_lua_flow as binary

# Opcodes the transcription writes differently from the way it writes a plain call.
END = -1
JUMP = 2
DEC_JUMP = 3
SUB_RET = 42
SUB_CALL = 41
CONDITIONS = set(range(28, 40))


def label(offset: int) -> str:
    return f'J{offset}'


class Transcription:
    """One subroutine, written as the binary has it."""

    def __init__(self, instructions: list[dict], names: dict[int, str]):
        self.instructions = instructions
        self.names = names
        self.by_offset = {ins['offset']: index for index, ins in enumerate(instructions)}

        # Every offset a jump in this subroutine targets. Each one needs a label, whether or not it
        # is reached by a path the transcription writes out.
        self.targets: set[int] = set()
        for ins in instructions:
            if ins['opcode'] in CONDITIONS:
                self.targets.add(ins['offset'] + binary.as_int(ins['args'][3]))
            elif ins['opcode'] in (JUMP, DEC_JUMP):
                self.targets.add(ins['offset'] + binary.as_int(ins['args'][1]))

    def instruction_name(self, ins: dict) -> str:
        return self.names.get(ins['opcode'], f'OP{ins["opcode"]}')

    def call(self, ins: dict, arguments: str) -> str:
        """The line that performs one instruction.

        Most instructions run on every difficulty and are a plain method call. The rest carry a mask,
        and a mask cannot be part of a method's name -- `e:SET_ANM|8` is not Lua -- so those go
        through `op` with the mask as its first argument.

        The mask is part of the instruction and has to travel with it: the interpreter skips an
        instruction that has no bit for the difficulty being played, and without the mask a
        Lunatic-only instruction would run on Normal, which looks like a script that fires far too
        many bullets because it is doing exactly that.
        """
        name = self.instruction_name(ins)
        mask = ins.get('skip', 0xFF)
        if mask == 0xFF:
            return f'e:{name}({arguments})'
        inner = f'0x{mask:02x}, {name!r}'
        if arguments:
            inner += ', ' + arguments
        return f'e:op({inner})'

    def argument(self, ins: dict, index: int) -> str:
        return binary.argument_text(ins, index, self.names)

    def read_argument(self, ins: dict, index: int, is_float: bool = False) -> str:
        """An argument that is read, so a mask bit means a register on any position.

        A comparison of floats takes the same word as a float, so a literal among its arguments is
        written as the float it is. Writing the integer view would give the comparison a bit pattern
        to compare against, which is true where the game says false.
        """
        if ins['mask'] & (1 << index):
            return f'{{r = {binary.as_int(ins["args"][index])}}}'
        if is_float:
            return binary.as_float(ins['args'][index])
        return binary.argument_text(ins, index, self.names)

    def instructions_at(self, time: int) -> str:
        return f'      e:at({time})'

    def emit(self) -> tuple[list[str], bool]:
        """The subroutine's lines, and whether every jump target had an instruction to land on."""
        lines: list[str] = []
        resolved = True
        current_time = None

        for index, ins in enumerate(self.instructions):
            offset = ins['offset']
            opcode = ins['opcode']

            # A label sits before the instruction it names, so a jump to this offset lands on it.
            if offset in self.targets:
                lines.append(f'      ::{label(offset)}::')

            if opcode == END:
                # The terminator's time word is -1 so that nothing can match it; an `at` for it
                # would be a wait for a time that is not a time.
                lines.append('      e:END()')
                continue

            if ins['time'] != current_time:
                lines.append(self.instructions_at(ins['time']))
                current_time = ins['time']

            if opcode in CONDITIONS:
                # The game evaluates it; whether it held is the game's answer, and the jump it guards
                # is the `goto` the script was written with. The clock half is the instruction's
                # third argument, which a conditional jump sets when it is taken.
                #
                # Its first two arguments are read, not written -- a conditional jump has no
                # destination -- so a mask bit means a register to read on either of them. The plain
                # argument text would write the first one as a bare number, because for every other
                # instruction the first argument is a destination.
                #
                # Only those two are the comparison's operands. The third and fourth are the clock the
                # jump sets and the distance it moves, and they are integers however the comparison is
                # made: reading them as floats turned 0x148 into 2.1e-43, which is a clock of zero and
                # a distance of nothing.
                is_float = binary.CONDITIONS[opcode][1]
                arguments = ', '.join(
                    self.read_argument(ins, i, is_float and i < 2)
                    for i in range(len(ins['args'])))
                name = self.instruction_name(ins)
                lines.append('      ' + self.call(ins, arguments))
                lines.append('      if e:took_jump() then')
                lines.append(f'        e:setClock({binary.as_int(ins["args"][2])})')
                lines.append(f'        goto {label(offset + binary.as_int(ins["args"][3]))}')
                lines.append('      end')
                continue

            if opcode in (JUMP, DEC_JUMP):
                clock = binary.as_int(ins['args'][0])
                distance = binary.as_int(ins['args'][1])
                target = offset + distance

                if opcode == DEC_JUMP:
                    # The counter is the game's: `DEC_JUMP` decrements it and only moves when it is
                    # still above zero. What the script does is the same instruction, then the jump
                    # its answer asks for -- a jump carries both a destination and a clock, and the
                    # two are written together because a jump that moves without setting the clock
                    # leaves the next `at` already satisfied.
                    arguments = ', '.join(self.argument(ins, i)
                                          for i in range(len(ins['args'])))
                    lines.append(f'      e:DEC_JUMP({arguments})')
                    lines.append('      if e:took_jump() then')
                    lines.append(f'        e:setClock({clock})')
                    lines.append(f'        goto {label(target)}')
                    lines.append('      end')
                else:
                    # A jump is an instruction, and the binary records it like any other. The `goto`
                    # is what moves; this call is what reports it, so that the two sequences can be
                    # compared position by position.
                    arguments = ', '.join(str(binary.as_int(ins['args'][i]))
                                          for i in range(len(ins['args'])))
                    lines.append(f'      e:JUMP({arguments})')
                    lines.append(f'      e:setClock({clock})')
                    lines.append(f'      goto {label(target)}')

                if target not in self.by_offset:
                    resolved = False
                    lines.append(f'      -- +{offset}: the jump target +{target} is not an '
                                 f'instruction boundary')
                continue

            if opcode == SUB_RET:
                lines.append('      e:SUB_RET()')
                # What follows a return is reached from somewhere else, never from here.
                continue

            lines.append('      ' + self.call(
                ins, ', '.join(self.argument(ins, i) for i in range(len(ins['args'])))))

        return lines, resolved


def convert(instructions: list[dict], names: dict[int, str]) -> tuple[list[str], bool]:
    return Transcription(instructions, names).emit()


def main() -> int:
    path = Path(sys.argv[1])
    index = int(sys.argv[2])
    data = path.read_bytes()
    names = binary.opcode_names()
    lines, resolved = convert(binary.read_sub(data, index), names)
    print(f'return {{\n  [{index}] = function(e)')
    print('\n'.join(lines))
    print('  end,\n}')
    if not resolved:
        print('-- some jump targets were not instruction boundaries', file=sys.stderr)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
