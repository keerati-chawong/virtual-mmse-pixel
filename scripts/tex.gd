class_name Tex
extends RefCounted
## พื้นผิว/สไปรต์ของฉาก 3D — วาดเป็น pixel art ด้วยโค้ดทั้งหมด

static func _c(key: String, maker: Callable) -> ImageTexture:
	return Px.cached("tex_" + key, maker)

static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# ============================================================
# พื้นผิวปูซ้ำ (triplanar)
# ============================================================
static func floor_wood() -> ImageTexture:
	return _c("floor_wood", func():
		var img := Px.blank(64, 64)
		var rng := _rng(11)
		var tones := [Color("c99a70"), Color("bf8f64"), Color("cfa57c"), Color("b9895f")]
		for row in 8:
			var y := row * 8
			var off := (row * 23) % 64
			var segs := [0, 40]
			for si in segs.size():
				var x0: int = (segs[si] + off) % 64
				var base: Color = tones[(row + si) % tones.size()]
				for x in 40 if si == 0 else 24:
					for yy in 7:
						Px.p(img, (x0 + x) % 64, y + yy, base)
				Px.r(img, x0 % 64, y, 1, 7, base.darkened(0.25))
			Px.r(img, 0, y + 7, 64, 1, Color("94653f"))
			Px.r(img, 0, y, 64, 1, Color("d8b48c"))
		# ลายไม้
		for i in 40:
			var x := rng.randi_range(0, 63)
			var y := rng.randi_range(0, 63)
			if y % 8 != 7 and y % 8 != 0:
				Px.r(img, x, y, rng.randi_range(2, 6), 1, img.get_pixel(x, y).darkened(0.1))
		Px.noise(img, 0, 0, 64, 64, 0.03, 0.25, 3)
		return img)

static func floor_tile(a: Color = Color("e9eef2"), b: Color = Color("dfe6ec")) -> ImageTexture:
	return _c("tile_%s_%s" % [a.to_html(), b.to_html()], func():
		var img := Px.blank(32, 32)
		img.fill(a)
		Px.r(img, 16, 0, 16, 16, b)
		Px.r(img, 0, 16, 16, 16, b)
		Px.r(img, 0, 0, 32, 1, a.darkened(0.12)); Px.r(img, 0, 16, 32, 1, a.darkened(0.12))
		Px.r(img, 0, 0, 1, 32, a.darkened(0.12)); Px.r(img, 16, 0, 1, 32, a.darkened(0.12))
		Px.noise(img, 0, 0, 32, 32, 0.02, 0.3, 5)
		return img)

static func wall(base: Color = Color("f2e8d8")) -> ImageTexture:
	return _c("wall_" + base.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(base)
		for x in [0, 8, 16, 24]:
			Px.r(img, x, 0, 1, 32, base.darkened(0.04))
			Px.r(img, x + 4, 0, 1, 32, base.lightened(0.05))
		for i in 6:
			Px.p(img, 3 + i * 5, (i * 11) % 32, base.darkened(0.08))
		Px.noise(img, 0, 0, 32, 32, 0.015, 0.3, 9)
		return img)

static func plaster(base: Color) -> ImageTexture:
	return _c("plaster_" + base.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(base)
		Px.noise(img, 0, 0, 32, 32, 0.04, 0.35, 21)
		return img)

static func wood(base: Color = Color("9a6a42")) -> ImageTexture:
	return _c("wood_" + base.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(base)
		var rng := _rng(7)
		for i in 26:
			var y := rng.randi_range(0, 31)
			Px.r(img, rng.randi_range(0, 28), y, rng.randi_range(3, 10), 1, base.darkened(0.12))
		for i in 10:
			Px.r(img, rng.randi_range(0, 28), rng.randi_range(0, 31), rng.randi_range(2, 5), 1, base.lightened(0.1))
		return img)

static func fabric(a: Color, b: Color, check: int = 4) -> ImageTexture:
	return _c("fab_%s_%s_%d" % [a.to_html(), b.to_html(), check], func():
		var img := Px.blank(32, 32)
		for y in 32:
			for x in 32:
				var cx := (x / check) % 2
				var cy := (y / check) % 2
				var c := a
				if cx == 1 and cy == 1:
					c = b
				elif cx == 1 or cy == 1:
					c = a.lerp(b, 0.5)
				img.set_pixel(x, y, c)
		return img)

