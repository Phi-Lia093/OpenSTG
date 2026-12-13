# 04 · 资源与数据管线

## 1. 三个数据源

游戏的数据来自三个彼此独立的来源，理解它们的边界是理解构建与运行的关键：

| 来源 | 内容 | 位置 | 是否提交进仓库 |
| --- | --- | --- | --- |
| **原版数据** | `.std`、`.sht`、`.ecl`、`.dat`、`.rpy`、`.jpg`、`.wav`、`.mid`、`.fmt`、`.ver`、`msg*.dat`、`end*.end` 等 | `.tools/th07.dat`（PBG4 归档）→ 解包成 `th07.data/` | 否（版权原因，`.gitignore` 全量忽略 `.tools/`） |
| **项目自有资产** | 转换后的动画（Lua + PNG）、ECL（Lua）、音频表/包、MIDI、soundfont | `assets/` | 是（除了被 `.gitignore` 挡掉的原始格式） |
| **流式音乐** | `thbgm.dat`（444 MB PCM 流） | `.tools/thbgm.dat` → 复制到可执行文件旁 | 否 |

运行期**游戏数据**的读取都经过 `AssetStore`，它按 **`assets/` 优先、`th07.data/` 兜底** 的顺序解析名字。因此一个文件只要出现在 `assets/`，就自动"接管"同名的原版文件，不需要改任何构建配置。（例外：`thbgm.dat` 由 `BgmStream` 直接打开；`score.dat`、回放、`th07.toml` 通过 `FileSystem` 的外部路径直接读写，不走资产商店。）

## 2. 原版归档与 thdat

- `th07.dat` 是 **PBG4** 归档（TH07 对应归档版本 7），约 23.8 MB。
- 解包工具是 thtk 的 `thdat`（由 `tools/build_thdat.sh` 从源码编译成 `.tools/thtk-bin/thdat.exe`）。
- `tools/build.sh` 在 `.tools/th07.archive/` 不存在时执行 `thdat -x 7 .tools/th07.dat`；之后 `assemble_run.sh` 每次从该目录重建 `build/run/th07.data/`。

解出来的文件名长这样：`data/ascii.anm`、`data/ecldata1.ecl`、`data/stage1.std`、`data/ply00a.sht`、`data/title/title00.jpg`、`data/msg1.dat`、`data/end00.end`、`th07_0100b.ver`、`thbgm.fmt` 等。原版代码用带 `data/` 前缀的名字寻址。

## 3. `assets/`：项目自有内容的覆盖层

`assets/` 只放"项目拥有或已经改造完成"的内容；仍然是原版二进制的文件留在 `th07.data/`。当前内容：

| 路径 | 内容 | 规模 |
| --- | --- | --- |
| `anm/` | 63 个动画目录，每个 `animation.lua` + `texture_N.png` | 161 文件、13.1 MB；101 个 entry、984 条脚本流、98 张纹理 |
| `ecl/` | `ecldata1..8.lua`（762 个子程序）+ `host.lua`（运行时 API） | 9 文件、1.1 MB |
| `audio/` | 20 个 MIDI、`MicrosoftGSWavetableSynth.sf2`、`se.pcm`、`se.toml`、`bgm.toml` | 24 文件、10.8 MB |
| `README.md` | 目录说明（部分内容已过时，见 [10](10-status.md)） | — |

### 3.1 覆盖模型

`AssetStore::Read(name)`（`src/data/AssetStore.cpp`）：

1. 若 exe 旁存在 `assets/`，先试 `assets/<name>`；
2. 再试 `th07.data/<name>`；
3. 都没有则失败（很多调用点会 `Fatal` 终止进程）。

`FileSystem::OpenFile` 还有一层兜底：完整路径找不到时，用**文件名部分**（basename）再查一次 `AssetStore`。这解决了"原版按 `data/ascii.anm` 寻址、转换后按 `anm/ascii/animation.lua` 存放"的差异——`AnmManager::LoadAnms("data/ascii.anm")` 实际读取的是 `assets/anm/ascii/animation.lua`。

两个已知的不一致：

