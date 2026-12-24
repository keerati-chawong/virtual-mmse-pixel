extends Node
## บัญชีผู้เล่น (autoload "Acc"): ล็อกอินด้วยชื่อ + PIN เก็บลง Google Sheet ผ่าน Google Apps Script
##
## ▸ ตั้งค่าที่ res://data/login_config.json
##     script_url    = URL เว็บแอป Apps Script ที่ลงท้ายด้วย /exec (ว่าง = เก็บบัญชีไว้ในเครื่องนี้เท่านั้น)
##                     บนเว็บ: วาง URL ใน docs/login-url.txt แทนได้เลย ไม่ต้อง export ใหม่ (ใช้ค่านี้ก่อน)
##     allow_guest   = ให้กด "เล่นโดยไม่ล็อกอิน" ได้ไหม
##     pin_min/max   = ความยาว PIN (ตัวเลข)
##     extra_fields  = ช่องที่ให้กรอกเพิ่มตอนสมัคร เช่น รหัสนักศึกษา ชั้นปี (ดูตัวอย่างใน extra_fields_example)
## ▸ โค้ดฝั่ง Google Sheet อยู่ที่ server/google-sheet/Code.gs (วิธีติดตั้งใน README.md ข้าง ๆ กัน)
## ▸ ไม่มีการส่ง PIN ตรง ๆ: ส่งเฉพาะ SHA-256 ของ PIN แล้วฝั่ง Sheet เข้ารหัสซ้ำอีกชั้น
## ▸ ความคืบหน้า (เซฟเกม + เหรียญ/Achievement) แยกไฟล์ตามผู้ใช้ และส่งขึ้น Sheet ให้เล่นต่อเครื่องอื่นได้

signal changed

const CONFIG := "res://data/login_config.json"
const SESSION := "user://account.json"
const LOCAL_USERS := "user://accounts_local.json"
const SALT := "vmmse-login-v1"
const TIMEOUT := 20.0
const SYNC_DELAY := 4.0
const VERSION := "2.5d-r8"

const ERR_TEXT := {
	"exists": "ชื่อนี้มีคนใช้แล้ว ลองเติมนามสกุลหรือตัวเลข หรือกด \"เข้าสู่ระบบ\" ถ้าเป็นของคุณเอง",
	"not_found": "ยังไม่มีชื่อนี้ในระบบ กด \"สมัครใหม่\" ก่อนนะ",
	"wrong_pin": "PIN ไม่ถูกต้อง",
	"locked": "ใส่ PIN ผิดหลายครั้ง บัญชีถูกล็อกชั่วคราว รออีกประมาณ %d นาที",
	"bad_nickname": "ชื่อต้องยาว 2–24 ตัวอักษร และห้ามขึ้นต้นด้วย = + - @",
	"bad_pin": "PIN ไม่ถูกต้องตามรูปแบบ",
	"busy": "ระบบกำลังยุ่ง ลองใหม่อีกครั้ง",
	"net": "เชื่อมต่อ Google Sheet ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองใหม่ หรือเล่นโดยไม่ล็อกอินไปก่อน",
	"server": "ระบบฝั่ง Google Sheet ขัดข้อง ลองใหม่อีกครั้ง",
	"too_big": "ข้อมูลเซฟใหญ่เกินไป",
}

var cfg := {}
## mode: "" = ยังไม่ได้เข้า · "online" = บัญชีใน Google Sheet · "local" = บัญชีเฉพาะเครื่องนี้ · "guest" = ไม่ล็อกอิน
var mode := ""
var user := {}          # {id, nickname, extra}
var pin_hash := ""
var last_nick := ""
var remember := true    # จำการล็อกอินไว้ในเครื่องนี้
var meta := {}          # user_id → {base: เวอร์ชันบน Sheet ที่เครื่องนี้มี, dirty: มีของใหม่ที่ยังไม่ได้ส่ง}
var test_mode := false
var _sync_timer: Timer
var _syncing := false
var _sync_again := false
var _seq := 0           # นับการเซฟ ใช้เช็คว่ามีของใหม่เพิ่มระหว่างกำลังส่งไหม
var resuming := false   # กำลังดึงความคืบหน้าล่าสุดของคนที่จำไว้
var notice := ""        # ข้อความที่หน้าล็อกอินต้องบอกตอนเปิด


