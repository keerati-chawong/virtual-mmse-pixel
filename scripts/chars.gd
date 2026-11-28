class_name Chars
extends RefCounted
## ตัวละคร pixel art 24×40 วาดด้วยโค้ด — แต่งได้: ทรงผม สีผม สีผิว สีตา ชุด (กระโปรง/กางเกง)
## ทิศ: "down" (หันหน้า) · "up" (หันหลัง) · "side" (หันขวา — ซ้ายใช้ flip) · เฟรม 0 ยืน, 1–2 ก้าวเดิน

const W := 24
const H := 40

const SKINS := [
	{"name": "ขาวอมชมพู", "c": Color("f8dcc6"), "sh": Color("e8b9a0")},
	{"name": "ขาวเหลือง", "c": Color("f2c9a1"), "sh": Color("dca57e")},
	{"name": "สองสี", "c": Color("e2ae84"), "sh": Color("c78c62")},
	{"name": "ผิวแทน", "c": Color("c68d61"), "sh": Color("a56f47")},
	{"name": "ผิวเข้ม", "c": Color("93603e"), "sh": Color("74462b")},
]
const EYES := [
	{"name": "น้ำตาลเข้ม", "c": Color("4a2c20")},
	{"name": "ดำ", "c": Color("1f1d27")},
	{"name": "น้ำตาลอำพัน", "c": Color("b06a2a")},
	{"name": "เขียว", "c": Color("3a8f5c")},
	{"name": "ฟ้า", "c": Color("3f7fd0")},
	{"name": "เทา", "c": Color("707c8e")},
	{"name": "ม่วง", "c": Color("7d5cc0")},
]
const HAIR_COLORS := [
	{"name": "ดำ", "c": Color("2b2733"), "hi": Color("4d4860")},
	{"name": "น้ำตาลเข้ม", "c": Color("4b2f25"), "hi": Color("70483a")},
	{"name": "น้ำตาล", "c": Color("7c4c2e"), "hi": Color("a56d45")},
	{"name": "แดงเกาลัด", "c": Color("8f3b2b"), "hi": Color("bd5c40")},
	{"name": "บลอนด์", "c": Color("d6ad58"), "hi": Color("f1d68e")},
	{"name": "ชมพู", "c": Color("e08aab"), "hi": Color("f6bcd0")},
	{"name": "เทาหม่น", "c": Color("969cab"), "hi": Color("c7ccd6")},
	{"name": "น้ำเงิน", "c": Color("2f4a7e"), "hi": Color("5274b0")},
]
const HAIR_STYLES := [
	{"id": "short", "name": "สั้น"},
	{"id": "bob", "name": "บ๊อบ"},
	{"id": "long", "name": "ยาวตรง"},
	{"id": "pony", "name": "หางม้า"},
	{"id": "bun", "name": "มวยผม"},
	{"id": "twin", "name": "แกละสองข้าง"},
]
## ชุดที่เลือกได้ในตู้เสื้อผ้า (ชุดนอนใส่ตอนตื่นนอนเท่านั้น)
const OUTFITS := [
	{"id": "nurse", "name": "ชุดพยาบาล", "desc": "ขึ้นวอร์ด / ลงชุมชน"},
	{"id": "student", "name": "ชุดนักศึกษา", "desc": "เรียนที่คณะ"},
	{"id": "casual", "name": "ชุดเล่น", "desc": "วันว่าง เที่ยวเล่น"},
]

const OUTL := Color("2a2438")
const LASH := Color("2b1d18")
const BLUSH := Color("f2a39a")
const MOUTH := Color("b4735a")
const WHITE := Color("fbfcfd")
const WHITE_SH := Color("d5dee9")
const TRIM := Color("1f5fae")

static var _cache := {}


static func default_look() -> Dictionary:
	return {"hair": "bun", "hair_c": 0, "skin": 1, "eyes": 0, "outfit": "nurse", "bottom": "skirt"}

