class_name LoginPanel
extends Control
## หน้าต่างเข้าสู่ระบบ / สมัครใหม่ (เปิดทับหน้าแรก) — ชื่อ + PIN ตัวเลข · ช่องเพิ่มเติมตั้งได้ใน data/login_config.json
## ข้อมูลไปเก็บที่ Google Sheet ผ่าน Acc (scripts/account.gd)

signal done

var tab := "login"          # login · register
var nick: LineEdit
var pin: LineEdit
var pin2: LineEdit
var remember: CheckBox
var carry: CheckBox         # เอาความคืบหน้าเดิมในเครื่องมาใช้ต่อ (ตอนสมัคร)
var status: Label
var submit: Button
var tab_btns := {}
var extra_inputs := {}      # key → LineEdit / OptionButton
var body: VBoxContainer
var busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color(0.08, 0.1, 0.2, 0.55)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	if DisplayServer.is_touchscreen_available():   # คีย์บอร์ดบนจอกินครึ่งล่าง → วางหน้าต่างชิดขอบบน
		cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		cc.offset_top = 8
	var p := UI.frame("panel", 22)
	p.custom_minimum_size.x = 560
	cc.add_child(p)
	var v := UI.vbox(8 if DisplayServer.is_touchscreen_available() else 12)   # จอมือถือเตี้ย → ชิดกว่า
	p.add_child(v)
	v.add_child(UI.title("🔒 เข้าสู่ระบบ", 30, UI.GOLD))

	var tabs := UI.hbox(8)
	for t in [["login", "เข้าสู่ระบบ"], ["register", "สมัครใหม่"]]:
		var b := UI.btn(t[1], _set_tab.bind(t[0]), "", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_btns[t[0]] = b
		tabs.add_child(b)
	v.add_child(tabs)

	body = UI.vbox(10)
	v.add_child(body)

	status = UI.wrap(UI.label("", 16, UI.WARN, true))
	status.visible = false
	v.add_child(status)

	submit = UI.btn("เข้าสู่ระบบ", _submit, "primary", 22)
	submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UI.hbox(10)
	row.add_child(submit)
	v.add_child(row)
	if Acc.allow_guest():
		var g := UI.btn("เล่นโดยไม่ล็อกอิน", _guest, "", 16)
		row.add_child(g)

	var note := "ถ้าชื่อซ้ำกับเพื่อน เติมนามสกุลหรือตัวเลขต่อท้ายได้\n[b]อย่าใช้รหัส ATM หรือรหัสผ่านจริงเป็น PIN[/b]"
	if Acc.online():
		note = "ข้อมูลบัญชีและความคืบหน้าเก็บใน Google Sheet ของทีม เล่นต่อเครื่องอื่นได้\n" + note
	else:
		note = "[color=#d9822b][b]โหมดทดลอง:[/b] ยังไม่ได้เชื่อม Google Sheet บัญชีเก็บไว้ในเครื่องนี้เท่านั้น[/color]\n" + note
	v.add_child(UI.rich(note, 14, UI.MUTED))
	_set_tab("register" if Acc.last_nick == "" else "login")


func _set_tab(t: String) -> void:
	if busy:
		return
	tab = t
	for k in tab_btns:
		var b: Button = tab_btns[k]
		b.disabled = k == t
		b.add_theme_color_override("font_disabled_color", UI.BRAND if k == t else UI.MUTED)
		b.add_theme_stylebox_override("disabled", UI.tbox("slot_on" if k == t else "btn_gray", 12))
	var old_nick := nick.text if nick else Acc.last_nick
	UI.clear(body)
	extra_inputs.clear()
	nick = _field("ชื่อ", "ชื่อจริงหรือชื่อเล่น", false)
	nick.text = old_nick
	nick.max_length = 24
	pin = _field("PIN (ตัวเลข %s หลัก)" % _pin_len(), "••••", true)
	pin2 = null
	if t == "register":
		pin2 = _field("ยืนยัน PIN อีกครั้ง", "••••", true)
		for f in Acc.extra_fields():
			_extra(f)
	carry = null
	var old := Acc.guest_summary() if t == "register" else ""
	if old != "":
		carry = _check("ใช้ความคืบหน้าเดิมในเครื่องนี้ต่อ (%s)" % old)
	remember = _check("จำฉันไว้ในเครื่องนี้ (ไม่ต้องติ๊กถ้าใช้เครื่องร่วมกับคนอื่น)")
	submit.text = "เข้าสู่ระบบ" if t == "login" else "สมัครและเริ่มเล่น"
	_say("")
	(nick if nick.text == "" else pin).grab_focus.call_deferred()


func _check(text: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = true
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 16)
	for st in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(st, UI.INK)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		c.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	c.add_theme_constant_override("h_separation", 10)
	c.add_theme_icon_override("checked", _box_icon(true))
	c.add_theme_icon_override("unchecked", _box_icon(false))
	body.add_child(c)
	return c


func _box_icon(on: bool) -> ImageTexture:
	var img := Px.blank(12, 12)
	Px.r(img, 0, 0, 12, 12, UI.INK)
	Px.r(img, 1, 1, 10, 10, UI.BRAND if on else Color.WHITE)
	if on:
		for q in [[3, 5], [4, 6], [5, 7], [6, 6], [7, 5], [8, 4]]:
			Px.r(img, q[0], q[1], 1, 2, Color.WHITE)
	img.resize(24, 24, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


func _pin_len() -> String:
	return str(Acc.cfg.pin_min) if Acc.cfg.pin_min == Acc.cfg.pin_max else "%d–%d" % [Acc.cfg.pin_min, Acc.cfg.pin_max]


func _row(label_text: String) -> HBoxContainer:
	var row := UI.hbox(10)
	var l := UI.label(label_text, 17, UI.INK, true)
	l.custom_minimum_size.x = 190
	row.add_child(l)
	body.add_child(row)
	return row


func _field(label_text: String, ph: String, secret: bool) -> LineEdit:
	var row := _row(label_text)
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.secret = secret
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 20)
	e.custom_minimum_size.y = 46
	if secret:
		e.max_length = Acc.cfg.pin_max
		e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.text_submitted.connect(func(_t): _next_from(e))
	row.add_child(e)
	return e


func _extra(f: Dictionary) -> void:
	var lab := String(f.get("label", f.get("key", "")))
	if f.get("required", false):
		lab += " *"
	var row := _row(lab)
	var opts = f.get("options", [])
	if typeof(opts) == TYPE_ARRAY and not opts.is_empty():
		var o := OptionButton.new()
		o.add_item("— เลือก —")
		for it in opts:
			o.add_item(str(it))
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.add_theme_font_size_override("font_size", 18)
		o.custom_minimum_size.y = 46
		row.add_child(o)
		extra_inputs[f.key] = o
	else:
		var e := LineEdit.new()
		e.placeholder_text = String(f.get("placeholder", ""))
		e.max_length = 100
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.add_theme_font_size_override("font_size", 18)
		e.custom_minimum_size.y = 46
		e.text_submitted.connect(func(_t): _next_from(e))
		row.add_child(e)
		extra_inputs[f.key] = e


## กด Enter → ไปช่องถัดไป · ช่องสุดท้าย = ส่ง
func _next_from(e: Control) -> void:
	var order: Array = [nick, pin]
	if pin2:
		order.append(pin2)
	for k in extra_inputs:
		if extra_inputs[k] is LineEdit:
			order.append(extra_inputs[k])
	var i := order.find(e)
	if i >= 0 and i < order.size() - 1:
		order[i + 1].grab_focus()
	else:
		_submit()


func _extra_values() -> Dictionary:
	var out := {}
	for k in extra_inputs:
		var c = extra_inputs[k]
		if c is OptionButton:
			out[k] = "" if c.selected <= 0 else c.get_item_text(c.selected)
		else:
			out[k] = (c as LineEdit).text.strip_edges()
	return out


func _say(msg: String, ok: bool = false) -> void:
	status.text = msg
	status.visible = msg != ""
	status.add_theme_color_override("font_color", UI.OK if ok else UI.WARN)


func _submit() -> void:
	if busy:
		return
	var bad := Acc.check_input(nick.text, pin.text)
	if bad == "" and pin2 and pin2.text != pin.text:
		bad = "PIN ทั้งสองช่องไม่ตรงกัน"
	if bad != "":
		_say(bad)
		S.play("error")
		return
	_set_busy(true)
	_say("กำลังเชื่อมต่อ Google Sheet…" if Acc.online() else "กำลังเข้าสู่ระบบ…", true)
	var err: String
	if tab == "login":
		err = await Acc.login(nick.text, pin.text, remember.button_pressed)
	else:
		err = await Acc.register(nick.text, pin.text, _extra_values(), remember.button_pressed,
			carry != null and carry.button_pressed)
	_set_busy(false)
	if err != "":
		_say(err)
		S.play("error")
		return
	S.play("ok")
	G.say("ยินดีต้อนรับ %s 👋" % Acc.display_name())
	_finish()


func _set_busy(b: bool) -> void:
	busy = b
	submit.disabled = b
	nick.editable = not b
	pin.editable = not b
	if pin2:
		pin2.editable = not b


func _guest() -> void:
	if busy:
		return
	Acc.play_as_guest()
	_finish()


func _finish() -> void:
	done.emit()
	queue_free()
