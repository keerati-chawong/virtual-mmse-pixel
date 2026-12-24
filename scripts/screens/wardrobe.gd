class_name Wardrobe
extends Control
## ตู้เสื้อผ้า: แท็บ "ชุด" (ชุด + กระโปรง/กางเกง + หมวก รองเท้า เครื่องประดับ) · แท็บ "หน้าตา" (ทรงผม สีผม สีผิว สีตา)

signal done

var look: Dictionary
var preview: TextureRect
var dirs := [["down", false], ["side", false], ["up", false], ["side", true]]
var dir_i := 0
var walking := false
var _t := 0.0
var _f := 0
var outfit_row: HFlowContainer
var bottom_row: HBoxContainer
var hat_row: HFlowContainer
var shoe_row: HFlowContainer
var acc_row: HFlowContainer
var tab_clothes: VBoxContainer
var clothes_scroll: ScrollContainer
var _thumbs := {}          # รูปไอเท็มที่วาดแล้ว
var tab_face: VBoxContainer
var tab_btns: HBoxContainer
var tab := 0             # 0 = ชุดทำงานจริง · 1 = แฟชั่น · 2 = หน้าตา
var page_note: Label
var page_title: Label
var hair_row: HFlowContainer
var hair_c_row: HFlowContainer
var skin_row: HFlowContainer
var eye_row: HFlowContainer
var note: Label
var sex_row: HBoxContainer
var coin_lbl: Label
var buy_row: HBoxContainer
const SLOTS := ["outfit", "hat", "shoes", "acc"]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.modal(self)
	look = G.look.duplicate()
	if Chars.outfit_info(str(look.get("outfit", "nurse"))).get("cat", "work") == "fashion":
		tab = 1
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.6)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cc := FitCenter.new()
	add_child(cc)
	var p := UI.frame("panel", 20)
	cc.add_child(p)
	var main := UI.hbox(22)
	p.add_child(main)

	# ---------- กระจก/ตัวอย่าง ----------
	var left := UI.vbox(10)
	main.add_child(left)
	left.add_child(UI.heading("👗 ตู้เสื้อผ้า", 28))
	var mirror := PanelContainer.new()
	var ms := StyleBoxTexture.new()
	ms.texture = Px.cached("mirror_bg", func():
		var img := Px.blank(40, 60)
		for y in 60:
			Px.r(img, 0, y, 40, 1, Color("dff1fb").lerp(Color("f8e8f0"), y / 60.0))
		Px.ell(img, 20, 54, 14, 3, Color(0.4, 0.5, 0.7, 0.25))
		Px.line(img, 4, 14, 12, 4, Color(1, 1, 1, 0.8)); Px.line(img, 5, 20, 15, 8, Color(1, 1, 1, 0.6))
		return img)
	mirror.add_theme_stylebox_override("panel", ms)
	mirror.custom_minimum_size = Vector2(250, 290)
	preview = TextureRect.new()
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(Chars.W, Chars.H) * 6.4
	var pc := CenterContainer.new()
	pc.add_child(preview)
	mirror.add_child(pc)
	var mf := UI.frame("wood", 8)
	mf.add_child(mirror)
	left.add_child(mf)
	var rot := UI.hbox(8)
	rot.alignment = BoxContainer.ALIGNMENT_CENTER
	rot.add_child(UI.btn("⟲ หมุน", func(): dir_i = (dir_i + 1) % dirs.size(); _render(), "", 15))
	var wb := UI.btn("👟 เดินดู", Callable(), "", 15)
	wb.pressed.connect(func(): walking = not walking; wb.text = "⏸ หยุด" if walking else "👟 เดินดู")
	rot.add_child(wb)
	left.add_child(rot)
	sex_row = UI.hbox(8)
	sex_row.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(sex_row)
	coin_lbl = UI.head("", 20, Color("a8740c"))
	coin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(coin_lbl)

	# ---------- ตัวเลือก ----------
	var right := UI.vbox(5)
	right.custom_minimum_size.x = 660
	main.add_child(right)
	tab_btns = UI.hbox(8)
	right.add_child(tab_btns)
	# แท็บ 1: ชุด + ของแต่งตัว (เลื่อนขึ้นลงได้ถ้ายาวเกินจอ)
	clothes_scroll = ScrollContainer.new()
	clothes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clothes_scroll.custom_minimum_size.y = Touch.list_h(496, 165)
	right.add_child(clothes_scroll)
	tab_clothes = UI.vbox(5)
	tab_clothes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clothes_scroll.add_child(tab_clothes)
	page_note = UI.wrap(UI.label("", 15, UI.MUTED, true))
	tab_clothes.add_child(page_note)
	page_title = _section("ชุด")
	tab_clothes.add_child(page_title)
	outfit_row = UI.flow(6)
	tab_clothes.add_child(outfit_row)
	bottom_row = UI.hbox(8)
	bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(bottom_row)
	tab_clothes.add_child(_section("หมวก / ที่คาดผม"))
	hat_row = UI.flow(6)
	tab_clothes.add_child(hat_row)
	# รองเท้า + เครื่องประดับ อยู่แถวเดียวกัน (ประหยัดที่)
	var sa := UI.hbox(18)
	sa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sv1 := UI.vbox(5)
	sv1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv1.size_flags_stretch_ratio = 2.0
	sv1.add_child(_section("รองเท้า"))
	shoe_row = UI.flow(6)
	sv1.add_child(shoe_row)
	sa.add_child(sv1)
	var sv2 := UI.vbox(5)
	sv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv2.add_child(_section("เครื่องประดับ"))
	acc_row = UI.flow(6)
	sv2.add_child(acc_row)
	sa.add_child(sv2)
	tab_clothes.add_child(sa)
	# แท็บ 2: หน้าตา
	tab_face = UI.vbox(5)
	tab_face.custom_minimum_size.y = Touch.list_h(496, 165)   # สูงเท่าแท็บชุด หน้าต่างไม่กระโดด
	right.add_child(tab_face)
	tab_face.add_child(_section("ทรงผม"))
	hair_row = UI.flow(6)
	tab_face.add_child(hair_row)
	tab_face.add_child(_section("สีผม"))
	hair_c_row = UI.flow(6)
	tab_face.add_child(hair_c_row)
	var two := UI.hbox(28)
	var sv := UI.vbox(6)
	sv.custom_minimum_size.x = 250
	sv.add_child(_section("สีผิว"))
	skin_row = UI.flow(6)
	sv.add_child(skin_row)
	two.add_child(sv)
	var ev := UI.vbox(6)
	ev.custom_minimum_size.x = 320
	ev.add_child(_section("สีตา"))
	eye_row = UI.flow(6)
	ev.add_child(eye_row)
	two.add_child(ev)
	tab_face.add_child(two)
	note = UI.wrap(UI.label("", 15, UI.INK_2, true))
	right.add_child(note)
	var foot := UI.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_END
	buy_row = UI.hbox(8)
	buy_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(buy_row)
	foot.add_child(UI.btn("🎲 สุ่มหน้าตา", _random, "", 16))
	foot.add_child(UI.btn("✔ แต่งตัวเสร็จแล้ว", _finish, "ok", 18))
	right.add_child(foot)
	_rebuild()
	S.play("open")


