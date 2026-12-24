extends Control
## หน้าแรก: ชื่อเกม + ตัวละคร 3 คน (เรา เอย น้ำหนาว) + เริ่มเล่น

var chars: Array = []
var foot: Label
var logo: Control
var t1: Label
var t2: Label
var badge: Control
var stage: HBoxContainer
var small_btns: HBoxContainer
var _t := 0.0
var _f := 0


func _ready() -> void:
	var sky := TextureRect.new()
	sky.texture = Px.cached("title_sky", func(): return _sky())
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sky)

	var v := UI.vbox(10)
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = 22
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	logo = UI.pix(Px.logo_pixel(40), 2.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	t1 = UI.title("Virtual MMSE", 64, Color.WHITE, UI.BRAND)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t1)
	t2 = UI.title("วันหนึ่งของนักศึกษาพยาบาล", 34, UI.GOLD, UI.INK)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	badge = UI.chip("DEMO 2.5D · คณะพยาบาลศาสตร์ มหาวิทยาลัยขอนแก่น", UI.BRAND_SOFT, UI.BRAND, 15)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(badge)

	stage = HBoxContainer.new()
	stage.add_theme_constant_override("separation", 40)
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stage.grow_vertical = Control.GROW_DIRECTION_BOTH
	stage.offset_top = 70
	add_child(stage)
	for pair in [[Chars.aoey(), "เอย"], [G.look, "ฉัน"], [Chars.namnao(), "น้ำหนาว"]]:
		var col := UI.vbox(4)
		var r := UI.pix(Chars.frame(pair[0], "down", 0), 5.0 if pair[1] == "ฉัน" else 4.0)
		r.size_flags_vertical = Control.SIZE_SHRINK_END
		col.add_child(r)
		var n := UI.title(pair[1], 20, Color.WHITE, UI.INK)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(n)
		col.alignment = BoxContainer.ALIGNMENT_END
		stage.add_child(col)
		chars.append([r, pair[0]])

	var menu := UI.vbox(10)
	menu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.offset_bottom = -22
	menu.custom_minimum_size.x = 360
	add_child(menu)
	var start_txt := "▶ เริ่มเล่น" if G.day == 1 else "▶ เล่นต่อ (วันที่ %d)" % G.day
	var start_btn := UI.btn(start_txt, _start, "primary", 24)
	menu.add_child(start_btn)
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if G.day > 1:
		row.add_child(UI.btn("เริ่มใหม่ตั้งแต่วันแรก", func():
			G.reset_all()
			G.goto("title"), "", 14))
	var snd := UI.btn("🔊 เสียง: เปิด" if S.enabled else "🔇 เสียง: ปิด", Callable(), "", 14)
	snd.pressed.connect(func():
		S.enabled = not S.enabled
		snd.text = "🔊 เสียง: เปิด" if S.enabled else "🔇 เสียง: ปิด")
	row.add_child(snd)
	row.add_child(UI.btn("🏆 Achievement", func(): add_child(Achievements.new()), "", 14))
	if OS.has_feature("web"):
		row.add_child(UI.btn("เล่นเดโมเวอร์ชันเก่า", func(): OS.shell_open("legacy/index.html"), "", 14))
	menu.add_child(row)
	small_btns = row
	foot = UI.label("", 14, Color.WHITE, true)
	_set_foot()
	Touch.changed.connect(_set_foot)
	resized.connect(_layout)
	_layout()
	foot.add_theme_constant_override("outline_size", 4)
	foot.add_theme_color_override("font_outline_color", UI.INK)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(foot)
	_account_bar()
	if Acc.resuming:   # ดึงความคืบหน้าล่าสุดเสร็จแล้ววาดหน้านี้ใหม่
		start_btn.disabled = true
		start_btn.text = "กำลังโหลดความคืบหน้า…"
		Acc.changed.connect(func(): G.main.go("title", {}, 0.1), CONNECT_ONE_SHOT)
	if Acc.needs_login():
		_open_login()


