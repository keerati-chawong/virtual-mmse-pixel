extends Diorama
## ห้องหอพัก — เช้า: ตื่นนอน เช็คเควสที่ปฏิทิน อาบน้ำแต่งตัว ออกจากห้อง
##            กลางคืน: สั่งอาหารมากินที่ห้อง / กลับมานอน

var mode := "morning"        # morning · night
var sub := ""                # คืนนี้: grab · market · grill · movie · park
var hudc: Hud
var clock_quad: MeshInstance3D
var food_bag: Sprite3D
var rider: Walker
var got_food := false
var ate := false
var snooze := 0


func setup(args: Dictionary) -> void:
	mode = args.get("mode", "morning")
	sub = args.get("sub", "")
	got_food = args.get("got_food", false)


func build() -> void:
	var night := mode == "night"
	# ---------- โครงห้อง ----------
	var floor_m := mat(Tex.floor_wood(), 32)
	box(Vector3(8.0, 0.3, 5.0), Vector3(0, -0.15, 0), floor_m, false)
	box(Vector3(8.4, 0.12, 0.06), Vector3(0, -0.24, 2.53), flat(Color("8e5f3b")), false)
	walk_floor(Vector2(8, 5))
	var wall_m := mat(Tex.wall(Color("f3e9da")), 32)
	box(Vector3(8.4, 2.8, 0.2), Vector3(0, 1.4, -2.6), wall_m)
	box(Vector3(0.2, 2.8, 5.2), Vector3(-4.1, 1.4, 0), wall_m)
	box(Vector3(0.2, 2.8, 5.2), Vector3(4.1, 1.4, 0), wall_m)
	var trim := flat(Color("fbf8f2"))
	box(Vector3(8.0, 0.14, 0.05), Vector3(0, 0.07, -2.48), trim, false)
	box(Vector3(0.05, 0.14, 5.0), Vector3(-3.98, 0.07, 0), trim, false)
	box(Vector3(0.05, 0.14, 5.0), Vector3(3.98, 0.07, 0), trim, false)
	box(Vector3(8.4, 0.1, 0.24), Vector3(0, 2.85, -2.6), flat(Color("e2d3bd")), false)
	block(Vector3(8, 1, 0.2), Vector3(0, 0.5, 2.6))

	# ---------- เตียง + หมอนแมว ----------
	var wood_d := mat(Tex.wood(Color("a5693f")), 32)
	box(Vector3(1.05, 0.32, 2.05), Vector3(-3.4, 0.16, -1.45), wood_d)
	box(Vector3(0.98, 0.16, 1.95), Vector3(-3.4, 0.4, -1.45), mat(Tex.sheet(), 32), false)
	box(Vector3(1.02, 0.09, 1.2), Vector3(-3.4, 0.52, -0.92), mat(Tex.fabric(Color("f7c6cf"), Color("fbfbf7"), 4), 32), false)
	box(Vector3(0.72, 0.13, 0.36), Vector3(-3.4, 0.55, -2.15), mat(Tex.sheet(), 32), false)
	box(Vector3(1.05, 0.95, 0.08), Vector3(-3.4, 0.48, -2.47), wood_d, false)
	prop(Tex.cat_pillow(), Vector3(-3.18, 0.5, -1.72), 0.025)
	quad(Tex.board(), Vector3(-3.35, 1.75, -2.49), 0, 32)
	# ---------- หน้าต่าง + แสงเช้า ----------
	quad(Tex.window(night), Vector3(-1.75, 1.62, -2.49), 0, 32, true)
	box(Vector3(1.6, 0.06, 0.2), Vector3(-1.75, 0.96, -2.42), trim, false)
	prop(Tex.plant(), Vector3(-2.55, 0, -2.2), 0.034)
	# ---------- โต๊ะหนังสือ ----------
	var wood_l := mat(Tex.wood(Color("dcb68c")), 32)
	box(Vector3(1.4, 0.06, 0.62), Vector3(0.0, 0.76, -2.15), wood_l)
	for lx in [-0.64, 0.64]:
		box(Vector3(0.06, 0.73, 0.5), Vector3(lx, 0.37, -2.15), wood_l, false)
	box(Vector3(0.42, 0.24, 0.56), Vector3(0.38, 0.6, -2.15), wood_l, false)
	box(Vector3(0.44, 0.06, 0.44), Vector3(-0.15, 0.46, -1.6), mat(Tex.fabric(Color("8fc2e8"), Color("bfe0f5"), 3), 32))
	box(Vector3(0.44, 0.46, 0.05), Vector3(-0.15, 0.72, -1.38), mat(Tex.fabric(Color("8fc2e8"), Color("bfe0f5"), 3), 32), false)
	for cx in [-0.33, 0.03]:
		for cz in [-1.78, -1.42]:
			box(Vector3(0.04, 0.44, 0.04), Vector3(cx, 0.22, cz), flat(Color("8a9aae")), false)
	prop(Tex.books(), Vector3(-0.42, 0.79, -2.3), 0.026)
	prop(Tex.lamp(night), Vector3(0.48, 0.79, -2.28), 0.03)
	quad(Tex.calendar(G.day - 1 - ((G.day - 1) / 7) * 7, G.WEEK), Vector3(-0.32, 1.66, -2.49), 0, 34)
	clock_quad = quad(Tex.clock(G.time_min), Vector3(0.48, 1.98, -2.49), 0, 34)
	# ---------- ตู้เสื้อผ้า ----------
	box(Vector3(1.2, 2.06, 0.58), Vector3(1.45, 1.03, -2.2), mat(Tex.wood(Color("b88050")), 32))
	quad(Tex.wardrobe_front(), Vector3(1.45, 1.03, -1.905), 0, 32)
	# ---------- ห้องน้ำ / ประตูหน้าห้อง ----------
	quad(Tex.door("bath"), Vector3(3.02, 1.0, -2.49), 0, 32)
	decal(Tex.mat(Color("9fd5b8")), Vector3(3.02, 0.012, -2.05), 32)
	quad(Tex.door("front"), Vector3(3.99, 1.0, 0.95), -90, 32)
	decal(Tex.mat(Color("c9a171"), 28, 18), Vector3(3.55, 0.012, 0.95), 32, 90)
	box(Vector3(0.34, 0.5, 0.9), Vector3(3.78, 0.25, -0.6), wood_l)
	# ---------- พรม + โต๊ะญี่ปุ่น ----------
	decal(Tex.rug(), Vector3(0.0, 0.012, 0.6), 32)
	box(Vector3(1.0, 0.05, 0.62), Vector3(0.0, 0.33, 0.6), wood_l)
	for tx in [-0.44, 0.44]:
		for tz in [0.36, 0.84]:
			box(Vector3(0.05, 0.3, 0.05), Vector3(tx, 0.15, tz), wood_l, false)
	decal(Tex.mat(Color("f3a6c0"), 16, 16), Vector3(0.0, 0.014, 1.25), 32)

	# ---------- แสง ----------
	if night:
		env.ambient_light_color = Color("b8c2f0")
		env.ambient_light_energy = 0.42
		env.background_color = Color("161a30")
		sun.light_color = Color("8a9ad8")
		sun.light_energy = 0.22
		omni(Vector3(0.45, 1.25, -1.9), Color("ffc477"), 1.6, 3.6, true)
		omni(Vector3(0, 2.5, 0.6), Color("ffe2b8"), 0.9, 7.0)
		omni(Vector3(-1.75, 1.6, -2.0), Color("7a8ad8"), 0.5, 2.5)
	else:
		omni(Vector3(-1.75, 1.6, -1.9), Color("d8ecff"), 0.3, 3.0)
		light_shaft(Vector3(-1.95, 0.85, -1.45), Vector2(0.62, 2.5), Vector3(-50, 0, 0))
		light_shaft(Vector3(-1.35, 0.85, -1.45), Vector2(0.62, 2.5), Vector3(-50, 0, 0))
		var patch := decal(Tex.shaft(), Vector3(-1.65, 0.015, -0.35), 22)
		patch.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		patch.material_override.albedo_color = Color(1, 0.95, 0.8, 0.14)
		dust(Vector3(-1.7, 1.0, -1.3), Vector3(0.7, 0.8, 0.6), 10, Color(1, 0.97, 0.85, 0.4))

	# ---------- ของที่กดได้ ----------
	add_item("calendar", "ปฏิทิน", AABB(Vector3(-0.72, 1.2, -2.5), Vector3(0.8, 0.9, 0.3)), Vector3(-0.35, 0, -1.25))
	add_item("clock", "นาฬิกา", AABB(Vector3(0.2, 1.7, -2.5), Vector3(0.56, 0.56, 0.3)), Vector3(0.5, 0, -1.25))
	add_item("pillow", "หมอนโดเรม่อน", AABB(Vector3(-3.55, 0.45, -2.0), Vector3(0.75, 0.7, 0.5)), Vector3(-2.6, 0, -1.6))
	add_item("bed", "เตียงนอน", AABB(Vector3(-3.92, 0.0, -1.3), Vector3(1.05, 0.6, 0.9)), Vector3(-2.6, 0, -0.6))
	add_item("window", "หน้าต่าง", AABB(Vector3(-2.5, 1.0, -2.55), Vector3(1.5, 1.3, 0.3)), Vector3(-1.75, 0, -1.2))
	add_item("desk", "โต๊ะอ่านหนังสือ", AABB(Vector3(-0.7, 0.4, -2.45), Vector3(0.6, 0.5, 0.6)), Vector3(-0.5, 0, -1.2))
	add_item("wardrobe", "ตู้เสื้อผ้า", AABB(Vector3(0.85, 0.0, -2.5), Vector3(1.2, 2.1, 0.62)), Vector3(1.45, 0, -1.3))
	add_item("bath", "ห้องน้ำ", AABB(Vector3(2.55, 0.0, -2.55), Vector3(0.95, 2.0, 0.3)), Vector3(3.0, 0, -1.6))
	add_item("door", "ประตูออกจากห้อง", AABB(Vector3(3.85, 0.0, 0.45), Vector3(0.25, 2.0, 1.0)), Vector3(3.35, 0, 0.95))
	if night:
		add_item("table", "โต๊ะญี่ปุ่น", AABB(Vector3(-0.5, 0.0, 0.3), Vector3(1.0, 0.4, 0.62)), Vector3(0.0, 0, 1.3))

	cam_clamp = Rect2(-0.7, -0.4, 1.4, 0.8)
	var start := Vector3(-2.2, 0, 0.5) if mode == "morning" else Vector3(3.3, 0, 0.95)
	spawn_player(start, G.cur_look())
	player.face("down" if mode == "morning" else "side", mode != "morning")
	hudc = Hud.new()
	hud.add_child(hudc)
	G.changed.connect(_refresh)


