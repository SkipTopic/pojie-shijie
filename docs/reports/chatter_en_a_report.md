# chatter_en_a 本地化报告（NPC 日常闲聊英译 A）

- 产出文件：`data/i18n/chatter_en_a.json`
- 源文件：`data/daily/chatter_2009.json`（只读，未改动）
- 覆盖范围：`2009-03-01` 至 `2009-06-30`（含两端）
- 规模：**122 天 / 501 条**（3 月 125、4 月 124、5 月 127、6 月 125）

## 格式与做法

- flat JSON object，UTF-8 无 BOM，`ensure_ascii=False`，`indent=2`，LF 换行。
- key：`chatter.<date>.<index>`（index 为该条在当天数组中的 0 基下标，如 `chatter.2009-03-02.0`）。
- value：`<Speaker> (<place>): "<text>"`。本日期范围内 501 条的 `place` 均非空，全部保留括号；`cond` 均为空，无需条件处理。
- 每天第 0 条（共 122 条）沿用现有 `data/i18n/daily_en.json` 中 `daily.<date>.orig` 的译文（2009-05-17 说话人按本任务规范统一为 `the Dean`），其余 379 条按同一口吻新译。
- 说话人按任务给定表（Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Mr. Chen / Lin Yue / Su Qing / Dr. Zhong / Old Zhou / Aunt Wang / Aunt Zhang / the Dean / Chess Grandpa / Student A-C / Researcher A-B 等）；地点采用自然英文（classroom / school gate / Mirror Hall / old school building entrance / cafeteria / school store / dinner table / in the car / on the phone / Floor 20 / Riverside Park 等）。
- 文化词沿用游戏既有译法：高考 Gaokao、端午 Dragon Boat Festival、立夏 Start of Summer、小满 Grain Buds、镜界 Mirror World、镜屑 Mirror Shards、镜币 Mirror Coins。口吻为 2009 年小城校园/街坊口语，简短忠实，不增删原意，无现代网络词；外层台词引号统一为英文双引号，台词内引用用单引号。

## 自检结果（Python）

- 期望 key 501、实际 key 501；**缺失 0 / 多余 0 / 重复 0 / 空值 0**，顺序与源日期/下标一致。
- JSON 可正常重载；UTF-8 无 BOM；无 CRLF。
- 所有 value 无 CJK 及全角标点字符；非 ASCII 字符仅有破折号 `—`。
- 所有 value 匹配 `Speaker (Place): "text"`，外层引号成对；说话人前缀与源 `speaker` 全部对应；`place` 全部非空。
- 文件大小 54,418 字节；SHA-256 `04972db8bc05c9c3b9b53727a0a2754fb6bcd6ca8e4cb1588f0de5b7b6ef6bed`。
