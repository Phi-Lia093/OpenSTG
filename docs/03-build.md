# 03 · 构建系统与依赖

本文回答：**要什么才能构建**、**怎么构建**、**已经验证到什么程度**。

> 2026-12 更新：构建目标已从 i686/MinGW32 切换为 **x86-64 / MSYS2 UCRT64**，同时清理了 CMakeLists（移除 MSVC、i686、图标/RC 分支）和 `tools/` 中的过时脚本。本轮已在本机完成构建与无头验证（见 §6）。

## 1. 单一工具链

```
MSYS2 UCRT64 (x86-64) + GCC 16.2 + 原生 CMake 4.5.1 + Ninja 1.13.2
        │
        ├─ SDL3                      ← MSYS2 包（静态库 /ucrt64/lib/libSDL3.a）
        ├─ SDL3_image 3.4.10         ← 源码构建（仅 PNG/JPG，stb 解码）
        ├─ SDL3_ttf 3.2.2            ← 源码构建（内置 FreeType，无 HarfBuzz）
        ├─ Lua 5.4.7                 ← 源码构建
        └─ thtk (thdat)              ← 源码构建（只解 th07.dat）
```

链接结果是**单文件 exe**：不依赖 SDL3.dll、libstdc++-6.dll、libwinpthread-1.dll 或 libfreetype 等第三方 DLL；只依赖 Windows 系统 DLL（含系统自带的 UCRT `api-ms-win-crt-*`）。图标/版本资源已从构建中移除（CMake 不再生成 `.rc`、仓库不再带 `.ico`）。

## 2. 依赖清单

### 2.1 MSYS2 包（UCRT64）

```bash
pacman -S --needed \
  mingw-w64-ucrt-x86_64-gcc \
  mingw-w64-ucrt-x86_64-sdl3 \
  mingw-w64-ucrt-x86_64-cmake \
  mingw-w64-ucrt-x86_64-ninja
```

| 包 | 本机版本 | 用途 |
| --- | --- | --- |
| `mingw-w64-ucrt-x86_64-gcc` | 16.2.0 | 编译器 + binutils/ar |
| `mingw-w64-ucrt-x86_64-sdl3` | 3.4.22 | **唯一直接使用的 SDL3**：静态库与头文件 |
| `mingw-w64-ucrt-x86_64-cmake` | 4.5.1 | **必须是原生 UCRT64 CMake**，见 §5 |
| `mingw-w64-ucrt-x86_64-ninja` | 1.13.2 | 构建 |

> SDL3_image / SDL3_ttf / FreeType 的 MSYS2 包虽然也在本机安装了，但**不使用**：它们的静态库 CMake 接口会拉入每一种图片格式和 HarfBuzz，最终要么缺包、要么把一批 DLL 带进安装目录。游戏需要的是 PNG+JPG 和"无塑形"的单行文本，因此这两项从源码构建成最小静态库。

### 2.2 源码依赖（`tools/fetch_sources.sh` 拉到 `.tools/src/`）

| 依赖 | 标签 | 产物 |
| --- | --- | --- |
| SDL_image | `release-3.4.10` | `.tools/static/lib/libSDL3_image.a` |
| SDL_ttf | `release-3.2.2` | `.tools/static/lib/libSDL3_ttf.a` |
| FreeType（SDL fork） | `VER-2-13-2-SDL`（clone 进 `SDL_ttf/external/freetype`） | `.tools/static/lib/libfreetype.a` |
| Lua | `v5.4.7` | `.tools/static/lib/liblua54.a` + `include/lua/` |
| thtk | `master`（本机 `917a3d3`） | `.tools/thtk-bin/thdat.exe` |

