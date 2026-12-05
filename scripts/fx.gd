class_name Fx
extends RefCounted
## แอนิเมชันแบบภาพขยายกลางจอ (await ได้ทุกอัน):
##   Fx.shower(parent, look)                 — อาบน้ำหลังม่าน น้ำไหลจากฝักบัว
##   Fx.eat(parent, look, kind, bites)       — กินทีละคำ (kind: kaprao · popcorn · icecream · moo_ping)
##   Fx.phone_movie(parent, genre, secs)     — ดูหนังในมือถือ
##   Fx.phone_game(parent) -> int            — มินิเกมในมือถือ (กดตอนดาวตกถึงเส้น)


static func _overlay(parent: Control, dim: float = 0.5) -> Array:
	var root := ColorRect.new()
	root.color = Color(0.06, 0.08, 0.16, 0.0)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(root)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	var v := UI.vbox(8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(v)
	v.modulate.a = 0.0
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "color:a", dim, 0.25)
	tw.tween_property(v, "modulate:a", 1.0, 0.25)
	return [root, v]

static func _close(root: Control) -> void:
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.3)
	await tw.finished
	root.queue_free()

static func _tex_rect(t: Texture2D, pos: Vector2, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = pos
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func _pop_text(stage: Control, text: String, at: Vector2, size: int = 26, col: Color = Color.WHITE) -> void:
	var l := UI.title(text, size, col, UI.INK)
	l.position = at
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", at.y - 40, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

static func _caption(v: Control, text: String) -> Label:
	var l := UI.title(text, 26, Color.WHITE, UI.BRAND)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l


# ============================================================
# อาบน้ำ
# ============================================================
static func shower(parent: Control, look: Dictionary) -> void:
	var tree := parent.get_tree()
	var o := _overlay(parent, 0.55)
	var root: Control = o[0]
	var v: Control = o[1]
	var frame := UI.frame("panel", 10)
	v.add_child(frame)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(480, 360)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(stage)
	stage.add_child(_tex_rect(Tex.bathroom(), Vector2.ZERO, Vector2(480, 360)))
	# ตัวเรา (เห็นแค่หัวไหล่ขึ้นไป) — ผมเปียก มีฟองแชมพู
	var l := look.duplicate()
	l.hat = "none"
	l.acc = "none"
	l.outfit = "pajama"
	var head := _tex_rect(Chars.portrait(l, "closed"), Vector2(186, 70), Vector2(120, 150))
	head.pivot_offset = Vector2(60, 140)
	stage.add_child(head)
	var foam := []
	for i in 5:
		var f := _tex_rect(Tex.puff(), Vector2(196 + i * 18, 64 + (i % 2) * 10), Vector2(30, 30))
		stage.add_child(f)
		foam.append(f)
	# ราวม่าน + ม่าน
	var rail := ColorRect.new()
	rail.color = Color("8a96a6")
	rail.position = Vector2(60, 162)
	rail.size = Vector2(380, 6)
	stage.add_child(rail)
	var cur := _tex_rect(Tex.curtain(), Vector2(64, 166), Vector2(368, 184))
	stage.add_child(cur)
	# น้ำจากฝักบัว
	var drops := []
	for i in 26:
		var d := _tex_rect(Tex.water_drop(), Vector2(0, -40), Vector2(6, 20))
		stage.add_child(d)
		drops.append(d)
		var x0 := randf_range(222, 266)
		var x1 := x0 + (x0 - 244) * 3.2 + randf_range(-10, 10)
		var tw := d.create_tween().set_loops()
		tw.tween_interval(randf_range(0.0, 0.6))
		tw.tween_property(d, "position", Vector2(x1, 200), randf_range(0.45, 0.7)).from(Vector2(x0, 46))
	# ไอน้ำบาง ๆ
	for i in 6:
		var p := _tex_rect(Tex.puff(), Vector2(randf_range(40, 400), 360), Vector2(90, 90))
		p.modulate = Color(1, 1, 1, 0.22)
		stage.add_child(p)
		var tw := p.create_tween().set_loops()
		tw.tween_property(p, "position:y", -90.0, randf_range(3.0, 4.5)).from(randf_range(250, 380))
	stage.move_child(cur, -1)
	var cap := _caption(v, "🚿 อาบน้ำ ~ ♪")
	var sway := head.create_tween().set_loops()
	sway.tween_property(head, "rotation", deg_to_rad(4), 0.35).set_trans(Tween.TRANS_SINE)
	sway.tween_property(head, "rotation", deg_to_rad(-4), 0.35).set_trans(Tween.TRANS_SINE)
	S.play("shower")
	for i in 6:
		_pop_text(stage, ["♪", "♫"][i % 2], Vector2(310 + (i % 3) * 14, 90), 26, Color("2f6fb8"))
		await tree.create_timer(0.45).timeout
	# ล้างฟองออก
	for f in foam:
		var tw: Tween = f.create_tween()
		tw.tween_property(f, "position:y", 170.0, 0.5)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 0.5)
	await tree.create_timer(0.5).timeout
	sway.kill()
	head.rotation = 0
	head.texture = Chars.portrait(l, "happy")
	cap.text = "✨ สดชื่น!"
	S.play("star")
	_pop_text(stage, "✨", Vector2(170, 70), 34, Color("ffd34d"))
	_pop_text(stage, "✨", Vector2(300, 80), 34, Color("ffd34d"))
	await tree.create_timer(0.9).timeout
	await _close(root)


