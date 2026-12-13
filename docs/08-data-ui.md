# 08 · 数据层与界面

## 1. 配置：`th07.toml`

### 1.1 为什么换

原版把 56 字节二进制结构直接 `fread` 进 `g_Supervisor.cfg`，任何一个字节错位都会让全部设置变成默认值。现在：

- 每个字段有名字；
- 选择项用词而不是数字（`default_difficulty = "normal"`）；
- 越界值**钳制并报告**，而不是丢弃整个文件；
- 缺失字段保留默认值（部分文件合法）；
- 解析错误报告行号。

内存结构 `GameConfiguration` 的**大小**不变（`static_assert(sizeof == 0x38)`），所以菜单和所有 `cfg.*` 读取代码不用改（它们按字段名访问）；但字段偏移被改过（见 §1.3 的兼容性提醒）。

TOML 读取器 `src/data/Toml.cpp` 是**为这个文件写的手写子集**：表、数组表、注释、字符串（含 `\uXXXX`）、整数、浮点、布尔、同类型数组。不支持日期、内联表、多行字符串、单引号串、点号键、十六进制。错误带 `line N: …`。`tools/test_toml.py`/`test_config.py` 是它的独立测试（但后者路径已过期）。

### 1.2 配置项

| 分组 | 键 | 对应字段 | 默认 | 说明 |
| --- | --- | --- | --- | --- |
| `[keys]` | `shoot/bomb/focus/menu/up/down/left/right/skip/return_to_title/reset/screenshot` | `g_KeyMapping` | Z/X/LShift/Escape/方向键/LCtrl/Q/R/Home | SDL scancode 名；`"none"` 解绑 |
| `[game]` | `lives` | `lifeCount` | 2 | 钳 0–4 |
| | `bombs` | `bombCount` | 3 | 钳 0–3 |
| | `default_difficulty` | `defaultDifficulty` | `normal` | easy/normal/hard/lunatic/extra/phantasm |
| | `play_sounds` | `playSounds` | true | **目前无效果** |
| | `windowed` | `windowed` | true | false = 全屏 |
| | `resolution` | `resolution` | `1280x960` | 640x480 / 1280x960 / 1920x1440 / 2560x1920 / 3840x2880（1/2/3/4/6 倍） |
| | `frameskip` | `frameskipConfig` | 0 | 实际只影响 FPS 计数，不跳帧 |
| | `effect_quality` | `effectQuality` | `beautiful` | worst/medium/beautiful |
| | `slow_mode` | `slowMode` | false | 故意降速（延时补帧） |
| | `shot_slow` | `shotSlow` | true | 射击时的慢速（原版行为） |
| | `music_mode` | `musicMode` | 自动 | off/wav/midi；缺省由 `thbgm.dat` 探测 |
| | `pad_axis_x/y` | `padAxisX/Y` | 600 | 手柄已移除，仅保留布局 |
| `[graphics]` | `color_mode_16bit` | `colorMode16bit` | 0 | 实际渲染始终 32 位 |
| | `disable_fog/z_buffer/gouraud/texture_blend` | 各开关 | 0 | 部分真有效（雾/深度），部分只记录 |
| | `color_add_emulation` | `colorAddEmulation` | 0 → 强制 1 | 影响文本选中高亮路径 |
| | `use_16bit_textures` | | 0 | 死开关 |
| | `no_vertex_buffers` | | 0 | 改变 `Draw3` 路径（有已知陈旧纹理因子问题） |
| | `force_back_buffer_clear` | | 0 | 只记录 |
| | `disable_item_draw_around_playfield` | | 0 | 影响 HUD 物品绘制区域 |
| | `force_reference_render` | | 0 | 只记录 |
| | `redraw_every_frame` | | 0 → 强制 1 | HUD 重绘 |
| `[audio]` | `preload_bgm` | `preloadBgm` | 0 | 空实现 |
| `[display]` | `disable_vsync` | `disableVsync` | 0 | 关闭硬件 vsync，用软件限帧 |

另有 `[input]` 段只会被写出来（空的，历史残留）。键位配置**没有菜单**，只能改文件。

