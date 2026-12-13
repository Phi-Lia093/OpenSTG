# 04 · 资源与数据管线

## 1. 三个数据源

游戏的数据来自三个彼此独立的来源，理解它们的边界是理解构建与运行的关键：

| 来源 | 内容 | 位置 | 是否提交进仓库 |
| --- | --- | --- | --- |
| **原版数据** | 归档里有 `.std`、`.sht`、`.ecl`、`.dat`、`.rpy`、`.jpg`、`.wav`、`.mid`、`.fmt`、`.ver`、`msg*.dat`、`end*.end` 等；运行期只保留还没被 `assets/` 替换的那部分 | `.tools/th07.dat`（PBG4 归档）→ 解包成 `th07.data/`，组装时裁剪 | 否（版权原因，`.gitignore` 全量忽略 `.tools/`） |
| **项目自有资产** | 转换后的动画（Lua + PNG）、ECL（Lua）、SHT（TOML）、demo 回放（TOML 文本）、音频表/包、MIDI、soundfont、音乐室评语副本 | `assets/` | 是（除了被 `.gitignore` 挡掉的原始格式） |
| **流式音乐** | `thbgm.dat`（444 MB PCM 流） | `.tools/thbgm.dat` → 复制到可执行文件旁 | 否 |

运行期**游戏数据**的读取都经过 `AssetStore`，它按 **`assets/` 优先、`th07.data/` 兜底** 的顺序解析名字。因此一个文件只要出现在 `assets/`，就自动"接管"同名的原版文件，不需要改任何构建配置。（例外：`thbgm.dat` 由 `BgmStream` 直接打开；`score.toml`、回放、`th07.toml` 通过 `FileSystem` 的外部路径直接读写，不走资产商店。）

## 2. 原版归档与 thdat

- `th07.dat` 是 **PBG4** 归档（TH07 对应归档版本 7），约 23.8 MB。
- 解包工具是 thtk 的 `thdat`（由 `tools/build_thdat.sh` 从源码编译成 `.tools/thtk-bin/thdat.exe`）。
- `tools/build.sh` 在 `.tools/th07.archive/` 不存在时执行 `thdat -x 7 .tools/th07.dat`；之后 `assemble_run.sh` 每次从该目录重建 `build/run/th07.data/`。

解出来的文件名长这样：`data/ascii.anm`、`data/ecldata1.ecl`、`data/stage1.std`、`data/ply00a.sht`、`data/title/title00.jpg`、`data/msg1.dat`、`data/end00.end`、`th07_0100b.ver`、`thbgm.fmt` 等。原版代码用带 `data/` 前缀的名字寻址。

## 3. `assets/`：项目自有内容的覆盖层

`assets/` 只放"项目拥有或已经改造完成"的内容；仍是原版二进制、且仍被游戏读取的文件留在 `th07.data/`（其余在组装时裁掉）。当前内容：

| 路径 | 内容 | 规模 |
| --- | --- | --- |
| `anm/` | 63 个动画目录：每个都有 `animation.json` + `texture_N.png` | 161 文件；101 个 entry、984 条脚本流、98 张纹理 |
| `std/` | 8 关的声明式舞台数据：`stage1.json` … `stage8.json`（对象/四边形/实例/相机脚本/BGM 路径；不含未使用的 header 名字） | 8 文件、约 220 KB |
| `msg/` | 8 份关卡对话：`msg1.json` … `msg8.json`（消息 → 指令/文本） | 8 文件、约 3.4 MB |
| `end/` | 10 份 ED/staff 脚本：`end00.json` … `staff00.json`（命令 + 文本行） | 10 文件、约 74 KB |
| `ecl/` | `ecldata1..8.lua`（762 个子程序 + 8 关的 timeline）+ `host.lua`（运行时 API） | 9 文件、1.32 MB |
| `sht/` | 12 份机体射击数据 `ply*.toml`（Power 等级、弹道、回调索引） | 12 文件、约 174 KB |
| `demo/` | 3 份 attract demo 回放，文本格式（`demorpyN.rpy`，内容 TOML） | 3 文件、约 78 KB |
| `image/` | 31 张全屏图（标题/选择/结局/成绩/音乐室），无 alpha 的 RGB PNG | 31 文件、约 12.0 MiB |
| `audio/` | 20 个 MIDI、`MicrosoftGSWavetableSynth.sf2`、`se.pcm`、`se.toml`、`bgm.toml` | 24 文件、10.8 MB |
| `musiccmt.txt` | 音乐室曲名/评语；目前仍是原版 Shift-JIS 字节（见下） | 6,515 B |
| `README.md` | 目录说明（部分内容已过时，见 [10](10-status.md)） | — |

