# 02 · ANM JSON 格式参考

这篇是**查表用**的完整格式说明。第一次写动画请先看 [01](01-getting-started.md)。

当前格式标识：

```json
"format": "th07-anm/1"
```

加载器：`src/script/AnmModern.cpp`。文件位置：`assets/anm/<name>/animation.json`。

> 加载器只读取下面列出的字段；未知字段会被忽略（拼错的事件名也会被当成“未知事件”跳过，不会报错）。写完请用 JSON 校验工具检查拼写。

## 1. 顶层结构

```json
{
  "format": "th07-anm/1",
  "entries": [
    { "...": "entry 0" },
    { "...": "entry 1" }
  ]
}
```

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `format` | string | 是 | 必须是 `"th07-anm/1"` |
| `entries` | array | 是 | 至少一个 entry；`entry.id` 必须覆盖 `0..N-1` |

加载器不检查未知顶层字段；但为了可读性，不要加注释字段。

## 2. entry

```json
{
  "id": 0,
  "texture": "texture_0.png",
  "size": [512, 512],
  "texture_format": 0,
  "sprites": {
    "0": [1, 1, 126, 510],
    "1": [129, 1, 126, 510]
  },
  "clips": [ ... ]
}
```

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `id` | int | 是 | entry 编号，必须连续从 0 开始；`LoadAnms` 按它逐个查 |
| `texture` | string | 是 | 相对该动画目录的纹理文件名；`"@"` 表示创建空纹理 |
| `size` | `[int,int]` | 是 | 逻辑尺寸；不能为 0；实际 PNG 可更大/更小，见下 |
| `texture_format` | int | 否 | 色键颜色，`0` 表示不设色键；默认 0 |
| `sprites` | object | 否 | key 是十进制字符串 id，值是 `[x,y,w,h]` |
| `clips` | array | 是 | 可启动的流；数组位置就是 stream index |

### 2.1 `size` 与纹理实际尺寸

`LoadAnm` 会算：

```text
cols = 实际PNG宽 / size[0]
rows = 实际PNG高 / size[1]
sprite在纹理上的实际矩形 = sprite.rect * (cols, rows)
```

所以：

- 实际 PNG 和 `size` 一样大时，sprite 的 `[x,y,w,h]` 就是直接像素坐标；
- 如果 PNG 是 2 倍分辨率、`size` 写一半，sprite 坐标也按逻辑坐标写，运行时会自动放大；
- `size` 写 0 会导致除法/加载异常；**不要省略**。

### 2.2 `texture` 的特殊值

- `"texture_0.png"`：读取 `assets/anm/<name>/texture_0.png`；
- `"@"`：不读文件，用 `size` 创建一张全透明空纹理；一般只用于纯占位/粒子锚点。

### 2.3 `texture_format`

它是传给 `LoadTexture` 的 **color key**：

- `0`：不调用 `SDL_SetSurfaceColorKey`，保留 PNG 自带 alpha；
- 非 0：把 `0xRRGGBB` 设为透明色键。例如 `0x0000FF` 会把纯蓝当透明色。

新美术图如果有 alpha，写 `0`。不要把它理解成 RGB565/RGBA8888 之类的格式枚举。

### 2.4 `sprites`

```json
"sprites": {
  "0": [0, 0, 256, 256],
  "7": [256, 0, 64, 64]
}
```

- `id` 可以稀疏（0、7 都行）；
- 事件里的 `sprite` 填这个 id；
- 运行时实际全局 sprite 索引 = `sprite id + spriteIdxOffset`；
- 不要引用不存在的 id；`SetActiveSprite` 会访问对应表项；
- 留空 `{}` 的 entry 只适合不画 sprite 的纯逻辑流。

## 3. clip

```json
{
  "slot": 0,
  "states": [ ... ]
}
```

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `slot` | int | 否 | 全局脚本槽号；默认 0；同一 entry 内不要重复 |
| `states` | array | 是 | 至少一个 state |

重要：

- **数组位置（0、1、2……）是 stream index**，`AnmManager` 载入时把它记录到 `scriptOrigins[slot + spriteIdxOffset].streamIndex`；
- 游戏通过 `slot + spriteIdxOffset` 找到 clip，再按记录的 stream index 启动；
- 所以不要随意重排已有 clip，除非你同步检查 C++ 里的 slot 常量。

