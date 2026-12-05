extends Diorama
## ช่วงทำงาน: ประเมิน MMSE กับผู้ป่วย
##   โรงพยาบาล = ข้างเตียงในหอผู้ป่วยอายุรกรรม · ชุมชน = ใต้ถุนบ้านผู้สูงอายุ (เยี่ยมบ้านกับ อสม.)
## เนื้อหาข้อสอบ/เคส/เกณฑ์อยู่ใน scripts/mmse/data.gd (D) · พฤติกรรมผู้ป่วยอยู่ใน scripts/mmse/parts.gd
## ลำดับ: แนะนำตัว → ถามทีละข้อ (ข้อ 1–2 ถามทีละข้อย่อย) → ให้คะแนนบนใบคะแนน → แปลผล → สรุปผล + เหรียญ + Achievement

var place := "hospital"
var hudc: Hud
var patient: Walker
var plook: Dictionary
var log_ := {}            # part_id → บันทึก
var score_state := {}     # แถวคะแนนที่กำลังกรอกอยู่ (ให้ tools/ ใช้เล่นอัตโนมัติ)
var score_truth := {}
var running := false
var result_info := {}


func setup(args: Dictionary) -> void:
	place = args.get("place", "hospital")


func build() -> void:
	G.time_min = maxi(G.time_min, 9 * 60)
	env.tonemap_exposure = 0.9
	env.ambient_light_energy = 0.4
	cam_offset = Vector3(0, 5.2, 10.2)
	cam_y = 0.9
	post.set_shader_parameter("focus_center", 0.56)
	var sc := M.scn()
	plook = _patient_look(sc)
	if M.is_comm():
		_build_home()
	else:
		_build_ward()
	hudc = Hud.new()
	hud.add_child(hudc)
	hudc.hint.text = "เลือกคำพูด = คลิก หรือกดเลข 1–9   ·   Space / Enter = ข้ามบทพูด"
	_update_pad()


func _patient_look(sc: Dictionary) -> Dictionary:
	var male: bool = sc.sex == "m"
	var l := {"hair": "short" if male else "bun", "hair_c": 6, "skin": 2 if male else 1, "eyes": 1, "bottom": "pants", "hat": "none", "sex": sc.sex}
	if M.is_comm():
		l.outfit = "elder_m" if male else "elder"
		l.bottom = "pants" if male else "skirt"
	else:
		l.outfit = "patient"
	return l


