class_name Diorama
extends Control
## ฉาก 2.5D: โลก 3D ความละเอียดต่ำ (ขยายแบบ pixel) + ตัวละคร 2D + เดิน WASD + คลิกสิ่งของ
## ฉากลูก override build() เพื่อวางของ แล้วเรียก add_item() สำหรับของที่กดได้

const SHRINK := 2
const PICK_LAYER := 2
const FLOOR_LAYER := 4
const REACH := 1.25
const SURFACE := preload("res://assets/shaders/surface.gdshader")
const MODEL := preload("res://assets/shaders/model.gdshader")
const SPRITE := preload("res://assets/shaders/sprite.gdshader")

var container: SubViewportContainer
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var player: Walker
var overlay: Control       # ป้ายชื่อ/ข้อความไทย (ความละเอียดเต็ม)
var hud: Control
var dlg: Dialog
var items := {}
var hovered := ""
var near_id := ""
var hover_tag: PanelContainer
var hover_text: Label
var prompt: PanelContainer
var prompt_text: Label
var cam_offset := Vector3(0, 6.4, 10.6)
var cam_focus := Vector3.ZERO
var cam_clamp := Rect2(-1.2, -1.0, 2.4, 2.0)   # ขอบเขตจุดโฟกัสกล้อง (x, z)
var cam_y := 0.8
var busy := 0              # > 0 = ห้ามผู้เล่นขยับ (มีบทสนทนา/หน้าต่างเปิด)
var _pending := ""         # ของที่กำลังเดินไปหา
var signs := []            # ป้ายข้อความไทยที่ลอยตามจุดในโลก 3D
var post: ShaderMaterial
var fx: ShaderMaterial     # เงาตามซอก/ขอบ/เบลอ (อ่านความลึก)
var _mats := {}
static var _boxes := {}
static var _meshes := {}
var _life := []          # สิ่งที่ขยับเองให้ฉากมีชีวิต (ต้นไม้ไหว รถวิ่ง นก ไก่ คนเดินเล่น)
var _life_t := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # ให้คลิกผ่านไปถึง _unhandled_input (คลิกพื้น/สิ่งของ)
	container = SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.stretch_shrink = SHRINK
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = preload("res://scripts/world/post.gdshader")
	container.material = post
	add_child(container)
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.mesh_lod_threshold = 0.0   # โมเดลตัวเล็กอยู่แล้ว ไม่ต้องลดรายละเอียด
	vp.positional_shadow_atlas_size = 1024
	vp.handle_input_locally = false
	container.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)

	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b3352")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ccd6f5")
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # สีของ pixel art ออกมาตรงตามที่วาด (ปรับโทนต่อใน post.gdshader)
	env.glow_enabled = true
	env.glow_intensity = 0.04
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	we.environment = env
	world.add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = Color("ffeccb")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.7
	sun.directional_shadow_max_distance = 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(sun)

	cam = Camera3D.new()
	cam.fov = 29
	cam.current = true
	world.add_child(cam)
	_screen_fx()
	RenderingServer.global_shader_parameter_set("fx_cloud", 0.0)
	RenderingServer.global_shader_parameter_set("fx_wind", 1.0)

	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_build_tags()
	dlg = Dialog.new()
	add_child(dlg)

	build()
	if player:
		cam_focus = _clamp_focus(player.global_position)
	_place_cam(1.0)
	after_build()


## ---------- ให้ฉากลูก override ----------
func build() -> void:
	pass

func after_build() -> void:
	pass

func on_item(_id: String) -> void:
	pass


# ============================================================
# ตัวช่วยสร้างฉาก
# ============================================================
## แผ่นเต็มจอหน้ากล้อง: เงาตามซอก เส้นขอบ เบลอตามระยะ (assets/shaders/screen_fx.gdshader)
func _screen_fx() -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	fx = ShaderMaterial.new()
	fx.shader = preload("res://assets/shaders/screen_fx.gdshader")
	fx.set_shader_parameter("taps", 8 if Touch.active else 14)
	fx.render_priority = -100   # วาดก่อนควัน/แสง/ป้ายโปร่งใสอื่น ๆ
	mi.material_override = fx
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(mi)

## วัสดุแบบมี texture ปูตามพิกัดโลก · ground = พื้นกว้าง (ไล่สีเป็นหย่อม)
func mat(t: Texture2D, ppm: float = Tiles.PPM, tint: Color = Color.WHITE, ground: float = 0.0) -> ShaderMaterial:
	var key := "%d_%s_%s_%s" % [t.get_rid().get_id() if t else 0, ppm, tint.to_html(), ground]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("ground", ground)
	if t:
		m.set_shader_parameter("tex", t)
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("tex_scale", ppm / t.get_width())
	_mats[key] = m
	return m

## พื้นกว้างกลางแจ้ง (หญ้า ดิน ทางเท้า)
func gnd(t: Texture2D) -> ShaderMaterial:
	return mat(t, Tiles.PPM, Color.WHITE, 1.0)