### 3.1 覆盖模型

`AssetStore::Read(name)`（`src/data/AssetStore.cpp`）：

1. 若 exe 旁存在 `assets/`，先试 `assets/<name>`；
2. 再试 `th07.data/<name>`；
3. 都没有则失败（很多调用点会 `Fatal` 终止进程）。

`FileSystem::OpenFile` 还有一层兜底：完整路径找不到时，用**文件名部分**（basename）再查一次 `AssetStore`。ANM/STD 现在的转换资产按名字直接读取：`AnmManager::LoadAnms("data/ascii.anm")` 实际读取 `assets/anm/ascii/animation.json`，`Stage::LoadStageData("std/stage1.json")` 读取 `assets/std/stage1.json`。

两个已知的不一致：

- `AssetStore::Exists()` 与 `List()` **只看 `th07.data/`**，`assets/` 独有的文件对它们不可见（目前几乎没有调用者，但语义上是个坑）。
- `assets/` 里同名的**空文件**会阻止回退到 `th07.data/`（`Read` 先打开 `assets/` 版本，读取失败就直接返回 NULL，不再试第二个）。

### 3.2 构建期合并 vs 运行期覆盖

组装（`assemble_run.sh`）不再把 `assets/` 物理覆盖进 `th07.data/`：两份内容分开放，运行期 `AssetStore` 按"`assets/` 优先、`th07.data/` 兜底"解析。`th07.data/` 每次从 `.tools/th07.archive` 重建，然后**裁剪**掉已经被 `assets/` 取代的格式：

| 裁掉 | 原因 |
| --- | --- |
| `*.anm` | 动画已全部是 `assets/anm/<name>/animation.json` + PNG |
| `*.std` | 舞台数据在 `assets/std/stageN.json` |
| `msg*.dat` | 关卡对话在 `assets/msg/msgN.json` |
| `*.end` | ED/staff 脚本在 `assets/end/<name>.json` |
| `ecldata*.ecl` | 子程序与时间轴都在 `assets/ecl/ecldataN.lua` |
| `*.sht` | 机体射击数据在 `assets/sht/<name>.toml` |
| `demorpy*.rpy` | attract demo 在 `assets/demo/demorpyN.rpy`（文本回放） |
| `*.jpg` | 全屏图在 `assets/image/<name>.png`（RGB PNG，逐像素无损） |
| `thbgm.fmt` | 曲目表在 `assets/audio/bgm.toml` |
| `se_*.wav` | 音效打包在 `assets/audio/se.pcm` + `se.toml` |
| `*.mid` | 原版 MIDI 曲目在 `assets/audio/midi/`（项目有意携带的副本） |
| `musiccmt.txt` | 已逐字节复制到 `assets/musiccmt.txt`（暂不转码） |
| `*.ver` | 版本文件不再被读取；`LoadGameData` 只检查资产目录能否打开 |

裁剪后 `th07.data/` 是**空目录**；`assets/` 单独放在 exe 旁。`AssetStore::Open` 已允许数据目录为空（只要 `assets/` 存在）。

## 4. 原版数据里哪些必须保留

以下原版数据仍需关注；已由 `assets/` 替代的会标出来：

