class_name Backdrop
extends Diorama
## ฉากหลัง 3D ที่ไม่ต้องเล่น: หน้าแรก (to = "title") และฉากเดินทาง (to = ปลายทางใน travel.gd)
## ใช้โมเดล แสง และ shader ชุดเดียวกับฉากเล่นจริง ทุกหน้าจะได้หน้าตาเดียวกัน

const W := 60.0
const ROAD_Z := 1.7          # แนวที่ตัวละครเดิน
const GOAL_X := 7.6          # หน้าปลายทาง

var to := "title"
var tod := "day"             # day · sunset · night
var walker: Walker


func build() -> void:
	light_rig({"sunset": "evening", "night": "night"}.get(tod, "day"))
	sky({"sunset": Color("ffc98f"), "night": Color("262c56")}.get(tod, Color("9fd3f0")))
	cam_offset = Vector3(0, 4.4, 13.6)
	cam_y = 1.7
	var night := tod == "night"
	island(Vector2(W, 34), Vector3(0, 0, -4.0), gnd(Tex.grass()), 0.7)
	box(Vector3(W, 0.07, 1.9), Vector3(0, 0, ROAD_Z), gnd(Tex.paving(Color("d6c8ae"))), false)
	box(Vector3(W, 0.14, 0.2), Vector3(0, 0.03, ROAD_Z + 1.05), flat(Color("d9d4ca")), false)
	box(Vector3(W, 0.08, 4.0), Vector3(0, 0, ROAD_Z + 3.1), gnd(Tex.asphalt()), false)
	for i in 20:
		box(Vector3(1.2, 0.02, 0.12), Vector3(-28.5 + i * 3.0, 0.05, ROAD_Z + 2.5), flat(Color("f4f1e6")), false)
	backdrop(Tex.skyline(night), Vector3(0, 0, -16.0), 3.0, Color(1.0, 0.86, 0.80) if tod == "sunset" else Color.WHITE)
	if not night:
		_clouds()
	for i in 15:
		var x := -24.0 + i * 3.4
		_tree(i, Vector3(x, 0, -8.6 - (i % 3) * 0.8), 1.1)
	scatter("grass_tuft", 90, Rect2(-20, -6.5, 40, 6.8), 3, 0.8, 1.4, {"shadow": false})
	for i in 3:
		scatter("flowers", 8, Rect2(-18, -4.0, 36, 4.4), 6 + i, 0.8, 1.2, {"shadow": false, "paint": [Color("ff8fb0"), Color("ffd95a"), Color("ffffff")][i]})
	if to == "title":
		_title_set()
	else:
		_route(night)
		_goal(night)
		walker = _still(G.cur_look(), Vector3(-7.4, 0, ROAD_Z), "side")
		walker.moving = true


func after_build() -> void:
	set_progress(0.0)


## ฉากเดินทาง: k = 0..1 ตำแหน่งตัวละครตั้งแต่ต้นทางถึงปลายทาง
func set_progress(k: float) -> void:
	if walker:
		walker.position.x = lerpf(-7.4, GOAL_X - 1.4, k)
	cam_focus = Vector3(lerpf(-2.6, 3.8, smoothstep(0.0, 1.0, k)) if walker else 0.0, cam_y, 0)
	cam.position = cam_focus + cam_offset
	cam.look_at(cam_focus, Vector3.UP)

func _process(delta: float) -> void:
	super(delta)
	if walker:
		walker._anim(delta)


func _still(look: Dictionary, pos: Vector3, d: String = "down") -> Walker:
	var w := npc(look, pos, d)
	w.quiet = true
	return w

func _tree(kind: int, pos: Vector3, k: float = 1.0) -> void:
	sway(mdl(["tree_a", "tree_b", "tree_c"][posmod(kind, 3)], pos, {"scale": k, "rot": fposmod(pos.x * 71.0, 360.0)}), 0.6)

func _clouds() -> void:
	for i in 5:
		var c := prop(Tex.cloud(i % 2), Vector3(-24.0 + i * 11.0, 9.0 + (i % 3) * 0.9, -13.0), 0.1)
		c.shaded = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drift(c, Vector3(0.25, 0, 0), -34.0, 34.0)

func _lamp(x: float, on: bool) -> void:
	mdl("lamp_post", Vector3(x, 0, ROAD_Z - 1.2), {"glow": 2.2 if on else 0.0})
	if on:
		omni(Vector3(x, 3.1, ROAD_Z - 0.7), Color("ffcf86"), 2.4, 6.5)


