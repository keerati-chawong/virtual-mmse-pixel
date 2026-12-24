class_name FilmArt
extends RefCounted
## ภาพหนังบนจอโปรเจกเตอร์ (ฉากดูหนังบนเตียง) 128×68 · 12 เฟรมต่อเรื่อง วาดด้วยโค้ด
## ตลก: แมวส้มไล่ไหมพรมแล้วมุดกล่อง · ผี: บ้านร้างคืนพระจันทร์เต็มดวง · รัก: สองคนที่ชายหาดตอนพระอาทิตย์ตก

const W := 128
const H := 68
const FRAMES := 12


static func frame(genre: int, f: int) -> ImageTexture:
	f %= FRAMES
	return Px.cached("film_%d_%d" % [genre, f], func():
		var img: Image = _bg(genre).duplicate()
		match genre:
			0: _comedy(img, f)
			1: _horror(img, f)
			_: _romance(img, f)
		return img)


static var _bgs := {}

## ฉากหลังที่ไม่ขยับ วาดครั้งเดียว
static func _bg(genre: int) -> Image:
	if _bgs.has(genre):
		return _bgs[genre]
	var img := Px.blank(W, H)
	match genre:
		0:
			_grad(img, 0, 46, Color("5db4e6"), Color("d3f0f7"), 6)
			for c in [[22, 12, 9], [30, 10, 7], [38, 13, 8], [92, 9, 8], [100, 7, 8], [109, 10, 9]]:
				Px.ell(img, c[0], c[1] + 1, c[2], 4, Color("bfe2f2"))
				Px.ell(img, c[0], c[1], c[2], 4, Color("fbfdff"))
			for c in [[10, 46, 22], [48, 48, 26], [96, 46, 30]]:
				Px.ell(img, c[0], c[1], c[2], 13, Color("8ccf9a"))
				Px.ell(img, c[0] - 4, c[1] - 3, c[2] * 0.6, 7, Color("a8dfae"))
			# บ้านกับรั้วไม้
			Px.r(img, 84, 20, 30, 28, Color("f3d9a8")); Px.r(img, 84, 20, 3, 28, Color("e0bd84"))
			for i in 9:
				Px.r(img, 80 + i, 19 - i, 38 - i * 2, 1, Color("c8553d") if i % 3 else Color("a8402e"))
			Px.r(img, 90, 27, 8, 8, Color("6fb6d6")); Px.r(img, 93, 27, 1, 8, Color("fbf6ea")); Px.r(img, 90, 31, 8, 1, Color("fbf6ea"))
			Px.r(img, 103, 31, 7, 17, Color("8a5a3a")); Px.p(img, 108, 40, Color("f2c14e"))
			for i in 16:
				Px.r(img, i * 5, 36, 4, 12, Color("fbf6ea")); Px.r(img, i * 5 + 3, 36, 1, 12, Color("d8cdb8")); Px.r(img, i * 5 + 1, 35, 2, 1, Color("fbf6ea"))
			Px.r(img, 0, 40, 80, 1, Color("d8cdb8"))
			Px.r(img, 0, 48, W, 20, Color("6fbf62")); Px.r(img, 0, 48, W, 1, Color("93d880"))
			Px.r(img, 0, 57, W, 11, Color("5aa852"))
			for i in 40:
				Px.p(img, (i * 37) % W, 50 + (i * 13) % 17, Color("8ad478"))
			for i in 7:
				Px.p(img, 6 + i * 19, 62 - (i % 3) * 3, Color("fff0a0")); Px.p(img, 7 + i * 19, 61 - (i % 3) * 3, Color("ff9ab8"))
		1:
			_grad(img, 0, 50, Color("0e1230"), Color("3d3a72"), 7)
			for i in 26:
				Px.p(img, (i * 41) % W, (i * 17) % 30, Color("aab4e8"))
			Px.ell(img, 98, 16, 13, 13, Color("3b3f78")); Px.ell(img, 98, 16, 11, 11, Color("f1ecc6"))
			Px.ell(img, 95, 13, 2.5, 2, Color("d8d1a2")); Px.ell(img, 102, 19, 3, 2.4, Color("d8d1a2")); Px.ell(img, 100, 11, 1.4, 1.2, Color("d8d1a2"))
			Px.ell(img, 30, 58, 50, 16, Color("201d3e")); Px.ell(img, 100, 60, 44, 13, Color("1a1834"))
			# บ้านร้าง
			var w := Color("2b2650")
			Px.r(img, 28, 24, 30, 24, w); Px.r(img, 50, 14, 12, 34, w.lightened(0.05)); Px.r(img, 28, 24, 2, 24, w.lightened(0.14)); Px.r(img, 50, 14, 2, 34, w.lightened(0.16))
			for i in 10:
				Px.r(img, 25 + i, 24 - i, 34 - i * 2, 1, Color("17142e"))
			for i in 8:
				Px.r(img, 48 + i, 14 - i, 16 - i * 2, 1, Color("17142e"))
			Px.r(img, 40, 38, 7, 10, Color("100e22"))
			# ต้นไม้แห้ง + ป้ายหลุม + รั้วเหล็ก
			var tr := Color("100e22")
			Px.line(img, 12, 58, 14, 30, tr, 3)
			for l in [[14, 40, 4, 28], [14, 36, 23, 24], [15, 31, 11, 20], [7, 32, 2, 30], [20, 28, 24, 29]]:
				Px.line(img, l[0], l[1], l[2], l[3], tr, 1)
			for x in [74, 88, 112]:
				Px.r(img, x, 47, 8, 10, Color("6a6a92")); Px.r(img, x + 1, 46, 6, 1, Color("6a6a92")); Px.r(img, x + 6, 47, 2, 10, Color("4c4c74")); Px.r(img, x + 2, 50, 3, 1, Color("4c4c74"))
			for i in 26:
				Px.r(img, i * 5, 57, 1, 11, tr)
			Px.r(img, 0, 59, W, 1, tr); Px.r(img, 0, 65, W, 1, tr)
		_:
			_grad(img, 0, 40, Color("6a3f8e"), Color("ffb36b"), 8)
			Px.ell(img, 64, 37, 15, 15, Color("ff9d5c")); Px.ell(img, 64, 37, 12.5, 12.5, Color("ffe08a"))
			for c in [[20, 14, 16], [30, 17, 13], [104, 12, 17], [94, 15, 11]]:
				Px.ell(img, c[0], c[1], c[2], 2.6, Color("e8819a")); Px.ell(img, c[0], c[1] - 1, c[2] * 0.7, 1.6, Color("ffc2a8"))
			Px.ell(img, 8, 40, 24, 7, Color("7a4a86")); Px.ell(img, 122, 40, 20, 5, Color("7a4a86"))
			Px.r(img, 0, 38, W, 18, Color("48589c"))
			for y in range(38, 56):
				Px.r(img, 0, y, W, 1, Color("d98a86").lerp(Color("48589c"), clampf((y - 38) / 9.0, 0, 1)))
			Px.r(img, 0, 55, W, 13, Color("c98f72")); Px.r(img, 0, 61, W, 7, Color("a96f5e"))
			var pt := Color("2c1d3e")
			for i in 34:
				Px.r(img, 113 - int(sin(i * 0.07) * 9), 24 + i, 3, 1, pt)
			for l in [[-18, 3], [-13, -8], [2, -11], [13, -5], [14, 6]]:
				for s in 9:
					var u := s / 8.0
					Px.r(img, 107 + int(l[0] * u), 24 + int(l[1] * u + u * u * 7), 3 - int(u * 2), 2, pt)
	_bgs[genre] = img
	return img


