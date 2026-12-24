class_name MemoryGame
extends MiniGame
## เกมในเครื่องเกม: “จับคู่อุปกรณ์พยาบาล” — พลิกการ์ดทีละ 2 ใบ หาให้ครบ 6 คู่ ยิ่งพลิกน้อยยิ่งได้คะแนนมาก

const KINDS := [["🩺", "หูฟังแพทย์"], ["💉", "กระบอกฉีดยา"], ["💊", "ยาเม็ด"], ["🩹", "พลาสเตอร์"], ["🌡", "ปรอทวัดไข้"], ["🧤", "ถุงมือ"]]
const MAX := 12

var cards: Array[Button] = []
var open: Array[int] = []
var deck: Array[int] = []
var found := {}
var moves := 0
var lock_t := 0.0
var info: Label
var _seen := {}
var _auto_t := 0.6


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("2c4a7a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	info = UI.label("", 20, Color.WHITE, true)
	info.position = Vector2(18, 8)
	add_child(info)
	for i in KINDS.size():
		deck.append_array([i, i])
	deck.shuffle()
	for i in deck.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(140, 106)
		b.position = Vector2(20 + (i % 4) * 153, 44 + (i / 4) * 116)
		b.pivot_offset = b.size * 0.5
		b.pressed.connect(tap.bind(i))
		add_child(b)
		cards.append(b)
		_paint(i, false)
	_info()


func _info() -> void:
	info.text = "จับคู่ได้ %d / %d   ·   พลิกไป %d ครั้ง" % [found.size(), KINDS.size(), moves]


func _paint(i: int, up: bool) -> void:
	var b := cards[i]
	UI.clear(b)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UI.tbox("slot_on" if found.has(deck[i]) else ("panel" if up else "btn"), 6))
	b.text = ""
	if not up:
		b.text = "✚"
		b.add_theme_font_size_override("font_size", 38)
		b.add_theme_color_override("font_color", Color("9fd0ff"))
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		return
	for part in [[KINDS[deck[i]][0], 44, 6, 62], [KINDS[deck[i]][1], 17, 70, 28]]:
		var l := UI.label(part[0], part[1], UI.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, part[2])
		l.size = Vector2(140, part[3])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)


func _flip(i: int, up: bool) -> void:
	var tw := cards[i].create_tween()
	tw.tween_property(cards[i], "scale:x", 0.0, 0.08)
	tw.tween_callback(_paint.bind(i, up))
	tw.tween_property(cards[i], "scale:x", 1.0, 0.1)


func tap(i: int) -> void:
	if over or lock_t > 0.0 or i in open or found.has(deck[i]):
		return
	S.play("flip")
	open.append(i)
	_seen[i] = deck[i]
	_flip(i, true)
	if open.size() < 2:
		return
	moves += 1
	lock_t = 0.75
	if deck[open[0]] == deck[open[1]]:
		found[deck[i]] = true
		lock_t = 0.35


func _process(delta: float) -> void:
	if over:
		return
	if lock_t > 0.0:
		lock_t -= delta
		if lock_t <= 0.0:
			var ok := deck[open[0]] == deck[open[1]]
			S.play("star" if ok else "blip2")
			for i in open:
				if ok:
					_paint(i, true)
				else:
					_flip(i, false)
			open.clear()
			_info()
			if found.size() == KINDS.size():
				score = clampi(MAX + 7 - moves, 3, MAX)      # พลิกไม่เกิน 7 ครั้ง = เต็ม
				end(MAX, 7)
		return
	if auto:
		_auto_t -= delta
		if _auto_t <= 0.0:
			_auto_t = 0.25
			tap(_auto_pick())


func _auto_pick() -> int:
	if open.size() == 1:
		for i in _seen:
			if i != open[0] and _seen[i] == deck[open[0]]:
				return i
	else:
		for i in _seen:
			for j in _seen:
				if i != j and _seen[i] == _seen[j] and not found.has(_seen[i]):
					return i
	return range(deck.size()).filter(func(i): return not _seen.has(i) and not i in open).pick_random()

