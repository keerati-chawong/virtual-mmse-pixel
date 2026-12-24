class_name DeliveryGame
extends MiniGame
## เกมในเครื่องเกม: “ไรเดอร์ส่งยา” — ถนน 3 เลน แตะครึ่งบน/ล่างของจอเพื่อเปลี่ยนเลน เก็บกล่องยา หลบสิ่งกีดขวาง

const K := 4.0               # 1 พิกเซลในเกม = 4 พิกเซลจอ → จอ 160×100
const LANES := [52.0, 68.0, 84.0]
const DUR := 32.0
const X0 := 26.0
const NEED := 14

var lane := 1
var y := 68.0
var speed := 62.0
var t := 0.0
var spawn_t := 0.4
var things: Array = []        # {kind, lane, x}
var lives := 3
var hurt := 0.0
var scroll := 0.0
var _last_free := 1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if over:
		return
	t += delta
	hurt = maxf(0.0, hurt - delta)
	speed = 62.0 + t * 1.5
	scroll += speed * delta
	y = move_toward(y, LANES[lane], 150.0 * delta)
	spawn_t -= delta
	if spawn_t <= 0.0 and t < DUR - 2.5:
		_spawn()
	for th in things:
		th.x -= speed * delta
		if not th.has("hit") and absf(th.x - X0) < 9.0 and absf(LANES[th.lane] - y) < 8.0:
			th["hit"] = true
			_touch(th)
	things = things.filter(func(o): return o.x > -20.0 and not (o.has("hit") and o.kind == "pill"))
	if auto:
		_autoplay()
	if t >= DUR or lives <= 0:
		end(NEED, NEED - 4)
	queue_redraw()


## แถวละ 1 ชุด: เหลือเลนว่างอย่างน้อย 1 เลนเสมอ และห่างจากเลนว่างก่อนหน้าไม่เกิน 1 เลน
func _spawn() -> void:
	spawn_t = maxf(0.62, 1.05 - t * 0.012)
	var free := clampi(_last_free + randi_range(-1, 1), 0, 2)
	_last_free = free
	if randf() < 0.75:
		things.append({"kind": "pill", "lane": free, "x": 172.0})
	for l in 3:
		if l != free and randf() < 0.55:
			things.append({"kind": ["cone", "hole", "dog"].pick_random(), "lane": l, "x": 172.0 + randf_range(-4, 4)})


func _touch(th: Dictionary) -> void:
	var at := Vector2(X0 + 14, y - 26) * K
	if th.kind == "pill":
		score += 1
		S.play("star", 1.0 + score * 0.03)
		pop("+1", at, Color("8affb0"), 24)
	elif hurt <= 0.0:
		lives -= 1
		hurt = 1.2
		S.play("burnt")
		pop("โอ๊ย!", at, Color("ff9a9a"), 24)


func _autoplay() -> void:
	for l in [lane, clampi(lane - 1, 0, 2), clampi(lane + 1, 0, 2)]:
		if not things.any(func(o): return o.kind != "pill" and o.lane == l and o.x > X0 - 10 and o.x < X0 + 46):
			var want: int = l
			for o in things:
				if o.kind == "pill" and absi(o.lane - lane) <= 1 and o.x > X0 and o.x < X0 + 60:
					if not things.any(func(q): return q.kind != "pill" and q.lane == o.lane and q.x > X0 - 10 and q.x < X0 + 46):
						want = o.lane
			lane = want
			return


func move(d: int) -> void:
	if not over:
		lane = clampi(lane + d, 0, 2)
		S.play("blip2")


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		move(-1 if e.position.y < size.y * 0.5 else 1)
		accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := key_of(e)
	if k in [KEY_W, KEY_UP]:
		move(-1)
	elif k in [KEY_S, KEY_DOWN]:
		move(1)
	else:
		return
	get_viewport().set_input_as_handled()


func _tex(tx: Texture2D, x: float, foot: float, k: float = 1.0, m: Color = Color.WHITE) -> void:
	var s := tx.get_size() * k
	draw_texture_rect(tx, Rect2(Vector2(roundf(x - s.x * 0.5), roundf(foot - s.y)) * K, s * K), false, m)


