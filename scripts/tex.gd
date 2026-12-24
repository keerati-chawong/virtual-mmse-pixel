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
			"mala":
				for i in 3:
					Px.r(img, 2 + i * 5, 0, 1, 12, Color("c9a171"))
					Px.r(img, 1 + i * 5, 2, 3, 6, [Color("c8402e"), Color("a83a2a"), Color("d8643a")][i])
					Px.p(img, 2 + i * 5, 3, Color("f2c25a")); Px.p(img, 1 + i * 5, 6, Color("5a9a3a"))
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


# ============================================================
# ฉากนอกอาคาร (รอบสอง): ดิน หลังคาสังกะสี เสาไฟฟ้า รถพยาบาล ฯลฯ
# ============================================================
## ขอบดินด้านข้างของแผ่นฉาก (ให้ดูเป็นไดโอรามาเหมือนห้อง)
static func soil() -> ImageTexture:
	return _c("soil", func():
		var img := Px.blank(32, 32)
		img.fill(Color("8a6446"))
		var rng := _rng(11)
		for i in 60:
			var x := rng.randi_range(0, 31)
			var y := rng.randi_range(0, 31)
			Px.p(img, x, y, Color("6f4e36") if i % 3 else Color("a47b58"))
		for x in 32:
			Px.p(img, x, 0, Color("5e8e45")); Px.p(img, x, 1, Color("6f4e36"))
		return img)

static func dirt() -> ImageTexture:
	return _c("dirt", func():
		var img := Px.blank(32, 32)
		img.fill(Color("d1ad7c"))
		var rng := _rng(21)
		for i in 50:
			var x := rng.randi_range(0, 31)
			var y := rng.randi_range(0, 31)
			Px.p(img, x, y, Color("b89263") if i % 2 else Color("e2c497"))
		for i in 6:
			Px.r(img, rng.randi_range(0, 28), rng.randi_range(0, 30), 3, 1, Color("a98256"))
		return img)

static func zinc(c: Color = Color("8fa3b4")) -> ImageTexture:
	return _c("zinc_" + c.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(c)
		for x in range(0, 32, 4):
			Px.r(img, x, 0, 1, 32, c.darkened(0.2)); Px.r(img, x + 1, 0, 1, 32, c.lightened(0.18))
		Px.r(img, 0, 15, 32, 1, c.darkened(0.25))
		Px.dither(img, 20, 22, 9, 6, Color("b07a50"), 3)   # สนิมนิด ๆ
		return img)

static func planks(c: Color = Color("b98352")) -> ImageTexture:
	return _c("planks_" + c.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(c)
		for x in range(0, 32, 8):
			Px.r(img, x, 0, 1, 32, c.darkened(0.3))
			Px.r(img, x + 1, 0, 1, 32, c.lightened(0.1))
		Px.p(img, 4, 6, c.darkened(0.35)); Px.p(img, 12, 21, c.darkened(0.35)); Px.p(img, 27, 12, c.darkened(0.35))
		return img)

static func concrete(c: Color = Color("c9ccd1")) -> ImageTexture:
	return _c("concrete_" + c.to_html(), func():
		var img := Px.blank(32, 32)
		img.fill(c)
		Px.noise(img, 0, 0, 32, 32, 0.04, 0.35, 3)
		Px.r(img, 0, 31, 32, 1, c.darkened(0.12))
		return img)

## เสาไฟฟ้าคอนกรีตในหมู่บ้าน (มีโคมไฟกิ่ง) — on = เปิดไฟ
static func power_pole(on: bool) -> ImageTexture:
	return _c("pole_%s" % on, func():
		var img := Px.blank(26, 100)
		Px.r(img, 11, 6, 4, 94, Color("c9ccd1")); Px.r(img, 11, 6, 1, 94, Color("e6e8ec")); Px.r(img, 14, 6, 1, 94, Color("9aa0a8"))
		Px.r(img, 3, 10, 20, 2, Color("6a6f78"))    # คานพาดสาย
		for x in [4, 12, 20]:
			Px.r(img, x, 8, 2, 2, Color("e8eef4"))  # ลูกถ้วย
		Px.r(img, 15, 30, 8, 1, Color("4a5060"))    # กิ่งโคมไฟ
		Px.r(img, 20, 30, 4, 3, Color("fff3c4") if on else Color("dfe6ee"))
		Px.r(img, 6, 40, 5, 7, Color("7a8088"))     # หม้อแปลงเล็ก
		Px.r(img, 9, 70, 8, 6, Color("f2d24a"))     # ป้ายเลขเสา
		Px.r(img, 10, 72, 6, 1, Color("3a3a3a"))
		return Px.outline(img, Color("3a3f4a")))

static func banana() -> ImageTexture:
	return _c("banana", func():
		var img := Px.blank(36, 46)
		Px.r(img, 16, 20, 4, 26, Color("8bb05a")); Px.r(img, 16, 20, 1, 26, Color("6d9145"))
		var g := Color("5fae5a")
		for leaf in [[18, 20, -1, -1], [18, 20, 1, -1], [18, 18, -1, 0], [18, 18, 1, 0], [18, 16, 0, -1]]:
			for t in 14:
				var x: int = leaf[0] + leaf[2] * t
				var y: int = leaf[1] + leaf[3] * t + (t * t) / 18 * absi(leaf[2])
				Px.r(img, x - 1, y - 1, 3, 3, g if t % 4 else g.lightened(0.15))
		Px.ell(img, 22, 30, 2.5, 3.5, Color("7a3a5a"))   # ปลีกล้วย
		return Px.outline(img, Color("2b3a2a")))

## โอ่งน้ำมังกร
static func water_jar() -> ImageTexture:
	return _c("jar", func():
		var img := Px.blank(18, 18)
		Px.ell(img, 9, 10, 8, 7.5, Color("7a4a32"))
		Px.ell(img, 9, 9, 6, 5, Color("93603e"))
		Px.r(img, 4, 2, 10, 2, Color("5e3a26"))
		Px.r(img, 6, 9, 5, 2, Color("e0b23a")); Px.p(img, 11, 8, Color("e0b23a"))   # ลายมังกร
		return Px.outline(img, Color("2e1c12")))

