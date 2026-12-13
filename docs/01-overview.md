# 01 · 项目概览

## 1. 这是什么

OpenSTG 是 **東方妖々夢 ～ Perfect Cherry Blossom**（TH07，2003，上海爱丽丝幻乐团）的一个现代 C++ 重制工程。它不是从零写的同人游戏，而是：

1. 从 TH07 的反编译重建代码出发（函数体、结构体布局、调用顺序都刻意与原版二进制一致）；
2. 把平台边界整体替换成 SDL3 + OpenGL 3.3；
3. 在此之上逐层把 2003 年的数据格式与子系统替换成现代等价物：TOML 配置、散文件资源、Lua 动画/敌机脚本、新音频子系统、分辨率无关渲染。

动机写在旧 `ROADMAP.md` 里：**让一份"能跑的还原代码"继续演进**，而不是为了可玩性重写游戏。因此代码里保留了大量反编译痕迹（`unused_04` 字段、`goto MERGE`、按原版 size 的 `static_assert`、日文错误串），这是有意为之，不是没清理干净。

## 2. 来源与谱系

```
TH07 原版二进制 (2003)
      │ 反编译
      ▼
some100/th07 —— 字节级还原的 C++ 重建
      │ reallyportable 分支：SDL3 + OpenGL 的平台层移植（已验证可玩）
      ▼
cde3352  "start from the verified reconstruction sources"   ← 本仓库起点
      │
      ├─ c3dbd18 重建构建系统
      ├─ 992d7aa SDL3 + OpenGL + 字体化文本
      ├─ 6de652d PBG4 → 散文件；字体/图标嵌入
      ├─ 4dd2f71 配置二进制结构 → TOML
      ├─ 1bb5248 分辨率无关（离屏缓冲 + 缩放）
      ├─ 5dca0ee…2c025dc 新音频子系统（SE/BGM/MIDI/淡出）
      ├─ c302e47…f9803bf ANM → PNG + Lua（纹理、精灵表、指令流逐层搬出）
      ├─ a93992b…4f4ecbe ECL → Lua（转录 + 逐指令比对验证）
      └─ 79aedd5 "port to GLIBC"：MSYS2/MinGW 构建路径、SDL 音频后端、字体改 COFF 嵌入
```

当前 116 个提交、`main` 分支、工作区干净。最近一次提交除了引入 MinGW 构建，还**删除了 `docs/`**（旧设计文档可恢复，见 [docs/README](README.md) 的「关于旧文档」一节）。

## 3. 仓库结构

```
CMakeLists.txt          唯一的构建定义（x86-64 MinGW/UCRT64）
LICENSE                 CC0 1.0
src/                    游戏源码（109 文件 ≈ 4.36 万行）
  main.cpp              SDL3 回调式入口（SDL_AppInit/Iterate/Event/Quit）
  core/                 Supervisor、GameWindow、Chain、Controller、Rng、Zun* 类型
  render/               ZunGraphics 接口 + GLGraphics（OpenGL 3.3 实现）
  game/                 GameManager、Player、Enemy/Bullet/Item/Effect、Stage、BombData
  script/               AnmManager/AnmScript/AnmOp（动画）、EclManager/EclScript（敌机脚本）
  ui/                   MainMenu、Gui、AsciiManager、ResultScreen、MusicRoom、Ending…
  audio/                AudioService、Mixer、BgmStream、MidiSynth、SDLBackend、tsf.h
  data/                 AssetStore、ConfigFile、Toml、ReplayManager/ReplayFormat、ScoreFormat、FileSystem、EmbeddedAssets
  support/              旧格式读取/转换遗留工具（LZSS 与 Shift-JIS 运行期代码已移除）
assets/                 项目自有/已转换的内容（提交进仓库，优先于原版数据）
  anm/                  63 个动画目录：animation.lua + texture_N.png
  ecl/                  ecldata1..8.lua（762 个子程序 + 8 关 timeline）+ host.lua
  sht/                  12 份机体射击数据 ply*.toml
  demo/                 3 份 attract demo 回放（文本 .rpy）
  image/                31 张全屏图（RGB PNG）
  audio/                MIDI、se.pcm/se.toml、bgm.toml、MicrosoftGSWavetableSynth.sf2
tools/                  构建脚本 + 一次性资源转换脚本 + 代码生成
test/                   ECL 转录器/校验器、headless 对比 harness
.tools/                 [gitignored] 原版 th07.dat、thbgm.dat；构建时还会生成 static/、src/、thtk-bin/
docs/                   本文档
```

## 4. 当前做到了什么程度

一句话：**游戏本体完整且可玩；"现代化替换"完成约七成，剩下的主要是 i18n、`.std` 的后续处理和收尾清理。**