static func _grad(img: Image, y0: int, y1: int, a: Color, b: Color, steps: int) -> void:
	for y in range(y0, y1):
		for x in W:
			var s := float(y - y0) / (y1 - y0) * steps + (0.35 if (x + y) % 2 == 0 else 0.0)
			img.set_pixel(x, y, a.lerp(b, clampf(floorf(s) / steps, 0, 1)))


static func _comedy(img: Image, f: int) -> void:
	var t := f / float(FRAMES)
	var o := Color("f08a35")
	var d := Color("c9622a")
	# กล่องกระดาษ: 4 เฟรมสุดท้ายแมวมุดอยู่ข้างใน กล่องสั่น
	var hide := f >= 8
	var bx: int = 96 + ([0, 1, 0, -1][f % 4] if hide else 0)
	Px.ell(img, 22 + f * 9 if not hide else bx - 10, 60 - absf(sin(t * TAU * 2.0)) * (8 if not hide else 2), 3.4, 3.4, Color("d84a6a"))
	if not hide:
		var cx := 6 + f * 10
		var up := int(absf(sin(t * TAU * 1.5)) * 5)
		var cy := 55 - up
		Px.ell(img, cx, cy, 9, 5, d); Px.ell(img, cx, cy - 1, 9, 4.4, o)
		for s in 3:
			Px.r(img, cx - 5 + s * 4, cy - 5, 1, 4, d)
		Px.ell(img, cx + 9, cy - 5, 5.4, 4.8, o)
		for e in [6, 11]:
			Px.r(img, cx + e, cy - 11, 2, 3, o); Px.p(img, cx + e, cy - 12, o)
		Px.p(img, cx + 9, cy - 6, Color("2a1a20")); Px.p(img, cx + 12, cy - 6, Color("2a1a20")); Px.p(img, cx + 11, cy - 4, Color("ffb0b8"))
		Px.line(img, cx - 9, cy - 2, cx - 13, cy - 9 + (f % 2) * 2, o, 2)
		for l in ([[-6, -9], [5, 9]] if f % 2 else [[-3, -1], [2, 4]]):
			Px.line(img, cx + l[0], cy + 4, cx + l[1], cy + 8, d, 2)
	Px.r(img, bx - 11, 50, 23, 14, Color("c08a56")); Px.r(img, bx - 11, 50, 23, 2, Color("8e5f38")); Px.r(img, bx + 9, 50, 3, 14, Color("a87444")); Px.r(img, bx - 2, 52, 4, 12, Color("d8b078"))
	if hide:
		var pk := 3 if f < 11 else 0
		Px.ell(img, bx, 49 - pk, 6, 4.6, o)
		for e in [-4, 2]:
			Px.r(img, bx + e, 42 - pk, 2, 3, o)
		Px.p(img, bx - 2, 48 - pk, Color("2a1a20")); Px.p(img, bx + 2, 48 - pk, Color("2a1a20"))
		Px.r(img, bx - 11, 51, 23, 3, Color("c08a56"))
		for s in [[-16, 44], [16, 42], [-13, 38], [12, 36]]:
			Px.p(img, bx + s[0], s[1] - f % 3, Color("fff6c0"))