static func chicken(white: bool = false) -> ImageTexture:
	return _c("chicken_%s" % white, func():
		var img := Px.blank(12, 11)
		var b := Color("f4f1e6") if white else Color("b8653f")
		Px.ell(img, 5.5, 6, 4.5, 3.5, b)
		Px.ell(img, 9, 3.5, 2, 2, b)
		Px.p(img, 9, 1, Color("e0574f")); Px.p(img, 11, 4, Color("f2b23a")); Px.p(img, 9, 3, Color("1f1d27"))
		Px.r(img, 1, 3, 2, 3, b.darkened(0.25))
		Px.r(img, 4, 9, 1, 2, Color("f2b23a")); Px.r(img, 7, 9, 1, 2, Color("f2b23a"))
		return Px.outline(img, Color("3a2a20")))

static func thai_flag() -> ImageTexture:
	return _c("thai_flag", func():
		var img := Px.blank(27, 18)
		var cols := [Color("d8343c"), Color("f6f7fa"), Color("2a3f8c"), Color("2a3f8c"), Color("f6f7fa"), Color("d8343c")]
		for i in 6:
			Px.r(img, 0, i * 3, 27, 3, cols[i])
		return img)

static func ambulance() -> ImageTexture:
	return _c("ambulance", func():
		var img := Px.blank(56, 30)
		Px.r(img, 2, 6, 38, 18, Color("f6f7fa"))       # ตัวรถ
		Px.r(img, 38, 11, 15, 13, Color("f6f7fa"))     # หัวรถ
		Px.r(img, 41, 12, 10, 6, Color("8fc2e8"))      # กระจก
		Px.r(img, 2, 16, 51, 2, Color("e0574f"))       # แถบแดง
		Px.r(img, 14, 9, 8, 2, Color("e0574f")); Px.r(img, 17, 6, 2, 8, Color("e0574f"))   # กากบาท
		Px.r(img, 12, 3, 4, 3, Color("e0574f")); Px.r(img, 18, 3, 4, 3, Color("3f86d6"))   # ไซเรน
		Px.r(img, 2, 22, 51, 2, Color("c9d2de"))
		for wx in [10, 42]:
			Px.ell(img, wx, 25, 4, 4, Color("2a2a33")); Px.ell(img, wx, 25, 1.6, 1.6, Color("aab6c6"))
		Px.r(img, 4, 8, 7, 6, Color("8fc2e8"))
		return Px.outline(img, Color("3a4050")))

static func motorbike(c: Color = Color("e0574f")) -> ImageTexture:
	return _c("moto_" + c.to_html(), func():
		var img := Px.blank(34, 22)
		Px.ell(img, 7, 16, 5, 5, Color("2a2a33")); Px.ell(img, 27, 16, 5, 5, Color("2a2a33"))
		Px.ell(img, 7, 16, 2, 2, Color("aab6c6")); Px.ell(img, 27, 16, 2, 2, Color("aab6c6"))
		Px.r(img, 9, 9, 16, 5, c); Px.r(img, 11, 7, 9, 3, Color("2b2b35"))   # ตัวรถ + เบาะ
		Px.r(img, 23, 4, 2, 9, Color("8a9aae")); Px.r(img, 21, 3, 6, 2, Color("2b2b35"))
		Px.r(img, 25, 9, 4, 3, c.darkened(0.2))
		return Px.outline(img, Color("23262f")))

## แผงป้าย (ใช้เป็นป้ายจริงในฉาก แล้ววางตัวหนังสือทับ)
static func board_face(c: Color, frame_c: Color) -> ImageTexture:
	return _c("board_%s_%s" % [c.to_html(), frame_c.to_html()], func():
		var img := Px.blank(32, 32)
		img.fill(c)
		Px.noise(img, 0, 0, 32, 32, 0.025, 0.3, 5)
		return img)

static func lantern(c: Color = Color("e0453a")) -> ImageTexture:
	return _c("lantern_" + c.to_html(), func():
		var img := Px.blank(10, 14)
		Px.ell(img, 5, 7, 4.5, 5, c)
		Px.r(img, 3, 1, 4, 1, Color("e0b23a")); Px.r(img, 3, 12, 4, 1, Color("e0b23a"))
		Px.r(img, 4, 13, 2, 1, Color("e0b23a"))
		Px.r(img, 2, 6, 6, 1, c.lightened(0.3))
		return Px.outline(img, Color("4a1a1a")))

static func plastic_table(c: Color = Color("e0574f")) -> ImageTexture:
	return _c("ptable_" + c.to_html(), func():
		var img := Px.blank(30, 18)
		Px.r(img, 2, 4, 26, 3, Color("f6f7fa")); Px.r(img, 4, 7, 2, 10, Color("dfe6ee")); Px.r(img, 24, 7, 2, 10, Color("dfe6ee"))
		Px.r(img, 0, 10, 6, 2, c); Px.r(img, 1, 12, 1, 5, c); Px.r(img, 5, 12, 1, 5, c)
		Px.r(img, 24, 10, 6, 2, c); Px.r(img, 25, 12, 1, 5, c); Px.r(img, 29, 12, 1, 5, c)
		Px.ell(img, 10, 3, 3, 1.4, Color("e8a05a")); Px.ell(img, 19, 3, 2, 1.2, Color("8fc2e8"))
		return Px.outline(img, Color("3a2a20")))


# ============================================================
# ของประกอบฉากรอบนอก + สิ่งมีชีวิต
# ============================================================
static func puff() -> ImageTexture:
	return _c("puff", func():
		var img := Px.blank(16, 16)
		for y in 16:
			for x in 16:
				var d := Vector2(x + 0.5 - 8, y + 0.5 - 8).length() / 8.0
				if d < 1.0:
					img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 1.5, 0, 1)))
		return img)

