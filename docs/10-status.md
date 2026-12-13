# 10 · 完成度、已知问题与后续建议

本章把前面各章的结论汇总成"现在到哪一步了、哪里会出问题、接下来做什么"。

## 1. 完成度矩阵

评价分两栏：**功能**（游戏能不能玩、行为是否完整）与**现代化**（是否还依赖 2003 年的格式/平台代码）。

| 子系统 | 功能 | 现代化 | 备注 / 证据 |
| --- | --- | --- | --- |
| 启动/主循环/状态机 | ✅ 完整 | ✅ SDL3 回调式 | `main.cpp`、`Supervisor`、`GameWindow` |
| 窗口/输入 | ✅ 键盘完整 | ✅（手柄移除） | 键位走 TOML；方向键/菜单共用动作；失焦自动暂停 |
| 渲染 | ✅ 全部画面 | ✅ OpenGL 3.3 + 着色器模拟 D3D8 | 分辨率无关；见 [06](06-render.md) |
| 文本 | ✅ 对话/HUD/菜单 | ✅ SDL_ttf 烘焙 + 点阵字 | 字体嵌 exe；SJIS 运行时转换 |
| 音频 | ✅ SE + 流式 + MIDI | ✅ SDL3 后端 | 无设备静音启动；见 [07](07-audio.md) |
| 配置 | ✅ | ✅ TOML | 无旧 `th07.cfg` 迁移；写回非原子 |
| 资源容器 | ✅ 散文件 | ✅（ZIP 预留未实现） | `assets/` 优先，`th07.data/` 兜底 |
| ANM 动画 | ✅ 全部动画可跑 | ✅ 63 个用声明式 JSON；Lua ANM 执行路径已移除 | 默认状态 3936/3936、interrupt 3477/3477 parity |
| 全屏图 | ✅ 31 张 | ✅ RGB PNG（`assets/image/`，逐像素等于 JPEG 解码结果） | 运行期不再读 `.jpg` |
| ECL 敌机 | ✅ 8 关 | ✅ 子程序 + 时间轴全 Lua（运行期不读 `.ecl`） | 见 [05](05-scripting.md) §3 |
| `.std` 关卡 | ✅ | ◐ 数据已转 `assets/std/stageN.json`；渲染/更新仍在 `Stage.cpp` | 旧 `.std` 不再进入运行数据 |
| `.sht` 机体 | ✅ | ✅ 已转 TOML（`assets/sht/ply*.toml`） | 运行期不再读 `.sht` |
| `msg*.dat` 对话 | ✅ | ✅ 已转 `assets/msg/msgN.json`（`MsgModern` 重建消息布局） | 运行期不再读 `.dat` |
| `*.end` ED/staff | ✅ | ✅ 已转 `assets/end/*.json`（`EndModern` 重建命令流） | 运行期不再读 `.end` |
| 回放 | ✅ 录制/播放/演示 | ✅ TOML 文本（RLE 输入）；demo 已迁移 | 见 [11](11-replay-score-design.md) |
| `score.toml` | ✅ | ✅ 纯 TOML | 不再有 LZSS/XOR/校验和 |
| 主菜单/选项 | ✅ | ◐ 键位菜单被移除 | 改窗口/位深会退出而非重启 |
| 结算/ED/音乐室 | ✅ | ✅ | 音乐室无解锁机制 |
| i18n | ❌ | ❌ | 仍是 Shift-JIS 字面量 + 转换 |
| 调试/验证工具 | ◐ 文档完整 | ❌ 多数不可复现 | headless harness / ANM 验证工具缺失 |

**结论**：作为"游戏"它已经完整（旧文档称移植基底已验证可玩，本工程在其上做了现代化）；作为"持续演进的现代代码库"，剩下的硬骨头是 **i18n**、**可复现的验证链**，以及一批结构/工具债。

## 2. 验证状态说明

