extends Node
## โปรไฟล์ผู้เล่น (autoload "Prof"): เหรียญ 🪙 · ร้านเสื้อผ้า · Achievement · สถิติสะสม
## เก็บใน user://profile.json (เว็บ = localStorage ของเบราว์เซอร์) · ล็อกอินแล้ว = ไฟล์แยกของแต่ละคน (Acc.path)
##
## ▸ เพิ่ม/แก้ราคาของในร้าน → แก้ PRICES
## ▸ เพิ่ม/แก้ Achievement → แก้ ACH (รูปวาดเอง: วาง PNG ไว้ที่ res://assets/achievements/<id>.png)
## ▸ เปลี่ยนวิธีได้เหรียญ → แก้ COIN_RULES / coins_for_run()

signal unlocked(a: Dictionary)
signal coins_changed

const ACH_IMG_DIR := "res://assets/achievements/"

## ราคาของในตู้เสื้อผ้า — คีย์ "<ช่อง>:<id>" · ไม่อยู่ในรายการ = ฟรี · -1 = ได้จาก Achievement เท่านั้น
const PRICES := {
	"outfit:scrub_sky": 60, "outfit:scrub_mint": 60, "outfit:scrub_pink": 60, "outfit:scrub_lilac": 80,
	"outfit:scrub_gold": -1, "outfit:comm_vest": 100, "outfit:dress": 40,
	"outfit:hoodie": 50, "outfit:overall": 60, "outfit:sport": 40,
	"hat:scrub": 40, "hat:band": 30, "hat:sun": -1, "hat:helmet": -1,
	"shoes:black": 30, "shoes:sneaker": 40, "shoes:pink": 50,
	"acc:stetho": 60, "acc:glasses": 40,
}

## Achievement — reward: {"coins": n} และ/หรือ {"item": "<ช่อง>:<id>"}
## รูป: res://assets/achievements/<id>.png (ถ้ายังไม่มี เกมวาดเหรียญตราชั่วคราวให้)
const ACH := [
	{"id": "first_run", "icon": "🎓", "t": "ก้าวแรกของนักประเมิน", "desc": "ประเมิน MMSE จบครบทั้งชุดเป็นครั้งแรก", "reward": {"coins": 20}},
	{"id": "miss3", "icon": "😵", "t": "อาจารย์จะเขกหัวแล้วนะ!", "desc": "ให้คะแนนพลาดสะสมครบ 3 ครั้ง", "reward": {"coins": 10, "item": "hat:helmet"}},
	{"id": "perfect", "icon": "🦅", "t": "ตาเหยี่ยว", "desc": "ประเมินเต็มชุดได้ 3 ดาว (บันทึกคะแนนตรงทุกจุด)", "reward": {"coins": 50}},
	{"id": "open_only", "icon": "🤐", "t": "ไม่ชี้นำสักคำ", "desc": "ข้อ 1 และข้อ 2 ใช้คำถามปลายเปิดครบทุกข้อย่อยในรอบเดียว", "reward": {"coins": 30}},
	{"id": "interp", "icon": "📊", "t": "แปลผลเป๊ะ", "desc": "แปลผลคะแนนถูกทั้งจุดตัดและข้อสรุป", "reward": {"coins": 20}},
	{"id": "community", "icon": "🏡", "t": "ลงชุมชนครั้งแรก", "desc": "ประเมินเต็มชุดในชุมชน (เยี่ยมบ้าน) จบ 1 ครั้ง", "reward": {"item": "hat:sun"}},
	{"id": "hard_clear", "icon": "🔥", "t": "มือโปรเคสยาก", "desc": "ประเมินเต็มชุดระดับยากได้อย่างน้อย 2 ดาว", "reward": {"coins": 80}},
	{"id": "all_diff", "icon": "👑", "t": "ครบทุกระดับ", "desc": "ประเมินเต็มชุดจบครบทั้งระดับง่าย ปานกลาง และยาก", "reward": {"item": "outfit:scrub_gold"}},
	{"id": "grill_king", "icon": "🐷", "t": "ราชาหมูกะทะ", "desc": "ชนะเพื่อนในมินิเกมย่างหมูกะทะ", "reward": {"coins": 20}},
	{"id": "foodie", "icon": "🏮", "t": "นักชิมตลาดกัง", "desc": "ซื้อของกินที่ตลาดกังไนท์ครบ 3 อย่างในคืนเดียว", "reward": {"coins": 15}},
	{"id": "fortune", "icon": "🔮", "t": "เปิดไพ่ใบแรก", "desc": "ดูดวงที่ร้านไพ่ทาโรต์ในตลาดกังไนท์", "reward": {"coins": 10}},
	{"id": "foreseen", "icon": "🌟", "t": "รู้ก่อนใคร", "desc": "เจออีเว้นที่ไพ่ทาโรต์ทำนายไว้ครบ 5 ครั้ง", "reward": {"coins": 30}},
	{"id": "sheep", "icon": "🐑", "t": "หลับสนิทศิษย์นับแกะ", "desc": "นับแกะก่อนนอนได้ครบทุกตัว", "reward": {"coins": 20}},
	{"id": "shopper", "icon": "🛍", "t": "สายแฟชั่นประจำวอร์ด", "desc": "ซื้อเสื้อผ้าชิ้นแรกจากตู้เสื้อผ้า", "reward": {"coins": 10}},
]