func _section(t: String) -> Label:
	return UI.head(t, 17, UI.INK_2)


func _rebuild() -> void:
	for k in ["hat", "shoes", "acc"]:
		if not look.has(k):
			look[k] = "none" if k == "acc" else "auto"
	UI.clear(tab_btns)
	for i in 3:
		var b := UI.btn(["🩺 ชุดทำงานจริง", "👗 แฟชั่น", "💇 หน้าตา & ทรงผม"][i], func(): tab = i; _rebuild(), "", 16)
		if tab == i:
			b.add_theme_stylebox_override("normal", UI.tbox("slot_on", 12))
		tab_btns.add_child(b)
	clothes_scroll.visible = tab < 2
	tab_face.visible = tab == 2
	var cat := "work" if tab == 0 else "fashion"
	page_title.text = "ชุดทำงาน / ฝึกปฏิบัติ" if tab == 0 else "ชุดแฟชั่น (ใส่เที่ยว ตอนเย็น วันหยุด)"
	page_note.text = "ชุดตามระเบียบสำหรับขึ้นวอร์ด ลงชุมชน และเรียนที่คณะ — ใส่ให้ตรงกับเควสวันนี้" if tab == 0 else "ของแฟชั่นซื้อด้วย 🪙 เหรียญ ลองใส่ได้ก่อนซื้อ — ใส่ไปทำงานจริงไม่ได้นะ!"
	var male: bool = look.get("sex", "f") == "m"
	UI.clear(sex_row)
	for sx in [["f", "👩 ผู้หญิง"], ["m", "👨 ผู้ชาย"]]:
		var sb := UI.btn(sx[1], func(): _set_sex(sx[0]), "", 16)
		if look.get("sex", "f") == sx[0]:
			sb.add_theme_stylebox_override("normal", UI.tbox("slot_on", 12))
		sex_row.add_child(sb)
	coin_lbl.text = "🪙 %d เหรียญ" % Prof.coins()
	UI.clear(outfit_row)
	for o in Chars.OUTFITS:
		if (male and o.id == "dress") or o.get("cat", "work") != cat:
			continue
		var l := look.duplicate()
		l.outfit = o.id
		var b := _pic_btn(Chars.portrait(l), 1.3, o.name, _lock_text("outfit", o.id), look.outfit == o.id, true)
		b.custom_minimum_size = Vector2(104, 0)
		b.tooltip_text = o.desc
		b.pressed.connect(func(): look.outfit = o.id; _rebuild())
		outfit_row.add_child(b)
	UI.clear(bottom_row)
	bottom_row.visible = not male and tab < 2
	bottom_row.add_child(UI.label("แบบ:", 15, UI.INK_2, true))
	for bt in [["skirt", "กระโปรง"], ["pants", "กางเกง"]]:
		var label: String = bt[1]
		if look.outfit == "casual":
			label = "กางเกงขาสั้น" if bt[0] == "skirt" else "กางเกงยีนส์"
		var b := UI.btn(label, func(): look.bottom = bt[0]; _rebuild(), "", 14)
		if look.bottom == bt[0]:
			b.add_theme_stylebox_override("normal", UI.tbox("slot_on", 12))
		bottom_row.add_child(b)
	_opt_row(hat_row, Chars.HATS, "hat", cat)
	_opt_row(shoe_row, Chars.SHOES, "shoes", cat)
	_opt_row(acc_row, Chars.ACCS, "acc", cat)
	UI.clear(hair_row)
	for h in Chars.HAIR_STYLES:
		var l := look.duplicate()
		l.hair = h.id
		var b := _pic_btn(Chars.portrait(l), 2.0, h.name, "", look.hair == h.id, true)
		b.pressed.connect(func(): look.hair = h.id; _rebuild())
		hair_row.add_child(b)
	_swatches(hair_c_row, Chars.HAIR_COLORS, "hair_c")
	_swatches(skin_row, Chars.SKINS, "skin")
	_swatches(eye_row, Chars.EYES, "eyes")
	var ok := G.outfit_ok(look.outfit, G.quest())
	note.text = ("✔ " if ok else "💡 ") + "เควสวันนี้: %s — ควรใส่%s" % [G.place_info().name, G.outfit_hint(G.quest())]
	note.add_theme_color_override("font_color", UI.OK if ok else UI.WARN)
	_buy_bar()
	_render()


