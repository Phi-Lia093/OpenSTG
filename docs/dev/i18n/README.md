# i18n

游戏支持 `jp_JP` 和 `en_US`。语言在 `th07.toml` 中选择：

```toml
[game]
language = "en_US"
```

缺省为 `jp_JP`。所有文本统一 UTF-8，运行期没有 Shift-JIS 转换。

## 目录

```text
assets/lang/<locale>/
  ui.txt            # UI key/value，一行一个
  msg/msgN.json     # 关卡对话
  end/*.json        # ED/Staff
  musiccmt.txt      # Music Room
  spellcards.txt    # 141 条符卡名
```

## UI key

`ui.txt` 格式：

```text
window.title	OpenSTG
menu.main.start	Play the game
bomb.reimu_a	Spirit Sign "Fantasy Seal -Spread-"
result.clear_count	Clear count       %6d %6d %6d %6d %6d %6d
```

- `key<TAB>value`；
- 值可以包含 `%` 格式；
- 缺 key 时回退 key 本身；
- 缺语言时回退 `jp_JP`。

代码：

```cpp
Loc::Get("menu.main.start")   // 当前语言
Loc::Asset("msg/msg1.json")   // assets/lang/<locale>/msg/msg1.json
Loc::Spellcard(index)         // 141 条符卡名
```

## 资产选择

| 资产 | 选择方式 |
| --- | --- |
| MSG/END | `MsgModern`/`EndModern` 通过 `Loc::Asset` 加 locale 前缀 |
| Music Room | `MusicRoom` 读取 `Loc::Asset("musiccmt.txt")` |
| 符卡名 | `EclManager::BeginSpellcard` 按 `spellcardIdx` 查 `spellcards.txt` |

MSG/END 的英文与日文结构可以不同（英文常多出 `dialogue`/`wait`），所以按整个文件本地化，不逐行对齐。

## 日志

源码日志全部英文；不保留面向玩家的日文调试信息。

## 新增语言

1. 复制 `assets/lang/en_US` 为 `assets/lang/<locale>`；
2. 翻译 `ui.txt`、`msg/`、`end/`、`musiccmt.txt`、`spellcards.txt`；
3. 在 `th07.toml` 写 `language = "<locale>"`；
4. 确认所有 JSON/文本为 UTF-8。

## 验证

- `json` 语法检查；
- 每种语言 8 个 MSG、10 个 END、141 条符卡；
- UI key 与源码 `Loc::Get` 对照；
- 日志无非 ASCII；
- 游戏内检查换行、字体和图鉴列表截断。
