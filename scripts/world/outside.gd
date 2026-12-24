extends Diorama
## หน้าสถานที่ (โรงพยาบาล / ชุมชน / คณะ) — ช่วงทำงาน (ยังข้าม) → ตอนเย็นเพื่อนมาชวน

var place := "hospital"
var hudc: Hud
var phase := "work"          # work · evening
var friends: Array[Walker] = []
var skip_btn: Button
var lamps: Array = []
var rain: CPUParticles3D     # มีเฉพาะวันที่ดวงออกว่าฝนตก (ดู scripts/fate.gd)
var brolly: Sprite3D
const W := 64.0      # ความกว้างพื้นทั้งฉาก (กว้างกว่ามุมกล้อง จะได้ไม่เห็นขอบแมพ)


func setup(args: Dictionary) -> void:
	place = args.get("place", G.place if G.place != "" else "hospital")
	phase = args.get("phase", "work")


func build() -> void:
	G.time_min = maxi(G.time_min, 8 * 60)
	env.background_color = Color("9fd3f0")
	env.ambient_light_color = Color("eef4ff")
	env.ambient_light_energy = 0.38
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.14
	env.tonemap_exposure = 0.9
	env.glow_enabled = false
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-50, -30, 0)
	cam_offset = Vector3(0, 6.2, 13.2)
	cam_clamp = Rect2(-4.6, -0.6, 9.2, 0.8)
	cam_y = 1.6
	post.set_shader_parameter("focus_center", 0.58)

	# ขอบเขตที่เดินได้: ลานหน้าอาคาร x −9.2..9.2 · z −1.9..1.9 (หน้าสุดเป็นถนน/ทางดิน เดินไม่ได้)
	walk_floor(Vector2(20, 8), Vector3(0, 0, -0.4))
	block(Vector3(20, 2, 0.2), Vector3(0, 1, 2.1))
	block(Vector3(0.2, 2, 8), Vector3(-9.4, 1, -0.4))
	block(Vector3(0.2, 2, 8), Vector3(9.4, 1, -0.4))

	match place:
		"hospital": _hospital()
		"community": _community()
		_: _faculty()

	spawn_player(Vector3(-6.5, 0, 0.6), G.cur_look())
	player.face("side")
	if phase == "work" and Fate.event(G.day, "day") == "rain":
		_rainy()
	hudc = Hud.new()
	hud.add_child(hudc)
	skip_btn = UI.btn("⏭  ข้ามช่วงทำงาน → ตอนเย็น", _skip_work, "warn", 18)
	hud.add_child(skip_btn)
	_place_skip()
	Touch.changed.connect(_place_skip)
	skip_btn.visible = phase == "work"
	_refresh()


func _trees(xs: Array, z: float, kind: int = 0) -> void:
	for x in xs:
		_tree(Tex.tree(kind + int(x) % 2), Vector3(x, 0, z))

## มุมขวาล่าง — แต่บนจอสัมผัสมุมนั้นเป็นปุ่ม "ใช้" จึงย้ายมากลางล่าง
func _place_skip() -> void:
	skip_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if Touch.active else Control.PRESET_BOTTOM_RIGHT)
	skip_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH if Touch.active else Control.GROW_DIRECTION_BEGIN
	skip_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skip_btn.offset_left = 0 if Touch.active else -18
	skip_btn.offset_right = 0 if Touch.active else -18
	skip_btn.offset_top = -18
	skip_btn.offset_bottom = -18

## โคมไฟริมทางเท้า (ตอนเย็นเปิดไฟ)
func _lamps(xs: Array, z: float) -> void:
	for x in xs:
		var l := prop(Tex.lamp_post(false), Vector3(x, 0, z), 0.055)
		l.set_meta("kind", "lamp")
		lamps.append(l)

## ถนนด้านหน้า + ขอบทางเท้า
func _road(z0: float = 2.2) -> void:
	box(Vector3(W, 0.07, 0.5), Vector3(0, 0.0, z0 - 0.35), mat(Tex.grass(), 32), false)   # แนวหญ้าริมทางเท้า
	box(Vector3(W, 0.08, 2.6), Vector3(0, 0.0, z0 + 1.3), mat(Tex.asphalt(), 32), false)
	box(Vector3(W, 0.16, 0.22), Vector3(0, 0.05, z0), flat(Color("d9d4ca")), false)
	box(Vector3(W, 0.16, 0.22), Vector3(0, 0.05, z0 + 2.7), flat(Color("d9d4ca")), false)
	box(Vector3(W, 0.07, 3.0), Vector3(0, 0.0, z0 + 4.3), mat(Tex.paving(Color("cfc4b0")), 32), false)   # ทางเท้าฝั่งตรงข้าม
	for i in 32:
		box(Vector3(1.0, 0.02, 0.1), Vector3(-31 + i * 2.0, 0.05, z0 + 1.4), flat(Color("f4f1e6")), false)
	# ทางม้าลายหน้าทางเข้า
	for i in 6:
		box(Vector3(0.32, 0.02, 2.3), Vector3(-1.5 + i * 0.6, 0.05, z0 + 1.3), flat(Color("f4f1e6")), false)
	# รถวิ่งไปมา 2 เลน
	_traffic(z0 + 0.65, z0 + 1.95)

## กระถางต้นไม้ยาว
func _planter(pos: Vector3, w: float) -> void:
	box(Vector3(w, 0.42, 0.7), pos + Vector3(0, 0.21, 0), mat(Tex.concrete(Color("d6d2c8")), 32))
	box(Vector3(w - 0.12, 0.04, 0.58), pos + Vector3(0, 0.43, 0), flat(Color("6a4a32")), false)
	var n := int(w / 1.1)
	for i in n:
		prop(Tex.bush(), pos + Vector3(-w * 0.5 + 0.55 + i * 1.1, 0.42, 0), 0.04)


## รถวิ่งบนถนน: เลนหน้าไปขวา เลนหลังไปซ้าย (วนไม่รู้จบ)
func _traffic(z_right: float, z_left: float) -> void:
	var cars := [Tex.car(Color("3f86d6")), Tex.moto_rider(Color("e0574f"), Color("f2a33a")), Tex.pickup(), Tex.car(Color("e8e2d6")),
		Tex.moto_rider(Color("2b2b35"), Color("4fa65e"), Color("e0574f")), Tex.car(Color("c8302e"))]
	for i in cars.size():
		var right := i % 2 == 0
		var t: Texture2D = cars[i]
		var s := prop(t, Vector3(-30.0 + i * 11.0 + randf() * 3.0, 0.05, z_right if right else z_left), 0.042)
		s.flip_h = not right
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sp := randf_range(2.2, 3.2) if t.get_width() > 40 else randf_range(3.2, 4.0)
		drift(s, Vector3(sp if right else -sp, 0, 0), -34.0, 34.0, [], 0.012)

## ฟ้า: เมฆลอย + ฝูงนก
func _sky_life(y: float = 9.0, z: float = -12.0) -> void:
	for i in 5:
		var c := prop(Tex.cloud(i % 2), Vector3(-28.0 + i * 13.0, y + randf_range(-1.0, 1.5), z - randf_range(0, 4)), 0.1)
		c.shaded = false
		c.modulate = Color(1, 1, 1, 0.92)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drift(c, Vector3(randf_range(0.18, 0.32), 0, 0), -36.0, 36.0)
	for flock in 2:
		var base := Vector3(-24.0 + flock * 26.0, y - 2.6 + flock * 0.8, z * 0.5)
		for k in 4:
			var b := prop(Tex.bird(k % 2), base + Vector3(-k * 0.5, -absf(k - 1.5) * 0.25, k * 0.2), 0.04)
			b.shaded = false
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drift(b, Vector3(1.4, 0, 0), -30.0, 30.0, [Tex.bird(0), Tex.bird(1)], 0.05)

