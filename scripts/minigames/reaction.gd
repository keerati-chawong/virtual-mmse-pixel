class_name ReactionGame
extends MiniGame
## ดูหนัง: “รีแอคชันให้ทัน” — อารมณ์วิ่งมาตามฟิล์ม พอถึงวงกลมให้แตะปุ่มอารมณ์เดียวกัน

signal reacted(kind: int, ok: bool)

const FACES := ["😂", "😱", "🥹"]
const NAMES := ["ขำ", "ตกใจ", "ซึ้ง"]
const COLORS := [Color("ffc83a"), Color("8a6af0"), Color("ff7fa8")]
const COUNT := 18
const SPEED := 270.0
const GOOD := 0.19            # วินาทีที่คลาดเคลื่อนได้
const PERFECT := 0.08
const STRIP_H := 96.0

var genre := 0
var notes: Array = []         # {k, t, node}
var t := -1.6
var combo := 0
var buttons: Array[Button] = []
var info: Label
var ring: Control
var strip_y := 0.0
var hit_x := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var at := 0.8
	for i in COUNT:
		# หนังแนวไหน อารมณ์นั้นมาบ่อยกว่า
		var k := genre if rng.randf() < 0.5 else rng.randi_range(0, 2)
		notes.append({"k": k, "t": at})
		at += lerpf(1.05, 0.68, i / float(COUNT)) + (0.35 if i % 6 == 5 else 0.0)
	strip_y = size.y - 246.0
	hit_x = size.x * 0.5 - 330.0
	var strip := Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(0, strip_y)
	strip.size = Vector2(size.x, STRIP_H)
	strip.draw.connect(func():
		strip.draw_rect(Rect2(0, 0, size.x, STRIP_H), Color(0.07, 0.07, 0.13, 0.86))
		var off := fposmod(-t * SPEED, 36.0)
		for i in int(size.x / 36.0) + 2:
			for y in [7.0, STRIP_H - 17.0]:
				strip.draw_rect(Rect2(i * 36.0 - 36.0 + off, y, 18, 10), Color(0.93, 0.93, 0.86, 0.85)))
	add_child(strip)
	ring = Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = Vector2(hit_x, strip_y + STRIP_H * 0.5)
	ring.draw.connect(func():
		ring.draw_circle(Vector2.ZERO, 36, Color(1, 1, 1, 0.16))
		ring.draw_arc(Vector2.ZERO, 36, 0, TAU, 40, UI.GOLD, 5.0))
	add_child(ring)
	for n in notes:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kk: int = n.k
		c.draw.connect(func():
			c.draw_circle(Vector2.ZERO, 30, UI.INK)
			c.draw_circle(Vector2.ZERO, 27, COLORS[kk]))
		var l := UI.label(FACES[kk], 34)
		l.position = Vector2(-23, -26)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(l)
		add_child(c)
		n["node"] = c
	var row := UI.hbox(22)
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -22
	add_child(row)
	for i in 3:
		var b := UI.btn("%s  %s" % [FACES[i], NAMES[i]], Callable(), "", 32)
		b.custom_minimum_size = Vector2(236, 108)
		b.button_down.connect(hit.bind(i))
		row.add_child(b)
		buttons.append(b)
	info = UI.title("", 26, Color.WHITE, UI.INK)
	info.position = Vector2(28, strip_y - 50)
	add_child(info)


func _process(delta: float) -> void:
	if over:
		return
	t += delta
	get_child(0).queue_redraw()
	info.text = "คะแนน %d   %s" % [score, ("คอมโบ ×%d 🔥" % combo) if combo >= 3 else ""]
	for n in notes:
		if n.has("done"):
			continue
		var dt: float = n.t - t
		n.node.position = Vector2(hit_x + dt * SPEED, strip_y + STRIP_H * 0.5)
		if auto and dt < 0.02:
			hit(n.k)
		elif dt < -GOOD:
			_judge(n, false, "พลาด")
	if notes.all(func(n): return n.has("done")):
		end(COUNT * 2, int(COUNT * 1.4))


func hit(k: int) -> void:
	if over:
		return
	var tw := buttons[k].create_tween()
	tw.tween_property(buttons[k], "modulate", Color(1.25, 1.2, 0.9), 0.04)
	tw.tween_property(buttons[k], "modulate", Color.WHITE, 0.14)
	for n in notes:
		if n.has("done"):
			continue
		var dt: float = absf(n.t - t)
		if dt > GOOD:
			break                    # กดเร็วไป ยังไม่ถึงวง: ไม่คิดคะแนน
		if n.k != k:
			_judge(n, false, "คนละอารมณ์!")
		else:
			score += 2 if dt <= PERFECT else 1
			_judge(n, true, "เป๊ะ!" if dt <= PERFECT else "ทัน!")
		break


func _judge(n: Dictionary, ok: bool, text: String) -> void:
	n["done"] = true
	combo = combo + 1 if ok else 0
	S.play("star" if ok else "error", 1.0 + combo * 0.02)
	pop(text, Vector2(hit_x, strip_y - 20), UI.GOLD if ok else Color("ff9a9a"))
	var tw: Tween = n.node.create_tween().set_parallel(true)
	tw.tween_property(n.node, "modulate:a", 0.0, 0.25)
	tw.tween_property(n.node, "scale", Vector2.ONE * (1.7 if ok else 0.6), 0.25)
	reacted.emit(n.k, ok)


func _unhandled_key_input(e: InputEvent) -> void:
	var i := [KEY_1, KEY_2, KEY_3].find(key_of(e))
	if i < 0:
		i = [KEY_LEFT, KEY_DOWN, KEY_RIGHT].find(key_of(e))
	if i >= 0:
		hit(i)
		get_viewport().set_input_as_handled()
