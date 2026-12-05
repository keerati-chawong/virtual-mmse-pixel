extends Diorama
## โรงหนัง (กับเอยและน้ำหนาว): เลือกเรื่อง → เดินไปนั่ง → ไฟดับ หนังฉาย กินป๊อปคอร์น → กลับหอ

var hudc: Hud
var friends: Array[Walker] = []
var screen: MeshInstance3D
var screen_light: OmniLight3D
var house_lights: Array = []
var genre := "comedy"
var playing := false
var seated := false
var _ft := 0.0
var _f := 0
const ROWS := [-1.6, -0.6, 0.4, 1.4]     # z ของแต่ละแถว (หน้า → หลัง)
const MY_ROW := 0.4


func build() -> void:
	G.time_min = maxi(G.time_min, 18 * 60 + 50)
	env.background_color = Color("0e0c18")
	env.ambient_light_color = Color("d0c0e0")
	env.ambient_light_energy = 0.45
	sun.light_energy = 0.0
	cam_offset = Vector3(0, 3.6, 12.5)
	cam_clamp = Rect2(-2.0, 0.6, 4.0, 1.0)
	cam_y = 2.2
	post.set_shader_parameter("focus_center", 0.5)

	box(Vector3(30, 0.3, 9), Vector3(0, -0.15, 0), mat(Tex.fabric(Color("3a2440"), Color("44304a"), 4), 32), false)
	walk_floor(Vector2(14, 5), Vector3(0, 0, 0.4))
	block(Vector3(14, 2, 0.2), Vector3(0, 1, 3.0))
	block(Vector3(0.2, 2, 5), Vector3(-6.6, 1, 0.4))
	block(Vector3(0.2, 2, 5), Vector3(6.6, 1, 0.4))
	# ผนังผ้า + จอ
	var wall_m := mat(Tex.fabric(Color("5a2a3a"), Color("642f40"), 6), 32)
	box(Vector3(30, 9.0, 0.2), Vector3(0, 4.5, -3.4), wall_m)
	for x in [-7.5, 7.5]:
		box(Vector3(0.2, 9.0, 8), Vector3(x, 4.5, 0), wall_m, false)
	box(Vector3(7.4, 3.6, 0.1), Vector3(0, 2.4, -3.28), flat(Color("15121e")), false)
	screen = quad(Tex.movie_frame("comedy", 0), Vector3(0, 2.4, -3.2), 0, 9.6, true)
	screen.material_override.albedo_color = Color(0.55, 0.55, 0.6)
	screen_light = omni(Vector3(0, 2.4, -2.2), Color("cfe4ff"), 0.0, 7.0)
	# ม่านแดงข้างจอ
	for x in [-4.1, 4.1]:
		box(Vector3(0.8, 4.2, 0.2), Vector3(x, 2.4, -3.15), mat(Tex.fabric(Color("b8323a"), Color("c8424a"), 3), 32), false)
	# แถวที่นั่ง + คนดูคนอื่น (นั่งหันหลังให้กล้อง)
	var r := RandomNumberGenerator.new()
	r.seed = 42
	for z in ROWS:
		for i in 13:
			var x := -4.8 + i * 0.8
			if z == MY_ROW and absf(x) < 1.3:
				prop(Tex.cinema_seat(Color("c8424a")), Vector3(x, -0.05, z), 0.04)
				continue
			if r.randf() < 0.35 and absf(x) > 0.5:
				var l := {"hair": ["short", "long", "bob", "pony", "bun"][r.randi() % 5], "hair_c": r.randi() % 5, "skin": r.randi() % 4,
					"eyes": 0, "outfit": ["casual", "dress", "student"][r.randi() % 3], "bottom": "pants", "hat": "none"}
				var w := npc(l, Vector3(x, -0.32, z - 0.12), "up")
				w.collision_layer = 0
				w.collision_mask = 0
			prop(Tex.cinema_seat(), Vector3(x, -0.05, z), 0.04)
		if z < MY_ROW:
			block(Vector3(11.0, 1, 0.5), Vector3(-0.6, 0.5, z))
	# ไฟขั้นบันไดทางเดินขวา + ไฟเพดาน
	for z in ROWS:
		box(Vector3(0.3, 0.04, 0.1), Vector3(5.6, 0.03, z + 0.4), flat(Color("ffd36b")), false)
	for x in [-5.0, 0.0, 5.0]:
		house_lights.append(omni(Vector3(x, 3.6, 0.6), Color("ffd8a8"), 0.9, 5.0))
	board("EXIT", Vector3(6.4, 2.6, -3.27), Vector2(0.7, 0.26), Color("2e9a62"), 12)
	add_item("seat", "ที่นั่ง F 6–8 (ของเรา)", AABB(Vector3(-1.3, 0, MY_ROW - 0.2), Vector3(2.6, 1.0, 0.5)), Vector3(0.0, 0, MY_ROW + 0.6), true)

	spawn_player(Vector3(5.6, 0, 2.2), G.cur_look())
	player.face("up")
	var la := Chars.aoey()
	var ln := Chars.namnao()
	la.outfit = "casual"
	ln.outfit = "dress"
	friends = [npc(la, Vector3(5.0, 0, 2.5), "up"), npc(ln, Vector3(6.1, 0, 2.6), "up")]
	for f in friends:
		f.collision_layer = 0
		f.collision_mask = 0
	hudc = Hud.new()
	hud.add_child(hudc)
	_refresh()