static func sig(l: Dictionary) -> String:
	return "%s|%d|%d|%d|%s|%s" % [l.get("hair", "bun"), l.get("hair_c", 0), l.get("skin", 1), l.get("eyes", 0), l.get("outfit", "nurse"), l.get("bottom", "skirt")]


static func frame(look: Dictionary, dir: String = "down", f: int = 0) -> ImageTexture:
	var key := sig(look) + "|" + dir + "|" + str(f)
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(draw(look, dir, f))
	return _cache[key]

## ภาพหน้าตรงครึ่งตัว (ใช้เป็นรูปในกล่องบทสนทนา)
static func portrait(look: Dictionary, expr: String = "normal") -> ImageTexture:
	var key := sig(look) + "|pt|" + expr
	if not _cache.has(key):
		var img := draw(look, "down", 0, expr)
		_cache[key] = ImageTexture.create_from_image(img.get_region(Rect2i(0, 0, W, 30)))
	return _cache[key]


# ============================================================
# วาด
# ============================================================
static func draw(l: Dictionary, dir: String, f: int, expr: String = "normal") -> Image:
	var img := Px.blank(W, H)
	var skin: Dictionary = SKINS[clampi(l.get("skin", 1), 0, SKINS.size() - 1)]
	var hc: Dictionary = HAIR_COLORS[clampi(l.get("hair_c", 0), 0, HAIR_COLORS.size() - 1)]
	var eye: Color = EYES[clampi(l.get("eyes", 0), 0, EYES.size() - 1)].c
	var style: String = l.get("hair", "bun")
	var outfit: String = l.get("outfit", "nurse")
	var bottom: String = l.get("bottom", "skirt")
	var o := _outfit_colors(outfit, bottom)
	var hair := {"c": hc.c, "hi": hc.hi, "sh": (hc.c as Color).darkened(0.32)}

	_hair_back(img, style, dir, hair)
	_legs(img, dir, f, skin, o)
	_torso(img, dir, f, skin, o)
	_head(img, dir, skin)
	if dir != "up":
		_face(img, dir, skin, eye, expr)
	_hair_front(img, style, dir, hair)
	if o.get("cap", false):
		_cap(img, dir)
	if o.get("helmet", false):
		_helmet(img, dir)
	img = Px.outline(img, OUTL)
	return img


static func _outfit_colors(outfit: String, bottom: String) -> Dictionary:
	match outfit:
		"nurse":
			return {"top": WHITE, "top_sh": WHITE_SH, "trim": TRIM, "sleeve": "short", "logo": true,
				"bottom": bottom, "low": WHITE, "low_sh": WHITE_SH, "legs": "sock", "sock": WHITE,
				"shoe": Color("f4f7fb"), "shoe_sh": Color("bfcad8"), "cap": bottom == "skirt", "collar": TRIM}
		"student":
			return {"top": WHITE, "top_sh": Color("d9e0ea"), "trim": Color("cfd8e4"), "sleeve": "short", "belt": true,
				"bottom": bottom, "low": Color("2c3247") if bottom == "skirt" else Color("23252f"), "low_sh": Color("1b1f2e"),
				"legs": "skin", "shoe": Color("2a2a33"), "shoe_sh": Color("15151b"), "collar": Color("cfd8e4"), "pin": true}
		"casual":
			return {"top": Color("ffd37a"), "top_sh": Color("e8ad52"), "trim": Color("ffe7b0"), "sleeve": "short", "print": true,
				"bottom": "shorts" if bottom == "skirt" else "pants", "low": Color("5b7fbf"), "low_sh": Color("43649e"),
				"legs": "skin", "shoe": Color("f6f7fa"), "shoe_sh": Color("e05a5a")}
		"pajama":
			return {"top": Color("a9d3f5"), "top_sh": Color("82b6e3"), "trim": Color("e6f3fd"), "sleeve": "long", "dots": true,
				"bottom": "pants", "low": Color("a9d3f5"), "low_sh": Color("82b6e3"), "legs": "skin",
				"shoe": Color("f7b4c8"), "shoe_sh": Color("de8aa6")}
		"rider":
			return {"top": Color("3bae5e"), "top_sh": Color("2b8a49"), "trim": Color("e8f6ec"), "sleeve": "long",
				"bottom": "pants", "low": Color("2f3442"), "low_sh": Color("20242f"), "legs": "skin",
				"shoe": Color("3a3f4d"), "shoe_sh": Color("22262f"), "helmet": true}
		"vendor":
			return {"top": Color("e85d4a"), "top_sh": Color("c64535"), "trim": Color("fbe3c8"), "sleeve": "short", "apron": true,
				"bottom": "pants", "low": Color("3b3f52"), "low_sh": Color("2a2d3c"), "legs": "skin",
				"shoe": Color("6b4a35"), "shoe_sh": Color("4c3324")}
		"dress":
			return {"top": Color("f3a6c0"), "top_sh": Color("d9849f"), "trim": Color("fff0f5"), "sleeve": "short",
				"bottom": "skirt", "low": Color("f3a6c0"), "low_sh": Color("d9849f"), "legs": "skin",
				"shoe": Color("8a5a44"), "shoe_sh": Color("6a4030")}
	return _outfit_colors("casual", bottom)


