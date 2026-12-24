extends Node
## สถานะเกม: วันที่ เควสวันนี้ ชุด/หน้าตาตัวละคร เวลาในเกม พลังใจ — เซฟใน user://save.json (เว็บ = localStorage)
## ล็อกอินแล้ว = ไฟล์แยกของแต่ละคน (Acc.path) และส่งขึ้น Google Sheet

signal changed
signal toast(msg: String)


## สถานที่ 3 แห่งที่ออกไปได้จากประตูหอ
const PLACES := {
	"hospital": {"name": "โรงพยาบาล", "full": "โรงพยาบาลศรีนครินทร์", "task": "ฝึกปฏิบัติบนหอผู้ป่วย (ขึ้นวอร์ด)",
		"outfit": "nurse", "icon": "🏥", "color": Color("3f86d6")},
	"community": {"name": "ชุมชน", "full": "ชุมชนบ้านโนนทัน หมู่ 3", "task": "เยี่ยมบ้าน ประเมินผู้สูงอายุในชุมชน",
		"outfit": "nurse", "icon": "🏘", "color": Color("2e9a62")},
	"faculty": {"name": "คณะพยาบาลฯ มข.", "full": "คณะพยาบาลศาสตร์ มหาวิทยาลัยขอนแก่น", "task": "เข้าเรียน + ฝึกในห้องปฏิบัติการ",
		"outfit": "student", "icon": "🎓", "color": Color("7b6ba8")},
}
## ตารางประจำสัปดาห์ (วันจันทร์ = วันที่ 1)
const WEEK := ["hospital", "hospital", "community", "faculty", "hospital", "community", "faculty"]
const WEEKDAYS := ["จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์", "อาทิตย์"]
const WAKE := 6 * 60 + 30

var main: Node
var day := 1
var look := Chars.default_look()   # ชุด/หน้าตาที่เลือกไว้ในตู้เสื้อผ้า
var dressed := false                # false = ยังใส่ชุดนอน
var time_min := WAKE
var mood := 60                      # พลังใจ 0–100
var flags := {}
var place := ""
var evening := ""
var force_event := ""                # ใช้ตอนทดสอบ: grill · movie · park · none (เพื่อนไม่มา)
var grill_best := 0
var diary := []                       # สรุปของแต่ละวัน
var fate := new_fate()                # ดวงของวันข้างหน้า (ดู scripts/fate.gd)


func _ready() -> void:
	_load()
	start_day(false)


static func new_fate() -> Dictionary:
	return {"plan": {}, "told": {}, "last": 0}

func quest() -> String:
	return WEEK[(day - 1) % WEEK.size()]

func weekday(d: int = day) -> String:
	return WEEKDAYS[(d - 1) % 7]

func place_info(id: String = "") -> Dictionary:
	return PLACES[id if id != "" else quest()]

## ชุดนี้ใส่ไปสถานที่นี้ได้ไหม
func outfit_ok(outfit: String, place_id: String) -> bool:
	return place_id in Chars.outfit_info(outfit).fits

## ชื่อชุดที่ใส่ไปสถานที่นี้ได้ (ใช้ในข้อความเตือน)
func outfit_hint(place_id: String) -> String:
	match place_id:
		"hospital": return "ชุดพยาบาล หรือชุดสครับ"
		"community": return "ชุดพยาบาล หรือเสื้อกั๊กเยี่ยมบ้าน"
		"faculty": return "ชุดนักศึกษา"
	return "ชุดที่เหมาะ"

## หน้าตาที่ใช้วาดตัวละครตอนนี้ (ยังไม่แต่งตัว = ชุดนอน)
func cur_look() -> Dictionary:
	var l := look.duplicate()
	if not dressed:
		l.outfit = "pajama"
	return l

func start_day(advance: bool = true) -> void:
	if advance:
		day += 1
	dressed = false
	time_min = WAKE
	flags = {}
	place = ""
	evening = ""
	Fate.prune()
	changed.emit()

func add_time(m: int) -> void:
	time_min += m
	changed.emit()

func add_mood(v: int) -> void:
	mood = clampi(mood + v, 0, 100)
	changed.emit()

func clock(t: int = -1) -> String:
	if t < 0:
		t = time_min
	return "%02d:%02d" % [(t / 60) % 24, t % 60]

func flag(k: String) -> bool:
	return flags.get(k, false)

func set_flag(k: String, v: bool = true) -> void:
	flags[k] = v
	changed.emit()

func say(msg: String) -> void:
	toast.emit(msg)


# ---------- บันทึก ----------
func save_path() -> String:
	return Acc.path("save.json")

func save() -> void:
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"day": day, "look": look, "mood": mood, "grill_best": grill_best, "log": diary.slice(-14), "fate": fate}))
		f.close()
		Acc.on_local_save()

## โหลดเซฟของผู้ใช้ที่ล็อกอินอยู่ใหม่ (ตอนล็อกอิน / ออกจากระบบ)
func reload() -> void:
	day = 1
	mood = 60
	grill_best = 0
	diary = []
	fate = new_fate()
	look = Chars.default_look()
	_load()
	start_day(false)

func _load() -> void:
	if not FileAccess.file_exists(save_path()):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path()))
	if typeof(d) != TYPE_DICTIONARY:
		return
	day = int(d.get("day", 1))
	mood = int(d.get("mood", 60))
	grill_best = int(d.get("grill_best", 0))
	diary = d.get("log", [])
	var ft = d.get("fate", {})
	if typeof(ft) == TYPE_DICTIONARY:
		for k in fate:
			if typeof(ft.get(k)) == typeof(fate[k]) or (k == "last" and ft.has(k)):
				fate[k] = ft[k]
	var l = d.get("look", {})
	if typeof(l) == TYPE_DICTIONARY:
		for k in l:
			look[k] = (int(l[k]) if typeof(l[k]) == TYPE_FLOAT else l[k])

func has_save() -> bool:
	return FileAccess.file_exists(save_path())

func reset_all() -> void:
	day = 1
	mood = 60
	grill_best = 0
	diary = []
	fate = new_fate()
	look = Chars.default_look()
	Prof.reset()
	start_day(false)
	if FileAccess.file_exists(save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))
	Acc.on_local_save()

func goto(screen: String, args: Dictionary = {}) -> void:
	main.go(screen, args)
