class_name Fate
extends RefCounted
## ระบบดวง: สุ่มอีเว้นของวันข้างหน้าไว้ล่วงหน้า แล้วให้ร้านไพ่ทาโรต์ในตลาดกังไนท์ทำนายได้จริง
##
## แต่ละวันมี 2 ช่อง: "day" = อีเว้นตอนไปถึงที่ทำงาน · "eve" = เพื่อนชวนไปไหนตอนเย็น
## ผลที่สุ่มไว้เก็บใน G.fate.plan · ไพ่ที่เปิดแล้วเก็บใน G.fate.told (เซฟไปกับเกม)
##
## ▸ เพิ่ม/แก้อีเว้นหรือคำทำนาย → แก้ CARDS (ผลของอีเว้นกลางวันอยู่ใน outside.gd → _day_event)
## ▸ ปรับโอกาส → w (น้ำหนักในการสุ่ม) และ FRIEND_CHANCE

const FRIEND_CHANCE := 0.6      # โอกาสที่เพื่อนจะมาชวนตอนเย็น
const VAGUE_CHANCE := 0.3       # โอกาสที่ไพ่กลับหัว (บอกได้แค่ว่าเป็น 1 ใน 2 อย่าง)
const SLOT_T := {"day": "กลางวัน", "eve": "ตอนเย็น"}

const CARDS := {
	"calm": {"slot": "day", "w": 2.0, "no": "XIV", "name": "ความพอดี", "en": "Temperance", "icon": "🍃", "t": "วันสบาย ๆ ราบรื่น",
		"say": "น้ำสองถ้วยไหลหากันพอดี ... วันนั้นจะราบรื่น ไม่มีอะไรให้ต้องกังวล", "tip": "ใช้ใจเย็น ๆ ของวันนั้นให้คุ้มนะ"},
	"rain": {"slot": "day", "w": 1.4, "no": "XVI", "name": "หอคอย", "en": "The Tower", "icon": "🌧", "t": "ฝนตกหนัก",
		"say": "สายฟ้าฟาดลงบนหอคอย ... ฟ้าจะครึ้ม ฝนจะเทลงมาตอนเดินทาง", "tip": "พกร่มติดกระเป๋าไปด้วยล่ะ"},
	"teacher": {"slot": "day", "w": 1.2, "no": "V", "name": "สังฆราช", "en": "The Hierophant", "icon": "👩‍🏫", "t": "อาจารย์มานิเทศ",
		"say": "ผู้รู้ถือกุญแจสองดอก ... จะมีครูบาอาจารย์มายืนดูอยู่ข้างหลัง", "tip": "ทวนเคสไว้ก่อน แล้วโอกาสจะกลายเป็นรางวัล"},
	"lucky": {"slot": "day", "w": 1.0, "no": "X", "name": "กงล้อโชคชะตา", "en": "Wheel of Fortune", "icon": "🎡", "t": "โชคลาภเล็ก ๆ",
		"say": "กงล้อหมุนมาหยุดที่ด้านสว่าง ... จะมีโชคลาภเล็ก ๆ ลอยมาหา", "tip": "เดินช้า ๆ มองรอบตัวดี ๆ"},
	"treat": {"slot": "day", "w": 1.0, "no": "XVII", "name": "ดวงดาว", "en": "The Star", "icon": "🧋", "t": "รุ่นพี่ใจดีเลี้ยงของ",
		"say": "ดาวดวงใหญ่เทน้ำเย็นลงมา ... จะมีรุ่นพี่ใจดียื่นอะไรเย็น ๆ ให้", "tip": "อย่าลืมไหว้ขอบคุณสวย ๆ"},
	"forgot": {"slot": "day", "w": 1.0, "no": "0", "name": "คนพเนจร", "en": "The Fool", "icon": "🪪", "t": "ลืมบัตรประจำตัว",
		"say": "คนพเนจรเดินเงยหน้ามองฟ้า ไม่ทันดูกระเป๋า ... จะลืมของสำคัญไว้ที่ห้อง", "tip": "เช็คบัตรประจำตัวก่อนออกจากห้องนะ"},
	"grill": {"slot": "eve", "no": "III", "name": "จักรพรรดินี", "en": "The Empress", "icon": "🔥", "t": "เพื่อนชวนกินหมูกะทะ",
		"say": "จักรพรรดินีนั่งกลางความอุดมสมบูรณ์ ... กลิ่นเตาถ่านกับเสียงหัวเราะลอยมาเลย", "tip": "ท้องว่างไว้หน่อยก็ดี"},
	"movie": {"slot": "eve", "no": "XVIII", "name": "พระจันทร์", "en": "The Moon", "icon": "🎬", "t": "เพื่อนชวนไปดูหนัง",
		"say": "แสงจันทร์กับภาพลวงตา ... เห็นห้องมืด ๆ กับจอสว่างใหญ่ ๆ", "tip": "เลือกเรื่องที่อยากดูไว้ในใจเลย"},
	"park": {"slot": "eve", "no": "XIX", "name": "พระอาทิตย์", "en": "The Sun", "icon": "🌳", "t": "เพื่อนชวนไปสวนริมบึง",
		"say": "พระอาทิตย์ดวงโตเหนือทุ่งดอกไม้ ... เย็นนั้นฟ้าจะสวยมาก", "tip": "ชาร์จแบตไว้ถ่ายรูปด้วยล่ะ"},
	"none": {"slot": "eve", "no": "IX", "name": "ผู้สันโดษ", "en": "The Hermit", "icon": "🌙", "t": "เพื่อนไม่ว่าง ได้อยู่กับตัวเอง",
		"say": "ผู้สันโดษถือตะเกียงเดินคนเดียว ... เพื่อน ๆ จะติดธุระ แต่เป็นเวลาดีของตัวเอง", "tip": "วางแผนทำสิ่งที่อยากทำไว้ได้เลย"},
}


