# 02 · 架构与运行流程

## 1. 分层结构

```
                    main.cpp（SDL3 回调入口）
                         │
        ┌────────────────┴─────────────────┐
        │                                  │
   Supervisor                        GameWindow
   状态机 / 配置 / 计时 / 音乐请求     窗口 / GL 上下文 / 固定步长主循环
        │                                  │
        └──────────────┬───────────────────┘
                       │
                     Chain（calc 链 + draw 链）
                       │
   ┌───────────┬───────┴────────┬──────────────┬───────────┐
 GameManager  MainMenu/…      Stage/Player/    Gui/Ascii   ScreenEffect
 （一局游戏） （各界面）        Enemy/Bullet/…   （HUD/文本） （全屏效果）
                       │
                  AnmManager ── AnmScript/AnmOp（动画 VM）
                  EclManager ── EclScript（敌机脚本 VM）
                       │
                  ZunGraphics（D3D8 风格接口）
                       │
                  GLGraphics（OpenGL 3.3 core）
```

关键点：**游戏没有"主循环函数"**。`main.cpp` 只实现 SDL3 的四个回调（`SDL_AppInit`/`SDL_AppIterate`/`SDL_AppEvent`/`SDL_AppQuit`），每帧由 `SDL_AppIterate` 调 `GameWindow::Render()`，`Render()` 内部驱动 `Chain` 的 update/draw 两条链。谁在什么时候被更新、被绘制，完全由链上的注册顺序（优先级）决定。

## 2. `Chain`：回调链

`src/core/Chain.hpp` / `Chain.cpp` 是全局调度器：两条以哨兵为头的侵入式双向链表（`calcChain`、`drawChain`），元素 `ChainElem` 带优先级、回调、生命周期回调（added/deleted）。

- `AddToCalcChain(elem, priority)` / `AddToDrawChain(...)`：按优先级**升序**插入，同优先级稳定（后注册者在后）。
- `RunCalcChain()` / `RunDrawChain()`：从低到高遍历。回调返回 `u32`，语义见 `ChainCallback`：

| 返回值 | 含义 | 链的行为 |
| --- | --- | --- |
| 0 `CONTINUE_AND_REMOVE_JOB` | 本元素已完成 | 从链上摘除并销毁 |
| 1 `CONTINUE` | 继续 | 下一个 |
| 2 `EXECUTE_AGAIN` | 同一元素本帧再执行一次 | 重入该回调 |
| 3 `BREAK` | 停止本链 | 结束遍历，返回 1 |
| 4 `EXIT_GAME_SUCCESS` | 游戏正常退出 | 结束，返回 0 |
| 5 `EXIT_GAME_ERROR` | 需要重启/错误退出 | 结束，返回 -1 |
| 6 `RESTART_FROM_FIRST_JOB` | 从头再来（仅 calc） | 回到链头 |

注意 `GameWindow::Render` 直接比较链返回的**裸整数**（0 = 成功退出，-1 = 错误退出），而不是枚举名。

- `Cut(elem)`：从链上摘除。堆分配的 `ChainElem`（`CreateElem`）在析构里调用 `deletedCallback`；静态/全局元素则直接调用 `deletedCallback`。因此代码里混用两种所有权风格：管理器持有全局元素并自己 Cut，界面/特效投递堆元素并自删。
- `Release()`：程序退出时清空两条链（`SDL_AppQuit` 调用），触发所有元素的 `deletedCallback`。

### 优先级（`src/core/Chain.hpp`）

**calc 链**（更新）：

| 优先级 | 所有者 |
| --- | --- |
| 0 | Supervisor（状态机、输入） |
| 1 | AsciiManager（文本、暂停/Retry 菜单） |
| 2 | GameManager |
| 3 | MainMenu / MusicRoom |
| 4 | Ending |
| 5/6 | ReplayManager 回放注入（高/低） |
| 7 | Stage |
| 8 | Player |
| 10 | EnemyManager |
| 11 | EffectManager |
| 12 | BulletManager |
| 13 | Gui |
| 14 | ResultScreen |
| 15 | ScreenEffect |
| 16 | ReplayManager 录制（高） |
| 17 | 录制模式下的 RNG 链（低） |

