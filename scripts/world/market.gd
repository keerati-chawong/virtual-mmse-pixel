extends Diorama
## ตลาดกังไนท์ (กลางคืน): เดินชิมของกิน งบ 120 บาท แล้วกลับหอ

const BUDGET := 120
const STALLS := [
	{"id": "moo_ping", "name": "หมูปิ้ง", "price": 30, "unit": "3 ไม้", "a": Color("e0574f"), "b": Color("fbfbf7"), "line": "หมูปิ้งหอม ๆ ร้อน ๆ จ้า"},
	{"id": "meatball", "name": "ลูกชิ้นทอด", "price": 20, "unit": "1 ไม้", "a": Color("f2a33a"), "b": Color("fff1d0"), "line": "ลูกชิ้นทอดน้ำจิ้มรสเด็ด!"},
	{"id": "somtam", "name": "ส้มตำ", "price": 40, "unit": "1 จาน", "a": Color("4fa65e"), "b": Color("eaf7e0"), "line": "ตำไทย ตำลาว เผ็ดกี่เม็ดดีจ๊ะ"},
	{"id": "thai_tea", "name": "ชาไทย", "price": 25, "unit": "1 แก้ว", "a": Color("e88a3a"), "b": Color("fff4e6"), "line": "ชาไทยเย็น ๆ หวานมันจ้า"},
	{"id": "sausage", "name": "ไส้กรอกอีสาน", "price": 30, "unit": "1 ชุด", "a": Color("8a6fc4"), "b": Color("f1ecfb"), "line": "ไส้กรอกอีสานแท้ ๆ กินกับขิงพริก"},
	{"id": "mala", "name": "หม่าล่า", "price": 40, "unit": "4 ไม้", "a": Color("c8302e"), "b": Color("2b2026"), "line": "หม่าล่าปิ้งร้อน ๆ ชาลิ้นซู่ซ่า~ เผ็ดน้อยหรือเผ็ดมากจ๊ะ"},
	{"id": "roti", "name": "โรตี", "price": 30, "unit": "1 แผ่น", "a": Color("3f86d6"), "b": Color("e8f3fd"), "line": "โรตีกล้วยไข่ ราดนมข้นหวาน~"},
]

var hudc: Hud
var money := BUDGET
var bought: Array = []
var vendors := {}


