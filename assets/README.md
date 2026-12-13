# assets

Runtime game data. `AssetStore` opens this directory and reads every game asset from here; there is
no `th07.data/` or archive fallback.

External files next to the executable (not part of this directory): `th07.toml`, `score.toml`,
`replay/`, `snapshot/`, `log.txt`, and the streaming-music pack `thbgm.dat`.

## Layout

| Path | Contents |
| --- | --- |
| `anm/<name>/animation.json` | Declarative animation (63 animations) |
| `anm/<name>/texture_N.png` | Animation textures |
| `std/stageN.json` | Stage objects, instances, cameras, backgrounds |
| `ecl/ecldataN.lua` | Enemy subroutines and timeline |
| `ecl/host.lua` | ECL Lua API |
| `sht/ply*.toml` | Player shot data |
| `demo/demorpyN.rpy` | Attract demos, TOML replay text |
| `image/*.png` | 31 full-screen images (RGB) |
| `audio/se.pcm`, `audio/se.toml` | Sound effects |
| `audio/bgm.toml` | Streaming BGM index |
| `audio/midi/*.mid` | MIDI music |
| `audio/MicrosoftGSWavetableSynth.sf2` | Embedded at build time |
| `lang/jp_JP/`, `lang/en_US/` | UI, MSG, END, Music Room, spell-card names |

`lang/<locale>/`:

| File | Contents |
| --- | --- |
| `ui.txt` | `key<TAB>value` UI strings |
| `msg/msgN.json` | Stage dialogue |
| `end/*.json` | ED/staff |
| `musiccmt.txt` | Music Room titles/comments |
| `spellcards.txt` | 141 spell-card names, `index<TAB>name` |

All text is UTF-8. The language is selected by `game.language` in `th07.toml`; default is `jp_JP`.

## Formats

| Original | Current |
| --- | --- |
| `.anm` | `anm/*/animation.json` |
| `.std` | `std/stageN.json` |
| `.ecl` | `ecl/ecldataN.lua` |
| `.sht` | `sht/*.toml` |
| `msg*.dat` | `lang/<locale>/msg/*.json` |
| `.end` | `lang/<locale>/end/*.json` |
| `.jpg` | `image/*.png` |
| `demorpy*.rpy` | `demo/*.rpy` (TOML) |

The game does not read any original binary format at runtime.

## Regeneration

Conversion scripts in `tools/` are one-off tools, not part of the build:

```bash
python tools/convert_anm.py
python tools/convert_std.py
python tools/transcribe_stages.py
python tools/convert_sht.py
python tools/convert_msg.py
python tools/convert_end.py
python tools/convert_demos.py
```

English MSG/END/musiccmt were generated from `.tools/th07e.archive`.

## Related docs

- [Assets and pipeline](../docs/04-assets.md)
- [Script/data systems](../docs/05-scripting.md)
- [ANM manual](../docs/dev/anm/README.md)
- [STD manual](../docs/dev/std/README.md)
- [MSG/END manual](../docs/dev/msg-end/README.md)
- [i18n](../docs/dev/i18n/README.md)
