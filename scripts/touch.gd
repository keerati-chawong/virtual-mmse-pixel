extends Node
## โหมดจอสัมผัส (autoload Touch): ตรวจว่ากำลังเล่นด้วยนิ้วไหม · ขยาย UI บนโทรศัพท์ · เต็มจอ · เตือนให้หมุนจอ
## - แตะจอ = เปิดโหมดสัมผัส · กดคีย์บอร์ดเดิน/ใช้ของ = กลับโหมดคีย์บอร์ด (iPad ต่อคีย์บอร์ดก็เล่นได้)
## - จอย + ปุ่มใช้ของ อยู่ใน scripts/touchpad.gd
## - ข้อความที่ต่างกันระหว่างเมาส์กับนิ้ว ใช้ Touch.t("ข้อความเมาส์", "ข้อความจอสัมผัส")
## ทดสอบบนคอม: godot --path . --resolution 1688x780 -- --touch 390   (เลขท้าย = ความสูงจอเป็น CSS px)

signal changed

const BASE_H := 720.0       # ความสูงที่ออกแบบ UI ไว้
const PHONE_H := 540.0      # จอเตี้ยสุดที่ยอมให้ UI ขยาย (ยิ่งน้อย ตัวหนังสือยิ่งใหญ่)
const READABLE := 0.72      # อยากให้ 1 หน่วยในเกม ≥ กี่ CSS px
const KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E]

var active := false
var ui_h := BASE_H
var _fake_h := 0.0
var _rotate: Control
var _paused_by_me := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	var args := OS.get_cmdline_user_args()
	if args.has("--touch"):
		var i := args.find("--touch")
		_fake_h = float(args[i + 1]) if args.size() > i + 1 and args[i + 1].is_valid_float() else 390.0
	active = _fake_h > 0 or _coarse_pointer()
	get_window().size_changed.connect(_refit)
	_refit()


## เครื่องที่ใช้นิ้วเป็นหลัก (ไม่นับโน้ตบุ๊กที่จอแตะได้ — พวกนั้นจะสลับโหมดเองเมื่อแตะจอ)
func _coarse_pointer() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))
	return OS.has_feature("mobile")


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		set_active(true)
	elif e is InputEventKey and e.pressed and e.physical_keycode in KEYS:
		var f := get_viewport().gui_get_focus_owner()
		if not (f is LineEdit or f is TextEdit):
			set_active(false)


func set_active(on: bool) -> void:
	if active == on:
		return
	active = on
	_refit()
	changed.emit()


func t(mouse_text: String, touch_text: String) -> String:
	return touch_text if active else mouse_text


# ---------- ขนาดจอ ----------
func _css_size() -> Vector2:
	var w := Vector2(get_window().size)
	if _fake_h > 0:
		return w * (_fake_h / minf(w.x, w.y))
	if OS.has_feature("web"):
		return Vector2(float(JavaScriptBridge.eval("window.innerWidth", true)), float(JavaScriptBridge.eval("window.innerHeight", true)))
	return w

## แปลง CSS px (ขนาดจริงใต้นิ้ว) → หน่วยในเกม
func css(px: float) -> float:
	return px * get_window().get_visible_rect().size.y / maxf(_css_size().y, 1.0)

func _refit() -> void:
	var s := _css_size()
	ui_h = clampf(minf(s.x, s.y) / READABLE, PHONE_H, BASE_H) if active else BASE_H
	var want := Vector2i(roundi(ui_h * 16.0 / 9.0), roundi(ui_h))
	if get_window().content_scale_size != want:
		get_window().content_scale_size = want
	_check_rotate(active and s.y > s.x)


func is_tablet() -> bool:
	var s := _css_size()
	return minf(s.x, s.y) >= 600.0

## จอเตี้ย (โทรศัพท์) → หน้าต่าง ๆ จัดวางแบบประหยัดความสูง
func short() -> bool:
	return get_window().get_visible_rect().size.y < 640.0

