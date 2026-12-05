extends Diorama
## ทางเดินหน้าห้องในหอพัก (กลางคืน): ออกมารับอาหาร Grab หน้าห้อง แล้วกลับเข้าห้อง

var hudc: Hud
var rider: Walker
var got := false
const MY_X := 0.0      # ประตูห้องเรา (ห้อง 304)


func build() -> void:
	G.time_min = maxi(G.time_min, 18 * 60 + 40)
	env.background_color = Color("141a33")
	env.ambient_light_color = Color("c8d0f0")
	env.ambient_light_energy = 0.5
	sun.light_color = Color("8a9ad8")
	sun.light_energy = 0.2
	cam_offset = Vector3(0, 4.6, 9.6)
	cam_clamp = Rect2(-5.0, -0.2, 10.0, 0.4)
	cam_y = 1.0

	# พื้น + ผนังหลังยาว (กว้างกว่ามุมกล้อง จะได้ไม่เห็นขอบ)
	box(Vector3(40, 0.3, 4.4), Vector3(0, -0.15, 0), mat(Tex.floor_tile(Color("d8d2c4"), Color("cbc4b4")), 32), false)
	walk_floor(Vector2(24, 2.6), Vector3(0, 0, -0.1))
	block(Vector3(24, 2, 0.2), Vector3(0, 1, 1.25))
	block(Vector3(0.2, 2, 3), Vector3(-11.5, 1, 0))
	block(Vector3(0.2, 2, 3), Vector3(11.5, 1, 0))
	var wall_m := mat(Tex.wall(Color("efe3cf")), 32)
	box(Vector3(40, 3.0, 0.2), Vector3(0, 1.5, -1.6), wall_m)
	box(Vector3(40, 0.9, 0.04), Vector3(0, 0.45, -1.48), flat(Color("d9c4a4")), false)
	# ระเบียงด้านหน้า: ขอบปูน + ราวเหล็ก (มองเห็นเมืองตอนกลางคืนผ่านช่องว่าง)
	box(Vector3(40, 0.5, 0.18), Vector3(0, 0.25, 1.55), flat(Color("bdb3a2")), false)
	for i in 80:
		box(Vector3(0.04, 0.7, 0.04), Vector3(-20.0 + i * 0.5, 0.85, 1.55), flat(Color("4a5068")), false)
	box(Vector3(40, 0.06, 0.08), Vector3(0, 1.22, 1.55), flat(Color("4a5068")), false)
	# ประตูห้อง 301–307 (ห้อง 304 ของเราอยู่ตรง MY_X พอดี จะได้เดินเข้าประตูตรงจุด)
	var rooms := [301, 302, 303, 304, 305, 306, 307]
	for i in rooms.size():
		var x := MY_X + (i - 3) * 3.0
		quad(Tex.door("room"), Vector3(x, 1.0, -1.49), 0, 32)
		board("%d" % rooms[i], Vector3(x, 2.15, -1.47), Vector2(0.6, 0.26), Color("3f86d6") if rooms[i] == 304 else Color("6a5a4a"), 12)
		if i % 2 == 0 and i < 6:
			box(Vector3(0.7, 0.4, 0.3), Vector3(x + 0.95, 0.2, -1.3), mat(Tex.wood(Color("b98352")), 32), false)   # ชั้นวางรองเท้า
			for k in 3:
				box(Vector3(0.16, 0.06, 0.24), Vector3(x + 0.72 + k * 0.22, 0.43, -1.3), flat([Color("e0574f"), Color("f6f7fa"), Color("3f86d6")][k]), false)
		omni(Vector3(x, 2.6, -0.6), Color("fff0d0"), 0.55, 3.2)
	# ป้ายชื่อหน้าห้องเรา + พรมเช็ดเท้า + ต้นไม้
	decal(Tex.mat(Color("f3a6c0"), 16, 10), Vector3(MY_X, 0.012, -0.95), 32)
	prop(Tex.plant(), Vector3(MY_X - 0.95, 0, -1.3), 0.03)
	# ถังดับเพลิง · บอร์ดประกาศ · ป้ายทางหนีไฟ
	box(Vector3(0.22, 0.5, 0.22), Vector3(-4.6, 0.25, -1.35), flat(Color("d8453b")))
	board("📌 ประกาศหอพัก\nปิดประตูหอ 23.00 น.", Vector3(4.5, 1.6, -1.47), Vector2(1.3, 0.7), Color("f6efe0"), 11)
	board("🏃 EXIT · บันได", Vector3(10.8, 2.3, -1.47), Vector2(1.4, 0.3), Color("2e9a62"), 12)
	quad(Tex.door("bath"), Vector3(10.8, 1.0, -1.49), 0, 32)
	# เพื่อนบ้านถือตะกร้าผ้าเดินไปมา
	wander({"hair": "long", "hair_c": 1, "skin": 1, "eyes": 2, "outfit": "pajama", "bottom": "pants"},
		[Vector3(-9.0, 0, 0.2), Vector3(-3.0, 0, 0.4), Vector3(-9.0, 0, 0.6)], 0.35, Vector2(2.0, 5.0))
	add_item("door", "กลับเข้าห้อง 304", AABB(Vector3(MY_X - 0.5, 0, -1.6), Vector3(1.0, 2.0, 0.3)), Vector3(MY_X, 0, -0.8))
	enable_item("door", false)

	spawn_player(Vector3(MY_X, 0, -0.8), G.cur_look())
	player.face("down")
	hudc = Hud.new()
	hud.add_child(hudc)
	_refresh()


