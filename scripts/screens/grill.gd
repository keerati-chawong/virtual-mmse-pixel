extends Control
## มินิเกม "แข่งกันย่างหมูกะทะ" กับเอยและน้ำหนาว — กดปุ่มเดียว!
## เข็มหมุนรอบเตา กด Space / คลิก ตอนเข็มอยู่ใน "โซนสุก" (เขียว) · โดนโซนทอง = สุกกำลังดี
## หมู 1 ชิ้น = กด 2 จังหวะ: พลิก → กิน · ปล่อยเข็มเลยโซน = ไหม้ · ยิ่งต่อคอมโบ เข็มยิ่งเร็ว

const W := 320
const H := 180
const C := Vector2(160, 104)
const DOME_R := 44.0
const RING_R := 62.0
const ROUND := 45.0
const NAMES := ["ฉัน", "เอย", "น้ำหนาว"]
const SEAT := [Vector2(160, 190), Vector2(-10, 90), Vector2(330, 90)]

var k := 4.0
var origin := Vector2.ZERO
var score := [0, 0, 0]
var eaten := [0, 0, 0]
var burnt := [0, 0, 0]
var perfects := 0
var time_left := ROUND
var running := false
var finished := false
var looks: Array
var score_labels: Array = []
var timer_label: Label
var dlg: Dialog
var top: HBoxContainer
var help: Label

# ---- วงล้อจังหวะ ----
var needle := 0.0          # มุมเข็ม (เรเดียน, 0 = ขวา, หมุนตามเข็มนาฬิกา)
var speed := 2.6           # เรเดียน/วินาที
var zone0 := 0.0           # มุมเริ่มโซนสุก
var zone_w := 0.9          # ความกว้างโซนสุก
var gold_w := 0.28         # ความกว้างโซนทอง (อยู่กลางโซนสุก)
var stage := 0             # 0 = รอพลิก · 1 = รอกิน
var cook := [0.0, 0.0]     # สีด้านล่าง/บน ของชิ้นของเรา (0 ดิบ → 1 สุก → 2 ไหม้)
var combo := 0
var wait_t := 0.0          # หน่วงหลังกด (โชว์ผล)
var flash := 0.0
var flash_c := Color.WHITE
var travelled := 0.0       # เข็มหมุนไปแล้วเท่าไหร่ในจังหวะนี้

# ---- เพื่อน (AI) + เอฟเฟกต์ ----
var ai_t := [0.0, 2.6, 3.4]
var friend_slices: Array = []   # {p, owner, t}
var smoke: Array = []
var sticks: Array = []
var pops: Array = []
var veggies: Array = []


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
		var sl := UI.title("0", 26, Color.WHITE, UI.INK)
		v.add_child(sl)
		h.add_child(v)
		score_labels.append([i, sl])
		top.add_child(p)
		if i == 0:
			var tp := UI.frame("wood", 10)
			timer_label = UI.title("45", 34, Color.WHITE, Color("3b2414"))
			timer_label.custom_minimum_size.x = 70
			timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tp.add_child(timer_label)
			top.add_child(tp)
	help = UI.label("กด  Space  หรือ  คลิก  ตอนเข็มอยู่ในโซนเขียว   ·   โซนทอง = สุกกำลังดี ✨   ·   ปล่อยเลยโซน = ไหม้!", 16, Color.WHITE, true)
	help.add_theme_constant_override("outline_size", 5)
	help.add_theme_color_override("font_outline_color", Color("2b1a10"))
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_bottom = -12
	add_child(help)
	dlg = Dialog.new()
	add_child(dlg)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		veggies.append({"p": C + Vector2(cos(a), sin(a) * 0.62) * 54.0, "kind": i % 3})
	_new_check(true)
	_intro.call_deferred()


