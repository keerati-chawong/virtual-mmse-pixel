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
var force_case := ""         # tools/ ใช้บังคับเคส (เช่น --case p2)

func draw_case(d: String, avoid: String = "", place_setting: String = "") -> String:
	if force_case != "":
		return force_case
	var list: Array = D.cases_of(d, place_setting)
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
	var sc := scn()
	if sc.has("slow_by"):
		return float(sc.slow_by.get(diff, 1.0))
	return float(sc.slow)

## เคสที่มีบทพูดครบจากไฟล์ JSON (เช่น เคส 2) — ใช้ลำดับการถามแบบเลือกคำถามเอง
func scripted() -> bool:
	return scn().has("script")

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
	if scripted():   # บทพูดของเคสจากทีมใช้ “หนู” แทนตัวผู้ประเมิน
		s = s.replace("หนู", "ผม")
	var re := RegEx.new()
	re.compile("คะ(?!แนน)")
	return re.sub(s, "ครับ", true)
