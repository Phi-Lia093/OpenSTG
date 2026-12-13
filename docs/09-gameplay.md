# 09 · 游戏逻辑

这一层是 `src/game/`，约 1.1 万行，是原版玩法系统的直接搬运（保留函数名与结构体布局）。它同时也是"四套小脚本系统"的宿主：ECL、ANM、`.std`、子弹命令、特效 init/update 对——理解这一层要接受它和 `script/`、`ui/` 是互相穿入的。

## 1. 八个模块

| 文件 | 行数量级 | 职责 | 关键类型/全局 |
| --- | --- | --- | --- |
| `GameManager` | 1008 | 一局的状态：分数、残机、Bomb、Power、Cherry、rank、难度、关卡号、暂停/Retry 标志、持久化记录 | `g_GameManager`、`ZunGlobals`、`catk/clrd/pscr/plst` |
| `Player` | 2516 | 玩家：移动/聚焦/子机、射击、Bomb、灵界（Border）、碰撞、死亡/复活 | `g_Player`、`PlayerBombInfo`、`ShtData` |
| `EnemyManager` | 1539 | 敌机池、刷怪、每帧 ECL 驱动、移动模式、死亡/掉落、Boss/符卡计时、时间轴 | `g_EnemyManager`、`Enemy`、`EnemyEclContext` |
| `BulletManager` | 1621 | 敌弹/激光池、弹幕模式、每发子弹的小命令脚本、运动、碰撞、绘制 | `g_BulletManager`、`Bullet`、`Laser`、`EnemyBulletShooter` |
| `ItemManager` | 642 | 道具（点/大点/Bomb/残/樱桃/星）掉落、移动、PoC 线、拾取结算 | `g_ItemManager`、`Item` |
| `EffectManager` | 971 | 粒子/特效池，34 种 effect id 映射到 init+update 回调 | `g_EffectManager`、`Effect` |
| `Stage` | 1162 | 每关背景/相机/雾、`.std` 对象 VM、符卡背景、压暗叠色 | `g_Stage`、`StdRaw*` |
| `BombData` | 1601 | 6 机种 × 聚焦/非聚焦 = 12 种 Bomb 的 calc/draw | `g_BombData[6]` |

所有系统都是**静态全局对象**，池大小固定（敌机 480、子弹 1024、激光 64、道具 1100、特效 400+8、玩家子弹 96、Bomb 子物体 128），用哨兵/轮转游标而不是堆分配。结构体布局按原版 `static_assert` 校验（`EclRawHeader` 0x44、`EclRawInstr` 0xc、`ShtRaw*`、`StdRaw*` 等）。

## 2. 一局的流程

### 2.1 进入关卡（`GameManager::AddedCallback`）

顺序（括号里是 chain 优先级）：

1. 首次加载时重建 `defaultCfg`/`globals`，初始化 RNG 与校验和，按难度/练习设置残机、Cherry 上限、初始 Cherry；
2. `Player`(calc 8) → `Stage`(7) → `BulletManager`(12，含 `etama` 动画) → `EnemyManager`(10，含 `stgNenm` 动画) → `EclManager::Load(stage)`（读 `assets/ecl/ecldataN.lua` 的子程序与 timeline）→ `EffectManager`(11，`effNN` 动画) → `Gui`(13)；
3. 回放模式注册 `ReplayManager`，否则注册录制器；
4. 从 `.std` 头读 BGM 路径并 LoadAudio；第六面特殊处理（停掉常规 BGM、把 `bgm/th07_13b.mid` 预载到槽位 2；第 300 帧 Gui 播放槽位 0，槽位 2 由幽幽子的 ECL ex 指令在战斗阶段播放）；
5. `stageRngSeed = g_Rng.seed`；
6. `currentStage++`。

下一面重进 `AddedCallback` 时只重载每关资源，保留分数/Cherry/rank 等跨面状态（`IsInitialStageLoad()` 区分）。

### 2.2 每帧更新顺序（calc 链）