# ============================================================
# ฉาก
# ============================================================
func _build_ward() -> void:
	env.background_color = Color("dfeaf3")
	env.ambient_light_color = Color("f2f6ff")
	box(Vector3(10.0, 0.3, 6.0), Vector3(0, -0.15, -0.2), mat(Tex.floor_tile(Color("cddbe5"), Color("b9cad8")), 32), false)
	walk_floor(Vector2(9, 5), Vector3(0, 0, -0.2))
	var wall_m := mat(Tex.wall(Color("d3ebe6")), 32)
	box(Vector3(10.4, 3.0, 0.2), Vector3(0, 1.5, -2.6), wall_m)
	box(Vector3(0.2, 3.0, 6.0), Vector3(-5.1, 1.5, -0.2), wall_m)
	box(Vector3(0.2, 3.0, 6.0), Vector3(5.1, 1.5, -0.2), wall_m)
	box(Vector3(10.0, 0.9, 0.04), Vector3(0, 0.45, -2.48), flat(Color("9fcac6")), false)   # ผนังกันเปื้อนครึ่งล่าง
	box(Vector3(10.0, 0.06, 0.06), Vector3(0, 0.92, -2.47), flat(Color("5f9aa8")), false)
	block(Vector3(10, 1, 0.2), Vector3(0, 0.5, 2.6))
	# เตียงผู้ป่วยเตียง 12 (ผู้ป่วยนั่งพิงหัวเตียง)
	var metal := flat(Color("8fa9c2"))
	box(Vector3(1.3, 0.5, 2.3), Vector3(1.4, 0.25, -1.35), metal)
	box(Vector3(1.24, 0.16, 2.2), Vector3(1.4, 0.56, -1.35), mat(Tex.sheet(), 32), false)
	box(Vector3(1.3, 0.9, 0.08), Vector3(1.4, 0.7, -2.45), flat(Color("5f84aa")), false)
	box(Vector3(0.7, 0.14, 0.4), Vector3(1.4, 0.7, -2.15), mat(Tex.sheet(), 32), false)
	patient = npc(plook, Vector3(1.4, 0.3, -1.65), "down")
	patient.collision_layer = 0
	box(Vector3(1.28, 0.14, 1.1), Vector3(1.4, 0.68, -0.72), mat(Tex.fabric(Color("6fa8dc"), Color("a9cff0"), 4), 32), false)   # ผ้าห่ม
	box(Vector3(1.3, 0.5, 0.06), Vector3(1.4, 0.45, -0.22), flat(Color("5f84aa")), false)
	# โต๊ะคร่อมเตียง + อุปกรณ์ MMSE
	box(Vector3(0.9, 0.05, 0.45), Vector3(0.25, 0.86, -0.9), flat(Color("e8dcc8")))
	box(Vector3(0.06, 0.84, 0.06), Vector3(-0.15, 0.42, -0.9), metal, false)
	prop(Tex.books(), Vector3(0.1, 0.89, -0.95), 0.02)
	# เสาน้ำเกลือ ตู้ข้างเตียง ม่านกั้น
	box(Vector3(0.05, 2.0, 0.05), Vector3(2.35, 1.0, -2.0), metal, false)
	box(Vector3(0.22, 0.32, 0.06), Vector3(2.35, 1.85, -2.0), flat(Color("d6f0f7")), false)
	box(Vector3(0.6, 0.8, 0.5), Vector3(-0.2, 0.4, -2.2), mat(Tex.wood(Color("c9a77e")), 32))
	prop(Tex.plant(), Vector3(4.5, 0, -2.0), 0.03)
	box(Vector3(0.04, 0.04, 4.6), Vector3(-1.2, 2.7, -0.3), metal, false)
	box(Vector3(0.06, 2.4, 1.6), Vector3(-1.2, 1.4, -1.6), mat(Tex.fabric(Color("9fd0dc"), Color("c6e6ee"), 6), 32), false)
	# เตียงข้าง ๆ (มีผู้ป่วยอีกคน) — ให้หอผู้ป่วยดูมีชีวิต
	box(Vector3(1.3, 0.5, 2.3), Vector3(-3.2, 0.25, -1.35), metal)
	box(Vector3(1.24, 0.16, 2.2), Vector3(-3.2, 0.56, -1.35), mat(Tex.sheet(), 32), false)
	var other := Chars.patient()
	npc(other, Vector3(-3.2, 0.3, -1.7), "down").collision_layer = 0
	box(Vector3(1.28, 0.14, 1.2), Vector3(-3.2, 0.68, -0.72), mat(Tex.fabric(Color("e8a07e"), Color("f6c9b0"), 4), 32), false)
	var nurse := {"hair": "bun", "hair_c": 0, "skin": 1, "eyes": 2, "outfit": "scrub_sky", "bottom": "pants", "hat": "scrub"}
	wander(nurse, [Vector3(-4.4, 0, 0.6), Vector3(-2.0, 0, 0.4), Vector3(-2.0, 0, 0.9)], 0.4, Vector2(2.0, 4.0))
	# ของบนผนังที่ใช้ตรวจคำตอบ
	quad(Tex.rain_window(), Vector3(3.6, 1.65, -2.49), 0, 30, true)
	box(Vector3(1.7, 0.06, 0.18), Vector3(3.6, 1.04, -2.42), flat(Color("f6f7fa")), false)
	quad(Tex.mmse_calendar(), Vector3(-0.2, 1.45, -2.49), 0, 30)
	board("%s · ชั้น 5 · เตียง 12" % M.scn().ward, Vector3(1.4, 2.35, -2.45), Vector2(2.6, 0.38), Color("2f6fb8"), 13)
	omni(Vector3(3.6, 1.6, -1.9), Color("d8ecff"), 0.5, 3.2)
	omni(Vector3(0.6, 2.6, -0.4), Color("fff6e8"), 0.3, 6.0)
	light_shaft(Vector3(3.4, 0.9, -1.5), Vector2(0.7, 2.4), Vector3(-50, 0, 0), Color(0.85, 0.92, 1.0, 0.05))
	add_item("calendar", "ปฏิทิน", AABB(Vector3(-0.7, 0.9, -2.55), Vector3(1.0, 1.1, 0.3)), Vector3(-0.2, 0, -1.4))
	add_item("window", "หน้าต่าง (ดูฤดู)", AABB(Vector3(2.8, 1.0, -2.55), Vector3(1.6, 1.3, 0.3)), Vector3(3.4, 0, -1.4))
	add_item("ward", "ป้ายหอผู้ป่วย", AABB(Vector3(0.1, 2.1, -2.55), Vector3(2.6, 0.5, 0.3)), Vector3(1.2, 0, -0.1))
	cam_clamp = Rect2(-0.4, -0.4, 1.6, 0.6)
	spawn_player(Vector3(0.0, 0, 0.2), G.cur_look())
	player.face("side")


