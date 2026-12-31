class_name ActionCombat
extends Node3D
## 实时动作战斗（教学 / 镜界探索战斗 / 剧情 Boss 战）
##  - 玩家：摇杆/WASD 移动；「挥刀」前方扇形范围判定（半径 1.75m、±68°）；「震刀」短窗口弹反
##  - 敌人：追击 → 蓄力预警（红圈 + 「!」+ 变红膨胀）→ 攻击；被震刀弹开后硬直并受到反击伤害
##  - 教学步骤：0 移动 → 1 挥刀（1 只）→ 2 震刀（2 只，至少成功弹反 1 次）→ 3 清场（追加 2 只）→ 完成
##  - 精英 / Boss：spawn_enemy_kind(pos, kind)（kind 见 ENEMY_KINDS：mirror_shard/shadow_hand/watcher_eye/cracked_mask/
##    mirror_wisp/glass_spider/echo_bat/reflect_mage/shard_knight/mirror_priest/mimic_chest/crystal_golem）
##    spawn_boss("shard_guardian"|"reflection_linzhou", pos)（见文件顶部 ENEMY_KINDS 与 docs/reports/action_combat_boss.md）
##  - 扩展机制：armor 减伤 / 难度倍率 set_difficulty / 远程 kite 走位 / 多发光弹 bolt_count+bolt_spread /
##    召唤 summon_kind+summon_max+summon_cd+summon_total / 伏击 sleep+ambush_dist
##  - v1.20：热兵器弹匣/换弹（ammo/mag_size/reload）、6 个主动技能（active_skill/skill_cds）、
##    通用 Buff（grant_buff：invincible/regen）、击退积分、冷兵器土狼时间（输入缓冲 + 命中宽容）、
##    击杀经验（GameState.add_xp + 升级 toast）、队伍武器/防具/远程队友
##  - v2.7：属性（8 元素：slash/blunt/pierce/fire/thunder/ice/light/dark）弱点 ×1.5 / 耐性 ×0.6 /
##    弱点累积破防（break_hits → 硬直 + 受伤 ×1.25 + 6 秒破防免疫）、怪物 AI 外置 data/monster_ai.json
##    （深合并覆盖 ENEMY_KINDS；intents 意图权重表由 _update_enemy 决策，空表回退旧逻辑）
##  - v2.9：热武器按住连发（data/weapons.json auto_fire + fire_rate 发/秒；AK-47 60 发/秒、手枪 8 发/秒、
##    霰弹枪 1.25 发/秒；狙击枪 auto_fire=false 保持单发点射）；连发命中走 _pending_shots 队列逐发结算
##    （每发都扣弹/算伤害；火光/音效/命中特效做节流，避免 60 发/秒刷爆节点与音频池）
##  - auto=true 时自动游玩（靠近 → 攻击 / 敌人蓄力预警时震刀；用于开发侧 --flow / --auto-combat 关键流程自测）

signal tutorial_finished
signal player_died
signal battle_cleared

const MON_DIR := "res://assets/models/monsters/"
const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-zh_hans.woff2"
## v2.8：队友技能表 + AI 决策（纯静态模块；preload 避免依赖全局 class 缓存）
const TeammateSkillsScript := preload("res://scripts/systems/teammate_skills.gd")
## v2.8：怪物程序化关节动画控制器（走路迈步 / 蓄力 / 突进 / 硬直 / 待机浮动）
const MonsterRigScript := preload("res://scripts/systems/monster_rig.gd")

const PLAYER_MAX_HP := 100
const ATTACK_RANGE := 1.75
const ATTACK_HALF_ANGLE := 1.187   # 约 68°
const ATTACK_DAMAGE := 20.0
const ATTACK_STAGGER_BONUS := 1.5
const ATTACK_DUR := 0.34
const ATTACK_HIT_T0 := 0.10
const ATTACK_HIT_T1 := 0.22
const ATTACK_CD := 0.44
const PARRY_WINDOW := 0.42
const PARRY_CD := 0.80
const PARRY_COUNTER := 24.0
const PARRY_STAGGER := 1.45
# v2.8：热武器彻底没子弹（弹匣+备弹=0）时的空仓近身枪托/空手敲保底（避免剧情战无法攻击的软锁）
const EMPTY_MELEE_RANGE := 1.65
const EMPTY_MELEE_HALF_ANGLE := 1.05
const EMPTY_MELEE_CD := 0.78
const EMPTY_MELEE_DUR := 0.32
const EMPTY_MELEE_HIT_T0 := 0.09
const EMPTY_MELEE_MULT := 0.35
const EMPTY_MELEE_MIN_DMG := 6.0
const EMPTY_MELEE_STAGGER_BONUS := 1.2

# v2.7：属性（弱点 / 耐性）与破防
const ELEMENTS := ["slash", "blunt", "pierce", "fire", "thunder", "ice", "light", "dark"]
const WEAK_CN_TO_ELEMENT := {
	"斩": "slash", "打": "blunt", "贯": "pierce", "火": "fire",
	"雷": "thunder", "冰": "ice", "光": "light", "暗": "dark",
}
const WEAK_MULT := 1.5
const RESIST_MULT := 0.6
const BREAK_DMG_MULT := 1.25
const BREAK_IMMUNE_TIME := 6.0
const BREAK_STAGGER_NORMAL := 1.5
const BREAK_STAGGER_ELITE := 1.8
const BREAK_STAGGER_BOSS := 2.2
const MONSTER_AI_PATH := "res://data/monster_ai.json"
const MONSTERS_PATH := "res://data/monsters.json"

# v1.20：击退 / 土狼时间 / 技能兜底（正常从 GameState.skill_def 读取 data/skills.json）
const KNOCKBACK_SPEED := 7.5
const KNOCKBACK_TIME := 0.22
const COYOTE_BUFFER := 0.15
const SKILL_FALLBACK_ORDER := ["parry", "fireball", "heal_wave", "whirlwind", "frost_nova", "mirror_guard"]
const SKILL_FALLBACK := {
	"parry": {"id": "parry", "kind": "parry", "cooldown": 0.8},
		"fireball": {"id": "fireball", "kind": "fireball", "element": "fire", "cooldown": 4.0, "mult": 1.8, "radius": 2.0, "range": 8.5},
		"heal_wave": {"id": "heal_wave", "kind": "heal_party", "cooldown": 15.0, "heal_ratio": 0.3},
		"whirlwind": {"id": "whirlwind", "kind": "aoe_self", "element": "slash", "cooldown": 6.0, "mult": 1.5, "radius": 2.7},
		"frost_nova": {"id": "frost_nova", "kind": "frost_nova", "element": "ice", "cooldown": 8.0, "mult": 1.2, "radius": 3.0, "slow": 0.5, "slow_dur": 3.0},
	"mirror_guard": {"id": "mirror_guard", "kind": "guard", "cooldown": 20.0, "invincible": 3.0, "heal_ratio": 0.15},
}

const ENEMY_HP := 40.0
const ENEMY_SPEED := 1.45
const ENEMY_ATK := 10
const ENEMY_RANGE := 1.35
const ENEMY_TELEGRAPH := 0.62
const ENEMY_COOLDOWN := 1.15

# 精英小怪（数据见 ENEMY_KINDS；第 10 层等）
const SHADOW_HAND_HP := 56.0
const SHADOW_HAND_SPEED := 1.15
const SHADOW_HAND_ATK := 12
const WATCHER_HP := 80.0
const WATCHER_ATK := 12
const WATCHER_RANGE := 7.5
const WATCHER_TELEGRAPH := 0.80
const WATCHER_COOLDOWN := 1.8
const WATCHER_BOLT_SPEED := 6.5
const CRACKED_MASK_HP := 60.0
const CRACKED_MASK_SPEED := 1.30
const CRACKED_MASK_ATK := 11

# 碎镜守卫（中 Boss：5/24 第 20 层）
const BOSS_GUARDIAN_HP := 260.0
const BOSS_GUARDIAN_SPEED := 0.9
const BOSS_GUARDIAN_ATK := 16
const BOSS_GUARDIAN_RANGE := ENEMY_RANGE + 0.5
const BOSS_GUARDIAN_HIT_RANGE := ENEMY_RANGE + 0.95
const BOSS_GUARDIAN_TELEGRAPH := 0.85
const BOSS_GUARDIAN_COOLDOWN := 1.15
const BOSS_GUARDIAN_STAGGER := 1.6
const BOSS_GUARDIAN_COUNTER := 30.0
const BOSS_GUARDIAN_SCALE := 1.12
const BOSS_GUARDIAN_PHASE2_RATIO := 0.5
const BOSS_GUARDIAN_PHASE2_SPEED_MUL := 1.2
const BOSS_GUARDIAN_PHASE2_TELEGRAPH_MUL := 0.9
const BOSS_GUARDIAN_PHASE2_COOLDOWN_MUL := 0.8
const BOSS_GUARDIAN_KNOCKBACK := 0.21
const BOSS_GUARDIAN_BAR_SCALE := 1.6
const BOSS_GUARDIAN_RING_RADIUS := 0.98
const BOSS_GUARDIAN_LOCK_RING_SCALE := 1.55

# 倒影·林昼（最终 Boss：11/6 第 200 层）
const BOSS_REFLECTION_HP := 320.0
const BOSS_REFLECTION_SPEED := 1.6
const BOSS_REFLECTION_ATK := 14
const BOSS_REFLECTION_RANGE := ENEMY_RANGE + 0.55
const BOSS_REFLECTION_HIT_RANGE := ENEMY_RANGE + 1.05
const BOSS_REFLECTION_TELEGRAPH := 0.70
const BOSS_REFLECTION_COOLDOWN := 1.0
const BOSS_REFLECTION_STAGGER := 1.5
const BOSS_REFLECTION_COUNTER := 30.0
const BOSS_REFLECTION_SCALE := 1.05
const BOSS_REFLECTION_PHASE2_RATIO := 0.6
const BOSS_REFLECTION_PHASE2_SPEED_MUL := 1.25
const BOSS_REFLECTION_PHASE2_TELEGRAPH_MUL := 0.82
const BOSS_REFLECTION_PHASE2_COOLDOWN_MUL := 0.8
const BOSS_REFLECTION_KNOCKBACK := 0.21
const BOSS_REFLECTION_BAR_SCALE := 1.6
const BOSS_REFLECTION_RING_RADIUS := 0.82
const BOSS_REFLECTION_LOCK_RING_SCALE := 1.32
const BOSS_REFLECTION_DASH_SPEED := 8.5
const BOSS_REFLECTION_DASH_TIME := 0.34
const BOSS_REFLECTION_DASH_HIT := 1.05
const BOSS_REFLECTION_BLINK_MIN := 6.0
const BOSS_REFLECTION_BLINK_MAX := 8.0
const BOSS_REFLECTION_BLINK_DIST := 2.15
const BOSS_REFLECTION_FAR_DIST := 3.6
const BOSS_REFLECTION_FAR_CD := 2.4
const BOSS_REFLECTION_FAR_CD_INIT := 0.9
const BOSS_REFLECTION_BLINK_LOCK := 0.38   # 瞬移后短时间不乱跑（给玩家反应）

