extends Diorama
## ในเต็นท์แม่หมอ (ตลาดกังไนท์): เปิดไพ่ทาโรต์ 3 ใบ ทำนายอีเว้นของวันข้างหน้า
## อีเว้นถูกสุ่มไว้แล้วใน Fate → คำทำนายจึงตรงจริง (ไพ่กลับหัว = บอกได้แค่ 1 ใน 2 อย่าง)

const PRICE := 40

var back := {}                # สถานะตลาดที่ต้องคืน (เงิน ของที่ซื้อ)
var teller: Walker
var ball_core: MeshInstance3D
var ball_light: OmniLight3D
var spread: TarotSpread
var _t := 0.0


func setup(args: Dictionary) -> void:
	back = args.get("back", {"money": PRICE, "bought": []})


func build() -> void:
	env.background_color = Color("140a26")
	env.ambient_light_color = Color("a98af0")
	env.ambient_light_energy = 0.32
	sun.light_energy = 0.0
	cam_offset = Vector3(0, 2.0, 7.4)
	cam_clamp = Rect2(0, 0, 0, 0)
	cam_y = 1.45

	box(Vector3(14, 0.2, 9), Vector3(0, -0.1, 0), mat(Tex.fabric(Color("4a2350"), Color("562a5c"), 6), 32), false)
	Models.put(world, "tent_drape", Vector3(0, 0, -2.4))
	for x in [-3.9, 3.9]:
		Models.put(world, "tent_drape", Vector3(x, 0, 0.6), -90.0 * signf(x))
	decal(Tex.rug(), Vector3(0, 0.02, 0.4), 18)
	Models.put(world, "tarot_table", Vector3(0, 0, 0.35))
	var c := Models.crystal(world, Vector3(0, 0.8, 0.15), 1.15)
	ball_core = c[1]
	ball_light = omni(Vector3(0, 1.5, 0.75), Color("b48aff"), 0.9, 3.4)
	for cx in [-0.85, 0.85]:
		Models.put(world, "candles", Vector3(cx, 0.8, 0.2), 40.0 * cx, 0.9, false)
	flicker(omni(Vector3(-1.0, 1.5, 0.7), Color("ffb060"), 0.6, 3.2), 0.25, 8.0)
	flicker(omni(Vector3(1.0, 1.5, 0.7), Color("ffb060"), 0.6, 3.2), 0.25, 9.0)
	omni(Vector3(-1.4, 2.2, 3.0), Color("ffd2b0"), 1.1, 4.6)      # ไฟหน้า ให้เห็นหน้าเราชัด
	omni(Vector3(0, 3.0, -1.6), Color("9a6af0"), 0.9, 3.4)
	# หีบ กองเทียน และไพ่ตั้งโชว์สองข้าง
	for sx in [-1.0, 1.0]:
		box(Vector3(0.9, 0.7, 0.6), Vector3(sx * 2.75, 0.35, -1.2), mat(Tex.wood(Color("7a4a34")), 32), false)
		Models.put(world, "candles", Vector3(sx * 2.95, 0.7, -1.15), sx * 80.0, 1.2, false)
		var q := quad(TarotArt.face("park" if sx < 0 else "movie"), Vector3(sx * 2.5, 0.98, -1.05), sx * -14.0, 170.0)
		q.rotation_degrees.x = -8
		flicker(omni(Vector3(sx * 2.9, 1.5, -0.7), Color("ffa050"), 0.9, 2.8), 0.3, 7.0 + sx)
	# พระจันทร์กับดาวห้อยจากเพดาน
	var mn := Models.put(world, "moon", Vector3(-1.55, 3.05, -1.5), 0.0, 1.1, false)
	sway(mn, 5.0, 0.7)
	for s in [Vector3(-2.7, 2.6, -1.4), Vector3(-0.7, 3.25, -1.8), Vector3(0.8, 3.15, -1.7), Vector3(1.7, 2.75, -1.4), Vector3(2.7, 3.0, -1.6)]:
		var st := Models.put(world, "star", s, 0.0, randf_range(0.7, 1.1), false)
		sway(st, 9.0, randf_range(0.6, 1.1))
		box(Vector3(0.012, 1.6, 0.012), s + Vector3(0, 0.9, 0), flat(Color("e8b84a")), false)
	dust(Vector3(0, 1.6, 0.3), Vector3(2.4, 1.2, 1.0), 26, Color(0.85, 0.7, 1.0, 0.55))

	teller = npc(Chars.teller(), Vector3(0, 0.12, -0.75), "down")
	teller.sprite.pixel_size = 0.05
	spawn_player(Vector3(-1.75, 0, 1.0), G.cur_look())
	player.face("side")
	busy = 1        # ฉากนั่งคุย ไม่ต้องเดิน


func tick(_d: float) -> void:
	if ball_core:
		_t += _d
		var p := 0.5 + 0.5 * sin(_t * 1.8)
		ball_core.scale = Vector3.ONE * (0.85 + 0.25 * p)
		ball_light.light_energy = 0.6 + 0.4 * p


