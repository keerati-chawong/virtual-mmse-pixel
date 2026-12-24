class_name GrillTable
extends Diorama
## โต๊ะหมูกะทะ 3D มองจากด้านบน (ฉากหลังของ scripts/screens/grill.gd)
## กล้องแบบไม่มีระยะลึก: 1 พิกเซลของกระดาน 320×180 = U เมตร ภาพ 3D จึงตรงกับวงล้อที่วาดทับเสมอ

const U := 1.0 / 40.0

func build() -> void:
	light_rig("room")
	sun.rotation_degrees = Vector3(-58, 34, 0)
	sun.light_energy = 0.62
	env.background_color = Color("5a3a26")
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	fx.set_shader_parameter("dof", 0.0)
	fx.set_shader_parameter("air", 0.0)
	box(Vector3(24, 0.2, 14), Vector3(0, -0.1, 0), mat(Tex.planks(Color("a8774f")), 12.0), false)
	mdl("grill_pan", Vector3.ZERO, {"glow": 1.4})
	omni(Vector3(0, 2.2, 0.4), Color("ffc890"), 0.7, 4.5)
	mdl("plate_pork", Vector3(-3.0, 0, 1.15), {"scale": 1.15, "rot": 12.0})
	mdl("plate_veg", Vector3(3.0, 0, 1.15), {"scale": 1.15})
	mdl("plate_egg", Vector3(-2.95, 0, -1.35), {"scale": 1.1, "rot": 40.0})
	mdl("plate_pork", Vector3(2.95, 0, -1.35), {"scale": 1.05, "rot": 100.0})
	mdl("sauce_bowl", Vector3(-3.0, 0, -0.1))
	mdl("sauce_bowl", Vector3(3.05, 0, -0.1), {"rot": 70.0})
	mdl("drink", Vector3(-2.2, 0, -2.2))
	mdl("drink", Vector3(2.15, 0, -2.15), {"rot": 200.0})
	mdl("drink", Vector3(4.2, 0, 0.2), {"rot": 90.0})
	mdl("drink", Vector3(-4.2, 0, 0.3), {"rot": 20.0})
	for i in 5:
		smoke(Vector3(-0.8 + i * 0.4, 1.0, 0.0), 3, Color(1, 1, 1, 0.22), 0.22, 0.5)


## h = ความสูงจอเป็นพิกเซลของกระดาน (180 เมื่อพอดีจอ)
func fit(h: float) -> void:
	cam.size = h * U

## จุดกึ่งกลางเตาต้องอยู่ที่ (160, 104) ของกระดาน = ต่ำกว่ากลางจอ 14 พิกเซล
func _place_cam(_k: float) -> void:
	cam.rotation_degrees = Vector3(-56, 0, 0)
	cam.position = Vector3(0, 0.45, 0) + cam.basis.z * 12.0 + cam.basis.y * 14.0 * U
