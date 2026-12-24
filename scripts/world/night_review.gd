extends NightScene
## ทวนเคสที่โต๊ะหนังสือ: ไฟโคมอุ่น ๆ หน้าต่างกลางคืน + มินิเกม “ให้คะแนนทันใจ”


func scene() -> void:
	key = "review"
	cam_offset = Vector3(0, 1.0, 6.2)
	cam_y = 1.35
	env.ambient_light_energy = 0.36
	room(Color("e6d6c0"), 9.0, 4.4)
	Models.put(world, "study_desk", Vector3(0, 0, 0.55))
	Models.put(world, "desk_lamp", Vector3(1.15, 0.82, 0.6), 0.0, 1.15, false)
	omni(Vector3(0.75, 1.5, 0.95), Color("ffcf8a"), 1.5, 3.6)
	omni(Vector3(-1.6, 2.6, 1.6), Color("ffe2c0"), 0.6, 5.0)
	omni(Vector3(-2.6, 2.2, -1.6), Color("7a8ad8"), 0.8, 3.0)
	quad(Tex.window(true), Vector3(-2.3, 2.35, -2.07), 0, 24, true)
	quad(Tex.board(), Vector3(1.9, 2.55, -2.07), 0, 20)
	quad(Tex.clock(G.time_min), Vector3(0.15, 3.0, -2.07), 0, 30)
	box(Vector3(1.9, 0.07, 0.36), Vector3(2.0, 1.75, -1.95), mat(Tex.wood(Color("b88050")), 32), false)
	for x in [1.4, 1.95, 2.5]:
		prop(Tex.books(), Vector3(x, 1.78, -1.9), 0.026)
	prop(Tex.plant(), Vector3(-3.6, 0, -1.4), 0.05)
	dust(Vector3(0.8, 1.6, 0.9), Vector3(0.6, 0.5, 0.3), 10, Color(1, 0.92, 0.7, 0.3))
	player = Walker.new(G.cur_look())
	world.add_child(player)
	player.position = Vector3(0, 0.14, -0.3)
	player.collision_layer = 0
	player.shadow.visible = false
	player.face("down")


func play() -> void:
	var me := G.cur_look()
	var mm: Dictionary = G.flags.get("mmse", {})
	var intro := "วันนี้ยังไม่ได้ประเมินเคส — ทวนเกณฑ์ MMSE ไว้ก่อนดีกว่า"
	if not mm.is_empty():
		intro = "[b]เคสวันนี้: %s[/b]  ·  คะแนนที่บันทึก %d  ·  ที่ควรได้ %d  %s" % [mm.case, mm.given, mm.truth, "⭐".repeat(int(mm.stars))]
	if not await how_to("📚 ทวนเคส: ให้คะแนนทันใจ", intro + "\n\nอ่านคำตอบของผู้ป่วยข้อ 1–2 แล้วตัดสินว่าได้ [b]1[/b] หรือ [b]0[/b] คะแนน (8 ข้อ) ปิดท้ายด้วยจุดตัดคะแนน 1 ข้อ\n[color=#5b7085](คีย์บอร์ด: ← 0 คะแนน · → 1 คะแนน)[/color]", "เปิดสมุด ▶"):
		back_to_room()
		return
	var g := QuickScore.new()
	g.answered.connect(func(ok: bool): pop3d("💡" if ok else "💦", Vector3(0.6, 1.9, 0.0)))
	var r := await run_game(g)
	var first := not G.flag("coin_review_all")
	G.set_flag("coin_review_all")
	var tail := reward(key, r, 6, 45)
	if first and r.score > 0:
		var n: int = r.score * Prof.COIN_RULES.review_per
		Prof.add_coins(n)
		tail += " [color=#a8740c]ตอบถูก 🪙 +%d[/color]" % n
	await dlg.say("ฉัน", ("แม่นมาก! ถูก %d / %d ข้อ พรุ่งนี้พร้อมลุยแล้ว ✍" if r.good else "ถูก %d / %d ข้อ ... ข้อที่พลาดจดไว้แล้ว พรุ่งนี้ต้องจำได้ 📝") % [r.score, r.max] + tail, me, "happy")
	back_to_room()
