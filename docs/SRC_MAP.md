# Source map

What every file in `src/` is for, what it exposes, and who uses it. Written from the tree rather than
from memory: `tools/src_inventory.py` prints the line counts, the declared types and the reverse
includes that this document is checked against.

The point of the exercise is the refactor that follows: to abstract what is repeated and remove what is
redundant, one has to know which file owns which idea and which files speak to which.

**Status.** `audio/`, `core/`, `data/`, `render/`, `support/` and `main.cpp` are described. `game/`,
`script/` and `ui/` are listed and will be documented in the following rounds; they are the large ones
(about thirty thousand of the tree's forty-seven thousand lines).

## Conventions

- **role** — what the file is for, in one sentence.
- **interface** — the names other files call or use.
- **used by** — the files that include it, from the inventory.
- **notes** — places where the same idea appears twice, or where an interface leaks an implementation.

---

## audio/ — everything that makes sound

The subsystem is a single door (`AudioService`) in front of a mixer, two music sources and one device
backend. See [AUDIO.md](AUDIO.md) for how it works.

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `AudioBackend.hpp` | The device interface: open, close, a render callback. | `AudioBackend`, `CreateAudioBackend()` | `AudioService.cpp`, `WasapiBackend.cpp` | One implementation exists; the interface exists so the other two can. |
| `backend/WasapiBackend.cpp` | WASAPI, exclusive first with a shared fallback, on its own thread. | `CreateAudioBackend()` | — | Holds the only `std::thread` in the audio subsystem. |
| `AudioService.hpp/.cpp` | The door: effects, music by slot, mode, volumes, fades. | `PlaySfx`, `PreloadBgm`, `PlayLoadedBgm`, `PlayBgmByName`, `StopBgm`, `FadeOutBgm`, `Update`, `Init`, `SetVolumes` | `Supervisor.cpp`, `GameWindow.cpp`, and nine gameplay files for `PlaySfx` | The slot table is here: the game's music numbers are slots, not tracks. |
| `SoundIdx.hpp` | The game's sound numbers. | `enum SoundIdx` | `AudioService.hpp`, `EnemyManager.hpp` | Separate from the service because data headers name a sound. |
| `Mixer.hpp/.cpp` | Effects: one packed buffer, 32 voices, a lock-free queue, resampling to the device. | `SoundMixer`, `Load`, `Trigger`, `Render`, `SetBgm`, `SetMidi`, `SetSfxGain`, `SetMusicGain` | `AudioService.cpp` | Owns the resampler; both music sources mix in at 44100 before it. |
| `BgmStream.hpp/.cpp` | Streamed music: `thbgm.dat` through a ring buffer, with the loop point from the index. | `BgmStream`, `Load`, `Play`, `Stop`, `FadeOut`, `Update`, `Mix`, `Find` | `AudioService.cpp`, `Mixer.cpp` | The only reader of the archive; `Update` is the game-thread half. |
| `MidiSynth.hpp/.cpp` | MIDI music: a parsed file walked by the sample clock, synthesised by TinySoundFont. | `MidiFile`, `MidiSynth`, `Load`, `Play`, `Stop`, `FadeOut`, `Mix` | `AudioService.cpp`, `Mixer.cpp` | `MidiFile` is the SMF parser; `MidiSynth` owns the soundfont. |
| `EmbeddedSoundfont.hpp` | The soundfont as bytes in the executable. | `SoundfontBytes()`, `SoundfontSize()` | `AudioService.cpp` | Two `extern` arrays emitted by `tools/embed_binary.py`. |
| `tsf.h` | TinySoundFont, vendored. | — | `MidiSynth.cpp` | Header-only; the implementation is compiled once, in `MidiSynth.cpp`. |

**Notes for the refactor.** `Mixer` and `AudioService` both know about BGM and MIDI (pointers to the two
sources, and a gain each); that is one idea — "a music source" — with two implementations, and an
interface with `Mix`/`Stop`/`FadeOut` would remove the duplication.

---

## core/ — the older layer: chains, the window, the supervisor, small types

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `Chain.hpp/.cpp` | The update/draw chain every subsystem registers into. | `ChainElem`, `AddToCalcChain`, `AddToDrawChain`, `RunCalcChain`, `RunDrawChain`, `ReleaseSingleChain` | `Supervisor.cpp`, `GameWindow.cpp`, and every subsystem | The architecture's spine: subsystems are chains, not calls. |
| `Supervisor.hpp/.cpp` | The top state machine: menu, game, results, ending; timing; configuration; music requests. | `Supervisor`, `MusicMode`, `RegisterChain`, `AddedCallback`, `DeletedCallback`, `PlayAudio`, `PlayLoadedAudio`, `StopAudio`, `FadeOutMusic`, `CheckTiming` | `main.cpp`, `GameManager.cpp`, most `ui/` files | The largest file in `core/` (1090 lines) and the one that knows every other subsystem. A candidate for splitting: timing, configuration and the music requests are three jobs. |
| `GameWindow.hpp/.cpp` | The SDL window and the frame loop: pacing, present, the audio update. | `GameWindow`, `RenderResult`, `GameRenderScale` | `Supervisor.cpp`, `main.cpp`, most subsystems | `Update` is where `AudioService::Update` is called. |
| `Controller.hpp/.cpp` | Keyboard and pad, mapped to the game's buttons. | `TouhouButton`, `Controller`, `GetInput` | `Supervisor.cpp`, `GameManager.cpp`, `Player.cpp`, `main.cpp` | Key names come from the configuration. |
| `GameErrorContext.hpp/.cpp` | The error log the original wrote to. | `GameErrorContext::Log`, `Fatal`, `Flush` | everywhere | Distinct from `Log`; two logging paths is one too many. |
| `Log.hpp` / `Log.cpp` | The port's own log: info lines, a fatal path, flushing. | `Log::Info`, `Fatal`, `Flush`, `SetLogPath` | `main.cpp`, `audio/`, `data/`, `script/` | See the note above: `GameErrorContext` and `Log` overlap. |
| `inttypes.hpp` | `i8…i64`, `u8…u64`, `f32`, `f64`. | types | nearly every file | — |
| `ZunBool.hpp` | `ZunBool`, `TRUE`, `FALSE`. | types | several | The original's boolean, kept where the original's signatures need it. |
| `ZunResult.hpp` | `ZUN_SUCCESS`, `ZUN_ERROR`. | enum | nearly every file | — |
| `ZunMath.hpp` | Vectors, matrices, colours, angle helpers. | `ZunVec2/3`, `ZunMatrix`, `ZunColor`, `AddNormalizeAngle`, … | gameplay, render, ui | Header-only. |
| `ZunTimer.hpp` | The original's timer: current, previous, tick detection. | `ZunTimer` | `EnemyManager`, `EclManager`, `Gui`, … | Header-only; `GetCurrent`, `HasTicked`, `operator--`. |
| `ZunColor.hpp` | Packed colour. | `ZunColor` | render, ui | — |
| `Rng.hpp/.cpp` | The game's random numbers, seeded per run. | `g_Rng`, `GetRandomU32`, `GetRandomFloatInRange` | gameplay, script | — |
| `utils.hpp/.cpp` | Small helpers that had no better home. | see header | a few | Candidate: what is here and used once belongs with its user. |
| `memory.hpp` | Allocator helpers. | `SAFE_DELETE`, `SAFE_FREE` | many | — |

---

## data/ — files, configuration, replays

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `AssetStore.hpp/.cpp` | The asset container: read a file by bare name from a directory or a ZIP. | `Open`, `Close`, `Read` | `EclScript.cpp`, `AnmManager`, `AudioService`, … | Already abstracts "where the data lives"; a model for the others. |
| `FileSystem.hpp/.cpp` | Paths: base directory, preferences directory, opening a file. | `GetBasePath`, `GetPrefPath`, `OpenFile` | `AssetStore`, `BgmStream`, `ConfigFile`, `ReplayManager` | Small; fine. |
| `ConfigFile.hpp/.cpp` | Reading and writing `th07.toml`. | `LoadConfig`, `SaveConfig`, `GameConfiguration` | `Supervisor.cpp` | Hand-rolled for one schema (481 lines). See `Toml`. |
| `Toml.hpp/.cpp` | A TOML reader and writer. | `Toml` document API | `ConfigFile`, and the audio tables read their own way | **Redundancy:** `Mixer` and `BgmStream` parse their own tables by hand because this is not reachable from them. They should use it. |
| `ReplayManager.hpp/.cpp` | Recording and playing replays. | `ReplayManager`, `SaveReplay`, `StageReplayExists` | `Supervisor`, `MainMenu`, `ResultScreen` | 765 lines; the replay format is the original's. |
| `EmbeddedAssets.hpp/.cpp` | Assets compiled into the executable. | see header | `AssetStore` | Uses the same byte-array embedding as the soundfont. |

---

## render/ — OpenGL

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `GL.hpp/.cpp` | The OpenGL functions the game uses, loaded at runtime, plus a small backend. | `render/GL.hpp` declarations | `ZunGraphics`, `GameWindow` | Windows exports only OpenGL 1.1, so the entry points are fetched. |
| `ZunGraphics.hpp` | The graphics interface the rest of the game uses. | `ZunGraphics` | gameplay, ui | The abstraction layer; `GL.cpp` implements it. |

---

## support/ — vendored and primitive code

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `Lzss.hpp/.cpp` | The original's LZSS decompressor. | `Lzss::Decompress` | `AnmManager` | Needed to read `.anm`. |
| `sj2utf8/` | Shift-JIS to UTF-8 conversion table and routine. | `sj2utf8` | text handling | The table is 1572 lines of data. |

---

## main.cpp

| file | role | interface | used by | notes |
|---|---|---|---|---|
| `main.cpp` | SDL application entry: `SDL_AppInit`, `SDL_AppIterate`, `SDL_AppEvent`, `SDL_AppQuit`. | the SDL callback set | — | Starts the supervisor and the audio service; owns the window's lifetime. |

---

## game/ — the run itself

The original's gameplay systems, lifted with their names. Each owns one kind of thing and registers into
the update and draw chains.

| file | role | interface | notes |
|---|---|---|---|
| `GameManager.hpp/.cpp` | The run: score, lives, bombs, stage number, difficulty, globals, persistence of clears. | `GameManager`, `ZunGlobals`, `Rank`, `g_GameManager`, `AddedCallback`, `RegisterChain` | Owns the state every other system reads. 946 lines. |
| `Player.cpp/.hpp` | The player: movement, focus, shots, options, bombs, death, the border, collision with bullets. | `Player`, `g_Player`, `PlayerState`, `PlayerDirection`, `OptionState`, `BorderState`, `BombProjectile`, `BombClearBox` | The largest gameplay file (2332 + 438). Several jobs in one: the state machine, the shot patterns, the border, collision. |
| `EnemyManager.cpp/.hpp` | Enemies: spawn, the per-enemy update loop, the ECL context, callbacks, trails, death. | `Enemy`, `EnemyManager`, `EnemyEclContext`, `EnemyMoveMode`, `EnemyDeathType`, `SpellcardInfo`, `g_EnemyManager` | Holds the update loop that calls `EclManager::RunEcl` and `UpdateFrame`; the boundary with `script/` runs through here. |
| `BulletManager.cpp/.hpp` | Bullets and lasers: pools, patterns, motion, collision, drawing, the command system that bullet scripts use. | `BulletState`, `LaserState`, `BulletCommand`, `EnemyBulletShooter`, `EnemyLaserShooter` | 1504 + 277 lines; the pool and the pattern code are two ideas in one file. |
| `BombData.cpp/.hpp` | The bombs, one script per character and type. | `BombData` (a table of function pointers) | 1493 lines that are almost all data expressed as code. |
| `Stage.cpp/.hpp` | The stage: background, the `.std` object format and its opcodes, the stage's own script, spellcard flow. | `Stage`, `SpellcardState`, `StdOpcode`, `StdRaw*`, `StageAnms` | 1079 + 208; `.std` is a second byte-code format beside ECL and ANM, read only here. |
| `EffectManager.cpp/.hpp` | Effects and particles. | `Effect`, `EffectTypeInfo`, `EffectManager` | 873 lines; several effects share a shape that is not factored out. |
| `ItemManager.cpp/.hpp` | Items: falling, collection, the point item line. | `Item`, `ItemType`, `ItemState`, `ItemManager` | 610 lines; self-contained. |

## script/ — the three script systems

The game runs three byte-code formats, and this directory holds all three: ANM (animation), ECL (enemy
behaviour), and the `.std` stage objects (in `game/Stage.cpp`). ANM and ECL are run from transcriptions;
`.std` is still read directly.

| file | role | interface | notes |
|---|---|---|---|
| `AnmManager.cpp/.hpp` | Animation: loads `.anm`, holds the sprite atlas, starts and steps animation VMs, draws them, owns the render vertices. | `AnmManager`, `g_AnmManager`, `LoadAnms`, `ExecuteScript`, `SetSprite`, `Vertex*` | 1870 + 449. Loading, stepping, and drawing are three jobs in one class; `ZunImageInfo` and the vertex types live here and are used by the renderer. |
| `AnmVm.hpp/.cpp` | One animation instance: its state, its instruction pointer, its interpolation. | `AnmVm`, `AnmVmBase`, `AnmVmOpcode`, `AnmEaseMode`, `AnmVarId` | 269 lines of state; the 21-line `.cpp` is a constructor. Included by twelve files, which is why it is the widest interface in the tree. |
| `AnmScript.cpp/.hpp` | The animation opcodes: what each one does to a VM. | `AnmScript::Start`, `Run` | 650 lines; the Lua path. |
| `AnmOp.cpp/.hpp` | The opcode table and the instruction reader. | `AnmOp`, `AnmRawInstr` | Names, sizes and which arguments are registers. |
| `AnmEntryFile.cpp/.hpp` | The converted `.anm` description: entries, sprites, scripts as data. | `Script`, `Sprite`, `Entry` | Read by `AnmManager`; the reader for `assets/anm/*.anm`. |
| `AnmIdx.hpp` | The animation indices the game refers to by name. | `ANM_*`, `ANM_SPRITE_*` | 248 lines of enumerated names; generated once and stable. |
| `EclManager.cpp/.hpp` | ECL: what an instruction means (`ExecuteInstruction`), the enemy's frame update (`UpdateFrame`), interrupts, the opcode and variable enums. | `EclManager`, `ExecuteInstruction`, `UpdateFrame`, `RunEcl`, `CallEclSub`, `RunInterrupt`, `EclVarId`, `EclOpcode`, `EclRawInstr` | 2285 + 388. Still the largest `script/` file after the interpreter was removed; three jobs: instruction meaning, frame update, and the engine's subroutine entries. |
| `EclScript.cpp/.hpp` | The Lua host: the instruction call, waits, subroutine calls, callbacks, the clock. | `EclScript::Start`, `Run`, `Instruction`, `At`, `EnterSub`, `StartCallback`, `RunCallback` | 756 + 52; the only file that knows Lua. See [ECL.md](ECL.md). |
| `EnemyEclInstr.cpp/.hpp` | The reverse-motion routines `SET_EX_INS` installs. | `g_EclExInstr[24]`, `ExIns*` | 912 lines; called once per frame per enemy while installed. |
| `EclOpcodeNames.cpp/.hpp` | Instruction names by opcode, generated. | `EclOpcodeNames::Of` | Generated by `tools/gen_ecl_names.py`; used by the trace and by the script's naming. |
| `EclHost.hpp` | An abandoned host interface (`Host`, `Call`). | — | **Dead: nothing includes it.** Remove. |

## ui/ — the screens

| file | role | interface | notes |
|---|---|---|---|
| `MainMenu.cpp/.hpp` | Title, the menu, options, stage select, the difficulty and character screens. | `MainMenu`, `MenuState`, `MenuSubState*`, `MenuCursor*` | 2186 + 176. Navigation, drawing and the option semantics are interleaved. |
| `ResultScreen.cpp/.hpp` | Results, score entry, spell card history, replays listing. | `ResultScreen`, `ResultScreenState`, `Th7k`, `Catk`, `Character`, `ShotType`, `GameStage`, `SpellcardNumber` | 2441 + 430, the largest file in the tree. Several screens share one file and one table-drawing style. |
| `Gui.cpp/.hpp` | The HUD (score, lives, boss bar, spell card name and timer) and the dialogue system, including its opcodes. | `Gui`, `GuiDisplayArg`, `MsgOpcode`, `MsgRawInstrArg*` | 1782 + 291. **Two jobs in one file**: the HUD and the message script. The dialogue opcodes also drive stage music. |
| `AsciiManager.cpp/.hpp` | Text: the string pool, layout, drawing, and the pause and retry menus. | `AsciiManager`, `AsciiManagerString`, `AsciiManagerPopup`, `PauseMenu`, `RetryMenu` | 1255 + 168. **Three jobs**: text rendering, the pause menu, the retry menu. |
| `TextHelper.cpp/.hpp` | Text measurement and the shared text buffer. | `TextHelper` | 340 + 25. Overlaps `AsciiManager`'s layout code; used by `AnmManager` and `Supervisor` as well. |
| `Ending.cpp/.hpp` | The ending sequence. | `Ending`, `EndingFadeType` | 477 + 66. |
| `MusicRoom.cpp/.hpp` | The music room. | `MusicRoom`, `TrackDescriptor` | 370 + 54; uses `AudioService` through the supervisor. |
| `ScreenEffect.cpp/.hpp` | Fades and screen-wide effects. | `ScreenEffect`, `ScreenEffectsType`, `ZunRect` | 317 + 45; the only user of `SUPERVISOR_STATE_*` transitions from the UI side. |

---

## Abstraction candidates

Recorded while reading, in the order they would be worth doing. Each names the files involved and what
is duplicated.

1. **Two logs.** `core/Log` and `core/GameErrorContext` both write a log file and are included nearly
   everywhere. One should be the other.

2. **TOML parsed three ways.** `data/Toml.cpp` exists (427 lines) and is used by `ConfigFile`; `Mixer`
   and `BgmStream` each parse their own table by hand because they cannot reach it. The two should use
   the reader, or the reader should be reduced to what all three need.

3. **`Mixer` knows both music sources.** `BgmStream` and `MidiSynth` have the same shape — `Play`,
   `Stop`, `FadeOut`, `Mix`, `SetGain` — and the mixer holds a pointer to each and applies a gain to
   each. One interface with two implementations would remove the duplication.

4. **`AsciiManager` has three jobs** — text rendering, the pause menu, the retry menu — and `TextHelper`
   takes part of the first. The text layer should be one thing; the two menus should not be in the text
   file.

5. **`Gui` has two jobs** — the HUD and the dialogue script. The dialogue is a script system in its own
   right (its own opcodes, its own program counter) and does not belong with the HUD.

6. **`ResultScreen` is several screens in one file** (2441 lines) and repeats its table drawing.

7. **`EclHost.hpp` is dead.** Nothing includes it.

8. **`Player` has several jobs** — movement and state, shot patterns, the border, collision. The border
   alone is a state machine with its own rules.

9. **`AnmManager` loads, steps and draws.** The renderer's vertex types live in `AnmManager.hpp`, which is
   why `render/` depends on `script/`.

10. **`Stage.cpp` contains a third byte-code interpreter** (`.std` objects) that shares nothing with
    the other two readers even though all three parse fixed-size instructions with register arguments.