static func ids(slot: String) -> Array:
	return CARDS.keys().filter(func(k): return CARDS[k].slot == slot)


## อีเว้นของวันนั้น (สุ่มครั้งแรกที่ถาม แล้วจำไว้ จึงตรงกับที่หมอดูบอกเสมอ)
static func event(day: int, slot: String) -> String:
	return plan(day)[slot]

static func plan(day: int) -> Dictionary:
	var p: Dictionary = G.fate.plan
	var key := str(day)
	if not p.has(key):
		var prev: Dictionary = p.get(str(day - 1), {})
		p[key] = {"day": _roll_day(day, prev.get("day", "")), "eve": _roll_eve(prev.get("eve", ""))}
	return p[key]

static func _roll_day(day: int, last: String) -> String:
	if day <= 1:
		return "calm"      # วันแรกยังไม่มีอีเว้น ให้คุ้นกับเกมก่อน
	var pool := ids("day").filter(func(k): return k == "calm" or k != last)
	var total := 0.0
	for k in pool:
		total += CARDS[k].w
	var x := randf() * total
	for k in pool:
		x -= CARDS[k].w
		if x <= 0.0:
			return k
	return "calm"

static func _roll_eve(last: String) -> String:
	if randf() >= FRIEND_CHANCE:
		return "none"
	return ["grill", "movie", "park"].filter(func(k): return k != last).pick_random()

## ลบของวันที่ผ่านไปแล้ว (เรียกตอนขึ้นวันใหม่)
static func prune() -> void:
	for d in [G.fate.plan, G.fate.told]:
		for k in d.keys():
			if int(k) < G.day - 1:
				d.erase(k)


# ---------- ร้านไพ่ ----------
static func read_today() -> bool:
	return int(G.fate.get("last", 0)) == G.day