static func _head(img: Image, dir: String, s: Dictionary) -> void:
	var cx := 12.0 if dir != "side" else 12.5
	Px.ell(img, cx, 11.0, 6.7, 6.5, s.c)
	# เงาใต้คาง
	for x in range(7, 18):
		Px.p(img, x, 17, s.sh)
	Px.r(img, 10, 17, 4, 2, s.sh)
	if dir == "side":
		Px.p(img, 19, 13, s.c)   # จมูก
		Px.p(img, 19, 12, s.c)


static func _face(img: Image, dir: String, s: Dictionary, eye: Color, expr: String) -> void:
	var eye_d := eye.darkened(0.35)
	var happy := expr == "happy"
	if dir == "down":
		for ex: int in [8, 14]:
			if happy or expr == "closed":
				Px.p(img, ex, 12, LASH); Px.p(img, ex + 1, 12, LASH)
			else:
				Px.p(img, ex, 11, LASH); Px.p(img, ex + 1, 11, LASH)
				Px.p(img, ex, 12, Color.WHITE); Px.p(img, ex + 1, 12, eye)
				Px.p(img, ex, 13, eye); Px.p(img, ex + 1, 13, eye_d)
		Px.p(img, 7, 14, BLUSH); Px.p(img, 16, 14, BLUSH)
		if happy:
			Px.p(img, 11, 15, MOUTH); Px.p(img, 12, 15, MOUTH); Px.p(img, 11, 16, Color("e98a8a")); Px.p(img, 12, 16, Color("e98a8a"))
		elif expr == "oh":
			Px.p(img, 11, 15, MOUTH); Px.p(img, 12, 15, MOUTH); Px.p(img, 11, 16, MOUTH); Px.p(img, 12, 16, MOUTH)
		else:
			Px.p(img, 11, 15, MOUTH); Px.p(img, 12, 15, MOUTH)
	else:
		if happy or expr == "closed":
			Px.p(img, 15, 12, LASH); Px.p(img, 16, 12, LASH)
		else:
			Px.p(img, 15, 11, LASH); Px.p(img, 16, 11, LASH)
			Px.p(img, 15, 12, Color.WHITE); Px.p(img, 16, 12, eye)
			Px.p(img, 15, 13, eye); Px.p(img, 16, 13, eye_d)
		Px.p(img, 16, 14, BLUSH)
		Px.p(img, 17, 15, MOUTH)