func _build_home() -> void:
	env.background_color = Color("a8daf5")
	env.ambient_light_color = Color("f4f7ff")
	sun.light_energy = 0.8
	island(Vector2(26, 14), Vector3(0, 0, -1.0), mat(Tex.dirt(), 32), 0.6)
	box(Vector3(26, 0.05, 4.0), Vector3(0, 0.0, 4.0), mat(Tex.grass(), 32), false)
	walk_floor(Vector2(9, 5), Vector3(0, 0, -0.2))
	block(Vector3(9, 1, 0.2), Vector3(0, 0.5, 2.3))
	block(Vector3(0.2, 1, 5), Vector3(-4.5, 0.5, -0.2))
	block(Vector3(0.2, 1, 5), Vector3(4.5, 0.5, -0.2))
	# บ้านไม้ยกพื้น: ใต้ถุนเปิดโล่ง เสาไม้ + พื้นชั้นบน
	var post_m := mat(Tex.wood(Color("7a5236")), 32)
	for px in [-3.6, -1.2, 1.2, 3.6]:
		for pz in [-2.4, 0.0]:
			box(Vector3(0.18, 2.2, 0.18), Vector3(px, 1.1, pz), post_m, pz < -1.0)
	box(Vector3(8.0, 0.16, 3.0), Vector3(0, 2.28, -1.2), post_m, false)
	box(Vector3(8.0, 2.0, 0.12), Vector3(0, 3.36, -2.6), mat(Tex.planks(Color("b98352")), 32), false)
	gable(Vector3(0, 4.36, -1.3), 8.8, 3.6, 1.3, mat(Tex.zinc(Color("8fa3b4")), 32))
	box(Vector3(8.0, 0.9, 0.08), Vector3(0, 0.45, -2.55), mat(Tex.planks(Color("a5693f")), 32), false)   # ฝากั้นใต้ถุนด้านหลัง
	# แคร่ไม้ไผ่ (ผู้สูงอายุนั่ง)
	var bamboo := mat(Tex.wood(Color("d9b36a")), 32)
	box(Vector3(2.0, 0.08, 1.1), Vector3(2.4, 0.48, -1.2), bamboo, false)
	for lx in [1.5, 3.3]:
		for lz in [-1.65, -0.75]:
			box(Vector3(0.08, 0.48, 0.08), Vector3(lx, 0.24, lz), bamboo, false)
	patient = npc(plook, Vector3(2.4, 0.12, -1.25), "down")
	patient.collision_layer = 0
	block(Vector3(2.0, 1.0, 1.1), Vector3(2.4, 0.5, -1.2))
	# โต๊ะเตี้ย อุปกรณ์ + กระติกน้ำ
	box(Vector3(0.8, 0.05, 0.5), Vector3(0.7, 0.42, -1.0), bamboo)
	prop(Tex.books(), Vector3(0.6, 0.45, -1.05), 0.02)
	prop(Tex.water_jar(), Vector3(-3.1, 0, -1.9), 0.04)
	# อสม. นั่ง/ยืนอยู่ด้วย + ไก่ + หมา
	var vhv := {"hair": "bun", "hair_c": 0, "skin": 2, "eyes": 1, "outfit": "comm_vest", "bottom": "pants"}
	npc(vhv, Vector3(3.3, 0, 0.7), "side", true).collision_layer = 0
	for c in [[Vector3(-2.4, 0, 0.8), false], [Vector3(-1.6, 0, 1.4), true], [Vector3(3.4, 0, 1.2), false]]:
		peck(prop(Tex.chicken(c[1]), c[0], 0.035), 0.9)
	prop(Tex.dog(true), Vector3(-2.6, 0, -1.7), 0.035)
	# ของที่ใช้ตรวจคำตอบ: ปฏิทินแขวนเสา ป้ายบ้านเลขที่
	quad(Tex.mmse_calendar(), Vector3(-1.2, 1.5, 0.1), 0, 34)
	board(D.HOME_ADDR, Vector3(-2.4, 1.85, -2.48), Vector2(2.4, 0.36), Color("6a4030"), 12)
	# รอบนอก: ต้นไม้ กล้วย ทุ่งหญ้า ให้ไม่โล่ง
	for tx in [-9.0, -6.2, 6.0, 9.2]:
		sway(prop(Tex.tree(int(absf(tx)) % 3), Vector3(tx, 0, -3.4), 0.06), 1.0, 0.9)
	for bx in [-5.2, 5.4]:
		sway(prop(Tex.banana(), Vector3(bx, 0, -1.2), 0.05), 2.0)
	for bx in [-7.0, -3.5, 3.0, 7.5]:
		prop(Tex.bush(), Vector3(bx, 0, 2.6), 0.045)
	leaves(Vector3(0, 3.0, -2.0), Vector3(6.0, 0.4, 1.0), 6)
	add_item("calendar", "ปฏิทินแขวนเสา", AABB(Vector3(-1.7, 1.0, 0.0), Vector3(1.0, 1.0, 0.3)), Vector3(-1.2, 0, 0.7))
	add_item("window", "มองออกไปข้างนอก (ดูฤดู)", AABB(Vector3(-4.4, 0.0, 1.4), Vector3(2.0, 2.0, 0.8)), Vector3(-3.4, 0, 1.0))
	add_item("ward", "ป้ายบ้านเลขที่", AABB(Vector3(-3.6, 1.6, -2.6), Vector3(2.4, 0.5, 0.3)), Vector3(-2.4, 0, -1.6))
	cam_clamp = Rect2(0.4, -0.4, 1.4, 0.6)
	spawn_player(Vector3(1.0, 0, 0.4), G.cur_look())
	player.face("side")


# ============================================================
# ของในฉากที่ใช้ตรวจคำตอบ
# ============================================================
func on_item(id: String) -> void:
	match id:
		"calendar": await _open_cal()
		"window": await _open_win()
		"ward": await _open_ward()

func _open_cal() -> void:
	var v := UI.vbox(10)
	var h := UI.hbox(16)
	h.add_child(UI.pix(Tex.mmse_calendar(), 6))
	h.add_child(UI.rich(D.CAL_TEXT, 18))
	h.get_child(1).custom_minimum_size.x = 520
	v.add_child(h)
	await popup("📅 ปฏิทิน", v, ["ปิด"], 760)

