# MSG 与 END 数据

这两类数据和 ANM/STD 一样，都是**JSON 为源，运行时重建旧布局**：

| 数据 | JSON | 运行时 |
| --- | --- | --- |
| 关卡对话 | `assets/msg/msgN.json` | `src/ui/MsgModern.cpp` → Gui 的消息 VM |
| ED/staff 脚本 | `assets/end/<name>.json` | `src/ui/EndModern.cpp` → `Ending.cpp` 的命令流解析器 |

二进制 `msg*.dat` 和 `*.end` 只作为转换输入留在 `.tools/th07.archive/`，不进入运行目录。

## 1. MSG

### 1.1 JSON

```json
{
  "format": "th07-msg/1",
  "messages": [
    {
      "index": 0,
      "instructions": [
        { "time": 0,  "op": "show_portrait", "portrait": 0, "script": 0, "arg_size": 4 },
        { "time": 0,  "op": "change_face",  "portrait": 0, "script": 0, "arg_size": 4 },
        { "time": 60, "op": "dialogue", "color": 0, "line": 0,
          "text": "こんにちは", "arg_size": 16 },
        { "time": 0,  "op": "delete", "arg_size": 0 }
      ]
    }
  ]
}
```

- `messages` 的数组位置就是消息号；`MsgRead(msgIdx)` 用它选消息；
- 每条消息以 `delete` 结束（转换器会保留它）；
- `time` 是消息内绝对帧；
- `arg_size` 是原指令参数字节数，加载器用它保留原始布局；
- 文本是 UTF-8 JSON；`MsgModern` 会用 `utf8ToSjis` 转回 Shift-JIS 字节，因为旧文本渲染器要 Shift-JIS；
- 文本必须能放进 `arg_size - 4` 字节，否则加载失败。

指令 op：

| op | 字段 | 说明 |
| --- | --- | --- |
| `delete` | — | 结束当前消息 |
| `show_portrait` | `portrait`,`script` | 显示立绘 |
| `change_face` | `portrait`,`script` | 换表情 |
| `dialogue` | `color`,`line`,`text` | 对白 |
| `pause` | `duration` | 等待 |
| `switch` | `unk`,`interrupt` | 给立绘/对白发 interrupt |
| `appear_enemy` | — | 敌人出现 |
| `music` | `music` | 切 BGM |
| `text_introduce` | `color`,`line`,`text` | 介绍文本 |
| `stage_results` | `value` | 结算 |
| `freeze` | — | 冻结 |
| `next_level` | — | 下一关 |
| `fadeout_music` | — | 淡出音乐 |
| `allow_skip` | `allow` | 允许跳过 |
| `fade_in_effect` | — | 淡入效果 |

### 1.2 运行方式

`Gui::LoadMsg` 不再 `FileSystem::OpenFile`，而是：

```text
data/msgN.dat
  -> MsgModern::Load -> assets/msg/msgN.json
  -> 重建 MsgRawHeader + 可变长 MsgRawInstr
  -> Gui 原有 RunMsg/MsgRead 继续工作
```

## 2. END

### 2.1 JSON

```json
{
  "format": "th07-end/1",
  "events": [
    { "op": "music", "path": "bgm/th07_14.mid" },
    { "op": "delays", "line_delay": 70, "top_delay": 12 },
    { "op": "background", "path": "data/end/end00.jpg" },
    { "op": "fade", "mode": 2, "frames": 30000 },
    { "op": "wait", "frames": 120, "min_frames": 120 },
    { "op": "text_color", "value": 15790320 },
    { "op": "text", "text": "こんにちは" },
    { "op": "music_fade", "value": 5 },
    { "op": "load", "path": "data/staff00.end" },
    { "op": "end" }
  ]
}
```

命令 op：

| op | 字段 | 对应原命令 |
| --- | --- | --- |
| `music` | `path` | `@m<path>` |
| `background` | `path` | `@b<path>` |
| `load` | `path` | `@F<path>`（递归加载） |
| `delays` | `line_delay`,`top_delay` | `@s` |
| `scroll` | `distance`,`duration` | `@V` |
| `background_y` | `value` | `@v` |
| `music_fade` | `value` | `@M` |
| `text_color` | `value` | `@c` |
| `reset_wait` | `frames`,`min_reset` | `@r` |
| `wait` | `frames`,`min_frames` | `@w` |
| `fade` | `mode`(0..3),`frames` | `@0`/`@1`/`@2`/`@3` |
| `anm` | `vm`,`script`,`sprite` | `@a` |
| `reset` | — | `@R` |
| `end` | — | `@z` |
| `text` | `text` | 普通文本行 |

### 2.2 运行方式

`Ending::LoadEnding` 改为：

```text
data/end00.end
  -> EndModern::Load -> assets/end/end00.json
  -> 重建 @ 命令文本流
  -> Ending::ParseEndFile 继续工作
```

`@F` 仍按原逻辑递归加载，例如 `staff00.end` 也会走同一 JSON 映射。

## 3. 重新生成

```bash
python tools/convert_msg.py
python tools/convert_end.py
```

两者都读取 `.tools/th07.archive/`，输出 `assets/msg/` 和 `assets/end/`。
生成后已做无头回读验证：

- MSG：每个 message 的 `time/op/arg_size/args/text` 与原 `.dat` 一致；
- END：命令序列、数值、文本行与原始 `.end` 解析结果一致。

## 4. 编码注意

JSON 文本用 UTF-8，运行时会转回 Shift-JIS。
`src/support/sj2utf8/utf8tosjis.cpp` 是 `sj2utf8` 的反向编码器；常见的 CP932/Unicode 兼容字符
（如 `～`）已单独处理。改文本后请实际进对话/ED 检查字体是否都有字形。
