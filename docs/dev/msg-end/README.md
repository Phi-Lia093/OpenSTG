# MSG 与 END

这两个格式都是 **JSON 为源，运行时重建原有命令流**。文本统一 UTF-8，不再做 Shift-JIS 转换。

| 数据 | 位置 | 加载器 |
| --- | --- | --- |
| 关卡对话 | `assets/lang/<locale>/msg/msgN.json` | `MsgModern` → `Gui` 消息 VM |
| ED/Staff | `assets/lang/<locale>/end/<name>.json` | `EndModern` → `Ending` |

## MSG

```text
assets/lang/<locale>/msg/msg1.json
  -> MsgModern::Load
  -> 内存中的消息表
  -> Gui 的 RunMsg
```

JSON 顶层：

```json
{
  "format": "th07-msg/1",
  "messages": [
    {
      "instructions": [
        { "op": "portrait", "time": 0, "portrait": 0, "script": 0 },
        { "op": "dialogue", "time": 0, "color": 15, "line": 0, "text": "……" },
        { "op": "wait", "time": 30 }
      ]
    }
  ]
}
```

- 指令按原 opcode 名称存储；
- 对话文本直接写 UTF-8；
- 加载器按文本实际长度调整 `arg_size`；
- 立绘/脚本/歌曲/参数等字段与原版 VM 一一对应。

## END

```text
assets/lang/<locale>/end/end00.json
  -> EndModern::Load
  -> 旧文本命令流
  -> Ending::ParseEndFile
```

事件支持：

- `@b` 背景图；
- `@a` staff VM；
- `@V/@v` 滚动；
- `@m/@M` 音乐；
- `@s/@c` 文本时序/颜色；
- `@r/@w` 等待；
- `@0-@3` 淡入淡出；
- `@z` 结束。

`@b` 中的背景路径已经指向 `assets/image/*.png`。

## 转换

```bash
python tools/convert_msg.py   # 日文 msgN.dat -> assets/lang/jp_JP/msg/
python tools/convert_end.py   # 日文 *.end -> assets/lang/jp_JP/end/
```

英文资产从 `.tools/th07e.archive` 生成，输出到 `assets/lang/en_US/`。