## 4. state

```json
{
  "ids": [0],
  "at": 0,
  "events": [ ... ]
}
```

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `ids` | int array | 否 | 触发这个 state 的 interrupt id；缺省等价于 `[0]` |
| `at` | int | 否 | 被 interrupt 进入时把 clock 设为多少；直接启动总是从 state 0、clock 0 开始 |
| `events` | array | 是 | 必须按 `at` 升序 |

`ids` 的规则：

- `0`：普通启动/默认状态；
- `1`、`2`……：游戏通过 interrupt 请求进入；
- `-1`：兜底状态。收到一个没有精确匹配的 interrupt 时，播放器会再找 `ids` 含 `-1` 的 state；
- `[]`（空数组）：这个 state 只能被 `goto`/`loop`/`branch` 的 **数组下标**进入，不会被 interrupt 匹配。

第一个 state 通常是：

```json
{ "ids": [0], "at": 0, "events": [ { "at": 0, "until": 0 } ] }
```

## 5. event 通用规则

每个事件是一个对象：

```json
{ "at": 0, "set": { ... } }
```

- `at`：int，帧；
- 一个事件除了 `at` 之外，必须有且只有一个动作字段：`set`、`tween`、`end`、`wait`、`wait_input`、`until`、`set_clock`、`goto`、`loop`、`var`、`branch`、`choice`；
- 动作字段未知/拼错时，解析器会跳过整个事件（不报错），所以务必检查拼写；
- 同一 state 的事件必须按 `at` 升序；运行时不排序；
- 同一 `at` 的多个事件按数组顺序执行；
- 运行时遇到第一个 `at > 当前clock` 的事件就结束本帧，等未来帧；
- `at` 是绝对 clock，不是相对上一个事件。

### 5.1 `set`

```json
{
  "at": 0,
  "set": {
    "sprite": 0,
    "pos": [320, 240, 0],
    "alpha": 255
  }
}
```

一次设置多个属性。属性表见第 6 节。

### 5.2 `tween`

```json
{
  "at": 10,
  "tween": {
    "pos": { "to": [400, 240, 0], "duration": 30, "ease": "out_cubic" },
    "alpha": { "to": 0, "duration": 30, "ease": "out_quad" }
  }
}
```

- 只支持：`pos`、`color`、`alpha`、`rotation`、`scale`；
- `to`：目标值，类型和对应 `set` 属性一致；
- `duration`：帧数，从**本事件被执行的那一帧**开始算；
- `ease`：`linear`（默认）、`in_quad`、`in_cubic`、`in_quart`、`out_quad`、`out_cubic`、`out_quart`；
- 一个 `tween` 对象可以同时补间多个属性；
- 不支持 `sprite`、`visible`、`blend`、`anchor` 等离散属性的补间。

### 5.3 `end`

```json
{ "at": 90, "end": "exit_hide" }
```

| 值 | 效果 |
| --- | --- |
| `"hold"` | 置 `isStopped=1`，不再推进事件，保持可见 |
| `"hold_hide"` | 停住并隐藏 |
| `"exit"` | 释放播放状态，保持当前可见性（通常仍显示） |
| `"exit_hide"` | 释放并隐藏 |

不写 `end`：事件走完后播放器释放，但不会主动隐藏。需要消失请写 `exit_hide`。
`end` 之后即使还有事件也不会执行。

### 5.4 `until`

```json
{ "at": 60, "until": 60 }
```

- 时间闸门：`clock < until` 时返回等待，本帧不再执行后续事件；
- `clock >= until` 时立即通过；
- 适合精确等待；`at` 本身也可以表达“到第 60 帧再做某事”；
- 不要用 `wait` 做精确等待（见 5.5）。

### 5.5 `wait` / `wait_input`（历史兼容，不推荐）

```json
{ "at": 0, "wait": 60 }
{ "at": 0, "wait_input": "int1_1" }
```

当前实现为了兼容已经退役的 Lua 路径，**无论 `wait` 填什么，都固定延迟两帧**；
`wait_input` 也不再读取 VM 变量。

**新动画不要用它们。** 用 `until` 或后续事件的 `at` 表达时序。

### 5.6 `set_clock`

