extends Node
## เล่นอัตโนมัติทั้งวัน + ถ่ายภาพหน้าจอ (ใช้ตรวจงาน)
## godot --path . -- --shots <dir> [--route grill|grab|market] [--place hospital|community|faculty]

var main: Node
var dir := ""
var n := 0
var route := "grill"
var place := "hospital"


func run(m: Node, d: String) -> void:
	main = m
	dir = d
	var args := OS.get_cmdline_user_args()
	if args.has("--route"):
		route = args[args.find("--route") + 1]
	if args.has("--place"):
		place = args[args.find("--place") + 1]
	DirAccess.make_dir_recursive_absolute(dir)
	S.enabled = false
	G.reset_all()
	G.force_event = {"grill": "grill", "grab": "grill", "market": "grill", "movie": "movie", "park": "park", "park_solo": "none"}.get(route, "grill")
	await wait(0.6)
	await shot("title")
	await flow()
	print("SHOTS DONE ", n)
	get_tree().quit()


func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	n += 1
	img.save_png(dir.path_join("%02d_%s.png" % [n, name]))
	print("shot ", name)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func cur() -> Node:
	return main.current


func until(cond: Callable, timeout: float = 20.0, what: String = "") -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= timeout:
		print("TIMEOUT waiting for ", what, " on ", main.current_name)


func dlg() -> Dialog:
	return cur().get("dlg")


## กดข้ามบทสนทนาจนกว่าจะเจอตัวเลือกหรือปิด
func skip(max_n: int = 12) -> void:
	for i in max_n:
		var d := dlg()
		if d == null or not d.visible or d._waiting_choice:
			return
		d._click()
		await wait(0.03)
		d._click()
		await wait(0.12)


func pick(i: int) -> void:
	await until(func(): return dlg() != null and dlg().visible and dlg()._waiting_choice, 10, "choice")
	await wait(0.3)
	dlg()._picked.emit(i)
	await wait(0.2)


func screen_is(nm: String) -> void:
	await until(func(): return main.current_name == nm and main.fader.modulate.a < 0.05, 25, nm)
	await wait(0.3)


