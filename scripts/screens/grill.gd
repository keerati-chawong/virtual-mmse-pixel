extends Control
## มินิเกม "แข่งกันย่างหมูกะทะ" กับเอยและน้ำหนาว (60 วินาที)
## คลิกเตาว่าง = วางหมู · คลิกหมูของเรา = พลิก · หมูสุกทั้งสองด้าน = คลิกกิน (แย่งของเพื่อนได้!)

const W := 320
const H := 180
const C := Vector2(160, 104)
const DOME_R := 44.0
const ROUND := 60.0
const DONE := 1.0
const PERFECT := 1.35
const BURN := 1.7
const NAMES := ["ฉัน", "เอย", "น้ำหนาว"]
const SEAT := [Vector2(160, 190), Vector2(-10, 90), Vector2(330, 90)]

var k := 4.0
var origin := Vector2.ZERO
var slices: Array = []        # {p, owner, c:[a,b], down, ready_t, eat_t}
var veggies: Array = []       # {p, t}
var smoke: Array = []
var sticks: Array = []        # {from, to, t, who}
var pops: Array = []          # ข้อความลอย {p, text, color, t}
var score := [0, 0, 0]
var eaten := [0, 0, 0]
var burnt := [0, 0, 0]
var time_left := ROUND
var running := false
var finished := false
var ai_t := [0.0, 0.8, 1.6]
var veg_t := 4.0
var looks: Array
var score_labels: Array = []
var timer_label: Label
var dlg: Dialog
var top: HBoxContainer
var help: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	var la := Chars.aoey()
	var ln := Chars.namnao()
	la.outfit = "casual"; la.bottom = "pants"
	ln.outfit = "casual"; ln.bottom = "skirt"
	looks = [G.cur_look(), la, ln]
	top = UI.hbox(14)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 10
	add_child(top)
	for i in [1, 0, 2]:
		var p := UI.frame("slot_on" if i == 0 else "dialog", 8)
		var h := UI.hbox(8)
		p.add_child(h)
		h.add_child(UI.pix(Chars.portrait(looks[i], "happy"), 1.6))
		var v := UI.vbox(0)
		v.add_child(UI.label(NAMES[i], 15, UI.INK_2, true))
		var s := UI.title("0", 26, Color.WHITE, UI.INK)
		v.add_child(s)
		h.add_child(v)
		score_labels.append([i, s])
		top.add_child(p)
		if i == 0:
			var tp := UI.frame("wood", 10)
			timer_label = UI.title("60", 34, Color.WHITE, Color("3b2414"))
			timer_label.custom_minimum_size.x = 70
			timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tp.add_child(timer_label)
			top.add_child(tp)
	help = UI.label("คลิกเตาว่าง = วางหมู   ·   คลิกหมูของเรา = พลิก   ·   หมูสุกสองด้าน ✨ = คลิกกิน (แย่งของเพื่อนได้!)   ·   คลิกผักในน้ำซุป = +1", 15, Color.WHITE, true)
	help.add_theme_constant_override("outline_size", 5)
	help.add_theme_color_override("font_outline_color", Color("2b1a10"))
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_bottom = -12
	add_child(help)
	dlg = Dialog.new()
	add_child(dlg)
	_intro.call_deferred()


func _intro() -> void:
	await dlg.say("เอย", "ร้านนี้หมูนุ่มมาก! มาแข่งกัน ใครได้กินเยอะสุดชนะ 🐷🔥", looks[1], "happy")
	await dlg.say("น้ำหนาว", "กติกา: วางหมูบนเตา พอด้านล่างสุก (แถบเขียว) ก็พลิก สุกครบสองด้านมีประกาย ✨ ค่อยกิน — ระวังไหม้นะ!", looks[2])
	await dlg.say("ฉัน", "ไม่แพ้หรอก! 😤", looks[0], "happy")
	dlg.close()
	for n in ["3", "2", "1", "เริ่ม!"]:
		_pop(C + Vector2(0, -60), n, Color("ffd34d"), 0.7, 3)
		S.play("blip" if n != "เริ่ม!" else "ok")
		await get_tree().create_timer(0.6).timeout
	running = true


# ============================================================
# เกม
# ============================================================
func _heat(p: Vector2) -> float:
	return lerpf(1.25, 0.8, clampf(p.distance_to(C) / DOME_R, 0, 1))

