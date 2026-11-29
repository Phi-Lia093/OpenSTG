# assets

Content the project owns, committed to the repository and read in preference to the game's
original data.

The asset store tries `assets/` before `th07.data/` for every name, and falls back when it is not
there. So a file moves from "taken from the archive" to "committed here" simply by appearing here:
no build step merges the two, and the archive dependency shrinks on its own as more of the game is
modernised.

## What belongs here

Content the project has converted into a form it defines:

| Path | What it is |
| --- | --- |
| `anm/` | Every animation: the Lua description, the scripts as Lua functions, and the textures as PNG |
| `ecl/` | Enemy scripts: one file per stage, every subroutine as a Lua function |

## What does not

Content still taken from the original game data, which stays in `th07.data/`:

| Asset | Reason |
| --- | --- |
| `ecldata2.ecl` … `ecldata8.ecl` | Not yet converted |
| `*.std`, `*.sht` | Not yet converted |
| `*.dat`, `*.rpy` | Score and replay data |
| `*.jpg`, `*.wav`, `*.mid` and similar | Original game data, not distributed here |

## anm/

63 animations, 101 entries, 984 scripts, 98 textures.

Each animation is a directory:

    anm/<name>/
        animation.lua     description, sprites and every script
        texture_0.png     the texture for entry 0
        texture_1.png     the texture for entry 1
        ...

`animation.lua` is source: it can be read, edited and reasoned about without anything converting
it first. The format is documented in [ANM_TEXT_DESIGN.md](../docs/ANM_TEXT_DESIGN.md).

There is no binary form beside it. `tools/build_anm_data.py` converts the original `*.anm` files
into this directory once, when the game's data is first extracted; after that the Lua is the
source and the binary is not read.

## ecl/

Enemy scripts, one file per stage: `ecl/ecldata1.lua` holds all 58 subroutines of the first stage.

Each subroutine is a function of one argument, the enemy running it:

    [1] = function(e)
      e:at(0)                     wait for the clock to reach 0
      e:SET_ANM(0)
      ...
    end

`e:at(t)` waits; the instructions sharing one time are a run of calls between two of them. A jump is
not written as a jump, because Lua has no cursor to move: a backwards one is a loop, a forwards one
the middle of an if/else, and `e:jumped` records the instruction so a sequence stays comparable with
the game's own. A conditional is `e:compare(a, op, b, name, isFloat)` in an `if`, and its block runs
when the comparison does *not* hold, because the jump happens when it does. An instruction only some
difficulties reach is `e:only(mask).NAME(...)`: it is always recorded and takes effect where its mask
says.

The file was produced by the converter in `test/`, and two of its subroutines (35 and 36) were then
written by hand because the converter mis-nests them; those carry comments explaining the control
flow they express. From here the file is the source -- `tools/promote_ecl.py` is what moved it here,
and it is read by the game rather than rebuilt from the binary.

What agrees and what does not is recorded in [docs/ECL.md](../docs/ECL.md).
