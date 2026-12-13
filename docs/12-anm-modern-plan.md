# 12 · ANM 动画现代化：现状、超集与迁移计划（未实现）

> 状态：**已实现，Lua ANM 执行路径已移除**（2026-12）。63/63 个动画都有 `animation.json`，
> 运行时只走 `AnmModern`；原始 `animation.lua` 已移到本地 `.tools/anm_lua_source/`，只作为
> `tools/convert_anm.py` 的转换输入，不再进入仓库或运行目录。
> 默认状态逐帧对比 **3936 组全部一致**；interrupt 场景 **3477 组全部一致**。

> 想直接动手写动画，不必从这篇开始：面向开发者的从零教程和格式手册在
> [docs/dev/anm/README.md](dev/anm/README.md)。
> interrupt 状态仍有少量 `text` 的瞬时可见性差异待修正。
> 目标不是把 Lua 函数改写成“更好看的 Lua”，而是让 ANM 数据变成**声明式时间轴/状态配置**，
> 由新的运行时直接解释，不再有 `s:OPCODE(...)`、`goto`、coroutine 和字节码解释器。

## 1. 调查范围与方法

- 阅读并机器统计了归档/转换源中 **63 个动画**的全部 `animation.lua`：
  - **101 个 entry**、**984 条 stream（脚本）**、**1,629 个 sprite 矩形**、**98 张 texture**；
  - 统计了每个 stream 的 opcode/参数/时间/标签/跳转；
  - 把浮点参数的原始 bit pattern 还原为数值（例如 `1107296256 = 32.0`、`1078530011 = π`）。
- 查看每个动画的 `texture_*.png`（生成 contact sheet 逐类确认画面内容），结合 `AnmIdx.hpp`、
  `AnmManager`/`AnmVm`/`AnmOp` 和实际调用点，确认“这个动画是什么”。
- 抽样并归类了 19 种高级 stream 形态；其余为时间轴/循环/状态机。
- 原始 `.anm` 二进制仍可从 `.tools/th07.archive/` 读取，可作为转换的权威源；当前 Lua 是它的生成物。

## 2. 当前 ANM 是什么

### 2.1 运行路径

```
LoadAnms(name) → AnmEntryFile（Lua 入口表：texture / size / sprites / scripts / labels）
              → LoadAnm（纹理、sprite 表、全局 slot）
ExecuteAnmIdx(vm, entry, script)
              → AnmScript（Lua coroutine，每条指令一个 s:OP(...)）
              → AnmOp（逐 opcode 修改 AnmVm）
              → 每帧末尾统一更新角度/缩放速度、5 个插值槽、UV 滚动
```

Lua 不是“脚本语言”，而是 **opcode 的文本转录**：`SET_TRANSLATION(1107296256, ...)` 里是
float 的 bit pattern，`{r = 10008}` 是 VM 寄存器引用，`goto`/`LABEL`/`SET_CLOCK` 复刻了跳转。
因此它既不可读也不可写，只是把字节码换成了 Lua 文本。

### 2.2 语义分三类

| 类别 | 内容 | 数量 |
| --- | --- | ---: |
| 纯时间轴 | 只有 `at(t)`、`SET_*`、`INTERP_*`/`FADE`/`POS_TIME_*`、`STOP`/`EXIT`，无跳转/算术 | 368 streams |
| 循环/状态机 | 用 `goto`/`LABEL`/`SET_CLOCK`/`LOOP_BACK` 形成 sprite 循环、滚动循环、菜单状态 | 534 streams（其中 362 条有 interrupt label dispatch） |
| 程序化 | `RAND*`、算术寄存器、条件跳转、`WAIT`、外部 VM 变量 | 82 streams（3 条条件跳转） |

全部 984 条 stream 的 opcode 总量约 14,000 条；`at` 4196、`SET_ACTIVE_SPRITE` 2030、
`LABEL` 1159。共 23 种 interrupt label ID，1/2/-1/3 最常用。