func _intro() -> void:
	await dlg.say("เอย", "ร้านนี้หมูนุ่มมาก! มาแข่งกัน ใครได้กินเยอะสุดชนะ 🐷🔥", looks[1], "happy")
	await dlg.say("น้ำหนาว", "กติกาง่าย ๆ: ดูเข็มที่หมุนรอบเตา พอเข็มเข้า[b]โซนเขียว[/b]ก็กด [b]Space[/b] (หรือคลิก) — กดครั้งแรกพลิก กดครั้งที่สองกิน!", looks[2])
	await dlg.say("เอย", "โดน[b]โซนทอง[/b]ได้คะแนนเยอะสุด แต่ถ้าปล่อยเข็มเลยโซนไป หมูไหม้นะ 😆", looks[1])
	await dlg.say("ฉัน", "ไม่แพ้หรอก! 😤", looks[0], "happy")
	dlg.close()
	for n in ["3", "2", "1", "เริ่ม!"]:
		_pop(C + Vector2(0, -36), n, Color("ffd34d"), 0.7, 3)
		S.play("blip" if n != "เริ่ม!" else "ok")
		await get_tree().create_timer(0.6).timeout
	_new_check(true)
	running = true


# ============================================================
# วงล้อจังหวะ
# ============================================================
## ตั้งจังหวะใหม่: เข็มเริ่มที่ด้านบน โซนสุกอยู่ข้างหน้า (สุ่มตำแหน่ง ยิ่งคอมโบยิ่งแคบ)
func _new_check(new_slice: bool = false) -> void:
	if new_slice:
		stage = 0
		cook = [0.0, 0.0]
	needle = -PI * 0.5
	travelled = 0.0
	var tight := clampf(combo / 10.0, 0.0, 1.0)
	zone_w = lerpf(1.0, 0.55, tight)
	gold_w = lerpf(0.32, 0.18, tight)
	zone0 = needle + randf_range(1.6, 4.0)
	speed = minf(2.5 + combo * 0.22, 6.2)


func _rel() -> float:
	return fposmod(needle - zone0, TAU)


func _press() -> void:
	if not running or wait_t > 0 or dlg.visible:
		return
	var r := _rel()
	var mid := zone_w * 0.5
	if r <= zone_w:
		var gold := absf(r - mid) <= gold_w * 0.5
		_hit(gold)
	else:
		# กดก่อนถึงโซน = ยังดิบ (เสียคอมโบ แต่ชิ้นยังอยู่)
		combo = 0
		_pop(C + Vector2(0, -30), "ยังดิบอยู่เลย!", Color("ffb0b8"))
		S.play("error")
		_flash(Color("ff8a8a"))
		wait_t = 0.35
		_new_check(false)


func _hit(gold: bool) -> void:
	combo += 1
	var pts := 2 if gold else 1
	if gold:
		perfects += 1
	if combo > 0 and combo % 5 == 0:
		pts += 2
		_pop(C + Vector2(0, -46), "คอมโบ %d! ไฟแรง 🔥 +2" % combo, Color("ffa04d"), 1.2, 1)
	score[0] += pts
	cook[stage] = 1.0 if gold else 0.85
	_flash(Color("ffd34d") if gold else Color("7ee08a"))
	if stage == 0:
		S.play("flip")
		_pop(C + Vector2(0, -30), ("พลิกพอดีเป๊ะ! +%d" if gold else "พลิกแล้ว +%d") % pts, Color("ffd34d") if gold else Color("9ef0a0"))
		stage = 1
		wait_t = 0.3
		_new_check(false)
	else:
		S.play("star" if gold else "chomp")
		eaten[0] += 1
		sticks.append({"from": SEAT[0], "to": C, "t": 0.0, "who": 0})
		_pop(C + Vector2(0, -30), ("สุกกำลังดี! อร่อย +%d" if gold else "หม่ำ! +%d") % pts, Color("ffd34d") if gold else Color("9ef0a0"))
		wait_t = 0.45
		_new_check(true)


func _burn() -> void:
	combo = 0
	burnt[0] += 1
	cook[stage] = 2.0
	S.play("burnt")
	_flash(Color("6a6a7a"))
	_pop(C + Vector2(0, -30), "ไหม้! ปล่อยเลยโซนไป 😭", Color("c0c0cc"))
	for i in 6:
		smoke.append({"p": C + Vector2(randf_range(-8, 8), -4), "t": 0.0, "burnt": true})
	wait_t = 0.7
	_new_check(true)


func _flash(c: Color) -> void:
	flash = 1.0
	flash_c = c


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		if running and not dlg.visible:
			_press()
			get_viewport().set_input_as_handled()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_press()