### 1.3 生命周期

- 启动时、窗口创建之前：`LoadConfig` 设默认值 → 探测 `thbgm.dat` → 读 TOML → 强制若干位 → **立即回写**（写失败 `Fatal`）。
- 退出时 `SDL_AppQuit` 再回写一次。
- 没有从原版二进制 `th07.cfg` 迁移的代码；旧文件不会被读取。
- 写文件是"截断 → 直接写"，非原子（崩溃可能留下半个文件，下次按默认恢复）。
- 文件位置 = exe 所在目录（`GetPrefPath` == `GetBasePath`），因此安装目录必须可写。

> `GameConfiguration` 的大小仍是 0x38，但字段偏移被改过。现在回放与成绩档都是文本、按名读写，这个历史布局问题不再影响存档；它只影响旧二进制数据的兼容性（已放弃）。

## 2. 回放：`ReplayManager`

### 2.1 格式（TOML 文本）

回放是 `.rpy` 扩展名的 TOML 文件，格式是 `format = "th07-replay/1"`：

| 部分 | 内容 |
| --- | --- |
| 根表 | 机种/难度/总分/慢速率/名字/日期；`[config]` 存与游戏设置同名的字段 |
| `[[stage]]` | `slot`（0..6，原版存储槽）、分数/道具/Cherry/残机/Bomb/rank/RNG seed 等前缀字段 |
| `runs` | RLE 扁平整数数组：`[重复帧数, 按钮掩码, 事件标志, ...]` |
| `fps` | 每 30 帧一个字节的 FPS 流 |

解码器（`src/data/ReplayFormat.cpp`）把文本展开成与旧二进制相同的 header + stage + FPS 内存布局，所以播放/菜单代码不用改。不再有 magic/checksum/加性混淆/LZSS。

### 2.2 录制/播放

- 每面开始时若不在回放中，`GameManager` 注册录制链（文件名 `replay/th7_00.rpy`）；录制器每帧存 raw 输入、每 30 帧存 FPS 字节、每帧清 RNG 计数并记录 `g_Rng.seed`。
- 播放：菜单选回放 → `GameManager` 以 replay 模式注册 → TOML 解码 → 恢复机种、难度、分数、残机/Bomb/Power、rank、RNG seed、配置，之后每帧用文件里的输入替换 `g_CurFrameGameInput`。
- 保存：结算页 15 个固定槽 `replay/th7_01..15.rpy`（名字由玩家输入 8 字符）；`SaveReplay` 拒绝"嵌入配置与当前配置不一致"（非练习且难度 < Extra）和 `slowMode` 的局；`timingBad` 只在录制时让该帧被跳过，不是保存时的判据。`SaveReplay2` 用于 Phantasm 分数更新时重写已有文件。
- 标题画面 900 帧无输入后播放 attract demo（`assets/demo/demorpy{0,1,2}.rpy`，同一种文本格式）。

### 2.3 已知问题

- 不兼容旧二进制 `.rpy`（已决定）；文本文件没有 checksum，损坏只会导致该文件读不出。
- 录制仍用固定容量缓冲（每面 115189 帧上限）；超出会在保存前由录制端截断/失败。
- 文本 RLE 体积约为旧 LZSS 的 2–4 倍（单 demo 17–37 KB），仍可接受。
- 回放中录进的事件标志（暂停等）播放时基本未使用；FPS 字节的 timing 位在播放端会被读回并恢复 `isFpsBad`。

## 3. 文件系统与资产入口

- `FileSystem::GetBasePath(name)` = `SDL_GetBasePath() + name`；`GetPrefPath` **就是** `GetBasePath`（所有存档写在 exe 旁，便于绿色版/多份共存）。
- `FileSystem::OpenFile(path, isExternal)`：`isExternal=0` 走 `AssetStore`（先完整名后 basename），找不到直接 `Fatal`；`isExternal=1` 直接开文件系统（回放、score.toml 等）。
- 写文件：`WriteDataToFile`（配置、score.toml、回放、截图）。

