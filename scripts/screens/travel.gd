extends Control
## ฉากโหลดระหว่างเดินทาง: ตัวเราเดินจากซ้ายไปขวา = แถบความคืบหน้า + ฉากหลังตามปลายทาง

const DUR := 4.2
const DESTS := {
	"hospital": {"label": "โรงพยาบาลศรีนครินทร์", "icon": "🏥"},
	"community": {"label": "ชุมชนบ้านโนนทัน หมู่ 3", "icon": "🏘"},
	"faculty": {"label": "คณะพยาบาลศาสตร์ มข.", "icon": "🎓"},
	"grill": {"label": "ร้านหมูกะทะหลังมอ", "icon": "🔥"},
	"market": {"label": "ตลาดกังไนท์", "icon": "🏮"},
	"home": {"label": "หอพัก", "icon": "🏠"},
	"cinema": {"label": "โรงหนังในห้าง", "icon": "🎬"},
	"park": {"label": "สวนสาธารณะริมบึง", "icon": "🌳"},
}
const TIPS := [
	"MMSE-Thai 2002 มี 11 ข้อ คะแนนเต็ม 30 — ต้องดูระดับการศึกษาของผู้ป่วยก่อนแปลผล",
	"ล้างมือ 7 ขั้นตอนก่อนและหลังสัมผัสผู้ป่วยทุกครั้ง",
	"แนะนำตัวและบอกวัตถุประสงค์ก่อนเริ่มประเมินเสมอ",
	"ผู้สูงอายุบางคนได้ยินไม่ชัด พูดช้า ๆ ชัด ๆ หันหน้าเข้าหาผู้ป่วย",
	"ข้อ 3 จำคำ 3 คำ: บอกให้ครบก่อน แล้วให้ผู้ป่วยทวนทันที",
	"พักผ่อนให้พอ กินข้าวให้ครบ — พยาบาลต้องดูแลตัวเองด้วยนะ",
	"เดินทางปลอดภัย ข้ามถนนตรงทางม้าลาย 🚸",
]

var to := "hospital"
var next := "outside"
var next_args := {}
var tod := "day"            # day · sunset · night
var bg: TextureRect
var walker: TextureRect
var track: Control
var fill: ColorRect
var pct: Label
var _t := 0.0
var _f := 0
var _ft := 0.0
var _done := false
var rail_ref: ColorRect
var flag_ref: Label


func setup(args: Dictionary) -> void:
	to = args.get("to", "hospital")
	next = args.get("next", "outside")
	next_args = args.get("args", {})
	tod = args.get("tod", "day")


