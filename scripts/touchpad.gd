class_name TouchPad
extends Control
## ปุ่มบนจอสำหรับโทรศัพท์/ไอแพด: จอยเดิน (ซ้ายล่าง ลอยตามนิ้ว) + ปุ่ม "ใช้" (ขวาล่าง)
## ใช้ได้กับทุกฉากที่เป็น Diorama โดยอัตโนมัติ · แตะพื้น/สิ่งของเพื่อเดินไปก็ยังใช้ได้
## อ่านนิ้วจาก InputEventScreenTouch เอง เพราะปุ่มปกติของ Godot รับได้ทีละนิ้ว (เดินไปกดไปไม่ได้)

const STICK_R := 56.0       # หน่วย CSS px (ขนาดจริงบนจอ)
const KNOB_R := 26.0
const USE_R := 40.0
const EDGE := 26.0
const TAP_MS := 220
const DEAD := 0.22

## ห้ามใช้เลขติดลบแทน "ไม่มีนิ้ว": Safari บน iPad/iPhone ให้เลขนิ้วเป็นเลขใหญ่และติดลบได้
var stick_on := false
var use_on := false
var stick_id := 0
var use_id := 0
var _from := Vector2.ZERO    # จุดที่นิ้วแตะ (ศูนย์กลางจอยตอนลาก)
var _at := Vector2.ZERO
var _down_ms := 0
var _moved := false
var _swallow := false        # กลืนเมาส์จำลองของนิ้วที่จับจอย/ปุ่มอยู่
var _base: ImageTexture
var _knob: ImageTexture
var _use_off: ImageTexture
var _use_on: ImageTexture


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_base = Px.cached("pad_base", _draw_base)
	_knob = Px.cached("pad_knob", func(): return _disc(26, Color("e9f2fa"), Color("a9c4dc")))
	_use_off = Px.cached("pad_use_off", func(): return _disc(40, Color("8b9bab"), Color("66788c")))
	_use_on = Px.cached("pad_use_on", func(): return _disc(40, Color("ffc93d"), Color("d9932b")))


static func _disc(d: int, c: Color, low: Color) -> Image:
	var img := Px.blank(d, d)
	var r := d * 0.5
	Px.ell(img, r, r, r, r, Px.OUT)
	Px.ell(img, r, r, r - 1.2, r - 1.2, low)
	Px.ell(img, r, r - 1.5, r - 1.6, r - 2.6, c)
	Px.ell(img, r, r * 0.5, r * 0.5, r * 0.18, c.lightened(0.45))
	return img

static func _draw_base() -> Image:
	var img := Px.blank(56, 56)
	Px.ell(img, 28, 28, 28, 28, Color(0.07, 0.1, 0.2, 0.75))
	Px.ell(img, 28, 28, 26.5, 26.5, Color(1, 1, 1, 0.6))
	Px.ell(img, 28, 28, 25, 25, Color(0.1, 0.14, 0.26, 0.5))
	for i in 4:   # ลูกศร 4 ทิศ
		for w in 3:
			for k in range(-w, w + 1):
				var q: Vector2i = [Vector2i(28 + k, 6 + w), Vector2i(28 + k, 49 - w), Vector2i(6 + w, 28 + k), Vector2i(49 - w, 28 + k)][i]
				Px.p(img, q.x, q.y, Color(1, 1, 1, 0.85))
	return img


## ขนาดปุ่มจริงบนจอ — ไอแพดจับห่างกว่าและมีที่เหลือ จึงทำปุ่มใหญ่ขึ้น
func _u(px: float) -> float:
	return Touch.css(px) * (1.3 if Touch.is_tablet() else 1.0)

func scene() -> Diorama:
	var m := G.main
	return m.current as Diorama if m and is_instance_valid(m.current) else null

func usable() -> bool:
	var s := scene()
	return Touch.active and s != null and not get_tree().paused and G.main.fader.modulate.a < 0.05 and s.can_move() and not covered()

## มีหน้าต่างเต็มจอ (ป๊อปอัป แอนิเมชัน มินิเกม) เปิดทับฉากอยู่ไหม
func covered() -> bool:
	var s := scene()
	if s == null:
		return false
	for c in s.get_children():
		if c is Control and c.visible and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.size.x > s.size.x * 0.9 and c.size.y > s.size.y * 0.9:
			return true
	return false

func stick_home() -> Vector2:
	var o := _u(EDGE + STICK_R)
	return Vector2(o, size.y - o)