## เปิดไพ่ 3 ใบ: พรุ่งนี้กลางวัน · พรุ่งนี้เย็น · อีกช่องหนึ่งใน 2–3 วันข้างหน้า
## คืน [{day, slot, id, alt}] — alt = "" คือไพ่ตั้งตรง (ชัด) ไม่ว่าง = ไพ่กลับหัว (id หรือ alt อย่างใดอย่างหนึ่ง)
static func read() -> Array:
	var later := []
	for d in [G.day + 2, G.day + 3]:
		for s in ["day", "eve"]:
			if told(d, s).is_empty():
				later.append([d, s])
	var spots := [[G.day + 1, "day"], [G.day + 1, "eve"], later.pick_random() if later else [G.day + 2, "day"]]
	for d in range(G.day + 1, G.day + 4):      # สุ่มเรียงวัน จะได้ไม่ซ้ำกับวันก่อนหน้า
		plan(d)
	var out := []
	for i in spots.size():
		var d: int = spots[i][0]
		var s: String = spots[i][1]
		var shown := event(d, s)
		var alt := ""
		if i > 0 and randf() < VAGUE_CHANCE:
			alt = ids(s).filter(func(k): return k != shown).pick_random()
			if randf() < 0.5:      # สลับลำดับ จะได้เดาไม่ออกว่าใบไหนจริง
				var tmp := shown
				shown = alt
				alt = tmp
		var r := {"day": d, "slot": s, "id": shown, "alt": alt}
		out.append(r)
		var key := str(d)
		if not G.fate.told.has(key):
			G.fate.told[key] = {}
		G.fate.told[key][s] = {"id": shown, "alt": alt}
	G.fate.last = G.day
	G.save()
	return out

## ฝันลาง ๆ (นับแกะก่อนนอนได้เกือบครบ): เห็นอีเว้นพรุ่งนี้กลางวันแบบไม่ชัด — คืน "" ถ้ารู้อยู่แล้ว
static func dream() -> String:
	if not told(G.day + 1, "day").is_empty():
		return ""
	var pair := [event(G.day + 1, "day")]
	pair.append(ids("day").filter(func(k): return k != pair[0]).pick_random())
	pair.shuffle()
	var key := str(G.day + 1)
	if not G.fate.told.has(key):
		G.fate.told[key] = {}
	G.fate.told[key]["day"] = {"id": pair[0], "alt": pair[1]}
	return told_text(G.day + 1, "day")

static func told(day: int, slot: String) -> Dictionary:
	return G.fate.told.get(str(day), {}).get(slot, {})

## คำทำนายสั้น ๆ เช่น "🌧 ฝนตกหนัก" หรือ "🌧 ฝนตกหนัก หรือ 🧋 รุ่นพี่ใจดีเลี้ยงของ"
static func told_text(day: int, slot: String) -> String:
	var r := told(day, slot)
	if r.is_empty():
		return ""
	return " หรือ ".join([r.id, r.alt].filter(func(k): return k != "").map(func(k): return "%s %s" % [CARDS[k].icon, CARDS[k].t]))

## ช่วงเวลาแบบอ่านง่าย เช่น "พรุ่งนี้ · กลางวัน"
static func when_text(day: int, slot: String) -> String:
	var d := "วันนี้" if day == G.day else ("พรุ่งนี้" if day == G.day + 1 else "วัน" + G.weekday(day))
	return "%s · %s" % [d, SLOT_T[slot]]

## คำทำนายทั้งหมดที่ยังมาไม่ถึง (ไว้แสดงในปฏิทิน)
static func upcoming(from_day: int) -> Array:
	var out := []
	for d in range(from_day, from_day + 5):
		for s in ["day", "eve"]:
			var t := told_text(d, s)
			if t != "":
				out.append("%s: %s" % [when_text(d, s), t])
	return out

## อีเว้นเกิดขึ้นแล้ว: ถ้าเคยเปิดไพ่เจอ = รู้ตัวก่อน ได้เตรียมตัว
static func foretold(slot: String) -> bool:
	return not told(G.day, slot).is_empty()
