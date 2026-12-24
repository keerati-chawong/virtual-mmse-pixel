class_name Tiles
extends RefCounted
## ลายพื้นผิวปูซ้ำ วาดตามหลัก pixel art (ดูที่มาใน tools/blender/ART_NOTES.md):
##   - ไม่โรยจุดสุ่มทีละพิกเซล: รายละเอียดทุกชิ้นเป็น "กลุ่มพิกเซล" (stamp) ที่ออกแบบรูปไว้ และเว้นที่ว่างระหว่างกลุ่ม
##   - สีน้อย: แต่ละผิวใช้ชุดสี 5 ขั้นจาก ramp() เท่านั้น เงาเลื่อนไปทางม่วงฟ้า แสงเลื่อนไปทางเหลือง
##   - ขนาดพิกเซลเท่ากันทั้งเกม: PPM = 24 พิกเซลต่อเมตร เท่ากับตัวละคร

const PPM := 24.0

## ชุดสี 5 ขั้นของสีหนึ่ง: D (เข้มสุด) d · (กลาง) l L (สว่างสุด)
static func ramp(c: Color) -> Dictionary:
	return {
		"D": Color(c.r * 0.60, c.g * 0.55, c.b * 0.68),
		"d": Color(c.r * 0.83, c.g * 0.80, c.b * 0.88),
		"o": c,
		"l": Color(minf(c.r * 1.09 + 0.02, 1), minf(c.g * 1.08 + 0.02, 1), minf(c.b * 1.02 + 0.01, 1)),
		"L": Color(minf(c.r * 1.18 + 0.05, 1), minf(c.g * 1.16 + 0.05, 1), minf(c.b * 1.04 + 0.03, 1)),
	}

static func _new(w: int, h: int, c: Color) -> Image:
	var img := Px.blank(w, h)
	img.fill(c)
	return img

