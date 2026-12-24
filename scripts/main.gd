extends Control
## ตัวคุมหน้าจอหลัก: สลับฉากพร้อม fade · toast · ตั้งปุ่มควบคุม

const SCREENS := {
	"title": "res://scripts/screens/title.gd",
	"dorm": "res://scripts/world/dorm.gd",
	"travel": "res://scripts/screens/travel.gd",
	"outside": "res://scripts/world/outside.gd",
	"assess": "res://scripts/world/assess.gd",
	"hall": "res://scripts/world/hall.gd",
	"cinema": "res://scripts/world/cinema.gd",
	"park": "res://scripts/world/park.gd",
	"market": "res://scripts/world/market.gd",
	"tarot": "res://scripts/world/tarot.gd",
	"night_movie": "res://scripts/world/night_movie.gd",
	"night_game": "res://scripts/world/night_game.gd",
	"night_review": "res://scripts/world/night_review.gd",
	"night_dream": "res://scripts/world/night_dream.gd",
	"grill": "res://scripts/screens/grill.gd",
	"dayend": "res://scripts/screens/dayend.gd",
}

var content: Control
var current: Control
var current_name := ""
var fader: ColorRect
var toast_panel: PanelContainer
var toast_label: Label
var toast_tw: Tween
var ach_q: Array = []
var ach_card: Control
var menu_btn: Button
var menu_modal: Control
var menu_ok := false          # หน้านี้กลับเมนูได้ไหม (ปุ่มซ่อนตอนมีหน้าต่างเปิด แต่ Esc ยังใช้ได้)
var pad: TouchPad
var _fs_t := 0.0
var fs_btn: Button             # ปุ่มเต็มจอ (เฉพาะจอสัมผัสบนเว็บ)
const NO_MENU_BTN := ["title", "dayend", "travel"]   # หน้าที่ไม่ต้องมีปุ่มกลับเมนู


func _ready() -> void:
	_setup_input()
	theme = UI.make_theme()
	G.main = self
	# คลิกที่ไม่โดนปุ่ม/หน้าต่าง ต้องผ่านไปถึงฉาก (_unhandled_input) ได้
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color("1d2236")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# main รับปุ่ม Esc ได้แม้ตอนหยุดเกม แต่ฉากใน content หยุดตามปกติ
	process_mode = Node.PROCESS_MODE_ALWAYS
	content = Control.new()
	content.process_mode = Node.PROCESS_MODE_PAUSABLE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	pad = TouchPad.new()
	add_child(pad)   # จอย + ปุ่ม "ใช้" (เห็นเฉพาะจอสัมผัส) — อยู่ใต้หน้าต่าง/ฉากดำทั้งหมด
	# ปุ่มกลับหน้าเมนู (มุมขวาบน ข้างแถบเวลา) — กด Esc ก็ได้
	menu_btn = UI.btn("🏠", _ask_menu, "", 22)
	menu_btn.custom_minimum_size = Vector2(54, 50)
	menu_btn.tooltip_text = "กลับหน้าเมนู (Esc)"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu_btn.visible = false
	add_child(menu_btn)
	fs_btn = UI.btn("เต็มจอ", Touch.fullscreen, "", 15)
	fs_btn.icon = Px.cached("fs_icon", _fs_icon)
	fs_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fs_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(fs_btn)
	_place_top_btns()
	Touch.changed.connect(_place_top_btns)
	get_window().size_changed.connect(_place_top_btns)
	fader = ColorRect.new()
	fader.color = Color("10121c")
	fader.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fader.modulate.a = 0.0
	add_child(fader)
	toast_panel = UI.frame("dialog", 14)
	toast_label = UI.label("", 18, UI.INK, true)
	toast_panel.add_child(toast_label)
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_panel)
	G.toast.connect(_toast)
	Prof.unlocked.connect(func(a): ach_q.append(a))
	var args := OS.get_cmdline_user_args()
	if args.has("--check"):
		for d in ["res://scripts/", "res://scripts/mmse/", "res://scripts/screens/", "res://scripts/world/", "res://tools/"]:
			for f in DirAccess.get_files_at(d):
				if f.ends_with(".gd"):
					var sc = load(d + f)
					if sc == null or not sc.can_instantiate():
						print("BAD ", d + f)
		print("CHECK DONE")
		get_tree().quit()
		return
	if args.has("--preview"):
		var i := args.find("--preview")
		var pv = load("res://tools/preview.gd").new()
		add_child(pv)
		pv.run.call_deferred(self, args[i + 1], args[i + 2], args[i + 3] if args.size() > i + 3 else "")
		return
	if args.has("--scene"):
		var si := args.find("--scene")
		var ns = load("res://tools/new_scenes.gd").new()
		add_child(ns)
		ns.run.call_deferred(self, args[si + 1], args[si + 2], args[si + 3] if args.size() > si + 3 else "")
		return
	if args.has("--mmse"):
		var mt = load("res://tools/mmse_test.gd").new()
		add_child(mt)
		mt.run.call_deferred(self, args[args.find("--mmse") + 1])
		return
	if args.has("--keytest"):
		var kt = load("res://tools/keytest.gd").new()
		add_child(kt)
		kt.run.call_deferred(self)
		return
	if args.has("--logintest"):
		var lt = load("res://tools/login_test.gd").new()
		add_child(lt)
		lt.run.call_deferred(self, args[args.find("--logintest") + 1])
		return
	if args.has("--touchtest"):
		var tt = load("res://tools/touchtest.gd").new()
		add_child(tt)
		tt.run.call_deferred(self, args[args.find("--touchtest") + 1])
		return
	if args.has("--shots"):
		_show("title", {})
		var tester = load("res://tools/shots.gd").new()
		add_child(tester)
		tester.run.call_deferred(self, args[args.find("--shots") + 1])
	else:
		_show("title", {})