## 敌人配置表（内置兜底常量）：普通镜屑沿用旧数值；Boss 体型/血条/名字/HUD 目标见各字段
## v2.7：运行期 ENEMY_KINDS = 本表深合并 data/monster_ai.json（缺文件/缺字段回退本表）
const ENEMY_KINDS_BASE := {
	"mirror_shard": {
		"model": "mirror_shard.glb", "name_key": "mon.mirror_shard.name",
		"hp": ENEMY_HP, "speed": ENEMY_SPEED, "atk": ENEMY_ATK,
		"range": ENEMY_RANGE, "hit_range": ENEMY_RANGE + 0.45,
		"telegraph": ENEMY_TELEGRAPH, "cooldown": ENEMY_COOLDOWN,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.62, "bar_scale": 1.0, "bar_y": 1.18, "mark_y": 1.55,
		"knockback": 0.42, "dash_speed": 4.2, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.06, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"shadow_hand": {
		"model": "shadow_hand.glb", "name_key": "mon.shadow_hand.name",
		"hp": SHADOW_HAND_HP, "speed": SHADOW_HAND_SPEED, "atk": SHADOW_HAND_ATK,
		"range": 1.45, "hit_range": 1.90, "telegraph": 0.72, "cooldown": 1.20,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.66, "bar_scale": 1.0, "bar_y": 1.58, "mark_y": 1.92,
		"knockback": 0.42, "dash_speed": 2.8, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.0, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"watcher_eye": {
		"model": "watcher_eye.glb", "name_key": "mon.watcher_eye.name",
		"hp": WATCHER_HP, "speed": 0.0, "atk": WATCHER_ATK,
		"range": WATCHER_RANGE, "hit_range": 1.60, "telegraph": WATCHER_TELEGRAPH, "cooldown": WATCHER_COOLDOWN,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.70, "bar_scale": 1.0, "bar_y": 2.08, "mark_y": 2.42,
		"knockback": 0.42, "dash_speed": 0.0, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.06, "is_boss": false, "ranged": true, "ranged_max": WATCHER_RANGE,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"cracked_mask": {
		"model": "cracked_mask.glb", "name_key": "mon.cracked_mask.name",
		"hp": CRACKED_MASK_HP, "speed": CRACKED_MASK_SPEED, "atk": CRACKED_MASK_ATK,
		"range": 1.45, "hit_range": 1.90, "telegraph": 0.68, "cooldown": 1.15,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.66, "bar_scale": 1.0, "bar_y": 1.96, "mark_y": 2.30,
		"knockback": 0.42, "dash_speed": 4.2, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.06, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"shard_guardian": {
		"model": "shard_guardian.glb", "name_key": "combat.boss.guardian",
		"hp": BOSS_GUARDIAN_HP, "speed": BOSS_GUARDIAN_SPEED, "atk": BOSS_GUARDIAN_ATK,
		"range": BOSS_GUARDIAN_RANGE, "hit_range": BOSS_GUARDIAN_HIT_RANGE,
		"telegraph": BOSS_GUARDIAN_TELEGRAPH, "cooldown": BOSS_GUARDIAN_COOLDOWN,
		"stagger": BOSS_GUARDIAN_STAGGER, "counter": BOSS_GUARDIAN_COUNTER,
		"scale": BOSS_GUARDIAN_SCALE, "ring_radius": BOSS_GUARDIAN_RING_RADIUS,
		"bar_scale": BOSS_GUARDIAN_BAR_SCALE, "bar_y": 2.36, "mark_y": 2.98,
		"knockback": BOSS_GUARDIAN_KNOCKBACK, "dash_speed": 2.4, "dash_time": 0.18, "clamp_margin": 0.85,
		"bob": 0.0, "is_boss": true, "ranged": false, "ranged_max": 0.0,
		"overhead_name": true, "lock_ring_scale": BOSS_GUARDIAN_LOCK_RING_SCALE,
		"phase2_ratio": BOSS_GUARDIAN_PHASE2_RATIO, "phase2_speed_mul": BOSS_GUARDIAN_PHASE2_SPEED_MUL,
		"phase2_telegraph_mul": BOSS_GUARDIAN_PHASE2_TELEGRAPH_MUL, "phase2_cooldown_mul": BOSS_GUARDIAN_PHASE2_COOLDOWN_MUL,
	},
	"reflection_linzhou": {
		"model": "reflection_linzhou.glb", "name_key": "combat.boss.reflection",
		"hp": BOSS_REFLECTION_HP, "speed": BOSS_REFLECTION_SPEED, "atk": BOSS_REFLECTION_ATK,
		"range": BOSS_REFLECTION_RANGE, "hit_range": BOSS_REFLECTION_HIT_RANGE,
		"telegraph": BOSS_REFLECTION_TELEGRAPH, "cooldown": BOSS_REFLECTION_COOLDOWN,
		"stagger": BOSS_REFLECTION_STAGGER, "counter": BOSS_REFLECTION_COUNTER,
		"scale": BOSS_REFLECTION_SCALE, "ring_radius": BOSS_REFLECTION_RING_RADIUS,
		"bar_scale": BOSS_REFLECTION_BAR_SCALE, "bar_y": 2.08, "mark_y": 2.66,
		"knockback": BOSS_REFLECTION_KNOCKBACK, "dash_speed": BOSS_REFLECTION_DASH_SPEED,
		"dash_time": BOSS_REFLECTION_DASH_TIME, "clamp_margin": 0.68,
		"bob": 0.0, "is_boss": true, "ranged": false, "ranged_max": 0.0,
		"overhead_name": true, "lock_ring_scale": BOSS_REFLECTION_LOCK_RING_SCALE,
		"phase2_ratio": BOSS_REFLECTION_PHASE2_RATIO, "phase2_speed_mul": BOSS_REFLECTION_PHASE2_SPEED_MUL,
		"phase2_telegraph_mul": BOSS_REFLECTION_PHASE2_TELEGRAPH_MUL, "phase2_cooldown_mul": BOSS_REFLECTION_PHASE2_COOLDOWN_MUL,
	},
	# ---- 扩展怪物（多怪物种类；新字段：armor / kite / bolt_* / summon_* / ambush_*）
	"mirror_wisp": {
		"model": "mirror_wisp.glb", "name_key": "mon.mirror_wisp.name",
		"hp": 24.0, "speed": 2.2, "atk": 7,
		"range": 1.2, "hit_range": 1.55, "telegraph": 0.42, "cooldown": 0.85,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 0.72, "ring_radius": 0.45, "bar_scale": 1.0, "bar_y": 0.95, "mark_y": 1.25,
		"knockback": 0.55, "dash_speed": 4.8, "dash_time": 0.14, "clamp_margin": 0.5,
		"bob": 0.10, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"glass_spider": {
		"model": "glass_spider.glb", "name_key": "mon.glass_spider.name",
		"hp": 36.0, "speed": 1.75, "atk": 11,
		"range": 1.35, "hit_range": 1.70, "telegraph": 0.52, "cooldown": 0.95,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 0.90, "ring_radius": 0.55, "bar_scale": 1.0, "bar_y": 1.0, "mark_y": 1.35,
		"knockback": 0.42, "dash_speed": 6.4, "dash_time": 0.28, "clamp_margin": 0.5,
		"bob": 0.04, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
	},
	"echo_bat": {
		"model": "echo_bat.glb", "name_key": "mon.echo_bat.name",
		"hp": 32.0, "speed": 1.7, "atk": 9,
		"range": 5.8, "hit_range": 1.6, "telegraph": 0.60, "cooldown": 1.45,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 0.85, "ring_radius": 0.5, "bar_scale": 1.0, "bar_y": 1.5, "mark_y": 1.85,
		"knockback": 0.42, "dash_speed": 0.0, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.12, "is_boss": false, "ranged": true, "ranged_max": 5.8,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"kite": true, "kite_min": 2.6, "kite_max": 4.6,
		"bolt_count": 1, "bolt_spread": 0.0,
	},
	"reflect_mage": {
		"model": "reflect_mage.glb", "name_key": "mon.reflect_mage.name",
		"hp": 58.0, "speed": 0.95, "atk": 12,
		"range": 6.5, "hit_range": 1.6, "telegraph": 0.82, "cooldown": 1.9,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.66, "bar_scale": 1.0, "bar_y": 1.85, "mark_y": 2.2,
		"knockback": 0.42, "dash_speed": 0.0, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.0, "is_boss": false, "ranged": true, "ranged_max": 6.5,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"kite": true, "kite_min": 3.0, "kite_max": 5.2,
		"bolt_count": 3, "bolt_spread": 0.30,
	},
	"shard_knight": {
		"model": "shard_knight.glb", "name_key": "mon.shard_knight.name",
		"hp": 96.0, "speed": 1.05, "atk": 15,
		"range": 1.65, "hit_range": 2.05, "telegraph": 0.78, "cooldown": 1.25,
		"stagger": 1.45, "counter": 24.0,
		"scale": 1.18, "ring_radius": 0.75, "bar_scale": 1.0, "bar_y": 1.85, "mark_y": 2.2,
		"knockback": 0.2, "dash_speed": 3.8, "dash_time": 0.22, "clamp_margin": 0.65,
		"bob": 0.0, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.2,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"armor": 0.82,
	},
	"mirror_priest": {
		"model": "mirror_priest.glb", "name_key": "mon.mirror_priest.name",
		"hp": 62.0, "speed": 1.0, "atk": 10,
		"range": 1.45, "hit_range": 1.85, "telegraph": 0.70, "cooldown": 1.2,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.0, "ring_radius": 0.66, "bar_scale": 1.0, "bar_y": 1.8, "mark_y": 2.15,
		"knockback": 0.42, "dash_speed": 3.6, "dash_time": 0.20, "clamp_margin": 0.5,
		"bob": 0.0, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"summon_kind": "mirror_wisp", "summon_max": 2, "summon_cd": 4.5, "summon_total": 3,
	},
	"mimic_chest": {
		"model": "mimic_chest.glb", "name_key": "mon.mimic_chest.name",
		"hp": 50.0, "speed": 1.85, "atk": 13,
		"range": 1.35, "hit_range": 1.78, "telegraph": 0.50, "cooldown": 0.95,
		"stagger": PARRY_STAGGER, "counter": PARRY_COUNTER,
		"scale": 1.05, "ring_radius": 0.6, "bar_scale": 1.0, "bar_y": 0.95, "mark_y": 1.3,
		"knockback": 0.35, "dash_speed": 5.4, "dash_time": 0.24, "clamp_margin": 0.5,
		"bob": 0.0, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": false, "lock_ring_scale": 1.0,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"ambush": true, "ambush_dist": 3.0,
	},
	"crystal_golem": {
		"model": "crystal_golem.glb", "name_key": "mon.crystal_golem.name",
		"hp": 150.0, "speed": 0.68, "atk": 19,
		"range": 1.7, "hit_range": 2.15, "telegraph": 1.0, "cooldown": 1.55,
		"stagger": 1.35, "counter": 26.0,
		"scale": 1.4, "ring_radius": 0.95, "bar_scale": 1.25, "bar_y": 2.3, "mark_y": 2.95,
		"knockback": 0.12, "dash_speed": 2.2, "dash_time": 0.22, "clamp_margin": 0.95,
		"bob": 0.0, "is_boss": false, "ranged": false, "ranged_max": 0.0,
		"overhead_name": true, "lock_ring_scale": 1.35,
		"phase2_ratio": 0.0, "phase2_speed_mul": 1.0, "phase2_telegraph_mul": 1.0, "phase2_cooldown_mul": 1.0,
		"armor": 0.70,
	},
}

## v2.7：运行期怪物配置表（= ENEMY_KINDS_BASE 深合并 data/monster_ai.json，由 _ensure_enemy_kinds 懒加载）
var ENEMY_KINDS: Dictionary = {}
var _enemy_kinds_loaded := false
var _monsters_fallback: Dictionary = {}
var _monsters_fallback_loaded := false

var player: PlayerController = null
var hud: ActionHUD = null
var joystick: TouchJoystick = null
var cam: CameraRig = null
var bounds := Rect2(-5.2, -4.0, 10.4, 8.2)
var active := false
var auto := false
var ui_paused := false   # 右上角面板打开期间暂停战斗（由 main 设置）
# 难度倍率（按层数/章节缩放；默认 1.0，不影响现有玩法与测试）
var hp_scale := 1.0
var atk_scale := 1.0
var speed_scale := 1.0

var _font: Font = null
var _player_hp := PLAYER_MAX_HP
var _attack_t := -1.0
var _attack_cd := 0.0
var _attack_hit_done := false
var _attack_yaw := 0.0
var _empty_melee := false   # v2.8：热武器空仓时的近身敲状态（伤害/范围用 EMPTY_MELEE_* 常量）
var _parry_t := -1.0
var _parry_cd := 0.0
var _move_dist := 0.0
var _step := 0
var _parried_once := false
var _enemies: Array = []
var _t := 0.0
var _auto_t := 0.0
var _enemy_uid := 0

# 武器 / 战斗模式 / 队友 / 锁定
var mode := "tutorial"        # tutorial（教学） / battle（镜界探索战斗）
var weapon_id := "iron_pipe"
var w_type := "melee"
var w_atk := 20.0
var w_range := 1.75
var w_half_angle := 1.187
var w_cd := 0.44
var w_dur := 0.34
var w_hit_t0 := 0.10
var w_stagger_bonus := 1.5
var w_proj_speed := 16.0
var w_spread := 0.0          # 远程扇形（霰弹枪 > 0：命中射程内扇形全部敌人）
var w_auto_fire := false     # v2.9：按住射击按钮是否连发（data/weapons.json auto_fire；狙击枪 false）
var w_fire_rate := 0.0       # v2.9：连发射速（发/秒；AK-47 60、手枪 8、霰弹枪 1.25）
var w_element := "blunt"     # v2.7：当前武器属性（data/weapons.json element；缺省近战 slash / 远程 pierce）
var _teammates: Array = []
var _lock_target: Dictionary = {}
var _lock_ring: MeshInstance3D = null
var _shoot_target: Dictionary = {}
var _battle_done := false
var _bolts: Array = []   # 窥眼光弹等敌方投射物 [{node, vel, life, dmg}]
# v1.19：队友碰撞（墙体障碍）/ 跨层队伍状态 / 无敌药剂 / 攻击锁移动标记
var obstacles: Array[Rect2] = []
var _pending_party_state: Dictionary = {}
var _invincible_t := 0.0
var _attack_locks_player := false
var _invincible_toast_cd := 0.0
const TEAMMATE_BODY_RADIUS := 0.3

# v1.20：热兵器弹药 / 换弹
var ammo := 0
var mag_size := 0
var reserve := 0            # v2.8：备弹（有限；只有镜中大厅补满）
var reload_time := 0.0
var reloading := false
var _reload_t := 0.0
var _loaded_weapon_key := ""
var _reload_pending := false
var _no_ammo_toast_cd := 0.0
var _ammo_label: Label3D = null
var _last_ammo_text := ""
var _last_ammo_show := false
var _last_ammo_reloading := false
# v2.9：按住连发（触发保持计时 + 逐发命中队列 + 连发特效节流）
var _hold_fire_active := false
var _hold_fire_t := 0.0
var _pending_shots: Array = []
var _rapid_hit_vfx_cd := 0.0
var _rapid_hit_sfx_cd := 0.0
var _rapid_text_cd := 0.0
var _rapid_muzzle_cd := 0.0
var _rapid_fire_sfx_cd := 0.0
# v1.20：主动技能（第二个按钮）
var active_skill := "parry"
var skill_cds: Dictionary = {}
var _temp_skill_override := ""
var _skill_projectiles: Array = []
# v1.20：通用 Buff（无敌沿用 _invincible_t 兼容旧测试；regen 等放 _buffs）
var _buffs: Array = []
var _regen_acc := 0.0
# v1.20：击退（带碰撞积分）
var _knock_vel := Vector3.ZERO
var _knock_t := 0.0
# v1.20：冷兵器土狼时间（攻击输入缓冲 + 命中宽容）
var _attack_buffered := false
var _coyote_candidates: Array = []


## 设置队友碰撞用的静态障碍（与玩家同一套 Rect2 墙体；由 main 在 setup 后传入）
func set_obstacles(obs: Array[Rect2]) -> void:
	obstacles = obs.duplicate()


## 给玩家施加无敌（奇异药品 5 秒 / 不知名的药剂 10 秒 / 镜光护体）
func grant_invincible(seconds: float) -> void:
	grant_buff("invincible", seconds)


## 通用增益：kind="invincible"（无敌）/ "regen"（持续回血，value=每秒回血点数）
## 已存在同 kind 时刷新为 max(剩余, duration) 并更新 value
func grant_buff(kind: String, duration: float, value: float = 0.0) -> void:
	var dur := maxf(0.0, duration)
	if dur <= 0.0:
		return
	if kind == "invincible":
		_invincible_t = maxf(_invincible_t, dur)
		_invincible_toast_cd = 0.0
		_update_buff_hud()
		return
	for b_v in _buffs:
		if b_v is Dictionary:
			var b: Dictionary = b_v
			if str(b.get("kind", "")) == kind:
				b["t"] = maxf(float(b.get("t", 0.0)), dur)
				b["total"] = maxf(float(b.get("total", 0.0)), dur)
				b["value"] = value
				_update_buff_hud()
				return
	_buffs.append({"kind": kind, "t": dur, "total": dur, "value": value})
	_update_buff_hud()


func is_invincible() -> bool:
	return _invincible_t > 0.0


func is_buff_active(kind: String) -> bool:
	return buff_time_left(kind) > 0.0


func buff_time_left(kind: String) -> float:
	if kind == "invincible":
		return maxf(0.0, _invincible_t)
	for b_v in _buffs:
		if b_v is Dictionary:
			var b: Dictionary = b_v
			if str(b.get("kind", "")) == kind:
				return maxf(0.0, float(b.get("t", 0.0)))
	return 0.0


func _clear_buffs() -> void:
	_buffs.clear()
	_invincible_t = 0.0
	_regen_acc = 0.0
	_invincible_toast_cd = 0.0
	_update_buff_hud()


func _update_buff_hud() -> void:
	if hud == null:
		return
	var parts: Array = []
	if _invincible_t > 0.0:
		parts.append(_tr("combat.buff.invincible_fmt", {"t": "%.1f" % _invincible_t}))
	for b_v in _buffs:
		if b_v is Dictionary:
			var b: Dictionary = b_v
			if str(b.get("kind", "")) == "regen" and float(b.get("t", 0.0)) > 0.0:
				parts.append(_tr("combat.buff.regen_fmt", {"t": "%.1f" % float(b.get("t", 0.0))}))
	var text := ""
	for p in parts:
		if text != "":
			text += " · "
		text += str(p)
	hud.set_buff(text)


## 每帧推进非无敌 Buff（regen：按秒累计，整点治疗并同步 GameState.stats.hp + 队伍 HUD）
func _update_buffs(delta: float) -> void:
	if _buffs.is_empty():
		return
	var keep: Array = []
	var ended_regen := false
	var saw_regen := false
	for b_v in _buffs:
		if not (b_v is Dictionary):
			continue
		var b: Dictionary = b_v
		var kind := str(b.get("kind", ""))
		var prev_t := float(b.get("t", 0.0))
		if prev_t <= 0.0:
			continue
		var step := minf(delta, prev_t)
		if kind == "regen":
			saw_regen = true
			_regen_acc += float(b.get("value", 0.0)) * step
			if _regen_acc >= 1.0:
				var whole := int(floor(_regen_acc))
				_regen_acc -= float(whole)
				_heal_player_points(whole)
		var nt := prev_t - delta
		if nt > 0.0:
			b["t"] = nt
			keep.append(b)
		elif kind == "regen":
			# 补上最后不足 1 点的零头（10 秒 10/s 正好 +100）
			var tail := int(round(_regen_acc))
			_regen_acc = 0.0
			if tail > 0:
				_heal_player_points(tail)
			ended_regen = true
	_buffs = keep
	if ended_regen and hud != null:
		hud.toast(_tr("combat.toast.regen_end"), Color(0.6, 0.95, 0.78))
	if saw_regen or not _buffs.is_empty():
		_update_buff_hud()


## 设置难度倍率（只影响之后生成的敌人；默认 1.0）
func set_difficulty(hp_mul: float, atk_mul: float, speed_mul: float = 1.0) -> void:
	hp_scale = maxf(0.05, hp_mul)
	atk_scale = maxf(0.05, atk_mul)
	speed_scale = maxf(0.0, speed_mul)


func setup(p_player: PlayerController, p_hud: ActionHUD, p_joystick: TouchJoystick, p_cam: CameraRig, p_bounds: Rect2) -> void:
	player = p_player
	hud = p_hud
	joystick = p_joystick
	cam = p_cam
	bounds = p_bounds
	_ensure_enemy_kinds()   # v2.7：启动时加载 data/monster_ai.json 合并 ENEMY_KINDS
	_font = load(FONT_PATH)
	if _ammo_label == null:
		_ammo_label = Label3D.new()
		_ammo_label.name = "AmmoLabel3D"
		_ammo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_ammo_label.font = _font
		_ammo_label.font_size = 56
		_ammo_label.pixel_size = 0.006
		_ammo_label.outline_size = 16
		_ammo_label.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
		_ammo_label.modulate = Color(1.0, 1.0, 1.0)
		_ammo_label.visible = false
		add_child(_ammo_label)
	_load_weapon()
	if _lock_ring == null:
		_lock_ring = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.72
		cm.bottom_radius = 0.72
		cm.height = 0.03
		_lock_ring.mesh = cm
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(1.0, 0.85, 0.35, 0.5)
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.emission_enabled = true
		lm.emission = Color(1.0, 0.8, 0.3)
		lm.emission_energy_multiplier = 1.3
		_lock_ring.material_override = lm
		_lock_ring.visible = false
		add_child(_lock_ring)
	if hud != null:
		if not hud.attack_pressed.is_connected(try_attack):
			hud.attack_pressed.connect(try_attack)
		if not hud.parry_pressed.is_connected(try_skill):
			hud.parry_pressed.connect(try_skill)
		if hud.has_signal("skill_pressed") and not hud.skill_pressed.is_connected(try_skill):
			hud.skill_pressed.connect(try_skill)
		if hud.has_signal("skill_selected") and not hud.skill_selected.is_connected(select_skill):
			hud.skill_selected.connect(select_skill)
		if hud.has_signal("skill_slot_pressed") and not hud.skill_slot_pressed.is_connected(try_skill_slot):
			hud.skill_slot_pressed.connect(try_skill_slot)
	_update_skill_hud(true)
	_update_ammo_hud(true)


## 读取当前装备的武器（GameState.equipped_weapon -> data/weapons.json），并挂到角色右手
## v1.20：热兵器读取 magazine/reload；换武器时从 GameState.ammo_for 取弹匣；同武器保留当前弹药/换弹进度
## v2.8：同时读取 reserve 备弹；不再提供“凭空满弹”参数（只有镜中大厅 refill_ammo 才补满）
func _load_weapon() -> void:
	weapon_id = "iron_pipe"
	w_type = "melee"
	w_atk = 20.0
	w_range = 1.75
	w_half_angle = 1.187
	w_cd = 0.44
	w_dur = 0.34
	w_hit_t0 = 0.10
	w_stagger_bonus = 1.5
	w_proj_speed = 16.0
	w_spread = 0.0
	w_auto_fire = false
	w_fire_rate = 0.0
	w_element = "blunt"   # 兜底 = 初始武器铁管（blunt）；读到武器表后按 element / type 解析
	var wd: Dictionary = {}
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		weapon_id = str(gs.equipped_weapon)
		var d: Dictionary = gs.weapon_def(weapon_id)
		if not d.is_empty():
			wd = d
			w_type = str(d.get("type", "melee"))
			w_atk = float(d.get("atk", 20))
			w_range = float(d.get("range", 1.75))
			w_half_angle = float(d.get("half_angle", 1.187))
			w_cd = float(d.get("cooldown", 0.44))
			w_dur = float(d.get("dur", 0.34))
			w_hit_t0 = float(d.get("hit_t0", 0.10))
			w_stagger_bonus = float(d.get("stagger_bonus", 1.5))
			w_proj_speed = float(d.get("projectile_speed", 16.0))
			w_spread = float(d.get("spread", 0.0))
			w_auto_fire = bool(d.get("auto_fire", false))
			w_fire_rate = float(d.get("fire_rate", 0.0))
			w_element = _weapon_element_for(str(d.get("element", "")), w_type)
	var same_weapon := (_loaded_weapon_key == weapon_id)
	if w_type == "ranged":
		if w_auto_fire and w_fire_rate <= 0.0:
			# 数据只写了 auto_fire 没写 fire_rate：兜底按武器冷却换算（发/秒）
			w_fire_rate = 1.0 / maxf(w_cd, 0.05)
		mag_size = maxi(1, int(wd.get("magazine", 1)))
		reload_time = maxf(0.05, float(wd.get("reload", 2.0)))
		reserve = _read_reserve_state(weapon_id)
		if not same_weapon:
			reloading = false
			_reload_t = 0.0
			_reload_pending = false
			ammo = _read_ammo_state(weapon_id, mag_size)
		else:
			ammo = clampi(ammo, 0, mag_size)
			reserve = clampi(reserve, 0, _reserve_max_for(weapon_id))
		_loaded_weapon_key = weapon_id
		_attack_buffered = false
		_coyote_candidates.clear()
	else:
		w_auto_fire = false
		w_fire_rate = 0.0
		mag_size = 0
		ammo = 0
		reserve = 0
		reload_time = 0.0
		reloading = false
		_reload_t = 0.0
		_reload_pending = false
		_loaded_weapon_key = weapon_id
	if player != null and player.rig != null:
		player.rig.set_weapon(weapon_id)
	if hud != null:
		hud.set_attack_label(_tr("combat.shoot") if w_type == "ranged" else _tr("combat.attack"))
	_update_ammo_hud(true)
	_update_skill_hud(true)


func _read_ammo_state(id: String, full: int) -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("ammo_for"):
		return clampi(int(gs.ammo_for(id)), 0, maxi(0, full))
	return full


func _reserve_max_for(id: String) -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("reserve_max"):
		return maxi(0, int(gs.reserve_max(id)))
	var d: Dictionary = {}
	if gs != null and gs.has_method("weapon_def"):
		d = gs.weapon_def(id)
	return maxi(0, int(d.get("reserve", maxi(0, int(d.get("magazine", 0))) * 3)))


func _read_reserve_state(id: String) -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("reserve_for"):
		return clampi(int(gs.reserve_for(id)), 0, _reserve_max_for(id))
	return _reserve_max_for(id)


func _write_ammo_state() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	if gs.has_method("set_ammo"):
		gs.set_ammo(weapon_id, ammo)
	if gs.has_method("set_reserve"):
		gs.set_reserve(weapon_id, reserve)


func _toast_no_ammo() -> void:
	if _no_ammo_toast_cd > 0.0:
		return
	_no_ammo_toast_cd = 1.2
	if hud != null:
		hud.toast(_tr("combat.no_ammo"), Color(1.0, 0.62, 0.42))


## 头顶 + HUD 弹药显示（热兵器：弹匣/换弹倒计时；冷兵器隐藏）
func _update_ammo_hud(force: bool = false) -> void:
	var txt := get_ammo_text()
	var show_all := (w_type == "ranged" and mag_size > 0)
	var show_now := show_all and active
	if _ammo_label != null:
		_ammo_label.visible = show_now
		if _ammo_label.text != txt:
			_ammo_label.text = txt
		_ammo_label.modulate = Color(1.0, 0.68, 0.32) if reloading else Color(1.0, 1.0, 1.0)
		if player != null:
			_ammo_label.position = player.position + Vector3(0.0, 2.05, 0.0)
	if hud != null:
		if force or txt != _last_ammo_text or show_now != _last_ammo_show or reloading != _last_ammo_reloading:
			hud.set_ammo(txt, show_now, reloading)
			_last_ammo_text = txt
			_last_ammo_show = show_now
			_last_ammo_reloading = reloading


## 弹药文本：热兵器 "弹匣/备弹"（v2.8：备弹有限）；换弹中显示「换弹中 x.xs」；冷兵器空串
func get_ammo_text() -> String:
	if w_type != "ranged" or mag_size <= 0:
		return ""
	if reloading:
		return _tr("combat.reload_fmt", {"t": "%.1f" % maxf(0.0, _reload_t)})
	return "%d/%d" % [ammo, reserve]


func is_reloading() -> bool:
	return reloading


func _weapon_damage() -> float:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		return float(gs.attack_damage(weapon_id))
	return w_atk


# ---------------------------------------------------------------- 属性 / 破防（v2.7）

## 规范化元素 id（未知/空返回 ""，表示无属性、不触发弱点/耐性）
func _normalize_element(el: Variant) -> String:
	if el == null:
		return ""
	var s := str(el).strip_edges().to_lower()
	if ELEMENTS.has(s):
		return s
	return ""


## 武器属性：优先 data/weapons.json element；缺省按 type 回退（近战 slash / 远程 pierce）
func _weapon_element_for(el: Variant, wtype: String) -> String:
	var e := _normalize_element(el)
	if e != "":
		return e
	return "pierce" if wtype == "ranged" else "slash"


## 技能属性：读 data/skills.json element；缺省用技能默认（火球 fire / 旋风斩 slash / 镜霜新星 ice）
func _skill_element(def: Dictionary, fallback: String) -> String:
	var e := _normalize_element(def.get("element", ""))
	return e if e != "" else fallback


# ---------------------------------------------------------------- 技能（v1.20）

func _skill_ids() -> Array:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("skill_ids"):
		var arr: Array = gs.skill_ids()
		if not arr.is_empty():
			return arr
	return SKILL_FALLBACK_ORDER.duplicate()


func _skill_def(id: String) -> Dictionary:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("skill_def"):
		var d: Dictionary = gs.skill_def(id)
		if not d.is_empty():
			return d
	if SKILL_FALLBACK.has(id):
		return SKILL_FALLBACK[id]
	return {}


func _skill_is_unlocked(id: String) -> bool:
	if id == "":
		return false
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("skill_unlocked"):
		return bool(gs.skill_unlocked(id))
	return id == "parry"


func _unlocked_skill_ids() -> Array:
	var out: Array = []
	for id_v in _skill_ids():
		var sid := str(id_v)
		if _skill_is_unlocked(sid):
			out.append(sid)
	return out


## 右下角 3 个技能按钮当前装配的技能 id（长度 3；空槽/未解锁/重复为 ""）
## 正常从 GameState.skill_slots_effective() 读取；无 GameState 时按解锁顺序兜底
func _equipped_skill_slot_ids() -> Array:
	var out: Array = ["", "", ""]
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("skill_slots_effective"):
		var arr: Array = gs.skill_slots_effective()
		for i in mini(3, arr.size()):
			var sid := str(arr[i])
			if sid != "" and _skill_is_unlocked(sid) and not out.has(sid):
				out[i] = sid
		return out
	var filled := 0
	for id_v in SKILL_FALLBACK_ORDER:
		if filled >= 3:
			break
		var sid2 := str(id_v)
		if _skill_is_unlocked(sid2) and not out.has(sid2):
			out[filled] = sid2
			filled += 1
	return out


## 第 slot 个技能按钮（0/1/2）上的技能 id
func skill_slot_id(slot: int) -> String:
	if slot < 0 or slot >= 3:
		return ""
	var ids := _equipped_skill_slot_ids()
	return str(ids[slot])


func _skill_cooldown_max(id: String) -> float:
	var d := _skill_def(id)
	if d.is_empty():
		return PARRY_CD if id == "parry" else 0.0
	return float(d.get("cooldown", PARRY_CD if id == "parry" else 0.0))


func _skill_name(id: String) -> String:
	var key := "skill." + id + ".name"
	var nm := _tr(key)
	if nm == "" or nm == key or nm.begins_with("⟦"):
		if id == "parry":
			return _tr("combat.parry")
		return id
	return nm


## 当前生效的技能 id（教学步骤 2 通过 _temp_skill_override 强制震刀）
func active_skill_id() -> String:
	if _temp_skill_override != "":
		return _temp_skill_override
	return active_skill


func skill_cooldown_left(id: String) -> float:
	if id == "parry":
		return maxf(0.0, _parry_cd)
	return maxf(0.0, float(skill_cds.get(id, 0.0)))


## 切换当前技能（仅已解锁；同步 GameState.active_skill 并刷新 HUD）
func select_skill(id: String) -> void:
	if not _skill_is_unlocked(id):
		return
	if _skill_def(id).is_empty():
		return
	active_skill = id
	_temp_skill_override = ""
	_attack_buffered = false
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("set_active_skill"):
		gs.set_active_skill(id)
	_update_skill_hud(true)


func _cycle_skill(dir: int) -> void:
	var ids := _unlocked_skill_ids()
	if ids.is_empty():
		return
	var cur := active_skill_id()
	var idx := ids.find(cur)
	if idx < 0:
		idx = 0 if dir > 0 else ids.size() - 1
	else:
		idx = (idx + dir + ids.size()) % ids.size()
	select_skill(str(ids[idx]))


## 重置技能冷却/投射物；force_parry=true 用于教学（锁定震刀）
func _reset_skills_for_combat(force_parry: bool) -> void:
	skill_cds.clear()
	_parry_cd = 0.0
	_parry_t = -1.0
	_temp_skill_override = ""
	_clear_skill_projectiles()
	active_skill = "parry"
	if force_parry:
		_temp_skill_override = "parry"
		return
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		var raw: Variant = gs.get("active_skill")
		var want := str(raw) if raw != null else "parry"
		if want != "" and _skill_is_unlocked(want) and not _skill_def(want).is_empty():
			active_skill = want


## 同步 3 个技能按钮状态（每帧调用；HUD 内部做变更检测）
func _update_skill_hud(force: bool = false) -> void:
	if hud == null:
		return
	if not active and not force:
		return
	var slot_ids := _equipped_skill_slot_ids()
	var slots: Array = []
	for i in 3:
		var sid := str(slot_ids[i])
		var unlocked := sid != "" and _skill_is_unlocked(sid)
		slots.append({
			"slot": i,
			"id": sid,
			"name": _skill_name(sid) if sid != "" else "",
			"unlocked": unlocked,
			"cd_left": skill_cooldown_left(sid) if sid != "" else 0.0,
			"cd_max": _skill_cooldown_max(sid) if sid != "" else 0.0,
		})
	hud.set_skill_bar(slots)


## 供外部（升级等）刷新技能栏
func refresh_skill_hud() -> void:
	_update_skill_hud(true)


## 释放指定技能（公共逻辑；返回是否成功）
func _cast_skill_by_id(id: String) -> bool:
	if id == "" or not _skill_is_unlocked(id):
		return false
	if skill_cooldown_left(id) > 0.0:
		return false
	var def := _skill_def(id)
	if def.is_empty():
		return false
	var kind := str(def.get("kind", id))
	if kind == "parry":
		if _parry_cd > 0.0:
			return false
		try_parry()
		return true
	_attack_buffered = false
	match kind:
		"fireball":
			_cast_fireball(def)
		"heal_party":
			_cast_heal_wave(def)
		"aoe_self":
			_cast_whirlwind(def)
		"frost_nova":
			_cast_frost_nova(def)
		"guard":
			_cast_mirror_guard(def)
		_:
			return false
	skill_cds[id] = maxf(0.0, float(def.get("cooldown", 4.0)))
	_update_skill_hud(true)
	return true


## 按右下角技能按钮释放（slot 0/1/2）
func try_skill_slot(slot: int) -> void:
	if not active or ui_paused or player == null:
		return
	var id := skill_slot_id(slot)
	if id == "":
		return
	_cast_skill_by_id(id)


## 兼容旧接口：释放当前 active_skill（教学强制震刀 / 旧测试 / 键盘旧行为）
func try_skill() -> void:
	if not active or ui_paused or player == null:
		return
	var id := active_skill_id()
	if not _skill_is_unlocked(id):
		id = "parry"
	_cast_skill_by_id(id)


func _cast_fireball(def: Dictionary) -> void:
	var mult := float(def.get("mult", 1.8))
	var radius := float(def.get("radius", 2.0))
	var max_range := float(def.get("range", 8.5))
	var element := _skill_element(def, "fire")
	var from_pos := player.position + Vector3(0.0, 0.95, 0.0)
	var dir := _forward(_face_yaw())
	var tgt := _nearest_enemy()
	if not tgt.is_empty():
		var tn: Node3D = tgt.node
		if tn != null and is_instance_valid(tn):
			var to := tn.position - player.position
			to.y = 0.0
			if to.length() > 0.02:
				dir = to.normalized()
	if player.model != null:
		player.model.rotation.y = atan2(dir.x, dir.z)
	var speed := 15.0
	var pnode := Node3D.new()
	pnode.name = "SkillFireball"
	add_child(pnode)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.2, 0.95)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.12)
	mat.emission_energy_multiplier = 2.2
	mi.material_override = mat
	pnode.add_child(mi)
	pnode.position = from_pos
	_skill_projectiles.append({
		"node": pnode,
		"vel": dir * speed,
		"life": maxf(0.1, max_range / speed),
		"radius": radius,
		"mult": mult,
		"element": element,
	})
	_spawn_ring_flash(player.position, Color(1.0, 0.62, 0.25, 0.45), 0.7, 0.2)
	_sfx("knife_draw.ogg", -9.0, 0.55)


func _clear_skill_projectiles() -> void:
	for pr_v in _skill_projectiles:
		if pr_v is Dictionary:
			var pn: Variant = (pr_v as Dictionary).get("node")
			if pn != null and is_instance_valid(pn):
				(pn as Node3D).queue_free()
	_skill_projectiles.clear()


func _update_skill_projectiles(delta: float) -> void:
	if _skill_projectiles.is_empty():
		return
	var keep: Array = []
	for pr_v in _skill_projectiles:
		if not (pr_v is Dictionary):
			continue
		var pr: Dictionary = pr_v
		var pnode: Node3D = pr.get("node") as Node3D
		if pnode == null or not is_instance_valid(pnode):
			continue
		pr["life"] = float(pr.get("life", 0.0)) - delta
		var vel: Vector3 = pr.get("vel", Vector3.ZERO)
		pnode.position += vel * delta
		var pos: Vector3 = pnode.position
		var hit := false
		if float(pr["life"]) <= 0.0:
			hit = true
		elif not _is_free(Vector3(pos.x, 0.0, pos.z), 0.12):
			hit = true
		else:
			for e in _enemies:
				if not e.alive:
					continue
				var en: Node3D = e.node
				if en == null or not is_instance_valid(en):
					continue
				var dx := en.position.x - pos.x
				var dz := en.position.z - pos.z
				if dx * dx + dz * dz <= 0.62 * 0.62:
					hit = true
					break
		if hit:
			_explode_fireball(pos, float(pr.get("radius", 2.0)), float(pr.get("mult", 1.8)), str(pr.get("element", "fire")), str(pr.get("killer", "player")), float(pr.get("base_dmg", -1.0)))
			if is_instance_valid(pnode):
				pnode.queue_free()
		else:
			keep.append(pr)
	_skill_projectiles = keep


## v2.8：base_dmg < 0 时沿用玩家武器攻击 × mult（旧行为）；队友技能传入自己的伤害基数与 killer
func _explode_fireball(pos: Vector3, radius: float, mult: float, element := "fire", killer := "player", base_dmg_override := -1.0) -> void:
	var center := Vector3(pos.x, 0.0, pos.z)
	_spawn_ring_flash(center, Color(1.0, 0.55, 0.22, 0.72), radius, 0.34)
	_spawn_shard_burst(center)
	if cam != null:
		cam.add_shake(0.12, 0.12)
	_sfx("hit_heavy.ogg", -7.0, 1.15)
	var base_dmg := base_dmg_override if base_dmg_override >= 0.0 else _weapon_damage() * mult
	var total := _enemies.size()
	for i in total:
		var e: Dictionary = _enemies[i]
		if not e.alive:
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - center
		to.y = 0.0
		var d := to.length()
		if d > radius:
			continue
		var dir := to / d if d > 0.01 else _forward(_face_yaw())
		_damage_enemy(e, base_dmg, dir, killer, element)


func _cast_heal_wave(def: Dictionary) -> void:
	var ratio := float(def.get("heal_ratio", 0.3))
	heal_player(maxi(1, int(round(float(player_max_hp()) * ratio))))
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm == null or not tm.alive:
			continue
		var add := maxi(1, int(round(float(tm.max_hp) * ratio)))
		tm.hp = mini(tm.max_hp, tm.hp + add)
		_spawn_ring_flash(tm.position, Color(0.55, 0.95, 0.62, 0.55), 0.8, 0.28)
	_spawn_ring_flash(player.position, Color(0.55, 0.95, 0.62, 0.62), 1.4, 0.34)
	_sfx("ui_confirm.ogg", -7.0, 1.05)
	_update_party_hud()


func _cast_whirlwind(def: Dictionary) -> void:
	var mult := float(def.get("mult", 1.5))
	var radius := float(def.get("radius", 2.7))
	var element := _skill_element(def, "slash")
	_spawn_ring_flash(player.position, Color(0.85, 0.92, 1.0, 0.62), radius, 0.3)
	if cam != null:
		cam.add_shake(0.14, 0.16)
	_sfx("knife_slice_1.ogg", -5.0, 0.85)
	var base_dmg := _weapon_damage() * mult
	var total := _enemies.size()
	for i in total:
		var e: Dictionary = _enemies[i]
		if not e.alive:
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - player.position
		to.y = 0.0
		var d := to.length()
		if d > radius:
			continue
		var dir := to / d if d > 0.01 else _forward(_face_yaw())
		_damage_enemy(e, base_dmg, dir, "player", element)


func _cast_frost_nova(def: Dictionary) -> void:
	var mult := float(def.get("mult", 1.2))
	var radius := float(def.get("radius", 3.0))
	var slow := float(def.get("slow", 0.5))
	var slow_dur := float(def.get("slow_dur", 3.0))
	var element := _skill_element(def, "ice")
	_spawn_ring_flash(player.position, Color(0.55, 0.82, 1.0, 0.68), radius, 0.38)
	if cam != null:
		cam.add_shake(0.1, 0.14)
	_sfx("hit_glass.ogg", -7.0, 1.3)
	var base_dmg := _weapon_damage() * mult
	var total := _enemies.size()
	for i in total:
		var e: Dictionary = _enemies[i]
		if not e.alive:
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - player.position
		to.y = 0.0
		var d := to.length()
		if d > radius:
			continue
		e["slow_t"] = slow_dur
		e["slow_factor"] = slow
		var dir := to / d if d > 0.01 else _forward(_face_yaw())
		_damage_enemy(e, base_dmg, dir, "player", element)


func _cast_mirror_guard(def: Dictionary) -> void:
	grant_invincible(float(def.get("invincible", 3.0)))
	var ratio := float(def.get("heal_ratio", 0.15))
	heal_player(maxi(1, int(round(float(player_max_hp()) * ratio))))
	_spawn_ring_flash(player.position, Color(0.5, 0.95, 1.0, 0.65), 1.5, 0.38)
	_sfx("ui_confirm.ogg", -7.0, 1.25)


## 战斗动作状态重置（攻击/震刀/换弹/击退/技能冷却/投射物；停止/重开时调用）
func _reset_action_state() -> void:
	if _attack_locks_player and player != null:
		player.locked = false
	_attack_locks_player = false
	_attack_t = -1.0
	_attack_cd = 0.0
	_attack_hit_done = false
	_attack_buffered = false
	_empty_melee = false
	_coyote_candidates.clear()
	_parry_t = -1.0
	_parry_cd = 0.0
	_shoot_target = {}
	_hold_fire_active = false
	_hold_fire_t = 0.0
	_pending_shots.clear()
	_rapid_hit_vfx_cd = 0.0
	_rapid_hit_sfx_cd = 0.0
	_rapid_text_cd = 0.0
	_rapid_muzzle_cd = 0.0
	_rapid_fire_sfx_cd = 0.0
	_reload_pending = false
	reloading = false
	_reload_t = 0.0
	_knock_vel = Vector3.ZERO
	_knock_t = 0.0
	skill_cds.clear()
	_clear_skill_projectiles()
	if hud != null:
		hud.clear_attack_hold()


func start_tutorial() -> void:
	mode = "tutorial"
	active = true
	ui_paused = false
	_reset_action_state()
	_clear_buffs()
	_clear_enemies()
	_clear_teammates()
	_loaded_weapon_key = ""
	_load_weapon()
	_player_hp = player_max_hp()
	_step = 0
	_parried_once = false
	_move_dist = 0.0
	_reset_skills_for_combat(true)
	if hud != null:
		hud.set_active(true)
		_update_party_hud()
		hud.set_enemy_count(0)
	_update_skill_hud(true)
	_update_ammo_hud(true)
	_enter_step(0)


## 镜界探索战斗：开始（可带队友 id 列表 + 跨层队伍状态 {id: {alive, hp, max_hp}}），失败由 player_died 通知外部
func start_battle(teammate_ids: Array = [], p_party_state: Dictionary = {}) -> void:
	mode = "battle"
	active = true
	ui_paused = false
	_battle_done = false
	_reset_action_state()
	_clear_buffs()
	_clear_enemies()
	_clear_teammates()
	_loaded_weapon_key = ""
	_load_weapon()
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		_player_hp = clampi(int(gs.stat("hp")), 1, player_max_hp())
	else:
		_player_hp = player_max_hp()
	_reset_skills_for_combat(false)
	_pending_party_state = p_party_state.duplicate(true)
	if hud != null:
		hud.set_active(true)
		hud.set_prompt("")
		hud.set_enemy_count(0)
	if not teammate_ids.is_empty() and player != null:
		spawn_party(teammate_ids)
	else:
		_pending_party_state = {}
	_update_party_hud()
	_update_skill_hud(true)
	_update_ammo_hud(true)


## 生成队友（最多 2 名）：顾清岚 / 夏栀 / 周航（带手持武器；阵亡状态从 _pending_party_state 恢复）
func spawn_party(ids: Array) -> void:
	for i in ids.size():
		if _teammates.size() >= 2:
			break
		var id := str(ids[i])
		if id == "":
			continue
		var tm := TeammateAI.new()
		add_child(tm)
		var off := Vector3(-1.25 + 2.5 * float(i), 0.0, 1.1)
		# 角色 id 与模型文件名可能不同（如周航用 student_c.glb），优先按 GameState 的人物卡模型映射
		var model_id := id
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("char_model_path"):
			var mp := str(gs.char_model_path(id))
			var base := mp.get_file().get_basename()
			if base != "":
				model_id = base
		var tm_weapon := ""
		var tm_max_hp := 80
		var tm_def := 10
		if gs != null:
			if gs.has_method("weapon_of"):
				tm_weapon = str(gs.weapon_of(id))
			if gs.has_method("max_hp_for"):
				tm_max_hp = int(gs.max_hp_for(id))
				if gs.has_method("total_def"):
					tm_def = int(gs.total_def(id))
		var spawn_pos := _find_free_spot(player.position + off, TEAMMATE_BODY_RADIUS, 1.4)
		tm.setup(id, model_id, spawn_pos, tm_weapon)
		tm.max_hp = maxi(1, tm_max_hp)
		tm.hp = tm.max_hp
		tm.defense = tm_def
		# 跨层状态：阵亡的队友保持阵亡（模型隐藏、不参与战斗），活着的继承血量
		if _pending_party_state.has(id):
			var pst: Dictionary = _pending_party_state[id]
			if not bool(pst.get("alive", true)):
				tm.alive = false
				tm.hp = 0
				if tm.rig != null:
					tm.rig.visible = false
			else:
				tm.hp = clampi(int(pst.get("hp", tm.max_hp)), 1, tm.max_hp)
		_teammates.append(tm)
	_pending_party_state = {}
	_update_party_hud()


## v1.20.1：队友升级后刷新在场队友的血量上限 / 防御并同步队伍血条（member_id 为空 = 刷新全部）
func refresh_teammate_stats(member_id := "") -> void:
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm != null and (member_id == "" or tm.member_id == member_id):
			tm.refresh_from_state(true)
	_update_party_hud()


## 导出当前队伍状态（用于跨房间 / 跨层保持阵亡与血量）
func get_party_state() -> Dictionary:
	var out := {}
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm == null:
			continue
		out[tm.member_id] = {"alive": tm.alive, "hp": tm.hp if tm.alive else 0, "max_hp": tm.max_hp}
	return out


## 当前阵亡队友列表 [{id, name}]
func get_dead_teammates() -> Array:
	var out: Array = []
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm != null and not tm.alive:
			out.append({"id": tm.member_id, "name": _tr("char." + tm.member_id + ".name")})
	return out


## 用复活药剂复活指定队友（半血归队；返回是否成功）
func revive_teammate(id: String) -> bool:
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm == null or tm.member_id != id or tm.alive:
			continue
		tm.revive(int(ceil(float(tm.max_hp) * 0.6)))
		var pos := player.position + Vector3(0.0, 0.0, 1.0) if player != null else tm.position
		tm.position = _find_free_spot(pos, TEAMMATE_BODY_RADIUS, 1.8)
		_spawn_ring_flash(tm.position, Color(0.6, 0.95, 1.0, 0.75), 1.1, 0.35)
		_sfx("ui_confirm.ogg", -7.0)
		_update_party_hud()
		return true
	return false


## 生成镜屑（保持旧接口：只生成 mirror_shard）
func spawn_enemy_at(pos: Vector3) -> void:
	_spawn_enemy(pos, "mirror_shard")


## 生成指定种类的小怪 / 精英：mirror_shard | shadow_hand | watcher_eye | cracked_mask |
## mirror_wisp | glass_spider | echo_bat | reflect_mage | shard_knight | mirror_priest | mimic_chest | crystal_golem
## （若传入 Boss 名会自动转给 spawn_boss）
func spawn_enemy_kind(pos: Vector3, kind: String) -> void:
	if _is_boss_kind(kind):   # v2.7：Boss 判定来自 data/monster_ai.json is_boss（不再写死名称）
		spawn_boss(kind, pos)
		return
	_spawn_enemy(pos, kind)


## 当前存活敌人数量（含睡眠中的伏击怪）
func get_alive_count() -> int:
	return _alive_count()


## 更新战斗边界（供外部切图 / 调整竞技场用）
func set_bounds(r: Rect2) -> void:
	bounds = r


## 玩家当前生命上限（随等级 + 防具变化：GameState.stats.max_hp；无 GameState 回退常量）
func player_max_hp() -> int:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		var m := int(gs.stat("max_hp"))
		if m > 0:
			return m
	return PLAYER_MAX_HP


## 回复玩家生命（不超过 player_max_hp；同步 GameState.stats["hp"] 与队伍 HUD）
func heal_player(amount: int) -> void:
	if amount <= 0:
		return
	_player_hp = mini(player_max_hp(), _player_hp + amount)
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = _player_hp
		gs.stats_changed.emit()
	_update_party_hud()


## 内部：按整数点回血并同步 GameState（regen buff 用；上限 player_max_hp）
func _heal_player_points(points: int) -> void:
	if points <= 0:
		return
	var before := _player_hp
	_player_hp = mini(player_max_hp(), _player_hp + points)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and (int(gs.stat("hp")) != _player_hp or _player_hp != before):
		gs.stats["hp"] = _player_hp
		gs.stats_changed.emit()
	_update_party_hud()


## 面板打开期间暂停战斗；恢复时把 GameState 的 HP（背包里使用绷带等）同步回战斗，并重新读取装备武器
func set_ui_paused(paused: bool) -> void:
	ui_paused = paused
	if paused:
		_attack_buffered = false
		_hold_fire_active = false
		_hold_fire_t = 0.0
		if hud != null:
			hud.clear_attack_hold()
	else:
		sync_player_hp_from_state()
		_load_weapon()


func sync_player_hp_from_state() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	_player_hp = clampi(int(gs.stat("hp")), 0, player_max_hp())
	_update_party_hud()


## 位置是否可站立（在 bounds 内且不在任何墙体障碍里）
func _is_free(pos: Vector3, radius := TEAMMATE_BODY_RADIUS) -> bool:
	if pos.x < bounds.position.x + radius or pos.x > bounds.end.x - radius:
		return false
	if pos.z < bounds.position.y + radius or pos.z > bounds.end.y - radius:
		return false
	var p := Vector2(pos.x, pos.z)
	for r in obstacles:
		if r.grow(radius).has_point(p):
			return false
	return true


## 在 center 附近找一个可站立的空位（由近到远环形搜索；找不到则退回 bounds 内的 clamp 位置）
func _find_free_spot(center: Vector3, radius := TEAMMATE_BODY_RADIUS, max_dist := 2.4) -> Vector3:
	var base := Vector3(
		clampf(center.x, bounds.position.x + radius, bounds.end.x - radius),
		0.0,
		clampf(center.z, bounds.position.y + radius, bounds.end.y - radius))
	if _is_free(base, radius):
		return base
	var steps := 16
	for ring in range(1, 5):
		var d := max_dist * float(ring) / 4.0
		for i in steps:
			var ang := TAU * float(i) / float(steps) + float(ring) * 0.37
			var p := Vector3(center.x + sin(ang) * d, 0.0, center.z + cos(ang) * d)
			if _is_free(p, radius):
				return p
	return base


## 带碰撞的移动（X/Z 分轴滑动）：返回是否真的移动了
func _move_teammate(tm: TeammateAI, dx: float, dz: float) -> bool:
	var moved := false
	var r := tm.body_radius
	var nx := tm.position.x + dx
	if absf(dx) > 0.00001 and _is_free(Vector3(nx, 0.0, tm.position.z), r):
		tm.position.x = nx
		moved = true
	var nz := tm.position.z + dz
	if absf(dz) > 0.00001 and _is_free(Vector3(tm.position.x, 0.0, nz), r):
		tm.position.z = nz
		moved = true
	return moved


## 把离 pos 超过 radius 的存活队友挪到 pos 周围环形位置（只选不在墙体里的空位，并 clamp 进 bounds）
func snap_teammates_near(pos: Vector3, radius := 2.2) -> void:
	var alive_list: Array = []
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm != null and tm.alive:
			alive_list.append(tm)
	if alive_list.is_empty():
		return
	var count := alive_list.size()
	for i in count:
		var tm: TeammateAI = alive_list[i] as TeammateAI
		var dx := tm.position.x - pos.x
		var dz := tm.position.z - pos.z
		if dx * dx + dz * dz <= radius * radius and _is_free(tm.position, tm.body_radius):
			continue
		var ang := TAU * float(i) / float(count) + PI * 0.35
		var ring_r := radius * 0.62
		var want := Vector3(pos.x + sin(ang) * ring_r, 0.0, pos.z + cos(ang) * ring_r)
		tm.position = _find_free_spot(want, tm.body_radius, 2.2)


## 生成剧情 Boss：kind = "shard_guardian"（碎镜守卫）| "reflection_linzhou"（倒影·林昼）
## 调用前请先 start_battle(...)；Boss 加入 _enemies，清场后由 _kill_enemy 正常发出 battle_cleared
func spawn_boss(kind: String, pos: Vector3 = Vector3.ZERO) -> void:
	_ensure_enemy_kinds()
	var k := kind
	if not _is_boss_kind(k):
		push_warning("ActionCombat.spawn_boss: unknown kind '%s', fallback to shard_guardian" % kind)
		k = "shard_guardian"
	_spawn_enemy(pos, k)
	# v2.7：Boss 登场 toast 由配置 intro_toast_key 驱动（目前仅倒影·林昼）
	if hud != null:
		var cfg := _enemy_config(k)
		var intro_key := str(cfg.get("intro_toast_key", ""))
		if intro_key != "":
			hud.toast(_tr(intro_key), _cfg_color(cfg, "intro_toast_color", Color(1.0, 0.62, 0.56)))


## 战败 / 重开通用清理：HP 回满（含 GameState）、清空敌人 / 队友 / 光弹、重置一次性标记。
## 随后由调用方重新 start_battle(teammates) + spawn_boss(kind, pos) + spawn_enemy_*；
## 若此前 mode 已是 battle，也可在这之后直接 spawn_boss / spawn_enemy_kind 重新开打。
func restart_battle() -> void:
	_reset_action_state()
	_clear_buffs()
	_clear_enemies()
	_clear_teammates()
	_loaded_weapon_key = ""
	_load_weapon()
	_player_hp = player_max_hp()
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = player_max_hp()
		gs.stats_changed.emit()
	mode = "battle"
	active = true
	ui_paused = false
	_pending_party_state = {}
	_battle_done = false
	_parried_once = false
	_move_dist = 0.0
	_reset_skills_for_combat(false)
	if joystick != null:
		joystick.value = Vector2.ZERO
	if player != null:
		player.locked = false
	if _lock_ring != null:
		_lock_ring.visible = false
	if hud != null:
		hud.set_active(true)
		hud.set_prompt("")
		hud.set_enemy_count(0)
		hud.clear_target()
	_update_party_hud()
	_update_skill_hud(true)
	_update_ammo_hud(true)


## 便捷：清理后直接重开一场 Boss 战（不重新带队友；需要队友请用 restart_battle() 后自行 start_battle + spawn_boss）
func restart_boss(kind: String, pos: Vector3 = Vector3.ZERO) -> void:
	restart_battle()
	start_battle([])
	spawn_boss(kind, pos)


func stop() -> void:
	active = false
	ui_paused = false
	_reset_action_state()
	_clear_buffs()
	_pending_party_state = {}
	_battle_done = true   # 停止后不再发 battle_cleared，直到下一次 start_battle / restart_battle
	# v2.8：停止战斗不再自动补弹（弹药只在镜中大厅补满）
	_loaded_weapon_key = weapon_id
	if joystick != null:
		joystick.value = Vector2.ZERO
	if player != null:
		player.locked = true
	if hud != null:
		hud.set_active(false)
		hud.clear_target()
	_update_ammo_hud(true)
	_update_skill_hud(true)
	_clear_enemies()
	_clear_teammates()
	if _lock_ring != null:
		_lock_ring.visible = false


func _clear_teammates() -> void:
	for tm in _teammates:
		if tm != null and is_instance_valid(tm):
			tm.queue_free()
	_teammates.clear()
	_lock_target = {}


func _update_party_hud() -> void:
	if hud == null:
		return
	var rows: Array = []
	rows.append({"id": "lin_zhou", "name": _tr("char.lin_zhou.name"), "hp": _player_hp, "max_hp": player_max_hp()})
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm != null:
			rows.append({"id": tm.member_id, "name": _tr("char." + tm.member_id + ".name"), "hp": tm.hp if tm.alive else 0, "max_hp": tm.max_hp, "dead": not tm.alive})
	hud.set_party(rows)


func _tr(key: String, args: Dictionary = {}) -> String:
	var loc := get_node_or_null("/root/Loc")
	if loc != null:
		return str(loc.t(key, args))
	return key


func _enter_step(n: int) -> void:
	_step = n
	match n:
		0:
			_prompt(_tr("combat.tutorial.move"))
		1:
			_spawn_enemy(_front_point(2.5, 0.0))
			_prompt(_tr("combat.tutorial.attack"))
		2:
			_spawn_enemy(_front_point(2.6, -1.3))
			_spawn_enemy(_front_point(2.6, 1.3))
			_prompt(_tr("combat.tutorial.parry"))
		3:
			_spawn_enemy(_front_point(3.0, -1.8))
			_spawn_enemy(_front_point(3.0, 1.8))
			_prompt(_tr("combat.tutorial.clear"))
		4:
			_finish()


func _prompt(text: String) -> void:
	if hud != null:
		hud.set_prompt(text)


func _finish() -> void:
	if not active:
		return
	active = false
	_attack_buffered = false
	_coyote_candidates.clear()
	_clear_skill_projectiles()
	if joystick != null:
		joystick.value = Vector2.ZERO
	if hud != null:
		hud.set_prompt("")
		hud.toast(_tr("combat.tutorial.clear_done"), Color(0.7, 0.95, 1.0))
	_update_ammo_hud(true)
	if player != null:
		player.locked = true
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = _player_hp
		gs.stats_changed.emit()
	tutorial_finished.emit()


## 音频（通过 /root 取 autoload，避免 --check-only 独立检查时找不到 autoload 标识符）
func _sfx(file_name: String, volume_db := -6.0, pitch := 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(file_name, volume_db, pitch)


# ---------------------------------------------------------------- 输入（键盘）

func _input(event: InputEvent) -> void:
	if not active or ui_paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc in [KEY_J, KEY_SPACE, KEY_Z]:
			try_attack()
			get_viewport().set_input_as_handled()
		elif kc in [KEY_K, KEY_SHIFT, KEY_1, KEY_KP_1]:
			try_skill_slot(0)
			get_viewport().set_input_as_handled()
		elif kc in [KEY_L, KEY_2, KEY_KP_2]:
			try_skill_slot(1)
			get_viewport().set_input_as_handled()
		elif kc in [KEY_X, KEY_U, KEY_3, KEY_KP_3]:
			try_skill_slot(2)
			get_viewport().set_input_as_handled()
		elif kc == KEY_R:
			try_reload()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 玩家动作

func _face_yaw() -> float:
	if player == null or player.model == null:
		return 0.0
	return player.model.rotation.y


func _forward(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func _nearest_enemy(max_dist := 99.0) -> Dictionary:
	if player == null:
		return {}
	return _nearest_enemy_to(player.position, max_dist)


func _nearest_enemy_to(from: Vector3, max_dist := 99.0) -> Dictionary:
	var best := {}
	var bd := max_dist
	for e in _enemies:
		if not e.alive:
			continue
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var d: float = from.distance_to(node.position)
		if d < bd:
			bd = d
			best = e
	return best


## 敌人索敌：离 from 最近的队伍成员（玩家或存活队友）
func _nearest_party_target(from: Vector3) -> Dictionary:
	var best := {"pos": player.position if player != null else from, "kind": "player", "tm": null}
	var bd := from.distance_to(player.position) if player != null else 999.0
	for tm_v in _teammates:
		var tm: TeammateAI = tm_v as TeammateAI
		if tm == null or not tm.alive:
			continue
		var d: float = from.distance_to(tm.position)
		if d < bd:
			bd = d
			best = {"pos": tm.position, "kind": "teammate", "tm": tm}
	return best


func _face_nearest_enemy(max_dist := 2.6) -> void:
	var e := _nearest_enemy(max_dist)
	if e.is_empty() or player == null or player.model == null:
		return
	var node: Node3D = e.node
	var to := node.position - player.position
	to.y = 0.0
	if to.length() > 0.05:
		player.model.rotation.y = atan2(to.x, to.z)


func try_attack() -> void:
	if not active or ui_paused or player == null or _parry_t > 0.0:
		return
	if w_type == "ranged":
		if reloading:
			return
		if ammo <= 0:
			if reserve > 0:
				try_reload()
				return
			# v2.8：弹匣+备弹都空 → 不能开枪也不能换弹；改为近身枪托/空手敲（永不软锁）
			_toast_no_ammo()
			if _attack_t >= 0.0 or _attack_cd > 0.0:
				return
			_start_empty_melee_attack()
			return
		if _attack_t >= 0.0 or _attack_cd > 0.0:
			return
		_try_shoot()
		return
	# 冷兵器：可以边移动边攻击（不锁 player.locked，元气骑士式走砍）
	if _attack_t >= 0.0 or _attack_cd > 0.0:
		# 土狼时间：冷却剩 ≤0.15s 时缓存一次攻击输入，冷却好后自动出招
		if _attack_cd <= COYOTE_BUFFER:
			_attack_buffered = true
		return
	_start_melee_attack()


## 冷兵器起手（同时记录命中宽容候选）
func _start_melee_attack() -> void:
	_empty_melee = false
	_face_nearest_enemy(maxf(w_range + 0.6, 2.4))
	_attack_yaw = _face_yaw()
	if player.rig != null:
		player.rig.play_attack(0, w_dur)
	_attack_t = 0.0
	_attack_hit_done = false
	_attack_cd = w_cd
	_shoot_target = {}
	_attack_buffered = false
	_capture_coyote_candidates()
	_sfx("knife_slice_1.ogg", -7.0, randf_range(0.95, 1.12))


## v2.8：热武器彻底没子弹（弹匣+备弹=0）时的近身枪托/空手敲保底（伤害 = 武器攻击×0.35 最少 6，blunt）
func _start_empty_melee_attack() -> void:
	_empty_melee = true
	_face_nearest_enemy(2.4)
	_attack_yaw = _face_yaw()
	if player.rig != null:
		player.rig.play_attack(0, EMPTY_MELEE_DUR)
	_attack_t = 0.0
	_attack_hit_done = false
	_attack_cd = EMPTY_MELEE_CD
	_shoot_target = {}
	_attack_buffered = false
	_coyote_candidates.clear()
	_sfx("knife_slice_1.ogg", -9.0, 1.15)


## 起手时记录候选敌人（距离 w_range+0.8、角度 w_half_angle+0.35 内的存活敌人）
func _capture_coyote_candidates() -> void:
	_coyote_candidates.clear()
	if player == null or w_type == "ranged":
		return
	var fwd := _forward(_attack_yaw)
	var cand_range := w_range + 0.8
	var cand_angle := w_half_angle + 0.35
	for e in _enemies:
		if not e.alive:
			continue
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var to := node.position - player.position
		to.y = 0.0
		var d := to.length()
		if d > cand_range or d < 0.01:
			continue
		var ang := acos(clampf(fwd.dot(to / d), -1.0, 1.0))
		if ang > cand_angle:
			continue
		_coyote_candidates.append(e)


## 手动换弹（热兵器；换弹期间可移动但不能开枪；弹匣满/冷兵器/无备弹/已在换弹则忽略）
func try_reload() -> void:
	if not active or ui_paused:
		return
	if w_type != "ranged" or mag_size <= 0 or reloading:
		return
	if ammo >= mag_size:
		return
	if reserve <= 0:
		_toast_no_ammo()
		return
	reloading = true
	_reload_t = maxf(0.05, reload_time)
	_reload_pending = false
	_attack_buffered = false
	_coyote_candidates.clear()
	_sfx("knife_draw.ogg", -11.0, 0.7)
	_update_ammo_hud(true)


## 远程武器（手枪 / 霰弹枪 / AK47 / 狙击步枪）：锁定射程内最近敌人并射击；
## 热武器开枪时必须站定（锁 player.locked，收枪后恢复移动）；命中时结算伤害
func _try_shoot() -> void:
	_empty_melee = false
	_face_nearest_enemy(maxf(w_range, 6.0))
	var yaw := _face_yaw()
	_attack_yaw = yaw
	player.locked = true
	_attack_locks_player = true
	if player.rig != null:
		player.rig.play_attack(2, w_dur)
	_attack_t = 0.0
	_attack_hit_done = false
	_attack_cd = w_cd
	_shoot_target = _nearest_enemy(maxf(w_range, 6.0))
	_coyote_candidates.clear()
	_attack_buffered = false
	_reload_pending = false
	# 消耗一发子弹并写回 GameState；打空且还有备弹时收招结束自动换弹
	ammo = maxi(0, ammo - 1)
	_write_ammo_state()
	if ammo <= 0:
		_reload_pending = reserve > 0
	_update_ammo_hud(true)
	var pitch := 1.5
	if weapon_id == "shotgun":
		pitch = 0.62
	elif weapon_id == "sniper":
		pitch = 0.55
	elif weapon_id == "ak47":
		pitch = 0.9
	_sfx("knife_draw.ogg", -8.0, pitch)
	_spawn_muzzle_flash(player.position, yaw)


func _do_shoot_hit() -> void:
	_apply_shot_hit(_shoot_target, _attack_yaw, false)


## v2.9：结算一发远程命中（普通点射与按住连发共用；rapid=true 时只节流命中特效/音效，伤害逐发结算）
func _apply_shot_hit(target: Dictionary, yaw: float, rapid := false) -> void:
	if player == null:
		return
	var fwd := _forward(yaw)
	# 扇形远程（霰弹枪）：命中射程内扇形全部敌人
	if w_spread > 0.0:
		var any_hit := false
		for e in _enemies:
			if not e.alive:
				continue
			var node: Node3D = e.node
			if node == null or not is_instance_valid(node):
				continue
			var to_e := node.position - player.position
			to_e.y = 0.0
			var d_e := to_e.length()
			if d_e > w_range + 0.3 or d_e < 0.01:
				continue
			var ang_e := acos(clampf(fwd.dot(to_e / d_e), -1.0, 1.0))
			if ang_e > w_spread:
				continue
			_spawn_tracer(player.position + Vector3(0.0, 0.95, 0.0), node.position + Vector3(0.0, 0.5, 0.0))
			var dmg_e := _weapon_damage()
			if str(e.state) == "stagger":
				dmg_e *= w_stagger_bonus
			_damage_enemy(e, dmg_e, to_e / d_e, "player", w_element, rapid)
			any_hit = true
		if not any_hit:
			_spawn_tracer(player.position + Vector3(0.0, 0.95, 0.0), player.position + fwd * w_range + Vector3(0.0, 0.95, 0.0))
		return
	var e := target
	if e.is_empty() or not bool(e.get("alive", false)):
		_spawn_tracer(player.position + Vector3(0.0, 0.95, 0.0), player.position + fwd * minf(w_range, 7.0) + Vector3(0.0, 0.95, 0.0))
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var to := node.position - player.position
	to.y = 0.0
	if to.length() > w_range + 0.5:
		return
	_spawn_tracer(player.position + Vector3(0.0, 0.95, 0.0), node.position + Vector3(0.0, 0.5, 0.0))
	var dmg := _weapon_damage()
	if e.state == "stagger":
		dmg *= w_stagger_bonus
	_damage_enemy(e, dmg, to.normalized(), "player", w_element, rapid)


## v2.9：按住射击按钮 / 键盘攻击键（J、空格、Z）保持触发
func _is_fire_held() -> bool:
	if hud != null and hud.is_attack_held():
		return true
	if Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_Z):
		return true
	return false


## v2.9：按住连发（仅 ranged 且 weapons.json auto_fire=true；狙击枪/近战不会进入）
func _update_hold_fire(delta: float) -> void:
	var held := _is_fire_held()
	if not held or w_type != "ranged" or not w_auto_fire or w_fire_rate <= 0.0 or player == null:
		_hold_fire_active = false
		_hold_fire_t = 0.0
		return
	var interval := 1.0 / w_fire_rate
	if not _hold_fire_active:
		# 按下那一发已由输入事件触发 try_attack；连发计时从下一帧开始
		_hold_fire_active = true
		_hold_fire_t = interval
		return
	_hold_fire_t -= delta
	if reloading or _parry_t > 0.0:
		# 换弹/震刀期间按住不放：保持在「下次可开火」状态，结束后立刻续射（不攒一帧多发）
		_hold_fire_t = interval
		return
	var shots := 0
	while _hold_fire_t <= 0.0 and shots < 3:
		if not _hold_fire_shot():
			_hold_fire_t = 0.0
			break
		_hold_fire_t += interval
		shots += 1
	if _hold_fire_t < -interval:
		_hold_fire_t = 0.0


## v2.9：连发单发（扣 1 发子弹 + 写回 GameState + 立即排入命中队列；不重置连发计时）
func _hold_fire_shot() -> bool:
	if not active or ui_paused or player == null or _parry_t > 0.0:
		return false
	if w_type != "ranged" or reloading:
		return false
	if ammo <= 0:
		if reserve > 0:
			try_reload()
		return false
	_empty_melee = false
	_face_nearest_enemy(maxf(w_range, 6.0))
	var yaw := _face_yaw()
	_attack_yaw = yaw
	player.locked = true
	_attack_locks_player = true
	if player.rig != null:
		player.rig.play_attack(2, w_dur)
	# 连发时重置收招计时（命中由 _pending_shots 逐发结算；_attack_hit_done=true 跳过常规单发命中）
	_attack_t = 0.0
	_attack_hit_done = true
	_attack_cd = w_cd
	_shoot_target = _nearest_enemy(maxf(w_range, 6.0))
	_coyote_candidates.clear()
	_attack_buffered = false
	_reload_pending = false
	var target := _shoot_target
	ammo = maxi(0, ammo - 1)
	_write_ammo_state()
	if ammo <= 0 and reserve > 0:
		try_reload()
	_update_ammo_hud(true)
	# 60 发/秒时节流枪声与枪口火光（伤害/弹道/扣弹仍逐发结算）
	if _rapid_fire_sfx_cd <= 0.0:
		_rapid_fire_sfx_cd = 0.045
		var pitch := 1.5
		if weapon_id == "shotgun":
			pitch = 0.62
		elif weapon_id == "sniper":
			pitch = 0.55
		elif weapon_id == "ak47":
			pitch = 0.9
		_sfx("knife_draw.ogg", -8.0, pitch)
	if _rapid_muzzle_cd <= 0.0:
		_rapid_muzzle_cd = 0.028
		_spawn_muzzle_flash(player.position, yaw)
	_pending_shots.append({"t": maxf(0.0, w_hit_t0), "target": target, "yaw": yaw, "rapid": true})
	return true


## v2.9：连发命中队列结算（到 hit_t0 时结算；目标已死则自动转火最近的存活敌人）
func _update_pending_shots(delta: float) -> void:
	if _pending_shots.is_empty():
		return
	var queue := _pending_shots.duplicate()
	_pending_shots.clear()
	for sh_v in queue:
		if not active:
			break
		if not (sh_v is Dictionary):
			continue
		var sh: Dictionary = sh_v
		sh["t"] = float(sh.get("t", 0.0)) - delta
		if float(sh["t"]) > 0.0:
			_pending_shots.append(sh)
			continue
		var target: Dictionary = sh.get("target", {})
		if bool(sh.get("rapid", false)) and (target.is_empty() or not bool(target.get("alive", false)) or target.get("node") == null):
			var new_t := _nearest_enemy(maxf(w_range, 6.0))
			if not new_t.is_empty():
				target = new_t
		_apply_shot_hit(target, float(sh.get("yaw", _attack_yaw)), bool(sh.get("rapid", false)))
	if not active:
		_pending_shots.clear()


func try_parry() -> void:
	if not active or ui_paused or player == null or _parry_cd > 0.0 or _attack_t >= 0.0:
		return
	_attack_buffered = false
	_coyote_candidates.clear()
	_face_nearest_enemy(2.8)
	_parry_t = PARRY_WINDOW
	_parry_cd = PARRY_CD
	skill_cds["parry"] = _parry_cd
	if player.rig != null:
		player.rig.play_attack(1, 0.30)
	_sfx("ui_tick.ogg", -9.0, 1.5)
	_spawn_ring_flash(player.position, Color(0.55, 0.88, 1.0, 0.5), 0.9, 0.28)
	_update_skill_hud(true)


func _do_player_hit() -> void:
	var yaw := _attack_yaw
	var fwd := _forward(yaw)
	# v2.8：空仓近身敲使用较短的枪托范围/伤害/钝击属性；正常冷兵器沿用武器数值
	var eff_range := EMPTY_MELEE_RANGE if _empty_melee else w_range
	var eff_half := EMPTY_MELEE_HALF_ANGLE if _empty_melee else w_half_angle
	var eff_stagger := EMPTY_MELEE_STAGGER_BONUS if _empty_melee else w_stagger_bonus
	var eff_element := "blunt" if _empty_melee else w_element
	var eff_base_dmg := maxf(EMPTY_MELEE_MIN_DMG, _weapon_damage() * EMPTY_MELEE_MULT) if _empty_melee else _weapon_damage()
	_spawn_slash_arc(player.position, yaw, eff_range, eff_half)
	var hits := 0
	var hit_ids := {}
	for e in _enemies:
		if not e.alive:
			continue
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var to := node.position - player.position
		to.y = 0.0
		var d := to.length()
		if d > eff_range + 0.25 or d < 0.01:
			continue
		var ang := acos(clampf(fwd.dot(to / d), -1.0, 1.0))
		if ang > eff_half:
			continue
		var dmg := eff_base_dmg
		if e.state == "stagger":
			dmg *= eff_stagger
		_damage_enemy(e, dmg, to / d, "player", eff_element)
		hit_ids[node.get_instance_id()] = true
		hits += 1
	# 冷兵器命中宽容（土狼时间）：起手时在候选范围、命中时短暂离开扇形的敌人仍结算（空仓敲不记录候选）
	if _coyote_candidates.size() > 0:
		for ce_v in _coyote_candidates:
			if not (ce_v is Dictionary):
				continue
			var ce: Dictionary = ce_v
			if not bool(ce.get("alive", false)):
				continue
			var cn: Node3D = ce.node
			if cn == null or not is_instance_valid(cn):
				continue
			if hit_ids.has(cn.get_instance_id()):
				continue
			var to2 := cn.position - player.position
			to2.y = 0.0
			var d2 := to2.length()
			if d2 < 0.01 or d2 > eff_range + 1.0:
				continue
			var ang2 := acos(clampf(fwd.dot(to2 / d2), -1.0, 1.0))
			if ang2 > eff_half + 0.45:
				continue
			var dmg2 := eff_base_dmg
			if str(ce.state) == "stagger":
				dmg2 *= eff_stagger
			_damage_enemy(ce, dmg2, to2 / d2, "player", eff_element)
			hit_ids[cn.get_instance_id()] = true
			hits += 1
	if hits > 0 and cam != null:
		cam.add_shake(0.07, 0.10)


## killer：击杀归属（"player" = 主角；队友 member_id = 该队友自己击杀 → 经验只给该队友，v1.20.2）
## element：攻击属性（v2.7；"" = 无属性不触发弱点/耐性；弱点 ×1.5 并累计破防、耐性 ×0.6、破防中额外 ×1.25）
func _damage_enemy(e: Dictionary, dmg: float, dir: Vector3, killer := "player", element := "", rapid := false) -> void:
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	# 睡眠中的伏击怪被命中立刻醒来
	if str(e.get("state", "")) == "sleep":
		_wake_ambush(e)
	# ---- v2.7 属性倍率：弱点 / 耐性 / 破防增伤 ----
	var el := _normalize_element(element)
	var weak_el := str(e.get("weak_element", ""))
	var resist_el := str(e.get("resist_element", ""))
	var is_weak := el != "" and weak_el != "" and el == weak_el
	var is_resist := el != "" and resist_el != "" and el == resist_el and not is_weak
	var was_broken := bool(e.get("broken", false))
	if is_resist:
		dmg *= RESIST_MULT
	if is_weak:
		dmg *= WEAK_MULT
	if was_broken:
		dmg *= BREAK_DMG_MULT
	# 护甲减伤（默认 1.0；见 ENEMY_KINDS.armor）
	dmg *= float(e.get("armor", 1.0))
	e.hp = maxf(0.0, float(e.hp) - dmg)
	# 击退（不推出边界；Boss 击退减半，见 ENEMY_KINDS.knockback）
	var margin := float(e.get("clamp_margin", 0.5))
	var kb := float(e.get("knockback", 0.42))
	var np := node.position + dir * kb
	np.x = clampf(np.x, bounds.position.x + margin, bounds.position.x + bounds.size.x - margin)
	np.z = clampf(np.z, bounds.position.y + margin, bounds.position.y + bounds.size.y - margin)
	node.position = np
	# 命中环闪：破防金色 / 弱点金色 / 耐性冷蓝 / 普通白光
	var do_vfx := true
	var do_sfx := true
	var do_text := true
	if rapid:
		# v2.9：60 发/秒连发时节流环闪/命中声/弱点跳字（伤害、扣血、破防累计仍逐发生效）
		if _rapid_hit_vfx_cd > 0.0:
			do_vfx = false
		else:
			_rapid_hit_vfx_cd = 0.045
		if _rapid_hit_sfx_cd > 0.0:
			do_sfx = false
		else:
			_rapid_hit_sfx_cd = 0.055
		if _rapid_text_cd > 0.0:
			do_text = false
		else:
			_rapid_text_cd = 0.20
	var flash_col := Color(0.95, 0.97, 1.0, 0.6)
	var flash_radius := 0.55
	if was_broken:
		flash_col = Color(1.0, 0.82, 0.34, 0.72)
		flash_radius = 0.68
	elif is_weak:
		flash_col = Color(1.0, 0.88, 0.42, 0.68)
	elif is_resist:
		flash_col = Color(0.55, 0.68, 0.9, 0.55)
	if do_vfx:
		_spawn_ring_flash(node.position, flash_col, flash_radius, 0.2)
	if do_sfx:
		_sfx("hit_glass.ogg", -6.0, randf_range(0.95, 1.1))
	# 战斗跳字（弱点！/ 耐性）；破防状态由敌人身上的「破防」标记 + 金色血条 / 环闪区分
	var text_y := float(e.get("mark_y", 1.55)) + 0.30
	if is_weak:
		if do_text:
			_spawn_combat_text(node.position, _tr("combat.weak"), Color(1.0, 0.86, 0.32, 1.0), 74, 0.008, 0.8, 0.68, text_y)
	elif is_resist:
		if do_text:
			_spawn_combat_text(node.position, _tr("combat.resist"), Color(0.62, 0.74, 0.94, 1.0), 62, 0.0072, 0.65, 0.62, text_y)
	_update_enemy_hpbar(e)
	if float(e.hp) <= 0.0:
		_kill_enemy(e, killer)
		return
	# 弱点累积破防：破防中不累计；破防结束后的免疫期（BREAK_IMMUNE_TIME）内不累计
	if is_weak and not was_broken and not bool(e.get("broken", false)) and float(e.get("break_immune_t", 0.0)) <= 0.0:
		var hits_need := int(e.get("break_hits", 0))
		if hits_need > 0:
			e["break_count"] = int(e.get("break_count", 0)) + 1
			if int(e["break_count"]) >= hits_need:
				_apply_break(e)
	_check_boss_phase(e)


## 进入破防：累计弱点命中达标 → 与震刀同一套 stagger 硬直状态机 + broken_t 计时 + 破防增伤
func _apply_break(e: Dictionary) -> void:
	if not bool(e.get("alive", false)):
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var dur := float(e.get("break_duration", BREAK_STAGGER_NORMAL))
	if dur <= 0.0:
		dur = BREAK_STAGGER_NORMAL
	e["broken"] = true
	e["broken_t"] = dur
	e["break_total"] = dur
	e["break_count"] = 0
	e["break_immune_t"] = 0.0
	# 硬直：与震刀硬直共用 state="stagger"（停手/停止移动；t / stagger_total 驱动动画与结束）
	e["state"] = "stagger"
	e["t"] = dur
	e["stagger_total"] = dur
	e["strike_hit"] = true
	if e.ring != null:
		e.ring.visible = false
	if e.mark != null:
		e.mark.visible = false
	_update_break_visual(e)
	var is_boss := bool(e.get("is_boss", false))
	_spawn_ring_flash(node.position, Color(1.0, 0.82, 0.35, 0.82), 2.0 if is_boss else 1.35, 0.36)
	_spawn_shard_burst(node.position)
	if cam != null:
		cam.add_shake(0.16 if is_boss else 0.1, 0.18)
	_sfx("hit_metal.ogg", -4.0, 0.9)
	_spawn_combat_text(node.position, _tr("combat.break"), Color(1.0, 0.46, 0.22, 1.0), 92 if is_boss else 84, 0.0085, 1.0, 0.82, float(e.get("mark_y", 1.55)) + 0.34)


## 破防结束：清 broken 并进入 BREAK_IMMUNE_TIME 秒破防免疫（期间弱点命中不再累计）
func _end_break(e: Dictionary) -> void:
	var was := bool(e.get("broken", false))
	e["broken"] = false
	e["broken_t"] = 0.0
	e["break_count"] = 0
	e["break_immune_t"] = BREAK_IMMUNE_TIME
	if was:
		_update_break_visual(e)


## 彻底清理破防状态（Boss 阶段切换 / 击杀）：不留下破防标记 / 累积计数 / 免疫计时
func _clear_enemy_break(e: Dictionary) -> void:
	e["broken"] = false
	e["broken_t"] = 0.0
	e["break_count"] = 0
	e["break_immune_t"] = 0.0
	_update_break_visual(e)


## 同步破防视觉：敌人头顶「破防」标记 + 血条金色
func _update_break_visual(e: Dictionary) -> void:
	var broken := bool(e.get("broken", false))
	var bm: Variant = e.get("break_mark")
	if bm is Label3D and is_instance_valid(bm):
		(bm as Label3D).visible = broken
		if broken:
			(bm as Label3D).text = _tr("combat.break_tag")
	var fill: Variant = e.get("bar_fill")
	if fill is MeshInstance3D and is_instance_valid(fill):
		var normal_mat: Variant = e.get("_bar_fill_mat")
		var gold_mat: Variant = e.get("_bar_fill_broken_mat")
		if broken and gold_mat is Material:
			(fill as MeshInstance3D).material_override = gold_mat as Material
		elif normal_mat is Material:
			(fill as MeshInstance3D).material_override = normal_mat as Material


func _kill_enemy(e: Dictionary, killer := "player") -> void:
	if not e.alive:
		return
	e.alive = false
	e.state = "dead"
	_clear_enemy_break(e)   # v2.7：死亡清掉破防标记 / 计时 / 累积
	WeeklyQuests.notify("hunt", str(e.kind))   # v2.4 周任务：击杀计数（含教学/战斗模式）
	var node: Node3D = e.node
	var is_boss := bool(e.get("is_boss", false))
	if is_boss:
		var bs: Vector3 = e.base_scale
		_spawn_shard_burst(node.position)
		_spawn_shard_burst(node.position + Vector3(0.35, 0.0, 0.25) * bs.x)
		_spawn_ring_flash(node.position, Color(1.0, 0.86, 0.6, 0.75), 2.2, 0.45)
		if cam != null:
			cam.add_shake(0.24, 0.32)
		if hud != null:
			var down_key := str(_enemy_cfg(e).get("down_toast_key", ""))
			if down_key == "":
				down_key = "combat.boss.guardian_down"
			hud.toast(_tr(down_key), Color(1.0, 0.86, 0.74))
	else:
		_spawn_shard_burst(node.position)
	_sfx("glass_break.ogg", -8.0, randf_range(0.95, 1.15))
	_hide_enemy_decor(e)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.34 if is_boss else 0.22)
	var node_ref: WeakRef = weakref(node)
	tw.tween_callback(func() -> void:
		var nn: Variant = node_ref.get_ref()
		if nn != null and is_instance_valid(nn):
			(nn as Node).queue_free())
	if hud != null:
		hud.set_enemy_count(_alive_count())
	if mode == "battle":
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.add_currency(12 + (randi() % 9))
			if randf() < 0.35:
				gs.add_item("shard_fragment", 1)
			if gs.has_method("add_xp"):
				var kind := str(e.get("kind", "mirror_shard"))
				var xp_gain := 12
				if gs.has_method("monster_def"):
					var md: Dictionary = gs.monster_def(kind)
					if not md.is_empty():
						xp_gain = int(md.get("xp", 12))
					# v1.20.2：队友自己击杀 → 经验只加给该队友（不与主角共享）；主角击杀/其它来源才走 add_xp
					var levels := 0
					if killer != "player" and killer != "" and gs.has_method("add_teammate_xp"):
						gs.add_teammate_xp(killer, xp_gain)
					elif gs.has_method("add_xp"):
						levels = int(gs.add_xp(xp_gain))
					if levels > 0:
						if hud != null:
							var lv_raw: Variant = gs.get("level")
							var lv := int(lv_raw) if lv_raw != null else 1
							hud.toast(_tr("combat.toast.level_up_fmt", {"lv": lv}), Color(1.0, 0.9, 0.55))
						_update_party_hud()
						_update_skill_hud(true)
		if _alive_count() == 0 and not _battle_done:
			_battle_done = true
			_clear_bolts()
			battle_cleared.emit()
	_check_step_progress()


func _damage_player(dmg: int, dir: Vector3) -> void:
	# 无敌药剂（奇异药品 5 秒 / 不知名的药剂 10 秒）：期间不受任何伤害
	if _invincible_t > 0.0:
		if _invincible_toast_cd <= 0.0 and hud != null:
			_invincible_toast_cd = 0.7
			hud.toast(_tr("combat.toast.invincible"), Color(0.6, 0.95, 1.0))
		return
	var gs := get_node_or_null("/root/GameState")
	var taken := dmg
	if gs != null:
		taken = int(gs.damage_player(dmg))
	_player_hp = maxi(0, _player_hp - taken)
	if hud != null:
		hud.flash_hurt()
	_update_party_hud()
	if cam != null:
		cam.add_shake(0.16, 0.18)
	_sfx("hit_heavy.ogg", -8.0, 1.1)
	if player != null:
		# v1.20：击退改为带碰撞的积分位移（_process 中处理；无敌已在上面提前 return）
		apply_player_knockback(dir)
	if _player_hp <= 0 and active:
		active = false
		_battle_done = true   # 已败北：避免同帧后续伤害/击杀再发 battle_cleared
		if joystick != null:
			joystick.value = Vector2.ZERO
		if player != null:
			player.locked = true
		player_died.emit()


## 公开：对玩家施加击退（strength<=0 用默认 KNOCKBACK_SPEED；方向取水平面）
func apply_player_knockback(dir: Vector3, strength: float = 0.0) -> void:
	if player == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		return
	d = d.normalized()
	var spd := KNOCKBACK_SPEED if strength <= 0.0 else strength
	_knock_vel = d * spd
	_knock_t = KNOCKBACK_TIME


## 带碰撞的玩家击退位移（X/Z 分轴检查 bounds + obstacles）
func _move_player_knockback(dx: float, dz: float) -> bool:
	if player == null:
		return false
	var moved := false
	var r: float = player.body_radius
	var nx: float = player.position.x + dx
	if absf(dx) > 0.00001 and _is_free(Vector3(nx, 0.0, player.position.z), r):
		player.position.x = nx
		moved = true
	var nz: float = player.position.z + dz
	if absf(dz) > 0.00001 and _is_free(Vector3(player.position.x, 0.0, nz), r):
		player.position.z = nz
		moved = true
	return moved


func _update_player_knockback(delta: float) -> void:
	if player == null:
		_knock_t = 0.0
		_knock_vel = Vector3.ZERO
		return
	var dt := minf(delta, _knock_t)
	var k := clampf(_knock_t / KNOCKBACK_TIME, 0.0, 1.0)
	if dt > 0.0:
		_move_player_knockback(_knock_vel.x * k * dt, _knock_vel.z * k * dt)
	_knock_t = maxf(0.0, _knock_t - delta)
	if _knock_t <= 0.0:
		_knock_vel = Vector3.ZERO


## 战败后重来当前教学步骤（HP 回满、重新生成该步敌人）
func restart_step() -> void:
	if player == null:
		return
	_reset_action_state()
	_clear_buffs()
	_loaded_weapon_key = ""
	_load_weapon()
	_player_hp = player_max_hp()
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.stats["hp"] = _player_hp
		gs.stats_changed.emit()
	_reset_skills_for_combat(true)
	_clear_enemies()
	if hud != null:
		_update_party_hud()
		hud.set_enemy_count(0)
	active = true
	if player != null:
		player.locked = false
	_update_skill_hud(true)
	_update_ammo_hud(true)
	_enter_step(_step)


func _alive_count() -> int:
	var n := 0
	for e in _enemies:
		if e.alive:
			n += 1
	return n


func _check_step_progress() -> void:
	if not active or mode != "tutorial":
		return
	match _step:
		1:
			if _alive_count() == 0:
				_enter_step(2)
		2:
			if _parried_once:
				_enter_step(3)
			elif _alive_count() == 0:
				# 还没练过震刀：再放一只
				_spawn_enemy(_front_point(2.4, 0.0))
				_prompt(_tr("combat.tutorial.parry_hint"))
		3:
			if _alive_count() == 0:
				_enter_step(4)


# ---------------------------------------------------------------- 敌人

func _front_point(dist: float, side: float) -> Vector3:
	var yaw := _face_yaw()
	var fwd := _forward(yaw)
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var p := player.position + fwd * dist + right * side
	p.y = 0.0
	p.x = clampf(p.x, bounds.position.x + 0.7, bounds.position.x + bounds.size.x - 0.7)
	p.z = clampf(p.z, bounds.position.y + 0.7, bounds.position.y + bounds.size.y - 0.7)
	return p


# ---------------------------------------------------------------- 怪物 AI 数据表（v2.7）

## 调试/热重载：下次使用怪物配置时重新读取 data/monster_ai.json
func reload_enemy_kinds() -> void:
	_enemy_kinds_loaded = false
	ENEMY_KINDS.clear()
	_ensure_enemy_kinds()


## 懒加载怪物配置表：ENEMY_KINDS_BASE 深合并 data/monster_ai.json（缺失/损坏/字段缺失回退常量）
func _ensure_enemy_kinds() -> void:
	if _enemy_kinds_loaded and not ENEMY_KINDS.is_empty():
		return
	var merged: Dictionary = ENEMY_KINDS_BASE.duplicate(true)
	var table := _load_json_file(MONSTER_AI_PATH)
	var mons_v: Variant = table.get("monsters", {})
	if mons_v is Dictionary:
		var mons: Dictionary = mons_v as Dictionary
		for kind_v in mons.keys():
			var kind := str(kind_v)
			if not merged.has(kind) or not (mons[kind_v] is Dictionary):
				continue
			if merged[kind] is Dictionary:
				_deep_merge_cfg(merged[kind] as Dictionary, mons[kind_v] as Dictionary)
	ENEMY_KINDS = merged
	_enemy_kinds_loaded = true


## 深合并：字典递归覆盖；数组/标量整体覆盖（如 intents 列表整表替换，不与内置常量拼接）
func _deep_merge_cfg(dst: Dictionary, src: Dictionary) -> void:
	for k in src.keys():
		var sv: Variant = src[k]
		if sv is Dictionary and dst.get(k) is Dictionary:
			_deep_merge_cfg(dst[k] as Dictionary, sv as Dictionary)
		elif sv is Array:
			dst[k] = (sv as Array).duplicate(true)
		else:
			dst[k] = sv


func _load_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	if raw.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	push_warning("ActionCombat: JSON 解析失败，回退内置数据: " + path)
	return {}


## 怪物图鉴/属性数据（data/monsters.json）：优先 GameState.monster_def；无 GameState 时直接读文件兜底
func _monster_data(kind: String) -> Dictionary:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("monster_def"):
		var gd: Dictionary = gs.monster_def(kind)
		if not gd.is_empty():
			return gd
	if not _monsters_fallback_loaded:
		_monsters_fallback_loaded = true
		_monsters_fallback = _load_json_file(MONSTERS_PATH)
	var arr_v: Variant = _monsters_fallback.get("monsters", [])
	if arr_v is Array:
		for item in arr_v:
			if item is Dictionary and str((item as Dictionary).get("id", "")) == kind:
				return item as Dictionary
	return {}


func _enemy_config(kind: String) -> Dictionary:
	_ensure_enemy_kinds()
	if ENEMY_KINDS.has(kind):
		return ENEMY_KINDS[kind]
	return ENEMY_KINDS["mirror_shard"]


func _is_boss_kind(kind: String) -> bool:
	_ensure_enemy_kinds()
	if not ENEMY_KINDS.has(kind):
		return false
	var c: Variant = ENEMY_KINDS[kind]
	return c is Dictionary and bool((c as Dictionary).get("is_boss", false))


## 敌人运行时配置（优先挂载的 cfg 引用，回退按 kind 查表）
func _enemy_cfg(e: Dictionary) -> Dictionary:
	var c: Variant = e.get("cfg", null)
	if c is Dictionary:
		return c as Dictionary
	return _enemy_config(str(e.get("kind", "mirror_shard")))


## 从配置色组 [r,g,b(,a)] 解析颜色（缺省回退 fallback）
func _cfg_color(cfg: Dictionary, key: String, fallback: Color) -> Color:
	var v: Variant = cfg.get(key, null)
	if v is Array:
		var arr: Array = v as Array
		if arr.size() >= 3:
			var a := float(arr[3]) if arr.size() >= 4 else 1.0
			return Color(float(arr[0]), float(arr[1]), float(arr[2]), a)
	return fallback


func _spawn_enemy(pos: Vector3, kind: String = "mirror_shard") -> Dictionary:
	_ensure_enemy_kinds()
	var known := ENEMY_KINDS.has(kind)
	if not known:
		push_warning("ActionCombat._spawn_enemy: unknown kind '%s', fallback to mirror_shard" % kind)
	var real_kind := kind if known else "mirror_shard"
	# 怪物图鉴：实际生成怪物时记录一次遭遇（随 GameState 入存档）
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("mark_monster_seen"):
		gs.mark_monster_seen(real_kind)
	var cfg := _enemy_config(real_kind)
	var is_boss := bool(cfg.get("is_boss", false))
	# v2.7：属性 / 破防数据（monsters.json 优先；缺省按 weak 中文映射 / 体型兜底）
	var md := _monster_data(real_kind)
	var weak_el := _normalize_element(md.get("weak_element", cfg.get("weak_element", "")))
	if weak_el == "":
		weak_el = str(WEAK_CN_TO_ELEMENT.get(str(md.get("weak", cfg.get("weak", ""))).strip_edges(), ""))
	var resist_el := _normalize_element(md.get("resist_element", cfg.get("resist_element", "")))
	if resist_el == weak_el:
		resist_el = ""
	var bh_raw: Variant = md.get("break_hits", cfg.get("break_hits", 0))
	var break_hits := int(bh_raw) if bh_raw != null else 0
	if break_hits <= 0:
		# 兜底：Boss 4；重甲/召唤/多发光弹（精英特征）3；否则 2
		if is_boss:
			break_hits = 4
		elif float(cfg.get("armor", 1.0)) < 0.999 or str(cfg.get("summon_kind", "")) != "" or int(cfg.get("bolt_count", 1)) >= 3:
			break_hits = 3
		else:
			break_hits = 2
	var break_dur := float(cfg.get("break_duration", 0.0))
	if break_dur <= 0.0:
		if is_boss:
			break_dur = BREAK_STAGGER_BOSS
		elif break_hits >= 3:
			break_dur = BREAK_STAGGER_ELITE
		else:
			break_dur = BREAK_STAGGER_NORMAL
	# v2.7：意图表（data/monster_ai.json intents；空表 → _update_enemy 回退旧逻辑）
	var intents: Array = []
	var intents_raw: Variant = cfg.get("intents", [])
	if intents_raw is Array:
		for it_v in intents_raw:
			if it_v is Dictionary:
				intents.append((it_v as Dictionary).duplicate(true))
	var ambush := bool(cfg.get("ambush", false))
	var ambush_dist := float(cfg.get("ambush_dist", 3.0))
	for it_v in intents:
		if it_v is Dictionary:
			var it: Dictionary = it_v
			if str(it.get("type", "")) == "ambush":
				ambush = true
				if it.has("dist"):
					ambush_dist = float(it.get("dist", ambush_dist))
				break
	# v2.7：瞬移 Boss 参数（配置驱动；缺省回退旧常量）
	var blink_enabled := bool(cfg.get("blink", false))
	var blink_min := float(cfg.get("blink_min", BOSS_REFLECTION_BLINK_MIN))
	var blink_max := float(cfg.get("blink_max", BOSS_REFLECTION_BLINK_MAX))
	var blink_dist := float(cfg.get("blink_dist", BOSS_REFLECTION_BLINK_DIST))
	var far_dist := float(cfg.get("far_dist", BOSS_REFLECTION_FAR_DIST))
	var far_cd_time := float(cfg.get("far_cd", BOSS_REFLECTION_FAR_CD))
	var far_cd_init := float(cfg.get("far_cd_init", BOSS_REFLECTION_FAR_CD_INIT))
	var blink_lock := float(cfg.get("blink_lock", BOSS_REFLECTION_BLINK_LOCK))
	var blink_p2_min := float(cfg.get("blink_p2_min", 4.8))
	var blink_p2_max := float(cfg.get("blink_p2_max", 6.4))
	_enemy_uid += 1
	var root := Node3D.new()
	var node_prefix := str(cfg.get("node_prefix", ""))
	if node_prefix == "":
		node_prefix = "Shard" if real_kind == "mirror_shard" else real_kind.to_pascal_case()
	root.name = "%s_%d" % [node_prefix, _enemy_uid]
	var margin := float(cfg.get("clamp_margin", 0.5))
	root.position = Vector3(
		clampf(pos.x, bounds.position.x + margin, bounds.position.x + bounds.size.x - margin),
		0.0,
		clampf(pos.z, bounds.position.y + margin, bounds.position.y + bounds.size.y - margin))
	var base_scale_v := Vector3.ONE * float(cfg.get("scale", 1.0))
	root.scale = base_scale_v
	add_child(root)
	var ps: PackedScene = load(MON_DIR + str(cfg.get("model", "mirror_shard.glb")))
	var inst: Node3D = ps.instantiate() if ps != null else Node3D.new()
	root.add_child(inst)
	# v2.8：程序化怪物动画控制器（模型关节在 GLB 内；无关节的漂浮怪自动降级为整体浮动）
	var anim := MonsterRigScript.new()
	anim.name = "MonsterRig"
	root.add_child(anim)
	anim.setup(inst, str(cfg.get("anim", "")))
	anim.set_speed_factor(clampf(float(cfg.get("speed", ENEMY_SPEED)) / maxf(0.1, ENEMY_SPEED), 0.35, 2.4))

	# 预警红圈（地面）
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var ring_r := float(cfg.get("ring_radius", 0.62))
	cm.top_radius = ring_r
	cm.bottom_radius = ring_r
	cm.height = 0.02
	ring.mesh = cm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.22, 0.16, 0.55)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.2, 0.12)
	rm.emission_energy_multiplier = 1.4
	ring.material_override = rm
	ring.position = Vector3(0.0, 0.03, 0.0)
	ring.visible = false
	root.add_child(ring)

	# 「!」标记
	var mark := Label3D.new()
	mark.text = "!"
	mark.font = _font
	mark.font_size = 112 if is_boss else 96
	mark.pixel_size = 0.0075
	mark.modulate = Color(1.0, 0.3, 0.22)
	mark.outline_size = 16
	mark.outline_modulate = Color(0, 0, 0, 0.9)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.position = Vector3(0.0, float(cfg.get("mark_y", 1.55)), 0.0)
	mark.visible = false
	root.add_child(mark)

	# v2.7：破防标记（默认隐藏；破防期间显示「破防」金色小字，随敌人节点销毁）
	var mark_font: Font = _font
	if mark_font == null:
		mark_font = load(FONT_PATH) as Font
	var break_mark := Label3D.new()
	break_mark.name = "BreakMark"
	break_mark.text = ""
	break_mark.font = mark_font
	break_mark.font_size = 40 if is_boss else 34
	break_mark.pixel_size = 0.0072
	break_mark.modulate = Color(1.0, 0.72, 0.28)
	break_mark.outline_size = 14
	break_mark.outline_modulate = Color(0, 0, 0, 0.92)
	break_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	break_mark.no_depth_test = true
	break_mark.position = Vector3(0.0, float(cfg.get("mark_y", 1.55)) + 0.36, 0.0)
	break_mark.visible = false
	root.add_child(break_mark)

	# 血条（底条 + 红条；Boss 加粗 ×1.6 并带头顶名字）
	var bar := Node3D.new()
	bar.position = Vector3(0.0, float(cfg.get("bar_y", 1.18)), 0.0)
	var bar_scale := float(cfg.get("bar_scale", 1.0))
	bar.scale = Vector3(bar_scale, bar_scale, bar_scale)
	root.add_child(bar)
	var bar_bg := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.72, 0.075, 0.03)
	bar_bg.mesh = bbm
	bar_bg.material_override = _flat_mat(Color(0.05, 0.06, 0.09, 0.9))
	bar.add_child(bar_bg)
	var bar_fill := MeshInstance3D.new()
	var bfm := BoxMesh.new()
	bfm.size = Vector3(0.68, 0.048, 0.035)
	bar_fill.mesh = bfm
	var bar_fill_mat := _flat_mat(Color(1.0, 0.24, 0.2, 1.0) if is_boss else Color(1.0, 0.32, 0.26, 1.0))
	var bar_fill_broken_mat := _flat_mat(Color(1.0, 0.78, 0.28, 1.0))
	bar_fill.material_override = bar_fill_mat
	bar.add_child(bar_fill)

	var name_label: Label3D = null
	if bool(cfg.get("overhead_name", false)):
		name_label = Label3D.new()
		name_label.name = "BossName"
		name_label.text = _tr(str(cfg.get("name_key", "combat.boss.guardian")))
		name_label.font = _font
		name_label.font_size = 44
		name_label.pixel_size = 0.007
		name_label.modulate = Color(1.0, 0.84, 0.74)
		name_label.outline_size = 14
		name_label.outline_modulate = Color(0, 0, 0, 0.92)
		name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_label.position = Vector3(0.0, float(cfg.get("bar_y", 1.18)) + 0.28, 0.0)
		root.add_child(name_label)

	var hp_max := float(cfg.get("hp", ENEMY_HP)) * hp_scale
	var e := {
		"kind": real_kind,
		"name_key": str(cfg.get("name_key", "mon.mirror_shard.name")),
		"is_boss": is_boss,
		"node": root,
		"anim": anim,
		"hp": hp_max,
		"max_hp": hp_max,
		"state": "sleep" if ambush else "chase",
		"t": 0.0,
		"cd": randf_range(0.65, 1.05) if is_boss else randf_range(0.35, 0.9),
		"dir": Vector3(0, 0, 1),
		"alive": true,
		"base_scale": base_scale_v,
		"seed": randf() * 6.0,
		"speed": float(cfg.get("speed", ENEMY_SPEED)) * speed_scale,
		"atk": maxi(1, int(round(float(cfg.get("atk", ENEMY_ATK)) * atk_scale))),
		"range": float(cfg.get("range", ENEMY_RANGE)),
		"hit_range": float(cfg.get("hit_range", ENEMY_RANGE + 0.45)),
		"telegraph_time": float(cfg.get("telegraph", ENEMY_TELEGRAPH)),
		"cooldown_time": float(cfg.get("cooldown", ENEMY_COOLDOWN)),
		"stagger_time": float(cfg.get("stagger", PARRY_STAGGER)),
		"stagger_total": float(cfg.get("stagger", PARRY_STAGGER)),
		"parry_counter": float(cfg.get("counter", PARRY_COUNTER)),
		"knockback": float(cfg.get("knockback", 0.42)),
		"dash_speed": float(cfg.get("dash_speed", 4.2)),
		"dash_time": float(cfg.get("dash_time", 0.20)),
		"clamp_margin": margin,
		"bob": float(cfg.get("bob", 0.06)),
		"ranged": bool(cfg.get("ranged", false)),
		"ranged_max": float(cfg.get("ranged_max", 0.0)),
		"overhead_name": bool(cfg.get("overhead_name", false)),
		"lock_ring_scale": float(cfg.get("lock_ring_scale", 1.0)),
		"phase": 1,
		"phase2_ratio": float(cfg.get("phase2_ratio", 0.0)),
		"phase2_speed_mul": float(cfg.get("phase2_speed_mul", 1.0)),
		"phase2_telegraph_mul": float(cfg.get("phase2_telegraph_mul", 1.0)),
		"phase2_cooldown_mul": float(cfg.get("phase2_cooldown_mul", 1.0)),
		"phase2_done": false,
		"blink": blink_enabled,
		"blink_cd": randf_range(blink_min, blink_max) if blink_enabled else 0.0,
		"far_cd": far_cd_init if blink_enabled else 0.0,
		"pending_blink": false,
		"blink_count": 0,
		"blink_min": blink_min,
		"blink_max": blink_max,
		"blink_dist": blink_dist,
		"far_dist": far_dist,
		"far_cd_time": far_cd_time,
		"blink_lock": blink_lock,
		"blink_p2_min": blink_p2_min,
		"blink_p2_max": blink_p2_max,
		"stagger_end_far_cd": float(cfg.get("stagger_end_far_cd", 0.0)),
		"dash_hit_range": float(cfg.get("dash_hit_range", 0.0)),
		"parry_reach_min": float(cfg.get("parry_reach_min", 0.0)),
		"hint_shown": false,
		"strike_hit": false,
		"ring": ring,
		"mark": mark,
		"break_mark": break_mark,
		"bar": bar,
		"bar_fill": bar_fill,
		"_bar_fill_mat": bar_fill_mat,
		"_bar_fill_broken_mat": bar_fill_broken_mat,
		"name_label": name_label,
		# v2.7：属性 / 破防（weak_element/resist_element/break_hits 来自 data/monsters.json）
		"weak_element": weak_el,
		"resist_element": resist_el,
		"break_hits": break_hits,
		"break_count": 0,
		"broken": false,
		"broken_t": 0.0,
		"break_total": 0.0,
		"break_immune_t": 0.0,
		"break_duration": break_dur,
		"is_elite": (not is_boss) and break_hits >= 3,
		# v2.7：AI 配置引用 / 意图表 / 当前移动意图（空表回退旧逻辑）
		"cfg": cfg,
		"intents": intents,
		"move_intent": "",
		# 扩展机制字段（默认值保持旧怪物行为不变）
		"armor": float(cfg.get("armor", 1.0)),
		"kite": bool(cfg.get("kite", false)),
		"kite_min": float(cfg.get("kite_min", 0.0)),
		"kite_max": float(cfg.get("kite_max", 0.0)),
		"bolt_count": int(cfg.get("bolt_count", 1)),
		"bolt_spread": float(cfg.get("bolt_spread", 0.0)),
		"bolt_speed": float(cfg.get("bolt_speed", WATCHER_BOLT_SPEED)),
		"summon_kind": str(cfg.get("summon_kind", "")),
		"summon_max": int(cfg.get("summon_max", 0)),
		"summon_cd": float(cfg.get("summon_cd", 0.0)),
		"summon_cd_time": float(cfg.get("summon_cd", 0.0)),
		"summon_total": int(cfg.get("summon_total", 0)),
		"ambush": ambush,
		"ambush_dist": ambush_dist,
		"slow_t": 0.0,
		"slow_factor": 1.0,
	}
	_enemies.append(e)
	_update_enemy_hpbar(e)
	if hud != null:
		hud.set_enemy_count(_alive_count())
	return e


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _update_enemy_hpbar(e: Dictionary) -> void:
	var fill: MeshInstance3D = e.bar_fill
	var ratio := clampf(float(e.hp) / float(e.max_hp), 0.0, 1.0)
	fill.scale.x = maxf(ratio, 0.001)
	fill.position.x = -0.34 * (1.0 - ratio)