func _ready() -> void:
	_load_config()
	var args := OS.get_cmdline_user_args()
	for a in ["--check", "--shots", "--mmse", "--keytest", "--preview", "--touchtest", "--scene"]:
		if args.has(a):
			test_mode = true
	# ทดสอบกับเซิร์ฟเวอร์จำลอง: -- --login-url http://127.0.0.1:8765/exec
	if args.has("--login-url"):
		cfg.script_url = args[args.find("--login-url") + 1]
	_sync_timer = Timer.new()
	_sync_timer.one_shot = true
	_sync_timer.wait_time = SYNC_DELAY
	_sync_timer.timeout.connect(_push_progress)
	add_child(_sync_timer)
	if test_mode:
		mode = "guest"
		return
	_load_session()
	if online() and logged_in():
		resuming = true   # ตั้งก่อนหน้าแรกวาด จะได้รอความคืบหน้าล่าสุด
		if mode == "online":
			_resume.call_deferred()
		else:
			_migrate.call_deferred()


# ---------- ตั้งค่า ----------
func _load_config() -> void:
	cfg = {"script_url": "", "allow_guest": true, "pin_min": 4, "pin_max": 6, "extra_fields": []}
	if FileAccess.file_exists(CONFIG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				cfg[k] = d[k]
	if OS.has_feature("web"):
		var url := _find_url(str(JavaScriptBridge.eval("window.VMMSE_LOGIN_TXT || ''", true)))
		if url != "":
			cfg.script_url = url
	cfg.pin_min = int(cfg.pin_min)
	cfg.pin_max = int(cfg.pin_max)

## หา URL ของ Apps Script ในข้อความของ docs/login-url.txt (รับเฉพาะ script.google.com หรือเครื่องตัวเองตอนทดสอบ)
static func _find_url(text: String) -> String:
	var re := RegEx.create_from_string("https://script\\.google\\.com/[A-Za-z0-9_./-]+/exec|http://127\\.0\\.0\\.1:[0-9]+/exec")
	var m := re.search(text)
	return m.get_string() if m else ""

func online() -> bool:
	return String(cfg.get("script_url", "")).strip_edges() != ""

func allow_guest() -> bool:
	return bool(cfg.get("allow_guest", true))

func extra_fields() -> Array:
	var f = cfg.get("extra_fields", [])
	return f if typeof(f) == TYPE_ARRAY else []


# ---------- สถานะ ----------
func needs_login() -> bool:
	return mode == "" and not test_mode

func logged_in() -> bool:
	return mode == "online" or mode == "local"

func display_name() -> String:
	return String(user.get("nickname", "")) if logged_in() else "ผู้เล่นทั่วไป"

## ที่เก็บไฟล์เซฟของผู้ใช้คนนี้ (ไม่ล็อกอิน = ไฟล์เดิม user://save.json)
func path(file: String) -> String:
	if logged_in() and user.get("id", "") != "":
		return _prefix(user.id) + file
	return "user://" + file

func _prefix(id: String) -> String:
	return "user://u_%s_" % id.validate_filename()

func _load_session() -> void:
	if not FileAccess.file_exists(SESSION):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SESSION))
	if typeof(d) != TYPE_DICTIONARY:
		return
	last_nick = String(d.get("last_nick", ""))
	meta = d.get("meta", {}) if typeof(d.get("meta")) == TYPE_DICTIONARY else {}
	var m := String(d.get("mode", ""))
	# บัญชีเฉพาะเครื่องที่สมัครก่อนเชื่อม Google Sheet → _migrate() ย้ายขึ้นชีตให้
	if (m == "online" and online()) or m == "local":
		if typeof(d.get("user")) == TYPE_DICTIONARY and String(d.user.get("id", "")) != "":
			mode = m
			user = d.user
			pin_hash = String(d.get("pin_hash", ""))

func _save_session() -> void:
	var f := FileAccess.open(SESSION, FileAccess.WRITE)
	if not f:
		return
	var d := {"last_nick": last_nick, "meta": meta}
	if logged_in() and remember:
		d.mode = mode
		d.user = user
		d.pin_hash = pin_hash
	f.store_string(JSON.stringify(d))


# ---------- ล็อกอิน / สมัคร ----------
static func nick_key(nick: String) -> String:
	var s := nick.strip_edges().to_lower()
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s

static func hash_pin(nick: String, pin: String) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(("%s:%s:%s" % [SALT, nick_key(nick), pin]).to_utf8_buffer())
	return h.finish().hex_encode()

