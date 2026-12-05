extends Node
## สถานะการประเมิน MMSE รอบปัจจุบัน (autoload "M")
## setting: hosp = ในโรงพยาบาล · comm = ในชุมชน (เยี่ยมบ้าน)

var setting := "hosp"
var diff := "easy"
var scenario_key := "s1"
var mode := "full"          # full = ครบ 11 ข้อ · orient = ฝึกเฉพาะข้อ 1–2
var run: Dictionary = {}    # บันทึกของรอบนี้ {log: {part_id: rec}, reg_words: [...]}


func start(place_id: String, d: String, case_k: String, m: String = "full") -> void:
	setting = "comm" if place_id == "community" else "hosp"
	diff = d
	scenario_key = case_k
	mode = m
	run = {"log": {}, "reg_words": []}

## สุ่มเคส 1 ใน 3 ของระดับความยาก (ไม่ซ้ำกับเคสเดิมถ้าเป็นไปได้)
func draw_case(d: String, avoid: String = "") -> String:
	var list: Array = D.cases_of(d)
	var pool := list.filter(func(s): return s.k != avoid)
	if pool.is_empty():
		pool = list
	return pool.pick_random().k

func scn() -> Dictionary:
	return D.scenario(scenario_key)

func is_comm() -> bool:
	return setting == "comm"

func parts() -> Array:
	if mode == "orient":
		return D.PARTS.filter(func(p): return p.id in ["time", "place"])
	return D.PARTS

func max_score() -> int:
	var n := 0
	for p in parts():
		n += int(p.max)
	return n

func chance(p: float) -> bool:
	return randf() < clampf(p * float(scn().skill), 0.03, 0.97)

func confused_moment() -> bool:
	return randf() < float(scn().confuse)

func slow() -> float:
	return float(scn().slow)

func pick(a: Array):
	return a[randi() % a.size()]

func shuffled(a: Array) -> Array:
	var b := a.duplicate()
	b.shuffle()
	return b

func fb(kind: String, title: String, body: String, better: String = "") -> Dictionary:
	return {"kind": kind, "title": title, "body": body, "better": better}

## ปรับคำพูดของผู้เล่นตามเพศตัวละคร (ค่ะ/คะ/ดิฉัน → ครับ/ผม)
func polite(s: String) -> String:
	if G.look.get("sex", "f") != "m":
		return s
	s = s.replace("ดิฉัน", "ผม").replace("ค่ะ", "ครับ").replace("นะคะ", "นะครับ")
	var re := RegEx.new()
	re.compile("คะ(?!แนน)")
	return re.sub(s, "ครับ", true)
