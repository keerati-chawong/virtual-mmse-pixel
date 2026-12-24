class_name Dialog
extends Control
## กล่องบทสนทนาแบบเกม RPG: รูปผู้พูด · ป้ายชื่อ · พิมพ์ทีละตัว · ตัวเลือก
## ใช้: await dlg.say("เอย", "สวัสดี", Chars.aoey()) · var i: int = await dlg.choose(...)

signal _advance
signal _picked(i: int)

var box: PanelContainer
var face: TextureRect
var face_frame: PanelContainer
var name_tag: PanelContainer
var name_label: Label
var text: RichTextLabel
var choices: GridContainer
var arrow: Label
var _typing := false
var _tw: Tween
var _waiting_choice := false
var closed_ms := -10000      # เวลาที่ปิดกล่องล่าสุด (กันกดปุ่มรัวแล้วไปใช้ของในฉากต่อ)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	box = UI.frame("dialog", 18)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(box)
	var h := UI.hbox(16)
	box.add_child(h)
	face_frame = UI.frame("slot", 4)
	face_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face = TextureRect.new()
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(124, 156)
	face_frame.add_child(face)
	h.add_child(face_frame)
	var v := UI.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	name_tag = UI.frame("btn", 8)
	name_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_label = UI.label("", 22, Color.WHITE, true)
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.add_theme_color_override("font_outline_color", UI.INK)
	name_tag.add_child(name_label)
	v.add_child(name_tag)
	text = UI.rich("", 26, UI.DIALOG_TEXT)
	text.custom_minimum_size = Vector2(600, 84)
	v.add_child(text)
	choices = GridContainer.new()
	choices.add_theme_constant_override("h_separation", 10)
	choices.add_theme_constant_override("v_separation", 8)
	v.add_child(choices)
	arrow = UI.label("▼", 16, UI.BRAND, true)
	arrow.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(arrow)
	var tw := arrow.create_tween().set_loops()
	tw.tween_property(arrow, "modulate:a", 0.2, 0.45)
	tw.tween_property(arrow, "modulate:a", 1.0, 0.45)
	box.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_click())
	# คลิก/แตะโดนตัวหนังสือ รูป หรือป้ายชื่อ ต้องนับเป็นแตะกล่องด้วย
	for c in [text, face_frame, face, name_tag, arrow]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.resized.connect(_stick_bottom)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if box == null:
		return
	# ถ้ายังไม่รู้ขนาดตัวเอง (เพิ่งสร้าง) ใช้ขนาดหน้าจอแทน กันกล่องไปอยู่นอกจอ
	var area := size if size.x > 100 and size.y > 100 else get_viewport_rect().size
	var w := minf(area.x - 40, 1180)
	box.custom_minimum_size.x = w
	# ล็อกความกว้างข้อความไว้ กันตัดบรรทัดแคบ ๆ จนกล่องสูงเกินจอ
	text.custom_minimum_size.y = 40 if _waiting_choice else (54 if Touch.short() else 84)
	text.custom_minimum_size.x = maxf(240.0, w - (200.0 if face_frame.visible else 50.0))
	choices.custom_minimum_size.x = text.custom_minimum_size.x
	box.reset_size()
	_stick_bottom()
	if box.size.y > area.y * 0.6:
		_relayout_again.call_deferred()
	# ขนาดข้อความ/ปุ่มตัวเลือกจะคำนวณเสร็จในเฟรมถัดไป → จัดซ้ำอีกครั้ง กันกล่องสูงค้าง
	if is_inside_tree() and not get_tree().process_frame.is_connected(_relayout_again):
		get_tree().process_frame.connect(_relayout_again, CONNECT_ONE_SHOT)


func _relayout_again() -> void:
	box.reset_size()
	_stick_bottom()


## ชิดขอบล่างเสมอ — ถ้าตัวเลือกเยอะจนสูงเกินจอ (โทรศัพท์) ย่อทั้งกล่องให้พอดี
func _stick_bottom() -> void:
	var area := size if size.x > 100 and size.y > 100 else get_viewport_rect().size
	var gap := 10.0 if Touch.short() else 18.0
	var k := minf(1.0, (area.y - gap * 2) / maxf(box.size.y, 1.0))
	box.scale = Vector2.ONE * k
	box.position = Vector2((area.x - box.size.x * k) * 0.5, area.y - box.size.y * k - gap)


func is_open() -> bool:
	return visible


func _show(who: String, msg: String, look: Dictionary, expr: String) -> void:
	visible = true
	if who == "ฉัน":   # ตัวละครผู้ชาย → ครับ/ผม
		msg = M.polite(msg)
	name_tag.visible = who != ""
	name_label.text = who
	face_frame.visible = not look.is_empty()
	if not look.is_empty():
		face.texture = Chars.portrait(look, expr)
	text.text = msg
	text.visible_ratio = 0.0
	_typing = true
	arrow.visible = false
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(text, "visible_ratio", 1.0, clampf(msg.length() * 0.022, 0.25, 2.2))
	_tw.tween_callback(_done_typing)
	S.play("blip")
	_layout.call_deferred()


func _done_typing() -> void:
	_typing = false
	text.visible_ratio = 1.0
	arrow.visible = not _waiting_choice


func say(who: String, msg: String, look: Dictionary = {}, expr: String = "normal") -> void:
	_waiting_choice = false
	UI.clear(choices)
	_show(who, msg, look, expr)
	await _advance
	S.play("blip2")


func choose(who: String, msg: String, options: Array, look: Dictionary = {}, expr: String = "normal") -> int:
	_waiting_choice = true
	UI.clear(choices)
	_show(who, msg, look, expr)
	# ตัวเลือกสั้น ๆ หลายข้อ → เรียง 2 คอลัมน์ กล่องจะได้ไม่บังฉาก
	var short := options.size() >= 3 and options.all(func(o): return str(o).length() <= 34)
	choices.columns = 2 if short else 1
	for i in options.size():
		var b := UI.btn("%d. %s" % [i + 1, M.polite(str(options[i]))], func(): _picked.emit(i), "opt", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_FILL
		choices.add_child(b)
	_layout.call_deferred()
	var r: int = await _picked
	_waiting_choice = false
	UI.clear(choices)
	return r


func close() -> void:
	visible = false
	closed_ms = Time.get_ticks_msec()
	UI.clear(choices)


func _click() -> void:
	if _typing:
		if _tw:
			_tw.kill()
		_done_typing()
		return
	if not _waiting_choice:
		_advance.emit()


## แตะ/คลิกตรงไหนของจอก็ข้ามบทพูดได้ (ปุ่มและหน้าต่างอื่นได้คลิกไปก่อนแล้ว)
func _unhandled_input(e: InputEvent) -> void:
	if visible and not _waiting_choice and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_click()
		get_viewport().set_input_as_handled()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_click()
			get_viewport().set_input_as_handled()
		elif _waiting_choice and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
			var i: int = e.physical_keycode - KEY_1
			if i < choices.get_child_count():
				if _typing:
					_done_typing()
				_picked.emit(i)
				get_viewport().set_input_as_handled()