func _draw() -> void:
	var r := func(x: float, yy: float, w: float, h: float, c: Color) -> void:
		draw_rect(Rect2(Vector2(x, yy) * K, Vector2(w, h) * K), c)
	# ฟ้ายามเย็นไล่สี + เมือง + พุ่มไม้
	for i in 10:
		r.call(0, i * 4, 160, 4, Color("3b2f7a").lerp(Color("ff9a7a"), i / 9.0))
	draw_circle(Vector2(118, 26) * K, 9 * K, Color("ffe0a0"))
	for i in 9:
		var bx := fposmod(i * 24.0 - scroll * 0.18, 216.0) - 28.0
		var h := 12.0 + (i * 7) % 13
		r.call(bx, 40 - h, 17, h, Color("4a3a78"))
		for w in 4:
			if (w + i) % 3:
				r.call(bx + 3 + (w % 2) * 7, 43 - h + (w / 2) * 5, 3, 2, Color("ffd36b"))
	for i in 12:
		draw_circle(Vector2(fposmod(i * 17.0 - scroll * 0.5, 204.0) - 20.0, 42) * K, 6 * K, Color("2f7a5a"))
	r.call(0, 42, 160, 58, Color("4d5168"))
	r.call(0, 42, 160, 2, Color("d8d4c8")); r.call(0, 90, 160, 2, Color("d8d4c8")); r.call(0, 92, 160, 8, Color("6abf5a"))
	for ly in [59.0, 75.0]:
		for i in 9:
			r.call(fposmod(i * 24.0 - scroll, 216.0) - 24.0, ly, 12, 1, Color("f2e6a8"))
	# เรียงวาดจากเลนบนลงล่าง
	for l in 3:
		for o in things:
			if o.lane != l:
				continue
			var fy: float = LANES[l] + 3
			match o.kind:
				"pill": _tex(_icon("pill"), o.x, fy - 1 + sin(t * 6.0 + o.x * 0.1), 1.0)
				"cone": _tex(_icon("cone"), o.x, fy)
				"hole": _tex(_icon("hole"), o.x, fy + 2)
				"dog": _tex(Tex.dog(false), o.x, fy, 0.55)
		if l == roundi((y - LANES[0]) / 16.0):
			var a := 1.0 if hurt <= 0.0 or int(hurt * 12.0) % 2 == 0 else 0.35
			_tex(Tex.moto_rider(Color("ff6b9a"), Color("fbfbf7"), Color("5fd0b0")), X0, y + 4 + int(t * 10.0) % 2, 0.62, Color(1, 1, 1, a))
	# แถบสถานะ
	r.call(0, 0, 160, 11, Color(0.08, 0.08, 0.18, 0.7))
	var f := UI.font_bold
	draw_string(f, Vector2(4, 8.4) * K, "💊 %d  (เป้า %d)" % [score, NEED], HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	draw_string(f, Vector2(62, 8.4) * K, "❤️".repeat(lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	r.call(100, 4, 54, 3, Color("2a2d48")); r.call(100, 4, 54.0 * clampf(t / DUR, 0, 1), 3, Color("5fe08a"))
	_tex(_icon("cross"), 100 + 54.0, 9.5)
	if t < 3.0:
		draw_string(f, Vector2(0, 30) * K, "แตะครึ่งบน = เลนบน   ·   แตะครึ่งล่าง = เลนล่าง", HORIZONTAL_ALIGNMENT_CENTER, 640, 22)


static func _icon(k: String) -> ImageTexture:
	return Px.cached("deliv_" + k, func():
		var img := Px.blank(16, 14)
		match k:
			"pill":
				Px.r(img, 2, 3, 12, 10, Color("fbfbf7")); Px.r(img, 2, 3, 12, 3, Color("5fd0b0"))
				Px.r(img, 7, 7, 2, 5, Color("e0453a")); Px.r(img, 5, 8, 6, 2, Color("e0453a"))
			"cone":
				Px.r(img, 2, 11, 12, 2, Color("e06a2a"))
				for y in 9:
					var w := 1 + y / 2
					Px.r(img, 8 - w, 2 + y, w * 2, 1, Color("fbfbf7") if y in [4, 5] else Color("ff8a3a"))
			"hole":
				Px.ell(img, 8, 9, 7, 3.4, Color("2a2c3c")); Px.ell(img, 8, 9.6, 5, 2, Color("181a26"))
			_:
				Px.r(img, 5, 3, 9, 9, Color("fbfbf7")); Px.r(img, 9, 4, 1, 7, Color("e0453a")); Px.r(img, 6, 7, 7, 1, Color("e0453a"))
		return Px.outline(img, Color("1a1c2e")) if k != "hole" else img)