# ---------- หน้าแรก: เรากับเพื่อนยืนหน้าคณะ ----------
func _title_set() -> void:
	cam_y = 1.15
	cam_offset = Vector3(0, 3.6, 12.4)
	facade(Vector3(-9.8, 0, -5.6), Vector3(8.6, 5.4, 2.4), Color("ead9bf"), Color("8a6fc4"))
	facade(Vector3(9.8, 0, -5.6), Vector3(8.6, 5.4, 2.4), Color("e6e9ee"), Color("3f86d6"))
	for x in [-5.0, 5.0]:
		_tree(0, Vector3(x, 0, -2.4), 1.05)
		mdl("bush", Vector3(x * 1.5, 0, -1.0), {"rot": x * 40.0})
		_lamp(x * 1.32, false)
	box(Vector3(9.0, 0.05, 3.0), Vector3(0, 0, -0.6), gnd(Tex.paving(Color("d6c8ae"))), false)
	for x in [-3.6, 3.6]:
		mdl("planter", Vector3(x, 0, -0.4))
	mdl("bench", Vector3(-8.3, 0, 0.2))
	mdl("motorbike", Vector3(7.8, 0, 0.2), {"paint": Color("e86a8a"), "rot": 40.0})
	leaves(Vector3(0, 4.0, -2.0), Vector3(7.0, 0.5, 1.0), 10)


## สามคนยืนเรียงกันบนทางเท้า + ป้ายชื่อเหนือหัว
func title_people(list: Array) -> void:
	for i in list.size():
		var x := (i - (list.size() - 1) * 0.5) * 1.5
		_still(list[i][0], Vector3(x, 0, ROAD_Z - 0.5 + (0.3 if i == 1 else 0.0)))
		add_sign(list[i][1], Vector3(x, 1.62 - (0.06 if i == 1 else 0.0), ROAD_Z - 0.5), 17, UI.INK, "dialog").get_child(0).add_theme_constant_override("outline_size", 0)


# ---------- ฉากเดินทาง ----------
func _route(night: bool) -> void:
	for i in 3:
		_lamp(-10.5 + i * 5.0, night)
	for i in 3:
		_tree(i + 1, Vector3(-10.0 + i * 4.4, 0, -2.6 - (i % 2)), 0.95)
		mdl("bush", Vector3(-8.2 + i * 4.2, 0, -0.6), {"rot": i * 80.0})
	mdl("bench", Vector3(-5.4, 0, 0.1))
	mdl("bin", Vector3(-4.2, 0, 0.1), {"paint": Color("4fa65e")})
	facade(Vector3(-12.5, 0, -6.4), Vector3(7.0, 5.0, 2.4), Color("e8d2b4"), Color("c9765a"), {"lit": 0.9 if night else 0.0})
	facade(Vector3(-4.0, 0, -7.0), Vector3(6.0, 6.6, 2.4), Color("cfdbe4"), Color("4d86c4"), {"lit": 0.9 if night else 0.0})

