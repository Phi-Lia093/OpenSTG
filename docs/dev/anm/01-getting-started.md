# 01 · 从零写一个 ANM 动画

这一篇不解释所有字段，只带你做出一个**最小可运行**的动画。做完你会知道：

- 一张 PNG 怎么变成一个 entry；
- 一个 sprite 矩形怎么被事件引用；
- 一个 clip 的时钟、事件、结束分别怎么工作；
- 怎么在不改 C++ 的情况下先把它塞进游戏里看效果。

完整字段表在 [02-format-reference.md](02-format-reference.md)，时序细节在 [03-runtime-and-timing.md](03-runtime-and-timing.md)。

## 0. 准备工作

你需要：

- 一张带透明通道的 PNG。这里假设它叫 `myglow.png`，尺寸 **256×256**，内容是一团白色光晕；
- 一个已经有游戏可执行文件的构建目录（通常是 `build/run/`）；
- 一个能编辑 JSON 的编辑器（VS Code、Notepad++ 都行）。

最终目录会是：

```text
assets/anm/myfx/
    animation.json
    texture_0.png        <-- 由 myglow.png 改名而来
```

注意纹理文件名是 **entry 的 `texture` 字段**决定的。习惯上叫 `texture_0.png`，但不是强制的；改字段即可。

## 1. 最小 animation.json

