# 03 · 构建系统与依赖

## 1. 工具链

- Windows x86-64 / MSYS2 UCRT64
- GCC 16.2、CMake 4.5.1、Ninja 1.13.2
- SDL3 使用 MSYS2 静态包；SDL3_image、SDL3_ttf、FreeType、Lua 5.4、thdat 从源码构建
- 最终 exe 静态链接第三方库，只依赖 Windows 系统 DLL

## 2. 依赖

### MSYS2

```bash
pacman -S --needed \
  mingw-w64-ucrt-x86_64-gcc \
  mingw-w64-ucrt-x86_64-sdl3 \
  mingw-w64-ucrt-x86_64-cmake \
  mingw-w64-ucrt-x86_64-ninja
```

### 源码依赖

| 依赖 | 版本/标签 | 产物 |
| --- | --- | --- |
| SDL_image | release-3.4.10 | `.tools/static/lib/libSDL3_image.a` |
| SDL_ttf | release-3.2.2 | `.tools/static/lib/libSDL3_ttf.a` |
| FreeType | VER-2-13-2-SDL | `.tools/static/lib/libfreetype.a` |
| Lua | v5.4.7 | `.tools/static/lib/liblua54.a` |
| thtk | master | `.tools/thtk-bin/thdat.exe` |

`bash tools/fetch_sources.sh` 拉取源码；默认 SSH，失败回退 HTTPS。

### 其它

- 原生 Windows Python：`embed_binary.py` 用；
- 字体：系统 `msgothic.ttc`；
- 原版归档：`.tools/th07.dat`（只用于一次性转换）；
- 流式音乐：`.tools/thbgm.dat`（运行时复制到 `build/run/`）。

## 3. 构建

```bash
# 依赖 + 游戏 + 组装
bash tools/build.sh --deps

# 只构建游戏
bash tools/build.sh

# 只组装运行目录
bash tools/assemble_run.sh
```

`tools/build.sh`：

1. 设置 `/ucrt64/bin:/usr/bin`，找 Python；
2. 检查 CMake/Ninja/GCC/SDL3 静态库；
3. `--deps` 时构建 SDL_image、SDL_ttf、Lua、thdat；
4. CMake 配置 `build/x64`、编译、链接；
5. 调用 `assemble_run.sh` 复制 `assets/`、`thbgm.dat`，不生成 `th07.data/`。

## 4. 产物

```text
build/run/
  th07.exe
  assets/
  thbgm.dat
  th07.toml     # 首次运行生成
  score.toml    # 首次运行生成
  replay/
  log.txt       # 退出时写入
```

当前构建规模：

- 51 个 C++ 源文件；
- exe 约 24 MB；
- `assets/` 290 文件。

运行时唯一游戏数据根是 `assets/`。

## 5. 验证

本机约束下不启动游戏窗口；构建/行为验证采用：

- 编译与链接；
- ECL/ANM/STD/MSG/END 的字段回读和逐帧对比；
- SHT/回放/成绩的编解码往返；
- 31 张全屏图的像素哈希；
- 资源路径与日志字符串审计。

用户已在本机实际启动游戏确认菜单、关卡、对话、ED、音乐室与重启路径正常。

## 6. 注意

- 不重新引入 MSVC/i686/RC 分支；保持 UCRT64 单一路径。
- 结构体布局和 `static_assert` 是刻意保留的，不要随手改。
- 字体、soundfont 已嵌入 exe；不需要 SDL/编译器 DLL。
- `th07.toml` 控制语言、分辨率、音频和键位；改窗口/颜色模式后游戏会保存配置并重启进程。
