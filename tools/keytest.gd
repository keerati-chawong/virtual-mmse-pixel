extends Node
## ทดสอบเดินด้วยปุ่ม WASD: godot --path . -- --keytest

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