## ข้อความใต้ปุ่มของที่ยังไม่มี
func _lock_text(slot: String, id: String) -> String:
	if Prof.owns(slot, id):
		return ""
	var p := Prof.price(slot, id)
	return "🏆 Achievement" if p < 0 else "🔒 🪙%d" % p

## ของที่ลองใส่อยู่แต่ยังไม่มี → [[slot, id], ...]
func _unowned() -> Array:
	var out := []
	for sl in SLOTS:
		var id := str(look.get(sl, ""))
		if id != "" and id != "auto" and id != "none" and not Prof.owns(sl, id):
			out.append([sl, id])
	return out

## ปุ่มซื้อของที่กำลังลองใส่ (ซื้อทีเดียวทั้งชุด) + บอกรายการในบรรทัดโน้ต
func _buy_bar() -> void:
	UI.clear(buy_row)
	var un := _unowned()
	if un.is_empty():
		return
	var total := 0
	var names := []
	var ach_only := []
	for it in un:
		var p := Prof.price(it[0], it[1])
		var nm := Prof.item_name(it[0] + ":" + it[1])
		if p < 0:
			ach_only.append(nm)
		else:
			total += p
			names.append("%s 🪙%d" % [nm, p])
	var t := "👀 กำลังลองใส่: " + " · ".join(names)
	if ach_only.size():
		t += ("  ·  " if names.size() else "") + "🏆 ได้จาก Achievement: " + ", ".join(ach_only)
	note.text = t
	note.add_theme_color_override("font_color", UI.WARN)
	if total > 0:
		buy_row.add_child(UI.btn("🛒 ซื้อ 🪙%d" % total, _buy_all, "primary" if Prof.coins() >= total else "", 16))

func _buy_all() -> void:
	for it in _unowned():
		if Prof.price(it[0], it[1]) >= 0:
			_buy(it[0], it[1])

func _buy(slot: String, id: String) -> void:
	var err := Prof.buy(slot, id)
	if err != "":
		G.say(err)
		S.play("error")
	else:
		G.say("ซื้อ %s แล้ว! 👗" % Prof.item_name(slot + ":" + id))
		S.play("star")
	_rebuild()

