# 01 · 项目概览

## 1. 这是什么

OpenSTG 是 **東方妖々夢 ～ Perfect Cherry Blossom**（TH07，2003）的现代 C++17 重制工程。代码起点是 TH07 的反编译重建，保留原版的函数结构、调用顺序和关键结构体布局；平台与数据格式换成现代实现。

目标不是重写一个同人游戏，而是让一份“行为尽量接近原版”的代码可以继续维护。

## 2. 技术栈

| 层 | 实现 |
| --- | --- |
| 平台 | Windows x86-64 / MSYS2 UCRT64 |
| 图形 | SDL3 + OpenGL 3.3 core |
| 音频 | SDL3 后端 + 自研 Mixer/BGM/MIDI |
| 配置 | `th07.toml` |
| 编辑器/构建 | CMake + Ninja + GCC |
| 脚本 | ECL 使用 Lua 5.4；ANM/STD 使用声明式 JSON |
| 文本 | UTF-8；日/英双语 |

## 3. 仓库结构

```text
CMakeLists.txt
LICENSE
src/
  main.cpp          SDL3 回调入口
  core/             Supervisor、GameWindow、Chain、Controller、Rng、Localization
  render/           ZunGraphics 接口 + GL 3.3 实现
  game/             GameManager、Player、Enemy/Bullet/Item/Effect、Stage、BombData
  script/           AnmManager/AnmModern、EclManager/EclScript
  ui/               MainMenu、Gui、AsciiManager、ResultScreen、MusicRoom、Ending
  audio/            AudioService、Mixer、BgmStream、MidiSynth
  data/             AssetStore、ConfigFile、Toml、Replay/Score、FileSystem、Json
assets/             运行时资产（唯一游戏数据根）
  anm/              63 个 animation.json + 纹理
  std/              8 关 stageN.json
  ecl/              ecldataN.lua + host.lua
  sht/              ply*.toml
  image/            31 张全屏 PNG
  audio/            MIDI、se.pcm、bgm.toml、soundfont
  lang/             jp_JP/、en_US/
tools/              构建与一次性转换脚本
docs/               文档；dev/ 下是开发手册
```

## 4. 当前完成度

| 能力 | 状态 |
| --- | --- |
| 标题/菜单/选项/回放/音乐室/成绩/ED | ✅ |
| 6 面 + Extra + Phantasm | ✅ |
| 6 机体、12 Bomb、灵界/Cherry/符卡 | ✅ |
| 回放与成绩文本化 | ✅ |
| 流式音频 + MIDI | ✅ |
| 分辨率无关渲染 | ✅ |
| i18n 日/英 | ✅ |
| 存档/配置 | ✅ TOML |

### 已完成的格式迁移

| 数据 | 当前形式 | 位置 |
| --- | --- | --- |
| ANM | 声明式 JSON | `assets/anm/*/animation.json` |
| STD | 声明式 JSON | `assets/std/stageN.json` |
| ECL | Lua | `assets/ecl/ecldataN.lua` |
| SHT | TOML | `assets/sht/*.toml` |
| MSG | JSON | `assets/lang/<locale>/msg/*.json` |
| END | JSON | `assets/lang/<locale>/end/*.json` |
| 全屏图 | PNG | `assets/image/*.png` |
| 回放 | TOML 文本 | `replay/*.rpy` |
| 成绩 | TOML | `score.toml` |

运行时不再读取原版 `.anm`、`.std`、`.ecl`、`.sht`、`.dat`、`.end`、`.jpg`、`.rpy`、`score.dat`。原版归档只用于一次性转换。

## 5. 设计要点

- **单文件可执行**：SDL3/图像/字体/Lua 全部静态链接；字体与 soundfont 嵌入 exe。
- **可验证的迁移**：ANM 有 JSON 播放器与旧 Lua oracle 的逐帧对比；STD/ECL/MSG/END 都有字段级回读验证。
- **保留原版行为**：随机数算法、结构体布局、固定步长和大部分游戏逻辑不变；已知原版 bug 也有意保留。
- **数据与代码分离**：游戏数据唯一根是 `assets/`；配置、存档、回放写在 exe 旁。

## 6. 许可

代码以 CC0 1.0 释出。原版游戏数据不随仓库分发；原游戏版权属 Team Shanghai Alice。