### 2.3 动画内容分类（据 PNG + 脚本 + 调用点）

| 类别 | 动画 | 说明 |
| --- | --- | --- |
| HUD/UI | `ascii`、`front`、`result00`、`music00`、`title01`、`text`、`staff01`、`loading*`、`std1txt`…`std8txt` | 字库/数字/符卡名/血条/菜单/标题/结算/音乐室/Staff roll。大量 interrupt 状态（1/2/3/9/…）。 |
| 立绘 | `face_01_00`…`face_08_00`、`face_mr00`/`rm00`/`sk00` | 静态敌人立绘 + 角色立绘/符卡装饰；后者用 UV 滚动循环。 |
| 关卡背景 | `stg1bg`…`stg8bg`、`stg4bg2`…`stg4bg5` | 多层背景/天空/月光/云等；多为静态 sprite + 相机模式，少量滚动。 |
| 敌机 | `stg1enm`…`stg8enm` | 每关一套敌机 sprite；包含出生、受伤、死亡爆炸、旋转等变体。 |
| 玩家 | `player00`/`01`/`02` | 自机、子机、Bomb 的循环帧和特效。 |
| 子弹 | `etama` | 4 个 entry，65 条子弹/道具/生成动画；大多数极短，少数带随机旋转/缩放。 |
| 特效 | `capture`、`eff01`…`eff08` | 转场截图、Bomb、消弹、Boss 光环、爆炸等；大量 UV 循环和淡入淡出。 |

完整逐文件统计见附录 A。

## 3. 现代超集需要什么

不是每个 opcode 一个字段，而是按“动画在做什么”抽象。现有全部 stream 可以归纳为下面这些概念：

### 3.1 条目与 sprite 表

- texture 文件、逻辑尺寸、纹理格式（D3D format）、sprite 矩形、sprite ID（允许稀疏、`-1` 表示无 sprite）；
- entry 的脚本 slot 可能为负（`title01`），必须保留；
- `texture = "@"` 表示无图（`text` 用动态文字纹理），必须保留。

### 3.2 时间轴属性（tracks）

每个 clip 由若干属性轨组成；keyframe 的 `t` 是帧号：

| 属性 | 来源 opcode | 说明 |
| --- | --- | --- |
| `sprite` | `SET_ACTIVE_SPRITE` | 立即切换当前 sprite，值可为 `-1` |
| `pos` | `SET_TRANSLATION`、`INTERP_POS`、`POS_TIME_*` | 三维位置；`use_offset` 时写入 offset |
| `scale` | `SET_SCALE`、`INTERP_SCALE(_2)`、`SET_SCALE_SPEED` | 二维缩放；速度作为持续量 |
| `rotation` | `SET_ROTATION`、`INTERP_ROTATE`、`SET_ANGLE_VEL` | 三维角度；速度作为持续量 |
| `alpha` | `SET_ALPHA`、`FADE`、`INTERP_ALPHA` | 0..255；FADE 等价于线性 tween |
| `color` | `SET_COLOR`、`INTERP_COLOR` | RGB，独立于 alpha |
| `blend` / `z_write` / `camera_mode` / `visible` / `anchor` / `flip` / `use_offset` / `auto_rotate` | 对应 `SET_*` | 离散状态轨 |
| `uv` / `uv_velocity` | `SET_SCROLL_POS_*`、`SET_SCROLLVEL_*` | 背景/立绘滚动；速度自动累计 |
| 结束语义 | `STOP`、`STOP_HIDE`、`EXIT`、`EXIT_HIDE*` | hold / hold+hide / 结束 / 结束+hide |

插值语义要与现在一致：从当前值到目标值，按**帧数**和 easing（线性、in/out quad/cubic/quart）；
属性轨在每帧脚本执行后推进，和现有 `interpStartTimes` 完全对齐。FADE 和 INTERP 的区别只是
“是否显式给 easing”，在新格式里统一为 tween keyframe 即可。