func _hide_enemy_decor(e: Dictionary) -> void:
	if e.ring != null:
		e.ring.visible = false
	if e.mark != null:
		e.mark.visible = false
	if e.bar != null:
		e.bar.visible = false
	var nl: Variant = e.get("name_label")
	if nl != null and is_instance_valid(nl):
		(nl as Node3D).visible = false
	var bm: Variant = e.get("break_mark")
	if bm != null and is_instance_valid(bm):
		(bm as Node3D).visible = false


func _clear_bolts() -> void:
	for b_v in _bolts:
		if b_v is Dictionary:
			var bn: Variant = (b_v as Dictionary).get("node")
			if bn != null and is_instance_valid(bn):
				(bn as Node3D).queue_free()
	_bolts.clear()


func _clear_enemies() -> void:
	for e in _enemies:
		if e.node != null and is_instance_valid(e.node):
			e.node.queue_free()
	_enemies.clear()
	_lock_target = {}
	_shoot_target = {}
	_coyote_candidates.clear()
	_clear_bolts()


func _update_enemy(e: Dictionary, delta: float) -> void:
	if not e.alive:
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var base_scale: Vector3 = e.base_scale
	var margin := float(e.get("clamp_margin", 0.5))
	var prev_pos := node.position
	# v2.7：破防免疫 / 破防计时（破防结束 → 清 broken 并进入 BREAK_IMMUNE_TIME 免疫）
	if float(e.get("break_immune_t", 0.0)) > 0.0:
		e["break_immune_t"] = maxf(0.0, float(e.get("break_immune_t", 0.0)) - delta)
	if float(e.get("broken_t", 0.0)) > 0.0:
		e["broken_t"] = maxf(0.0, float(e.get("broken_t", 0.0)) - delta)
		if float(e.get("broken_t", 0.0)) <= 0.0:
			_end_break(e)
	# v1.20：镜霜新星减速（slow_t 递减；仅 chase / kite 移动步长乘 slow_factor）
	if float(e.get("slow_t", 0.0)) > 0.0:
		e["slow_t"] = maxf(0.0, float(e.get("slow_t", 0.0)) - delta)
	var slow_mul := float(e.get("slow_factor", 1.0)) if float(e.get("slow_t", 0.0)) > 0.0 else 1.0
	# v2.7：瞬移计时按真实时间推进（由配置 blink 启用，不局限在 chase 状态）
	if bool(e.get("blink", false)):
		e.blink_cd = maxf(0.0, float(e.get("blink_cd", 0.0)) - delta)
		e.far_cd = float(e.get("far_cd", 0.0)) - delta
	match str(e.state):
		"sleep":
			# 伏击型（伪镜匣）：休眠不动；最近队伍目标进入 ambush_dist 时醒来
			node.position.y = 0.0
			node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
			var tp_a := _nearest_party_target(node.position)
			var to_a: Vector3 = tp_a.pos - node.position
			to_a.y = 0.0
			if to_a.length() <= float(e.get("ambush_dist", 3.0)):
				_wake_ambush(e)
		"chase":
			e.cd = maxf(0.0, float(e.cd) - delta)
			var intents_v: Variant = e.get("intents", [])
			if intents_v is Array and not (intents_v as Array).is_empty():
				_update_enemy_chase_intents(e, node, base_scale, margin, delta, slow_mul)
			else:
				_update_enemy_chase_legacy(e, node, base_scale, margin, delta, slow_mul)
		"telegraph":
			e.t = float(e.t) - delta
			var tele := maxf(float(e.get("telegraph_time", ENEMY_TELEGRAPH)), 0.01)
			var p := 1.0 - clampf(float(e.t) / tele, 0.0, 1.0)
			var s := 1.0 + 0.26 * p + 0.05 * sin(_t * 42.0 + float(e.seed))
			node.scale = base_scale * s
			if e.ring != null:
				e.ring.scale = Vector3(1.0 - 0.35 * p, 1.0, 1.0 - 0.35 * p)
			if float(e.t) <= 0.0:
				if e.ring != null:
					e.ring.visible = false
				if e.mark != null:
					e.mark.visible = false
				if bool(e.get("ranged", false)):
					e.state = "recover"
					e.t = 0.30
					_fire_enemy_bolt(e)
					_sfx("knife_draw.ogg", -12.0, 1.4)
				else:
					e.state = "strike"
					e.t = float(e.get("dash_time", 0.20))
					e.strike_hit = false
					_sfx("knife_slice_1.ogg", -13.0, 0.75)
					e.strike_hit = _enemy_try_hit(e, float(e.get("hit_range", ENEMY_RANGE + 0.45)))
		"strike":
			# v2.7：突进斩命中判定（配置 dash_hit_range，如倒影·林昼 1.05）
			var dhr := float(e.get("dash_hit_range", 0.0))
			if dhr > 0.0 and not bool(e.get("strike_hit", false)):
				if _enemy_try_hit(e, dhr):
					e.strike_hit = true
				if str(e.state) != "strike" or not e.alive:
					return
			e.t = float(e.t) - delta
			node.position += e.dir * float(e.get("dash_speed", 4.2)) * delta
			_clamp_enemy(node, margin)
			if float(e.t) <= 0.0:
				e.state = "recover"
				e.t = 0.42
		"recover":
			e.t = float(e.t) - delta
			node.scale = node.scale.lerp(base_scale, clampf(delta * 8.0, 0.0, 1.0))
			if float(e.t) <= 0.0:
				e.state = "chase"
				e.cd = float(e.get("cooldown_time", ENEMY_COOLDOWN))
		"stagger":
			e.t = float(e.t) - delta
			var st_total := maxf(float(e.get("stagger_total", PARRY_STAGGER)), 0.01)
			var k := clampf(float(e.t) / st_total, 0.0, 1.0)
			node.rotation.z = sin(_t * 36.0) * 0.2 * k
			node.scale = base_scale * (1.0 + 0.08 * k)
			if float(e.t) <= 0.0:
				node.rotation.z = 0.0
				node.scale = base_scale
				e.state = "chase"
				e.cd = 0.7
				# v2.7：硬直结束后按配置推迟下一次远距瞬移（倒影 0.8s）
				var sef := float(e.get("stagger_end_far_cd", 0.0))
				if sef > 0.0:
					e.far_cd = maxf(float(e.get("far_cd", 0.0)), sef)
	# v2.8：驱动怪物动画（按本帧实际水平位移判断是否在走路；瞬移/被击退大位移不算走路）
	var anim_v: Variant = e.get("anim", null)
	if anim_v != null and is_instance_valid(anim_v):
		var moved_v := node.position - prev_pos
		moved_v.y = 0.0
		var moving := false
		var moved_len := moved_v.length()
		if moved_len > 0.0015:
			var max_walk_step := maxf(0.06, float(e.get("speed", ENEMY_SPEED)) * 2.0 * delta + 0.06)
			if moved_len <= max_walk_step:
				moving = true
		anim_v.tick(delta, str(e.get("state", "chase")), moving)


