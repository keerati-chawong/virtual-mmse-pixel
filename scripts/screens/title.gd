extends Control
## หน้าแรก: ชื่อเกม + ตัวละคร 3 คน (เรา เอย น้ำหนาว) ยืนหน้าคณะ (scripts/world/backdrop.gd) + เริ่มเล่น

var stage: Backdrop
var foot: Label
var logo: Control
var t1: Label
var t2: Label
var badge: Control
var small_btns: HBoxContainer


func _ready() -> void:
	stage = Backdrop.new()
	stage.to = "title"
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	stage.title_people([[Chars.aoey(), "เอย"], [G.look, "ฉัน"], [Chars.namnao(), "น้ำหนาว"]])

	var v := UI.vbox(4)
	v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_top = 14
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
	if Acc.needs_login() and not Acc.resuming:
		_open_login()


## จอเตี้ย (โทรศัพท์): ซ่อนโลโก้/ป้าย ย่อชื่อเกม ขยายปุ่มเล็กให้กดง่าย
func _layout() -> void:
	var sm := Touch.short()
	logo.visible = not sm
	badge.visible = not sm
	stage.cam_y = 0.35 if sm else 1.15   # จอเตี้ย: เงยฉากขึ้น ปุ่มจะได้ไม่บังตัวละคร
	stage.set_progress(0.0)
	t1.add_theme_font_size_override("font_size", 50 if sm else 64)
	t2.add_theme_font_size_override("font_size", 28 if sm else 34)
	for b in small_btns.get_children():
		b.add_theme_font_size_override("font_size", 18 if sm else 14)


func _set_foot() -> void:
	foot.text = Touch.t("WASD เดิน · คลิกเมาส์ที่สิ่งของ · E ใช้งาน", "ลากจอยซ้ายล่าง = เดิน · แตะพื้นหรือสิ่งของ = เดินไป · ปุ่ม “ใช้” ขวาล่าง = ใช้ของใกล้ตัว")
	if Touch.needs_home_screen_tip():
		foot.text += "\niPhone เล่นเต็มจอ: กดปุ่มแชร์ใน Safari แล้วเลือก “เพิ่มไปยังหน้าจอโฮม”"


func _start() -> void:
	G.start_day(false)
	G.goto("dorm", {"mode": "morning"})


# ---------- บัญชีผู้เล่น (ล็อกอินเก็บลง Google Sheet · scripts/account.gd) ----------
func _account_bar() -> void:
	var bar := UI.hbox(8)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.offset_left = 16
	bar.offset_top = 16
	add_child(bar)
	var who := "🎓 " + Acc.display_name()
	if Acc.mode == "local":
		who += " (เฉพาะเครื่องนี้)"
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
