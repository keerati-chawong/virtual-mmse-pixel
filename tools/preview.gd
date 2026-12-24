extends Node
## ถ่ายภาพฉากเดียวแบบเร็ว (ใช้ตอนแต่งฉาก):
## godot --path . -- --preview <dir> <scene> [place]   เช่น  -- --preview /tmp/p outside community
## outside จะถ่าย 2 ภาพ: ตอนเช้า และตอนเย็น (หลังข้ามช่วงทำงาน)

var main: Node


func run(m: Node, dir: String, scene: String, place: String) -> void:
	main = m
	S.enabled = false
	G.reset_all()
	G.dressed = true
	G.place = place
	DirAccess.make_dir_recursive_absolute(dir)
	var args := {}
	if scene == "outside":
		args = {"place": place}
	elif scene == "assess":
		var pl := place if place != "" else "hospital"
		M.start(pl, "easy", "s1", "full")
		args = {"place": pl}
	elif scene == "dorm":
		args = {"mode": place if place != "" else "morning"}
	if scene == "gallery":   # โมเดลทุกตัว ทีละหน้า: -- --preview <dir> gallery <หน้า>
		var g = load("res://tools/gallery.gd").new()
		g.page = int(place)
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		main.content.add_child(g)
		await get_tree().create_timer(1.0).timeout
		await shot(dir, "gallery_" + place)
		get_tree().quit()
		return
	if scene == "travel":   # ฉากเดินทาง: -- --preview <dir> travel hospital,night
		var q := place.split(",")
		main._show("travel", {"to": q[0], "tod": q[1] if q.size() > 1 else "day"})
		await get_tree().create_timer(1.2).timeout
		await shot(dir, "travel_%s_1" % q[0])
		await get_tree().create_timer(2.6).timeout
		await shot(dir, "travel_%s_2" % q[0])
		get_tree().quit()
		return
	G.goto(scene, args)
	await get_tree().create_timer(2.2).timeout
	if scene == "title":
		await shot(dir, "title")
		get_tree().quit()
		return
	if scene == "grill":
		var g = main.current
		g.dlg.visible = false
		g.running = true
		await get_tree().create_timer(1.6).timeout
		await shot(dir, "grill")
		g.cook = [1.0, 0.3]
		g.stage = 1
		g.score[0] = 12
		await get_tree().create_timer(0.8).timeout
		await shot(dir, "grill_2")
		get_tree().quit()
		return
	await _close_all()
	if scene == "assess":
		main.current.dlg.visible = false
		main.current.hud.visible = false
	await shot(dir, scene + "_" + place + "_a")
	# ถ่ายขอบซ้าย/ขวาสุดของฉาก (กล้องเลื่อนสุดทาง) ไว้ตรวจขอบแมพ
	if main.current.player and scene != "dorm":
		var pl: Walker = main.current.player
		var p0 := pl.global_position
		for side in [["L", -30.0], ["R", 30.0]]:
			pl.global_position = Vector3(side[1], 0, p0.z)
			main.current._place_cam(1.0)
			await get_tree().create_timer(0.3).timeout
			await shot(dir, scene + "_" + place + "_" + side[0])
		pl.global_position = p0
		main.current._place_cam(1.0)
	if scene == "cinema":   # โหวตหนังผี → นั่ง → ถ่ายตอนหนังฉาย
		var cn = main.current
		cn.dlg._picked.emit(int(place) if place.is_valid_int() else 1)
		await _close_all()
		cn.on_item("seat")
		await get_tree().create_timer(3.2).timeout
		print("SCREEN ", cn.screen.visible, " ", cn.screen.material_override.albedo_color, " ", cn.screen.material_override.albedo_texture.get_size(), " playing=", cn.playing, " f=", cn._f)
		await shot(dir, scene + "_" + place + "_play")
	if scene == "outside":
		main.current._skip_work()
		await get_tree().create_timer(4.0).timeout
		await _close_all()
		await shot(dir, scene + "_" + place + "_b")
	get_tree().quit()


func _close_all() -> void:
	var cur = main.current
	for i in 12:
		var d: Dialog = cur.get("dlg")
		if d and d.visible and not d._waiting_choice:
			d._click(); await get_tree().create_timer(0.05).timeout
			d._click(); await get_tree().create_timer(0.1).timeout
	if cur.has_signal("_pop_closed") and cur.busy > 0 and not cur.dlg.visible:
		cur._pop_closed.emit(0)
	await get_tree().create_timer(0.6).timeout


func shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name)
