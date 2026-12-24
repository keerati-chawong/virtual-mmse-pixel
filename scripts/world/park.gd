extends Diorama
## สวนสาธารณะริมบึง (ตอนเย็น): เดินเล่นรับลม ให้อาหารปลา กินไอติม นั่งดูพระอาทิตย์ตก ถ่ายรูป — ไปกับเพื่อน หรือคนเดียว

var hudc: Hud
var with_friends := false
var friends: Array[Walker] = []
var done := {}
var money := 60
var _follow_t := 0.0
const W := 64.0


func setup(args: Dictionary) -> void:
	with_friends = args.get("friends", G.flags.get("with_friends", false))


func build() -> void:
	G.time_min = maxi(G.time_min, 17 * 60 + 40)
	env.background_color = Color("f4a888")
	light_rig("evening")
	cam_offset = Vector3(0, 5.8, 11.4)
	cam_clamp = Rect2(-6.0, -0.2, 12.0, 0.6)
	cam_y = 1.2

	# พื้นหญ้ากว้าง + ทางเดินริมบึง
	box(Vector3(W, 0.3, 10.2), Vector3(0, -0.15, 3.05), gnd(Tex.grass()), false)
	box(Vector3(W, 0.02, 2.2), Vector3(0, 0.01, 0.5), gnd(Tex.paving(Color("d9c8a8"))), false)
	walk_floor(Vector2(22, 4.4), Vector3(0, 0, 0.3))
	block(Vector3(22, 2, 0.2), Vector3(0, 1, 2.5))
	block(Vector3(22, 2, 0.2), Vector3(0, 1, -1.9))
	block(Vector3(0.2, 2, 4.4), Vector3(-10.4, 1, 0.3))
	block(Vector3(0.2, 2, 4.4), Vector3(10.4, 1, 0.3))
	# บึง (น้ำ) + ขอบหิน + แสงระยิบ
	var water := box(Vector3(W, 0.1, 16), Vector3(0, -0.12, -10.0), flat(Color("5fa6d8")), false)
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://assets/shaders/water.gdshader")
	water.material_override = wm
	box(Vector3(W, 0.16, 0.3), Vector3(0, 0.0, -2.05), mat(Tex.concrete(Color("c2b8a6"))), false)
	scatter("rock", 60, Rect2(-24, -2.5, 48, 0.4), 11, 0.5, 1.1, {"y": -0.1})
	for x in [-13.0, -7.0, 0.6, 8.4, 13.4]:
		mdl("reeds", Vector3(x, -0.08, -2.5))
	for x in [-10.5, -5.6, 2.6, 5.4, 11.4]:
		mdl("lotus", Vector3(x, -0.06, -3.6 - absf(sin(x)) * 1.6), {"rot": x * 60.0, "shadow": false})
	# ดวงอาทิตย์ตกที่ขอบฟ้า + เงาสะท้อน
	var sun_s := prop(Tex.puff(), Vector3(4.0, 2.4, -19.0), 0.35)
	sun_s.shaded = false
	sun_s.modulate = Color(1.6, 1.2, 0.6)
	backdrop(Tex.hills(), Vector3(0, -0.1, -18.0), 2.6, Color(0.85, 0.7, 0.75))
	# ต้นไม้ฝั่งตรงข้าม + ริมทาง
	for i in 14:
		mdl(["tree_a", "tree_b", "tree_c"][i % 3], Vector3(-26.0 + i * 4.0 + randf() * 1.2, 0, -16.5), {"scale": 1.2, "tint": Color(0.7, 0.62, 0.82), "shadow": false})
	for x in [-15.0, -10.2, 11.0, 16.5]:
		sway(mdl(["tree_a", "tree_b", "tree_c"][int(absf(x)) % 3], Vector3(x, 0, 3.7), {"rot": x * 47.0}), 0.6, 0.9)
	for x in [-12.0, -6.0, -2.4, 3.0, 6.6, 9.0, 15.0]:
		mdl("bush", Vector3(x, 0, 3.1), {"rot": x * 40.0})
		mdl("flowers", Vector3(x + 1.2, 0, 2.9), {"paint": [Color("ff8fb0"), Color("ffd95a"), Color("c49cf0")][int(absf(x)) % 3]})
	scatter("grass_tuft", 160, Rect2(-20, -1.7, 40, 8.0), 12, 0.8, 1.5, {"shadow": false}, [Rect2(-30, -0.7, 60, 2.4)])
	# เสาไฟ (เปิดแล้ว)
	for x in [-8.0, -2.0, 4.0, 10.0, -14.0, 16.0]:
		mdl("lamp_post", Vector3(x, 0, -1.6), {"glow": 1.3})
		omni(Vector3(x, 3.1, -1.2), Color("ffc878"), 0.8, 4.0)
	# เป็ดว่ายน้ำ · นก · ปลาโดด
	for i in 4:
		var d := prop(Tex.duck(i % 2), Vector3(-10.0 + i * 5.5, -0.02, -3.6 - (i % 2) * 1.4), Walker.PX)
		d.flip_h = i % 2 == 1
		drift(d, Vector3(0.25 if i % 2 == 0 else -0.25, 0, 0), -24.0, 24.0, [Tex.duck(0), Tex.duck(1)], 0.01)
	for k in 4:
		var b := prop(Tex.bird(k % 2), Vector3(-20.0 - k * 0.5, 6.0 - absf(k - 1.5) * 0.25, -8.0), 0.04)
		b.shaded = false
		drift(b, Vector3(1.3, 0, 0), -28.0, 28.0, [Tex.bird(0), Tex.bird(1)], 0.05)
	# คนวิ่งออกกำลังกาย · คนพาหมาเดิน · กลุ่มแอโรบิก
	wander({"hair": "pony", "hair_c": 0, "skin": 2, "eyes": 1, "outfit": "casual", "bottom": "skirt", "shoes": "sneaker"},
		[Vector3(-9.5, 0, 0.0), Vector3(9.5, 0, 0.2)], 0.9, Vector2(0.0, 0.5))
	wander({"hair": "short", "hair_c": 1, "skin": 3, "eyes": 0, "outfit": "casual", "bottom": "pants"},
		[Vector3(9.5, 0, 1.1), Vector3(-9.5, 0, 1.0)], 0.7, Vector2(0.0, 0.8))
	var walker := wander({"hair": "bun", "hair_c": 6, "skin": 2, "eyes": 0, "outfit": "elder", "bottom": "skirt", "hat": "none"},
		[Vector3(-6.0, 0, 0.8), Vector3(2.0, 0, 0.9)], 0.3, Vector2(1.0, 3.0))
	var dg := prop(Tex.dog(false), Vector3(-5.4, 0, 1.2), Walker.PX)
	peck(dg, 0.8)
	for i in 4:
		var l := {"hair": ["bun", "short", "long", "bob"][i], "hair_c": [6, 0, 1, 2][i], "skin": i % 4, "eyes": 0,
			"outfit": ["casual", "elder", "dress", "casual"][i], "bottom": "pants", "hat": "none"}
		var a := npc(l, Vector3(-17.0 + (i % 2) * 1.0, 0, 1.0 + (i / 2) * 0.9), "down")
		a.collision_layer = 0
		sway(a, 6.0, 2.2)
	# ของที่ทำได้
	mdl("bench", Vector3(-4.5, 0, -1.3))
	add_item("bench", "ม้านั่งริมบึง (ดูพระอาทิตย์ตก)", AABB(Vector3(-5.4, 0, -1.6), Vector3(1.8, 0.8, 0.6)), Vector3(-4.5, 0, -0.6), true)
	mdl("crate", Vector3(1.5, 0, -1.4), {"scale": Vector3(1.4, 1.6, 1.2), "solid": Vector3(0.9, 0.8, 0.5)})
	mdl("umbrella", Vector3(1.5, 0, -1.75), {"paint": Color("4fa65e"), "paint2": Color("fbfbf7")})
	add_sign("🐟 อาหารปลา 10 บาท", Vector3(1.5, 1.2, -1.1), 13, Color.WHITE, "btn")
	add_item("fish", "ให้อาหารปลา", AABB(Vector3(0.9, 0, -1.7), Vector3(1.2, 1.0, 0.6)), Vector3(1.5, 0, -0.6), true)
	mdl("ice_cart", Vector3(6.6, 0, -1.2))
	npc(Chars.vendor(1), Vector3(7.5, 0, -1.4), "side", true).collision_layer = 0
	add_item("icecream", "รถไอติม", AABB(Vector3(6.0, 0, -1.6), Vector3(1.4, 1.2, 0.7)), Vector3(6.6, 0, -0.4), true)
	add_item("photo", "จุดถ่ายรูป (วิวบึง)" , AABB(Vector3(-1.4, 0, -1.9), Vector3(1.0, 1.4, 0.4)), Vector3(-1.0, 0, -0.8), true)
	board("📸 จุดชมวิว", Vector3(-1.0, 1.1, -1.85), Vector2(1.0, 0.3), Color("e0577a"), 12, 0.9)
	mdl("tuktuk", Vector3(9.5, 0, 1.7), {"paint": Color("3f86d6"), "rot": 180.0, "glow": 0.8})
	add_item("exit", "กลับหอ", AABB(Vector3(8.6, 0, 1.0), Vector3(1.6, 1.4, 1.2)), Vector3(9.0, 0, 1.4))
	add_sign("🛺 กลับหอ", Vector3(9.4, 2.15, 1.6), 15, Color.WHITE, "btn")

	spawn_player(Vector3(-8.5, 0, 1.0), G.cur_look())
	player.face("side")
	if with_friends:
		var la := Chars.aoey()
		var ln := Chars.namnao()
		la.outfit = "casual"
		ln.outfit = "dress"
		for i in 2:
			var f := npc([la, ln][i], Vector3(-9.4 + i * 0.4, 0, 0.3 + i * 1.2), "side")
			f.collision_layer = 0
			f.collision_mask = 0
			f.speed_k = 0.9
			friends.append(f)
	hudc = Hud.new()
	hud.add_child(hudc)
	_refresh()


