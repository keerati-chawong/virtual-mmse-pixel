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
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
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
	Prof.unlocked.connect(func(a): ach_q.append(a); _next_ach())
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


## การ์ด Achievement เด้งทีละใบ
func _next_ach() -> void:
	if is_instance_valid(ach_card) or ach_q.is_empty():
		return
	ach_card = Achievements.card(self, ach_q.pop_front())
	ach_card.tree_exited.connect(func(): _next_ach.call_deferred())


func _toast(msg: String) -> void:
	toast_label.text = msg
	toast_panel.visible = true
	toast_panel.reset_size()
	toast_panel.position = Vector2((size.x - toast_panel.size.x) * 0.5, 92)
	toast_panel.modulate.a = 1.0
	move_child(toast_panel, get_child_count() - 1)
	S.play("blip2")
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_interval(2.6)
	toast_tw.tween_property(toast_panel, "modulate:a", 0.0, 0.3)
	toast_tw.tween_callback(func(): toast_panel.visible = false)
