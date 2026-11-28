extends Diorama
## หน้าสถานที่ (โรงพยาบาล / ชุมชน / คณะ) — ช่วงทำงาน (ยังข้าม) → ตอนเย็นเพื่อนมาชวน

var place := "hospital"
var hudc: Hud
var phase := "work"          # work · evening
var friends: Array[Walker] = []
var skip_btn: Button
var lamps: Array = []


func setup(args: Dictionary) -> void:
	place = args.get("place", G.place if G.place != "" else "hospital")


func build() -> void:
	G.time_min = maxi(G.time_min, 8 * 60)
	env.background_color = Color("7fbde6")
	env.ambient_light_color = Color("eef4ff")
	env.ambient_light_energy = 0.3
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 1.12
	env.tonemap_exposure = 0.8
	env.glow_enabled = false
	sun.light_energy = 0.7
	sun.rotation_degrees = Vector3(-48, -32, 0)
	cam_offset = Vector3(0, 6.6, 15.5)
	cam_clamp = Rect2(-5.0, -0.5, 10.0, 1.0)
	cam_y = 1.7
	post.set_shader_parameter("focus_center", 0.6)

	var is_comm := place == "community"
	# พื้น: ทางเท้า + ถนน
	box(Vector3(24, 0.3, 4.6), Vector3(0, -0.15, -1.2), mat(Tex.grass() if is_comm else Tex.paving(), 32), false)
	box(Vector3(24, 0.3, 3.0), Vector3(0, -0.17, 2.6), mat(Tex.paving(Color("c9a77a")) if is_comm else Tex.asphalt(), 32), false)
	if not is_comm:
		for i in 12:
			box(Vector3(1.0, 0.02, 0.12), Vector3(-11 + i * 2, 0.0, 2.6), flat(Color("f4f1e6")), false)
		box(Vector3(24, 0.14, 0.2), Vector3(0, 0.0, 1.0), flat(Color("cfc6b8")), false)
	walk_floor(Vector2(24, 8), Vector3(0, 0, 0))
	block(Vector3(24, 2, 0.2), Vector3(0, 1, 3.4))
	block(Vector3(0.2, 2, 8), Vector3(-9.6, 1, 0))
	block(Vector3(0.2, 2, 8), Vector3(9.6, 1, 0))

	match place:
		"hospital": _hospital()
		"community": _community()
		_: _faculty()

	spawn_player(Vector3(-6.5, 0, 0.3), G.cur_look())
	player.face("side")
	hudc = Hud.new()
	hud.add_child(hudc)
	skip_btn = UI.btn("⏭  ข้ามช่วงทำงาน → ตอนเย็น", _skip_work, "warn", 18)
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skip_btn.offset_right = -18
	skip_btn.offset_bottom = -18
	hud.add_child(skip_btn)
	_refresh()


func _trees(xs: Array, z: float, kind: int = 0) -> void:
	for x in xs:
		prop(Tex.tree(kind + int(x) % 2), Vector3(x, 0, z), 0.06)

func _lamps(xs: Array, z: float) -> void:
	for x in xs:
		lamps.append(prop(Tex.lamp_post(false), Vector3(x, 0, -2.2), 0.055))


func _hospital() -> void:
	var fm := mat(Tex.facade(Color("e6e9ee"), Color("7fb0d8")), 32)
	box(Vector3(17, 6.4, 1.2), Vector3(0, 3.2, -4.2), fm)
	box(Vector3(17.2, 0.4, 1.4), Vector3(0, 6.5, -4.2), flat(Color("3f86d6")))
	box(Vector3(5, 7.6, 1.4), Vector3(0, 3.8, -4.0), mat(Tex.facade(Color("d8e2ec"), Color("6fa3cf")), 32))
	quad(Tex.glass_door(), Vector3(0, 0.75, -3.29), 0, 32)
	box(Vector3(3.6, 0.16, 1.6), Vector3(0, 1.8, -2.6), flat(Color("fbfbf7")))
	box(Vector3(3.6, 0.1, 0.06), Vector3(0, 1.78, -1.8), flat(Color("e0574f")), false)
	for px in [-1.6, 1.6]:
		box(Vector3(0.12, 1.8, 0.12), Vector3(px, 0.9, -1.9), flat(Color("dfe6ee")))
	quad(Tex.cross_sign(), Vector3(-2.0, 5.0, -3.29), 0, 14)
	add_sign("โรงพยาบาลศรีนครินทร์", Vector3(0, 2.6, -2.4), 18, Color.WHITE, "btn")
	for bx in [-6.5, -4.0, 4.0, 6.5]:
		prop(Tex.bush(), Vector3(bx, 0, -3.2), 0.05)
	_trees([-8.5, 8.5], -2.6)
	prop(Tex.bench(), Vector3(-4.0, 0, -1.6), 0.045)
	prop(Tex.bench(), Vector3(4.6, 0, -1.6), 0.045)
	_lamps([-6.0, 6.0], 0.8)
	add_item("entrance", "ทางเข้าโรงพยาบาล", AABB(Vector3(-1.2, 0, -3.4), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.2), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(-4.8, 0, -1.8), Vector3(1.6, 0.7, 0.4)), Vector3(-4.0, 0, -0.9))