static func _torso(img: Image, dir: String, f: int, s: Dictionary, o: Dictionary) -> void:
	var top: Color = o.top
	var sh: Color = o.top_sh
	var swing := 0 if f == 0 else (1 if f == 1 else -1)
	if dir == "side":
		Px.r(img, 9, 18, 7, 11, top)
		Px.r(img, 9, 18, 1, 11, sh)
		if o.get("apron", false):
			Px.r(img, 14, 20, 2, 9, Color("fbe3c8"))
		# แขน (ด้านหน้า) แกว่งตามก้าว
		var ax := 11 + swing
		var sleeve_len := 8 if o.sleeve == "long" else 4
		Px.r(img, ax, 19, 3, sleeve_len, sh)
		Px.r(img, ax + 1, 19, 2, sleeve_len, top)
		Px.r(img, ax, 19 + sleeve_len, 3, 8 - sleeve_len, s.c)
		Px.r(img, ax, 27, 3, 2, s.c)
		Px.r(img, ax, 19 + sleeve_len, 1, 10 - sleeve_len, s.sh)
		for y in range(19, 29):
			Px.p(img, ax - 1, y, sh.darkened(0.25))   # เส้นแบ่งแขนกับลำตัว
		if o.get("belt", false):
			Px.r(img, 9, 27, 7, 1, Color("2b2b35"))
		return
	# หน้าตรง / หันหลัง
	Px.r(img, 7, 18, 10, 11, top)
	Px.r(img, 7, 27, 10, 2, sh)
	Px.r(img, 16, 19, 1, 9, sh)
	if dir == "down":
		if o.has("collar"):
			Px.p(img, 10, 18, o.collar); Px.p(img, 13, 18, o.collar)
			Px.p(img, 10, 19, o.collar); Px.p(img, 13, 19, o.collar)
			Px.p(img, 11, 19, s.c); Px.p(img, 12, 19, s.c)
			Px.p(img, 11, 18, s.sh); Px.p(img, 12, 18, s.sh)
		if o.get("logo", false):
			Px.p(img, 14, 21, Color("3f86c8")); Px.p(img, 15, 21, Color("a5462e")); Px.p(img, 14, 22, Color("a5462e")); Px.p(img, 15, 22, Color("3f86c8"))
			for y in range(20, 28):
				Px.p(img, 12, y, WHITE_SH)   # กระดุม/แนวผ่าหน้า
			Px.r(img, 7, 27, 10, 1, TRIM)
		if o.get("pin", false):
			Px.p(img, 14, 21, Color("e0b23a"))
			for y in range(20, 27):
				if y % 2 == 0:
					Px.p(img, 12, y, Color("aab6c6"))
		if o.get("print", false):
			Px.ell(img, 12, 23, 2.2, 2.0, Color("ffffff"))
			Px.p(img, 11, 23, Color("e8705a")); Px.p(img, 13, 23, Color("e8705a")); Px.p(img, 12, 24, Color("e8705a"))
		if o.get("dots", false):
			for pt in [Vector2i(9, 21), Vector2i(14, 20), Vector2i(11, 25), Vector2i(15, 24), Vector2i(8, 26)]:
				Px.p(img, pt.x, pt.y, Color.WHITE)
		if o.get("apron", false):
			Px.r(img, 9, 21, 6, 8, Color("fbe3c8"))
			Px.r(img, 9, 20, 6, 1, Color("e6c9a8"))
		if o.get("helmet", false):
			Px.r(img, 11, 19, 2, 9, Color("e8f6ec"))
	if o.get("belt", false):
		Px.r(img, 7, 27, 10, 1, Color("2b2b35"))
		if dir == "down":
			Px.r(img, 11, 27, 2, 1, Color("e0b23a"))
	# แขนซ้าย-ขวา (แกว่งขึ้นลง 1px)
	var sl := 8 if o.sleeve == "long" else 4
	for side: int in [0, 1]:
		var ax := 5 if side == 0 else 17
		var dy := swing if side == 0 else -swing
		Px.r(img, ax, 19 + dy, 2, sl, top if side == 0 else sh)
		Px.p(img, ax + (0 if side == 0 else 1), 19 + dy, sh)
		if sl < 8:
			Px.r(img, ax, 19 + dy + sl, 2, 8 - sl, s.c)
		Px.r(img, ax, 27 + dy, 2, 2, s.c)
		Px.p(img, ax + (1 if side == 0 else 0), 28 + dy, s.sh)
		if o.get("logo", false) and sl < 8:
			Px.r(img, ax, 19 + dy + sl - 1, 2, 1, TRIM)   # ปลายแขนขลิบน้ำเงิน


