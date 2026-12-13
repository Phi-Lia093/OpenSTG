# 05 · 脚本系统（ANM / ECL）

游戏里有三套字节码：**ANM**（动画/精灵 VM）、**ECL**（敌机行为 VM）、**`.std`**（关卡背景/相机 VM）。ECL 已改成 Lua；ANM 已改成声明式 JSON 时间轴；`.std` 也已改成声明式 JSON（`assets/std/stageN.json`，`StdModern` 装载），旧的二进制执行输入不再进入运行目录。这一章主要记录 ANM/ECL 的迁移过程，`.std` 的格式另见文档。

## 1. 设计动机

旧 `ROADMAP.md` 的说法：这两套 VM 是"数据即程序"的典型——想改一个符卡的弹幕，必须反汇编 ECL 字节码。改成 Lua 之后：

- 数据变成可读、可编辑的源码（`assets/` 提交进仓库）；
- 指令语义仍然只有一份实现（`AnmOp::Run` / `EclManager::ExecuteInstruction`），不会出现"Lua 版和解释器版行为漂移"；
- 可以先让原解释器和 Lua 版**逐指令对比**，验证通过后再删掉解释器。

代价：运行时依赖 Lua 5.4（静态链接进 exe），并引入了一个"脚本驱动"的调试面。

## 2. ANM：动画

> ANM 的现代格式见 [12](12-anm-modern-plan.md)。`AnmManager` 只读 `anm/<name>/animation.json`，
> 用 `AnmModern` 播放器执行声明式 timeline/states；下面的 `AnmEntryFile`/`AnmScript`/`AnmOp`
> 段落是迁移前的历史说明，相关执行代码已删除；原始 `animation.lua` 已归档到本机
> `.tools/anm_lua_source/`，只供 `tools/convert_anm.py` 转换，不再进入仓库/运行目录。

### 2.1 加载路径

```
AnmManager::LoadAnms(i32 anmIdx, "data/xxx.anm", spriteIdxOffset)
   ├─ 去掉目录与扩展名 → currentAnmName = "xxx"
   ├─ AnmEntryFile::Count("xxx")   → 打开 assets/anm/xxx/animation.lua，执行一次，
   │                                 把返回表存进 registry，统计 entry 数
   └─ 对每个 entry i：
        AnmEntryFile::Load(...)     → 读 texture/width/height/sprites/scripts/labels
        AnmManager::LoadAnm(...)    → 建纹理、写 sprite 记录、登记脚本槽位
```

关键事实：

- **二进制 `.anm` 完全不读**。`data/xxx.anm` 这个名字只用来推导 `anm/xxx/`；描述缺失时 `Fatal`。
- 每个 entry 的 `sprites[]` 被换算成全局 `sprites[MAX_SCRIPTS_SPRITES]` 记录；`scripts[].index` 加上本文件的 `spriteIdxOffset` 得到 **全局脚本槽号（slot）**，即 VM 的 `anmFileIdx`。
- `scriptOrigins[slot] = { 动画名, entry 号, 流号 }`：因为槽号无法反推出"哪个动画/哪条流"，而启动一条流需要这三样。
- `scripts[slot]` 里存的是哨兵指针 `(AnmRawInstr *)1` 而不是真正的指令缓冲——游戏里很多旧代码用 `vm->currentInstruction != NULL` 判断"这条流还活着"，哨兵让它继续成立。

### 2.2 三类 Lua 状态

| 状态 | 位置 | 数量 | 用途 |
| --- | --- | --- | --- |
| 描述解析状态 | `AnmEntryFile` 单例缓存 | 1 | 执行 `animation.lua`，拿回 entry 表 |
| 动画运行时状态 | `AnmScript` 的 `g_states: map<animName, State>` | 每个动画一个（最多 63） | 存放该动画的脚本函数；VM 的协程属于创建它的状态 |
| ECL 状态 | `EclScript::g_state` | 1 | 注册 C 函数、加载 `host.lua`、缓存每关子程序表 |

所有状态用 `luaL_newstate()` + `luaL_openlibs()` 创建——**脚本是完整 Lua，不是沙箱**（能 `os.exit`、能 `io`）。状态在进程生命周期内**从不关闭**（`AnmScript::Shutdown`/`EclScript::Shutdown` 有实现但无人调用）。

