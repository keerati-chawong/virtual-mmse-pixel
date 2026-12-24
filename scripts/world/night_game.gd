extends NightScene
## มุมเล่นเกม: บีนแบ็ก ตู้เกม ไฟนีออน — เลือกเล่นได้ 3 เกม (ไรเดอร์ส่งยา · จับคู่อุปกรณ์พยาบาล · จับดาว)

const LAST_CALL := 23 * 60 + 30

var force := 0            # เกมที่ให้เล่นตอนทดสอบ
var _neon: Array = []
var _t := 0.0


func scene() -> void:
	key = "game"
	cam_offset = Vector3(0, 1.6, 7.2)
	cam_y = 1.35
	env.ambient_light_energy = 0.32
	env.ambient_light_color = Color("8f8af0")
	room(Color("6a6aa8"), 10.0, 5.2)
	decal(Tex.rug(), Vector3(0.1, 0.012, 0.5), 22)
	Models.put(world, "arcade", Vector3(-2.7, 0, -1.7), 14.0, 1.25)
	var s := quad(FilmArt.frame(0, 3), Vector3(-2.7, 1.44, -1.52), 14.0, 164.0, true)
	s.rotation_degrees.x = -14
	Models.put(world, "beanbag", Vector3(0.3, 0, 0.1), 0.0, 1.2)
	# ชั้นวางของ + ตลับเกม
	box(Vector3(2.0, 0.08, 0.4), Vector3(2.5, 1.75, -2.3), mat(Tex.wood(Color("dcb68c"))), false)
	mdl("books", Vector3(1.95, 1.79, -2.25), {"scale": 1.2})
	prop(Tex.cat_pillow(), Vector3(2.6, 1.79, -2.2), 0.02)
	mdl("plant", Vector3(3.2, 1.79, -2.25), {"scale": 0.6})
	box(Vector3(1.8, 0.7, 0.6), Vector3(2.6, 0.35, -2.1), mat(Tex.wood(Color("b88050"))), false)
	Models.put(world, "popcorn", Vector3(2.2, 0.7, -2.0), 0.0, 0.9)
	night_window(Vector3(0.1, 2.3, -2.48))
	# เส้นไฟนีออนรอบผนัง
	for n in [[Vector3(9.6, 0.05, 0.05), Vector3(0, 3.35, -2.42)], [Vector3(0.05, 0.05, 4.6), Vector3(-4.85, 3.35, 0)], [Vector3(0.05, 0.05, 4.6), Vector3(4.85, 3.35, 0)], [Vector3(9.6, 0.04, 0.04), Vector3(0, 0.2, -2.42)]]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		box(n[0], n[1], m, false)
		_neon.append(m)
	_neon.append(omni(Vector3(-2.8, 2.8, -1.4), Color.WHITE, 1.5, 5.0))
	_neon.append(omni(Vector3(2.8, 2.8, -1.4), Color.WHITE, 1.5, 5.0))
	omni(Vector3(0.3, 1.6, 2.2), Color("cfe0ff"), 0.9, 4.0)
	player = Walker.new(G.cur_look())
	world.add_child(player)
	player.position = Vector3(0.3, 0.22, 0.42)
	player.collision_layer = 0
	player.shadow.visible = false
	player.face("down")


func auto_choice() -> int:
	return force


func tick(delta: float) -> void:
	_t += delta
	for i in _neon.size():
		var c := Color("ff5fa8").lerp(Color("5fb8ff"), 0.5 + 0.5 * sin(_t * 0.9 + i * 1.3))
		if _neon[i] is Light3D:
			_neon[i].light_color = c
		else:
			_neon[i].albedo_color = c


func play() -> void:
	var me := G.cur_look()
	while is_inside_tree():
		var done: Dictionary = G.flags.get("night", {}).get("done", {})
		var tag := func(id: String) -> String: return ("   ✔ %d" % done[id]) if done.has(id) else ""
		var c := force if auto else await dlg.choose("ฉัน", "มุมเล่นเกมของเรา! คืนนี้เล่นอะไรดี? (%s น.)" % G.clock(), [
			"ไรเดอร์ส่งยา 🛵" + tag.call("delivery"), "จับคู่อุปกรณ์พยาบาล 🃏" + tag.call("memory"), "จับดาว ⭐" + tag.call("star"), "พอแล้ว กลับไปที่ห้อง"], me, "happy")
		dlg.close()
		if c == 3:
			break
		var line: String = await [_delivery, _memory, _star][c].call()
		if line != "":
			await dlg.say("ฉัน", line, me, "happy")
		if auto:
			return
		if G.time_min >= LAST_CALL:
			await dlg.say("ฉัน", "ดึกมากแล้ว วางเครื่องก่อนดีกว่า 😪", me, "closed")
			break
	back_to_room()


func _console(g: MiniGame) -> Dictionary:
	var c := GameConsole.new()
	hud.add_child(c)
	var r := await run_game(g, c.screen)
	c.queue_free()
	return r


func _delivery() -> String:
	if not await how_to("🛵 ไรเดอร์ส่งยา", "ขี่มอเตอร์ไซค์ส่งยาไปโรงพยาบาล!\n[b]แตะครึ่งบน / ครึ่งล่าง[/b]ของจอเพื่อเปลี่ยนเลน เก็บกล่องยา หลบกรวย หลุม และน้องหมา" + keys_hint("W · S หรือ ↑ ↓")):
		return ""
	var r := await _console(DeliveryGame.new())
	var tail := reward("delivery", r, 8, 20)
	return ("ส่งยาถึงมือคุณหมอ %d กล่อง! มือโปรมาก 😎" if r.good else "ส่งได้ %d กล่อง ... ถนนเส้นนี้หลุมเยอะจริง ๆ 😅") % r.score + tail


func _memory() -> String:
	if not await how_to("🃏 จับคู่อุปกรณ์พยาบาล", "แตะการ์ดทีละ 2 ใบ จำตำแหน่งแล้วหาให้ครบ [b]6 คู่[/b]\nยิ่งพลิกน้อยครั้ง ยิ่งได้คะแนนมาก"):
		return ""
	var r := await _console(MemoryGame.new())
	var tail := reward("memory", r, 8, 20)
	return ("ความจำดีมาก! ได้ %d / %d คะแนน 🧠" if r.good else "ครบทุกคู่แล้ว ได้ %d / %d คะแนน 😆") % [r.score, r.max] + tail


func _star() -> String:
	var n := await Fx.phone_game(self)
	var tail := reward("star", {"score": n, "max": Fx.PhoneGame.ROUNDS, "good": n >= 5}, 8, 20)
	return ("ได้ %d ดาว! มือขึ้นมาก 😎" if n >= 5 else "ได้ %d ดาว ... เกือบแล้ว อีกตาเดียว! 😆") % n + tail
