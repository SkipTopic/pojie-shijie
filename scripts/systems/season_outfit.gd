extends RefCounted
## 季节服装解析：6–10 月穿夏装（<id>_summer.glb），其余月份穿冬装（<id>_winter.glb）
## 对应 GLB 不存在时自动回退到基础模型 <id>.glb（旧资源/测试环境仍可用）

const CHAR_DIR := "res://assets/models/characters/"
const SUMMER_START_MONTH := 6
const SUMMER_END_MONTH := 10


static func season_for_month(month: int) -> String:
	return "summer" if month >= SUMMER_START_MONTH and month <= SUMMER_END_MONTH else "winter"


static func season_for_date(date_str: String) -> String:
	if date_str.length() >= 7:
		var m := int(date_str.substr(5, 2))
		if m >= SUMMER_START_MONTH and m <= SUMMER_END_MONTH:
			return "summer"
	return "winter"


## 当前日期对应的季节；TimeSystem 未激活（标题/菜单/无日期调试）时按冬装
static func current_season() -> String:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var ts := (ml as SceneTree).root.get_node_or_null("TimeSystem")
		if ts != null and bool(ts.active):
			var ds := str(ts.date_str())
			if ds != "":
				return season_for_date(ds)
	return "winter"


static func _strip_season_suffix(p: String) -> String:
	if p.ends_with("_summer.glb"):
		return p.substr(0, p.length() - 11) + ".glb"
	if p.ends_with("_winter.glb"):
		return p.substr(0, p.length() - 11) + ".glb"
	return p


## 把 res://assets/models/characters/xxx.glb 解析为当季变体（存在时）
static func resolve_path(base_path: String, season := "") -> String:
	if base_path == "":
		return base_path
	var p := _strip_season_suffix(base_path.replace("\\", "/"))
	if not p.ends_with(".glb"):
		return base_path
	var sn := season if season != "" else current_season()
	var cand := p.substr(0, p.length() - 4) + "_" + sn + ".glb"
	if ResourceLoader.exists(cand):
		return cand
	return base_path


## 把模型 id（如 lin_zhou）解析为当季变体 id（如 lin_zhou_summer）；不存在时返回原 id
static func resolve_model_id(model_id: String, season := "") -> String:
	if model_id == "":
		return model_id
	var base := model_id
	if base.ends_with("_summer") or base.ends_with("_winter"):
		base = base.substr(0, base.length() - 7)
	var sn := season if season != "" else current_season()
	var cand := base + "_" + sn
	if ResourceLoader.exists(CHAR_DIR + cand + ".glb"):
		return cand
	return base