func _refresh() -> void:
	hudc.set_quest("🛵 รับอาหารหน้าห้อง", "", [
		["รอไรเดอร์ที่หน้าห้อง 304", got],
		["กลับเข้าห้องไปกิน", false],
	])
	set_quest("door", got)


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.7)
	await tw.finished
	var me := G.cur_look()
	await dlg.say("ฉัน", "ออกมารอหน้าห้องแล้ว~ ไรเดอร์กำลังเดินขึ้นมา 🛵", me, "happy")
	dlg.close()
	# ไรเดอร์เดินมาจากบันไดทางขวา
	rider = npc(Chars.rider(), Vector3(10.4, 0, -0.4), "side", true)
	rider.collision_layer = 0
	rider.collision_mask = 0
	rider.walk_to(Vector3(MY_X + 1.0, 0, -0.5))
	player.face("side")
	var t := 0.0
	while rider.target != null and t < 8.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	rider.face("side", true)
	var bag := prop(Tex.food_bag(), Vector3(MY_X + 0.75, 0.75, -0.4), 0.03)
	await dlg.say("ไรเดอร์", "สวัสดีครับ ข้าวผัดกะเพราไข่ดาว 1 กล่อง ชาไทย 1 แก้วครับ ขอให้อร่อยนะครับ 🛵", Chars.rider(), "happy")
	var tb := create_tween()
	tb.tween_property(bag, "position", Vector3(MY_X + 0.2, 0.75, -0.6), 0.35)
	await tb.finished
	S.play("ok")
	await dlg.say("ฉัน", "ขอบคุณมากค่า~ ขับรถปลอดภัยนะคะ 🙏", me, "happy")
	dlg.close()
	bag.queue_free()
	got = true
	G.add_time(10)
	rider.walk_to(Vector3(10.4, 0, -0.4))
	unlock()
	enable_item("door", true)
	G.say("ได้อาหารแล้ว — กลับเข้าห้องไปกินกัน")
	_refresh()


func tick(delta: float) -> void:
	if is_instance_valid(rider):
		if not rider.follow_target(delta):
			rider.step(Vector2.ZERO, delta)
		if got and rider.target == null:
			rider.queue_free()


func on_item(id: String) -> void:
	if id == "door" and got:
		lock()
		# เดินเข้าประตูห้อง 304 ตรงกลางบานพอดี
		player.global_position.x = MY_X
		player.face("up")
		var tw := create_tween()
		tw.tween_property(player, "global_position:z", -1.25, 0.3)
		await tw.finished
		S.play("door")
		G.goto("dorm", {"mode": "night", "sub": "grab", "got_food": true})