func flow() -> void:
	G.goto("dorm", {"mode": "morning"})
	await screen_is("dorm")
	await wait(1.6)
	await shot("dorm_wake")
	await skip()
	await wait(0.4)
	await shot("dorm_room")
	var dm = cur()
	dm.player.global_position = Vector3(-0.4, 0, -1.3)
	dm.player.face("up")
	await wait(0.4)
	await shot("dorm_near_calendar")
	dm._show_calendar()
	await wait(0.5)
	await shot("calendar")
	dm._pop_closed.emit(0)
	await wait(0.3)
	dm.player.global_position = Vector3(-2.6, 0, -1.4)
	dm.on_item("pillow")
	await wait(0.5)
	await shot("pillow")
	await skip()
	dm.on_item("bath")
	await wait(1.0)
	await shot("shower")
	await until(func(): return dm.get_children().any(func(c): return c is Wardrobe) or (dlg().visible), 10, "after shower")
	await skip()
	await until(func(): return dm.get_children().any(func(c): return c is Wardrobe), 10, "wardrobe")
	await wait(0.4)
	var w: Wardrobe
	for c in dm.get_children():
		if c is Wardrobe:
			w = c
	await shot("wardrobe_default")
	w.look.hair = "pony"; w.look.hair_c = 3; w.look.eyes = 3; w.look.skin = 2
	w.look.outfit = "nurse" if place != "faculty" else "student"
	w.dir_i = 1
	w._rebuild()
	await wait(0.2)
	await shot("wardrobe_custom")
	w.tab = 1
	w.look.outfit = "hoodie"; w.look.hat = "band"
	w._rebuild()
	await wait(0.2)
	await shot("wardrobe_fashion")
	w.look.outfit = "nurse" if place != "faculty" else "student"; w.look.hat = "auto"
	w.tab = 2
	w._rebuild()
	await wait(0.2)
	await shot("wardrobe_face")
	w.tab = 0
	if place == "hospital":
		w.look.outfit = "scrub_mint"; w.look.hat = "scrub"; w.look.acc = "stetho"; w.look.shoes = "sneaker"
	elif place == "community":
		w.look.outfit = "comm_vest"; w.look.hat = "sun"
	w._rebuild()
	await wait(0.2)
	await shot("wardrobe_extra")
	# ของที่ยังไม่มี → เติมเหรียญแล้วซื้อ (ทดสอบร้าน + Achievement “สายแฟชั่น”)
	Prof.add_coins(400)
	w._buy_all()
	await wait(0.3)
	await shot("wardrobe_bought")
	var keep_sex: String = w.look.get("sex", "f")
	w._set_sex("m")
	await wait(0.2)
	await shot("wardrobe_male")
	w._set_sex(keep_sex)
	for it in w._unowned():   # ของรางวัล Achievement ที่ยังไม่ได้ → ถอดออก
		w.look[it[0]] = "auto"
	w._finish()
	await wait(0.4)
	await skip()
	await wait(0.4)
	await shot("dressed")
	dm.player.global_position = Vector3(3.3, 0, 0.95)
	await wait(0.3)
	dm.on_item("door")
	await wait(0.6)
	await shot("destinations")
	dm._dest.emit(place)
	await wait(0.4)
	for i in 3:
		await skip()
		if dlg().visible and dlg()._waiting_choice:
			dlg()._picked.emit(1)
			await wait(0.3)
	await screen_is("travel")
	await wait(1.8)
	await shot("travel_" + place)
	await screen_is("outside")
	await wait(1.4)
	await shot("arrive_" + place)
	await skip()
	await wait(0.5)
	await shot("work_card")
	cur()._pop_closed.emit(1)
	await wait(1.6)
	await shot("timelapse")
	await until(func(): return dlg().visible, 10, "evening line")
	await wait(0.3)
	await skip()
	if route == "park_solo":
		await until(func(): return cur().pop_depth > 0, 10, "line popup")
		await wait(0.4)
		await shot("line_group")
		cur()._pop_closed.emit(0)
		await wait(0.3)
		await skip()
		await until(func(): return dlg()._waiting_choice, 10, "alone choice")
		await shot("evening_choice")
		dlg()._picked.emit(2)
	else:
		await until(func(): return dlg().visible, 10, "friends")
		await wait(0.5)
		await shot("friends_arrive")
		await skip()
		await wait(0.3)
		await shot("evening_choice")
		var opt: int = {"grill": 0, "grab": 1, "market": 2, "movie": 0, "park": 0}[route]
		dlg()._picked.emit(opt)
	await wait(0.3)
	await skip()
	await screen_is("travel")
	await wait(1.5)
	await shot("travel_evening")
	match route:
		"grill": await _grill()
		"grab": await _grab()
		"market": await _market()
		"movie": await _movie()
		"park", "park_solo": await _park()


func _grill() -> void:
	await screen_is("grill")
	var g = cur()
	await wait(0.5)
	await shot("grill_intro")
	await skip()
	await until(func(): return g.running, 10, "grill start")
	# เล่นอัตโนมัติ: กดตอนเข็มอยู่กลางโซนทอง (พลาดบ้างเป็นบางจังหวะ)
	var t := 0.0
	var shot_at := [2.2, 6.0]
	var miss_every := 4
	var n_press := 0
	while t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if g.wait_t <= 0 and absf(g._rel() - g.zone_w * 0.5) < 0.06:
			n_press += 1
			if n_press % miss_every != 0:
				g._press()
		if shot_at.size() > 0 and t >= shot_at[0]:
			shot_at.pop_front()
			await shot("grill_play" if shot_at.size() == 1 else "grill_play2")
	print("grill score ", g.score, " combo ", g.combo, " burnt ", g.burnt)
	g.time_left = 0.05
	await wait(0.6)
	await shot("grill_result")
	G.goto("travel", {"to": "home", "tod": "night", "next": "dorm", "args": {"mode": "night", "sub": "grill"}})
	await _night_end()


func _grab() -> void:
	await screen_is("dorm")
	await wait(1.0)
	await skip()
	await wait(3.0)
	await shot("grab_wait")
	var dm = cur()
	dm.player.global_position = Vector3(3.3, 0, 0.95)
	dm.on_item("door")
	await screen_is("hall")
	await wait(1.0)
	await shot("hall")
	await skip()
	await wait(2.5)
	await shot("hall_rider")
	for i in 50:
		if cur().got:
			break
		await skip()
		await wait(0.3)
	await until(func(): return cur().got, 15, "food")
	await wait(0.5)
	await shot("hall_got")
	cur().on_item("door")
	await screen_is("dorm")
	await wait(1.0)
	await skip()
	dm = cur()
	dm.on_item("table")
	await wait(2.2)
	await shot("grab_eat")
	await until(func(): return dlg().visible, 15, "after eat")
	await skip()
	await _menu(1)