static func _dot(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(posmod(x, img.get_width()), posmod(y, img.get_height()), c)

static func _run(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in h:
		for xx in w:
			_dot(img, x + xx, y + yy, c)

static func stamp(img: Image, rows: Array, x: int, y: int, pal: Dictionary) -> void:
	for j in rows.size():
		var s: String = rows[j]
		for i in s.length():
			if s[i] != ".":
				_dot(img, x + i, y + j, pal[s[i]])

## วาง stamp กระจายแบบเว้นระยะ (กลุ่มไม่ชนกัน) ลายต่อกันได้ทุกขอบ
static func strew(img: Image, stamps: Array, n: int, gap: float, seed_: int, pal: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var w := img.get_width()
	var h := img.get_height()
	var put: Array[Vector2] = []
	var tries := 0
	while put.size() < n and tries < n * 40:
		tries += 1
		var p := Vector2(r.randi() % w, r.randi() % h)
		var ok := true
		for q in put:
			var d := (p - q).abs()
			d = Vector2(minf(d.x, w - d.x), minf(d.y, h - d.y))
			if d.length() < gap:
				ok = false
				break
		if ok:
			put.append(p)
			stamp(img, stamps[(put.size() - 1) % stamps.size()], int(p.x), int(p.y), pal)


# ---------------------------------------------------------------- กลางแจ้ง
static func grass() -> Image:
	var p := ramp(Color("8fc767"))
	var img := _new(64, 64, p.o)
	strew(img, [["..lll...", "llllll..", ".llllll.", "...lll.."], ["..dddd..", ".dddddd.", "...ddd.."]], 6, 21, 3, p)
	strew(img, [["L..L", "l.ll", ".ld."], ["L...", "l.L.", "dl.."], [".L.", ".l.", "dld"], ["L.L", ".l."], ["d..d", ".dd."]], 26, 9.5, 14, p)
	return img

static func dirt() -> Image:
	var p := ramp(Color("d6b483"))
	var img := _new(64, 64, p.o)
	strew(img, [["....lllll...", ".lllllllll..", "...llllllll."], ["..dddddd....", "dddddddddd.."]], 6, 20, 5, p)
	strew(img, [["LL.", "ldd"], [".L.", "ldd", ".d."], ["ddddd."], ["ll", "dd"], ["..ddd", "dd..."]], 17, 11, 8, p)
	return img

static func soil() -> Image:
	var p := ramp(Color("8f684a"))
	var img := _new(32, 32, p.o)
	strew(img, [["LL.", "ldd"], ["ddd", ".dd"], ["ll", "dd"]], 8, 9, 4, p)
	return img

static func asphalt() -> Image:
	var p := ramp(Color("80869a"))
	var img := _new(64, 64, p.o)
	strew(img, [["..llllll..", "llllllllll", "...llllll."], [".ddddddd.", "ddddddddd", "..ddddd.."]], 5, 24, 9, p)
	strew(img, [["dd"], ["l", "l"], ["dd", ".d"], ["ll"]], 14, 13, 2, p)
	return img

## ทางเท้าแผ่นหินขนาดไม่เท่ากัน ขอบบนรับแสง ขอบล่างเป็นร่อง
static func paving(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(64, 64, p.o)
	var rows := [[24, 20, 20], [18, 26, 20], [22, 18, 24], [28, 16, 20]]
	var tone := [["o", "l", "o"], ["o", "o", "d"], ["l", "o", "o"], ["o", "d", "o"]]
	var chips := {1: [5, 9], 4: [12, 4], 6: [6, 5], 9: [16, 8]}
	var k := 0
	for j in 4:
		var x := j * 7
		for i in 3:
			var w: int = rows[j][i]
			var y := j * 16
			var t: Color = p[tone[j][i]] if tone[j][i] != "d" else p.o.lerp(p.d, 0.4)
			_run(img, x, y, w, 16, t)
			_run(img, x + 1, y, w - 5, 1, p.L if tone[j][i] == "l" else p.l)
			_run(img, x, y + 1, 1, 7, p.l)
			_run(img, x, y + 15, w, 1, p.d)
			_run(img, x + w - 1, y, 1, 16, p.d)
			if chips.has(k):
				stamp(img, ["dd.", ".dd"] if k % 2 else [".dd.", "dllD"], x + chips[k][0], y + chips[k][1], p)
			x += w
			k += 1
	return img

static func paddy() -> Image:
	var p := ramp(Color("7fbf66"))
	var img := _new(32, 32, Color("86b58a"))
	for j in 4:
		_run(img, 0, j * 8 + 7, 32, 1, Color("93c09a"))
		for i in 4:
			stamp(img, ["L.L", "l.l", "dld"] if (i + j) % 2 else [".L.", "l.l", ".d."], i * 8 + (j % 2) * 4, j * 8 + 2, p)
	return img


# ---------------------------------------------------------------- ผนัง/พื้นอาคาร
static func concrete(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(64, 64, p.o)
	strew(img, [["..llllllll..", "lllllllllll."], ["...ddddd", "dddddd.."]], 4, 28, 12, {"l": p.l, "d": p.o.lerp(p.d, 0.5)})
	strew(img, [["dd", ".d"], ["ddd"]], 5, 24, 31, {"d": p.o.lerp(p.d, 0.7)})
	return img

static func plaster(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(64, 64, p.o)
	strew(img, [["lllllll..", "..llllll."], [".ddddd", "ddd..."]], 4, 27, 17, {"l": p.l, "d": p.o.lerp(p.d, 0.4)})
	return img

## วอลเปเปอร์ลายทางกว้าง + ดอกเล็ก ๆ
static func wall(c: Color) -> Image:
	var p := ramp(c)
	var soft: Color = p.o.lerp(p.d, 0.28)
	var img := _new(32, 32, p.o)
	_run(img, 16, 0, 16, 32, p.o.lerp(p.l, 0.8))
	_run(img, 16, 0, 1, 32, soft)
	_run(img, 31, 0, 1, 32, soft)
	for q in [[6, 6], [22, 22]]:
		stamp(img, [".d.", "dld", ".d."], q[0], q[1], {"d": soft, "l": p.L})
	return img

static func floor_wood() -> Image:
	var tones := [Color("cb9c70"), Color("c39264"), Color("d2a67b")]
	var img := _new(64, 64, tones[0])
	var cuts := [[0, 38], [22, 52], [10, 44], [30, 60], [4, 34], [18, 50], [28, 58], [12, 46]]
	for j in 8:
		var y := j * 8
		for i in 2:
			var x0: int = cuts[j][i]
			var w: int = posmod(cuts[j][1 - i] - x0, 64)
			var p := ramp(tones[(j * 2 + i) % 3])
			_run(img, x0, y, w, 8, p.o)
			_run(img, x0 + 1, y, w - 7, 1, p.l)
			_run(img, x0, y + 7, w, 1, p.d)
			_run(img, x0, y, 1, 7, p.d)
			# เสี้ยนไม้: เส้นยาว 1–2 เส้นต่อแผ่น
			_run(img, x0 + 5 + (j * 3) % 7, y + 3, 9 + (i + j) % 6, 1, p.o.lerp(p.d, 0.55))
			if (i + j) % 3 == 0:
				_run(img, x0 + 14, y + 5, 7, 1, p.o.lerp(p.d, 0.55))
			if (j * 2 + i) in [3, 10]:
				stamp(img, [".dd.", "dDDd", ".dd."], x0 + w - 9, y + 2, p)
	return img

static func floor_tile(a: Color, b: Color) -> Image:
	var img := _new(32, 32, a)
	for j in 2:
		for i in 2:
			var p := ramp(a if (i + j) % 2 == 0 else b)
			var x := i * 16
			var y := j * 16
			_run(img, x, y, 16, 16, p.o)
			_run(img, x + 1, y + 1, 13, 1, p.L)
			_run(img, x + 1, y + 2, 1, 5, p.L)
			_run(img, x, y + 15, 16, 1, p.d)
			_run(img, x + 15, y, 1, 16, p.d)
	return img

static func brick(c: Color) -> Image:
	var img := _new(64, 32, ramp(c).D)
	var tone := ["o", "o", "l", "o", "d", "o", "o", "o", "d", "l", "o", "o", "o", "d", "o", "o", "l", "o", "o", "o", "o", "d", "o", "l"]
	var p := ramp(c)
	for j in 4:
		for i in 4:
			var x := i * 16 + (j % 2) * 8
			var y := j * 8
			_run(img, x, y, 15, 7, p[tone[j * 4 + i]])
			_run(img, x, y, 10 + (i * 3 + j) % 5, 1, p.L if tone[j * 4 + i] == "l" else p.l)
			_run(img, x + 2, y + 6, 13, 1, p.d)
	return img


# ---------------------------------------------------------------- ไม้ หลังคา ผ้า
static func wood(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(32, 32, p.o)
	for g in [[2, 3, 13], [18, 8, 10], [6, 13, 16], [24, 18, 9], [1, 22, 11], [15, 27, 14]]:
		_run(img, g[0], g[1], g[2], 1, p.d)
	for g in [[4, 4, 7], [20, 9, 6], [10, 14, 8], [17, 28, 7]]:
		_run(img, g[0], g[1], g[2], 1, p.l)
	stamp(img, [".dd.", "dDDd", ".dd."], 25, 1, p)
	return img

static func planks(c: Color) -> Image:
	var img := _new(32, 32, c)
	var tones := [1.0, 0.94, 1.03, 0.97]
	for i in 4:
		var p := ramp(Color(c.r * tones[i], c.g * tones[i], c.b * tones[i]))
		_run(img, i * 8, 0, 8, 32, p.o)
		_run(img, i * 8, 0, 1, 32, p.D)
		_run(img, i * 8 + 1, 0, 1, 32, p.l)
		_run(img, i * 8 + 4, (i * 9) % 32, 1, 12, p.d)
		_run(img, i * 8 + 6, (i * 13 + 6) % 32, 1, 7, p.d)
		stamp(img, ["D"], i * 8 + 3, 2, p)
		stamp(img, ["D"], i * 8 + 5, 2, p)
	return img

static func roof(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(32, 32, p.o)
	for j in 4:
		for i in 4:
			var x := i * 8 + (j % 2) * 4
			var y := j * 8
			_run(img, x, y, 8, 8, p.o if (i * 3 + j) % 5 else p.l)
			stamp(img, ["llllll.d", ".......d", ".......d", ".......d", ".......d", "d.....dd", "Dd...ddD", "DDdddDDD"], x, y, p)
	return img

static func zinc(c: Color) -> Image:
	var p := ramp(c)
	var img := _new(48, 32, p.o)
	for x in range(0, 48, 6):
		_run(img, x, 0, 1, 32, p.L)
		_run(img, x + 1, 0, 1, 32, p.l)
		_run(img, x + 4, 0, 1, 32, p.d)
		_run(img, x + 5, 0, 1, 32, p.D)
	_run(img, 0, 31, 48, 1, p.D)
	var rust := {"a": Color("b57a55"), "b": Color("94604a")}
	stamp(img, ["aa..", "aab.", ".ab.", ".b.."], 25, 22, rust)
	stamp(img, [".aa", "ab.", "b.."], 7, 27, rust)
	return img

static func sheet() -> Image:
	var p := ramp(Color("f1f4fa"))
	var img := _new(32, 32, Color("f4f7fb"))
	for g in [[3, 4, 14], [12, 15, 12], [22, 1, 9], [27, 18, 11]]:
		_run(img, g[0], g[1], 1, g[2], p.d.lerp(p.o, 0.45))
	return img


# ---------------------------------------------------------------- ลายบนโมเดล (เก็บเป็น "ขั้นสี" 0–4 ให้ model.gdshader ไล่สีเอง)
## 3 ช่อง ช่องละ 32×32: 0 = ไม้ · 1 = พุ่มใบ · 2 = เปลือกไม้
static func detail() -> Image:
	var g := {}
	for i in 5:
		g[["D", "d", "o", "l", "L"][i]] = Color(i / 4.0, 0, 0)
	var w := _new(32, 32, g.o)
	for q in [[2, 3, 13], [18, 9, 10], [6, 15, 16], [24, 21, 9], [3, 26, 12]]:
		_run(w, q[0], q[1], q[2], 1, g.d)
	for q in [[5, 4, 6], [20, 10, 5], [10, 16, 7]]:
		_run(w, q[0], q[1], q[2], 1, g.l)
	var f := _new(32, 32, g.d)
	var leaf := [[".oo.", "ooo.", "oo.d"], [".oo", "ooo", "d.o"]]
	strew(f, leaf, 30, 4.4, 2, g)
	strew(f, [[".ll.", "lll.", "ll.d"], [".ll", "llo", "do."], ["ll.", "lll", ".od"]], 17, 6.2, 5, g)
	strew(f, [["LL", "Ll"], [".L", "Ll"]], 7, 10, 8, g)
	strew(f, [["DD", ".D"], ["D.", "DD"]], 6, 10, 21, g)
	var b := _new(32, 32, g.o)
	for q in [[2, 0, 9], [9, 6, 12], [15, 20, 10], [22, 3, 11], [28, 16, 13], [5, 18, 9]]:
		_run(b, q[0], q[1], 1, q[2], g.d)
	for q in [[3, 2, 5], [16, 21, 6], [23, 5, 5]]:
		_run(b, q[0], q[1], 1, q[2], g.l)
	var img := Px.blank(96, 32)
	for i in 3:
		img.blit_rect([w, f, b][i], Rect2i(0, 0, 32, 32), Vector2i(i * 32, 0))
	return img
