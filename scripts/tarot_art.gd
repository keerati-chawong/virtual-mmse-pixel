class_name TarotArt
extends RefCounted
## ลายไพ่ทาโรต์ pixel art 60×92 วาดด้วยโค้ด (หน้าไพ่ 10 ใบตาม Fate.CARDS + หลังไพ่)

const W := 60
const H := 92
const GOLD := Color("e8b84a")
const GOLD_L := Color("ffe39a")
const GOLD_D := Color("a87a2a")
const INK := Color("241636")


static func back() -> ImageTexture:
	return Px.cached("tarot_back", func():
		var img := _frame(Color("3b2168"))
		for y in range(6, H - 6):
			for x in range(6, W - 6):
				if (x + y) % 8 == 0 or (x - y + 80) % 8 == 0:
					Px.p(img, x, y, Color("553390"))
		Px.ell(img, 30, 46, 17, 17, GOLD_D); Px.ell(img, 30, 46, 16, 16, Color("2a1750"))
		_star(img, 30, 46, 13, GOLD)
		_star(img, 30, 46, 7, GOLD_L)
		Px.ell(img, 30, 46, 3, 3, Color("ff8fc0"))
		for c in [[30, 16], [30, 76]]:
			_moon(img, c[0], c[1], 6, GOLD, Color("3b2168"))
		for c in [[12, 13], [47, 13], [12, 78], [47, 78]]:
			_spark(img, c[0], c[1], GOLD_L)
		return img)


## upside = ไพ่กลับหัว (กลับเฉพาะภาพ เลขกับชื่อยังอ่านได้ตามปกติ)
static func face(id: String, upside: bool = false) -> ImageTexture:
	return Px.cached("tarot_%s_%s" % [id, upside], func():
		var img := Px.blank(W, H)
		match id:
			"calm": _calm(img)
			"rain": _tower(img)
			"teacher": _hierophant(img)
			"lucky": _wheel(img)
			"treat": _stars(img)
			"forgot": _fool(img)
			"grill": _empress(img)
			"movie": _moon_card(img)
			"park": _sun_card(img)
			_: _hermit(img)
		# ใส่กรอบทอง (ตัดภาพที่ล้นขอบ) + แถบบน/ล่างสำหรับเลขและชื่อไพ่
		var art := img.get_region(Rect2i(5, 15, 50, 60))
		if upside:
			art.rotate_180()
		img = _frame(Color("f7ecd4"))
		img.blit_rect(art, Rect2i(0, 0, 50, 60), Vector2i(5, 15))
		Px.r(img, 5, 15, 50, 1, GOLD_D); Px.r(img, 5, 74, 50, 1, GOLD_D)
		Px.r(img, 5, 5, 50, 10, Color("fbf3df")); Px.r(img, 5, 75, 50, 12, Color("fbf3df"))
		return img)


# ---------- ชิ้นส่วน ----------
static func _frame(fill: Color) -> Image:
	var img := Px.blank(W, H)
	Px.r(img, 1, 0, W - 2, H, INK); Px.r(img, 0, 1, W, H - 2, INK)
	Px.r(img, 1, 1, W - 2, H - 2, GOLD)
	Px.r(img, 1, 1, W - 2, 1, GOLD_L); Px.r(img, 1, 1, 1, H - 2, GOLD_L)
	Px.r(img, 1, H - 2, W - 2, 1, GOLD_D); Px.r(img, W - 2, 1, 1, H - 2, GOLD_D)
	Px.r(img, 4, 4, W - 8, H - 8, INK)
	Px.r(img, 5, 5, W - 10, H - 10, fill)
	return img

static func _sky(img: Image, top: Color, bot: Color) -> void:
	for y in range(15, 75):
		var t := (y - 15) / 60.0
		for x in range(5, 55):
			# ไล่สีเป็นขั้น + dither ให้ดูเป็น pixel art
			var s := t * 6.0 + (0.5 if (x + y) % 2 == 0 else 0.0)
			Px.p(img, x, y, top.lerp(bot, clampf(floorf(s) / 6.0, 0.0, 1.0)))

static func _star(img: Image, cx: float, cy: float, r: float, c: Color, n: int = 8) -> void:
	for y in range(int(cy - r) - 1, int(cy + r) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy)
			var a := fposmod(d.angle() + PI * 0.5, TAU / n) / (TAU / n)
			if d.length() <= lerpf(r, r * 0.4, 1.0 - absf(a * 2.0 - 1.0)):
				Px.p(img, x, y, c)