## ทิวเขา + ทิวไม้ไกล ๆ (ฉากหลังชนบท)
static func hills() -> ImageTexture:
	return _c("hills", func():
		var w := 192
		var h := 48
		var img := Px.blank(w, h)
		var r := _rng(31)
		for x in w:
			var y1 := int(14 + sin(x * 0.045) * 6 + sin(x * 0.11 + 1.3) * 3)
			Px.r(img, x, y1, 1, h - y1, Color("a9cdb6"))
			var y2 := int(24 + sin(x * 0.07 + 2.0) * 4 + sin(x * 0.19) * 2)
			Px.r(img, x, y2, 1, h - y2, Color("8dbf8e"))
		# ทิวไม้เป็นพุ่มกลม ๆ
		var x := 0
		while x < w + 8:
			var rr := r.randi_range(4, 7)
			var cy := 34 - r.randi_range(0, 4)
			Px.ell(img, x, cy, rr, rr - 1, Color("6aa86a"))
			Px.ell(img, x - 1, cy - 2, rr * 0.5, rr * 0.4, Color("7fba78"))
			x += r.randi_range(5, 9)
		Px.r(img, 0, 36, w, h - 36, Color("6aa86a"))
		# ต้นตาลโดด ๆ
		for px in [30, 88, 150]:
			Px.r(img, px, 18, 1, 18, Color("6a5a40"))
			Px.ell(img, px, 17, 4, 2.5, Color("5f9a5f"))
		return img)

## ตึกในเมืองไกล ๆ (กลางวัน/กลางคืน)
static func skyline(night: bool = false) -> ImageTexture:
	return _c("skyline_%s" % night, func():
		var w := 192
		var h := 64
		var img := Px.blank(w, h)
		var r := _rng(77 if night else 78)
		var x := 0
		var base_c := Color("2a2f52") if night else Color("c9d6e3")
		while x < w:
			var bw := r.randi_range(10, 22)
			var bh := r.randi_range(18, 56)
			var c := base_c.lightened(r.randf_range(-0.06, 0.1)) if not night else base_c.lightened(r.randf_range(-0.1, 0.12))
			Px.r(img, x, h - bh, bw, bh, c)
			Px.r(img, x, h - bh, bw, 1, c.lightened(0.15))
			for wy in range(h - bh + 3, h - 2, 4):
				for wx in range(x + 2, x + bw - 2, 3):
					var lit := r.randf() < (0.45 if night else 0.0)
					var wc := Color("ffd98a") if lit else (c.darkened(0.25) if night else Color("9fb8cf"))
					Px.r(img, wx, wy, 2, 2, wc)
			if r.randf() < 0.3:
				Px.r(img, x + bw / 2, h - bh - 4, 1, 4, c.darkened(0.2))
			x += bw + r.randi_range(0, 3)
		return img)

static func cloud(i: int = 0) -> ImageTexture:
	return _c("cloud_%d" % i, func():
		var img := Px.blank(48, 18)
		var blobs := [[12, 11, 9, 6], [24, 8, 11, 7], [36, 11, 9, 5], [18, 13, 10, 4], [31, 13, 10, 4]]
		if i == 1:
			blobs = [[10, 12, 8, 5], [20, 9, 9, 6], [30, 12, 9, 5]]
		for b in blobs:
			Px.ell(img, b[0], b[1], b[2], b[3], Color("ffffff"))
		for b in blobs:
			Px.ell(img, b[0], b[1] + b[3] * 0.6, b[2] * 0.8, b[3] * 0.35, Color("e6eef7"))
		return img)

static func bird(f: int = 0) -> ImageTexture:
	return _c("bird_%d" % f, func():
		var img := Px.blank(9, 5)
		var c := Color("3a3a48")
		Px.r(img, 4, 2, 1, 2, c)
		if f == 0:
			Px.p(img, 3, 1, c); Px.p(img, 2, 0, c); Px.p(img, 5, 1, c); Px.p(img, 6, 0, c)
			Px.p(img, 1, 0, c); Px.p(img, 7, 0, c)
		else:
			Px.p(img, 3, 2, c); Px.p(img, 2, 3, c); Px.p(img, 5, 2, c); Px.p(img, 6, 3, c)
			Px.p(img, 1, 3, c); Px.p(img, 7, 3, c)
		return img)

static func car(c: Color = Color("3f86d6")) -> ImageTexture:
	return _c("car_" + c.to_html(), func():
		var img := Px.blank(46, 20)
		Px.r(img, 1, 8, 44, 7, c)
		Px.r(img, 10, 2, 22, 7, c)
		Px.r(img, 12, 3, 8, 5, Color("bfe0f5")); Px.r(img, 22, 3, 8, 5, Color("bfe0f5"))
		Px.r(img, 1, 8, 44, 1, c.lightened(0.25))
		Px.r(img, 42, 10, 3, 2, Color("fff3c4")); Px.r(img, 1, 10, 2, 2, Color("e0574f"))
		Px.r(img, 1, 14, 44, 1, c.darkened(0.3))
		for wx in [10, 35]:
			Px.ell(img, wx, 16, 3.6, 3.6, Color("2a2a33")); Px.ell(img, wx, 16, 1.4, 1.4, Color("aab6c6"))
		return Px.outline(img, Color("23262f")))

## รถกระบะ (มีของท้ายรถ)
static func pickup(c: Color = Color("f6f7fa")) -> ImageTexture:
	return _c("pickup_" + c.to_html(), func():
		var img := Px.blank(50, 22)
		Px.r(img, 1, 10, 48, 7, c)
		Px.r(img, 28, 3, 14, 8, c)
		Px.r(img, 30, 4, 9, 5, Color("bfe0f5"))
		Px.r(img, 3, 6, 22, 4, Color("e0b23a")); Px.r(img, 6, 4, 8, 3, Color("4fa65e"))   # ของท้ายกระบะ
		Px.r(img, 46, 12, 3, 2, Color("fff3c4"))
		Px.r(img, 1, 16, 48, 1, c.darkened(0.3))
		for wx in [10, 39]:
			Px.ell(img, wx, 18, 3.6, 3.6, Color("2a2a33")); Px.ell(img, wx, 18, 1.4, 1.4, Color("aab6c6"))
		return Px.outline(img, Color("23262f")))

