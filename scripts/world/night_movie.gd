extends NightScene
## ดูหนังบนเตียง: โปรเจกเตอร์ฉายขึ้นผนัง นั่งในผ้าห่มกับป๊อปคอร์น + มินิเกม “รีแอคชันให้ทัน”

const TINT := [Color("cfe4ff"), Color("8f8ae0"), Color("ffc8a0")]

var genre := 0
var screen: MeshInstance3D
var glow: OmniLight3D
var beam: MeshInstance3D
var _f := 0
var _ft := 0.0
var _on := false


func scene() -> void:
	key = "movie"
	cam_offset = Vector3(0, 1.15, 7.6)
	cam_y = 1.75
	env.ambient_light_energy = 0.3
	room(Color("8f86b8"), 11.0, 6.4)
	# จอ: ผ้าขาวขึงบนผนัง
	box(Vector3(4.5, 2.5, 0.06), Vector3(0, 2.55, -3.02), flat(Color("e8e6f0")), false)
	box(Vector3(4.8, 0.1, 0.12), Vector3(0, 3.84, -3.0), mat(Tex.wood(Color("8a5a3a")), 32), false)
	screen = quad(FilmArt.frame(0, 0), Vector3(0, 2.55, -2.97), 0, 29.6, true)
	screen.material_override.albedo_color = Color(0.4, 0.4, 0.48)
	glow = omni(Vector3(0, 2.4, -1.4), Color("cfe4ff"), 0.0, 6.5)
	Models.put(world, "bed_cozy", Vector3(0, 0, 0.75), 180.0)
	for x in [-1.9, 1.9]:
		box(Vector3(0.75, 0.62, 0.6), Vector3(x, 0.31, 0.7), mat(Tex.wood(Color("b88050")), 32), false)
	Models.put(world, "projector", Vector3(1.9, 0.62, 0.7), 14.0, 1.1)
	Models.put(world, "popcorn", Vector3(0.72, 0.66, 0.75), 0.0, 1.05)
	prop(Tex.lamp(true), Vector3(-2.0, 0.62, 0.7), 0.03)
	omni(Vector3(-1.9, 1.3, 1.0), Color("ffc477"), 0.8, 2.6)
	prop(Tex.plant(), Vector3(-3.5, 0, -2.2), 0.045)
	Models.put(world, "beanbag", Vector3(3.5, 0, -1.7), -30.0, 1.1)
	prop(Tex.cat_pillow(), Vector3(-0.78, 0.62, 0.95), 0.028)
	quad(Tex.window(true), Vector3(-4.1, 2.6, -3.05), 0, 30, true)
	quad(Tex.poster(), Vector3(4.1, 2.5, -3.05), 0, 24)
	fairy_lights(Vector3(-5.2, 4.1, -2.9), Vector3(5.2, 4.1, -2.9), 34, 0.32, [Color("ffd36b"), Color("ff9ac0"), Color("9ad0ff")])
	beam = light_shaft(Vector3(0.95, 1.75, -1.1), Vector2(1.7, 4.2), Vector3(68, 14, 0), Color(0.8, 0.88, 1.0, 0.0))
	omni(Vector3(0, 2.6, 2.6), Color("ffd9c0"), 0.7, 3.6)      # ไฟหน้าอ่อน ๆ ให้เห็นตัวเรา
	var l := G.cur_look()
	player = Walker.new(l)
	world.add_child(player)
	player.position = Vector3(0, 0.36, 0.3)      # นั่งบนเตียง หันหลังให้กล้อง
	player.collision_layer = 0
	player.shadow.visible = false
	player.face("up")


func play() -> void:
	var me := G.cur_look()
	genre = 0 if auto else await dlg.choose("ฉัน", "ซุกผ้าห่ม เปิดโปรเจกเตอร์ ป๊อปคอร์นพร้อม! ... คืนนี้ดูเรื่องอะไรดี?", ["หนังตลก 😂", "หนังผี 👻", "หนังรัก 💕"], me, "happy")
	dlg.close()
	screen.material_override.albedo_texture = FilmArt.frame(genre, 0)
	if not await how_to("🎬 รีแอคชันให้ทัน!", "อารมณ์ของหนังจะวิ่งมาตามฟิล์ม\nพอถึง[b]วงกลมสีทอง[/b] ให้แตะปุ่มอารมณ์เดียวกัน  😂 ขำ · 😱 ตกใจ · 🥹 ซึ้ง\n[color=#5b7085](คีย์บอร์ด: 1 · 2 · 3 หรือ ← ↓ →)[/color]", "เริ่มฉาย ▶"):
		back_to_room()
		return
	_on = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(screen.material_override, "albedo_color", Color(0.98, 0.98, 0.98), 0.8)
	tw.tween_property(glow, "light_energy", 1.3, 0.8)
	tw.tween_property(beam.material_override, "albedo_color:a", 0.1, 0.8)
	glow.light_color = TINT[genre]
	var g := ReactionGame.new()
	g.genre = genre
	g.reacted.connect(func(k: int, ok: bool):
		pop3d(ReactionGame.FACES[k] if ok else "💤", Vector3(0, 2.0, 0.4))
		player.bob = 0.0
		var t := player.create_tween()
		t.tween_property(player, "position:y", 0.46 if ok else 0.32, 0.08)
		t.tween_property(player, "position:y", 0.36, 0.12))
	var r := await run_game(g)
	_on = false
	var tail := reward(key, r, 10, 60)
	var line: String = ["ตลกมาก ขำจนท้องแข็ง 🤣", "น่ากลัวอ่ะ... คืนนี้เปิดไฟนอนดีกว่า 😨", "ฟินมาก ใจละลาย 🥹"][genre]
	await dlg.say("ฉัน", "%s ได้ %d / %d คะแนน%s" % [line, r.score, r.max, tail], me, "happy" if genre != 1 else "oh")
	back_to_room()


func tick(delta: float) -> void:
	if not _on:
		return
	_ft += delta
	if _ft > 0.16:
		_ft = 0.0
		_f += 1
		screen.material_override.albedo_texture = FilmArt.frame(genre, _f)
		glow.light_energy = 1.15 + 0.3 * sin(_f * 0.9)