- `AssetStore::Exists()` 与 `List()` **只看 `th07.data/`**，`assets/` 独有的文件对它们不可见（目前几乎没有调用者，但语义上是个坑）。
- `assets/` 里同名的**空文件**会阻止回退到 `th07.data/`（`Read` 先打开 `assets/` 版本，读取失败就直接返回 NULL，不再试第二个）。

### 3.2 构建期合并 vs 运行期覆盖

构建期还有一次物理合并（`assemble_run.sh`）：先从 `.tools/th07.archive` 复制全部内容到 `th07.data/`，再把 `assets/` 覆盖上去（跳过 `*.md`）；每次都 `rm -rf` 重建 `th07.data/`，因此不会有陈旧副本。另外把整个 `assets/`（含 md）也复制到 `build/run/assets/`。运行期 `AssetStore` 的 `assets/` 优先规则会再生效，是双保险。

## 4. 原版数据里哪些必须保留

即使完成了 ANM/ECL 的 Lua 化，以下原版数据仍然必需（`assets/` 没有替代）：

| 文件 | 用途 | 现状 |
| --- | --- | --- |
| `th07_0100b.ver` | 启动时加载（内容不校验，只要求存在） | 必需 |
| `data/*.std` | 每关背景/相机/对象脚本（第三套字节码，**未**替换） | 必需 |
| `data/*.sht` | 玩家机体的射击参数、hitbox、Bomb 数、PoC 线等 | 必需 |
| `data/ecldataN.ecl` | **关卡时间轴**（刷怪/对话/BGM/相机）仍是二进制并被解释 | 必需 |
| `data/msg*.dat` | 关卡对话脚本（Gui 内的消息 VM） | 必需 |
| `data/*.jpg` | 标题/选择/结局/成绩背景等 31 张图 | 必需，且**不能转 PNG**（见下） |
| `data/end*.end` | ED 文本脚本 | 必需 |
| `data/musiccmt.txt` | 音乐室曲名/评语 | 必需 |
| `data/demo/demorpy*.rpy` | 标题画面演示回放 | 可选（缺失只影响 attract demo） |
| `thbgm.fmt` | 已被 `assets/audio/bgm.toml` 取代 | 不再需要 |

### 4.1 一条硬约束：31 张 JPEG 必须保持 JPEG

旧文档明确记录：`data/end/*.jpg`、`title00.jpg`、`select00.jpg`、`phantasm.jpg`、`music.jpg`、`result.jpg`、`staff00.jpg`、`th07logo.jpg` 曾尝试转 PNG 并回退。原因：原版依赖这些图片的解码/采样细节，转码后会出现可见异常，机制未完全查清；而且 3.8 MB JPEG 转 PNG 后变成 12.2 MB。**不要把 JPEG 转 PNG。**

## 5. 动画资产格式（ANM）

`assets/anm/<name>/`：

```
animation.lua      描述 + 精灵表 + 每条脚本流（Lua 函数）
texture_0.png      每个 entry 一张纹理（部分 entry 纹理为 "@"，即无图）
texture_1.png
...
```

`animation.lua` 返回以 entry 号为键的表（`0` 起）：

```lua
return {
  [0] = {
    texture = "texture_0.png",
    width = 256, height = 256, format = 3,
    sprites = { { id = 0, rect = { 0, 0, 384, 448 } } },
    scripts = { { index = 0, offset = 0 } },      -- index 是游戏用的全局槽号
    labels  = { [0] = { 2, 5, 3, -1 } },          -- 中断标签表
    [0] = function(s) ... end,                     -- 第 0 条脚本流
    [1] = function(s) ... end,
  },
}
```

- 游戏**只读这些 Lua**；`AnmManager` 根据 `data/xxx.anm` 推导出 `anm/xxx/animation.lua` 再加载，二进制 `.anm` 不再被打开。
- `sprites[].rect` 是纹理像素矩形；`scripts[].index` 是原版全局脚本槽号（可负，用于把多条流紧挨着放置）；`scripts[].offset` 只用于和原格式对比、运行时不读。
- 纹理实际尺寸与 `width/height` 不一致时，加载器按"网格切图"换算（`cols = 实际宽 / width`），所以 PNG 可以与声明画布不同尺寸。
- 指令细节、Host API、已知缺口见 [05-脚本系统](05-scripting.md)。