func _open_win() -> void:
	var v := UI.hbox(16)
	if not M.is_comm():
		v.add_child(UI.pix(Tex.rain_window(), 5))
	var t := UI.rich(D.WIN_TEXT if not M.is_comm() else "ฟ้าครึ้ม มีฝนตกปรอย ๆ เมื่อเช้า ทุ่งนารอบบ้านเขียวชอุ่ม ชาวบ้านกำลังดำนา — ตรงกับ [b]ฤดูฝน[/b] ของช่วงเดือนกรกฎาคม", 18)
	t.custom_minimum_size.x = 420
	v.add_child(t)
	await popup("🌧 ข้างนอก", v, ["ปิด"], 720)

func _open_ward() -> void:
	var t := UI.rich(D.ward_text(), 18)
	t.custom_minimum_size.x = 640
	await popup("🪧 " + D.ward_title(), t, ["ปิด"], 720)


# ============================================================
# ลำดับการประเมิน
# ============================================================
func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	unlock()
	await _briefing()
	running = true
	var me := G.cur_look()
	var sc := M.scn()
	var pn: String = sc.name
	await dlg.say("ฉัน", M.polite(D.t("สวัสดีค่ะ{c} ดิฉันเป็นนักศึกษาพยาบาลนะคะ วันนี้ขออนุญาตถามคำถามเกี่ยวกับความจำสักครู่ ใช้เวลาไม่นานค่ะ")), me, "happy")
	await dlg.say(pn, D.t("ได้{k} ถามมาได้เลย"), plook)
	for part in M.parts():
		await _part_intro(part)
		match part.scr:
			"time": await _orient(part)
			"cmd": await _cmd(part)
			_: await _spart(part)
		_update_pad()
	dlg.close()
	await dlg.say("ฉัน", M.polite(D.t("ขอบคุณมากนะคะ{c} เสร็จแล้วค่ะ พักผ่อนเยอะ ๆ นะคะ")), me, "happy")
	await dlg.say(pn, D.t("ขอบใจนะหนู{k}"), plook, "happy")
	dlg.close()
	var interp := {}
	if M.mode == "full":
		interp = await _interpret()
	await _result(interp)
	running = false
	G.set_flag("worked")
	G.goto("outside", {"place": place, "phase": "evening"})


func _briefing() -> void:
	var sc := M.scn()
	var d := D.diff_of(M.diff)
	var v := UI.vbox(10)
	var top := UI.hbox(14)
	top.add_child(UI.pix(Chars.portrait(plook), 3.2))
	var tv := UI.vbox(4)
	tv.add_child(UI.head("%s · %d ปี" % [sc.name, sc.age], 24, UI.INK))
	var chips := UI.flow(6)
	chips.add_child(UI.chip("ระดับ%s" % d.t, d.tint.lightened(0.75), d.tint))
	chips.add_child(UI.chip(D.setting_of(M.setting).t, UI.BRAND_SOFT, UI.BRAND))
	chips.add_child(UI.chip("การศึกษา: " + D.cut_of(sc.edu).short, UI.SURFACE_2, UI.INK_2))
	chips.add_child(UI.chip("ครบ 11 ข้อ (30 คะแนน)" if M.mode == "full" else "ฝึกข้อ 1–2 (10 คะแนน)", UI.OK_SOFT, UI.OK))
	tv.add_child(chips)
	top.add_child(tv)
	v.add_child(top)
	var story := UI.rich(D.story_of(sc, M.setting), 17)
	story.custom_minimum_size = Vector2(680, 0)
	v.add_child(story)
	v.add_child(UI.rich("[color=#2f6fb8][b]วิธีเล่น:[/b][/color] เลือกวิธีถาม → ฟังคำตอบ → บันทึกคะแนนลงใบคะแนน · ในสถานการณ์นี้ วันนี้คือ [b]วันอังคารที่ 28 กรกฎาคม 2569[/b] · ตรวจคำตอบได้จาก ✦ ปฏิทิน · ข้างนอก · ป้ายที่อยู่", 16, UI.INK_2))
	await popup("📋 ใบมอบหมายงาน — ประเมิน MMSE", v, ["เริ่มประเมิน ▶"], 780)


func _part_intro(part: Dictionary) -> void:
	S.play("open")
	await dlg.say("📋 ข้อ %d · %s" % [part.n, part.title], "[b]%s[/b] — %d คะแนน\n[color=#5b7085]%s[/color]" % [part.en, part.max, part.desc], {})


func _me_say(text: String) -> void:
	await dlg.say("ฉัน", M.polite(D.t(text)), G.cur_look())

func _pt_say(text: String, expr: String = "normal") -> void:
	await dlg.say(M.scn().name, D.t(text), plook, expr)

func _narr(text: String) -> void:
	await dlg.say("", "[color=#5b7085][i]%s[/i][/color]" % D.t(text), {})

