class_name Hud
extends Control
## แถบข้อมูลบนจอ: เควส (ซ้ายบน) · วัน/เวลา/พลังใจ (ขวาบน) · ปุ่มควบคุม (ซ้ายล่าง)

var quest_panel: PanelContainer
var quest_title: Label
var quest_sub: Label
var quest_list: VBoxContainer
var day_label: Label
var time_label: Label
var mood_label: Label
var mood_bar: ProgressBar
var hint: Label
var coin_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel = UI.frame("paper", 14)
	quest_panel.position = Vector2(16, 14)
	quest_panel.custom_minimum_size.x = 300
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_panel)
	var v := UI.vbox(2)
	quest_panel.add_child(v)
	quest_title = UI.head("📋 เควสวันนี้", 18, UI.PAPER_INK)
	v.add_child(quest_title)
	quest_sub = UI.label("", 14, UI.MUTED, true)
	v.add_child(quest_sub)
	quest_list = UI.vbox(0)
	v.add_child(quest_list)

	var right := UI.frame("dialog", 12)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -16
	right.offset_top = 14
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right)
	var rv := UI.vbox(2)
	right.add_child(rv)
	day_label = UI.label("", 14, UI.MUTED, true)
	rv.add_child(day_label)
	time_label = UI.head("", 30, UI.INK)
	rv.add_child(time_label)
	var mh := UI.hbox(6)
	mh.add_child(UI.label("พลังใจ", 13, UI.INK_2, true))
	mood_bar = ProgressBar.new()
	mood_bar.custom_minimum_size = Vector2(110, 12)
	mood_bar.show_percentage = false
	mood_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("dfe6ee")
	bg.border_color = UI.INK
	bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color("ff6b8a")
	mood_bar.add_theme_stylebox_override("background", bg)
	mood_bar.add_theme_stylebox_override("fill", fg)
	mh.add_child(mood_bar)
	mood_label = UI.label("", 13, UI.INK_2, true)
	mh.add_child(mood_label)
	rv.add_child(mh)
	coin_label = UI.label("", 15, Color("a8740c"), true)
	rv.add_child(coin_label)

	hint = UI.label("WASD / ลูกศร = เดิน   ·   คลิก = เดินไป / ใช้ของ   ·   E = ใช้ของที่อยู่ใกล้", 14, Color.WHITE, true)
	hint.add_theme_constant_override("outline_size", 5)
	hint.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.2, 0.85))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 18
	hint.offset_top = -34
	add_child(hint)
	G.changed.connect(refresh)
	Prof.coins_changed.connect(refresh)
	refresh()



## คำใบ้ปุ่มโชว์เฉพาะตอนเดินได้ (ไม่โผล่หลังกล่องบทสนทนา) · จอสัมผัสใช้มุมนี้เป็นจอย จึงไม่โชว์
func _process(_d: float) -> void:
	var cur = G.main.current if G.main else null
	hint.visible = not Touch.active and (cur == null or not cur.has_method("can_move") or cur.can_move())


func refresh() -> void:
	day_label.text = "วัน%s · วันที่ %d" % [G.weekday(), G.day]
	time_label.text = "🕖 " + G.clock()
	mood_bar.value = G.mood
	mood_label.text = str(G.mood)
	coin_label.text = "🪙 %d เหรียญ" % Prof.coins()


## รายการเป้าหมาย: [[ข้อความ, เสร็จแล้วไหม], ...]
func set_quest(title: String, sub: String, objs: Array) -> void:
	quest_title.text = title
	quest_sub.text = sub
	quest_sub.visible = sub != ""
	UI.clear(quest_list)
	var first_open := true
	for o in objs:
		var done: bool = o[1]
		var mark := "✔" if done else ("▶" if first_open else "○")
		if not done:
			first_open = false
		var l := UI.label("%s  %s" % [mark, o[0]], 15, UI.OK if done else (UI.INK if mark == "▶" else UI.MUTED), mark == "▶")
		quest_list.add_child(l)
	quest_panel.reset_size()