# ============================================================
# เพื่อน (AI): กินเป็นระยะ ๆ คะแนนสุ่ม (เอยใจร้อน ไหม้บ่อยกว่า)
# ============================================================
func _ai(delta: float) -> void:
	for who in [1, 2]:
		ai_t[who] -= delta
		if ai_t[who] > 0:
			continue
		var careless: bool = who == 1
		ai_t[who] = randf_range(2.2, 3.4) if careless else randf_range(2.6, 3.6)
		var roll := randf()
		var side := -1.0 if who == 1 else 1.0
		var at := C + Vector2(side * randf_range(18, 30), randf_range(-12, 12))
		if roll < (0.2 if careless else 0.1):
			burnt[who] += 1
			_pop(at + Vector2(0, -10), "%s ไหม้!" % NAMES[who], Color("c0c0cc"))
			for i in 3:
				smoke.append({"p": at + Vector2(randf_range(-5, 5), -2), "t": 0.0, "burnt": true})
		else:
			var pts := 4 if roll > (0.8 if careless else 0.7) else (3 if roll > 0.45 else 2)
			score[who] += pts
			eaten[who] += 1
			sticks.append({"from": SEAT[who], "to": at, "t": 0.0, "who": who})
			_pop(at + Vector2(0, -10), "%s +%d" % [NAMES[who], pts], Color("ff9ab0") if who == 1 else Color("9ad4ff"))


func _process(delta: float) -> void:
	k = maxf(1.0, floorf(minf(size.x / W, size.y / H)))
	origin = ((size - Vector2(W, H) * k) * 0.5).floor()
	flash = maxf(0.0, flash - delta * 3.0)
	if running:
		time_left -= delta
		if time_left <= 0:
			time_left = 0
			_finish()
		if wait_t > 0:
			wait_t -= delta
		else:
			var step := speed * delta
			needle += step
			travelled += step
			cook[stage] = minf(cook[stage] + delta * 0.25, 0.95)
			# เลยโซนไปแล้ว = ไหม้
			var past := fposmod(zone0 + zone_w + 0.12 - (-PI * 0.5), TAU)
			if travelled > past:
				_burn()
		_ai(delta)
		if randf() < delta * 4.0:
			smoke.append({"p": C + Vector2(randf_range(-10, 10), -4), "t": 0.0, "burnt": false})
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
	var coins: int = int(Prof.COIN_RULES.grill_win if win else Prof.COIN_RULES.grill_play)
	Prof.add_coins(coins)
	if win:
		Prof.unlock("grill_king")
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
	v.add_child(UI.rich("[b]%s[/b]  [color=#e0577a]พลังใจ +%d[/color]\nสุกกำลังดี (โซนทอง) %d ครั้ง   ·   [color=#a8740c]🪙 +%d เหรียญ[/color]" % [msg, 15 if win else 10, perfects, coins], 19))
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

