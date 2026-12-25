# -*- coding: utf-8 -*-
"""生成对白翻译文件 data/i18n/dialogue_en.json（初译；新增语言可在此加字典并 build("<code>", ...)）。
用法：python tools/build_i18n_dialogue.py
校验：每个场景行数与 dialogue JSON 一致；选项场景用 dict {"c0","r0","c1","r1"}。
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DLG_FILES = ["data/dialogues/chapter0.json", "data/dialogues/chapter1.json", "data/dialogues/chapter2.json"]

EN = {
"lab_broadcast": [
"A fluorescent tube in the underground corridor flickers once, then steadies. The hem of a white lab coat brushes past a cold metal handrail.",
"…Mirror Room 3. Mirror Room 3.",
"[PA] Attention, all researchers. The Mirror Synchronization Experiment will begin in ten minutes.",
"[PA] All scientists, please assemble in Mirror Room 3. Repeat: all scientists to Mirror Room 3.",
"The day has finally come.",
"He slips his hands into his pockets, then pulls them out. A thin layer of sweat coats his palms.",
"The Mirror Key is in place… It should be fine this time, right?",
"At the end of the corridor, a sliver of cold white light leaks from the door of Mirror Room 3.",
"All right. Don't be nervous, Xu Wen. You're here to witness history.",
],
"lab_fanglan": [
"Fang Lan leans against the corridor wall, clutching a stack of printouts, her brow tightly furrowed.",
"Dr. Fang? Why are you still here? The announcement has already called everyone once.",
"The readings from Mirror Room 3 spiked again last night.",
"Spiked? …Has Dr. Zhong seen the report?",
"He has. He says the instruments are damp and told me not to scare myself before the experiment.",
"The people upstairs only want results. If the data looks off, they call it noise.",
"But the previous trial runs were all stable…",
"I don't take that as a good sign.",
"Xu Wen, stand a little farther away later. Don't mind me nagging.",
{"c0": "Maybe it's just instrument error.",
 "r0": "Fang Lan stops arguing. She folds the report and tucks it into his chest pocket: 'Then keep it with you, and stand back.'",
 "c1": "You're too nervous.",
 "r1": "Fang Lan gives a cold laugh and turns to leave first: 'I hope you're right, and I'm just too nervous.'"},
],
"lab_gaoyuan": [
"Gao Yuan hurries up from behind and claps Xu Wen on the shoulder, his eyes gleaming behind his glasses.",
"Xu Wen! Can you feel it? The atmosphere today—it's groundbreaking!",
"Dr. Gao, please keep your voice down… The corridor echoes.",
"So what if it echoes? After today, they'll have to rewrite the textbooks because of us!",
"If the Mirror World can be opened stably, think about what that means!",
"What… does it mean?",
"For the first time, humanity has its hand on the doorknob of another world!",
"Listen to that. How exciting! I've waited my whole life for this moment.",
"But Dr. Fang seems worried. She says the readings are unstable.",
"Her? Too conservative. A little wobble past the decimal point and she cries doomsday.",
"Come on, let's go. If we're late, the Doctor will glare at us!",
],
"lab_zhong": [
"Zhong Huaiyuan stands at the door of Mirror Room 3, looking down at the clipboard in his hands. Hearing footsteps, he looks up.",
"Xu Wen, you're here. Once inside, check the Mirror Key's straps first.",
"Yes. Four straps. I calibrated them once this morning.",
"Calibrate them again. Today… there is no room for carelessness.",
"Doctor, you look pale. Didn't you sleep well last night?",
"…An old problem. If today succeeds, we can all sleep soundly.",
"By the way, only one spare Mirror Key remains. It's on the top shelf. Don't touch it.",
"…Seven years ago, I stood at this very door too. Go on in.",
],
"lab_experiment": [
"In the center of Mirror Room 3 stands a three-meter silvered mirror. Around its rim, the Mirror Key's indicator lights come on in rings.",
"Everyone to your positions. The synchronization experiment begins now.",
"A low hum rises from deep within the mirror, and the air seems to be gently pushed.",
"Energy readings are climbing! Forty percent… sixty! Rock steady!",
"The Mirror Key's straps haven't loosened, and the temperature is normal.",
"Eighty-five percent! Doctor, we're really going to make it!",
"Ripples like water spread across the mirror's surface. The room in the reflection looks… different.",
"Wait… this reading is wrong—",
"The room in the mirror begins to warp: the ceiling lights drip downward, and the seams in the walls tear apart.",
"…Doctor?",
{"c0": "Should I warn the Doctor about the readings?",
 "r0": "Xu Wen opens his mouth: 'Doctor, the readings—' Before he can finish, the alarm starts screaming.",
 "c1": "It should be fine. Wait a little longer.",
 "r1": "Xu Wen swallows the words on the tip of his tongue. Just one more second, he tells himself. Just one."},
"Deep within the mirror, something opens its eyes.",
"It's not an error! The Mirror Key is drawing energy back in—cut it off, now!",
"Shut down the Mirror Key! Shut it—",
"I can't shut it down! It's… it's turning by itself!",
"A flash of white light bursts from the mirror.",
"—!",
"Right after, the entire laboratory begins to collapse.",
],
"home_morning": [
"The alarm rings for the third time. Sunlight slips through the gap in the curtains and falls across the quilt.",
"Lin Zhou! Get up! Do you want to be late on the first day of school?",
"Footsteps pace back and forth outside the door twice, then stop right at it.",
"…That dream again.",
"White light. Blinding white light, then the deafening groan of twisting metal, and everything overhead caving in.",
"…Who was in that laboratory, really?",
"…Why would I dream of a place like that?",
"Lin Zhou! Did you hear me? If you don't get up, I'm pulling off your quilt!",
"I'm up, I'm up—already getting dressed.",
"He rubs his face and swings out of bed. A cold-sweat stain is still pressed into the pillow.",
"Brush your teeth for a full three minutes. I checked your bag—notebooks and meal card are in the side pocket.",
"Yeah, yeah… Mom, I'm not a little kid anymore.",
"Hurry up. I'll wait for you downstairs.",
],
"home_livingroom": [
"On the dining table sit plain porridge, a fried egg, and a small dish of pickles. Su Qing sets a pair of chopsticks beside his hand.",
"Breakfast is on the table. Eat before you go. Can your brain even work on an empty stomach?",
"Mm.",
"Don't be late on your first day. Student badge, keys, water bottle—do you have everything?",
"Got everything. Checked three times already.",
"Lin Yue sits at the entryway changing his shoes. He doesn't look up; his voice is low and flat.",
"School starts today. Don't cause trouble. I'll pick you up after school.",
"…Got it.",
"He lowers his head and takes a couple of bites of porridge. Somehow, his father's 'don't cause trouble' sounded like it was meant for something else.",
],
"class_intro": [
"The door closes behind him. The morning-reading bell hasn't rung yet, and dozens of eyes turn toward him at once.",
"Quiet. Before morning reading, let me introduce a new classmate.",
"Chen Li taps the podium with a set square; chalk dust drifts down.",
"Lin Zhou is transferring into our Class 2-2 this term. Everyone, look out for him.",
"He turns sideways, gives up half the podium, and tilts his chin toward Lin Zhou.",
"Your seat is in the third row by the window. Your textbooks are in the desk. Go sit down.",
"…I even prepared a self-introduction. Guess I won't need it.",
"Lin Zhou steps down from the podium, weaves through the rows of desks, and takes the third seat by the window.",
"New school, new class. Let's just get through the first period without trouble.",
],
"class_lesson": [
"First period is math. Function graphs pile up on the blackboard like hypnotic ripples.",
"Open your textbooks to page 32. I explained this problem yesterday; today I'll explain it again with different numbers.",
"The chalk taps the blackboard: tok, tok, tok. Outside the window, wind flips a plane-tree leaf over.",
"…What was that dream last night, really? That laboratory, those people…",
"Lin Zhou. Eyes on the board. Daydreaming on your first day, new kid?",
"—Here! I'm watching!",
"He snaps upright, drawing a few stifled laughs from the front rows.",
"Forty-five minutes—not long, not short. At least this time, he stayed upright and didn't collapse onto the desk.",
],
"class_break": [
"The moment the bell rings, Chen Li tucks his lesson plan under his arm and leaves. The door has barely closed when the classroom erupts.",
"Some flop onto their desks to catch up on sleep; others get up to chat across seats. The aisles come alive.",
"Xia Zhi bounces over from the far end of the aisle, ponytail swinging.",
"Hey, new kid! Lin Zhou—the 'Zhou' in 'daytime', right? I'm Xia Zhi!",
"…How do you know my name?",
"Mr. Chen read it out from the podium just now. The whole class heard it.",
"Sitting all alone on your first day is boring. It's break time—go get to know everyone!",
"I'll be right here in this aisle. That one behind us is Gu Qinglan, the student council vice president; and Zhou Hang, our math rep, is up front by the window.",
"Xia Zhi points into the classroom. A few unfamiliar faces are looking over with curiosity.",
"…Guess I'll start by meeting three classmates. Who should I talk to first?",
],
"school_xiazhi": [
"Xia Zhi stands in the aisle with her hands behind her back, the strawberry hairclip on her ponytail bobbing.",
"So? Almost getting called out by Mr. Chen in the very first period—pretty thrilling, huh?",
"…I didn't sleep well last night.",
"That's how transfer students are! When my cousin transferred, she had dark circles every day for the first week.",
"The school store is behind the cafeteria, and it's least crowded after second period—I'll remember that.",
"Good memory! Oh, and don't go near the old school building after school. They say there are weird noises inside.",
"Weird noises? What kind?",
"Hard to say. Some say it sounds like glass rattling; others say they hear someone calling their name.",
"Anyway, just don't go at night. In the daytime… nothing really happens in the daytime.",
"…That tells me basically nothing.",
"Oh, about the old building—Gu Qinglan, the student council vice president, seems to know something. She's in the back aisle. Go ask her.",
"She looks cold, but she's actually nice—as long as you don't get on her bad side.",
"Got it. Thanks.",
],
"school_guqinglan": [
"In the back aisle, a girl wearing a student council armband walks in carrying a stack of notices and stops by the window side.",
"The new kid?",
"Yeah… I'm Lin Zhou.",
"I know. Mr. Chen just read it out from the podium during morning reading.",
"…Word travels fast.",
"Student council notices, one per person. The cleaning-duty roster is on the back. Don't lose it.",
"She hands him a notice. As Lin Zhou reaches for it, he notices a badge pinned to her cuff, old and darkened.",
"Um… Senior, could I ask what's going on with the old school building?",
"Her hands stop. The fingers holding the notice tighten without her noticing.",
"…Stay away from the old school building.",
"I heard there are strange noises at night. Is that true?",
"Not your concern. Just mind your textbooks.",
"She steps past him, walks two paces, then tosses one more line over her shoulder without turning back.",
"…Also, the first bell is about to ring. Go back to your seat.",
"…She's not as cold as she seems.",
],
"school_zhouhang": [
"Up front by the window, a boy with glasses pokes his head out from behind a stack of exercise books.",
"You must be Lin Zhou? I'm Zhou Hang, our class's math representative.",
"Hello. Is there something I need to do?",
"Of course! These are the class's math workbooks—yours is the only one left.",
"He slaps a brand-new workbook into Lin Zhou's hand; the cover still smells of ink.",
"Mr. Chen is strict, but he's actually a good guy. Always show your steps on his problems—answer-only gets sent back to redo.",
"…Noted.",
"Also, there's a placement test next week. You just transferred—if you fall behind, come find me after school. I'm decent at math.",
"Thanks, Zhou Hang.",
"No need to thank me, we're classmates! Oh, and that Gu Qinglan in the back—don't get on her bad side. She remembers names real fast.",
"…Why does everyone keep warning me about that today?",
],
"school_end": [
"The school bell rings. The first day of classes went by faster than expected.",
"The classroom is buzzing. Lin Zhou stuffs his last textbook into his bag and looks out the window.",
"Under the setting sun, the shadow of the old school building stretches long, long across the ground.",
"A new school, a new start… I guess.",
],
"p_classroom": [
"The first day of school. The closing bell rang long ago, and not a soul is left in the classroom.",
"Lin Zhou was kept behind for cleaning duty. Sweep the floor, take out the trash, flip each chair onto its desk, turn off the lights, lock the windows…",
"Finally done… Last one out, so I'd better check the doors and windows.",
"He picks up his bag, switches off the last light in the classroom, and pushes the door open into the corridor.",
],
"p_corridor": [
"Half the corridor lights are out, and his footsteps echo on the tiles. As he reaches the corner at the far end, Lin Zhou suddenly stops.",
"The club room at the end still has its lights on, and voices seep through the gap in the door.",
"A 'through the mirror' trick at the school festival would totally bring the house down! Can't you at least consider it?",
"Out of the question. It's too dangerous.",
"What's so dangerous about it? It's just opening the Mirror Gate once—",
"…What if you expose me?",
"There's only one device left, Senior. If we don't use it now, we'll never get another chance.",
"Someone else went missing last week. You think that's a coincidence?",
"Lin Zhou holds his breath and leans toward the door crack to peek inside—",
"In the center of the room stands a full-length old dressing mirror. Its surface ripples like water, and what it reflects is not this room.",
"Xia Zhi takes a deep breath in front of the mirror and reaches her hand into the surface—her whole arm sinks in, sending rings of ripples across the glass.",
"…Someone's coming. Go!",
"Footsteps approach the door. Lin Zhou presses himself into the shadow of the corner. The two girls hurry off one after the other without looking back.",
"The door… isn't locked.",
"The mirror… her hand went right in… Where does it lead?",
],
"p_clubroom": [
"Lin Zhou pushes the door open and steps inside. The room is empty; only the dressing mirror still glows faintly.",
"Stuck to the lower-left corner of the mirror is a palm-sized metal device, its indicator light blinking.",
"Is this… what they were talking about?",
"He reaches out. The instant his fingertip touches the mirror—",
"The surface ripples like water. A sudden pull seizes his wrist and drags him in whole.",
"—!",
],
"p_mirror_arrive": [
"Gray ground beneath his feet; countless shattered mirrors hang overhead. The distant sky looks like glass slashed open.",
"…Where is this?",
"Shards of broken mirror gather from every direction, piecing themselves into red-glowing monsters—Mirror Shards. They close in.",
"Lin Zhou instinctively steps back. Right by his foot lies a broken length of iron pipe. He bends down and picks it up.",
"…Nothing else to fight with. This'll have to do for now.",
],
"p_senpai_arrive": [
"The last Mirror Shard bursts into motes of light. Lin Zhou leans on the iron pipe, gasping for air.",
"Two figures rush out from behind the broken shards—Gu Qinglan and Xia Zhi, one holding a rapier, the other clutching a Mirror Key.",
"Lin Zhou?! What are you doing here—",
"Xia Zhi cuts herself off mid-sentence. Her gaze sweeps across the shattered glass on the ground, then lands on the iron pipe in Lin Zhou's hand.",
"You… took all of these out?",
"…",
"Gu Qinglan lowers her rapier and looks him up and down, something new in her eyes for the first time.",
"Came in empty-handed, picked up an iron pipe and cleared a whole ring of Mirror Shards. …Your body can withstand the Mirror World.",
"You… know what this place is?",
"Questions later. Come with us. We're taking you to the Doctor.",
"Let's go, let's go! When the Doctor sees you, his jaw is going to hit the floor!",
],
"p_hall_arrive": [
"Passing through a glowing mirror gate, Lin Zhou stops in his tracks at the sight before him.",
"A vast hall—rows of computers, blue-glowing monitors, walls of flickering data screens, and people in white lab coats bustling about.",
"Welcome to Mirror Hall! This is our base—everyone entering the Mirror World starts here.",
"Outside the hall, the Mirror World spreads out in layer upon layer of zones. Where to go and what to fight—it's all decided here.",
"The Doctor is over there. Come with us.",
],
"p_hall_doctor": [
"In front of the main console, a middle-aged man in a white lab coat turns around.",
"You must be Lin Zhou? I'm Zhong Huaiyuan, the head of this institute. Everyone calls me the Doctor.",
"We are the Mirror Institute. We do one thing—study the world inside the mirror, the Mirror World.",
"A few years ago, we ran a large experiment here and it had an accident. The higher-ups shut the project down; on paper, the institute is closed.",
"But the Mirror World won't vanish because of a piece of paper. So we went underground and continued our research in secret.",
"At the same time, we've been looking for students like you—whose bodies can withstand the Mirror World—to help us.",
"We provide support: equipment, intelligence, training. Whatever you need, the institute will find a way.",
"You came in empty-handed and cleared a ring of Mirror Shards with a single iron pipe. We've been searching a long time for talent like that.",
"Lin Zhou, join us. You'll be our captain.",
"…Me? Captain?",
"You'll lead the operations inside the Mirror World. Where to go and what to strike—you decide.",
"Lin Zhou looks at the walls of flickering screens, then at Gu Qinglan and Xia Zhi beside him.",
"…All right. I'm in.",
"Welcome to the team, Captain Lin.",
"Hi there, Captain—!",
"…Looking forward to working with you.",
],
"p_hall_captain": [
"Zhong Huaiyuan places a Mirror Key in Lin Zhou's palm and points to the screen in the center of the hall.",
"From today on, you are the captain of the Mirror Institute. The hall is our starting point; the zones outside are waiting for you to clear.",
"A line of text lights up on the screen: [Mirror Institute · Captain authorization registered].",
"A student by day, and after school… a captain.",
"A double life begins at this very moment.",
],
"ch2_teaser": [
"Chapter 2 · Daily Life",
"From this day on, Lin Zhou is the captain of the Mirror Institute.",
"Classes by day, leading the team into the Mirror World after school—the double life officially begins.",
"(More story coming soon)",
],
"p_hall_go_home": [
"Zhong Huaiyuan pats Lin Zhou on the shoulder and points to the mirror gate in the corner of the hall.",
"Let's stop here for today. Go back for evening study—come to the hall again after school tomorrow.",
"See you tomorrow, Captain!",
"…Take care on your way home.",
"A student by day, a captain after school… Let's start with evening study.",
],
"p_evening_study": [
"Evening study is quiet, filled only with the rustle of pages and the scratch of pens.",
"The Mirror Institute… captain… It all feels like a dream.",
"The bell rings. Lin Zhou packs his bag and walks out the school gate, where his father's car is already parked by the road.",
],
"p_home_mirror_install": [
"Back home, Lin Zhou makes an excuse about washing up and steps into the bathroom. The bathroom mirror looks no different from usual.",
"The transfer device the Doctor mentioned… I'll stick it on the lower-left corner of the mirror.",
"He presses the small metal device onto the lower-left corner of the glass. The indicator lights up, and a barely visible ripple spreads across the mirror.",
"There… now I can enter the Mirror World from home.",
],
"p_late_night_intro": [
"2:47 AM. The whole house is so quiet he can hear his own heartbeat.",
"Mom and Dad should be fast asleep… Move quietly. Don't wake them.",
"From the bed to the bathroom mirror—tonight, he has to walk that path.",
],
"p_stealth_caught": [
"Lin Zhou! What are you doing in the living room in the middle of the night?",
"Go back to your room. You're not going anywhere tonight.",
"Lin Zhou has no choice but to return to bed. Tonight, the Mirror World is out of reach.",
],
"p_floor1_arrive": [
"Through the mirror, he steps onto the gray stone platform of Floor 1. Shattered glass floats in the distance, and Mirror Shards drift in the dark.",
"Captain! This is Floor 1. Let's clear it together!",
"Don't wander too far from the party. Stay close and watch your back for Mirror Shards.",
"…Let's go.",
],
"home_night_menu": [
"Night has grown deep. Textbooks and an unfinished manga lie open on the desk. What should he do?",
{"c0": "Study at the desk", "r0": "Lin Zhou opens his textbook and goes over today's lessons once more.",
 "c1": "Read some manga", "r1": "He opens the manga, and the tension of the day finally eases.",
 "c2": "Go straight to bed", "r2": "Lin Zhou turns off the light and crawls under the covers."},
],

}

def build(lang, trans):
    out = {}
    errors = []
    for rel in DLG_FILES:
        data = json.load(open(os.path.join(ROOT, rel), encoding="utf-8"))
        for sc in data["scenes"]:
            sid = sc["id"]
            lines = sc["lines"]
            if sid not in trans:
                errors.append("missing scene " + sid)
                continue
            tr = trans[sid]
            if len(tr) != len(lines):
                errors.append("%s: lines=%d trans=%d" % (sid, len(lines), len(tr)))
                continue
            for i, ln in enumerate(lines):
                key = "dlg.%s.%03d" % (sid, i)
                t = tr[i]
                if "choice" in ln:
                    if not isinstance(t, dict):
                        errors.append("%s: choice entry not dict" % key)
                        continue
                    for j in range(len(ln["choice"])):
                        for p in ("c%d" % j, "r%d" % j):
                            if p not in t:
                                errors.append("%s: missing %s" % (key, p))
                            else:
                                out["%s.%s" % (key, p)] = t[p]
                else:
                    if not isinstance(t, str):
                        errors.append("%s: not str" % key)
                    else:
                        out[key] = t
    if errors:
        print("ERRORS", lang, errors)
        raise SystemExit(1)
    path = os.path.join(ROOT, "data", "i18n", "dialogue_%s.json" % lang)
    json.dump(out, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("wrote", path, len(out), "keys")


if __name__ == "__main__":
    # DEPRECATED（v2.3）：本脚本会覆写 data/i18n/dialogue_en.json，且内嵌译文只覆盖旧的 chapter0/1/2（含过时设定）。
    # 请改用 tools/merge_dialogue_i18n.py（合并 tools/i18n_src/dialogue_en_zz_*.json 与既有译文）。
    print("DEPRECATED: tools/build_i18n_dialogue.py no longer writes dialogue_en.json; run tools/merge_dialogue_i18n.py instead.")
    raise SystemExit(1)