### 3.3 循环与状态

- **循环**：sprite 循环（4 帧循环）、UV 循环、无限循环、固定次数重复（`LOOP_BACK`）；
- **interrupt 状态**：`labels = { script → {1,2,...} }`，`LABEL(id,time)` 定义状态入口；
  游戏侧 `SetInterrupt(N)` 进入。新格式用 `states` 表达：每个 state 有 `id(s)`、入口帧 `at`、
  自己的 timeline，`STOP`/`EXIT` 或 `goto` 结束；缺少指定状态时回退 `-1` 的规则照旧。
- 有 362 条 stream 带 dispatch，主要集中在 `title01`/菜单/`ascii`/`music00`/`result00`；
  如果不把状态机抽象出来，就会又退化成脚本。

### 3.4 程序化原语（82 条，19 种形态）

不引入任意表达式/字节码，只补有限原语即可覆盖现有数据：

| 原语 | 用途 | 例子 |
| --- | --- | --- |
| `random` 有序抽样 | 随机旋转/缩放/角速度；同一随机值复用到多个属性 | `etama` 子弹、`stg*enm` 死亡变体 |
| 随机选 sprite | 从若干 sprite 中随机选一个 | `stg1enm` 4 种爆炸 |
| `input` 引用 | 读取游戏设置的 VM 变量（如无敌时间、转场计数） | `WAIT({r=10008})`、`stg3enm` 方向选择 |
| `wait` | 等待固定帧数或 input 值 | `capture`、`text` |
| `repeat/loop` | 固定次数或无限循环一段 timeline | `LOOP_BACK`、sprite 循环 |
| `variant`/条件 | 根据 input 选一组值（不是任意表达式） | `etama` 根据 int1 选角速度符号 |

关键约束：**随机数抽取的顺序和时机必须和旧脚本完全一致**，因为 `g_Rng` 同时服务弹幕/敌人，
改顺序会影响回放与游戏逻辑；新格式要显式声明 draw 顺序，新运行时要按同样顺序调用 `g_Rng`。

## 4. 目标格式（概念 schema）

实现采用 JSON：schema 是嵌套的（keyframe/state/random），JSON 比扩展 TOML 读取器更直接，
也与最初的示例一致。TOML 仍用于项目配置。
一个动画一个 `animation.toml`，与 `texture_*.png` 并列：

```jsonc
{
  "format": "th07-anm/1",
  "entries": [
    {
      "id": 0,
      "texture": "texture_0.png",
      "size": [512, 512],
      "texture_format": 5,            // 原 AnmEntryFile.format
      "sprites": {                    // 稀疏 ID 映射
        "0": [0, 0, 512, 256],
        "1": [0, 256, 512, 256],
        "-1": [0, 0, 0, 0]            // 允许，表示无 sprite
      },
      "clips": [
        {
          "slot": 0,                  // 游戏使用的 script slot，可为负
          "states": [                 // id=0/缺省 = 正常开始；其余 = interrupt
            {
              "id": [0],
              "at": 0,
              "tracks": [
                { "property": "sprite", "keys": [{ "t": 0, "value": 0 }] },
                { "property": "alpha",  "keys": [
                    { "t": 0,  "value": 0,   "mode": "set" },
                    { "t": 16, "value": 255, "ease": "quad_in" }
                ]}
              ],
              "end": "stop"           // hold；也可是 hold_hide / exit / exit_hide
            },
            {
              "id": [1, 2],
              "at": 60,
              "tracks": [ /* 进入状态后的覆盖轨 */ ],
              "end": "exit_hide"
            }
          ]
        }
      ]
    }
  ]
}
```

### 4.1 track/keyframe 细节

```jsonc
{ "property": "pos",
  "keys": [
    { "t": 0,   "value": [320, 240, 0] },
    { "t": 60,  "value": [320, 40, 0], "ease": "quad_out" },  // tween
    { "t": 100, "value": [320, 40, 0], "mode": "set" }         // 立即
  ]}
```