- 【源码可确认】数据结构、调用关系、脚本/资产格式、构建脚本行为——这些在源码里可以直接核对。
- 【构建已验证】x86-64 全流程构建成功（49 个源文件、静态链接 exe、`build/run` 组装），`th07.data` 裁剪到 26 文件。按当前工作约束不启动游戏窗口，验证改用无头手段：ECL 资产逐字段比对；SHT TOML 用游戏自己的读取器逐字段比对；demo 回放与成绩 chunk 的编码/解码往返验证；31 张全屏图与归档 JPEG 的解码像素逐张比对；63 个 ANM 动画的 JSON 播放器与旧 Lua oracle 默认状态 3936/3936、interrupt 3477/3477 一致；以及源码路径字面量审计。细节见 [03-build.md](03-build.md) §6。
- 【旧文档证据】"移植基底已验证可玩"、"ECL 逐指令比对通过"——来自被删除的设计文档（`0088d9a:docs/*`）和提交历史，无法在当前树复现。
- 【仍需运行时确认】完整通关、画面/声音实际效果、回放跨版本行为、ANM 条件跳转的可见影响大小——尚未逐项实测。

## 3. 已知问题（按影响排序）

### 3.1 P0：构建环境（已解决）

本轮已把构建切到 x86-64 并完成环境准备，以下均已就绪：

1. 安装 UCRT64 工具链、SDL3 静态包、**原生** UCRT64 CMake/Ninja（`mingw-w64-ucrt-x86_64-{gcc,sdl3,cmake,ninja}`）。
2. `tools/fetch_sources.sh` 通过 `C:\msys64\home\PhiLia093\.ssh` 的 key 拉取 SDL_image/SDL_ttf+FreeType/lua/thtk。
3. `tools/build.sh --deps` 生成 `.tools/static/{libSDL3_image.a,libSDL3_ttf.a,libfreetype.a,liblua54.a}` 与 `.tools/thtk-bin/thdat.exe`。
4. `tools/build.sh` 构建 `build/x64/th07.exe` 并组装 `build/run/`。

遗留的环境注意事项：必须使用**原生 UCRT64 CMake**（MSYS 的 `/usr/bin/cmake` 会把系统识别成 MSYS，导致 FreeType 走 Unix 分支而失败）；升级 SDL3 包后建议一并重跑 `--deps`。

### 3.2 P1：正确性 / 数据兼容

| 问题 | 影响 | 位置 |
| --- | --- | --- |
| **ANM 条件跳转未被 Lua 分支** | `stg1enm` 的死亡贴图四选一、`etama` 的两处随机分支退化为固定分支；不影响流程/碰撞 | `assets/anm/stg1enm/animation.lua:320,324,328`、`assets/anm/etama/animation.lua:754,1104`；运行时见 `AnmScript.cpp` 忽略 `OpResult::Restart` |
| `e:OP141` 无名 | 每次执行记一条错误日志并 no-op（18 处调用）；行为接近原版但不可观测 | 资产 + `EclScript` 名字表 |
| **配置写在只读目录会启动失败**；写回非原子 | 绿色版通常没问题；崩溃可能损坏配置 | `FileSystem`、`Supervisor::LoadConfig` |
| **音频双重重采样** | 48 kHz 设备上音高/速度约偏 8.8% | `AudioService::RenderFrames` + `SDLBackend` |
| BGM 循环越界 | 循环接缝可能带出下一轨开头（最多约 0.37 s） | `BgmStream::Refill` |

### 3.3 P2：健壮性 / 行为细节