## 6. 敌机脚本资产格式（ECL）

`assets/ecl/`：

- `host.lua`：ECL 脚本对象的运行时（`e:at`/`e:SUB_CALL`/`e:op`/元表转发）。
- `ecldataN.lua`：每关一个，返回以子程序号为键的表：

```lua
return {
  [1] = function(e)
    e:at(0)
    e:SET_ANM(0)
    e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
    e:SET_DEATH_ANM(768)
    ::J176::
    e:SPAWN_PARTICLES(20, 4, -1)
    e:at(3)
    e:DEC_JUMP(0, -24, {r = 10012})
    if e:took_jump() then
        e:setClock(0)
        goto J176
    end
    e:END()
  end,
}
```

- 规则是"**一条指令一行调用、顺序与二进制完全一致**"，不做控制流改写（旧方案把跳转改写成 `if/while` 已废弃）。
- 难度掩码：全难度直接 `e:NAME(...)`；受限难度用 `e:op(mask, 'NAME', ...)`。
- 寄存器引用写 `{r = N}`（读）/`{w = N}`（写）；浮点字面量写成十进制精确值。
- 子程序数：58/77/60/153/78/74/126/136，共 **762** 个，全部已转写。
- **注意**：敌机子程序是 Lua 了，但 `ecldataN.ecl` 仍被加载——关卡时间轴（`RunEclTimeline`）和子程序指针表还在用二进制。见 [05-脚本系统](05-scripting.md) 第 5 节。

## 7. 音频资产

| 文件 | 格式 | 生成方式 | 说明 |
| --- | --- | --- | --- |
| `assets/audio/se.pcm` | 裸 PCM：44.1 kHz、立体声、16-bit LE，无 WAV 头 | `tools/pack_sfx.py` | 6,410,640 B ≈ 36.34 s，30 个音效首尾相接 |
| `assets/audio/se.toml` | 30 个 `[[region]]` + 38 个 `[[sound]]` | 同上 | 游戏音效号 → 区域/音量（百分之一 dB）/优先级 |
| `assets/audio/bgm.toml` | `[archive]` + 20 个 `[[track]]`（id/offset/bytes/intro_bytes） | `tools/convert_bgm_fmt.py` 从 `thbgm.fmt` | `thbgm.dat` 的索引；`intro_bytes` 是循环点（前奏只播一次） |
| `assets/audio/midi/th07_*.mid` | SMF | 原版 MIDI（项目有意携带） | 20 个，`th07_13b.mid` 是第六面特殊曲 |
| `assets/audio/MicrosoftGSWavetableSynth.sf2` | SoundFont2 | 原版音源 | 3,291,930 B，构建期嵌入 exe，供 TinySoundFont 合成 MIDI |

`thbgm.dat` 不是 `assets/` 的一部分：它是 444.5 MB 的原始 PCM 流，运行期由 `BgmStream` 直接以偏移/长度流式读取（16 字节头 `"ZWAV"+version 1+0x700`，之后是连续的 16-bit 立体声 44.1 kHz 轨道，无逐轨头）。

## 8. 嵌入进可执行文件的内容

| 内容 | 机制 | 说明 |
| --- | --- | --- |
| `msgothic.ttc`（约 9 MB） | `tools/embed_binary.py` 生成 `th07_font.o`，符号 `th07_font`/`th07_font_end` | 运行期 `SDL_IOFromConstMem` 直接读镜像，不落盘；构建期找不到字体则失败；没有嵌入时回退到 exe 旁 `msgothic.ttc` |
| SoundFont（约 3.3 MB） | 同上，符号 `soundfont_data`/`soundfont_data_end` | 供 MIDI 合成 |
图标与版本资源已从构建中移除（旧的 MSVC `.rc` 分支和 `th07_icon.ico` 一并删除），所以 exe 没有自定义图标/版本页。