static func _legs(img: Image, dir: String, f: int, s: Dictionary, o: Dictionary) -> void:
	var low: Color = o.low
	var low_sh: Color = o.low_sh
	var leg: Color = o.get("sock", s.c) if o.legs == "sock" else s.c
	var leg_sh: Color = WHITE_SH if o.legs == "sock" else s.sh
	var shoe: Color = o.shoe
	var shoe_sh: Color = o.shoe_sh
	var kind: String = o.bottom
	if dir == "side":
		# ขาหน้า/ขาหลังตามก้าว
		var a := 0 if f == 0 else (2 if f == 1 else -2)
		for k: int in [-1, 1]:
			var dx := a * k
			var x0 := 10 + (1 if k > 0 else 0) + dx / 2
			var col := leg if k > 0 else leg_sh
			var top_y := 29
			if kind == "pants":
				Px.r(img, x0, 29, 3, 8, low if k > 0 else low_sh)
			else:
				Px.r(img, x0, 29, 3, 8, col)
				if kind == "shorts":
					Px.r(img, x0, 29, 3, 3, low if k > 0 else low_sh)
			Px.r(img, x0, 37, 4, 2, shoe if k > 0 else shoe_sh)
			Px.p(img, x0 + 3, 38, shoe_sh)
		if kind == "skirt":
			Px.r(img, 8, 28, 9, 4, low)
			Px.r(img, 8, 31, 9, 1, low_sh)
			if o.has("trim") and o.get("logo", false):
				Px.r(img, 8, 31, 9, 1, TRIM)
		else:
			Px.r(img, 9, 28, 7, 2, low)
		return
	var ly := 1 if f == 1 else 0    # ขาซ้ายยก
	var ry := 1 if f == 2 else 0
	for side: int in [0, 1]:
		var x0 := 8 if side == 0 else 13
		var lift := ly if side == 0 else ry
		if kind == "pants":
			Px.r(img, x0 - 1, 29, 4, 8 - lift, low if side == 0 else low_sh)
		else:
			Px.r(img, x0, 29, 3, 8 - lift, leg if side == 0 else leg_sh)
			if kind == "shorts":
				Px.r(img, x0 - 1, 29, 4, 3, low if side == 0 else low_sh)
		Px.r(img, x0 - 1, 37 - lift, 4, 2, shoe)
		Px.r(img, x0 - 1, 38 - lift, 4, 1, shoe_sh)
	if kind == "skirt":
		Px.r(img, 7, 28, 10, 2, low)
		Px.r(img, 6, 30, 12, 3, low)
		Px.r(img, 6, 32, 12, 1, low_sh)
		Px.r(img, 15, 29, 3, 3, low_sh)
		if o.get("logo", false):
			Px.r(img, 6, 32, 12, 1, TRIM)
		if o.legs == "skin" and o.get("pin", false):
			for x in [8, 11, 14]:
				Px.p(img, x, 31, low_sh)   # จีบกระโปรง
	else:
		Px.r(img, 7, 28, 10, 2, low)
		if kind == "pants":
			Px.p(img, 11, 31, low_sh); Px.p(img, 12, 31, low_sh)


static func _cap(img: Image, dir: String) -> void:
	# หมวกพยาบาลสีขาว (ไม่มีขีด)
	var x0 := 8 if dir != "side" else 9
	Px.r(img, x0, 2, 8, 3, WHITE)
	Px.r(img, x0, 4, 8, 1, WHITE_SH)
	Px.r(img, x0 + 1, 1, 6, 1, WHITE)
	if dir == "down":
		Px.p(img, x0 + 3, 2, WHITE_SH); Px.p(img, x0 + 4, 2, WHITE_SH)