static func _spark(img: Image, x: int, y: int, c: Color) -> void:
	Px.p(img, x, y, Color.WHITE)
	for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		Px.p(img, x + d[0], y + d[1], c)

static func _moon(img: Image, cx: float, cy: float, r: float, c: Color, bg: Color) -> void:
	Px.ell(img, cx, cy, r, r, c)
	Px.ell(img, cx + r * 0.45, cy - r * 0.15, r * 0.78, r * 0.78, bg)

## คนยืนหันหน้า: เสื้อคลุมทรงสามเหลี่ยม
static func _figure(img: Image, cx: int, top: int, bottom: int, robe: Color, skin: Color, hair: Color, half: int = 9) -> void:
	for y in range(top + 9, bottom + 1):
		var t := float(y - top - 9) / maxf(1.0, bottom - top - 9)
		var w := int(lerpf(4.0, half, t))
		Px.r(img, cx - w, y, w * 2, 1, robe)
		Px.r(img, cx - w, y, 1, 1, robe.darkened(0.35)); Px.r(img, cx + w - 1, y, 1, 1, robe.darkened(0.35))
		Px.p(img, cx - 1, y, robe.lightened(0.18))
	Px.ell(img, cx, top + 5, 5.4, 5.4, hair)
	Px.ell(img, cx, top + 6, 3.8, 4.0, skin)
	Px.p(img, cx - 2, top + 6, INK); Px.p(img, cx + 1, top + 6, INK)
	Px.r(img, cx - 1, top + 8, 2, 1, Color("c8605a"))


# ---------- หน้าไพ่ ----------
static func _calm(img: Image) -> void:      # ความพอดี: เทวดาเทน้ำสองถ้วย
	_sky(img, Color("9fdcf0"), Color("fbe9c0"))
	Px.ell(img, 30, 30, 12, 12, Color("fff3c0"))
	Px.r(img, 5, 62, 50, 13, Color("7cc48a")); Px.ell(img, 30, 70, 20, 5, Color("6ab8e0"))
	for s in [-1, 1]:
		for i in 7:
			Px.ell(img, 30 + s * (9 + i * 1.7), 38 + i * 1.5, 3.2, 6.5 - i * 0.5, Color("ffffff") if i % 2 else Color("dbe6f6"))
	_figure(img, 30, 23, 66, Color("fbfbff"), Color("f2c9a1"), Color("e0a84a"), 10)
	Px.r(img, 20, 43, 7, 6, GOLD); Px.r(img, 34, 51, 7, 6, GOLD)
	for i in 9:
		Px.r(img, 26 + i, 45 + int(i * i * 0.08), 2, 2, Color("4aa8f0"))
	Px.r(img, 21, 44, 5, 1, GOLD_L); Px.r(img, 35, 52, 5, 1, GOLD_L)

static func _tower(img: Image) -> void:      # หอคอย: ฟ้าผ่า ฝนตก
	_sky(img, Color("241b44"), Color("6a5a92"))
	for c in [[14, 22, 9], [26, 19, 10], [42, 22, 11], [51, 25, 7]]:
		Px.ell(img, c[0], c[1], c[2], 5, Color("8a86a8"))
		Px.ell(img, c[0], c[1] - 1.5, c[2] - 2, 3, Color("aaa6c6"))
	for y in range(38, 75):
		var w := 8 + int((y - 38) * 0.06)
		Px.r(img, 28 - w, y, w * 2, 1, Color("a89a92"))
		Px.r(img, 28 + w - 4, y, 4, 1, Color("7f726e"))
		if y % 5 == 0:
			Px.r(img, 28 - w, y, w * 2, 1, Color("8c7e78"))
	for i in 4:
		Px.r(img, 19 + i * 5, 34, 3, 4, Color("a89a92"))
	Px.r(img, 25, 46, 5, 8, Color("ffd36b")); Px.r(img, 27, 46, 1, 8, INK)
	Px.ell(img, 22, 34, 4, 4, Color("ff8a3a")); Px.ell(img, 22, 33, 2, 3, Color("ffe07a"))
	var bolt := [[46, 20], [38, 30], [44, 30], [34, 42]]
	for i in 3:
		Px.line(img, bolt[i][0], bolt[i][1], bolt[i + 1][0], bolt[i + 1][1], Color("fff6b0"), 3)
	for i in 22:
		var x := 7 + (i * 17) % 46
		var y := 30 + (i * 11) % 38
		Px.line(img, x, y, x - 1, y + 4, Color("a8d0ff"))
	Px.r(img, 5, 71, 50, 4, Color("3a3058"))

