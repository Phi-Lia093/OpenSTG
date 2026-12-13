# 开发者操作手册

`docs/dev/` 放的是**动手做事**用的文档：怎么改一个系统、怎么从零写一份配置、怎么验证。它和 `docs/01`–`docs/12` 的区别是：

- `docs/01`–`docs/12`：讲“这个项目现在是什么、为什么这样、还有哪些缺口”；
- `docs/dev/`：讲“我要改一个东西，应该改哪个文件、写成什么、怎么跑起来”。

目前已有的部分：

| 主题 | 入口 | 适合谁 |
| --- | --- | --- |
| ANM 动画系统 | [anm/README.md](anm/README.md) | 想给游戏加/改动画，但不了解 `AnmVm`、entry、clip、timeline 的人 |
| STD 舞台数据 | [std/README.md](std/README.md) | 想改关卡相机/雾/背景对象，或了解 `.std` → JSON 的人 |
| MSG / END 文本 | [msg-end/README.md](msg-end/README.md) | 想改关卡对话或 ED/staff 文本的人 |
| i18n 调研 | [i18n/README.md](i18n/README.md) | 想给 UI/对话/结局加语言的人 |

## 建议的阅读方式

1. 先读 [anm/README.md](anm/README.md) 的“心智模型”，知道一个动画文件里有什么；
2. 跟着 [anm/01-getting-started.md](anm/01-getting-started.md) 做一个最小动画；
3. 需要查字段时看 [anm/02-format-reference.md](anm/02-format-reference.md)；
4. 对时序/状态机/插值不确定时看 [anm/03-runtime-and-timing.md](anm/03-runtime-and-timing.md)；
5. 想找“淡入”“循环”“UI 状态机”等现成写法时看 [anm/04-cookbook.md](anm/04-cookbook.md)；
6. 真正接到游戏里、构建、看日志、排错时看 [anm/05-workflow-and-debugging.md](anm/05-workflow-and-debugging.md)。

如果只是想复刻一个原版动画，而不是手写，先看 [05 的转换器一节](anm/05-workflow-and-debugging.md#6-从旧的-lua-数据重新生成)，不要直接改 63 个生成文件。
