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
    ("npc_student_a", "同学甲", "Student A", "student_a", "school_walk", "高一（2）班同学", "Grade 10, Class 2"),
    ("npc_student_b", "同学乙", "Student B", "student_b", "school_walk", "高一（2）班同学", "Grade 10, Class 2"),
    ("npc_student_c", "同学丙", "Student C", "student_c", "school_walk", "高一（2）班同学", "Grade 10, Class 2"),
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
    # v1.15 学校 1 楼游走 NPC（学生：聊吃的 / 吐槽 / 游戏 / 小说漫画 / 音乐运动；office 老师）
    # v2.6：走廊学生用「非真实但有特点的称呼」（主角不认识他们）
    ("npc_school_food", "干饭同学", "The Foodie", "student_a", "school_1f", "高一（3）班 · 吃货", "Grade 10, Class 3 · Food lover"),
    ("npc_school_gamer", "游戏迷同学", "The Gamer", "student_b", "school_1f", "高一（4）班 · 游戏迷", "Grade 10, Class 4 · Gamer"),
    ("npc_school_complainer", "吐槽同学", "The Complainer", "student_c", "school_1f", "高一（3）班 · 爱吐槽", "Grade 10, Class 3 · Complainer"),
    ("npc_school_reader", "小说迷同学", "The Bookworm", "student_a", "school_1f", "高一（1）班 · 小说迷", "Grade 10, Class 1 · Novel lover"),
    ("npc_school_art", "安静的同学", "The Quiet One", "student_b", "school_1f", "高一（1）班 · 美术社", "Grade 10, Class 1 · Art club"),
    ("npc_school_sports", "运动健将同学", "The Athlete", "student_c", "school_1f", "高一（4）班 · 篮球队", "Grade 10, Class 4 · Basketball team"),
    ("npc_school_music", "耳机同学", "Headphones Kid", "student_b", "school_1f", "高一（2）班 · 音乐迷", "Grade 10, Class 2 · Music lover"),
    ("npc_school_anime", "漫画迷同学", "The Manga Fan", "student_a", "school_1f", "高一（3）班 · 漫画迷", "Grade 10, Class 3 · Manga fan"),
    ("npc_school_club", "社团达人同学", "The Club Regular", "student_c", "school_1f", "高一（2）班 · 社团积极分子", "Grade 10, Class 2 · Club enthusiast"),
    ("npc_teacher_zhou", "周老师", "Ms. Zhou", "town_walk_aunt", "school_1f_office", "语文老师", "Chinese teacher"),
    ("npc_teacher_he", "何老师", "Mr. He", "town_xu_clerk", "school_1f_office", "物理老师", "Physics teacher"),
]

