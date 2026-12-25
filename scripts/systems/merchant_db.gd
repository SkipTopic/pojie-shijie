class_name MerchantDB
extends RefCounted
## 镜界地牢商人（v1.20）
## 按楼层 + 玩家等级选档（data/shops.json 的 dungeon_merchant.tiers）：
##   - 楼层段：1-10 / 11-30 / 31-60 / 61-100 / 101-200 → 第 1..5 档
##   - 玩家等级上移：level >= 8 +1 档，level >= 14 +2 档（上限第 5 档）
##   - 每次开商人从该档 pool 按权重确定性抽 5 个不重复条目
##     （seed 由 floor_no、seed_key（房间 id）、player_level 决定，同条件结果一致）
## build_shop 返回的字典与 hall_shop 同构，ShopPanel.open_merchant(shop) 可直接使用。

const SHOP_ID := "dungeon_merchant"
const PAGE_SIZE := 5
const LEVEL_TIER_BONUS_1 := 8
const LEVEL_TIER_BONUS_2 := 14
const MAX_TIER_INDEX := 4


static func _shop_def() -> Dictionary:
	var sd: Variant = GameState.shop_def(SHOP_ID)
	if sd is Dictionary:
		return sd
	return {}


static func _tiers() -> Array:
	var sd := _shop_def()
	var t: Variant = sd.get("tiers", [])
	if t is Array:
		return t
	return []


static func _fallback_tier_for_floor(floor_no: int) -> int:
	if floor_no <= 10:
		return 0
	if floor_no <= 30:
		return 1
	if floor_no <= 60:
		return 2
	if floor_no <= 100:
		return 3
	return 4


## 档位序号 0..4：按楼层段选档，再按玩家等级上移（>=8 +1，>=14 +2）
static func tier_index_for(floor_no: int, player_level: int) -> int:
	var tiers := _tiers()
	var max_tier := MAX_TIER_INDEX
	var base := 0
	if not tiers.is_empty():
		max_tier = mini(MAX_TIER_INDEX, tiers.size() - 1)
		var found := false
		for i in tiers.size():
			if not (tiers[i] is Dictionary):
				continue
			var td: Dictionary = tiers[i]
			var mn := int(td.get("min_floor", 1))
			var mx := int(td.get("max_floor", 200))
			if floor_no >= mn and floor_no <= mx:
				base = i
				found = true
				break
		if not found:
			# 高于全部档位 → 最高档；低于全部档位 → 第 1 档
			var above := true
			for i2 in tiers.size():
				if tiers[i2] is Dictionary:
					var mx2 := int((tiers[i2] as Dictionary).get("max_floor", 200))
					if floor_no <= mx2:
						above = false
						break
			base = max_tier if above else 0
	else:
		base = _fallback_tier_for_floor(floor_no)
		if base > max_tier:
			base = max_tier
	var bonus := 0
	if player_level >= LEVEL_TIER_BONUS_2:
		bonus = 2
	elif player_level >= LEVEL_TIER_BONUS_1:
		bonus = 1
	return clampi(base + bonus, 0, max_tier)


static func _entry_exists(entry_type: String, id: String) -> bool:
	match entry_type:
		"item":
			return not GameState.item_def(id).is_empty()
		"weapon":
			return not GameState.weapon_def(id).is_empty()
		"armor":
			return not GameState.armor_def(id).is_empty()
		_:
			return false


## 构造地牢商人的商店数据（ShopPanel.open_merchant 直接可用）
## 返回 {"id", "title_key", "title_args", "page_size",
##       "categories":[{"id":"merchant","name_key","entries":[5 个 {type,id[,price]}]}]}
static func build_shop(floor_no: int, player_level: int, seed_key: String) -> Dictionary:
	var sd := _shop_def()
	var page_size := maxi(1, int(sd.get("page_size", PAGE_SIZE)))
	var tiers := _tiers()
	var ti := tier_index_for(floor_no, player_level)
	var pool: Array = []
	if not tiers.is_empty():
		ti = clampi(ti, 0, tiers.size() - 1)
		if tiers[ti] is Dictionary:
			var pv: Variant = (tiers[ti] as Dictionary).get("pool", [])
			if pv is Array:
				pool = pv
	# 同一条目（type:id）合并权重、保持原池顺序
	var weights: Dictionary = {}
	var order: Array = []
	for e_v in pool:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var etype := str(e.get("type", "item"))
		var eid := str(e.get("id", ""))
		if eid == "" or not _entry_exists(etype, eid):
			continue
		var w := maxi(1, int(e.get("w", 1)))
		var key := etype + ":" + eid
		if weights.has(key):
			var rec: Dictionary = weights[key]
			rec["w"] = int(rec.get("w", 1)) + w
			weights[key] = rec
		else:
			var rec2 := {"type": etype, "id": eid, "w": w}
			if e.has("price"):
				rec2["price"] = int(e["price"])
			weights[key] = rec2
			order.append(key)
	# 确定性随机源：同 (floor_no, seed_key, player_level) 每次结果一致
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|%s|%d" % [floor_no, seed_key, player_level]).hash()
	var entries: Array = []
	var want := mini(page_size, order.size())
	for _i in want:
		var total_w := 0
		for k in order:
			total_w += int((weights[k] as Dictionary).get("w", 1))
		if total_w <= 0:
			break
		var roll := rng.randi_range(1, total_w)
		var acc := 0
		var chosen := ""
		for k2 in order:
			acc += int((weights[k2] as Dictionary).get("w", 1))
			if roll <= acc:
				chosen = str(k2)
				break
		if chosen == "":
			chosen = str(order[0])
		var pick: Dictionary = weights[chosen]
		var out_e := {"type": str(pick.get("type", "item")), "id": str(pick.get("id", ""))}
		if pick.has("price"):
			out_e["price"] = int(pick["price"])
		entries.append(out_e)
		order.erase(chosen)
		weights.erase(chosen)
	return {
		"id": SHOP_ID,
		"title_key": "shop.merchant.title_fmt",
		"title_args": {"floor": floor_no, "level": player_level},
		"page_size": page_size,
		"categories": [
			{
				"id": "merchant",
				"name_key": "shop.merchant.shelf",
				"entries": entries,
			}
		],
	}