```
Supervisor(0) 输入、状态切换
AsciiManager(1) 暂停/Retry 菜单、文本队列
GameManager(2) 暂停键、计分显示插值、慢速跳帧、重放同步
Stage(7)       .std VM：相机/雾/背景脚本、对象更新、符卡背景计时
Player(8)      输入、Bomb/灵界、死亡/复活、射击、子弹、子机、UI
EnemyManager(10) 时间轴 → 每敌：ECL、移动、碰撞、死亡、回调、动画
EffectManager(11)
BulletManager(12) 道具更新 → 子弹 → 激光
Gui(13)        对话 VM、HUD 状态、过关判定
ResultScreen(14) / ScreenEffect(15) / Replay(16,17)
```

绘制顺序（draw 链）保证层次：GameManager(2) → Stage 高(3)/低(4) → Enemy 高(5) → Player 高(6) → Enemy 低(7) → Player 低(8) → Effect(9) → Bullet(10) → 弹分文字(11) → Gui(12) → 结算(13) → 回放(14) → FPS(15) → 菜单(16) → 全屏淡出(17)。

## 3. 各模块要点

### 3.1 GameManager

- **分数**：内部按 ×10 存储（`AddScore(x)` 加 `x/10`），钳制 1e9；HUD 用 `guiScore` 每帧追赶真分（`(score-guiScore)>>5`）。
- **Cherry / 灵界**：`cherry`、`cherryMax`、`cherryPlus`；`AddCherryPlus` 在达到 `cherryStart+50000` 时激活 Border；Bomb 按 `cherryDrain` 持续扣，死亡/符卡超时按难度扣 25% 等。
- **Rank**：擦弹 +6、点道具 +3/+10、Power 道具 +1/+5、开 Bomb −200、死亡 −1600、奖残 +200；100 subrank = 1 rank。
- **难度**：`difficultyMask = 1 << difficulty`，影响 ECL 指令掩码、初始残机、Cherry 上限、Boss 伤害倍率、道具分数等。
- **解锁判定**：`HasReachedMaxClearsAnyDifficulty/ShotType`、`HasUnlockedPhantasm`（60 张符卡 + Extra 通关后置 `clrd[..][PHANTASM]=99`）、`HasUnlockedPhantasmAndMaxClears`，菜单据此显示/隐藏 Extra/Phantasm。
- **反作弊 stub**：`CheckGameIntegrity()` 恒为 FALSE；校验和机制仍在算（`ZunGlobals` 的 `curCsum`），但没有任何调用点会因此终止/惩罚。这是刻意关闭的。
- **时间停止**：`isTimeStopped` 只被写成 0，从未置 1，相关 early-out 是死路径。

### 3.2 Player

- **移动**：四方向 → 九向；聚焦时用机体数据（`assets/sht/*.toml`）的 `speed_focus`/`speed_diagonal_focus`；活动范围 `(8,16) 368×416`；Bomb 期间可用倍率减速；乘 `effectiveFramerateMultiplier`。
- **子机**：5 状态（隐藏/未聚焦/聚焦中/已聚焦/解除中），8 帧过渡；普通布局与 Sakuya B 的旋转布局两种。
- **射击**：读 TOML 机体数据（每机种 2 个文件：普通/聚焦），按 Power 选等级，96 个 `PlayerBullet` 槽 + 函数指针表（`ShtData` 的 fire/update/draw/hit 回调）；Marisa B 在 Bomb 期间不射击。
- **Bomb**：12 种（见 §3.8）；按下时扣 Bomb、清符卡收取状态、调用对应 calc；**死亡炸弹**（deathbomb）窗口是把 `respawnTimer` +6 帧。
- **灵界**：激活后 540 帧无敌、Cherry 随时间转成 `cherryPlus`；被击中或主动 Bomb 会 "Break"（清屏 + 掉 Cherry）；自然结束时给 Cherry/分数奖励。
- **碰撞**：先测 Bomb 清屏盒（带缓存），再测 hitbox；Border 状态被击中改为 Break 而非死亡；擦弹盒外扩 20 px；激光用旋转矩形 + 每 12 帧擦弹判定。
- **死亡/复活**：`Die` → `UpdateDeath` 倒计时 → 惩罚（Power/Cherry/rank、掉落道具）→ 若还有残机则重生（60 帧清弹宽限 + 240 帧无敌），否则 `isInRetryMenu`。
- **机种差异**多由 `assets/sht/` 数据驱动；代码差异集中在 Sakuya B 子机、Marisa B Bomb 时停射、灵梦 A 的 Cherry/伤害特判。