## สีท้องฟ้า/พื้นหลัง — screen_fx ระบายเองตรงที่ไม่มีวัตถุ (สีพื้นหลังของ Environment ออกมาซีดกว่าที่ตั้งใน Compatibility)
func sky(c: Color) -> void:
	fx.set_shader_parameter("sky", c)
	fx.set_shader_parameter("use_sky", true)

## ชุดแสงของฉาก: day · evening · night · room · room_night
func light_rig(kind: String) -> void:
	var rigs := {
		"day": ["fff0d0", 0.66, Vector3(-50, -30, 0), "d6dcf0", 0.50, 1.0],
		"evening": ["ffb074", 0.82, Vector3(-24, 38, 0), "d3b4c8", 0.52, 0.6],
		"night": ["8296ee", 0.30, Vector3(-60, -20, 0), "8f9ae6", 0.50, 0.0],
		"room": ["ffeccb", 0.62, Vector3(-52, -28, 0), "e6dade", 0.50, 0.0],
		"room_night": ["8a9ad8", 0.16, Vector3(-52, -28, 0), "8f98d8", 0.42, 0.0],
	}
	var r: Array = rigs[kind]
	sun.light_color = Color(r[0])
	sun.light_energy = r[1]
	sun.rotation_degrees = r[2]
	env.ambient_light_color = Color(r[3])
	env.ambient_light_energy = r[4]
	RenderingServer.global_shader_parameter_set("fx_cloud", r[5])