COFF 目标文件方案的好处：不依赖 Windows 资源 API，所有工具链都能链接，程序内部无需平台头文件。`embed_binary.py` 现在生成 **AMD64** 对象（`IMAGE_FILE_MACHINE_AMD64`，符号不带前导下划线，16 字节对齐）。

## 9. 运行时文件清单

必需（缺则无法启动/无法进关）：

```
th07.exe
th07.data/                 # 或 assets/ 提供同名文件；th07.data 目录必须存在且非空
  th07_0100b.ver
  data/…（.std/.sht/.ecl/msg*.dat/jpg/end…）
assets/                    # 转换后的 anm/ecl/audio；可合并进 th07.data，但独立目录优先
```

可选/特性相关：

| 文件 | 缺失后果 |
| --- | --- |
| `thbgm.dat` | 默认音乐模式自动降为 MIDI；存在但头损坏则启动失败 |
| `assets/audio/bgm.toml` | 流式音乐不可用 |
| `assets/audio/se.toml` + `se.pcm` | 无音效 |
| `assets/audio/midi/*.mid` | 该曲回退到流式/静音 |
| `score.dat` | 首次运行自动创建空档 |
| `replay/`、`snapshot/` | 按需创建 |
| `msgothic.ttc`（exe 旁） | 仅当构建时没有嵌入字体才需要 |
| `th07.toml` | 首次运行用默认值生成 |

程序**所有写操作都在 exe 所在目录**（`FileSystem::GetPrefPath` 实际等于 `GetBasePath`）：`log.txt`、`th07.toml`、`score.dat`、`replay/`、`snapshot/`。因此安装目录必须可写，且把游戏放在只读目录会启动失败（配置回写失败被判为致命）。

## 10. 一次性转换工具（不属于构建流程）

这些脚本只在"第一次从原版数据生成 `assets/`"时手工运行，正常构建**不调用**它们：

| 工具 | 输入 → 输出 | 现状 |
| --- | --- | --- |
| `tools/transcribe_stages.py` + `test/ecl_transcribe.py` + `test/ecl_to_lua_flow.py` | `th07.data/ecldataN.ecl` → `assets/ecl/ecldataN.lua` | 可用（ECL 读取器/发射器齐全），是现行 ECL 资产的来源 |
| `test/check_transcription.py` | 运行 headless 原版解释器与 Lua 转录，逐指令对比 | 说明性脚本，依赖已删除的 `.tools/headless/`、`test/vm/` |
| `tools/pack_sfx.py` | `th07.data/se_*.wav` → `se.pcm` + `se.toml` | 一次性，产物已提交 |
| `tools/convert_bgm_fmt.py` | `th07.data/thbgm.fmt` → `bgm.toml` | 一次性，产物已提交 |
| `tools/gen_ecl_names.py` | `src/script/EclManager.hpp` 的 `enum EclOpcode` → `EclOpcodeNames.{cpp,hpp}` | 代码生成，产物已提交且参与编译 |

结论：**仓库里的 `assets/` 只能当作既有源使用**；要重新生成它，需要恢复被删除的那批 ANM 转换脚本（或重写），ECL 部分则可以靠现存工具复现。

## 11. 名字与路径约定速查

| 游戏请求的名字 | 实际读取的路径 |
| --- | --- |
| `data/ascii.anm` | `assets/anm/ascii/animation.lua`（+ 同目录 PNG） |
| `data/ecldata1.ecl` | `th07.data/data/ecldata1.ecl`（二进制时间轴）；子程序来自 `assets/ecl/ecldata1.lua` |
| `data/text.anm` / `data/title01.anm` | `assets/anm/text/…`、`assets/anm/title01/…` |
| `audio/se.toml` / `audio/se.pcm` | `assets/audio/se.toml`、`assets/audio/se.pcm` |
| `audio/midi/th07_01.mid` | `assets/audio/midi/th07_01.mid` |
| `bgm/th07_01`（音乐 id） | 由 `BgmStream::Find` 归一化成 `th07_01` 后查 `bgm.toml` |
| 字节流文件（`.sht/.std/.ecl/…`） | `th07.data/…`（basename 兜底） |