- 默认 `mode = "tween"`：从该轨上一关键帧的值到本关键帧的值，跨 `t` 区间，`ease` 属本段；
- `mode = "set"` 对应原 `SET_*`，立即写入；
- `ease`：`linear` / `quad_in` / `cubic_in` / `quart_in` / `quad_out` / `cubic_out` / `quart_out`；
  原 `FADE`/`INTERP_*` 的 easing 0..6 一一映射；
- `value` 类型由 property 决定：`sprite` 整数，`alpha` 0..255，`pos`/`rotation` 三维，`scale` 二维，
  `color` RGB，离散位为 bool/int；`value = { "input": "int1_1" }` 表示读取游戏输入；
- `from_current = true` 可表示“从执行时当前值开始”的插值（原 INTERP 的初始值语义）。

### 4.2 循环

```jsonc
{ "loop": { "from": 0, "to": 32, "count": -1 } }   // -1 = 无限
{ "repeat": { "count": 3, "from": 60, "to": 120 } }
```

`loop`/`repeat` 与 sprite/uv 轨组合即可覆盖现有 `goto`+`SET_CLOCK` 和 `LOOP_BACK`；
有限计数器不再作为 VM 寄存器存在。

### 4.3 随机与外部输入

```jsonc
"random": [
  { "name": "r_scale", "kind": "float", "range": [0.5, 1.0] },
  { "name": "r_angle", "kind": "float", "range": [0, 6.283185] },
  { "name": "r_sprite", "kind": "int", "range": [0, 4] }
],
"tracks": [
  { "property": "scale", "keys": [{ "t": 0, "value": { "ref": "r_scale" } }] },
  { "property": "sprite", "keys": [{ "t": 0, "value": { "choice": [42, 43, 44, 45], "ref": "r_sprite" } }] }
]
```

- `random` 数组按声明顺序抽取（与旧脚本一致），`ref` 复用同一次抽取；
- `input` 对应 `vm.intVars1[0..3]`/`floatVars[0..3]`/`intVars2[0..1]`；格式中不需要暴露寄存器编号，
  只暴露语义名（如 `invulnerability_timer`、`transition_index`），由运行时映射；
- `variant` 用有限条件（等于/不等于/大小）选择属性值，覆盖 3 条条件跳转，不引入表达式求值器。

### 4.4 结束/状态

- `end = "hold"`：对应 `STOP`（保持当前 sprite/状态，脚本暂停）；
- `end = "hold_hide"`：`STOP_HIDE`；
- `end = "exit"` / `"exit_hide"`：结束（后者隐藏）；
- 状态可含 `goto` 到另一状态（菜单/循环），但这是数据中的显式边，不是任意 PC 跳转。

## 5. 覆盖分析

- **368 条纯时间轴**：直接映射为 tracks，零程序化逻辑；
- **534 条循环/状态机**：`loop/repeat` + `states` 覆盖；其中 362 条有 interrupt dispatch；
- **82 条程序化**：19 种形态，全部可由 §3.4 的原语表达；典型：
  - 36 条敌机旋转变体（固定角速度 + interrupt 状态）；
  - 12 条立绘 UV 滚动循环；
  - 9 条 etama 随机缩放/旋转/角速度；
  - 8 条 text/capture 的 `WAIT`/状态；
  - 其余为 4 帧循环、固定次数循环、随机 sprite 选择。
- **结论**：出厂数据**不需要通用表达式/字节码**；用“timeline + states + loops + random/input 原语”
  就能成为超集。若未来动画需要真正的程序化数学，再单独加受限的 side-effect-free 表达式层，
  不要把它做成可执行 VM。

### 5.1 三个真实转换示例

**`eff01`（UV 循环）**：从脚本可读出