func after_build() -> void:
	_refresh()
	if mode == "morning":
		_intro_morning()
	else:
		_intro_night()


func _refresh() -> void:
	if not is_inside_tree():
		return
	clock_quad.material_override.albedo_texture = Tex.clock(G.time_min)
	if mode == "morning":
		var q := G.place_info()
		var sub_t: String = ("วันนี้: " + q.task) if G.flag("calendar") else "วันนี้ต้องไปไหนนะ?"
		hudc.set_quest("📋 เควสวันนี้", sub_t, [
			["ดูปฏิทิน เช็คว่าวันนี้ต้องไปที่ไหน", G.flag("calendar")],
			["อาบน้ำ แต่งตัว (ห้องน้ำ)", G.dressed],
			["ออกจากห้อง (ประตู)", false],
		])
		set_quest("calendar", not G.flag("calendar"))
		set_quest("bath", G.flag("calendar") and not G.dressed)
		set_quest("door", G.dressed)
		set_item_label("bath", "ห้องน้ำ (อาบน้ำแต่งตัว)" if not G.dressed else "ห้องน้ำ")
	else:
		var objs := []
		if sub == "grab":
			objs = [["สั่งอาหาร ออกไปรับหน้าห้อง", got_food], ["นั่งกินที่โต๊ะญี่ปุ่น", ate], ["เลือกทำอะไรต่อ / เข้านอน (เตียง)", false]]
			set_quest("door", not got_food)
			set_quest("table", got_food and not ate)
			set_quest("bed", ate)
		else:
			objs = [["พักผ่อนตามสบาย (ดูหนัง เล่นเกม ทวนเคส)", not night_done.is_empty()], ["เข้านอน (เตียง)", false]]
			set_quest("bed", true)
			enable_item("table", false)
		hudc.set_quest("🌙 ค่ำนี้ที่หอ", "", objs)


