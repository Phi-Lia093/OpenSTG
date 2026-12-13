# i18n 调研与设计

这一篇最初是 i18n 调研。现在已实现：日志已全部英文化，UI 键名与 `assets/lang`
目录已经落地；MSG/END/Music Room/符卡名均按语言分开，文本统一为 UTF-8，JIS 转换层已删除。

## 1. 清理前提（已完成）

所有原版二进制/文本资产都已迁移到 `assets/`：

- ANM → `assets/anm/*/animation.json`
- STD → `assets/std/*.json`
- MSG → `assets/msg/*.json`
- END → `assets/end/*.json`
- ECL/SHT/DEMO/音频表/图片等早已迁移

因此：

- `build/run/th07.data/` 不再生成；
- `AssetStore` 只读 `assets/`，不再有 `data/...` 兜底；
- 源码里的资源路径改为直接指向 `anm/`、`std/`、`msg/`、`end/`、`image/`、`sht/` 等；
- 原版归档只留在 `.tools/` 给一次性转换器使用。

## 2. 源码扫描：玩家可见的日语

扫描方法：对 `src/` 所有字符串字面量过滤日文字符，然后人工排除日志/错误/内部信息。

结论：约 **93 个日文字面量**，其中需要 i18n 的主要是：

| 类别 | 位置 | 数量/说明 |
| --- | --- | --- |
| 窗口标题 | `GameWindow.cpp` | 1 |
| 主菜单/选项描述 | `MainMenu.cpp` | 约 16 条说明文字 |
| Bomb 名称 | `BombData.cpp` | 12 条 |
| 结算/成绩标签 | `ResultScreen.cpp` | 约 20 条格式字符串 |
| 角色/机体名 | `ResultScreen.cpp` | 6 个名字 |
| 其他 TTF 文本 | GUI/菜单 | 个别 |

明确**不需要** i18n：

- `g_GameErrorContext.Log/Fatal`、`Supervisor::DebugPrint`、`Log::Info/Fatal` 等日志/错误；
- 内部标识、路径、资源名；
- 存档/回放 TOML 的字段名。

### 2.1 TTF 路径

需要改的调用面主要是：

- `AnmManager::DrawStringFormat` / `DrawStringFormat2`
- `AnmManager::DrawVmTextFmt`
- `TextHelper` 生成的菜单/结果/HUD 文本

这些是运行时真正画到屏幕的字符串。

## 3. assets 扫描：需要玩家可见文本的资源

| 资源 | 内容 | 行/文本量 |
| --- | --- | --- |
| `assets/msg/msgN.json` | 关卡对话 | 8 文件，约 2.7 万条指令中的对白/介绍文本 |
| `assets/end/*.json` | ED/staff 文本 | 10 文件，约 260 条 text 行 |
| `assets/musiccmt.txt` | Music Room 标题/评语 | 20 首曲目 + 每首多行评语（Shift-JIS） |
| `assets/ecl/*.lua` 的 `BEGIN_SPELLCARD` | 符卡名（XOR 0xaa 原始字节）；**117 条没有丢** |

其他资源：

- `assets/ecl/*.lua` 的普通字符串：没有高字节日文字符串（扫描确认）；符卡名是 XOR 编码的数字参数，另外统计；
- `assets/sht/*.toml`、`assets/std/*.json`、`assets/anm/*`：没有玩家可见的文本；
- `assets/image/`：纯图片。

## 4. 英文来源

`.tools/` 里有：

- `.tools/th07e.exe`：英文 UI 字符串（菜单说明、结果标签、Bomb 名等）；
- `.tools/th07e.dat`：已解包到 `.tools/th07e.archive/`
  - `msg1..8.dat`：英文对白；
  - `end*.end`：英文 ED/staff；
  - `musiccmt.txt`：英文 Music Room；
  - `spellcards.eng`：英文符卡名（当前移植没有读取这张表）。

### 4.1 结构差异

英文版不是逐行一一对应：

- MSG：英文为了让长句换行，经常比日文多出若干 `dialogue` 指令；
- END：英文比日文多出 `text` 事件，偶尔多 `wait`；
- 因此**不能简单按指令下标替换文本**。