static func _hierophant(img: Image) -> void:      # สังฆราช: ผู้รู้กับกุญแจ
	_sky(img, Color("c65a5a"), Color("f0c08a"))
	for x in [8, 45]:
		Px.r(img, x, 20, 7, 55, Color("d8d2c8")); Px.r(img, x + 5, 20, 2, 55, Color("a8a298"))
		Px.r(img, x - 2, 18, 11, 4, Color("f3eee4")); Px.r(img, x - 2, 70, 11, 5, Color("f3eee4"))
	_figure(img, 30, 27, 70, Color("b8323a"), Color("f2c9a1"), Color("d8d8e4"), 12)
	for i in 3:
		Px.r(img, 25 + i, 26 - i * 3, 10 - i * 2, 3, GOLD if i % 2 == 0 else GOLD_L)
	Px.r(img, 28, 40, 4, 30, Color("fbf3df")); Px.r(img, 29, 44, 2, 8, GOLD_D); Px.r(img, 27, 46, 6, 2, GOLD_D)
	for s in [-1, 1]:
		var kx: int = 30 + s * 9
		Px.ell(img, kx, 63, 3, 3, GOLD); Px.ell(img, kx, 63, 1.2, 1.2, INK)
		Px.r(img, kx - 1, 66, 2, 7, GOLD); Px.r(img, kx, 71, 3 * s if s > 0 else 2, 1, GOLD)

static func _wheel(img: Image) -> void:      # กงล้อโชคชะตา
	_sky(img, Color("3a6ac0"), Color("a8dcf4"))
	for c in [[13, 24], [47, 24], [13, 67], [47, 67]]:
		Px.ell(img, c[0], c[1], 6, 3.5, Color("fbfbff")); Px.ell(img, c[0] + 2, c[1] - 2, 3.5, 3, Color("fbfbff"))
	Px.ell(img, 30, 45, 21, 21, GOLD_D); Px.ell(img, 30, 45, 20, 20, GOLD)
	Px.ell(img, 30, 45, 16, 16, Color("5a3a9a"))
	var cs := [Color("e0574f"), Color("f2a33a"), Color("ffe07a"), Color("4fa65e"), Color("3f86d6"), Color("8a6fc4"), Color("e86a8a"), Color("6fd0c0")]
	for y in range(29, 62):
		for x in range(14, 47):
			var d := Vector2(x + 0.5 - 30, y + 0.5 - 45)
			if d.length() < 15.0:
				Px.p(img, x, y, cs[int(fposmod(d.angle() + 0.2, TAU) / (TAU / 8.0)) % 8])
	for i in 8:
		var a := TAU * i / 8.0 - 0.2
		Px.line(img, 30, 45, 30 + int(cos(a) * 16), 45 + int(sin(a) * 16), GOLD_L)
		Px.ell(img, 30 + cos(a + 0.39) * 18.5, 45 + sin(a + 0.39) * 18.5, 1.4, 1.4, Color("fff6d8"))
	Px.ell(img, 30, 45, 5, 5, GOLD_L); Px.ell(img, 30, 45, 3, 3, Color("ff6b9a"))
	for i in 5:
		Px.r(img, 26 + i, 18 + i, 9 - i * 2, 1, Color("e0453a"))

static func _stars(img: Image) -> void:      # ดวงดาว
	_sky(img, Color("1c2a66"), Color("6a7ad0"))
	_star(img, 30, 31, 12, GOLD_L)
	_star(img, 30, 31, 6, Color.WHITE)
	for c in [[12, 22], [48, 22], [10, 38], [50, 39], [20, 45], [42, 47], [15, 54]]:
		_spark(img, c[0], c[1], Color("cfe0ff"))
	Px.r(img, 5, 62, 50, 13, Color("3a8a6a")); Px.ell(img, 40, 71, 16, 5, Color("58b8ec")); Px.ell(img, 40, 71, 11, 2.6, Color("8ad8ff"))
	_figure(img, 22, 44, 70, Color("f7c0d0"), Color("f2c9a1"), Color("7c4c2e"), 7)
	Px.r(img, 28, 56, 5, 4, GOLD)
	for i in 8:
		Px.p(img, 33 + int(i * 0.5), 58 + i, Color("bfeaff")); Px.p(img, 34 + int(i * 0.5), 58 + i, Color("6fc8f4"))

