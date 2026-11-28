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
	env.background_color = Color("9fd3f0")
	env.ambient_light_color = Color("eef4ff")
	env.ambient_light_energy = 0.34
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.1
	env.tonemap_exposure = 0.82
	env.glow_enabled = false
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-50, -30, 0)
	cam_offset = Vector3(0, 6.2, 13.2)
	cam_clamp = Rect2(-4.6, -0.6, 9.2, 0.8)
	cam_y = 1.6
	post.set_shader_parameter("focus_center", 0.58)

	# ขอบเขตที่เดินได้: ลานหน้าอาคาร x −9.2..9.2 · z −1.9..1.9 (หน้าสุดเป็นถนน/ทางดิน เดินไม่ได้)
	walk_floor(Vector2(20, 8), Vector3(0, 0, -0.4))
	block(Vector3(20, 2, 0.2), Vector3(0, 1, 2.1))
	block(Vector3(0.2, 2, 8), Vector3(-9.4, 1, -0.4))
	block(Vector3(0.2, 2, 8), Vector3(9.4, 1, -0.4))

	match place:
		"hospital": _hospital()
		"community": _community()
		_: _faculty()

	spawn_player(Vector3(-6.5, 0, 0.6), G.cur_look())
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

## โคมไฟริมทางเท้า (ตอนเย็นเปิดไฟ)
func _lamps(xs: Array, z: float) -> void:
	for x in xs:
		var l := prop(Tex.lamp_post(false), Vector3(x, 0, z), 0.055)
		l.set_meta("kind", "lamp")
		lamps.append(l)

## ถนนด้านหน้า + ขอบทางเท้า
func _road(z0: float = 2.2) -> void:
	box(Vector3(20.4, 0.07, 0.5), Vector3(0, 0.0, z0 - 0.35), mat(Tex.grass(), 32), false)   # แนวหญ้าริมทางเท้า
	box(Vector3(20.4, 0.08, 2.6), Vector3(0, 0.0, z0 + 1.3), mat(Tex.asphalt(), 32), false)
	box(Vector3(20.4, 0.16, 0.22), Vector3(0, 0.05, z0), flat(Color("d9d4ca")), false)
	for i in 10:
		box(Vector3(1.0, 0.02, 0.1), Vector3(-9 + i * 2.0, 0.05, z0 + 1.4), flat(Color("f4f1e6")), false)

## กระถางต้นไม้ยาว
func _planter(pos: Vector3, w: float) -> void:
	box(Vector3(w, 0.42, 0.7), pos + Vector3(0, 0.21, 0), mat(Tex.concrete(Color("d6d2c8")), 32))
	box(Vector3(w - 0.12, 0.04, 0.58), pos + Vector3(0, 0.43, 0), flat(Color("6a4a32")), false)
	var n := int(w / 1.1)
	for i in n:
		prop(Tex.bush(), pos + Vector3(-w * 0.5 + 0.55 + i * 1.1, 0.42, 0), 0.04)