func _community() -> void:
	env.background_color = Color("a8daf5")
	var wood := mat(Tex.wood(Color("a5693f")), 32)
	for hx in [-5.0, 4.6]:
		box(Vector3(3.4, 1.8, 2.4), Vector3(hx, 2.3, -3.4), wood)
		for px in [-1.5, 1.5]:
			for pz in [-4.4, -2.4]:
				box(Vector3(0.16, 1.4, 0.16), Vector3(hx + px, 0.7, pz), wood, false)
		var rm := mat(Tex.roof(Color("b8443d")), 32)
		var r1 := box(Vector3(3.9, 0.12, 1.75), Vector3(hx, 3.62, -3.95), rm, false)
		r1.rotation_degrees.x = -32
		var r2 := box(Vector3(3.9, 0.12, 1.75), Vector3(hx, 3.62, -2.85), rm, false)
		r2.rotation_degrees.x = 32
		box(Vector3(3.4, 0.1, 2.6), Vector3(hx, 1.4, -3.4), wood, false)
		box(Vector3(0.9, 1.3, 0.05), Vector3(hx + 0.6, 2.05, -2.18), flat(Color("6a4030")), false)
		box(Vector3(0.7, 0.6, 0.05), Vector3(hx - 0.8, 2.3, -2.18), flat(Color("9fc3e0")), false)
		box(Vector3(0.6, 0.1, 1.4), Vector3(hx + 1.4, 0.7, -1.7), wood)
		box(Vector3(3.6, 1.4, 2.6), Vector3(hx, 0.7, -3.4), StandardMaterial3D.new(), true).visible = false
	# ศาลา อสม.
	var pm := mat(Tex.wood(Color("c48d5c")), 32)
	for px in [-1.3, 1.3]:
		for pz in [-3.6, -1.9]:
			box(Vector3(0.14, 2.2, 0.14), Vector3(0.0 + px, 1.1, pz), pm)
	var rr := mat(Tex.roof(Color("e08a3a")), 32)
	var a := box(Vector3(3.2, 0.12, 1.2), Vector3(0, 2.45, -3.15), rr, false)
	a.rotation_degrees.x = -28
	var b := box(Vector3(3.2, 0.12, 1.2), Vector3(0, 2.45, -2.35), rr, false)
	b.rotation_degrees.x = 28
	box(Vector3(2.4, 0.08, 0.5), Vector3(0, 0.45, -3.2), pm)
	add_sign("ศาลา อสม. บ้านโนนทัน หมู่ 3", Vector3(0, 3.2, -2.7), 17, Color.WHITE, "wood")
	prop(Tex.palm(), Vector3(-8.2, 0, -2.4), 0.07)
	prop(Tex.palm(), Vector3(8.4, 0, -3.0), 0.07)
	_trees([-2.4, 2.4], -4.6, 1)
	for bx in [-7.0, 7.2, 2.6]:
		prop(Tex.bush(), Vector3(bx, 0, -1.4), 0.05)
	_lamps([-6.4, 6.4], 0.9)
	add_item("entrance", "ศาลา อสม.", AABB(Vector3(-1.3, 0, -3.6), Vector3(2.6, 2.4, 1.7)), Vector3(0, 0, -1.2), true)
	add_item("bench", "แคร่ไม้หน้าบ้าน", AABB(Vector3(3.95, 0, -2.4), Vector3(0.9, 0.9, 1.4)), Vector3(5.6, 0, -0.9))