func build() -> void:
	G.time_min = maxi(G.time_min, 18 * 60 + 30)
	env.background_color = Color("141a33")
	env.ambient_light_color = Color("a8b4ff")
	env.ambient_light_energy = 0.3
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.9
	sun.light_color = Color("6c7ad0")
	sun.light_energy = 0.25
	sun.rotation_degrees = Vector3(-60, -20, 0)
	cam_offset = Vector3(0, 5.6, 10.6)
	cam_clamp = Rect2(-6.5, -0.3, 13.0, 0.6)

	box(Vector3(30, 0.3, 8), Vector3(0, -0.15, -0.5), mat(Tex.paving(Color("8a8478")), 32), false)
	walk_floor(Vector2(24, 8), Vector3(0, 0, -0.5))
	block(Vector3(24, 2, 0.2), Vector3(0, 1, 2.6))
	block(Vector3(0.2, 2, 8), Vector3(-9.8, 1, 0))
	block(Vector3(0.2, 2, 8), Vector3(9.8, 1, 0))
	box(Vector3(30, 3.0, 0.4), Vector3(0, 1.5, -4.6), mat(Tex.brick(Color("7a5a4a")), 32))

	for i in STALLS.size():
		_stall(i, -8.4 + i * 2.8)
	# ไฟประดับ
	var cols := [Color("ffd36b"), Color("ff8a8a"), Color("8ad0ff"), Color("b4f08a"), Color("ffb0e0")]
	for i in 48:
		var x := -11.5 + i * 0.5
		var y := 3.05 - absf(sin(i * 0.52)) * 0.35
		var s := Sprite3D.new()
		s.texture = Tex.bulb(cols[i % cols.size()])
		s.pixel_size = 0.03
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.modulate = Color(1.6, 1.6, 1.6)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.position = Vector3(x, y, -1.0)
		world.add_child(s)
	for x in [-7.5, -1.5, 4.5]:
		omni(Vector3(x + 1.5, 2.6, -0.6), Color("ffcf8a"), 1.3, 5.5, x == -1.5)
	for x in [-9.6, 9.6]:
		box(Vector3(0.18, 3.6, 0.18), Vector3(x, 1.8, -1.0), flat(Color("4a3a30")))
	board("🏮 ตลาดกังไนท์ 🏮", Vector3(0, 2.72, -4.36), Vector2(3.0, 0.5), Color("8a2a24"), 20, 0.0, Color("e0b23a"))
	# โคมแดงห้อยแถวหน้า
	for i in 6:
		var lt := Sprite3D.new()
		lt.texture = Tex.lantern()
		lt.pixel_size = 0.035
		lt.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		lt.shaded = false
		lt.modulate = Color(1.3, 1.2, 1.1)
		lt.position = Vector3(-7.0 + i * 2.8, 2.55, -1.3)
		world.add_child(lt)
	# โต๊ะพลาสติกนั่งกินแถวหน้า
	for t in [Vector3(-4.6, 0, 2.0), Vector3(1.4, 0, 2.1), Vector3(5.2, 0, 2.0)]:
		prop(Tex.plastic_table(Color("e0574f") if t.x < 0 else Color("3f86d6")), t, 0.04)
		block(Vector3(1.2, 1, 0.4), t + Vector3(0, 0.5, 0))
	# คนเดินตลาด
	var crowd := [[Vector3(-6.2, 0, 0.6), "up"], [Vector3(-2.6, 0, 1.4), "side"], [Vector3(2.8, 0, 0.4), "up"], [Vector3(6.4, 0, 1.2), "side"]]
	for i in crowd.size():
		var l := {"hair": ["short", "long", "pony", "bob"][i], "hair_c": [1, 0, 2, 4][i], "skin": [2, 1, 3, 0][i], "eyes": i, "outfit": ["casual", "dress", "casual", "dress"][i], "bottom": ["pants", "skirt", "skirt", "skirt"][i]}
		npc(l, crowd[i][0], crowd[i][1], i % 2 == 0)
	# ทางกลับ
	box(Vector3(1.8, 0.02, 1.2), Vector3(8.8, 0.01, 1.4), flat(Color("e8c46a")), false)
	add_item("exit", "กลับหอ (เรียกรถกลับ)", AABB(Vector3(8.0, 0, 0.8), Vector3(1.6, 1.4, 1.2)), Vector3(7.6, 0, 1.4))
	add_sign("🛺 จุดเรียกรถ", Vector3(8.8, 1.3, 1.4), 15, Color.WHITE, "btn")

	spawn_player(Vector3(-8.2, 0, 1.2), G.cur_look())
	player.face("side")
	hudc = Hud.new()
	hud.add_child(hudc)
	_refresh()


