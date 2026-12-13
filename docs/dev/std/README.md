# STD 舞台数据

STD 是每关的**舞台几何 + 相机/雾/背景脚本**，和 ANM 无关，但现代化思路相同：

- 源数据从二进制 `.std` 改成 `assets/std/stageN.json`；
- 运行时不再打开 `.std`；
- 加载器把 JSON 重新组织成 Stage 渲染器需要的结构，渲染/相机逻辑本身保留在 `src/game/Stage.cpp`。

## 1. 文件位置

```text
assets/std/
    stage1.json
    ...
    stage8.json
```

游戏里的逻辑路径是 `std/stage1.json`（`g_StageFiles`），加载器 `src/game/StdModern.cpp` 负责读它。
归档里的 `data/stage1.std` 只作为转换输入，不再进入 `build/run/th07.data/`。

## 2. JSON 结构

```json
{
  "format": "th07-std/1",
  "bgm": [
    { "path": "bgm/th07_02.mid" },
    { "path": "bgm/th07_03.mid" },
    { "path": " " },
    { "path": " " }
  ],
  "objects": [
    {
      "id": 0,
      "z_level": 0,
      "flags": 0,
      "pos": [-320, -128, -12],
      "size": [768, 384, 0],
      "quads": [
        {
          "type": 0,
          "anm_script": 0,
          "pos": [-64, 0, -12],
          "size": [512, 256]
        }
      ]
    }
  ],
  "instances": [
    { "object": 0, "field": 256, "pos": [-192, 6600, 0] }
  ],
  "script": [
    { "frame": 0, "op": "camera_up", "args": [0, 1, 0] },
    { "frame": 0, "op": "camera_fov", "args": [0.5236] },
    { "frame": 690, "op": "camera_pos_interp", "args": [100, 4] },
    { "frame": 690, "op": "camera_pos", "args": [0, 218, -400] }
  ]
}
```

### 2.1 `objects` / `quads`

- `objects` 是舞台对象，数组顺序对应原 `objectsCount`；
- 每个对象有 `id`、`z_level`、`flags`、`pos`、`size`；
- `quads` 是对象上的四边形，`type` 目前原数据都是 0；
- `anm_script` 是背景 ANM 的 slot，运行时会加 `ANM_OFFSET_STAGE_BG` 启动；
- `pos`/`size` 是相机空间的三维坐标/尺寸。

### 2.2 `instances`

实例是对象在舞台上的重复放置：

- `object` 指向 `objects` 的数组下标；
- `field` 原样保留（不同 z 层/排序用）；
- `pos` 是实例的世界坐标偏移；
- 数组顺序必须保留；运行时会逐实例绘制。

### 2.3 `bgm`

```json
"bgm": [
  { "path": "bgm/th07_02.mid" },
  { "path": "bgm/th07_03.mid" },
  { "path": " " },
  { "path": " " }
]
```

只有 `path` 会被使用：`GameManager` 用它预载道中/Boss BGM，GUI 音乐回调用它切歌。
原 header 里的 `stageName`/`bgmNames` 是未使用的遗留字符串，JSON 不再保留它们；
不要根据这些名字判断实际曲目。

### 2.4 `script`

`script` 是舞台脚本，每项：

```json
{ "frame": 690, "op": "camera_pos", "args": [0, 218, -400] }
```

- `frame`：舞台 clock；
- `op`：事件名（见下表）；
- `args`：按 op 类型的参数；运行时按原 `StdRawInstr` 的参数布局填回。

常用 op：