func _hospital() -> void:
	env.tonemap_exposure = 0.74
	island(Vector2(20.4, 9.6), Vector3(0, 0, -1.0), mat(Tex.paving(Color("cfc4b0")), 32), 0.7, mat(Tex.concrete(Color("b8b2a6")), 32))
	_road()
	# ตึกหลัก + ตึกสูงด้านหลัง (ให้มีมิติ)
	box(Vector3(7.0, 9.6, 2.0), Vector3(4.2, 4.8, -6.6), mat(Tex.facade(Color("dfe4ea"), Color("7fb0d8")), 32), false)
	box(Vector3(18.6, 5.6, 1.8), Vector3(0, 2.8, -4.7), mat(Tex.facade(Color("eceff3"), Color("7fb0d8")), 32))
	box(Vector3(18.8, 0.35, 2.0), Vector3(0, 5.75, -4.7), flat(Color("3f86d6")), false)
	box(Vector3(18.6, 0.5, 0.06), Vector3(0, 0.25, -3.78), flat(Color("c9ccd1")), false)
	quad(Tex.cross_sign(), Vector3(-6.2, 4.4, -3.77), 0, 10)
	quad(Tex.cross_sign(), Vector3(6.2, 4.4, -3.77), 0, 10)
	# อาคารทางเข้า + หลังคากันฝนยื่นออกมา
	box(Vector3(5.2, 3.4, 1.0), Vector3(0, 1.7, -3.4), mat(Tex.concrete(Color("e8edf2")), 32))
	quad(Tex.glass_door(), Vector3(0, 0.76, -2.89), 0, 30)
	box(Vector3(6.4, 0.22, 2.6), Vector3(0, 2.55, -1.9), flat(Color("f6f7fa")), false)
	box(Vector3(6.4, 0.08, 0.06), Vector3(0, 2.42, -0.6), flat(Color("e0574f")), false)
	for px in [-2.9, 2.9]:
		box(Vector3(0.18, 2.5, 0.18), Vector3(px, 1.25, -0.78), flat(Color("dfe6ee")))
	board("โรงพยาบาลศรีนครินทร์", Vector3(0, 3.0, -0.66), Vector2(3.2, 0.5), Color("2f6fb8"), 17)
	# ทางลาดรถเข็น + กระถางต้นไม้
	box(Vector3(2.0, 0.08, 1.0), Vector3(0, 0.02, -2.3), flat(Color("cfd6de")), false)
	_planter(Vector3(-5.6, 0, -3.3), 4.4)
	_planter(Vector3(5.6, 0, -3.3), 4.4)
	_trees([-8.6, 8.6], -2.9)
	prop(Tex.bench(), Vector3(-4.6, 0, -2.2), 0.045)
	prop(Tex.bench(), Vector3(4.8, 0, -2.2), 0.045)
	prop(Tex.ambulance(), Vector3(6.6, 0.05, 3.0), 0.05)
	_lamps([-7.3, 7.4], -2.2)
	# คนไข้ + พยาบาล ให้ฉากมีชีวิต
	npc(Chars.patient(), Vector3(-4.0, 0, -1.5), "down")
	var nurse := Chars.aoey()
	nurse.outfit = "scrub_sky"; nurse.hair = "pony"; nurse.hair_c = 1; nurse.hat = "scrub"
	npc(nurse, Vector3(-3.2, 0, -1.4), "side", true)
	add_item("entrance", "ทางเข้าโรงพยาบาล", AABB(Vector3(-1.2, 0, -3.0), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.2), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(4.0, 0, -2.4), Vector3(1.6, 0.7, 0.4)), Vector3(4.8, 0, -1.5))


func _stilt_house(x: float, z: float, wall_c: Color, roof_m: Material) -> void:
	var post_m := mat(Tex.wood(Color("7a5236")), 32)
	for px in [-1.6, 1.6]:
		for pz in [-1.1, 1.1]:
			box(Vector3(0.16, 1.4, 0.16), Vector3(x + px, 0.7, z + pz), post_m, false)
	box(Vector3(3.6, 1.4, 2.4), Vector3(x, 0.7, z), StandardMaterial3D.new(), true).visible = false   # ใต้ถุนเดินทะลุไม่ได้
	box(Vector3(3.6, 0.12, 2.6), Vector3(x, 1.42, z), post_m, false)
	box(Vector3(3.4, 1.7, 2.3), Vector3(x, 2.33, z), mat(Tex.planks(wall_c), 32), false)
	gable(Vector3(x, 3.15, z), 4.2, 3.2, 1.3, roof_m)
	# หน้าต่าง + ประตูด้านหน้า
	box(Vector3(0.9, 1.3, 0.06), Vector3(x + 0.8, 2.12, z + 1.17), flat(Color("6a4030")), false)
	box(Vector3(0.8, 0.6, 0.06), Vector3(x - 0.8, 2.4, z + 1.17), flat(Color("3a5f80")), false)
	box(Vector3(0.95, 0.08, 0.1), Vector3(x - 0.8, 2.7, z + 1.2), flat(Color("e8d2a8")), false)
	# บันไดข้างบ้าน
	for i in 4:
		box(Vector3(0.7, 0.06, 0.28), Vector3(x + 2.1, 0.3 + i * 0.32, z + 1.0 - i * 0.28), post_m, false)
	box(Vector3(0.06, 1.6, 0.06), Vector3(x + 2.45, 0.8, z + 0.6), post_m, false)


