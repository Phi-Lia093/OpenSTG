# 10 · 完成度与已知问题

## 1. 完成度

| 子系统 | 状态 | 说明 |
| --- | --- | --- |
| 启动/主循环/状态机 | ✅ | SDL3 回调 + `Supervisor` 状态机 |
| 窗口/输入 | ✅ | 键位走 `th07.toml` |
| 渲染 | ✅ | OpenGL 3.3，分辨率无关 |
| 文本 | ✅ | 点阵 + SDL_ttf；UTF-8 |
| 音频 | ✅ | SE + 流式 WAV + MIDI；无设备静音 |
| 配置 | ✅ | TOML；改窗口/颜色模式会保存并重启进程 |
| 资源 | ✅ | 只读 `assets/`，无 `th07.data/`/ZIP |
| ANM | ✅ | 63/63 JSON；默认 3936/3936、interrupt 3477/3477 |
| STD | ✅ | 8 关 JSON |
| ECL | ✅ | 子程序 + timeline 全 Lua |
| SHT | ✅ | 12 份 TOML |
| MSG/END | ✅ | 本地化 JSON |
| 回放 | ✅ | TOML 文本 |
| 成绩 | ✅ | `score.toml` |
| 主菜单/选项/音乐室/ED | ✅ | 键位菜单已移除 |
| i18n | ✅ | 日/英双语，UTF-8 |
| 日志 | ✅ | 全英文，无调试环境变量 |

## 2. 验证

已完成：

- x86-64 全流程构建、静态链接、组装；
- ANM JSON 播放器与旧 Lua oracle 逐帧对比；
- ECL/STD/SHT/MSG/END 字段和指令回读；
- 回放/成绩 TOML 编解码往返；
- 31 张全屏图像素哈希；
- 资源路径、日志字符串、环境变量审计。

用户已实际运行游戏确认菜单、关卡、对话、ED、音乐室、语言切换与配置重启。

## 3. 已知问题

### P1：正确性 / 数据

| 问题 | 影响 |
| --- | --- |
| ANM 条件分支 | 少数原版随机/条件动画退化为固定分支；不影响流程/碰撞 |
| `e:OP141` 无名 | 每次执行记一条错误日志并 no-op；行为接近原版 |
| 配置写盘非原子 | 崩溃可能留下半个 `th07.toml`，下次按默认恢复 |
| 音频双重重采样 | 48 kHz 设备可能音高/速度偏差 |
| BGM 循环接缝 | 越过轨尾时可能带出下一轨开头 |
| 配置目录只读 | 无法保存配置时启动失败 |

### P2：健壮性 / 行为

- 音频线程存在内存分配和跨线程非原子状态；
- MIDI 循环点按 120 BPM 计算，鼓通道初始化不完整；
- `play_sounds`、`preload_bgm`、部分 graphics 开关无实际效果；
- 全新运行 RNG 种子固定为 0，不复现原版随机序列；
- `ZunTimer::Increment` 在 `forceIntegerTimer` 下可能多走一格；
- `AssetStore` 没有 ZIP 容器；空文件会阻止同名回退；
- 时间轴/模板少量数组访问无边界检查，出厂数据安全。

### P3：结构

- `EclHost.hpp`、`Stage::DrawColoredQuad`、`MainMenu::UpdateMenuDigits`、`isTimeStopped` 等死代码；
- `AsciiManager` 同时承担点阵文本、暂停和 Retry；
- `Gui` 的对话 VM 仍与 HUD 混在一起；
- `render/` 对 `script/` 的顶点类型有依赖。

## 4. 后续建议

1. 修 ANM 条件分支与音频双重重采样；
2. 清理死代码、拆分 `AsciiManager`/`Gui`；
3. 把配置写盘改为临时文件 + rename；
4. 重建可重复的无头回归链；
5. 继续减少全局状态和过大的源文件。

## 5. 阅读入口

| 想了解 | 先看 |
| --- | --- |
| 一帧怎么跑 | `GameWindow::Render` → `Chain` → `Supervisor::OnUpdate` |
| 菜单切换 | `Supervisor::OnUpdate` + `MainMenu.cpp` |
| 敌机行为 | `assets/ecl/ecldataN.lua` → `EclScript` → `EclManager::ExecuteInstruction` |
| 动画 | `assets/anm/<name>/animation.json` → `AnmModern` → `AnmManager` |
| 渲染 | `render/GL.cpp` + `ZunGraphics` |
| 配置/存档/回放 | `ConfigFile`、`ReplayFormat`、`ScoreFormat` |
| 构建 | `CMakeLists.txt`、`tools/build.sh`、[03](03-build.md) |
