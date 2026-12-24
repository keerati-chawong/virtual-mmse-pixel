class_name GameConsole
extends Control
## เครื่องเกมพกพากลางจอ (ตัวเครื่อง pixel art) — ใส่มินิเกมลงใน screen (640×400)

const K := 4
const SCREEN := Vector2(640, 400)
var screen: Control


func _init() -> void:
	custom_minimum_size = Vector2(232, 116) * K
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var body := TextureRect.new()
	body.texture = Px.cached("console", _draw_body)
	body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.stretch_mode = TextureRect.STRETCH_SCALE
	body.size = size
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	screen = Control.new()
	screen.clip_contents = true
	screen.size = SCREEN
	screen.position = (size - SCREEN) * 0.5
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	resized.connect(_center)
	get_parent_control().resized.connect(_center)
	_center()


func _center() -> void:
	position = (get_parent_control().size - size) * 0.5 + Vector2(0, 14)


static func _draw_body() -> Image:
	var img := Px.blank(232, 116)
	var a := Color("b7a4ea")
	var b := Color("b7a4ea")
	for y in 116:
		var cut := int(maxf(0.0, 12.0 - y) * 0.8 + maxf(0.0, y - 103.0) * 0.8)
		cut = int(cut * cut / 9.0)
		Px.r(img, cut, y, 35 - cut, 1, a.darkened(0.12) if y > 96 else a)
		Px.r(img, 197, y, 35 - cut, 1, b.darkened(0.12) if y > 96 else b)
	Px.r(img, 6, 6, 24, 1, a.lightened(0.45)); Px.r(img, 200, 6, 24, 1, b.lightened(0.45))
	Px.r(img, 33, 2, 166, 112, Color("2a2d48"))
	Px.r(img, 33, 2, 166, 1, Color("5a5f8a"))
	Px.r(img, 34, 6, 164, 104, Color("141628"))
	# ปุ่มทิศ + ปุ่มกด
	var d := Color("2a2d48")
	Px.r(img, 13, 34, 6, 18, d); Px.r(img, 7, 40, 18, 6, d); Px.r(img, 14, 35, 4, 1, Color("5a5f8a"))
	Px.ell(img, 16, 76, 7, 7, d); Px.ell(img, 16, 75, 5, 5, Color("4a4f78"))
	for p in [[215, 34, "ffd34d"], [207, 42, "5fe08a"], [223, 42, "ff6b6b"], [215, 50, "ffffff"]]:
		Px.ell(img, p[0], p[1], 4, 4, d); Px.ell(img, p[0], p[1] - 0.6, 3, 3, Color(p[2]))
	Px.ell(img, 215, 76, 7, 7, d); Px.ell(img, 215, 75, 5, 5, Color("4a4f78"))
	return Px.outline(img, UI.INK)