func _stall(i: int, x: float) -> void:
	var s: Dictionary = STALLS[i]
	var wood := mat(Tex.wood(Color("8a5a3a")), 32)
	box(Vector3(2.1, 0.9, 0.8), Vector3(x, 0.45, -2.2), wood)
	box(Vector3(2.2, 0.06, 0.9), Vector3(x, 0.92, -2.2), flat(Color("e8dcc8")), false)
	for px in [-1.0, 1.0]:
		box(Vector3(0.08, 2.3, 0.08), Vector3(x + px, 1.15, -2.55), flat(Color("5a4030")), false)
	var aw := box(Vector3(2.4, 0.06, 1.5), Vector3(x, 2.3, -2.2), mat(Tex.awning(s.a, s.b), 32), false)
	aw.rotation_degrees.x = 16
	box(Vector3(2.4, 0.25, 0.04), Vector3(x, 2.12, -1.47), mat(Tex.awning(s.a, s.b), 32), false)
	if s.id == "mala":
		# เตาปิ้งหม่าล่า มีควัน
		box(Vector3(0.9, 0.12, 0.4), Vector3(x + 0.5, 1.0, -2.05), flat(Color("2a2a33")), false)
		box(Vector3(0.8, 0.03, 0.3), Vector3(x + 0.5, 1.07, -2.05), flat(Color("ff7a3a")), false)
		omni(Vector3(x + 0.5, 1.3, -1.8), Color("ff8a4a"), 0.9, 1.6)
	for k in 3:
		var fp := prop(Tex.food(s.id), Vector3(x - 0.55 + k * 0.55, 0.95, -2.1), 0.03)
		fp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	vendors[s.id] = npc(Chars.vendor(i), Vector3(x, 0, -3.0), "down")
	add_sign("%s %d฿" % [s.name, s.price], Vector3(x, 2.65, -1.5), 15, Color.WHITE, "")
	omni(Vector3(x, 1.9, -1.9), Color("ffd89a"), 0.8, 2.6)
	add_item(s.id, "ร้าน" + s.name, AABB(Vector3(x - 1.05, 0, -2.6), Vector3(2.1, 1.0, 0.8)), Vector3(x, 0, -1.2), s.id == "moo_ping")


func _refresh() -> void:
	var has_moo := bought.has("moo_ping")
	hudc.set_quest("🏮 ตลาดกังไนท์", "เงินเหลือ %d บาท" % money, [
		["ซื้อหมูปิ้งฝากเอย", has_moo],
		["เดินชิมของอร่อย (ซื้อแล้ว %d อย่าง)" % bought.size(), bought.size() >= 2],
		["กลับหอ (จุดเรียกรถ ขวาสุด)", false],
	])
	set_quest("moo_ping", not has_moo)
	set_quest("exit", bought.size() >= 2 or money < 20)


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	unlock()
	await dlg.say("ฉัน", "ตลาดกังไนท์คนเยอะมาก ไฟสวยจัง ✨ งบวันนี้ [b]%d บาท[/b] — อย่าลืมหมูปิ้งฝากเอยด้วย!" % BUDGET, G.cur_look(), "happy")
	dlg.close()


func on_item(id: String) -> void:
	var me := G.cur_look()
	if id == "exit":
		var c := await dlg.choose("ฉัน", "ซื้อของ %d อย่าง เหลือเงิน %d บาท ... กลับหอเลยไหม?" % [bought.size(), money], ["กลับหอ 🛺", "เดินต่ออีกหน่อย"], me)
		dlg.close()
		if c == 0:
			G.flags["market"] = bought.duplicate()
			G.time_min = 20 * 60 + 15
			G.goto("travel", {"to": "home", "tod": "night", "next": "dorm", "args": {"mode": "night", "sub": "market"}})
		return
	var s: Dictionary
	for st in STALLS:
		if st.id == id:
			s = st
	var vl: Dictionary = vendors[id].look
	vendors[id].face("down")
	if money < s.price:
		await dlg.say("แม่ค้า", "%s %d บาทจ้า ... อ้าว เงินไม่พอเหรอหนู ไว้วันหลังนะจ๊ะ" % [s.name, s.price], vl)
		dlg.close()
		return
	var c2 := await dlg.choose("แม่ค้า", "%s ~ %s %s %d บาทจ้า รับไหมจ๊ะ?" % [s.line, s.name, s.unit, s.price], ["ซื้อเลย! (%d บาท)" % s.price, "ไว้ก่อนนะคะ"], vl, "happy")
	if c2 == 0:
		money -= s.price
		bought.append(id)
		G.add_mood(4)
		S.play("ok")
		hearts(player.global_position + Vector3(0, 1.6, 0), 3)
		await dlg.say("ฉัน", "ได้%sมาแล้ว 😋 [color=#e0577a]พลังใจ +4[/color] (เหลือ %d บาท)" % [s.name, money], me, "happy")
	dlg.close()
	_refresh()