static func _horror(img: Image, f: int) -> void:
	var t := f / float(FRAMES)
	# หน้าต่างบ้านกะพริบ
	for w in [[33, 29, 0], [44, 29, 5], [54, 20, 8]]:
		var on: bool = (f + w[2]) % 7 > 2
		Px.r(img, w[0], w[1], 4, 6, Color("ffb84a") if on else Color("191632"))
		Px.r(img, w[0] + 1, w[1], 1, 6, Color("17142e"))
	# ผีผ้าขาวลอยข้ามจอ
	var gx := 122.0 - t * 76.0
	var gy := 36.0 + sin(t * TAU) * 4.0
	for y in 24:
		var half := 7.0 if y > 6 else sqrt(maxf(0.0, 49.0 - (7 - y) * (7 - y)))
		if y > 18:
			half = 7.0
		for x in range(int(-half), int(half) + 1):
			if y > 19 and int(x + 40 + f) % 5 < (y - 19):
				continue
			var base := Color("e6ebff") if x < 3 else Color("b4bde6")
			var px := int(gx) + x + int(sin(y * 0.4 + t * TAU) * 1.5)
			var py := int(gy) + y - 8
			if px >= 0 and px < W and py < H:
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(base, 0.86))
	for e in [-3, 1]:
		Px.r(img, int(gx) + e, int(gy) - 2, 2, 3, Color("17142e"))
	Px.r(img, int(gx) - 1, int(gy) + 3, 2, 3, Color("17142e"))
	# หมอกเลื้อยพื้น + ค้างคาว
	for i in 5:
		var fx := fposmod(i * 34.0 + t * 34.0, 170.0) - 20.0
		for y in range(58, 66):
			for x in range(int(fx) - 16, int(fx) + 16):
				if x >= 0 and x < W and Vector2((x - fx) / 16.0, (y - 62) / 4.0).length() < 1.0 and (x + y) % 2 == 0:
					img.set_pixel(x, y, Color("8088c0"))
	for b in [[70, 12], [82, 24]]:
		var bx: int = b[0] - f
		var wy := -2 if f % 2 else 1
		Px.r(img, bx, b[1], 2, 2, Color("0c0a1c")); Px.line(img, bx - 1, b[1], bx - 4, b[1] + wy, Color("0c0a1c")); Px.line(img, bx + 2, b[1], bx + 5, b[1] + wy, Color("0c0a1c"))
	if f == 9:
		for y in H:
			for x in W:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color("dfe6ff"), 0.45))