func _refresh() -> void:
	hudc.set_quest("🎬 ดูหนังกับเพื่อน", "", [
		["เลือกเรื่องที่จะดู", G.flags.has("movie")],
		["เดินไปนั่งที่นั่ง F 6–8", seated],
		["ดูหนังให้จบ", false],
	])


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.8)
	await tw.finished
	unlock()
	var me := G.cur_look()
	await dlg.say("เอย", "ถึงแล้ว~ ซื้อป๊อปคอร์นถังใหญ่มาแล้วนะ 🍿", friends[0].look, "happy")
	var c := await dlg.choose("น้ำหนาว", "คืนนี้ดูเรื่องไหนดี โหวตเลย!", ["หนังตลก 😂", "หนังผี 👻", "หนังรัก 💕"], friends[1].look)
	genre = ["comedy", "horror", "romance"][c]
	G.flags["movie"] = genre
	var react: String = {"comedy": "เอาตลก! ขำให้หายเหนื่อย 😆", "horror": "หนังผีเหรอ... ได้ เดี๋ยวกอดแขนแกไว้ 😨", "romance": "หนังรัก~ เตรียมทิชชู่ไว้เลย 🥹"}[genre]
	await dlg.say("เอย", react, friends[0].look, "happy")
	await dlg.say("ฉัน", "ที่นั่งเราอยู่แถว F ตรงกลาง ไปนั่งกัน~", me, "happy")
	dlg.close()
	screen.material_override.albedo_texture = Tex.movie_frame(genre, 0)
	_refresh()


