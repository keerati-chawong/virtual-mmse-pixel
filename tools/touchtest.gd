extends Node
## ทดสอบจอสัมผัสด้วยอีเวนต์นิ้วจำลอง (จอย · เดินไปกดไป · แตะสิ่งของ · แตะพื้นในโซนจอย · สลับเป็นคีย์บอร์ด):
## godot --path . --resolution 1170x540 -- --touch 390 --touchtest <dir>

var main: Node
var fails := 0
## Safari บน iPad/iPhone ให้เลขนิ้วเป็นเลขใหญ่/ติดลบ ไม่ได้เริ่มที่ 0 — ทดสอบด้วย --ios-ids
var id0 := -1373465412 if OS.get_cmdline_user_args().has("--ios-ids") else 0

func run(m: Node, dir: String) -> void:
	main = m
	DirAccess.make_dir_recursive_absolute(dir)
	S.enabled = false
	G.reset_all()
	G.goto("dorm", {"mode": "morning"})
	await wait(2.6)
	var dm: Diorama = main.current
	var pad: TouchPad = main.get_children().filter(func(c): return c is TouchPad)[0]
	ok("pad hidden during dialog", not pad.visible)
	# แตะกล่องบทสนทนาเพื่อข้าม
	for i in 12:
		if dm.dlg.visible:
			await tap(dm.dlg.box.get_global_rect().get_center())
			await wait(0.1)
	await wait(0.4)
	ok("dialog closed by tapping", not dm.dlg.visible)
	ok("pad visible", pad.visible)
	var home := pad.stick_home()
	dm.player.global_position = Vector3(0.6, 0, 0.6)
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var p0 := dm.player.global_position
		touch(0, home, true)
		drag(0, home + d * 60)
		await wait(0.35)
		var mv := dm.player.global_position - p0
		touch(0, home + d * 60, false)
		await wait(0.1)
		var p1 := dm.player.global_position
		await wait(0.2)
		ok("stick %s moved %s" % [d, mv.snappedf(0.01)], Vector2(mv.x, mv.z).dot(d) > 0.2)
		ok("stops on release", dm.player.global_position.distance_to(p1) < 0.01 and dm.player.target == null)
	# นิ้วโป้งซ้ายจับจอยค้างไว้ นิ้วขวากดปุ่ม "ใช้" ที่ปฏิทิน
	dm.player.global_position = dm.items["calendar"].stand
	await wait(0.3)
	print("near=", dm.near_id)
	await shot(dir, "pad_near")
	touch(0, home, true)
	touch(1, pad.use_center(), true)
	await wait(0.4)
	touch(1, pad.use_center(), false)
	touch(0, home, false)
	ok("use button with stick held opens something", dm.busy > 0 or dm.dlg.visible)
	ok("pad hidden under popup", not pad.visible)
	await _close(dm)
	# แตะปฏิทินเยื้องไปเล็กน้อยก็ต้องโดน
	dm.player.global_position = Vector3(1.5, 0, 0.8)
	await wait(0.8)
	var a: AABB = dm.items["calendar"].aabb
	await tap(dm.world_to_screen(a.get_center()))
	await wait(3.0)
	ok("tap on item walks and uses it", dm.busy > 0 or dm.dlg.visible)
	await _close(dm)
	# แตะสั้น ๆ ในโซนจอย = เดินไปจุดนั้น
	dm.player.global_position = Vector3(1.0, 0, 0.5)
	await wait(0.8)
	await tap(Vector2(dm.size.x * 0.33, dm.size.y * 0.7))
	await wait(0.1)
	ok("short tap in stick zone walks", dm.player.target != null)
	await wait(1.0)
	# คีย์บอร์ด → ซ่อนปุ่มบนจอ, แตะ → กลับมา
	var k := InputEventKey.new()
	k.physical_keycode = KEY_D
	k.pressed = true
	Input.parse_input_event(k)
	await wait(0.2)
	ok("keyboard hides pad", not Touch.active and not pad.visible)
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await tap(Vector2(dm.size.x * 0.5, 30))
	await wait(0.2)
	ok("touch shows pad again", Touch.active and pad.visible)
	print("TOUCHTEST DONE fails=", fails)
	get_tree().quit(1 if fails else 0)


func _close(dm: Diorama) -> void:
	for i in 6:
		if dm.dlg.visible:
			dm.dlg._click()
		elif dm.busy > 0:
			dm._pop_closed.emit(0)
		await wait(0.15)
	await wait(0.4)

func ok(what: String, cond: bool) -> void:
	if not cond:
		fails += 1
	print("ok   " if cond else "FAIL ", what)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## ส่งผ่าน Input ตามจริง (พิกัดหน้าต่าง) — Godot จะสร้างเมาส์จำลองจากนิ้วแรกให้เอง
func _win(p: Vector2) -> Vector2:
	return get_window().get_final_transform() * p

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id0 + i
	e.position = _win(p)
	e.pressed = down
	Input.parse_input_event(e)

func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id0 + i
	e.position = _win(p)
	Input.parse_input_event(e)

func tap(p: Vector2) -> void:
	touch(0, p, true)
	await wait(0.05)
	touch(0, p, false)
	await wait(0.05)

func shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))
