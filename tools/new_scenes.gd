extends Node
## เล่นฉากร้านไพ่ทาโรต์ / ฉากกลางคืนอัตโนมัติ + ถ่ายภาพ (ใช้ตรวจงาน)
## godot --path . -- --scene <dir> <market|tarot|rain|night_movie|night_game|night_review|night_dream> [ตัวเลือก]

var main: Node
var dir := ""
var what := ""
var n := 0


func run(m: Node, d: String, scene: String, opt: String) -> void:
	main = m
	dir = d
	what = scene
	DirAccess.make_dir_recursive_absolute(dir)
	S.enabled = false
	G.reset_all()
	G.dressed = true
	G.look.outfit = "dress" if scene in ["market", "tarot"] else "pajama"
	await call("_" + scene, opt)
	print("SCENE DONE ", scene)
	get_tree().quit()


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%02d_%s.png" % [what, n, name]))


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func dlg() -> Dialog:
	return main.current.get("dlg")


func until(cond: Callable, timeout: float = 15.0, label: String = "") -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= timeout:
		print("TIMEOUT ", label)


func next(max_n: int = 1) -> void:
	for i in max_n:
		if dlg() == null or not dlg().visible or dlg()._waiting_choice:
			return
		dlg()._click()
		await wait(0.03)
		dlg()._click()
		await wait(0.12)


func pick(i: int) -> void:
	await until(func(): return dlg().visible and dlg()._waiting_choice, 10, "choice")
	await wait(0.2)
	dlg()._picked.emit(i)
	await wait(0.2)


func _market(_o: String) -> void:
	G.goto("market")
	await wait(2.4)
	await next(3)
	await wait(0.3)
	var mk = main.current
	mk.player.global_position = Vector3(-12.4, 0, -0.4)
	mk._place_cam(1.0)
	await wait(0.4)
	await shot("shop")
	mk.player.global_position = Vector3(-14.2, 0, 1.0)
	mk._place_cam(1.0)
	await wait(0.2)
	await shot("edge")
	mk.on_item("tarot")
	await until(func(): return main.current_name == "tarot", 5, "tarot")
	print("back money=", main.current.back.money)


func _tarot(_o: String) -> void:
	G.goto("tarot", {"back": {"money": 100, "bought": ["roti"]}})
	await wait(2.2)
	await shot("tent")
	await next(2)
	await pick(0)
	await next(2)
	await until(func(): return main.current.spread != null, 5, "spread")
	await until(func(): return main.current.spread._ready_pick, 8, "fan")
	await wait(0.3)
	await shot("fan")
	for i in [2, 5, 8]:
		main.current.spread._pick(main.current.spread._fan[i])
		await wait(0.5)
	for i in 3:
		await until(func(): return dlg().visible, 8, "card")
		await wait(1.2)
		await shot("card%d" % (i + 1))
		await next(1)
		await wait(0.4)
		if i == 2:
			await shot("card3b")
		await next(1)
	await next(2)
	await until(func(): return dlg()._waiting_choice, 8, "menu")
	assert(main.current.back.money == 60)
	await wait(0.4)
	await pick(0)
	await wait(1.6)
	await shot("recap")
	await next(1)
	await pick(2)
	await next(1)
	await until(func(): return main.current_name == "market", 6, "market")
	await wait(1.5)
	assert(main.current.money == 60 and main.current.bought == ["roti"])
	await shot("back_to_market")
	G.goto("dorm", {"mode": "morning"})
	await wait(2.4)
	await next(4)
	main.current._show_calendar()
	await wait(0.5)
	await shot("calendar")


func _rain(o: String) -> void:
	G.place = "hospital"
	G.look.outfit = "nurse"
	G.fate.plan["1"] = {"day": o if o != "" else "rain", "eve": "none"}
	if not OS.get_cmdline_user_args().has("--surprise"):
		G.fate.told["1"] = {"day": {"id": o if o != "" else "rain", "alt": ""}}
	G.goto("outside", {"place": "hospital"})
	await wait(2.0)
	await shot("arrive")
	for i in 14:
		await next(1)
		await wait(0.4)
		await shot("d%d" % i)
		if main.current.pop_depth > 0:
			break


func _night_scene(scene: String, setup_cb: Callable = Callable()) -> void:
	G.look.outfit = "hoodie"
	G.time_min = 21 * 60
	if main.current_name == scene:      # เริ่มฉากเดิมใหม่ → ผ่านหน้าอื่นก่อน
		G.goto("dayend")
		await until(func(): return main.current_name == "dayend", 5, "between")
		await wait(0.6)
	G.flags["night"] = {"sub": "market", "ate": false, "got_food": false, "done": {}}
	G.goto(scene)
	await until(func(): return main.current_name == scene, 5, scene)
	if setup_cb.is_valid():
		setup_cb.call(main.current)
	main.current.auto = true


func _finish_night(expect: String) -> void:
	await until(func(): return dlg().visible, 60, "result")
	await wait(1.6)
	await shot("result")
	await next(4)
	await until(func(): return main.current_name == expect, 8, expect)
	await wait(1.8)
	await shot(expect)


func _night_movie(_o: String) -> void:
	await _night_scene("night_movie")
	await until(func(): return main.current.game != null, 8, "game")
	await wait(4.0)
	await shot("play")
	await _finish_night("dorm")