## วัสดุสีเรียบ (มีเกรนบาง ๆ) · glow > 0 = เรืองแสงเอง
func flat(c: Color, glow: float = 0.0) -> ShaderMaterial:
	var key := "f_%s_%s" % [c.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("glow", glow)
	_mats[key] = m
	return m

## กล่องลบมุม (ขอบรับแสงเป็นเส้น) — แชร์ mesh ตามขนาด
static func bevel_box(sz: Vector3) -> ArrayMesh:
	if _boxes.has(sz):
		return _boxes[sz]
	var h := sz * 0.5
	var b := minf(0.035, minf(sz.x, minf(sz.y, sz.z)) * 0.22)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad_of := func(p: Array, n: Vector3, edge: float) -> void:
		st.set_normal(n)
		st.set_color(Color(edge, 0, 0))
		var o := [0, 1, 2, 0, 2, 3] if p.size() == 4 else [0, 1, 2]
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:   # Godot วางหน้าแบบตามเข็ม
			o.reverse()
		for i in o:
			st.add_vertex(p[i])
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]
		var v: Vector3 = ax[(i + 2) % 3]
		var hu := h.dot(u)
		var hv := h.dot(v)
		var hi := h.dot(ax[i])
		for s in [-1.0, 1.0]:
			var c: Vector3 = ax[i] * hi * s
			quad_of.call([c - u * (hu - b) - v * (hv - b), c + u * (hu - b) - v * (hv - b), c + u * (hu - b) + v * (hv - b), c - u * (hu - b) + v * (hv - b)], ax[i] * s, 0.0)
		# ขอบ 4 เส้นที่ขนานกับแกน i
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var a0: Vector3 = u * su * hu + v * sv * (hv - b)
				var a1: Vector3 = u * su * (hu - b) + v * sv * hv
				var e: Vector3 = ax[i] * (hi - b)
				quad_of.call([a0 - e, a0 + e, a1 + e, a1 - e], (u * su + v * sv).normalized(), 1.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz_ in [-1.0, 1.0]:
				var k := Vector3(sx, sy, sz_)
				var o := h - Vector3.ONE * b
				quad_of.call([Vector3(h.x, o.y, o.z) * k, Vector3(o.x, h.y, o.z) * k, Vector3(o.x, o.y, h.z) * k], k.normalized(), 1.0)
	var m := st.commit()
	_boxes[sz] = m
	return m

## กล่อง (ผนัง พื้น เฟอร์นิเจอร์) — solid = ชนได้
func box(sz: Vector3, pos: Vector3, m: Material, solid: bool = true, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bevel_box(sz)
	mi.material_override = m
	mi.position = pos
	(parent if parent else world).add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

## แผ่นภาพแปะ (ปฏิทิน หน้าต่าง ประตู) — ขนาดตามพิกเซลของภาพ ÷ ppm
func quad(t: Texture2D, pos: Vector3, rot_y: float = 0.0, ppm: float = 32.0, unshaded: bool = false, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(t.get_width(), t.get_height()) / ppm
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 1.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees.y = rot_y
	(parent if parent else world).add_child(mi)
	return mi

## แผ่นปูพื้น (พรม เงา) วางราบ
func decal(t: Texture2D, pos: Vector3, ppm: float = 32.0, rot: float = 0.0) -> MeshInstance3D:
	var mi := quad(t, pos, 0.0, ppm)
	mi.rotation_degrees = Vector3(-90, rot, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## แผ่นฉากแบบไดโอรามา: ผิวบน + ขอบดินด้านข้าง (หนา thick)
func island(sz: Vector2, center: Vector3, top: Material, thick: float = 0.6, side: Material = null) -> void:
	box(Vector3(sz.x, thick, sz.y), Vector3(center.x, -thick * 0.5 - 0.03, center.z), side if side else mat(Tex.soil()), false)
	box(Vector3(sz.x, 0.06, sz.y), Vector3(center.x, -0.03, center.z), top, false)

## หลังคาจั่ว (สันหลังคาตามแกน X) — w = ยาวตาม X, d = ลึกตาม Z, h = สูงจากชายคาถึงสัน
func gable(pos: Vector3, w: float, d: float, h: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(d, h, w)
	mi.mesh = pm
	mi.material_override = m
	mi.rotation_degrees.y = 90
	mi.position = pos + Vector3(0, h * 0.5, 0)
	world.add_child(mi)
	return mi

## ป้ายจริงในฉาก: แผ่นป้าย (กล่อง) + ตัวหนังสือวางตรงกลางแผ่น
func board(text: String, pos: Vector3, sz: Vector2, face: Color, text_size: int = 16, posts: float = 0.0, frame_c: Color = Color("5a4030")) -> PanelContainer:
	box(Vector3(sz.x + 0.1, sz.y + 0.1, 0.08), pos + Vector3(0, 0, -0.01), flat(frame_c), false)
	box(Vector3(sz.x, sz.y, 0.1), pos, flat(face), false)
	if posts > 0.0:
		for px in [-sz.x * 0.42, sz.x * 0.42]:
			box(Vector3(0.1, posts, 0.1), Vector3(pos.x + px, posts * 0.5, pos.z - 0.06), flat(frame_c), false)
	var l := add_sign(text, pos + Vector3(0, 0, 0.06), text_size, Color.WHITE if face.get_luminance() < 0.6 else UI.PAPER_INK, "")
	l.set_meta("mid", true)   # ตัวหนังสืออยู่กลางแผ่นป้าย
	if face.get_luminance() >= 0.6:
		(l.get_child(0) as Label).add_theme_constant_override("outline_size", 0)
	return l

## โมเดลจาก Blender (assets/models/<ชื่อ>.glb ปั้นด้วย tools/blender/build_models.py) — ฐานอยู่ที่ pos
## o = {rot, scale (float/Vector3), paint, paint2, tint, glow, solid (ขนาดกล่องชน), shadow, parent}
func mdl(id: String, pos: Vector3, o: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = model_mesh(id)
	mi.material_override = _model_mat(o)
	mi.position = pos
	mi.rotation_degrees.y = o.get("rot", 0.0)
	var sc = o.get("scale", 1.0)
	mi.scale = sc if sc is Vector3 else Vector3.ONE * float(sc)
	if not o.get("shadow", true):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(o.get("parent", world) as Node3D).add_child(mi)
	if o.has("solid"):
		var sz: Vector3 = o.solid
		block(sz, pos + Vector3(0, sz.y * 0.5, 0))
	return mi

static func model_mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var n: Node = load("res://assets/models/%s.glb" % id).instantiate()
		var found := n.find_children("*", "MeshInstance3D", true, false)
		_meshes[id] = (found[0] if found.size() else n).mesh
		n.free()
	return _meshes[id]

func _model_mat(o: Dictionary) -> ShaderMaterial:
	var key := "m_%s_%s_%s_%s_%s" % [o.get("lit", 0.0), o.get("paint", Color.WHITE), o.get("paint2", Color.WHITE), o.get("tint", Color.WHITE), o.get("glow", 0.0)]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = MODEL
		for k in ["paint", "paint2", "tint"]:
			m.set_shader_parameter(k, o.get(k, Color.WHITE))
		m.set_shader_parameter("glow", o.get("glow", 0.0))
		m.set_shader_parameter("detail", Tex.detail())
		m.set_shader_parameter("lit", o.get("lit", 0.0))
		_mats[key] = m
	return _mats[key]

## เปิด/ปิดไฟของโมเดล (โคมไฟ เสาไฟ)
func set_glow(mi: MeshInstance3D, glow: float) -> void:
	var m := (mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("glow", glow)
	mi.material_override = m

## วางโมเดลเดียวกันหลายตัวในครั้งเดียว (หน้าต่างตึก หญ้า ต้นข้าว) — xs = Array[Transform3D]
func mdl_many(id: String, xs: Array, o: Dictionary = {}) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = model_mesh(id)
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _model_mat(o)
	if not o.get("shadow", true):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	return mi

## โปรยของเล็ก ๆ (หญ้า หิน) ในกรอบ x,z — skip = Array[Rect2] ที่ห้ามวาง
func scatter(id: String, n: int, area: Rect2, seed_: int = 1, smin: float = 0.8, smax: float = 1.3, o: Dictionary = {}, skip: Array = []) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var xs := []
	for i in n:
		var p := Vector2(r.randf_range(area.position.x, area.end.x), r.randf_range(area.position.y, area.end.y))
		if skip.any(func(k): return k.has_point(p)):
			continue
		xs.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(smin, smax)), Vector3(p.x, o.get("y", 0.0), p.y)))
	mdl_many(id, xs, o)

## ตึก: ผนัง + หน้าต่างจริงเรียงเป็นชั้น + บัวระหว่างชั้น + ขอบดาดฟ้า
func facade(pos: Vector3, sz: Vector3, wall: Color, trim: Color, o: Dictionary = {}) -> void:
	box(sz, pos + Vector3(0, sz.y * 0.5, 0), mat(Tex.plaster(wall)), o.get("solid", false))
	var floor_h: float = o.get("floor_h", 1.55)
	var y0: float = o.get("y0", 0.95)
	var step: float = o.get("step", 1.5)
	var nx := int((sz.x - 0.5) / step)
	var ny := int((sz.y - y0 - 0.2) / floor_h) + 1
	var plain := []
	var ac := []
	var skip: Array = o.get("skip", [])     # ช่วง x (Vector2) ที่ชั้นล่างไม่มีหน้าต่าง (หลังทางเข้า)
	var front := pos.z + sz.z * 0.5
	for j in ny:
		var y := y0 + j * floor_h
		if y + 0.5 > sz.y:
			continue
		for i in nx:
			var x := pos.x + (i - (nx - 1) * 0.5) * step
			if skip.any(func(k): return x > k.x and x < k.y and y < k.z):
				continue
			var t := Transform3D(Basis.IDENTITY, Vector3(x, pos.y + y, front + 0.01))
			if j > 0 and (i * 7 + j * 5 + int(absf(pos.x))) % 6 == 0:
				ac.append(t)
			else:
				plain.append(t)
		# หน้าต่างด้านข้างตึก (เห็นตอนกล้องเลื่อน)
		for k in int((sz.z - 0.3) / step):
			for s in [-1.0, 1.0]:
				plain.append(Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(pos.x + s * (sz.x * 0.5 + 0.01), pos.y + y, pos.z + (k - (int((sz.z - 0.3) / step) - 1) * 0.5) * step)))
		if j > 0:
			box(Vector3(sz.x + 0.08, 0.07, sz.z + 0.08), Vector3(pos.x, pos.y + y - 0.72, pos.z), flat(wall.lightened(0.35)), false)
	var w := {"paint": wall.darkened(0.25), "lit": o.get("lit", 0.0)}
	if plain.size():
		mdl_many("window", plain, w)
	if ac.size():
		mdl_many("window_ac", ac, w)
	box(Vector3(sz.x + 0.24, 0.32, sz.z + 0.24), pos + Vector3(0, sz.y + 0.1, 0), flat(trim), false)
	box(Vector3(sz.x + 0.1, 0.4, 0.06), Vector3(pos.x, pos.y + 0.2, front + 0.03), flat(wall.darkened(0.16)), false)

## สไปรต์ตั้งตรง (ต้นไม้ โคมไฟ หมอน) — ฐานอยู่ที่ pos
func prop(t: Texture2D, pos: Vector3, px: float = 0.03, billboard: bool = false) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = t
	s.pixel_size = px
	s.offset = Vector2(0, t.get_height() * 0.5)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.double_sided = true
	if billboard:
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.position = pos
	world.add_child(s)
	_finish_prop.call_deferred(s)
	return s

## ใส่ shader ของสไปรต์ หลังฉากลูกตั้งค่าเสร็จ (ข้ามตัวที่ไม่รับแสงหรือหันตามกล้อง)
func _finish_prop(s: Sprite3D) -> void:
	if is_instance_valid(s) and s.shaded and s.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
		lit_sprite(s)

static func lit_sprite(s: Sprite3D, round_k: float = 0.55) -> void:
	var m := ShaderMaterial.new()
	m.shader = SPRITE
	m.set_shader_parameter("round_k", round_k)
	m.set_shader_parameter("world_px", s.pixel_size)
	var sync := func():
		if s.texture:
			m.set_shader_parameter("tex", s.texture)
			m.set_shader_parameter("px_size", s.texture.get_size())
	sync.call()
	s.texture_changed.connect(sync)
	s.material_override = m

func omni(pos: Vector3, c: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	world.add_child(l)
	return l

## ลำแสงปลอม (god ray) — แผ่นโปร่งแสงแบบ additive
func light_shaft(pos: Vector3, sz: Vector2, rot: Vector3, c: Color = Color(1, 0.95, 0.8, 0.025)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = Tex.shaft()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation_degrees = rot
	world.add_child(mi)
	return mi

## ฝุ่นลอยในแสง
func dust(center: Vector3, ext: Vector3, amount: int = 24, c: Color = Color(1, 0.97, 0.85, 0.7)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3(0.2, 1, 0)
	p.spread = 60
	p.gravity = Vector3(0, 0.02, 0)
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.08
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.position = center
	world.add_child(p)
	return p

func spawn_player(pos: Vector3, look: Dictionary) -> Walker:
	player = Walker.new(look)
	world.add_child(player)
	player.global_position = pos
	return player

func npc(look: Dictionary, pos: Vector3, d: String = "down", left: bool = false) -> Walker:
	var w := Walker.new(look)
	world.add_child(w)
	w.global_position = pos
	w.collision_layer = 1   # ผู้เล่นเดินชน NPC ได้
	w.face(d, left)
	return w

## ป้ายข้อความไทยลอยในฉาก (ผูกกับจุด 3D)
func add_sign(text: String, pos: Vector3, size: int = 16, color: Color = Color.WHITE, bg: String = "wood") -> PanelContainer:
	var p := UI.frame(bg, 8) if bg != "" else PanelContainer.new()
	if bg == "":
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var l := UI.label(text, size, color, true)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("pos", pos)
	overlay.add_child(p)
	signs.append(p)
	return p


# ============================================================
# ของที่คลิก/กดได้
# ============================================================
## aabb = กล่องสำหรับคลิก · stand = จุดยืนหน้าของ · quest = แสดงเครื่องหมาย "!"
func add_item(id: String, label: String, aabb: AABB, stand: Vector3, quest: bool = false) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = PICK_LAYER
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = aabb.size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = aabb.get_center()
	sb.set_meta("id", id)
	world.add_child(sb)
	var mk := Sprite3D.new()
	mk.texture = Tex.marker(false)
	mk.pixel_size = 0.03
	mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mk.shaded = false
	mk.no_depth_test = true
	mk.render_priority = 10
	mk.position = Vector3(aabb.get_center().x, aabb.end.y + 0.28, aabb.get_center().z)
	world.add_child(mk)
	var tw := mk.create_tween().set_loops()
	tw.tween_property(mk, "position:y", mk.position.y + 0.08, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mk, "position:y", mk.position.y, 0.5).set_trans(Tween.TRANS_SINE)
	items[id] = {"label": label, "body": sb, "aabb": aabb, "stand": stand, "marker": mk, "quest": quest, "on": true}
	_refresh_marker(id)

func set_quest(id: String, q: bool) -> void:
	if items.has(id):
		items[id].quest = q
		_refresh_marker(id)

func set_item_label(id: String, label: String) -> void:
	if items.has(id):
		items[id].label = label

func enable_item(id: String, on: bool) -> void:
	if items.has(id):
		items[id].on = on
		items[id].body.collision_layer = PICK_LAYER if on else 0
		_refresh_marker(id)

func _refresh_marker(id: String) -> void:
	var it: Dictionary = items[id]
	var mk: Sprite3D = it.marker
	mk.visible = it.on
	mk.texture = Tex.marker(it.quest)
	mk.pixel_size = 0.034 if it.quest else 0.022
	mk.modulate.a = 1.0 if it.quest else 0.75


func _build_tags() -> void:
	hover_tag = UI.frame("dialog", 8)
	hover_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_text = UI.label("", 16, UI.INK, true)
	hover_tag.add_child(hover_text)
	hover_tag.visible = false
	overlay.add_child(hover_tag)
	prompt = UI.frame("btn", 8)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_text = UI.label("", 16, Color.WHITE, true)
	prompt_text.add_theme_constant_override("outline_size", 4)
	prompt_text.add_theme_color_override("font_outline_color", UI.INK)
	prompt.add_child(prompt_text)
	prompt.visible = false
	overlay.add_child(prompt)


# ============================================================
# อินพุต
# ============================================================
func can_move() -> bool:
	return busy <= 0 and not dlg.visible and player != null and is_visible_in_tree()

## at = จุดบนจอ (หน่วย UI)
func _ray(mask: int, at: Vector2) -> Dictionary:
	var mp := at / SHRINK
	var from := cam.project_ray_origin(mp)
	var to := from + cam.project_ray_normal(mp) * 60.0
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	q.collide_with_areas = false
	return world.get_world_3d().direct_space_state.intersect_ray(q)

func _unhandled_input(e: InputEvent) -> void:
	if not can_move():
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap_at(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER] \
			and Time.get_ticks_msec() - dlg.closed_ms > 350:
		if near_id != "":
			use_near()
			get_viewport().set_input_as_handled()


## คลิก/แตะที่จุดบนจอ: โดนสิ่งของ = เดินไปใช้ · โดนพื้น = เดินไป
func tap_at(at: Vector2) -> void:
	if Time.get_ticks_msec() - dlg.closed_ms < 250:   # แตะข้ามบทพูดรัว ๆ แล้วเลยมาโดนฉาก
		return
	var id := _item_at(at)
	if id != "":
		_go_item(id)
		return
	var fl := _ray(1 << (FLOOR_LAYER - 1), at)
	if fl:
		_pending = ""
		player.walk_to(fl.position)
		_click_fx(fl.position)


## นิ้วใหญ่กว่าเมาส์ → ถ้าแตะไม่โดนตรง ๆ ให้หาของรอบ ๆ จุดที่แตะด้วย
func _item_at(at: Vector2) -> String:
	var spots := [Vector2.ZERO]
	if Touch.active:
		for r in [10.0, 20.0]:
			for i in 8:
				spots.append(Vector2.from_angle(TAU * i / 8.0) * Touch.css(r))
	for s in spots:
		var hit := _ray(1 << (PICK_LAYER - 1), at + s)
		if hit and hit.collider.has_meta("id"):
			return hit.collider.get_meta("id")
	return ""


## ใช้ของที่อยู่ใกล้ตัว (ปุ่ม E / ปุ่ม "ใช้" บนจอสัมผัส)
func use_near() -> void:
	if can_move() and near_id != "":
		_use(near_id)


func _go_item(id: String) -> void:
	var it: Dictionary = items[id]
	if _dist_to(id) <= REACH:
		_use(id)
		return
	_pending = id
	player.walk_to(it.stand)


func _dist_to(id: String) -> float:
	var it: Dictionary = items[id]
	var a: AABB = it.aabb
	var p := player.global_position
	var cx := clampf(p.x, a.position.x, a.end.x)
	var cz := clampf(p.z, a.position.z, a.end.z)
	var d1 := Vector2(p.x - cx, p.z - cz).length()
	var st: Vector3 = it.stand
	return minf(d1, Vector2(p.x - st.x, p.z - st.z).length() + 0.3)


func _use(id: String) -> void:
	if not items.has(id) or not items[id].on:
		return
	_pending = ""
	player.cancel_walk()
	var a: AABB = items[id].aabb
	player.face_point(a.get_center())
	hover_tag.visible = false
	prompt.visible = false
	S.play("open")
	on_item(id)


func _on_arrived(ok: bool) -> void:
	if _pending == "":
		return
	var id := _pending
	_pending = ""
	if ok or _dist_to(id) <= REACH + 0.6:
		_use(id)
	else:
		G.say("ทางติดอยู่ ลองเดินเข้าไปใกล้ ๆ ด้วย %s นะ" % Touch.t("WASD", "จอย"))


func _click_fx(p: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = Tex.click_ring()
	s.pixel_size = 0.03
	s.rotation_degrees.x = -90
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.position = Vector3(p.x, 0.02, p.z)
	world.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 1.6, 0.35)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.35)
	tw.tween_callback(s.queue_free)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if not player.arrived.is_connected(_on_arrived):
		player.arrived.connect(_on_arrived)
	if can_move():
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if v.length() > 0.1:
			if player.target != null:
				_pending = ""
				player.cancel_walk()
			player.step(v, delta)
		elif not player.follow_target(delta):
			player.step(Vector2.ZERO, delta)
	else:
		if player.target != null and not dlg.visible and busy <= 0:
			player.follow_target(delta)
		else:
			player.step(Vector2.ZERO, delta)
	_life_physics(delta)
	tick(delta)


## ให้ฉากลูกใช้ต่อ (เช่น ขยับ NPC)
func tick(_delta: float) -> void:
	pass


func _clamp_focus(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, cam_clamp.position.x, cam_clamp.end.x), cam_y, clampf(p.z, cam_clamp.position.y, cam_clamp.end.y))

func _place_cam(k: float) -> void:
	cam_focus = cam_focus.lerp(_clamp_focus(player.global_position if player else Vector3.ZERO), k)
	cam.position = cam_focus + cam_offset
	cam.look_at(cam_focus, Vector3.UP)


func _process(delta: float) -> void:
	if player:
		_place_cam(clampf(delta * 3.0, 0, 1))
	_life_process(delta)
	_update_tags()


func world_to_screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * SHRINK

func _update_tags() -> void:
	for s in signs:
		if is_instance_valid(s):
			var sp := world_to_screen(s.get_meta("pos"))
			s.reset_size()
			s.position = (sp - Vector2(s.size.x * 0.5, s.size.y * (0.5 if s.has_meta("mid") else 1.0))).round()
			s.visible = not cam.is_position_behind(s.get_meta("pos"))
	if player == null:
		return
	# ของที่เมาส์ชี้
	var hid := ""
	if not Touch.active and can_move() and get_global_rect().has_point(get_global_mouse_position()):
		var hit := _ray(1 << (PICK_LAYER - 1), container.get_local_mouse_position())
		if hit and hit.collider.has_meta("id"):
			hid = hit.collider.get_meta("id")
	if hid != hovered:
		hovered = hid
		if hid != "":
			S.play("hover")
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hid != "" else Control.CURSOR_ARROW
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hid != "" else Input.CURSOR_ARROW)
	hover_tag.visible = hid != ""
	if hid != "":
		hover_text.text = items[hid].label
		hover_tag.reset_size()
		hover_tag.position = get_local_mouse_position() + Vector2(18, 14)
	# ของที่อยู่ใกล้ตัว → ป้าย "E"
	var best := ""
	var bd := REACH
	if can_move():
		for id in items:
			if not items[id].on:
				continue
			var d := _dist_to(id)
			if d < bd:
				bd = d
				best = id
	near_id = best
	prompt.visible = best != "" and best != hid
	if prompt.visible:
		var a: AABB = items[best].aabb
		prompt_text.text = Touch.t("E  ", "") + items[best].label
		prompt.reset_size()
		var sp := world_to_screen(Vector3(a.get_center().x, a.end.y + 0.55, a.get_center().z))
		prompt.position = sp - Vector2(prompt.size.x * 0.5, prompt.size.y)
	for id in items:
		var mk: Sprite3D = items[id].marker
		var hot: bool = id == hid or id == best or id == _pending
		mk.modulate = Color(1, 1, 1, 1) if hot or items[id].quest else Color(1, 1, 1, 0.7)
		mk.scale = Vector3.ONE * (1.35 if hot else 1.0)


## เปิดหน้าต่าง/บทสนทนา (กันผู้เล่นเดิน)
func lock() -> void:
	busy += 1
	if player:
		player.cancel_walk()

func unlock() -> void:
	busy = maxi(0, busy - 1)

func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ============================================================
# หน้าต่างป๊อปอัป (await ได้) — คืนค่าลำดับปุ่มที่กด
# ============================================================
signal _pop_closed(i: int)
var pop_depth := 0   # จำนวนป๊อปอัปที่เปิดอยู่ (ให้ tools/ เล่นอัตโนมัติรู้)

func popup(title: String, body: Control, buttons: Array = ["ปิด"], width: float = 720) -> int:
	lock()
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.55)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.modal(back)
	add_child(back)
	var cc := FitCenter.new()
	back.add_child(cc)
	var p := UI.frame("panel", 22)
	p.custom_minimum_size.x = width
	cc.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	if title != "":
		v.add_child(UI.heading(title, 26))
	v.add_child(body)
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	for i in buttons.size():
		row.add_child(UI.btn(buttons[i], func(): _pop_closed.emit(i), "primary" if i == buttons.size() - 1 else "", 18))
	cc.pop = 0.92
	cc.create_tween().tween_property(cc, "pop", 1.0, 0.14).set_trans(Tween.TRANS_BACK)
	S.play("open")
	pop_depth += 1
	var r: int = await _pop_closed
	pop_depth -= 1
	back.queue_free()
	unlock()
	return r


## พื้นสำหรับคลิกเดิน (ไม่ชนผู้เล่น)
func walk_floor(sz: Vector2, center: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1 << (FLOOR_LAYER - 1)
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(sz.x, 0.1, sz.y)
	cs.shape = sh
	sb.add_child(cs)
	sb.position = center - Vector3(0, 0.05, 0)
	world.add_child(sb)

## กำแพงล่องหน (กันเดินออกนอกฉาก)
func block(sz: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	world.add_child(sb)

## หัวใจลอยขึ้น (กอดหมอน กินอร่อย)
func hearts(at: Vector3, n: int = 5) -> void:
	for i in n:
		var s := Sprite3D.new()
		s.texture = Tex.heart()
		s.pixel_size = 0.03
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.no_depth_test = true
		s.position = at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.1, 0.1))
		world.add_child(s)
		var tw := s.create_tween()
		tw.tween_interval(i * 0.12)
		tw.tween_property(s, "position:y", s.position.y + 0.9, 1.1).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 1.1).set_delay(0.4)
		tw.tween_callback(s.queue_free)


# ============================================================
# ความมีชีวิตของฉาก
# ============================================================
## ต้นไม้/ผ้า/ป้ายไหวตามลม (หมุนรอบโคนเล็กน้อย)
func sway(n: Node3D, amp_deg: float = 1.5, speed: float = 1.0) -> void:
	_life.append({"k": "sway", "n": n, "a": amp_deg, "s": speed, "ph": randf() * TAU, "r0": n.rotation_degrees.z})

## โคมแกว่ง / ไฟกะพริบ
func flicker(l: OmniLight3D, amount: float = 0.15, speed: float = 7.0) -> void:
	_life.append({"k": "flicker", "n": l, "e0": l.light_energy, "a": amount, "s": speed, "ph": randf() * TAU})

## ของที่เคลื่อนที่วนไปเรื่อย ๆ (รถ เมฆ นก) — ออกขอบ x1 แล้ววนกลับ x0
func drift(n: Node3D, vel: Vector3, x0: float, x1: float, frames: Array = [], bob: float = 0.0) -> void:
	_life.append({"k": "drift", "n": n, "v": vel, "x0": x0, "x1": x1, "f": frames, "bob": bob, "y0": n.position.y, "ph": randf() * TAU})

## ไก่/นกพิราบ: เดินจิกหากินรอบ ๆ จุดเดิม
func peck(s: Sprite3D, radius: float = 0.9) -> void:
	_life.append({"k": "peck", "n": s, "home": s.position, "r": radius, "to": s.position, "w": randf_range(0.2, 2.0)})

## คนเดินไปมาตามจุด (ไม่ชนผู้เล่น ไม่มีเสียงเท้า)
func wander(look: Dictionary, pts: Array, speed_k: float = 0.5, pause: Vector2 = Vector2(0.6, 2.4)) -> Walker:
	var w := npc(look, pts[0], "side")
	w.collision_layer = 0
	w.collision_mask = 0
	w.quiet = true
	w.speed_k = speed_k
	_life.append({"k": "wander", "n": w, "pts": pts, "i": 0, "w": randf_range(0.0, pause.y), "p": pause})
	return w

## ควัน/ไอร้อนลอยขึ้น
func smoke(pos: Vector3, amount: int = 10, c: Color = Color(0.92, 0.92, 0.95, 0.35), size: float = 0.22, rise: float = 0.45) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 12
	p.gravity = Vector3(0.05, 0, 0)
	p.initial_velocity_min = rise * 0.7
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(c.r, c.g, c.b, c.a))
	grad.set_color(1, Color(c.r, c.g, c.b, 0.0))
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Tex.puff()
	q.material = m
	p.mesh = q
	p.position = pos
	world.add_child(p)
	return p