## มอเตอร์ไซค์มีคนขี่ (ใส่หมวกกันน็อก)
static func moto_rider(c: Color = Color("e0574f"), shirt: Color = Color("3f86d6"), helmet: Color = Color("f6f7fa")) -> ImageTexture:
	return _c("motor_%s_%s_%s" % [c.to_html(), shirt.to_html(), helmet.to_html()], func():
		var img := Px.blank(34, 32)
		Px.ell(img, 7, 26, 5, 5, Color("2a2a33")); Px.ell(img, 27, 26, 5, 5, Color("2a2a33"))
		Px.ell(img, 7, 26, 2, 2, Color("aab6c6")); Px.ell(img, 27, 26, 2, 2, Color("aab6c6"))
		Px.r(img, 9, 19, 16, 5, c); Px.r(img, 25, 19, 4, 3, c.darkened(0.2))
		Px.r(img, 23, 13, 2, 9, Color("8a9aae")); Px.r(img, 21, 12, 5, 2, Color("2b2b35"))
		# คนขี่
		Px.r(img, 12, 8, 7, 9, shirt)                       # ตัว
		Px.r(img, 18, 10, 5, 2, shirt.darkened(0.15))       # แขน
		Px.r(img, 21, 11, 2, 2, Color("e2ae84"))            # มือ
		Px.r(img, 13, 16, 8, 3, Color("2f4a7e")); Px.r(img, 19, 18, 2, 5, Color("2f4a7e"))   # ขา
		Px.ell(img, 15.5, 5, 4, 4, helmet); Px.r(img, 16, 4, 4, 2, Color("3a4050"))           # หมวก + กระจก
		return Px.outline(img, Color("23262f")))

static func dog(sleep: bool = false) -> ImageTexture:
	return _c("dog_%s" % sleep, func():
		var img := Px.blank(20, 12)
		var b := Color("d9a46a")
		if sleep:
			Px.ell(img, 9, 8, 8, 3.5, b)
			Px.ell(img, 15, 7, 3.5, 3, b)
			Px.r(img, 14, 4, 2, 2, b.darkened(0.25))
			Px.r(img, 15, 7, 2, 1, Color("3a2a20"))
			Px.r(img, 2, 8, 3, 1, b.darkened(0.2))
		else:
			Px.ell(img, 9, 6, 6, 3, b)
			Px.r(img, 4, 8, 2, 4, b); Px.r(img, 12, 8, 2, 4, b)
			Px.ell(img, 16, 4, 3, 2.6, b); Px.r(img, 15, 1, 2, 2, b.darkened(0.25))
			Px.p(img, 17, 3, Color("1f1d27")); Px.p(img, 19, 5, Color("1f1d27"))
			Px.r(img, 1, 3, 3, 1, b)
		Px.r(img, 6, 5, 4, 2, b.lightened(0.15))
		return Px.outline(img, Color("3a2a20")))

## รั้วไม้ไผ่
static func fence() -> ImageTexture:
	return _c("fence", func():
		var img := Px.blank(32, 14)
		var c := Color("d9b36a")
		for x in range(1, 32, 4):
			Px.r(img, x, 1, 2, 13, c); Px.r(img, x, 1, 1, 13, c.lightened(0.15))
		Px.r(img, 0, 4, 32, 2, c.darkened(0.15)); Px.r(img, 0, 9, 32, 2, c.darkened(0.15))
		return Px.outline(img, Color("5a4030")))

## นาข้าว (ปูซ้ำ)
static func paddy() -> ImageTexture:
	return _c("paddy", func():
		var img := Px.blank(32, 32)
		img.fill(Color("8fcf6a"))
		for y in range(0, 32, 4):
			for x in range(0, 32, 2):
				Px.p(img, x + (y / 4) % 2, y, Color("6fb04f"))
				Px.p(img, x + (y / 4) % 2, y + 1, Color("a6dd7a"))
		Px.noise(img, 0, 0, 32, 32, 0.06, 0.25, 9)
		return img)

## ผ้าตากบนราว
static func cloth(c: Color) -> ImageTexture:
	return _c("cloth_" + c.to_html(), func():
		var img := Px.blank(10, 12)
		Px.r(img, 0, 0, 10, 9, c)
		Px.r(img, 2, 9, 6, 3, c)
		Px.r(img, 0, 0, 10, 1, c.darkened(0.2))
		Px.r(img, 1, 3, 8, 1, c.lightened(0.2))
		return Px.outline(img, c.darkened(0.45)))

## ร่มแม่ค้า
static func umbrella(a: Color, b: Color) -> ImageTexture:
	return _c("umb_%s_%s" % [a.to_html(), b.to_html()], func():
		var img := Px.blank(34, 30)
		for x in 34:
			var t := absf(x - 16.5) / 16.5
			var top := int(2 + t * t * 8)
			Px.r(img, x, top, 1, 11 - top + 2, a if (x / 6) % 2 == 0 else b)
		Px.r(img, 16, 12, 2, 18, Color("5a5a66"))
		return Px.outline(img, Color("3a2a20")))

## ดอกไม้กระถาง/แปลงดอกไม้เล็ก ๆ
## ร่มถือ (กางอยู่เหนือหัว)
static func hand_umbrella() -> ImageTexture:
	return _c("hand_umbrella", func():
		var img := Px.blank(30, 24)
		var c := Color("4aa3e0")
		for y in 11:
			for x in 30:
				var nx := (x + 0.5 - 15.0) / 14.5
				var ny := (y + 0.5 - 11.0) / 10.5
				if nx * nx + ny * ny <= 1.0:
					Px.p(img, x, y, c if int((x + 3) / 6) % 2 else Color("fbfbf7"))
		for i in 5:
			Px.r(img, 2 + i * 6, 10, 3, 1, Color(0, 0, 0, 0))
		Px.r(img, 15, 0, 1, 2, Color("e8b84a"))
		Px.r(img, 15, 11, 1, 13, Color("6a4a30"))
		return Px.outline(img, Color("1d3a5a")))