static func sheet() -> ImageTexture:
	return _c("sheet", func():
		var img := Px.blank(32, 32)
		img.fill(Color("f4f7fb"))
		for i in 5:
			Px.r(img, 2 + i * 6, 0, 1, 32, Color("dde6f0"))
		Px.noise(img, 0, 0, 32, 32, 0.02, 0.2, 4)
		return img)

static func grass() -> ImageTexture:
	return _c("grass", func():
		var img := Px.blank(32, 32)
		img.fill(Color("8cc268"))
		var rng := _rng(5)
		for i in 70:
			var x := rng.randi_range(0, 31)
			var y := rng.randi_range(0, 31)
			Px.p(img, x, y, Color("a5d47c") if i % 2 == 0 else Color("77ad57"))
			Px.p(img, x, y - 1, Color("a5d47c"))
		return img)

static func asphalt() -> ImageTexture:
	return _c("asphalt", func():
		var img := Px.blank(32, 32)
		img.fill(Color("7d8390"))
		Px.noise(img, 0, 0, 32, 32, 0.06, 0.5, 8)
		return img)

static func paving(a: Color = Color("d9cdb8")) -> ImageTexture:
	return _c("pave_" + a.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(a)
		for y in [0, 16]:
			Px.r(img, 0, y, 32, 1, a.darkened(0.15))
		for x in [0, 16]:
			Px.r(img, x, 0, 1, 16, a.darkened(0.15))
			Px.r(img, (x + 8) % 32, 16, 1, 16, a.darkened(0.15))
		Px.noise(img, 0, 0, 32, 32, 0.03, 0.3, 2)
		return img)

static func brick(a: Color = Color("c9765a")) -> ImageTexture:
	return _c("brick_" + a.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(Color("e6d7c3"))
		for row in 8:
			var off := 0 if row % 2 == 0 else 4
			for col in 4:
				var x := col * 8 + off
				Px.r(img, x % 32, row * 4, 7, 3, a.darkened(0.06 * ((row + col) % 3)))
				if x + 7 > 32:
					Px.r(img, 0, row * 4, (x + 7) % 32, 3, a)
		return img)


# ============================================================
# ของแปะผนัง / ของในห้อง
# ============================================================
## ปฏิทิน: today = ช่องของวันนี้ (0–6) · plan = รหัสสถานที่ 7 วัน
static func calendar(today: int, plan: Array) -> ImageTexture:
	return _c("cal_%d_%s" % [today, ",".join(plan)], func():
		var img := Px.blank(26, 30)
		Px.r(img, 0, 3, 26, 27, Color("fbf7ee"))
		Px.r(img, 0, 3, 26, 7, Color("e0574f"))
		Px.r(img, 0, 9, 26, 1, Color("b8443d"))
		for x in [5, 12, 19]:
			Px.r(img, x, 0, 2, 5, Color("7a8496"))
		var cols := {"hospital": Color("3f86d6"), "community": Color("2e9a62"), "faculty": Color("8a6fc4")}
		for i in 7:
			var cx := 2 + (i % 4) * 6
			var cy := 12 + (i / 4) * 8
			Px.r(img, cx, cy, 5, 6, Color("e9e1d2"))
			Px.r(img, cx + 1, cy + 1, 3, 3, cols.get(plan[i], Color.GRAY))
			if i == today:
				Px.r(img, cx - 1, cy - 1, 7, 1, Color("e0574f")); Px.r(img, cx - 1, cy + 6, 7, 1, Color("e0574f"))
				Px.r(img, cx - 1, cy - 1, 1, 8, Color("e0574f")); Px.r(img, cx + 5, cy - 1, 1, 8, Color("e0574f"))
		return Px.outline(img, Color("5a4a3a")))

static func clock(minutes: int) -> ImageTexture:
	var key := "clock_%d" % (minutes / 10)
	return _c(key, func():
		var img := Px.blank(20, 20)
		Px.ell(img, 10, 10, 9.6, 9.6, Color("f08a5d"))
		Px.ell(img, 10, 10, 8.0, 8.0, Color("fffaf0"))
		for i in 12:
			var a := TAU * i / 12.0
			Px.p(img, 10 + int(round(sin(a) * 6.6)), 10 - int(round(cos(a) * 6.6)), Color("c9b9a6"))
		var m := minutes % 60
		var h := (minutes / 60) % 12 + m / 60.0
		var am := TAU * m / 60.0
		var ah := TAU * h / 12.0
		Px.line(img, 10, 10, 10 + int(round(sin(am) * 6.5)), 10 - int(round(cos(am) * 6.5)), Color("2b2733"))
		Px.line(img, 10, 10, 10 + int(round(sin(ah) * 4.2)), 10 - int(round(cos(ah) * 4.2)), Color("e0574f"))
		Px.p(img, 10, 10, Color("2b2733"))
		return Px.outline(img, Color("5a3a2a")))

