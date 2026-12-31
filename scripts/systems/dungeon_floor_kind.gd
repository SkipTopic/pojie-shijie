class_name DungeonFloorKind
extends RefCounted
## 镜界楼层类型（v2.7）：normal / treasure / horde / elite / rare / boss
## 数据来源：data/mirror_floors.json 每层 `kind` 字段（只由层号决定，确定性生成）。
## 本类只提供纯函数（效果倍率 / 道具 / 商店折扣 / 文案 key / 颜色），不读文件、不依赖 GameState；
## 由 main 在对应结算点调用，UI/场景用 label_key/desc_key/color 显示。
##  - Boss 层 kind = "boss"，无额外效果；第 1–4 层固定 normal。
##  - horde：普通/精英战斗房多 1 只怪；清房镜币与经验 ×1.2。
##  - elite：本层必有精英房；精英房多 1 只怪；精英房镜币与经验 ×1.5。
##  - treasure：宝箱镜币与经验 ×1.5，并额外掉落 1 卷绷带。
##  - rare：商人 8 折；裂隙奖励 ×1.5；镜泉额外给 1 卷绷带。
##  - 额外刷怪与夜晚词条 quiet 的叠加顺序：main 先把 base + extra_monsters 传给
##    MirrorDungeonStage.monster_spawns(rid, count)，stage 再对普通战斗房 -1（精英房不减），
##    因此 horde + quiet 普通战斗房净变化为 0（base+1-1），不会互相冲突。

const KIND_NORMAL := "normal"
const KIND_TREASURE := "treasure"
const KIND_HORDE := "horde"
const KIND_ELITE := "elite"
const KIND_RARE := "rare"
const KIND_BOSS := "boss"

const KINDS := ["normal", "treasure", "horde", "elite", "rare", "boss"]
## 与 tools/gen_mirror_floors.py 的 FLOOR_KIND_WEIGHTS 一致（仅文档用途，数据由 JSON 提供）
const WEIGHTS := {"normal": 60, "treasure": 14, "horde": 14, "elite": 7, "rare": 5}
## 额外怪物叠加后的运行时单房上限（基础最多 5 只 + 1 = 6；main 可用作上限）
const MAX_RUNTIME_MONSTERS := 6

const HORDE_ROOM_TYPES := ["combat", "elite"]


static func normalize(kind: String) -> String:
	var k := str(kind).strip_edges().to_lower()
	if KINDS.has(k):
		return k
	return KIND_NORMAL


static func is_valid(kind: String) -> bool:
	return KINDS.has(str(kind).strip_edges().to_lower())


## 有实际效果/需要醒目标示的楼层类型（normal、boss 无额外效果）
static func is_special(kind: String) -> bool:
	var k := normalize(kind)
	return k != KIND_NORMAL and k != KIND_BOSS


## 名称 / 描述 / 进入 toast 的 i18n key（data/i18n 由 main 合并 tools/i18n_src/v27_dungeon_kind.json）
static func label_key(kind: String) -> String:
	return "dungeon.kind." + normalize(kind) + ".name"


static func desc_key(kind: String) -> String:
	return "dungeon.kind." + normalize(kind) + ".desc"


static func toast_key(kind: String) -> String:
	return "dungeon.kind." + normalize(kind) + ".toast"


## 楼层类型代表色（HUD / 3D 门牌 / 选层面板统一取色）
static func color(kind: String) -> Color:
	match normalize(kind):
		"treasure":
			return Color(1.0, 0.86, 0.45)
		"horde":
			return Color(1.0, 0.58, 0.42)
		"elite":
			return Color(1.0, 0.72, 0.36)
		"rare":
			return Color(0.86, 0.64, 1.0)
		"boss":
			return Color(1.0, 0.46, 0.46)
	return Color(0.72, 0.82, 0.94)


## 额外刷怪数：horde 的普通/精英战斗房 +1；elite 的精英房 +1；其余 0
static func extra_monsters(kind: String, room_type: String) -> int:
	var k := normalize(kind)
	var rt := str(room_type).strip_edges().to_lower()
	if k == KIND_HORDE and HORDE_ROOM_TYPES.has(rt):
		return 1
	if k == KIND_ELITE and rt == "elite":
		return 1
	return 0


## 运行时怪物 kind 列表（base 的副本 + 额外怪物；循环复用 base 中已有 kind，保持 >=2 种；
## 总数不超过 max_total，默认 MAX_RUNTIME_MONSTERS）。不改动 base 本身。
static func runtime_monster_list(kind: String, room_type: String, base: Array, max_total: int = MAX_RUNTIME_MONSTERS) -> Array:
	var out: Array = []
	for mv in base:
		out.append(str(mv))
	var extra := extra_monsters(kind, room_type)
	if extra <= 0 or out.is_empty():
		return out
	var base_n := out.size()
	var added := 0
	while added < extra and out.size() < max_total:
		out.append(str(base[added % base_n]))
		added += 1
	return out