# ============================================================
# กินข้าวทีละคำ
# ============================================================
static func eat(parent: Control, look: Dictionary, kind: String = "kaprao", bites: int = 3, caption: String = "") -> void:
	var tree := parent.get_tree()
	var o := _overlay(parent, 0.35)
	var root: Control = o[0]
	var v: Control = o[1]
	var frame := UI.frame("panel", 10)
	v.add_child(frame)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(340, 300)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(stage)
	var bg := ColorRect.new()
	bg.color = Color("fff4e2")
	bg.size = Vector2(340, 300)
	stage.add_child(bg)
	var face := _tex_rect(Chars.portrait(look, "normal"), Vector2(110, 6), Vector2(120, 150))
	stage.add_child(face)
	var table := ColorRect.new()
	table.color = Color("c9935e")
	table.position = Vector2(0, 236)
	table.size = Vector2(340, 64)
	stage.add_child(table)
	var fsz: Vector2 = Tex.meal(kind, 0).get_size() * 5.0
	var home := Vector2(170 - fsz.x * 0.5, 268 - fsz.y)
	var food := _tex_rect(Tex.meal(kind, 0), home, fsz)
	stage.add_child(food)
	var spoon: TextureRect = null
	if kind == "kaprao":
		spoon = _tex_rect(Tex.spoon(), Vector2(150, 220), Vector2(24, 56))
		stage.add_child(spoon)
	var cap := _caption(v, caption if caption != "" else "😋 ง่ำ ๆ")
	var mouth := Vector2(170, 80)
	for b in bites:
		# ตักขึ้นมาที่ปาก
		var mover: Control = spoon if spoon else food
		var start: Vector2 = mover.position
		var to := mouth - Vector2(mover.size.x * 0.5, 4) if spoon else mouth + Vector2(-fsz.x * 0.5, 20)
		face.texture = Chars.portrait(look, "oh")
		var tw := mover.create_tween()
		tw.tween_property(mover, "position", to, 0.28).set_trans(Tween.TRANS_SINE)
		await tw.finished
		S.play("chomp")
		var stage_i := clampi(int(ceil(3.0 * (b + 1) / bites)), 1, 3)
		food.texture = Tex.meal(kind, stage_i)
		_pop_text(stage, ["ง่ำ!", "อร่อย~", "หม่ำ ๆ"][b % 3], Vector2(232, 50), 24, Color("e0577a"))
		var tw2 := mover.create_tween()
		tw2.tween_property(mover, "position", start, 0.25).set_trans(Tween.TRANS_SINE)
		# เคี้ยว
		for c in 3:
			face.texture = Chars.portrait(look, "closed" if c % 2 == 0 else "happy")
			face.position.y = 6 + (2 if c % 2 == 0 else 0)
			await tree.create_timer(0.14).timeout
		face.position.y = 6
	face.texture = Chars.portrait(look, "happy")
	cap.text = "💕 อิ่มอร่อย!"
	for i in 3:
		_pop_text(stage, "💗", Vector2(120 + i * 50, 40 + (i % 2) * 14), 26, Color("ff6b8a"))
	S.play("star")
	await tree.create_timer(0.9).timeout
	await _close(root)


# ============================================================
# มือถือ: ดูหนัง / เล่นเกม
# ============================================================
static func _phone(v: Control) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(220, 400)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(holder)
	var screen := ColorRect.new()
	screen.color = Color("101422")
	screen.position = Vector2(15, 40)
	screen.size = Vector2(190, 320)
	screen.clip_contents = true
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(screen)
	holder.add_child(_tex_rect(Tex.phone_frame(), Vector2.ZERO, Vector2(220, 400)))
	return screen

const GENRE_T := {"comedy": "หนังตลก 😂", "horror": "หนังผี 👻", "romance": "หนังรัก 💕"}