const COIN_RULES := {
	"start": 50,           # เหรียญเริ่มต้น
	"per_star": 10,        # ต่อดาว 1 ดวง (ประเมิน MMSE)
	"full_bonus": 30,      # โบนัสเมื่อประเมินครบทั้งชุด
	"community_bonus": 10, # โบนัสเมื่อประเมินในชุมชน
	"grill_win": 15,       # ชนะมินิเกมหมูกะทะ
	"grill_play": 5,       # เล่นมินิเกมหมูกะทะจบ
	"night_best": 5,       # ทำคะแนนดีในมินิเกมตอนกลับห้อง (เกมละครั้งต่อคืน)
	"review_per": 1,       # ทวนเคส ตอบถูกข้อละ (คืนละครั้ง)
	"lucky": 25,           # อีเว้นโชคลาภ (กงล้อโชคชะตา)
}

var data := {}


func _ready() -> void:
	reload()


func reload() -> void:
	data = {"coins": COIN_RULES.start, "owned": {}, "ach": {}, "stats": {}}
	if FileAccess.file_exists(save_path()):
		var d = JSON.parse_string(FileAccess.get_file_as_string(save_path()))
		if typeof(d) == TYPE_DICTIONARY:
			for k in data:
				# ตัวเลขจาก JSON เป็น float เสมอ → coins ต้องเทียบแยก ไม่งั้นเหรียญหายทุกครั้งที่เปิดเกมใหม่
				if d.has(k) and (typeof(d[k]) == typeof(data[k]) or (k == "coins" and typeof(d[k]) == TYPE_FLOAT)):
					data[k] = d[k]
	data.coins = int(data.coins)

func save_path() -> String:
	return Acc.path("profile.json")

func save() -> void:
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()
		Acc.on_local_save()

func reset() -> void:
	if FileAccess.file_exists(save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))
	reload()
	coins_changed.emit()


# ---------- เหรียญ ----------
func coins() -> int:
	return int(data.coins)

func add_coins(n: int) -> void:
	data.coins = maxi(0, coins() + n)
	save()
	coins_changed.emit()


# ---------- ร้านเสื้อผ้า ----------
func price(slot: String, id: String) -> int:
	return int(PRICES.get(slot + ":" + id, 0))

func owns(slot: String, id: String) -> bool:
	return price(slot, id) == 0 or data.owned.has(slot + ":" + id)