static func _romance(img: Image, f: int) -> void:
	var t := f / float(FRAMES)
	for i in 9:      # เงาพระอาทิตย์บนน้ำ
		var w := 11 - i + int(sin(t * TAU + i * 1.4) * 3)
		Px.r(img, 64 - w, 39 + i * 2, w * 2, 1, Color("ffe9a8"))
	for i in 6:      # คลื่นซัดฝั่ง
		Px.r(img, int(fposmod(i * 24 + t * 12, 140)) - 10, 53 + (1 if (i + f / 3) % 2 else 0), 16, 1, Color("ffe6da"))
	var d := maxi(0, 6 - f)                  # เดินเข้าหากัน แล้วยืนพิงกัน
	var c := Color("2c1d3e")
	for s in [-1, 1]:
		var x: int = 58 + s * (4 + d)
		var tall := 0 if s < 0 else 2
		Px.ell(img, x, 38 - tall, 3.6, 3.8, c)
		if s < 0:
			Px.r(img, x - 4, 37, 3, 8, c)      # ผมยาว
			for y in 14:
				Px.r(img, x - 2 - y / 4, 42 + y, 5 + y / 2, 1, c)
		else:
			Px.r(img, x - 3, 40, 7, 11, c); Px.r(img, x - 3, 50, 3, 9, c); Px.r(img, x + 1, 50, 3, 9, c)
		Px.r(img, x + (4 if s > 0 else -4), 38 - tall, 1, 2, Color("ffb36b"))
	Px.r(img, 57 - d, 45, 3 + d * 2, 2, c)   # จับมือ
	for x in [50, 66]:
		Px.r(img, x - 4, 59, 12, 1, Color("8a5650"))
	if d == 0:
		var h := 30 - (f - 6) * 3
		for k in [[0, 0, 1.0], [-9, 5, 0.6], [9, 6, 0.6]]:
			var r: float = 3.0 * k[2]
			var hx: float = 58 + k[0]
			var hy: float = h + k[1]
			Px.ell(img, hx - r * 0.8, hy, r, r, Color("ff5f82")); Px.ell(img, hx + r * 0.8, hy, r, r, Color("ff5f82"))
			for y in int(r * 2) + 1:
				Px.r(img, int(hx - (r * 1.8 - y * 0.9)), int(hy + y), int(maxf(1, (r * 1.8 - y * 0.9) * 2)), 1, Color("ff5f82"))
	for b in [[24, 22], [32, 26]]:           # นกนางนวล
		var wy := -2 if (f / 2) % 2 else 1
		Px.line(img, b[0] + f, b[1], b[0] + f - 3, b[1] + wy, c); Px.line(img, b[0] + f, b[1], b[0] + f + 3, b[1] + wy, c)