## ต้นไม้ที่ไหวตามลม
func _tree(t: Texture2D, pos: Vector3, px: float = 0.06, amp: float = 1.2) -> Sprite3D:
	var s := prop(t, pos, px)
	sway(s, amp, randf_range(0.7, 1.1))
	return s

## ตึกเล็ก ๆ ใช้ปิดขอบฉาก (กล่อง + หน้าตึก + หลังคา)
func _bldg(pos: Vector3, sz: Vector3, wall: Color, glass: Color, roof_c: Color = Color(0, 0, 0, 0)) -> void:
	box(sz, pos + Vector3(0, sz.y * 0.5, 0), mat(Tex.facade(wall, glass), 32), false)
	if roof_c.a > 0.0:
		box(Vector3(sz.x + 0.2, 0.3, sz.z + 0.2), pos + Vector3(0, sz.y + 0.15, 0), flat(roof_c), false)


func _hospital() -> void:
	env.tonemap_exposure = 0.86
	island(Vector2(W, 34), Vector3(0, 0, -4.0), mat(Tex.paving(Color("cfc4b0")), 32), 0.7, mat(Tex.concrete(Color("b8b2a6")), 32))
	_road()
	# ตึกหลัก + ตึกสูงด้านหลัง (ให้มีมิติ)
	box(Vector3(7.0, 9.6, 2.0), Vector3(4.2, 4.8, -6.6), mat(Tex.facade(Color("dfe4ea"), Color("7fb0d8")), 32), false)
	box(Vector3(18.6, 5.6, 1.8), Vector3(0, 2.8, -4.7), mat(Tex.facade(Color("eceff3"), Color("7fb0d8")), 32))
	box(Vector3(18.8, 0.35, 2.0), Vector3(0, 5.75, -4.7), flat(Color("3f86d6")), false)
	box(Vector3(18.6, 0.5, 0.06), Vector3(0, 0.25, -3.78), flat(Color("c9ccd1")), false)
	quad(Tex.cross_sign(), Vector3(-6.2, 4.4, -3.77), 0, 10)
	quad(Tex.cross_sign(), Vector3(6.2, 4.4, -3.77), 0, 10)
	# อาคารทางเข้า + หลังคากันฝนยื่นออกมา
	box(Vector3(5.2, 3.4, 1.0), Vector3(0, 1.7, -3.4), mat(Tex.concrete(Color("e8edf2")), 32))
	quad(Tex.glass_door(), Vector3(0, 0.76, -2.89), 0, 30)
	box(Vector3(6.4, 0.22, 2.6), Vector3(0, 2.55, -1.9), flat(Color("f6f7fa")), false)
	box(Vector3(6.4, 0.08, 0.06), Vector3(0, 2.42, -0.6), flat(Color("e0574f")), false)
	for px in [-2.9, 2.9]:
		box(Vector3(0.18, 2.5, 0.18), Vector3(px, 1.25, -0.78), flat(Color("dfe6ee")))
	board("โรงพยาบาลศรีนครินทร์", Vector3(0, 3.0, -0.66), Vector2(3.2, 0.5), Color("2f6fb8"), 17)
	# ทางลาดรถเข็น + กระถางต้นไม้
	box(Vector3(2.0, 0.08, 1.0), Vector3(0, 0.02, -2.3), flat(Color("cfd6de")), false)
	_planter(Vector3(-5.6, 0, -3.3), 4.4)
	_planter(Vector3(5.6, 0, -3.3), 4.4)
	_trees([-8.6, 8.6], -2.9)
	prop(Tex.bench(), Vector3(-4.6, 0, -2.2), 0.045)
	prop(Tex.bench(), Vector3(4.8, 0, -2.2), 0.045)
	_lamps([-7.3, 7.4], -2.2)
	_hospital_outskirts()
	# คนไข้ + พยาบาล ให้ฉากมีชีวิต
	npc(Chars.patient(), Vector3(-4.0, 0, -1.5), "down")
	var nurse := Chars.aoey()
	nurse.outfit = "scrub_sky"; nurse.hair = "pony"; nurse.hair_c = 1; nurse.hat = "scrub"
	npc(nurse, Vector3(-3.2, 0, -1.4), "side", true)
	# คนเดินไปมาหน้าโรงพยาบาล
	var visitor := {"hair": "short", "hair_c": 0, "skin": 2, "eyes": 1, "outfit": "casual", "bottom": "pants"}
	wander(visitor, [Vector3(8.6, 0, 1.0), Vector3(0.8, 0, 1.4), Vector3(-8.6, 0, 1.2), Vector3(-0.6, 0, -1.4)], 0.45)
	var doc := {"hair": "bob", "hair_c": 1, "skin": 1, "eyes": 2, "outfit": "scrub_mint", "bottom": "pants", "hat": "none", "acc": "stetho"}
	wander(doc, [Vector3(8.4, 0, -1.6), Vector3(1.6, 0, -1.7), Vector3(1.6, 0, -1.2), Vector3(8.4, 0, -1.2)], 0.5, Vector2(1.5, 3.5))
	var aunt := {"hair": "bun", "hair_c": 6, "skin": 2, "eyes": 0, "outfit": "dress", "bottom": "skirt"}
	wander(aunt, [Vector3(-2.0, 0, 1.6), Vector3(-8.8, 0, 1.6)], 0.35, Vector2(2.0, 4.0))
	for pg in [Vector3(4.2, 0, -0.6), Vector3(4.7, 0, -0.3), Vector3(-6.6, 0, 0.8)]:
		var b := prop(Tex.chicken(true), pg, 0.024)
		b.modulate = Color("aab0c0")
		peck(b, 0.7)
	leaves(Vector3(8.6, 2.6, -2.9), Vector3(0.8, 0.4, 0.4), 4)
	leaves(Vector3(-8.6, 2.6, -2.9), Vector3(0.8, 0.4, 0.4), 4)
	add_item("entrance", "ทางเข้าโรงพยาบาล", AABB(Vector3(-1.2, 0, -3.0), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.2), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(4.0, 0, -2.4), Vector3(1.6, 0.7, 0.4)), Vector3(4.8, 0, -1.5))