func _faculty() -> void:
	var fm := mat(Tex.facade(Color("e6dccb"), Color("8fb6d6")), 32)
	box(Vector3(17, 6.0, 1.2), Vector3(0, 3.0, -4.2), fm)
	box(Vector3(17.2, 0.5, 1.4), Vector3(0, 6.2, -4.2), flat(Color("8a6fc4")))
	box(Vector3(5.6, 7.0, 1.4), Vector3(0, 3.5, -4.0), flat(Color("f6f0e6")))
	quad(Tex.glass_door(), Vector3(0, 0.75, -3.29), 0, 32)
	quad(Px.logo_pixel(40), Vector3(0, 4.6, -3.29), 0, 18)
	box(Vector3(4.2, 0.14, 1.4), Vector3(0, 1.75, -2.7), flat(Color("8a6fc4")))
	add_sign("คณะพยาบาลศาสตร์ มหาวิทยาลัยขอนแก่น", Vector3(0, 2.55, -2.4), 18, Color.WHITE, "btn")
	box(Vector3(0.1, 5.0, 0.1), Vector3(-6.0, 2.5, -2.4), flat(Color("dfe6ee")))
	var fl := box(Vector3(1.1, 0.7, 0.02), Vector3(-5.45, 4.6, -2.4), mat(Tex.awning(Color("e0574f"), Color("fbfbf7")), 32), false)
	fl.rotation_degrees.z = 90
	for bx in [-3.6, 3.6, 6.4]:
		prop(Tex.bush(), Vector3(bx, 0, -3.2), 0.05)
	_trees([-8.4, 8.4, -7.2], -2.6, 2)
	prop(Tex.bench(), Vector3(4.6, 0, -1.6), 0.045)
	_lamps([-4.5, 6.0], 0.8)
	add_item("entrance", "ทางเข้าคณะ", AABB(Vector3(-1.2, 0, -3.4), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.2), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(3.8, 0, -1.8), Vector3(1.6, 0.7, 0.4)), Vector3(4.6, 0, -0.9))


func _refresh() -> void:
	var info := G.place_info(place)
	if phase == "work":
		hudc.set_quest("%s %s" % [info.icon, info.name], info.task, [
			["ช่วงทำงาน (กำลังพัฒนา — ข้ามได้)", false],
			["เลิกงานตอนเย็น", false],
		])
	else:
		hudc.set_quest("🌇 ตอนเย็น", "เลิกงานแล้ว!", [
			["ช่วงทำงาน", true],
			["คุยกับเอยและน้ำหนาว", false],
		])


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	unlock()
	var info := G.place_info(place)
	var me := G.cur_look()
	var line := "ถึง[b]%s[/b]แล้ว! ✨" % info.full
	if G.flag("late"):
		line += " ... มาสายนิดนึง ต้องรีบเข้าไปแล้ว 😅"
	await dlg.say("ฉัน", line, me, "happy")
	if G.flag("wrong_outfit"):
		await dlg.say("ฉัน", "(แอบรู้สึกว่าชุดไม่ค่อยเข้ากับที่นี่เท่าไหร่... ครั้งหน้าเช็คปฏิทินให้ดีกว่านี้)", me, "oh")
	dlg.close()
	await _work_card()


func _work_card() -> void:
	var info := G.place_info(place)
	var v := UI.vbox(8)
	v.add_child(UI.rich("[b]%s[/b]\n\nฉากช่วงทำงานจะลงรายละเอียดในเวอร์ชันถัดไป (เช่น ประเมิน MMSE กับผู้ป่วย/ผู้สูงอายุ)\nตอนนี้กด [b]ข้ามไปตอนเย็น[/b] ได้เลย หรือจะเดินดูรอบ ๆ ก่อนก็ได้" % info.task, 18))
	var r := await popup("🚧 ช่วงทำงาน — กำลังพัฒนา", v, ["เดินดูรอบ ๆ ก่อน", "ข้ามไปตอนเย็น ▶"], 640)
	if r == 1:
		await _skip_work()


func on_item(id: String) -> void:
	var me := G.cur_look()
	match id:
		"entrance":
			if phase == "work":
				await _work_card()
			else:
				await dlg.say("ฉัน", "วันนี้เลิกงานแล้ว พรุ่งนี้มาใหม่นะ 👋", me)
				dlg.close()
		"bench":
			if not G.flag("bench"):
				G.set_flag("bench")
				G.add_mood(3)
				await dlg.say("ฉัน", "นั่งพักแป๊บนึง ลมเย็นสบาย~ [color=#e0577a]พลังใจ +3[/color]", me, "happy")
			else:
				await dlg.say("ฉัน", "นั่งพักอีกนิด... โอเค ไปต่อ!", me)
			dlg.close()