### 4.1 功能完成度 [源码 + 旧文档]

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 标题画面 / 主菜单 / 选项 / 回放浏览 / 音乐室 / 成绩页 | 完成 | 键位配置菜单被移除，键位改在 `th07.toml` |
| 6 面 + Extra + Phantasm 全流程 | 完成 | 8 套 `.std`/ANM/ECL/背景资源齐全 |
| 玩家 3 角色 × 2 机种、全部 12 种 Bomb | 完成 | Bomb 逻辑是数据驱动的 24 个函数 |
| 灵界/Border、Cherry 点、rank、符卡收取与评分 | 完成 | 原版的已知 bug 被刻意保留 |
| 结算、ED、`score.toml` 存档 | 完成 | 纯 TOML（无 LZSS/XOR/校验和） |
| 回放录制/播放、attract demo | 完成 | TOML 文本格式（RLE 输入），不再兼容旧二进制回放；见 [11](11-replay-score-design.md) |
| 音乐（流式 WAV / MIDI 合成）与音效 | 完成 | 三种音乐模式；无音频设备时静音启动 |
| 分辨率无关（窗口整数倍） | 完成 | 640×480 逻辑坐标不变 |
| 暂停 / Retry / Continue / 返回标题 | 完成 | |

### 4.2 现代化改造完成度 [源码 + 旧文档]

| 模块 | 目标 | 状态 |
| --- | --- | --- |
| 数据容器 | PBG4 归档 → 散文件目录 | ✅ 完成（`th07.data/`；ZIP 预留未实现） |
| 配置 | 56 字节二进制结构 → TOML | ✅ 完成（逐字段命名、越界钳制、缺省补齐） |
| 分辨率 | 固定 640×480 → 任意窗口整数倍 | ✅ 完成（离屏 FBO + letterbox） |
| 音频 | miniaudio/winmm → SDL3 + 自研 Mixer/合成 | ✅ 完成（流式 PCM + TinySoundFont） |
| ANM | 二进制 `.anm` + 解释器 → PNG + Lua 协程 | ✅ 完成（运行时不再读 `.anm`） |
| 全屏图 | 31 张 JPEG → RGB PNG | ✅ 完成（`assets/image/`，像素与 JPEG 解码结果一致，运行期不再读 `.jpg`） |
| ECL | 字节码解释器 → Lua 转录 | ✅ 完成：子程序与时间轴都在 `assets/ecl/ecldataN.lua`，运行期不再读 `.ecl`，`th07.data` 中已裁剪 |
| SHT | 二进制机体射击数据 → TOML | ✅ 完成：`assets/sht/ply*.toml`，运行期不再读 `.sht` |
| i18n | Shift-JIS 内嵌串 → 可翻译表 | ❌ 未开始（文本仍为 Shift-JIS 字面量，运行时转换） |
| 资源容器 | 散文件 → 可选 ZIP | ❌ 抽象已就位，读取器未实现 |

### 4.3 本机构建现状 [已验证]

构建目标已切换为 **x86-64 / MSYS2 UCRT64**，并在本机完成全流程：

- 工具链：UCRT64 GCC 16.2 + 原生 CMake 4.5.1 + Ninja 1.13.2；
- 依赖：SDL3 取 MSYS2 静态包（3.4.22），SDL3_image 3.4.10 / SDL3_ttf 3.2.2 / FreeType / Lua 5.4.7 / thdat 从源码构建到 `.tools/static` 与 `.tools/thtk-bin`；
- 结果：52 个源文件全部编译通过，`build/x64/th07.exe` 链接成功（约 23 MB），`build/run/` 组装完成且 `th07.data/` 裁剪到 26 文件。按工作约束不启动游戏窗口，验证用无头手段完成（编译、ECL/SHT/回放/成绩/全屏图数据校验、ANM 逐帧对比、路径审计）。

构建脚本与依赖细节见 [03-构建系统与依赖](03-build.md)。构建系统已移除 MSVC/i686/图标分支，`tools/` 中的过时脚本也已清理。

## 5. 技术上有意思的几点

- **"一个可执行文件"哲学**：SDL3/图片/字体/Lua 全静态链接；字体与 soundfont 以 COFF 目标文件形式嵌入 `.rdata`（不依赖 Windows 资源 API）。`build/run/` 里除了 exe 只剩游戏数据，第三方 DLL 一个都不需要。
- **脚本是源码而非数据**：ANM/ECL 的指令流被转写成可读 Lua（一行一条指令、`goto` 还原跳转、`at(t)` 还原等待）。这既是"现代化"，也是一种**可验证的移植手段**——用原始解释器和转录结果逐指令对比（见 [05](05-scripting.md)）。
- **D3D8 固定管线的软件模拟**：`ZunGraphics` 接口保留 Direct3D 8 的概念（变换矩阵、纹理阶段、渲染状态、RHW 顶点），`GLGraphics` 用一个 GLSL 3.3 着色器复现固定功能行为，而不是重写渲染。
- **刻意的"不现代化"**：结构体布局按原版 `static_assert` 校验（`GameConfiguration` 0x38、`AnmRawEntry` 0x40、`StageReplayData` 0x70800…），随机数发生器是原版算法；回放/存档已改为文本，不再受旧布局影响。

## 6. 许可与免责

- 代码与项目自有资产以 **CC0 1.0** 释出（`LICENSE`）。
- 原版游戏数据（`th07.dat`、`thbgm.dat`、`*.std`、`*.dat`、`*.end` 等仍在用的文件）**不随仓库分发**，需用户自备。例外是项目有意携带的派生内容：MIDI 音乐、原版音乐室评语 `assets/musiccmt.txt`（暂存 Shift-JIS，待 i18n 重写），以及 31 张转为 PNG 的全屏图（版权仍归原作者）。
- 原游戏版权属 Team Shanghai Alice；本项目与原作者无关。
