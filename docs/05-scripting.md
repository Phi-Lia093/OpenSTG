# 05 · 脚本与数据系统

游戏现在有四类“可写数据”：

- **ANM**：声明式 JSON 动画；
- **ECL**：Lua 敌机脚本 + timeline；
- **STD**：声明式 JSON 舞台；
- **MSG/END**：本地化 JSON 对话/结局。

运行时不再读取原始 `.anm`、`.ecl`、`.std`、`.msg.dat`、`.end`。

## 1. ANM

### 加载与执行

```text
ANM_FILE / slot
  → AnmManager::LoadAnms("anm/<name>", offset)
  → AnmModern::Count / LoadEntry
  → 每个 clip 的 JSON states
  → AnmModern::Start / Run
  → AnmManager 原有插值与渲染
```

- 数据位于 `assets/anm/<name>/animation.json`；
- 每个 entry 有 texture、size、sprites、clips；
- 每个 clip 有若干 state，每个 state 是按 `at` 排序的事件；
- 事件支持 `set`、`tween`、`until`、`goto`、`loop`、`end`，以及迁移数据用的 `var`/`branch`/`choice`；
- 中断按 state 的 `ids` 匹配，`-1` 为兜底；
- `wait` 只为兼容旧数据保留固定两帧；新动画用 `until`。

详细字段和写法见 [dev/anm/](../dev/anm/README.md)。

### 当前验证

- 63/63 动画都有 JSON；
- 默认状态对比 3936/3936；
- interrupt 3477/3477；
- 旧 `AnmScript`/`AnmOp` 执行路径已删除。

## 2. ECL

### 文件

`assets/ecl/ecldataN.lua` 返回：

- 子程序表：`subId → function(e)`；
- timeline：`{ time, arg0, opcode, args... }` 记录。

`host.lua` 提供 `e:at`、`e:SET_*` 等脚本 API。

### 执行

```text
EclManager::Load(stage)
  → EclScript::LoadStage("ecl/ecldataN.lua")
  → 子程序作为 Lua 函数执行
  → EclManager::ExecuteInstruction 实现 opcode 语义
```

- ECL 的指令语义仍只有一份实现：`EclManager::ExecuteInstruction`；
- Lua 负责控制流，数值/寄存器按原版约定打包；
- timeline 仍是逐帧游标；`time < 0` 终止记录由加载器补上；
- 符卡名不再从 ECL 的 XOR 字节解码，而是按 `spellcardIdx` 读 `assets/lang/<locale>/spellcards.txt`。

## 3. STD

`assets/std/stageN.json` 保存：

- stage 名称/BGM 路径；
- objects / quads / instances；
- camera/fog/background 脚本。

`StdModern` 在加载时重建 Stage 渲染器需要的兼容内存布局；`Stage.cpp` 的渲染/更新逻辑不变。原 `.std` 不进入运行目录。

格式见 [dev/std/](../dev/std/README.md)。

## 4. MSG / END

- `assets/lang/<locale>/msg/msgN.json`：对话消息与指令；
- `assets/lang/<locale>/end/*.json`：ED/staff 命令与文本行；
- `MsgModern` / `EndModern` 在加载时重建旧内存/文本布局；
- 文本统一 UTF-8，运行时不再做 Shift-JIS 转换。

格式见 [dev/msg-end/](../dev/msg-end/README.md)。

## 5. 文本与语言

- 语言：`th07.toml` 的 `game.language`，支持 `jp_JP`/`en_US`；
- UI：`assets/lang/<locale>/ui.txt` 的 key/value；
- 符卡名：`spellcards.txt`，141 条；
- Music Room：`musiccmt.txt`；
- 日志：全部英文。

## 6. 验证方式

- ANM：JSON 播放器 vs 旧 Lua oracle 逐帧状态；
- ECL：Lua 资产结构统计 + 与归档二进制字段比对；
- STD/MSG/END：加载后字段/指令/文本回读；
- 回放/成绩：TOML 编解码往返；
- 图像：31 张 PNG 与 JPEG 解码像素哈希。

不依赖启动游戏窗口即可完成主要数据验证。
