extends Diorama
## โชว์โมเดลใน assets/models ทีละหน้า (ใช้ตรวจงานหลังปั้นใหม่)

const PER := 15
var page := 0


func build() -> void:
	env.background_color = Color("a8c4dc")
	box(Vector3(40, 0.3, 30), Vector3(0, -0.15, 0), mat(Tex.concrete(Color("c9c4b8")), 32, Color.WHITE, 0.4), false)
	cam_offset = Vector3(0, 8.5, 15.0)
	cam_y = 0.6
	var ids := []
	for f in ResourceLoader.list_directory("res://assets/models"):
		if f.ends_with(".glb"):
			ids.append(f.get_basename())
	ids.sort()
	ids = ids.slice(page * PER, (page + 1) * PER)
	for i in ids.size():
		var m := model_mesh(ids[i])
		var a := m.get_aabb()
		var k := minf(1.0, 2.0 / maxf(a.size.x, a.size.y))
		var p := Vector3((i % 5 - 2) * 2.4, 0, (i / 5 - 1) * 3.0)
		mdl(ids[i], p + Vector3(0, -minf(a.position.y, 0.0) * k, 0), {"scale": k, "rot": 25.0, "paint": Color("e0574f"), "paint2": Color("fff1d0"), "glow": 0.8})
		add_sign("%s %.1f×%.1f×%.1f" % [ids[i], a.size.x, a.size.y, a.size.z], p + Vector3(0, -0.1, 0.9), 13)