## 5. 设计建议

### 5.1 UI 用键名

`assets/lang/<locale>/ui.txt`，一行一个 `key<TAB>value`：

```toml
"window.title" = "東方妖々夢　〜 Perfect Cherry Blossom."
"menu.start.description" = "ゲームを開始します"
"result.play_time" = "総プレイ時間 %.2d:%.2d:%.2d"
```

- 源码只保留 key；
- `jp_JP` 和 `en_US` 各一份；
- 英文优先使用 `.tools/th07e.exe` 中已有的英文，缺失的再补译。

### 5.2 结构不一致的资产用“本地化资产”

MSG/END 不建议强行逐行键替换；推荐：

```text
assets/lang/jp_JP/msg/msg1.json
assets/lang/en_US/msg/msg1.json
assets/lang/jp_JP/end/end00.json
assets/lang/en_US/end/end00.json
assets/lang/jp_JP/musiccmt.txt
assets/lang/en_US/musiccmt.txt
```

- 日文版由现有 `assets/msg`、`assets/end`、`musiccmt.txt` 移入；
- 英文版由 `.tools/th07e.archive` 用同一套转换器生成；
- 运行时按当前 locale 选择目录；
- 这样保留英文原有的换行/额外事件，不破坏排版和节奏。

`musiccmt.txt` 也可以转成 JSON 后再做键，但它是固定宽度 66 字节的旧解析器，先保持文本更稳。

## 6. 运行时设计

建议新增 `src/core/Localization.cpp/.hpp`：

```cpp
namespace Loc {
void SetLocale(const char *locale);
const char *Get(const char *key);       // UI key
std::string Asset(const char *path);    // lang/<locale>/<path>
}
```

- 默认 `jp_JP`；
- locale 从 `th07.toml` 的 `[game] language` 或启动参数读取；
- `Gui::LoadMsg` / `Ending::LoadEnding` / `MusicRoom` 通过 `Loc::Asset` 取路径；
- `MsgModern` / `EndModern` 不需要知道 locale，只读取传入的 JSON 路径；
- fallback：缺 key 时使用 key 本身或日文值，绝不崩溃。

## 7. 实施顺序

1. 生成 `assets/lang/jp_JP` 和 `en_US` 的 `ui.txt`；
2. 从 `.tools/th07e.archive` 生成英文 MSG/END/musiccmt；
3. 实现 `Localization`、配置读取和资产路径切换；
4. 替换源码可见字符串为 key；
5. 无头验证 key 完整性和英文资产结构；
6. 实际进游戏检查字体/换行/编码。

## 8. 当前已实现（本轮）

- 所有源码日志/错误信息已改成英文；扫描 `src/` 已没有日文字符串字面量。
- 新增 [src/core/Localization.cpp](../../../src/core/Localization.cpp)：
  - 读取 `th07.toml` 的 `game.language`；缺省时使用 `jp_JP`；
  - 读取 `assets/lang/<locale>/ui.txt`（UTF-8，key<TAB>value 逐行配置）；
  - `Loc::Get` / `Loc::Asset`。
- `assets/lang/jp_JP/` 与 `assets/lang/en_US/` 各有 20 个文件：
  - `ui.txt`
  - `msg/msg1..8.json`
  - `end/*.json`
  - `musiccmt.txt`
- 英文 MSG/END/musiccmt 从 `.tools/th07e.archive` 生成。
- `MainMenu`、`BombData`、`ResultScreen`、窗口标题已改为 key。
- `MsgModern` / `EndModern` / `MusicRoom` 通过 `Loc::Asset` 选择当前语言资产。

## 9. JIS 转换层已移除

- MSG loader 直接写 UTF-8，并按文本实际长度调整指令 `arg_size`；
- END loader 直接写 UTF-8；
- Music Room 解析器扩了行缓冲，日文 `musiccmt.txt` 已转 UTF-8；
- `assets/lang/<locale>/spellcards.txt` 按 141 个符卡索引提供日文/英文名字，
  `EclManager::BeginSpellcard` 不再异或解码 Shift-JIS；
- `src/support/sj2utf8/` 已整体删除，CMake 不再编译。
