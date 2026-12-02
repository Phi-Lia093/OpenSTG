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

## Pending: game/, script/, ui/

Listed with their sizes so the next rounds can be planned. All three are the original's systems, lifted
with their names intact.

| file | lines | one line |
|---|---|---|
| `game/Player.cpp` | 2332 | The player: movement, shots, bombs, death, border |
| `game/BulletManager.cpp` | 1504 | Bullets, lasers, collision and drawing |
| `game/BombData.cpp` | 1493 | The bomb scripts, one per character and type |
| `game/EnemyManager.cpp` | 1444 | Enemies: spawn, update loop, callbacks, per-frame routines |
| `game/Stage.cpp` | 1079 | Stage data, background, the stage's own script |
| `game/GameManager.cpp` | 946 | The run: score, lives, stages, persistence |
| `game/EffectManager.cpp` | 873 | Effects and particles |
| `game/ItemManager.cpp` | 610 | Items and their movement |
| `script/AnmManager.cpp` | 1870 | Animation loading and the per-frame animation step |
| `script/AnmScript.cpp` | 650 | The animation opcodes |
| `script/AnmOp.cpp` | 515 | The animation opcode table |
| `script/EclManager.cpp` | 2285 | ECL instruction meaning, enemy update, interrupts |
| `script/EnemyEclInstr.cpp` | 912 | The reverse-motion routines (`SET_EX_INS`) |
| `script/EclScript.cpp` | 756 | The Lua host: instruction call, waits, calls, callbacks |
| `ui/MainMenu.cpp` | 2186 | The menu, options, stage select |
| `ui/ResultScreen.cpp` | 2441 | Results, score, spell card history |
| `ui/Gui.cpp` | 1782 | The HUD and the dialogue system |
| `ui/AsciiManager.cpp` | 1255 | Text rendering and layout |
| `ui/Ending.cpp` | 477 | The ending |
| `ui/MusicRoom.cpp` | 370 | The music room |
| `ui/ScreenEffect.cpp` | 317 | Fades and screen effects |
| `ui/TextHelper.cpp` | 340 | Text measurement |

`script/AnmIdx.hpp`, `EclHost.hpp`, `EclScript.hpp` and the `AnmEntryFile` pair are the interfaces those
files use; they will be documented with them.