| 文件 | 用途 | 现状 |
| --- | --- | --- |
| `th07_0100b.ver` | 内容从未被校验；本轮确认无用途 | **已移除**（不再加载，组装时裁剪） |
| `data/*.std` | 每关背景/相机/对象脚本 | **已转 JSON**：`assets/std/stageN.json`（运行时由 `StdModern` 装载） |
| `data/*.sht` | 玩家机体的射击参数、hitbox、Bomb 数、PoC 线等 | **已转 TOML**：`assets/sht/<name>.toml` |
| `data/ecldataN.ecl` | 子程序与时间轴都已转写进 `assets/ecl/` | **不再需要**（组装时裁剪） |
| `data/msg*.dat` | 关卡对话脚本（Gui 内的消息 VM） | **已转 JSON**：`assets/msg/msgN.json`（由 `MsgModern` 装载） |
| `data/*.jpg` | 标题/选择/结局/成绩背景等 31 张图 | **已转 PNG**：`assets/image/<name>.png`（见下） |
| `data/end*.end` | ED/staff 文本脚本 | **已转 JSON**：`assets/end/<name>.json`（由 `EndModern` 装载） |
| `data/musiccmt.txt` | 音乐室曲名/评语 | 复制到 `assets/musiccmt.txt`，仍是 Shift-JIS（见 §4.2） |
| `data/demo/demorpy*.rpy` | 标题画面演示回放 | **已转文本**：`assets/demo/demorpyN.rpy` |
| `thbgm.fmt` | 已被 `assets/audio/bgm.toml` 取代 | 不再需要 |

### 4.1 31 张全屏图：JPEG → RGB PNG

这些图不是 ANM 精灵，而是通过 `AnmManager::LoadSurface` 加载的整张 surface，所以放在独立的 `assets/image/<basename>.png`（保留原 `data/.../*.jpg` 逻辑路径，由 `LoadSurface` 改写成 PNG 路径）。

转换是**逐像素无损**的：用 SDL_image 自带的 stb 解码器解出 JPEG 的 RGB 像素，再写成无 alpha 的 RGB PNG。`LoadSurface` 最终无论源格式都会 `SDL_ConvertSurface(..., SDL_PIXELFORMAT_RGBA32)`，因此 PNG 与 JPEG 在纹理上传前是同一组 RGB + alpha=255。已用同一版 stb 解码器对 31 对文件做哈希比对，全部相等；`.end` 脚本里的 `data/end/*.jpg` 字符串也由同一映射处理，不需要改 `.end`。

体积：3.8 MB JPEG → 约 **12.0 MiB** RGB PNG。旧文档说"PNG 会出现可见异常"是早期转换未保留原始解码/alpha 的结果；本轮的逐像素校验覆盖了这一点，但**仍建议在允许运行游戏后做一次全屏画面目视确认**。

### 4.2 音乐室评语：暂存 Shift-JIS

`musiccmt.txt` 已逐字节复制到 `assets/musiccmt.txt`（哈希与归档一致），`th07.data/` 中裁剪。之所以不直接转 UTF-8：`MusicRoom.cpp` 的解析器把每行原样拷进 `TrackDescriptor` 的固定 `char[66]` 缓冲，而评语最长一行在 UTF-8 下约 96 字节（SJIS 约 64），转换会越界。要么扩大缓冲并给解析器加边界，要么等 i18n 重写文本层；在那之前保留原字节，运行时仍走原有的 Shift-JIS 读取/渲染路径。

## 5. 动画资产格式（ANM）

`assets/anm/<name>/`：

```
animation.json     声明式 entry + 精灵表 + clip/state/event
texture_0.png      每个 entry 一张纹理（部分 entry 纹理为 "@"，即无图）
texture_1.png
...
```

`animation.json` 的 entry、sprite、clip、state、event 和所有属性的完整说明见
[dev/anm/02-format-reference.md](dev/anm/02-format-reference.md)；从零写法见
[dev/anm/01-getting-started.md](dev/anm/01-getting-started.md)。

