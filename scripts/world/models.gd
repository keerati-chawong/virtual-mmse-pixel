class_name Models
extends RefCounted
## โมเดล low-poly จาก Blender (assets/models/*.glb — สร้างด้วย tools/blender/make_props.py)

const DIR := "res://assets/models/"


## วางโมเดลในฉาก: parent = world ของ Diorama · rot = องศารอบแกนตั้ง
static func put(parent: Node3D, name: String, pos: Vector3, rot: float = 0.0, k: float = 1.0, shadow: bool = true) -> Node3D:
	var n: Node3D = load(DIR + name + ".glb").instantiate()
	n.position = pos
	n.rotation_degrees.y = rot
	n.scale = Vector3.ONE * k
	if not shadow:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


## ลูกแก้วเรืองแสง (ทรงกลมโปร่ง + แกนสว่าง) บนฐานทอง — คืน [root, แกนสว่าง]
static func crystal(parent: Node3D, pos: Vector3, k: float = 1.0) -> Array:
	var root := put(parent, "crystal_stand", pos, 0.0, k)
	var core: MeshInstance3D
	for i in 2:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.24 if i == 0 else 0.13
		s.height = s.radius * 2.0
		s.radial_segments = 24
		s.rings = 12
		mi.mesh = s
		var m := StandardMaterial3D.new()
		if i == 0:
			m.albedo_color = Color(0.72, 0.62, 1.0, 0.5)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.08
			m.metallic_specular = 0.9
			m.rim_enabled = true
			m.rim = 1.0
			m.emission_enabled = true
			m.emission = Color("8a6af0")
			m.emission_energy_multiplier = 0.45
		else:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color("f3dcff")
			core = mi
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.38
		root.add_child(mi)
	return [root, core]