static func _helmet(img: Image, dir: String) -> void:
	var g := Color("3bae5e")
	Px.ell(img, 12, 8, 7.6, 6.2, g)
	Px.r(img, 4, 8, 16, 2, g.darkened(0.25))
	if dir == "down":
		Px.r(img, 7, 3, 10, 1, g.lightened(0.35))
	elif dir == "side":
		Px.r(img, 13, 9, 7, 2, Color("cfe3f5"))


# ---------- ผม ----------
static func _hair_back(img: Image, style: String, dir: String, h: Dictionary) -> void:
	var c: Color = h.c
	var sh: Color = h.sh
	match style:
		"long":
			if dir == "side":
				Px.r(img, 5, 10, 7, 17, sh); Px.r(img, 6, 10, 5, 16, c)
			else:
				Px.r(img, 4, 10, 16, 17, sh if dir == "down" else c)
				Px.r(img, 4, 26, 16, 1, sh)
		"pony":
			if dir == "side":
				Px.r(img, 3, 9, 4, 13, c); Px.r(img, 3, 9, 1, 13, sh); Px.r(img, 4, 21, 2, 2, sh)
			elif dir == "down":
				Px.r(img, 17, 8, 3, 12, sh)
		"twin":
			if dir == "side":
				Px.r(img, 5, 11, 4, 14, c); Px.r(img, 5, 11, 1, 14, sh)
			else:
				Px.r(img, 2, 10, 4, 14, c); Px.r(img, 18, 10, 4, 14, c)
				Px.r(img, 2, 10, 1, 14, sh); Px.r(img, 21, 10, 1, 14, sh)
				Px.r(img, 3, 23, 2, 2, sh); Px.r(img, 19, 23, 2, 2, sh)
		"bob":
			if dir != "side":
				Px.r(img, 4, 10, 16, 8, sh)