## บรรทัดในลำดับฉาก: “...” = ผู้เล่นพูด · มี — “...” = ทำท่า แล้วพูด · อื่น ๆ = บรรยาย
func _q_line(q: String) -> void:
	if q.begins_with("“"):
		await _me_say(q)
	elif q.contains(" — “"):
		var i := q.find(" — “")
		await _narr(q.substr(0, i))
		await _me_say(q.substr(i + 3))
	else:
		await _narr(q)

func _wait_think() -> void:
	if M.slow() > 1.2:
		await _pt_say("เอ่อ… ")


# ---------- ข้อ 1 · 2 (ถามทีละข้อย่อย) ----------
func _orient(part: Dictionary) -> void:
	var is_place: bool = part.id == "place"
	var items: Array = D.place_items() if is_place else D.ITEMS
	var order := {}
	for it in items:
		order[it.id] = M.shuffled(it.options)
	var rec := {"items": {}}
	log_[part.id] = rec
	var me := G.cur_look()
	while rec.items.size() < items.size():
		var left := items.filter(func(it): return not rec.items.has(it.id))
		var t := await dlg.choose("ฉัน", "ข้อ %d %s — จะถามเรื่องอะไรต่อ?  (เหลือ %d ข้อย่อย)" % [part.n, part.title, left.size()],
			left.map(func(it): return "ถามเรื่อง “%s”" % it.label), me)
		var item: Dictionary = left[t]
		var opts: Array = order[item.id]
		var list: Array = opts.map(func(o): return M.polite(D.t(o.text)))
		list.append("« เปลี่ยนหัวข้อ")
		var k := await dlg.choose("ฉัน", "จะถามเรื่อง “%s” ว่าอย่างไร?" % item.label, list, me)
		if k >= opts.size():
			continue
		var opt: Dictionary = opts[k]
		var ans := Parts.time_answer(item, opt.type)
		await _me_say(opt.text)
		await _wait_think()
		await _pt_say(ans.t, "oh" if ans.get("off", false) else "normal")
		var given := await _score_one(part, item, D.t(ans.t), is_place, int(ans.ok))
		rec.items[item.id] = {"text": D.t(opt.text), "type": opt.type, "ans": ans, "score": given, "n": item.n, "label": item.label}
		_update_pad()


## ให้คะแนนข้อย่อยเดียว (ตอบได้ 1 / ตอบไม่ได้ 0 / ดูของในฉากก่อน)
func _score_one(part: Dictionary, item: Dictionary, said: String, is_place: bool, truth: int) -> int:
	var look_btn := "🪧 ดูป้ายที่อยู่ก่อน" if is_place else ("🌧 มองข้างนอกก่อน" if item.id == "season" else "📅 ดูปฏิทินก่อน")
	score_truth = {"one": truth}
	while true:
		var r := await dlg.choose("📋 ใบคะแนน", "ข้อ %d.%d “%s” — ผู้ป่วยตอบว่า “%s”\nให้คะแนนข้อนี้หรือไม่?" % [part.n, item.n, item.pad, said],
			["✔ ตอบได้ · 1 คะแนน", "✘ ตอบไม่ได้ · 0 คะแนน", look_btn], {})
		if r < 2:
			S.play("ok" if r == 0 else "click")
			return 1 - r
		dlg.close()
		if is_place:
			await _open_ward()
		elif item.id == "season":
			await _open_win()
		else:
			await _open_cal()
	return 0


# ---------- ข้อ 3 4 5 6 7 10 11 ----------
func _spart(part: Dictionary) -> void:
	var id: String = part.id
	var info: Dictionary = D.S_PARTS[id]
	var opts := M.shuffled(info.options)
	var k := await dlg.choose("ฉัน", "%s\nจะพูดว่าอย่างไร?" % _plain(info.hint), opts.map(func(o): return M.polite(D.t(o.text))), G.cur_look())
	var opt: Dictionary = opts[k]
	var sc := Parts.roll(id, opt.type)
	var rec := {"type": opt.type, "sc": sc, "text": D.t(opt.text)}
	log_[id] = rec
	await _me_say(opt.text)
	if id == "calc" and sc.get("mode", "calc") == "calc":
		await _calc_flow(sc, rec)
	else:
		for st in sc.get("seq", []):
			await _q_line(st.q)
			if st.a == "…":
				await _narr("(%s…)" % st.get("who", "ผู้ป่วยกำลังคิด"))
			else:
				await _wait_think()
				await _pt_say(st.a)
	if id == "reg":
		M.run.reg_words = sc.get("got", [])
	if sc.get("proof", "") == "write":
		var paper := UI.frame("paper", 22)
		paper.add_child(UI.label(sc.sentence.t, 30, UI.PAPER_INK, true))
		await popup("✍ กระดาษที่ผู้ป่วยเขียน", paper, ["ดูแล้ว"], 560)
	elif sc.get("proof", "") == "draw":
		var v := UI.vbox(8)
		var cc := CenterContainer.new()
		cc.add_child(UI.pix(Tex.penta_drawing("good"), 4))
		v.add_child(UI.label("แบบที่ให้ดู", 15, UI.MUTED, true))
		v.add_child(cc)
		v.add_child(UI.label("รูปที่ผู้ป่วยวาด", 15, UI.MUTED, true))
		var cc2 := CenterContainer.new()
		cc2.add_child(UI.pix(Tex.penta_drawing(sc.variant.k), 6))
		v.add_child(cc2)
		await popup("✏ รูปที่ผู้ป่วยวาด", v, ["ดูแล้ว"], 560)
	rec.given = await _score_rows(part, Parts.rows(id, sc), sc.truth)