## v2.7 表驱动追逐（intents 非空时使用）：按优先级 + 权重 + 条件选择行动意图，再按移动意图移动
func _update_enemy_chase_intents(e: Dictionary, node: Node3D, base_scale: Vector3, margin: float, delta: float, slow_mul: float) -> void:
	var tp := _nearest_party_target(node.position)
	var to: Vector3 = tp.pos - node.position
	to.y = 0.0
	var d := to.length()
	var dir_to := to / d if d > 0.01 else _forward(0.0)
	var is_ranged := bool(e.get("ranged", false))
	# 召唤冷却（仅 chase 递减，与原逻辑一致）
	if str(e.get("summon_kind", "")) != "" and int(e.get("summon_total", 0)) > 0:
		e.summon_cd = maxf(0.0, float(e.get("summon_cd", 0.0)) - delta)
	var bob_r := float(e.get("bob", 0.06))
	# 远程怪：悬浮 + 面向目标 + 待机动画
	if is_ranged:
		if d > 0.01:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
		node.position.y = 0.03 + absf(sin(_t * 2.6 + float(e.seed))) * bob_r
		node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
	# 1) 行动意图：blink / summon / near_telegraph / ranged_bolt（按优先级 → 权重 → 条件）
	var act := _pick_action_intent(e, d)
	if act == "blink":
		_boss_blink(e, tp)
		return
	if act == "summon":
		_summon_minion(e)
		return
	if act == "near_telegraph" or act == "ranged_bolt":
		_start_telegraph(e, dir_to)
		return
	# 2) 移动意图：chase / kite（粘性选择，避免逐帧抖动）
	var mv := _pick_move_intent(e, d)
	if mv == "kite":
		if is_ranged:
			# 与旧远程分支一致：保持 [kite_min, kite_max] 距离窗口
			if d > 0.01 and float(e.get("speed", ENEMY_SPEED)) > 0.0:
				var kite_dir := 0.0
				if d < float(e.get("kite_min", 0.0)):
					kite_dir = -1.0
				elif d > float(e.get("kite_max", 0.0)):
					kite_dir = 1.0
				if kite_dir != 0.0:
					node.position += to / d * float(e.get("speed", ENEMY_SPEED)) * kite_dir * slow_mul * delta
					_clamp_enemy(node, margin)
					node.position.y = 0.03 + absf(sin(_t * 2.6 + float(e.seed))) * bob_r
					to = tp.pos - node.position
					to.y = 0.0
					d = to.length()
					if d > 0.01:
						node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
			return
		# 非远程怪的 kite：过近时后退，保持距离
		if d > 0.01 and d < float(e.get("kite_min", 0.0)) and float(e.get("speed", ENEMY_SPEED)) > 0.0:
			var step_k := float(e.get("speed", ENEMY_SPEED)) * slow_mul * delta
			node.position -= to / d * step_k
			_clamp_enemy(node, margin)
			node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
			node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
		return
	if mv == "chase":
		var stop_d := _move_intent_stop_dist(e, 0.85)
		var spd := float(e.get("speed", ENEMY_SPEED))
		if d > stop_d and spd > 0.0:
			var step := spd * slow_mul * delta
			node.position += to / maxf(d, 0.001) * step
			_clamp_enemy(node, margin)
			node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
			if not is_ranged:
				if bob_r > 0.0:
					node.position.y = absf(sin(_t * 9.0 + float(e.seed))) * bob_r
				else:
					node.position.y = 0.0
		node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
		return
	# 无移动意图（如固定炮台窥眼）：保持原位；近战怪只补缩放复位
	if not is_ranged:
		node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))


