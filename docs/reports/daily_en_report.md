# daily_en.json 本地化报告（2009 年 254 天 · 今日校园 / 今日城市气息）

- 源文件：`data/daily/city_2009.json`（`days` 共 254 天，2009-03-01 至 2009-11-09）
- 产物：`data/i18n/daily_en.json`（UTF-8，`ensure_ascii=False`，`indent=2`，末尾换行，61,468 字节）
- key 数：**508**（`daily.<date>.orig` + `daily.<date>.city`，254 × 2，无缺漏、无多余）
- 值结构：`<Speaker Name> (<place>): "<text>"`；源 place 为空时省略括号（共 113 条）

## 校验结果（PASS）

`zcode-python.exe` 校验通过：

| 检查项 | 结果 |
| --- | --- |
| 日期集合与 `city_2009.json` 的 254 天完全一致 | PASS |
| key 集合 = 508 个 `daily.<date>.orig/city` | PASS |
| 值非空、字符串、JSON 可解析 | PASS |
| 行格式 `Speaker (place): "text"` / `Speaker: "text"`、恰好一对英文双引号 | PASS（0 违规） |
| place 为空则无括号、非空则有括号 | PASS（0 违规） |
| text 长度 ≤ 110 字符 | PASS（最短 6 / 平均 59.2 / 最长 110） |
| 整行长度（含人名与场景） | 最短 25 / 平均 87.5 / 最长 160 |
| 去重后英文行数 | 363（源文本身有大量复用的日常句） |

## 命名对照（保持文件内一致，并对齐 `data/i18n/en.json` 已有角色名）

- 学生：同学甲/学生甲 = Student A；同学乙/学生乙 = Student B；同学丙 = Student C
- 主要角色：陈立 = Mr. Chen（正文称“陈老师”）；夏栀 = Xia Zhi；周航 = Zhou Hang；顾清岚 = Gu Qinglan（同学口中的“顾学姐” = Senior Gu）；林岳 = Lin Yue；苏晴 = Su Qing；钟怀远 = Dr. Zhong；沈砚 = Shen Yan；许闻 = Xu Wen；方岚/方医生 = Dr. Fang；夏棠 = Xia Tang；沈遥 = Shen Yao；林昼 = Lin Zhou；镜中的苏晴 = Mirror Su Qing；倒影·林昼 = Reflection Lin Zhou
- 校园/街坊：小卖部王姐/王姐 = Aunt Wang；食堂张阿姨 = Aunt Zhang；门卫老周 = Old Zhou；下棋大爷 = Chess Grandpa；老赵 = Old Zhao；赵婶 = Aunt Zhao；菜市场刘婶 = Aunt Liu；陈姨 = Aunt Chen；卖豆浆的王伯 = Old Wang；糖葫芦大爷 = Tanghulu Grandpa；修车师傅老秦/老秦 = Old Qin；店员小徐 = Clerk Xiao Xu；教导主任 = Dean of Students；研究员甲/乙 = Researcher A / B；阿杰 = Ah Jie
- 路人/摊主：Jogging Uncle、Tai Chi Grandma、Dad with Kid、Grocery Grandma、Girl Waiting for Bus、Old Man Waiting for Bus、Hospital Nurse、Strolling Auntie、Jogging Girl、Sideline Grandpa、Ballplayer、Grandpa with Grandson、Auntie in the Rain、Student in the Rain、Fishing Grandpa、Kite-Flying Auntie、Flower Girl、Neighbor、PE Teacher、Bus Driver、Ticket Clerk、Waiting-Room Auntie 等
- 源 57 个 speaker 合并为 53 个英文名，98 个 place（含空）译为 97 个英文场景短语；所有 source 文本均有译文（无遗漏、无未使用条目）

## 术语与口吻

- 2009 年小城校园口吻，学生/街坊日常口语，无现代网络词；如 Gaokao、Qilixiang / Yeh Hui-mei / Capricorn、Tanghulu、zongzi、No. 2 High、Linjiang、Mirror Shards、Mirror Hall、Summer Night Festival、Coming-of-Age Ceremony、Closing the mirror。
- 节气用通行英文名（Spring Equinox、Start of Summer、Grain Buds、Minor Heat、Major Heat、End of Heat、White Dew、Autumn Equinox、Cold Dew、Frost's Descent 等）；节日用通行名（Qingming、Dragon Boat Festival、Qixi、Mid-Autumn Festival、Double Ninth Festival、National Day、Teachers' Day 等）。
- 翻译为忠实意译，不增删信息；中文引号转自然英文单引号或直接表达，对话外层统一用英文双引号。

## 样例

```json
"daily.2009-03-01.orig": "Student A (classroom, before morning reading): \"Did you hear? A transfer student is coming today — third seat by the window.\"",
"daily.2009-03-01.city": "Chess Grandpa (stone table, slamming down pieces): \"Spring's here — my hands aren't stiff anymore. Three games today.\"",
"daily.2009-04-26.orig": "Mr. Chen (classroom, to parents): \"Gu Qinglan, you're the student council president. Set an example.\"",
"daily.2009-06-07.orig": "Student A (school gate): \"It's Gaokao! It's Gaokao!\"",
"daily.2009-10-15.orig": "Dr. Zhong (Mirror Hall): \"Lin Zhou. ...What if I told you closing the mirror might require you to stay?\"",
"daily.2009-11-07.orig": "Xu Wen (the Mirror Closing Site): \"The door's closed. ...Let's go back.\"",
"daily.2009-11-09.city": "Old Qin: \"Shen Yan? Few words, steady hands. If your bike breaks, go to him.\""
```

## 备注

- 构建与校验脚本为临时脚本（已放在系统临时目录，未写入仓库）；本次仅新增 `data/i18n/daily_en.json` 与 `docs/reports/daily_en_report.md`。
- `Loc`（`scripts/autoload/loc.gd`）按 `daily_<locale>.json` 自动加载，与 `daily.<date>.<field>` key 对应，无需改动代码。