把下面内容保存为 `assets/anm/myfx/animation.json`：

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
                    "alpha": { "to": 255, "duration": 30, "ease": "out_quad" }
                  }
                },
                {
                  "at": 60,
                  "tween": {
                    "scale": { "to": [1.5, 1.5], "duration": 30, "ease": "out_cubic" }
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

这段配置做的是：

1. 第 0 帧：选 sprite 0，锚点设为中心，放到屏幕中心 `(320, 240)`，缩放到 1，alpha 设为 0；
2. 第 0 帧开始：alpha 在 30 帧内从 0 补间到 255（淡入）；
3. 第 60 帧开始：scale 在 30 帧内从 1 补间到 1.5（放大）；
4. 第 90 帧：结束并隐藏（`exit_hide`）。

## 2. 逐字段解释

### `format`

```json
"format": "th07-anm/1"
```

加载器只接受这一个值。改错会报：

```text
アニメ <name>: unknown animation format
```

### `entries[0].id`

```json
"id": 0
```

一个动画文件可以有多个 entry。加载器按 `id = 0, 1, 2 ...` 找 entry，所以：

- 只有一个 entry 时写 `0`；
- 多个 entry 时必须从 0 开始连续编号；
- 顺序可以乱，但 id 不能缺。

### `texture` / `size` / `texture_format`

```json
"texture": "texture_0.png",
"size": [256, 256],
"texture_format": 0
```

- `texture`：相对于 `assets/anm/myfx/` 的文件名。这里也可以写 `"@"` 表示“不要文件，创建一张空纹理”，很少用。
- `size`：这个 entry 的**逻辑尺寸**。如果 PNG 实际尺寸和它不同，`LoadAnm` 会按 `实际尺寸 / size` 缩放 sprite 矩形。初学建议让 PNG 实际尺寸等于 `size`。
- `texture_format`：透明色键，**不是**像素格式枚举。
  - `0`：不设色键；透明完全由 PNG 的 alpha 决定。新美术图推荐 `0`。
  - 非 0：把该 `0xRRGGBB` 颜色设为透明。例如原版转换数据里会看到 `1`、`3`、`5` 这类值。

### `sprites`

```json
"sprites": {
  "0": [0, 0, 256, 256]
}
```

- key 是 sprite 的整数 id（JSON 里必须写成字符串形式的 key）；
- 值是 `[x, y, width, height]`，单位是纹理像素；
- 事件里的 `"sprite": 0` 就引用它；
- id 可以不连续，但不要引用不存在的 id；
- 一个 entry 至少放一个 sprite，否则事件 `sprite` 无处可指。

### `clips` / `slot`

```json
"clips": [
  { "slot": 0, "states": [ ... ] }
]
```

- `clips` 是数组；**数组位置就是 stream index**。游戏按 slot 找到它时，会记录“这个 slot 对应第 0 条 clip”；
- `slot` 是它在全局脚本表里的编号；新动画通常从 0 开始；
- 每个 entry 内部 `slot` 不要重复；
- 游戏代码启动时用的是 `slot + spriteIdxOffset`，不是数组下标；接 C++ 时看 [05](05-workflow-and-debugging.md)。

### `states` / `ids` / `at`

```json
{
  "ids": [0],
  "at": 0,
  "events": [ ... ]
}
```

- 一个 clip 至少有一个 state；
- `ids`：哪些 interrupt id 进入这个 state。普通启动进入 `id = 0` 的 state；
- `at`：被 interrupt 进入这个 state 时，把 clock 设成多少；
- 第一个 state 建议保持 `ids: [0]`、`at: 0`；
- 额外的状态/中断写法见 [03](03-runtime-and-timing.md#3-stateinterrupt-和-state-machine)。

### `events` / `at`

```json
{ "at": 60, "set": { ... } }
```

- 每个事件必须有 `at`（帧）；
- 同一个 state 内必须按 `at` 升序写；同一帧的事件按数组顺序执行；
- 运行时遇到第一个 `at > 当前 clock` 的事件就停住，等 clock 增长；所以“第 60 帧做某事”就是这么写的。

### `until`

```json
{ "at": 0, "until": 0 }
```

`until` 是一个**时间闸门**：只有 `clock >= until` 才继续往下走，否则这一帧结束。

它常见的两个用途：

1. 放在 state 开头，`"until": 0` 基本是“立即通过”，用于保持和旧数据一致的写法；
2. 想精确等 60 帧：在事件 60 处写 `"until": 60`，或者直接把后续事件的 `at` 设成 60。

> 不要用 `"wait": 60` 来等 60 帧。当前 `wait` 为了兼容旧路径固定只等两帧，值会被忽略。精确时序用 `until` / `at`。

### `set`

```json
"set": {
  "sprite": 0,
  "anchor": 3,
  "pos": [320, 240, 0],
  "scale": [1, 1],
  "alpha": 0
}
```

一次可以设置多个属性。常用属性：

| 属性 | 值 | 作用 |
| --- | --- | --- |
| `sprite` | 整数 | 选 sprite；同时让 VM 可见 |
| `pos` | `[x,y,z]` | 位置（或 offset，取决于 `use_offset`） |
| `scale` | `[sx,sy]` | 缩放 |
| `rotation` | `[rx,ry,rz]` | 弧度旋转 |
| `alpha` | 0..255 | 透明度 |
| `anchor` | 0..3 | 0 左上、1 水平居中、2 垂直居中、3 完全居中 |
| `visible` | 0/1 | 强制隐藏/显示 |

完整表见 [02](02-format-reference.md#5-set-支持的属性)。

### `tween`

```json
"tween": {
  "alpha": { "to": 255, "duration": 30, "ease": "out_quad" }
}
```

- tween 只支持 `pos`、`color`、`alpha`、`rotation`、`scale`；
- `duration` 是从**这个 tween 事件被执行的那一帧**开始算的帧数，不是绝对时间；
- `to` 是目标值；
- `ease` 可选：`linear`（缺省）、`in_quad`、`in_cubic`、`in_quart`、`out_quad`、`out_cubic`、`out_quart`。

### `end`

```json
{ "at": 90, "end": "exit_hide" }
```

四种结束方式：

| 值 | 行为 |
| --- | --- |
| `"hold"` | 停在当前状态，不再执行事件，但保持可见 |
| `"hold_hide"` | 停住并隐藏 |
| `"exit"` | 结束并释放，保持当前可见状态（通常仍然显示） |
| `"exit_hide"` | 结束、释放并隐藏 |

不写 `end` 也可以：事件走完，播放器会释放 VM，但不会自动隐藏。所以**要消失就写 `exit_hide`**。

## 3. 先不改 C++，怎么看到它？

新目录 `assets/anm/myfx/` 不会被游戏自动播放。最短的验证方式是**临时替换一个已经在游戏里被调用的动画**：

1. 备份一个现有动画，例如：
   ```text
   assets/anm/eff01/animation.json
   assets/anm/eff01/texture_0.png
   ```
2. 用本文的 JSON 结构改写 `eff01/animation.json`，把 `texture` 指向它的实际 PNG；
3. 把测试 PNG 放到 `assets/anm/eff01/texture_0.png`；
4. 组装并启动游戏，让游戏播放这个效果（例如打出弹幕/触发效果）；
5. 确认没问题后，把备份恢复，再按 [05](05-workflow-and-debugging.md) 给新动画接加载代码。

> 这一步只是熟悉格式。正式加新动画不要长期占用别人的动画目录。

## 4. 构建和加载

在仓库根目录：

```bash
# 只改了资产、exe 没变：
bash tools/assemble.sh

# 如果改过源码：
bash tools/build.sh
bash tools/assemble.sh
```

`assemble_run.sh` 会把 `assets/` 复制到 `build/run/assets/`。游戏读的是运行目录，不是仓库根目录。

启动后看 `build/run/log.txt`，正常会看到：

```text
anm eff01: animation.json (1 entries)
```

如果没看到这行，说明加载器没有找到/没解析这个文件，先看同文件里的 `アニメ ...` 错误。

## 5. 最小排错清单

| 现象 | 先查什么 |
| --- | --- |
| 完全没出现 | `log.txt` 有没有 `animation.json` 加载行；游戏是否真的启动了这个 clip |
| `unknown animation format` | `format` 是否精确为 `"th07-anm/1"` |
| `no modern entry in ...` | `entries[].id` 是否从 0 连续；`Count` 和实际 entry 数是否一致 |
| `テクスチャ ... 読み込めません` | `texture` 文件名、目录、PNG 是否存在 |
| 动画一帧就没了 | 是否忘了 `end` 之前的事件；是否 `at` 写到了未来但 clock 没到；是否 `end: exit_hide` 写得太早 |
| 精灵位置不对 | `anchor`、`pos`、`size` 和 sprite 矩形；先确认 sprite 本身截取正确 |
| 事件顺序怪 | `events` 是否按 `at` 升序；同一帧多个事件是否按预期顺序 |
| 改完没变化 | 是否只改了仓库 `assets/`，没有重新 `assemble` 到 `build/run/assets/` |
| 改一行就全坏 | JSON 是否多了尾随逗号/注释；先用 `python -m json.tool` 校验 |

下一篇：[完整格式参考](02-format-reference.md)。