func _refresh() -> void:
	hudc.set_quest("🌳 สวนสาธารณะริมบึง", "เงินติดตัว %d บาท" % money, [
		["นั่งดูพระอาทิตย์ตกที่ม้านั่ง", done.has("bench")],
		["ให้อาหารปลา", done.has("fish")],
		["กินไอติม", done.has("icecream")],
		["ถ่ายรูปที่จุดชมวิว", done.has("photo")],
		["กลับหอ (ขวาสุด)", false],
	])
	for k in ["bench", "fish", "icecream", "photo"]:
		set_quest(k, not done.has(k))
	set_quest("exit", done.size() >= 2)


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	unlock()
	if with_friends:
		await dlg.say("น้ำหนาว", "ลมเย็นสบายมากก ฟ้าสีส้มสวยสุด ๆ 🌅", friends[1].look, "happy")
		await dlg.say("เอย", "เดินเล่นกัน~ มีรถไอติมด้วย แล้วไปถ่ายรูปที่จุดชมวิวนะ 📸", friends[0].look, "happy")
	else:
		await dlg.say("ฉัน", "มาเดินเล่นคนเดียวก็ดีเหมือนกัน ได้อยู่กับตัวเองบ้าง 🌅", G.cur_look(), "happy")
	dlg.close()