# ============================================================
# ตอนเช้า
# ============================================================
func _intro_morning() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 1.2)
	await tw.finished
	S.play("alarm")
	await get_tree().create_timer(0.3).timeout
	unlock()
	if G.day == 1:
		await dlg.say("ฉัน", "(หาววว~) ... เช้าแล้วเหรอเนี่ย", G.cur_look(), "closed")
		await dlg.say("ฉัน", "วันนี้ต้องไปไหนนะ ... ลองไปดูที่ [b]ปฏิทิน[/b] บนผนังดีกว่า", G.cur_look())
	else:
		await dlg.say("ฉัน", "เช้าวัน%sแล้ว! วันนี้ตารางเป็นยังไงนะ ไปดูปฏิทินกัน" % G.weekday(), G.cur_look(), "happy")
	dlg.close()


func on_item(id: String) -> void:
	if mode == "night":
		_night_item(id)
		return
	var me := G.cur_look()
	match id:
		"calendar":
			await _show_calendar()
		"clock":
			var left := 8 * 60 - G.time_min
			if left > 30:
				await dlg.say("ฉัน", "ตอนนี้ [b]%s น.[/b] ยังมีเวลาอีก %d นาทีก่อนเริ่มงาน 08:00 น. ไม่ต้องรีบ~" % [G.clock(), left], me)
			elif left > 0:
				await dlg.say("ฉัน", "[b]%s น.[/b] แล้ว! เหลือ %d นาทีเอง ต้องรีบแล้ว!" % [G.clock(), left], me, "oh")
			else:
				await dlg.say("ฉัน", "[b]%s น.[/b] ... สายแล้วววว! 😱" % G.clock(), me, "oh")
			dlg.close()
		"pillow":
			player.face("side", true)
			hearts(Vector3(-3.1, 1.0, -1.6), 6)
			S.play("star")
			if not G.flag("hug"):
				G.set_flag("hug")
				G.add_mood(10)
				await dlg.say("ฉัน", "กอดหมอนโดเรม่อนแน่น ๆ ... อุ่นจัง 💙  [color=#e0577a]พลังใจ +10[/color]", me, "happy")
			else:
				await dlg.say("ฉัน", "กอดอีกรอบ~ (วันนี้ชาร์จพลังใจจากหมอนไปแล้วนะ)", me, "happy")
			dlg.close()
		"bed":
			var c := await dlg.choose("ฉัน", "เตียงนุ่ม ๆ เรียกหา ... นอนต่ออีกนิดดีไหม?", ["นอนต่ออีก 10 นาที 😴", "ไม่ล่ะ ลุกได้แล้ว!"], me, "closed")
			dlg.close()
			if c == 0:
				snooze += 1
				await G.main.blink(func(): G.add_time(10), 0.6)
				if snooze == 1:
					G.add_mood(3)
					await dlg.say("ฉัน", "อ๊า~ สดชื่นขึ้นนิดนึง (ตอนนี้ %s น.)" % G.clock(), me, "happy")
				else:
					G.add_mood(-3)
					await dlg.say("ฉัน", "ยิ่งนอนยิ่งง่วง... ลุกได้แล้ว! (ตอนนี้ %s น.)" % G.clock(), me, "oh")
				dlg.close()
		"window":
			await dlg.say("ฉัน", "ฟ้าใสมาก ☀ เช้านี้ที่ขอนแก่นอากาศดีจัง", me, "happy")
			dlg.close()
		"desk":
			var tips := [
				"สมุดสรุป [b]MMSE-Thai 2002[/b]: 11 ข้อ คะแนนเต็ม 30 — ต้องดูระดับการศึกษาของผู้ป่วยก่อนแปลผลนะ",
				"โน้ตตัวเอง: ข้อ 8 ทำตามคำสั่ง 3 ขั้นตอน ให้อ่านคำสั่งจนจบก่อน แล้วค่อยให้ผู้ป่วยทำ",
				"โน้ตตัวเอง: ข้อ 4 ลบเลข 100–7 ไปเรื่อย ๆ 5 ครั้ง ถ้าคิดเลขไม่ได้ให้สะกดคำถอยหลังแทน",
			]
			await dlg.say("ฉัน", tips[(G.day + G.time_min) % tips.size()], me)
			dlg.close()
		"wardrobe":
			if not G.dressed:
				var c := await dlg.choose("ฉัน", "ยังไม่ได้อาบน้ำเลย ไปอาบน้ำก่อนแล้วค่อยแต่งตัวดีกว่า 🚿", ["ไปอาบน้ำเลย", "เดี๋ยวก่อน"], me)
				dlg.close()
				if c == 0:
					await _shower()
			else:
				await _wardrobe()
		"bath":
			if G.dressed:
				await dlg.say("ฉัน", "อาบน้ำแต่งตัวเรียบร้อยแล้ว หอมสดชื่น ✨", me, "happy")
				dlg.close()
			else:
				await _shower()
		"door":
			await _door()