- 游戏**只读这些 JSON**；`AnmManager` 根据 `data/xxx.anm` 推导出 `anm/xxx/animation.json` 再加载，二进制 `.anm` 不再被打开。
- `sprites` 的矩形是纹理像素坐标；clip 的 `slot` 是原版全局脚本槽号；`clips` 数组位置就是 stream index。
- 纹理实际尺寸与 `size` 不一致时，加载器按"网格切图"换算（`cols = 实际宽 / size[0]`），所以 PNG 可以与声明画布不同尺寸。
- 旧 Lua 执行路径已删除；原始 `animation.lua` 只归档在本机 `.tools/anm_lua_source/`，用于 `tools/convert_anm.py`。

## 6. 敌机脚本资产格式（ECL）

`assets/ecl/`：

- `host.lua`：ECL 脚本对象的运行时（`e:at`/`e:SUB_CALL`/`e:op`/元表转发）。
- `ecldataN.lua`：每关一个，返回一个 stage 表，既有子程序（数字键）也有时间轴（`timelines`）：

```lua
local stage = {
  timelines = {
    {
      { 600, 3, 2, 1135017984, -1048576000, 0, 10, -1, 500 },
      --  ^time ^arg0 ^opcode ^参数 0..5（原始 32 位字，浮点参数是位模式）
    },
  },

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
return stage
```

