# OpenSTG 文档

这一套文档是对 **OpenSTG**（东方妖妖梦 ～ Perfect Cherry Blossom，TH07 的现代化重制/移植工程）当前代码库的完整阅读记录：它是什么、代码怎么组织、每一层怎么工作、资源从哪来、怎么构建、做到了什么程度、还有哪些坑。

文档基于当前 HEAD `79aedd5`（"port to GLIBC"，2026-12-12）的源码，以及对被删除旧文档的恢复（见下）。**本轮没有执行任何构建**，因此涉及"运行时才能确认"的结论会在文中标注。

## 项目速览

| 项 | 内容 |
| --- | --- |
| 项目 | 東方妖々夢 ～ Perfect Cherry Blossom（TH07，2003）的现代 C++17 重制 |
| 起点 | `some100/th07` 的 `reallyportable` 分支——一个已验证可玩的 SDL3 + OpenGL 移植版（源自 TH07 的反编译重建） |
| 本工程做的事 | 保留"字节级还原"的游戏逻辑，替换平台层与数据格式：SDL3、OpenGL 3.3、TOML 配置、loose-file 资源、ANM/ECL 转 Lua、新音频子系统 |
| 语言/标准 | C++17（游戏代码全 C++；构建期编译的 SDL_image/SDL_ttf/Lua/thdat 为 C） |
| 图形 | 桌面 OpenGL 3.3 core；内部分辨率恒为 640×480，按窗口整数倍放大 |
| 平台 | Windows 64 位；MSYS2 UCRT64（GCC x86-64 + 原生 CMake/Ninja） |
| 链接 | SDL3 / SDL3_image / SDL3_ttf / FreeType / Lua 5.4 全部静态链接；可执行文件只依赖 Windows 系统 DLL |
| 许可 | CC0 1.0（`LICENSE`；重建代码来自 some100 及贡献者，原游戏版权属上海爱丽丝幻乐团） |
| 规模 | 116 次提交；`src/` 116 个文件约 4.4 万行；`assets/` 291 个文件约 43 MB；原版数据 `th07.dat` 23.8 MB + `thbgm.dat` 444.5 MB |
| 当前状态 | 游戏功能完整（标题→菜单→8 个关卡→结算/ED、音乐室、回放、存档）；现代化改造大部分完成；**已在本机完成 x86-64 构建与无头验证**（按工作约束不启动游戏窗口，详见 [03](03-build.md)） |

## 文档索引

工作约束与速记（构建命令、禁止事项、当前状态）见 [docs/.CLAUDE.MD](.CLAUDE.MD)；下面是理解项目的正文。

| 文档 | 内容 |
| --- | --- |
| [01-项目概览](01-overview.md) | 项目定位、来源、仓库结构、提交历史反映的改造阶段、完成度总览 |
| [02-架构与运行流程](02-architecture.md) | 分层结构、`Chain` 回调链、`Supervisor` 状态机、固定步长主循环与插值、模块交互 |
| [03-构建系统与依赖](03-build.md) | 两套工具链、依赖精确版本、从零构建步骤、产物与运行目录、本机现状与缺口 |
| [04-资源与数据管线](04-assets.md) | `th07.dat`/`thbgm.dat`、thdat 提取、`assets/` 覆盖模型、运行时文件清单、一次性转换工具 |
| [05-脚本系统（ANM/ECL）](05-scripting.md) | ANM 现代化与 ECL Lua 的迁移历史、运行时加载、验证方法与已知缺口 |
| [06-渲染与图形](06-render.md) | D3D8 风格 `ZunGraphics` 接口、GL 3.3 实现、着色器、FBO 缩放、状态缓存、文本两条路径、截图 |
| [07-音频](07-audio.md) | `AudioService`/`Mixer`/`BgmStream`/`MidiSynth`、SDL 后端、`se.pcm`/`bgm.toml`、音乐模式与缺陷 |
| [08-数据层与界面](08-data-ui.md) | TOML 配置、回放 `.rpy`、`FileSystem`/`AssetStore`、各界面与状态流转、HUD 与文字系统 |
| [09-游戏逻辑](09-gameplay.md) | `GameManager`、`Player`、`EnemyManager`、`BulletManager`、`ItemManager`、`EffectManager`、`Stage`、`BombData` |
| [10-完成度与问题清单](10-status.md) | 按子系统的完成度矩阵、已验证证据、已知缺陷（按影响排序）、文档勘误、后续建议 |
| [11-回放与成绩文本格式](11-replay-score-design.md) | `.rpy` 与 `score.toml` 的 schema、编解码模块、demo 转换与无头验证 |
| [12-ANM 动画现代化计划](12-anm-modern-plan.md) | 63 个动画/984 条 stream 的语义调研、声明式 schema、转换/迁移记录与验证结果（已实现） |
| [dev/ANM 动画手册](dev/anm/README.md) | 面向开发者的从零教程、JSON 格式参考、运行时/状态机、配方、接入与排错 |
| [dev/STD 舞台数据](dev/std/README.md) | 8 关舞台对象/实例/相机脚本的 JSON 格式、加载与重新生成 |
| [dev/MSG 与 END](dev/msg-end/README.md) | 关卡对话 `msgN.json` 与 ED/staff `end/*.json` 的 schema、文本编码和加载 |
| [dev/i18n 调研](dev/i18n/README.md) | 玩家可见文本清单、英文来源、结构差异和键名/本地化资产方案 |