static func window(night: bool = false, sunset: bool = false) -> ImageTexture:
	return _c("window_%s_%s" % [night, sunset], func():
		var img := Px.blank(48, 40)
		var top := Color("7cc4f0")
		var bot := Color("d4efff")
		if night:
			top = Color("1c2448"); bot = Color("3c4a7c")
		elif sunset:
			top = Color("f39a6b"); bot = Color("ffd89a")
		for y in 40:
			Px.r(img, 4, y, 40, 1, top.lerp(bot, y / 40.0))
		if not night:
			Px.ell(img, 16, 12, 6, 2.5, Color(1, 1, 1, 0.9)); Px.ell(img, 21, 11, 4, 3, Color(1, 1, 1, 0.9))
		else:
			for s in [Vector2i(10, 6), Vector2i(30, 9), Vector2i(22, 4), Vector2i(36, 14)]:
				Px.p(img, s.x, s.y, Color("fff3c4"))
			Px.ell(img, 34, 9, 3, 3, Color("fff3c4"))
		# ตึกไกล ๆ
		var bc := Color("9fb8d0") if not night else Color("2a3358")
		if sunset:
			bc = Color("c98a7a")
		for b in [[6, 26, 7], [14, 22, 6], [21, 28, 8], [30, 20, 6], [37, 25, 7]]:
			Px.r(img, b[0], b[1], b[2], 40 - b[1], bc)
			if night:
				for wy in range(b[1] + 2, 36, 3):
					if (wy + b[0]) % 2 == 0:
						Px.p(img, b[0] + 2, wy, Color("ffd36b"))
		# กรอบ + ม่าน
		Px.r(img, 4, 0, 40, 2, Color("fbfbf7")); Px.r(img, 4, 38, 40, 2, Color("fbfbf7"))
		Px.r(img, 4, 0, 2, 40, Color("fbfbf7")); Px.r(img, 42, 0, 2, 40, Color("fbfbf7"))
		Px.r(img, 23, 0, 2, 40, Color("fbfbf7")); Px.r(img, 4, 19, 40, 2, Color("fbfbf7"))
		for side in [0, 1]:
			var x0 := 0 if side == 0 else 40
			Px.r(img, x0, 0, 8, 40, Color("9fd5b8"))
			for x in range(x0, x0 + 8, 3):
				Px.r(img, x, 0, 1, 40, Color("7fbf9e"))
			Px.r(img, x0, 24, 8, 2, Color("e7c46a"))
		Px.r(img, 0, 0, 48, 2, Color("8a6a4a"))
		return Px.outline(img, Color("5a4a3a")))

static func wardrobe_front() -> ImageTexture:
	return _c("wardrobe", func():
		var img := Px.blank(38, 66)
		var w := Color("c48d5c")
		img.fill(w)
		Px.r(img, 0, 0, 38, 4, Color("a8744a"))
		Px.r(img, 0, 62, 38, 4, Color("8e5f3b"))
		Px.r(img, 18, 4, 2, 58, Color("8e5f3b"))
		for d in [0, 1]:
			var x0 := 3 if d == 0 else 21
			Px.r(img, x0, 7, 14, 52, w.lightened(0.06))
			Px.r(img, x0, 7, 14, 1, w.lightened(0.18)); Px.r(img, x0, 58, 14, 1, w.darkened(0.2))
			Px.r(img, x0 + 13, 7, 1, 52, w.darkened(0.15))
		# กระจกบานขวา
		for y in range(11, 54):
			Px.r(img, 24, y, 9, 1, Color("bfe0f2").lerp(Color("e9f6fd"), (y - 11) / 43.0))
		Px.line(img, 26, 20, 30, 14, Color(1, 1, 1, 0.9)); Px.line(img, 27, 26, 31, 20, Color(1, 1, 1, 0.7))
		Px.r(img, 15, 30, 2, 6, Color("e8c46a")); Px.r(img, 21, 30, 2, 6, Color("e8c46a"))
		Px.noise(img, 0, 0, 38, 66, 0.03, 0.15, 6)
		return Px.outline(img, Color("4a3020")))

