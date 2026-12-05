class_name CaseScript
extends RefCounted
## เคสที่มีบทพูดครบจากทีม (เช่น เคส 2 นายประเสริฐ) — อ่านจากไฟล์ JSON ใน data/
## โครงไฟล์: data/mmse_case2_questions.json (สร้างจาก “MMSE เคส 2 ตัวเลือกคำถามผู้ประเมิน_fix1.docx”)
##   items[].question_options = คำถามที่เหมาะสม (appropriate: true) + คำถามไม่เหมาะสม พร้อม type / reason
##   items[].answers.easy|medium|hard = คำตอบของผู้สูงอายุ (สุ่ม 1 คำตอบ) · บางคำตอบมี branch ให้ผู้เล่นเลือกต่อ
##   score_placeholder = คะแนนชั่วคราว (ต้นฉบับยังไม่ระบุ)

static var _cache := {}


static func load_file(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("CaseScript: เปิดไฟล์ไม่ได้ " + path)
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("CaseScript: JSON ไม่ถูกต้อง " + path)
		return {}
	_cache[path] = data
	return data


static func data() -> Dictionary:
	return load_file(M.scn().get("script", ""))


static func item(id: String) -> Dictionary:
	for it in data().get("items", []):
		if it.id == id:
			return it
	return {}


## ข้อย่อยของข้อ 1 / 2 (1.1–1.5 · 2.1–2.5)
static func subs_of(part_id: String) -> Array:
	return data().get("items", []).filter(func(it): return it.part == part_id)


static func best_option(it: Dictionary) -> Dictionary:
	for o in it.question_options:
		if o.appropriate:
			return o
	return it.question_options[0]


## สุ่มคำตอบของผู้สูงอายุตามระดับความยาก
## ข้อ 6 ระดับยาก: คำตอบแยกตามสิ่งของ (pencil / watch) → สุ่มอย่างละ 1 แล้วรวมเป็นคำตอบเดียว
static func roll(it: Dictionary, diff: String) -> Dictionary:
	var list: Array = it.answers.get(diff, [])
	if list.is_empty():
		return {"text": "…", "kind": "speech", "score": 0}
	if list[0].has("target"):
		var parts := []
		var total := 0
		var notes := []
		for tg in ["pencil", "watch"]:
			var pool := list.filter(func(a): return a.get("target", "") == tg)
			if pool.is_empty():
				continue
			var a: Dictionary = pool.pick_random()
			parts.append({"target": tg, "text": a.text, "score": int(a.score)})
			total += int(a.score)
		return {"text": "", "kind": "speech", "score": total, "pieces": parts}
	return list.pick_random().duplicate(true)


static func target_t(tg: String) -> String:
	return {"pencil": "ดินสอ", "watch": "นาฬิกาข้อมือ"}.get(tg, tg)