- 音频线程内存分配（`Mixer::Render`、`MidiSynth::Mix`）；跨线程状态非原子。
- MIDI：循环点按硬编码 120 BPM 计算；鼓通道未初始化打击乐；`MUSIC_OFF` 不停 MIDI；`FadeOutMusic` 的 MIDI 分支为空。
- 设置项无效：`play_sounds`、`preload_bgm`；`SetVolumes` 无调用者；`frameskip` 只影响 FPS 显示；`use_16bit_textures`/`force_back_buffer_clear`/`force_reference_render` 等只记录。
- 全新运行 RNG 种子恒为 0（`TH07_DEBUG_RNG` 不存在）；同版本内自洽，但不复现原版随机序列。
- `ZunTimer::Increment` 在 `forceIntegerTimer` 下会多走一格，且该标志永不清除（妖梦减速结束后计时器永久加速一倍）——旧文档未记录，属潜在 bug。
- GL 状态缓存按 20 字节 stride 冲突（`RenderVertexInfo` vs `VertexDiffuseXyzrhw`）；`Draw3` + `noVertexBuffers` 的纹理因子陈旧。
- Lua 状态从不关闭；一次完整游玩累积最多 63 个 ANM 状态。
- `AssetStore`：ZIP 未实现；`Exists/List` 不看 `assets/`；`assets/` 中的空文件会阻止回退。
- 死代码：`TH07_HEADLESS` 分支、`EclHost.hpp`、`Stage::DrawColoredQuad`、`MainMenu::UpdateMenuDigits`、`isTimeStopped` 路径、`ZUN_RESTART_*` 协议、多个 `unused_*`。
- 时间轴/模板的若干数组访问无边界检查（出厂数据安全）；`.sht` 的 TOML 读取已做 level 范围与回调索引检查。

### 3.4 P3：构建系统与文档债

本轮已清理：MSVC/i686 两套脚本、图标与 RC、失效的 ANM 转换工具、过期测试脚本、`extract_assets.py`、`embed_binary.py` 的 i386 假设均已处理（见 [03-build.md](03-build.md) §7）。

仍然存在的：

- `docs/` 在 HEAD 被删除（本套文档已重建；`assets/README.md` 也已按现行 ECL/SHT 格式重写，链接指向 `docs/05-scripting.md`）。
- `test/` 的 headless 对比链不可复现（缺 `.tools/headless/`、`test/vm/`、`EclDebug.hpp`）。
- exe 没有图标/版本资源——这是清理后的**有意取舍**，不是缺陷。
- SDL3 直接用 pacman 静态包，与源码构建的 SDL_image/SDL_ttf 之间存在版本耦合：包升级后需 `--deps` 重编。
- `build_sdl_extras.sh` 对 vendored FreeType 的安装位置做了兼容处理（SDL_ttf 未安装时从构建树复制），属于对上游行为的补丁。

## 4. 旧文档勘误（相对当前 HEAD）

恢复的旧文档仍有参考价值，但以下内容已经过时，本套文档已按源码修正：

| 旧文档说法 | 当前实际 |
| --- | --- |
| 音频后端是 `WasapiBackend`（独占优先） | HEAD 换成了 SDL3 音频后端（`backend/SDLBackend.cpp`），WASAPI 后端已删除 |
| 字体放在 Windows 资源段，用 `FindResourceW` 读 | 字体改成 COFF 目标文件（`th07_font` 符号）嵌入 `.rdata`；图标/RC 分支已在本轮清理中移除 |
| ECL：二进制解释器已移除，游戏运行 Lua | 子程序与时间轴现已全部转写进 `assets/ecl/`，运行期不再读 `.ecl` |
| ROADMAP 表格里 Stage 7（ECL）"Planned" | 已完成：子程序 + 时间轴转写，二进制解释器与 `.ecl` 读取都删除 |
| `TH07_ANM_DEBUG`/`TH07_ANM_LUA_OFF` 等调试开关 | 已移除；只有 `TH07_RENDER_SCALE` 仍有效 |
| `Lzss` 用于读 `.anm` | ANM 已不读二进制；LZSS 也不再被回放/成绩档使用（文本格式），代码留待清理 |
| `assets/README.md`：ECL 2–8 未转换、35/36 手写、`e:compare` API | 均已过时，见 §3.4 |
| `docs/` 存在 | HEAD 已删除，需从 `0088d9a` 恢复 |

## 5. 建议的后续路线

按"先让东西可运行、再修正确性、最后做长期改造"排序：

