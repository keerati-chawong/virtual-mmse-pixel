class_name NightScene
extends Diorama
## ฐานของฉากกลางคืน (ดูหนัง · เล่นเกม · ทวนเคส · ฝัน): กล้องนิ่ง ไม่ต้องเดิน มีมินิเกมทับบนฉาก
## เล่นจบ → finish() แจกรางวัล แล้ว back_to_room() กลับไปที่เมนูในห้อง

const BLINK := 0.9

var key := ""                 # ชื่อกิจกรรม: movie · game · review · dream
var auto := false:            # มินิเกมเล่นเอง (ใช้ตอนทดสอบ) — ถ้าการ์ดวิธีเล่นเปิดค้างอยู่ กดเริ่มให้เลย
	set(v):
		auto = v
		if v and pop_depth > 0:
			_pop_closed.emit(1)
		elif v and dlg and dlg._waiting_choice:
			dlg._picked.emit(auto_choice())
var game: MiniGame            # มินิเกมที่กำลังเล่น
var hudc: Hud


func build() -> void:
	busy = 1
	cam_clamp = Rect2(0, 0, 0, 0)
	sun.light_energy = 0.0
	sky(Color("12142a"))
	env.ambient_light_color = Color("a8b0f0")
	env.ambient_light_energy = 0.34
	scene()


## ตัวเลือกที่โหมด auto กดให้
func auto_choice() -> int:
	return 0


## ฉากลูก override
func scene() -> void:
	pass

func play() -> void:
	pass


func after_build() -> void:
	post.set_shader_parameter("fade", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): post.set_shader_parameter("fade", v), 1.0, 0.0, 0.8)
	await tw.finished
	await play()


## การ์ดบอกวิธีเล่น — คืน true ถ้ากดเริ่ม
func how_to(title: String, how: String, start_t: String = "เริ่มเล่น ▶", quit_t: String = "กลับห้อง") -> bool:
	if auto:
		return true
	return await popup(title, UI.rich(how, 21), [quit_t, start_t], 700) == 1


## บรรทัดบอกปุ่มคีย์บอร์ด (จอสัมผัสไม่ต้องบอก)
func keys_hint(k: String) -> String:
	return Touch.t("\n[color=#5b7085](คีย์บอร์ด: %s)[/color]" % k, "")


## เล่นมินิเกมทับฉาก แล้วคืนผล {score, max, good}
func run_game(g: MiniGame, parent: Control = null) -> Dictionary:
	game = g
	g.auto = auto
	(parent if parent else hud).add_child(g)
	var r: Dictionary = await g.finished
	return r


## รางวัล: พลังใจตามผล (รอบซ้ำในคืนเดียวได้น้อยลง) + เหรียญเมื่อทำได้ดี (คืนละครั้งต่อเกม) — คืนข้อความสรุป
func reward(id: String, r: Dictionary, mood_max: int, minutes: int) -> String:
	var night: Dictionary = G.flags.get("night", {})
	var done: Dictionary = night.get("done", {})
	var again: bool = done.has(id)
	done[id] = maxi(int(done.get(id, 0)), int(r.score))
	night["done"] = done
	G.flags["night"] = night
	var ratio := clampf(float(r.score) / maxf(1.0, r.max), 0.0, 1.0)
	var gain := maxi(2, int(round(mood_max * (0.35 + 0.65 * ratio))))
	if again:
		gain = 2
	G.add_time(minutes)
	G.add_mood(gain)
	var out := " [color=#e0577a]พลังใจ +%d[/color]" % gain
	if r.good and not G.flag("coin_" + id):
		G.set_flag("coin_" + id)
		Prof.add_coins(Prof.COIN_RULES.night_best)
		out += " [color=#a8740c]🪙 +%d[/color]" % Prof.COIN_RULES.night_best
	return out


func back_to_room() -> void:
	dlg.close()
	G.goto("dorm", {"mode": "night", "resume": true})


func _physics_process(delta: float) -> void:
	_life_physics(delta)
	tick(delta)


## ข้อความ/อีโมจิลอยขึ้นจากจุดในฉาก 3D
func pop3d(t: String, at: Vector3, big: float = 1.0) -> void:
	var l := Label3D.new()
	UI.load_fonts()
	l.font = UI.font_bold
	l.text = t
	l.font_size = 64
	l.outline_size = 14
	l.outline_modulate = UI.INK
	l.pixel_size = 0.006 * big
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", at.y + 0.55, 0.9).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.tween_callback(l.queue_free)


## สายไฟดวงเล็ก ๆ ห้อยเป็นระย้า
func fairy_lights(a: Vector3, b: Vector3, n: int, sag: float, cols: Array) -> void:
	for i in n:
		var t := i / float(n - 1)
		var s := Sprite3D.new()
		s.texture = Tex.bulb(cols[i % cols.size()])
		s.pixel_size = 0.02
		s.shaded = false
		s.modulate = Color(1.5, 1.5, 1.5)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.position = a.lerp(b, t) - Vector3(0, absf(sin(t * PI * 3.0)) * sag, 0)
		world.add_child(s)
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", 0.35, BLINK).set_delay((i % 4) * 0.22)
		tw.tween_property(s, "modulate:a", 1.0, BLINK)


## หน้าต่างกลางคืนพร้อมม่าน (โมเดลเดียวกับในห้องหอ) — pos = กลางบาน
func night_window(pos: Vector3, k: float = 1.4) -> void:
	quad(Tex.view(true), pos, 0, 32.0 / k, true)
	mdl("window_set", pos + Vector3(0, 0, 0.01), {"scale": k})


## ห้องมุมหนึ่ง: พื้นไม้ ผนัง บัว
func room(wall_c: Color, w: float = 9.0, d: float = 5.0) -> void:
	box(Vector3(w, 0.3, d), Vector3(0, -0.15, 0), mat(Tex.floor_wood()), false)
	var wm := mat(Tex.wall(wall_c))
	box(Vector3(w, 4.4, 0.2), Vector3(0, 2.2, -d * 0.5), wm, false)
	for s in [-1.0, 1.0]:
		box(Vector3(0.2, 4.4, d), Vector3(s * w * 0.5, 2.2, 0), wm, false)
	box(Vector3(w, 0.16, 0.06), Vector3(0, 0.08, -d * 0.5 + 0.12), flat(Color("fbf8f2")), false)