func on_item(id: String) -> void:
	if id != "seat" or seated:
		return
	seated = true
	set_quest("seat", false)
	enable_item("seat", false)
	lock()
	# นั่งลง (ตัวจมลงหลังพนักเก้าอี้) — เพื่อนนั่งข้าง ๆ
	var spots := [Vector3(0.0, -0.32, MY_ROW - 0.12), Vector3(-0.8, -0.32, MY_ROW - 0.12), Vector3(0.8, -0.32, MY_ROW - 0.12)]
	player.collision_layer = 0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", spots[0], 0.4)
	tw.tween_property(friends[0], "global_position", spots[1], 0.6)
	tw.tween_property(friends[1], "global_position", spots[2], 0.6)
	await tw.finished
	player.face("up")
	for f in friends:
		f.face("up")
	_refresh()
	# ไฟดับ → หนังเริ่ม
	var td := create_tween().set_parallel(true)
	for l in house_lights:
		td.tween_property(l, "light_energy", 0.05, 1.2)
	td.tween_property(env, "ambient_light_energy", 0.12, 1.2)
	td.tween_property(screen.material_override, "albedo_color", Color(1.4, 1.4, 1.4), 1.2)
	td.tween_property(screen_light, "light_energy", 1.4, 1.2)
	await td.finished
	G.say("🤫 หนังเริ่มแล้ว ปิดเสียงมือถือด้วยนะ")
	playing = true
	await get_tree().create_timer(3.0).timeout
	_emote(friends[0], {"comedy": "😂", "horror": "😱", "romance": "🥹"}[genre])
	await get_tree().create_timer(1.2).timeout
	_emote(friends[1], {"comedy": "555", "horror": "😨", "romance": "💕"}[genre])
	await get_tree().create_timer(1.0).timeout
	await Fx.eat(self, G.cur_look(), "popcorn", 3, "🍿 ป๊อปคอร์นถังใหญ่")
	_emote(player, {"comedy": "🤣", "horror": "😰", "romance": "🥰"}[genre])
	await get_tree().create_timer(3.0).timeout
	playing = false
	# ไฟเปิด
	var tu := create_tween().set_parallel(true)
	for l in house_lights:
		tu.tween_property(l, "light_energy", 0.9, 1.0)
	tu.tween_property(env, "ambient_light_energy", 0.45, 1.0)
	tu.tween_property(screen_light, "light_energy", 0.0, 1.0)
	await tu.finished
	unlock()
	var me := G.cur_look()
	match genre:
		"comedy":
			await dlg.say("เอย", "ฮามากกก ตอนแมวสะดุดกล่องอะ ขำจนน้ำตาไหล 🤣", friends[0].look, "happy")
		"horror":
			await dlg.say("น้ำหนาว", "แกบีบแขนเราจนช้ำแล้วเนี่ย 555 คืนนี้นอนเปิดไฟแน่ ๆ 😱", friends[1].look, "happy")
		_:
			await dlg.say("น้ำหนาว", "ฉากสุดท้ายอะ ใจละลายยย 🥹 ร้องไห้เลย", friends[1].look, "happy")
	G.add_mood(14)
	G.time_min = maxi(G.time_min, 21 * 60 + 10)
	await dlg.say("ฉัน", "สนุกมาก! ขอบคุณที่ชวนนะ ได้พักสมองจริง ๆ ✨ [color=#e0577a]พลังใจ +14[/color]", me, "happy")
	await dlg.say("เอย", "กลับหอกันเถอะ พรุ่งนี้ต้องตื่นเช้า~", friends[0].look)
	dlg.close()
	G.goto("travel", {"to": "home", "tod": "night", "next": "dorm", "args": {"mode": "night", "sub": "movie"}})


## อีโมจิลอยเหนือหัว
func _emote(w: Walker, t: String) -> void:
	var l := Label3D.new()
	UI.load_fonts()
	l.font = UI.font_bold
	l.text = t
	l.font_size = 64
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 10
	l.position = w.global_position + Vector3(0, 2.0, 0)
	world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 0.6, 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tw.tween_callback(l.queue_free)


func tick(delta: float) -> void:
	if playing:
		_ft += delta
		if _ft > 0.2:
			_ft = 0.0
			_f += 1
			screen.material_override.albedo_texture = Tex.movie_frame(genre, _f)
			var tint: Color = {"comedy": Color("cfe4ff"), "horror": Color("8a8ad8"), "romance": Color("ffc8a0")}[genre]
			screen_light.light_color = tint
			screen_light.light_energy = 1.2 + 0.3 * sin(_f * 0.9)
	for f in friends:
		if is_instance_valid(f) and not seated:
			if not f.follow_target(delta):
				f.step(Vector2.ZERO, delta)