## ประตู: "bath" ห้องน้ำ · "front" ประตูหน้าห้อง
static func door(kind: String) -> ImageTexture:
	return _c("door_" + kind, func():
		var img := Px.blank(30, 64)
		var base := Color("9fcde8") if kind == "bath" else Color("a5693f")
		Px.r(img, 0, 0, 30, 64, Color("f3efe6"))
		Px.r(img, 2, 2, 26, 62, base)
		Px.r(img, 5, 6, 20, 22, base.lightened(0.07)); Px.r(img, 5, 34, 20, 26, base.lightened(0.07))
		Px.r(img, 5, 27, 20, 1, base.darkened(0.15)); Px.r(img, 5, 59, 20, 1, base.darkened(0.15))
		Px.r(img, 22, 32, 4, 2, Color("e8c46a")); Px.r(img, 24, 33, 2, 3, Color("c9a23a"))
		if kind == "bath":
			# ป้ายรูปฝักบัว
			Px.r(img, 10, 10, 10, 12, Color("fbfbf7"))
			Px.r(img, 13, 12, 5, 2, Color("6a7a8e")); Px.r(img, 17, 12, 1, 4, Color("6a7a8e"))
			for dx in [12, 14, 16]:
				Px.p(img, dx, 16, Color("3f86d6")); Px.p(img, dx - 1, 18, Color("3f86d6"))
			Px.r(img, 12, 20, 6, 1, Color("6a7a8e"))
		else:
			Px.r(img, 12, 10, 6, 3, Color("e8c46a"))   # ป้ายเลขห้อง
			Px.ell(img, 15, 18, 1.3, 1.3, Color("2b2733"))   # ตาแมว
		Px.noise(img, 2, 2, 26, 62, 0.03, 0.2, 3)
		return Px.outline(img, Color("4a3a30")))

static func rug() -> ImageTexture:
	return _c("rug", func():
		var img := Px.blank(72, 46)
		Px.ell(img, 36, 23, 35.5, 22.5, Color("8fb8de"))
		Px.ell(img, 36, 23, 32, 19.5, Color("f6efe0"))
		Px.ell(img, 36, 23, 27, 15, Color("f3c9b8"))
		Px.ell(img, 36, 23, 22, 11, Color("f6efe0"))
		for i in 12:
			var a := TAU * i / 12.0
			Px.ell(img, 36 + cos(a) * 29.5, 23 + sin(a) * 17.5, 1.2, 1.2, Color("e48c8c"))
		return img)

static func mat(c: Color, w: int = 26, h: int = 14) -> ImageTexture:
	return _c("mat_%s_%d" % [c.to_html(), w], func():
		var img := Px.blank(w, h)
		img.fill(c)
		Px.r(img, 0, 0, w, 1, c.darkened(0.2)); Px.r(img, 0, h - 1, w, 1, c.darkened(0.2))
		for x in range(2, w - 2, 3):
			Px.r(img, x, 2, 1, h - 4, c.lightened(0.12))
		return img)

static func poster() -> ImageTexture:
	return _c("poster", func():
		var img := Px.blank(20, 26)
		img.fill(Color("fffaf0"))
		Px.r(img, 0, 0, 20, 4, Color("3f86d6"))
		# หัวใจกายวิภาค (แบบการ์ตูน)
		Px.ell(img, 8, 12, 4, 4, Color("e0574f")); Px.ell(img, 12, 12, 4, 4, Color("e0574f"))
		for y in 6:
			Px.r(img, 4 + y, 14 + y, 12 - y * 2, 1, Color("e0574f"))
		Px.r(img, 9, 6, 2, 5, Color("3f86d6")); Px.r(img, 12, 7, 2, 4, Color("e0574f").darkened(0.2))
		for y in [22, 24]:
			Px.r(img, 3, y, 14, 1, Color("b8b0a0"))
		return Px.outline(img, Color("5a4a3a")))