func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	}
	for a in map:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.2)
		for k in map[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)


func go(screen: String, args: Dictionary = {}, fade_time: float = 0.35) -> void:
	fader.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fader, "modulate:a", 1.0, fade_time)
	tw.tween_callback(func(): _show(screen, args))
	tw.tween_interval(0.08)
	tw.tween_property(fader, "modulate:a", 0.0, fade_time + 0.1)
	tw.tween_callback(func(): fader.mouse_filter = Control.MOUSE_FILTER_IGNORE)


func _show(screen: String, args: Dictionary) -> void:
	if current:
		current.queue_free()
	var s: Control = load(SCREENS[screen]).new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if s.has_method("setup"):
		s.setup(args)
	current = s
	current_name = screen
	content.add_child(s)
	menu_ok = not screen in NO_MENU_BTN
	menu_btn.visible = menu_ok
	_place_top_btns()
	if is_instance_valid(menu_modal):
		_close_menu()


## มีหน้าต่างเปิดอยู่ (กลุ่ม modal หรือเต็มจอบนโทรศัพท์) → ซ่อนปุ่มแถวบน และเก็บการ์ด Achievement ไว้ก่อน
func _process(d: float) -> void:
	_fs_t += d
	if _fs_t > 1.0 and Touch.active:   # เข้า/ออกเต็มจอด้วยปุ่มของเครื่องได้ จึงเช็คซ้ำ
		_fs_t = 0.0
		fs_btn.visible = Touch.can_fullscreen()
	var modal := get_tree().get_node_count_in_group("modal") > 0
	if not modal and not ach_q.is_empty():
		_next_ach()
	var hide_top := modal or (Touch.short() and pad.covered())
	menu_btn.modulate.a = 0.0 if hide_top else 1.0
	menu_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if hide_top else Control.MOUSE_FILTER_STOP
	fs_btn.modulate.a = menu_btn.modulate.a
	fs_btn.mouse_filter = menu_btn.mouse_filter


## ปุ่มกลับเมนูอยู่แถวบนสุดข้างแถบเวลา ไม่ทับป้ายในฉากและกล่องบทสนทนา
## ปุ่มเต็มจออยู่ซ้ายของปุ่มกลับเมนู (หน้าที่ไม่มีปุ่มเมนู = มุมขวาบน)
func _place_top_btns() -> void:
	var has_hud := current != null and current.get("hudc") != null
	menu_btn.offset_top = 14.0
	menu_btn.offset_right = -222.0 if has_hud else -16.0
	menu_btn.offset_left = menu_btn.offset_right
	fs_btn.visible = Touch.can_fullscreen()
	fs_btn.offset_right = menu_btn.offset_right - 8 - menu_btn.get_combined_minimum_size().x if menu_btn.visible else -16.0
	fs_btn.offset_left = fs_btn.offset_right
	fs_btn.offset_top = menu_btn.offset_top if menu_btn.visible else 14.0