## รอบนอกโรงพยาบาล: ปีกอาคาร ลานจอดรถ ห้องฉุกเฉิน ตึกในเมืองไกล ๆ
func _hospital_outskirts() -> void:
	backdrop(Tex.skyline(), Vector3(0, 0, -16.0), 3.0, Color(0.93, 0.97, 1.0))
	_sky_life(10.5, -12.0)
	# ปีกอาคารซ้าย-ขวา + ตึกสูงอีกหลัง
	box(Vector3(10.0, 7.2, 3.0), Vector3(-15.2, 3.6, -5.6), mat(Tex.facade(Color("e4e8ee"), Color("86b6da")), 32), false)
	box(Vector3(10.2, 0.3, 3.2), Vector3(-15.2, 7.3, -5.6), flat(Color("3f86d6")), false)
	box(Vector3(6.0, 12.0, 2.4), Vector3(-6.4, 6.0, -8.4), mat(Tex.facade(Color("d6dde6"), Color("7fb0d8")), 32), false)
	box(Vector3(11.0, 6.0, 3.0), Vector3(15.6, 3.0, -5.6), mat(Tex.facade(Color("eef0f3"), Color("7fb0d8")), 32), false)
	box(Vector3(11.2, 0.3, 3.2), Vector3(15.6, 6.15, -5.6), flat(Color("3f86d6")), false)
	# ห้องฉุกเฉิน (ขวา): หลังคายื่น + รถพยาบาลจอด
	box(Vector3(5.6, 0.22, 3.0), Vector3(13.6, 2.6, -2.6), flat(Color("f6f7fa")), false)
	for px in [11.0, 16.2]:
		box(Vector3(0.18, 2.6, 0.18), Vector3(px, 1.3, -1.2), flat(Color("dfe6ee")), false)
	board("ห้องฉุกเฉิน  EMERGENCY", Vector3(13.6, 2.95, -1.12), Vector2(3.4, 0.45), Color("d8343c"), 15)
	prop(Tex.ambulance(), Vector3(13.4, 0.02, -1.6), 0.05)
	quad(Tex.glass_door(), Vector3(13.6, 0.76, -4.08), 0, 30)
	# ลานจอดรถ (ซ้าย)
	box(Vector3(9.0, 0.02, 0.08), Vector3(-14.6, 0.03, 0.4), flat(Color("f4f1e6")), false)
	for i in 5:
		box(Vector3(0.08, 0.02, 1.2), Vector3(-10.4 - i * 2.1, 0.03, -0.2), flat(Color("f4f1e6")), false)
	var pc := [Color("3f86d6"), Color("e8e2d6"), Color("c8302e"), Color("2b2b35")]
	for i in 4:
		prop(Tex.car(pc[i]) if i != 2 else Tex.pickup(), Vector3(-11.45 - i * 2.1, 0.02, -0.3 - (i % 2) * 0.12), 0.037)
	_planter(Vector3(-10.2, 0, -2.6), 1.6)
	board("P  ที่จอดรถผู้มาติดต่อ", Vector3(-11.6, 1.3, -2.2), Vector2(2.2, 0.4), Color("2f6fb8"), 12, 1.1)
	# ต้นไม้ + ไฟทาง ด้านนอก
	for tx in [-18.5, -12.4, 11.0, 18.4]:
		_tree(Tex.tree(int(absf(tx)) % 3), Vector3(tx, 0, -3.2))
	for tx in [-14.0, 14.0]:
		prop(Tex.lamp_post(false), Vector3(tx, 0, 1.8), 0.055)
	for i in 4:
		prop(Tex.flowers([Color("e86a8a"), Color("f2a33a"), Color("b68ad6"), Color("e86a8a")][i]), Vector3(-2.6 + i * 1.7, 0.42, -3.0), 0.03)


func _stilt_house(x: float, z: float, wall_c: Color, roof_m: Material) -> void:
	var post_m := mat(Tex.wood(Color("7a5236")), 32)
	for px in [-1.6, 1.6]:
		for pz in [-1.1, 1.1]:
			box(Vector3(0.16, 1.4, 0.16), Vector3(x + px, 0.7, z + pz), post_m, false)
	box(Vector3(3.6, 1.4, 2.4), Vector3(x, 0.7, z), StandardMaterial3D.new(), true).visible = false   # ใต้ถุนเดินทะลุไม่ได้
	box(Vector3(3.6, 0.12, 2.6), Vector3(x, 1.42, z), post_m, false)
	box(Vector3(3.4, 1.7, 2.3), Vector3(x, 2.33, z), mat(Tex.planks(wall_c), 32), false)
	gable(Vector3(x, 3.15, z), 4.2, 3.2, 1.3, roof_m)
	# หน้าต่าง + ประตูด้านหน้า
	box(Vector3(0.9, 1.3, 0.06), Vector3(x + 0.8, 2.12, z + 1.17), flat(Color("6a4030")), false)
	box(Vector3(0.8, 0.6, 0.06), Vector3(x - 0.8, 2.4, z + 1.17), flat(Color("3a5f80")), false)
	box(Vector3(0.95, 0.08, 0.1), Vector3(x - 0.8, 2.7, z + 1.2), flat(Color("e8d2a8")), false)
	# บันไดข้างบ้าน
	for i in 4:
		box(Vector3(0.7, 0.06, 0.28), Vector3(x + 2.1, 0.3 + i * 0.32, z + 1.0 - i * 0.28), post_m, false)
	box(Vector3(0.06, 1.6, 0.06), Vector3(x + 2.45, 0.8, z + 0.6), post_m, false)


func _community() -> void:
	env.background_color = Color("a8daf5")
	island(Vector2(W, 34), Vector3(0, 0, -4.0), mat(Tex.grass(), 32), 0.7)
	# ทางดินหน้าหมู่บ้าน (เดินได้) + ร่องหญ้าริมทาง
	box(Vector3(W, 0.07, 3.4), Vector3(0, 0.0, 1.6), mat(Tex.dirt(), 32), false)
	box(Vector3(W, 0.02, 0.5), Vector3(0, 0.05, 2.75), mat(Tex.grass(), 32), false)   # หญ้ากลางทางเกวียน
	_community_outskirts()
	# บ้านใต้ถุนสูง 2 หลัง
	_stilt_house(-5.4, -3.4, Color("b98352"), mat(Tex.zinc(Color("7c90a3")), 32))
	_stilt_house(5.6, -3.6, Color("a5693f"), mat(Tex.roof(Color("b8443d")), 32))
	# ใต้ถุนบ้าน: แคร่ไม้ + โอ่งน้ำ
	var bamboo := mat(Tex.wood(Color("d9b36a")), 32)
	box(Vector3(1.7, 0.08, 0.9), Vector3(-5.6, 0.5, -2.7), bamboo, false)
	for lx in [-6.35, -4.85]:
		for lz in [-3.05, -2.35]:
			box(Vector3(0.07, 0.5, 0.07), Vector3(lx, 0.25, lz), bamboo, false)
	prop(Tex.water_jar(), Vector3(-7.4, 0, -2.3), 0.04)
	prop(Tex.water_jar(), Vector3(7.6, 0, -2.4), 0.04)
	# ศาลา อสม. ตรงกลาง
	var pm := mat(Tex.wood(Color("c48d5c")), 32)
	box(Vector3(3.2, 0.36, 2.1), Vector3(0, 0.18, -3.1), mat(Tex.concrete(Color("d6d2c8")), 32))
	for px in [-1.4, 1.4]:
		for pz in [-3.95, -2.25]:
			box(Vector3(0.14, 2.0, 0.14), Vector3(px, 1.36, pz), pm, false)
	gable(Vector3(0, 2.36, -3.1), 3.8, 2.6, 0.9, mat(Tex.roof(Color("e08a3a")), 32))
	box(Vector3(2.4, 0.08, 0.5), Vector3(0, 0.75, -3.6), pm, false)
	board("ศาลา อสม. บ้านโนนทัน หมู่ 3", Vector3(0, 2.1, -2.0), Vector2(2.9, 0.42), Color("6a4030"), 15)
	# ป้ายทางเข้าหมู่บ้าน (มีเสาจริง)
	board("ยินดีต้อนรับ บ้านโนนทัน หมู่ 3", Vector3(-8.0, 1.5, -0.8), Vector2(2.4, 0.5), Color("2e7a4f"), 13, 1.3)
	# เสาไฟฟ้าคอนกรีต + สายไฟ (วางริมทาง ไม่ทับบ้าน)
	for x in [-2.7, 8.6]:
		var p := prop(Tex.power_pole(false), Vector3(x, 0, -0.2), 0.05)
		p.set_meta("kind", "pole")
		lamps.append(p)
	for i in 3:
		box(Vector3(11.3, 0.02, 0.02), Vector3(2.95, 4.5 - i * 0.05 + (0.0 if i != 1 else -0.04), -0.2 + (i - 1) * 0.02), flat(Color("2a2a33")), false)
	box(Vector3(6.6, 0.02, 0.02), Vector3(-6.0, 4.48, -0.2), flat(Color("2a2a33")), false)
	# ต้นไม้ กล้วย มะพร้าว ไก่
	_trees([-2.6, 2.8], -5.0, 1)
	sway(prop(Tex.banana(), Vector3(-8.6, 0, -3.4), 0.05), 2.0)
	sway(prop(Tex.banana(), Vector3(3.0, 0, -2.0), 0.045), 2.0)
	sway(prop(Tex.palm(), Vector3(8.8, 0, -1.6), 0.07), 1.4, 0.8)
	for c in [[Vector3(1.4, 0, 0.3), false], [Vector3(2.0, 0, 0.9), true], [Vector3(-3.6, 0, 0.2), false], [Vector3(6.4, 0, -1.2), false], [Vector3(-7.0, 0, -1.4), true]]:
		var ck := prop(Tex.chicken(c[1]), c[0], 0.035)
		peck(ck, 1.1)
	for bx in [-1.9, 1.9]:
		prop(Tex.bush(), Vector3(bx, 0, -1.6), 0.045)
	# ยายนั่งรอที่แคร่
	npc(Chars.elder(), Vector3(-5.0, 0, -1.9), "down")
	# หมานอนใต้ถุน + เตาถ่านมีควัน
	prop(Tex.dog(true), Vector3(4.4, 0, -2.4), 0.035)
	box(Vector3(0.4, 0.35, 0.4), Vector3(6.9, 0.18, -2.5), flat(Color("8a5a3a")), false)
	box(Vector3(0.3, 0.04, 0.3), Vector3(6.9, 0.37, -2.5), flat(Color("ff7a3a")), false)
	smoke(Vector3(6.9, 0.5, -2.5), 9, Color(0.9, 0.9, 0.92, 0.4), 0.3, 0.4)
	# ชาวบ้านเดินไปมา
	var farmer := {"hair": "short", "hair_c": 0, "skin": 3, "eyes": 0, "outfit": "casual", "bottom": "pants", "hat": "sun"}
	wander(farmer, [Vector3(8.8, 0, 1.6), Vector3(-8.8, 0, 1.6)], 0.4, Vector2(1.5, 3.0))
	var kid := {"hair": "twin", "hair_c": 0, "skin": 2, "eyes": 0, "outfit": "casual", "bottom": "skirt"}
	wander(kid, [Vector3(-1.4, 0, -0.6), Vector3(1.8, 0, 0.4), Vector3(-0.4, 0, 1.2)], 0.75, Vector2(0.3, 1.2))
	var vhv := {"hair": "bun", "hair_c": 0, "skin": 2, "eyes": 1, "outfit": "comm_vest", "bottom": "pants"}
	wander(vhv, [Vector3(1.6, 0, -1.6), Vector3(4.2, 0, -1.2), Vector3(4.2, 0, -1.7)], 0.4, Vector2(2.0, 4.0))
	add_item("entrance", "ศาลา อสม.", AABB(Vector3(-1.4, 0, -4.0), Vector3(2.8, 2.2, 1.8)), Vector3(0, 0, -1.2), true)
	add_item("bench", "แคร่ไม้ใต้ถุนบ้าน", AABB(Vector3(-6.45, 0, -3.15), Vector3(1.7, 0.6, 0.9)), Vector3(-6.2, 0, -1.7))


