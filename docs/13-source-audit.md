# 13 · 源码审计与优化建议

本文是对 `src/` 当前 114 个文件（约 43,341 行）的静态审计，目的是给后续源码优化提供一张可执行的地图：每个文件做什么、和谁耦合、哪里重复、哪里可能出错、哪些可以合并或拆分。

方法：逐文件阅读 + 调用点 grep + 头文件依赖/重复代码扫描。没有运行游戏，也没有修改代码；`file:line` 是审计时的当前工作树。带“可能/需验证”的条目是静态可达、但未做运行时复现的结论。

## 1. 结论摘要

**总体判断**：功能层已经足够完整；主要问题不是“缺功能”，而是历史重建代码与现代层叠在一起后的**所有权、边界和重复**问题。

最值得先处理的 10 个问题：

1. `Log::Append` 对同一个 `va_list` 先 `vsnprintf` 再 `va_copy` 后再次使用，属于未定义行为（`core/Log.cpp:40-53`）；所有日志都受影响。
2. ECL 的 ex-instruction 指针在 `EclScript::Drop` 释放后仍可能被 `EclManager::UpdateFrame` 调用，存在 use-after-free（`script/EclScript.cpp:515-529`、`script/EclManager.cpp:2101-2104`）。
3. `EnemyManager::OnUpdate` 的 bomb-freeze 路径跳过 `playedDamageSound` 初始化，随后读取未初始化值（`game/EnemyManager.cpp:658-665`、`:1029-1035`）。
4. `MsgModern` 在 UTF-8 文本恰好填满 `arg_size` 时不写 NUL，`Gui` 随后把该缓冲区当 C 字符串/格式串使用（`ui/MsgModern.cpp:131-166`、`ui/Gui.cpp:852-855`）。
5. `ResultScreen` 既定义存档 chunk 布局，又读 `score.toml`；损坏/截断文件可能触发无界遍历（`ui/ResultScreen.cpp:161-316`）。
6. 固定对象池耗尽时返回池尾哨兵而不是错误；ECL 传来的 effect/laser/boss 索引多数没有边界检查（`game/*Manager.cpp`、`script/EclManager.cpp`）。
7. 音频回调在音频图初始化完成前就可能运行，BGM/MIDI 状态跨线程无同步；非 44.1 kHz 设备还会双重 resample（`audio/*`）。
8. GL 初始化失败路径存在未初始化 context、double destroy 和资源泄漏（`render/GL.cpp:194-217`）。
9. `ZunTimer::Increment/Decrement` 缺少 `else`，`forceIntegerTimer` 下会一次推进两帧（`core/Supervisor.cpp:693-755`）。
10. `ConfigFile` 有一个字段解析后丢弃，`Supervisor`/`GameWindow` 还会覆盖已加载的设置；回放保存有名字截断、NaN 和转义不完整问题。

**最明确的合并方向**：

- 四个日志入口 → 一个 `Log`；
- `ReplayFormat`/`ScoreFormat` 的 TOML 读写 helper → 一个 `TomlCodec`；
- `MsgModern`/`EndModern`/`StdModern` 的 JSON 资源加载/op 表 → 一个共享 loader；
- 12 个 Bomb 的重复 wrapper、`Player`/`Enemy`/`Bullet` 的大文件 → 按职责拆分；
- `AsciiManager` 的三种职责、`Gui` 的对话 VM、`MainMenu`/`ResultScreen` 的多屏逻辑 → 拆开；
- `AnmManager`/`EclManager` 的寄存器访问器 → 共享 `RegisterMap`；
- `AssetStore` 的 ZIP/`g_AssetRoot` 残留、`GameErrorContext`/`Supervisor::DebugPrint` 包装、`EclHost.hpp` → 删除。

## 2. 全局结构

### 2.1 分层与真实依赖

```
main.cpp
  → Supervisor / GameWindow / Chain
      → GameManager / MainMenu / Stage / Player / Enemy / Bullet / Gui ...
          → AnmManager / AnmModern / EclManager / EclScript
              → ZunGraphics → GLGraphics
              → AudioService
          → data/AssetStore / ConfigFile / Replay* / Score*
```

名义上的 `core → data → game/script → ui` 并不是严格单向的：

- `core/GameWindow.cpp` 直接 include `script/`、`game/`、`ui/`、`audio/`、`render/`，同时持有主循环；
- `core/Supervisor.cpp` include 9 个 game/UI 头，是状态机的实际中心；
- `data/ScoreFormat.cpp` include `ui/ResultScreen.hpp`，`data/ReplayManager.cpp` include game/UI；
- `core/GameErrorContext.hpp` 为了旧调用点把 SDL 和 `data/FileSystem.hpp` 暴露给 18 个 includer；
- `core/ZunTimer.hpp` include `core/Supervisor.hpp`，使所有计时器使用者都拖入全局 app/config/render 头。

头文件 include 扇入最高的几个：`core/inttypes.hpp`（43）、`core/Supervisor.hpp`（27）、`core/ZunResult.hpp`（25）、`script/AnmManager.hpp`（23）、`core/Chain.hpp`（23）、`game/GameManager.hpp`（22）。没有发现头文件 include 环，但逻辑环和“core 反向依赖上层”是真实存在的。

### 2.2 全局状态与 Chain

所有游戏管理器都是文件级单例：`g_GameManager`、`g_Player`、`g_EnemyManager`、`g_BulletManager`、`g_ItemManager`、`g_EffectManager`、`g_Stage`、`g_BombData[6]`。对象池是内联固定数组，生命周期靠 `memset + AddedCallback/DeletedCallback`，没有真正的所有权边界。

`Chain` 用两个按优先级排序的侵入式链表驱动每帧 calc/draw。优点是没有“主循环函数”，与 SDL3 回调模型贴合；缺点是：

- 所有结果用裸整数/枚举混用，`EXIT_GAME_ERROR` 既表示错误又表示重启请求；
- `Cut` 的所有权规则混用全局元素和堆元素；
- 管理器之间通过 `g_*` 直接互写，重排优先级会改变玩法；
- 大量 `BREAK` 被当作暂停/降帧手段，而不是错误路径。

### 2.3 体量与热点

最大的文件（行数，审计时）：

| 文件 | 约行数 | 性质 |
| --- | ---: | --- |
| `game/Player.cpp` | 2,699 | 移动/射击/碰撞/Bomb/Border/数据加载 |
| `ui/ResultScreen.cpp` | 2,466 | 成绩/符卡/名字/回放/统计 |
| `script/EclManager.cpp` | 2,310 | 159 个 opcode + 符卡 + 加载 |
| `ui/MainMenu.cpp` | 2,266 | 标题/菜单/回放/选项/成绩入口 |
| `script/AnmManager.cpp` | 2,126 | 资源表 + VM 更新 + 绘制 |
| `ui/Gui.cpp` | 1,863 | HUD + 对话 VM + 结算 + 转场 |
| `audio/tsf.h` | 1,795 | 第三方单头文件 |
| `game/BulletManager.cpp` | 1,614 | 弹/激光/命令状态机 |
| `game/BombData.cpp` | 1,602 | 12 种 Bomb |
| `game/EnemyManager.cpp` | 1,539 | Enemy + ECL 宿主 |

这 10 个文件约占 `src/` 的一半，是拆分的首要目标；但它们同时也是行为最敏感的区域，拆分必须配回归数据，而不是纯手工移动。

## 3. 跨文件冗余与合并候选

### 3.1 日志/错误入口（高优先，低风险）

当前有四套入口到达同一个 `Log`：

- `Log::Info/Fatal`；
- `GameErrorContext::Log/Fatal`（3 行转发）；
- `Supervisor::DebugPrint`（另一个转发）；
- `ConfigFile.cpp` 的 `#define SDL_Log Log::Info`。

`GameErrorContext` 的现存价值只是让旧调用点不改名；它还把 SDL/FileSystem 头暴露给 18 个文件。建议：

1. 先把 `GameErrorContext` 改成 `Log` 的薄兼容层，移除 SDL/FileSystem include；
2. 把 `Supervisor::DebugPrint` 调用点替换为 `Log::Info`；
3. 删除 `SDL_Log` 别名，直接调用 `Log`；
4. 最终删除 `GameErrorContext` 的全局实例。

同时修 `Log` 的 `va_list` 使用：先 `va_copy` 两份，再分别 `vsnprintf`/`SDL_LogMessageV`，不要复用已消费的 list。

### 3.2 TOML 读写 helper（中优先，低风险）

`data/ReplayFormat.cpp` 与 `data/ScoreFormat.cpp` 各有一份几乎相同的 `GetInt/GetFloat/GetText/CopyFixed/FixedString/AppendEscaped`（ReplayFormat:17-86，ScoreFormat:17-82）。它们都只处理扁平 TOML。

建议提取 `data/TomlCodec.hpp/.cpp`：