1. **环境与构建**（已完成）：按 [03-build.md](03-build.md) 装 UCRT64 依赖、`bash tools/build.sh --deps`。由于工作约束不允许启动游戏窗口，回归基线改为无头数据校验（编译 + Lua 资产/二进制对比 + 路径审计），不使用"跑一局/录回放"。
2. **修 3 个高价值小问题**（1–2 天）：
   - ANM 条件跳转：给运行时加 `took_jump` 等价查询，生成器补分支与目标标签（影响面小、可对照原版动画）。
   - 音频双重采样：只保留一层重采样（推荐让设备接受 44.1k，否则 mixer 不重采样、交给 SDL）。
3. **STD 舞台数据**（已完成）：8 关 `.std` 已转成 `assets/std/stageN.json`，`StdModern` 装载；原 `.std` 已从运行数据裁剪。
4. **`.sht` 射击数据**（已完成）：已转成 `assets/sht/*.toml`，加载器改为 `Toml`；原 `.sht` 已从运行数据裁剪。MSG/END 也已转成 `assets/msg/`、`assets/end/` 的 JSON；剩余的原版数据主要是仍需 Shift-JIS 路径的文本资源和配置/回放格式。
5. **恢复可验证的回归链**：重建 headless harness（原解释器已删，可改为"录制基线 + 重放比对"，或从 git 历史恢复旧 harness 以验证历史数据），至少让 ECL/ANM 的修改有自动化判据。
6. **i18n**（规划中的最大工程）：抽取所有 Shift-JIS 用户可见串（菜单、对话、ED、符卡名、音乐室评语）到带 id 的表；`musiccmt.txt` 的 UTF-8 需求会推动 `TrackDescriptor` 扩容与解析器边界检查。
7. **清理与结构**（长期）：合并两套日志、去掉 `TH07_HEADLESS`/`EclHost` 等死代码、把 `AsciiManager` 三职拆分、把 `Gui` 的对话 VM 独立、把 `render/` 对 `script/` 的顶点类型依赖解开。

## 6. 想深入某一部分时从哪开始

| 想知道 | 先看 |
| --- | --- |
| 一帧是怎么跑起来的 | `src/core/GameWindow.cpp` 的 `Render()` → `src/core/Chain.cpp` → `src/core/Supervisor.cpp` 的 `OnUpdate` |
| 菜单怎么切换 | `Supervisor::OnUpdate` 的状态 switch + `MainMenu.cpp` |
| 一个敌机为什么这么动 | `assets/ecl/ecldataN.lua`（Lua）→ `EclScript.cpp` → `EclManager::ExecuteInstruction` → `BulletManager`/`EnemyManager` |
| 一个动画怎么播 | `assets/anm/<name>/animation.lua` → `AnmScript.cpp` → `AnmOp.cpp` → `AnmManager` 绘制 |
| 画面怎么画出来 | `src/render/GL.cpp` 的 shader 与 `SwapBuffers`；`ZunGraphics.hpp` 对照 D3D8 概念 |
| 配置/存档/回放 | `src/data/ConfigFile.cpp`、`ReplayFormat.cpp`、`ReplayManager.cpp`、`ScoreFormat.cpp`、`ResultScreen.cpp` |
| 构建/依赖怎么工作 | `CMakeLists.txt`、`tools/build.sh`、`tools/build_sdl_extras.sh`、[03](03-build.md) |

## 7. 结语

这个仓库最特别的地方在于它同时是三种东西：一个**能玩的游戏**、一个**反编译重建的档案**、一个**正在进行中的现代化改造**。三者互相约束——"保持行为一致"让重构必须可验证，"可验证"又依赖原版格式与数据。读代码时如果看到奇怪的 `goto`、`unused_*`、重复函数，先假设它是刻意的；本套文档里标注的"已知问题"与"刻意的遗留"要分开对待。

最后提醒：本套文档的前九章是**源码阅读的产物**；构建/启动部分已在 2026-12 实测（x86-64）。建议后续把 §2 里标为【仍需运行时确认】的条目逐条实测，并把结果补回本文档。