func _show_calendar() -> void:
	G.set_flag("calendar")
	var v := UI.vbox(12)
	var row := UI.hbox(6)
	v.add_child(row)
	var start := ((G.day - 1) / 7) * 7 + 1
	for i in 7:
		var d := start + i
		var pid: String = G.WEEK[(d - 1) % 7]
		var info: Dictionary = G.PLACES[pid]
		var today := d == G.day
		var card := UI.frame("slot_on" if today else "slot", 8)
		card.custom_minimum_size = Vector2(92, 0)
		var cv := UI.vbox(2)
		card.add_child(cv)
		var wd := UI.label(G.WEEKDAYS[i], 14, UI.INK if today else UI.MUTED, true)
		wd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(wd)
		var ic := UI.label(info.icon, 26)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(ic)
		var nm := UI.label(info.name, 12, info.color, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(nm)
		if today:
			var t := UI.label("วันนี้", 12, UI.WARN, true)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cv.add_child(t)
		row.add_child(card)
	var q := G.place_info()
	var oname: String = G.outfit_hint(G.quest())
	v.add_child(UI.rich("[b]เควสวันนี้ (วัน%s):[/b] %s\n📍 ที่ [b]%s[/b]\n👗 ควรใส่ [b]%s[/b]" % [G.weekday(), q.task, q.full, oname], 19))
	await popup("📅 ตารางสัปดาห์นี้", v, ["รับทราบ!"], 760)
	_refresh()


func _shower() -> void:
	lock()
	player.walk_to(items.bath.stand)
	await get_tree().create_timer(0.5).timeout
	player.visible = false
	await Fx.shower(self, G.cur_look())
	G.add_time(20)
	player.visible = true
	G.add_mood(5)
	unlock()
	await dlg.say("ฉัน", "สดชื่นนน ✨ ทีนี้มาเลือกชุดกัน — วันนี้ต้องไป[b]%s[/b]" % G.place_info().name, G.cur_look(), "happy")
	dlg.close()
	await _wardrobe()


func _wardrobe() -> void:
	lock()
	var w := Wardrobe.new()
	add_child(w)
	await w.done
	w.queue_free()
	G.dressed = true
	G.set_flag("dressed")
	G.save()
	player.set_look(G.cur_look())
	unlock()
	var q := G.place_info()
	if not G.outfit_ok(G.look.outfit, G.quest()):
		await dlg.say("ฉัน", "อืม... วันนี้ต้องไป[b]%s[/b] ชุดนี้จะเหมาะไหมนะ? (เปลี่ยนได้ที่ตู้เสื้อผ้า)" % q.name, G.cur_look())
	else:
		await dlg.say("ฉัน", "เรียบร้อย! พร้อมออกไป[b]%s[/b]แล้ว ✔ ไปที่ประตูกันเลย" % q.name, G.cur_look(), "happy")
	dlg.close()
	_refresh()


func _door() -> void:
	var me := G.cur_look()
	if not G.dressed:
		await dlg.say("ฉัน", "ยังใส่ชุดนอนอยู่เลย! 😳 ไปอาบน้ำแต่งตัวก่อนดีกว่า", me, "oh")
		dlg.close()
		return
	var pick := await _pick_destination()
	if pick == "":
		return
	var q := G.quest()
	if pick != q:
		var c := await dlg.choose("ฉัน", "เอ๊ะ ตารางวันนี้ต้องไป[b]%s[/b]นี่นา ... จะไป[b]%s[/b]แทนจริงเหรอ?" % [G.PLACES[q].name, G.PLACES[pick].name], ["ไปตามตารางดีกว่า", "ไปที่นี่แหละ"], me)
		dlg.close()
		if c == 0:
			return
	if not G.outfit_ok(G.look.outfit, pick):
		var nm := G.outfit_hint(pick)
		var c2 := await dlg.choose("ฉัน", "ไป[b]%s[/b]ต้องใส่[b]%s[/b]นะ เดี๋ยวโดนอาจารย์ดุ!" % [G.PLACES[pick].name, nm], ["กลับไปเปลี่ยนชุด", "ไปแบบนี้แหละ"], me, "oh")
		dlg.close()
		if c2 == 0:
			return
		G.set_flag("wrong_outfit")
	G.place = pick
	G.set_flag("late", G.time_min > 7 * 60 + 40)
	lock()
	player.walk_to(Vector3(3.7, 0, 0.95))
	S.play("door")
	await get_tree().create_timer(0.5).timeout
	G.goto("travel", {"to": pick, "next": "outside"})


signal _dest(id: String)

func _pick_destination() -> String:
	lock()
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.55)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(cc)
	var p := UI.frame("panel", 22)
	cc.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	v.add_child(UI.title("🚪 วันนี้จะไปที่ไหน?", 28, UI.GOLD))
	var row := UI.hbox(14)
	v.add_child(row)
	for id in ["community", "hospital", "faculty"]:
		var info: Dictionary = G.PLACES[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 230)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", UI.tbox("slot_on" if id == G.quest() else "slot", 12))
		b.add_theme_stylebox_override("hover", UI.tbox("choice_hover", 12))
		b.add_theme_stylebox_override("pressed", UI.tbox("btn_press", 12))
		var bv := UI.vbox(6)
		bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 14; bv.offset_right = -14; bv.offset_top = 12; bv.offset_bottom = -12
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bv)
		var ic := UI.label(info.icon, 54)
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(ic)
		var t := UI.head(info.name, 22, info.color)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(t)
		var d := UI.wrap(UI.label(info.full, 14, UI.INK_2))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(d)
		if id == G.quest():
			var qq := UI.label("★ เควสวันนี้", 15, UI.WARN, true)
			qq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			qq.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bv.add_child(qq)
		b.mouse_entered.connect(func(): S.play("hover"))
		b.pressed.connect(func(): S.play("click"); _dest.emit(id))
		row.add_child(b)
	var foot := UI.hbox()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(UI.btn("ยังไม่ออก", func(): _dest.emit(""), "", 16))
	v.add_child(foot)
	S.play("open")
	var r: String = await _dest
	back.queue_free()
	unlock()
	return r