static func flowers(c: Color = Color("e86a8a")) -> ImageTexture:
	return _c("flowers_" + c.to_html(), func():
		var img := Px.blank(18, 10)
		Px.ell(img, 9, 7, 8, 3, Color("4f9e62"))
		for f in [[3, 4], [7, 2], [11, 3], [15, 5], [9, 6], [5, 7]]:
			Px.r(img, f[0], f[1], 2, 2, c if f[0] % 2 else Color("ffd36b"))
		return Px.outline(img, Color("2b3a2a")))

## ตึกแถว / ร้านค้าเล็ก ๆ ด้านหน้า (ใช้ปิดขอบฉาก)
static func shopfront(c: Color, awn: Color, night: bool = false) -> ImageTexture:
	return _c("shopf_%s_%s_%s" % [c.to_html(), awn.to_html(), night], func():
		var img := Px.blank(32, 32)
		img.fill(c)
		Px.r(img, 4, 4, 10, 8, Color("ffd98a") if night else Color("9fc2de"))
		Px.r(img, 18, 4, 10, 8, Color("ffd98a") if night else Color("9fc2de"))
		Px.r(img, 0, 14, 32, 4, awn); Px.r(img, 0, 17, 32, 1, awn.darkened(0.25))
		Px.r(img, 3, 19, 26, 13, Color("ffe7b0") if night else Color("6a5a50"))
		for x in range(3, 29, 4):
			Px.r(img, x, 19, 1, 13, Color("8a7a70") if not night else Color("e0c080"))
		return img)


# ============================================================
# MMSE: เหรียญตรา Achievement ชั่วคราว · รูปห้าเหลี่ยมที่ผู้ป่วยวาด · ปฏิทิน ก.ค. 2569 · หน้าต่างฝนตก
# ============================================================
static func ach_badge(id: String, locked: bool = false) -> ImageTexture:
	return _c("ach_%s_%s" % [id, locked], func():
		var img := Px.blank(32, 32)
		var hue := float(abs(id.hash()) % 360) / 360.0
		var base := Color.from_hsv(hue, 0.45, 0.95) if not locked else Color("c3cfdb")
		var dark := base.darkened(0.3)
		Px.r(img, 9, 22, 5, 9, Color("d8453b") if not locked else Color("9aa8b4"))
		Px.r(img, 18, 22, 5, 9, Color("2f6fb8") if not locked else Color("9aa8b4"))
		Px.ell(img, 16, 14, 12, 12, dark)
		Px.ell(img, 16, 14, 10.5, 10.5, base)
		Px.ell(img, 16, 14, 7.5, 7.5, base.lightened(0.25))
		Px.ell(img, 13, 10, 2.5, 2, Color(1, 1, 1, 0.7))
		if locked:
			Px.r(img, 13, 13, 6, 5, Color("7b8a99")); Px.r(img, 14, 10, 4, 3, Color("7b8a99")); Px.r(img, 15, 11, 2, 2, base)
		return Px.outline(img, Color("2a2438")))

static func penta_drawing(kind: String) -> ImageTexture:
	return _c("pd_" + kind, func():
		var img := Px.blank(64, 36)
		Px.r(img, 0, 0, 64, 36, Color("fdfcf8"))
		var a := [Vector2i(4, 16), Vector2i(16, 6), Vector2i(28, 16), Vector2i(24, 30), Vector2i(8, 30)]
		var off: Vector2i = {"good": Vector2i(16, 0), "shaky": Vector2i(16, 0), "far": Vector2i(32, 0), "corner": Vector2i(24, 3), "quad": Vector2i(16, 0), "tri": Vector2i(21, 4)}.get(kind, Vector2i(16, 0))
		_poly(img, a, Vector2i.ZERO, kind == "shaky")
		if kind == "quad":
			_poly(img, [Vector2i(4, 16), Vector2i(16, 6), Vector2i(24, 30), Vector2i(8, 30)], off, false)
		else:
			_poly(img, a, off, kind == "shaky")
		return img)

static func _poly(img: Image, pts: Array, off: Vector2i, shaky: bool) -> void:
	var c := Color("3e3128")
	for i in pts.size():
		var a: Vector2i = pts[i] + off
		var b: Vector2i = pts[(i + 1) % pts.size()] + off
		if shaky:
			var m := (a + b) / 2 + Vector2i(1, -1)
			Px.line(img, a.x, a.y, m.x, m.y, c)
			Px.line(img, m.x, m.y, b.x, b.y, c)
		else:
			Px.line(img, a.x, a.y, b.x, b.y, c)

## ปฏิทินแขวนผนัง กรกฎาคม 2569 วงวันที่ 28 · kind "oct" = ตุลาคม 2569 วงวันที่ 26 (เคส 2)
static func mmse_calendar(kind: String = "") -> ImageTexture:
	if kind == "oct":
		return _mmse_calendar_oct()
	return _c("mmse_cal", func():
		var img := Px.blank(30, 34)
		Px.r(img, 0, 2, 30, 32, Color("fbfbf7"))
		Px.r(img, 0, 2, 30, 8, Color("d8556b"))
		Px.r(img, 6, 0, 2, 4, Color("5a5a66")); Px.r(img, 22, 0, 2, 4, Color("5a5a66"))
		Px.r(img, 4, 4, 22, 3, Color("fff4f6"))   # หัว "ก.ค. 2569"
		for row in 5:
			for col in 7:
				var n := row * 7 + col - 2
				if n < 1 or n > 31:
					continue
				var x := 2 + col * 4
				var y := 12 + row * 4
				Px.r(img, x, y, 2, 2, (Color("d8556b") if col == 0 else Color("5d6b7c")) if n != 28 else Color("d8453b"))
		Px.line(img, 9, 27, 13, 27, Color("d8453b")); Px.line(img, 9, 31, 13, 31, Color("d8453b"))
		Px.line(img, 9, 27, 9, 31, Color("d8453b")); Px.line(img, 13, 27, 13, 31, Color("d8453b"))
		return Px.outline(img, Color("5a4030")))