**程序写出的文件**：`log.txt`、`th07.toml`、`score.toml`、`replay/*.rpy`（文本）、`snapshot/*.bmp`。因此**安装目录必须可写**；且在只读位置启动会因配置回写失败而直接退出。

`AssetStore` 的细节（目录/ZIP 两种容器、`assets/` 优先、`th07.data/` 兜底、`Exists/List` 只看数据目录）见 [04-资源与数据管线](04-assets.md) 第 3 节。

## 4. 界面与流程

### 4.1 界面一览

| 文件 | 作用 | calc/draw 优先级 | 驱动状态 |
| --- | --- | --- | --- |
| `MainMenu.cpp` | 标题、开始/练习/Extra/回放/成绩/音乐室/选项/退出、demo 播放 | 3 / 0 | `MAINMENU` |
| `Gui.cpp` | 游戏内 HUD、Boss 血条/符卡、关卡对话 VM、过关结算条、转场 | 13 / 12 | 随 `GameManager` |
| `AsciiManager.cpp` | 点阵文本、分数弹字、Cherry 槽、Boss 标记、**暂停菜单/Retry 菜单** | 1 / 11(弹字)、16(菜单) | 全程 |
| `MusicRoom.cpp` | 曲目列表、评语、播放 | 3 / 0 | `MUSICROOM` |
| `ResultScreen.cpp` | 成绩页、符卡收集、名字输入、回放保存、总体统计、`score.toml` | 14 / 13 | `RESULTSCREEN(_FROM_GAME)` |
| `Ending.cpp` | ED/Staff Roll，解释 `.end` 文本脚本 | 4 / 1 | `ENDING` |
| `ScreenEffect.cpp` | 全屏/游戏区淡入淡出、震屏、脉冲、纯色四边形工具 | 15 / 17 | 一次性 |
| `TextHelper.cpp` | SDL_ttf 把文本烘进 ANM 纹理 + SJIS→UTF-8 | — | 全程 |

### 4.2 标题与菜单流转

```
标题（title00.jpg + title01.anm 164 个 VM）
 ├─ START           → 难度（4 档）→ 角色（3）→ 机种（2）→ GAMEMANAGER
 ├─ PRACTICE        → 难度 → 角色 → 机种 → 关卡选择（按 clrd 解锁）→ GAMEMANAGER
 ├─ EXTRA START     → 需任一机种 6 面通关；Extra/Phantasm 选择（Phantasm 需额外解锁）→ …
 ├─ REPLAY          → 回放列表（15 固定槽 + 用户 th7_ud????.rpy，最多 45）→ 选面 → 播放
 ├─ RESULT          → ResultScreen（分数页，不改名）
 ├─ MUSIC ROOM      → MUSICROOM
 ├─ OPTIONS         → 残机数 / 颜色位深 / 音乐模式 / 音效开关 / 窗口/全屏 / slow mode / 重置 / 退出
 └─ EXIT            → SUPERVISOR_STATE_EXIT
idle > 900 帧 → attract demo
```

选项菜单**被删掉了"键位配置"页**（原版 9 行变 8 行），键位改在 `th07.toml`；改 `windowed`/`colorMode16bit` 会请求"退出错误"，程序只是记日志后退出，不再像原版那样自重启。

### 4.3 游戏内 HUD 与对话

`Gui` 加载 `front.anm`、每角色的脸/加载图、`stdNtxt.anm`、`msgN.dat`，负责：

- 分数/残机/Bomb/Power/擦弹/Point/Cherry 数字（文本通过 `AsciiManager` 排队，随后统一绘制）；
- Boss 血条（`ScreenEffect::DrawColoredQuad` 画条，分段颜色随生命标记变化）、符卡倒计时、符卡名与收取奖励数字；
- 关卡对话：`msg*.dat` 是**第四套小字节码**（`MsgOpcode`），在 `GuiImpl::RunMsg` 里执行：立绘显示/切换、逐行文本、停顿/跳过、VM 中断、放音乐、冻结、淡出、下一关；
- 过关结算条：清关奖励、点道具/擦弹/点道具奖励、难度倍率、残机惩罚、总计；
- 关卡转场：`MSG_STAGERESULTS` 截图 + 168 个过渡四边形；`MSG_NEXT_LEVEL` 决定下一面/结算/ED/回放结束。

