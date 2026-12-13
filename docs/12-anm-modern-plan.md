# 12 · ANM 现代化

## 1. 当前状态

- 63/63 个动画使用 `assets/anm/<name>/animation.json`；
- 运行时只读 JSON + PNG，不再读 `.anm`，也没有 `AnmScript`/`AnmOp` 执行路径；
- 旧 Lua 动画源只保留在 `.tools/anm_lua_source/`，供 `tools/convert_anm.py` 重新生成 JSON。

## 2. 文件布局

```text
assets/anm/<name>/
  animation.json
  texture_0.png
  texture_1.png
  ...
```

```json
{
  "format": "th07-anm/1",
  "texture": 0,
  "width": 640,
  "height": 480,
  "sprites": [ { "x": 0, "y": 0, "w": 32, "h": 32 } ],
  "entries": [
    {
      "id": 0,
      "sprites": 0,
      "clips": [
        {
          "id": 0,
          "states": [
            {
              "id": 0,
              "events": [
                { "at": 0, "op": "set", "var": "pos.x", "value": 320.0 },
                { "at": 1, "op": "tween", "var": "pos.y", "from": 0.0, "to": 100.0, "over": 30 },
                { "at": 31, "op": "goto", "target": 1 }
              ]
            }
          ]
        }
      ]
    }
  ]
}
```

字段：

- `texture`：纹理槽；
- `sprites`：图集矩形；
- `entries`：ANM entry；
- `clips`：动画片段；
- `states`：状态，`ids` 用于 interrupt 匹配；
- `events`：按 `at` 排序的变更。

## 3. 事件

| `op` | 作用 |
| --- | --- |
| `set` | 直接赋值 |
| `tween` | 在 `over` 帧内插值 |
| `until` | 等待条件/时间 |
| `goto` | 跳到同 clip 的状态 |
| `loop` | 循环 |
| `end` | 结束 clip |
| `var`/`branch`/`choice` | 迁移旧数据的条件分支 |

`wait` 仍被兼容为固定两帧；新动画应使用 `until`。

## 4. 运行时

```text
AnmManager::LoadAnms("anm/<name>", offset)
  → AnmModern::LoadEntry
  → AnmModern::Start(vm, clip)
  → AnmModern::Run(vm)
  → AnmManager 插值/绘制
```

- `AnmModern` 负责 JSON 状态机；
- `AnmManager` 保留原来的 VM 字段、插值、纹理和绘制；
- interrupt 在状态切换时按 `ids` 匹配，`-1` 兜底；
- 纹理路径仍在 `AnmManager::LoadTexture`，由文件内的纹理索引决定。

## 5. 验证

- 默认状态：3936/3936 与旧 Lua oracle 一致；
- interrupt：3477/3477 一致；
- 63/63 动画加载成功；
- 随机/条件分支的少数退化见 [10](10-status.md) P1。

格式和写法详见 [dev/anm](../dev/anm/README.md)。