func _calc_flow(sc: Dictionary, rec: Dictionary) -> void:
	if sc.get("stuck", false):
		await _wait_think()
		await _pt_say("คิดเลขไม่ค่อยเป็น{k} … ไม่รู้{k}", "oh")
		await _narr("ผู้ป่วยนิ่งไป ไม่ได้ตอบต่อ")
		return
	if rec.type == "good":
		await _pt_say("ได้{k} ลองดู")
		await _me_say("“เริ่มเลยนะคะ 100 ลบ 7 เหลือเท่าไหร่คะ”")
	var style := ""
	for i in 5:
		if i > 0:
			if style == "":
				var prev: int = sc.ans[i - 1] if typeof(sc.ans[i - 1]) == TYPE_INT else 93
				var ps := M.shuffled([["good", "“ลบอีก 7 เหลือเท่าไหร่คะ”"], ["bad", "“%d ลบอีก 7 เหลือเท่าไหร่คะ”" % prev]])
				var c := await dlg.choose("ฉัน", "จะกระตุ้นให้ผู้ป่วยลบต่ออย่างไร?", ps.map(func(p): return M.polite(p[1])), G.cur_look())
				style = ps[c][0]
				rec.prompt = style
			await _me_say("“ลบอีก 7 เหลือเท่าไหร่คะ”" if style == "good" else "“%s ลบอีก 7 เหลือเท่าไหร่คะ”" % str(sc.ans[i - 1]))
		await _wait_think()
		await _pt_say("%s {k}" % str(sc.ans[i]))
		if i == 1 and sc.get("fingers", false):
			await _narr("(คุณสังเกตเห็นผู้ป่วยขยับนิ้วนับอยู่บนตัก)")


# ---------- ข้อ 8 · 9 ----------
func _cmd(part: Dictionary) -> void:
	var item: Dictionary
	for c in D.CMD_ITEMS:
		if c.id == part.id:
			item = c
	var opts := M.shuffled(item.options)
	var k := await dlg.choose("ฉัน", "%s\nจะพูดว่าอย่างไร?" % _plain(item.hint), opts.map(func(o): return M.polite(D.t(o.text))), G.cur_look())
	var opt: Dictionary = opts[k]
	var sc := Parts.roll_cmd8(opt.type) if part.id == "cmd8" else Parts.roll_cmd9(opt.type)
	var rec := {"type": opt.type, "sc": sc, "text": D.t(opt.text)}
	log_[part.id] = rec
	await _me_say(opt.text)
	await _narr("(%s)" % item.action)
	await _wait_think()
	if part.id == "cmd8":
		await _narr("ผู้ป่วย%s → %s → %s" % [sc.said.take, sc.said.fold, sc.said.place])
	else:
		await _narr("ผู้ป่วย" + sc.said.eyes)
	var rows: Array = item.subs.map(func(s): return {"k": s.k, "t": s.t})
	rec.given = await _score_rows(part, rows, sc.truth)


## ใบคะแนนหลายแถว — คลิก 1 / 0 ทุกแถวแล้วกดบันทึก
func _score_rows(part: Dictionary, rows: Array, truth: Dictionary) -> Dictionary:
	dlg.close()
	score_state = {}
	score_truth = truth
	var btns := {}
	var v := UI.vbox(8)
	v.add_child(UI.label("ข้อ %d %s — ให้คะแนนตามที่ผู้ป่วยทำได้จริง" % [part.n, part.title], 17, UI.INK_2, true))
	for r in rows:
		var h := UI.hbox(10)
		var l := UI.wrap(UI.label(r.t, 18, UI.INK))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UI.btn("✔ 1", Callable(), "", 17)
		var b0 := UI.btn("✘ 0", Callable(), "", 17)
		btns[r.k] = [b1, b0]
		b1.pressed.connect(func(): score_state[r.k] = 1; _mark(btns[r.k], 1))
		b0.pressed.connect(func(): score_state[r.k] = 0; _mark(btns[r.k], 0))
		h.add_child(b1)
		h.add_child(b0)
		v.add_child(h)
	while true:
		await popup("📋 ใบคะแนน — ข้อ %d" % part.n, v, ["บันทึกคะแนน ✔"], 760)
		var ok := true
		for r in rows:
			if not score_state.has(r.k):
				ok = false
		if ok:
			break
		G.say("ยังให้คะแนนไม่ครบทุกแถว")
		v.get_parent().remove_child(v)
	var out := {}
	for r in rows:
		out[r.k] = int(score_state[r.k])
	S.play("ok")
	return out

func _mark(pair: Array, v: int) -> void:
	for i in 2:
		var b: Button = pair[i]
		var on := (i == 0 and v == 1) or (i == 1 and v == 0)
		b.add_theme_stylebox_override("normal", UI.tbox("slot_on" if on else "btn", 12))
		b.add_theme_color_override("font_color", Color.WHITE if not on else UI.INK)