### 4.4 暂停/Retry/Continue

- 暂停：`GameManager::Pause()` 设 `isInPauseMenu`，`AsciiManager::PauseMenu` 接手（恢复/返回标题/重来本关）；失去焦点自动暂停。
- Game Over：`Player` 置 `isInRetryMenu`，`AsciiManager::RetryMenu` 接手（Continue/返回结算）；重试次数上限按游玩时长（3/4/5），Extra/Phantasm 不提供。
- 两者都通过改 `g_Supervisor.curState` 完成场景切换。

### 4.5 结算、ED、音乐室

- `ResultScreen::RegisterChain(type)` 三种模式：`0`=标题进入的分数页（无名字输入）；`1`=一局结束后（名字输入/回放保存/最终统计）；`2`=`SDL_AppQuit` 时只解析并回写 `score.toml`（不建链）。
- `score.toml` 是纯 TOML：`[[high_score]]`、`[[spell_card]]`、`[[clear]]`、`[[practice]]`、`[last_name]`、`[play_stats]`/`[[play_stats_row]]`、`[version]`。解码时还原为原 `Th7k` chunk 流，`GetHighScore/ParseCatk/ParseClrd/ParsePscr/ParsePlst` 逻辑不变；不再有 XOR/LZSS/校验和。
- 结算页含原版的"全关卡记 99"作弊码（按住 focus/skip 再 ↑↑↑ DD ↓↓ QQQ）。
- ED：`Ending` 读 `data/end*.end` 文本脚本（`@b` 背景、`@a` staff VM、`@V/@v` 滚动、`@m/@M` 音乐、`@s/@c` 文本时序/颜色、`@r/@w` 等待、`@0-@3` 淡入淡出、`@z` 结束），按是否有 continue 选 bad/normal ending。`@z` 触发链移除并转到 `RESULTSCREEN_FROM_GAME`。
- 音乐室：解析 `data/musiccmt.txt`（`@` 块：路径/曲名/最多 8 行评语），选中即 `PlayAudio`；**没有解锁机制**（全部可见）。
- `ScreenEffect`：5 种效果（淡出、震屏、游戏区淡入、脉冲、全屏淡入），每个是一次性链元素，结束自删；`DrawSquare`/`DrawColoredQuad` 是全局复用的 immediate 四边形工具。

## 5. 文字系统（两条路）

1. **点阵**（`AsciiManager`）：256 条字符串槽，字符来自 `ansi.anm` 精灵表；`AddString` 排队，绘制在最后统一 flush；GUI 字符串裁剪到游戏区，菜单裁剪到全屏；另有 720 条弹分、3 条大字弹分、Cherry 槽与 Boss 标记。
2. **TTF 烘焙**（`TextHelper`）：把文字画进 ANM 的空白纹理区域（对话、标题、符卡名、ED 等）。`IsUtf8` 判定失败时按 Shift-JIS 转换（`support/sj2utf8`，转换表 157 KB）。字号 2 倍超采样再缩小，描边用四次偏移 blit。

## 6. 数据层与界面小结

- 数据层把"文件从哪来、配置/存档怎么写"收拢到 `data/`；界面层只通过 `Supervisor` 换状态、通过 `AudioService` 出声、通过 `AnmManager` 画。
- 界面层功能完整（旧文档与源码一致），主要差异是**移除键位菜单/手柄**、**改窗口选项后退出而非重启**、以及 `AsciiManager` 同时承担文本/暂停/Retry 三件事这类结构性问题。
- 两处需要注意：`ResultScreen` 依赖 `g_GameManager` 的全局表（`catk/clrd/pscr/plst`），`MainMenu` 在构造时调用 `ResultScreen::OpenScore/Parse*` 把 `score.toml` 读进这些表——所以"菜单里显示历史成绩"和"游戏里更新记录"是同一份内存。