## คืน "" ถ้าซื้อสำเร็จ หรือข้อความบอกเหตุผล
func buy(slot: String, id: String) -> String:
	var p := price(slot, id)
	if owns(slot, id):
		return ""
	if p < 0:
		return "ชิ้นนี้ซื้อไม่ได้ ได้จาก Achievement เท่านั้น"
	if coins() < p:
		return "เหรียญไม่พอ (ต้องใช้ 🪙 %d มีอยู่ %d)" % [p, coins()]
	data.coins = coins() - p
	data.owned[slot + ":" + id] = true
	save()
	coins_changed.emit()
	unlock("shopper")
	return ""

func item_name(key: String) -> String:
	var parts := key.split(":")
	var list: Array = {"outfit": Chars.OUTFITS, "hat": Chars.HATS, "shoes": Chars.SHOES, "acc": Chars.ACCS}.get(parts[0], [])
	for it in list:
		if it.id == parts[1]:
			return it.name
	return key


# ---------- สถิติ ----------
func stat(k: String) -> int:
	return int(data.stats.get(k, 0))

func stat_add(k: String, n: int = 1) -> void:
	data.stats[k] = stat(k) + n
	save()


# ---------- Achievement ----------
func ach(id: String) -> Dictionary:
	for a in ACH:
		if a.id == id:
			return a
	return {}

func has_ach(id: String) -> bool:
	return data.ach.has(id)

func ach_image(id: String) -> Texture2D:
	var p := ACH_IMG_DIR + id + ".png"
	if ResourceLoader.exists(p):
		return load(p)
	return Tex.ach_badge(id, not has_ach(id))

func reward_text(a: Dictionary) -> String:
	var r: Dictionary = a.get("reward", {})
	var out := []
	if r.has("coins"):
		out.append("🪙 %d เหรียญ" % r.coins)
	if r.has("item"):
		out.append("👕 " + item_name(r.item))
	return " + ".join(out)

func unlock(id: String) -> bool:
	if has_ach(id):
		return false
	var a := ach(id)
	if a.is_empty():
		return false
	data.ach[id] = Time.get_datetime_string_from_system(false, true).substr(0, 16)
	var r: Dictionary = a.get("reward", {})
	if r.has("coins"):
		data.coins = coins() + int(r.coins)
	if r.has("item"):
		data.owned[r.item] = true
	save()
	coins_changed.emit()
	unlocked.emit(a)
	return true


## สรุปรอบประเมิน → เหรียญที่ได้ + ปลดล็อก Achievement
## info: {full, stars, miss, diff, setting, interp_ok, open_only}
func on_run_end(info: Dictionary) -> int:
	var earned := coins_for_run(info)
	data.coins = coins() + earned
	data.stats["miss_total"] = stat("miss_total") + int(info.miss)
	data.stats["runs"] = stat("runs") + 1
	if info.full:
		data.stats["full_runs"] = stat("full_runs") + 1
		data.stats["clear_" + str(info.diff)] = 1
	save()
	coins_changed.emit()
	if info.full:
		unlock("first_run")
		if info.stars >= 3:
			unlock("perfect")
		if info.setting == "comm":
			unlock("community")
		if info.diff == "hard" and info.stars >= 2:
			unlock("hard_clear")
		if stat("clear_easy") and stat("clear_medium") and stat("clear_hard"):
			unlock("all_diff")
	if info.get("open_only", false):
		unlock("open_only")
	if info.get("interp_ok", false):
		unlock("interp")
	if stat("miss_total") >= 3:
		unlock("miss3")
	return earned

func coins_for_run(info: Dictionary) -> int:
	var base := int(info.stars) * int(COIN_RULES.per_star)
	if info.full:
		base += int(COIN_RULES.full_bonus)
		if info.setting == "comm":
			base += int(COIN_RULES.community_bonus)
	if G.flag("teacher"):   # อีเว้น “อาจารย์มานิเทศ” วันนี้
		base = int(base * 1.5)
	return int(round(base * float(D.diff_of(info.diff).coin_x)))
