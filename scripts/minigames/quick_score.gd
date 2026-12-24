class_name QuickScore
extends MiniGame
## ทวนเคส: “ให้คะแนนทันใจ” — อ่านคำตอบผู้ป่วยข้อ 1–2 แล้วตัดสินว่าได้ 1 หรือ 0 คะแนน ปิดท้ายด้วยจุดตัด MMSE
## เนื้อหาทั้งหมดดึงจาก scripts/mmse/data.gd (คำถาม คำตอบ เหตุผล) — แก้ที่นั่นแล้วเกมนี้เปลี่ยนตาม

signal answered(ok: bool)

const N := 8

var qs: Array = []
var i := 0
var waiting := false        # โชว์เฉลยอยู่ รอแตะไปต่อ
var card: PanelContainer
var body: VBoxContainer
var row: HBoxContainer
var dots: Label
var marks: Array = []


static func _fill(s: String) -> String:
	return s.replace("{k}", "ครับ").replace("{me}", "ผม").replace("{c}", "คุณตา")


static func build_questions() -> Array:
	var yes := []
	var no := []
	for it in D.ITEMS + D.PLACE_ITEMS:
		for a in it.answers:
			var q := {"n": "ข้อ %d.%d %s" % [1 if it in D.ITEMS else 2, it.n, it.label], "q": M.polite(_fill(it.options[0].text)),
				"a": _fill(a.t), "ok": int(a.ok), "why": _fill(a.why)}
			(yes if q.ok == 1 else no).append(q)
	yes.shuffle()
	no.shuffle()
	var out := yes.slice(0, N / 2) + no.slice(0, N / 2)
	out.shuffle()
	return out


func _ready() -> void:
	qs = build_questions()
	card = UI.frame("paper", 24)
	card.custom_minimum_size = Vector2(760, 0)
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = 58
	add_child(card)
	body = UI.vbox(9)
	card.add_child(body)
	dots = UI.title("", 24, Color.WHITE, UI.INK)
	dots.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dots.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dots.offset_top = 14
	add_child(dots)
	row = UI.hbox(26)
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -26
	add_child(row)
	_show()


func _head() -> void:
	var s := ""
	for k in N + 1:
		s += ("✔" if marks[k] else "✘") if k < marks.size() else ("●" if k == i else "○")
		s += " "
	dots.text = s


func _show() -> void:
	waiting = false
	UI.clear(body)
	UI.clear(row)
	card.reset_size()
	_head()
	if i < N:
		var q: Dictionary = qs[i]
		body.add_child(UI.label("🏥 อังคาร 28 ก.ค. 2569 (ขึ้น 14 ค่ำ เดือน 9) · รพ.ศรีนครินทร์ ชั้น 5 อ.เมือง ขอนแก่น", 16, UI.MUTED, true))
		body.add_child(UI.head(q.n, 24, UI.BRAND))
		body.add_child(UI.rich("พยาบาล: %s" % q.q, 21, UI.INK_2))
		body.add_child(UI.rich("ผู้ป่วย: [b]“%s”[/b]" % q.a, 27))
		_btn("✘  0 คะแนน", 0, "warn")
		_btn("✔  1 คะแนน", 1, "ok")
	else:
		var c: Dictionary = D.MMSE_CUT.pick_random()
		qs.append({"ok": D.MMSE_CUT.find(c), "why": "%s ใช้จุดตัด ≤ %d คะแนน · %s" % [c.short, c.cut, c.note]})
		body.add_child(UI.head("ข้อสุดท้าย: จุดตัด MMSE", 24, UI.BRAND))
		body.add_child(UI.rich("[b]%s[/b] ได้คะแนนไม่เกินเท่าไร จึง[b]สงสัยว่ามีภาวะสมองเสื่อม[/b]?" % c.t, 25))
		for k in D.MMSE_CUT.size():
			_btn("≤ %d" % D.MMSE_CUT[k].cut, k, "primary")
	if auto:
		_auto()


func _auto() -> void:
	await get_tree().create_timer(0.25).timeout
	pick(qs[i].ok)
	await get_tree().create_timer(0.35).timeout
	next()


func _btn(t: String, v: int, kind: String) -> void:
	var b := UI.btn(t, pick.bind(v), kind, 28)
	b.custom_minimum_size = Vector2(230, 92)
	row.add_child(b)


func pick(v: int) -> void:
	if waiting or over:
		return
	waiting = true
	var q: Dictionary = qs[i]
	var ok: bool = v == q.ok
	marks.append(ok)
	score += 1 if ok else 0
	S.play("star" if ok else "error")
	answered.emit(ok)
	_head()
	var res := UI.rich("[color=%s][b]%s[/b][/color]  %s" % ["#1f7a4a" if ok else "#c0392b", "ถูกต้อง!" if ok else "ยังไม่ใช่", q.why], 20)
	body.add_child(res)
	UI.clear(row)
	var b := UI.btn("ต่อไป ▶" if i < N else "ปิดสมุด 📖", next, "primary", 26)
	b.custom_minimum_size = Vector2(260, 84)
	row.add_child(b)


func next() -> void:
	if not waiting or over:
		return
	i += 1
	if i > N:
		waiting = false
		end(N + 1, N - 1)
	else:
		_show()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := key_of(e)
	if k == 0:
		return
	if waiting:
		if k in [KEY_SPACE, KEY_ENTER, KEY_E]:
			next()
	elif i < N and k in [KEY_LEFT, KEY_A, KEY_0]:
		pick(0)
	elif i < N and k in [KEY_RIGHT, KEY_D, KEY_1]:
		pick(1)
	elif i == N and k >= KEY_1 and k <= KEY_3:
		pick(k - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()