func _goal(night: bool) -> void:
	var x := GOAL_X + 1.0
	if to in ["hospital", "faculty", "cinema", "home"]:   # ทางเดินเข้าอาคาร
		box(Vector3(3.0, 0.06, 4.2), Vector3(x, 0, -1.3), gnd(Tex.paving(Color("d6c8ae"))), false)
	var lit := 0.9 if night else 0.0
	match to:
		"hospital":
			facade(Vector3(x, 0, -4.6), Vector3(9.0, 5.8, 2.4), Color("d6dde8"), Color("3f86d6"), {"skip": [Vector3(x - 1.6, x + 1.6, 3.4)], "lit": lit})
			mdl("glass_door", Vector3(x, 0, -3.36))
			box(Vector3(4.4, 0.2, 1.8), Vector3(x, 2.6, -2.7), flat(Color("f6f7fa")), false)
			board("โรงพยาบาลศรีนครินทร์", Vector3(x, 3.0, -1.9), Vector2(3.6, 0.5), Color("2f6fb8"), 18)
			mdl("ambulance", Vector3(x - 4.4, 0.02, -0.9))
			mdl("planter", Vector3(x + 2.4, 0, -2.4))
		"community":
			mdl("stilt_house", Vector3(x - 0.6, 0, -3.2), {"paint": Color("9fb2c4"), "paint2": Color("dca873")})
			mdl("stilt_house", Vector3(x + 5.0, 0, -4.4), {"paint": Color("d0604f"), "paint2": Color("c98f62")})
			board("ยินดีต้อนรับ บ้านโนนทัน หมู่ 3", Vector3(x - 3.8, 1.5, -0.8), Vector2(2.4, 0.5), Color("2e7a4f"), 13, 1.3)
			sway(mdl("banana", Vector3(x + 2.0, 0, -2.0)), 1.6)
			sway(mdl("palm", Vector3(x - 3.4, 0, -3.8)), 1.0)
			mdl("water_jar", Vector3(x + 1.4, 0, -1.6))
			for i in 2:
				peck(prop(Tex.chicken(i == 1), Vector3(x - 1.0 + i * 1.4, 0, 0.0), Walker.PX), 0.8)
		"faculty":
			facade(Vector3(x, 0, -4.6), Vector3(9.4, 5.8, 2.4), Color("ead9bf"), Color("8a6fc4"), {"skip": [Vector3(x - 1.7, x + 1.7, 9.0)]})
			mdl("glass_door", Vector3(x, 0, -3.36))
			quad(Px.logo_pixel(40), Vector3(x, 4.3, -3.34), 0, 24)
			box(Vector3(4.4, 0.24, 1.8), Vector3(x, 2.6, -2.7), flat(Color("8a6fc4")), false)
			for px in [-1.9, 1.9]:
				box(Vector3(0.22, 2.5, 0.22), Vector3(x + px, 1.25, -1.95), flat(Color("fbf8f2")), false)
			board("คณะพยาบาลศาสตร์ มข.", Vector3(x - 3.7, 1.0, -0.9), Vector2(2.4, 0.5), Color("4d4a55"), 14, 0.8)
			for i in 3:
				mdl("motorbike", Vector3(x + 2.8 + i * 0.7, 0, -1.6), {"paint": [Color("e0574f"), Color("3f86d6"), Color("f2a33a")][i], "rot": 68.0})
		"market", "grill":
			var cols := [["d8453b", "f7f3ea"], ["f0a63a", "f7f3ea"], ["3fa65e", "f7f3ea"]]
			for i in (3 if to == "market" else 1):
				var at := Vector3(x - 2.2 + i * 3.0, 0, -1.9)
				mdl("stall", at, {"paint": Color(cols[i][0]), "paint2": Color(cols[i][1])})
				omni(at + Vector3(0, 2.0, 1.1), Color("ffc074"), 2.6, 4.5)
				mdl("lantern", at + Vector3(1.5, 2.3, 0.7), {"glow": 1.2})
			if to == "grill":
				for i in 3:
					var t := Vector3(x + 0.6 + (i % 2) * 2.4, 0, -2.4 + i * 1.0)
					mdl("plastic_table", t, {"paint": Color("d8453b")})
					smoke(t + Vector3(0, 0.9, 0), 6)
				facade(Vector3(x + 0.6, 0, -5.4), Vector3(8.4, 3.6, 2.0), Color("d99a6c"), Color("a5462e"), {"lit": lit})
				board("หมูกะทะหลังมอ", Vector3(x + 0.6, 3.1, -4.3), Vector2(3.2, 0.6), Color("d8453b"), 20)
			else:
				board("ตลาดกังไนท์", Vector3(x + 0.8, 3.7, -3.2), Vector2(3.6, 0.7), Color("d8453b"), 22, 3.4)
		"cinema":
			facade(Vector3(x, 0, -4.8), Vector3(9.0, 5.8, 2.4), Color("d9cfe6"), Color("6a4fa0"), {"skip": [Vector3(x - 3.2, x + 3.2, 9.0)], "lit": lit})
			for i in 2:
				mdl("glass_door", Vector3(x - 1.2 + i * 2.4, 0, -3.56))
			box(Vector3(6.0, 1.2, 0.8), Vector3(x, 3.4, -3.2), flat(Color("c8302e")), false)
			board("โรงหนัง · CINEMA", Vector3(x, 3.4, -2.74), Vector2(5.4, 0.8), Color("fff0b8"), 24)
			box(Vector3(6.2, 0.16, 1.6), Vector3(x, 2.7, -2.9), flat(Color("ffd36b"), 0.5), false)
		"park":
			var m := MeshInstance3D.new()
			var pl := PlaneMesh.new()
			pl.size = Vector2(11.0, 3.6)
			m.mesh = pl
			var wm := ShaderMaterial.new()
			wm.shader = load("res://assets/shaders/water.gdshader")
			m.material_override = wm
			m.position = Vector3(x + 1.6, 0.06, -3.0)
			world.add_child(m)
			for i in 7:
				mdl("reeds", Vector3(x - 3.8 + i * 1.7, 0, -1.1 - (i % 2) * 0.2))
			for i in 3:
				mdl("lotus", Vector3(x - 1.0 + i * 1.7, 0.08, -2.6 - i * 0.4))
			mdl("bench", Vector3(x - 0.4, 0, -0.2))
			board("สวนสาธารณะริมบึง", Vector3(x - 3.6, 1.4, -0.5), Vector2(2.4, 0.5), Color("2e7a4f"), 14, 1.2)
		_:   # หอพัก
			facade(Vector3(x, 0, -4.6), Vector3(7.4, 7.2, 2.4), Color("f0e0c8"), Color("c9765a"), {"skip": [Vector3(x - 1.4, x + 1.4, 3.0)], "lit": lit})
			mdl("door", Vector3(x, 0, -3.36), {"paint": Color("2f6fb8")})
			box(Vector3(3.0, 0.18, 1.4), Vector3(x, 2.5, -2.8), flat(Color("c9765a")), false)
			board("หอพักนักศึกษา", Vector3(x, 2.95, -2.2), Vector2(2.6, 0.5), Color("5a4030"), 17)
			if night:
				omni(Vector3(x, 2.2, -2.0), Color("ffcf86"), 2.4, 5.0)
			mdl("motorbike", Vector3(x + 2.6, 0, -1.8), {"paint": Color("3f86d6"), "rot": 60.0})
			mdl("planter", Vector3(x - 2.4, 0, -2.4))