# ============================================================
# กลางคืน
# ============================================================
func _intro_night() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 1.0)
	await tw.finished
	unlock()
	var me := G.cur_look()
	if sub == "grab" and got_food:
		# กลับมาจากรับอาหารหน้าห้อง
		food_bag = prop(Tex.food_bag(), Vector3(0.0, 0.36, 0.55), 0.03)
		await dlg.say("ฉัน", "ได้ข้าวแล้ว~ ไปนั่งกินที่โต๊ะญี่ปุ่นกัน 🍚", me, "happy")
		dlg.close()
		_refresh()
		return
	match sub:
		"grab":
			await dlg.say("ฉัน", "ถึงห้องแล้ว~ สั่งข้าวมากินที่ห้องดีกว่า 📱 ... สั่งแล้ว! รอไรเดอร์แป๊บนึง", me, "happy")
			dlg.close()
			enable_item("door", false)
			await get_tree().create_timer(2.5).timeout
			S.play("bell")
			G.say("📱 ไรเดอร์: “ถึงหน้าห้องแล้วครับ” — ออกไปรับที่หน้าห้องเลย")
			enable_item("door", true)
			set_item_label("door", "ออกไปรับอาหารหน้าห้อง")
			_refresh()
			return
		"market":
			await dlg.say("ฉัน", "กลับถึงห้องแล้ว อิ่มมาก~ เดินตลาดเพลินเลย", me, "happy")
		"grill":
			await dlg.say("ฉัน", "หมูกะทะอร่อยมาก อิ่มแปล้ 😋 อาบน้ำเสร็จแล้ว สบายตัว~", me, "happy")
		"movie":
			await dlg.say("ฉัน", "กลับถึงห้องแล้ว หนังสนุกมาก ยังคิดถึงฉากเมื่อกี้อยู่เลย 🎬", me, "happy")
		"park":
			await dlg.say("ฉัน", "เดินเล่นที่สวนมา สดชื่นขึ้นเยอะเลย 🌳", me, "happy")
	dlg.close()
	await _night_menu()


