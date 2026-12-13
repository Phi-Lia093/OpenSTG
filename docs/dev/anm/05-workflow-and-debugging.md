# 05 · 工作流、接入游戏和排错

这篇讲“文件放哪里、C++ 怎么启动它、怎么确认它真的跑起来”。

## 1. 文件放在哪里

一个动画对应一个目录：

```text
assets/anm/<name>/
    animation.json
    texture_0.png
    texture_1.png
```

`<name>` 是 `LoadAnms` 传入路径的 basename：

```cpp
LoadAnms(ANM_FILE_X, "data/eff01.anm", ANM_OFFSET_X);
```

实际读取：

```text
assets/anm/eff01/animation.json
assets/anm/eff01/texture_0.png
```

`data/eff01.anm` 这个路径只是名字，不需要真的有 `.anm` 文件。

## 2. 两种改动方式

### 2.1 只改已有动画（不需要改 C++）

如果只想改效果、UI 外观、时序：

1. 找到游戏已经在使用的动画目录，例如 `assets/anm/eff01/`；
2. 改 `animation.json` 或纹理；
3. 保持目录名、entry 数、clip 数组顺序不变；
4. `assemble` 后直接运行。

这是最安全的入门方式。注意不要随意删 state 或重排 clip，因为 C++ 里的 slot 常量是按原数据写的。

### 2.2 新增动画 / 新增 clip（需要接 C++）

新目录不会自动被播放。至少要有人调用 `LoadAnms` 和 `ExecuteAnmIdx`。

#### 方式 A：给已有动画加一个 clip（推荐）

1. 在已有 entry 的 `clips` 末尾追加 clip：
   ```json
   { "slot": 7, "states": [ ... ] }
   ```
2. 在 C++ 里找该动画对应的 `ANM_OFFSET_*`，启动时用：
   ```cpp
   g_AnmManager->ExecuteAnmIdx(vm, 7 + ANM_OFFSET_EFFECTS);
   ```
3. 确保 `slot` 没有和现有 clip 冲突；`LoadAnms` 会把 `slot + offset` 写进全局表。

#### 方式 B：新增一个动画文件

这是完整接入，需要理解 `AnmIdx.hpp` 和加载生命周期：

1. 在 `assets/anm/myfx/` 放 `animation.json` + 纹理；
2. 在 `src/script/AnmIdx.hpp` 里分配一个未被占用的 `ANM_FILE_*`（纹理槽）和 `ANM_OFFSET_*`（全局 slot 基址）；
3. 在游戏生命周期的合适位置调用：
   ```cpp
   g_AnmManager->LoadAnms(ANM_FILE_MYFX, "data/myfx.anm", ANM_OFFSET_MYFX);
   ```
4. 需要播放时：
   ```cpp
   g_AnmManager->ExecuteAnmIdx(vm, clipSlot + ANM_OFFSET_MYFX);
   ```
5. 退出时如果不再使用：
   ```cpp
   g_AnmManager->ReleaseAnm(ANM_FILE_MYFX);
   ```

注意：

- `ANM_FILE_*` 是纹理/文件槽，数量和表大小有限；不要随便挑一个已占用编号；
- `ANM_OFFSET_*` 是全局 slot/sprite 基址，必须和其他动画错开，且要留足这个文件的最大 sprite/slot 数；
- `LoadAnms` 必须在任何 `ExecuteAnmIdx` 之前执行；
- 不确定时，优先给已有动画加 clip，而不是新开文件。

### 2.3 启动之后还要“更新”和“绘制”

`ExecuteAnmIdx` 只是把脚本绑到 VM 上并启动，它**不会**自动每帧更新/绘制这个 VM。
通常要把 VM 放进某个已有管理器的数组（EffectManager、Gui、Stage 等），由那个系统每帧调用：

```cpp
g_AnmManager->ExecuteScript(&vm);   // 推进脚本/插值
g_AnmManager->Draw(&vm);            // 画到当前渲染目标
```

不同系统的更新/绘制顺序不同，不要自己另起一套循环；优先复用同目录现有的 VM 数组。
如果你只是改已有动画的数据，这一步通常不需要动。

## 3. 构建和组装

在仓库根目录：

```bash
# 首次/改源码
bash tools/build.sh

# 只改 assets，或 build 后再同步运行目录
bash tools/assemble.sh
```

本机常用的是 `build/compile.sh` 和 `build/assemble.sh`（仓库里被 gitignore 的辅助脚本）；正式命令以 `tools/` 为准。

运行目录是：

```text
build/run/
    th07.exe
    th07.data/
    assets/
    thbgm.dat
```

**只改仓库 `assets/` 而不 assemble，游戏看不到变化。**

## 4. 看日志确认加载

启动后看 `build/run/log.txt`：

```text
anm eff01: animation.json (1 entries)
anm myfx: animation.json (2 entries)
```

如果文件解析失败：

