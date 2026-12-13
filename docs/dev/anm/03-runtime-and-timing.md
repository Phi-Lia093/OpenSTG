# 03 · 运行时、clock 和状态机

这篇解释 `AnmModern::Run` 实际怎么走时间。很多“明明写了却不按预期”的问题，都是这里的概念没对齐。

源代码：`src/script/AnmModern.cpp` 的 `Start` / `Run`；宿主侧：`src/script/AnmManager.cpp` 的 `ExecuteScript`。

## 1. 一个 VM 的生命周期

```text
LoadAnms(...)
  └─ 读取 animation.json，建立纹理、sprite 表、slot → clip 的映射
ExecuteAnmIdx(vm, slot)
  └─ SetAndExecuteScript -> AnmModern::Start
       stateIndex = 0
       eventIndex = 0
       clock = 0
  每帧:
    AnmManager::ExecuteScript
      └─ AnmModern::Run
           按 clock 执行事件
           事件可能 set/tween/结束/等待
  结束:
    end: hold  -> isStopped=1，保留
    end: exit* -> Release，slot 清空
    事件耗尽  -> Release，但不自动隐藏
```

关键点：

- **`Start` 永远从 state 0 开始，clock 永远从 0 开始。** state 的 `at` 不参与普通启动；
- 只有 interrupt 进入某个 state 时，才把 clock 设为该 state 的 `at`；
- 每个 VM 有自己的 clock 和播放状态；同一份 JSON 可以被多个 VM 同时执行。

## 2. clock 和事件推进

`at` 是**绝对帧号**。播放器每帧从当前 `eventIndex` 开始：

```text
只要还有事件：
    如果 event.at > clock:
        本帧结束，等待下一帧
    否则:
        执行事件
        eventIndex++
        继续看下一个事件（同一帧可以连续执行很多 at <= clock 的事件）
```

因此：

- `at = 0` 的事件在启动后的第一帧执行；
- `at = 60` 的事件只有在 clock 到达 60 的那一帧才执行；
- 如果当前 state 第一条事件 `at = 60`，那么从 0 到 59 帧什么也不做；
- 同一帧可以有多个事件顺序执行；
- 事件按数组顺序，不按 `at` 排序。**必须自己保证升序**。

### 2.1 一个时间线例子

```json
[
  { "at": 0,  "set": { "alpha": 0 } },
  { "at": 0,  "tween": { "alpha": { "to": 255, "duration": 30 } } },
  { "at": 60, "set": { "alpha": 255 } },
  { "at": 90, "end": "exit_hide" }
]
```

| clock | 发生的事 |
| --- | --- |
| 0 | 执行两条 at=0 事件；tween 开始 |
| 0..30 | tween 每帧推进，alpha 逐渐到 255 |
| 30..59 | 没有待执行事件，但 clock 继续走 |
| 60 | 执行 at=60 的 set |
| 60..89 | 等待 |
| 90 | 执行 end，结束并隐藏 |

> `at=60` 的 `set alpha:255` 是冗余的，这里只是为了展示“未来事件”。

### 2.2 `until` 和 `at` 的区别

- `at` 是“这个事件什么时候执行”；
- `until` 是“执行到这个事件时，如果 clock 还没到 N，就停在这里等”。

所以这两种写法等价：

```json
{ "at": 60, "set": { "alpha": 0 } }
```

```json
{ "at": 0, "until": 60 },
{ "at": 0, "set": { "alpha": 0 } }
```

第一种更清楚，优先用第一种。`until` 主要出现在转换数据里。

### 2.3 `wait` 的历史兼容行为

当前 `wait` **固定延迟两帧**，`wait` 的数字和 `wait_input` 的变量都不会被读取。
这是为了复刻已退役 Lua 路径的行为，不是新动画的时间单位。

新动画要等 N 帧，请写：

```json
{ "at": N, "until": N }
```

或者直接把后续事件放到 `at: N`。

## 3. state、interrupt 和 state machine

### 3.1 普通启动

```text
Start -> state[0] -> 从 clock 0 执行 state[0].events
```

因此 state 0 通常是“默认/待机/播放”的状态。

### 3.2 interrupt 进入

游戏代码可以给 VM 设置 `pendingInterrupt`（例如受击、菜单切换、符卡宣言）。`Run` 在每帧开头检查：

```text
如果 pendingInterrupt != 0:
    1. 在当前 clip 的 states 里找 ids 包含该 id 的 state
    2. 找不到，再找 ids 包含 -1 的 state
    3. 找到：clock = 该 state.at，eventIndex = 0，visible = 1
    4. 找不到：忽略这次 interrupt，继续原状态
```

所以：

```json
{
  "ids": [1],
  "at": 0,
  "events": [
    { "at": 0, "set": { "alpha": 0 } },
    { "at": 0, "tween": { "alpha": { "to": 255, "duration": 10 } } },
    { "at": 20, "end": "hold" }
  ]
}
```

表示“收到 interrupt 1 时，从这个 state 重新开始，clock 归到 0，淡入后停住”。

### 3.3 兜底状态

```json
{ "ids": [-1], "at": 0, "events": [ ... ] }
```