- `ReadInt/ReadFloat/ReadString`（带默认值和范围）；
- `CopyFixed`/`FixedString`；
- `AppendQuoted`/转义（统一处理 `"`、`\`、换行、控制字符）；
- `ReadIntArray`/`WriteIntArray`。

`Json` 和 `Toml` 的字符串转义也可以共享一个 `TextEscape` helper，但不要强行合并两个 parser：JSON 和 TOML 的语法/错误定位不同，合并收益低于风险。

### 3.3 现代资源 loader（中优先）

`MsgModern`、`EndModern`、`StdModern` 都做同一类事：

- 从 `assets/` 读 JSON；
- 校验 `format`；
- 把 JSON 事件映射成 legacy 指针/字节流；
- 用 `malloc` 返回，调用方 `SAFE_FREE`。

当前各自实现 `FindOp`/`Build`/路径 basename 处理；`audit` 的 10-line clone 扫描显示 `StdModern` 与 `MsgModern` 有 16 个相同窗口，`EndModern` 与 `MsgModern` 有 3 个。

建议先提取：

- `ReadJsonAsset(path, format, error)`；
- `SplitAssetName(path, dir, name)`；
- `OpTable`（`name → opcode/定义`）和 `FindOp`；
- `MallocBuffer` 或 `std::vector<u8>` 的所有权约定。

不要做一个“万能 ModernLoader”：三种格式的事件语义不同，只共享读取、op 查找和输出 buffer 生命周期。

### 3.4 回放保存（中优先）

`ReplayManager::SaveReplay` 与 `SaveReplay2` 约 70% 相同；槽位计算 `currentStage → replay slot / phantasm→6` 重复了 5 次。建议：

- 提取 `ReplaySlotForStage(stage)`；
- 合并两个保存函数的公共前半段（构造 header/config/stage）；
- 提取 `FinalizeReplayFile`（写文件、错误处理、关闭）；
- 修 `memcpy(name, "NO NAME", 4)` 的截断、`fpsAccumulator == 0` 的 NaN、名字/日期完整转义和 `SDL_WriteIO` 返回值检查。

### 3.5 UI（高优先，收益大）

- `AsciiManager.cpp` 同时是点阵文本 spool、暂停/Retry 菜单、Cherry/Boss 标记和 popup 池；建议拆 `AsciiTextQueue`、`PauseRetryMenu`、`HudMarkers` 三部分，至少先把菜单状态机移出。
- `Gui.cpp` 的对话 VM（`RunMsg`/`DrawDialogue`）与 HUD/结算/转场混在一起；建议拆 `GuiMessagePlayer`，保持 `Gui` 只做 HUD/绘制协调。
- `MainMenu.cpp` 的标题/开始/练习/回放/选项/成绩入口是多个屏幕状态机；建议按 `MenuScreen` 拆文件，保留 `MainMenu` 作为 chain 入口/共享动画。
- `ResultScreen.cpp` 的分数页、结算、符卡列表、名字输入、回放保存、统计各成一屏；建议至少拆出 `ResultScorePage`、`ResultSpellcardPage`、`NameEntry`、`ReplaySave`。
- 名字输入逻辑在 `ResultScreen.cpp:1022-1133` 与 `1337-1450` 已出现两份（含 `WEIRD_ASS_LOOP_WITH_GOTO*` 标签），应合并为一个 editor。
- `MainMenu`/`ResultScreen` 都重复“枚举 `th7_NN.rpy` 槽位”；可共享 `ReplaySlots` helper。
- `AsciiManager` 与 `Gui` 都有格式化文本/数字补零逻辑；可共享 `FormatScore`/`PadNumber`。

### 3.6 game/（高优先）

- `BombData.cpp` 的 12 个 Bomb wrapper 结构高度重复：持续时间/无敌/Cherry/盒生成/立绘/震屏。可以先提取 **公共序/收尾**（`BeginBomb`/`EndBomb`/`SpawnBoxes`），再考虑按角色拆文件；不建议直接机械拆 12 份。
- `Player.cpp` 可拆：`PlayerShot`（射击/子弹）、`PlayerCollision`、`PlayerBombBorder`、`ShtData` loader（移到 `data/`）；`ShtData::LoadShtData` 现在在 `Player.cpp:2458-2699`，与玩家逻辑无关。
- `BulletManager.cpp` 可拆：spawn、command state machine、laser、draw；`ItemManager` 的 update/draw 目前由 BulletManager 驱动，应把 ItemManager 改为独立 chain 元素或显式 owner，而不是在 BulletManager 的 callback 里调用。
- `EnemyManager.cpp` 可拆：spawn/damage/death/trail；`Stage.cpp` 可拆：STD 加载、脚本 VM、背景绘制。
- `StdModern` 与 `StdRaw*` 的兼容布局应在 `Stage` 外形成明确的“加载 → 运行时”边界；当前 `StdRaw*` 仍被 `static_assert` 固化，属于有意的兼容层，不要顺手改布局。

### 3.7 script/（高优先）

- `AnmManager` 与 `EclManager` 各有一套 `GetVar/GetFloatVar/GetVarValue/GetFloatVarValue`（约 700 行镜像）；建议提取 `RegisterMap`/`RegisterAccessor`，两个宿主只提供寄存器存储和默认值。
- `EclManager::ExecuteInstruction` 的 159-case switch 建议改为 `OpcodeHandler[]` 表 + 小型 handler 函数；这也会逼迫补齐 opcode 0/127/141 的默认行为。
- `EclOpcodeNames` 是手维护的名字表，建议从同一份 opcode 元数据生成，避免 127/141 空洞。
- `EclHost.hpp` 没有任何实现/调用，且 `test/host/EclHost.hpp` 还有一份不兼容副本，直接删除。
- `EclScript::Note` 构造后丢弃、`g_insideCall` 永不为真、`g_jumped` 只写不读，都是死状态；删除或真正接入。
- `AnmModern` 的播放状态用 `AnmVm*` 作 key 且 `AnmVm::AssignVm` 会 memcpy VM；建议给 VM 稳定的 id/owner，避免复制后悬挂。

### 3.8 数据/平台（中优先）

- `AssetStore` 的 `Container::Zip`、`g_AssetRoot`、`g_ArchivePath` 是已放弃的 fallback 残留；`g_AssetRoot` 从未赋值，`Read` 的双路径注释也已过时。直接简化为“`assets/` 单根”。
- `AudioBackend` 只有一个实现、一个工厂，且“谁 resample”在接口注释和 Mixer 实现之间矛盾；建议先统一契约（推荐 backend 只提供设备，Mixer 输出设备采样率；或 backend 负责转换），再决定是否保留抽象。
- `GLGraphics` 与 `ZunGraphics` 只有一个实现；接口对测试有价值，但 GL 的 `ctx` 未初始化、失败路径 destroy 两次，需要先修生命周期，再考虑接口简化。
- `GameErrorContext`/`ZunTimer`/`GameWindow` 的头文件依赖倒置是低风险、可独立完成的结构清理。

## 4. 潜在问题清单（按优先级）

> 这是静态审计的候选清单，不是已复现的 bug 列表。P0 建议优先复现/修复。

### P0：可能崩溃、UB 或存档损坏

| # | 问题 | 证据 | 建议 |
| --- | --- | --- | --- |
| 1 | 日志 `va_list` 复用 UB | `core/Log.cpp:40-53` | 两份 `va_copy`，分别消费 |
| 2 | ECL exInstr use-after-free | `script/EclScript.cpp:515-529`、`script/EclManager.cpp:2101-2104` | Drop 时清 `func`/`eclExInstr`；RunCallback 不恢复悬挂指针 |
| 3 | Enemy freeze 路径读未初始化 `playedDamageSound` | `game/EnemyManager.cpp:658-665,1029-1035` | 每个 enemy 循环开始统一初始化 |
| 4 | MSG 文本无 NUL / 当格式串 | `ui/MsgModern.cpp:131-166`、`ui/Gui.cpp:852-855` | 文本 buffer 留 `+1` NUL，或 Draw 使用显式长度 |
| 5 | 损坏/截断 score chunk 无界遍历 | `ui/ResultScreen.cpp:161-316` | 校验 `th7kLen`、指针范围、终止条件 |
| 6 | 池满返回哨兵后被解引用 | `game/EnemyManager.cpp:112/160`、`BulletManager.cpp:602-663`、`ItemManager.cpp:119`、`EffectManager.cpp:535/600` | 返回 null/错误并检查；ECL 索引 clamp |
| 7 | 音频启动竞态/双重重采样 | `audio/AudioService.cpp:71-92`、`audio/Mixer.cpp:273-345`、`backend/SDLBackend.cpp:44-80` | 先初始化图再启动设备；统一 resample 所有权 |
| 8 | GL 失败路径 context 未初始化/double destroy/泄漏 | `render/GL.cpp:194-217,280-299`、`GL.hpp:382` | 初始化 `ctx=nullptr`，单一 cleanup 路径 |
| 9 | `ZunTimer` 双推进 | `core/Supervisor.cpp:693-755` | 第二个 `if` 改 `else if` |
| 10 | 回放名截断/NaN/转义/写入错误 | `data/ReplayManager.cpp:163,550,567-573`、`ReplayFormat.cpp:59-69` | 修常量/除零/转义/返回值 |

### P1：明确的行为/数据问题

- `ConfigFile.cpp:418-419` 解析 `disable_item_draw_around_playfield` 但未赋值；`Supervisor:848,851`、`GameWindow:299` 覆盖配置。
- `ScoreFormat`/`ResultScreen` 的存档布局与 UI 结构体强耦合；`ResultScreen.hpp` 的类型应移到 `data/` 或单独的 `score_layout`。
- `AsciiManager::AddFormatText` 用 `vsprintf` 写入 `char[508]`；`digits[8]` 可能写 10 位数字；`Ending.cpp:364-366` 的 sprite 索引可能超过 16；`MusicRoom.cpp:246-253` 的 track 数可能超过 32。
- `EclManager` 的 127/141 无名字；opcode 0 无 default；`e:OP141` 每次执行记错误。
- `AnmManager`/`AnmModern` 的 `Start` 失败被忽略；`EclScript::Start` 失败时 `RunEcl` 不进入 `UpdateFrame`，敌人会冻结而非报错。
- `ResultScreen` 中 `g_DifficultyWeightsList` 只有 5 项却按 Phantasm 索引；`pscr[6][6][4]` 被 `defaultDifficulty` 直接索引；`charUsed == -1` 的前 19 帧索引 `scoreLists`。
- 回放/成绩文件名和名字字段的转义只处理 `"` 和 `\`，换行会写出无法解析的 TOML。
- `MainMenu`/`ResultScreen` 的 `th7_NN.rpy` 枚举和名字输入重复；`ResultScreen` 的名字编辑有两份。