```text
アニメ myfx: unknown animation format
アニメ myfx: no modern entry in myfx
```

常见原因是 JSON 语法、`format`、entry id 或纹理路径。

## 5. 手工检查 JSON

至少跑一次标准 JSON 校验：

```bash
python -m json.tool assets/anm/myfx/animation.json > /dev/null
```

再检查结构：

```bash
python - <<'PY'
import json
from pathlib import Path
p = Path('assets/anm/myfx/animation.json')
data = json.loads(p.read_text())
assert data['format'] == 'th07-anm/1'
for i, e in enumerate(data['entries']):
    assert e['id'] == i, (i, e.get('id'))
    assert e['size'][0] > 0 and e['size'][1] > 0
    for c in e['clips']:
        for s in c['states']:
            ats = [ev['at'] for ev in s['events']]
            assert ats == sorted(ats), (c['slot'], ats)
print('ok', p, len(data['entries']), 'entries')
PY
```

这个脚本不是运行时校验器，只是把初学者最常犯的三个错误提前抓出来：format、entry id 连续、事件 at 升序。

运行时加载器还会检查：

- `entries` 存在且非空；
- `sprites` 是对象；
- `clips` 是数组；
- 每个 state 有 `events`；
- 未知属性/未知事件：未知属性会报错；未知事件会被跳过；
- 纹理加载失败会 Fatal。

## 6. 从旧的 Lua 数据重新生成

当前 `assets/anm/*/animation.json` 是从旧 Lua 数据生成的；原始 Lua 已归档到：

```text
.tools/anm_lua_source/<name>/animation.lua
```

这个归档在 `.tools/` 下，**不在 git 仓库里**；普通改动画不需要它，也不要在没有归档的机器上运行转换器。
仓库里提交的 `animation.json` 才是运行时唯一读取的源。

重新生成：

```bash
python tools/convert_anm.py
```

它会：

- 读取 `.tools/anm_lua_source/`；
- 写 `assets/anm/*/animation.json`；
- 覆盖所有同名生成文件。

注意：

- 如果你手改了某个生成文件，再运行转换器会覆盖你的修改；
- 手写新动画请用新目录，不要把新动画放进 `.tools/anm_lua_source`；
- 不要为了改一个效果去编辑转换器，除非你确实在改迁移逻辑。

## 7. 常见错误速查

| 错误/现象 | 原因 | 处理 |
| --- | --- | --- |
| `unknown animation format` | `format` 不是 `th07-anm/1` | 改回精确字符串 |
| `no entries` | 顶层缺 `entries` 或写了 `{}` | 加 entries 数组 |
| `no modern entry in <name>` | entry id 不连续/缺失 | 让 id 从 0 开始连续 |
| `state has no events` | state 缺 `events` | 至少给空数组或事件 |
| `unknown property ...` | `set`/`tween` 里属性名拼错 | 对照第 02 篇属性表 |
| 纹理加载失败 | `texture` 文件名/路径不对 | 确认 PNG 在 `assets/anm/<name>/` 下 |
| 精灵不出现 | sprite id 不存在/未 set sprite | 检查 `sprites` 和事件 |
| 位置偏了 | `anchor`/`pos`/`size`/sprite 矩形 | 先用整张图 sprite 验证 |
| 动画不动 | 事件 `at` 都在未来，clock 没到 | 检查 `at` 和 `until` |
| 动画一帧结束 | 忘记 `end` 或 `end` 太早 | 用 `exit_hide` 放在目标时长之后 |
| 改完没变化 | 没 assemble；或改的是 build/run 里的副本 | 改仓库 assets，再 assemble |
| JSON 报错 | 尾随逗号/注释/引号 | 用 `python -m json.tool` |
| 生成文件改动丢失 | 运行了 `convert_anm.py` | 手写动画放独立目录 |

## 8. 调试顺序建议

1. 先让**一张整图 sprite**动起来（排除矩形坐标问题）；
2. 再加 anchor/pos/scale（排除坐标问题）；
3. 再加 alpha/tween（排除时序问题）；
4. 最后加 clip/state/interrupt（排除 slot/状态问题）；
5. 每改一步看一次日志，不要一次改十个字段。

## 9. 和文档/源码的对应关系

| 想看什么 | 看哪里 |
| --- | --- |
| 加载器字段解析 | `src/script/AnmModern.cpp` 的 `ParseFile`/`ParseEvents` |
| 运行时事件推进 | `src/script/AnmModern.cpp` 的 `Run` |
| 属性写入 | `src/script/AnmModern.cpp` 的 `ApplySet`/`StartTween` |
| 加载/启动/中断 | `src/script/AnmManager.cpp` 的 `LoadAnms`/`ExecuteAnmIdx`/`ExecuteScript` |
| slot 和全局偏移 | `src/script/AnmIdx.hpp` |
| 设计背景/迁移记录 | [docs/12-anm-modern-plan.md](../../12-anm-modern-plan.md) |