func _skip_work() -> void:
	if phase != "work":
		return
	phase = "evening"
	skip_btn.visible = false
	set_quest("entrance", false)
	lock()
	var cap := UI.title("⏳ ตั้งใจทำงาน...", 40, Color.WHITE, UI.INK)
	cap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cap.offset_top = 150
	hud.add_child(cap)
	var t0 := G.time_min
	var t1 := 17 * 60
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(m): G.time_min = int(m); G.changed.emit(), float(t0), float(t1), 3.0)
	tw.tween_property(sun, "light_color", Color("ffb27a"), 3.0)
	tw.tween_property(sun, "rotation_degrees", Vector3(-20, 38, 0), 3.0)
	tw.tween_property(sun, "light_energy", 0.95, 3.0)
	tw.tween_property(env, "background_color", Color("f2a27e"), 3.0)
	tw.tween_property(env, "ambient_light_color", Color("ffd2b8"), 3.0)
	tw.tween_property(env, "ambient_light_energy", 0.42, 3.0)
	await tw.finished
	for l in lamps:
		l.texture = Tex.lamp_post(true)
		omni(l.position + Vector3(0, 3.3, 0.3), Color("ffd08a"), 1.0, 3.5)
	cap.queue_free()
	G.add_mood(-8)
	unlock()
	_refresh()
	await dlg.say("ฉัน", "เย็นแล้ว~ เหนื่อยแต่ได้เรียนรู้เยอะเลย 😮‍💨 [color=#e0577a]พลังใจ -8[/color]", G.cur_look())
	dlg.close()
	await _friends_arrive()


func _friends_arrive() -> void:
	lock()
	var outfit := "student" if place == "faculty" else "nurse"
	var la := Chars.aoey()
	var ln := Chars.namnao()
	la.outfit = outfit
	ln.outfit = outfit
	var p := player.global_position
	var a := npc(la, Vector3(9.0, 0, 0.2), "side", true)
	var n := npc(ln, Vector3(9.8, 0, 0.9), "side", true)
	a.collision_mask = 0
	n.collision_mask = 0
	friends = [a, n]
	a.walk_to(Vector3(p.x + 1.4, 0, p.z - 0.2))
	n.walk_to(Vector3(p.x + 2.2, 0, p.z + 0.5))
	player.face("side")
	var t := 0.0
	while (a.target != null or n.target != null) and t < 6.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	a.face("side", true)
	n.face("side", true)
	unlock()
	var me := G.cur_look()
	await dlg.say("เอย", "เย้~ เลิกแล้วว! เหนื่อยมั้ยแก 🙌", la, "happy")
	await dlg.say("น้ำหนาว", "หิวมากกก ไปกินหมูกะทะกันไหม ร้านหลังมอ 🔥", ln, "happy")
	await dlg.say("เอย", "ไปด้วยกันนะ~ แข่งกันย่างเลย ใครได้กินเยอะสุดชนะ!", la, "happy")
	var c := await dlg.choose("ฉัน", "เย็นนี้ทำอะไรดีนะ...", [
		"ไปกินหมูกะทะกับเอยและน้ำหนาว 🔥",
		"กลับห้องไปสั่ง Grab กินคนเดียว 🛵",
		"ไปเดินตลาดกังไนท์คนเดียว 🏮",
	], me)
	match c:
		0:
			G.evening = "grill"
			await dlg.say("เอย", "เย้! ไปกันนน~ 🐷🔥", la, "happy")
			dlg.close()
			G.goto("travel", {"to": "grill", "tod": "sunset", "next": "grill"})
		1:
			G.evening = "grab"
			await dlg.say("น้ำหนาว", "โอเค พักผ่อนเยอะ ๆ นะ ไว้คราวหน้าไปด้วยกัน!", ln, "happy")
			dlg.close()
			G.goto("travel", {"to": "home", "tod": "sunset", "next": "dorm", "args": {"mode": "night", "sub": "grab"}})
		2:
			G.evening = "market"
			await dlg.say("เอย", "ตลาดกังไนท์! ฝากซื้อหมูปิ้งด้วยน้า 😆", la, "happy")
			dlg.close()
			G.goto("travel", {"to": "market", "tod": "sunset", "next": "market"})


func tick(delta: float) -> void:
	for f in friends:
		if is_instance_valid(f):
			if not f.follow_target(delta):
				f.step(Vector2.ZERO, delta)