func _fs_icon() -> Image:
	var img := Px.blank(10, 10)
	for c in [[0, 0, 1, 1], [9, 0, -1, 1], [0, 9, 1, -1], [9, 9, -1, -1]]:
		for i in 4:
			Px.p(img, c[0] + c[2] * i, c[1], UI.INK)
			Px.p(img, c[0], c[1] + c[3] * i, UI.INK)
	img.resize(20, 20, Image.INTERPOLATE_NEAREST)
	return img


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		if is_instance_valid(menu_modal):
			_close_menu()
		elif menu_ok and fader.modulate.a < 0.05:
			_ask_menu()
		get_viewport().set_input_as_handled()


## ถามยืนยันก่อนกลับหน้าเมนู (หยุดเกมไว้ระหว่างถาม)
func _ask_menu() -> void:
	if is_instance_valid(menu_modal) or not menu_ok:
		return
	get_tree().paused = true
	menu_modal = ColorRect.new()
	menu_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	(menu_modal as ColorRect).color = Color(0.08, 0.1, 0.2, 0.6)
	menu_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_modal)
	move_child(menu_modal, fader.get_index())
	var cc := FitCenter.new()
	menu_modal.add_child(cc)
	var p := UI.frame("panel", 22)
	p.custom_minimum_size.x = 560
	cc.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	v.add_child(UI.heading("🏠 กลับหน้าเมนู?", 26))
	v.add_child(UI.rich("ชุด หน้าตา เหรียญ และ Achievement เซฟไว้แล้ว\nแต่สิ่งที่ทำไปใน[b]วันนี้[/b]จะไม่ถูกบันทึก — กลับมาเล่นจะเริ่มเช้า[b]วันที่ %d[/b] ใหม่" % G.day, 17))
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	row.add_child(UI.btn("เล่นต่อ", _close_menu, "", 18))
	row.add_child(UI.btn("🏠 กลับหน้าเมนู", _to_menu, "primary", 18))
	S.play("open")


func _close_menu() -> void:
	if is_instance_valid(menu_modal):
		menu_modal.queue_free()
	menu_modal = null
	get_tree().paused = false


func _to_menu() -> void:
	_close_menu()
	G.save()
	menu_ok = false
	go("title")


## ทำให้จอมืดชั่วครู่แล้วเรียก cb ตรงกลาง (เช่น อาบน้ำ นอน)
func blink(cb: Callable, hold: float = 0.4) -> void:
	fader.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fader, "modulate:a", 1.0, 0.3)
	tw.tween_callback(cb)
	tw.tween_interval(hold)
	tw.tween_property(fader, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): fader.mouse_filter = Control.MOUSE_FILTER_IGNORE)
	await tw.finished


## การ์ด Achievement เด้งทีละใบ (รอให้หน้าต่างที่เปิดอยู่ปิดก่อน)
func _next_ach() -> void:
	if is_instance_valid(ach_card) or ach_q.is_empty():
		return
	ach_card = Achievements.card(self, ach_q.pop_front())


func _toast(msg: String) -> void:
	toast_label.text = msg
	toast_panel.visible = true
	toast_panel.reset_size()
	# มีหน้าต่างเปิด → ชิดขอบล่าง ไม่ทับหัวหน้าต่าง · มีการ์ด Achievement → อยู่ใต้การ์ด
	var y := 92.0
	if get_tree().get_node_count_in_group("modal") > 0:
		y = size.y - toast_panel.size.y - 10
	elif is_instance_valid(ach_card):
		y = 190.0
	toast_panel.position = Vector2((size.x - toast_panel.size.x) * 0.5, y)
	toast_panel.modulate.a = 1.0
	move_child(toast_panel, get_child_count() - 1)
	S.play("blip2")
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_interval(2.6)
	toast_tw.tween_property(toast_panel, "modulate:a", 0.0, 0.3)
	toast_tw.tween_callback(func(): toast_panel.visible = false)