## หลังกินข้าว / กลับจากข้างนอก: เลือกว่าจะทำอะไรต่อ (เลือกได้หลายอย่างจนกว่าจะนอน)
var night_done := {}

func _night_menu() -> void:
	var me := G.cur_look()
	while is_inside_tree():
		if G.time_min >= 23 * 60 + 30:
			await dlg.say("ฉัน", "ดึกมากแล้ว (%s) พรุ่งนี้ต้องตื่นเช้า นอนดีกว่า 😪" % G.clock(), me, "closed")
			dlg.close()
			await _sleep()
			return
		var opts := [
			"📱 ดูหนังในมือถือ" + ("  ✔" if night_done.has("movie") else ""),
			"🎮 เล่นเกม" + ("  ✔" if night_done.has("game") else ""),
			"📚 ทวนเคส" + ("  ✔" if night_done.has("review") else ""),
			"😴 นอนเลย",
		]
		var c := await dlg.choose("ฉัน", "ตอนนี้ %s น. ... จะทำอะไรต่อดี?" % G.clock(), opts, me)
		dlg.close()
		match c:
			0: await _phone_movie()
			1: await _phone_game()
			2: await _review()
			3:
				await _sleep()
				return
		_refresh()


func _sit_bed() -> void:
	lock()
	player.walk_to(Vector3(-2.6, 0, -0.6))
	await get_tree().create_timer(0.7).timeout
	player.face("down")
	unlock()