func _community() -> void:
	env.background_color = Color("a8daf5")
	island(Vector2(20.4, 9.6), Vector3(0, 0, -1.0), mat(Tex.grass(), 32), 0.7)
	# ทางดินหน้าหมู่บ้าน (เดินได้) + ร่องหญ้าริมทาง
	box(Vector3(20.4, 0.07, 2.2), Vector3(0, 0.0, 1.0), mat(Tex.dirt(), 32), false)
	box(Vector3(20.4, 0.08, 1.5), Vector3(0, 0.0, 3.0), mat(Tex.grass(), 32), false)
	# บ้านใต้ถุนสูง 2 หลัง
	_stilt_house(-5.4, -3.4, Color("b98352"), mat(Tex.zinc(Color("7c90a3")), 32))
	_stilt_house(5.6, -3.6, Color("a5693f"), mat(Tex.roof(Color("b8443d")), 32))
	# ใต้ถุนบ้าน: แคร่ไม้ + โอ่งน้ำ
	var bamboo := mat(Tex.wood(Color("d9b36a")), 32)
	box(Vector3(1.7, 0.08, 0.9), Vector3(-5.6, 0.5, -2.7), bamboo, false)
	for lx in [-6.35, -4.85]:
		for lz in [-3.05, -2.35]:
			box(Vector3(0.07, 0.5, 0.07), Vector3(lx, 0.25, lz), bamboo, false)
	prop(Tex.water_jar(), Vector3(-7.4, 0, -2.3), 0.04)
	prop(Tex.water_jar(), Vector3(7.6, 0, -2.4), 0.04)
	# ศาลา อสม. ตรงกลาง
	var pm := mat(Tex.wood(Color("c48d5c")), 32)
	box(Vector3(3.2, 0.36, 2.1), Vector3(0, 0.18, -3.1), mat(Tex.concrete(Color("d6d2c8")), 32))
	for px in [-1.4, 1.4]:
		for pz in [-3.95, -2.25]:
			box(Vector3(0.14, 2.0, 0.14), Vector3(px, 1.36, pz), pm, false)
	gable(Vector3(0, 2.36, -3.1), 3.8, 2.6, 0.9, mat(Tex.roof(Color("e08a3a")), 32))
	box(Vector3(2.4, 0.08, 0.5), Vector3(0, 0.75, -3.6), pm, false)
	board("ศาลา อสม. บ้านโนนทัน หมู่ 3", Vector3(0, 2.1, -2.0), Vector2(2.9, 0.42), Color("6a4030"), 15)
	# ป้ายทางเข้าหมู่บ้าน (มีเสาจริง)
	board("ยินดีต้อนรับ บ้านโนนทัน หมู่ 3", Vector3(-8.0, 1.5, -0.8), Vector2(2.4, 0.5), Color("2e7a4f"), 13, 1.3)
	# เสาไฟฟ้าคอนกรีต + สายไฟ (วางริมทาง ไม่ทับบ้าน)
	for x in [-2.7, 8.6]:
		var p := prop(Tex.power_pole(false), Vector3(x, 0, -0.2), 0.05)
		p.set_meta("kind", "pole")
		lamps.append(p)
	for i in 3:
		box(Vector3(11.3, 0.02, 0.02), Vector3(2.95, 4.5 - i * 0.05 + (0.0 if i != 1 else -0.04), -0.2 + (i - 1) * 0.02), flat(Color("2a2a33")), false)
	box(Vector3(6.6, 0.02, 0.02), Vector3(-6.0, 4.48, -0.2), flat(Color("2a2a33")), false)
	# ต้นไม้ กล้วย มะพร้าว ไก่
	_trees([-2.6, 2.8], -5.0, 1)
	prop(Tex.banana(), Vector3(-8.6, 0, -3.4), 0.05)
	prop(Tex.banana(), Vector3(3.0, 0, -2.0), 0.045)
	prop(Tex.palm(), Vector3(8.8, 0, -1.6), 0.07)
	for c in [[Vector3(1.4, 0, 0.3), false], [Vector3(2.0, 0, 0.9), true], [Vector3(-3.6, 0, 0.2), false]]:
		var ck := prop(Tex.chicken(c[1]), c[0], 0.035)
		ck.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	for bx in [-1.9, 1.9]:
		prop(Tex.bush(), Vector3(bx, 0, -1.6), 0.045)
	# ยายนั่งรอที่แคร่
	npc(Chars.elder(), Vector3(-5.0, 0, -1.9), "down")
	add_item("entrance", "ศาลา อสม.", AABB(Vector3(-1.4, 0, -4.0), Vector3(2.8, 2.2, 1.8)), Vector3(0, 0, -1.2), true)
	add_item("bench", "แคร่ไม้ใต้ถุนบ้าน", AABB(Vector3(-6.45, 0, -3.15), Vector3(1.7, 0.6, 0.9)), Vector3(-6.2, 0, -1.7))