func on_item(id: String) -> void:
	var me := G.cur_look()
	match id:
		"bench":
			lock()
			player.face("up")
			for i in friends.size():
				friends[i].walk_to(Vector3(-5.2 + i * 1.4, 0, -0.7))
			await get_tree().create_timer(0.8).timeout
			var tw := create_tween()
			tw.tween_property(env, "background_color", Color("e88a8a"), 2.0)
			tw.parallel().tween_property(sun, "light_energy", 0.6, 2.0)
			await tw.finished
			unlock()
			if with_friends:
				await dlg.say("เอย", "เหนื่อยแค่ไหน ได้มานั่งดูพระอาทิตย์ตกแบบนี้ก็หายเหนื่อยเลยเนอะ", friends[0].look)
			await dlg.say("ฉัน", "พระอาทิตย์ค่อย ๆ ลับขอบบึง ... สวยจัง 🌇 [color=#e0577a]พลังใจ +6[/color]", me, "happy")
			G.add_mood(6)
			_mark("bench")
		"fish":
			if money < 10:
				await dlg.say("ฉัน", "เงินไม่พอแล้ว 😅", me, "oh")
			else:
				money -= 10
				lock()
				player.face("up")
				S.play("ok")
				var at := player.global_position + Vector3(0, 0, -2.6)
				for i in 6:
					var sp := smoke(at + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.4, 0.4)), 4, Color(0.95, 0.98, 1.0, 0.7), 0.16, 0.9)
					get_tree().create_timer(1.2).timeout.connect(sp.queue_free)
					S.play("blip", randf_range(0.8, 1.2))
					await get_tree().create_timer(0.25).timeout
				unlock()
				await dlg.say("ฉัน", "ปลาตัวใหญ่มาก แย่งกันกินเต็มเลย 🐟🐟 [color=#e0577a]พลังใจ +4[/color]", me, "happy")
				G.add_mood(4)
				_mark("fish")
		"icecream":
			if money < 20:
				await dlg.say("ฉัน", "เงินไม่พอซื้อไอติมแล้ว 😅", me, "oh")
			else:
				await dlg.say("ลุงไอติม", "ไอติมกะทิ 3 สกู๊ป 20 บาทจ้า~ 🍦", Chars.vendor(1), "happy")
				money -= 20
				lock()
				await Fx.eat(self, me, "icecream", 3, "🍦 ไอติมกะทิ สตรอว์เบอร์รี ช็อกโกแลต")
				unlock()
				await dlg.say("ฉัน", "เย็นชื่นใจ~ 🍦 [color=#e0577a]พลังใจ +5[/color]", me, "happy")
				G.add_mood(5)
				_mark("icecream")
		"photo":
			await _photo()
			_mark("photo")
		"exit":
			if done.size() < 2:
				var c := await dlg.choose("ฉัน", "ยังเดินเล่นไม่ค่อยทั่วเลย ... กลับหอเลยไหม?", ["กลับเลย", "เดินต่ออีกหน่อย"], me)
				if c == 1:
					dlg.close()
					return
			dlg.close()
			G.flags["park"] = done.keys()
			G.time_min = maxi(G.time_min, 19 * 60 + 30)
			G.goto("travel", {"to": "home", "tod": "night", "next": "dorm", "args": {"mode": "night", "sub": "park"}})
			return
	dlg.close()
	_refresh()