func _process(delta: float) -> void:
	k = maxf(1.0, floorf(minf(size.x / W, size.y / H)))
	origin = ((size - Vector2(W, H) * k) * 0.5).floor()
	if running:
		time_left -= delta
		if time_left <= 0:
			time_left = 0
			_finish()
		for s in slices:
			var d: int = s.down
			s.c[d] += delta * 0.52 * _heat(s.p)
			if _is_ready(s):
				s.ready_t += delta
			if randf() < delta * 5.0:
				smoke.append({"p": s.p + Vector2(randf_range(-5, 5), -2), "t": 0.0, "burnt": s.c[d] > BURN})
			if s.c[d] > BURN and not s.get("burn_said", false):
				s.burn_said = true
				_pop(s.p + Vector2(0, -10), "ไหม้!", Color("6a6a7a"))
				S.play("burnt")
		_ai(delta)
		veg_t -= delta
		if veg_t <= 0:
			veg_t = randf_range(4.0, 7.0)
			var a := randf() * TAU
			veggies.append({"p": C + Vector2(cos(a), sin(a) * 0.62) * 52.0, "t": 0.0, "kind": randi() % 3})
	for v in veggies:
		v.t += delta
	veggies = veggies.filter(func(v): return v.t < 6.0)
	for sm in smoke:
		sm.t += delta
		sm.p += Vector2(randf_range(-4, 4), -12) * delta
	smoke = smoke.filter(func(sm): return sm.t < 1.2)
	for st in sticks:
		st.t += delta
	sticks = sticks.filter(func(st): return st.t < 0.35)
	for pp in pops:
		pp.t += delta
		pp.p.y -= 10 * delta
	pops = pops.filter(func(pp): return pp.t < pp.get("life", 1.1))
	timer_label.text = str(int(ceil(time_left)))
	timer_label.add_theme_color_override("font_color", Color("ff8a8a") if time_left < 10 and running else Color.WHITE)
	for sl in score_labels:
		sl[1].text = str(score[sl[0]])
	queue_redraw()


func _is_ready(s: Dictionary) -> bool:
	return s.c[0] >= DONE and s.c[1] >= DONE


func _in_dome(p: Vector2) -> bool:
	return ((p - C) / Vector2(DOME_R, DOME_R * 0.72)).length() < 0.84

func _place(who: int, p: Vector2) -> bool:
	if not _in_dome(p):
		return false
	for s in slices:
		if s.p.distance_to(p) < 13:
			return false
	slices.append({"p": p, "owner": who, "c": [0.0, 0.0], "down": 0, "ready_t": 0.0})
	S.play("sizzle", randf_range(0.9, 1.15))
	return true


func _flip(s: Dictionary) -> void:
	s.down = 1 - s.down
	S.play("flip")


func _eat(who: int, s: Dictionary) -> void:
	slices.erase(s)
	var pts := 2
	var txt := "+2"
	var col := Color("7ee08a")
	if s.c[0] > BURN or s.c[1] > BURN:
		pts = -1
		txt = "ไหม้ ขม! -1"
		col = Color("a0a0b0")
		burnt[who] += 1
		S.play("burnt")
	elif s.c[0] <= PERFECT and s.c[1] <= PERFECT:
		pts = 3
		txt = "สุกกำลังดี! +3"
		col = Color("ffd34d")
		S.play("star")
	else:
		S.play("chomp")
	score[who] += pts
	eaten[who] += 1
	sticks.append({"from": SEAT[who], "to": s.p, "t": 0.0, "who": who})
	if who != 0 and s.owner == 0:
		_pop(s.p + Vector2(0, -12), "%s แย่งไป!" % NAMES[who], Color("ff9a9a"))
	elif who == 0 and s.owner != 0:
		_pop(s.p + Vector2(0, -12), "แย่ง%sได้! %s" % [NAMES[s.owner], txt], col)
		if pts > 0:
			_friend_line(s.owner, ["เฮ้ย! นั่นของเรานะ 😤", "ไวมากแก!", "คืนมาเลยนะ~"].pick_random())
	else:
		_pop(s.p + Vector2(0, -12), (NAMES[who] + " " if who != 0 else "") + txt, col)


var _line_cd := 0.0

func _friend_line(who: int, t: String) -> void:
	if _line_cd > 0:
		return
	_line_cd = 2.5
	_pop(SEAT[who].clamp(Vector2(30, 40), Vector2(290, 160)) + Vector2(0, -20), t, Color.WHITE, 1.8, 1)


