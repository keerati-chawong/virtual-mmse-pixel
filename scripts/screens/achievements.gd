class_name Achievements
extends Control
## หน้ารวม Achievement (เปิดจากหน้าแรก) + การ์ดเด้งตอนปลดล็อก (Achievements.card())
## รูปของแต่ละอัน: res://assets/achievements/<id>.png (ทีมวาดเอง) — ถ้ายังไม่มี เกมวาดเหรียญตราชั่วคราวให้

signal closed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.modal(self)
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.6)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var p := UI.frame("panel", 22)
	p.custom_minimum_size.x = 1020
	cc.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	var got := 0
	for a in Prof.ACH:
		if Prof.has_ach(a.id):
			got += 1
	v.add_child(UI.heading("🏆 Achievement  %d / %d" % [got, Prof.ACH.size()], 28))
	v.add_child(UI.label("🪙 เหรียญตอนนี้: %d   ·   รางวัลเป็นเหรียญหรือเสื้อผ้า ใช้ซื้อของในตู้เสื้อผ้าได้" % Prof.coins(), 17, UI.INK_2, true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for a in Prof.ACH:
		grid.add_child(_row(a))
	var foot := UI.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(UI.btn("ปิด", func(): closed.emit(); queue_free(), "primary", 18))
	v.add_child(foot)
	S.play("open")


func _row(a: Dictionary) -> Control:
	var on := Prof.has_ach(a.id)
	var f := UI.frame("paper" if on else "slot", 10)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(12)
	f.add_child(h)
	var img := UI.pix(Prof.ach_image(a.id), 1.0)
	img.custom_minimum_size = Vector2(84, 84)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not on:
		img.modulate = Color(1, 1, 1, 0.55)
	h.add_child(img)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label(("%s %s" % [a.icon, a.t]) if on else "🔒 " + a.t, 18, UI.INK if on else UI.MUTED, true))
	t.add_child(UI.wrap(UI.label(a.desc, 15, UI.INK_2)))
	t.add_child(UI.label("รางวัล: " + Prof.reward_text(a) + ("  ✔ ได้แล้ว" if on else ""), 15, UI.OK if on else Color("a8740c"), true))
	h.add_child(t)
	return f


## การ์ดเด้งกลางจอเมื่อปลดล็อก (ใส่ไว้ใน parent แล้วหายเอง หรือคลิกปิด)
static func card(parent: Control, a: Dictionary) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(root)
	var p := UI.frame("panel", 18)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 10
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(p)
	var h := UI.hbox(16)
	p.add_child(h)
	var img := UI.pix(Prof.ach_image(a.id), 1.0)
	img.custom_minimum_size = Vector2(104, 104)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(img)
	var v := UI.vbox(4)
	v.custom_minimum_size.x = 420
	v.add_child(UI.label("🏆 ปลดล็อก Achievement!", 17, Color("a8740c"), true))
	v.add_child(UI.head("%s %s" % [a.icon, a.t], 25, UI.INK))
	v.add_child(UI.wrap(UI.label(a.desc, 17, UI.INK_2)))
	v.add_child(UI.label("รางวัล: " + Prof.reward_text(a), 18, UI.OK, true))
	h.add_child(v)
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			root.queue_free())
	p.pivot_offset = Vector2(280, 70)
	p.scale = Vector2(0.6, 0.6)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(root.queue_free)
	S.play("cheer")
	return root