func _phone_movie() -> void:
	var me := G.cur_look()
	await _sit_bed()
	var g := await dlg.choose("ฉัน", "นอนเล่นบนเตียง เปิดแอปดูหนัง ... ดูเรื่องอะไรดี?", ["หนังตลก 😂", "หนังผี 👻", "หนังรัก 💕"], me)
	dlg.close()
	var genre: String = ["comedy", "horror", "romance"][g]
	var glow := omni(player.global_position + Vector3(0, 1.1, 0.4), Color("9fd0ff"), 0.6, 1.6)
	await Fx.phone_movie(self, genre, 4.0)
	glow.queue_free()
	G.add_time(60)
	var first := not night_done.has("movie")
	night_done["movie"] = true
	G.add_mood(6 if first else 2)
	var line: String = {"comedy": "ตลกมาก ขำจนท้องแข็ง 🤣", "horror": "น่ากลัวอ่ะ... คืนนี้เปิดไฟนอนดีกว่า 😨", "romance": "ฟินมาก ใจละลาย 🥹"}[genre]
	await dlg.say("ฉัน", "%s [color=#e0577a]พลังใจ +%d[/color]" % [line, 6 if first else 2], me, "happy")
	dlg.close()

func _phone_game() -> void:
	var me := G.cur_look()
	await _sit_bed()
	var score := await Fx.phone_game(self)
	G.add_time(40)
	night_done["game"] = true
	var gain := 2 + score
	G.add_mood(gain)
	G.flags["phone_game"] = maxi(int(G.flags.get("phone_game", 0)), score)
	await dlg.say("ฉัน", ("ได้ %d ดาว! มือขึ้นมาก 😎" if score >= 5 else "ได้ %d ดาว ... เกือบแล้ว อีกตาเดียว! 😆") % score + " [color=#e0577a]พลังใจ +%d[/color]" % gain, me, "happy")
	dlg.close()