## ความสูงของรายการที่เลื่อนได้: ไม่เกิน want และเหลือที่ให้ส่วนอื่นของหน้าต่าง (rest)
func list_h(want: float, rest: float) -> float:
	return clampf(get_window().get_visible_rect().size.y - rest, 200.0, want)


# ---------- เต็มจอ ----------
func can_fullscreen() -> bool:
	return active and OS.has_feature("web") and bool(JavaScriptBridge.eval("!!document.fullscreenEnabled && !document.fullscreenElement && !matchMedia('(display-mode: standalone)').matches && !matchMedia('(display-mode: fullscreen)').matches", true))

## iPhone ไม่มีปุ่มเต็มจอให้เว็บใช้ — ต้องเพิ่มไปยังหน้าจอโฮมแทน
func needs_home_screen_tip() -> bool:
	return active and OS.has_feature("web") and bool(JavaScriptBridge.eval("/iPhone/.test(navigator.userAgent) && !document.fullscreenEnabled && !navigator.standalone", true))

func fullscreen() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.documentElement.requestFullscreen().then(function(){ return screen.orientation.lock('landscape'); }).catch(function(){});", true)


# ---------- เตือนหมุนจอ (หยุดเกมไว้ระหว่างที่จอเป็นแนวตั้ง) ----------
func _check_rotate(portrait: bool) -> void:
	if portrait == is_instance_valid(_rotate):
		return
	if not portrait:
		_rotate.get_parent().queue_free()
		_rotate = null
		if _paused_by_me:
			get_tree().paused = false
		_paused_by_me = false
		return
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_rotate = ColorRect.new()
	(_rotate as ColorRect).color = Color("1d2236")
	_rotate.theme = UI.make_theme()
	_rotate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_rotate)
	var cc := FitCenter.new()
	_rotate.add_child(cc)
	var v := UI.vbox(28)
	cc.add_child(v)
	var ic := UI.pix(Px.cached("rotate_phone", _phone_icon), 14.0)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	for l in [UI.title("หมุนเครื่องเป็นแนวนอนนะ", 62, UI.GOLD), UI.label("เกมนี้เล่นแนวนอน · ถ้าหมุนแล้วจอไม่หมุนตาม", 38, Color.WHITE, true), UI.label("ให้ปิดล็อกการหมุนหน้าจอก่อน", 38, Color.WHITE, true)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

func _phone_icon() -> Image:
	var img := Px.blank(34, 24)
	Px.r(img, 2, 1, 12, 21, Color("8fa9c2"))       # แนวตั้ง (ก่อนหมุน)
	Px.r(img, 3, 3, 10, 16, Color("3a4668"))
	Px.r(img, 12, 11, 21, 12, Color("f4f8fb"))      # แนวนอน (หลังหมุน)
	Px.r(img, 14, 12, 16, 10, Color("5fb0ea"))
	Px.r(img, 14, 19, 16, 3, Color("7bc46a"))
	for a in [[18, 2, 6, 2], [24, 3, 2, 5], [22, 6, 6, 1], [23, 7, 4, 1], [24, 8, 2, 1]]:   # ลูกศรโค้ง
		Px.r(img, a[0], a[1], a[2], a[3], Color("ffd34d"))
	return Px.outline(img)


# ---------- เลื่อนรายการด้วยนิ้ว ----------
## ปุ่ม/กรอบที่อยู่ใน ScrollContainer ต้องส่งการลากนิ้วต่อให้ตัวเลื่อน ไม่อย่างนั้นลากบนปุ่มแล้วรายการไม่ขยับ
func _on_node_added(n: Node) -> void:
	if not n is Control or n.mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if n is ScrollContainer or n is Range or n is LineEdit or n is TextEdit:
		return
	var p := n.get_parent()
	while p is Control:
		if p is ScrollContainer:
			n.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		p = p.get_parent()