## จอเตี้ย (โทรศัพท์): ซ่อนโลโก้/ป้าย ย่อชื่อเกม ขยายปุ่มเล็กให้กดง่าย
func _layout() -> void:
	var sm := Touch.short()
	logo.visible = not sm
	badge.visible = not sm
	t1.add_theme_font_size_override("font_size", 50 if sm else 64)
	t2.add_theme_font_size_override("font_size", 28 if sm else 34)
	stage.offset_top = -28 if sm else 70
	stage.offset_bottom = stage.offset_top
	stage.pivot_offset_ratio = Vector2(0.5, 0.5)
	stage.scale = Vector2.ONE * (0.84 if sm else 1.0)
	for b in small_btns.get_children():
		b.add_theme_font_size_override("font_size", 18 if sm else 14)


func _set_foot() -> void:
	foot.text = Touch.t("WASD เดิน · คลิกเมาส์ที่สิ่งของ · E ใช้งาน", "ลากจอยซ้ายล่าง = เดิน · แตะพื้นหรือสิ่งของ = เดินไป · ปุ่ม “ใช้” ขวาล่าง = ใช้ของใกล้ตัว")
	if Touch.needs_home_screen_tip():
		foot.text += "\niPhone เล่นเต็มจอ: กดปุ่มแชร์ใน Safari แล้วเลือก “เพิ่มไปยังหน้าจอโฮม”"


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.5:
		_t = 0
		_f += 1
		for i in chars.size():
			var c = chars[i]
			c[0].texture = Chars.frame(c[1], "down", 0)
			c[0].position.y = -2 if (_f + i) % 2 == 0 else 0


func _start() -> void:
	G.start_day(false)
	G.goto("dorm", {"mode": "morning"})


func _sky() -> Image:
	var img := Px.blank(320, 180)
	for y in 180:
		Px.r(img, 0, y, 320, 1, Color("8fcdf2").lerp(Color("ffe3c4"), y / 180.0))
	for c in [[60, 30, 22, 6], [230, 22, 30, 7], [150, 50, 18, 5], [290, 60, 16, 4]]:
		Px.ell(img, c[0], c[1], c[2], c[3], Color(1, 1, 1, 0.9))
		Px.ell(img, c[0] + 8, c[1] - 3, c[2] * 0.6, c[3], Color(1, 1, 1, 0.95))
	# ตึกเมืองขอนแก่นไกล ๆ
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var x := 0
	while x < 320:
		var w := rng.randi_range(14, 30)
		var h := rng.randi_range(20, 60)
		Px.r(img, x, 150 - h, w, h + 30, Color("b9cde0"))
		for wy in range(150 - h + 4, 148, 6):
			for wx in range(x + 3, x + w - 3, 5):
				Px.r(img, wx, wy, 2, 3, Color("d9e6f2"))
		x += w + rng.randi_range(2, 8)
	# ต้นไม้ + พื้นหญ้า
	for i in 20:
		Px.ell(img, i * 17 + 5, 150, 12, 9, Color("7bb85e"))
	Px.r(img, 0, 150, 320, 30, Color("8cc268"))
	Px.r(img, 0, 158, 320, 22, Color("d9cdb8"))
	Px.r(img, 0, 158, 320, 1, Color("bfae94"))
	return img


# ---------- บัญชีผู้เล่น (ล็อกอินเก็บลง Google Sheet · scripts/account.gd) ----------
func _account_bar() -> void:
	var bar := UI.hbox(8)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.offset_left = 16
	bar.offset_top = 16
	add_child(bar)
	var who := "🎓 " + Acc.display_name()
	if Acc.mode == "local":
		who += " (ทดลอง)"
	bar.add_child(UI.chip(who, Color.WHITE, UI.INK, 16))
	if Acc.logged_in():
		var out := UI.btn("ออกจากระบบ", Callable(), "", 14)
		out.pressed.connect(func():
			out.disabled = true
			out.text = "กำลังบันทึก…"
			await Acc.logout()
			G.goto("title"))
		bar.add_child(out)
	elif not Acc.test_mode:
		bar.add_child(UI.btn("เข้าสู่ระบบ", _open_login, "primary", 14))


func _open_login() -> void:
	var lp := LoginPanel.new()
	lp.done.connect(func(): G.goto("title"))
	add_child(lp)