func _mark(k: String) -> void:
	done[k] = true
	G.add_time(15)
	_refresh()


## ถ่ายรูป: แฟลช + รูปที่ได้ (มีเพื่อนในรูปถ้ามาด้วยกัน)
func _photo() -> void:
	lock()
	player.face("down")
	for i in friends.size():
		friends[i].walk_to(player.global_position + Vector3(-0.8 + i * 1.6, 0, 0.1))
	await get_tree().create_timer(0.9).timeout
	for f in friends:
		f.face("down")
	G.say("📸 3 … 2 … 1 … แชะ!")
	await get_tree().create_timer(1.0).timeout
	var flash := ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	S.play("stamp")
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.5)
	tw.tween_callback(flash.queue_free)
	await tw.finished
	unlock()
	var pic := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f9a78a")
	sb.set_border_width_all(10)
	sb.border_color = Color.WHITE
	pic.add_theme_stylebox_override("panel", sb)
	var h := UI.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	pic.add_child(h)
	var people := [G.cur_look()]
	for f in friends:
		people.push_front(f.look)
	if friends.size() == 2:
		people = [friends[0].look, G.cur_look(), friends[1].look]
	for l in people:
		h.add_child(UI.pix(Chars.portrait(l, "happy"), 4.0))
	var v := UI.vbox(6)
	var cc := CenterContainer.new()
	cc.add_child(pic)
	v.add_child(cc)
	v.add_child(UI.label("“เย็นวันนี้ที่สวนริมบึง 🌅” — %s" % ("แก๊ง 3 สาว" if friends.size() else "เซลฟี่คนเดียวก็สวยได้"), 18, UI.INK_2, true))
	await popup("📸 รูปที่ถ่าย", v, ["เก็บไว้ในมือถือ 💾"], 600)
	G.add_mood(4)


func tick(delta: float) -> void:
	# เพื่อนเดินตามเรา
	_follow_t += delta
	for i in friends.size():
		var f := friends[i]
		if not is_instance_valid(f):
			continue
		if _follow_t > 0.6 and busy <= 0:
			var want := player.global_position + Vector3(-1.0 - i * 0.6, 0, -0.5 + i * 1.0)
			want.x = clampf(want.x, -9.8, 9.8)
			want.z = clampf(want.z, -1.5, 2.1)
			if f.global_position.distance_to(want) > 1.2:
				f.walk_to(want)
		if not f.follow_target(delta):
			f.step(Vector2.ZERO, delta)
			if not f.moving:
				f.face_point(player.global_position)
	if _follow_t > 0.6:
		_follow_t = 0.0