### P2：结构/死代码/性能

- 四个日志入口；`GameErrorContext` 的 SDL/FileSystem include。
- `AssetStore` 的 Zip/AssetRoot/ArchivePath 死字段；`FileSystem::GetBasePath` 泄漏 SDL 字符串。
- `EclHost.hpp` 死文件；`Stage::DrawColoredQuad`、`MainMenu::UpdateMenuDigits` 只声明未定义；`EclScript` 的 `g_insideCall/g_jumped` 死状态。
- `GameManager` 的完整性校验永远 false，却每帧计算 checksum/rng 扫描。
- `Player`/`BulletManager`/`EnemyManager`/`EffectManager` 的固定池满哨兵契约不明确。
- `AudioService::Shutdown`、`BgmStream::Close`、`MidiSynth::Close`、`AudioService::SetVolumes/PlayBgm/Get...` 无调用者；`GLGraphics::Exit` 不释放 GL 对象。
- `ConfigFile` 的 `TH_CONFIG_TEST` 分支没有对应测试目录。

## 5. 分层“充分性”评估

| 层 | 是否充分 | 主要缺口 |
| --- | --- | --- |
| `main.cpp` | 是 | 重启/退出职责过多；`AnmManager` 方法定义在 main 里 |
| `core/` | 基础够用，但不是纯底层 | `Supervisor`/`GameWindow` 反向依赖上层；`GameErrorContext`/`ZunTimer` 头依赖 |
| `data/` | 格式支持充分 | 解析错误定位弱；Replay/Score 把 UI chunk 布局当数据格式 |
| `game/` | 玩法完整 | 全局单例/固定池/未检查索引；文件过大；ItemManager 生命周期不独立 |
| `script/` | ANM/ECL 功能完整 | exInstr 生命周期、无 fallback、opcode 洞、死 API、寄存器访问器重复 |
| `ui/` | 界面完整 | 三种职责混杂；大量硬编码坐标/索引；文本/存档格式耦合 |
| `audio/` | 功能完整 | 线程契约和 resample 所有权不清；错误路径生命周期 |
| `render/` | 功能完整 | GL 失败路径、状态缓存 key、接口单实现 |
| 测试/验证 | 部分充分 | 数据转换验证强；交互/线程/损坏输入回归弱 |

## 6. 逐文件审计

下表覆盖 `src/` 全部 114 个文件。每行只保留最重要的作用、耦合和问题；详细证据见各条目的 `file:line`。空白单元格表示该文件没有突出的独立问题，或问题已归入跨文件条目。