## ตรวจรูปแบบก่อนส่ง → "" = ผ่าน หรือข้อความบอกว่าผิดตรงไหน
func check_input(nick: String, pin: String) -> String:
	var n := nick.strip_edges()
	if n.length() < 2 or n.length() > 24:
		return "ชื่อต้องยาว 2–24 ตัวอักษร"
	if n[0] in ["=", "+", "-", "@"]:
		return "ชื่อห้ามขึ้นต้นด้วย = + - @"
	if not pin.is_valid_int() or pin.contains("-") or pin.contains("+"):
		return "PIN ต้องเป็นตัวเลขเท่านั้น"
	if pin.length() < cfg.pin_min or pin.length() > cfg.pin_max:
		return "PIN ต้องยาว %d–%d หลัก" % [cfg.pin_min, cfg.pin_max] if cfg.pin_min != cfg.pin_max else "PIN ต้องยาว %d หลัก" % cfg.pin_min
	return ""

## คืน "" ถ้าสำเร็จ หรือข้อความภาษาไทยบอกสาเหตุ
func login(nick: String, pin: String, keep: bool = true) -> String:
	var bad := check_input(nick, pin)
	if bad != "":
		return bad
	var h := hash_pin(nick, pin)
	var r: Dictionary
	if online():
		r = await _online_login(nick.strip_edges(), h)
	else:
		r = _local_login(nick, h)
	if not r.get("ok", false):
		return err_text(r)
	_start_session(r, h, keep, r.get("carry", {}))
	return ""

## ล็อกอินกับ Google Sheet · ถ้าเคยสมัครไว้เฉพาะเครื่องนี้ด้วยชื่อและ PIN เดียวกัน → ย้ายขึ้นชีตให้ด้วย
func _online_login(nick: String, h: String) -> Dictionary:
	var r := await _call({"action": "login", "nickname": nick, "pin_hash": h})
	var old = _local_users().get(nick_key(nick))
	if typeof(old) != TYPE_DICTIONARY or old.pin_hash != h:
		return r
	if r.get("error", "") == "not_found":
		r = await _call({"action": "register", "nickname": nick, "pin_hash": h, "extra": old.user.get("extra", {})})
	if r.get("ok", false):
		if typeof(r.get("progress")) != TYPE_DICTIONARY:
			r.carry = _read_files(_prefix(old.user.id))
		_forget_local(nick)
	return r

## เกมเพิ่งเชื่อม Google Sheet แต่เครื่องนี้ยังล็อกอินด้วยบัญชีเฉพาะเครื่อง
func _migrate() -> void:
	var nick := String(user.nickname)
	var r := await _online_login(nick, pin_hash)
	resuming = false
	if r.get("ok", false):
		G.say("ย้ายบัญชี %s ขึ้น Google Sheet แล้ว" % nick)
		_start_session(r, pin_hash, true, r.get("carry", {}))
		return
	if r.get("error", "") in ["wrong_pin", "locked", "bad_nickname"]:   # ชื่อนี้มีคนอื่นใช้ในชีตแล้ว
		notice = "ชื่อ “%s” มีคนใช้ใน Google Sheet แล้ว สมัครด้วยชื่ออื่นได้ ความคืบหน้าเดิมยังอยู่" % nick
		mode = ""
		user = {}
		pin_hash = ""
		_save_session()
		_reload_game()
	# ต่อเน็ตไม่ได้ → เล่นด้วยบัญชีเฉพาะเครื่องไปก่อน เปิดเกมครั้งหน้าลองใหม่
	changed.emit()

## carry = เอาความคืบหน้าเดิมในเครื่องนี้ (carry_source) มาใส่บัญชีใหม่
func register(nick: String, pin: String, extra: Dictionary = {}, keep: bool = true, carry: bool = false) -> String:
	var bad := check_input(nick, pin)
	if bad != "":
		return bad
	for f in extra_fields():
		if f.get("required", false) and String(extra.get(f.key, "")).strip_edges() == "":
			return "กรุณากรอก%s" % f.get("label", f.key)
	var h := hash_pin(nick, pin)
	var guest := _read_files(carry_source().prefix) if carry else {}
	var r: Dictionary
	if online():
		r = await _call({"action": "register", "nickname": nick.strip_edges(), "pin_hash": h, "extra": extra})
	else:
		r = _local_register(nick, h, extra)
	if not r.get("ok", false):
		return err_text(r)
	_start_session(r, h, keep, guest)
	return ""