```jsonc
{ "slot": 0,
  "states": [{ "id": [0], "at": 0,
    "tracks": [
      { "property": "sprite", "keys": [{ "t": 0, "value": 0 }] },
      { "property": "pos", "keys": [{ "t": 0, "value": [32, 16, 0.5] }] },
      { "property": "alpha", "keys": [
          { "t": 0,  "value": 0,   "mode": "set" },
          { "t": 60, "value": 255, "ease": "linear" } ]},
      { "property": "uv_velocity", "keys": [
          { "t": 0, "value": [0.004166667, -0.008333334] } ]}
    ],
    "end": "hold" }] }
```

**`stg3enm` 旋转敌机**：状态 0 设置固定角速度并 `SET_CLOCK` 循环等待 interrupt；状态 1 停止角速度、
播放 4 帧受击动画；状态 2 淡出。对应 `states` + `loop`，无需寄存器运算。

**`etama` 随机弹**：`random` 声明缩放 `[0.5,1.0]`、旋转 `[-π,π]`、角速度范围，sprite 轨道按
`choice` 抽取；`stg1enm` 的随机 sprite 选择同理。

## 6. 运行时改造计划

建议**保留 `AnmVm` 的渲染状态与 `AnmManager` 的对外 API**，先替换“脚本来源和执行器”，这样
`Player`/`BulletManager`/`Gui`/`MainMenu` 的调用点不用重写。

- 新增 `AnmFormat`：解析 `animation.toml`，生成 entry/sprite/clip/state/track 的只读表；
  保留现有 `AnmEntryFile::Entry` 的入口语义（texture、size、sprites、全局 script slot）。
- 新增 `AnimationPlayer`：按 `currentTimeInScript` 评估 tracks；管理 `states`、`pendingInterrupt`、
  `isStopped`、`currentInstruction` 的兼容值；随机/输入原语在这里执行。
- `AnmManager::ExecuteScript` 改为调用 player，不再走 `AnmScript`/`AnmOp`。
- 旧的 `AnmEntryFile`（Lua）、`AnmScript`、`AnmOp` 在迁移完成后删除；Lua 仍保留给 ECL。
- `AnmVm` 的 `currentInstruction`/`isStopped` 等字段被游戏代码当作“是否在跑/是否停住”的布尔量，
  player 必须正确维护；`AssignVm` 复制 VM 的语义也要专门测试（子弹/特效会复制 VM）。

两条路线：
1. **先保持 `AnmVm` 的插值/速度更新代码**，新 player 只产生状态变化（推荐，先把数据格式跑通）；
2. 后续把插值也移入 player，彻底去掉 VM 里的 5 个插值槽。路线 1 对 parity 最安全。

## 7. 转换器与验证

### 7.1 转换器

- 首选从 **`.tools/th07.archive/*.anm` 二进制**转：instruction 已带 time/flags/args，可直接还原
  float/reg/跳转；当前 Lua 作为对照（防止文本解析歧义）。
- 若从 Lua 转：写一个受控的生成代码解析器（不是执行任意 Lua），按调用行还原指令，按
  `at`/`LABEL`/`goto` 重建基本块。
- 步骤：
  1. 读 entry/sprites/texture 元数据；
  2. 把每 stream 反汇编成带 time 的 basic block 图；
  3. 识别循环（回边 + `SET_CLOCK`）、状态入口（labels）和终止块；
  4. 把 `SET/INTERP/FADE/POS_TIME` 折叠成属性轨/关键帧；
  5. 常量传播算术、识别 `RAND`/条件/寄存器循环为原语；
  6. 输出 TOML；不能识别的模式标记 `UNCONVERTED` 并人工处理（不进入生产）。
- 先用重复模板去重（现有 984 条中很多相同/近似脚本），再人工审阅 82 条高级 stream。

### 7.2 无头验证（关键）

- **Oracle**：当前 `AnmScript`+`AnmOp` 路径（或直接对二进制解释器）在无窗口测试程序中跑旧脚本，
  逐帧记录 VM 状态；新 player 跑同一场景，比较：
  - active sprite、pos/scale/rotation/color/alpha、blend/zWrite/camera/visible/uv、ended/stopped；
  - `currentTimeInScript`、interrupt 进入点、`currentInstruction`/`isStopped` 兼容值；
  - 随机数调用顺序与值（相同 seed）。
