class_name Px
extends RefCounted
## ตัวช่วยวาด pixel art ด้วยโค้ด + กรอบ UI + โลโก้คณะ (ไม่มีไฟล์ภาพภายนอกนอกจากโลโก้)

const OUT := Color("262b40")

static var _cache := {}

# ============================================================
# ตัวช่วยวาดบน Image
# ============================================================
static func blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

static func r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			p(img, xx, yy, c)

static func p(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color, th: int = 1) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		for t in th:
			p(img, x0 + t, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy

static func ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var nx := (xx + 0.5 - cx) / rx
			var ny := (yy + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				p(img, xx, yy, c)

## เส้นขอบรอบรูปทรง (เฉพาะด้านนอก) — ทำให้ดูเป็น pixel art ชัด ๆ บนพื้นหลังสว่าง
static func outline(img: Image, c: Color = OUT) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.1:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and img.get_pixel(q.x, q.y).a > 0.1:
					out.set_pixel(x, y, c)
					break
	return out

static func tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

static func cached(key: String, maker: Callable) -> ImageTexture:
	if not _cache.has(key):
		_cache[key] = tex(maker.call())
	return _cache[key]


## จุดสลับสี (dither) — ทำพื้นผิวให้ไม่เรียบโล้น
static func dither(img: Image, x: int, y: int, w: int, h: int, c: Color, every: int = 2) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if (xx + yy) % every == 0 and (yy % 2 == 0 or every == 2):
				p(img, xx, yy, c)

## สุ่มจุดเล็ก ๆ ให้พื้นผิวมีเนื้อ
static func noise(img: Image, x: int, y: int, w: int, h: int, amount: float, density: float, seed_: int = 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if rng.randf() < density and xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				var c := img.get_pixel(xx, yy)
				c = c.lightened(amount) if rng.randf() < 0.5 else c.darkened(amount)
				img.set_pixel(xx, yy, c)

## ผสมสีแบบโปร่งแสง (แสงจากหน้าต่าง เงา)
static func blend(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, img.get_pixel(x, y).blend(c))

static func ui_frame(kind: String) -> ImageTexture:
	return cached("ui_" + kind, func():
		var img := blank(12, 12)
		var o := Color("13233a")
		match kind:
			"dialog":
				r(img, 0, 0, 12, 12, Color("3f7fc4"))
				r(img, 1, 1, 10, 10, Color("fffdf6"))
				r(img, 2, 2, 8, 8, Color("a9d2f2"))
				r(img, 3, 3, 6, 6, Color("fffdf6"))
				p(img, 0, 0, Color(0, 0, 0, 0)); p(img, 11, 0, Color(0, 0, 0, 0)); p(img, 0, 11, Color(0, 0, 0, 0)); p(img, 11, 11, Color(0, 0, 0, 0))
			"paper":
				r(img, 0, 0, 12, 12, Color("5a3a22"))
				r(img, 1, 1, 10, 10, Color("fbf3e6"))
				r(img, 1, 10, 10, 1, Color("e2d3bd"))
				r(img, 10, 1, 1, 10, Color("e2d3bd"))
			"wood":
				r(img, 0, 0, 12, 12, Color("3b2414"))
				r(img, 1, 1, 10, 10, Color("9a6a42"))
				r(img, 1, 1, 10, 1, Color("c08b5c"))
				r(img, 1, 1, 1, 10, Color("b27f52"))
				r(img, 1, 10, 10, 1, Color("6e4629"))
				r(img, 10, 1, 1, 10, Color("6e4629"))
				r(img, 3, 3, 6, 6, Color("8a5d38"))
			"btn", "btn_hover", "btn_press", "btn_green", "btn_orange", "btn_gray", "btn_light":
				var base: Color = {"btn": Color("2f6fb8"), "btn_hover": Color("3f86d6"), "btn_press": Color("255c9c"),
					"btn_green": Color("2e9a62"), "btn_orange": Color("d9822b"), "btn_gray": Color("8b9bab"), "btn_light": Color("e9f2fa")}[kind]
				r(img, 0, 0, 12, 12, o)
				r(img, 1, 1, 10, 10, base)
				if kind != "btn_press":
					r(img, 1, 1, 10, 1, base.lightened(0.35))
					r(img, 1, 1, 1, 9, base.lightened(0.2))
					r(img, 1, 9, 10, 2, base.darkened(0.35))
				else:
					r(img, 1, 1, 10, 2, base.darkened(0.3))
				p(img, 0, 0, Color(0, 0, 0, 0)); p(img, 11, 0, Color(0, 0, 0, 0)); p(img, 0, 11, Color(0, 0, 0, 0)); p(img, 11, 11, Color(0, 0, 0, 0))
			"slot":
				r(img, 0, 0, 12, 12, Color("8fb3d1"))
				r(img, 1, 1, 10, 10, Color("e4f1fb"))
				r(img, 1, 1, 10, 1, Color("c5ddef"))
				r(img, 1, 1, 1, 10, Color("c5ddef"))
			"slot_on":
				r(img, 0, 0, 12, 12, Color("13233a"))
				r(img, 1, 1, 10, 10, Color("ffe08a"))
				r(img, 1, 1, 10, 1, Color("fff4c7"))
				r(img, 1, 10, 10, 1, Color("d9a93b"))
			"choice":
				r(img, 0, 0, 12, 12, Color(1, 1, 1, 0.0))
			"choice_hover":
				r(img, 0, 0, 12, 12, Color("dcefff"))
				r(img, 0, 0, 12, 1, Color("3f86d6")); r(img, 0, 11, 12, 1, Color("3f86d6"))
			_:  # panel
				r(img, 0, 0, 12, 12, o)
				r(img, 1, 1, 10, 10, Color("f4f8fb"))
				r(img, 1, 1, 10, 1, Color.WHITE)
				r(img, 1, 1, 1, 10, Color.WHITE)
				r(img, 1, 10, 10, 1, Color("c3d3e0"))
				r(img, 10, 1, 1, 10, Color("c3d3e0"))
				p(img, 0, 0, Color(0, 0, 0, 0)); p(img, 11, 0, Color(0, 0, 0, 0)); p(img, 0, 11, Color(0, 0, 0, 0)); p(img, 11, 11, Color(0, 0, 0, 0))
		img.resize(36, 36, Image.INTERPOLATE_NEAREST)
		return img)


# ============================================================
# โลโก้คณะพยาบาลศาสตร์ มข. — แปลงรูปจริงเป็น pixel
# ============================================================
static func logo_image() -> Image:
	var tex_res = load("res://assets/logo_nursing.png")
	var img: Image = tex_res.get_image() if tex_res else blank(8, 8)
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	# ตัดเฉพาะวงกลม (รูปต้นฉบับมีไอคอนกล้องติดมุมซ้ายล่าง)
	var w := img.get_width()
	var h := img.get_height()
	var cx := w * 0.5
	var cy := h * 0.5
	var rad := minf(w, h) * 0.5 - 2.0
	for y in h:
		for x in w:
			if Vector2(x - cx, y - cy).length() > rad:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var side := int(rad * 2)
	var out := img.get_region(Rect2i(int(cx - rad), int(cy - rad), side, side))
	return out

static func logo_tex() -> ImageTexture:
	return cached("logo_full", func(): return logo_image())

static func logo_pixel(size: int) -> ImageTexture:
	return cached("logo_px_%d" % size, func():
		var img := logo_image()
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		for y in size:
			for x in size:
				var c := img.get_pixel(x, y)
				c.a = 1.0 if c.a > 0.5 else 0.0
				img.set_pixel(x, y, c)
		return img)