func _night_game(o: String) -> void:
	await _night_scene("night_game", func(s): s.force = int(o))
	await until(func(): return main.current.game != null, 8, "game")
	await wait(6.0)
	await shot("play")
	await until(func(): return dlg().visible, 60, "result")
	await wait(1.4)
	await shot("result")


func _night_review(_o: String) -> void:
	await _night_scene("night_review")
	await until(func(): return main.current.game != null, 8, "game")
	var g = main.current.game
	g.auto = false
	await wait(1.0)      # ข้อแรกอาจถูกตอบอัตโนมัติไปแล้ว รอให้จบก่อน
	await shot("question")
	g.pick(1 - g.qs[g.i].ok)
	await wait(0.4)
	await shot("wrong")
	g.auto = true
	g.next()
	await _finish_night("dorm")


func _night_dream(_o: String) -> void:
	await _night_scene("night_dream")
	await until(func(): return main.current.running, 8, "game")
	await wait(2.6)
	await shot("walk")
	await until(func(): return main.current.state == "jump" and main.current.ok_n > 1, 20, "jump")
	await wait(0.35)
	await shot("jump")
	await _finish_night("dayend")
	print("sheep=", G.flags.get("sheep"), " told=", G.fate.told, " ach=", Prof.has_ach("sheep"))


## แตะจอจริง ๆ ด้วยเมาส์ (ไม่ใช้ auto) ครบทุกมินิเกม — ตรวจว่าคลิก/แตะไปถึงเกม
func _taps(_o: String) -> void:
	await _night_scene("night_dream")
	main.current.auto = false
	await until(func(): return main.current.pop_depth > 0 or main.current.running, 5, "howto")
	if not main.current.running:
		main.current._pop_closed.emit(1)
	await until(func(): return main.current.state == "walk" and main.current.sheep.position.x < 1.6, 9, "sheep")
	click(Vector2(500, 300))
	await wait(0.2)
	print("dream tap -> ", main.current.state)
	for g in [["delivery", 0], ["memory", 1]]:
		await _night_scene("night_game", func(s): s.force = g[1])
		await until(func(): return main.current.game != null, 8, "game")
		var mg = main.current.game
		mg.auto = false
		await wait(0.4)
		var r: Rect2 = mg.get_global_rect()
		if g[0] == "delivery":
			mg.lane = 1
			click(r.position + Vector2(300, 40))
			await wait(0.1)
			print("delivery up -> lane ", mg.lane)
			click(r.position + Vector2(300, 380))
			await wait(0.1)
			print("delivery down -> lane ", mg.lane)
		else:
			# auto อาจพลิกไปแล้วบางใบ → รอให้เกมว่างก่อน แล้วแตะการ์ดที่ยังคว่ำสองใบ
			if mg.open.size() == 1:
				mg.tap(range(12).filter(func(i): return not i in mg.open)[0])
			await until(func(): return mg.open.is_empty() and mg.lock_t <= 0.0, 4, "memory idle")
			await wait(0.4)
			var n0: int = mg.moves
			for i in range(12).filter(func(i): return not mg.found.has(mg.deck[i])).slice(0, 2):
				click(mg.cards[i].get_global_rect().get_center())
				await wait(0.15)
			var hov = get_viewport().gui_get_hovered_control()
			print("memory tap x2 -> moves ", n0, " -> ", mg.moves, " (hover: ", hov, ")")
	# ออกกลางเกมด้วยปุ่ม “กลับหน้าเมนู” แล้วเข้าใหม่ ต้องไม่ค้าง
	main._ask_menu()
	await wait(0.2)
	main._to_menu()
	await until(func(): return main.current_name == "title", 5, "title")
	print("menu exit mid-game ok, paused=", get_tree().paused)
	await wait(0.6)
	await _night_scene("night_movie")
	await until(func(): return main.current.game != null, 8, "game")
	var rg = main.current.game
	rg.auto = false
	var s0: int = rg.score
	await until(func(): return rg.notes.any(func(q): return not q.has("done") and absf(q.t - rg.t) < 0.05), 6, "note")
	for q in rg.notes:
		if not q.has("done"):
			click(rg.buttons[q.k].get_global_rect().get_center())
			break
	await wait(0.2)
	print("movie tap -> score ", s0, " -> ", rg.score)
	await _night_scene("night_review")
	await until(func(): return main.current.game != null, 8, "game")
	var qg = main.current.game
	qg.auto = false
	await wait(0.8)
	var i0: int = qg.marks.size()
	click(qg.row.get_child(0).get_global_rect().get_center())
	await wait(0.2)
	print("review tap -> marks ", i0, " -> ", qg.marks.size())
	G.goto("tarot", {"back": {"money": 100, "bought": []}})
	await wait(2.2)
	await next(2)
	await pick(0)
	await next(2)
	await until(func(): return main.current.spread != null and main.current.spread._ready_pick, 9, "fan")
	for i in [1, 5, 9]:
		click(main.current.spread._fan[i].get_global_rect().position + Vector2(40, 60))
		await wait(0.5)
	print("tarot taps -> picked ", main.current.spread._picked.size())


func click(at: Vector2) -> void:
	var k := get_viewport().get_screen_transform() * at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = k
		e.global_position = k
		Input.parse_input_event(e)
		await get_tree().process_frame
