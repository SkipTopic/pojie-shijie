# chatter_en_b 本地化报告（NPC 日常闲聊英译 B）

- 产出文件：`data/i18n/chatter_en_b.json`
- 源文件：`data/daily/chatter_2009.json`（只读，未改动）
- 覆盖范围：`2009-07-01` 至 `2009-11-09`（含两端）
- 规模：**132 天 / 586 条**（7 月 128、8 月 130、9 月 126、10 月 135、11 月 67）

## 格式

- flat JSON object，UTF-8 无 BOM，`ensure_ascii=False`，`indent=2`
- key：`chatter.<date>.<index>`（index 为当天数组 0 基下标，如 `chatter.2009-07-01.0`）
- value：`<Speaker> (<place>): "<text>"`；源 `place` 为空时省略括号（如 `chatter.2009-11-01.7`）
- `cond` 非空条目只译台词，不写入 cond（2009-11-01 第 7–12 条的 `【父 100%】` 等条件）

## 自检结果（Python）

- 期望 key 586、实际 key 586；**缺失 0 / 多余 0 / 重复 0 / 空值 0**
- JSON 可正常重载，文件无 BOM，LF 换行
- 所有 value 无 CJK 及全角标点字符
- 所有 value 均匹配 `Speaker: "text"` 或 `Speaker (Place): "text"`，括号与源 `place` 空/非空一一对应

## 译名与口吻约定

- 人物：按任务给定表（Lin Zhou / Xia Zhi / Gu Qinglan / Zhou Hang / Mr. Chen / Dr. Zhong / Dr. Fang / Shen Yan / Xu Wen / Gao Yuan / Xia Tang / Old Zhou / Aunt Wang / Chess Grandpa 等）；镜中角色用 Mirror Su Qing / Mirror Lin Yue / Mirror Xia Zhi，倒影用 `Reflection · Lin Zhou`，幻影用 `Phantom of the Old School Building`；夏栀对姐姐的昵称「小栀」作 `Xiao Zhi`。
- 地点：School Gate / Mirror Hall / Home / Phone / School Store / Internet Cafe Entrance / Riverside Park / In the Car / Repair Shop (Entrance) / Classroom / Clubroom / Auditorium / Sports Field / Laboratory / Floor N / Home in the Mirror / Reality / Keepsake / Keepsake / Memory / Mirror Closing Site 等。
- 文化词：节气用通用译名（Minor Heat / Major Heat / Start of Autumn / End of Heat / White Dew / Autumn Equinox / Cold Dew / Frost's Descent）；七夕 Qixi、中秋 Mid-Autumn Festival、重阳 Double Ninth Festival、寒暑假 summer break/winter break、成人礼 coming-of-age ceremony、闭镜 closing the mirror、夏夜祭 Summer Night Festival、校庆 school anniversary。
- 口吻为 2009 年小城校园/街坊口语，简短忠实，不增删原意，无现代网络词；文本内引号统一为单引号避免与外层英文双引号冲突。