**draw 链**（绘制，由远到近）：

| 优先级 | 所有者 |
| --- | --- |
| 0 | MainMenu / MusicRoom |
| 1 | Ending |
| 2 | GameManager（全屏清屏/底色） |
| 3/4 | Stage 高/低 |
| 5/6 | Enemy 高 / Player 高 |
| 7/8 | Enemy 低 / Player 低 |
| 9 | Effect |
| 10 | Bullet（含 ItemManager::OnDraw） |
| 11 | Ascii 弹分数字 |
| 12 | Gui |
| 13 | ResultScreen |
| 14 | ReplayManager |
| 15 | Supervisor（FPS 计数） |
| 16 | AsciiManager（暂停/Retry 菜单） |
| 17 | ScreenEffect（全屏淡入淡出，最后画） |
含义：逻辑更新与绘制**分离**，同一帧内先跑一遍 calc 链（顺序：状态机→UI→游戏→各实体），再跑一遍 draw 链（由远到近）。`AsciiManager` 的菜单画在最后（16），`ScreenEffect` 的淡出盖在所有东西之上（17）。

## 3. `Supervisor`：状态机

`src/core/Supervisor.hpp` / `Supervisor.cpp`（约 1100 行）持有：窗口之外的全局游戏配置、场景状态、计时、音乐请求包装，以及一个 "当前场景是谁" 的状态机。

### 3.1 状态

```
SUPERVISOR_STATE_EXIT = -1
INIT, MAINMENU, GAMEMANAGER, NEXT_STAGE, EXIT_ERROR,
RESULTSCREEN, RESULTSCREEN_FROM_GAME, REPLAY_END,
MUSICROOM, ENDING, RESTART_FROM_BEGINNING, RESTART_STAGE,
NEXT_STAGE_USELESS
```

### 3.2 转换协议（容易看错的地方）

`Supervisor::OnUpdate` 用三个字段：`wantedState`（上一帧结束时的状态）、`curState`（本帧请求的目标）、`prevState`（本帧离开的状态）。

1. 每帧结束时 `wantedState = curState`。
2. 任何模块要换场景，就写 `g_Supervisor.curState = 目标`。
3. 下一帧开头发现 `wantedState != curState`，于是：
   - `prevState = wantedState`（**离开的状态**，不是到达的）；
   - 清空帧时间累加器、清空输入；
   - 按 `(wantedState → curState)` 组合执行切换代码：拆掉旧场景的 chain、注册新场景的 chain、必要时改 `currentStage`；
   - `wantedState = curState`。

所以 `prevState` 表示"从哪来"，菜单用它决定返回时的光标位置（例如从结算返回标题）。

### 3.3 状态流转图

```
INIT ──► MAINMENU ◄──────────────────────────────┐
             │                                   │
             ├─ 开始/练习/Extra ──► GAMEMANAGER ──┤ 通关或放弃
             ├─ 回放 ─────────────► GAMEMANAGER ──┤
             ├─ 音乐室 ───────────► MUSICROOM ────┤
             ├─ 成绩 ─────────────► RESULTSCREEN ─┤ (t=0，无名字输入)
             └─ 退出 ─────────────► EXIT          │
                                                 │
GAMEMANAGER ──► NEXT_STAGE ──► GAMEMANAGER        │
GAMEMANAGER ──► RESTART_STAGE / RESTART_FROM_BEGINNING ──► GAMEMANAGER
GAMEMANAGER ──► ENDING ──► RESULTSCREEN_FROM_GAME ─┘
GAMEMANAGER ──► RESULTSCREEN_FROM_GAME ───────────┘
GAMEMANAGER（回放结束）──► REPLAY_END ─────────────┘
```

