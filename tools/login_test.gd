extends Node
## ทดสอบระบบล็อกอินอัตโนมัติ (บัญชีจริงจะถูกสร้างใน URL ที่ระบุ ใช้กับเซิร์ฟเวอร์ทดสอบเท่านั้น)
## godot --path . -- --logintest <dir> [--login-url http://127.0.0.1:8765/exec]

var main: Node
var dir := ""
var n := 0
var bad := 0


func run(m: Node, d: String) -> void:
	main = m
	dir = d
	DirAccess.make_dir_recursive_absolute(dir)
	S.enabled = false
	var id := "ทดสอบ%d" % (randi() % 100000)
	# เล่นแบบไม่ล็อกอินไว้ก่อน 1 คน เพื่อเช็คการย้ายความคืบหน้า
	Acc.play_as_guest()
	G.day = 3
	G.save()
	Prof.add_coins(25)
	await Acc.logout()
	main._show("title", {})
	await wait(0.6)
	var p := panel()
	ok("เปิดมาเจอหน้าล็อกอิน", p != null)
	await shot("register")
	await fill(p, id, "1234", "9999")
	ok("PIN ไม่ตรงกัน", p.status.text.contains("ไม่ตรงกัน"))
	await shot("pin_mismatch")
	p.remember.button_pressed = true
	await fill(p, id, "1234", "1234")
	await idle(p)
	ok("สมัครสำเร็จ", Acc.logged_in() and Acc.display_name() == id)
	ok("ย้ายความคืบหน้าเดิมมา", G.day == 3 and Prof.coins() == 75)
	await wait(1.5)   # รอ fade จบ
	await shot("title_logged_in")
	G.day = 6
	G.look.hair = "bun"
	Prof.add_coins(100)
	Prof.stat_add("ทดสอบสถิติ", 4)
	G.fate.told["7"] = {"day": "rain"}
	G.save()
	if Acc.online():
		await until(func(): return not Acc._meta().dirty and not Acc._syncing, 25.0)
		ok("ส่งขึ้น Sheet แล้ว", not Acc._meta().dirty and int(Acc._meta().base) > 0)
		Acc.log_result({"place": "hospital", "difficulty": "easy", "mode": "full", "case": "ทดสอบ", "score_given": 24,
			"score_truth": 25, "score_max": 30, "stars": 2, "miss": 1, "coins": 50})
		await wait(1.5)
		# เปิดเกมใหม่โดยยังจำการล็อกอินไว้ แต่ไฟล์ในเครื่องหาย (เหมือนย้ายเครื่อง)
		wipe_user()
		G.reload()
		ok("ไฟล์ในเครื่องหาย", G.day == 1)
		Acc.mode = ""
		Acc._load_session()
		main._show("title", {})
		await Acc._resume()
		ok("เปิดเกมใหม่แล้วได้ความคืบหน้าจาก Sheet", G.day == 6 and Prof.coins() == 175)
		ok("ดวงและสถิติมินิเกมตามมาด้วย", G.fate.told.has("7") and Prof.stat("ทดสอบสถิติ") == 4)
	await Acc.logout()
	ok("ออกจากระบบแล้วไม่เห็นเซฟของคนอื่น", G.day == 3 and not Acc.logged_in()
		and G.fate.told.is_empty() and Prof.stat("ทดสอบสถิติ") == 0)
	if Acc.online():
		Acc.meta = {}
	main._show("title", {})
	await wait(0.5)
	p = panel()
	ok("จำชื่อเล่นล่าสุด", p.tab == "login" and p.nick.text == id)
	await fill(p, id, "0000")
	await idle(p)
	ok("PIN ผิด", p.status.text.contains("PIN ไม่ถูกต้อง"))
	await shot("wrong_pin")
	await fill(p, "ไม่มีคนนี้", "1234")
	await idle(p)
	ok("ไม่มีชื่อนี้", p.status.text.contains("ยังไม่มีชื่อนี้"))
	await fill(p, id.to_upper() + " ", "1234")
	await idle(p)
	ok("ล็อกอินกลับมาได้ความคืบหน้าเดิม", G.day == 6 and Prof.coins() == 175)
	G.reset_all()
	ok("เริ่มใหม่", G.day == 1 and Prof.coins() == 50)
	await Acc.logout()
	Acc.meta = {}
	ok("เริ่มใหม่ถูกส่งขึ้นด้วย", await Acc.login(id, "1234") == "" and G.day == 1 and Prof.coins() == 50)
	ok("ชื่อซ้ำสมัครไม่ได้", (await Acc.register(id, "5555")).contains("มีคนใช้แล้ว"))
	print("LOGINTEST DONE bad=%d" % bad)
	get_tree().quit(1 if bad else 0)


func ok(what: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL ") + what + ("" if cond else " · day=%d coins=%d" % [G.day, Prof.coins()]))
	if not cond:
		bad += 1

func wipe_user() -> void:
	for f in ["save.json", "profile.json"]:
		if FileAccess.file_exists(Acc.path(f)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Acc.path(f)))
	Acc.meta = {}
	Acc._save_session()

func panel() -> LoginPanel:
	for c in main.current.get_children():
		if c is LoginPanel:
			return c
	return null

func fill(p: LoginPanel, nick: String, pin: String, pin2: String = "") -> void:
	p.nick.text = nick
	p.pin.text = pin
	if p.pin2:
		p.pin2.text = pin2
	p.submit.pressed.emit()
	await wait(0.2)

## รอจนคำขอของหน้าล็อกอินตอบกลับ (หรือหน้าต่างปิดไปแล้วเพราะสำเร็จ)
func idle(p) -> void:
	await until(func(): return not is_instance_valid(p) or p.is_queued_for_deletion() or not p.busy, 25.0)

func until(cond: Callable, limit: float) -> void:
	var end := Time.get_ticks_msec() + int(limit * 1000)
	while not cond.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(dir.path_join("%02d_%s.png" % [n, name]))
