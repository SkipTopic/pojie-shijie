# 第 2 卷对白英译报告（chapter_vol2.json）

- 源文件：`data/dialogues/chapter_vol2.json`（第三章 · 妈妈，我没事）
- 当前结构：30 个场景 / 530 行 / 564 个 required keys
- 备注：任务开始时源文件为 11 个场景；翻译期间源文件被拆分为 30 个场景（行序与文本不变，总行数仍为 530），译文已按新场景 key 完整重映射并复核。

## 输出文件

| 文件 | 覆盖场景 | key 数 | 字节数 |
|---|---|---:|---:|
| `tools/i18n_src/dialogue_en_vol2_a.json` | c3_01_01–04、c3_02_01、c3_02_06、c3_02_02–05 | 192 | 19,142 |
| `tools/i18n_src/dialogue_en_vol2_b.json` | c3_03_01–06、c3_04_01–07 | 268 | 28,475 |
| `tools/i18n_src/dialogue_en_vol2_c.json` | c3_05_01–07 | 104 | 12,162 |
| **合计** | 30 个场景 | **564** | 59,779 |

## 各场景 key 数

- c3_01_01: 12 / c3_01_02: 15 / c3_01_03: 19 / c3_01_04: 5
- c3_02_01: 7 / c3_02_06: 7 / c3_02_02: 30 / c3_02_03: 11 / c3_02_04: 58 / c3_02_05: 28
- c3_03_01: 4 / c3_03_02: 12 / c3_03_03: 55 / c3_03_04: 21 / c3_03_05: 35 / c3_03_06: 8
- c3_04_01: 5 / c3_04_02: 14 / c3_04_03: 13 / c3_04_04: 20 / c3_04_05: 40 / c3_04_06: 30 / c3_04_07: 11
- c3_05_01: 9 / c3_05_04: 18 / c3_05_05: 11 / c3_05_02: 6 / c3_05_06: 39 / c3_05_03: 12 / c3_05_07: 9

## 校验结果

使用 Python 自动计算 required keys 并合并三个文件比对，结果 **PASS**：

- 文件数：3（均为合法 JSON、UTF-8 无 BOM、`ensure_ascii=False`）
- required = 564，merged = 564
- missing = 0，extra = 0，empty = 0
- 无非英文/CJK 残留（除 `… — “ ” ‘ ’` 标点外全部为 ASCII）
- 选项键：`<base>.c<j>` 与仅非空 `reply` 的 `<base>.r<j>` 完全对应（共 8 个选项行、21 个选项、21 个 reply）
- 场景拆分边界与选项位置已逐场景抽查，中英行对应无误

## 规范执行

- 人名与专名按统一表：Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Chen Li / Mr. Chen / Lin Yue / Su Qing / Zhong Huaiyuan / Dr. Zhong / Xia Tang / Gu Qingyan / Aunt Wang / the Dean / Researcher A 等。
- 术语：Linjiang No.2 High、the old school building、Mirror Hall、Cracked Mirror、Frost Line、Orange Flame、Shard Guardian、Mirror Key、mirror cocoon、lightning rod core、Captain。
- 前缀：`（电话）`→`(phone)`、`（门内）`→`(behind the door)`、`（隔着门）`→`(through the door)`、`（对讲机）`→`(over the radio)`；行内括号动作/语气按英文自然表达。
- 省略号统一 `…`，破折号统一 `—`。