## รอบนอกหมู่บ้าน: ทุ่งนา ห้างนา บ้านเพื่อนบ้าน ทิวไม้ ภูเขาไกล ๆ
func _community_outskirts() -> void:
	backdrop(Tex.hills(), Vector3(0, -0.2, -17.0), 3.0, Color(1, 1, 1))
	_sky_life(8.5, -12.0)
	# ทิวไม้หลังหมู่บ้าน
	for i in 14:
		var tx := -24.0 + i * 3.7 + randf_range(-0.6, 0.6)
		_tree(Tex.tree(i % 3), Vector3(tx, 0, -8.0 - (i % 3) * 0.9), 0.065, 0.9)
	for tx in [-11.0, -3.6, 9.4, 13.0]:
		sway(prop(Tex.palm(), Vector3(tx, 0, -6.6), 0.07), 1.2, 0.8)
	# ทุ่งนาฝั่งซ้าย + คันนา + ห้างนา
	box(Vector3(14.0, 0.04, 8.0), Vector3(-18.0, 0.0, -3.0), mat(Tex.paddy(), 32), false)
	for zz in [-6.9, -3.0, 0.9]:
		box(Vector3(14.0, 0.12, 0.3), Vector3(-18.0, 0.04, zz), mat(Tex.grass(), 32), false)
	var hm := mat(Tex.wood(Color("c49a5c")), 32)
	for px in [-14.8, -13.2]:
		for pz in [-4.6, -3.6]:
			box(Vector3(0.1, 1.0, 0.1), Vector3(px, 0.5, pz), hm, false)
	box(Vector3(1.9, 0.08, 1.3), Vector3(-14.0, 1.0, -4.1), hm, false)
	gable(Vector3(-14.0, 1.9, -4.1), 2.3, 1.7, 0.7, mat(Tex.roof(Color("c9a86a")), 32))
	for px in [-14.9, -13.1]:
		box(Vector3(0.08, 0.9, 0.08), Vector3(px, 1.45, -3.5), hm, false)
	# หุ่นไล่กา
	box(Vector3(0.08, 1.4, 0.08), Vector3(-17.0, 0.7, -1.6), hm, false)
	box(Vector3(1.0, 0.08, 0.08), Vector3(-17.0, 1.1, -1.6), hm, false)
	box(Vector3(0.5, 0.5, 0.1), Vector3(-17.0, 0.95, -1.6), flat(Color("3f86d6")), false)
	box(Vector3(0.7, 0.12, 0.6), Vector3(-17.0, 1.55, -1.6), flat(Color("e0b23a")), false)
	# รั้วไม้ไผ่ริมทาง
	for fx in [-11.6, -10.6, 10.6, 11.6, 12.6]:
		prop(Tex.fence(), Vector3(fx, 0, -0.4), 0.032)
	# บ้านเพื่อนบ้านฝั่งขวา + ราวตากผ้า
	_stilt_house(15.8, -3.4, Color("b07c4a"), mat(Tex.zinc(Color("9aa8b4")), 32))
	box(Vector3(0.06, 1.3, 0.06), Vector3(11.0, 0.65, -1.4), hm, false)
	box(Vector3(0.06, 1.3, 0.06), Vector3(13.4, 0.65, -1.4), hm, false)
	box(Vector3(2.4, 0.02, 0.02), Vector3(12.2, 1.28, -1.4), flat(Color("3a3a48")), false)
	var cc := [Color("e86a8a"), Color("f6f7fa"), Color("3f86d6"), Color("f2a33a")]
	for i in 4:
		var cl := prop(Tex.cloth(cc[i]), Vector3(11.3 + i * 0.6, 0.92, -1.4), 0.035)
		sway(cl, 6.0, 1.6)
	for bx in [-12.4, 17.6, 19.6]:
		sway(prop(Tex.banana(), Vector3(bx, 0, -0.8), 0.05), 2.0)
	# พุ่มไม้ริมทางเกวียน
	for bx in [-10.0, -4.0, 5.0, 8.0]:
		prop(Tex.bush(), Vector3(bx, 0, 3.6), 0.045)
	# มอเตอร์ไซค์ชาวบ้านขับผ่าน
	var m1 := prop(Tex.moto_rider(Color("e0574f"), Color("f6f7fa"), Color("e0b23a")), Vector3(-30, 0.04, 2.6), 0.042)
	m1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift(m1, Vector3(3.0, 0, 0), -34.0, 34.0, [], 0.02)
	var m2 := prop(Tex.moto_rider(Color("3f86d6"), Color("e86a8a"), Color("f6f7fa")), Vector3(14, 0.04, 3.0), 0.042)
	m2.flip_h = true
	m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift(m2, Vector3(-2.6, 0, 0), -34.0, 34.0, [], 0.02)
	leaves(Vector3(0, 3.0, -5.0), Vector3(8.0, 0.5, 1.0), 10)


