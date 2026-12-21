# 第四卷（chapter_vol4）对白英译报告

- 源文件：`data/dialogues/chapter_vol4.json`（第五章 · 倒计时；22 个场景 / 544 行 / 3 组选项）
- 输出目录：`tools/i18n_src/`
- 输出格式：flat JSON object，UTF-8 无 BOM，`ensure_ascii=False`，key 与 `merge_dialogue_i18n.py` 的 `required_keys()` 规则一致
- 翻译范围：541 条非选项正文 + 3 组选项共 9 条选项文本 + 7 条 reply（3 组选项中的 7 个选项带 reply），合计 **557 个 key**

## 文件清单

| 文件 | 场景 | 场景数 | key 数 |
|---|---|---:|---:|
| `tools/i18n_src/dialogue_en_vol4_a.json` | c5_01_01, c5_01_02, c5_01_03, c5_01_04, c5_02_01, c5_02_02 | 6 | 105 |
| `tools/i18n_src/dialogue_en_vol4_b.json` | c5_03_01, c5_04_01, c5_04_02, c5_04_03, c5_05_01, c5_05_02 | 6 | 158 |
| `tools/i18n_src/dialogue_en_vol4_c.json` | c5_05_03, c5_06_01, c5_07_01, c5_08_01, c5_08_02 | 5 | 190 |
| `tools/i18n_src/dialogue_en_vol4_d.json` | c5_08_03, c5_08b_01, c5_08c_01, c5_09_01, c5_09_02 | 5 | 104 |
| **合计** | 22 个场景 | **22** | **557** |

## 校验结果

用 Python 逐场景生成 required keys 并与四个文件合并后的字典比对：

- 必需 key：557；已译：557；缺失：0；多余：0；空值：0 → **VOL4_OK**
- 与 `tools/merge_dialogue_i18n.py` 的 `required_keys()`（`dlg.c5_*` 部分 557 个 key）交叉比对：missing 0 / extra 0
- 4 个文件均为合法 JSON、UTF-8 无 BOM、无重复 key；值中无残留中文字符
- 选项 key：`dlg.c5_04_02.012.{c0,c1,c2,r1,r2}`、`dlg.c5_08_02.037.{c0,c1,c2,r0,r1,r2}`、`dlg.c5_09_01.012.{c0,c1,c2,r1,r2}`；无 reply 的选项未输出 `r<j>`

## 翻译约定

- 人名与专名按任务给定译法：Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Chen Li (Mr. Chen) / Lin Yue / Su Qing / Zhong Huaiyuan (Dr. Zhong) / Fang Lan (Dr. Fang) / Gao Yuan / Gao Xiaoman / Xu Wen / Shen Yan / Xia Tang / Gu Qingyan / Student A-C；Linjiang No.2 High、the old school building、the Mirror World、Mirror Hall、Mirror Shard(s)、Mirror Key、Captain、Cracked Mirror、Mirror Core、the school anniversary、the coming-of-age ceremony、National Day、Mid-Autumn Festival、Senior Year 3。
- 渠道前缀保留句首并译为英文括号前缀：`(Outside the door)`、`(Voice far away)`、`(Text)`、`(Class group)`、`(Echo)`、`(Comms)`。
- 省略号统一 `…`，破折号统一 `—`；引语使用单引号（与既有 `data/i18n/dialogue_en.json` 风格一致）。
- 其他一致性译名：mirror-cocoon threads（镜茧丝）、Reflection（倒影）、longevity noodles（长寿面）、student badge（校牌）、orange-red hair tie（橙红头绳）、Little Zhou（小昼）、Zhizhi（栀栀）。
