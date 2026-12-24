extends NightScene
## ในฝัน: เตียงลอยบนก้อนเมฆ แกะเดินมาทีละตัว — แตะให้แกะกระโดดข้ามรั้ว “นับแกะก่อนนอน”
## นับได้เกือบครบ = ฝันเห็นอีเว้นของพรุ่งนี้แบบลาง ๆ (Fate.dream)

const TOTAL := 10
const FENCE_X := 0.6
const ZONE := Vector2(1.05, 2.05)     # ช่วง x ที่แตะแล้วข้ามพ้น
const GROUND := 0.42
const CLOUD := Color("b4aadc")        # เมฆอมม่วง ให้เห็นแสงเงาเป็นก้อน

var sheep: Node3D
var state := ""                        # walk · jump · bump
var n := 0
var ok_n := 0
var vx := 1.7
var t := 0.0
var zone: MeshInstance3D
var count_l: Label
var running := false
var sleeper: Sprite3D
signal _all_done


func scene() -> void:
	key = "dream"
	cam_offset = Vector3(0, 3.0, 9.8)
	cam_y = 1.75
	sky(Color("8574c4"))      # ช่องว่างระหว่างก้อนเมฆ
	env.ambient_light_color = Color("c0b8ff")
	env.ambient_light_energy = 0.34
	sun.light_energy = 0.42
	sun.light_color = Color("cfd4ff")
	sun.rotation_degrees = Vector3(-42, 30, 0)
	# ฟ้าไล่สี + ดาว
	var sky := backdrop(Px.cached("dream_sky", func():
		var img := Px.blank(200, 90)
		for y in 90:
			for x in 200:
				var s := y / 90.0 * 9.0 + (0.5 if (x + y) % 2 else 0.0)
				Px.p(img, x, y, Color("1a1850").lerp(Color("c07ad8"), clampf(floorf(s) / 9.0, 0, 1)))
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in 120:
			Px.p(img, r.randi_range(0, 199), r.randi_range(0, 66), Color("fff3c4").lerp(Color("9fb0ff"), r.randf()))
		return img), Vector3(0, -3.5, -9), 7.5)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Models.put(world, "moon", Vector3(3.6, 4.4, -6.5), 0.0, 3.6, false)
	for i in 9:
		var st := Models.put(world, "star", Vector3(-5.4 + i * 1.35, 3.5 + (i * 37 % 10) * 0.14, -4.6), 0.0, 0.7 + (i % 3) * 0.3, false)
		sway(st, 12.0, 0.6 + (i % 4) * 0.2)
	# พื้นเมฆ + เมฆลอยผ่าน
	for i in 13:
		Models.put(world, "cloud", Vector3(-7.8 + i * 1.3, -0.12 - (i % 2) * 0.05, 0.1 + (i % 3) * 0.4), i * 40.0, 0.85, false, CLOUD)
	for i in 9:
		Models.put(world, "cloud", Vector3(-7.4 + i * 1.8, -0.35, -1.9 - (i % 2) * 0.7), i * 63.0, 1.15, false, CLOUD)
	for i in 4:
		var c := Models.put(world, "cloud", Vector3(-7 + i * 4.4, 1.9 + (i % 2) * 1.1, -5.6), 0.0, 0.8, false, CLOUD)
		drift(c, Vector3(0.25 + i * 0.06, 0, 0), -10.0, 10.0)
	Models.put(world, "bed_cozy", Vector3(-3.3, 0.3, -0.4), 16.0, 0.8)
	var l := G.cur_look()
	l.outfit = "pajama"
	l.hat = "none"
	sleeper = prop(Chars.portrait(l, "closed"), Vector3(-3.1, 0.62, -0.98), 0.03)
	sleeper.rotation_degrees = Vector3(-14, 16, 0)
	Models.put(world, "dream_fence", Vector3(FENCE_X, GROUND - 0.04, 0.95), 68.0, 1.1)
	zone = decal(Px.cached("dream_zone", func():
		var img := Px.blank(20, 10)
		Px.ell(img, 10, 5, 9.6, 4.6, Color("fff0a0"))
		Px.ell(img, 10, 5, 7.6, 3.2, Color("ffd34d"))
		return img), Vector3((ZONE.x + ZONE.y) * 0.5, GROUND + 0.06, 1.0), 18.0)
	zone.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omni(Vector3(-3.2, 2.2, 0.8), Color("ffd8b0"), 0.8, 3.0)
	dust(Vector3(0, 2.2, 0), Vector3(5, 1.6, 1.5), 22, Color(1, 0.95, 0.75, 0.6))
	count_l = UI.title("", 60, Color.WHITE, Color("3a2a7a"))
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	count_l.offset_top = 40
	count_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(count_l)