static func board() -> ImageTexture:
	return _c("board", func():
		var img := Px.blank(30, 20)
		img.fill(Color("c9a171"))
		Px.r(img, 1, 1, 28, 18, Color("d8b384"))
		Px.noise(img, 1, 1, 28, 18, 0.05, 0.4, 13)
		var notes := [[3, 3, Color("fff28a")], [12, 4, Color("ffc1d1")], [21, 3, Color("b9e6ff")], [5, 11, Color("c8f2b3")], [16, 11, Color("fffaf0")]]
		for n in notes:
			Px.r(img, n[0], n[1], 7, 6, n[2])
			Px.r(img, n[0] + 1, n[1] + 2, 5, 1, Color(0.4, 0.4, 0.5, 0.5))
			Px.p(img, n[0] + 3, n[1], Color("e0574f"))
		return Px.outline(img, Color("6a4a30")))


# ============================================================
# สไปรต์ของประกอบ (ตั้งตรง)
# ============================================================
static func cat_pillow() -> ImageTexture:
	# หมอนแมวกลมสีฟ้า (หมอนตัวโปรด)
	return _c("cat_pillow", func():
		var img := Px.blank(26, 24)
		var blue := Color("3fa0e6")
		Px.ell(img, 13, 13, 12.2, 10.8, blue)
		Px.ell(img, 13, 15.5, 9.5, 7.8, Color("fbfdff"))
		Px.ell(img, 9.5, 8.5, 2.4, 3.0, Color("fbfdff")); Px.ell(img, 16.5, 8.5, 2.4, 3.0, Color("fbfdff"))
		Px.r(img, 10, 8, 1, 3, Color("1f1d27")); Px.r(img, 16, 8, 1, 3, Color("1f1d27"))
		Px.ell(img, 13, 12.2, 1.6, 1.4, Color("e0574f"))
		Px.p(img, 12, 11, Color("ffb0a8"))
		Px.r(img, 13, 13, 1, 4, Color("2b2733"))
		Px.line(img, 9, 18, 13, 20, Color("2b2733")); Px.line(img, 13, 20, 17, 18, Color("2b2733"))
		for dy in [-1, 1, 3]:
			Px.line(img, 4, 14 + dy, 8, 15 + dy / 2, Color("2b2733"))
			Px.line(img, 18, 15 + dy / 2, 22, 14 + dy, Color("2b2733"))
		Px.p(img, 6, 6, blue.lightened(0.3)); Px.p(img, 7, 5, blue.lightened(0.3))
		return Px.outline(img, Color("1d3a5a")))

static func plant() -> ImageTexture:
	return _c("plant", func():
		var img := Px.blank(22, 34)
		Px.r(img, 6, 24, 10, 10, Color("d9825a")); Px.r(img, 5, 23, 12, 3, Color("e89a70"))
		Px.r(img, 6, 30, 10, 1, Color("b8653f"))
		var g := Color("4fa65e")
		for l in [[11, 16, 6, 5], [6, 12, 5, 4], [16, 11, 5, 4], [9, 7, 4, 5], [14, 5, 4, 4], [4, 18, 4, 3], [17, 18, 4, 3]]:
			Px.ell(img, l[0], l[1], l[2], l[3], g)
			Px.p(img, l[0] - 1, l[1] - 1, g.lightened(0.25))
		Px.line(img, 11, 23, 11, 12, Color("3a7a46"))
		return Px.outline(img, Color("2b3a2a")))

static func lamp(on: bool) -> ImageTexture:
	return _c("lamp_%s" % on, func():
		var img := Px.blank(14, 20)
		Px.r(img, 3, 18, 8, 2, Color("6a7a8e"))
		Px.line(img, 7, 18, 5, 10, Color("8a9aae")); Px.line(img, 5, 10, 8, 5, Color("8a9aae"))
		Px.r(img, 6, 2, 7, 4, Color("ffd36b") if on else Color("f6c26b"))
		Px.r(img, 7, 6, 5, 1, Color("fff6c8") if on else Color("e8b45a"))
		return Px.outline(img, Color("3a3a4a")))

static func books() -> ImageTexture:
	return _c("books", func():
		var img := Px.blank(18, 12)
		var cs := [Color("e0574f"), Color("3f86d6"), Color("f2c14e"), Color("2e9a62"), Color("8a6fc4")]
		for i in 5:
			var h := 9 + (i % 3)
			Px.r(img, 1 + i * 3, 12 - h, 3, h, cs[i])
			Px.r(img, 1 + i * 3, 12 - h + 2, 3, 1, cs[i].lightened(0.3))
		Px.r(img, 14, 9, 4, 3, Color("fbfbf7"))
		return Px.outline(img, Color("3a2a2a")))