### 2.3 一条脚本 = 一个协程

每条流是 entry 表里的一个 Lua 函数，接收 `s`（VM 句柄）。开始一条流时：

1. `SetAndExecuteScript(vm, hasScript)` 把 `currentInstruction` 置哨兵、时钟清零；
2. `AnmScript::Start` 按 `scriptOrigins[slot]` 找到 `(动画, entry, 流号)`；
3. `BuildCoroutine` 取 `root[entry][streamIndex]` 函数，`lua_newthread`，构造 `s`：`{vm=lightuserdata, startAt=中断标签, 方法表}`；
4. 协程句柄保存在 `std::map<const AnmVm*, Running>`（**不能**放进 `AnmVm`：该结构体构造函数会 `memset` 自己，装不下 `std::string`/thread）。

每帧 `AnmManager::ExecuteScript(vm)` 做两件事：

- 恢复协程（最多 256 次 resume/帧）；
- 跑所有 VM 共有的"帧尾更新"：角度速度、5 组插值器（位置/颜色/透明度/旋转/缩放，6 种缓动）、缩放增量、UV 滚动、时钟 `++`。

### 2.4 等待与跳转

- `s:at(t)`：`while (requested > clock) return lua_yieldk(L, 1, requested, continue)`。必须用 `lua_yieldk` + continuation——普通 `lua_yield` 恢复后不会回到 C 函数，等待会失效（旧文档记录过这个坑）。`requested` 是"要等到的时间"，`Run` 用它判断本帧是否结束。
- 普通跳转：生成 `SET_CLOCK(time, target); goto J<target>`。`target` 是二进制流里的绝对字节偏移，所以标签名就是 `J<offset>`。两者必须成对出现：只跳不设时钟会让下一个 `at(t)` 立即满足、脚本空转。
- 循环（`DEC_JUMP`）：生成 `if s:LOOP_BACK({r=N}, time, target) then goto J<target> end`，`LOOP_BACK` 负责递减计数、设时钟、返回是否继续。
- 中断（`INTERRUPT_LABEL`）：不是"跳进当前协程"，而是**按标签重建协程**——`labels` 表声明这条流有哪些标签及入口时钟；`pendingInterrupt` 到来时 `SetAndExecuteScript` 用 `startAt=label` 重建，流顶部的 `local at = s:entry(); if at == 2 then goto L2 end` 负责分发。请求的标签不存在时回退到 `-1`（原版的终止标签）。

### 2.5 指令语义与参数编码

- 所有 82 个 ANM 操作码都有名字（`AnmScript.cpp` 的 `kNames`），通用方法闭包把"操作码号 + 参数"打包成**栈上的合成 `AnmRawInstr`**，交给 `AnmOp::Run`——和原解释器调用的是同一份实现。
- 参数编码：
  - 整数 → Lua integer；
  - 浮点 → **IEEE-754 位模式写成 Lua 整数**（例如 `SET_TRANSLATION(1107296256, 1098907648, 1056964608)` 就是 `(32.0, 16.0, 1.0)`），因为 `AnmOp` 按操作码决定把这个 32-bit 槽读成 int 还是 float；
  - 寄存器 → `{r = N}` 表，设置 `flags` 对应位，`AnmOp` 用 `ArgIntPtr`/`ArgFloatPtr` 读写 VM 寄存器。
- `STOP`/`STOP_HIDE`：`AnmOp` 返回 `EndFrame`，协程 yield `-1`；`Run` 在 `isStopped` 时不再恢复它（等价于原解释器"时钟回退、下帧重跑同一条"）。
- `EXIT`/`EXIT_HIDE`/`EXIT_HIDE2`：返回 `Stop`，协程 yield `-2`，流结束；`currentInstruction` 清空。若不这样处理，协程会继续跑过流尾并让帧尾更新继续作用（旧文档记录过"子弹退出后还在长大"的 bug）。

### 2.6 已知 ANM 缺口：条件跳转没有被分支

**这是当前 ANM 转录最实质的缺陷。** `AnmOp::Run` 里的 12 个 `JUMP_IF_*` 在条件成立时会设置 `vm->currentInstruction` 并返回 `OpResult::Restart`；但 Lua 路径的 `Lua_Instruction` 只处理 `EndFrame` 和 `Stop`，**忽略 `Restart`**，而协程没有指令指针可读。生成的 Lua 里条件跳转也只是一次普通调用，之后是直线代码。