- `NEXT_STAGE` 表示"下一面"：切掉整局游戏的管理器，再按 `currentStage` 重建。
- `RESTART_STAGE`（暂停菜单"重来本关"）把 `currentStage--` 后直接转入 `NEXT_STAGE`；`RESTART_FROM_BEGINNING`（Retry/Continue）不经过 `NEXT_STAGE`：普通/练习难度把 `currentStage` 置回 `DUMMYSTAGE`，Extra/Phantasm 则只做 `currentStage--`，然后直接重新注册 `GameManager`。
- `NEXT_STAGE_USELESS` 是原版遗留分支，与 `NEXT_STAGE` 完全相同（代码里有注释说明这是 ZUN 的冗余）。

### 3.4 初始化顺序（`main.cpp` + `Supervisor::AddedCallback`）

1. `Log::SetLogPath(<exe目录>/log.txt)`，写首行日志（保证启动崩溃也有日志）。
2. `g_Supervisor.LoadConfig("th07.toml")`：默认值 → 探测 `thbgm.dat` 决定音乐模式 → 读 TOML → 强制若干开关 → **立即回写**（写失败视为致命）。
3. `GameWindow::CreateGameWindow()`：`SDL_Init(VIDEO)`、建 OpenGL 3.3 窗口、隐藏光标条件。
4. `GameWindow::InitInterface()`：创建 GL 上下文、解析 3.3 函数指针、建离屏 FBO、编译着色器、建 VBO 环。
5. `GameWindow::InitRendering()`：640×480 的视图/投影矩阵、渲染状态、清屏并 present 一帧。
6. `new AnmManager`；`g_Supervisor.RegisterChain()` → 同步触发 `Supervisor::AddedCallback`：
   - `AssetStore::Open()`；读 `th07_0100b.ver`；加载标题 logo；**3 秒 vsync 探测**；
   - `AudioService::Init()`（无设备则静音继续）；加载 `text.anm`；
   - 注册 `AsciiManager`；建顶点缓冲；建 TTF 文本缓冲；解析 `score.dat`。
7. 回到 `SDL_AppIterate` 循环。

退出走 `SDL_AppQuit`：若 `g_GameManager.plst` 的 magic 有效（`AddedCallback` 启动时就会置上，因此正常启动后基本总会成立），用 `ResultScreen::RegisterChain(2)` 的"只解析/写回"模式落盘 `score.dat`；`g_Chain.Release()`；删 AnmManager 与 GL 设备；销毁窗口；写回 `th07.toml`；`Log::Flush()`。

## 4. 主循环：固定步长 + 渲染插值

`GameWindow::Render()`（`src/core/GameWindow.cpp`）：

1. **窗口失焦**：`SDL_WaitEventTimeout(NULL, 1000)` 后直接返回（游戏冻结但事件仍被处理）。
2. **固定步长**：目标 `1/60 s`，用 `SDL_GetPerformanceFrequency` 累计真实时间，单次最多追赶 6 步（clamp 到 0.1 s），每步：
   - `g_Chain.RunCalcChain()`；
   - `g_AudioService.Update()`（游戏线程给 BGM 环形缓冲补水）。
3. **插值系数** `g_RenderAlpha = accumulator / targetDt`（0..1；暂停/Retry 时强制 1）。所有实体保存 `prev*` 与 `*` 两套状态，绘制时用 `g_RenderAlpha` 插值位置/颜色/滚动坐标，从而在 60 Hz 逻辑上呈现平滑运动。
4. **绘制**：`gfxDevice->BeginFrame()`（切换 VBO 环位、失效状态缓存）→ `AnmManager::ResetVertexBuffer()` → 关雾 → `RunDrawChain()` → `AnmManager::Flush()` → `EndFrame()`。
5. `Present()`：`SwapBuffers()`（把离屏 FBO 按 4:3 letterbox 复制到窗口），随后检查截图键。
6. 若 vsync 被判定不可用，用 `SDL_DelayNS` 补齐一帧时间（软件限帧）。