static func _fool(img: Image) -> void:      # คนพเนจร
	_sky(img, Color("ffd05a"), Color("fff2c0"))
	Px.ell(img, 45, 25, 6, 6, Color("fffbe0"))
	for i in 5:
		Px.ell(img, 8 + i * 11, 66, 9, 13 - (i % 2) * 4, Color("a8bce0") if i % 2 else Color("bccdea"))
	for y in range(60, 75):
		Px.r(img, 5, y, 34 - int((y - 60) * 0.7), 1, Color("8a6a4a") if y > 62 else Color("6ab86a"))
	_figure(img, 25, 28, 58, Color("3fa06a"), Color("f2c9a1"), Color("4b2f25"), 7)
	Px.r(img, 19, 27, 13, 2, Color("e0574f")); Px.r(img, 22, 24, 7, 3, Color("e0574f")); Px.line(img, 30, 24, 35, 18, Color.WHITE, 2)
	Px.line(img, 29, 48, 44, 32, Color("6a4a30"), 2)
	Px.ell(img, 45, 32, 5, 5, Color("e0574f")); Px.p(img, 44, 30, Color.WHITE); Px.p(img, 46, 33, Color.WHITE)
	Px.r(img, 21, 58, 3, 3, Color("6a4a30")); Px.r(img, 27, 58, 3, 3, Color("6a4a30"))
	Px.ell(img, 12, 57, 4, 2.6, Color.WHITE); Px.ell(img, 16, 54, 2.4, 2.4, Color.WHITE); Px.p(img, 17, 54, INK); Px.r(img, 7, 53, 1, 4, Color.WHITE)
	# บัตรที่ร่วงอยู่ข้างหลัง
	Px.r(img, 44, 66, 9, 6, Color("fbfbff")); Px.r(img, 45, 67, 3, 3, Color("3f86d6")); Px.r(img, 49, 68, 3, 1, INK)

static func _empress(img: Image) -> void:      # จักรพรรดินี
	_sky(img, Color("f7a86a"), Color("ffe6a8"))
	for x in [9, 19, 41, 51]:
		Px.r(img, x - 1, 38, 2, 24, Color("7a5a3a")); Px.ell(img, x, 34, 6, 9, Color("5aa05a")); Px.ell(img, x - 1, 31, 3, 4, Color("7cc070"))
	Px.r(img, 5, 60, 50, 15, Color("e8b84a"))
	for i in 24:
		var wx := 6 + i * 2
		Px.line(img, wx, 74, wx + (i % 3) - 1, 62 + (i * 5) % 5, Color("c98a2a")); Px.p(img, wx + (i % 3) - 1, 61 + (i * 5) % 5, Color("fff0a0"))
	Px.r(img, 18, 36, 24, 34, Color("8a2a4a")); Px.r(img, 20, 38, 20, 30, Color("b84a6a")); Px.ell(img, 30, 36, 12, 6, Color("8a2a4a"))
	_figure(img, 30, 27, 71, Color("fbf6ee"), Color("f2c9a1"), Color("d8a848"), 12)
	for p in [[24, 60], [34, 58], [28, 66], [36, 67], [25, 52]]:
		Px.ell(img, p[0], p[1], 1.5, 1.5, Color("e0574f"))
	for i in 5:
		_spark(img, 22 + i * 4, 24 - (2 if i == 2 else (1 if i % 2 else 0)), GOLD_L)
	Px.ell(img, 42, 52, 4, 4, GOLD); Px.r(img, 41, 44, 2, 5, GOLD)