```json
{ "at": 0, "set_clock": 0 }
```

把当前流的 clock 直接设为指定值。它会影响后续所有 `at`/`until` 的判断。

用途：

- 循环回到开头时把 clock 归零；
- 从旧数据转换时复刻 `SET_CLOCK`。

注意：

- 设到过去会让后续事件立刻连续执行；
- 设到未来会让后续所有 `at <= 新clock` 的事件在同一帧立刻执行（相当于跳过时间）；
- 和 `goto` 一起容易写出无限循环，见 [03](03-runtime-and-timing.md#6-gotoloopset_clock-和死循环)。

### 5.7 `goto`

```json
{ "at": 60, "goto": { "state": 1, "time": 0 } }
```

| 字段 | 说明 |
| --- | --- |
| `state` | **state 数组下标**（0、1、2……），不是 interrupt id |
| `time` | 进入目标 state 后把 clock 设为多少 |

进入目标 state 后，从该 state 的 `events[0]` 重新执行。目标下标越界会结束播放并释放。

### 5.8 `loop`

```json
{ "at": 60, "loop": { "state": 0, "time": 0, "count": 3 } }
```

- `state`：目标 state **数组下标**；
- `time`：每次跳转后把 clock 设为多少；
- `count`：总共期望执行目标 state 的次数（包含第一次；`count: 1` 等于不循环）；
- 计数器按目标 state 下标存储在播放实例里；第一次遇到该 loop 事件时初始化为 `count`，每次减 1；
- 减到 0 后不再跳转，继续执行 loop 事件之后的事件。

## 6. `set` 支持的属性

| 属性 | 值类型 | 单位/范围 | 行为 |
| --- | --- | --- | --- |
| `sprite` | int | sprite id | 选择 sprite；同时把 VM 设为可见 |
| `pos` | `[x,y,z]` | 像素 | 设置位置；如果 `use_offset` 为 1，则写入 offset |
| `scale` | `[sx,sy]` | 倍率 | 设置缩放 |
| `rotation` | `[rx,ry,rz]` | 弧度 | 设置旋转 |
| `alpha` | int | 0..255 | 设置透明度 |
| `color` | int | `0xRRGGBB` | 设置 RGB 颜色（不影响 alpha） |
| `blend` | int | 0/1 | 0 = alpha 混合，1 = 加算 |
| `z_write` | int | 0/1 | 0 = 写深度，1 = 禁止写深度 |
| `camera` | int | 0/1 | 0 = 屏幕/背景坐标，1 = 舞台相机坐标 |
| `use_offset` | int | 0/1 | 切换 `pos` 写到 offset 还是绝对位置 |
| `anchor` | int | 0..3 | 位标志：1=水平居中，2=垂直居中，3=两者都居中 |
| `flip_x` | 任意 | — | **每次出现都翻转 X**，值本身基本不用 |
| `flip_y` | 任意 | — | 每次出现都翻转 Y |
| `visible` | int | 0/1 | 强制隐藏/显示 |
| `auto_rotate` | int | 0/1 | 让 VM 跟随速度方向自动旋转（弹幕用） |
| `uv` | `[u,v]` | 0..1 | 设置 UV 滚动位置 |
| `uv_velocity` | `[u,v]` | 每帧增量 | 同时设置 U/V 滚动速度 |
| `uv_delta_x` | float | 每帧增量 | 只增加 U，并自动环绕到 0..1 |
| `uv_delta_y` | float | 每帧增量 | 只增加 V，并自动环绕到 0..1 |
| `uv_velocity_x` | float | 每帧速度 | 只设置 U 速度 |
| `uv_velocity_y` | float | 每帧速度 | 只设置 V 速度 |
| `angle_velocity` | `[x,y,z]` | 弧度/帧 | 设置每帧旋转速度；运行时乘 framerate multiplier |
| `scale_velocity` | `[sx,sy]` | 每帧增量 | 设置每帧缩放速度 |

### 6.1 同一事件里多个属性的执行顺序

`set` 对象在 JSON 里的顺序**不会**决定执行顺序。`ApplySet` 按固定顺序处理：

```text
sprite → pos → scale → rotation → alpha → color → blend → z_write → camera
→ use_offset → anchor → visible → auto_rotate → uv → uv_velocity
→ angle_velocity → scale_velocity → flip_x → flip_y → uv_delta_x → uv_delta_y
→ uv_velocity_x → uv_velocity_y
```

因此：

```json
"set": { "use_offset": 1, "pos": [10, 20, 0] }
```

在同一个事件里，`pos` 会先执行，此时 `use_offset` 还是旧值。**要改 offset 模式，先单独写一个 `set` 改 `use_offset`，再写下一个事件改 `pos`。**

同理，`flip_x`/`flip_y` 是切换（XOR），不是设值；不要在同一事件里和 `scale` 混用来“设置负缩放”。

### 6.2 `tween` 的限制

只支持 `pos`、`color`、`alpha`、`rotation`、`scale`。
`duration` 为 0 或负数时会被当成立即完成/不插值；不要依赖 0 帧 tween，用 `set` 更清楚。

## 7. 高级事件（迁移数据用）

下面的字段是转换器为了复刻原版脚本而保留的，**普通新动画不需要**。如果你手写它们，必须理解运行时语义。

### 7.1 `var`

```json
{
  "at": 0,
  "var": {
    "op": "rand_float",
    "float": true,
    "dst": 10004,
    "a": 0,
    "b": 6.283185
  }
}
```

- `dst`：变量 id；`float: true` 表示浮点变量，否则整数；
- `a`/`b`：数字，或 `{ "var": 10004 }` 引用另一个变量；
- `op`：`set`、`add`、`sub`、`mul`、`div`、`mod`、`rand_float`、`rand_int`、`sin`、`cos`、`tan`、`acos`、`atan`、`normalize`；
- 变量 id 范围：
  - `10000..10003`：`intVars1[0..3]`
  - `10004..10007`：`floatVars[0..3]`
  - `10008..10009`：`intVars2[0..1]`
- `rand_float` 的 `b` 是上界（[0,b)）；`rand_int` 的 `b` 是上界（[0,b) 整数）；
- 会消耗全局 RNG；多个随机的顺序会影响复现/回放，**普通动画不要随便加**。

### 7.2 `branch`

```json
{
  "at": 0,
  "branch": {
    "var": 10000,
    "cmp": 1,
    "value": 0,
    "state": 2,
    "time": 0
  }
}
```

- `var`：整数变量 id；
- `cmp`：`0` 等于、`1` 不等于、`2` 小于、`3` 小于等于、`4` 大于、`5` 大于等于；
- 条件成立时跳到 `state`（数组下标）并把 clock 设为 `time`；否则继续执行下一个事件。

### 7.3 `choice`

```json
{
  "at": 0,
  "choice": {
    "property": "sprite",
    "values": [42, 43, 44, 45]
  }
}
```

- `property`：目前只支持 `sprite` 和 `angle_velocity`；
- `values`：候选值数组；运行时用 RNG 随机选一个；
- `sprite` 候选是整数 id；`angle_velocity` 候选是 `[x,y,z]` 数组；
- 会消耗 RNG；这是从旧条件分支迁移来的高级原语。

## 8. 一个完整可读示例

```json
{
  "format": "th07-anm/1",
  "entries": [
    {
      "id": 0,
      "texture": "texture_0.png",
      "size": [256, 256],
      "texture_format": 0,
      "sprites": {
        "0": [0, 0, 256, 256]
      },
      "clips": [
        {
          "slot": 0,
          "states": [
            {
              "ids": [0],
              "at": 0,
              "events": [
                { "at": 0, "until": 0 },
                {
                  "at": 0,
                  "set": {
                    "sprite": 0,
                    "anchor": 3,
                    "pos": [320, 240, 0],
                    "scale": [1, 1],
                    "alpha": 0
                  }
                },
                {
                  "at": 0,
                  "tween": {
                    "alpha": { "to": 255, "duration": 24, "ease": "out_quad" }
                  }
                },
                { "at": 60, "until": 60 },
                {
                  "at": 60,
                  "tween": {
                    "pos": { "to": [320, 180, 0], "duration": 30, "ease": "out_cubic" }
                  }
                },
                { "at": 90, "end": "exit_hide" }
              ]
            }
          ]
        }
      ]
    }
  ]
}
```

下一篇：[运行时和时序](03-runtime-and-timing.md)。