### 3.3 EnemyManager

- 每个敌人带 3 个 ANM VM、16 层可保存的 ECL 上下文栈、32 个中断槽、32 个激光、24 个特效、96 个历史采样与拖尾顶点。
- 每帧顺序：Bomb 冻结判断 → `RunEcl`（Lua 协程 + `EclManager::UpdateFrame`）→ 移动/夹取/特效跟随 → 拖尾 → 越界/碰撞 → 生命/计时回调 → 三个 VM 的动画 → 接触/子弹碰撞与伤害 → 死亡/掉落 → 染色/血条/特效/计时器。
- **死亡**：Boss 转 DESPAWN 并清 `bossPresent`；杂兵掉落按 `itemDrop` 或 `g_ItemDropTable` 随机；Boss 无符卡时清屏并给奖励。`HandleLifeCallback`/`HandleTimerCallback` 是 Boss 换阶段的机制（计时回调还会清弹幕并扣 25% Cherry）。
- **时间轴**（`RunEclTimeline`）：遍历由 `assets/ecl/ecldataN.lua` 解码出的指令数组，负责刷怪（含镜像/随机坐标）、对话、等待、设置 Boss 中断、改玩家 Power、等 Boss 退场；不再读 `.ecl` 二进制。
- **Boss/符卡**：`SET_BOSS` 填 `bosses[8]`；`SpellcardInfo` 是 ECL、玩家（Bomb/死亡/擦弹）、敌人伤害、Gui 共享的符卡状态；捕获分数在 `UpdateFrame` 里随时间衰减。

### 3.4 BulletManager

- 11 种弹型模板、28 色板、1024 子弹 + 64 激光。
- ECL 的 9 个 `SPAWN_BULLET_PATTERN_*` 指令先填 `EnemyBulletShooter`，再循环生成：支持扩散/环/环偏移/随机/瞄准等 `aimMode`，速度插值，生成动画（快/普通/慢），以及"上次模式"重放。
- 每发子弹可带 5 条命令（`BulletCommand`）：速度爆发、目标速度、目标角度、方向变化后恢复/朝向玩家、反弹、生成延迟。这是**第三套小脚本**。
- 激光是 3 状态机（生成/激活/消散）；原版的 hitbox "ZUN bug"（生成/消散时判定只有宽度一半）被刻意保留。
- 清屏：`RemoveAllBullets/DespawnBullets/RemoveBulletsInRadius` 支持转道具、转分数、保留 `0x1000` 标记的弹。
- 绘制：激光按插值画，然后画道具（`ItemManager::OnDraw` 由这里调用），再按 `(blendMode, collisionType, texture)` 稳定排序后画子弹——这是移植时加的批处理优化。

### 3.5 ItemManager

- 10 种道具：小/大 Power、Point、Bomb、残、Full Power、Cherry、小 Cherry、星、Point 弹。
- 下落（终速 3.0、加速度 0.03）；越过 PoC 线（`pocY`，Power 满 128 或 Extra/Phantasm，或 Border 中）自动吸收；`AUTOCOLLECT` 状态有独立速度。
- 结算：Power 满时小/大 Power 转 Cherry；Point 按离 PoC 距离计分（50000 基准）；Power 满时溢出分给 `g_FullPowerScoreBonus`；Bomb/残/Full Power 各有规则；Cherry/星按擦弹与 Cherry 数计分。
- 更新/绘制由 `BulletManager` 调用（没有自己的链）；`GameManager::AddCurrentPower` 的实现也在这个文件里。