## 旧逻辑兜底（intents 为空 / 缺失时使用）：与 v2.6 行为一致（kind 特例已换成配置标志）
func _update_enemy_chase_legacy(e: Dictionary, node: Node3D, base_scale: Vector3, margin: float, delta: float, slow_mul: float) -> void:
	# 召唤型（镜祷者）：chase 状态下按 cd 召唤随从（不打断自身其它状态）
	if str(e.get("summon_kind", "")) != "" and int(e.get("summon_total", 0)) > 0:
		e.summon_cd = maxf(0.0, float(e.get("summon_cd", 0.0)) - delta)
		if float(e.summon_cd) <= 0.0 and _count_alive_kind(str(e.get("summon_kind", ""))) < int(e.get("summon_max", 0)):
			_summon_minion(e)
	# 瞬移型 Boss：pending_blink 优先；计时到或在玩家离得太远时瞬移到目标附近
	if bool(e.get("blink", false)):
		if bool(e.get("pending_blink", false)):
			e.pending_blink = false
			_boss_blink(e, _nearest_party_target(node.position))
			return
		var tp_b := _nearest_party_target(node.position)
		var to_b: Vector3 = tp_b.pos - node.position
		to_b.y = 0.0
		var d_b := to_b.length()
		var timer_blink := float(e.blink_cd) <= 0.0
		var far_blink := float(e.far_cd) <= 0.0 and d_b > float(e.get("far_dist", BOSS_REFLECTION_FAR_DIST))
		if timer_blink or far_blink:
			_boss_blink(e, tp_b)
			return
	if bool(e.get("ranged", false)):
		# 远程怪：悬浮，面向目标；kite=true 时保持与目标的距离（过近远离 / 过远靠近），否则原地不动
		var tp_r := _nearest_party_target(node.position)
		var to_r: Vector3 = tp_r.pos - node.position
		to_r.y = 0.0
		var d_r := to_r.length()
		if d_r > 0.01:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(to_r.x, to_r.z), clampf(delta * 6.0, 0.0, 1.0))
		var bob_r := float(e.get("bob", 0.06))
		node.position.y = 0.03 + absf(sin(_t * 2.6 + float(e.seed))) * bob_r
		node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))
		if bool(e.get("kite", false)) and d_r > 0.01:
			var spd_k := float(e.get("speed", ENEMY_SPEED))
			if spd_k > 0.0:
				var kite_dir := 0.0
				if d_r < float(e.get("kite_min", 0.0)):
					kite_dir = -1.0
				elif d_r > float(e.get("kite_max", 0.0)):
					kite_dir = 1.0
				if kite_dir != 0.0:
					node.position += to_r / d_r * spd_k * kite_dir * slow_mul * delta
					_clamp_enemy(node, margin)
					node.position.y = 0.03 + absf(sin(_t * 2.6 + float(e.seed))) * bob_r
					to_r = tp_r.pos - node.position
					to_r.y = 0.0
					d_r = to_r.length()
					if d_r > 0.01:
						node.rotation.y = lerp_angle(node.rotation.y, atan2(to_r.x, to_r.z), clampf(delta * 6.0, 0.0, 1.0))
		if d_r <= float(e.get("range", WATCHER_RANGE)) and float(e.cd) <= 0.0:
			_start_telegraph(e, to_r / d_r if d_r > 0.01 else _forward(0.0))
		return
	var tp := _nearest_party_target(node.position)
	var to: Vector3 = tp.pos - node.position
	to.y = 0.0
	var d := to.length()
	if d < float(e.get("range", ENEMY_RANGE)) and float(e.cd) <= 0.0:
		_start_telegraph(e, to / d if d > 0.01 else _forward(0.0))
	else:
		var spd := float(e.get("speed", ENEMY_SPEED))
		if d > 0.85 and spd > 0.0:
			var step := spd * slow_mul * delta
			node.position += to / maxf(d, 0.001) * step
			_clamp_enemy(node, margin)
			node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
			var bob := float(e.get("bob", 0.06))
			if bob > 0.0:
				node.position.y = absf(sin(_t * 9.0 + float(e.seed))) * bob
			else:
				node.position.y = 0.0
		node.scale = node.scale.lerp(base_scale, clampf(delta * 10.0, 0.0, 1.0))