func _faculty() -> void:
	env.tonemap_exposure = 0.86
	island(Vector2(W, 34), Vector3(0, 0, -4.0), mat(Tex.paving(Color("d2c3a8")), 32), 0.7, mat(Tex.concrete(Color("b8b2a6")), 32))
	_road()
	var fm := mat(Tex.facade(Color("ebe2d2"), Color("8fb6d6")), 32)
	box(Vector3(18.6, 5.6, 1.8), Vector3(0, 2.8, -4.7), fm)
	box(Vector3(18.8, 0.45, 2.0), Vector3(0, 5.8, -4.7), flat(Color("8a6fc4")), false)
	# มุขทางเข้า: เสา 4 ต้น + บันได
	box(Vector3(6.0, 6.4, 1.2), Vector3(0, 3.2, -3.9), mat(Tex.concrete(Color("f6f0e6")), 32))
	quad(Tex.glass_door(), Vector3(0, 0.98, -3.29), 0, 30)
	quad(Px.logo_pixel(40), Vector3(0, 4.7, -3.29), 0, 18)
	box(Vector3(6.6, 0.3, 1.6), Vector3(0, 2.9, -2.6), flat(Color("8a6fc4")), false)
	for px in [-2.8, -0.95, 0.95, 2.8]:
		box(Vector3(0.24, 2.8, 0.24), Vector3(px, 1.4, -2.0), flat(Color("fbf8f2")), absf(px) > 2.0)
	for i in 3:
		box(Vector3(5.0 - i * 0.4, 0.12, 0.45), Vector3(0, 0.06 + i * 0.12, -2.0 - i * 0.4), mat(Tex.concrete(Color("dcd6cb")), 32), false)
	# ป้ายหินชื่อคณะ
	box(Vector3(3.6, 0.9, 0.5), Vector3(-5.2, 0.45, -2.6), mat(Tex.concrete(Color("4d4a55")), 32))
	add_sign("คณะพยาบาลศาสตร์\nมหาวิทยาลัยขอนแก่น", Vector3(-5.2, 0.55, -2.32), 15, Color.WHITE, "")
	# เสาธง + ธงชาติ
	box(Vector3(0.08, 5.4, 0.08), Vector3(7.4, 2.7, -2.8), flat(Color("dfe6ee")), false)
	quad(Tex.thai_flag(), Vector3(7.95, 4.9, -2.8), 0, 24)
	box(Vector3(0.8, 0.3, 0.8), Vector3(7.4, 0.15, -2.8), mat(Tex.concrete(Color("d6d2c8")), 32))
	# ที่จอดมอเตอร์ไซค์นักศึกษา
	for i in 4:
		prop(Tex.motorbike([Color("e0574f"), Color("3f86d6"), Color("2b2b35"), Color("f2a33a")][i]), Vector3(3.4 + i * 0.75, 0, -2.9 + (i % 2) * 0.1), 0.035)
	_planter(Vector3(-5.6, 0, -3.5), 3.4)
	_trees([-8.6, 8.8], -2.6, 2)
	prop(Tex.bench(), Vector3(-7.6, 0, -1.6), 0.045)
	# รอบนอก: ตึกเรียนข้าง ๆ ตึกไกล ๆ ต้นไม้ นักศึกษาเดินไปมา
	backdrop(Tex.skyline(), Vector3(0, 0, -16.0), 3.0, Color(0.95, 0.97, 1.0))
	_sky_life(10.0, -12.0)
	box(Vector3(10.0, 6.8, 3.0), Vector3(-15.4, 3.4, -5.4), mat(Tex.facade(Color("e6dccb"), Color("8fb6d6")), 32), false)
	box(Vector3(10.2, 0.35, 3.2), Vector3(-15.4, 6.95, -5.4), flat(Color("8a6fc4")), false)
	box(Vector3(10.0, 5.2, 3.0), Vector3(15.6, 2.6, -5.4), mat(Tex.facade(Color("efe7da"), Color("8fb6d6")), 32), false)
	box(Vector3(10.2, 0.35, 3.2), Vector3(15.6, 5.35, -5.4), flat(Color("8a6fc4")), false)
	for tx in [-18.2, -12.0, 11.6, 18.0]:
		_tree(Tex.tree(2 - int(absf(tx)) % 2), Vector3(tx, 0, -2.8))
	for i in 3:
		prop(Tex.motorbike([Color("4fa65e"), Color("e86a8a"), Color("3f86d6")][i]), Vector3(-12.0 - i * 0.75, 0, -1.2 + (i % 2) * 0.1), 0.035)
	var st1 := {"hair": "long", "hair_c": 0, "skin": 1, "eyes": 0, "outfit": "student", "bottom": "skirt"}
	var st2 := {"hair": "short", "hair_c": 1, "skin": 3, "eyes": 1, "outfit": "student", "bottom": "pants"}
	wander(st1, [Vector3(8.6, 0, 1.2), Vector3(-0.4, 0, -1.4), Vector3(-8.6, 0, 1.4)], 0.45)
	wander(st2, [Vector3(8.8, 0, 0.4), Vector3(-8.8, 0, 0.6)], 0.5, Vector2(1.0, 3.0))
	leaves(Vector3(8.8, 2.6, -2.6), Vector3(0.8, 0.4, 0.4), 4)
	_lamps([-7.8, 6.4], -1.2)
	# เพื่อนนักศึกษา
	var s1 := Chars.namnao(); s1.outfit = "student"; s1.hair = "pony"; s1.hair_c = 1
	var s2 := Chars.aoey(); s2.outfit = "student"; s2.bottom = "pants"; s2.hair = "short"; s2.skin = 3
	npc(s1, Vector3(3.2, 0, -1.4), "side")
	npc(s2, Vector3(4.1, 0, -1.3), "side", true)
	add_item("entrance", "ทางเข้าคณะ", AABB(Vector3(-1.2, 0, -3.3), Vector3(2.4, 1.6, 0.6)), Vector3(0, 0, -1.0), true)
	add_item("bench", "ม้านั่ง", AABB(Vector3(-8.4, 0, -1.8), Vector3(1.6, 0.7, 0.4)), Vector3(-7.6, 0, -0.9))


func _refresh() -> void:
	var info := G.place_info(place)
	if phase == "work":
		hudc.set_quest("%s %s" % [info.icon, info.name], info.task, [
			["ช่วงทำงาน: ประเมิน MMSE (เข้าอาคาร)" if place != "faculty" else "ช่วงทำงาน (กำลังพัฒนา — ข้ามได้)", false],
			["เลิกงานตอนเย็น", false],
		])
	else:
		hudc.set_quest("🌇 ตอนเย็น", "เลิกงานแล้ว!", [
			["ช่วงทำงาน", true],
			["คุยกับเอยและน้ำหนาว", false],
		])