输入：键盘状态在每次 calc 步开始时轮询（`Controller::GetInput` → `g_CurFrameRawInput`）；`ReplayManager` 把原始输入转为 `g_CurFrameGameInput`（录制时复制，回放时替换）。菜单读 raw（`IS/WAS_PRESSED_RAW`），游戏逻辑读 game（`IS/WAS_PRESSED_GAME`）。按住 30 帧后每 8 帧产生一次方向重复（`g_IsEighthFrameOfHeldInput`）。

## 5. 模块交互（谁调用谁）

| 方向 | 说明 |
| --- | --- |
| `main → Supervisor/GameWindow` | 入口只做这两件事 |
| `GameWindow::Render → Chain` | 每帧两次遍历（calc/draw），链上元素由各管理器注册 |
| `Supervisor → 各界面注册/注销` | 状态切换时 `RegisterChain`/`CutChain` |
| `GameManager → Stage/Player/Enemy/Bullet/Item/Effect/Gui` | 进入关卡时按顺序 `RegisterChain`；退出时逆序拆 |
| `EnemyManager → EclManager/EclScript` | 每帧每个敌人调用 `RunEcl`；ECL 指令再回调到 Bullet/Item/Effect/Player/Gui/EnemyManager |
| `所有实体 → AnmManager` | 每个实体自己持有 `AnmVm`，每帧 `ExecuteScript`，绘制走 ANM 顶点批 |
| `AnmManager → ZunGraphics` | 纹理创建/上传、渲染状态、`DrawPrimitiveUP` |
| `TextHelper → EmbeddedAssets` | 从嵌入字体字节建 `SDL_IOStream`，SDL_ttf 渲染进 ANM 纹理 |
| `Gameplay/UI → AudioService` | `PlaySfx`/音乐槽位/淡出；不感知后端 |
| `所有读文件者 → FileSystem → AssetStore` | 先 `assets/` 后 `th07.data/` |
| `Stage → AnmManager`（相机回调） | `AnmManager` 绘制舞台对象时反向调用 Stage 的相机函数（循环依赖通过全局对象解决） |

## 6. 代码风格与"反编译遗产"

理解这个仓库必须接受它的风格：

- **`Zun*` 命名**：`ZunResult`（`ZUN_SUCCESS`/`ZUN_ERROR`）、`ZunBool`（`TRUE`/`FALSE`）、`ZunVec3`/`ZunMatrix`/`ZunColor`/`ZunTimer`/`ZunViewport` 都是原版概念的类型化。
- **结构体布局是契约**：`static_assert(sizeof(GameConfiguration) == 0x38)`、`AnmRawEntry` 0x40、`EclRawInstr` 0xc、`StageReplayData` 0x70800 等；`unused_xx` / `unused_xxx[12]` 是原版布局的空洞，不能随便删。
- **反编译形状**：`goto MERGE`、`LAB_xxx`、`case X:` 穿透、`loop_with_goto_for_some_reason:`、重复的 `if` 块——很多是刻意保留以匹配原版控制流；重构前先确认它不是行为的一部分。
- **两套日志**：`Log`（新写的统一日志，写 `log.txt`）与 `GameErrorContext`（原版错误上下文，现在是转发到 `Log` 的兼容壳）。
- **全局单例**：`g_Supervisor`、`g_GameManager`、`g_Player`、`g_EnemyManager`、`g_BulletManager`、`g_ItemManager`、`g_EffectManager`、`g_Stage`、`g_Gui`、`g_AsciiManager`、`g_AnmManager`、`g_EclManager`、`g_AudioService`、`g_Chain`、`g_Rng`。没有依赖注入，任何文件都能穿到任何层；这是重构的主要障碍，也是与原版保持一致的方式。
- **文件间的越界**：`ResultScreen::ParseScores` 定义在 `GameManager.cpp`；`GameManager::AddCurrentPower` 定义在 `ItemManager.cpp`；`AnmManager::TakeScreenshotIfRequested` 定义在 `main.cpp`；`AnmManager::ReleaseVertexBuffer` 定义在 `Supervisor.cpp`。这些是历史遗留，改的时候别以为找错文件。