# ---------------------------------------------------------------- 意图决策（v2.7）

## 行动意图选择：条件满足的候选中取最高 priority，同级按 weight 随机
func _pick_action_intent(e: Dictionary, d: float) -> String:
	var intents_v: Variant = e.get("intents", [])
	if not (intents_v is Array) or (intents_v as Array).is_empty():
		return ""
	var intents: Array = intents_v as Array
	var best_pri := -999999
	var cands: Array = []
	for it_v in intents:
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		var t := str(it.get("type", ""))
		if t == "" or t == "chase" or t == "kite" or t == "ambush":
			continue
		if not _intent_conditions_ok(e, it, d):
			continue
		if not _action_intent_ready(e, t, it, d):
			continue
		var w := maxf(0.0, float(it.get("weight", 1.0)))
		if w <= 0.0:
			continue
		var pri := int(it.get("priority", 0))
		if pri > best_pri:
			best_pri = pri
			cands.clear()
		if pri == best_pri:
			cands.append([t, w])
	return _weighted_pick(cands)


## 通用意图条件：阶段 / 距离区间（min_dist / max_dist）
func _intent_conditions_ok(e: Dictionary, it: Dictionary, d: float) -> bool:
	var phase := int(e.get("phase", 1))
	if it.has("phase_min") and phase < int(it.get("phase_min", 0)):
		return false
	if it.has("phase_max") and phase > int(it.get("phase_max", 0)):
		return false
	var min_d := float(it.get("min_dist", 0.0))
	if min_d > 0.0 and d < min_d:
		return false
	if it.has("max_dist") and d > float(it.get("max_dist", 0.0)):
		return false
	return true


## 行动意图就绪判定（距离 / 冷却 / 阶段；阶段条件已在 _intent_conditions_ok 处理）
func _action_intent_ready(e: Dictionary, t: String, it: Dictionary, d: float) -> bool:
	match t:
		"near_telegraph":
			if float(e.get("cd", 0.0)) > 0.0:
				return false
			return d <= _intent_trigger_range(e, it)
		"ranged_bolt":
			if not bool(e.get("ranged", false)):
				return false
			if float(e.get("cd", 0.0)) > 0.0:
				return false
			return d <= _intent_trigger_range(e, it)
		"summon":
			if str(e.get("summon_kind", "")) == "" or int(e.get("summon_total", 0)) <= 0:
				return false
			if float(e.get("summon_cd", 0.0)) > 0.0:
				return false
			return _count_alive_kind(str(e.get("summon_kind", ""))) < int(e.get("summon_max", 0))
		"blink":
			if not bool(e.get("blink", false)):
				return false
			if bool(e.get("pending_blink", false)) or float(e.get("blink_cd", 0.0)) <= 0.0:
				return true
			return float(e.get("far_cd", 0.0)) <= 0.0 and d > float(e.get("far_dist", BOSS_REFLECTION_FAR_DIST))
	return false


func _intent_trigger_range(e: Dictionary, it: Dictionary) -> float:
	var trig := float(e.get("range", ENEMY_RANGE))
	if it.has("trigger_range"):
		trig = float(it.get("trigger_range", trig))
	if it.has("range_mul"):
		trig *= float(it.get("range_mul", 1.0))
	return trig


## 移动意图：chase / kite（当前意图仍有效则保持，避免逐帧随机切换；否则按权重重选）
func _pick_move_intent(e: Dictionary, d: float) -> String:
	var intents_v: Variant = e.get("intents", [])
	if not (intents_v is Array) or (intents_v as Array).is_empty():
		return ""
	var intents: Array = intents_v as Array
	var cur := str(e.get("move_intent", ""))
	if cur != "" and _move_intent_valid(e, intents, cur, d):
		return cur
	var cands: Array = []
	for it_v in intents:
		if not (it_v is Dictionary):
			continue
		var it: Dictionary = it_v
		var t := str(it.get("type", ""))
		if t != "chase" and t != "kite":
			continue
		if not _intent_conditions_ok(e, it, d):
			continue
		var w := maxf(0.0, float(it.get("weight", 1.0)))
		if w <= 0.0:
			continue
		cands.append([t, w])
	var picked := _weighted_pick(cands)
	e["move_intent"] = picked
	return picked


func _move_intent_valid(e: Dictionary, intents: Array, type_id: String, d: float) -> bool:
	for it_v in intents:
		if it_v is Dictionary:
			var it: Dictionary = it_v
			if str(it.get("type", "")) == type_id and _intent_conditions_ok(e, it, d):
				return true
	return false


func _move_intent_stop_dist(e: Dictionary, default_dist: float) -> float:
	var intents_v: Variant = e.get("intents", [])
	if intents_v is Array:
		for it_v in intents_v:
			if it_v is Dictionary:
				var it: Dictionary = it_v
				if str(it.get("type", "")) == "chase":
					return float(it.get("stop_dist", default_dist))
	return default_dist


func _weighted_pick(cands: Array) -> String:
	if cands.is_empty():
		return ""
	var total := 0.0
	for c_v in cands:
		total += float((c_v as Array)[1])
	if total <= 0.0:
		return str((cands[0] as Array)[0])
	var roll := randf() * total
	for c_v in cands:
		var c: Array = c_v
		roll -= float(c[1])
		if roll <= 0.0:
			return str(c[0])
	return str((cands[cands.size() - 1] as Array)[0])