实际数据里共有 **5 处条件跳转，集中在 2 个动画**：

- `assets/anm/stg1enm/animation.lua:320,324,328`：`RAND` 四选一决定精灵（42/43/44/45），现在总是走到 42 并 `goto J184` 跳过其余分支；
- `assets/anm/etama/animation.lua:754,1104`：两处 `JUMP_IF_NEQ` 决定子弹的角度速度/精灵选择，同样只走 fall-through 分支。

影响：**动画层的随机分支（例如第一面杂兵的碎裂贴图、某种弹幕的随机朝向）退化成固定一种**；不影响关卡流程、弹幕逻辑或碰撞。因为受影响面很小且不崩溃，它在现有验证里没有被发现。

修复方向（供后续）：给 ANM 增加与 ECL `took_jump()` 等价的查询（`AnmOp` 已算出比较结果，只需暴露），生成器把条件跳转发射成 `if s:JUMP_IF_NEQ(...) then SET_CLOCK(...); goto J… end`；同时补齐条件目标标签（当前这些目标根本没有生成 `::J…::`）。

## 3. ECL：敌机脚本

### 3.1 结构

```
GameManager::AddedCallback（进入关卡）
   ├─ EclManager::Load(stage) → EclScript::LoadStage(stage)
   │     └─ 读 assets/ecl/ecldataN.lua：子程序表 + timeline 表
   │        timeline 被解码成 EclTimelineInstr 数组，交给 EclManager 保存
   ├─ 每帧 EnemyManager::OnUpdate
   │     ├─ 每个敌人：RunEcl(enemy)
   │     │     ├─ EclScript::Run（恢复 Lua 协程）
   │     │     └─ EclManager::UpdateFrame（移动模式/射击间隔/ex 指令/插值器/符卡分数衰减）
   │     └─ RunEclTimeline（遍历解码后的时间轴：刷怪、对话、BGM、相机、Boss 中断）
```

子程序和时间轴现在都来自 `assets/ecl/ecldataN.lua`，运行期**不再打开 `.ecl` 二进制**。`RunEclTimeline` 的逐帧逻辑没有改：它仍按 `{time, arg0, opcode, args}` 游标前进，只是数组由 `EclScript::LoadStage` 从 Lua 表解码而来。

### 3.2 一条子程序 = 一个协程

- `EclScript::Start(enemy)`：按 `enemy->currentContext.subId` 从当前关卡表取函数，交给 `host.lua` 的工厂 `coroutine.create(function() script(E) end)`。
- `EclScript::Run(enemy)` 每帧 resume 一次；`e:at(t)` 在时钟不足时 yield。
- 时钟是 `enemy->currentContext.time`，由 `EclManager::UpdateFrame` 每帧 +1。
- 难度掩码：`e:NAME(...)` = 全难度；`e:op(mask, 'NAME', ...)` 在 `Instruction` 里先测 `skipInstrOnDifficulty & difficultyMask`，不满足就跳过（0x01 Easy … 0x08 Lunatic）。
- 条件：`e:JUMP_IF_*(a,b,clock,dist)` 执行后，脚本用 `if e:took_jump() then e:setClock(clock); goto J… end`。`took_jump` 读的是**每个敌人**的"上一条比较是否成立"标志（`EclManager::LastComparisonHeld`），因为一帧里可能跑多个敌人的脚本。

### 3.3 时间轴（timeline）

时间轴是每关的"导演脚本"：第几帧刷哪种敌人（含镜像/随机坐标）、什么时候读对话、等对话结束、给某个 Boss 设置中断、改玩家 Power、等 Boss 退场。它原本是 `.ecl` 文件里的第二段数据结构，现在被内嵌进同一个 Lua 文件：

```lua
local stage = {
  timelines = {
    {   -- 一个 timeline 是一串按时间排序的记录
      { 600, 3, 2, 1135017984, -1048576000, 0, 10, -1, 500 },
      --  ^time ^arg0 ^opcode ^参数 0..5（原始 32 位字，浮点参数是位模式）
      { 672, 3, 2, ... },
    },
  },
  [0] = function(e) ... end,
}
return stage
```