获取方式：默认 SSH（`~/.ssh/id_ed25519`，本机在 `C:\msys64\home\PhiLia093\.ssh\`），失败自动回退 HTTPS；也可用 `TH07_SSH_KEY` 指定私钥。

### 2.3 其它

| 项 | 要求 | 本机 |
| --- | --- | --- |
| 原生 Windows Python | 构建期 `embed_binary.py`（生成字体/soundfont 对象） | ✅ DSH 内置 3.12.14，`build.sh` 自动找到；也可 `TH07_PYTHON` 指定 |
| 字体 | `.tools/msgothic.ttc` 或 `C:/Windows/Fonts/msgothic.ttc` | ✅ 系统字体 8,990,160 B |
| 原版数据 | `.tools/th07.dat` | ✅ 23,829,135 B（PBG4） |
| 流式音乐 | `.tools/thbgm.dat`（运行期） | ✅ 444,516,656 B |
| git + openssh | `fetch_sources.sh` | ✅ MSYS2 自带，SSH key 可用 |

## 3. 从零构建

在 MSYS2 **UCRT64** 环境（`C:\msys64\ucrt64.exe`）或任意 shell 里执行（脚本自己把 `/ucrt64/bin` 放到 `PATH` 最前）：

```bash
# 1) 工具链与系统库
pacman -S --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-sdl3 \
                   mingw-w64-ucrt-x86_64-cmake mingw-w64-ucrt-x86_64-ninja

# 2) 第三方源码（SSH；无 key 自动走 HTTPS）
bash tools/fetch_sources.sh

# 3) 构建静态依赖 + 游戏 + 解包数据 + 组装运行目录
bash tools/build.sh --deps

# 4) 运行
./build/run/th07.exe
```

`tools/build.sh` 参数：

| 参数 | 作用 |
| --- | --- |
| 无 | 只构建游戏（依赖已就绪时用） |
| `--deps` | 依次执行 `build_sdl_extras.sh` → `build_lua.sh` → `build_thdat.sh`，再构建游戏 |
| `--clean` | 在依赖预检之后、CMake 配置之前删除 `build/x64/` |

脚本内部顺序：

1. `PATH=/ucrt64/bin:/usr/bin`，定位原生 Python（`TH07_PYTHON` 优先，否则 DSH 内置 → `C:\Program Files\Python313/312/311`）。
2. 检查 `cmake/ninja/gcc/g++` 与 `/ucrt64/lib/libSDL3.a`。
3. `--deps`：
   - `build_sdl_extras.sh`：用原生 CMake + Ninja 构建 SDL_image、SDL_ttf（内置 FreeType）并安装到 `.tools/static/`；FreeType 若未被 SDL_ttf 安装，则从构建树复制 `libfreetype.a` 过去。
   - `build_lua.sh`：直接编译 Lua 5.4.7 的 `*.c`（排除 `lua.c/luac.c/onelua.c`），`ar rcs liblua54.a`，头文件进 `include/lua/`。
   - `build_thdat.sh`：用 `tools/thtk_config.h` + `tools/thtk_mingw_compat.h` 直接编译 thtk 的 `thdat`，输出 `.tools/thtk-bin/thdat.exe`。
4. 预检 `.tools/static/lib/{libSDL3_image.a,libSDL3_ttf.a,libfreetype.a,liblua54.a}` 与 `thdat.exe`。
5. CMake 配置（显式指定 UCRT64 编译器与 `/ucrt64` 前缀）：
   ```
   cmake -S . -B build/x64 -G Ninja -DCMAKE_BUILD_TYPE=Release \
         -DCMAKE_C_COMPILER=/ucrt64/bin/gcc.exe \
         -DCMAKE_CXX_COMPILER=/ucrt64/bin/g++.exe \
         -DCMAKE_PREFIX_PATH=/ucrt64 \
         -DPython3_EXECUTABLE=<原生python>
   ```
6. 构建：生成 `build/x64/generated/{soundfont.o,th07_font.o}`（**AMD64 COFF**，`.rdata`，符号 `soundfont_data`/`th07_font` 及 `_end`），编译 53 个源文件，链接 `build/x64/th07.exe`。
7. 解包：`.tools/th07.archive/` 不存在时执行 `thdat -x 7 .tools/th07.dat`。
8. `tools/assemble_run.sh build/x64/th07.exe` 组装 `build/run/`：从归档重建 `th07.data/`，裁掉已被 `assets/` 取代的原版格式（`.anm`/`*.std`/`msg*.dat`/`*.end`/`ecldata*.ecl`/`*.sht`/`demorpy*.rpy`/`*.jpg`/`thbgm.fmt`/`se_*.wav`/`*.mid`/`musiccmt.txt`/`*.ver`），再把 `assets/` 放到 exe 旁。

## 4. 产物与运行目录

```
build/x64/th07.exe          # 中间产物（约 23 MB）
build/run/                  # 可运行目录（自包含）
  th07.exe                  # 静态链接的最终程序
  th07.data/                # 目录仍存在，但当前为空（所有原版数据都已被 assets 取代）
