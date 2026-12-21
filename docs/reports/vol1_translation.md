# 第 1 卷对白英译报告（chapter_vol1.json）

- 源文件：`data/dialogues/chapter_vol1.json`（第二章 · 正式生活）
- 当前结构：**35 个场景 / 549 行 / 572 个 required keys**
- 备注：任务开始时源文件为 22 个场景；翻译期间源文件按 3D 剧情流程拆分为 35 个场景（行序、文本、选项与 reply 均未变，总行数仍为 549），译文已按新场景 key 完整重映射并逐场景复核。

## 输出文件

| 文件 | 覆盖场景（新 ID） | key 数 | 字节数 |
|---|---|---:|---:|
| `tools/i18n_src/dialogue_en_vol1_a.json` | c2_01_02–04、c2_01_05/05b、c2_01_06/06b | 121 | 11,435 |
| `tools/i18n_src/dialogue_en_vol1_b.json` | c2_01_07/07b、c2_01_08/08b、c2_02_02/02b、c2_02_03/03b、c2_02_04、c2_03_01 | 122 | 10,861 |
| `tools/i18n_src/dialogue_en_vol1_c.json` | c2_04_01/01b/01c/01d/01e、c2_05_01–03 | 131 | 11,463 |
| `tools/i18n_src/dialogue_en_vol1_d.json` | c2_06_01–02、c2_07_01/01b、c2_07_02 | 87 | 7,328 |
| `tools/i18n_src/dialogue_en_vol1_e.json` | c2_08_01/01b、c2_08_02、c2_09_01/01b | 111 | 9,778 |
| **合计** | 35 个场景 | **572** | 50,865 |

## 各场景 key 数

- c2_01_02: 19 / c2_01_03: 14 / c2_01_04: 33 / c2_01_05: 9 / c2_01_05b: 18 / c2_01_06: 19 / c2_01_06b: 9
- c2_01_07: 4 / c2_01_07b: 17 / c2_01_08: 4 / c2_01_08b: 4
- c2_02_02: 15 / c2_02_02b: 7 / c2_02_03: 12 / c2_02_03b: 2 / c2_02_04: 22
- c2_03_01: 35
- c2_04_01: 7 / c2_04_01b: 6 / c2_04_01c: 10 / c2_04_01d: 22 / c2_04_01e: 33
- c2_05_01: 17 / c2_05_02: 27 / c2_05_03: 9
- c2_06_01: 19 / c2_06_02: 45
- c2_07_01: 9 / c2_07_01b: 7 / c2_07_02: 7
- c2_08_01: 8 / c2_08_01b: 14 / c2_08_02: 41
- c2_09_01: 14 / c2_09_01b: 34

## 校验结果

使用 Python 读取当前 `chapter_vol1.json` 计算 required keys，并合并五个输出文件比对，结果 **PASS**：

- 文件数：5（均为合法 JSON、UTF-8 无 BOM、`ensure_ascii=False` 无 `\u` 转义）
- required = 572，merged = 572（unique = 572，无跨文件重复）
- missing = 0，extra = 0，empty = 0
- 选项键：5 个选项行（c2_01_03 / c2_01_07b / c2_02_02 / c2_02_04 / c2_03_01），共 14 个选项；`.c<j>` 与 `.r<j>` 全部对应，无多余 r key
- 英文值无 CJK 残留；省略号统一 `…`，破折号统一 `—`
- 拆分边界与选项位置已按当前 35 个场景逐条复核，中英行对应无误

## 规范执行

- 人名统一：Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Chen Li / Mr. Chen / Lin Yue / Su Qing / Zhong Huaiyuan / Doctor / Xia Tang / Gu Qingyan / Old Zhou / Grandpa Zhou / Student A/B/C / the Dean。
- 术语统一：Linjiang No.2 High、the old school building、the Mirror World、Mirror Hall、Mirror Shard(s)、Shadow Hand、Mirror Key、Captain、Cracked Mirror、Orange Flame、Watcher Eye、Mirror Coins、student badge、Mirror Room 3。
- 前缀处理：`（门外）`→`(outside the door)`、`（门口）`→`(at the door)`、`（电话）`→`(phone)`、`（画面·家长会回放）`→`(flashback · parent-teacher meeting)`、`（通讯器）`→`(over the communicator)`。
- 人物口吻：林昼吐槽/少年感、夏栀活泼话多、顾清岚冷短句、周航“我算过了”、父母关心但克制、陈立严厉简洁、钟怀远温和疲惫；内心独白保持第一人称。
- 仅写入 `tools/i18n_src/dialogue_en_vol1*.json` 与本报告，未改动 `data/dialogues/` 与 `data/i18n/`。