func _faculty() -> void:
	env.tonemap_exposure = 0.74
	island(Vector2(20.4, 9.6), Vector3(0, 0, -1.0), mat(Tex.paving(Color("d2c3a8")), 32), 0.7, mat(Tex.concrete(Color("b8b2a6")), 32))
	_road()
	var fm := mat(Tex.facade(Color("ebe2d2"), Color("8fb6d6")), 32)
	box(Vector3(18.6, 5.6, 1.8), Vector3(0, 2.8, -4.7), fm)
	box(Vector3(18.8, 0.45, 2.0), Vector3(0, 5.8, -4.7), flat(Color("8a6fc4")), false)
	# มุขทางเข้า: เสา 4 ต้น + บันได
	box(Vector3(6.0, 6.4, 1.2), Vector3(0, 3.2, -3.9), mat(Tex.concrete(Color("f6f0e6")), 32))
	quad(Tex.glass_door(), Vector3(0, 0.98, -3.29), 0, 30)
	quad(Px.logo_pixel(40), Vector3(0, 4.7, -3.29), 0, 18)
	box(Vector3(6.6, 0.3, 1.6), Vector3(0, 2.9, -2.6), flat(Color("8a6fc4")), false)
	for px in [-2.8, -0.95, 0.95, 2.8]:
		box(Vector3(0.24, 2.8, 0.24), Vector3(px, 1.4, -2.0), flat(Color("fbf8f2")), absf(px) > 2.0)
	for i in 3:
		box(Vector3(5.0 - i * 0.4, 0.12, 0.45), Vector3(0, 0.06 + i * 0.12, -2.0 - i * 0.4), mat(Tex.concrete(Color("dcd6cb")), 32), false)
	# ป้ายหินชื่อคณะ
	box(Vector3(3.6, 0.9, 0.5), Vector3(-5.2, 0.45, -2.6), mat(Tex.concrete(Color("4d4a55")), 32))
	add_sign("คณะพยาบาลศาสตร์\nมหาวิทยาลัยขอนแก่น", Vector3(-5.2, 0.55, -2.32), 15, Color.WHITE, "")
	# เสาธง + ธงชาติ
	box(Vector3(0.08, 5.4, 0.08), Vector3(7.4, 2.7, -2.8), flat(Color("dfe6ee")), false)
	quad(Tex.thai_flag(), Vector3(7.95, 4.9, -2.8), 0, 24)
	box(Vector3(0.8, 0.3, 0.8), Vector3(7.4, 0.15, -2.8), mat(Tex.concrete(Color("d6d2c8")), 32))
	# ที่จอดมอเตอร์ไซค์นักศึกษา
	for i in 4:
		prop(Tex.motorbike([Color("e0574f"), Color("3f86d6"), Color("2b2b35"), Color("f2a33a")][i]), Vector3(3.4 + i * 0.75, 0, -2.9 + (i % 2) * 0.1), 0.035)
	_planter(Vector3(-5.6, 0, -3.5), 3.4)
	_trees([-8.6, 8.8], -2.6, 2)
	prop(Tex.bench(), Vector3(-7.6, 0, -1.6), 0.045)
	_lamps([-7.8, 6.4], -1.2)
	# เพื่อนนักศึกษา
	var s1 := Chars.namnao(); s1.outfit = "student"; s1.hair = "pony"; s1.hair_c = 1
	var s2 := Chars.aoey(); s2.outfit = "student"; s2.bottom = "pants"; s2.hair = "short"; s2.skin = 3
	npc(s1, Vector3(3.2, 0, -1.4), "side")
	npc(s2, Vector3(4.1, 0, -1.3), "side", true)
	add_item("entrance", "ทางเข้าคณะ", AABB(Vector3(-1.2, 0, -3.3), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.0), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(-8.4, 0, -1.8), Vector3(1.6, 0.7, 0.4)), Vector3(-7.6, 0, -0.9))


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
		if l.get_meta("kind", "lamp") == "pole":
			l.texture = Tex.power_pole(true)
			omni(l.position + Vector3(0.45, 3.4, 0.3), Color("ffd08a"), 1.0, 3.5)
		else:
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
