# OpenSTG 文档

OpenSTG 是 **東方妖々夢 ～ Perfect Cherry Blossom**（TH07，2003）的现代 C++17 重制：保留原版游戏逻辑，替换平台层与数据格式。

当前文档按“现在的代码是什么、怎么用”组织；旧格式的迁移过程不再作为正文。

## 项目速览

| 项 | 内容 |
| --- | --- |
| 项目 | TH07 的现代 C++17 重制 |
| 起点 | `some100/th07` 的 `reallyportable` 分支（SDL3 + OpenGL） |
| 平台 | Windows x86-64 / MSYS2 UCRT64 / GCC 16.2 |
| 图形 | OpenGL 3.3 core；逻辑分辨率 640×480，整数倍缩放 |
| 依赖 | SDL3、SDL3_image、SDL3_ttf、FreeType、Lua 5.4 全部静态链接 |
| 许可 | CC0 1.0；原游戏版权属上海爱丽丝幻乐团 |
| 规模 | `src/` 114 文件；`assets/` 291 文件；exe 约 24 MB |
| 当前状态 | 全流程可玩；ANM/STD/ECL/SHT/MSG/END 均已现代化；i18n 日/英双语 |

## 目录

```text
src/            游戏源码
assets/         运行时资产（唯一游戏数据根）
  anm/          63 个 ANM：animation.json + 纹理
  std/          8 关舞台：stageN.json
  ecl/          ecldataN.lua + host.lua
  sht/          机体射击数据 TOML
  image/        31 张全屏图 PNG
  audio/        MIDI、se.pcm、bgm.toml、soundfont
  lang/         jp_JP/、en_US/：UI、MSG、END、Music Room、符卡名
tools/          构建脚本 + 一次性转换器
docs/           本文档；dev/ 下是面向开发者的手册
```

构建产物 `build/run/` 只包含 `th07.exe`、`assets/`、`thbgm.dat`。

## 文档索引

| 文档 | 内容 |
| --- | --- |
| [01-项目概览](01-overview.md) | 定位、仓库结构、当前完成度 |
| [02-架构与运行流程](02-architecture.md) | 分层、`Chain`、`Supervisor`、固定步长主循环 |
| [03-构建系统与依赖](03-build.md) | 工具链、依赖、从零构建、产物 |
| [04-资源与数据管线](04-assets.md) | `assets/` 布局、AssetStore、转换器 |
| [05-脚本系统](05-scripting.md) | ANM/ECL/STD/MSG/END 的当前格式与加载 |
| [06-渲染与图形](06-render.md) | GL 3.3、固定管线模拟、文本、缩放 |
| [07-音频](07-audio.md) | AudioService、Mixer、BGM、MIDI |
| [08-数据层与界面](08-data-ui.md) | TOML、AssetStore、回放、界面、i18n |
| [09-游戏逻辑](09-gameplay.md) | GameManager、Player、Enemy/Bullet/Item/Effect、Stage |
| [10-完成度与问题](10-status.md) | 完成度矩阵、已知问题、后续建议 |
| [11-回放与成绩](11-replay-score-design.md) | `.rpy` 与 `score.toml` 格式 |
| [12-ANM 现代化](12-anm-modern-plan.md) | 当前 ANM 实现与验证结果 |
| [13-源码审计](13-source-audit.md) | 114 个源文件的职责、耦合、冗余/合并与潜在问题；后续优化的路线图 |

开发者手册：

- [ANM 动画](dev/anm/README.md)
- [STD 舞台](dev/std/README.md)
- [MSG/END 文本](dev/msg-end/README.md)
- [i18n](dev/i18n/README.md)

## 构建

```bash
pacman -S --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-sdl3 \
                   mingw-w64-ucrt-x86_64-cmake mingw-w64-ucrt-x86_64-ninja
bash tools/fetch_sources.sh
bash tools/build.sh --deps
./build/run/th07.exe
```

`th07.toml` 控制语言、分辨率、音量、键位等；默认语言 `jp_JP`，可改为 `en_US`。

## 约定

- 源码路径 `src/xxx.cpp`；资产路径 `assets/...`；构建产物 `build/run/`。
- 运行时不再读 `th07.data/`；原版归档只由一次性转换器使用。
- 工作约束和当前状态见 [.CLAUDE.MD](.CLAUDE.MD)。