static func food_bag() -> ImageTexture:
	return _c("food_bag", func():
		var img := Px.blank(14, 14)
		Px.r(img, 1, 3, 12, 11, Color("3bae5e"))
		Px.r(img, 1, 3, 12, 2, Color("2b8a49"))
		Px.r(img, 4, 0, 6, 4, Color(0, 0, 0, 0)); Px.r(img, 4, 0, 1, 4, Color("2b8a49")); Px.r(img, 9, 0, 1, 4, Color("2b8a49"))
		Px.r(img, 4, 7, 6, 4, Color("e8f6ec"))
		return Px.outline(img, Color("1f3a2a")))

static func bowl() -> ImageTexture:
	return _c("bowl", func():
		var img := Px.blank(14, 8)
		Px.ell(img, 7, 3, 6, 2, Color("f6d38a"))
		Px.r(img, 1, 3, 12, 3, Color("fbfbf7")); Px.r(img, 3, 6, 8, 2, Color("e2e6ec"))
		Px.p(img, 5, 2, Color("e0574f")); Px.p(img, 9, 3, Color("4fa65e"))
		return Px.outline(img, Color("4a4040")))


# ============================================================
# เอฟเฟกต์
# ============================================================
static func blob() -> ImageTexture:
	return _c("blob", func():
		var img := Px.blank(32, 16)
		for y in 16:
			for x in 32:
				var nx := (x + 0.5 - 16) / 16.0
				var ny := (y + 0.5 - 8) / 8.0
				var d := nx * nx + ny * ny
				if d < 1.0:
					img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 1.6, 0, 1)))
		return img)

static func shaft() -> ImageTexture:
	return _c("shaft", func():
		var img := Px.blank(16, 64)
		for y in 64:
			for x in 16:
				var ex := 1.0 - absf((x + 0.5) / 8.0 - 1.0)
				var a := pow(ex, 0.7) * pow(1.0 - y / 64.0, 1.2)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		return img)

static func marker(quest: bool) -> ImageTexture:
	return _c("marker_%s" % quest, func():
		if quest:
			var img := Px.blank(11, 15)
			Px.ell(img, 5.5, 5.5, 5.5, 5.5, Color("ffd34d"))
			Px.r(img, 4, 11, 3, 2, Color("ffd34d")); Px.p(img, 5, 13, Color("ffd34d"))
			Px.r(img, 5, 2, 1, 5, Color("2b2733")); Px.p(img, 5, 8, Color("2b2733"))
			return Px.outline(img, Color("6a4a10"))
		var s := Px.blank(9, 9)
		Px.r(s, 4, 0, 1, 9, Color("fff6c8")); Px.r(s, 0, 4, 9, 1, Color("fff6c8"))
		Px.r(s, 3, 3, 3, 3, Color("ffe07a")); Px.p(s, 4, 4, Color.WHITE)
		return s)

static func click_ring() -> ImageTexture:
	return _c("click_ring", func():
		var img := Px.blank(16, 16)
		for y in 16:
			for x in 16:
				var d := Vector2(x + 0.5 - 8, y + 0.5 - 8).length()
				if d > 5.5 and d < 7.5:
					img.set_pixel(x, y, Color("fff6c8"))
		return img)

static func heart() -> ImageTexture:
	return _c("heart", func():
		var img := Px.blank(9, 8)
		Px.ell(img, 2.5, 2.5, 2.5, 2.5, Color("ff6b8a")); Px.ell(img, 6.5, 2.5, 2.5, 2.5, Color("ff6b8a"))
		for y in 4:
			Px.r(img, 1 + y, 3 + y, 7 - y * 2, 1, Color("ff6b8a"))
		Px.p(img, 2, 1, Color("ffd0da"))
		return Px.outline(img, Color("8a2a3a")))