func play_as_guest() -> void:
	mode = "guest"
	user = {}
	pin_hash = ""
	_reload_game()
	changed.emit()

func logout() -> void:
	if mode == "online":
		_sync_timer.stop()
		while _syncing:
			await get_tree().process_frame
		if _meta().dirty:
			await _push_progress()
	mode = ""
	user = {}
	pin_hash = ""
	_save_session()
	_reload_game()
	changed.emit()

func err_text(r: Dictionary) -> String:
	var e := String(r.get("error", "server"))
	var t := String(ERR_TEXT.get(e, ERR_TEXT.server))
	if e == "locked":
		t = t % int(r.get("wait_min", 10))
	elif e == "wrong_pin" and r.has("left"):
		t += " (ลองได้อีก %d ครั้ง)" % int(r.left)
	return t

func _start_session(r: Dictionary, h: String, keep: bool, carry: Dictionary) -> void:
	mode = "online" if online() else "local"
	user = r.get("user", {})
	pin_hash = h
	remember = keep
	last_nick = String(user.get("nickname", ""))
	if not carry.is_empty():
		_write_files(carry)
		_meta().dirty = true
	_take_server(r)
	_save_session()
	_reload_game()
	changed.emit()
	if _meta().dirty:
		queue_sync()

## เปิดเกมใหม่โดยยังล็อกอินค้างไว้ → ดึงความคืบหน้าล่าสุดมาก่อน เผื่อไปเล่นที่เครื่องอื่นมา
func _resume() -> void:
	var r := await _call({"action": "login", "nickname": user.nickname, "pin_hash": pin_hash})
	if r.get("ok", false):
		if _take_server(r):
			_reload_game()
		_save_session()
		if _meta().dirty:
			queue_sync()
	elif r.get("error", "") in ["wrong_pin", "not_found"]:
		mode = ""
		user = {}
		pin_hash = ""
		_save_session()
		_reload_game()
	resuming = false
	changed.emit()

## ใช้ความคืบหน้าจาก Sheet ถ้าเครื่องนี้ไม่มีของใหม่ที่ยังไม่ได้ส่ง (ถ้ามีทั้งคู่ เอาฝั่งที่เล่นไปหลายวันกว่า)
func _take_server(r: Dictionary) -> bool:
	var at := int(r.get("progress_at", 0))
	var prog = r.get("progress")
	var m := _meta()
	if typeof(prog) != TYPE_DICTIONARY or at == int(m.base):
		return false
	if m.dirty and _day_of(_read_files(path(""))) >= _day_of(prog):
		return false
	_write_files(prog)
	m.base = at
	m.dirty = false
	return true

func _day_of(prog: Dictionary) -> int:
	var sv = prog.get("save")
	return int(sv.get("day", 1)) if typeof(sv) == TYPE_DICTIONARY else 0

func _meta() -> Dictionary:
	var id := String(user.get("id", ""))
	if typeof(meta.get(id)) != TYPE_DICTIONARY:
		meta[id] = {"base": 0, "dirty": false}
	return meta[id]


# ---------- เซฟ / ซิงก์ ----------
## G.save() / Prof.save() เรียกตรงนี้ → รอสักพักแล้วส่งขึ้น Sheet ทีเดียว
func on_local_save() -> void:
	if mode != "online":
		return
	_seq += 1
	if not _meta().dirty:
		_meta().dirty = true
		_save_session()
	queue_sync()

func queue_sync() -> void:
	if mode == "online":
		_sync_timer.start()

func _read_files(prefix: String) -> Dictionary:
	var out := {}
	for k in ["save", "profile"]:
		var p: String = prefix + k + ".json"
		if FileAccess.file_exists(p):
			var d = JSON.parse_string(FileAccess.get_file_as_string(p))
			if typeof(d) == TYPE_DICTIONARY:
				out[k] = d
	return out

