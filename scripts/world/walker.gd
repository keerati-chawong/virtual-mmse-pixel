class_name Walker
extends CharacterBody3D
## ตัวละคร 2D (Sprite3D) เดินในฉาก 3D — ใช้ทั้งผู้เล่นและ NPC

const PX := 0.042            # ขนาด 1 พิกเซลของสไปรต์ (เมตร) → สูงราว 1.6 ม.
const SPEED := 2.7

var look: Dictionary = {}
var dir := "down"
var flip := false
var sprite: Sprite3D
var shadow: MeshInstance3D
var _anim_t := 0.0
var _frame := 0
var moving := false
var bob := 0.0
## เดินไปยังจุดหมาย (คลิกเมาส์ / สคริปต์ NPC)
var target = null
var _stuck_t := 0.0
var _last_dist := 0.0
var speed_k := 1.0          # NPC เดินเล่นช้ากว่าผู้เล่น
var quiet := false          # ไม่เล่นเสียงเท้า (NPC ประกอบฉาก)
signal arrived(ok: bool)


func _init(l: Dictionary = {}) -> void:
	look = l


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.22
	cap.height = 1.2
	col.shape = cap
	col.position.y = 0.6
	add_child(col)
	sprite = Sprite3D.new()
	sprite.pixel_size = PX
	sprite.centered = true
	sprite.offset = Vector2(0, Chars.H * 0.5)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.double_sided = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sprite)
	Diorama.lit_sprite(sprite, 0.35)
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.3)
	shadow.mesh = q
	shadow.rotation_degrees.x = -90
	shadow.position.y = 0.012
	var m := StandardMaterial3D.new()
	m.albedo_texture = Tex.blob()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.1, 0.08, 0.15, 0.45)
	shadow.material_override = m
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	refresh()


func set_look(l: Dictionary) -> void:
	look = l
	refresh()


func face(d: String, left: bool = false) -> void:
	dir = d
	flip = left
	refresh()


func face_point(p: Vector3) -> void:
	var v := p - global_position
	if absf(v.x) > absf(v.z):
		face("side", v.x < 0)
	else:
		face("down" if v.z > 0 else "up")


func refresh() -> void:
	if sprite == null:
		return
	var f := 0
	if moving:
		f = [1, 0, 2, 0][_frame % 4]
	sprite.texture = Chars.frame(look, dir, f)
	sprite.flip_h = flip
	sprite.position.y = bob


## เดินด้วยเวกเตอร์ทิศ (x,z) — คืนค่าว่าขยับจริงไหม
func step(v: Vector2, delta: float) -> void:
	if v.length() > 0.01:
		v = v.normalized()
		if absf(v.x) > absf(v.y) * 1.1:
			dir = "side"
			flip = v.x < 0
		else:
			dir = "down" if v.y > 0 else "up"
		velocity = Vector3(v.x, 0, v.y) * SPEED * speed_k
		moving = true
	else:
		velocity = Vector3.ZERO
		moving = false
	move_and_slide()
	_anim(delta)


func _anim(delta: float) -> void:
	if moving:
		_anim_t += delta
		if _anim_t > 0.13 / maxf(speed_k, 0.4):
			_anim_t = 0.0
			_frame += 1
			if _frame % 2 == 1 and not quiet:
				S.play("step", randf_range(0.9, 1.1))
	else:
		_frame = 0
	bob = 0.0
	refresh()


func walk_to(p: Vector3) -> void:
	target = Vector3(p.x, 0, p.z)
	_stuck_t = 0.0
	_last_dist = 999.0


func cancel_walk(ok: bool = false) -> void:
	if target != null:
		target = null
		arrived.emit(ok)


## เรียกทุกเฟรมฟิสิกส์ — เดินไปยัง target ถ้ามี
func follow_target(delta: float) -> bool:
	if target == null:
		return false
	var to: Vector3 = target - Vector3(global_position.x, 0, global_position.z)
	var d := to.length()
	if d < 0.1:
		step(Vector2.ZERO, delta)
		target = null
		arrived.emit(true)
		return true
	step(Vector2(to.x, to.z), delta)
	if d > _last_dist - 0.005:
		_stuck_t += delta
		if _stuck_t > 0.45:
			step(Vector2.ZERO, delta)
			target = null
			arrived.emit(false)
	else:
		_stuck_t = 0.0
	_last_dist = d
	return true