func _ai(delta: float) -> void:
	_line_cd -= delta
	for who in [1, 2]:
		ai_t[who] -= delta
		if ai_t[who] > 0:
			continue
		var careless: bool = who == 1
		ai_t[who] = randf_range(0.45, 0.9) if careless else randf_range(0.6, 1.1)
		var mine := slices.filter(func(s): return s.owner == who)
		# กินของตัวเองที่สุกแล้ว
		for s in mine:
			if _is_ready(s) and s.ready_t > randf_range(0.2, 1.4 if careless else 0.6):
				_eat(who, s)
				return
		# พลิกด้านที่สุกแล้ว
		for s in mine:
			var d: int = s.down
			var want := DONE + (randf_range(0.0, 0.55) if careless else randf_range(0.0, 0.2))
			if s.c[d] >= want and s.c[1 - d] < DONE:
				_flip(s)
				return
		# แย่งของคนอื่นที่สุกแล้วถูกทิ้งไว้
		for s in slices:
			if s.owner != who and _is_ready(s) and s.ready_t > (1.6 if careless else 2.4) and randf() < 0.5:
				_eat(who, s)
				if s.owner == 0:
					_friend_line(who, ["ขอนะ~ 😋", "สุกแล้วไม่กิน เดี๋ยวไหม้นะ!", "หม่ำ!"].pick_random())
				return
		# วางหมูชิ้นใหม่
		if mine.size() < (3 if careless else 2):
			for tries in 8:
				var a := randf() * TAU
				var side := -1.0 if who == 1 else 1.0
				var p := C + Vector2(side * absf(cos(a)) * randf_range(10, 34), sin(a) * randf_range(6, 26))
				if _place(who, p):
					return


func _gui_input(e: InputEvent) -> void:
	if not running or dlg.visible:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = (e.position - origin) / k
		# ผักในน้ำซุป
		for v in veggies:
			if v.p.distance_to(p) < 8:
				veggies.erase(v)
				score[0] += 1
				G.add_mood(1)
				_pop(v.p + Vector2(0, -8), "กินผักด้วย +1", Color("9ef0a0"))
				S.play("chomp")
				return
		# หมูบนเตา (บนสุดก่อน)
		for i in range(slices.size() - 1, -1, -1):
			var s: Dictionary = slices[i]
			if absf(p.x - s.p.x) <= 8 and absf(p.y - s.p.y) <= 6:
				if _is_ready(s) or (s.c[0] > BURN or s.c[1] > BURN):
					_eat(0, s)
				elif s.owner == 0:
					_flip(s)
				else:
					_pop(s.p + Vector2(0, -10), "ของ%s ยังไม่สุก" % NAMES[s.owner], Color.WHITE, 0.8)
				return
		if slices.filter(func(s): return s.owner == 0).size() >= 4:
			_pop(p + Vector2(0, -8), "เต็มมือแล้ว! (สูงสุด 4 ชิ้น)", Color.WHITE, 0.9)
			return
		if not _place(0, p):
			if not _in_dome(p):
				_pop(p + Vector2(0, -8), "วางบนโดมเตานะ", Color.WHITE, 0.8)


func _pop(p: Vector2, t: String, c: Color, life: float = 1.1, big: int = 0) -> void:
	pops.append({"p": p, "text": t, "color": c, "t": 0.0, "life": life, "big": big})