func after_build() -> void:
	lock()
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	await tw.finished
	unlock()
	if phase == "evening":
		# กลับมาจากการประเมิน MMSE → เป็นตอนเย็นแล้ว
		G.time_min = maxi(G.time_min, 17 * 60)
		_evening_look(false)
		_refresh()
		await dlg.say("ฉัน", "เย็นแล้ว~ ประเมินเสร็จเรียบร้อย เหนื่อยแต่ได้เรียนรู้เยอะเลย 😮‍💨", G.cur_look())
		dlg.close()
		await _friends_arrive()
		return
	var info := G.place_info(place)
	var me := G.cur_look()
	var line := "ถึง[b]%s[/b]แล้ว! ✨" % info.full
	if G.flag("late"):
		line += " ... มาสายนิดนึง ต้องรีบเข้าไปแล้ว 😅"
	await dlg.say("ฉัน", line, me, "happy")
	if G.flag("wrong_outfit"):
		await dlg.say("ฉัน", "(แอบรู้สึกว่าชุดไม่ค่อยเข้ากับที่นี่เท่าไหร่... ครั้งหน้าเช็คปฏิทินให้ดีกว่านี้)", me, "oh")
	dlg.close()
	await _day_event()
	await _work_card()


## ฝนตก: ฟ้าครึ้ม เม็ดฝน น้ำกระเซ็น — ถ้าไพ่ทำนายไว้ก่อน เราจะกางร่มมาด้วย
func _rainy() -> void:
	env.background_color = Color("8595a8")
	env.ambient_light_color = Color("c4d2e6")
	env.ambient_light_energy = 0.3
	sun.light_color = Color("b8c8e0")
	sun.light_energy = 0.22
	post.set_shader_parameter("tint", Color(0.86, 0.93, 1.0))
	rain = CPUParticles3D.new()
	rain.amount = 260
	rain.lifetime = 0.9
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(13, 0.5, 5)
	rain.direction = Vector3(-0.12, -1, 0)
	rain.spread = 1.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 8.5
	rain.initial_velocity_max = 10.0
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.86, 0.93, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	rain.mesh = q
	rain.position = Vector3(0, 7.6, 0)
	world.add_child(rain)
	for i in 14:      # วงน้ำกระเพื่อมบนพื้น
		var p := decal(Tex.click_ring(), Vector3(randf_range(-9, 9), 0.04, randf_range(-1.6, 1.8)), 40)
		p.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		p.material_override.albedo_color = Color(0.85, 0.93, 1.0, 0.5)
		var tw := p.create_tween().set_loops()
		tw.tween_interval(randf_range(0.1, 0.8))
		tw.tween_property(p, "scale", Vector3.ONE * 1.5, 0.5).from(Vector3.ONE * 0.2)
		tw.parallel().tween_property(p, "transparency", 1.0, 0.5).from(0.0)
	if Fate.foretold("day"):
		brolly = Sprite3D.new()
		brolly.texture = Tex.hand_umbrella()
		brolly.pixel_size = 0.042
		brolly.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		brolly.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		brolly.position = Vector3(0.12, 1.72, 0.06)
		player.add_child(brolly)


func _stop_rain() -> void:
	if rain:
		rain.emitting = false
		post.set_shader_parameter("tint", Color(1.0, 0.98, 0.94))
	if brolly:
		brolly.queue_free()
		brolly = null


## คนเดินเข้ามาหาเรา (อาจารย์ / รุ่นพี่)
func _visitor(look: Dictionary) -> Walker:
	lock()
	var w := npc(look, Vector3(player.global_position.x + 6.5, 0, player.global_position.z), "side", true)
	w.collision_mask = 0
	w.collision_layer = 0
	friends.append(w)
	w.walk_to(player.global_position + Vector3(1.3, 0, 0))
	var t := 0.0
	while w.target != null and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	player.face("side")
	w.face("side", true)
	unlock()
	return w


## อีเว้นของวันนี้ (สุ่มไว้ล่วงหน้าใน Fate) — ถ้าไพ่ทาโรต์ทำนายไว้แล้ว จะเตรียมตัวทันและได้ผลดีกว่า
func _day_event() -> void:
	var ev := Fate.event(G.day, "day")
	var ready_ := Fate.foretold("day")
	if ev == "calm" and not ready_:
		return
	var me := G.cur_look()
	var good := func(n: int) -> String: return " [color=#e0577a]พลังใจ %+d[/color]" % n
	var coin := func(n: int) -> String: return " [color=#a8740c]🪙 +%d[/color]" % n
	if ready_:
		await _prophecy_hit("day")
	match ev:
		"calm":
			G.add_mood(5)
			await dlg.say("ฉัน", "ลมเย็น ๆ รถไม่ติด อะไรก็ลงตัวไปหมด วันนี้น่าจะราบรื่นจริง ๆ 🍃" + good.call(5), me, "happy")
		"rain":
			if ready_:
				G.add_mood(5)
				await dlg.say("ฉัน", "ฝนเทลงมาเลย! ดีนะที่พกร่มมาแล้ว ไม่เปียกสักนิด ☂" + good.call(5), me, "happy")
			else:
				G.add_mood(-7)
				await dlg.say("ฉัน", "ฝนตกหนักมาก! ไม่ได้เอาร่มมาด้วย เปียกหมดเลย... 🌧" + good.call(-7), me, "oh")
		"teacher":
			var tl := {"hair": "bun", "hair_c": 6, "skin": 1, "eyes": 0, "outfit": "nurse", "bottom": "skirt", "hat": "none", "acc": "glasses"}
			var tw := await _visitor(tl)
			G.set_flag("teacher")
			await dlg.say("อาจารย์", "สวัสดีจ้ะ วันนี้อาจารย์มานิเทศนะ จะคอยดูอยู่ใกล้ ๆ ทำให้เต็มที่ล่ะ", tl)
			if ready_:
				G.add_mood(6)
				await dlg.say("ฉัน", "(เตรียมตัวมาแล้ว!) สวัสดีค่ะอาจารย์ พร้อมมากค่ะ 💪" + good.call(6), me, "happy")
			else:
				G.add_mood(-5)
				await dlg.say("ฉัน", "(ไม่ทันตั้งตัวเลย...) ส-สวัสดีค่ะอาจารย์ 😳" + good.call(-5), me, "oh")
			if place == "faculty":
				Prof.add_coins(10)
				await dlg.say("อาจารย์", "มาเข้าเรียนตรงเวลา ดีมากจ้ะ" + coin.call(10), tl, "happy")
			else:
				await dlg.say("อาจารย์", "ถ้าประเมิน MMSE ได้ดี วันนี้มีรางวัลพิเศษให้ [b]เหรียญ ×1.5[/b] เลยนะ", tl, "happy")
			_leave(tw)
		"lucky":
			var n: int = Prof.COIN_RULES.lucky + (10 if ready_ else 0)
			Prof.add_coins(n)
			G.add_mood(4)
			S.play("cheer")
			hearts(player.global_position + Vector3(0, 1.6, 0), 4)
			await dlg.say("ฉัน", "ร้านกาแฟหน้าตึกจับรางวัล แล้วได้เราเฉยเลย! 🎡" + coin.call(n) + good.call(4), me, "happy")
		"treat":
			var sl := {"hair": "pony", "hair_c": 2, "skin": 2, "eyes": 2, "outfit": "scrub_mint", "bottom": "pants"}
			var sw := await _visitor(sl)
			await dlg.say("รุ่นพี่", "น้อง~ พี่ซื้อชาไทยมาเผื่อแก้วนึง เอาไปกินสิ สู้ ๆ นะวันนี้ 🧋", sl, "happy")
			G.add_mood(12 if ready_ else 9)
			await dlg.say("ฉัน", "ขอบคุณค่ะพี่! ใจดีที่สุดเลย 🙏" + good.call(12 if ready_ else 9), me, "happy")
			_leave(sw)
		"forgot":
			if ready_:
				G.add_mood(5)
				await dlg.say("ฉัน", "เช็คกระเป๋าก่อนออกมาแล้ว บัตรประจำตัวอยู่ครบ! ถ้าไม่ได้ดูดวงคงลืมไปแล้ว 🪪" + good.call(5), me, "happy")
			else:
				G.add_time(20)
				G.add_mood(-6)
				await dlg.say("ฉัน", "แย่แล้ว ลืมบัตรประจำตัว! ต้องวิ่งกลับไปเอา... เสียเวลาไป 20 นาที 😵" + good.call(-6), me, "oh")
	dlg.close()