- 覆盖：984 streams × 多个起始时间/外部输入/中断序列/随机种子；至少每个 entry 的所有 script。
- 增量：先转换 `eff*`、`std*txt`、`loading*`、`face_*` 等低风险动画；再菜单/标题；最后
  `etama`/`stg*enm` 程序化部分。每个动画用 feature flag（存在 `animation.toml` 即走新路径，
  否则回退旧 Lua）验证一段时间。
- 通过后删除旧 Lua 文件和 `AnmScript`/`AnmOp`/`AnmEntryFile`，更新 04/05/10 与 `.CLAUDE.MD`。
- 视觉确认仍需以后允许运行游戏时补一轮；本次约束下只能做到状态级 parity。

## 8. 风险与开放决定

### 风险

1. **RNG 顺序**：动画随机数共用 `g_Rng`，必须按旧顺序抽取；否则回放/弹幕会变。
2. **帧时序**：`at`、插值起点、速度更新的先后必须逐帧一致；需要 state oracle 而不是目测。
3. **interrupt 语义**：标签缺失回退 `-1`、进入时 clock 设置、`STOP` 的 clock 回退都要复刻。
4. **特殊 ID**：负 script slot（title01）、稀疏/负 sprite ID、`texture="@"`。
5. **VM 复制**：`AssignVm`/子弹/特效对 `currentInstruction`/`isStopped` 的依赖。
6. **数据量/重复**：先用生成式转换，再考虑模板/继承；不要手写 984 条。
7. **无窗口约束**：视觉差异无法本轮确认，必须留一个“运行时画面复核”门槛。

### 需要你决定

1. **序列化**：推荐 TOML（项目已有读取器，需扩展嵌套数组/表）；也可以用示例里的 JSON
   （需要新增一个 JSON 读取器）；或维持 TOML 但用扁平 `[[clip]]/[[track]]` 表。
2. **是否要求逐帧视觉/状态完全等同**：推荐先做 parity，再允许第二轮做视觉/结构清理。
3. **高级 82 条**：推荐只用本文有限原语（random/input/wait/repeat/variant），不引入表达式 VM；
   如果你希望未来动画能做任意数学/条件，需要增加一个受限表达式层。
4. **迁移策略**：推荐“每个动画存在 `animation.toml` 即走新路径，否则旧 Lua”逐步切换；
   是否接受迁移期保留旧 Lua fallback。

## 附录 A：逐动画统计

数据来自原始 `animation.lua`（现归档在 `.tools/anm_lua_source/`）的静态统计；“labels”是 interrupt label 数量，
“linear/loop”按有无 goto/算术分类，“dynamic”为含算术/随机/WAIT/循环计数的 stream 数。
`texture sizes` 为该动画所有 texture 的逻辑/实际像素尺寸集合。