func _finish() -> void:
	if finished:
		return
	finished = true
	running = false
	S.play("cheer")
	var best := 0
	for i in 3:
		if score[i] > score[best]:
			best = i
	var win: bool = score[0] >= score[1] and score[0] >= score[2]
	G.grill_best = maxi(G.grill_best, score[0])
	G.add_mood(15 if win else 10)
	G.set_flag("grill_score_%d" % score[0])
	G.flags["grill"] = {"score": score.duplicate(), "win": win}
	G.time_min = 20 * 60 + 30
	var v := UI.vbox(10)
	var rank := [0, 1, 2]
	rank.sort_custom(func(a, b): return score[a] > score[b])
	for i in 3:
		var who: int = rank[i]
		var row := UI.hbox(12)
		row.add_child(UI.label(["🥇", "🥈", "🥉"][i], 30))
		row.add_child(UI.pix(Chars.portrait(looks[who], "happy"), 1.6))
		var nl := UI.label(NAMES[who], 20, UI.INK, true)
		nl.custom_minimum_size.x = 110
		row.add_child(nl)
		row.add_child(UI.label("%d คะแนน · กิน %d ชิ้น%s" % [score[who], eaten[who], (" · ไหม้ %d" % burnt[who]) if burnt[who] > 0 else ""], 18, UI.INK_2))
		v.add_child(row)
	var msg := "🏆 เราชนะ! ราชาหมูกะทะประจำแก๊ง" if win else "อิ่มอร่อย แพ้ไม่เป็นไร ครั้งหน้าเอาใหม่!"
	v.add_child(UI.rich("[b]%s[/b]  [color=#e0577a]พลังใจ +%d[/color]" % [msg, 15 if win else 10], 19))
	var back := ColorRect.new()
	back.color = Color(0.08, 0.06, 0.04, 0.5)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(cc)
	var p := UI.frame("panel", 22)
	p.custom_minimum_size.x = 620
	cc.add_child(p)
	var pv := UI.vbox(14)
	p.add_child(pv)
	pv.add_child(UI.title("🔥 ผลการแข่งย่างหมูกะทะ", 28, UI.GOLD))
	pv.add_child(v)
	var row2 := UI.hbox(10)
	row2.alignment = BoxContainer.ALIGNMENT_END
	row2.add_child(UI.btn("อิ่มแล้ว กลับหอ 🏠", func():
		G.goto("travel", {"to": "home", "tod": "night", "next": "dorm", "args": {"mode": "night", "sub": "grill"}}), "primary", 18))
	pv.add_child(row2)


# ============================================================
# วาด (canvas 320×180 ขยายแบบ pixel)
# ============================================================
func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(origin + Vector2(floorf(x), floorf(y)) * k, Vector2(w, h) * k), c)