static func _mmse_calendar_oct() -> ImageTexture:
	return _c("mmse_cal_oct", func():
		var img := Px.blank(30, 34)
		Px.r(img, 0, 2, 30, 32, Color("fbfbf7"))
		Px.r(img, 0, 2, 30, 8, Color("e08a3c"))
		Px.r(img, 6, 0, 2, 4, Color("5a5a66")); Px.r(img, 22, 0, 2, 4, Color("5a5a66"))
		Px.r(img, 4, 4, 22, 3, Color("fff6ec"))   # หัว "ต.ค. 2569"
		for row in 5:
			for col in 7:
				var n := row * 7 + col - 3        # 1 ต.ค. 2569 = วันพฤหัสบดี
				if n < 1 or n > 31:
					continue
				var x := 2 + col * 4
				var y := 12 + row * 4
				Px.r(img, x, y, 2, 2, (Color("d8556b") if col == 0 else Color("5d6b7c")) if n != 26 else Color("d8453b"))
		Px.line(img, 5, 27, 9, 27, Color("d8453b")); Px.line(img, 5, 31, 9, 31, Color("d8453b"))
		Px.line(img, 5, 27, 5, 31, Color("d8453b")); Px.line(img, 9, 27, 9, 31, Color("d8453b"))
		Px.r(img, 25, 28, 3, 3, Color("f2c14e"))   # ดวงจันทร์เต็มดวง (ขึ้น 15 ค่ำ · ออกพรรษา)
		return Px.outline(img, Color("5a4030")))

## หน้าต่างปลายฝนต้นหนาว (ปลายตุลาคม): ฟ้าโปร่ง นาข้าวออกรวงเหลือง
static func cool_window() -> ImageTexture:
	return _c("cool_win", func():
		var img := Px.blank(48, 36)
		Px.r(img, 0, 0, 48, 36, Color("e8edf2"))
		for y in 32:
			Px.r(img, 2, 2 + y, 44, 1, Color("8cc2ea").lerp(Color("d9ecf7"), y / 32.0))
		Px.ell(img, 14, 8, 6, 2, Color("ffffff")); Px.ell(img, 33, 11, 7, 2, Color("f4f8fb"))
		Px.ell(img, 10, 26, 9, 7, Color("5f9a58")); Px.ell(img, 38, 27, 10, 6, Color("6aa35c"))
		Px.r(img, 2, 28, 44, 6, Color("d9b84a"))
		for x in range(3, 46, 3):
			Px.r(img, x, 27, 1, 2, Color("c79a2e"))
		Px.r(img, 23, 2, 2, 32, Color("e8edf2")); Px.r(img, 2, 17, 44, 2, Color("e8edf2"))
		return Px.outline(img, Color("7b8a99")))

## หน้าต่างโรงพยาบาลมองเห็นฝนตก ต้นไม้เขียว (ฤดูฝน)
static func rain_window() -> ImageTexture:
	return _c("rain_win", func():
		var img := Px.blank(48, 36)
		Px.r(img, 0, 0, 48, 36, Color("e8edf2"))
		Px.r(img, 2, 2, 44, 32, Color("9fb4c6"))
		for y in 32:
			Px.r(img, 2, 2 + y, 44, 1, Color("8fa6ba").lerp(Color("b6c8d6"), y / 32.0))
		Px.ell(img, 12, 26, 10, 8, Color("4f9e62")); Px.ell(img, 34, 28, 12, 7, Color("5fae5a")); Px.ell(img, 24, 30, 9, 5, Color("4a8f58"))
		Px.r(img, 2, 30, 44, 4, Color("6a9a6a"))
		var r := _rng(5)
		for i in 26:
			var x := r.randi_range(3, 44)
			var y := r.randi_range(3, 28)
			Px.line(img, x, y, x - 1, y + 3, Color(0.92, 0.96, 1.0, 0.8))
		Px.r(img, 23, 2, 2, 32, Color("e8edf2")); Px.r(img, 2, 17, 44, 2, Color("e8edf2"))
		return Px.outline(img, Color("7b8a99")))


# ============================================================
# อาหาร (กินทีละคำ: stage 0 = เต็ม … 3 = หมด) · หนัง · มือถือ · ห้องน้ำ
# ============================================================
static func meal(kind: String, stage: int) -> ImageTexture:
	return _c("meal_%s_%d" % [kind, stage], func():
		var left := 1.0 - clampf(stage / 3.0, 0.0, 1.0)
		match kind:
			"popcorn":
				var img := Px.blank(20, 24)
				for x in 16:
					Px.r(img, 2 + x, 8, 1, 16, Color("e0453a") if (x / 3) % 2 == 0 else Color("fbfbf7"))
				Px.r(img, 2, 8, 16, 2, Color("c0392b"))
				var n := int(round(14 * left))
				var r := _rng(7)
				for i in n:
					Px.ell(img, 4 + r.randi_range(0, 12), 8 - r.randi_range(0, 6), 2.2, 2.0, Color("fff3c4") if i % 3 else Color("f6d36a"))
				return Px.outline(img, Color("5a3030"))
			"icecream":
				var img := Px.blank(14, 24)
				for y in 12:
					var w := int(6 - y * 0.45)
					Px.r(img, 7 - w, 12 + y, w * 2, 1, Color("d9a35a") if (y % 3) else Color("b9833a"))
				var cols := [Color("f7a8c4"), Color("fff4d6"), Color("8a5a3a")]
				var scoops := int(ceil(3 * left))
				for i in scoops:
					Px.ell(img, 7, 10 - i * 4, 4.6, 3.4, cols[i])
				if scoops > 0:
					Px.p(img, 7, 10 - (scoops - 1) * 4 - 4, Color("e0453a"))
				return Px.outline(img, Color("5a3a2a"))
			"moo_ping":
				var img := Px.blank(20, 18)
				Px.ell(img, 10, 13, 9, 3.5, Color("fbfbf7")); Px.ell(img, 10, 12.5, 8, 2.6, Color("e9edf2"))
				var sticks := int(ceil(3 * left))
				for i in sticks:
					Px.line(img, 3 + i * 2, 12 - i, 17, 4 - i, Color("d9b36a"))
					Px.r(img, 7 + i * 2, 6 - i, 7, 3, Color("a5512e")); Px.r(img, 8 + i * 2, 6 - i, 5, 1, Color("c87444"))
				return Px.outline(img, Color("4a3030"))
			_:   # ข้าวกะเพราไข่ดาว ในกล่อง + ชาไทย
				var img := Px.blank(26, 18)
				Px.r(img, 1, 7, 18, 10, Color("fbfbf7")); Px.r(img, 1, 15, 18, 2, Color("dfe4ea"))
				if left > 0.0:
					var w := int(16 * left)
					Px.r(img, 2, 7, w, 6, Color("f6f3e8"))
					if left > 0.34:
						Px.r(img, 2, 7, mini(w, 9), 4, Color("8a4a2e"))
						Px.p(img, 4, 7, Color("3e8a3a")); Px.p(img, 7, 8, Color("3e8a3a"))
					if left > 0.67:
						Px.ell(img, 13, 8, 3.6, 2.6, Color("fbfbf7")); Px.ell(img, 13, 8, 1.6, 1.4, Color("f2b33a"))
				else:
					Px.p(img, 6, 9, Color("f6f3e8")); Px.p(img, 12, 10, Color("f6f3e8"))
				# ชาไทย
				Px.r(img, 20, 4, 5, 13, Color(0.95, 0.97, 1.0, 0.6))
				var tea := int(11 * maxf(left, 0.15))
				Px.r(img, 20, 17 - tea, 5, tea, Color("e88a3a"))
				Px.r(img, 23, 0, 1, 6, Color("e0453a"))
				return Px.outline(img, Color("4a4040"))
		return Px.blank(1, 1))