func _count_alive_kind(kind: String) -> int:
	var n := 0
	for e in _enemies:
		if e.alive and str(e.get("kind", "")) == kind:
			n += 1
	return n


## 伏击怪醒来（睡眠 → 追击；ring flash + 短 cd）
func _wake_ambush(e: Dictionary) -> void:
	if str(e.get("state", "")) != "sleep" or not bool(e.get("alive", false)):
		return
	e.state = "chase"
	e.t = 0.0
	e.cd = 0.4
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	_spawn_ring_flash(node.position, Color(1.0, 0.84, 0.45, 0.72), 1.0, 0.3)
	_sfx("hit_glass.ogg", -11.0, 1.2)


## 召唤随从：在自身周围 1.2–1.8m 生成 1 只 summon_kind，扣减 summon_total 并重置 cd（不改变自身状态）
func _summon_minion(e: Dictionary) -> void:
	var sk := str(e.get("summon_kind", ""))
	if sk == "":
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var ang := randf() * TAU
	var rad := randf_range(1.2, 1.8)
	var pos := Vector3(node.position.x + sin(ang) * rad, 0.0, node.position.z + cos(ang) * rad)
	var child := _spawn_enemy(pos, sk)
	e.summon_total = maxi(0, int(e.get("summon_total", 0)) - 1)
	e.summon_cd = maxf(0.01, float(e.get("summon_cd_time", 0.0)))
	_spawn_ring_flash(node.position, Color(0.72, 0.9, 1.0, 0.72), 1.45, 0.34)
	var cn: Node3D = child.get("node") as Node3D
	if cn != null and is_instance_valid(cn):
		_spawn_ring_flash(cn.position, Color(0.82, 0.95, 1.0, 0.7), 0.7, 0.28)
	_sfx("ui_tick.ogg", -9.0, 0.7)


func _clamp_enemy(node: Node3D, margin := 0.5) -> void:
	node.position.x = clampf(node.position.x, bounds.position.x + margin, bounds.position.x + bounds.size.x - margin)
	node.position.z = clampf(node.position.z, bounds.position.y + margin, bounds.position.y + bounds.size.y - margin)


func _start_telegraph(e: Dictionary, dir: Vector3) -> void:
	e.state = "telegraph"
	e.t = float(e.get("telegraph_time", ENEMY_TELEGRAPH))
	e.dir = dir if dir.length() > 0.01 else _forward(0.0)
	if e.ring != null:
		e.ring.visible = true
		e.ring.scale = Vector3.ONE   # 破防/震刀中断蓄力后重置预警圈缩放
	if e.mark != null:
		e.mark.visible = true
	_sfx("ui_tick.ogg", -11.0, 1.5)
	# v2.7：首次蓄力提示（配置 telegraph_toast_key，如碎镜守卫的护盾横扫提示）
	var cfg := _enemy_cfg(e)
	var hint_key := str(cfg.get("telegraph_toast_key", ""))
	if hint_key != "" and not bool(e.get("hint_shown", false)):
		e.hint_shown = true
		if hud != null:
			hud.toast(_tr(hint_key), _cfg_color(cfg, "telegraph_toast_color", Color(1.0, 0.85, 0.55)))


## 对最近队伍目标做一次命中判定：在 max_range 内则结算（玩家震刀窗口 → 弹反成功），返回是否已结算
func _enemy_try_hit(e: Dictionary, max_range: float) -> bool:
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return false
	var tp := _nearest_party_target(node.position)
	var to: Vector3 = tp.pos - node.position
	to.y = 0.0
	var d := to.length()
	if d > max_range:
		return false
	var atk := int(e.get("atk", ENEMY_ATK))
	if str(tp.kind) == "player":
		# 玩家处于震刀窗口 → 弹反成功（Boss 同样适用）
		if _parry_t > 0.0:
			_parry_success(e)
			return true
		_damage_player(atk, e.dir)
	else:
		var tm: TeammateAI = tp.tm as TeammateAI
		if tm != null and tm.alive:
			_damage_teammate(tm, atk)
	return true


func _parry_success(e: Dictionary) -> void:
	_parry_t = -1.0
	var node: Node3D = e.node
	var is_boss := bool(e.get("is_boss", false))
	var stagger := float(e.get("stagger_time", PARRY_STAGGER))
	# v2.7：破防中的敌人被震刀时不要把破防硬直缩短；破防计时仍独立走 broken_t（满时清 broken）
	if bool(e.get("broken", false)):
		stagger = maxf(stagger, float(e.get("broken_t", 0.0)))
	e.state = "stagger"
	e.t = stagger
	e.stagger_total = stagger
	e.strike_hit = true
	if e.ring != null:
		e.ring.visible = false
	if e.mark != null:
		e.mark.visible = false
	_spawn_ring_flash(player.position, Color(1.0, 0.88, 0.4, 0.7), 1.5, 0.32)
	_spawn_ring_flash(node.position, Color(1.0, 0.9, 0.5, 0.7), 1.25 if is_boss else 0.9, 0.28)
	if cam != null:
		cam.add_shake(0.24 if is_boss else 0.2, 0.22)
	_sfx("hit_metal.ogg", -4.0, 1.05)
	if hud != null:
		hud.toast(_tr("combat.toast.parry"), Color(1.0, 0.9, 0.45))
	_parried_once = true
	WeeklyQuests.notify("parry")   # v2.4 周任务：震刀弹反计数
	# v2.7：震刀反击使用当前武器属性（data/weapons.json element）
	_damage_enemy(e, float(e.get("parry_counter", PARRY_COUNTER)), e.dir, "player", w_element)
	# 若这一下把敌人打死了，_damage_enemy → _check_step_progress 会推进；否则手动检查一次
	_check_step_progress()


## Boss 二阶段：生命首次跌破阈值时强化数值并 toast（Guardian 50% / Reflection 60%）
func _check_boss_phase(e: Dictionary) -> void:
	if bool(e.get("phase2_done", false)):
		return
	var ratio := float(e.get("phase2_ratio", 0.0))
	if ratio <= 0.0:
		return
	if float(e.hp) > float(e.max_hp) * ratio:
		return
	e.phase = 2
	e.phase2_done = true
	e.speed = float(e.get("speed", ENEMY_SPEED)) * float(e.get("phase2_speed_mul", 1.0))
	e.telegraph_time = float(e.get("telegraph_time", ENEMY_TELEGRAPH)) * float(e.get("phase2_telegraph_mul", 1.0))
	e.cooldown_time = float(e.get("cooldown_time", ENEMY_COOLDOWN)) * float(e.get("phase2_cooldown_mul", 1.0))
	# v2.7：阶段切换清理破防状态（不残留 broken / 累积 / 免疫计时）
	_clear_enemy_break(e)
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	# v2.7：阶段演出改为配置驱动（phase2_toast_key / ring / shake / sfx / blink）
	var cfg := _enemy_cfg(e)
	var p2_key := str(cfg.get("phase2_toast_key", ""))
	if p2_key != "" and hud != null:
		hud.toast(_tr(p2_key), _cfg_color(cfg, "phase2_toast_color", Color(1.0, 0.82, 0.5)))
	_spawn_ring_flash(node.position, _cfg_color(cfg, "phase2_ring_color", Color(0.75, 0.92, 1.0, 0.75)),
		float(cfg.get("phase2_ring_radius", 1.8)), float(cfg.get("phase2_ring_dur", 0.4)))
	var shake_v: Variant = cfg.get("phase2_shake", [0.18, 0.22])
	if cam != null and shake_v is Array and (shake_v as Array).size() >= 2:
		cam.add_shake(float((shake_v as Array)[0]), float((shake_v as Array)[1]))
	var sfx_name := str(cfg.get("phase2_sfx", "hit_metal.ogg"))
	if sfx_name != "":
		_sfx(sfx_name, float(cfg.get("phase2_sfx_vol", -6.0)), float(cfg.get("phase2_sfx_pitch", 0.85)))
	if bool(cfg.get("phase2_blink", false)) and bool(e.get("blink", false)):
		var p2_min := float(cfg.get("phase2_blink_cd_min", 4.0))
		var p2_max := float(cfg.get("phase2_blink_cd_max", 5.5))
		e.blink_cd = minf(float(e.get("blink_cd", 6.0)), randf_range(p2_min, p2_max))
		e.far_cd = minf(float(e.get("far_cd", 0.0)), float(cfg.get("phase2_far_cd", 0.6)))
		e.pending_blink = true   # 硬直/收招结束回到 chase 时立刻换位一次


## 倒影·林昼瞬移到目标附近（始终留在 bounds 内，带起落特效）
func _boss_blink(e: Dictionary, tp: Dictionary) -> void:
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	e["pending_blink"] = false   # 消费阶段切换/意图的换位请求，避免每帧重复瞬移
	var old_pos := node.position
	var target_pos: Vector3 = tp.pos
	target_pos.y = 0.0
	var margin := float(e.get("clamp_margin", 0.68))
	var min_x := bounds.position.x + margin
	var max_x := bounds.position.x + bounds.size.x - margin
	var min_z := bounds.position.y + margin
	var max_z := bounds.position.y + bounds.size.y - margin
	var blink_dist := float(e.get("blink_dist", BOSS_REFLECTION_BLINK_DIST))
	var to_p := target_pos - old_pos
	to_p.y = 0.0
	var base_ang := atan2(to_p.x, to_p.z) if to_p.length() > 0.05 else 0.0
	var dest := Vector3.ZERO
	var found := false
	for i in 12:
		var ang := base_ang + float(i) * TAU / 12.0
		var cand := target_pos + Vector3(sin(ang), 0.0, cos(ang)) * blink_dist
		if cand.x >= min_x and cand.x <= max_x and cand.z >= min_z and cand.z <= max_z:
			dest = cand
			found = true
			break
	if not found:
		dest = target_pos + Vector3(sin(base_ang), 0.0, cos(base_ang)) * blink_dist
		dest.x = clampf(dest.x, min_x, max_x)
		dest.z = clampf(dest.z, min_z, max_z)
	dest.y = 0.0
	_spawn_ring_flash(old_pos, Color(0.95, 0.25, 0.3, 0.65), 1.0, 0.28)
	_spawn_shard_burst(old_pos)
	node.position = dest
	node.rotation.z = 0.0
	var bs: Vector3 = e.base_scale
	node.scale = bs
	var to_t := target_pos - dest
	to_t.y = 0.0
	if to_t.length() > 0.01:
		node.rotation.y = atan2(to_t.x, to_t.z)
		e.dir = to_t.normalized()
	if e.ring != null:
		e.ring.visible = false
	if e.mark != null:
		e.mark.visible = false
	_spawn_ring_flash(dest, Color(1.0, 0.35, 0.38, 0.75), 1.3, 0.32)
	_sfx("hit_glass.ogg", -10.0, 1.35)
	e.cd = maxf(float(e.cd), float(e.get("blink_lock", BOSS_REFLECTION_BLINK_LOCK)))
	if int(e.get("phase", 1)) >= 2:
		e.blink_cd = randf_range(float(e.get("blink_p2_min", 4.8)), float(e.get("blink_p2_max", 6.4)))
	else:
		e.blink_cd = randf_range(float(e.get("blink_min", BOSS_REFLECTION_BLINK_MIN)), float(e.get("blink_max", BOSS_REFLECTION_BLINK_MAX)))
	e.far_cd = float(e.get("far_cd_time", BOSS_REFLECTION_FAR_CD))
	e.blink_count = int(e.get("blink_count", 0)) + 1


## 敌方光弹（简单直线弹道，命中玩家/队友；玩家震刀窗口可弹开）
## 支持多发：cfg.bolt_count（默认 1）在基准方向左右按 bolt_spread（默认 0，弧度）均匀展开；
## 弹速可用 cfg.bolt_speed（默认 WATCHER_BOLT_SPEED）。单发时与旧逻辑完全一致。
func _fire_enemy_bolt(e: Dictionary) -> void:
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		return
	var tp := _nearest_party_target(node.position)
	var dir_v: Vector3 = tp.pos - node.position
	dir_v.y = 0.0
	if dir_v.length() < 0.01:
		dir_v = e.dir
	dir_v = dir_v.normalized()
	var count := maxi(1, int(e.get("bolt_count", 1)))
	var spread := maxf(0.0, float(e.get("bolt_spread", 0.0)))
	var bspeed := float(e.get("bolt_speed", WATCHER_BOLT_SPEED))
	var dmg := int(e.get("atk", ENEMY_ATK))
	for i in count:
		var bdir := dir_v
		if count > 1 and spread > 0.0:
			var ang := -spread + 2.0 * spread * float(i) / float(count - 1)
			bdir = dir_v.rotated(Vector3.UP, ang)
		var bnode := Node3D.new()
		bnode.name = "EnemyBolt"
		add_child(bnode)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		sm.radial_segments = 8
		sm.rings = 4
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.95, 1.0, 0.95)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.9, 1.0)
		mat.emission_energy_multiplier = 1.8
		mi.material_override = mat
		bnode.add_child(mi)
		bnode.position = Vector3(node.position.x, 1.05, node.position.z)
		_bolts.append({
			"node": bnode,
			"vel": bdir * bspeed,
			"life": 2.6,
			"dmg": dmg,
		})
	_spawn_ring_flash(node.position, Color(0.5, 0.9, 1.0, 0.5), 0.75 + 0.15 * float(count - 1), 0.25)


func _update_bolts(delta: float) -> void:
	if _bolts.is_empty():
		return
	var keep: Array = []
	for b_v in _bolts:
		var b: Dictionary = b_v
		var bn: Node3D = b.node
		if bn == null or not is_instance_valid(bn):
			continue
		b.life = float(b.life) - delta
		var bvel: Vector3 = b.vel
		bn.position += bvel * delta
		var remove := false
		if float(b.life) <= 0.0:
			remove = true
		elif player != null:
			var pdx := bn.position.x - player.position.x
			var pdz := bn.position.z - player.position.z
			if pdx * pdx + pdz * pdz <= 0.58 * 0.58:
				remove = true
				if _parry_t > 0.0:
					_spawn_ring_flash(player.position, Color(1.0, 0.9, 0.5, 0.7), 1.1, 0.25)
					if cam != null:
						cam.add_shake(0.12, 0.12)
					_sfx("hit_metal.ogg", -6.0, 1.3)
					if hud != null:
						hud.toast(_tr("combat.toast.parry"), Color(1.0, 0.9, 0.45))
				else:
					_damage_player(int(b.get("dmg", ENEMY_ATK)), bvel.normalized())
		if not remove:
			for tm_v in _teammates:
				var tm: TeammateAI = tm_v as TeammateAI
				if tm == null or not tm.alive:
					continue
				var tdx := bn.position.x - tm.position.x
				var tdz := bn.position.z - tm.position.z
				if tdx * tdx + tdz * tdz <= 0.6 * 0.6:
					_damage_teammate(tm, int(b.get("dmg", ENEMY_ATK)))
					remove = true
					break
		if remove:
			if is_instance_valid(bn):
				bn.queue_free()
		else:
			keep.append(b)
	_bolts = keep


# ---------------------------------------------------------------- 锁定 / 队友 / 每帧

func _nearest_boss(max_dist := 99.0) -> Dictionary:
	if player == null:
		return {}
	var best := {}
	var bd := max_dist
	for e in _enemies:
		if not e.alive or not bool(e.get("is_boss", false)):
			continue
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var d: float = player.position.distance_to(node.position)
		if d < bd:
			bd = d
			best = e
	return best


func _update_lock() -> void:
	if player == null:
		_set_lock_target({})
		return
	var rng := maxf(6.0, w_range)
	var e := _nearest_boss(rng)
	if e.is_empty():
		e = _nearest_enemy(rng)
	_set_lock_target(e)


func _set_lock_target(e: Dictionary) -> void:
	_lock_target = e
	if _lock_ring != null:
		if e.is_empty():
			_lock_ring.visible = false
			_lock_ring.scale = Vector3.ONE
		else:
			var node: Node3D = e.node
			if node != null and is_instance_valid(node):
				_lock_ring.visible = true
				_lock_ring.position = Vector3(node.position.x, 0.045, node.position.z)
				var lrs := float(e.get("lock_ring_scale", 1.0))
				_lock_ring.scale = Vector3(lrs, 1.0, lrs)
	if hud != null:
		if e.is_empty():
			hud.clear_target()
		else:
			var name_key := str(e.get("name_key", "mon.mirror_shard.name"))
			var disp := _tr(name_key)
			hud.set_target(disp, int(ceil(float(e.hp))), int(e.max_hp))
			var nl: Variant = e.get("name_label")
			if nl is Label3D and is_instance_valid(nl):
				if (nl as Label3D).text != disp:
					(nl as Label3D).text = disp


func _damage_teammate(tm: TeammateAI, dmg: int) -> void:
	if tm == null or not tm.alive:
		return
	# v2.8：队友护盾/全队无敌期间免疫伤害
	if tm.invincible_t > 0.0:
		_spawn_ring_flash(tm.position, Color(0.6, 0.9, 1.0, 0.55), 0.55, 0.18)
		return
	# 防御减伤（def 10 为基准不减免；999 仍可击倒任意队友）
	var d2 := maxi(1, int(round(float(dmg) * 100.0 / (100.0 + maxf(0.0, float(tm.defense) - 10.0)))))
	var died := tm.take_damage(d2)
	_spawn_ring_flash(tm.position, Color(1.0, 0.42, 0.36, 0.65), 0.6, 0.2)
	_sfx("hit_heavy.ogg", -12.0, 1.15)
	if died and hud != null:
		hud.toast(_tr("combat.toast.teammate_down_fmt", {"name": _tr("char." + tm.member_id + ".name")}), Color(1.0, 0.55, 0.45))
	_update_party_hud()


## v2.8：给队友技能 AI 组装决策上下文（生命比例 / 附近敌人 / 武器弹药 / 蓄力威胁）
func _build_teammate_ctx(tm: TeammateAI) -> Dictionary:
	var near: Array = []
	var nearest := 999.0
	for e in _enemies:
		if not bool(e.get("alive", false)):
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - tm.position
		to.y = 0.0
		var d := to.length()
		if d < nearest:
			nearest = d
		near.append({
			"dist": d,
			"hp_ratio": clampf(float(e.get("hp", 0.0)) / maxf(1.0, float(e.get("max_hp", 1.0))), 0.0, 1.0),
			"is_boss": bool(e.get("is_boss", false)),
			"is_elite": bool(e.get("is_elite", false)),
			"telegraphing": str(e.get("state", "")) == "telegraph",
		})
	var ally_ratios: Array = []
	var p_ratio := 1.0
	if player != null:
		p_ratio = clampf(float(_player_hp) / float(maxi(1, player_max_hp())), 0.0, 1.0)
		ally_ratios.append(p_ratio)
	var self_ratio := clampf(float(tm.hp) / float(maxi(1, tm.max_hp)), 0.0, 1.0)
	ally_ratios.append(self_ratio)
	for tm_v in _teammates:
		var other: TeammateAI = tm_v as TeammateAI
		if other == null or other == tm or not other.alive:
			continue
		ally_ratios.append(clampf(float(other.hp) / float(maxi(1, other.max_hp)), 0.0, 1.0))
	return {
		"skill_cds": tm.skill_cds,
		"self_hp_ratio": self_ratio,
		"player_hp_ratio": p_ratio,
		"ally_hp_ratios": ally_ratios,
		"near_enemies": near,
		"enemy_count": near.size(),
		"nearest_dist": nearest,
		"weapon_type": tm.weapon_type,
		"weapon_atk": tm.weapon_atk,
		"weapon_ammo": tm.ammo,
		"weapon_reserve": tm.reserve,
		"reloading": tm.reloading,
		"enemy_near_player_telegraph": _teammate_telegraph_threat(tm, true),
		"enemy_near_self_telegraph": _teammate_telegraph_threat(tm, false),
	}


## v2.8：是否有近战怪正在蓄力且够得着玩家（for_player=true）或该队友（false）
func _teammate_telegraph_threat(tm: TeammateAI, for_player: bool) -> bool:
	var target_pos := tm.position
	if for_player and player != null:
		target_pos = player.position
	for e in _enemies:
		if not bool(e.get("alive", false)) or str(e.get("state", "")) != "telegraph":
			continue
		if bool(e.get("ranged", false)):
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - target_pos
		to.y = 0.0
		var reach := float(e.get("hit_range", ENEMY_RANGE + 0.45)) + 0.6
		if to.length() <= reach:
			return true
	return false


## v2.8：队友释放技能（冷却 / 动作 / 技能名浮空字 / 按 kind 结算效果）
func _teammate_cast_skill(tm: TeammateAI, def: Dictionary) -> void:
	if tm == null or def.is_empty():
		return
	var sid := str(def.get("id", ""))
	var kind := str(def.get("kind", ""))
	var gs := get_node_or_null("/root/GameState")
	var lv := 1
	if gs != null and gs.has_method("teammate_level"):
		lv = int(gs.teammate_level(tm.member_id))
	tm.skill_cds[sid] = TeammateSkillsScript.effective_cooldown(def, lv)
	var cast_t := maxf(0.05, float(def.get("cast_time", 0.4)))
	tm.cast_lock_t = maxf(tm.cast_lock_t, cast_t)
	if tm.rig != null:
		tm.rig.play_attack(int(def.get("cast_anim", 0)), cast_t)
	tm.attack_cd = maxf(tm.attack_cd, cast_t)
	tm.set_moving(false)
	var col := Color(0.8, 0.9, 1.0)
	var carr_v: Variant = def.get("color", [0.8, 0.9, 1.0])
	if carr_v is Array and (carr_v as Array).size() >= 3:
		col = Color(clampf(float(carr_v[0]), 0.0, 1.0), clampf(float(carr_v[1]), 0.0, 1.0), clampf(float(carr_v[2]), 0.0, 1.0))
	var name_key := str(def.get("name_key", ""))
	if name_key != "":
		_spawn_combat_text(tm.position, _tr(name_key), col, 54, 0.0072, 0.8, 0.85, 2.05)
	var element := _normalize_element(def.get("element", ""))
	if element == "":
		element = tm.weapon_element
	var base_dmg := maxf(1.0, tm.weapon_atk * maxf(0.0, float(def.get("mult", 1.0))))
	match kind:
		"aoe_self", "frost_nova":
			_teammate_cast_aoe(tm, def, col, element, base_dmg, kind == "frost_nova")
		"fireball":
			_teammate_cast_fireball(tm, def, col, element, base_dmg)
		"heal_party":
			_teammate_cast_support(tm, float(def.get("heal_ratio", 0.0)), 0.0, col)
		"party_guard":
			_teammate_cast_support(tm, float(def.get("heal_ratio", 0.0)), float(def.get("invincible", 0.0)), col)


func _teammate_cast_aoe(tm: TeammateAI, def: Dictionary, col: Color, element: String, base_dmg: float, is_frost: bool) -> void:
	var radius := maxf(0.5, float(def.get("radius", 2.5)))
	var slow := clampf(float(def.get("slow", 0.5)), 0.1, 1.0)
	var slow_dur := maxf(0.1, float(def.get("slow_dur", 3.0)))
	_spawn_ring_flash(tm.position, Color(col.r, col.g, col.b, 0.68), radius, 0.34)
	if cam != null:
		cam.add_shake(0.08, 0.14)
	if is_frost:
		_sfx("hit_glass.ogg", -6.0, 1.25)
	else:
		_sfx("knife_slice_1.ogg", -5.0, 0.9)
	var total := _enemies.size()
	for idx in total:
		var e: Dictionary = _enemies[idx]
		if not bool(e.get("alive", false)):
			continue
		var en: Node3D = e.node
		if en == null or not is_instance_valid(en):
			continue
		var to := en.position - tm.position
		to.y = 0.0
		var d := to.length()
		if d > radius + 0.15:
			continue
		if is_frost:
			e["slow_t"] = slow_dur
			e["slow_factor"] = slow
		var dir := to / d if d > 0.01 else _forward(tm.rotation.y)
		_damage_enemy(e, base_dmg, dir, tm.member_id, element)


