extends Control
## สรุปวัน → นอนหลับ → เริ่มวันใหม่

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("161a30")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stars := TextureRect.new()
	stars.texture = Px.cached("night_stars", func():
		var img := Px.blank(320, 180)
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		for i in 70:
			Px.p(img, rng.randi_range(0, 319), rng.randi_range(0, 179), Color(1, 0.95, 0.8, rng.randf_range(0.3, 1.0)))
		Px.ell(img, 270, 34, 12, 12, Color("fff3c4")); Px.ell(img, 276, 30, 10, 10, Color(0, 0, 0, 0))
		return img)
	stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stars.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stars.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	stars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stars)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var p := UI.frame("panel", 26)
	p.custom_minimum_size.x = 640
	cc.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	v.add_child(UI.title("🌙 จบวันที่ %d (วัน%s)" % [G.day, G.weekday()], 30, UI.GOLD))
	var h := UI.hbox(18)
	v.add_child(h)
	h.add_child(UI.pix(Chars.frame(G.cur_look(), "down", 0), 4.0))
	var info := UI.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var place_txt := "-"
	if G.place != "":
		place_txt = G.PLACES[G.place].full
		if G.place == G.quest():
			place_txt += "  ✔ ตรงตามเควส"
		else:
			place_txt += "  (ไม่ตรงกับตาราง)"
	var outfit_name := "ชุดนอน"
	for o in Chars.OUTFITS:
		if o.id == G.look.outfit and G.dressed:
			outfit_name = o.name
	var eve: String = {"grill": "กินหมูกะทะกับเอยและน้ำหนาว 🔥", "grab": "สั่ง Grab มากินที่ห้อง 🛵", "market": "เดินตลาดกังไนท์คนเดียว 🏮",
		"movie": "ดูหนังกับเอยและน้ำหนาว 🎬", "park": "เดินเล่นสวนสาธารณะริมบึง 🌳" + (" กับเพื่อน ๆ" if G.flags.get("with_friends", false) else " คนเดียว")}.get(G.evening, "-")
	var lines := "📍 ไปที่: [b]%s[/b]\n👗 ชุด: [b]%s[/b]\n🌇 ตอนเย็น: [b]%s[/b]" % [place_txt, outfit_name, eve]
	if G.flags.has("grill"):
		var g: Dictionary = G.flags.grill
		lines += "\n🔥 แข่งย่างหมูกะทะ: [b]%d คะแนน[/b] %s (สถิติดีที่สุด %d)" % [g.score[0], "— ชนะ! 🏆" if g.win else "", G.grill_best]
	if G.flags.has("market"):
		lines += "\n🏮 ซื้อของ %d อย่าง%s" % [G.flags.market.size(), " (มีหมูปิ้งฝากเอยด้วย 💕)" if G.flags.market.has("moo_ping") else ""]
	if G.flags.has("sheep"):
		lines += "\n🐑 นับแกะก่อนนอนได้ [b]%d ตัว[/b]" % G.flags.sheep
	lines += "\n💗 พลังใจ: [b]%d / 100[/b]" % G.mood
	info.add_child(UI.rich(lines, 18))
	var next_q: Dictionary = G.PLACES[G.WEEK[G.day % 7]]
	v.add_child(UI.rich("พรุ่งนี้ (วัน%s): %s %s" % [G.weekday(G.day + 1), next_q.icon, next_q.task], 16, UI.MUTED))
	var seen := Fate.upcoming(G.day + 1)
	if seen:
		v.add_child(UI.rich("🔮 " + "\n🔮 ".join(seen.slice(0, 3)), 16, UI.LILAC))
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(UI.btn("กลับหน้าแรก", func():
		_next_day()
		G.goto("title"), "", 16))
	row.add_child(UI.btn("😴 นอนหลับ → เริ่มวันใหม่", func():
		_next_day()
		G.goto("dorm", {"mode": "morning"}), "primary", 20))
	v.add_child(row)
	G.diary.append({"day": G.day, "place": G.place, "evening": G.evening, "mood": G.mood})


var _advanced := false

func _next_day() -> void:
	if _advanced:
		return
	_advanced = true
	G.start_day(true)
	G.add_mood(5)
	G.save()