## 清房镜币倍率：horde 普通/精英战斗房 ×1.2；elite 精英房 ×1.5；其余 1.0
static func coin_mult(kind: String, room_type: String) -> float:
	var k := normalize(kind)
	var rt := str(room_type).strip_edges().to_lower()
	if k == KIND_HORDE and HORDE_ROOM_TYPES.has(rt):
		return 1.2
	if k == KIND_ELITE and rt == "elite":
		return 1.5
	return 1.0


## 清房经验倍率（与清房镜币倍率一致）
static func xp_mult(kind: String, room_type: String) -> float:
	return coin_mult(kind, room_type)


## 宝箱镜币倍率：treasure ×1.5
static func chest_coin_mult(kind: String) -> float:
	return 1.5 if normalize(kind) == KIND_TREASURE else 1.0


## 宝箱经验倍率：treasure ×1.5
static func chest_xp_mult(kind: String) -> float:
	return 1.5 if normalize(kind) == KIND_TREASURE else 1.0


## 宝箱额外道具：treasure 额外给 {"bandage": 1}（基础绷带仍由 main 发放）
static func chest_extra_items(kind: String) -> Dictionary:
	if normalize(kind) == KIND_TREASURE:
		return {"bandage": 1}
	return {}


## 商店价格倍率：rare 0.8（8 折）；其余 1.0
static func shop_price_mult(kind: String) -> float:
	return 0.8 if normalize(kind) == KIND_RARE else 1.0


## 折后价：四舍五入取整，至少 1；基础价 <= 0 保持不变
static func discounted_price(base_price: int, kind: String) -> int:
	if base_price <= 0:
		return base_price
	var mult := shop_price_mult(kind)
	if is_equal_approx(mult, 1.0):
		return base_price
	return maxi(1, roundi(float(base_price) * mult))


## 返回把 shop_data 内每个商品价格乘上楼层折扣后的深拷贝（不修改传入数据）。
## 返回结构与 MerchantDB.build_shop / ShopPanel.open_merchant 完全一致：
##  - 条目已有 "price"：直接按它乘倍率并写回 "price"；
##  - 没有 "price"：用 price_lookup.call(entry) 取基础价（main 用 GameState item/weapon/armor def 的 price）；
##    基础价 <= 0 或回调无效时不写 price（ShopPanel 会退回 def 原价）。
## price_lookup：可选 Callable；不传/传 null 时只处理已有 price 的条目。
## ShopPanel._price_of(e) 优先读 e["price"]，显示与 _on_buy 实际扣款都会使用折后价。
static func apply_shop_discount(shop_data: Dictionary, kind: String, price_lookup: Variant = null) -> Dictionary:
	var out: Dictionary = shop_data.duplicate(true)
	var mult := shop_price_mult(kind)
	if is_equal_approx(mult, 1.0):
		return out
	var lookup: Callable = Callable()
	if price_lookup is Callable:
		lookup = price_lookup as Callable
	var cats_v: Variant = out.get("categories", [])
	if not (cats_v is Array):
		return out
	var cats: Array = cats_v
	for c_v in cats:
		if not (c_v is Dictionary):
			continue
		var entries_v: Variant = (c_v as Dictionary).get("entries", [])
		if not (entries_v is Array):
			continue
		var entries: Array = entries_v
		for e_v in entries:
			if not (e_v is Dictionary):
				continue
			var e: Dictionary = e_v
			var base := 0
			if e.has("price"):
				base = int(e.get("price", 0))
			elif lookup.is_valid():
				base = int(lookup.call(e))
			if base > 0:
				e["price"] = discounted_price(base, kind)
	return out


## 镜界裂隙「带走宝物」奖励倍率：rare ×1.5
static func rift_reward_mult(kind: String) -> float:
	return 1.5 if normalize(kind) == KIND_RARE else 1.0


## 镜泉额外奖励：rare 返回 {"items": {"bandage": 1}}；其余 {}（回满 HP 仍由 main 执行）
static func rest_bonus(kind: String) -> Dictionary:
	if normalize(kind) == KIND_RARE:
		return {"items": {"bandage": 1}}
	return {}


## rare 镜泉额外奖励提示 key；无额外奖励返回 ""（main 仅在非空时 toast）
static func rest_bonus_toast_key(kind: String) -> String:
	if normalize(kind) == KIND_RARE:
		return "dungeon.kind.rest_bonus_fmt"
	return ""