| animation | entries | scripts | sprites | texture sizes | labels | linear | loop | dispatch | dynamic |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| ascii | 3 | 23 | 277 | 256x256 | 45 | 1 | 22 | 20 | 0 |
| capture | 1 | 4 | 3 | — | 2 | 0 | 2 | 2 | 2 |
| eff01 | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| eff02 | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| eff03 | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| eff04 | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| eff04b | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| eff05 | 2 | 2 | 2 | 256x256 | 7 | 0 | 2 | 2 | 1 |
| eff06 | 2 | 2 | 2 | 256x256 | 2 | 0 | 2 | 0 | 0 |
| eff07 | 2 | 2 | 2 | 256x256 | 4 | 0 | 2 | 1 | 0 |
| eff08 | 2 | 2 | 2 | 256x256 | 4 | 0 | 2 | 1 | 0 |
| etama | 4 | 65 | 220 | 256x256 | 5 | 54 | 5 | 1 | 9 |
| face_01_00 | 1 | 0 | 5 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_02_00 | 1 | 0 | 5 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_03_00 | 1 | 0 | 5 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_04_00 | 3 | 0 | 12 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_05_00 | 2 | 0 | 4 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_06_00 | 3 | 0 | 6 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_07_00 | 3 | 0 | 8 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_08_00 | 4 | 0 | 5 | 512x512 | 0 | 0 | 0 | 0 | 0 |
| face_mr00 | 2 | 8 | 10 | 512x512 | 18 | 2 | 6 | 2 | 4 |
| face_rm00 | 2 | 8 | 10 | 512x512 | 18 | 2 | 6 | 2 | 4 |
| face_sk00 | 2 | 8 | 10 | 512x512 | 18 | 2 | 6 | 2 | 4 |
| front | 2 | 14 | 30 | 128x256/256x256 | 2 | 13 | 1 | 1 | 0 |
| loading | 1 | 1 | 1 | 512x512 | 1 | 0 | 1 | 1 | 0 |
| loading2 | 1 | 1 | 1 | 512x512 | 1 | 0 | 1 | 1 | 0 |
| loading3 | 1 | 1 | 1 | 512x512 | 1 | 0 | 1 | 1 | 0 |
| music00 | 2 | 31 | 31 | 256x256 | 91 | 0 | 31 | 31 | 0 |
| player00 | 1 | 35 | 31 | 256x256 | 17 | 22 | 13 | 4 | 0 |
| player01 | 1 | 41 | 29 | 256x256 | 13 | 28 | 13 | 6 | 0 |
| player02 | 1 | 21 | 17 | 256x256 | 5 | 16 | 5 | 0 | 0 |
| result00 | 4 | 41 | 25 | 256x256 | 114 | 0 | 41 | 41 | 0 |
| staff01 | 1 | 9 | 15 | 512x512 | 0 | 9 | 0 | 0 | 0 |
| std1txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std2txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std3txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std4txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std5txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std6txt | 1 | 6 | 6 | 512x256 | 0 | 6 | 0 | 0 | 0 |
| std7txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| std8txt | 1 | 5 | 6 | 512x256 | 0 | 5 | 0 | 0 | 0 |
| stg1bg | 1 | 3 | 3 | 512x512 | 0 | 3 | 0 | 0 | 0 |
| stg1enm | 1 | 24 | 48 | 512x512 | 16 | 9 | 15 | 2 | 1 |
| stg2bg | 1 | 9 | 7 | 512x512 | 0 | 9 | 0 | 0 | 0 |
| stg2enm | 1 | 20 | 40 | 512x512 | 16 | 5 | 15 | 3 | 1 |
| stg3bg | 1 | 6 | 6 | 512x512 | 0 | 6 | 0 | 0 | 0 |
| stg3enm | 1 | 31 | 52 | 512x512 | 52 | 6 | 25 | 13 | 7 |
| stg4bg | 1 | 2 | 2 | 512x256 | 0 | 2 | 0 | 0 | 0 |
| stg4bg2 | 1 | 1 | 1 | 512x256 | 0 | 1 | 0 | 0 | 0 |
| stg4bg3 | 1 | 1 | 1 | 256x256 | 0 | 1 | 0 | 0 | 0 |
| stg4bg4 | 1 | 5 | 3 | 512x512 | 0 | 5 | 0 | 0 | 0 |
| stg4bg5 | 1 | 1 | 1 | 256x256 | 1 | 0 | 1 | 0 | 0 |
| stg4enm | 1 | 68 | 87 | 512x512 | 86 | 9 | 59 | 14 | 7 |
| stg5bg | 1 | 26 | 15 | 512x512 | 4 | 22 | 4 | 0 | 0 |
| stg5enm | 1 | 53 | 80 | 512x512 | 73 | 13 | 40 | 16 | 10 |
| stg6bg | 2 | 10 | 4 | 512x512 | 1 | 9 | 1 | 0 | 0 |
| stg6enm | 2 | 60 | 88 | 512x512 | 81 | 12 | 48 | 16 | 10 |
| stg7bg | 1 | 26 | 15 | 512x512 | 4 | 22 | 4 | 0 | 0 |
| stg7enm | 1 | 46 | 79 | 512x512 | 64 | 9 | 37 | 15 | 7 |
| stg8bg | 1 | 26 | 15 | 512x512 | 4 | 22 | 4 | 0 | 0 |
| stg8enm | 1 | 48 | 75 | 512x512 | 66 | 9 | 39 | 15 | 7 |
| text | 1 | 30 | 36 | —（@） | 58 | 4 | 26 | 26 | 8 |
| title01 | 10 | 123 | 149 | 256x256/512x256/512x512 | 644 | 0 | 123 | 123 | 0 |

