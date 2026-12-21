# 第五卷 · 终章（chapter_vol5）对白英译报告

- 源文件：`data/dialogues/chapter_vol5.json`（终章；18 个场景 / 762 行 / 1 组三选一选项，无 reply 字段）
- 输出目录：`tools/i18n_src/`
- 输出格式：flat JSON object，UTF-8 无 BOM，`ensure_ascii=False`；key 规则与 `tools/merge_dialogue_i18n.py` 的 `required_keys()` 一致
- 翻译范围：761 条非选项正文 + 1 组三选一共 3 条选项文本 = **764 个 key**（`fin_07_01a` 第 24 行选项 `c0/c1/c2`，无 `r<j>`）

## 文件清单

| 文件 | 场景 | 场景数 | key 数 |
|---|---|---|---:|
| `tools/i18n_src/dialogue_en_vol5_a.json` | fin_01_01, fin_01_02, fin_01_03, fin_01_04, fin_01_05, fin_01_06 | 6 | 177 |
| `tools/i18n_src/dialogue_en_vol5_b.json` | fin_02_01, fin_03_01, fin_03_02 | 3 | 120 |
| `tools/i18n_src/dialogue_en_vol5_c.json` | fin_04_01, fin_05_01 | 2 | 134 |
| `tools/i18n_src/dialogue_en_vol5_d.json` | fin_06_01, fin_07_01a, fin_07_01b | 3 | 155 |
| `tools/i18n_src/dialogue_en_vol5_e.json` | fin_08_01, fin_09_01, fin_09_02, fin_10_01 | 4 | 178 |
| **合计** | 18 个场景 | **18** | **764** |

分场景 key 数：fin_01_01=21、fin_01_02=46、fin_01_03=42、fin_01_04=32、fin_01_05=28、fin_01_06=8、fin_02_01=35、fin_03_01=32、fin_03_02=53、fin_04_01=65、fin_05_01=69、fin_06_01=86、fin_07_01a=27、fin_07_01b=42、fin_08_01=57、fin_09_01=57、fin_09_02=43、fin_10_01=21。

## 校验结果

用 Python 按 `merge_dialogue_i18n.required_keys()` 的规则只为 `chapter_vol5.json` 生成 required keys，并与 5 个文件合并后的字典比对：

- 必需 key：764；已译：764；缺失：0；多余：0；空值：0；重复 key：0 → **PASS**
- 直接调用 `tools/merge_dialogue_i18n.py` 的 `required_keys()` 过滤 `dlg.fin_*` 交叉比对：required 764 / merged 764 / missing 0 / extra 0
- 5 个文件均为合法 JSON、UTF-8 无 BOM；值中无残留中文
- 选项 key：`dlg.fin_07_01a.024.c0`、`.c1`、`.c2`；该选项无 reply，未输出 `r<j>`
- 省略号统一 `…`、破折号统一 `—`；源文括号前缀（`（门外）`、`（电话）`、`（通讯器）`、`（外部通讯）`、`（回声）`、`（远处）`、`（门内）`）均译为英文括号前缀并保留句首

## 翻译约定

- 人名按任务给定：Lin Zhou、Xia Zhi（小栀 Xiaozhi）、Gu Qinglan（学姐 Senior / Senior Gu）、Zhou Hang、Chen Li / Mr. Chen、Lin Yue、Su Qing、Zhong Huaiyuan / Dr. Zhong、Fang Lan / Dr. Fang、Gao Yuan、Gao Xiaoman（Xiaoman）、Xu Wen、Shen Yan、Shen Yao、Xia Tang、Gu Qingyan（姐姐 Sis）、门卫老周 Old Zhou（周爷爷 Grandpa Zhou）。
- 镜中人物/实体：Mirror Su Qing、Mirror Lin Yue、Mirror Xia Zhi、Stage Xia Zhi、Reflection（倒影；倒影·林昼在叙事中作 Reflection / the Reflection）。
- 专名：the Mirror World、Mirror Hall、Mirror Core、mirror cocoon、Mirror Key、the mirror gate、closing the gate、the Anchor、the old school building、Linjiang No.2 High、Linjiang、Mingjing Psychological Counseling Center。
- 既有卷一致性译名：Mirror Shards（镜屑）、Shadow Hands（影手）、Watcher Eyes（窥眼）、Cracked Mirror（裂镜）、Frost Line（霜线）、longevity noodles（长寿面）、Come back alive.（活着回来）、Don't push yourself too hard.（别逞强）、one more thing（补一句）、the gate-closing sequence（闭镜程序）。
- 人物口吻：林岳克制简短、苏晴外硬内软、夏栀活泼直接、顾清岚冷而自持、沈砚寡言、周航以“算过”为口头习惯、高远在女儿幻影前卸下防备；终章各分支（双亲/父线/母线/双亲未放行/第 200 层 Bad End）按原文情绪逐条译出，不合并、不删改。
- 未改动 `chapter_vol5.json` 或其他项目文件；未运行 Godot。