# ============================================================
# ภายนอกอาคาร / ชุมชน / ตลาด
# ============================================================
## ผนังตึกมีหน้าต่าง (ปูซ้ำ) — 32px = 1 ช่องหน้าต่าง
static func facade(wall_c: Color, glass: Color, lit: bool = false) -> ImageTexture:
	return _c("facade_%s_%s_%s" % [wall_c.to_html(), glass.to_html(), lit], func():
		var img := Px.blank(32, 32)
		img.fill(wall_c)
		Px.r(img, 5, 6, 22, 18, wall_c.darkened(0.3))
		Px.r(img, 7, 8, 18, 14, glass.darkened(0.12) if not lit else Color("ffd98a"))
		Px.r(img, 7, 8, 18, 2, (glass if not lit else Color("ffd98a")).lightened(0.25))
		Px.r(img, 15, 8, 2, 14, wall_c.darkened(0.05))
		Px.line(img, 9, 19, 13, 11, Color(1, 1, 1, 0.45))
		Px.r(img, 5, 23, 22, 2, wall_c.lightened(0.15))
		Px.r(img, 0, 31, 32, 1, wall_c.darkened(0.1))
		return img)

static func tree(kind: int = 0) -> ImageTexture:
	return _c("tree_%d" % kind, func():
		var img := Px.blank(44, 64)
		var g: Color = [Color("5fae5a"), Color("4f9e62"), Color("7bbf5a")][kind % 3]
		Px.r(img, 19, 38, 6, 26, Color("7a5236")); Px.r(img, 19, 38, 2, 26, Color("5e3e28"))
		for b in [[22, 22, 16, 14], [13, 30, 11, 9], [31, 30, 11, 9], [22, 12, 11, 9], [16, 18, 8, 7], [29, 17, 8, 7]]:
			Px.ell(img, b[0], b[1], b[2], b[3], g)
		for b in [[18, 14, 4, 3], [27, 22, 5, 3], [12, 27, 4, 2], [33, 28, 3, 2]]:
			Px.ell(img, b[0], b[1], b[2], b[3], g.lightened(0.2))
		for b in [[24, 34, 8, 3], [16, 36, 6, 2]]:
			Px.ell(img, b[0], b[1], b[2], b[3], g.darkened(0.18))
		return Px.outline(img, Color("2b3a2a")))

static func palm() -> ImageTexture:
	return _c("palm", func():
		var img := Px.blank(40, 70)
		for y in range(20, 70):
			Px.r(img, 18 + (y / 12) % 2, y, 4, 1, Color("9a7a52") if y % 4 else Color("7a5a3a"))
		var g := Color("4fa65e")
		for a in [-150, -110, -70, -30, 10, 200]:
			var r := deg_to_rad(a)
			for t in 16:
				var x := 20 + int(cos(r) * t)
				var y := 20 + int(sin(r) * t * 0.7) + (t * t) / 40
				Px.r(img, x, y, 2, 2, g if t % 3 else g.lightened(0.2))
		return Px.outline(img, Color("2b3a2a")))

static func bush() -> ImageTexture:
	return _c("bush", func():
		var img := Px.blank(30, 16)
		for b in [[8, 9, 8, 7], [16, 7, 9, 7], [23, 9, 7, 6]]:
			Px.ell(img, b[0], b[1], b[2], b[3], Color("5fae5a"))
		Px.p(img, 10, 5, Color("e86a8a")); Px.p(img, 19, 4, Color("ffd36b")); Px.p(img, 24, 7, Color("e86a8a"))
		Px.ell(img, 14, 4, 3, 2, Color("7bc96a"))
		return Px.outline(img, Color("2b3a2a")))

static func bench() -> ImageTexture:
	return _c("bench", func():
		var img := Px.blank(34, 16)
		Px.r(img, 1, 4, 32, 3, Color("b88050")); Px.r(img, 1, 9, 32, 3, Color("a5693f"))
		Px.r(img, 3, 12, 2, 4, Color("4a4a55")); Px.r(img, 29, 12, 2, 4, Color("4a4a55"))
		Px.r(img, 3, 2, 2, 10, Color("4a4a55")); Px.r(img, 29, 2, 2, 10, Color("4a4a55"))
		return Px.outline(img, Color("3a2a20")))

static func lamp_post(on: bool) -> ImageTexture:
	return _c("lamppost_%s" % on, func():
		var img := Px.blank(12, 64)
		Px.r(img, 5, 8, 2, 56, Color("4a5060"))
		Px.r(img, 3, 60, 6, 4, Color("3a4050"))
		Px.r(img, 2, 2, 8, 7, Color("fff3c4") if on else Color("dfe6ee"))
		Px.r(img, 1, 1, 10, 2, Color("3a4050"))
		return Px.outline(img, Color("23262f")))