| op | args | 作用 |
| --- | --- | --- |
| `camera_pos_key` | `[x,y,z]` | 相机位置关键帧（同时作为插值起点） |
| `camera_pos` | `[x,y,z]` | 设置相机位置目标 |
| `camera_pos_interp` | `[duration,ease]` | 相机位置插值 |
| `camera_look_at` / `camera_up` | `[x,y,z]` | 相机朝向/上方向 |
| `camera_fov` | `[fov]` | 设置 FOV |
| `fog` | `[color,near,far]` | 设置雾颜色/范围 |
| `fog_interp` | `[duration]` | 雾插值 |
| `color` | `[argb]` | 设置全屏颜色 |
| `halt` | `[]` | 舞台脚本暂停 |
| `jump` | `[instructionIndex,frame]` | 跳到脚本指令下标并设时间 |
| `bg_script1` / `bg_script2` | `[anmScript]` | 启动两层背景 ANM |
| `camera_*_interp_start/end/tan_*` | `[x,y,z]` | 贝塞尔/三次插值控制点 |
| `camera_*_interp_bezier` | `[duration]` | 三次插值 |
| `unknown_31` | `[arg]` | 原数据中存在、解释器不处理的保留 opcode（保留以维持指令下标） |

`camera_pos_interp` 等插值的 `ease` 是 `StageEaseMode` 数字（见 `Stage.hpp`）。
完整 op 表和参数类型在 `tools/convert_std.py` 的 `OPS` 表；加载器不允许未知 op 名。

### 2.5 关于原版 header 的 `stageName` / `bgmNames`

原版 `.std` header 还带 `stageName` / `bgmNames` 字段，但**当前游戏代码没有任何地方读取它们**。
这些字段里是开发期遗留的占位字符串（例如 stage1 的 `いろいろ`、stage5–8 反复出现的
`幽明、処を分かつ調べ`、TH06 的 `上海紅茶館 ～ Chinese Tea`），并不是实际关卡名/曲名。
因此 JSON **不带这两个字段**，只保留真正被使用的 `bgm[].path`。

真正被读取的是 `bgmPaths`：`GameManager.cpp` 用它加载道中/Boss BGM，`Gui.cpp` 用它切歌。
加载器会把 JSON 的 `bgm[].path` 写回 header 的 `bgmPaths`；`stageName`/`bgmNames` 保持空。

## 3. 运行时怎么用

`Stage::LoadStageData`：

```cpp
StdModern::Load(stdPath, &data, &size, error);
this->stdData = (StdRawHeader *)data;
// 后续沿用原有 objects/quads/instances/script 指针布局
```

`StdModern` 会重建原来的内存布局，因此：

- `Stage` 的对象遍历、实例绘制、脚本解释不需要重写；
- `Stage` 的 `stdData` 仍按原方式释放；
- 二进制 `.std` 完全不读。

这不是“把 JSON 直接塞进 Stage 渲染器”，而是**用 JSON 作为唯一源，加载期生成运行期兼容结构**。以后如果重写 Stage 渲染器，可以再把这些结构换成更现代的 `std::vector`。

## 4. 重新生成

源在 `.tools/th07.archive/stageN.std`：

```bash
python tools/convert_std.py
```

会生成 `assets/std/stage1.json` … `stage8.json`。
转换器会检查：

- 32 个 opcode 全部认识；
- quad 的 `byteSize` 为 28；
- header 的 quad count 与实际一致；
- object offset/instance/script 都能完整读取。

一般不需要手写 STD；要改相机/雾/背景时机，改 JSON 的 `script` 数组即可，但必须保持 `frame` 递增（脚本解释按顺序）。

## 5. 验证

无头字段比对（转换器生成后）：

- objects：`id/z_level/flags/pos/size` 与全部 quad 的 `type/anm_script/pos/size`；
- instances：`object/field/pos` 和数量；
- script：`frame`、opcode、按 op 类型解释后的参数。

当前 8 关全部一致（objects/quads/instances/script 以及 `bgmPaths`）。运行目录里：

- `build/run/th07.data/` 不再有 `*.std`；
- `build/run/assets/std/` 有 8 个 `stageN.json`；
- exe 不再有 `stageN.std` 路径（只有 `std/stageN.json`）。
