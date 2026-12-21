# 第 3 卷对白英译报告（chapter_vol3.json）

- 源文件：`data/dialogues/chapter_vol3.json`（第四章 · 高考与暑假）
- 实际结构：36 个场景 / 883 行 / 12 组三选一选项（36 个选项、36 个 reply），共 **943 个 required keys**
- 说明：任务描述写的是 12 个场景，实际 JSON 为 36 个场景（883 行、36 个选项一致）；已按源文件各 `scene.id` 与行下标全量生成 key，无自定义 `key` 字段。
- 输出目录：`tools/i18n_src/`
- 格式：flat JSON object，UTF-8 无 BOM，`ensure_ascii=False`，key 规则与 `tools/merge_dialogue_i18n.py` 一致

## 输出文件

| 文件 | 覆盖场景 | 场景数 | key 数 | 字节数 |
|---|---|---:|---:|---:|
| `tools/i18n_src/dialogue_en_vol3_a.json` | c4_01_01–c4_01_06 | 6 | 157 | 12,961 |
| `tools/i18n_src/dialogue_en_vol3_b.json` | c4_01_07、c4_02_01–c4_02_04、c4_03_01–c4_03_02 | 7 | 152 | 13,944 |
| `tools/i18n_src/dialogue_en_vol3_c.json` | c4_03_03–c4_03_04、c4_04_01–c4_04_03、c4_05_01 | 6 | 212 | 19,537 |
| `tools/i18n_src/dialogue_en_vol3_d.json` | c4_05_02–c4_05_03、c4_06_01–c4_06_03、c4_07_01–c4_07_04、c4_08_01 | 10 | 243 | 20,393 |
| `tools/i18n_src/dialogue_en_vol3_e.json` | c4_08_02、c4_09_01–c4_09_02、c4_10_01–c4_10_04 | 7 | 179 | 14,905 |
| **合计** | 36 个场景 | **36** | **943** | **81,740** |

## 各场景 key 数

- c4_01_01: 9 / c4_01_02: 80 / c4_01_03: 11 / c4_01_04: 3 / c4_01_05: 32 / c4_01_06: 22 / c4_01_07: 17
- c4_02_01: 15 / c4_02_02: 30 / c4_02_03: 52 / c4_02_04: 23
- c4_03_01: 11 / c4_03_02: 4 / c4_03_03: 14 / c4_03_04: 21
- c4_04_01: 7 / c4_04_02: 64 / c4_04_03: 19
- c4_05_01: 87 / c4_05_02: 21 / c4_05_03: 14
- c4_06_01: 27 / c4_06_02: 26 / c4_06_03: 8
- c4_07_01: 8 / c4_07_02: 49 / c4_07_03: 8 / c4_07_04: 17
- c4_08_01: 65 / c4_08_02: 7
- c4_09_01: 52 / c4_09_02: 38
- c4_10_01: 5 / c4_10_02: 7 / c4_10_03: 58 / c4_10_04: 12

## 校验结果

用 Python 逐场景计算 required keys 并与 5 个文件合并后的字典比对，结果 **PASS**：

- 必需 key：943；已译：943；缺失：0；多余：0；空值：0
- 构成：871 条普通行 + 36 条选项文本 + 36 条 reply
- 5 个文件均为合法 JSON、UTF-8 无 BOM、无重复 key
- 值中无中文/CJK 残留；省略号统一 `…`，破折号统一 `—`
- 12 组选项行 key 为：`c4_01_02.074`、`c4_01_06.016`、`c4_02_01.009`、`c4_03_04.015`、`c4_04_02.008`、`c4_04_02.041`、`c4_05_01.037`、`c4_06_01.021`、`c4_07_02.026`、`c4_08_01.006`、`c4_09_02.014`、`c4_10_03.034`；每组 3 个选项均有非空 reply，全部输出 `.c0–.c2` 与 `.r0–.r2`

## 规范执行

- 人名与专名：Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Chen Li / Mr. Chen / Lin Yue / Su Qing / Zhong Huaiyuan / Dr. Zhong / Fang Lan / Dr. Fang / Gao Yuan / Xu Wen / Shen Yan / Shen Yao / Xia Tang / Gu Qingyan / Old Zhou / Aunt Wang / the Girl / Class Monitor / Reflection / `???`；Linjiang、Linjiang No.2 High、the old school building、the Mirror World、Mirror Hall、Mirror Shard(s)、Shadow Hand、Mirror Key、Captain、Cracked Mirror、Frost Line、Orange Flame、Raven、Qingshi Ferry、Riverside Park、the department store。
- 人物口吻：林昼自然吐槽、夏栀活泼、顾清岚冷短句、周航认真（“I calculated it”）、沈砚冷短、方岚冷静直接、父母关心克制、陈立/钟怀远简洁。
- 前缀：`(whispering)`、`(text message)`、`(outside the door)`、`(phone)`、`(voice)`、`(voice, far away)` 保留句首；行内括号动作/语气按英文自然表达。
- 引语使用弯引号 `“ ”`，省略号统一 `…`，破折号统一 `—`。