func after_build() -> void:
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	var tl := teller.look
	await dlg.say("แม่หมอ", "เข้ามาสิจ๊ะหนู ... ไพ่บอกแม่ว่าคืนนี้จะมีพยาบาลตัวน้อยแวะมา 🔮", tl, "happy")
	while is_inside_tree():
		var can: bool = not Fate.read_today()
		var opts := ["เปิดไพ่ดูอีเว้นวันข้างหน้า (%d บาท) 🃏" % PRICE if can else "ทวนคำทำนายของคืนนี้ 🃏", "ไพ่บอกอะไรได้บ้าง? 📖", "ไว้วันหลังนะ กลับไปเดินตลาด 🏮"]
		var c := await dlg.choose("แม่หมอ", "อยากรู้เรื่องของ[b]วันข้างหน้า[/b]ไหมล่ะ? (มีเงิน %d บาท)" % back.money, opts, tl)
		match c:
			0:
				if not can:
					await _recap()
				elif back.money < PRICE:
					await dlg.say("แม่หมอ", "ค่าครู %d บาทจ้ะ ... เงินไม่พอเหรอ ไม่เป็นไร วันหลังมาใหม่นะ ไพ่ไม่หนีไปไหน" % PRICE, tl)
				else:
					await _reading()
			1:
				await dlg.say("แม่หมอ", "แม่เปิดให้ 3 ใบ: [b]พรุ่งนี้กลางวัน[/b] · [b]พรุ่งนี้เย็น[/b] · และอีกใบใน[b] 2–3 วันข้างหน้า[/b]", tl)
				await dlg.say("แม่หมอ", "ไพ่[b]ตั้งตรง[/b] = เห็นชัด เกิดแน่ · ไพ่[b]กลับหัว[/b] = ดวงยังไม่นิ่ง เป็นได้สองทาง", tl)
				await dlg.say("แม่หมอ", "รู้ล่วงหน้าแล้วจะได้[b]เตรียมตัว[/b]ทัน เรื่องร้ายก็เบา เรื่องดีก็ยิ่งดี คำทำนายจดไว้ใน[b]ปฏิทิน[/b]ที่ห้องให้ด้วยนะ", tl, "happy")
			_:
				await dlg.say("แม่หมอ", "ขอให้โชคดีนะจ๊ะ ดวงดาวจะคอยดูแลหนู ✨", tl, "happy")
				dlg.close()
				G.goto("market", {"back": back})
				return


func _reading() -> void:
	var tl := teller.look
	back.money -= PRICE
	S.play("ok")
	await dlg.say("แม่หมอ", "หลับตา หายใจเข้าลึก ๆ นึกถึงวันข้างหน้า ...", tl, "closed")
	dlg.close()
	var reading := Fate.read()
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.03, 0.15, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.5, 0.4)
	spread = TarotSpread.new()
	add_child(spread)
	move_child(dlg, -1)
	await get_tree().process_frame
	await spread.choose(reading)
	for i in 3:
		await spread.reveal(i)
		var r: Dictionary = reading[i]
		var card: Dictionary = Fate.CARDS[r.id]
		var when := Fate.when_text(r.day, r.slot)
		if r.alt == "":
			await dlg.say("แม่หมอ", "[b]%s (%s)[/b] — %s" % [card.name, card.en, card.say], tl)
			await dlg.say("แม่หมอ", "%s: [color=#7a3fb0][b]%s %s[/b][/color]  %s" % [when, card.icon, card.t, card.tip], tl, "happy")
		else:
			var o: Dictionary = Fate.CARDS[r.alt]
			await dlg.say("แม่หมอ", "อืม ... ไพ่[b]%s[/b]ออกมา[b]กลับหัว[/b] ดวงยังไม่นิ่งเลยนะใบนี้" % card.name, tl, "oh")
			await dlg.say("แม่หมอ", "%s: อาจเป็น [color=#7a3fb0][b]%s %s[/b][/color] หรือไม่ก็ [color=#7a3fb0][b]%s %s[/b][/color] ทางใดทางหนึ่ง" % [when, card.icon, card.t, o.icon, o.t], tl)
	G.add_mood(4)
	G.add_time(20)
	await dlg.say("แม่หมอ", "จำไว้นะ ไพ่แค่บอกว่าอะไร[b]อาจจะ[/b]เกิดขึ้น ส่วนจะรับมือยังไง อยู่ที่ตัวหนูเอง 💜  [color=#e0577a]พลังใจ +4[/color]", tl, "happy")
	Prof.unlock("fortune")
	spread.queue_free()
	dim.queue_free()


func _recap() -> void:
	var lines := Fate.upcoming(G.day + 1)
	await dlg.say("แม่หมอ", "คืนนี้เปิดไปแล้วจ้ะ เปิดซ้ำดวงจะเพี้ยน แม่ทวนให้ฟังนะ\n" + "\n".join(lines.map(func(l): return "🔮 " + l)), teller.look)
