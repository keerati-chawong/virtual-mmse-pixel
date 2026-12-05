extends Node
## ทดสอบเดินด้วยปุ่ม WASD + คลิกเมาส์ที่สิ่งของ: godot --path . -- --keytest

var main: Node

func run(m: Node) -> void:
	main = m
	S.enabled = false
	G.reset_all()
	G.goto("dorm", {"mode": "morning"})
	await get_tree().create_timer(2.5).timeout
	var dm = main.current
	var d: Dialog = dm.get("dlg")
	for i in 8:
		await press(KEY_SPACE, 0.05)
		await get_tree().create_timer(0.35).timeout
	await get_tree().create_timer(0.5).timeout
	print("dlg size=", d.size, " box=", d.box.position, " can_move=", dm.can_move(), " dlg=", d.visible, " near=", dm.near_id)
	for k in [KEY_D, KEY_A, KEY_W, KEY_S, KEY_LEFT]:
		var p0: Vector3 = dm.player.global_position
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.5).timeout
		var up := ev.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await get_tree().create_timer(0.2).timeout
		print(OS.get_keycode_string(k), " moved ", dm.player.global_position - p0)
	# คลิกเมาส์ที่ปฏิทิน ต้องเดินไปแล้วเปิดหน้าต่างปฏิทิน
	var a: AABB = dm.items["calendar"].aabb
	var sp: Vector2 = dm.world_to_screen(a.get_center())
	var mm := InputEventMouseMotion.new()
	mm.position = sp
	mm.global_position = sp
	Input.parse_input_event(mm)
	Input.warp_mouse(sp)
	await get_tree().create_timer(0.2).timeout
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = sp
		mb.global_position = sp
		Input.parse_input_event(mb)
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	print("click calendar at ", sp, " -> popup open=", dm.busy > 0)
	# ปุ่มกลับหน้าเมนู: คลิกปุ่ม → ถามยืนยัน (เกมหยุด) → Esc = เล่นต่อ → กดอีกครั้ง → กลับหน้าเมนู
	var mbtn: Button = main.menu_btn
	var bp := mbtn.get_global_rect().get_center()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = bp
		ev.global_position = bp
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	print("menu btn visible=", mbtn.visible, " modal=", is_instance_valid(main.menu_modal), " paused=", get_tree().paused)
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/claude-0/menu_modal.png")
	await press(KEY_ESCAPE, 0.1)
	await get_tree().create_timer(0.3).timeout
	print("after esc modal=", is_instance_valid(main.menu_modal), " paused=", get_tree().paused)
	main._ask_menu()
	main._to_menu()
	await get_tree().create_timer(1.5).timeout
	print("back to menu screen=", main.current_name, " btn visible=", mbtn.visible)
	get_tree().quit()


func press(k: int, hold: float) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(hold).timeout
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
