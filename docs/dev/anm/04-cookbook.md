# 04 · 常用配方

这里给的片段都可以直接放进 entry 的 `clips[0].states[0].events` 里（除非注明）。完整结构参考 [01](01-getting-started.md)，字段语义参考 [02](02-format-reference.md)。

所有例子都假设 entry 至少有一个 sprite id `0`。

## 1. 淡入 + 停留 + 淡出 + 消失

```json
[
  { "at": 0,  "until": 0 },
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
  { "at": 0,  "tween": { "alpha": { "to": 255, "duration": 20, "ease": "out_quad" } } },
  { "at": 60, "tween": { "alpha": { "to": 0,   "duration": 20, "ease": "in_quad" } } },
  { "at": 90, "end": "exit_hide" }
]
```

- 0..20 帧淡入；
- 60 帧开始淡出，80 帧到 0；
- 90 帧释放并隐藏。

> 淡出到 0 后不要马上 `exit_hide`，否则可能看不到最后一帧；留一点缓冲（这里是 10 帧）。

## 2. 帧动画（sprite 序列）

假设 sprite 0..3 是同一张图里的四帧，每帧 6 个游戏帧：

```json
[
  { "at": 0,  "until": 0 },
  { "at": 0,  "set": { "sprite": 0, "anchor": 3, "pos": [320, 240, 0], "alpha": 255 } },
  { "at": 6,  "set": { "sprite": 1 } },
  { "at": 12, "set": { "sprite": 2 } },
  { "at": 18, "set": { "sprite": 3 } },
  { "at": 24, "goto": { "state": 0, "time": 0 } }
]
```

`goto state 0, time 0` 把 clock 归零，于是序列无限循环。

如果要“播放 N 次后停住”，用 `loop`：

```json
{ "at": 24, "loop": { "state": 0, "time": 0, "count": 3 } }
```

## 3. 永久待机 / UI 静态图

```json
[
  { "at": 0, "until": 0 },
  {
    "at": 0,
    "set": {
      "sprite": 0,
      "anchor": 3,
      "pos": [320, 240, 0],
      "scale": [1, 1],
      "alpha": 255,
      "camera": 0,
      "blend": 0
    }
  },
  { "at": 0, "end": "hold" }
]
```

`end: hold` 让事件停止推进但保持画面；适合作为菜单背景、常驻 UI。

## 4. 上下漂浮（循环）

```json
[
  { "at": 0, "until": 0 },
  {
    "at": 0,
    "set": {
      "sprite": 0,
      "anchor": 3,
      "pos": [320, 240, 0],
      "alpha": 255
    }
  },
  { "at": 0,  "tween": { "pos": { "to": [320, 220, 0], "duration": 30, "ease": "in_quad" } } },
  { "at": 30, "tween": { "pos": { "to": [320, 260, 0], "duration": 30, "ease": "out_quad" } } },
  { "at": 60, "tween": { "pos": { "to": [320, 240, 0], "duration": 30, "ease": "in_quad" } } },
  { "at": 90, "goto": { "state": 0, "time": 0 } }
]
```

注意每次 `goto` 回 0 时会重新执行 `set`，把位置恢复；如果不想重置，可以把初始 `set` 拆到另一个 state。

## 5. 旋转 / 角速度

直接设角速度，让 VM 每帧转：

```json
[
  { "at": 0, "until": 0 },
  {
    "at": 0,
    "set": {
      "sprite": 0,
      "anchor": 3,
      "pos": [320, 240, 0],
      "alpha": 255,
      "angle_velocity": [0, 0, 0.02]
    }
  },
  { "at": 0, "end": "hold" }
]
```

要停止时再 `set angle_velocity: [0,0,0]`。

## 6. 闪烁 / 呼吸

用 alpha 的两个 tween 循环：

