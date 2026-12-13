# 08 · 数据层与界面

## 1. 配置：`th07.toml`

`ConfigFile` 负责把 `GameConfiguration` 与 TOML 互转。字段按名读写，缺省值保留，越界值被钳制；文件缺失不算错误，首次运行会写出一份默认配置。

### 1.1 主要字段

| 段 | 字段 | 说明 |
| --- | --- | --- |
| `[keys]` | `shoot`/`bomb`/`focus`/... | 键位名称；没有键位配置菜单 |
| `[game]` | `language` | `jp_JP` 或 `en_US` |
| | `lives`/`bombs` | 初始残机/Bomb |
| | `default_difficulty` | 默认难度 |
| | `windowed`/`resolution` | 窗口/全屏与整数倍分辨率 |
| | `music_mode` | `off`/`wav`/`midi` |
| | `slow_mode`/`shot_slow` | 处理落与低速 |
| `[graphics]` | `disable_fog`/`disable_z_buffer`/... | 渲染开关 |
| `[audio]` | `preload_bgm` | BGM 预载 |
| `[display]` | `disable_vsync` | 软件限帧 |

### 1.2 生命周期与重启

- 启动时窗口创建之前读取配置；
- 退出时再写回一次；
- 修改 `windowed` 或颜色模式后，选项菜单退出会：
  1. 立即保存配置；
  2. 返回重启结果；
  3. `SDL_AppQuit` 启动同一个 exe 的新进程。
- 文件位置是 exe 所在目录，所以安装目录必须可写；写失败会 Fatal。

## 2. 回放与成绩

- 回放：`replay/*.rpy`，TOML 文本（RLE 输入 + FPS 流），见 [11](11-replay-score-design.md)；
- 成绩：`score.toml`，纯 TOML；`ScoreFormat` 在文本与内存 chunk 布局之间转换；
- 旧二进制 `.rpy`/`score.dat` 不兼容。

## 3. 文件系统与资产

- `FileSystem::GetBasePath/GetPrefPath` 都指向 exe 目录；
- `FileSystem::OpenFile(..., 0)` 走 `AssetStore`，找不到直接 Fatal；
- `FileSystem::OpenFile(..., 1)` 直接读写外部文件；
- `AssetStore` 只读 `assets/`，没有 `th07.data/`/ZIP。

程序写出的文件：`log.txt`、`th07.toml`、`score.toml`、`replay/*.rpy`、`snapshot/*.bmp`。

## 4. 界面

| 文件 | 作用 |
| --- | --- |
| `MainMenu.cpp` | 标题、开始/练习/Extra/回放/成绩/音乐室/选项/退出、attract demo |
| `Gui.cpp` | HUD、Boss 血条/符卡、关卡对话、过关结算、转场 |
| `AsciiManager.cpp` | 点阵文本、暂停菜单、Retry 菜单 |
| `MusicRoom.cpp` | 曲目列表、评语、播放 |
| `ResultScreen.cpp` | 成绩、符卡收集、名字输入、回放保存、统计 |
| `Ending.cpp` | ED/Staff 命令流 |
| `ScreenEffect.cpp` | 淡入淡出、震屏、脉冲、纯色四边形 |

选项菜单没有键位配置页；键位只改 `th07.toml`。

## 5. 游戏内文本

- `Gui` 加载 `front.anm`、角色脸/加载图、`stdNtxt.anm`、本地化对话；
- 对话 VM 读取 `assets/lang/<locale>/msg/*.json`，由 `MsgModern` 重建内存布局；
- Boss 符卡名从 `spellcards.txt` 按索引读取；
- 点阵数字/表格走 `AsciiManager`；对话、菜单说明、符卡名、ED 走 SDL_ttf；
- 所有文本 UTF-8，不再有 Shift-JIS 运行期转换。

## 6. 结算、ED、音乐室

- `ResultScreen::RegisterChain(type)`：0=标题进入的分数页，1=一局结束后，2=退出时只回写 `score.toml`；
- `score.toml` 包含 `[[high_score]]`、`[[spell_card]]`、`[[clear]]`、`[[practice]]`、`[last_name]`、`[play_stats]`、`[version]`；
- ED 读取本地化 `end/*.json`，由 `EndModern` 重建 `@` 命令流；
- Music Room 读取 `assets/lang/<locale>/musiccmt.txt`（`@` 块：路径/曲名/最多 8 行评语）；
- Music Room 没有解锁机制。

## 7. i18n

- 语言：`th07.toml` 的 `game.language`；
- UI key：`assets/lang/<locale>/ui.txt`；
- MSG/END/Music Room/符卡名：同语言目录；
- 缺 key 回退 key 本身；缺语言回退 `jp_JP`；
- 源码日志全部英文。

详见 [dev/i18n](../dev/i18n/README.md)。
