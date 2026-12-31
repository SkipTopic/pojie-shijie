class_name StoryCond
extends RefCounted
## 剧情条件求值器：对白行/选项的 if、场景变体 cond、剧情步骤 cond 共用
## 语法：
##   {"flag": "x"} / {"not_flag": "x"}               旗帜真假
##   {"aff_gte": {"su_qing": 80}} / {"aff_lt": {...}} 好感比较（>= / <）
##   {"aff_rank_gte": {"xia_zhi": 5}} / {"aff_rank_lt": {...}} / {"aff_rank_eq": {...}} 关系等级比较（1..10，v2.7）
##   {"has_item": "mirror_core"} / {"owns_weapon": "cracked_mirror"}
##   {"all": [cond, ...]} / {"any": [cond, ...]} / {"not": cond}
## 空字典 / null 视为成立；未知 key 忽略（视为成立）。

static func _gs() -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameState")
	return null


static func check(cond: Variant) -> bool:
	if cond == null:
		return true
	if not (cond is Dictionary):
		return true
	var c: Dictionary = cond
	if c.is_empty():
		return true
	for k in c.keys():
		var ks := str(k)
		var v: Variant = c[k]
		match ks:
			"flag":
				if not _flag_truth(str(v)):
					return false
			"not_flag":
				if _flag_truth(str(v)):
					return false
			"flag_eq":
				if v is Dictionary:
					var gs := _gs()
					for fid in (v as Dictionary).keys():
						var actual: Variant = gs.get_flag(str(fid), false) if gs != null else false
						if str(actual) != str((v as Dictionary)[fid]):
							return false
			"aff_gte":
				if v is Dictionary:
					var gs2 := _gs()
					for aid in (v as Dictionary).keys():
						if gs2 == null or gs2.aff_value(str(aid)) < int((v as Dictionary)[aid]):
							return false
			"aff_lt":
				if v is Dictionary:
					var gs3 := _gs()
					for aid in (v as Dictionary).keys():
						if gs3 == null or gs3.aff_value(str(aid)) >= int((v as Dictionary)[aid]):
							return false
			"aff_eq":
				if v is Dictionary:
					var gs4 := _gs()
					for aid in (v as Dictionary).keys():
						if gs4 == null or gs4.aff_value(str(aid)) != int((v as Dictionary)[aid]):
							return false
			"aff_rank_gte":
				if v is Dictionary:
					var gs4b := _gs()
					for aid in (v as Dictionary).keys():
						if gs4b == null or gs4b.aff_rank(str(aid)) < int((v as Dictionary)[aid]):
							return false
			"aff_rank_lt":
				if v is Dictionary:
					var gs4c := _gs()
					for aid in (v as Dictionary).keys():
						if gs4c == null or gs4c.aff_rank(str(aid)) >= int((v as Dictionary)[aid]):
							return false
			"aff_rank_eq":
				if v is Dictionary:
					var gs4d := _gs()
					for aid in (v as Dictionary).keys():
						if gs4d == null or gs4d.aff_rank(str(aid)) != int((v as Dictionary)[aid]):
							return false
			"heart_unlocked":
				var gs5 := _gs()
				if gs5 == null or not gs5.heart_unlocked(str(v)):
					return false
			"not_heart_unlocked":
				var gs5b := _gs()
				if gs5b != null and gs5b.heart_unlocked(str(v)):
					return false
			"has_item":
				var gs6 := _gs()
				if gs6 == null or not gs6.has_item(str(v)):
					return false
			"owns_weapon":
				var gs7 := _gs()
				if gs7 == null or not gs7.own_weapon(str(v)):
					return false
			"mirror_floor_gte":
				var gs8 := _gs()
				if gs8 == null or int(gs8.mirror_floor) < int(v):
					return false
			"all":
				if v is Array:
					for sub in v:
						if not check(sub):
							return false
			"any":
				if v is Array:
					var ok := false
					for sub in v:
						if check(sub):
							ok = true
							break
					if not ok:
						return false
			"not":
				if check(v):
					return false
	return true


static func _flag_truth(name: String) -> bool:
	if name == "":
		return false
	var gs := _gs()
	if gs == null:
		return false
	var val: Variant = gs.get_flag(name, false)
	if val is bool:
		return val
	if val is int or val is float:
		return float(val) != 0.0
	if val is String:
		return str(val) != "" and str(val) != "false" and str(val) != "0"
	return val != null