```json
[
  { "at": 0,  "until": 0 },
  { "at": 0,  "set": { "sprite": 0, "anchor": 3, "pos": [320, 240, 0], "alpha": 255 } },
  { "at": 0,  "tween": { "alpha": { "to": 80, "duration": 30, "ease": "in_quad" } } },
  { "at": 30, "tween": { "alpha": { "to": 255, "duration": 30, "ease": "out_quad" } } },
  { "at": 60, "goto": { "state": 0, "time": 0 } }
]
```

## 7. 颜色闪白 / 染色

`color` 是 `0xRRGGBB`，`alpha` 单独控制：

```json
[
  { "at": 0, "until": 0 },
  { "at": 0, "set": { "sprite": 0, "anchor": 3, "pos": [320, 240, 0], "color": 16777215, "alpha": 255 } },
  { "at": 0, "tween": { "color": { "to": 16711680, "duration": 10 } } }
]
```

`16777215 = 0xFFFFFF`（白），`16711680 = 0xFF0000`（红）。
如果要淡出颜色，tween 结束后用 `set`/`tween alpha`。

## 8. 受击/切换状态（interrupt）

state 0 待机，state 1 受击，state 2 兜底：

```json
"states": [
  {
    "ids": [0],
    "at": 0,
    "events": [
      { "at": 0, "until": 0 },
      { "at": 0, "set": { "sprite": 0, "alpha": 255 } },
      { "at": 0, "end": "hold" }
    ]
  },
  {
    "ids": [1],
    "at": 0,
    "events": [
      { "at": 0, "set": { "sprite": 1, "alpha": 255 } },
      { "at": 10, "tween": { "alpha": { "to": 0, "duration": 10 } } },
      { "at": 20, "goto": { "state": 0, "time": 0 } }
    ]
  },
  {
    "ids": [-1],
    "at": 0,
    "events": [
      { "at": 0, "set": { "sprite": 2, "alpha": 255 } },
      { "at": 20, "goto": { "state": 0, "time": 0 } }
    ]
  }
]
```

- 游戏发 interrupt 1 时进入 state 1；
- 发任何没有匹配的 interrupt 时进入 state 2（兜底）；
- 结束后回到 state 0。

## 9. 随机变体（高级）

普通新动画不建议手写随机；如果确实需要，用 `var` + `choice`：

```json
[
  { "at": 0, "until": 0 },
  {
    "at": 0,
    "choice": {
      "property": "angle_velocity",
      "values": [
        [0, 0, -0.02],
        [0, 0, 0.02]
      ]
    }
  },
  { "at": 0, "set": { "sprite": 0, "anchor": 3, "pos": [320, 240, 0], "alpha": 255 } }
]
```

这会消耗全局 RNG，影响回放/复现；只在确实需要随机时用。普通动画优先用多个固定 state 或 C++ 侧传入参数。

## 10. 全屏背景/大图

`anm/` 的 entry 也可以放很大的 sprite：

```json
{
  "at": 0,
  "set": {
    "sprite": 0,
    "anchor": 0,
    "pos": [0, 0, 0],
    "scale": [1, 1],
    "alpha": 255,
    "camera": 0,
    "blend": 0
  }
}
```

但注意：`assets/image/` 里的整屏 surface 不是 ANM entry；不要为了“统一路径”把它们搬进来。ANM 适合可动画的图形，静态整屏 surface 仍走 `LoadSurface`。

## 11. 配方选择建议

| 需求 | 推荐 |
| --- | --- |
| 淡入/淡出 | `tween alpha` |
| 移动/缩放 | `tween pos/scale` |
| 帧序列 | 多个 `at` + `set sprite`，末尾 `goto`/`loop` |
| 常驻 UI | `end: hold` |
| 一次性特效 | `tween` + `end: exit_hide` |
| 状态切换 | 多个 `ids` state + `end: hold` + `goto` |
| 精确等待 | `at` 或 `until` |
| 随机 | `choice`（谨慎） |
| 整屏静态图 | 不要用 ANM，走 `image/` surface |