## อีเว้นตรงกับไพ่ที่เปิดไว้
func _prophecy_hit(slot: String) -> void:
	Prof.stat_add("fate_hit")
	S.play("star")
	await dlg.say("ฉัน", "🔮 [i]ตรงกับที่แม่หมอทำนายไว้เลย...[/i]  “%s”" % Fate.told_text(G.day, slot), G.cur_look(), "oh")
	if Prof.stat("fate_hit") >= 5:
		Prof.unlock("foreseen")


func _leave(w: Walker) -> void:
	w.walk_to(Vector3(w.global_position.x + 9.0, 0, w.global_position.z))
	get_tree().create_timer(4.5).timeout.connect(func():
		friends.erase(w)
		if is_instance_valid(w):
			w.queue_free())


func _work_card() -> void:
	var info := G.place_info(place)
	var v := UI.vbox(8)
	if place == "faculty":
		v.add_child(UI.rich("[b]%s[/b]\n\nฉากช่วงทำงานที่คณะจะลงรายละเอียดในเวอร์ชันถัดไป\nตอนนี้กด [b]ข้ามไปตอนเย็น[/b] ได้เลย หรือจะเดินดูรอบ ๆ ก่อนก็ได้" % info.task, 20))
		var r0 := await popup("🚧 ช่วงทำงาน — กำลังพัฒนา", v, ["เดินดูรอบ ๆ ก่อน", "ข้ามไปตอนเย็น ▶"], 660)
		if r0 == 1:
			await _skip_work()
		return
	var where := "ข้างเตียงผู้ป่วยในหอผู้ป่วยอายุรกรรม" if place == "hospital" else "ใต้ถุนบ้านผู้สูงอายุ (ออกเยี่ยมบ้านกับ อสม.)"
	v.add_child(UI.rich("[b]%s[/b]\n\nวันนี้ได้รับมอบหมายให้ประเมิน [b]MMSE[/b] %s\nเลือกระดับความยาก แล้วระบบจะสุ่มเคสให้ 1 ใน 3 เคส" % [info.task, where], 20))
	var r := await popup("🩺 ช่วงทำงาน", v, ["เดินดูรอบ ๆ ก่อน", "ข้ามไปตอนเย็น ▶", "เริ่มประเมิน MMSE ▶"], 760)
	if r == 1:
		await _skip_work()
	elif r == 2:
		await _mmse_picker()


## เลือกความยาก → เลือกโหมด → สุ่มเคส → เข้าฉากประเมิน
func _mmse_picker() -> void:
	var v := UI.vbox(10)
	v.add_child(UI.rich("เลือกระดับความยาก — ยิ่งยาก ผู้ป่วยยิ่งสับสน ตอบช้า และได้เหรียญมากขึ้น", 20))
	var labels := []
	for d in D.DIFFS:
		var row := UI.hbox(10)
		var chip := UI.label("  %s  " % d.t, 20, Color.WHITE, true)
		var bg := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = d.tint
		sb.set_corner_radius_all(6)
		bg.add_theme_stylebox_override("panel", sb)
		bg.add_child(chip)
		bg.custom_minimum_size.x = 120
		row.add_child(bg)
		row.add_child(UI.wrap(UI.label("%s   🪙 ×%.1f" % [d.desc, d.coin_x], 19)))
		v.add_child(row)
		labels.append(d.t)
	labels.push_front("ยกเลิก")
	var r := await popup("🎚 ระดับความยาก", v, labels, 820)
	if r == 0:
		return
	var diff: String = D.DIFFS[r - 1].k
	var mv := UI.vbox(8)
	mv.add_child(UI.rich("[b]ประเมินเต็มชุด[/b] — ครบ 11 ข้อ (30 คะแนน) แล้วแปลผล\n[b]ฝึกข้อ 1–2[/b] — ถามวัน-เวลา และสถานที่ทีละข้อย่อย (10 คะแนน) ใช้เวลาสั้น", 20))
	var m := await popup("📝 รูปแบบการประเมิน", mv, ["ยกเลิก", "ฝึกข้อ 1–2", "ประเมินเต็มชุด"], 760)
	if m == 0:
		return
	var mode := "orient" if m == 1 else "full"
	var setting := "comm" if place == "community" else "hosp"
	var case_k := M.draw_case(diff, "", setting)
	while true:
		var sc := D.scenario(case_k)
		var cv := UI.vbox(8)
		cv.add_child(UI.rich("🎲 สุ่มได้เคส [b]%s อายุ %d ปี[/b]  ·  ระดับ[b]%s[/b]\n[i]%s[/i]" % [sc.name, sc.age, D.diff_of(diff).t, sc.short], 20))
		var st := UI.rich(D.story_of(sc, setting), 18)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 260)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(st)
		cv.add_child(scroll)
		var c := await popup("📋 เคสวันนี้", cv, ["ยกเลิก", "🎲 สุ่มเคสใหม่", "เริ่มประเมิน ▶"], 820)
		if c == 0:
			return
		if c == 1:
			case_k = M.draw_case(diff, case_k, setting)
			continue
		break
	M.start(place, diff, case_k, mode)
	skip_btn.visible = false
	lock()
	var tw := create_tween()
	tw.tween_method(func(f): post.set_shader_parameter("fade", f), 0.0, 1.0, 0.6)
	await tw.finished
	G.goto("assess", {"place": place})


func on_item(id: String) -> void:
	var me := G.cur_look()
	match id:
		"entrance":
			if phase == "work":
				await _work_card()
			else:
				await dlg.say("ฉัน", "วันนี้เลิกงานแล้ว พรุ่งนี้มาใหม่นะ 👋", me)
				dlg.close()
		"bench":
			if not G.flag("bench"):
				G.set_flag("bench")
				G.add_mood(3)
				await dlg.say("ฉัน", "นั่งพักแป๊บนึง ลมเย็นสบาย~ [color=#e0577a]พลังใจ +3[/color]", me, "happy")
			else:
				await dlg.say("ฉัน", "นั่งพักอีกนิด... โอเค ไปต่อ!", me)
			dlg.close()


func _skip_work() -> void:
	if phase != "work":
		return
	phase = "evening"
	skip_btn.visible = false
	set_quest("entrance", false)
	_stop_rain()
	lock()
	var cap := UI.title("⏳ ตั้งใจทำงาน...", 40, Color.WHITE, UI.INK)
	cap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cap.offset_top = 150
	hud.add_child(cap)
	var t0 := G.time_min
	var t1 := 17 * 60
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(m): G.time_min = int(m); G.changed.emit(), float(t0), float(t1), 3.0)
	tw.tween_property(sun, "light_color", Color("ffb27a"), 3.0)
	tw.tween_property(sun, "rotation_degrees", Vector3(-20, 38, 0), 3.0)
	tw.tween_property(sun, "light_energy", 0.95, 3.0)
	tw.tween_property(env, "background_color", Color("f2a27e"), 3.0)
	tw.tween_property(env, "ambient_light_color", Color("ffd2b8"), 3.0)
	tw.tween_property(env, "ambient_light_energy", 0.42, 3.0)
	await tw.finished
	_evening_look(true)
	cap.queue_free()
	G.add_mood(-8)
	unlock()
	_refresh()
	await dlg.say("ฉัน", "เย็นแล้ว~ เหนื่อยแต่ได้เรียนรู้เยอะเลย 😮‍💨 [color=#e0577a]พลังใจ -8[/color]", G.cur_look())
	dlg.close()
	await _friends_arrive()