### 3.6 EffectManager

- 400 普通 + 8 特殊槽；`g_EffectMapping[34]` 把 effect id 映射到 ANM 脚本 + init/update 回调（物理、轨道、聚集、爆散、附着玩家/相机、天气等）。
- 按 `drawType` 分 4 层；layer1（billboard/天气）由 `Stage::OnDrawLowPrio` 绘制，其余在 draw 链 priority 9。
- 相机传送后的偏移修正、`ModifyEffect1eAcceleration` 是外部直接摸池子的特例。

### 3.7 Stage

- `.std` 是**第三套字节码**（相机位置/朝向/FOV 关键帧、雾、颜色、背景脚本、对象实例），在 `Stage::OnUpdate` 里直接解释。
- 每关加载背景 ANM（`stgNbg`，第四面额外 4 个）与对象四边形，按视锥剔除后绘制；世界空间 billboard 用 `AnmManager::Draw3`。
- 符卡背景：`SPELLCARD_STATE_STARTING/ACTIVE/ENDING` + 1–2 个 `spellcardVms`。
- `SmoothBlendColor` 提供 Bomb/Border 的压暗叠色（原版的全屏染色）。

### 3.8 BombData

- `BombData` 结构只有四个函数指针（普通/聚焦的 calc/draw）+ 3 个共享 helper；`g_BombData[6]` 按 `character*2 + shotType` 选。
- 12 个函数对（灵梦 A/B、魔理沙 A/B、咲夜 A/B × 聚焦与否），每个负责：持续时间、无敌帧数、Cherry 消耗、伤害盒/清屏盒生成、立绘/符卡名显示、屏幕震动、移动速度倍率。
- 例：灵梦 A 8 个阴阳玉扩散爆炸；魔理沙 B 聚焦是全屏 Master Spark；咲夜 A 最多 96 把飞刀；咲夜 B 停弹 + 时间残影。
- 它们是"数据以代码表达"的典型：24 个函数形状相同，只有参数和生成模式不同。

## 4. 完成度与遗留

**完整**：全部 6 面 + Extra + Phantasm、12 种 Bomb、Border/Cherry、符卡/捕获分、道具/奖残、暂停/Retry/Continue、结算/ED、回放/演示、练习模式。原版的已知 bug（激光 hitbox、Stage 背景脚本 VM 用错字段等）被刻意保留。

**遗留/死代码**：

| 项 | 说明 |
| --- | --- |
| `TH07_HEADLESS` 分支 | `BulletManager`/`ItemManager`/`EffectManager` 各有一份 headless stub，构建里没有 headless 目标，是死代码（也是"同名函数出现两次"的来源） |
| `EclHost.hpp` | 未实现的抽象，实际不使用 |
| `isTimeStopped` | 永远 0，相关分支不可达 |
| `Stage::DrawColoredQuad` | 声明但未定义/未使用 |
| `MainMenu::UpdateMenuDigits` | 声明未定义 |
| 注释里的环境变量 | `TH07_ECL_LUA`/`TH07_ECL_TRACE`/`TH07_DEBUG_RNG`/`TH07_ANM_LUA_*` 已不存在，别按旧文档设置 |
| `EnemyManager::HasActiveBoss` | 疑似未使用 |
| 边界检查 | `bulletTypeTemplates[sprite]`、时间轴 `bosses[]` 解引用没做越界/空检查；用出厂数据安全，但改数据要小心 |

**能不能通关？** 从代码看没有阻断性问题：所需系统全部实现，8 关 ECL 子程序全部 Lua 化。风险在环境（数据/工具链）与"没有自动化回归"——删掉二进制解释器后，ECL 的等价性只剩旧文档里的比对记录，验证工具在当前树里跑不起来。