func _movie() -> void:
	await screen_is("cinema")
	await wait(1.0)
	await shot("cinema_arrive")
	await skip()
	await pick(1)
	await skip()
	var cn = cur()
	await wait(0.4)
	await shot("cinema_walk")
	cn.on_item("seat")
	await wait(3.0)
	await shot("cinema_playing")
	await until(func(): return cn.get_children().any(func(c): return c is ColorRect and c.mouse_filter == Control.MOUSE_FILTER_STOP), 12, "popcorn")
	await wait(1.0)
	await shot("cinema_popcorn")
	await until(func(): return dlg().visible, 25, "movie end")
	await shot("cinema_end")
	await skip()
	await screen_is("travel")
	await _night_end(2)


func _park() -> void:
	await screen_is("park")
	await wait(1.0)
	await shot("park_arrive")
	await skip()
	var pk = cur()
	pk.player.global_position = Vector3(-4.5, 0, -0.6)
	pk.on_item("bench")
	await wait(2.6)
	await shot("park_bench")
	await skip()
	pk.player.global_position = Vector3(6.6, 0, -0.4)
	pk.on_item("icecream")
	await skip()
	await wait(1.6)
	await shot("park_icecream")
	await until(func(): return dlg().visible, 10, "icecream end")
	await skip()
	pk.player.global_position = Vector3(-1.0, 0, -0.8)
	pk.on_item("photo")
	await until(func(): return pk.pop_depth > 0, 10, "photo")
	await wait(0.4)
	await shot("park_photo")
	pk._pop_closed.emit(0)
	await wait(0.4)
	await skip()
	pk.player.global_position = Vector3(9.0, 0, 1.4)
	pk.on_item("exit")
	await screen_is("travel")
	await _night_end(3)


func _market() -> void:
	await screen_is("market")
	await wait(1.0)
	await shot("market_arrive")
	await skip()
	var mk = cur()
	mk.player.global_position = Vector3(-7.5, 0, -1.0)
	await wait(0.4)
	mk.on_item("moo_ping")
	await wait(0.6)
	await shot("market_vendor")
	await pick(0)
	await skip()
	mk.player.global_position = Vector3(1.5, 0, -0.6)
	mk.on_item("thai_tea")
	await pick(0)
	await skip()
	await wait(0.6)
	await shot("market_walk")
	mk.player.global_position = Vector3(7.6, 0, 1.4)
	mk.on_item("exit")
	await pick(0)
	await screen_is("travel")
	await wait(1.0)
	await shot("travel_home_night")
	await _night_end(1)


func _night_end(first: int = 0) -> void:
	await screen_is("dorm")
	await wait(1.2)
	await shot("night_room")
	await skip()
	await _menu(first)


## เมนูก่อนนอน: ทำ 1 อย่าง (ถ้าไม่ใช่ “นอนเลย”) แล้วนอน
func _menu(first: int) -> void:
	await until(func(): return dlg()._waiting_choice, 10, "night menu")
	await wait(0.3)
	await shot("night_menu")
	dlg()._picked.emit(first)
	if first != 3:
		await screen_is(["night_movie", "night_game", "night_review"][first])
		cur().auto = true
		if first == 1:      # มุมเล่นเกมถามก่อนว่าเล่นเกมไหน
			await until(func(): return dlg()._waiting_choice or cur().game != null, 10, "game menu")
			if cur().game == null:
				dlg()._picked.emit(0)
		await until(func(): return cur().game != null, 10, "minigame")
		await wait(3.0)
		await shot(main.current_name)
		await until(func(): return dlg().visible, 70, "after activity")
		await skip()
		if first == 1:      # มุมเล่นเกมให้เลือกเล่นต่อได้ → กลับห้อง
			cur().auto = false
			G.goto("dorm", {"mode": "night", "resume": true})
		await screen_is("dorm")
		await until(func(): return dlg()._waiting_choice, 10, "night menu 2")
		dlg()._picked.emit(3)
	await pick(0)
	await screen_is("night_dream")
	cur().auto = true
	await until(func(): return cur().running, 10, "dream")
	await wait(4.0)
	await shot("night_dream")
	await until(func(): return dlg().visible, 70, "sleep")
	await skip()
	await screen_is("dayend")
	await shot("day_end")