## 阅读约定

- **证据等级**：`[源码]` 表示可直接在源码/资产中核对；`[旧文档]` 表示依据被删除的设计文档（见下）或提交历史；`[推断]` 表示需要构建运行才能最终确认。正文中不逐条标注时，以"代码可查证"为默认。
- 路径写法：源码用 `src/xxx.cpp`，资产用 `assets/anm/<name>/animation.json`，构建产物用 `build/run/`。
- 行号引用形如 `src/main.cpp:37`，对应 HEAD `79aedd5`。

## 关于"旧文档"

`docs/` 目录在最后一次提交 `79aedd5` 中被整体删除（同一提交引入了 MSYS2/MinGW 构建路径）。上一版设计文档（`ARCHITECTURE.md`、`ANM.md`、`ECL.md`、`AUDIO.md`、`GAME.md`、`RESOLUTION.md`、`ROADMAP.md`、`SRC_MAP.md`、`README.md`）仍可从 git 恢复：

```bash
git show 0088d9a:docs/README.md
git show 0088d9a:docs/ARCHITECTURE.md
# 一次导出全部：
mkdir -p /tmp/olddocs
for f in ANM ARCHITECTURE AUDIO ECL GAME README RESOLUTION ROADMAP SRC_MAP; do
  git show "0088d9a:docs/$f.md" > "/tmp/olddocs/$f.md"
done
```

本套文档在恢复这些旧文档的基础上，逐项对照当前源码做了修正（旧文档在音频后端、字体嵌入方式、ECL 二进制依赖、ROADMAP 状态等处已经过时）。`assets/README.md` 中指向 `docs/ANM_TEXT_DESIGN.md`、`docs/ECL.md` 的链接目前是悬空的，本套文档是它们的继任者。

## 快速开始（构建）

完整步骤见 [03-构建系统与依赖](03-build.md)。当前机器上最短路径（MSYS2 UCRT64）：

```bash
# 1) 工具链与系统静态库
pacman -S --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-sdl3 \
                   mingw-w64-ucrt-x86_64-cmake mingw-w64-ucrt-x86_64-ninja
# 2) 第三方源码到 .tools/src（默认 SSH，失败自动 HTTPS）
bash tools/fetch_sources.sh
# 3) 构建 SDL_image/SDL_ttf/FreeType、Lua 5.4、thdat，再构建游戏并组装
bash tools/build.sh --deps
# 4) 运行
./build/run/th07.exe
```

构建产物是自包含的：`build/run/` 内除 `th07.exe` 外只需 `assets/`、`thbgm.dat`（字体与 soundfont 已嵌入 exe；不需要任何 SDL/编译器 DLL）。