| 文件 | 作用 | 主要耦合 | 冗余/合并 | 主要问题 |
| --- | --- | --- | --- | --- |
| `src/audio/AudioBackend.hpp` | defines the pull-style backend contract (open, close, set render callback, report device rate) and the single factory `CreateAudioBackend()` (`AudioBackend.hpp:13-29`). | depends only on `core/inttypes.hpp`; no SDL/no platform types leak into the inte… | one abstract interface with exactly one implementation and one factory whose result is heap-allocate… | - `:7-8` assigns resampling to the backend, `:23-24` exposes `DeviceRate()` "which the backend resamples from rate to", but the mixer resamples with t… |
| `src/audio/AudioService.cpp` | owns the four backend objects as file-scope statics, installs the audio-thread render callback and translates game requests (SFX numbers, BGM slots/names, mode) to the mixer and th… | all audio modules plus `data/AssetStore.hpp` (MIDI files are read lazily at `:15… | subsystem objects are file-scope statics (`:20-24`) while the facade itself is another global; `kRat… | - **Init vs. running callback:** callback installed (`:71`) before `g_bgm.Load`/`g_midi.Load`/ `g_mixer.Load` (`:75-92`) while the device is already p… |
| `src/audio/AudioService.hpp` | the only audio entry point for game code; declares init/update, SFX-by-number, BGM-by-slot/name and the music-mode getter (`AudioService.hpp:12-51`). | includes `core/Supervisor.hpp` (`:6`) only to read `g_Supervisor.cfg.musicMode` … | two access paths are exported for the same singleton: `AudioService::Get()` (`:14`) and `extern Audi… | - `:43` inlines a global-config read into a header, so every includer pulls `Supervisor.hpp`; the comment claims the service "reads it rather than kee… |
| `src/audio/BgmStream.cpp` | parses `audio/bgm.toml`, opens `thbgm.dat` beside the executable, keeps the ring filled from the game thread, mixes i16 stereo from the ring on the audio thread and implements intr… | asset store/filesystem/log via includes; assumes 44100 Hz, 2 ch, 16-bit for the … | `ParseIndex` (`:31-71`) hand-parses TOML by substring (`number()` at `:41-53` is not anchored to a k… | - `:74-113` `Load()` pushes into `tracks`/`names` without clearing them first (`:84,89-96`), so a second load (the `InitDevice` "chain rebuilt" commen… |
| `src/audio/BgmStream.hpp` | declaration of the archive streamer: track table, one-second-ish ring buffer, intro-then-body looping, and game-thread refill/audio-thread mix split (`BgmStream.hpp:11-72`). | only `core/inttypes.hpp` and `std::atomic/string/vector` plus a forward-declared… | `kMixerRate` (`BgmStream.cpp:16`) duplicates the mixer/device rate; the hand-written index parser (`… | - `:63-68` "where the track is being written from", `playing`, `paused`, `currentTrack` and `:70-72` fade state are plain fields mutated by the game t… |
| `src/audio/EmbeddedSoundfont.hpp` | exposes the link-time `soundfont_data[]`/`soundfont_data_end[]` object produced by `tools/embed_binary.py` as pointer + size (`EmbeddedSoundfont.hpp:5-22`). | `core/inttypes.hpp` only; CMake generates the object (`CMakeLists.txt:122-136,16… | duplicates the same embed pattern already wrapped properly by `data/EmbeddedAssets.hpp/.cpp` for the… | - `:19-22` `SoundfontSize()` returns `end - begin` with no ordering/zero check; an object built from an empty/mis-generated file yields 0 or a huge si… |
| `src/audio/MidiSynth.cpp` | parses header/tracks/tempo into `MidiFile`, loads the embedded SF2 into `tsf`, applies MIDI events at the right tick and renders blocks through `tsf_render_short` with gain/fade (`… | `tsf.h` implementation is compiled here only (`:5-6`); depends on `core/Log`. | parser and synthesis in one TU; `kMixerRate` (`:14`); the tick mapping recomputes the tempo walk per… | - `:184-218` `Play`/`Stop`/`FadeOut` are game-thread calls into a non-thread-safe `tsf` instance while `Mix` (`:220-328`) is calling `tsf_*` on the au… |
| `src/audio/MidiSynth.hpp` | declares the SMF data model (`MidiEvent`/`MidiFile`) and the TinySoundFont-backed player interface (`MidiSynth.hpp:7-59`). | `core/inttypes.hpp`, `std::vector`; the implementation alone includes `tsf.h` (`… | by its own comment (`:7-11`) the file is data and synthesis; the parser is implemented in `MidiSynth… | - `:48` `const MidiFile *file` points into `g_midiFiles[slot]`; the facade replaces that object (`AudioService.cpp:165`) without telling the synth — d… |
| `src/audio/Mixer.cpp` | loads `audio/se.toml` + `audio/se.pcm` into regions and sounds, drains the SPSC trigger queue into voices, renders voices + BGM + MIDI into a float scratch and linearly resamples t… | `data/AssetStore`, `core/Log`, `BgmStream`, `MidiSynth`; assumes all sources out… | `ReadFile` (`:33-45`) duplicates `BgmStream.cpp:18-29`; the hand-rolled TOML scanner (`:77-162`) dup… | - `:277-282` per block `scratch.assign()` — first call allocates on the audio thread and a change in `sourceFrames` (device rate/block-size change) re… |
| `src/audio/Mixer.hpp` | declares the packed-SFX mixer: region/sound tables, 32 voices, a 64-entry lock-free trigger queue, and the mix/resample entry point (`Mixer.hpp:11-80`). | `core/inttypes.hpp` and `std::atomic`; forward-declares `BgmStream`/`MidiSynth` … | `Sound::priority` (`:32`) is parsed but never consulted by voice stealing (`Mixer.cpp:243-260`); `kV… | - `:11-16` promises "no allocation ... nothing that can block" from the audio thread, but `Render` calls `scratch.assign` (`Mixer.cpp:282`) and the mu… |
| `src/audio/SoundIdx.hpp` | names the game's SFX numbers (with the original's gaps and shared samples) (`SoundIdx.hpp:3-31`). | none (no includes) — good; the real mapping (index -> region/gain) lives in `ass… | could be generated from `se.toml` (or the packer could emit the header) so there is one source of tr… | - `:9-31` no compile-time max/`static_assert`, so `PlaySfx(GET_INT_VALUE(enemy,0))` with a script value (`EclManager.cpp:1622`) silently drops out-of-… |
| `src/audio/backend/SDLBackend.cpp` | implements `AudioBackend` on SDL3: opens the default playback device as an `SDL_AudioStream` with a pull callback, feeds it the mixer's float stereo chunks and reports the device r… | `audio/AudioBackend.hpp`, SDL3 audio/init, `core/Log`; initializes/quits the SDL… | only implementation of the only backend interface; `m_deviceChannels` is read and logged (`:67,87-88… | - Double resampling: reports `destination.freq` (`:66`) while the stream's app-side format is still 44100 (`:44-52`) and the callback receives `additi… |
| `src/audio/tsf.h` | single-header SoundFont2 synthesizer (`tsf_load_memory`, `tsf_render_short`, channel/note APIs) vendored into the audio directory (`tsf.h:1-43`); implementation compiled once via `… | none (plain C, `TSF_MALLOC/TSF_FREE/TSF_REALLOC` default to libc, `tsf.h:245-251… | `TSF_NO_STDIO` is not defined, so `tsf_load_filename` and the stdio stream code are compiled in and … | - `tsf.h:1485-1490` `tsf_render_short` allocates/frees its float scratch the first time it grows; `MidiSynth.cpp:303` calls it on the audio thread. - … |
| `src/core/Chain.cpp` | intrusive sorted-list insertion plus the calc/draw execution loops, element lifetime and teardown. | `g_Chain` is the frame scheduler; `Cut` is called from ~30 places, `Release` onl… |  | - Negative priority inserts before the sentinel but leaves nothing pointing at the element (the head is a value member, `:55-64`), so the element is o… |
| `src/core/Chain.hpp` | chain-of-jobs scheduler used for the per-frame calc/draw order; declares callback result codes, priority tables, `ChainElem`/`Chain` and the global `g_Chain`. |  |  | `ChainCallback` is `u32 (*)(void *)` and all users cast typed functions (`core/Supervisor.cpp:556,566`; `data/ReplayManager.cpp:407-428`) — a function… |
| `src/core/Controller.cpp` | reads SDL keyboard state and translates the player's bound scancodes into `TH_BUTTON_*` bits. | `SDL_GetKeyboardState`; reads `g_KeyMapping` from `core/Supervisor.hpp` (`:24`);… |  | - Only 12 of the 15 button flags can be produced (`:25-36`); `TH_BUTTON_S`, `TH_BUTTON_D`, `TH_BUTTON_ENTER` are unreachable, and `TH_BUTTON_ANY` is o… |
| `src/core/Controller.hpp` | `TouhouButton` bit definitions, the `TH_BUTTON_*` combinations, and the input query macros. | includes only `inttypes`; the macros use globals declared in `core/Supervisor.hp… |  | macros in a public header leak `g_CurFrameRawInput`/`g_LastFrameRawInput`/ `g_CurFrameGameInput`/`g_IsEighthFrameOfHeldInput` into every TU and requir… |
| `src/core/GameErrorContext.cpp` | `va_list` glue from the legacy API to `Log::InfoV`/`Log::FatalV`. | `core/Log.hpp:5`. |  | `Log` returns `fmt` (`:15`) and no caller uses the result; `Fatal` returns `fmt` after `Log::FatalV` has already exited (`:18-28`) — the return is unr… |
| `src/core/GameErrorContext.hpp` | legacy façade preserving `GameErrorContext::Log/Fatal` call sites on top of `core/Log`. |  |  | the two includes (`:18-20`) give every includer SDL and the data layer for no API reason (the comment at `:15-17` admits this) and are the only core-h… |
| `src/core/GameWindow.cpp` | creates the SDL/GL window, generates the startup matrices, implements the fixed-timestep render loop (`Render`), presents/swaps, snapshots, and the fixed executable checksum. | the widest in `core/` — includes `script/AnmManager.hpp`, `game/GameManager.hpp`… |  | - `InitRendering` silently rewrites a loaded setting: `g_Supervisor.cfg.colorMode16bit = 0` (`:299`), and `main.cpp:165` then saves it — the user's va… |
| `src/core/GameWindow.hpp` | window/GL-context owner, render-result codes, and the render-scale/application-state globals shared with the frame loop. |  |  | `GameWindow` mixes window lifetime, GL context handle, frame accumulator, input focus flag, app-active flag and a relative-path flag in one mutable gl… |
| `src/core/Localization.cpp` | loads `ui.txt` and `spellcards.txt` for the configured locale, with a jp_JP fallback. | `data/ConfigFile.hpp` (`Language()`), `data/AssetStore.hpp`, `core/Log.hpp`. |  | - `"jp_JP"` hardcoded at `:15,110,116,120`; locale choice comes from `ConfigFile::Language()` (`:104-107`) with no validation against available direct… |
| `src/core/Localization.hpp` | player-visible localisation API: locale selection, UI key lookups, per-locale asset paths and spellcard names. |  |  | the header documents `assets/lang/<locale>/ui.txt` (`:9-11`) but the code path is `AssetStore::Read("lang/…")` (`Localization.cpp:51`) — coupling to t… |
| `src/core/Log.cpp` | 32 KiB fixed log buffer, `SDL_LogMessageV` echo, whole-buffer `log.txt` rewrite on flush and on fatal exit. | SDL only (`SDL_IOFromFile`, `SDL_LogMessageV`); used by all layers. |  | - **UB in the echo**: `args` is consumed by `vsnprintf` at `:40`, then `va_copy(echo, args)` at `:49-50` and `SDL_LogMessageV(..., echo)` at `:51-52`.… |
| `src/core/Log.hpp` | the single logging interface (in-memory buffer + stderr echo + `log.txt` on exit) and the one fatal-exit API. |  |  | `SetLogPath` is documented "set once during start-up" but nothing enforces it (`:43-44`); `Contents` (`:47`) is dead; no thread-safety statement for a… |
| `src/core/Rng.cpp` | the LCG update, 32-bit composition and float conversion. | only the header; every gameplay job draws from it. |  | magic constants and the shift-mask trick (`:9-10`) are undocumented and the algorithm is not reversible from the API; `GetRandomU32` consumes two `u16… |
| `src/core/Rng.hpp` | deterministic 16-bit PRNG shared by the whole game, with range helpers and a seed used by replay recording/playback. |  |  | modulo bias in both range helpers (documented nowhere), `range == 0` returns 0 instead of asserting, and `% 1` is always 0 — a caller using it as a co… |
| `src/core/Supervisor.cpp` | init/shutdown callbacks, the global state machine (`OnUpdate`), timing/FPS tracking, config load, audio wrappers, snapshots, play-time accumulation; also hosts `ZunTimer` and dead … | includes 9 subsystems (`:9-31`) and calls `g_*` singletons throughout; it is the… |  | - **`ZunTimer` double-advance**: missing `else` at `:700-701` and `:732-733` (top finding 1). `AnmManager::ReleaseVertexBuffer` is an empty definition… |
| `src/core/Supervisor.hpp` | the application singleton: configuration, state machine, timing, graphics device, input flags, replay/audio hooks; defines `GameConfiguration`, `KeyMapping`, `SupervisorState`, `Di… |  |  | pinned binary layout `static_assert(sizeof(GameConfiguration) == 0x38)` (`:155`) with hand-maintained padding is a recurring source of the three seria… |
| `src/core/ZunBool.hpp` | `ZunBool` typedef and `TRUE`/`FALSE` macros. |  |  | `TRUE`/`FALSE` macros (`:5-6`) collide with `<windows.h>` and with C++ `true/false` used elsewhere (`core/GameWindow.hpp:52`, `core/Log.hpp`), and are… |
| `src/core/ZunColor.hpp` | 4-byte colour union (BGRA byte order) with `Multiply` (7-bit alpha) and `Lerp`. |  |  | `Lerp` (`:16-24`) computes each channel in promoted int and casts to `u8` with no clamp — correct for `t ∈ [0,1]` with in-range channels, but any extr… |
| `src/core/ZunMath.hpp` | π constants, `Float2`/`ZunVec3`/`ZunQuaternion`/`ZunMatrix` types and transforms, projection/viewport. |  |  | free inline `sincosf` (`:12-16`) collides with the POSIX/glibc extension of the same name and is included by game/script code that also includes `<cma… |
| `src/core/ZunResult.hpp` | two-value status enum (`ZUN_ERROR = -1`, `ZUN_SUCCESS = 0`). |  |  | it is not the only status convention (see directory-level note); `-1` collides with `SUPERVISOR_STATE_EXIT = -1` (`core/Supervisor.hpp:45`) in code th… |
| `src/core/ZunTimer.hpp` | frame timer wrapper (current/previous frame + subframe) with arithmetic and comparison operators, ticking through `g_Supervisor`. |  |  | see the double-advance bug in `Supervisor.cpp:693-704/725-736` (top finding 1); postfix `operator++(i32)` calls `Tick()` and returns `void`, prefix `o… |
| `src/core/inttypes.hpp` | project-wide fixed-width aliases `i8..u64`, `f32`, `f64`. |  |  | global-scope typedefs with very short names (`u8`, `i32`, `f32`…) collide with local variables and third-party headers; `f32`/`f64` are assumed to be … |
| `src/core/memory.hpp` | four pointer-cleanup macros (`SAFE_DELETE`, `SAFE_DELETE_ARRAY`, `SAFE_FREE`, `SAFE_RELEASE`). |  |  | not self-contained — `SAFE_FREE` uses `free` without `<cstdlib>` (`:30-37`), so it only compiles behind another include; the file name/comments claim … |
| `src/core/utils.cpp` | 2-D rotation of a point by an angle. |  |  | `Rotate` (`:5-14`) leaves `out->z` untouched (a caller reusing a vector keeps a stale z), and has no aliasing guard: with `out == point`, line `:12` o… |
| `src/core/utils.hpp` | angle addition/normalisation, scalar lerp, angular lerp, and a declaration for `utils::Rotate`. |  |  | `AddNormalizeAngle` (`:22-45`) bounds its two `while` loops to 17 iterations *shared* via `i`, so any delta beyond ~17·2π (or below) is returned un-no… |
| `src/data/AssetStore.cpp` | directory-backed store: validates `assets/` next to the executable, enumerates names for diagnostics, reads files with `malloc`. |  |  | - **`g_AssetRoot` is never assigned** (`:35`; only cleared at `:99` and read at `:123-126`), so the documented "converted assets shadow the game data"… |
| `src/data/AssetStore.hpp` | the game's data-file container (currently a directory tree under `assets/`): open/close, read a file into a malloc'ed buffer, existence check, name list. |  |  | ownership is a raw `malloc` + documented `free()` (`:25-27`) with no RAII; `Read` cannot distinguish "missing" from "empty" (see `.cpp`); `List()` is … |
| `src/data/ConfigFile.cpp` | maps the TOML document onto `GameConfiguration` with per-field clamping and writes the canonical text form. | `data/Toml.hpp`; `core/Log.hpp`; SDL I/O; called from `Supervisor::LoadConfig` (… |  | - **`graphics.disable_item_draw_around_playfield` is parsed and dropped** (`:418-419`): the call result is not assigned, and the bitfield argument sel… |
| `src/data/ConfigFile.hpp` | read/write `th07.toml`, plus the key-name table and locale language key. |  |  | the API implies `Load(path, config)` and `Serialize(config)` are functions of their arguments, but the implementation also mutates/reads globals (`g_K… |
| `src/data/EmbeddedAssets.cpp` | resolves `th07_font`/`th07_font_end`, reports the font extent, and opens either a const-memory stream over the image or the loose `msgothic.ttc`. |  |  | the `extern "C"` symbols are strong references (`:10-11`), so a build that does not link the generated object **fails to link** rather than falling ba… |
| `src/data/EmbeddedAssets.hpp` | declares access to the compiled-in font object and a read stream over it, with a loose-file fallback. |  |  | header forward-declares `SDL_IOStream` (`:7`) so callers need SDL to close the stream; `FontData`/`FontSize` are semi-redundant with `OpenFontStream` … |
| `src/data/FileSystem.cpp` | opens files either from `AssetStore` (with basename fallback) or from the OS, allocates the buffer, and writes save data. | `data/AssetStore.hpp`, `core/GameErrorContext.hpp`, `core/Supervisor.hpp`, SDL I… |  | - External-file path: `fsize` from `SDL_TellIO` can be negative and is passed straight to `malloc` (`:59`); the short-read branch closes the file but … |
| `src/data/FileSystem.hpp` | file access façade for game assets, save data and writes; path helpers for base/pref paths; `g_LastFileSize` side channel. |  |  | `extern u32 g_LastFileSize` (`:8`) is a process-global out-parameter (see directory note); `OpenFile`'s `isExternalResource` bool (`:13`) is undocumen… |
| `src/data/Json.cpp` | recursive-descent JSON parser and typed accessors. |  |  | - **No position information in any error**: `Fail` stores only the message (`:33-40`), so a typo in an 8 MB animation file yields e.g. "expected ',' o… |
| `src/data/Json.hpp` | strict small JSON reader for the animation/message/ending files. |  |  | no line/column in errors (see `.cpp`); `Value` holds the object in `std::map` (ordered) and arrays in `std::vector`, with no size/depth limits. |
| `src/data/ReplayFormat.cpp` | encode a live recording into TOML, decode TOML back into the in-memory header+stage+FPS layout the rest of `ReplayManager` walks. | `data/Toml.hpp`, `data/ReplayManager.hpp`; called by `ReplayManager` only. |  | - The RLE encoder (`:216-240`) computes `frames = inputBytes / sizeof(ReplayDataInput)` with integer division (a trailing partial slot is silently dro… |
| `src/data/ReplayFormat.hpp` | text form of a replay (TOML metadata + RLE input/fps arrays) with `Encode(View)` and `Decode(text, size)`. |  |  | `View::stages[7]` hardcodes 7 instead of `REPLAY_STAGE_COUNT` (`:38`) — a one-sided constant; the ownership contract is only a comment ("the returned … |
| `src/data/ReplayManager.cpp` | record/playback jobs on the calc chain, replay registration/lifetime, validation and saving via `ReplayFormat`. | `data/FileSystem`, `data/ReplayFormat`, `core/Chain`, `core/Rng`, `core/Supervis… |  | - **`memcpy(arg->data->data.name, "NO NAME", 4)`** (`:163`) writes only `"NO N"` into the 12-byte name; every unnamed replay is truncated. - FPS buffe… |
| `src/data/ReplayManager.hpp` | replay runtime: records/plays per-stage input streams, embeds config/score data, saves `.rpy` text via `ReplayFormat`. |  |  | - `#define REPLAY_MAGIC *(u32 *)&"T7RP"` (`:7`) casts away const from a string literal and dereferences it; strict-aliasing and const violations (used… |
| `src/data/ScoreFormat.cpp` | decode TOML into `Th7k` chunks and encode chunks back to TOML. | `data/Toml.hpp`, `ui/ResultScreen.hpp` (`:9`) — `Hscr`/`Catk`/`Clrd`/`Pscr`/`Lsn… |  | - `Encode` trusts the chunk stream: it only checks `cursor + sizeof(Th7k) <= length` (`:314`) and then casts to the concrete struct without verifying … |
| `src/data/ScoreFormat.hpp` | text `score.toml` ↔ the legacy `Th7k` chunk stream (`high_score`, `spell_card`, `clear`, `practice`, `last_name`, `play_stats`, `version`). |  |  | the API takes a raw `u8*` chunk stream with no ownership/destructor (`:15-20`: "The caller owns it"), so callers must remember to `free`; `Encode` tak… |
| `src/data/Toml.cpp` | parser implementation, manual `Value` copy/destructor for the owned table vector, and syntax error messages with line numbers. | used by the three serializers; no I/O of its own (takes text). |  | - `ParseArray` (`:148-207`) accepts leading/double commas (`:158-177`: a `,` before any value is skipped), rejects float arrays although the header ad… |
| `src/data/Toml.hpp` | a deliberately small TOML reader: one-level tables, arrays-of-tables, string/int/float/ bool/array values, flat `"table.key"` lookups. |  |  | the root document uses dotted keys (`config.version`) while `[[table]]` elements use bare keys (`:28-29`, `Toml.cpp:391-395`) — two addressing schemes… |
| `src/game/BombData.cpp` | Implements the 6 shot types' 12 bomb behaviours: duration/cherry drain, invulnerability effect, spawn/collision-box generation per frame and their custom draw passes. | Writes `g_ItemManager.RemoveAllItems`, `g_Gui.ShowBombNamePortrait/EndPlayerSpel… | This is the most duplicated file in `src/game`: every `*Calc` starts with the same 6-step prologue (… | - `:152` `if ((*(ZunVec3 *)(bombInfo + 1)).x < 192.0f)` reads `player->bombStartPos.x` by pointer arithmetic one-past `bombInfo` inside `Player` — rel… |
| `src/game/BombData.hpp` | Declares the per-shot-type bomb callback table (calc/draw × focus/unfocus) and the shared bomb helpers. | Includes `game/Player.hpp` (just for the `BombCallback` typedef and `Player`), s… | The struct stores four function pointers per entry and `g_BombData[6]` is initialised by hand in the… | - Name/type coupling: `BombCallback` is `void(*)(Player*)`, so every bomb function must read its own parameters (`Player*` only) and the four-way pair… |
| `src/game/BulletManager.cpp` | Spawns bullet patterns/lasers from `EnemyBulletShooter`/`EnemyLaserShooter`, runs the bullet command state machine, does graze/player collision dispatch, screen clears, and drives … | Calls `g_Player.AngleToPlayer/CheckGraze/CalcKillboxCollision/itemType`, `g_Game… | `RemoveAllBullets` (`:398-474`) and `DespawnBullets` (`:476-540`) share the bullet/laser item-conver… | - `:602-663` `SpawnLaserPattern` returns `lasers + 64` (one past the pool) when all 64 lasers are in use, and returns `lasers` (slot 0, not marked in … |
| `src/game/BulletManager.hpp` | Declares the bullet/laser pools, bullet command state, the 16 bullet-type sprite templates and the manager API used by ECL. | `#include "game/ItemManager.hpp"` (`:3`) pulls the item enum/manager into every … | `Bullet::AddCommand`/`EnemyBulletShooter::AddCommand` and the four `Add*Command` pairs (`:102-107` v… | - `:260/296` `MAX_BULLETS 1024` but `bullets[MAX_BULLETS+1]` sentinel + `bulletsPtrs[6]` built from `sprites.collisionType` (u8, assigned in cpp `:140… |
| `src/game/EffectManager.cpp` | Implements effect particle spawning/update/draw, the geometry/physics init callbacks used by ECL particles, and per-stage effect anm loading. | Reads `g_Stage.cam`/`g_GameManager.cherry`/`g_Player.pos`, writes `g_Stage.numSp… | `SpawnEffect` (`:475-536`), `SpawnMovingParticles` (`:539-601`) and `SpawnSpecialEffect` (`:603-633`… | - `g_EffectMapping[effectId]` is indexed unchecked in all three spawners (`:505`, `:571`, `:615`) and `effectIdx` is added to `MAX_NORMAL_EFFECTS` unc… |
| `src/game/EffectManager.hpp` | Declares the effect particle pool (400 normal + 8 special), the effect callback types and the per-update layer lists used for draw ordering. | Includes `script/AnmVm`, math/result; callback signatures only take `Effect*`, b… | `MAX_NORMAL_EFFECTS`/`MAX_SPECIAL_EFFECTS`/`MAX_EFFECTS` and the sentinel `effects[MAX_EFFECTS+1]` a… | - `:97-102` `effects[MAX_EFFECTS+1]` with the extra sentinel returned by the three spawn functions on pool-full — callers dereference it (see cpp). - … |
| `src/game/EnemyManager.cpp` | Implements enemy lifecycle (spawn from ECL, per-frame ECL+movement+damage+death, drop logic, boss/spellcard bookkeeping, trail rendering). | Reads/writes `g_Player` targeting fields, `g_Gui` boss bar/presence, `g_AsciiMan… | `SpawnEnemy` and `SpawnEnemyEx` (`:71-161`) are ~90% identical; `RunEclTimeline` cases 0-7 (`:218-34… | - **Uninitialised read**: `playedDamageSound` is declared without an initializer (`:602`) and set at `:744` inside the enemy loop. The `freezeEclDurin… |
| `src/game/EnemyManager.hpp` | Declares the `Enemy` ECL host object (contexts, movement, bullet/laser shooters, effects, trail buffers), the spellcard tracking struct and the enemy manager with its fixed 480-ene… | Includes `script/AnmManager`, `script/EclManager`, `game/BulletManager`, `game/E… | `:78-115` defines four rank-scaling helpers, three of which (`BulletRankAmountInner`, `BulletRankSpe… | - `:63/127` `ENEMY_STACK_SIZE 15` and `savedContextStack[16]`; `:131` `interrupts[32]`, `:168` `lasers[32]`, `:237` `effects[24]`, `:251` `enemyHistor… |
| `src/game/GameManager.cpp` | Implements the game-manager chain callbacks, per-stage initialisation of every subsystem, pause/demo/frame-skip logic, score display easing, rank/cherry bookkeeping and the phantas… | Includes EclManager, EnemyManager, Player, Stage, Gui/AsciiManager, ReplayManage… | (a) `ResultScreen::ParseScores` is implemented **here** (`:422-475`) instead of `ui/ResultScreen.cpp… | - `:163-165` dead `if (g_GameManager.currentStage != STAGE6 \|\| g_Gui.frameCounter >= 300) {}` with an empty body in `Pause()`. - `:223-254` + `:302-… |
| `src/game/GameManager.hpp` | Declares the global game-state block (`ZunGlobals`), difficulty/rank, the score/spellcard/clrd persistence arrays and the `GameManager` singleton plus its integrity-check helpers. | Includes `ui/ResultScreen.hpp`, `core/Rng/Supervisor/ZunResult`; `GameConfigurat… | `CalcChecksum`/`ComputeGameIntegrityCsum`/`RegenerateGameIntegrityCsum`/`SetBombsRemainingAndCompute… | - `:72-75` `CheckGameIntegrity()` unconditionally returns `FALSE`: the whole integrity system (and `NUKE_SUPERVISOR`) is dead code, but the per-frame … |
| `src/game/ItemManager.cpp` | Spawns/updates/draws items and awards power/point/cherry/life/bomb effects when the player collects them. | Writes `g_GameManager` (power/score/cherry/lives/bombs/subrank/extends), `g_Play… | Power-level lookup + "did we cross a threshold" logic is duplicated for small/big power items with d… | - `:364` `CreatePopup1(&item->pos, itemScore, ...)` in the `ITEM_POWER_BIG` full-power branch uses `itemScore` **before it is assigned** — stale value… |
| `src/game/ItemManager.hpp` | Declares the item pool (1,100 items), drop/state enums and the manager (no chain callbacks of its own). | Includes `script/AnmVm` and `game/Player.hpp`; inline helpers (`IsBelowPoc`, `Of… | `ItemType`/`ItemState` enums plus `g_ItemDropTable` (`:6`) — the drop table stores raw ints (`0,1,2,… | - `:46-49` header inline functions depend on player state → any file including ItemManager.hpp must link the whole game; also they are not const. - No… |
| `src/game/Player.cpp` | Implements shot firing/updating, player movement and input, graze/killbox/laser/item collision, death/respawn, border (cherry) state and the bomb sub-state machine, plus the TOML s… | Reaches into GameManager (score/cherry/lives/bombs/PoC), EnemyManager (`spellcar… | `UpdateHomingBullet`/`UpdateHomingBulletFocused` (`:228-321`) are the same function with three const… | - `:2194-2206` `UpdateDeath` result is consumed with `goto WHAT/WHY` labels instead of a boolean; `WHAT:` is a label inside an `if` block and falls th… |
| `src/game/Player.hpp` | Declares the player singleton (position, hitboxes, bullets, bombs, borders), the `ShtData` shot table and the bomb/bullet callback typedefs. | Includes `script/AnmVm`, `game/EffectManager`, `game/GameManager`; `ShtData::Loa… | The `ShtRawEntry/ShtRawLevel/ShtRawData` structs (`:441-486`) are legacy binary-format mirrors that … | - `:113-135` `PlayerBombInfo::SubtractCherryDrain` clamps to `globals->cherryStart` by writing `g_GameManager.cherry` directly from a static helper — … |
| `src/game/Stage.cpp` | Loads `.std` JSON (via StdModern) into the legacy layout, runs the stage camera/fog script and object animations, and renders background quads with fog/interpolation. | Reads `g_GameManager.currentStage/difficulty/notInMenu/arcadeRegion*`, `g_Superv… | `:395-420` duplicates the easing+interpolation logic of `UpdateScriptAndCamera` (`:52-113`) inline f… | - `:348-351` `STD_BG_SCRIPT2` sets `arg->vm1.activeSpriteIdx = -1` (typo) instead of `vm2`, so a "stop second background script" instruction stops the… |
| `src/game/Stage.hpp` | Declares the stage/camera/fog state, the legacy `.std` on-disk layout structs (`StdRaw*`, `sizeof`-asserted against the original binary format) and the stage chain API. | Includes `script/AnmVm`, `ui/ScreenEffect`, core timers/utils; `Stage` owns 4 ca… | `StageCamera`/`StageFog` are used for start/end/tangent/current/prev/draw copies (`:138-153`, `:209-… | - `:168` declares `static void DrawColoredQuad(...)` but no definition exists anywhere for `Stage::DrawColoredQuad` (only `ScreenEffect::DrawColoredQu… |
| `src/game/StdModern.cpp` | Parses the declarative stage JSON (objects/instances/script/bgm), packs it into the byte-exact `StdRaw*` layout with sentinels, and hands it back as a malloc'd blob. | `data/AssetStore::Read`, `data/Json`, `game/Stage.hpp` (raw structs), errors thr… | `Build`/`FindOp`/`Store*` mirror `ui/EndModern.cpp`/`ui/MsgModern.cpp` (see `build/audit-stats.txt`:… | - `:261-273` instances are written without any count limit; their only terminator is an id of `-1` and ids are stored as `i16` (`:268`), so >0x7fff in… |
| `src/game/StdModern.hpp` | Declares the single entry point that converts `std/*.json` into the legacy-compatible `.std` in-memory blob consumed by `Stage`. | Only includes `core/inttypes`; the implementation pulls `data/Json`, `data/Asset… | The file documents that JSON is "the source of truth" while `Stage` still operates on the binary lay… | - The API uses raw `malloc` ownership (`Load(... u8 **outData ...)`); callers must free with `SAFE_FREE` (`Stage.cpp:785`) and no size/layout validati… |
| `src/main.cpp` | implements the four SDL3 callbacks: `SDL_AppInit` configures logging, reads `th07.toml`, creates window/renderer/chain; `SDL_AppIterate` runs one `GameWindow::Render`; `SDL_AppEven… | the central hub for almost every subsystem: `Supervisor`, `Chain`, `GameWindow`,… | `AnmManager::TakeScreenshotIfRequested` belongs in `AnmManager.cpp` (the test host already carries i… | - **Restart/exit path conflates two meanings and has no guard:** `restart = g_RestartRequested \|\| renderRes == RENDER_RESULT_EXIT_ERROR` (`:160`); `… |
| `src/render/GL.cpp` | defines/fills the GL 3.3 entry points, embeds the GLSL 3.30 main and blit shaders, creates the context/offscreen FBO/VBO ring, simulates fixed-function state in a shader, uploads t… | `script/AnmManager.hpp` (vertex layouts and `g_AnmManager->Flush()`), `core/Game… | ~120 lines of uniform upload are duplicated between `DrawPrimitive` (`:796-848`) and `DrawPrimitiveU… | - **Init failure handling:** uninitialized-context deletion and double context destroy (`:194-199`, `:205-206`, `:216-217` vs `:396-399`); shader-comp… |
| `src/render/GL.hpp` | declares `GLGraphics`, the GL 3.3 entry-point pointer table and its `gl*` macro aliases, the `CachedState` struct, and the shader compile helper (`GL.hpp:1-466`). | SDL3 log/opengl/video (`:36-38`), `core/inttypes`, `ZunGraphics`, and **`script/… | `TH_GL_ENTRY_POINTS` plus ~45 hand-written `#define glXyz th_Xyz` aliases (`:163-266`) duplicate eac… | - `:382` `SDL_GLContext ctx;` has no initializer and `GLGraphics` has no constructor, so `~GLGraphics()` -> `Exit()` -> `SDL_GL_DestroyContext(this->c… |
| `src/render/ZunGraphics.hpp` | abstract, D3D8-shaped device API (matrices, fixed-function state, textures, immediate draws) with one implementation selected through a factory typedef (`ZunGraphics.hpp:122-169`) … | only `core/ZunColor.hpp`, `core/ZunMath.hpp`, `core/inttypes.hpp` (`:3-5`) — cle… | deliberately legacy surface with dead members: `RendererType` has one value and `GetType()` has no c… | - The interface is the contract but most semantics are only in `GL.cpp`: viewport units and y-flip (`GL.cpp:491-504`), `ReadPixels` top-left origin (`… |
| `src/script/AnmIdx.hpp` | macro-only index table mapping ANM file slots (`ANM_FILE_*`) and sprite/script offsets (`ANM_OFFSET_*`, `ANM_SPRITE_*`, `ANM_SCRIPT_*`) to named game screens. Encodes th07's multi-… |  |  | - The header is a comment about th06/th07 **binary** `.anm` layout (L3-5), but ANM is JSON now and no binary entry layout exists (`docs/05-scripting.m… |
| `src/script/AnmManager.cpp` | owns the ANM resource tables (sprites, textures, per-file slot records) and the per-VM frame update (clock, interpolators, UV scroll, scale growth); draws VMs; loads/unloads animat… |  |  | - **Unchecked negative/overflow slot indexes**: `LoadAnm` validates `rawSprite.id + spriteIdxOffset >= 2560` but not `< 0` (L305-309), and writes `scr… |
| `src/script/AnmManager.hpp` | declares the `AnmManager` singleton API, SDL/GL vertex types, binary ANM record layouts and fixed-capacity resource arrays (264 textures, 2560 sprites, 50 files, 320 script slots p… |  |  | - `AnmEntry::scriptSlots[320]` is a hard limit that the loader does not enforce (see `AnmManager.cpp:358-363,397-399`). - The object is `memset` in it… |
| `src/script/AnmModern.cpp` | parses `anm/<name>/animation.json`, caches parsed files per animation, converts a clip's declarative events (`set`/`tween`/`until`/`goto`/`loop`/`var`/ `branch`/`choice`/`end`) int… |  |  | - **Playback state is keyed by raw `AnmVm *` and lives outside the VM** (`g_running`, L526; `Release` L842-845). `AnmVm::AssignVm` memcpy-copies VMs f… |
| `src/script/AnmModern.hpp` | data model (`Entry`, `Clip`, `State`, `Event`, `VarRef`, `Sprite`, `ScriptSlot`, `EntryDesc`) and loader/player API for JSON animations. |  |  | - `EventKind::Wait` fields `waitFrames` (L83) / `waitInput` (L84) are dead (see .cpp). - `VarRef` (L33-38) is 12 bytes with padding; `[PROP_COUNT][3]`… |
| `src/script/AnmVm.cpp` | implements `AnmVm::Initialize` (zero the pre-`pos` fields, default scale/colour/flags/timers), defines two texture-format lookup tables, and — oddly — defines `ZunTimer::NextTick`. |  |  | - `memset(this, 0, (u8 *)&this->pos - (u8 *)this)` (L17) depends on struct field order/padding and deliberately leaves `pos/prevPos` and all pointer f… |
| `src/script/AnmVm.hpp` | the ANM VM state: transform, interpolation timers (5 channels), colour, UV scroll, flags bitfield (visibility/blend/anchor/camera/…), 10 var registers, script/stream pointers, plus… |  |  | - `AssignVm` (L102-121) is a hand-maintained field list. It copies the whole struct only when `anmFileIdx` differs or `currentInstruction` is set; oth… |
| `src/script/EclHost.hpp` |  |  |  | - **Entirely dead**: declarations only — `EclHost::Current()`/`Swap()` are declared (L87-90) but never defined; calling them is a link error. The actu… |
| `src/script/EclManager.cpp` | the ECL VM's *meaning* of every opcode (`ExecuteInstruction`, one switch per opcode), the register/var mapping (`GetVar/GetFloatVar/GetVarValue/ GetFloatVarValue`), the per-frame t… |  |  | - **Dead trace block**: `ECL_VAR_DIFFICULTY` case has a `static int traced` counter that is incremented and never logged (L122-128) despite a comment … |
| `src/script/EclManager.hpp` | data model for ECL — variable ids, the 159-entry opcode enum, raw instruction/timeline layouts, `EclContextArgs`, `EclInterp`, and the `EclManager` facade (Load/Unload/ExecuteInstr… |  |  | - `ZUN_RESTART_LOOP`/`ZUN_RESTART_FRAME` are `constexpr` casts of 1/2 to `ZunResult`, whose enum only defines -1 and 0 (`core/ZunResult.hpp:3-7`): val… |
| `src/script/EclOpcodeNames.cpp` | generated by `tools/gen_ecl_names.py` from `EclManager.hpp`; maps opcode → uppercase instruction name for logging/diagnostics. |  |  | - Holes at L139 (opcode 127) and L153 (opcode 141) are intentional but **not self-documenting** ("unassigned" vs "unimplemented" vs "not transcribed")… |
| `src/script/EclOpcodeNames.hpp` | declares the name table, `ECL_OPCODE_COUNT`, and a bounds-checked `Of()` accessor returning `"?"` for unknown opcodes. |  |  | - `ECL_OPCODE_COUNT = 162` (L8) is a hand-maintained constant decoupled from the `EclOpcode` enum; no compile-time link. - `Of()` is unused (L11-18) —… |
| `src/script/EclScript.cpp` | hosts the single Lua 5.4 state; loads `ecl/ecldataN.lua`, starts one coroutine per enemy subroutine, exposes the `ecl_*` C functions (`at`, `clock`, `set_clock`, `took_jump`, `note… |  |  |  |
| `src/script/EclScript.hpp` | API contract for the Lua-backed ECL runner (Available/LoadStage/Wants/ Start/Run/Active/…), with long comments on the intended script-vs-engine split. |  |  | - **`Wants(Enemy *)` (L30) is declared but never defined or called** — dead API that would fail to link if used; the equivalent check is `MakeThread`'… |
| `src/script/EnemyEclInstr.cpp` | implements the 24 ex-instruction callbacks that directly manipulate bullets, lasers, screenshake and enemies (Alice/Youmu/Yuyuko boss mechanics), plus the interpolator function tab… |  |  | - **Null-deref on bullet sprite**: several loops test only `state != BULLET_INACTIVE` and then read `bullet->sprites.spriteBullet.sprite->heightPx` wi… |
| `src/script/EnemyEclInstr.hpp` | declares the 24 special "ex instruction" callbacks (opcodes 121/122 targets), the `g_EclExInstr[24]`/`g_EclInterpFuncs[8]` tables, and the `IsPointInRotatedRect` helper. |  |  | - **Stale global declaration**: `void ModifyEffect1eAcceleration();` (L38) is never defined at global scope; the real function is `EffectManager::Modi… |
| `src/ui/AsciiManager.cpp` | renders queued ASCII strings, score popups and the cherry gauge/boss markers, and runs the pause and retry menu state machines. | `game/GameManager`, `game/Player`, `game/EnemyManager` (boss markers), `audio/Au… | `CreatePopup1` vs `CreatePopup2` are 35-line copies differing only in pool index (402-438 vs 440-476… | - **Unbounded format write**: `AsciiManager::AddFormatText` uses `char str[508]` + `vsprintf` (265-270) — stack overflow for any caller-supplied strin… |
| `src/ui/AsciiManager.hpp` | declares the global ASCII text queue (`AddString`/`AddFormatText`), popup pool, and the pause/retry menu state machines plus their enums. | includes `script/AnmVm`, `core/ZunResult`, `core/ZunTimer`; embeds `PauseMenu` a… | `AsciiManagerString` (90-98) duplicates most of `GuiFormattedText` (Gui.hpp:114-121); `PauseMenu` an… | - `digits[8]` (line 80) is written without any cap in `CreatePopup1/2`; an i32 up to 2147483647 is 10 digits, so 2 bytes spill into `pos` (AsciiManage… |
| `src/ui/EndModern.cpp` | reads `<locale>/end/*.json`, validates `format == th07-end/1`, and re-emits the legacy `@x` command stream in a malloc'd buffer for `Ending::ParseEndFile`. | `data/AssetStore`, `data/Json`, `core/Localization` (`Loc::Asset`); output owner… | command mapping (`@m/@b/@F/@s/@V/@v/@M/@c/@r/@w/@0-3/@a/@R/@z`, 60-175) is a second, JSON-side defin… | - No validation that numeric args are in range (e.g. `vm` index, `mode 0..3` is checked, 128-141, but `anm.vm`/`script`/`sprite` are not, 142-152) — f… |
| `src/ui/EndModern.hpp` | declares a single free function `bool Load(const char *path, char **outData, std::string &error, u32 *outSize = nullptr)` that rebuilds the legacy ending command stream from a JSON… | none beyond `core/inttypes`/`<string>`; the contract that `outData` is a `malloc… |  | header duplicates the ownership comment rather than expressing it in the API, so both callers (`Ending::LoadEnding`, Ending.cpp:415-430) must remember… |
| `src/ui/Ending.cpp` | plays an `.end`/JSON ending script (background, sprite animations, timed text lines, fades, music), then hands control to the result screen. | `ui/EndModern` loader, `script/AnmManager`/`AnmIdx`, `game/GameManager` (`clrd[s… | fade handling exists in `OnUpdate` (57-108, cases 1..4 with near-identical bodies) and `FadingEffect… | - **Text buffer/index without bounds**: `while (true)` stream parser (220-395) writes text into `sprites[this->timesFileParsed]` (`AnmManager::DrawVmT… |
| `src/ui/Ending.hpp` | ending/staff-roll state (`Ending`), sprite bank of 16 `AnmVm`, timers, fade colour state, and unused `EndingFadeType` enum. | `script/AnmVm`, `core/Chain`; holds `char *endFileData` (raw pointer, malloc/fre… |  | `EndingFadeType` (6-13) is defined but `Ending.cpp` uses plain ints 1..4 in `ParseEndFile`/`OnUpdate`; `UpdatePrev` loops `16` (45) while `MAX_ENDING_… |
| `src/ui/Gui.cpp` | per-frame HUD update/draw: lives/bombs/power/graze/score, boss health bar, spellcard cards, stage-clear score panel, dialogue VM (`GuiImpl`) driven by the rebuilt MSG stream, stage… | nearly every `game/` module (`GameManager`, `Player`, `Stage`, `EnemyManager`, `… | - The eight-way stage switch in `ActualAddedCallback` (472-612, ~140 lines) and the per-stage boss n… | - `Gui::OnDraw` is 174 lines with hard-coded English strings and screen coordinates (142-315: "Stage Clear", "All Clear!", "Easy Rank *0.5", x=144/y=1… |
| `src/ui/Gui.hpp` | declares the in-game HUD/dialogue manager (`Gui`), its heavy `GuiImpl` payload, and the MSG script format (`MsgRawInstr`, `MsgRawHeader`, opcode enum, portrait/dialogue args). | `script/AnmIdx`, `script/AnmVm`, `core/*`. The MSG binary layout lives here and … | `MsgRawInstr` (98-105) is declared as a fixed 0x10-byte struct with `char text[5]`, but the actual s… | - `GuiImpl::UpdatePrev` uses literal `33` and `5` and `168` (162-188) against member arrays; any array resize silently stops interpolating. - `Gui` ho… |
| `src/ui/MainMenu.cpp` | the whole front-end flow — title screen, demo attract loop, options editing, difficulty/ character/shottype selection, practice stage select, replay browser, and score parsing on e… | game configuration (`g_Supervisor.cfg` written directly, 468-653), score I/O (`R… | - The "skip locked characters/shot types" wrap-around loop is copy-pasted five times (932-953, 1066-… | - **Uninitialised return value**: `MainMenu::OnUpdate` declares `u32 result;` and its switch (95-123) has no `default`; the enum also skips values 1 a… |
| `src/ui/MainMenu.hpp` | main menu/options/difficulty/character/shottype/practice/replay state machine declaration. | embeds `GameConfiguration cfg` (199), `ReplayFile replays[60]`, `char replayFile… | 5 cursor enums (8-86) map prettily to arrays that are re-declared per screen; inline helpers `IsSele… | - Fixed 60×512 byte filename table plus 60 `ReplayFile` copies (~90 KB) in the menu object (180-182). - State is a pile of separate ints (`menuState`,… |
| `src/ui/MsgModern.cpp` | reads `<locale>/msg/msgN.json`, validates `format == th07-msg/1`, and rebuilds the `MsgRawHeader`+offset table+`MsgRawInstr` stream the dialogue VM walks. | `data/AssetStore`, `data/Json`, `core/Localization`; opcode table (23-39) duplic… |  | - **No NUL terminator for long dialogue**: `argSize = max(originalArgSize, dialogueText.size() + 4)` (131-141) and text is written at `start+8` (166),… |
| `src/ui/MsgModern.hpp` | declares the JSON→legacy-MSG byte-stream loader. | none beyond `core/inttypes`/`<string>`; returns a malloc'd `u8*` + size. |  | interface comment (5-8) documents the dependency on `MsgRawInstr` but the header does not include `Gui.hpp`, so the two halves of the contract are in … |
| `src/ui/MusicRoom.cpp` | parses `musiccmt.txt` into descriptors, plays BGM on selection, draws the numbered track list and description text. | `data/FileSystem` (raw `OpenFile` + global `g_LastFileSize`), `core/Supervisor` … | the path/title/description parse is the same "copy until `\n`/`\r`" loop three times (254-267, 277-2… | - **Unbounded descriptor index**: `offset++` per `'@'` with the write `trackDescriptors[offset]` (246-253) never compared to `MAX_TRACK_DESCRIPTORS` —… |
| `src/ui/MusicRoom.hpp` | music-room track descriptor storage and its screen state. | `script/AnmVm`, `core/Chain`; fixed `TrackDescriptor` (path 128, title 256, desc… |  | **capacity mismatch**: `MAX_TRACK_DESCRIPTORS 32` (9) vs `titleSprites[31]` (63) — a `musiccmt.txt` with 32 tracks overflows `titleSprites` in `AddedC… |
| `src/ui/ResultScreen.cpp` | parses/writes `score.toml` (as a re-encoded binary chunk stream), runs the score tables / spellcard list / name entry / replay save flow, and draws the post-run stats screens. | `data/ScoreFormat` (encode/decode), `data/FileSystem` (external file I/O), `data… | - `HandleResultKeyboard` (952-1135) and `HandleReplaySaveKeyboard`'s SAVING branch (1332-1451) conta… | - `OnUpdate` is 364 lines (587-950) with `goto CASE_RESULT_STATE_INIT` / `goto GO_BACK` jumps that cross `case` labels (604, 678, 730, 852, 917, 939);… |
| `src/ui/ResultScreen.hpp` | declares the replay/score data format (`Th7k/Catk/Hscr/Clrd/Pscr/Plst/Lsnm/Vrsm`, `ScoreDat`, `ScoreListNode`) and the result-screen state machine with its 41 VMs. | **the data format lives in the UI header**: `game/GameManager.hpp:3` and `data/S… | `SpellcardNumber` (53-205) is a 141-entry hand-written enum duplicating the game's spellcard list; t… | - `~ResultScreen()` calls `free(this->scoreDat)` (382-385) but `OpenScore` allocates it with `new ScoreDat` (ResultScreen.cpp:89) — mismatched allocat… |
| `src/ui/ScreenEffect.cpp` | allocates/cuts chain nodes per effect type and implements the fade/pulse/shake updates and full-screen / play-area quad draws. | `script/AnmManager` (flush, shake offset), `game/GameManager` (`isTimeStopped`, … | `DrawSquare` vs `DrawColoredQuad` are 30-line copies differing only in the vertex colours (58-88 vs … | - `RegisterChain` (298-351) has a `switch` with **no `default`**: an unknown `type` leaves `calcChain == NULL` and the code dereferences it at 331-338… |
| `src/ui/ScreenEffect.hpp` | declares the chain-based screen effects (fade, shake, pulse) and the small quad-drawing helpers (`ZunRect`, `DrawSquare`, `DrawColoredQuad`, `SetViewport`). | `core/Chain`, `core/ZunTimer`; `ZunRect` is re-declared here even though the ren… |  | `args[3]` (50) overloads different meanings per effect type with no naming (`arg1/arg2/arg3` in `RegisterChain`), making callers unreadable (`Gui.cpp:… |
| `src/ui/TextHelper.cpp` | rasterise TTF text into an ANM texture (bold with outline), invert/fade alpha for the glyph shadowing trick, and measure string width. | SDL3/SDL3_ttf, `data/EmbeddedAssets` (font stream), `core/Supervisor` (`g_Superv… | the two `if (outlineType != 0xffffffff)` branches (293-312) duplicate the same 4-tap blit loop with … | - **Possible heap overflow when font height is large**: `RenderTextToTextureBold` allocates `dHeight = fontHeight*2 + 6` clamped to 64 (270-279) but t… |
| `src/ui/TextHelper.hpp` | declares the SDL_ttf text rasteriser: a per-instance RGBA surface buffer plus static font/global entry points. | `render/ZunGraphics` (`GfxTextureHandle`), SDL3 surfaces; global font state (`g_… |  |  |

## 7. 建议优化路线

### 阶段 0：先修安全/数据正确性（不改结构）

- 日志 `va_copy`；
- ECL exInstr 生命周期与 Start 失败处理；
- Enemy freeze 初始化；
- MSG NUL、ResultScreen chunk 校验；
- 池满返回错误/检查；
- ZunTimer `else if`；
- 回放常量/除零/转义/写入检查。

### 阶段 1：删死代码和统一入口

- 删 `EclHost.hpp`、`Stage::DrawColoredQuad`、`MainMenu::UpdateMenuDigits`、`AssetStore` Zip/AssetRoot、死状态；
- 合并日志入口到 `Log`；
- 修 `GameErrorContext` include 和 `ZunTimer` include；
- 把 `AnmManager::ReleaseVertexBuffer`/`ZunTimer` 实现移回各自文件；
- 简化 `AssetStore` 为单目录。

### 阶段 2：抽共享 helper

- `TomlCodec`（Replay/Score）；
- `JsonAssetLoader`/`OpTable`（Msg/End/Std）；
- `ReplaySlotForStage` + `SaveReplay` 公共段；
- `RegisterMap`（Anm/Ecl）；
- `FormatScore/PadNumber`（Gui/Ascii/Result）。

### 阶段 3：拆大文件

建议顺序（从低风险到高风险）：

1. `ResultScreen` 的分数/符卡/名字/回放四块；
2. `MainMenu` 的屏幕状态；
3. `Gui` 的对话 VM；
4. `AsciiManager` 的菜单/文本/标记；
5. `Player` 的射击/碰撞/Bomb/Border/SHT loader；
6. `BulletManager`/`EnemyManager`/`Stage` 的 spawn/damage/draw；
7. `EclManager` 的 opcode handler 表。

每一步先搬代码、不改行为，保持旧入口转发；用数据/回放/场景对比验证。

### 阶段 4：线程与渲染生命周期

- 先初始化音频图，再启动设备；
- 明确 resample 所有权；
- 共享状态改 atomics 或单线程命令队列；
- 统一 GL context/FBO/VBO 的 cleanup；
- 修状态缓存 key（stride 20 冲突）。

### 阶段 5：补齐回归

- 损坏 TOML/JSON/score 的负例；
- 固定池满、ECL 非法索引；
- 回放保存/读取往返；
- 音频 48 kHz 设备；
- ANM/ECL 错误启动路径。

## 8. 审计边界

- 本文没有运行游戏，也没有修改源码；
- 文件行数、行号会随后续修改变化；
- 所有“可能”条目需要复现后再决定修复优先级；
- 不建议为了“现代化”重写原版行为；优先修所有权/边界/错误处理，再做结构拆分。