static func spoon() -> ImageTexture:
	return _c("spoon", func():
		var img := Px.blank(6, 14)
		Px.ell(img, 3, 3, 2.4, 2.8, Color("dfe6ee"))
		Px.r(img, 2, 5, 2, 9, Color("c3cfdb"))
		return Px.outline(img, Color("5a6070")))

## ภาพยนตร์สั้น (วาดเอง) — แนว: comedy · horror · romance · 8 เฟรม 64×34
static func movie_frame(genre: String, f: int) -> ImageTexture:
	return _c("mv_%s_%d" % [genre, f % 8], func():
		var img := Px.blank(64, 34)
		var t := (f % 8) / 8.0
		match genre:
			"horror":
				Px.r(img, 0, 0, 64, 34, Color("1a1830"))
				Px.ell(img, 52, 7, 5, 5, Color("e8e4c8"))
				Px.r(img, 0, 26, 64, 8, Color("24203a"))
				for i in 4:
					Px.r(img, 4 + i * 16, 14, 2, 12, Color("2e2a44")); Px.ell(img, 5 + i * 16, 13, 5, 4, Color("2e2a44"))
				var gx := 10.0 + 40.0 * t
				var ga := 0.35 + 0.6 * absf(sin(t * TAU))
				var gc := Color("2e2a44").lerp(Color(0.92, 0.94, 1.0), ga)   # ทึบเสมอ (ภาพบนจอใช้ alpha scissor)
				Px.ell(img, gx, 16, 6, 7, gc); Px.r(img, int(gx) - 6, 16, 12, 6, gc)
				Px.p(img, int(gx) - 2, 15, Color("1a1830")); Px.p(img, int(gx) + 2, 15, Color("1a1830"))
				if f % 8 == 5:   # ฟ้าแลบ: ผสมสีขาวทับทั้งภาพ
					for y in 34:
						for x in 64:
							img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color.WHITE, 0.35))
			"romance":
				Px.r(img, 0, 0, 64, 34, Color("f6b48a"))
				for y in 14:
					Px.r(img, 0, y, 64, 1, Color("f78fa0").lerp(Color("f6c48a"), y / 14.0))
				Px.ell(img, 32, 20, 8, 8, Color("ffe6a0"))
				Px.r(img, 0, 22, 64, 12, Color("5a8ac8"))
				for i in 6:
					Px.r(img, 4 + i * 10, 24 + (i % 2) * 3, 6, 1, Color("ffe6a0"))
				var d := int(10 - 7 * t)
				Px.r(img, 32 - d - 3, 14, 3, 8, Color("3a2a3a")); Px.ell(img, 32 - d - 1.5, 12, 2, 2, Color("3a2a3a"))
				Px.r(img, 32 + d, 14, 3, 8, Color("3a2a3a")); Px.ell(img, 32 + d + 1.5, 12, 2, 2, Color("3a2a3a"))
				if d <= 4:
					Px.ell(img, 32, 6, 3, 2.5, Color("e0453a")); Px.p(img, 32, 9, Color("e0453a"))
			_:   # comedy: แมวไล่ลูกบอลแล้วสะดุดกล่อง
				Px.r(img, 0, 0, 64, 34, Color("9fd8f5"))
				Px.ell(img, 12, 6, 7, 3, Color("fbfbf7")); Px.ell(img, 46, 8, 9, 3, Color("fbfbf7"))
				Px.r(img, 0, 26, 64, 8, Color("7cc46a"))
				var bx := 8.0 + 50.0 * t
				var by := 24.0 - absf(sin(t * TAU * 2.0)) * 10.0
				Px.ell(img, bx, by, 2.5, 2.5, Color("e0453a"))
				var cx := bx - 12.0
				Px.ell(img, cx, 23, 4.5, 3, Color("f2a33a")); Px.ell(img, cx + 4, 20, 2.6, 2.4, Color("f2a33a"))
				Px.p(img, int(cx) + 3, 17, Color("f2a33a")); Px.p(img, int(cx) + 6, 17, Color("f2a33a"))
				Px.r(img, int(cx) - 5, 20, 1, 3, Color("f2a33a"))
				Px.r(img, 44, 20, 8, 6, Color("c08a5a"))
				if f % 8 >= 6:
					Px.r(img, 40, 6, 12, 7, Color("fbfbf7")); Px.line(img, 42, 8, 49, 8, Color("3a3a3a")); Px.line(img, 42, 10, 47, 10, Color("3a3a3a"))
		return img)