assets/                   # 运行目录只保留 267 文件（ANM 原 Lua 源归档在本机 .tools/）
  thbgm.dat                 # 444 MB 流式音乐（原样复制）
  th07.toml                 # 首次运行生成
log.txt / score.toml / replay/ / snapshot/  # 运行时生成
```

运行：`cd build/run && ./th07.exe`。程序用 `SDL_GetBasePath()` 定位数据，**exe 必须与数据同目录**。

> 工作约束（见 [docs/.CLAUDE.MD](.CLAUDE.MD)）：本仓库的验证**不启动游戏窗口**。构建验证只做到编译、无头 Lua/数据校验和静态路径检查；不使用"跑一局/录回放"作为基线。

## 5. CMake 要点（与旧版的差异）

- **只有一条路径**：`if(MSVC)`、i686 分支、`enable_language(RC)`、图标/版本资源、`TH07_EXTRA_SOURCES` 诊断构建全部移除。
- **链接**：
  ```cmake
  target_link_libraries(th07 PRIVATE
      .tools/static/lib/libSDL3_ttf.a
      .tools/static/lib/libSDL3_image.a
      .tools/static/lib/libfreetype.a
      .tools/static/lib/liblua54.a
      SDL3::SDL3-static      # find_package(SDL3 CONFIG)
      opengl32)
  target_link_options(th07 PRIVATE -static -static-libgcc -static-libstdc++)
  set_target_properties(th07 PROPERTIES WIN32_EXECUTABLE TRUE)
  ```
  静态库顺序有依赖：SDL3_ttf 在 FreeType 之前；`SDL3::SDL3-static` 的 CMake 接口自动补 `winmm/setupapi/dinput8/...` 等系统库。
- **`opengl32` 必须显式链接**：`GL.hpp` 使用的是 `<GL/gl.h>` 的 1.1 声明（dllimport），不链接会出现 `__imp_gl*` 未定义（本轮实际踩到）。
- **嵌入对象是 AMD64 COFF**：`embed_binary.py` 已改为 `IMAGE_FILE_MACHINE_AMD64`，符号不再带前导下划线（x86-64 约定），section 16 字节对齐。
- **Python 路径修正**保留：MSYS2 可能给 CMake 一个 `/usr/bin/python3.exe` 的 POSIX 路径，Ninja 经 `cmd.exe` 解析不了，用 `cygpath -w` 转原生路径。
- **原生 CMake 是硬要求**：如果误用 MSYS2 的 `/usr/bin/cmake`，它的 `CMAKE_SYSTEM_NAME=MSYS`，`WIN32` 为假，FreeType 会去编译 `builds/unix/ftsystem.c` 并因缺 `sys/mman.h` 失败。用 `/ucrt64/bin/cmake.exe` 时 `CMAKE_SYSTEM_NAME=Windows`，FreeType 走 `builds/windows/ftsystem.c`。`build.sh` 的 `PATH=/ucrt64/bin:...` 已保证优先用原生 CMake。

## 6. 本机验证记录（2026-12）

| 步骤 | 结果 |
| --- | --- |
| `tools/fetch_sources.sh` | ✅ 5 个源码树就位（SDL_image/SDL_ttf+FreeType/lua/thtk） |
| `tools/build_sdl_extras.sh` | ✅ `libSDL3_image.a`（194 KB）、`libSDL3_ttf.a`（1.2 MB）、`libfreetype.a`（1.0 MB） |
| `tools/build_lua.sh` | ✅ `liblua54.a`（374 KB，33 个对象） |
| `tools/build_thdat.sh` | ✅ `thdat.exe`（369 KB），`thdat -l 7 th07.dat` 正常列出归档 |
| `tools/build.sh` | ✅ 53 个源文件编译（仅 `ResultScreen.cpp` 的 multichar 警告），链接成功，`th07.exe` 24,013,339 B |
| `assemble_run.sh` | ✅ `th07.data` 空目录，`assets/` 267 文件（含 ANM/STD/MSG/END JSON）、`thbgm.dat` 就位 |
| ECL 资产无头校验 | ✅ 独立 Lua 解释器加载 8 个 `ecldataN.lua`；子程序数与 2494 条 timeline 记录逐字段等于归档二进制 |
| SHT TOML 无头校验 | ✅ 用游戏自己的 `Toml` 读取器解析 12 个 `assets/sht/*.toml`，等级/条目/回调索引逐字段等于归档 `.sht` |
| 回放文本无头校验 | ✅ `ReplayFormat` 解码 3 个 demo，元数据/帧数/输入字节/FPS 字节与归档一致，且 encode→decode 往返一致 |
| 成绩文本无头校验 | ✅ 构造全部 chunk 类型，`ScoreFormat` encode→decode 后 chunk 流逐字节一致 |
| 全屏图 PNG 校验 | ✅ 31 张 PNG 与归档 JPEG 用同一版 stb 解码后 RGB 哈希逐张相等；源码/`.end` 中 31 个 `.jpg` 名全部映射到 `assets/image/` |
| ANM 现代格式 | ✅ 63 个 `animation.json` 由 `tools/convert_anm.py` 生成；JSON player 取代 Lua/AnmOp 执行路径；默认状态 3936/3936、interrupt 3477/3477 与旧路径一致 |
| STD 现代格式 | ✅ 8 关 `stageN.json` 由 `tools/convert_std.py` 生成；`StdModern` 构造的 objects/quads/instances/script 逐字段等于归档 `.std`（脚本 32 种 opcode、终止符/实例数量均一致），`bgmPaths` 也逐字节一致；原 header 的未使用名字字段不写入 JSON |
| MSG/END 现代格式 | ✅ 8 个 `msgN.json`、10 个 `end/*.json` 已生成；MSG 指令/文本和 END 事件/文本逐项回读一致；运行时由 `MsgModern`/`EndModern` 重建旧布局 |
| 运行期路径审计 | ✅ 121 个源码路径字面量在 `build/run` 中均可解析（仅剩写文件/调试文件/后缀拼接等预期例外） |

早期（切换 x86-64 时）曾做过一次 10 秒启动冒烟，窗口标题正确；按当前工作约束，之后不再运行游戏进程，验证改为上面的无头手段。
| exe 导入表 | ✅ 仅系统 DLL：KERNEL32/USER32/GDI32/WINMM/OPENGL32/SHELL32/…/UCRT `api-ms-win-crt-*`；无 SDL3.dll、libstdc++-6.dll、libwinpthread-1.dll |

已知注意点：

- SDL3 使用 **pacman 包**的静态库；如果升级了 `mingw-w64-ucrt-x86_64-sdl3`，建议同时重跑 `build.sh --deps` 重编 SDL_image/SDL_ttf，避免头文件/ABI 版本混搭。
- `build_sdl_extras.sh` 不再清空 `.tools/static`（旧 i686 脚本会删掉 Lua 库），因此可以单独重跑。
- `build_lua.sh`/`build_thdat.sh` 可单独重跑。
- UCRT 运行时是 Windows 10/11 的系统组件，所以"静态"指的是不附带第三方 DLL；若要在更老的系统上跑，需要额外处理 UCRT 分发。

## 7. 仓库清理记录

本轮删除的内容（均不再被构建或文档引用）：

| 删除 | 原因 |
| --- | --- |
| `CMakeLists.txt` 的 MSVC 分支 | 只保留 MinGW/UCRT64 一条路径 |
| `tools/build_sdl_static.py`、`build_lua_static.py`、`build_portable.py` | MSVC 专用，硬编码本机 VS/SDL 路径 |
| `tools/build_sdl32.sh`、`build_lua32.sh`、`build_mingw32.sh` | i686 专用，已被 `build_sdl_extras.sh`/`build_lua.sh`/`build.sh` 取代 |
| `tools/extract_assets.py` | 只被 MSVC 流程使用；`assemble_run.sh` 已覆盖数据组装 |
| `tools/th07.rc.in`、`tools/th07_icon.ico` | 图标/版本资源分支移除 |
| `tools/build_anm_data.py`、`tools/convert_anm.py` | 已失效/过时的 ANM 转换工具（所调用的步骤脚本早已删除） |
| `tools/src_inventory.py`、`tools/test_config.py`、`tools/test_lua.py`、`tools/test_toml.py` | 过期的文档/测试脚本（路径与构建方式均不匹配） |

保留的一次性转换工具（不参与构建，但仍有重生成价值）：`transcribe_stages.py`、`gen_ecl_names.py`、`pack_sfx.py`、`convert_bgm_fmt.py`。