static func _hair_front(img: Image, style: String, dir: String, h: Dictionary) -> void:
	var c: Color = h.c
	var hi: Color = h.hi
	var sh: Color = h.sh
	if dir == "up":
		Px.ell(img, 12, 10.5, 7.1, 6.9, c)
		match style:
			"short":
				Px.r(img, 6, 14, 12, 3, c)
			"bob":
				Px.r(img, 4, 10, 16, 8, c); Px.r(img, 4, 17, 16, 1, sh)
			"long":
				Px.r(img, 4, 10, 16, 17, c); Px.r(img, 4, 26, 16, 1, sh)
				for y in range(12, 26, 3):
					Px.p(img, 9, y, sh); Px.p(img, 15, y + 1, sh)
			"pony":
				Px.r(img, 6, 14, 12, 3, c)
				Px.r(img, 10, 9, 4, 2, Color("e05a7a"))   # ยางรัดผม
				Px.r(img, 10, 11, 4, 12, c); Px.r(img, 10, 11, 1, 12, sh); Px.r(img, 11, 22, 2, 2, sh)
			"bun":
				Px.r(img, 6, 14, 12, 3, c)
				Px.ell(img, 12, 6.0, 3.4, 3.0, c); Px.p(img, 11, 5, hi)
				Px.r(img, 9, 8, 6, 1, sh)
			"twin":
				Px.r(img, 6, 14, 12, 3, c)
				Px.r(img, 2, 10, 4, 14, c); Px.r(img, 18, 10, 4, 14, c)
		Px.r(img, 9, 5, 3, 1, hi); Px.p(img, 8, 6, hi)
		return
	if dir == "side":
		# ครอบศีรษะด้านหลัง + หน้าผาก เว้นหน้า
		for y in range(3, 19):
			for x in range(4, 21):
				var nx := (x + 0.5 - 12.0) / 7.1
				var ny := (y + 0.5 - 10.4) / 6.9
				if nx * nx + ny * ny > 1.0:
					continue
				var face := x >= 13 and y >= 9
				if style == "short" and y > 15:
					continue
				if not face:
					Px.p(img, x, y, c)
		# หน้าม้า
		Px.r(img, 13, 6, 6, 3, c)
		Px.p(img, 18, 9, c); Px.p(img, 15, 9, c)
		Px.r(img, 9, 5, 4, 1, hi); Px.p(img, 14, 6, hi)
		Px.r(img, 12, 9, 2, 5, c)   # จอนหน้าหู
		match style:
			"bob":
				Px.r(img, 5, 10, 8, 8, c); Px.r(img, 5, 17, 8, 1, sh)
				Px.r(img, 12, 9, 2, 8, c)
			"long":
				Px.r(img, 5, 10, 8, 4, c)
			"bun":
				Px.ell(img, 7, 5.0, 3.0, 3.0, c); Px.p(img, 6, 4, hi)
			"pony":
				Px.r(img, 5, 7, 2, 2, Color("e05a7a"))
			"twin":
				Px.r(img, 6, 9, 2, 2, Color("e05a7a"))
		Px.p(img, 11, 12, sh)
		return
	# หน้าตรง
	for y in range(3, 11):
		for x in range(4, 21):
			var nx := (x + 0.5 - 12.0) / 7.2
			var ny := (y + 0.5 - 10.0) / 6.8
			if nx * nx + ny * ny <= 1.0:
				Px.p(img, x, y, c)
	# หน้าม้า (เว้นช่องให้เป็นปอย)
	for x in range(6, 18):
		var ln := 2 if (x % 3 == 0) else 1
		if style == "bob":
			ln = 2
		for y in range(9, 9 + ln):
			Px.p(img, x, y, c)
	Px.r(img, 5, 9, 2, 4, c); Px.r(img, 17, 9, 2, 4, c)
	Px.r(img, 8, 5, 4, 1, hi); Px.p(img, 7, 6, hi); Px.p(img, 13, 5, hi)
	match style:
		"short":
			Px.p(img, 5, 13, sh); Px.p(img, 18, 13, sh)
		"bob":
			Px.r(img, 4, 9, 3, 9, c); Px.r(img, 17, 9, 3, 9, c)
			Px.r(img, 4, 17, 3, 1, sh); Px.r(img, 17, 17, 3, 1, sh)
		"long":
			Px.r(img, 4, 9, 3, 15, c); Px.r(img, 17, 9, 3, 15, c)
			Px.p(img, 5, 16, sh); Px.p(img, 18, 18, sh)
		"pony":
			Px.r(img, 5, 9, 2, 5, c); Px.r(img, 17, 9, 2, 5, c)
		"bun":
			Px.ell(img, 12, 2.6, 3.0, 2.4, c); Px.p(img, 11, 1, hi)
			Px.r(img, 9, 4, 6, 1, sh)
		"twin":
			Px.r(img, 4, 9, 2, 2, Color("e05a7a")); Px.r(img, 18, 9, 2, 2, Color("e05a7a"))


# ============================================================
# NPC ประจำเรื่อง
# ============================================================
static func aoey() -> Dictionary:   # เอย
	return {"hair": "bob", "hair_c": 2, "skin": 1, "eyes": 2, "outfit": "nurse", "bottom": "skirt"}

static func namnao() -> Dictionary:  # น้ำหนาว
	return {"hair": "long", "hair_c": 0, "skin": 0, "eyes": 1, "outfit": "nurse", "bottom": "skirt"}

static func rider() -> Dictionary:
	return {"hair": "short", "hair_c": 0, "skin": 3, "eyes": 1, "outfit": "rider", "bottom": "pants"}

static func vendor(i: int) -> Dictionary:
	var styles := ["short", "bun", "pony", "short"]
	return {"hair": styles[i % 4], "hair_c": [0, 1, 0, 6][i % 4], "skin": [2, 3, 1, 4][i % 4], "eyes": 0, "outfit": "vendor", "bottom": "pants"}
