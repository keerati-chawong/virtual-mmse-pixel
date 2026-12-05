extends Node
## เล่นช่วงทำงาน (ประเมิน MMSE) อัตโนมัติ + ถ่ายภาพ (ใช้ตรวจงาน)
## godot --path . -- --mmse <dir> [--place hospital|community] [--diff easy|medium|hard] [--mode full|orient] [--miss N] [--male] [--case p2]
##   --case k = บังคับเคส (เช่น p2 = เคส 2 นายประเสริฐ ที่เลือกคำถามเองทุกข้อ)
##   --miss N = จงใจให้คะแนนข้อ 1–2 ผิด N ครั้ง (ทดสอบ Achievement “อาจารย์จะเขกหัว”)

var main: Node
var dir := ""
var n := 0
var place := "hospital"
var diff := "easy"
var mode := "full"
var miss := 0
var shot_kinds := {}


func run(m: Node, d: String) -> void:
	main = m
	dir = d
	var args := OS.get_cmdline_user_args()
	if args.has("--place"):
		place = args[args.find("--place") + 1]
	if args.has("--diff"):
		diff = args[args.find("--diff") + 1]
	if args.has("--mode"):
		mode = args[args.find("--mode") + 1]
	if args.has("--miss"):
		miss = int(args[args.find("--miss") + 1])
	if args.has("--case"):
		M.force_case = args[args.find("--case") + 1]
	DirAccess.make_dir_recursive_absolute(dir)
	S.enabled = false
	G.reset_all()
	G.dressed = true
	G.look.outfit = "nurse" if place == "hospital" else "comm_vest"
	if args.has("--male"):
		G.look.sex = "m"
		G.look.hair = "short"
		G.look.bottom = "pants"
	main._show("outside", {"place": place})
	await wait(1.2)
	await skip_dialog()
	await until(func(): return cur().pop_depth > 0, 10, "work card")
	await wait(0.4)
	await shot("work_card")
	cur()._pop_closed.emit(2)                  # เริ่มประเมิน MMSE
	await wait(0.5)
	await shot("pick_diff")
	cur()._pop_closed.emit(1 + ["easy", "medium", "hard"].find(diff))
	await wait(0.5)
	await shot("pick_mode")
	cur()._pop_closed.emit(1 if mode == "orient" else 2)
	await wait(0.5)
	await shot("case_card")
	cur()._pop_closed.emit(1)                  # 🎲 สุ่มใหม่
	await wait(0.5)
	await shot("case_reroll")
	cur()._pop_closed.emit(2)
	await until(func(): return main.current_name == "assess" and main.fader.modulate.a < 0.05, 20, "assess")
	await wait(1.4)
	await play_assess()
	await until(func(): return main.current_name == "outside" and main.fader.modulate.a < 0.05, 20, "evening")
	await wait(1.6)
	await shot("evening_back")
	for i in 40:
		if dlg() != null and dlg()._waiting_choice:
			break
		await skip_dialog()
		await wait(0.3)
	await wait(0.3)
	await shot("friends_invite")
	print("MMSE coins=%d ach=%s info=%s" % [Prof.coins(), str(Prof.data.ach.keys()), str(G.flags.get("mmse", {}))])
	print("MMSE DONE ", n)
	get_tree().quit()


func play_assess() -> void:
	var a = cur()
	var t := 0.0
	var steps := 0
	while main.current_name == "assess" and t < 600.0:
		steps += 1
		var d := dlg()
		if a.pop_depth > 0:
			await wait(0.35)
			if a.score_state is Dictionary and not a.score_truth.is_empty() and not a.score_truth.has("one") and not a.score_truth.has("pick") and a.score_state.size() < a.score_truth.size():
				await once("score_rows")
				for k in a.score_truth:
					a.score_state[k] = int(a.score_truth[k])
			else:
				var kind: String = "briefing" if a.log_.is_empty() else "popup"
				if a.log_.has("write") and not shot_kinds.has("proof_write") and a.log_.write.has("sc") and not a.log_.write.has("given"):
					kind = "proof_write"
				elif a.log_.has("draw") and not shot_kinds.has("proof_draw") and a.log_.draw.has("sc") and not a.log_.draw.has("given"):
					kind = "proof_draw"
				elif a.result_info.size() > 0:
					kind = "result"
					await wait(0.5)
				await once(kind)
			a._pop_closed.emit(0)
			await wait(0.25)
		elif d != null and d.visible and d._waiting_choice:
			await wait(0.15)
			if d.name_label.text == "📋 ใบคะแนน":
				await once("score_one")
				var truth := int(a.score_truth.get("one", 1))
				var pick := 0 if truth == 1 else 1
				if miss > 0:
					miss -= 1
					pick = 1 - pick
				if a.score_truth.has("pick"):
					await once("score_pick")
					pick = int(a.score_truth.pick)
				d._picked.emit(pick)
			else:
				if d.text.text.contains("จะถามเรื่องอะไรต่อ"):
					await once("orient_topic" if not a.log_.has("place") else "place_topic")
				elif d.text.text.contains("ว่าอย่างไร?") and a.log_.has("place") and not shot_kinds.has("place_phrase"):
					await once("place_phrase")
				elif d.text.text.contains("จุดตัด"):
					await once("interpret")
				else:
					await once("choice_%s" % a.log_.size())
				d._picked.emit(0)
			await wait(0.2)
		elif d != null and d.visible:
			d._click()
			await wait(0.02)
			d._click()
			await wait(0.06)
		else:
			await wait(0.1)
		t += 0.1


func once(kind: String) -> void:
	if shot_kinds.has(kind):
		return
	shot_kinds[kind] = true
	await shot(kind)


func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	n += 1
	img.save_png(dir.path_join("%02d_%s_%s.png" % [n, place, name]))
	print("shot ", name)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func cur() -> Node:
	return main.current


func dlg() -> Dialog:
	return cur().get("dlg")


func until(cond: Callable, timeout: float = 20.0, what: String = "") -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= timeout:
		print("TIMEOUT waiting for ", what, " on ", main.current_name)


func skip_dialog(max_n: int = 14) -> void:
	for i in max_n:
		var d := dlg()
		if d == null or not d.visible or d._waiting_choice:
			return
		d._click()
		await wait(0.03)
		d._click()
		await wait(0.12)
