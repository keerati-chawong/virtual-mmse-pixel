extends Control
## หน้าแรก: ชื่อเกม + ตัวละคร 3 คน (เรา เอย น้ำหนาว) ยืนหน้าคณะ (scripts/world/backdrop.gd) + เริ่มเล่น

var stage: Backdrop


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
	var logo := UI.pix(Px.logo_pixel(40), 2.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	var t1 := UI.title("Virtual MMSE", 64, Color.WHITE, UI.BRAND)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t1)
	var t2 := UI.title("วันหนึ่งของนักศึกษาพยาบาล", 34, UI.GOLD, UI.INK)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	var badge := UI.chip("DEMO 2.5D · คณะพยาบาลศาสตร์ มหาวิทยาลัยขอนแก่น", UI.BRAND_SOFT, UI.BRAND, 15)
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
	menu.add_child(UI.btn(start_txt, _start, "primary", 24))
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
	var foot := UI.label("WASD เดิน · คลิกเมาส์ที่สิ่งของ · E ใช้งาน", 14, Color.WHITE, true)
	foot.add_theme_constant_override("outline_size", 4)
	foot.add_theme_color_override("font_outline_color", UI.INK)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(foot)


func _start() -> void:
	G.start_day(false)
	G.goto("dorm", {"mode": "morning"})
