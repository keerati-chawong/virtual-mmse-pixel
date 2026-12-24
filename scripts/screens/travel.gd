extends Control
## ฉากโหลดระหว่างเดินทาง: ตัวเราเดินจากซ้ายไปขวาจนถึงหน้าปลายทาง (ฉาก 3D: scripts/world/backdrop.gd)

const DUR := 4.2
const DESTS := {
	"hospital": {"label": "โรงพยาบาลศรีนครินทร์", "icon": "🏥"},
	"community": {"label": "ชุมชนบ้านโนนทัน หมู่ 3", "icon": "🏘"},
	"faculty": {"label": "คณะพยาบาลศาสตร์ มข.", "icon": "🎓"},
	"grill": {"label": "ร้านหมูกะทะหลังมอ", "icon": "🔥"},
	"market": {"label": "ตลาดกังไนท์", "icon": "🏮"},
	"home": {"label": "หอพัก", "icon": "🏠"},
	"cinema": {"label": "โรงหนังในห้าง", "icon": "🎬"},
	"park": {"label": "สวนสาธารณะริมบึง", "icon": "🌳"},
}
const TIPS := [
	"MMSE-Thai 2002 มี 11 ข้อ คะแนนเต็ม 30 — ต้องดูระดับการศึกษาของผู้ป่วยก่อนแปลผล",
	"ล้างมือ 7 ขั้นตอนก่อนและหลังสัมผัสผู้ป่วยทุกครั้ง",
	"แนะนำตัวและบอกวัตถุประสงค์ก่อนเริ่มประเมินเสมอ",
	"ผู้สูงอายุบางคนได้ยินไม่ชัด พูดช้า ๆ ชัด ๆ หันหน้าเข้าหาผู้ป่วย",
	"ข้อ 3 จำคำ 3 คำ: บอกให้ครบก่อน แล้วให้ผู้ป่วยทวนทันที",
	"พักผ่อนให้พอ กินข้าวให้ครบ — พยาบาลต้องดูแลตัวเองด้วยนะ",
	"เดินทางปลอดภัย ข้ามถนนตรงทางม้าลาย 🚸",
]

var to := "hospital"
var next := "outside"
var next_args := {}
var tod := "day"            # day · sunset · night
var bg: Backdrop
var fill: ProgressBar
var pct: Label
var _t := 0.0
var _ft := 0.0
var _done := false


func setup(args: Dictionary) -> void:
	to = args.get("to", "hospital")
	next = args.get("next", "outside")
	next_args = args.get("args", {})
	tod = args.get("tod", "day")


func _ready() -> void:
	bg = Backdrop.new()
	bg.to = to
	bg.tod = tod
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := UI.vbox(6)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 22
	add_child(top)
	var d: Dictionary = DESTS.get(to, DESTS.home)
	var head := UI.title("กำลังเดินทางไป %s %s" % [d.icon, d.label], 34, Color.WHITE, UI.INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(head)
	var tip := UI.frame("dialog", 12)
	tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tl := UI.label("💡 " + TIPS[randi() % TIPS.size()], 17, UI.INK_2, true)
	tip.add_child(tl)
	top.add_child(tip)

	# แถบความคืบหน้าด้านล่าง
	var bar := UI.frame("dialog", 12)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -20
	add_child(bar)
	var h := UI.hbox(12)
	bar.add_child(h)
	h.add_child(UI.label("🚶", 24))
	fill = ProgressBar.new()
	fill.custom_minimum_size = Vector2(620, 18)
	fill.show_percentage = false
	fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fill.add_theme_stylebox_override("background", UI.box(Color("dfe6ee"), UI.INK, 2, 0))
	fill.add_theme_stylebox_override("fill", UI.box(UI.GOLD, UI.INK, 2, 0))
	h.add_child(fill)
	h.add_child(UI.label(d.icon, 26))
	pct = UI.label("0%", 18, UI.INK, true)
	pct.custom_minimum_size.x = 52
	h.add_child(pct)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_ft += delta
	if _ft > 0.28:
		_ft = 0
		S.play("step")
	var k := clampf(_t / DUR, 0, 1)
	fill.value = k * 100.0
	pct.text = "%d%%" % int(k * 100)
	bg.set_progress(k)
	if k >= 1.0:
		_done = true
		S.play("ok")
		G.goto(next, next_args)