# 学校游走 NPC 的每日轮换台词池：按 id + 日期确定性地选一条（每天不同；每条 = [(zh, en), ...]）
POOLS = {
    "npc_school_food": [
        [("今天食堂的红烧肉颜色特别亮，我一口气加了两份饭。", "The braised pork in the cafeteria looked so glossy today — I went back for a second plate of rice.")],
        [("校门口新摆了个炸串摊，放学去晚了可就没位置了。", "A new fried-skewer stall opened by the school gate. Get there late after school and there's no spot left.")],
        [("你说食堂的番茄炒蛋，到底是番茄多还是蛋多？我每次都要跟打饭阿姨理论。", "Tell me — in cafeteria tomato-and-egg, is there more tomato or more egg? I argue with the lunch lady every time.")],
        [("我妈昨天做了可乐鸡翅，我连汁都拌饭吃了。", "My mom made cola chicken wings yesterday. I poured the sauce over my rice and finished every bite.")],
        [("小卖部新进了一种辣条，辣得我下午上课一直在灌水。", "The school shop got a new kind of spicy strip. It was so hot I kept gulping water all afternoon.")],
        [("等会儿去食堂不？听说今天有糖醋里脊。", "Heading to the cafeteria later? I heard they've got sweet-and-sour pork today.")],
    ],
    "npc_school_gamer": [
        [("昨晚我玩《天穹战线》玩到十二点，今天早读差点睡过去。", "I played Skyline Frontline until midnight last night. I nearly fell asleep during morning reading.")],
        [("新出的《幻境冒险》你玩了没？听说通关能拿到隐藏翅膀。", "Have you tried the new Illusion Quest? They say clearing it gives you hidden wings.")],
        [("我最近在《指尖农场》里种了一整片向日葵，就等成熟了。", "I planted a whole field of sunflowers in Finger Farm. Just waiting for them to ripen.")],
        [("网吧老板说新装了款赛车游戏，周末要不要去看看？", "The net café owner says he installed a new racing game. Want to check it out this weekend?")],
        [("《星海战线》更新了新地图，我昨晚连输三把。", "Star Sea Frontline added a new map. I lost three matches in a row last night.")],
        [("你平时玩什么游戏？借我参考参考，最近实在没什么新游戏玩。", "What games do you usually play? Give me some ideas — there's nothing new to play lately.")],
    ],
    "npc_school_complainer": [
        [("陈老师今天又拖堂了五分钟，我的课间全泡汤了。", "Mr. Chen ran over by five minutes again. There goes my whole break.")],
        [("这周的卷子怎么又加了一张？出题老师不睡觉的吗？", "Why did they add another worksheet this week? Does the test writer ever sleep?")],
        [("作业堆得比我的课本还高，我不想活了……开玩笑的。", "My homework is stacked higher than my textbooks. I want to give up... just kidding.")],
        [("食堂的队排得跟不要钱似的，等轮到我菜都凉了。", "The cafeteria line is like they're giving food away. By the time it's my turn, everything's cold.")],
        [("早读为什么要站着？我站着也能睡着。", "Why do we have to stand for morning reading? I can fall asleep standing up.")],
        [("学校这破广播天天放同一首歌，耳朵都要起茧了。", "The school radio plays the same song every day. My ears are getting calluses.")],
    ],
    "npc_school_reader": [
        [("我最近在看一本《镜城纪事》，里面的城市每天夜里都会换一条街。", "I'm reading a novel called Chronicles of Mirror City — every night the city swaps out one of its streets.")],
        [("《长夜行舟》里那个船夫太帅了，我昨天看到半夜三点。", "The boatman in Long Night Voyage is so cool. I read until three in the morning yesterday.")],
        [("图书馆新进了几本奇幻小说，借书卡都快被我刷烂了。", "The library got a few new fantasy novels. I've nearly worn out my library card.")],
        [("你说《云上书院》的结局到底什么意思？我想了整整一晚上。", "What did the ending of The Academy Above the Clouds mean? I thought about it all night.")],
        [("要是有本小说写我们学校就好了，肯定比课本有意思。", "I wish someone would write a novel about our school. It'd definitely be more interesting than textbooks.")],
        [("别告诉老师，我抽屉里藏着一本小说，下课才敢翻两页。", "Don't tell the teacher — I've got a novel hidden in my desk. I only dare to read two pages between classes.")],
    ],
    "npc_school_art": [
        [("新买的贴纸好看吧？我贴在笔记本最后面了。", "Nice new stickers, right? I stuck them on the last page of my notebook.")],
        [("美术课画的素描被老师贴在走廊上了，我有点不好意思。", "My art class sketch got put up in the hallway by the teacher. I'm a little embarrassed.")],
        [("你看过《风与纸飞机》那本漫画吗？画风我特别喜欢。", "Have you read the manga Wind and Paper Planes? I really love the art style.")],
        [("我攒了两个星期的零花钱，买了一盒三十六色的彩铅。", "I saved my pocket money for two weeks and bought a 36-color set of colored pencils.")],
        [("手抄报还差一块没画完，放学后得留下来补。", "I still have one corner of my hand-drawn poster left. I'll have to stay after school to finish it.")],
        [("听说明天要检查教室布置，我们班的墙报可不能输。", "I heard they're checking classroom decorations tomorrow. Our class wall poster can't lose.")],
    ],
    "npc_school_sports": [
        [("体育课今天测一百米，我差点跑岔气。", "We ran the 100-meter dash in PE today. I nearly ran myself sick.")],
        [("放学去操场打两场篮球？人不够我再叫几个。", "Want to play a couple of basketball games after school? I'll grab a few more people if we're short.")],
        [("小卖部的冰棍涨价了，不过打完球来一根还是爽。", "The ice pops at the school shop went up in price, but one after basketball still hits the spot.")],
        [("昨天看了一场球赛重播，最后那球进得我都跳起来了。", "I watched a match replay yesterday. That last shot made me jump out of my seat.")],
        [("运动鞋鞋带又断了，我妈说再断就不给我买了。", "My sneaker lace snapped again. Mom says if it happens once more she's not buying me new ones.")],
        [("体育老师今天心情好，放我们打了半节课自由活动。", "The PE teacher was in a good mood today and let us play freely for half the class.")],
    ],
    "npc_school_music": [
        [("昨晚电台放了首新歌，我拿复读机录下来了，音质还行。", "The radio played a new song last night. I recorded it on my cassette player — the sound's not bad.")],
        [("我新买了一盘磁带，A 面第一首特别适合晚自习听。", "I bought a new cassette. The first song on side A is perfect for evening study.")],
        [("音乐课要交合唱练习，我五音不全可怎么办。", "We have to hand in a choir practice for music class. What do I do when I'm totally tone-deaf?")],
        [("学校广播站好像在招播音员，你要不要去试试？", "The school radio station seems to be recruiting announcers. Want to give it a try?")],
        [("你听过《风铃与旧车站》那张专辑吗？整张都很好听。", "Have you heard the album Wind Chimes and the Old Station? The whole thing is great.")],
        [("我最近在练吉他，手指头按弦按得全是印子。", "I've been practicing guitar lately. My fingertips are covered in string marks.")],
    ],
    "npc_school_anime": [
        [("这周的《少年冒险王》出了新一话，主角居然学会新招式了。", "The new chapter of Young Adventurer King is out this week. The hero actually learned a new move.")],
        [("昨晚的动画片更新了！可惜我家电视信号不好，卡了三次。", "The anime updated last night! Too bad my TV signal is bad — it froze three times.")],
        [("我画了个自己的原创角色，虽然比例有点歪。", "I drew my own original character. The proportions are a bit off, though.")],
        [("你说漫画里那种会发光的剑，现实里真的有人能造出来吗？", "Do you think anyone could make a glowing sword like in the manga in real life?")],
        [("放学别急着走，我想跟你讨论下最新一话的剧情。", "Don't rush off after school — I want to talk about the latest chapter with you.")],
        [("小卖部有卖那种一块钱一包的卡牌，我抽到了隐藏款！", "The school shop sells those one-yuan card packs. I pulled a hidden rare!")],
    ],
    "npc_school_club": [
        [("魔术部最近好像在准备新节目，门口总是有人探头探脑。", "The Magic Club seems to be preparing something new. People keep peeking at their door.")],
        [("你加了哪个社团？我还在纠结，感觉每个都挺有意思的。", "Which club did you join? I'm still deciding — they all look fun.")],
        [("电脑室的机子好老，开个网页都要等半天。", "The computers in the computer room are so old. Opening a webpage takes forever.")],
        [("昨天路过社团部门，听见里面在排练，声音还挺大。", "I passed the club hallway yesterday and heard rehearsals inside. Pretty loud.")],
        [("招募海报贴出来好几天了，报名表却没几个人拿。", "The recruitment posters have been up for days, but hardly anyone took a sign-up sheet.")],
        [("要不我们一起报个社团？总比放学直接回家有意思。", "Want to join a club together? It beats going straight home after school.")],
    ],
    "npc_teacher_zhou": [
        [("作文本收上来了，有几个人的字我得凑近了才认得出来。", "I've collected the composition notebooks. I have to lean in close to read some handwriting.")],
        [("走廊里别跑，慢点走，上课铃还没响呢。", "No running in the hallway. Walk slowly — the bell hasn't rung yet.")],
        [("昨天那篇阅读理解，全班有一半人没看懂作者想说什么。", "Half the class missed what the author meant in yesterday's reading comprehension.")],
        [("办公室里刚泡了茶，你们这些孩子跑来跑去小心烫着。", "I just made tea in the office. You kids running around be careful not to get burned.")],
        [("古诗背不下来，就多念几遍，别光盯着表等下课。", "If you can't memorize the poem, read it a few more times. Don't just stare at the clock waiting for class to end.")],
        [("你最近状态还可以，继续保持，别偏科。", "You've been doing okay lately. Keep it up, and don't neglect any subject.")],
    ],
    "npc_teacher_he": [
        [("作业交齐了吗？没交的课代表记名字。", "Is everyone's homework in? Class rep, write down whoever didn't hand it in.")],
        [("上课铃都响了，还在走廊里晃什么？快回教室。", "The bell already rang. What are you doing wandering the hallway? Get back to class.")],
        [("这次小测平均分不太理想，回头我要好好讲讲错题。", "The average on this quiz isn't great. I'll go over the mistakes carefully later.")],
        [("办公室的门轻点推，粉笔灰都飞起来了。", "Push the office door gently. You're kicking up chalk dust.")],
        [("你们班最近挺活跃啊，课间声音整层楼都听得见。", "Your class has been lively lately. You can hear them from the whole floor during breaks.")],
        [("别总想着玩，先把今天的错题订正了。", "Don't always think about playing. Correct today's mistakes first.")],
    ],
}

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
            ("林昼来啦？要什么自己拿，跟阿姨说一声。", "Lin Zhou! Take whatever you need and just tell me."),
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
        # 每日轮换台词池（学校游走 NPC）：pools = [{id, lines}]，运行期按 id+日期选一条
        pools = []
        for pi, pool_lines in enumerate(POOLS.get(nid, [])):
            lines = []
            for li, (zh, en) in enumerate(pool_lines):
                key = "npc.%s.p%d.%d" % (nid, pi, li)
                lines.append({"speaker": nid, "text": zh, "key": key})
                npc_en[key] = en
            pools.append({"id": "p%d" % pi, "lines": lines})
        doc = {
            "id": nid, "name": zh_name, "name_en": en_name, "model": model, "place": place,
            "role": role_zh, "role_en": role_en,
            "entries": entries, "default": default,
        }
        if pools:
            doc["pools"] = pools
        fn = nid + ".json"
        json.dump(doc, open(os.path.join(OUT_DIR, fn), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        files.append(fn)
        total_entries += len(entries) + len(pools)
        total_lines += sum(len(e["lines"]) for e in entries) + len(default) + sum(len(p["lines"]) for p in pools)

    index = {"version": 1, "folder": "data/npc_dialogues/",
             "desc": "NPC 日期对话档案：NPC 被激活后先看今天日期（TimeSystem），再取 from<=日期<=to 的条目台词；没有则用 default",
             "files": files}
    json.dump(index, open(os.path.join(OUT_DIR, "index.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    json.dump(npc_en, open(os.path.join(I18N_DIR, "npc_en.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("NPC dialogues built: %d npcs, %d entries, %d lines, %d en keys" % (len(files), total_entries, total_lines, len(npc_en)))


if __name__ == "__main__":
    main()