func _plain(bb: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?[a-z]+[^\\]]*\\]")
	return re.sub(bb, "", true)


# ============================================================
# คะแนน
# ============================================================
func _part_scores(id: String) -> Array:   # [ที่ให้, ที่ควรได้, จำนวนแถว, แถวที่ตรง]
	var rec: Dictionary = log_.get(id, {})
	if rec.is_empty():
		return [0, 0, 0, 0]
	var g := 0
	var t := 0
	var n := 0
	var m := 0
	if rec.has("items"):
		for k in rec.items:
			var it: Dictionary = rec.items[k]
			g += int(it.score)
			t += int(it.ans.ok)
			n += 1
			m += int(int(it.score) == int(it.ans.ok))
	elif rec.has("given"):
		for k in rec.given:
			g += int(rec.given[k])
			t += int(rec.sc.truth.get(k, 0))
			n += 1
			m += int(int(rec.given[k]) == int(rec.sc.truth.get(k, 0)))
	return [g, t, n, m]

func _totals() -> Dictionary:
	var g := 0
	var t := 0
	var n := 0
	var m := 0
	for p in M.parts():
		var s := _part_scores(p.id)
		g += s[0]; t += s[1]; n += s[2]; m += s[3]
	return {"given": g, "truth": t, "rows": n, "match": m}

func _update_pad() -> void:
	if hudc == null:
		return
	var sc := M.scn()
	var objs := []
	var tot := 0
	for p in M.parts():
		var s := _part_scores(p.id)
		var done: bool = log_.has(p.id) and (log_[p.id].has("given") or (log_[p.id].has("items") and log_[p.id].items.size() >= 5))
		tot += s[0]
		objs.append(["ข้อ %d %s%s" % [p.n, p.title, ("  %d/%d" % [s[0], p.max]) if done else ""], done])
	hudc.set_quest("📋 MMSE — %s" % sc.name, "คะแนนที่บันทึก %d / %d" % [tot, M.max_score()], objs)


# ============================================================
# แปลผล
# ============================================================
func _interpret() -> Dictionary:
	var tot := _totals()
	var sc := M.scn()
	var me := G.cur_look()
	await _narr("รวมคะแนนที่คุณบันทึกได้ [b]%d / 30[/b] — ต่อไปแปลผลคะแนน (ผู้ป่วย%s)" % [tot.given, D.cut_of(sc.edu).short])
	var cuts := M.shuffled(D.MMSE_CUT)
	var c := await dlg.choose("ฉัน", "ผู้ป่วย%s — ใช้จุดตัดที่เท่าไหร่?" % D.cut_of(sc.edu).short,
		cuts.map(func(x): return "≤ %d คะแนน = สงสัยว่ามีภาวะสมองเสื่อม" % x.cut), me)
	var cut: Dictionary = cuts[c]
	var v := await dlg.choose("ฉัน", "คะแนน %d / 30 เทียบกับจุดตัดที่เลือก (≤ %d) สรุปว่า…" % [tot.given, cut.cut],
		[D.VERDICT_T.suspect, D.VERDICT_T.normal], me)
	var verdict := "suspect" if v == 0 else "normal"
	dlg.close()
	var right_cut: Dictionary = D.cut_of(sc.edu)
	var right_verdict := "suspect" if tot.given <= int(right_cut.cut) else "normal"
	return {"cut": cut.k, "verdict": verdict, "cut_ok": cut.k == right_cut.k, "verdict_ok": verdict == right_verdict,
		"right_cut": right_cut, "right_verdict": right_verdict}


# ============================================================
# สรุปผล + feedback + เหรียญ
# ============================================================
func _feedback() -> Array:
	var out := []
	for p in M.parts():
		var rec: Dictionary = log_.get(p.id, {})
		if rec.is_empty():
			continue
		if rec.has("items"):
			var lead := []
			var half := []
			for k in rec.items:
				var it: Dictionary = rec.items[k]
				if it.type == "leading":
					lead.append("%d.%d %s" % [p.n, it.n, it.label])
				elif it.type == "half":
					half.append("%d.%d" % [p.n, it.n])
			var title := "ข้อ %d %s" % [p.n, p.title]
			if lead.is_empty() and half.is_empty():
				out.append(M.fb("good", title + " — ใช้คำถามปลายเปิดครบทุกข้อย่อย", "ไม่ได้ใบ้คำตอบให้ผู้ป่วย คะแนนที่ได้จึงสะท้อนการรับรู้%sของผู้ป่วยจริง" % ("สถานที่" if p.id == "place" else "เวลา")))
			if lead.size():
				out.append(M.fb("tip", title + " — ใช้คำถามชี้นำ %d ข้อ (%s)" % [lead.size(), " · ".join(lead)],
					"คำถามชี้นำใส่คำตอบไว้ในคำถามแล้ว ผู้ป่วยจึงตอบตามได้โดยไม่ต้องระลึกเอง คะแนนข้อนั้นนำไปแปลผลไม่ได้",
					"ควรถามแบบปลายเปิด เช่น “วันนี้วันที่เท่าไหร่คะ”"))
			if half.size():
				out.append(M.fb("tip", "ข้อ 2.1 ถามไม่ครบ", "ข้อ 2.1 ต้องได้คำตอบทั้ง “ตอนนี้อยู่ที่ไหน” และ “ที่นี่ชื่ออะไร” จึงได้ 1 คะแนน",
					M.polite(D.t("ควรถามว่า “ตอนนี้{c}อยู่ที่ไหนคะ แล้วที่นี่ชื่ออะไรคะ”"))))
		elif p.scr == "cmd":
			for c in D.CMD_ITEMS:
				if c.id == p.id:
					Parts.cmd_feedback(c, rec, out)
		else:
			Parts.feedback(p.id, rec, out)
	return out


