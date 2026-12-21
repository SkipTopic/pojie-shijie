# -*- coding: utf-8 -*-
"""生成 NPC 日期对话档案 data/npc_dialogues/ 与英译 data/i18n/npc_en.json
用法：python tools/build_npc_dialogues.py

规则（作者 2026-12-21 口述）：
  - 所有 NPC 对话内容全部放在 data/npc_dialogues/ 文件夹里：一个 NPC 一个文件 + index.json
  - 每个 NPC 文件：id / name / model / entries[{from, to, lines[{speaker,text,key}]}] / default[...]
  - 运行期：NPC 被激活（玩家对话 / 旁听）→ 向 TimeSystem 询问今天日期 → 在档案里找 from<=今天<=to 的条目 → 播对应台词；没有则播 default
  - 具体日期台词来自作者提供的 254 天城市气息/闲聊（data/daily/city_2009.json、chatter_2009.json）及其英译；
    季节/区间台词与本文件中的默认台词为按作者设定补充的日常对话（带英译）
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "data", "npc_dialogues")
I18N_DIR = os.path.join(ROOT, "data", "i18n")

QUOTE_RE = re.compile(r'^.*?:\s*"(.*)"\s*$', re.S)


def strip_en(s):
    m = QUOTE_RE.match(s or "")
    return m.group(1) if m else (s or "")


NPCS = [
    # id, 中文名, 英文名, 模型, 出没地点, 身份（中/英）
    ("npc_student_a", "同学甲", "Student A", "student_a", "school_walk", "高二（2）班同学", "Class 2-2"),
    ("npc_student_b", "同学乙", "Student B", "student_b", "school_walk", "高二（2）班同学", "Class 2-2"),
    ("npc_student_c", "同学丙", "Student C", "student_c", "school_walk", "高二（2）班同学", "Class 2-2"),
    ("npc_wang_jie", "王姐", "Aunt Wang", "town_wang_jie", "supermarket", "超市老板娘", "Supermarket owner"),
    ("npc_xu_clerk", "店员小徐", "Xu the Clerk", "town_xu_clerk", "supermarket", "超市店员", "Supermarket clerk"),
    ("npc_liu_shen", "菜市场刘婶", "Aunt Liu", "town_liu_shen", "supermarket", "菜摊摊主", "Vegetable stall keeper"),
    ("npc_lao_zhao", "老赵", "Old Zhao", "town_lao_zhao", "plaza", "面摊老板", "Noodle stall owner"),
    ("npc_chess_grandpa", "下棋大爷", "Chess Grandpa", "town_chess_grandpa", "plaza", "广场棋友", "Plaza chess player"),
    ("npc_walk_aunt", "散步阿姨", "Strolling Aunt", "town_walk_aunt", "plaza", "广场常客", "Plaza regular"),
    ("npc_grandpa_kid", "带孙子的爷爷", "Grandpa with Grandson", "town_grandpa_kid", "plaza", "广场常客", "Plaza regular"),
    ("npc_fishing_grandpa", "钓鱼大爷", "Fishing Grandpa", "town_fishing_grandpa", "park", "江边钓客", "Riverside angler"),
    ("npc_kite_aunt", "放风筝的阿姨", "Kite Aunt", "town_kite_aunt", "park", "公园常客", "Park regular"),
    ("npc_jog_uncle", "晨跑大叔", "Jogging Uncle", "town_jog_uncle", "park", "晨跑的人", "Morning jogger"),
]

# 作者数据里 city/chatter 的说话人中文名 → npc id（用于自动抽取“某年某月某日说什么”）
SPEAKER_TO_NPC = {
    "同学甲": "npc_student_a", "同学乙": "npc_student_b", "同学丙": "npc_student_c",
    "王姐": "npc_wang_jie", "店员小徐": "npc_xu_clerk", "菜市场刘婶": "npc_liu_shen",
    "老赵": "npc_lao_zhao", "下棋大爷": "npc_chess_grandpa", "散步阿姨": "npc_walk_aunt",
    "带孙子的爷爷": "npc_grandpa_kid", "钓鱼大爷": "npc_fishing_grandpa",
    "放风筝的阿姨": "npc_kite_aunt", "晨跑大叔": "npc_jog_uncle",
}

# 补充的季节/区间台词 + 默认台词 + 旁听（多人）条目： (entry_id, from, to, [(speaker, zh, en), ...])
AUTHORED = {
    "npc_student_a": {
        "extra": [
            ("pair_mock", "2009-03-05", "2009-03-05", [
                ("npc_student_a", "明天就摸底考了，你复习到哪儿了？", "Placement test tomorrow — how far have you reviewed?"),
                ("npc_student_b", "别问，问就是刚翻开第一页。", "Don't ask. Let's just say I just opened page one."),
            ]),
            ("pair_midterm", "2009-04-20", "2009-04-20", [
                ("npc_student_a", "期中卷最后一道大题你写完了吗？", "Did you finish the last question on the midterm?"),
                ("npc_student_b", "写是写完了，对不对就不知道了。", "I finished it. Whether it's right is another matter."),
            ]),
        ],
        "ranges": [
            ("spring", "2009-03-02", "2009-04-30", [
                ("你听说了吗？林昼以前好像在别的学校待过……转学生就是神秘。", "Did you hear? Lin Zhou seems to have gone to another school before... Transfer students are always mysterious."),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("最近走廊里老有人传，说旧校舍晚上亮灯。", "People in the hallway keep saying the old building's lights are on at night."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("暑假过半了，作业一个字没动。你呢？", "Half the summer's gone and I haven't touched my homework. You?"),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("高三了，走廊里连打闹的人都少了。", "Senior year — even the hallway sounds quieter."),
            ]),
        ],
        "default": [
            ("哎，林昼！今天也来走廊透气？", "Hey, Lin Zhou! Taking a breather in the hallway too?"),
            ("下节课是数学，陈老师又要提问了，快回教室吧。", "Math next — Mr. Chen is going to quiz us again. Let's get back."),
        ],
    },
    "npc_student_b": {
        "ranges": [
            ("spring", "2009-03-02", "2009-04-30", [
                ("陈老师今天又拖堂了……下节是体育课啊！", "Mr. Chen ran over again... and PE is next!"),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("听说高三的学长学姐们快高考了，好紧张。", "The seniors are taking the big exam soon. I'm nervous for them."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("这么热的天，真不想来补课。", "Too hot. I really don't want to come to summer classes."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("高三的走廊好安静，我都不敢大声说话。", "The senior hallway is so quiet. I don't dare talk loudly."),
            ]),
        ],
        "default": [
            ("同学，让一下，我赶着去小卖部。", "Excuse me, coming through — I'm heading to the shop."),
        ],
    },
    "npc_student_c": {
        "ranges": [
            ("spring", "2009-03-02", "2009-04-30", [
                ("小卖部新到了一批干脆面，要不要一起去？", "The shop just got a new batch of crispy noodles. Coming?"),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("等高考完，我一定要睡三天三夜。", "After the big exam, I'm sleeping for three days straight."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("暑假计划：空调、西瓜、漫画，一样都不能少。", "Summer plan: AC, watermelon, comics. All essential."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("高三第一次月考，你准备好了吗？", "First monthly exam of senior year — ready?"),
            ]),
        ],
        "default": [
            ("走廊尽头的自动贩卖机又坏了。", "The vending machine at the end of the hall is broken again."),
        ],
    },
    "npc_wang_jie": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("新到的教辅在门口那排货架，自己翻。", "The new workbooks are on the rack by the door. Browse all you like."),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("天热了，冰柜里的绿豆冰棍给你留了两根。", "It's getting hot. I saved you two mung bean popsicles in the freezer."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("暑假进货多，西瓜管够，别中暑了。", "Summer stock is in — plenty of watermelon. Don't get heatstroke."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("开学啦？笔和本子要不要，阿姨给你算便宜点。", "School's back? Need pens and notebooks? I'll give you a discount."),
            ]),
        ],
        "default": [
            ("小昼来啦？要什么自己拿，跟阿姨说一声。", "Lin Zhou! Take whatever you need and just tell me."),
            ("咖啡在收银台旁边那格，今天刚补的货。", "The coffee's on the shelf by the counter — just restocked today."),
        ],
    },
    "npc_xu_clerk": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("要买教辅吗？语文阅读、数学大题都在右边第三排。", "Looking for workbooks? Chinese reading and math are in the third aisle on the right."),
            ]),
            ("exam_days", "2009-06-07", "2009-06-08", [
                ("高考那两天，店里的矿泉水都卖空了。", "On the exam days, we sold out of bottled water."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("暑假学生多，冷饮一天要补三次货。", "Lots of students in summer — I restock cold drinks three times a day."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("新学期的文具礼包在收银台旁边。", "New-term stationery packs are by the checkout."),
            ]),
        ],
        "default": [
            ("欢迎光临，慢慢看。", "Welcome in. Take your time."),
        ],
    },
    "npc_liu_shen": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("香椿刚上市，炒鸡蛋香得很，来一把？", "Toon shoots are in season — great with eggs. Want a bunch?"),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("端午快到了，粽叶要不要？我这儿有新鲜的。", "Dragon Boat Festival is coming. Need reed leaves? Mine are fresh."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("西瓜沙瓤的，不甜不要钱。", "Watermelons are mealy and sweet — free if they're not!"),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("板栗刚出锅，热乎的，捧一把走。", "Chestnuts just came out of the pot. Grab a bag while they're hot."),
            ]),
        ],
        "default": [
            ("今天的菜新鲜，随便挑。", "Today's vegetables are fresh. Pick whatever you like."),
        ],
    },
    "npc_lao_zhao": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("牛肉面加蛋不要香菜——是你吧？老规矩。", "Beef noodles, egg, no cilantro — that's you, right? The usual."),
            ]),
            ("exam_days", "2009-06-07", "2009-06-08", [
                ("高考两天，面摊开到考完最后一科。", "For the two exam days, my stall stays open till the last paper's done."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("天热，凉面卖得快。要不要来一碗？", "Hot days — cold noodles go fast. Want a bowl?"),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("秋凉了，汤面热乎，多喝两口汤。", "Autumn's chilly. Hot noodle soup — finish the broth."),
            ]),
        ],
        "default": [
            ("来啦？先坐，面马上就好。", "Here you are? Sit down, noodles will be ready in a moment."),
        ],
    },
    "npc_chess_grandpa": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("小同学，会下象棋吗？不会？那爷爷教你两招。", "Young man, do you play chess? No? Then let me teach you a move or two."),
            ]),
            ("may_june", "2009-05-01", "2009-06-30", [
                ("天长了，吃过晚饭还能杀两盘。", "Days are longer now — two games after dinner, easy."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("树荫底下最凉快，来，坐这儿看棋。", "The shade under the tree is coolest. Sit here and watch."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("秋风一吹，棋子都冰手。来，将你一军！", "Autumn wind makes the pieces cold. There — check!"),
            ]),
        ],
        "default": [
            ("观棋不语真君子啊，小伙子。", "A true gentleman watches in silence, young man."),
        ],
    },
    "npc_walk_aunt": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("春天风大，出来走走，把骨头活动开。", "Windy spring days — good for a walk to loosen up."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("傍晚凉快了，广场上跳舞的人可多了。", "Evenings are cooler. So many people dancing in the plaza."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("天凉了，小姑娘小伙子都要加件外套。", "Getting chilly — young folks should add a jacket."),
            ]),
        ],
        "default": [
            ("吃了没？散步好，散步身体好。", "Eaten yet? Walking is good — good for your health."),
        ],
    },
    "npc_grandpa_kid": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("慢点跑！别摔着……现在的孩子，一刻都闲不住。", "Slow down! Don't fall... Kids these days never sit still."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("放暑假了，天天缠着我要吃冰棍。", "Summer holiday — he pesters me for popsicles every day."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("开学了，总算能清净一会儿喽。", "School's back — finally a bit of peace and quiet."),
            ]),
        ],
        "default": [
            ("这孩子，又去追鸽子了……", "That kid, chasing pigeons again..."),
        ],
    },
    "npc_fishing_grandpa": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("春江水暖，鱼还在打盹呢。急不得。", "The river's warm, but the fish are still dozing. No rush."),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("夏天鱼肥，就是太阳太毒，晒得人发昏。", "Fish are fat in summer, but the sun is brutal."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("秋天鱼口好，一上午能钓小半桶。", "Autumn's the best time to fish — half a bucket in a morning."),
            ]),
        ],
        "default": [
            ("嘘——别出声，浮漂动了。", "Shh — quiet, the float's moving."),
        ],
    },
    "npc_kite_aunt": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("春风正好，风筝放得老高！", "The spring breeze is perfect — the kite's flying so high!"),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("夏夜江风大，风筝线都拉不住。", "Summer night wind is strong — hard to hold the kite string."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("秋天风高，线容易断，得看紧了。", "Autumn winds are high; the string snaps easily — keep a close eye."),
            ]),
        ],
        "default": [
            ("小心线，别缠到树上去了。", "Careful with the string — don't get it tangled in the trees."),
        ],
    },
    "npc_jog_uncle": {
        "ranges": [
            ("spring", "2009-03-01", "2009-04-30", [
                ("早起跑两圈，一天都有精神！", "Two laps in the morning and you're sharp all day!"),
            ]),
            ("summer", "2009-07-01", "2009-08-31", [
                ("天热，得赶在太阳出来前跑完。", "Hot days — better finish before the sun's up."),
            ]),
            ("autumn", "2009-09-01", "2009-11-09", [
                ("秋高气爽，跑步最舒服的季节。", "Crisp autumn air — the best season for a run."),
            ]),
        ],
        "default": [
            ("年轻人，多运动，别老坐着！", "Young man, move more — don't sit around all day!"),
        ],
    },
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    chatter = json.load(open(os.path.join(ROOT, "data", "daily", "chatter_2009.json"), encoding="utf-8"))["days"]
    city = json.load(open(os.path.join(ROOT, "data", "daily", "city_2009.json"), encoding="utf-8"))["days"]
    chatter_en = json.load(open(os.path.join(I18N_DIR, "chatter_en.json"), encoding="utf-8"))
    daily_en = json.load(open(os.path.join(I18N_DIR, "daily_en.json"), encoding="utf-8"))

    # 1) 从作者数据抽取具体日期台词：npc_id -> {date: [(zh, en, source)]}
    dated = {n[0]: {} for n in NPCS}
    for date, arr in chatter.items():
        for i, it in enumerate(arr):
            sp = it.get("speaker", "")
            if sp not in SPEAKER_TO_NPC or it.get("cond", ""):
                continue
            nid = SPEAKER_TO_NPC[sp]
            if nid.startswith("npc_student_") or sp == "下棋大爷":
                en = strip_en(chatter_en.get("chatter.%s.%d" % (date, i), ""))
                dated[nid].setdefault(date, []).append((it.get("text", ""), en, "chatter"))
    for date, v in city.items():
        c = v.get("city") or {}
        sp = c.get("speaker", "")
        if sp not in SPEAKER_TO_NPC:
            continue
        nid = SPEAKER_TO_NPC[sp]
        en = strip_en(daily_en.get("daily.%s.city" % date, ""))
        dated[nid].setdefault(date, []).append((c.get("text", ""), en, "city"))

    npc_en = {}
    files = []
    total_entries = 0
    total_lines = 0
    for (nid, zh_name, en_name, model, place, role_zh, role_en) in NPCS:
        entries = []
        # 具体日期条目（作者数据）
        for date in sorted(dated[nid].keys()):
            lines = []
            for i, (zh, en, src) in enumerate(dated[nid][date]):
                key = "npc.%s.%s.%d" % (nid, date.replace("-", ""), i)
                lines.append({"speaker": nid, "text": zh, "key": key})
                npc_en[key] = en or zh
            entries.append({"id": "d" + date.replace("-", ""), "from": date, "to": date, "source": "data", "lines": lines})
        # 补充的旁听/多人条目
        au = AUTHORED.get(nid, {})
        for (eid, f, t, lines_src) in au.get("extra", []):
            lines = []
            for i, (spk, zh, en) in enumerate(lines_src):
                key = "npc.%s.%s.%d" % (nid, eid, i)
                lines.append({"speaker": spk, "text": zh, "key": key})
                npc_en[key] = en
            entries.append({"id": eid, "from": f, "to": t, "source": "authored", "lines": lines})
        # 补充的季节/区间条目
        for (eid, f, t, lines_src) in au.get("ranges", []):
            lines = []
            for i, (zh, en) in enumerate(lines_src):
                key = "npc.%s.%s.%d" % (nid, eid, i)
                lines.append({"speaker": nid, "text": zh, "key": key})
                npc_en[key] = en
            entries.append({"id": eid, "from": f, "to": t, "source": "authored", "lines": lines})
        default = []
        for i, (zh, en) in enumerate(au.get("default", [])):
            key = "npc.%s.default.%d" % (nid, i)
            default.append({"speaker": nid, "text": zh, "key": key})
            npc_en[key] = en
        doc = {
            "id": nid, "name": zh_name, "name_en": en_name, "model": model, "place": place,
            "role": role_zh, "role_en": role_en,
            "entries": entries, "default": default,
        }
        fn = nid + ".json"
        json.dump(doc, open(os.path.join(OUT_DIR, fn), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        files.append(fn)
        total_entries += len(entries)
        total_lines += sum(len(e["lines"]) for e in entries) + len(default)

    index = {"version": 1, "folder": "data/npc_dialogues/",
             "desc": "NPC 日期对话档案：NPC 被激活后先看今天日期（TimeSystem），再取 from<=日期<=to 的条目台词；没有则用 default",
             "files": files}
    json.dump(index, open(os.path.join(OUT_DIR, "index.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    json.dump(npc_en, open(os.path.join(I18N_DIR, "npc_en.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("NPC dialogues built: %d npcs, %d entries, %d lines, %d en keys" % (len(files), total_entries, total_lines, len(npc_en)))


if __name__ == "__main__":
    main()