func _write_files(prog: Dictionary) -> void:
	for k in ["save", "profile"]:
		var p := path(k + ".json")
		if typeof(prog.get(k)) == TYPE_DICTIONARY:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(prog[k]))
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _push_progress() -> void:
	if mode != "online":
		return
	if _syncing:
		_sync_again = true
		return
	_syncing = true
	var m := _meta()
	var seq := _seq
	var r := await _call({"action": "save", "nickname": user.nickname, "pin_hash": pin_hash,
		"progress": _read_files(path("")), "day": G.day, "coins": Prof.coins()})
	_syncing = false
	if r.get("ok", false):
		m.base = int(r.get("progress_at", 0))
		m.dirty = seq != _seq
		_save_session()
	else:
		print("sync failed: ", r)   # ยัง dirty อยู่ → ส่งใหม่ตอนเซฟครั้งหน้าหรือเปิดเกมใหม่
	if _sync_again:
		_sync_again = false
		queue_sync()

## ความคืบหน้าเดิมในเครื่องนี้ที่เอามาใส่บัญชีใหม่ได้: บัญชีเฉพาะเครื่องล่าสุดที่ยังไม่ได้ย้าย หรือที่เล่นแบบไม่ล็อกอิน
## label "" = ไม่มี
func carry_source() -> Dictionary:
	var out := {"prefix": "user://", "label": ""}
	var who := ""
	var old = _local_users().get(nick_key(last_nick)) if online() else null
	if typeof(old) == TYPE_DICTIONARY:
		out.prefix = _prefix(old.user.id)
		who = "ของ %s " % old.user.nickname
	var g := _read_files(out.prefix)
	if not g.is_empty():
		var pr: Dictionary = g.get("profile", {})
		out.label = "%sวันที่ %d · 🪙 %d" % [who, maxi(1, _day_of(g)), int(pr.get("coins", 0))]
	return out

## บันทึกผลประเมิน MMSE ลงชีต Results (เฉพาะตอนล็อกอินกับ Google Sheet)
func log_result(data: Dictionary) -> void:
	if mode != "online":
		return
	_call({"action": "result", "nickname": user.nickname, "pin_hash": pin_hash, "data": data})

func _reload_game() -> void:
	G.reload()
	Prof.reload()
	Prof.coins_changed.emit()


# ---------- บัญชีเฉพาะเครื่องนี้ (ยังไม่ได้เชื่อม Google Sheet) ----------
func _local_users() -> Dictionary:
	if FileAccess.file_exists(LOCAL_USERS):
		var d = JSON.parse_string(FileAccess.get_file_as_string(LOCAL_USERS))
		if typeof(d) == TYPE_DICTIONARY:
			return d
	return {}

func _forget_local(nick: String) -> void:
	var all := _local_users()
	all.erase(nick_key(nick))
	var f := FileAccess.open(LOCAL_USERS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all))

func _local_register(nick: String, h: String, extra: Dictionary) -> Dictionary:
	var all := _local_users()
	var k := nick_key(nick)
	if all.has(k):
		return {"ok": false, "error": "exists"}
	var u := {"id": "L%d" % (Time.get_unix_time_from_system() * 1000), "nickname": nick.strip_edges(), "extra": extra}
	all[k] = {"user": u, "pin_hash": h}
	var f := FileAccess.open(LOCAL_USERS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all))
	return {"ok": true, "user": u}

func _local_login(nick: String, h: String) -> Dictionary:
	var all := _local_users()
	var k := nick_key(nick)
	if not all.has(k):
		return {"ok": false, "error": "not_found"}
	if all[k].pin_hash != h:
		return {"ok": false, "error": "wrong_pin"}
	return {"ok": true, "user": all[k].user}


# ---------- เรียก Google Apps Script ----------
func device() -> String:
	var d := OS.get_name()
	for f in ["web_android", "web_ios", "web_macos", "web_windows", "web_linuxbsd"]:
		if OS.has_feature(f):
			d = f.replace("web_", "Web ")
	if DisplayServer.is_touchscreen_available():
		d += " (touch)"
	return d

func _call(body: Dictionary) -> Dictionary:
	body.device = device()
	body.version = VERSION
	var req := HTTPRequest.new()
	req.timeout = TIMEOUT
	req.max_redirects = 5
	add_child(req)
	# text/plain = ไม่ต้องมี CORS preflight (Apps Script ไม่รองรับ OPTIONS)
	var err := req.request(String(cfg.script_url).strip_edges(), ["Content-Type: text/plain;charset=utf-8"],
		HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		req.queue_free()
		return {"ok": false, "error": "net"}
	var res: Array = await req.request_completed
	req.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] >= 400:
		print("login request failed: result=%d code=%d" % [res[0], res[1]])
		return {"ok": false, "error": "net"}
	var d = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		return {"ok": false, "error": "server"}
	return d