static func phone_movie(parent: Control, genre: String, secs: float = 4.0) -> void:
	var tree := parent.get_tree()
	var o := _overlay(parent, 0.6)
	var root: Control = o[0]
	var v: Control = o[1]
	var screen := _phone(v)
	var mv := _tex_rect(Tex.movie_frame(genre, 0), Vector2(0, 110), Vector2(190, 101))
	screen.add_child(mv)
	var t := UI.label(GENRE_T.get(genre, "หนัง"), 16, Color.WHITE, true)
	t.position = Vector2(10, 10)
	screen.add_child(t)
	var bar := ColorRect.new()
	bar.color = Color("e0453a")
	bar.position = Vector2(10, 230)
	bar.size = Vector2(0, 4)
	screen.add_child(bar)
	var cap := _caption(v, "📱 ดูหนังในมือถือ")
	var n := int(secs / 0.18)
	var reacts := {"comedy": ["555", "😂", "ฮาาา"], "horror": ["😱", "กรี๊ด!", "😨"], "romance": ["🥹", "💕", "อุ๊ย~"]}
	for i in n:
		mv.texture = Tex.movie_frame(genre, i)
		bar.size.x = 170.0 * (i + 1) / n
		if i % 8 == 5:
			_pop_text(screen, reacts.get(genre, ["!"])[(i / 8) % 3], Vector2(60, 260), 24, Color.WHITE)
		await tree.create_timer(0.18).timeout
	cap.text = "จบแล้ว~ สนุกดี ✨"
	await tree.create_timer(0.6).timeout
	await _close(root)


## มินิเกมในมือถือ: ดาวตกลงมา กด Space / Enter / คลิก ตอนดาวอยู่ในแถบทอง — คืนคะแนน (0–6)
static func phone_game(parent: Control) -> int:
	var o := _overlay(parent, 0.6)
	var root: Control = o[0]
	var v: Control = o[1]
	var screen := _phone(v)
	var g := PhoneGame.new()
	g.size = screen.size
	screen.add_child(g)
	var cap := _caption(v, "🎮 กด Space / คลิก ตอนดาวถึงแถบทอง!")
	var score: int = await g.finished
	cap.text = "ได้ %d / %d ดาว %s" % [score, PhoneGame.ROUNDS, "🏆" if score >= 5 else ("👍" if score >= 3 else "😅")]
	await parent.get_tree().create_timer(1.0).timeout
	await _close(root)
	return score


class PhoneGame extends Control:
	signal finished(score: int)
	const ROUNDS := 6
	var y := 0.0
	var speed := 150.0
	var n := 0
	var score := 0
	var star: Label
	var zone: ColorRect
	var info: Label
	var done := false
	var cool := 0.0
	var auto := false   # ใช้ตอนทดสอบอัตโนมัติ

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var bg := ColorRect.new()
		bg.color = Color("1d2550")
		bg.size = size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		zone = ColorRect.new()
		zone.color = Color(1.0, 0.83, 0.3, 0.5)
		zone.position = Vector2(0, 250)
		zone.size = Vector2(size.x, 26)
		zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(zone)
		star = UI.title("⭐", 30, Color.WHITE, UI.INK)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(star)
		info = UI.label("", 15, Color.WHITE, true)
		info.position = Vector2(10, 8)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(info)
		_next()

	func _next() -> void:
		y = -30.0
		star.position = Vector2(randf_range(30, size.x - 60), y)
		info.text = "ดาว %d / %d   ·   ได้ %d" % [n + 1, ROUNDS, score]

	func _process(delta: float) -> void:
		if done:
			return
		cool = maxf(0.0, cool - delta)
		y += speed * delta
		star.position.y = y
		if auto and absf(y + 18 - 263) < 6:
			hit()
		if y > size.y:
			_result(false)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hit()
			accept_event()

	func _input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			hit()
			get_viewport().set_input_as_handled()

	func hit() -> void:
		if done or cool > 0:
			return
		cool = 0.2
		var c := y + 18
		_result(c > 244 and c < 282)

	func _result(ok: bool) -> void:
		n += 1
		if ok:
			score += 1
			S.play("star")
			zone.color = Color(0.4, 1.0, 0.5, 0.6)
		else:
			S.play("error")
			zone.color = Color(1.0, 0.4, 0.4, 0.6)
		var tw := zone.create_tween()
		tw.tween_property(zone, "color", Color(1.0, 0.83, 0.3, 0.5), 0.3)
		speed += 28.0
		if n >= ROUNDS:
			done = true
			info.text = "จบเกม! ได้ %d / %d" % [score, ROUNDS]
			finished.emit.call_deferred(score)
		else:
			_next()