static func _moon_card(img: Image) -> void:      # พระจันทร์
	_sky(img, Color("161c4a"), Color("4a4a9a"))
	Px.ell(img, 30, 31, 13, 13, Color("5a5ab0"))
	Px.ell(img, 30, 31, 11, 11, Color("fff0b8")); Px.ell(img, 34, 29, 8.5, 9, Color("f3d888"))
	Px.p(img, 25, 30, INK); Px.p(img, 26, 30, INK); Px.r(img, 25, 35, 3, 1, Color("c8605a"))
	for i in 9:
		var a := PI * (0.05 + 0.9 * i / 8.0)
		Px.p(img, 30 + int(cos(a) * 17), 33 + int(sin(a) * 15), GOLD_L); Px.p(img, 30 + int(cos(a) * 17), 34 + int(sin(a) * 15), GOLD)
	for x in [6, 44]:
		Px.r(img, x, 44, 10, 26, Color("6a6a92")); Px.r(img, x + 7, 44, 3, 26, Color("50507a"))
		for k in 3:
			Px.r(img, x + k * 4, 41, 2, 3, Color("6a6a92"))
		Px.r(img, x + 4, 50, 2, 5, Color("ffd36b"))
	Px.r(img, 5, 64, 50, 11, Color("2f5a5a"))
	for y in range(56, 75):
		Px.r(img, 30 - int((y - 54) * 0.35), y, int((y - 54) * 0.7) + 1, 1, Color("d8c890"))
	for s in [[20, 62, Color("c98a5a"), 1], [40, 62, Color("a8a8c0"), -1]]:
		Px.ell(img, s[0], s[1] + 3, 4.5, 3, s[2]); Px.ell(img, s[0] + s[3] * 3, s[1] - 1, 2.6, 2.6, s[2])
		Px.p(img, s[0] + s[3] * 4, s[1] - 5, s[2]); Px.p(img, s[0] + s[3] * 2, s[1] - 5, s[2])
		Px.r(img, s[0] - 3, s[1] + 5, 1, 4, s[2]); Px.r(img, s[0] + 3, s[1] + 5, 1, 4, s[2])

static func _sun_card(img: Image) -> void:      # พระอาทิตย์
	_sky(img, Color("5ab8f0"), Color("d8f2ff"))
	_star(img, 30, 33, 18, Color("ffb83a"), 12)
	Px.ell(img, 30, 33, 10.5, 10.5, Color("ffd84a")); Px.ell(img, 29, 32, 8, 8, Color("ffe98a"))
	Px.r(img, 26, 32, 2, 2, INK); Px.r(img, 32, 32, 2, 2, INK); Px.r(img, 28, 37, 4, 1, Color("d8603a")); Px.p(img, 27, 36, Color("d8603a")); Px.p(img, 32, 36, Color("d8603a"))
	Px.r(img, 5, 60, 50, 15, Color("6abf5a")); Px.r(img, 5, 60, 50, 2, Color("8ad878"))
	for i in 5:
		var x := 10 + i * 10
		var y := 57 + (i % 2) * 4
		Px.r(img, x, y, 1, 74 - y, Color("3a8a4a"))
		Px.ell(img, x + 0.5, y, 4.4, 4.4, Color("ffc83a")); Px.ell(img, x + 0.5, y, 2, 2, Color("7a4a2a"))

static func _hermit(img: Image) -> void:      # ผู้สันโดษ
	_sky(img, Color("1e2a4e"), Color("6a86b0"))
	for c in [[10, 21], [24, 19], [49, 24], [14, 34], [52, 38]]:
		_spark(img, c[0], c[1], Color("a8c0e8"))
	for i in 3:
		for y in range(52 + i * 4, 75):
			var w := (y - 48 - i * 4)
			Px.r(img, 10 + i * 20 - w, y, w * 2, 1, Color("dbe6f6") if y < 58 + i * 4 else Color("8aa0c4"))
	_figure(img, 28, 28, 71, Color("6a7086"), Color("f2c9a1"), Color("565c72"), 11)
	Px.r(img, 25, 37, 7, 6, Color("eef0f6")); Px.r(img, 26, 43, 5, 3, Color("eef0f6"))
	Px.r(img, 16, 34, 2, 40, Color("8a6a42"))
	Px.ell(img, 43, 43, 9, 9, Color("8a8a7a")); Px.ell(img, 43, 43, 6.5, 6.5, Color("d8c070"))
	Px.r(img, 41, 39, 5, 8, Color("fff3a8")); Px.r(img, 40, 38, 7, 1, GOLD_D); Px.r(img, 40, 47, 7, 1, GOLD_D); Px.r(img, 43, 34, 1, 4, GOLD_D)
	Px.line(img, 34, 46, 42, 35, Color("565c72"), 2)