当游戏发来一个没有精确 `ids` 匹配的 interrupt 时，会进入这个 state。一个 clip 最多需要一个兜底状态；没有也可以。

### 3.4 state 的 `ids` 为空

```json
{ "ids": [], "at": 0, "events": [ ... ] }
```

这种 state **不会**被 interrupt 匹配，只能通过 `goto` / `loop` / `branch` 的数组下标进入。

### 3.5 状态不是按名字找的

`goto`、`loop`、`branch` 的 `state` 都是**数组下标**：

```json
"states": [
  { "ids": [0] },   // state 0
  { "ids": [1] },   // state 1
  { "ids": [] }     // state 2
]
```

`"goto": { "state": 2 }` 去第三个 state。**不是** `ids` 里的 1 或 -1。

## 4. tween 的真实时序

`tween` 不是一条独立时间线，而是把 VM 的插值槽启动：

- 事件执行时，记录“当前值 → 目标值”；
- `duration` 是从**事件执行那一帧**开始的帧数；
- 每帧 `AnmManager` 在脚本更新后推进插值计数；
- 到达 duration 后属性变成目标值，插值槽清空。

支持插值的属性：

| 属性 | 初值 | 目标值 |
| --- | --- | --- |
| `pos` | 当前 pos 或 offset | `to` 的三元组 |
| `color` | 当前 RGB | `to` 的 `0xRRGGBB` |
| `alpha` | 当前 alpha | `to` 的 0..255 |
| `rotation` | 当前 rotation | `to` 的三元组 |
| `scale` | 当前 scale | `to` 的二元组 |

注意：

- 同一个属性再次启动 tween 会覆盖当前插值；
- tween 期间如果又 `set` 同一属性，下一次插值/结束可能把它覆盖；不要混用；
- tween 的 `ease` 只影响曲线，不改变 duration；
- `blend`、`sprite`、`anchor` 等离散属性不能 tween。

## 5. 速度字段

这些属性设置后会在每帧持续生效，不需要每帧重复写：

- `angle_velocity`：每帧旋转量（弧度），运行时乘 framerate multiplier；
- `scale_velocity`：每帧缩放增量；
- `uv_velocity` / `uv_velocity_x` / `uv_velocity_y`：每帧 UV 滚动；
- `auto_rotate`：让 VM 根据运动方向自动转（弹幕系统用）。

设置速度后，如果想停下来，要再 `set` 对应速度为 0。

## 6. goto、loop、set_clock 和死循环

### `goto`

```json
{ "at": 30, "goto": { "state": 0, "time": 0 } }
```

- 跳到目标 state 的 `events[0]`；
- clock 被设为 `time`；
- 如果目标 state 第一条事件 `at=0`，会立刻执行。

### `loop`

```json
{ "at": 60, "loop": { "state": 1, "time": 0, "count": 3 } }
```

- 计数器按目标 state 下标保存；
- 第一次遇到时初始化为 `count`，每次执行减 1；
- 减到 0 时不再跳转，继续执行 loop 事件之后的事件；
- `count: 1` 等于不循环。

### `set_clock`

```json
{ "at": 0, "set_clock": 0 }
```

把 clock 设成指定值。常见于转换数据中的循环。

### 死循环保护

`Run` 每帧最多处理 256 个事件，超过后返回“本帧结束”。如果事件在 `at=0` 之间
`goto`/`set_clock` 互相跳跃，可能导致动画**看起来卡在某一帧**。写循环时至少要让某条路径
推进 clock 或最终命中 `end`。

## 7. end 和释放

| end | 可见性 | 后续 interrupt |
| --- | --- | --- |
| `hold` | 保持 | 可以进入新 state |
| `hold_hide` | 隐藏 | 可以进入新 state |
| `exit` | 保持当前可见性 | 播放状态已释放，需要重新启动 |
| `exit_hide` | 隐藏 | 播放状态已释放 |

没有 `end`、事件又走完时：播放器释放，但 VM 的 `visible` 不会被自动改 0。
所以“播完就该消失”的动画一定要 `exit_hide`（或 `hold_hide`）。

## 8. 加载、slot 和 VM 的关系

- 一个动画文件可以有多 entry；每个 entry 自己有一套纹理和 sprite；
- 每个 clip 有 `slot`；`LoadAnm` 把 `slot + spriteIdxOffset` 写入全局脚本表；
- `spriteIdxOffset` 是该动画在全局 sprite 表里的基址；事件里的 sprite id 会自动加上它；
- `ExecuteAnmIdx(vm, slot + offset)` 通过 `scriptOrigins` 找到动画名、entry、stream index；
- 所以改 `slot` 或重排 `clips` 数组都可能让现有 C++ 调用错位。

## 9. 用日志验证

每个动画文件第一次加载时会写：

```text
anm <name>: animation.json (<N> entries)
```

如果这行都没有，说明文件没被读取；如果文件存在但解析失败，会写：

```text
アニメ <name>: <错误原因>
```

在 `build/run/log.txt` 里搜索 `anm ` 或 `アニメ`。

下一篇：[常用配方](04-cookbook.md)。