func _ready() -> void:
	bg = TextureRect.new()
	bg.texture = Px.cached("travel_%s_%s" % [to, tod], func(): return _scene())
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.offset_right = 40
	add_child(bg)

	var top := UI.vbox(6)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 40
	add_child(top)
	var d: Dictionary = DESTS.get(to, DESTS.home)
	var head := UI.title("กำลังเดินทางไป %s %s" % [d.icon, d.label], 34, Color.WHITE, UI.INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(head)
	var tip := UI.frame("dialog", 12)
	tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tl := UI.label("💡 " + TIPS[randi() % TIPS.size()], 17, UI.INK_2, true)
	tip.add_child(tl)
	top.add_child(tip)

	track = Control.new()
	track.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	track.offset_top = -150
	track.offset_bottom = -30
	add_child(track)
	var rail := ColorRect.new()
	rail.color = Color(0.1, 0.12, 0.22, 0.55)
	track.add_child(rail)
	fill = ColorRect.new()
	fill.color = Color("ffd34d")
	track.add_child(fill)
	walker = TextureRect.new()
	walker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	walker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	walker.size = Vector2(Chars.W, Chars.H) * 2.6
	track.add_child(walker)
	var flag := UI.label(d.icon, 46)
	track.add_child(flag)
	pct = UI.title("0%", 22, Color.WHITE, UI.INK)
	track.add_child(pct)
	rail_ref = rail
	flag_ref = flag
	_frame_tex()


func _frame_tex() -> void:
	var f: int = [1, 0, 2, 0][_f % 4]
	walker.texture = Chars.frame(G.cur_look(), "side", f)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_ft += delta
	if _ft > 0.14:
		_ft = 0
		_f += 1
		_frame_tex()
		if _f % 2 == 1:
			S.play("step")
	var k := clampf(_t / DUR, 0, 1)
	var w := track.size.x
	rail_ref.position = Vector2(80, 96)
	rail_ref.size = Vector2(w - 160, 14)
	fill.position = rail_ref.position + Vector2(2, 2)
	flag_ref.position = Vector2(w - 84, 44)
	pct.position = Vector2(w * 0.5 - 30, 116)
	var x0 := 50.0
	var x1 := w - 150.0
	walker.position = Vector2(lerpf(x0, x1, k), 106 - walker.size.y + (2 if _f % 2 == 0 else 0))
	fill.size = Vector2(maxf(0, (w - 164) * k), 10)
	pct.text = "%d%%" % int(k * 100)
	bg.position.x = -k * 30
	if k >= 1.0:
		_done = true
		S.play("ok")
		G.goto(next, next_args)


# ============================================================
# ภาพฉากหลัง 320×180 ตามปลายทาง
# ============================================================
func _scene() -> Image:
	var img := Px.blank(340, 180)
	var sky_t := Color("8fcdf2")
	var sky_b := Color("e8f6ff")
	var far := Color("b9cde0")
	var ground := Color("8cc268")
	if tod == "sunset":
		sky_t = Color("f2906b"); sky_b = Color("ffe0a3"); far = Color("c58a8a"); ground = Color("9aa25e")
	elif tod == "night":
		sky_t = Color("141a38"); sky_b = Color("3a3f72"); far = Color("2a3058"); ground = Color("3a5a48")
	for y in 180:
		Px.r(img, 0, y, 340, 1, sky_t.lerp(sky_b, y / 140.0))
	if tod == "night":
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 40:
			Px.p(img, rng.randi_range(0, 339), rng.randi_range(0, 90), Color("fff3c4"))
		Px.ell(img, 270, 30, 9, 9, Color("fff3c4"))
	elif tod == "sunset":
		Px.ell(img, 250, 96, 18, 18, Color("ffd36b"))
	else:
		for c in [[50, 26, 20, 5], [200, 18, 26, 6], [300, 40, 16, 4]]:
			Px.ell(img, c[0], c[1], c[2], c[3], Color(1, 1, 1, 0.9))
	# เมืองไกล ๆ
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 9
	var x := 0
	while x < 340:
		var w := rng2.randi_range(14, 28)
		var h := rng2.randi_range(18, 44)
		Px.r(img, x, 118 - h, w, h + 10, far)
		if tod == "night":
			for wy in range(118 - h + 4, 116, 5):
				if (wy + x) % 3 != 0:
					Px.r(img, x + 4, wy, 2, 2, Color("ffd36b"))
		x += w + rng2.randi_range(2, 10)
	# จุดหมายด้านขวา
	match to:
		"hospital":
			Px.r(img, 236, 54, 90, 76, Color("f4f7fb") if tod == "day" else Color("e0d0c8") if tod == "sunset" else Color("4a5278"))
			for wy in range(62, 120, 10):
				for wx in range(242, 320, 12):
					Px.r(img, wx, wy, 7, 6, Color("8fc1e6") if tod != "night" else Color("ffd36b"))
			Px.r(img, 272, 40, 18, 18, Color("fbfbf7")); Px.r(img, 279, 43, 4, 12, Color("e0574f")); Px.r(img, 275, 47, 12, 4, Color("e0574f"))
		"community":
			for hx in [230, 280]:
				Px.r(img, hx, 96, 36, 24, Color("b88050"))
				for i in 14:
					Px.r(img, hx - 4 + i, 96 - i, 44 - i * 2, 1, Color("a5462e"))
				Px.r(img, hx + 6, 104, 8, 16, Color("6a4030"))
			for tx in [215, 268, 330]:
				Px.ell(img, tx, 98, 10, 14, Color("4f9a52")); Px.r(img, tx - 1, 108, 3, 12, Color("6a4a30"))
		"faculty":
			Px.r(img, 226, 58, 104, 64, Color("efe6d8") if tod == "day" else Color("d9b8a8"))
			Px.r(img, 226, 58, 104, 6, Color("8a6fc4"))
			for wy in range(70, 116, 10):
				for wx in range(232, 326, 11):
					Px.r(img, wx, wy, 7, 6, Color("9fc3e0"))
			Px.ell(img, 278, 48, 9, 9, Color("fbfbf7")); Px.ell(img, 278, 48, 6, 6, Color("a5462e"))
		"market":
			for i in 6:
				var sx := 210 + i * 22
				Px.r(img, sx, 100, 18, 20, Color("6a4a3a"))
				for k in 18:
					Px.r(img, sx + k, 94, 1, 6, Color("e0574f") if (k / 3) % 2 == 0 else Color("fbfbf7"))
			for i in 16:
				Px.ell(img, 205 + i * 9, 86 + (i % 2) * 2, 1.6, 1.6, Color("ffd36b"))
		"grill":
			Px.r(img, 240, 84, 80, 36, Color("c9765a"))
			Px.r(img, 236, 78, 88, 8, Color("e0574f"))
			for i in 5:
				Px.ell(img, 252 + i * 14, 106, 5, 3, Color("4a4a55"))
			for i in 3:
				Px.ell(img, 260 + i * 20, 70 - i * 3, 4, 3, Color(1, 1, 1, 0.5))
		"cinema":
			Px.r(img, 222, 56, 110, 64, Color("e8e2f0") if tod == "day" else Color("c8b8c8"))
			Px.r(img, 222, 56, 110, 10, Color("3a2a5a"))
			Px.r(img, 250, 46, 54, 14, Color("e0453a")); Px.r(img, 254, 50, 46, 6, Color("ffd36b"))
			for wx in range(230, 326, 16):
				Px.r(img, wx, 76, 10, 14, Color("8fc1e6"))
			Px.r(img, 266, 98, 22, 22, Color("4a5278"))
		"park":
			Px.ell(img, 278, 112, 56, 10, Color("6ab0e0")); Px.ell(img, 278, 112, 50, 7, Color("8ad0f5"))
			for i in 5:
				Px.ell(img, 226 + i * 26, 92 - (i % 2) * 6, 11, 13, Color("4f9e62")); Px.r(img, 225 + i * 26, 100, 3, 12, Color("7a5236"))
			Px.ell(img, 300, 112, 2.5, 1.5, Color("fbfbf7"))
		"home":
			Px.r(img, 240, 50, 70, 70, Color("f2e8d8") if tod != "night" else Color("5a5878"))
			for wy in range(58, 116, 12):
				for wx in range(246, 304, 14):
					Px.r(img, wx, wy, 8, 8, Color("ffd36b") if tod == "night" else Color("9fc3e0"))
	# ต้นไม้ แนวหญ้า ถนน
	for i in 22:
		Px.ell(img, i * 16 + 4, 120, 11, 8, ground.darkened(0.12))
	Px.r(img, 0, 120, 340, 60, ground)
	Px.r(img, 0, 128, 340, 52, Color("d9cdb8") if tod == "day" else Color("b9a890") if tod == "sunset" else Color("4a4a5a"))
	Px.r(img, 0, 128, 340, 1, Color("bfae94"))
	for i in 17:
		Px.r(img, i * 20, 128, 1, 52, Color(0, 0, 0, 0.06))
	return img