## ฉากห้องน้ำ (ใช้ตอนอาบน้ำ) 120×90
static func bathroom() -> ImageTexture:
	return _c("bathroom", func():
		var img := Px.blank(120, 90)
		Px.r(img, 0, 0, 120, 90, Color("cfe8f3"))
		for y in range(0, 72, 10):
			Px.r(img, 0, y, 120, 1, Color("b4d6e6"))
		for x in range(0, 120, 10):
			Px.r(img, x, 0, 1, 72, Color("b4d6e6"))
		Px.r(img, 0, 72, 120, 18, Color("9fc6d8"))
		for x in range(0, 120, 8):
			Px.r(img, x, 72, 1, 18, Color("8ab4c8"))
		# ท่อ + ฝักบัว
		Px.r(img, 82, 4, 3, 22, Color("a9b4c2")); Px.r(img, 62, 4, 22, 3, Color("a9b4c2"))
		Px.r(img, 54, 6, 14, 5, Color("c9d2dc")); Px.r(img, 56, 11, 10, 1, Color("8a96a6"))
		# ชั้นวาง + ขวดแชมพู เป็ดยาง
		Px.r(img, 6, 30, 26, 2, Color("e8eef4"))
		Px.r(img, 9, 22, 5, 8, Color("f39bbd")); Px.r(img, 16, 24, 5, 6, Color("8fdcc2")); Px.r(img, 23, 25, 6, 5, Color("ffd36b"))
		Px.ell(img, 104, 80, 5, 3.4, Color("ffd34d")); Px.ell(img, 107, 76, 2.6, 2.4, Color("ffd34d")); Px.p(img, 109, 76, Color("f2a33a"))
		return img)

## ม่านห้องอาบน้ำ (บังตัวจากไหล่ลงไป)
static func curtain() -> ImageTexture:
	return _c("curtain", func():
		var img := Px.blank(92, 46)
		for x in 92:
			var c := Color("f7b9cf") if (x / 6) % 2 == 0 else Color("fbd3e1")
			Px.r(img, x, 0, 1, 46, c)
		for x in range(3, 92, 12):
			Px.ell(img, x, 18, 1.8, 1.8, Color("fff6fa")); Px.ell(img, x + 6, 32, 1.8, 1.8, Color("fff6fa"))
		for x in range(0, 92, 6):
			Px.r(img, x + 2, 0, 2, 2, Color("8a96a6"))
		return Px.outline(img, Color("c77894")))

static func water_drop() -> ImageTexture:
	return _c("water_drop", func():
		var img := Px.blank(2, 6)
		Px.r(img, 0, 0, 2, 6, Color(0.72, 0.88, 1.0, 0.85)); Px.r(img, 0, 0, 1, 3, Color(1, 1, 1, 0.9))
		return img)

## จอมือถือ (กรอบ) 44×80
static func phone_frame() -> ImageTexture:
	return _c("phone_frame", func():
		var img := Px.blank(44, 80)
		Px.r(img, 0, 0, 44, 80, Color("2b2b38"))
		Px.r(img, 3, 8, 38, 64, Color(0, 0, 0, 0))
		Px.r(img, 18, 3, 8, 2, Color("4a4a5a")); Px.ell(img, 22, 76, 3, 2, Color("4a4a5a"))
		return img)

## ม้านั่ง/เก้าอี้โรงหนัง (มองจากด้านหลัง)
static func cinema_seat(c: Color = Color("b8323a")) -> ImageTexture:
	return _c("cseat_%s" % c.to_html(), func():
		var img := Px.blank(20, 22)
		Px.r(img, 2, 0, 16, 14, c); Px.r(img, 2, 0, 16, 2, c.lightened(0.2)); Px.r(img, 3, 3, 14, 1, c.darkened(0.2))
		Px.r(img, 0, 8, 3, 10, c.darkened(0.3)); Px.r(img, 17, 8, 3, 10, c.darkened(0.3))
		Px.r(img, 2, 14, 16, 4, c.darkened(0.15))
		Px.r(img, 4, 18, 2, 4, Color("3a3a44")); Px.r(img, 14, 18, 2, 4, Color("3a3a44"))
		return Px.outline(img, Color("2a1418")))

## เป็ด (ว่ายน้ำ) · ปลาโดด
static func duck(f: int = 0) -> ImageTexture:
	return _c("duck_%d" % (f % 2), func():
		var img := Px.blank(14, 10)
		Px.ell(img, 7, 6, 6, 3, Color("fbfbf7")); Px.ell(img, 11, 3, 2.4, 2.4, Color("fbfbf7"))
		Px.r(img, 13, 3, 2, 1, Color("f2a33a")); Px.p(img, 11, 2, Color("2b2b38"))
		Px.r(img, 2, 8 + (f % 2), 10, 1, Color(0.7, 0.85, 1.0, 0.7))
		return Px.outline(img, Color("5a6070")))

static func ice_cart() -> ImageTexture:
	return _c("ice_cart", func():
		var img := Px.blank(34, 34)
		Px.r(img, 2, 14, 28, 14, Color("f6f7fa")); Px.r(img, 2, 14, 28, 3, Color("8ad0ff"))
		Px.r(img, 6, 19, 20, 6, Color("f7a8c4"))
		Px.ell(img, 8, 30, 3.5, 3.5, Color("3a3a44")); Px.ell(img, 24, 30, 3.5, 3.5, Color("3a3a44"))
		Px.r(img, 15, 0, 2, 14, Color("8a96a6"))
		for x in 22:
			Px.r(img, 5 + x, 2, 1, 4, Color("f39bbd") if (x / 3) % 2 == 0 else Color("fbfbf7"))
		Px.r(img, 30, 16, 3, 2, Color("8a96a6"))
		return Px.outline(img, Color("4a4a55")))
