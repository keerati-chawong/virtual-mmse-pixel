class_name TarotSpread
extends Control
## กระดานเปิดไพ่: สับไพ่ → คลี่ไพ่คว่ำเป็นพัด → แตะเลือก 3 ใบ → พลิกทีละใบ
## ใช้: var s := TarotSpread.new(); add_child(s); await s.choose(reading) แล้ว await s.reveal(i) ทีละใบ

const N := 11
const SMALL := Vector2(108, 166)

signal _chosen
var auto := false                 # เลือกเองอัตโนมัติ (ใช้ตอนทดสอบ)
var _fan: Array[TextureButton] = []
var _picked: Array[Control] = []
var _slots: Array[Control] = []
var _reading: Array = []
var _hint: Label
var _ready_pick := false
var big := Vector2(180, 276)      # ไพ่ที่เลือกแล้ว (จอโทรศัพท์เตี้ยกว่า → เล็กลง ไม่ให้ทับพัดไพ่)
var _top := 84.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Touch.short():
		big = Vector2(120, 184)
		_top = 42.0


func _slot_pos(i: int) -> Vector2:
	return Vector2(size.x * 0.5 + (i - 1) * 226.0 - big.x * 0.5, _top)


func choose(reading: Array) -> void:
	_reading = reading
	for i in 3:
		var s := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.07, 0.24, 0.55)
		sb.border_color = Color(TarotArt.GOLD, 0.75)
		sb.set_border_width_all(3)
		s.add_theme_stylebox_override("panel", sb)
		s.size = big
		s.position = _slot_pos(i)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		_slots.append(s)
		var l := UI.title(Fate.when_text(reading[i].day, reading[i].slot), 22, UI.GOLD, Color("2a1750"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(226, 36)
		l.position = Vector2(_slot_pos(i).x + big.x * 0.5 - 113, _top - 42)
		add_child(l)
	_hint = UI.title("", 26, Color.WHITE, Color("2a1750"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(size.x, 40)
	_hint.position = Vector2(0, size.y - 306)
	add_child(_hint)
	await _shuffle()
	_ready_pick = true
	_say_hint()
	if auto:
		for i in 3:
			await get_tree().create_timer(0.35).timeout
			_pick(_fan[[2, 5, 8][i]])
	await _chosen


func _say_hint() -> void:
	_hint.text = "ตั้งจิตให้นิ่ง แล้วแตะเลือกไพ่อีก %d ใบ" % (3 - _picked.size())


func _shuffle() -> void:
	var mid := Vector2(size.x * 0.5 - SMALL.x * 0.5, size.y - 230)
	for i in N:
		var b := TextureButton.new()
		b.texture_normal = TarotArt.back()
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = SMALL
		b.pivot_offset = Vector2(SMALL.x * 0.5, SMALL.y)
		b.position = mid
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_pick.bind(b))
		b.mouse_entered.connect(func(): _lift(b, true))
		b.mouse_exited.connect(func(): _lift(b, false))
		add_child(b)
		_fan.append(b)
	_hint.text = "แม่หมอกำลังสับไพ่..."
	for k in 3:
		S.play("flip", 0.8 + k * 0.1)
		var tw := create_tween().set_parallel(true)
		for i in N:
			var off := Vector2(130 if (i + k) % 2 else -130, randf_range(-10, 10))
			tw.tween_property(_fan[i], "position", mid + off, 0.15).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_fan[i], "position", mid + Vector2(0, -i), 0.15).set_delay(0.17).set_trans(Tween.TRANS_SINE)
		await tw.finished
	S.play("whoosh")
	var tf := create_tween().set_parallel(true)
	var gap := minf(82.0, (size.x - 200.0) / N)
	for i in N:
		var u := i - (N - 1) * 0.5
		var to := mid + Vector2(u * gap, absf(u) * absf(u) * 2.0)
		_fan[i].set_meta("home", to)
		tf.tween_property(_fan[i], "position", to, 0.35).set_delay(i * 0.025).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tf.tween_property(_fan[i], "rotation_degrees", u * 2.6, 0.35).set_delay(i * 0.025)
	await tf.finished


func _lift(b: Control, up: bool) -> void:
	if not _ready_pick or b in _picked:
		return
	if up:
		S.play("hover")
	var tw := b.create_tween()
	tw.tween_property(b, "position", (b.get_meta("home") as Vector2) + Vector2(0, -26 if up else 0), 0.1)


func _pick(b: TextureButton) -> void:
	if not _ready_pick or b in _picked or _picked.size() >= 3:
		return
	var i := _picked.size()
	_picked.append(b)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.play("flip")
	move_child(b, -1)
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "position", _slot_pos(i), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "size", big, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "rotation_degrees", 0.0, 0.3)
	_say_hint()
	if _picked.size() == 3:
		_ready_pick = false
		_hint.visible = false
		var out := create_tween().set_parallel(true)
		out.tween_interval(0.5)
		for f in _fan:
			if not f in _picked:
				f.mouse_filter = Control.MOUSE_FILTER_IGNORE
				out.tween_property(f, "modulate:a", 0.0, 0.35)
				out.tween_property(f, "position:y", f.position.y + 120, 0.35)
		await out.finished
		_chosen.emit()


## เลือกด้วยคีย์บอร์ดก็ได้: Space / Enter / E = หยิบใบกลางสุดที่เหลือ
func _unhandled_key_input(e: InputEvent) -> void:
	if _ready_pick and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		for i in [5, 3, 7]:
			if not _fan[i] in _picked:
				_pick(_fan[i])
				break
		get_viewport().set_input_as_handled()


## พลิกไพ่ใบที่ i (ไพ่กลับหัว = ภาพกลับด้าน)
func reveal(i: int) -> void:
	var r: Dictionary = _reading[i]
	var c: Dictionary = Fate.CARDS[r.id]
	var b := _picked[i] as TextureButton
	b.pivot_offset = big * 0.5
	var k := big.x / 180.0
	S.play("flip", 0.7)
	var tw := b.create_tween()
	tw.tween_property(b, "scale:x", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
	await tw.finished
	b.texture_normal = TarotArt.face(r.id, r.alt != "")
	for part in [[c.no, 13, 28, 20], [c.name, 224, 38, 20]]:
		var l := UI.label(part[0], roundi(part[3] * maxf(k, 0.75)), Color("3b2168"), true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(12 * k, part[1] * k)
		l.size = Vector2(big.x - 24 * k, part[2] * k)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	var tw2 := b.create_tween()
	tw2.tween_property(b, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	S.play("star" if r.alt == "" else "bell")
	for j in 8:
		var s := UI.label("✨", 22)
		s.position = b.position + big * 0.5 + Vector2(-14, -16)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		var a := TAU * j / 8.0
		var ts := s.create_tween().set_parallel(true)
		ts.tween_property(s, "position", s.position + Vector2(cos(a) * 130, sin(a) * 170), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ts.tween_property(s, "modulate:a", 0.0, 0.6)
		ts.chain().tween_callback(s.queue_free)
	var sb: StyleBoxFlat = _slots[i].get_theme_stylebox("panel")
	sb.shadow_color = Color("c79aff", 0.6)
	sb.shadow_size = 18
	await tw2.finished