func _review() -> void:
	var me := G.cur_look()
	lock()
	player.walk_to(items.desk.stand)
	await get_tree().create_timer(0.7).timeout
	player.face("up")
	unlock()
	var v := UI.vbox(10)
	var mm: Dictionary = G.flags.get("mmse", {})
	if not mm.is_empty():
		v.add_child(UI.rich("[b]เคสวันนี้: %s[/b]\nคะแนนที่บันทึก %d · คะแนนที่ควรได้ %d · %s" % [mm.case, mm.given, mm.truth, "⭐".repeat(int(mm.stars))], 19))
	else:
		v.add_child(UI.rich("วันนี้ยังไม่ได้ประเมินเคส — ทวนเนื้อหา MMSE ไว้ก่อนดีกว่า", 19))
	var tips := [
		"ข้อ 1–2 ใช้[b]คำถามปลายเปิด[/b] เช่น “วันนี้วันที่เท่าไหร่” ห้ามใบ้คำตอบในคำถาม",
		"ข้อ 2.1 ต้องได้ทั้ง “ตอนนี้อยู่ที่ไหน” [b]และ[/b] “ที่นี่ชื่ออะไร” จึงได้ 1 คะแนน",
		"ข้อ 3 บอกของ 3 อย่าง (ดอกไม้ แม่น้ำ รถไฟ) [b]ครั้งเดียว[/b] แล้วให้ผู้ป่วยทวน",
		"ข้อ 4 ลบ 7 ต่อเนื่อง 5 ครั้ง — ห้ามบอกตัวเลขก่อนหน้าให้ผู้ป่วย",
		"ข้อ 11 รูปห้าเหลี่ยม 2 รูปต้อง[b]ซ้อนกันเป็นรูปสี่เหลี่ยม[/b]ตรงกลาง",
	]
	tips.shuffle()
	v.add_child(UI.head("📝 จดสรุป", 19, UI.BRAND))
	for t in tips.slice(0, 2):
		v.add_child(UI.rich("• " + t, 18))
	# แฟลชการ์ด: จุดตัด
	var c: Dictionary = D.MMSE_CUT.pick_random()
	v.add_child(UI.head("❓ ทบทวน: จุดตัด MMSE ของ%s คือเท่าไร?" % c.t, 19, UI.INK))
	var cuts := D.MMSE_CUT.map(func(x): return "≤ %d" % x.cut)
	var r := await popup("📚 ทวนเคสก่อนนอน", v, cuts, 820)
	G.add_time(45)
	night_done["review"] = true
	var ok: bool = int(D.MMSE_CUT[r].cut) == int(c.cut)
	var extra := ""
	if ok and not G.flag("review_coin"):
		G.set_flag("review_coin")
		Prof.add_coins(5)
		extra = " [color=#a8740c]🪙 +5[/color]"
	G.add_mood(2)
	if ok:
		await dlg.say("ฉัน", "ถูกต้อง! %s ใช้จุดตัด ≤ %d คะแนน ✍ จำได้แม่นแล้ว%s" % [c.short, c.cut, extra], me, "happy")
	else:
		await dlg.say("ฉัน", "อ๊ะ ผิด... %s ต้องใช้ ≤ %d คะแนน จดไว้ก่อน พรุ่งนี้ต้องจำได้ 📝" % [c.short, c.cut], me, "oh")
	dlg.close()

func _sleep() -> void:
	lock()
	player.walk_to(Vector3(-2.6, 0, -0.6))
	await get_tree().create_timer(0.6).timeout
	G.add_mood(5)
	G.goto("dayend")


func _night_item(id: String) -> void:
	var me := G.cur_look()
	match id:
		"door":
			if sub == "grab" and not got_food:
				lock()
				S.play("door")
				G.goto("hall", {})
			else:
				await dlg.say("ฉัน", "ดึกแล้ว ไม่ออกไปไหนแล้วล่ะ ล็อกประตูเรียบร้อย 🔒", me)
				dlg.close()
		"table":
			if got_food and not ate:
				lock()
				player.walk_to(Vector3(0.0, 0, 1.15))
				await get_tree().create_timer(0.6).timeout
				player.face("up")
				food_bag.texture = Tex.bowl()
				await Fx.eat(self, me, "kaprao", 3, "😋 กะเพราไข่ดาว + ชาไทย")
				unlock()
				hearts(Vector3(0, 1.0, 0.8), 5)
				ate = true
				G.add_mood(12)
				G.add_time(30)
				await dlg.say("ฉัน", "กะเพราร้อน ๆ กับชาไทยเย็น ๆ ... ฟินนน 😋 [color=#e0577a]พลังใจ +12[/color]", me, "happy")
				dlg.close()
				_refresh()
				await _night_menu()
			else:
				await dlg.say("ฉัน", "โต๊ะญี่ปุ่นตัวโปรด นั่งกินข้าว ทำการบ้านก็ได้", me)
				dlg.close()
		"bed":
			if sub == "grab" and not ate:
				await dlg.say("ฉัน", "ยังไม่ได้กินข้าวเลย หิวจะแย่แล้ว 🍚", me, "oh")
				dlg.close()
				return
			await _night_menu()
		"pillow":
			hearts(Vector3(-3.1, 1.0, -1.6), 6)
			await dlg.say("ฉัน", "หมอนโดเรม่อนรออยู่ ... ฝันดีนะ 💙", me, "happy")
			dlg.close()
		"calendar":
			await _show_calendar()
		"wardrobe":
			await _wardrobe()
		_:
			await dlg.say("ฉัน", "ดึกแล้ว เดี๋ยวพรุ่งนี้ค่อยว่ากัน", me)
			dlg.close()