func _teammate_cast_fireball(tm: TeammateAI, def: Dictionary, col: Color, element: String, base_dmg: float) -> void:
	var max_range := maxf(1.0, float(def.get("range", 8.0)))
	var radius := maxf(0.5, float(def.get("radius", 2.0)))
	var dir := _forward(tm.rotation.y)
	var tgt := _nearest_enemy_to(tm.position, max_range)
	var from_pos := tm.position + Vector3(0.0, 0.95, 0.0)
	if not tgt.is_empty():
		var tn: Node3D = tgt.node
		if tn != null and is_instance_valid(tn):
			var to := tn.position - tm.position
			to.y = 0.0
			if to.length() > 0.02:
				dir = to.normalized()
				tm.rotation.y = atan2(dir.x, dir.z)
	var speed := 15.0
	var pnode := Node3D.new()
	pnode.name = "TeammateSkillFireball"
	add_child(pnode)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.52
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.95)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b)
	mat.emission_energy_multiplier = 2.0
	mi.material_override = mat
	pnode.add_child(mi)
	pnode.position = from_pos
	_skill_projectiles.append({
		"node": pnode,
		"vel": dir * speed,
		"life": maxf(0.1, max_range / speed),
		"radius": radius,
		"mult": 1.0,
		"element": element,
		"killer": tm.member_id,
		"base_dmg": base_dmg,
	})
	_spawn_ring_flash(tm.position, Color(col.r, col.g, col.b, 0.45), 0.7, 0.2)
	_sfx("knife_draw.ogg", -9.0, 0.55)


func _teammate_cast_support(tm: TeammateAI, heal_ratio: float, inv_sec: float, col: Color) -> void:
	var ratio := clampf(heal_ratio, 0.0, 1.0)
	if ratio > 0.0 and player != null:
		heal_player(maxi(1, int(round(float(player_max_hp()) * ratio))))
		_spawn_ring_flash(player.position, Color(col.r, col.g, col.b, 0.7), 1.4, 0.34)
	if inv_sec > 0.0:
		grant_invincible(inv_sec)
		_spawn_ring_flash(player.position, Color(0.6, 0.92, 1.0, 0.7), 1.6, 0.36)
	for tm_v in _teammates:
		var t2: TeammateAI = tm_v as TeammateAI
		if t2 == null or not t2.alive:
			continue
		if ratio > 0.0:
			t2.hp = mini(t2.max_hp, t2.hp + maxi(1, int(round(float(t2.max_hp) * ratio))))
		if inv_sec > 0.0:
			t2.invincible_t = maxf(t2.invincible_t, inv_sec)
		_spawn_ring_flash(t2.position, Color(col.r, col.g, col.b, 0.62), 0.9, 0.28)
	_sfx("ui_confirm.ogg", -7.0, 1.05)
	_update_party_hud()


func _update_teammates(delta: float) -> void:
	if player == null:
		return
	for i in _teammates.size():
		var tm: TeammateAI = _teammates[i] as TeammateAI
		if tm == null or not tm.alive:
			continue
		tm.attack_cd = maxf(0.0, tm.attack_cd - delta)
		if tm.invincible_t > 0.0:
			tm.invincible_t = maxf(0.0, tm.invincible_t - delta)
		# v2.8：队友技能冷却递减
		if not tm.skill_cds.is_empty():
			for k in tm.skill_cds.keys():
				tm.skill_cds[k] = maxf(0.0, float(tm.skill_cds[k]) - delta)
		if tm.cast_lock_t > 0.0:
			tm.cast_lock_t = maxf(0.0, tm.cast_lock_t - delta)
		# 换弹计时（可在施法/技能期间后台推进；换弹期间不能开枪，但可释放技能）
		if tm.reloading:
			tm._reload_t = maxf(0.0, tm._reload_t - delta)
			if tm._reload_t <= 0.0:
				tm.finish_reload()
		# 施法动作期间站定（不滑步）
		if tm.cast_lock_t > 0.0:
			tm.set_moving(false)
			continue
		# v2.8：技能 AI——由 TeammateSkills 根据血量/敌人数/蓄力威胁/弹药判断是否放技能
		# （模块内要求 enemy_count>0 才放治疗/护盾，不会在空房间白刷冷却）
		var ctx := _build_teammate_ctx(tm)
		var pick: Dictionary = TeammateSkillsScript.pick_skill(tm.member_id, ctx)
		if not pick.is_empty():
			_teammate_cast_skill(tm, pick)
			continue
		if tm.reloading:
			tm.set_moving(false)
			continue
		var tgt := _nearest_enemy_to(tm.position, 9.0)
		if not tgt.is_empty():
			var tn: Node3D = tgt.node
			if tn == null or not is_instance_valid(tn):
				continue
			var to := tn.position - tm.position
			to.y = 0.0
			var d := to.length()
			var dir_e := to / maxf(d, 0.001)
			if tm.weapon_type == "ranged":
				# v2.8：弹匣空了先换弹（还有备弹时）
				if tm.ammo <= 0 and tm.reserve > 0:
					tm.begin_reload()
					tm.set_moving(false)
					continue
				if tm.out_of_ammo():
					# v2.8：彻底没子弹（弹匣+备弹都空）：近身枪托/空手敲，等技能冷却或回大厅补弹
					var melee_reach := 1.6
					if d > melee_reach:
						var step_e := tm.move_speed * delta
						_move_teammate(tm, dir_e.x * step_e, dir_e.z * step_e)
						tm.face_yaw(atan2(to.x, to.z), delta)
						tm.set_moving(true)
					else:
						tm.set_moving(false)
						tm.face_yaw(atan2(to.x, to.z), delta, 12.0)
						if tm.attack_cd <= 0.0:
							tm.attack_cd = maxf(0.9, tm.weapon_cd)
							if tm.rig != null:
								tm.rig.play_attack(0, 0.28)
							var bdmg := maxf(4.0, tm.weapon_atk * 0.4)
							if str(tgt.state) == "stagger":
								bdmg *= 1.3
							_damage_enemy(tgt, bdmg, dir_e, tm.member_id, "blunt")
				else:
					# 远程队友：保持距离（过近后退 / 过远靠近），面向敌人后举枪；cd 好且在射程内开火
					var keep := clampf(tm.weapon_range * 0.6, 2.0, 5.5)
					var step_r := tm.move_speed * delta
					if d > keep + 0.2:
						_move_teammate(tm, dir_e.x * step_r, dir_e.z * step_r)
						tm.face_yaw(atan2(to.x, to.z), delta)
						tm.set_moving(true)
					elif d < keep - 0.1:
						_move_teammate(tm, -dir_e.x * step_r, -dir_e.z * step_r)
						tm.face_yaw(atan2(to.x, to.z), delta)
						tm.set_moving(true)
					else:
						tm.set_moving(false)
						tm.face_yaw(atan2(to.x, to.z), delta, 12.0)
					if tm.attack_cd <= 0.0 and d <= tm.attack_range and tm.ammo > 0:
						tm.attack_cd = tm.attack_interval
						tm.ammo = maxi(0, tm.ammo - 1)
						tm.write_ammo_state()
						if tm.rig != null:
							tm.rig.play_attack(2, 0.2)
						_spawn_tracer(tm.position + Vector3(0.0, 0.95, 0.0), tn.position + Vector3(0.0, 0.5, 0.0))
						var rdmg := tm.weapon_atk
						if str(tgt.state) == "stagger":
							rdmg *= 1.3
						_damage_enemy(tgt, rdmg, dir_e, tm.member_id, tm.weapon_element)
						if tm.ammo <= 0 and tm.reserve > 0:
							tm.begin_reload()
			else:
				# 近战队友：追击后挥砍（伤害 = 武器攻击力；硬直时 ×1.3）
				if d > tm.attack_range:
					var step := tm.move_speed * delta
					_move_teammate(tm, dir_e.x * step, dir_e.z * step)
					tm.face_yaw(atan2(to.x, to.z), delta)
					tm.set_moving(true)
				else:
					tm.set_moving(false)
					tm.face_yaw(atan2(to.x, to.z), delta, 12.0)
					if tm.attack_cd <= 0.0:
						tm.attack_cd = tm.attack_interval
						if tm.rig != null:
							tm.rig.play_attack(0, tm.weapon_dur)
						var mdmg := tm.weapon_atk
						if str(tgt.state) == "stagger":
							mdmg *= 1.3
						_damage_enemy(tgt, mdmg, dir_e, tm.member_id, tm.weapon_element)
		else:
			var goal := player.position + Vector3(-1.25 + 2.5 * float(i), 0.0, 1.05)
			var to2 := goal - tm.position
			to2.y = 0.0
			var d2 := to2.length()
			# 掉队太远（被墙卡住 / 隔了一间房）：安全落到玩家附近的空位，避免一直卡在墙外
			var dp := player.position - tm.position
			dp.y = 0.0
			if dp.length() > 7.5:
				var rescue := player.position + Vector3(-1.0 + 2.0 * float(i), 0.0, 0.9)
				tm.position = _find_free_spot(rescue, tm.body_radius, 2.8)
				tm.set_moving(false)
				continue
			if d2 > 0.4:
				var step2 := minf(tm.move_speed * delta, d2)
				_move_teammate(tm, to2.x / d2 * step2, to2.z / d2 * step2)
				tm.face_yaw(atan2(to2.x, to2.z), delta)
				tm.set_moving(true)
			else:
				tm.set_moving(false)


func _process(delta: float) -> void:
	if ui_paused:
		return
	_t += delta
	if not active:
		return
	if player == null or player.rig == null:
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_parry_cd = maxf(0.0, _parry_cd - delta)
	_no_ammo_toast_cd = maxf(0.0, _no_ammo_toast_cd - delta)
	_rapid_hit_vfx_cd = maxf(0.0, _rapid_hit_vfx_cd - delta)
	_rapid_hit_sfx_cd = maxf(0.0, _rapid_hit_sfx_cd - delta)
	_rapid_text_cd = maxf(0.0, _rapid_text_cd - delta)
	_rapid_muzzle_cd = maxf(0.0, _rapid_muzzle_cd - delta)
	_rapid_fire_sfx_cd = maxf(0.0, _rapid_fire_sfx_cd - delta)
	if not skill_cds.is_empty():
		for k in skill_cds.keys():
			if str(k) == "parry":
				skill_cds[k] = _parry_cd
			else:
				skill_cds[k] = maxf(0.0, float(skill_cds[k]) - delta)
	_invincible_toast_cd = maxf(0.0, _invincible_toast_cd - delta)
	if _invincible_t > 0.0:
		_invincible_t = maxf(0.0, _invincible_t - delta)
		_update_buff_hud()
		if _invincible_t <= 0.0 and hud != null:
			hud.toast(_tr("combat.toast.invincible_end"), Color(0.75, 0.88, 1.0))
	_update_buffs(delta)
	if _parry_t > 0.0:
		_parry_t -= delta
		if _parry_t <= 0.0:
			_parry_t = -1.0
	# 换弹计时（换弹期间可移动、不能开枪；从备弹补满，备弹打空则换不了）
	if reloading:
		_reload_t = maxf(0.0, _reload_t - delta)
		if _reload_t <= 0.0:
			reloading = false
			_reload_pending = false
			if reserve > 0:
				# v2.8：CS 式换弹——丢弃弹匣余弹，从备弹装填 min(弹匣容量, 备弹)
				var loaded := mini(mag_size, reserve)
				reserve -= loaded
				ammo = loaded
				_write_ammo_state()
				if hud != null:
					hud.toast(_tr("combat.reload_done"), Color(0.75, 0.92, 1.0))
			else:
				_reload_pending = false
				_toast_no_ammo()
			_update_ammo_hud(true)
		else:
			_update_ammo_hud()
	# 击退位移积分（带碰撞；无敌由 _damage_player 提前 return）
	if _knock_t > 0.0:
		_update_player_knockback(delta)
	# v2.9：按住连发 + 连发命中队列（在常规单发收招计时之前处理）
	_update_hold_fire(delta)
	_update_pending_shots(delta)
	if _attack_t >= 0.0:
		_attack_t += delta
		var eff_hit_t0 := EMPTY_MELEE_HIT_T0 if _empty_melee else w_hit_t0
		var eff_attack_dur := EMPTY_MELEE_DUR if _empty_melee else w_dur
		if not _attack_hit_done and _attack_t >= eff_hit_t0:
			_attack_hit_done = true
			if w_type == "ranged" and not _empty_melee:
				_do_shoot_hit()
			else:
				_do_player_hit()
		if _attack_t >= eff_attack_dur:
			_attack_t = -1.0
			_empty_melee = false
			_coyote_candidates.clear()
			# 只有热武器射击锁了移动才在这里解锁；冷兵器/空仓敲期间一直可以移动
			if _attack_locks_player and player != null:
				player.locked = false
			_attack_locks_player = false
			if _reload_pending and w_type == "ranged":
				_reload_pending = false
				if not reloading:
					try_reload()
	# 土狼时间：缓冲的攻击输入在冷却结束后自动出招
	if _attack_buffered:
		if w_type != "ranged" and _attack_t < 0.0 and _attack_cd <= 0.0 and _parry_t <= 0.0 and not reloading:
			_attack_buffered = false
			_start_melee_attack()
		elif w_type == "ranged" or _parry_t > 0.0:
			_attack_buffered = false
	if auto:
		_auto_step(delta)
	# 移动距离统计（教学步骤 0）
	if mode == "tutorial" and _step == 0 and player != null:
		var last_pos: Vector3 = player.get_meta("_last_pos", player.position)
		_move_dist += last_pos.distance_to(player.position)
		player.set_meta("_last_pos", player.position)
		if _move_dist > 2.0:
			_enter_step(1)
	_update_lock()
	_update_teammates(delta)
	# 快照长度：召唤可能在本帧向 _enemies 追加新敌人，新随从下一帧再更新
	var enemy_count := _enemies.size()
	for i in enemy_count:
		_update_enemy(_enemies[i], delta)
	_update_bolts(delta)
	_update_skill_projectiles(delta)
	_update_skill_hud()
	_update_ammo_hud()
	if _ammo_label != null and _ammo_label.visible and player != null:
		_ammo_label.position = player.position + Vector3(0.0, 2.05, 0.0)


## 自动游玩：靠近最近敌人 → 蓄力预警（telegraph）临近结束时按震刀 → 否则攻击
##  - 仅战斗模式，或教学步骤 2（还没成功弹反过）时启用自动震刀
##  - Boss / 精英同样适用：Red 圈「!」收尾时震刀 → 弹反硬直 + 反击伤害
func _auto_step(_delta: float) -> void:
	_auto_t += _delta
	if joystick == null or player == null:
		return
	if mode == "tutorial" and _step == 0:
		joystick.value = Vector2(sin(_auto_t * 2.8), cos(_auto_t * 1.9) * 0.6)
		return
	var e := _nearest_enemy()
	if e.is_empty():
		joystick.value = Vector2.ZERO
		return
	var node: Node3D = e.node
	if node == null or not is_instance_valid(node):
		joystick.value = Vector2.ZERO
		return
	var to := node.position - player.position
	to.y = 0.0
	var d := to.length()
	var keep_dist := 4.0 if (w_type == "ranged" and not (ammo <= 0 and reserve <= 0)) else 1.45
	var allow_parry := mode == "battle" or (mode == "tutorial" and _step == 2 and not _parried_once)
	if allow_parry:
		var threat := _auto_telegraph_threat()
		if not threat.is_empty():
			var tn: Node3D = threat.node
			if tn == null or not is_instance_valid(tn):
				return
			var to_t := tn.position - player.position
			to_t.y = 0.0
			var td := to_t.length()
			if td > keep_dist:
				joystick.value = Vector2(to_t.x, to_t.z).normalized()
				return
			joystick.value = Vector2.ZERO
			var tt := float(threat.t)
			# 收招需要 w_dur：敌人快出手时不再起手挥刀，留出空档按震刀
			var wait_t := 0.18
			if tt <= wait_t:
				if _attack_t < 0.0 and _parry_cd <= 0.0:
					try_parry()
				return
			if _attack_cd <= 0.0 and _attack_t < 0.0 and tt > wait_t + w_dur + 0.03:
				try_attack()
			return
	# 保守自动技能（仅战斗模式、当前技能非震刀）：治疗/攻击技能冷却好且条件满足时释放
	if mode == "battle":
		_auto_try_skill(d)
	if d > keep_dist:
		joystick.value = Vector2(to.x, to.z).normalized()
		return
	joystick.value = Vector2.ZERO
	if str(e.state) == "stagger" or _attack_cd <= 0.0:
		try_attack()


## 自动游玩：按 3 个技能按钮依次保守释放已装配技能（不破坏震刀优先逻辑）
func _auto_try_skill(dist: float) -> void:
	if player == null:
		return
	var ids := _equipped_skill_slot_ids()
	for i in ids.size():
		var id := str(ids[i])
		if id == "" or id == "parry":
			continue
		if skill_cooldown_left(id) > 0.0:
			continue
		var def := _skill_def(id)
		if def.is_empty():
			continue
		var kind := str(def.get("kind", id))
		var should := false
		match kind:
			"heal_party":
				should = _player_hp < int(round(float(player_max_hp()) * 0.5))
				if not should:
					for tm_v in _teammates:
						var tm: TeammateAI = tm_v as TeammateAI
						if tm != null and tm.alive and tm.hp < int(round(float(tm.max_hp) * 0.5)):
							should = true
							break
			"fireball":
				should = dist <= float(def.get("range", 8.5))
			"aoe_self":
				should = dist <= float(def.get("radius", 2.7))
			"frost_nova":
				should = dist <= float(def.get("radius", 3.0))
			"guard":
				should = _player_hp < int(round(float(player_max_hp()) * 0.35))
		if should:
			try_skill_slot(i)
			return


## 自动游玩用：找出正在蓄力（telegraph）且会打到玩家、玩家来得及震刀的敌人（取最快出手的）
func _auto_telegraph_threat() -> Dictionary:
	if player == null:
		return {}
	var best := {}
	var best_t := 999.0
	for e in _enemies:
		if not e.alive or str(e.state) != "telegraph":
			continue
		if bool(e.get("ranged", false)):
			continue   # 光弹类攻击不尝试震刀，交给走位 / 硬吃
		var node: Node3D = e.node
		if node == null or not is_instance_valid(node):
			continue
		var tp := _nearest_party_target(node.position)
		if str(tp.kind) != "player":
			continue
		var to := node.position - player.position
		to.y = 0.0
		var reach := float(e.get("hit_range", ENEMY_RANGE + 0.45)) + 0.3
		# v2.7：突进斩等配置 parry_reach_min（如倒影·林昼 2.7），留出余量以便突进途中也能弹反
		reach = maxf(reach, float(e.get("parry_reach_min", 0.0)))
		if to.length() > reach:
			continue
		var tt := float(e.t)
		if tt < best_t:
			best_t = tt
			best = e
	return best


# ---------------------------------------------------------------- 特效

func _spawn_slash_arc(pos: Vector3, yaw: float, range_override := -1.0, half_override := -1.0) -> void:
	var arc_range := w_range if range_override <= 0.0 else range_override
	var arc_half := w_half_angle if half_override <= 0.0 else half_override
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var r0 := 0.45
	var r1 := arc_range
	for i in segs:
		var a0 := -arc_half + 2.0 * arc_half * float(i) / float(segs)
		var a1 := -arc_half + 2.0 * arc_half * float(i + 1) / float(segs)
		var d0 := Vector3(sin(a0), 0.0, cos(a0))
		var d1 := Vector3(sin(a1), 0.0, cos(a1))
		var p00 := d0 * r0
		var p01 := d0 * r1
		var p10 := d1 * r0
		var p11 := d1 * r1
		for v in [p00, p01, p11, p00, p11, p10]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.92, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.9, 1.0)
	mat.emission_energy_multiplier = 1.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.07, pos.z)
	mi.rotation.y = yaw
	add_child(mi)
	mi.scale = Vector3(0.75, 1.0, 0.75)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.05, 1.0, 1.05), 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_muzzle_flash(pos: Vector3, yaw: float) -> void:
	var fwd := _forward(yaw)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.5)
	mi.mesh = bm
	var mat := _flat_mat(Color(1.0, 0.86, 0.45, 0.9))
	mi.material_override = mat
	mi.position = Vector3(pos.x + fwd.x * 0.55, 0.95, pos.z + fwd.z * 0.55)
	mi.rotation.y = yaw
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 0.1, 0.1), 0.1)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var length := d.length()
	if length < 0.05:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, length)
	mi.mesh = bm
	var mat := _flat_mat(Color(1.0, 0.9, 0.55, 0.85))
	mi.material_override = mat
	mi.position = (from + to) * 0.5
	mi.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


func _spawn_ring_flash(pos: Vector3, color: Color, radius: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.03
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 1.2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.09, pos.z)
	mi.scale = Vector3(0.5, 1.0, 0.5)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.25, 1.0, 1.25), dur)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free())


## v2.7：战斗跳字（弱点！/ 耐性 / 破防！）：挂在本节点下、上飘淡出后自动释放（不引用敌人节点，敌人销毁也安全）
func _spawn_combat_text(world_pos: Vector3, text: String, color: Color, font_size := 72, pixel_size := 0.008, rise := 0.85, dur := 0.68, y_offset := 1.8) -> void:
	if text == "" or text.begins_with("⟦"):
		return
	var f: Font = _font
	if f == null:
		var loc := get_node_or_null("/root/Loc")
		if loc != null and loc.has_method("font"):
			f = loc.font() as Font
		if f == null:
			f = load(FONT_PATH) as Font
		_font = f
	var lb := Label3D.new()
	lb.name = "CombatText"
	lb.text = text
	lb.font = f
	lb.font_size = font_size
	lb.pixel_size = pixel_size
	lb.modulate = color
	lb.outline_size = 16
	lb.outline_modulate = Color(0.0, 0.04, 0.08, 0.95)
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.position = Vector3(world_pos.x, y_offset, world_pos.z)
	add_child(lb)
	lb.scale = Vector3(0.65, 0.65, 0.65)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "position:y", y_offset + rise, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "scale", Vector3(1.0, 1.0, 1.0), maxf(0.08, dur * 0.28)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fade_dur := maxf(0.12, dur * 0.55)
	tw.tween_property(lb, "modulate:a", 0.0, fade_dur).set_delay(maxf(0.0, dur - fade_dur))
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(lb):
			lb.queue_free())


func _spawn_shard_burst(pos: Vector3) -> void:
	var burst := Node3D.new()
	burst.position = Vector3(pos.x, 0.5, pos.z)
	add_child(burst)
	var mat := _flat_mat(Color(0.72, 0.88, 1.0, 0.95))
	for i in 6:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, 0.05)
		mi.mesh = bm
		mi.material_override = mat
		var ang := TAU * float(i) / 6.0
		mi.position = Vector3(cos(ang), 0.2 + 0.1 * float(i % 2), sin(ang)) * 0.15
		mi.rotation = Vector3(ang, ang * 1.7, 0.4)
		burst.add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3(2.6, 2.2, 2.6), 0.34)
	tw.tween_property(burst, "position:y", 1.2, 0.34)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free())