func _set_sex(sx: String) -> void:
	if look.get("sex", "f") == sx:
		return
	look.sex = sx
	if sx == "m":
		look.bottom = "pants"
		if look.outfit == "dress":
			look.outfit = "casual"
		if look.hair in ["bun", "twin", "long", "pony"]:
			look.hair = "short"
		if look.hat in ["band"]:
			look.hat = "auto"
	else:
		if look.hair == "short":
			look.hair = "bun"
	_rebuild()


## แถวปุ่มตัวเลือกแบบข้อความ (หมวก รองเท้า เครื่องประดับ)
## แถวไอเท็ม (หมวก/รองเท้า/เครื่องประดับ): รูปตัวเราใส่ของชิ้นนั้น + ชื่อไอเท็มใต้รูป
func _opt_row(row: HFlowContainer, list: Array, key: String, cat: String = "") -> void:
	UI.clear(row)
	for it in list:
		if cat != "" and it.get("cat", "both") != "both" and it.cat != cat:
			continue
		var b := _pic_btn(_thumb(key, it.id), 1.7 if key != "shoes" else 2.4, it.name, _lock_text(key, it.id), str(look.get(key, "")) == it.id, true)
		b.custom_minimum_size = Vector2(92, 0)
		b.tooltip_text = it.get("desc", it.name)
		b.pressed.connect(func(): look[key] = it.id; _rebuild())
		row.add_child(b)


## รูปไอเท็ม: หมวก/เครื่องประดับ = ครึ่งบน (หัว) · รองเท้า = เท้า
func _thumb(key: String, id: String) -> Texture2D:
	var l := look.duplicate()
	l[key] = id
	var ck := Chars.sig(l) + "|th|" + key
	if not _thumbs.has(ck):
		var img := Chars.draw(l, "down", 0)
		var rect := Rect2i(0, 26, Chars.W, Chars.H - 26) if key == "shoes" else Rect2i(0, 0, Chars.W, 22)
		_thumbs[ck] = ImageTexture.create_from_image(img.get_region(rect))
	return _thumbs[ck]


func _pic_btn(t: Texture2D, k: float, title: String, sub: String, on: bool, vertical: bool = false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", UI.tbox("slot_on" if on else "slot", 8))
	b.add_theme_stylebox_override("hover", UI.tbox("choice_hover", 8))
	b.add_theme_stylebox_override("pressed", UI.tbox("slot_on", 8))
	var h: BoxContainer = UI.vbox(2) if vertical else UI.hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := UI.pix(t, k)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(img)
	var v := UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tl := UI.label(title, 14 if vertical else 15, UI.INK, true)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	if sub != "":
		var sl := UI.label(sub, 12, UI.MUTED)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sl)
	h.add_child(v)
	var m := UI.margin(h, 4 if vertical else 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	# ปุ่มกว้างพอดีชื่อ แล้วเนื้อหาอยู่กลางปุ่ม
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := func():
		var need := m.get_combined_minimum_size()
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, need.x), need.y)
	m.minimum_size_changed.connect(fit)
	fit.call_deferred()
	b.mouse_entered.connect(func(): S.play("hover"))
	b.pressed.connect(func(): S.play("click"))
	return b


func _swatches(row: HFlowContainer, list: Array, key: String) -> void:
	UI.clear(row)
	for i in list.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = list[i].name
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var on: bool = int(look[key]) == i
		var s := UI.box(list[i].c, UI.GOLD if on else UI.INK, 5 if on else 3, 0)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", UI.box((list[i].c as Color).lightened(0.15), UI.BRAND, 4, 0))
		b.add_theme_stylebox_override("pressed", s)
		b.mouse_entered.connect(func(): S.play("hover"))
		b.pressed.connect(func(): S.play("click"); look[key] = i; _rebuild())
		row.add_child(b)


func _render() -> void:
	var d: Array = dirs[dir_i]
	var f := 0
	if walking:
		f = [1, 0, 2, 0][_f % 4]
	preview.texture = Chars.frame(look, d[0], f)
	preview.flip_h = d[1]


func _process(delta: float) -> void:
	if walking:
		_t += delta
		if _t > 0.16:
			_t = 0
			_f += 1
			_render()


func _random() -> void:
	look.hair = Chars.HAIR_STYLES.pick_random().id
	look.hair_c = randi() % Chars.HAIR_COLORS.size()
	look.skin = randi() % Chars.SKINS.size()
	look.eyes = randi() % Chars.EYES.size()
	S.play("star")
	_rebuild()


func _finish() -> void:
	var un := _unowned()
	if not un.is_empty():
		G.say("ยังไม่ได้ซื้อ %s — ซื้อก่อน หรือเลือกชิ้นอื่นนะ" % Prof.item_name(un[0][0] + ":" + un[0][1]))
		S.play("error")
		return
	G.look = look
	S.play("ok")
	done.emit()