## ใบไม้ปลิวร่วง
func leaves(center: Vector3, ext: Vector3, amount: int = 8, c: Color = Color("7bbf5a")) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3(1, -0.4, 0.2)
	p.spread = 30
	p.gravity = Vector3(0.1, -0.25, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.45
	p.angular_velocity_min = -120
	p.angular_velocity_max = 120
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.position = center
	world.add_child(p)
	return p

## ฉากหลังไกล (ภาพแบน ไม่รับแสง) — ใช้ปิดขอบแมพ
func backdrop(t: Texture2D, pos: Vector3, ppm: float, tint: Color = Color.WHITE) -> MeshInstance3D:
	var mi := quad(t, pos, 0.0, ppm, true)
	mi.position.y = pos.y + t.get_height() / ppm * 0.5
	var m: StandardMaterial3D = mi.material_override
	if m:
		m.albedo_color = tint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _life_process(delta: float) -> void:
	_life_t += delta
	for e in _life:
		var n = e.n
		if not is_instance_valid(n):
			continue
		match e.k:
			"sway":
				n.rotation_degrees.z = e.r0 + sin(_life_t * e.s * 1.7 + e.ph) * e.a + sin(_life_t * e.s * 3.1 + e.ph * 2.0) * e.a * 0.3
			"flicker":
				n.light_energy = e.e0 * (1.0 + sin(_life_t * e.s + e.ph) * e.a * 0.6 + sin(_life_t * e.s * 2.3 + e.ph) * e.a * 0.4)
			"drift":
				n.position += e.v * delta
				if e.v.x > 0 and n.position.x > e.x1:
					n.position.x = e.x0
				elif e.v.x < 0 and n.position.x < e.x0:
					n.position.x = e.x1
				if e.bob > 0.0:
					n.position.y = e.y0 + sin(_life_t * 9.0 + e.ph) * e.bob
				if e.f.size() > 1 and n is Sprite3D:
					n.texture = e.f[int(_life_t * 6.0 + e.ph) % e.f.size()]
			"peck":
				var to: Vector3 = e.to
				var d: Vector3 = to - n.position
				if d.length() > 0.03:
					n.position += d.normalized() * minf(d.length(), 0.6 * delta)
					n.flip_h = d.x < 0
					n.position.y = e.home.y + absf(sin(_life_t * 14.0)) * 0.03
				else:
					e.w -= delta
					n.rotation_degrees.z = (-12.0 if not n.flip_h else 12.0) * maxf(0.0, sin(_life_t * 10.0))
					if e.w <= 0.0:
						n.rotation_degrees.z = 0.0
						e.w = randf_range(0.8, 3.0)
						var a := randf() * TAU
						e.to = e.home + Vector3(cos(a), 0, sin(a) * 0.5) * randf_range(0.2, e.r)


func _life_physics(delta: float) -> void:
	for e in _life:
		if e.k != "wander" or not is_instance_valid(e.n):
			continue
		var w: Walker = e.n
		if w.target != null:
			w.follow_target(delta)
			continue
		e.w -= delta
		w.step(Vector2.ZERO, delta)
		if e.w <= 0.0:
			e.i = (e.i + 1) % e.pts.size()
			w.walk_to(e.pts[e.i])
			e.w = randf_range(e.p.x, e.p.y)