static func cross_sign() -> ImageTexture:
	return _c("cross_sign", func():
		var img := Px.blank(20, 20)
		img.fill(Color("fbfbf7"))
		Px.r(img, 8, 3, 4, 14, Color("e0574f")); Px.r(img, 3, 8, 14, 4, Color("e0574f"))
		return Px.outline(img, Color("8a3a3a")))

static func glass_door() -> ImageTexture:
	return _c("glass_door", func():
		var img := Px.blank(64, 48)
		img.fill(Color("8a9aae"))
		for d in [0, 1]:
			var x0: int = 3 + d * 31
			for y in range(3, 46):
				Px.r(img, x0, y, 27, 1, Color("a9d2f2").lerp(Color("e3f2fd"), y / 46.0))
			Px.line(img, x0 + 5, 30, x0 + 15, 10, Color(1, 1, 1, 0.6))
		Px.r(img, 29, 20, 2, 8, Color("dfe6ee")); Px.r(img, 33, 20, 2, 8, Color("dfe6ee"))
		return Px.outline(img, Color("3a4050")))

static func roof(c: Color) -> ImageTexture:
	return _c("roof_" + c.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(c)
		for y in range(0, 32, 4):
			Px.r(img, 0, y, 32, 1, c.darkened(0.18))
		for x in range(0, 32, 8):
			Px.r(img, x, 0, 1, 32, c.lightened(0.08))
		return img)

static func awning(a: Color, b: Color) -> ImageTexture:
	return _c("awning_%s_%s" % [a.to_html(), b.to_html()], func():
		var img := Px.blank(32, 32)
		for x in 32:
			Px.r(img, x, 0, 1, 32, a if (x / 4) % 2 == 0 else b)
		return img)

static func bulb(c: Color) -> ImageTexture:
	return _c("bulb_" + c.to_html(), func():
		var img := Px.blank(5, 5)
		Px.ell(img, 2.5, 2.5, 2.5, 2.5, c)
		Px.p(img, 2, 2, Color.WHITE)
		return img)

## อาหารบนแผงตลาด
static func food(kind: String) -> ImageTexture:
	return _c("food_" + kind, func():
		var img := Px.blank(16, 12)
		match kind:
			"moo_ping":
				for i in 3:
					Px.r(img, 2 + i * 5, 0, 1, 12, Color("c9a171"))
					Px.r(img, 1 + i * 5, 2, 3, 6, Color("b8653f")); Px.p(img, 2 + i * 5, 3, Color("d9825a"))
			"meatball":
				for i in 3:
					Px.r(img, 2 + i * 5, 0, 1, 12, Color("c9a171"))
					for k in 3:
						Px.ell(img, 2.5 + i * 5, 2.5 + k * 3, 1.6, 1.4, Color("a8744a"))
			"somtam":
				Px.ell(img, 8, 8, 7, 3.5, Color("fbfbf7")); Px.ell(img, 8, 7, 5.5, 2.4, Color("d8e89a"))
				Px.p(img, 5, 6, Color("e0574f")); Px.p(img, 10, 7, Color("e0574f")); Px.p(img, 8, 6, Color("f2a65a"))
			"thai_tea":
				Px.r(img, 5, 1, 6, 11, Color("e88a3a")); Px.r(img, 5, 1, 6, 3, Color("f6efe0"))
				Px.r(img, 9, 0, 1, 4, Color("e0574f"))
			"sausage":
				for i in 4:
					Px.ell(img, 3 + i * 3.4, 6, 1.8, 2.8, Color("c9765a"))
				Px.r(img, 0, 6, 16, 1, Color("6a4030"))
			"roti":
				Px.r(img, 2, 4, 12, 6, Color("f2d38a")); Px.r(img, 2, 4, 12, 1, Color("fbe7b0"))
				Px.line(img, 3, 6, 13, 8, Color("fbfbf7"))
		return Px.outline(img, Color("3a2a20")))

static func stall_sign(c: Color) -> ImageTexture:
	return _c("stall_sign_" + c.to_html(), func():
		var img := Px.blank(40, 10)
		img.fill(c)
		Px.r(img, 0, 0, 40, 1, c.lightened(0.3))
		return Px.outline(img, Color("2b2733")))