- 生成规则同样"不重排、不改写"：只按二进制里的顺序和参数写入；二进制记录大小可能是 8/16/32 字节，生成器只写实际存在的参数个数，运行期把其余参数补 0 并统一成 0x20 字节的记录。
- 二进制的终止标记是 `time < 0`；Lua 表里不写这条，`LoadStage` 在解码后自动追加一条 `time = -1` 的哨兵，`RunEclTimeline` 的循环条件因此不用改。
- `EclManager` 只保留 `timelineCount` 和 `timelineData[16]`；`EnemyManager` 的 `timelines[i].timelineInstr` 仍懒绑定，stage 切换时由 `EclManager::Unload` 释放、重新加载时重建。
- 原 `subTable`（子程序指针表）已无用：`curInstr` 在脚本路径上从不被读取，`CallEclSub`/`EnterSub` 现在把它置空。

### 3.4 调用、中断与回调

| 机制 | 实现 |
| --- | --- |
| `SUB_CALL(n)` | `host.lua` 取 `ecl_subroutine(n)`，在**同一协程**里普通调用 `callee(self)`；`ecl_enter_sub` 保存调用者的完整 `EclContextArgs`（局部/全局变量、时钟、等待计时），`ecl_leave_sub` 恢复。没有独立栈 |
| `SUB_RET` | 仅 `ecl_note` 记录（调用控制流由 Lua 函数返回完成） |
| 中断 | 改变 `currentContext.subId`（`SET_RUN_INTERRUPT` 或时间轴外部设置）→ 下一帧 `RunEcl` 发现运行中的子程序与 `subId` 不符，释放协程并按新 `subId` 启动 |
| 周期回调（`SET_PERIODIC_CALLBACK`） | 回调有**自己的协程、自己的时钟、自己的寄存器块**；激活期间挂起主脚本（`RunCallback` 交换上下文、恢复后把主脚本时钟减 1 抵消本帧） |
| 生命/计时/死亡回调 | 引擎照旧通过 `CallEclSub` 改 `subId` + 清时钟，下一帧走上面的"重启协程"路径 |

`EclScript` 里的几个设计注释值得读：周期回调必须"挂起调用者"而不是并行跑（否则四面 Boss 会重复同一弹幕）；回调不能有自己的上下文（插值器/动画槽属于敌人，搬走会让 Boss 战失控）；`SET_EX_INS` 的指令在 Lua 路径上是栈局部量，所以要把原始指令字节复制到敌人身上（否则读到已释放的栈，二面三符崩溃）。

### 3.5 ex 指令

`EnemyEclInstr.cpp` 的 `g_EclExInstr[24]` 是一组"每帧例程"：`RUN_EX_INS` 执行一次，`SET_EX_INS` 安装为每帧回调。它们负责妖梦减速、爱丽丝弹幕转向、幽幽子蝴蝶、激光反射、屏幕震动等 24 种特殊行为，通过 `EclManager::UpdateFrame` 每帧调用。索引 3 是刻意的 no-op。

### 3.6 RNG 确定性

所有随机数（ANM 的 `RAND`、ECL 的 `RAND`/`RAND_FLOAT`/`RNG` 变量、子弹/特效/物品、屏幕震动）都来自同一个 `g_Rng`，算法是原版的：

```
t = (seed ^ 0x9630) - 0x6553
seed = (((t & 0xC000) >> 14) + t*4) & 0xFFFF
```

因为 ANM 也会抽随机数，**动画指令的执行顺序变化会平移 ECL 的随机序列**——这是回放/比较时的重要约束。每面开始时 `stageRngSeed = g_Rng.seed` 被写进回放；回放播放时恢复。注意：新开一局时 `g_Rng` 是 0 初始化的，代码里承诺的 `TH07_DEBUG_RNG` 环境变量并不存在（`grep` 无实现），所以全新运行总是从 seed 0 开始——同版本内自洽，但不可能复现原版的随机序列。

## 4. 转录与验证

### 4.1 ECL（可复现）

| 步骤 | 工具 |
| --- | --- |
| 读 ECL 二进制、按 `enum EclOpcode` 取名 | `test/ecl_to_lua_flow.py`（`read_sub`/`opcode_names`） |
| 一条指令一行、跳转 → `goto` + 标签、条件 → `took_jump`、难度 → `op` | `test/ecl_transcribe.py` |
| 批量写 `assets/ecl/ecldataN.lua`（子程序 + timeline） | `tools/transcribe_stages.py` |
| 与原解释器逐指令对比 | `test/check_transcription.py` + `test/host/`（headless harness） |