func play() -> void:
	if not await how_to("🐑 นับแกะก่อนนอน", "แกะจะเดินมาทีละตัว พอแกะเหยียบ[b]วงแสงสีทอง[/b]หน้ารั้ว\nให้[b]แตะตรงไหนก็ได้[/b]เพื่อให้มันกระโดดข้าม\nนับได้ 8 ตัวขึ้นไป จะหลับสนิทและ[b]ฝันเห็นเรื่องของพรุ่งนี้[/b] 🌙" + keys_hint("Space"), "หลับตา... ▶"):
		back_to_room()
		return
	running = true
	_next()
	await _all_done
	running = false
	G.flags["sheep"] = ok_n
	G.add_time(20)
	var tail := reward(key, {"score": ok_n, "max": TOTAL, "good": ok_n >= 8}, 10, 0)
	if ok_n == TOTAL:
		Prof.unlock("sheep")
	if ok_n >= 8:
		await dlg.say("", "นับได้ %d ตัว ... หลับสนิทเลย 😴%s" % [ok_n, tail])
		var d := Fate.dream()
		if d != "":
			await dlg.say("", "ในฝันเห็นภาพลาง ๆ ลอยอยู่บนก้อนเมฆ ... [color=#7a3fb0][b]%s[/b][/color] พรุ่งนี้จะเจออันไหนนะ 🔮" % d)
	else:
		await dlg.say("", "นับได้ %d ตัว ... แกะซนจัง แต่ก็เคลิ้มหลับไปจนได้ 😴%s" % [ok_n, tail])
	dlg.close()
	G.goto("dayend")


func _next() -> void:
	if n >= TOTAL:
		_all_done.emit()
		return
	n += 1
	vx = 1.9 + n * 0.16
	sheep = Models.put(world, "sheep", Vector3(7.4, GROUND, 1.0), 0.0, 0.95)
	state = "walk"
	t = 0.0


func tap() -> void:
	if not running or state != "walk":
		return
	var x := sheep.position.x
	if x > ZONE.y + 1.6:
		return                      # ยังไกลอยู่ ไม่นับว่าพลาด
	if x >= ZONE.x and x <= ZONE.y:
		state = "jump"
		S.play("flip", 1.2)
	else:
		_fail()


func _fail() -> void:
	state = "bump"
	t = 0.0
	S.play("error")
	pop3d("อุ๊ย!", sheep.position + Vector3(0, 1.2, 0))


func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or MiniGame.key_of(e) in [KEY_SPACE, KEY_ENTER, KEY_E]:
		tap()
		get_viewport().set_input_as_handled()


func tick(delta: float) -> void:
	if not running or sheep == null:
		return
	t += delta
	var p := sheep.position
	match state:
		"walk":
			p.x -= vx * delta
			p.y = GROUND + absf(sin(t * 9.0)) * 0.05
			sheep.rotation_degrees.z = sin(t * 9.0) * 3.0
			var hot := p.x >= ZONE.x and p.x <= ZONE.y
			zone.scale = Vector3.ONE * (1.25 if hot else 1.0)
			if auto and p.x < 1.5:
				tap()
			elif p.x < ZONE.x - 0.05:
				_fail()
		"jump":
			if not sheep.has_meta("x0"):
				sheep.set_meta("x0", p.x)
				t = 0.0
			var k := minf(1.0, t / 0.85)
			p.x = lerpf(sheep.get_meta("x0"), FENCE_X - 1.5, k)
			p.y = GROUND + sin(k * PI) * 1.35
			sheep.rotation_degrees.z = lerpf(-22.0, 22.0, k)
			if k >= 1.0:
				ok_n += 1
				state = "off"
				t = 0.0
				count_l.text = "%d ตัว%s" % [ok_n, " " + "z".repeat(mini(ok_n, 8))]
				S.play("star", 1.1 - ok_n * 0.05)
				hearts(p + Vector3(0, 0.8, 0), 2)
				# ยิ่งนับ ยิ่งง่วง: ขอบจอค่อย ๆ มืด
				post.set_shader_parameter("vignette", 0.12 + ok_n * 0.07)
		"off":
			p.x -= 2.4 * delta
			p.y = GROUND + absf(sin(t * 9.0)) * 0.05
			sheep.rotation_degrees.z = 0.0
			sheep.scale = Vector3.ONE * 0.95 * clampf(1.6 - t * 1.6, 0.0, 1.0)
		"bump":
			p.x += 1.6 * delta * maxf(0.0, 1.0 - t)
			p.y = GROUND + absf(sin(t * 12.0)) * 0.12 * maxf(0.0, 1.0 - t)
			sheep.scale = Vector3.ONE * 0.95 * clampf(2.0 - t * 1.8, 0.0, 1.0)
	sheep.position = p
	if state in ["off", "bump"] and t > 1.05:
		sheep.queue_free()
		sheep = null
		_next()