func _result(interp: Dictionary) -> void:
	var tot := _totals()
	var full := M.mode == "full"
	var bad_tech := 0
	var open_only := true
	for p in M.parts():
		var rec: Dictionary = log_.get(p.id, {})
		if rec.has("items"):
			for k in rec.items:
				if rec.items[k].type != "open":
					bad_tech += 1
					open_only = false
		elif rec.has("type") and rec.type != "good":
			bad_tech += 1
	var acc := float(tot.match) / maxf(1.0, float(tot.rows))
	var stars := 1
	if acc >= 0.999 and bad_tech == 0:
		stars = 3
	elif acc >= 0.8:
		stars = 2
	var miss: int = tot.rows - tot.match
	var interp_ok: bool = full and interp.get("cut_ok", false) and interp.get("verdict_ok", false)
	result_info = {"full": full, "stars": stars, "miss": miss, "diff": M.diff, "setting": M.setting,
		"interp_ok": interp_ok, "open_only": open_only and log_.has("time") and log_.has("place")}
	var earned := Prof.on_run_end(result_info)
	G.add_mood(6 if stars >= 2 else 0)
	G.flags["mmse"] = {"case": M.scn().name, "given": tot.given, "truth": tot.truth, "stars": stars, "coins": earned}

	var v := UI.vbox(10)
	var top := UI.hbox(18)
	top.add_child(UI.title("⭐".repeat(stars) + "☆".repeat(3 - stars), 40, UI.GOLD))
	var tv := UI.vbox(2)
	tv.add_child(UI.head("คะแนนที่คุณบันทึก %d / %d · คะแนนที่ควรได้ %d" % [tot.given, M.max_score(), tot.truth], 21))
	tv.add_child(UI.label("บันทึกตรง %d จาก %d จุด · ได้เหรียญ 🪙 +%d" % [tot.match, tot.rows, earned], 17, UI.INK_2, true))
	top.add_child(tv)
	v.add_child(top)
	var body := UI.vbox(6)
	body.custom_minimum_size.x = 780
	for p in M.parts():
		var s := _part_scores(p.id)
		var ok: bool = s[0] == s[1] and s[3] == s[2]
		body.add_child(UI.rich("%s [b]ข้อ %d %s[/b] — ให้ %d · ควรได้ %d / %d" % ["✔" if ok else "✘", p.n, p.title, s[0], s[1], p.max], 16, UI.OK if ok else UI.WARN))
		var rec: Dictionary = log_.get(p.id, {})
		if rec.has("items"):
			for k in rec.items:
				var it: Dictionary = rec.items[k]
				if int(it.score) != int(it.ans.ok):
					body.add_child(UI.rich("      • %d.%d %s: ผู้ป่วยตอบ “%s” — %s (ควรให้ %d)" % [p.n, it.n, it.label, D.t(it.ans.t), it.ans.why, it.ans.ok], 14, UI.MUTED))
		elif rec.has("given"):
			for k in rec.given:
				var tr := int(rec.sc.truth.get(k, 0))
				if int(rec.given[k]) != tr:
					body.add_child(UI.rich("      • %s (ควรให้ %d)" % [str(rec.sc.said.get(k, k)), tr], 14, UI.MUTED))
	if full and not interp.is_empty():
		var ic := "✔" if interp_ok else "✘"
		body.add_child(UI.rich("%s [b]แปลผล[/b] — ผู้ป่วย%s ใช้จุดตัด ≤ %d · คะแนน %d → [b]%s[/b]" % [ic, interp.right_cut.short, interp.right_cut.cut, tot.given, D.VERDICT_T[interp.right_verdict]], 16, UI.OK if interp_ok else UI.WARN))
	body.add_child(UI.head("คำแนะนำ", 18, UI.BRAND))
	for f in _feedback():
		var col: String = {"good": "#2e9a62", "tip": "#d9822b", "info": "#2f6fb8"}.get(f.kind, "#13233a")
		var t := "[color=%s][b]%s %s[/b][/color]\n%s" % [col, {"good": "👍", "tip": "💡", "info": "ℹ"}.get(f.kind, "•"), f.title, f.body]
		if f.better != "":
			t += "\n[color=#2f6fb8]→ %s[/color]" % f.better
		body.add_child(UI.rich(t, 15))
	var sc := UI.scroll(body)
	sc.custom_minimum_size = Vector2(800, 360)
	v.add_child(sc)
	await popup("📊 ผลการประเมิน MMSE — %s" % M.scn().name, v, ["กลับไปทำงานต่อจนเลิกงาน ▶"], 840)