## แสงตอนเย็น + เปิดไฟถนน (animated = เรียกหลัง tween แล้ว ไม่ต้องตั้งแสงซ้ำ)
func _evening_look(animated: bool) -> void:
	phase = "evening"
	skip_btn.visible = false
	set_quest("entrance", false)
	if not animated:
		sun.light_color = Color("ffb27a")
		sun.rotation_degrees = Vector3(-20, 38, 0)
		sun.light_energy = 0.95
		env.background_color = Color("f2a27e")
		env.ambient_light_color = Color("ffd2b8")
		env.ambient_light_energy = 0.42
		G.changed.emit()
	for l in lamps:
		if l.get_meta("kind", "lamp") == "pole":
			l.texture = Tex.power_pole(true)
			omni(l.position + Vector3(0.45, 3.4, 0.3), Color("ffd08a"), 1.0, 3.5)
		else:
			l.texture = Tex.lamp_post(true)
			omni(l.position + Vector3(0, 3.3, 0.3), Color("ffd08a"), 1.0, 3.5)


## เย็นนี้: เพื่อนมาชวนแบบสุ่ม (ไม่ได้มาทุกวัน) — ถ้ามา สุ่มว่าจะชวนไปไหน
## ผลสุ่มมาจาก Fate (สุ่มไว้ล่วงหน้า ร้านไพ่ทาโรต์จึงทำนายได้) — ปรับโอกาสที่ Fate.FRIEND_CHANCE
const EVENTS := {
	"grill": {"a": "หิวมากกก ไปกินหมูกะทะกันไหม ร้านหลังมอ 🔥", "b": "ไปด้วยกันนะ~ แข่งกันย่างเลย ใครได้กินเยอะสุดชนะ!",
		"opt": "ไปกินหมูกะทะกับเอยและน้ำหนาว 🔥", "yes": "เย้! ไปกันนน~ 🐷🔥"},
	"movie": {"a": "วันนี้หนังเข้าใหม่! ไปดูหนังกันไหม มีรอบหนึ่งทุ่มพอดี 🎬", "b": "ป๊อปคอร์นถังใหญ่ แบ่งกันกินนะ~ 🍿",
		"opt": "ไปดูหนังกับเอยและน้ำหนาว 🎬", "yes": "ไปกันเลย จองที่นั่งแถวกลางให้แล้ว~ 🎟"},
	"park": {"a": "เย็นนี้อากาศดีมาก ไปเดินเล่นสวนสาธารณะริมบึงกันไหม 🌳", "b": "มีรถไอติมด้วยนะ แล้วก็ไปให้อาหารปลากัน~ 🐟",
		"opt": "ไปเดินเล่นสวนสาธารณะกับเอยและน้ำหนาว 🌳", "yes": "เย้~ ไปเดินรับลมกัน ถ่ายรูปพระอาทิตย์ตกด้วย 📸"},
}

func _friends_arrive() -> void:
	var ev := G.force_event if G.force_event != "" else Fate.event(G.day, "eve")
	if Fate.foretold("eve"):
		G.add_mood(4)
		await _prophecy_hit("eve")
		dlg.close()
	if ev == "none":
		await _alone_evening()
		return
	lock()
	var outfit := "student" if place == "faculty" else "nurse"
	var la := Chars.aoey()
	var ln := Chars.namnao()
	la.outfit = outfit
	ln.outfit = outfit
	var p := player.global_position
	var a := npc(la, Vector3(9.0, 0, 0.2), "side", true)
	var n := npc(ln, Vector3(9.8, 0, 0.9), "side", true)
	a.collision_mask = 0
	n.collision_mask = 0
	friends = [a, n]
	a.walk_to(Vector3(p.x + 1.4, 0, p.z - 0.2))
	n.walk_to(Vector3(p.x + 2.2, 0, p.z + 0.5))
	player.face("side")
	var t := 0.0
	while (a.target != null or n.target != null) and t < 6.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	a.face("side", true)
	n.face("side", true)
	unlock()
	var me := G.cur_look()
	var e: Dictionary = EVENTS[ev]
	await dlg.say("เอย", "เย้~ เลิกแล้วว! เหนื่อยมั้ยแก 🙌", la, "happy")
	await dlg.say("น้ำหนาว", e.a, ln, "happy")
	await dlg.say("เอย", e.b, la, "happy")
	var c := await dlg.choose("ฉัน", "เย็นนี้ทำอะไรดีนะ...", [
		e.opt,
		"กลับห้องไปสั่ง Grab กินคนเดียว 🛵",
		"ไปเดินตลาดกังไนท์คนเดียว 🏮",
	], me)
	match c:
		0:
			await dlg.say("เอย", e.yes, la, "happy")
			dlg.close()
			_go_event(ev, true)
		1:
			await dlg.say("น้ำหนาว", "โอเค พักผ่อนเยอะ ๆ นะ ไว้คราวหน้าไปด้วยกัน!", ln, "happy")
			dlg.close()
			_go_event("grab", false)
		2:
			await dlg.say("เอย", "ตลาดกังไนท์! ฝากซื้อหมูปิ้งด้วยน้า 😆", la, "happy")
			dlg.close()
			_go_event("market", false)


## เพื่อนไม่ว่าง → ไลน์มาบอก แล้วเลือกเองว่าจะไปไหน
func _alone_evening() -> void:
	var me := G.cur_look()
	S.play("blip")
	var v := UI.vbox(8)
	var excuses := [
		["เอย", "วันนี้ต้องอ่านหนังสือสอบ Pharm พรุ่งนี้ 😭 ไม่ได้ไปไหนแล้วว"],
		["น้ำหนาว", "ขึ้นเวรดึกต่อเลยแก ไว้วันหลังน้า 🥲"],
		["เอย", "กลับบ้านต่างจังหวัดแป๊บนึง พรุ่งนี้เจอกัน~"],
		["น้ำหนาว", "ทำรายงานกลุ่มอยู่ ยังไม่เสร็จเลย 😵"],
	]
	excuses.shuffle()
	for x in excuses.slice(0, 2):
		v.add_child(UI.rich("[b]%s:[/b] %s" % x, 19))
	await popup("💬 ไลน์กลุ่ม “แก๊ง 3 สาวพยาบาล”", v, ["โอเค~"], 640)
	await dlg.say("ฉัน", "วันนี้เพื่อนไม่ว่างกันเลย ... งั้นไปไหนคนเดียวดีนะ", me)
	var c := await dlg.choose("ฉัน", "เย็นนี้ทำอะไรดีนะ...", [
		"กลับห้องไปสั่ง Grab 🛵",
		"ไปเดินตลาดกังไนท์คนเดียว 🏮",
		"ไปเดินเล่นสวนสาธารณะคนเดียว 🌳",
	], me)
	dlg.close()
	_go_event(["grab", "market", "park"][c], false)


func _go_event(ev: String, with_friends: bool) -> void:
	G.evening = ev
	G.flags["with_friends"] = with_friends
	match ev:
		"grill": G.goto("travel", {"to": "grill", "tod": "sunset", "next": "grill"})
		"movie": G.goto("travel", {"to": "cinema", "tod": "sunset", "next": "cinema"})
		"park": G.goto("travel", {"to": "park", "tod": "sunset", "next": "park", "args": {"friends": with_friends}})
		"grab": G.goto("travel", {"to": "home", "tod": "sunset", "next": "dorm", "args": {"mode": "night", "sub": "grab"}})
		_: G.goto("travel", {"to": "market", "tod": "sunset", "next": "market"})


func tick(delta: float) -> void:
	for f in friends:
		if is_instance_valid(f):
			if not f.follow_target(delta):
				f.step(Vector2.ZERO, delta)
