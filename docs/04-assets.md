# 04 · 资源与数据管线

## 1. 唯一运行时数据根

游戏运行时只从 exe 旁的 `assets/` 读取游戏数据；不再有 `th07.data/`。

例外（都在 exe 旁、由游戏直接读写）：

- `thbgm.dat`：流式音乐；
- `th07.toml`、`score.toml`、`replay/`、`snapshot/`、`log.txt`。

原版归档 `.tools/th07.dat` / `th07e.dat` 只用于一次性转换。

## 2. 目录

```text
assets/
  anm/          63 个动画：animation.json + texture_N.png
  std/          8 关：stageN.json
  ecl/          ecldata1..8.lua + host.lua
  sht/          12 份 ply*.toml
  demo/         3 份 demorpyN.rpy
  image/        31 张全屏 PNG
  audio/        midi/、se.pcm、se.toml、bgm.toml、soundfont
  lang/
    jp_JP/      ui.txt、msg/、end/、musiccmt.txt、spellcards.txt
    en_US/      同上
```

当前约 291 个文件。

## 3. 格式对照

| 原版 | 当前格式 | 加载器 |
| --- | --- | --- |
| `.anm` | `anm/<name>/animation.json` + PNG | `AnmModern` |
| `.std` | `std/stageN.json` | `StdModern` |
| `.ecl` | `ecl/ecldataN.lua` | `EclScript` |
| `.sht` | `sht/ply*.toml` | `ShtData` |
| `msg*.dat` | `lang/<locale>/msg/msgN.json` | `MsgModern` |
| `.end` | `lang/<locale>/end/<name>.json` | `EndModern` |
| `.jpg` | `image/<name>.png` | `LoadSurface` |
| `demorpy*.rpy` | `demo/demorpyN.rpy`（TOML 文本） | `ReplayFormat` |
| `score.dat` | `score.toml` | `ScoreFormat` |

## 4. AssetStore

`AssetStore::Open()` 要求 `assets/` 存在且非空；`Read(name)` 按路径直接读取。

- 资源名就是路径：`anm/ascii/animation.json`、`std/stage1.json`；
- 没有 archive/ZIP，也没有原始路径兜底；
- `List()`/`Exists()` 也基于 `assets/`；
- 空文件会直接读取失败，不会回退。

`FileSystem` 仅负责外部文件（配置、回放、存档、日志、截图、音乐流）。

## 5. 一次性转换器

以下脚本只在重新生成资产时手动运行，正常构建不调用：

| 工具 | 输入 → 输出 |
| --- | --- |
| `tools/convert_anm.py` | `.tools/anm_lua_source/*/animation.lua` → `assets/anm/*/animation.json` |
| `tools/convert_std.py` | `.tools/th07.archive/stageN.std` → `assets/std/stageN.json` |
| `tools/convert_msg.py` | `msgN.dat` → `assets/lang/jp_JP/msg/msgN.json` |
| `tools/convert_end.py` | `*.end` → `assets/lang/jp_JP/end/*.json` |
| `tools/transcribe_stages.py` | `ecldataN.ecl` → `assets/ecl/ecldataN.lua` |
| `tools/convert_sht.py` | `*.sht` → `assets/sht/*.toml` |
| `tools/convert_demos.py` | `demorpy*.rpy` → `assets/demo/*.rpy` |
| `tools/pack_sfx.py` | `se_*.wav` → `se.pcm` + `se.toml` |
| `tools/convert_bgm_fmt.py` | `thbgm.fmt` → `bgm.toml` |

英文 MSG/END/musiccmt 从 `.tools/th07e.archive/` 生成；英文符卡名来自 `spellcards.eng`。

## 6. 文本与 i18n

所有玩家可见文本统一 UTF-8：

- `assets/lang/<locale>/ui.txt`：`key<TAB>value` 逐行配置；
- MSG/END/Music Room/符卡名放在同一语言目录；
- 语言由 `th07.toml` 的 `game.language` 选择，缺省 `jp_JP`；
- 源码日志全部英文。

## 7. 全屏图

31 张 JPEG 已转为 RGB PNG，像素等于 SDL_image 对原 JPEG 的解码结果。`LoadSurface` 直接读取 `image/<name>.png`；`.end` 中的背景路径也已指向 `image/`。

## 8. 路径约定

| 游戏请求 | 实际资产 |
| --- | --- |
| `anm/ascii` | `assets/anm/ascii/animation.json` |
| `std/stage1.json` | `assets/std/stage1.json` |
| `msg/msg1.json` | `assets/lang/<locale>/msg/msg1.json` |
| `end/end00.json` | `assets/lang/<locale>/end/end00.json` |
| `musiccmt.txt` | `assets/lang/<locale>/musiccmt.txt` |
| `image/title00.png` | `assets/image/title00.png` |
| `sht/ply00a.toml` | `assets/sht/ply00a.toml` |