旧 `ECL.md` 记录的比对结果：第 2–6 面、Extra、Phantasm 分别有 38/34/55/49/34/75/96 个子程序指令序列完全一致，剩余差异被归为"刷怪首帧位置、不累积的 1 帧时钟抖动、覆盖范围"，没有"谁开了对方没开的弹幕"；第 1 面靠实际通关验证。基于这个证据删除了二进制解释器循环。

**但该验证无法在当前树复现**：`check_transcription.py` 依赖 `.tools/headless/headless.exe`、`.tools/ecl-vm-test/driver.exe`、`test/vm/ecl_runner.lua`（已删除/未提供），`test/host/main.cpp` include 了不存在的 `script/EclDebug.hpp`，CMake 也没有 headless 目标。

时间轴加入后新增了一层**无头校验**（不启动游戏）：用独立编译的 Lua 解释器 `dofile` 每个 `assets/ecl/ecldataN.lua`，统计子程序数、timeline 数和每条记录，再与 `.tools/th07.archive/ecldataN.ecl` 的二进制逐字段比对。当前 8 关共 2494 条记录全部一致；这个校验脚本只放在 `build/` 下临时使用，不进入仓库或生产构建。

### 4.2 ANM（不可复现）

旧文档称 984 条流都用工具对比过，`AnmScript.hpp` 的注释也提到两个验证工具，但它们和生成现行格式的 `scripts_to_lua.py` 都不在树里。当前 `assets/anm/` 只能视为"已提交的既有源"；ANM 的条件跳转缺口（§2.6）正说明这层验证现在覆盖不到。

## 5. 仍然存在的二进制依赖

| 数据 | 状态 |
| --- | --- |
| 敌机**子程序** | 全部 Lua（762 个），解释器循环已删 |
| 敌机**时间轴** | 已内嵌进 `assets/ecl/ecldataN.lua`，运行期不读 `.ecl` |
| ECL 头/子程序指针表 | 不再需要；`ecldataN.ecl` 已从 `th07.data/` 裁剪掉 |
| ANM `.anm` | 运行期不读 |
| `.std` 关卡对象 | 已转 `assets/std/stageN.json`；`StdModern` 构造运行期数据，`Stage.cpp` 的渲染/更新逻辑仍在 |
| `.sht` 机体参数 | 已转 TOML（`assets/sht/`），运行期不读 |

至此 ECL 的两部分（子程序与时间轴）、SHT 机体数据和 STD 舞台数据都已离开二进制；`.ecl`/`.sht`/`.std` 只作为转换脚本的输入存在于 `.tools/th07.archive/`，不进入运行目录。

## 6. 其它已知问题

| 问题 | 位置 | 影响 |
| --- | --- | --- |
| `e:OP141(...)` 被调用 18 次但名字表没有 141 | 资产 + `EclScript.cpp` | 每次执行记一条 "no instruction named OP141" 并当 no-op；行为上接近原版（无 case 也什么都不做），但日志/可观察性差 |
| `EclHost.hpp` 是死接口 | `src/script/EclHost.hpp` | 有 `Request/Query/Call` 设计，但无实现、无人 include；实际 Host 是 `EclScript.cpp` + `host.lua` |
| 无解释器回退 | `EclScript::Start` 失败时 | 缺 Lua 的敌机"站着不动"，不会退化到二进制 |
| `TH07_ANM_DEBUG`/`TH07_ECL_TRACE`/`TH07_ANM_LUA_*` 等开关已移除 | 代码注释仍提及 | 调试时别按旧文档设环境变量；只有 `TH07_RENDER_SCALE` 仍有效 |
| Lua 状态从不关闭 | `AnmScript`/`EclScript` | 一次完整游玩会累积最多 63 个 ANM 状态 + 1 个 ECL 状态；内存不回收 |
| `Wants`/`InsideCall`/`g_jumped`/`Note` 等为死代码 | `EclScript` | 不影响运行，但注释描述的机制已不存在 |
| `ZUN_RESTART_FRAME`/`ZUN_RESTART_LOOP` 无人比较 | `EclManager` | 旧循环的返回值协议残留；脚本路径只区分 `ZUN_ERROR` |