func use_center() -> Vector2:
	var o := _u(EDGE + USE_R)
	return Vector2(size.x - o, size.y - o)

func _in_stick_zone(p: Vector2) -> bool:
	return p.x < size.x * 0.36 and p.y > size.y * 0.42

func _in_use(p: Vector2) -> bool:
	return p.distance_to(use_center()) < _u(USE_R + 10)


func _process(_d: float) -> void:
	var on := usable()
	if visible != on:
		visible = on
		if not on:
			_release_all()
	if on:
		queue_redraw()


func _input(e: InputEvent) -> void:
	# Godot แปลงนิ้วแรกเป็นเมาส์ให้ด้วย — กันไม่ให้การจับจอยไปสั่งเดินซ้ำ
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		if e is InputEventMouseButton and e.pressed:
			_swallow = visible and usable() and (_in_stick_zone(e.position) or _in_use(e.position))
		if _swallow:
			get_viewport().set_input_as_handled()
			if e is InputEventMouseButton and not e.pressed:
				_swallow = false
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if not (visible and usable()):
				return
			if _in_use(e.position):
				use_on = true
				use_id = e.index
				var s := scene()
				if s.near_id != "":
					s.use_near()
				else:
					G.say("เดินเข้าไปใกล้ของที่มีเครื่องหมายก่อน แล้วกดปุ่ม “ใช้”")
			elif _in_stick_zone(e.position):   # นิ้วใหม่แทนนิ้วเดิมได้ เผื่ออีเวนต์ยกนิ้วหาย
				stick_on = true
				stick_id = e.index
				_from = e.position
				_at = e.position
				_down_ms = Time.get_ticks_msec()
				_moved = false
		elif use_on and e.index == use_id:
			use_on = false
		elif stick_on and e.index == stick_id:
			# แตะสั้น ๆ ไม่ได้ลาก = แตะพื้น/สิ่งของตามปกติ
			var tap: bool = not _moved and not e.canceled and Time.get_ticks_msec() - _down_ms < TAP_MS
			_release_stick()
			if tap and usable():
				scene().tap_at(_from)
	elif e is InputEventScreenDrag and stick_on and e.index == stick_id:
		_at = e.position
		if _at.distance_to(_from) > Touch.css(8):
			_moved = true
		# ลากเลยขอบ → ฐานจอยเลื่อนตามนิ้ว กลับทิศได้ทันที
		var r := _u(STICK_R)
		if _at.distance_to(_from) > r:
			_from = _at + (_from - _at).normalized() * r
		_apply(vector())


func vector() -> Vector2:
	if not stick_on:
		return Vector2.ZERO
	var v := (_at - _from) / _u(STICK_R)
	return v if v.length() > DEAD else Vector2.ZERO


func _apply(v: Vector2) -> void:
	for a in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if a[1] > 0.0:
			Input.action_press(a[0], minf(a[1], 1.0))
		else:
			Input.action_release(a[0])


func _release_stick() -> void:
	if stick_on:
		stick_on = false
		_apply(Vector2.ZERO)

func _release_all() -> void:
	_release_stick()
	use_on = false


func _notification(what: int) -> void:
	# สลับแอป/ล็อกจอ → ไม่มีอีเวนต์ยกนิ้วมาให้ ต้องปล่อยเอง
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		_release_all()


func _disc_at(t: Texture2D, c: Vector2, r: float, a: float) -> void:
	draw_texture_rect(t, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, a))

func _draw() -> void:
	var hold := stick_on
	var c := _from if hold else stick_home()
	_disc_at(_base, c, _u(STICK_R), 0.95 if hold else 0.6)
	_disc_at(_knob, c + ((_at - _from).limit_length(_u(STICK_R)) if hold else Vector2.ZERO), _u(KNOB_R), 1.0 if hold else 0.75)
	var s := scene()
	var near := s != null and s.near_id != ""
	var u := use_center()
	var r := _u(USE_R) * (0.92 if use_on else 1.0)
	_disc_at(_use_on if near else _use_off, u, r, 1.0 if near else 0.55)
	var fs := int(_u(24))
	var txt := "ใช้"
	var w := UI.font_head.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := u + Vector2(-w * 0.5, fs * 0.36)
	draw_string_outline(UI.font_head, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(UI.INK, 1.0 if near else 0.5))
	draw_string(UI.font_head, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 1.0 if near else 0.75))