## 附录 B：opcode 总量

```
at 4196, SET_ACTIVE_SPRITE 2030, LABEL 1159, SET_ALPHA 530, INTERP_ALPHA 468, FADE 465,
STOP_HIDE 431, SET_TRANSLATION 417, EXIT_HIDE2 401, STOP 397, SET_CLOCK 356, EXIT_HIDE 335,
INTERP_POS 277, NOP22 262, EXIT 248, SET_ZWRITE_DISABLE 233, POS_TIME_LINEAR 220,
SET_ANGLE_VEL 193, SET_SCALE 188, POS_TIME_DECEL 174, SET_ROTATION 158, SET_USE_OFFSET 119,
SET_CAMERA_MODE 109, INTERP_SCALE_2 108, SET_BLEND 105, NOP 95, INTERP_COLOR 84,
SET_COLOR 82, INTERP_ROTATE 73, FLIP_X 70, SET_AUTO_ROTATE 55, SET_SCALE_SPEED 49,
ADD_FLOAT_2 38, POS_TIME_ACCEL 36, SET_SCROLL_POS_Y 28, RAND_FLOAT 28, SUB_FLOAT_2 27,
MOV 26, WAIT 19, DIV_2 12, JUMP_IF_NEQ 5, INTERP_SCALE 4, MOV_FLOAT 2, RAND 2,
SET_VISIBILITY 2, SET_SCROLL_POS_X 1, SUB_FLOAT 1, SET_SCROLLVEL_X 1
```

## 附录 C：82 条高级 stream 的 19 种形态

按出现次数排序（归一化后，数字/标签名折叠）：

1. 敌机初始 sprite + 固定角速度 + interrupt 1 停止角速度/播放 4 帧 + interrupt 2 淡出（24）
2. 同上，反向角速度（12）
3. `text` 的 3 状态淡入/淡出 + `WAIT`（8）
4. `stg*enm` 随机 sprite/旋转/缩放 + 淡出（7）
5. `face_*` 的 UV 滚动循环 + 两段插值（6+6）
6. `stg3-8enm` 固定帧 sprite 循环 + interrupt 状态（6）
7. `player`/`stg*enm` 的 `DIV_2` 计数循环 + 4 帧循环（4+2）
8. `etama` 随机缩放/旋转/角速度（3）
9. `etama` 外部 int 变量选择角速度方向（1）
10. `capture` 的 `WAIT` + 缩放/透明（2）
11. 其余少量 `eff` 状态切换/常量速度。

这些形态已经全部由 §3.4 的原语覆盖，因此**不需要把所有算术 opcode 暴露给新格式**。

## 附录 D：转换顺序建议

1. `eff*`、`std*txt`、`loading*`、`face_01…08`（低风险、纯时间轴）
2. `player*`、`result00`、`music00`、`ascii`、`text`（循环/状态机）
3. `stg*bg`、`stg*enm`（大量重复模板）
4. `etama`、`stg*enm` 高级变体、`title01`（随机 + 复杂状态）
5. 全部通过后删除旧 Lua/`AnmScript`/`AnmOp` 并更新文档。
