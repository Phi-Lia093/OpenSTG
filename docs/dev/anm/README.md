# ANM 动画系统：从零开始

这一组文档面向**没接触过 OpenSTG 动画系统**的开发者。读完你能做到：

- 看懂 `assets/anm/<name>/animation.json` 的每一个字段；
- 从零写一个会淡入、移动、缩放、循环、随状态切换的动画；
- 知道它在游戏里什么时候被加载、怎么被启动、怎么被中断；
- 知道改完文件后怎么构建、怎么从日志确认它真的被加载；
- 知道哪些写法是“历史兼容”，新动画不要用。

> 当前实现：`src/script/AnmModern.cpp` / `AnmModern.hpp`。
> 设计背景和迁移记录见 [docs/12-anm-modern-plan.md](../../12-anm-modern-plan.md)。
> 旧 Lua ANM 执行路径已经删除；运行时不再读取 `animation.lua`。

## 1. 一句话理解 ANM

ANM 是“**一张纹理 + 一组精灵矩形 + 若干条按时间执行的事件流**”：

```text
animation.json
└─ entries[]                       一个动画文件可以有多个 entry（通常 1 个）
   ├─ texture_0.png                这个 entry 用的纹理
   ├─ size / texture_format        逻辑尺寸、透明色键
   ├─ sprites                      纹理上的矩形区域，编号从 0 开始
   └─ clips[]                      可被游戏启动的“流”
      └─ states[]                  流里的状态（普通状态 / 中断状态）
         └─ events[]               按 clock 排序的事件
```

运行时：

1. 游戏通过 `AnmManager` 加载某个动画文件；
2. 某个 `AnmVm`（一个动画实例）被分配一个 **slot**；
3. `ExecuteAnmIdx(vm, slot)` 让这个实例开始执行对应 clip；
4. 每帧 `AnmModern::Run` 按 `at` 走事件，事件修改 VM 的属性（sprite、位置、透明度……）；
5. 渲染器根据 VM 的当前属性和 sprite 矩形画到屏幕上。

**没有 opcode、没有寄存器、没有协程。** 一条事件只是声明“在某个时间点把某个属性设成什么，或从当前值补间到什么”。

## 2. 核心术语

| 术语 | 含义 | 你要不要关心 |
| --- | --- | --- |
| 动画文件 / animation | `assets/anm/<name>/animation.json` | 一定要 |
| entry | 文件里的一个条目，拥有自己的纹理、精灵表和 clip 集合 | 一定要 |
| sprite | 纹理上的矩形，事件里用整数 id 引用 | 一定要 |
| clip | 一条可启动的动画流；数组位置就是 stream index | 一定要 |
| slot | clip 在全局脚本表里的编号；游戏代码用它启动流 | 写数据时通常等于 clip 的 `slot`，接代码时要看 |
| state（状态） | clip 内的一组事件；可以被 interrupt id 触发 | 做状态机/中断时 |
| event（事件） | `at` + 一个动作（set/tween/end/...） | 一定要 |
| clock | 当前流内时间，单位是帧；从 0 开始 | 一定要 |
| interrupt | 游戏发给 VM 的状态切换请求 | 做受击/菜单切换时 |
| tween | 让属性在若干帧内从当前值插值到目标值 | 常用 |
| anchor | 精灵的锚点（左上/中心等） | 常用 |
| texture_format | 透明色键；不是“纹理格式枚举” | 用 PNG alpha 时填 0 |

## 3. 时间、坐标和单位

- 游戏内部分辨率固定为 **640×480**；位置单位是像素。
- 位置是 `[x, y, z]`，`x/y` 以屏幕左上角为原点，`y` 向下增大；`z` 用于深度/排序，通常填 0。
- `scale` 是 `[sx, sy]`，1.0 表示原尺寸。
- `rotation` 是 `[rx, ry, rz]`，单位是**弧度**；二维 UI 通常只改 z。
- `alpha` 是 `0..255`，255 完全不透明。
- 时间 `at`、`duration`、`until` 都是**帧数**，不是秒。游戏以固定逻辑帧运行，实际帧率由 supervisor 控制。
- `uv` 是归一化纹理坐标 `[u, v]`，左上 `(0,0)`，右下 `(1,1)`。

## 4. 学习路径

| 文档 | 内容 |
| --- | --- |
| [01-getting-started.md](01-getting-started.md) | 从一张 PNG 和一个最小 JSON 开始，做出 90 帧的淡入/放大动画 |
| [02-format-reference.md](02-format-reference.md) | 完整字段表：entry、clip、state、所有事件、所有属性 |
| [03-runtime-and-timing.md](03-runtime-and-timing.md) | clock 怎么走、事件怎么判定、state/interrupt、tween、loop、end 的真实语义 |
| [04-cookbook.md](04-cookbook.md) | 淡入淡出、循环、逐帧序列、状态机、粒子、UI 背景等配方 |
| [05-workflow-and-debugging.md](05-workflow-and-debugging.md) | 放到哪里、怎么构建、怎么从日志确认、怎么接 C++、常见错误 |

## 5. 写之前必须知道的五条规则

1. **JSON 不能有注释，也不能有尾随逗号。** 生成器/手写都遵守标准 JSON。
2. **`format` 必须是 `"th07-anm/1"`**，否则加载器直接报 “unknown animation format”。
3. **`entries[].id` 必须是 `0..N-1` 且连续。** `LoadAnms` 按 0、1、2……逐个找 entry；缺一个就会失败。
4. **同一个 state 里的 `events` 必须按 `at` 升序排列。** 运行时不排序，遇到第一个 `at > clock` 的事件就停在这一帧。
5. **`wait` 不要用于新动画。** 当前实现为了兼容旧路径，`wait` 无论填什么都是两帧延迟；要精确等待请用 `{"at": N, "until": N}`。

## 6. 不要做什么

- 不要把 `assets/image/` 的全屏 PNG 搬进 `anm/`：那是 surface，不是 entry/纹理，语义不同。
- 不要在 JSON 里写 `"//"` 注释、Lua 代码或表达式；这里只接受固定字段和数字/数组/对象。
- 不要把 `var` / `branch` / `choice` 当成普通动画语法。它们是迁移旧数据用的高级原语，普通新动画用 `set`/`tween`/`until` 就够。
- 不要直接改 63 个由 `tools/convert_anm.py` 生成的文件后再运行转换器：转换器会覆盖它们。手写自己的动画请新建目录，或明确不再重新生成。