- 规则是"**一条指令一行调用、顺序与二进制完全一致**"，不做控制流改写（旧方案把跳转改写成 `if/while` 已废弃）。
- 难度掩码：全难度直接 `e:NAME(...)`；受限难度用 `e:op(mask, 'NAME', ...)`。
- 寄存器引用写 `{r = N}`（读）/`{w = N}`（写）；浮点字面量写成十进制精确值。
- 子程序数：58/77/60/153/78/74/126/136，共 **762** 个，全部已转写。
- **timeline**：二进制记录是 8/16/32 字节的可变长度；生成器只写实际存在的参数，运行期补 0 并统一成 0x20 字节记录。二进制末尾的 `time < 0` 哨兵不写进 Lua，由 `EclScript::LoadStage` 解码后补上。8 关的 timeline 数量为 2/3/2/2/2/2/2/2，共 2494 条记录。
- 运行期不再打开 `.ecl`；`EclManager::LoadStage` 读取 Lua，`RunEclTimeline` 只遍历解码后的数组。细节见 [05-脚本系统](05-scripting.md) 第 3.3 节。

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
th07.data/                 # 目录必须存在；当前为空（所有原版二进制/文本已被 assets 取代）
assets/                    # 转换后的 anm/std/msg/end/ecl/sht/demo/image/audio + musiccmt.txt（267 个文件）
```

可选/特性相关：

| 文件 | 缺失后果 |
| --- | --- |
| `thbgm.dat` | 默认音乐模式自动降为 MIDI；存在但头损坏则启动失败 |
| `assets/audio/bgm.toml` | 流式音乐不可用 |
| `assets/audio/se.toml` + `se.pcm` | 无音效 |
| `assets/audio/midi/*.mid` | 该曲回退到流式/静音 |
| `score.toml` | 首次运行自动创建空档 |
| `replay/`、`snapshot/` | 按需创建 |
| `msgothic.ttc`（exe 旁） | 仅当构建时没有嵌入字体才需要 |
| `th07.toml` | 首次运行用默认值生成 |

程序**所有写操作都在 exe 所在目录**（`FileSystem::GetPrefPath` 实际等于 `GetBasePath`）：`log.txt`、`th07.toml`、`score.toml`、`replay/*.rpy`（文本）、`snapshot/`。因此安装目录必须可写，且把游戏放在只读目录会启动失败（配置回写失败被判为致命）。

## 10. 一次性转换工具（不属于构建流程）

这些脚本只在"第一次从原版数据生成 `assets/`"时手工运行，正常构建**不调用**它们：

| 工具 | 输入 → 输出 | 现状 |
| --- | --- | --- |
| `tools/transcribe_stages.py` + `test/ecl_transcribe.py` + `test/ecl_to_lua_flow.py` | `.tools/th07.archive/ecldataN.ecl` → `assets/ecl/ecldataN.lua`（子程序 + timeline） | 可用（ECL 读取器/发射器齐全），是现行 ECL 资产的来源 |
| `tools/convert_sht.py` | `.tools/th07.archive/*.sht` → `assets/sht/*.toml` | 一次性，产物已提交；12 个文件、9 个等级/文件 |
| `tools/convert_demos.py` | `.tools/th07.archive/demorpy*.rpy` → `assets/demo/demorpyN.rpy`（文本回放） | 一次性，产物已提交 |
| `tools/convert_std.py` | `.tools/th07.archive/stageN.std` → `assets/std/stageN.json`（对象/四边形/实例/脚本） | 一次性，产物已提交；8 关 |
| `tools/convert_msg.py` | `.tools/th07.archive/msgN.dat` → `assets/msg/msgN.json`（消息/指令/文本） | 一次性，产物已提交；8 文件 |
| `tools/convert_end.py` | `.tools/th07.archive/*.end` → `assets/end/<name>.json`（命令/文本行） | 一次性，产物已提交；10 文件 |
| 全屏图（无脚本） | `.tools/th07.archive/*.jpg` → `assets/image/*.png`：用 SDL_image 自带的 stb 解码成 RGB，再写无 alpha 的 PNG | 一次性，产物已提交；31 对文件逐像素哈希校验 |
| `test/check_transcription.py` | 运行 headless 原版解释器与 Lua 转录，逐指令对比 | 说明性脚本，依赖已删除的 `.tools/headless/`、`test/vm/` |
| `tools/pack_sfx.py` | `th07.data/se_*.wav` → `se.pcm` + `se.toml` | 一次性，产物已提交 |
| `tools/convert_bgm_fmt.py` | `th07.data/thbgm.fmt` → `bgm.toml` | 一次性，产物已提交 |
| `tools/gen_ecl_names.py` | `src/script/EclManager.hpp` 的 `enum EclOpcode` → `EclOpcodeNames.{cpp,hpp}` | 代码生成，产物已提交且参与编译 |

结论：**仓库里的 `assets/` 只能当作既有源使用**；ANM 转换源在 `.tools/anm_lua_source/`，STD 转换源是 `.tools/th07.archive/*.std`，ECL/SHT/DEMO 也各有对应工具。

## 11. 名字与路径约定速查

| 游戏请求的名字 | 实际读取的路径 |
| --- | --- |
| `data/ascii.anm` | `assets/anm/ascii/animation.json`（+ 同目录 PNG） |
| `data/msg1.dat` | `assets/msg/msg1.json`（`MsgModern` 重建 legacy 消息布局） |
| `data/end00.end` / `data/staff00.end` | `assets/end/end00.json` / `staff00.json`（`EndModern` 重建命令流） |
| `data/ecldata1.ecl` | 不再读取；子程序与时间轴都在 `assets/ecl/ecldata1.lua` |
| `data/ply00a.sht` | `assets/sht/ply00a.toml`（`ShtData::LoadShtData` 把扩展名换成 `.toml`、前缀换成 `sht/`） |
| `data/musiccmt.txt` | `assets/musiccmt.txt`（basename 兜底；内容仍 SJIS） |
| `data/title/title00.jpg`、`data/end/end00.jpg` 等 | `assets/image/<basename>.png`（`AnmManager::LoadSurface` 把 `.jpg/.jpeg` 改写成 `image/<basename>.png`；`.end` 里的路径也走这里） |
| `data/text.anm` / `data/title01.anm` | `assets/anm/text/…`、`assets/anm/title01/…` |
| `audio/se.toml` / `audio/se.pcm` | `assets/audio/se.toml`、`assets/audio/se.pcm` |
| `audio/midi/th07_01.mid` | `assets/audio/midi/th07_01.mid` |
| `bgm/th07_01`（音乐 id） | 由 `BgmStream::Find` 归一化成 `th07_01` 后查 `bgm.toml` |
| `std/stageN.json` | `assets/std/stageN.json`（`StdModern` 读取；原 `.std` 不再进入运行数据） |