func _arc(a0: float, a1: float, r: float, w: float, c: Color) -> void:
	draw_arc(origin + C * k, r * k, a0, a1, maxi(8, int((a1 - a0) * 24)), c, w * k)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b1a10"))
	_tex(Px.cached("grill_table", _table_img), Vector2.ZERO)
	for v in veggies:
		var c: Color = [Color("8fd06a"), Color("f2d35a"), Color("e8e0d0")][v.kind]
		_r(v.p.x - 3, v.p.y - 2, 6, 4, c)
		_r(v.p.x - 2, v.p.y - 3, 4, 1, c.lightened(0.3))
	# ชิ้นหมูของเพื่อน (ประดับข้างเตา)
	for who in [1, 2]:
		var side := -1.0 if who == 1 else 1.0
		for j in 2:
			_draw_slice(C + Vector2(side * (24 + j * 2), -8 + j * 16), fmod(Time.get_ticks_msec() / 4000.0 + who * 0.3 + j * 0.5, 1.0) * 1.1, [Color("ff8aa0"), Color("8ad0ff")][who - 1], 0.8)
	# ชิ้นของเรา ตรงกลางโดม (ใหญ่)
	_draw_slice(C + Vector2(0, -2), cook[stage] if stage == 0 else cook[1], Color("ffd34d"), 1.4)
	for sm in smoke:
		var a: float = 0.5 * (1.0 - sm.t / 1.2)
		_r(sm.p.x, sm.p.y, 2, 2, Color(0.25, 0.25, 0.3, a + 0.2) if sm.burnt else Color(1, 1, 1, a))
	# ---- วงล้อจังหวะ ----
	_arc(0, TAU, RING_R, 7, Color(0.1, 0.06, 0.04, 0.75))
	_arc(0, TAU, RING_R, 5, Color("4a3a30"))
	_arc(zone0, zone0 + zone_w, RING_R, 5, Color("5fc46a"))
	var gm := zone0 + zone_w * 0.5
	_arc(gm - gold_w * 0.5, gm + gold_w * 0.5, RING_R, 7, Color("ffd34d"))
	_arc(zone0 + zone_w, zone0 + zone_w + 0.12, RING_R, 5, Color("e0574f"))
	if flash > 0:
		_arc(0, TAU, RING_R + 4, 2, Color(flash_c, flash))
	var tip := C + Vector2(cos(needle), sin(needle)) * (RING_R + 5)
	var base := C + Vector2(cos(needle), sin(needle)) * (RING_R - 7)
	draw_line(origin + base * k, origin + tip * k, Color("2b1a10"), 4 * k)
	draw_line(origin + base * k, origin + tip * k, Color("fff6e6"), 2 * k)
	draw_circle(origin + tip * k, 2.5 * k, Color("fff6e6"))
	# ป้ายจังหวะตอนนี้
	var f: Font = UI.font_bold
	if running:
		var lab := "พลิก!" if stage == 0 else "กิน!"
		var sz := int(k * 6.5)
		var w := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var pos := origin + (C + Vector2(0, 30)) * k - Vector2(w * 0.5, 0)
		draw_string_outline(f, pos, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(k * 1.6), Color("2b1a10"))
		draw_string(f, pos, lab, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("ffd34d") if stage == 1 else Color.WHITE)
		if combo >= 2:
			var ct := "คอมโบ x%d" % combo
			var cw := f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(k * 3.4)).x
			var cp := origin + (C + Vector2(0, 40)) * k - Vector2(cw * 0.5, 0)
			draw_string_outline(f, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(k * 3.4), int(k * 1.4), Color("2b1a10"))
			draw_string(f, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, int(k * 3.4), Color("ffa04d"))
	# ตะเกียบ
	for st in sticks:
		var a: Vector2 = st.from.lerp(st.to, clampf(st.t / 0.15, 0, 1) if st.t < 0.15 else 1.0 - (st.t - 0.15) / 0.2)
		var c := Color("d9b48a")
		draw_line(origin + st.from * k, origin + a * k, c, k * 1.2)
		draw_line(origin + (st.from + Vector2(3, 0)) * k, origin + (a + Vector2(2, 1)) * k, c.darkened(0.15), k * 1.2)
	# ข้อความลอย
	for pp in pops:
		var sz := int(k * (4.2 if pp.big == 0 else (8.0 if pp.big == 3 else 3.6)))
		var a := clampf(1.0 - (pp.t / pp.life - 0.6) / 0.4, 0, 1)
		var pos: Vector2 = origin + pp.p * k
		var w := f.get_string_size(pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string_outline(f, pos - Vector2(w * 0.5, 0), pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(k * 1.6), Color(0.1, 0.06, 0.04, a))
		draw_string(f, pos - Vector2(w * 0.5, 0), pp.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(pp.color, a))


## ชิ้นหมู: v = ความสุก 0 ดิบ → 1 สุก → 2 ไหม้
func _cook_color(v: float) -> Color:
	if v < 1.0:
		return Color("f4a3ae").lerp(Color("d89a62"), v)
	if v < 1.5:
		return Color("d89a62").lerp(Color("b8743c"), (v - 1.0) * 2.0)
	return Color("3a2a26")

func _draw_slice(p: Vector2, v: float, owner_c: Color, scale_: float = 1.0) -> void:
	var lean := _cook_color(v)
	var fat := lean.lerp(Color("fff4ea"), 0.6 if v < 1.0 else 0.35)
	if v >= 1.5:
		fat = Color("4a3a36")
	var w := 16.0 * scale_
	var h := 10.0 * scale_
	var x := p.x - w * 0.5
	var y := p.y - h * 0.5
	_r(x - 1, y - 1, w + 2, h + 2, Color(0.1, 0.06, 0.05, 0.9))
	_r(x, y, w, h, lean)
	_r(x, y + h * 0.22, w, maxf(1, h * 0.18), fat)
	_r(x, y + h * 0.62, w, 1, fat)
	_r(x + 1, y, w - 2, 1, lean.lightened(0.2))
	_r(x, y + h - 1, w, 1, owner_c)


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
