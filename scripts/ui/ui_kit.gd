class_name UiKit
extends RefCounted
## UI 小工具：统一面板/按钮/标签的像素风样式（配合 Loc.font() 做多语言字体）

const C_BG := Color(0.04, 0.055, 0.10, 0.97)
const C_BORDER := Color(0.55, 0.68, 0.92, 0.95)
const C_BTN := Color(0.10, 0.14, 0.24, 0.96)
const C_BTN_HOVER := Color(0.20, 0.30, 0.50, 0.98)
const C_TEXT := Color(0.93, 0.95, 1.0)
const C_DIM := Color(0.66, 0.74, 0.9)
const C_GOLD := Color(1.0, 0.9, 0.62)


static func panel_style(bg: Color = C_BG, border: Color = C_BORDER, radius: int = 12, bw: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb


static func button_style(active := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.34, 0.56, 0.98) if active else C_BTN
	sb.border_color = Color(0.95, 0.86, 0.55, 0.95) if active else Color(0.60, 0.74, 0.98, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	return sb


static func style_button(b: Button, fsize: int = 24, active := false) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Loc.font())
	b.add_theme_font_size_override("font_size", fsize)
	var sb := button_style(active)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.24, 0.36, 0.58, 0.98) if not active else Color(0.28, 0.42, 0.66, 0.98)
	sbh.content_margin_left = 14
	sbh.content_margin_right = 14
	sbh.content_margin_top = 4
	sbh.content_margin_bottom = 4
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.7))
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.65))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.7))


static func make_button(parent: Control, text: String, pos: Vector2, sz: Vector2, fsize: int = 24, active := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	style_button(b, fsize, active)
	parent.add_child(b)
	return b


static func make_label(parent: Control, text: String, pos: Vector2, fsize: int, color: Color = C_TEXT, width := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT, height := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	if width > 0.0:
		l.size = Vector2(width, height if height > 0.0 else fsize + 12.0)
	l.horizontal_alignment = align
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## 自动换行的多行标签（先开 autowrap 再设文本与宽度，避免单行最小宽度把 size 撑大导致不换行/溢出）
static func make_wrap_label(parent: Control, text: String, pos: Vector2, fsize: int, color: Color = C_TEXT, width := 300.0, height := 80.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Loc.font())
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = pos
	l.custom_minimum_size = Vector2(width, height)
	parent.add_child(l)
	l.text = text
	l.size = Vector2(width, height)
	return l


static func make_panel(parent: Control, pos: Vector2, sz: Vector2, bg: Color = C_BG, border: Color = C_BORDER) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	p.add_theme_stylebox_override("panel", panel_style(bg, border))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(p)
	return p


## 画一个 12x12 像素图标（图案字符串 '#'=亮，'.'=透明），返回 ImageTexture（最近邻放大）
static func make_pixel_icon(pattern: Array, color: Color = Color(1, 1, 1)) -> ImageTexture:
	var h := pattern.size()
	var w := 0
	for row in pattern:
		w = maxi(w, str(row).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row := str(pattern[y])
		for x in row.length():
			if row[x] == "#":
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)


const ICON_GEAR := [
	".....####.....",
	"...########...",
	"..##.####.##..",
	"..#..####..#..",
	"###..####..###",
	"##############",
	"##############",
	"###..####..###",
	"..#..####..#..",
	"..##.####.##..",
	"...########...",
	".....####.....",
]
const ICON_BAG := [
	"....####....",
	"...#....#...",
	"...#....#...",
	"..########..",
	"..#......#..",
	"..#..##..#..",
	"..#......#..",
	"..#......#..",
	"..#......#..",
	"..#......#..",
	"..########..",
	"............",
]
const ICON_PERSON := [
	"....####....",
	"...######...",
	"...######...",
	"....####....",
	"............",
	"..########..",
	".##########.",
	".##########.",
	".##########.",
	"..########..",
	"..##....##..",
	"..##....##..",
]

# ---- 道具 / 武器像素图标（14×14，'#' 着色）----
const ICON_ITEM_BANDAGE := [
	"......##......",
	"......##......",
	"......##......",
	"......##......",
	"..##########..",
	"..##########..",
	"..##########..",
	"..##########..",
	"..##########..",
	"......##......",
	"......##......",
	"......##......",
	"......##......",
	"..............",
]
const ICON_ITEM_ORB := [
	"....######....",
	"..##......##..",
	"..#........#..",
	".#..........#.",
	".#..........#.",
	"#............#",
	"#............#",
	"#............#",
	"#............#",
	".#..........#.",
	".#..........#.",
	"..#........#..",
	"..##......##..",
	"....######....",
]
const ICON_ITEM_SHARD := [
	"......##......",
	".....####.....",
	"....##..##....",
	"....##..##....",
	"...##....##...",
	"...##....##...",
	"..##......##..",
	"..##......##..",
	".##........##.",
	".##........##.",
	"###........###",
	".############.",
	"..##########..",
	"....######....",
]
const ICON_ITEM_COFFEE := [
	"..............",
	"..##......##..",
	"...##....##...",
	"....#....#....",
	"..............",
	".############.",
	".#..........#.",
	".#..........#.",
	".#..........#.",
	"..#........#..",
	"..#........#..",
	"...########...",
	"..##########..",
	"..............",
]
const ICON_WEAPON_BLADE := [
	"............##",
	"...........###",
	"..........###.",
	".........###..",
	"........###...",
	".......###....",
	"......###.....",
	".....###......",
	"....###.......",
	"...###........",
	"..###.........",
	".####.........",
	".###..........",
	"..............",
]
const ICON_WEAPON_PISTOL := [
	"..............",
	"..............",
	".##########...",
	".###########..",
	".#########....",
	".###..........",
	".###..........",
	".###..........",
	"..##..........",
	"..##..........",
	"..##..........",
	"..............",
	"..............",
	"..............",
]
## v2.4 收藏册：拍立得照片（白框 + 灰画面 + 右上小太阳 + 左下远山）与小熊（圆耳 + 脸 + 鼻嘴镂空）
const ICON_ITEM_PHOTO := [
	"..............",
	".############.",
	".#..........#.",
	".#......##..#.",
	".#......##..#.",
	".#..........#.",
	".#...#......#.",
	".#..###.....#.",
	".#..###.....#.",
	".#..###.....#.",
	".############.",
	".############.",
	"..............",
	"..............",
]
const ICON_ITEM_BEAR := [
	"..............",
	"..###....###..",
	".#####..#####.",
	".#####..#####.",
	"..##########..",
	".############.",
	".##..####..##.",
	".##..####..##.",
	".############.",
	".#####..#####.",
	".#####..#####.",
	".####.##.####.",
	"..##########..",
	"..............",
]
const ICON_ITEM_MAP := {
	"bandage": ICON_ITEM_BANDAGE,
	"orb": ICON_ITEM_ORB,
	"shard": ICON_ITEM_SHARD,
	"coffee": ICON_ITEM_COFFEE,
	"blade": ICON_WEAPON_BLADE,
	"pistol": ICON_WEAPON_PISTOL,
	"photo": ICON_ITEM_PHOTO,
	"bear": ICON_ITEM_BEAR,
}


## 道具 / 武器图标贴图（按 items.json 的 icon 字段或武器 type）
static func item_icon_texture(icon_id: String, color: Color = Color(0.82, 0.9, 1.0)) -> ImageTexture:
	var pat: Array = ICON_ITEM_MAP.get(icon_id, ICON_ITEM_SHARD)
	return make_pixel_icon(pat, color)