func _tex(t: Texture2D, p: Vector2) -> void:
	draw_texture_rect(t, Rect2(origin + p.floor() * k, t.get_size() * k), false)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b1a10"))
	_tex(Px.cached("grill_table", _table_img), Vector2.ZERO)
	# ผักในน้ำซุป
	for v in veggies:
		var c: Color = [Color("8fd06a"), Color("f2d35a"), Color("e8e0d0")][v.kind]
		var a: float = 1.0 if v.t < 5.0 else (6.0 - v.t)
		_r(v.p.x - 3, v.p.y - 2, 6, 4, Color(c, a))
		_r(v.p.x - 2, v.p.y - 3, 4, 1, Color(c.lightened(0.3), a))
	# หมู
	for s in slices:
		_draw_slice(s)
	for sm in smoke:
		var a: float = 0.5 * (1.0 - sm.t / 1.2)
		var col := Color(0.25, 0.25, 0.3, a + 0.2) if sm.burnt else Color(1, 1, 1, a)
		_r(sm.p.x, sm.p.y, 2, 2, col)
	# ตะเกียบ
	for st in sticks:
		var a: Vector2 = st.from.lerp(st.to, clampf(st.t / 0.15, 0, 1) if st.t < 0.15 else 1.0 - (st.t - 0.15) / 0.2)
		var c := Color("d9b48a")
		draw_line(origin + st.from * k, origin + a * k, c, k * 1.2)
		draw_line(origin + (st.from + Vector2(3, 0)) * k, origin + (a + Vector2(2, 1)) * k, c.darkened(0.15), k * 1.2)
	# ข้อความลอย
	var f: Font = UI.font_bold
	for pp in pops:
		var sz := int(k * (4.2 if pp.big == 0 else (8.0 if pp.big == 3 else 3.6)))
		var a := clampf(1.0 - (pp.t / pp.life - 0.6) / 0.4, 0, 1)
		var pos: Vector2 = origin + pp.p * k
		var w := f.get_string_size(pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string_outline(f, pos - Vector2(w * 0.5, 0), pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(k * 1.6), Color(0.1, 0.06, 0.04, a))
		draw_string(f, pos - Vector2(w * 0.5, 0), pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(pp.color, a))


func _cook_color(v: float) -> Color:
	if v < DONE:
		return Color("f4a3ae").lerp(Color("e8b48a"), v / DONE)
	if v < PERFECT:
		return Color("dca06a").lerp(Color("c88448"), (v - DONE) / (PERFECT - DONE))
	if v < BURN:
		return Color("a8642f").lerp(Color("5a3424"), (v - PERFECT) / (BURN - PERFECT))
	return Color("3a2a26")


func _draw_slice(s: Dictionary) -> void:
	var up: float = s.c[1 - s.down]
	var lean := _cook_color(up)
	var fat := lean.lerp(Color("fff4ea"), 0.65 if up < DONE else 0.35)
	if up >= BURN:
		fat = Color("4a3a36")
	var x: float = s.p.x - 8
	var y: float = s.p.y - 5
	var ow: Color = [Color("ffd34d"), Color("ff8aa0"), Color("8ad0ff")][s.owner]
	_r(x - 1, y - 1, 18, 12, Color(0.1, 0.06, 0.05, 0.9))
	_r(x, y, 16, 10, lean)
	_r(x, y + 2, 16, 2, fat)
	_r(x, y + 6, 16, 1, fat)
	_r(x + 1, y, 14, 1, lean.lightened(0.2))
	# แถบสีเจ้าของ + แถบความสุกด้านล่าง
	_r(x, y + 9, 16, 1, ow)
	var d: float = s.c[s.down]
	var bar := clampf(d / DONE, 0, 1)
	var bc := Color("7ee08a") if d >= DONE and d < PERFECT else (Color("ffb04d") if d >= PERFECT and d < BURN else Color("e0574f") if d >= BURN else Color("fbfbf7"))
	_r(x, y + 11, 16, 2, Color(0, 0, 0, 0.6))
	_r(x, y + 11, 16 * bar, 2, bc)
	if _is_ready(s) and up < BURN and d < BURN:
		var tw := fmod(Time.get_ticks_msec() / 250.0 + s.p.x, 2.0) < 1.0
		_r(x + 13, y - 3, 1, 3, Color("fff6c8") if tw else Color("ffd34d"))
		_r(x + 12, y - 2, 3, 1, Color("fff6c8") if tw else Color("ffd34d"))


func _table_img() -> Image:
	var img := Px.blank(W, H)
	img.fill(Color("8a5a3a"))
	for y in range(0, H, 12):
		Px.r(img, 0, y, W, 1, Color("6e4629"))
	Px.noise(img, 0, 0, W, H, 0.05, 0.25, 31)
	# จานผัก/หมูด้านข้าง
	for pl in [[40, 150], [280, 150], [46, 46], [274, 46]]:
		Px.ell(img, pl[0], pl[1], 22, 12, Color("e8eef4"))
		Px.ell(img, pl[0], pl[1], 18, 9, Color("fbfdff"))
	for i in 5:
		Px.r(img, 28 + i * 5, 146, 4, 8, Color("f4a3ae")); Px.r(img, 28 + i * 5, 148, 4, 1, Color("fff0ea"))
	for i in 6:
		Px.ell(img, 268 + (i % 3) * 8, 146 + (i / 3) * 6, 4, 3, Color("8fd06a") if i % 2 == 0 else Color("6fb85a"))
	Px.ell(img, 46, 46, 12, 6, Color("f2d35a")); Px.ell(img, 274, 46, 12, 6, Color("e8e0d0"))
	# เตา: ถ่านด้านนอก + ร่องน้ำซุป + โดม
	Px.ell(img, C.x, C.y + 4, 74, 50, Color("2b2b33"))
	Px.ell(img, C.x, C.y, 70, 46, Color("4a4a55"))
	Px.ell(img, C.x, C.y, 64, 41, Color("c9a46a"))
	Px.ell(img, C.x, C.y, 62, 39, Color("d9b47a"))
	for i in 14:
		var a := TAU * i / 14.0
		Px.ell(img, C.x + cos(a) * 54, C.y + sin(a) * 34, 2, 1.2, Color("e8c88a"))
	Px.ell(img, C.x, C.y, DOME_R + 3, DOME_R * 0.72 + 3, Color("3a3a44"))
	Px.ell(img, C.x, C.y, DOME_R, DOME_R * 0.72, Color("55555f"))
	Px.ell(img, C.x - 4, C.y - 4, DOME_R * 0.7, DOME_R * 0.5, Color("66666f"))
	Px.ell(img, C.x - 8, C.y - 8, DOME_R * 0.35, DOME_R * 0.25, Color("74747d"))
	for i in 18:
		var a := TAU * i / 18.0
		Px.line(img, int(C.x + cos(a) * 8), int(C.y + sin(a) * 6), int(C.x + cos(a) * (DOME_R - 2)), int(C.y + sin(a) * (DOME_R * 0.72 - 2)), Color("44444d"))
	Px.ell(img, C.x, C.y, 5, 4, Color("e8e0d0"))   # มันหมูบนยอดโดม
	return img
