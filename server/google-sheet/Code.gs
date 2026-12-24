/**
 * Virtual MMSE — ระบบล็อกอินเก็บลง Google Sheet (Google Apps Script)
 *
 * วิธีติดตั้ง: ดู server/google-sheet/README.md (ภาษาไทย)
 *   1) เปิด Google Sheet → ส่วนขยาย (Extensions) → Apps Script
 *   2) ลบโค้ดเดิม แล้ววางไฟล์นี้ทั้งไฟล์ → บันทึก
 *   3) ทำให้ใช้งานได้ (Deploy) → การทำให้ใช้งานได้รายการใหม่ → เว็บแอป
 *      ดำเนินการในฐานะ: ฉัน · ผู้ที่มีสิทธิ์เข้าถึง: ทุกคน
 *   4) คัดลอก URL ที่ลงท้ายด้วย /exec ไปใส่ใน data/login_config.json ช่อง "script_url"
 *
 * ชีตที่สคริปต์สร้างให้เอง (ถ้ายังไม่มี):
 *   Users   — 1 แถวต่อผู้เล่น (ชื่อเล่น, PIN ที่เข้ารหัสแล้ว, ช่องข้อมูลเพิ่มเติม, ความคืบหน้าในเกม)
 *   Logins  — บันทึกทุกครั้งที่สมัคร / เข้าสู่ระบบ / ใส่ PIN ผิด
 *   Results — ผลการประเมิน MMSE แต่ละรอบ
 *
 * ความปลอดภัย:
 *   - ไม่มีการเก็บ PIN ตรง ๆ: เกมส่ง SHA-256 ของ PIN มา แล้วสคริปต์เข้ารหัสซ้ำอีกชั้นด้วย
 *     ค่าลับ (pepper) ที่เก็บใน Script Properties — คนที่เปิดชีตได้จึงเดา PIN จากคอลัมน์ pin_hash ไม่ได้
 *   - ใส่ PIN ผิด 5 ครั้งติดกัน → ล็อกบัญชีนั้น 10 นาที
 *   - อย่าให้ผู้เล่นใช้รหัสผ่านจริงเป็น PIN
 *
 * ผู้เล่นลืม PIN: ลบค่าในช่อง pin_hash ของแถวนั้นในชีต Users → PIN ที่ใส่ครั้งถัดไปจะกลายเป็น PIN ใหม่
 */

/** ปล่อยว่างไว้ถ้าสร้างสคริปต์จากเมนูในชีตโดยตรง · ใส่ id ของชีตเฉพาะเมื่อสคริปต์อยู่คนละบัญชีกับชีต */
var SHEET_ID = '';

var SHEET_USERS = 'Users';
var SHEET_LOGINS = 'Logins';
var SHEET_RESULTS = 'Results';

var USER_COLS = ['user_id', 'nickname', 'pin_hash', 'created_at', 'last_login', 'login_count',
  'day', 'coins', 'progress_at', 'fails', 'locked_until', 'progress'];
var LOGIN_COLS = ['time', 'user_id', 'nickname', 'action', 'device', 'game_version'];
var RESULT_COLS = ['time', 'user_id', 'nickname', 'place', 'difficulty', 'mode', 'case',
  'score_given', 'score_truth', 'score_max', 'stars', 'miss', 'coins'];

/** คอลัมน์ที่เป็นตัวเลขหรือเวลา — คอลัมน์อื่นเก็บเป็นข้อความล้วน (ชื่อเล่น "007" จะได้ไม่กลายเป็น 7) */
var PLAIN_COLS = ['created_at', 'last_login', 'login_count', 'day', 'coins', 'progress_at', 'fails', 'locked_until',
  'time', 'score_given', 'score_truth', 'score_max', 'stars', 'miss'];

var MAX_FAILS = 5;
var LOCK_MINUTES = 10;
var MAX_PROGRESS = 45000;   // ตัวอักษรต่อเซลล์ (Google Sheet รับได้ราว 50,000)
var NICK_MIN = 2;
var NICK_MAX = 24;


// ---------- จุดเข้า ----------

function doPost(e) {
  var req;
  try {
    req = JSON.parse((e && e.postData && e.postData.contents) || '{}');
  } catch (err) {
    return reply_({ ok: false, error: 'bad_json' });
  }
  return reply_(handle_(req));
}

/** เปิด URL /exec ในเบราว์เซอร์เพื่อเช็คว่าติดตั้งสำเร็จ */
function doGet(e) {
  return reply_({ ok: true, service: 'virtual-mmse-login', time: new Date().toISOString() });
}

function handle_(req) {
  var lock = LockService.getScriptLock();
  try {
    lock.waitLock(20000);
  } catch (err) {
    return { ok: false, error: 'busy' };
  }
  try {
    ensureSheets_();
    switch (String(req.action || '')) {
      case 'ping': return { ok: true };
      case 'register': return register_(req);
      case 'login': return login_(req);
      case 'save': return save_(req);
      case 'result': return result_(req);
    }
    return { ok: false, error: 'bad_action' };
  } catch (err) {
    console.error(err);
    return { ok: false, error: 'server', detail: String(err) };
  } finally {
    lock.releaseLock();
  }
}

function reply_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}


// ---------- คำสั่ง ----------

function register_(req) {
  var nick = cleanNick_(req.nickname);
  if (!nick) return { ok: false, error: 'bad_nickname' };
  if (!validHash_(req.pin_hash)) return { ok: false, error: 'bad_pin' };
  var sh = sheet_(SHEET_USERS);
  if (findUser_(sh, nick)) return { ok: false, error: 'exists' };
  var extra = cleanExtra_(req.extra);
  var head = ensureCols_(sh, Object.keys(extra));
  var now = new Date();
  var id = 'U' + Utilities.getUuid().replace(/-/g, '').substring(0, 10).toUpperCase();
  var row = {};
  row.user_id = id;
  row.nickname = nick;
  row.pin_hash = pepper_(req.pin_hash);
  row.created_at = now;
  row.last_login = now;
  row.login_count = 1;
  row.fails = 0;
  for (var k in extra) row[k] = extra[k];
  addRow_(sh, head, row);
  logLogin_(id, nick, 'register', req);
  return { ok: true, user: { id: id, nickname: nick, extra: extra }, progress: null, progress_at: 0 };
}

function login_(req) {
  var u = authUser_(req);
  if (!u.ok) return u;
  var sh = u.sheet;
  var r = u.row;
  var now = new Date();
  setCell_(sh, u.head, r, 'last_login', now);
  setCell_(sh, u.head, r, 'login_count', Number(u.data.login_count || 0) + 1);
  logLogin_(u.data.user_id, u.data.nickname, 'login', req);
  var progress = null;
  if (u.data.progress) {
    try { progress = JSON.parse(u.data.progress); } catch (err) { progress = null; }
  }
  var extra = {};
  u.head.forEach(function (h) { if (USER_COLS.indexOf(h) < 0 && h) extra[h] = u.data[h]; });
  return {
    ok: true,
    user: { id: u.data.user_id, nickname: u.data.nickname, extra: extra },
    progress: progress,
    progress_at: Number(u.data.progress_at || 0)
  };
}

function save_(req) {
  var u = authUser_(req, true);
  if (!u.ok) return u;
  var text = JSON.stringify(req.progress || {});
  if (text.length > MAX_PROGRESS) return { ok: false, error: 'too_big' };
  var at = Date.now();   // ใช้เวลาของเซิร์ฟเวอร์ นาฬิกาเครื่องผู้เล่นเพี้ยนก็ไม่เป็นไร
  setCell_(u.sheet, u.head, u.row, 'progress', text);
  setCell_(u.sheet, u.head, u.row, 'progress_at', at);
  if (req.day !== undefined) setCell_(u.sheet, u.head, u.row, 'day', Number(req.day) || 0);
  if (req.coins !== undefined) setCell_(u.sheet, u.head, u.row, 'coins', Number(req.coins) || 0);
  return { ok: true, progress_at: at };
}

function result_(req) {
  var u = authUser_(req, true);
  if (!u.ok) return u;
  var d = req.data || {};
  var row = {
    time: new Date(), user_id: u.data.user_id, nickname: u.data.nickname,
    place: d.place, difficulty: d.difficulty, mode: d.mode, 'case': d['case'],
    score_given: d.score_given, score_truth: d.score_truth, score_max: d.score_max,
    stars: d.stars, miss: d.miss, coins: d.coins
  };
  var sh = sheet_(SHEET_RESULTS);
  addRow_(sh, RESULT_COLS, row);
  return { ok: true };
}


// ---------- ผู้ใช้ ----------

/** ตรวจชื่อเล่น + PIN · quiet = ไม่บันทึกลง Logins (ใช้ตอนเซฟ) */
function authUser_(req, quiet) {
  var nick = cleanNick_(req.nickname);
  if (!nick) return { ok: false, error: 'bad_nickname' };
  if (!validHash_(req.pin_hash)) return { ok: false, error: 'bad_pin' };
  var sh = sheet_(SHEET_USERS);
  var found = findUser_(sh, nick);
  if (!found) return { ok: false, error: 'not_found' };
  var now = Date.now();
  var locked = Number(found.data.locked_until || 0);
  if (locked > now) {
    return { ok: false, error: 'locked', wait_min: Math.ceil((locked - now) / 60000) };
  }
  if (String(found.data.pin_hash) === '' && !quiet) {   // เจ้าของชีตลบ pin_hash ให้ตั้ง PIN ใหม่
    found.data.pin_hash = pepper_(req.pin_hash);
    setCell_(sh, found.head, found.row, 'pin_hash', found.data.pin_hash);
    logLogin_(found.data.user_id, found.data.nickname, 'reset_pin', req);
  }
  if (pepper_(req.pin_hash) !== String(found.data.pin_hash)) {
    var fails = Number(found.data.fails || 0) + 1;
    setCell_(sh, found.head, found.row, 'fails', fails >= MAX_FAILS ? 0 : fails);
    if (fails >= MAX_FAILS) setCell_(sh, found.head, found.row, 'locked_until', now + LOCK_MINUTES * 60000);
    if (!quiet) logLogin_(found.data.user_id, found.data.nickname, 'wrong_pin', req);
    return fails >= MAX_FAILS
      ? { ok: false, error: 'locked', wait_min: LOCK_MINUTES }
      : { ok: false, error: 'wrong_pin', left: MAX_FAILS - fails };
  }
  if (Number(found.data.fails || 0) !== 0) setCell_(sh, found.head, found.row, 'fails', 0);
  if (found.data.locked_until) setCell_(sh, found.head, found.row, 'locked_until', '');
  found.ok = true;
  found.sheet = sh;
  return found;
}

function findUser_(sh, nick) {
  var values = sh.getDataRange().getValues();
  var head = values[0].map(String);
  var c = head.indexOf('nickname');
  var key = nickKey_(nick);
  for (var i = 1; i < values.length; i++) {
    if (nickKey_(values[i][c]) === key) {
      var data = {};
      head.forEach(function (h, j) { data[h] = values[i][j]; });
      return { row: i + 1, head: head, data: data };
    }
  }
  return null;
}

function cleanNick_(s) {
  s = String(s || '').replace(/\s+/g, ' ').trim();
  if (s.length < NICK_MIN || s.length > NICK_MAX) return '';
  if (/^[=+\-@]/.test(s)) return '';   // กันสูตรใน Google Sheet
  return s;
}

function nickKey_(s) {
  return String(s || '').replace(/\s+/g, ' ').trim().toLowerCase();
}

function validHash_(h) {
  return /^[0-9a-f]{64}$/.test(String(h || ''));
}

/** ช่องข้อมูลเพิ่มเติม (ตั้งได้ใน data/login_config.json) — ชื่อช่องเป็นตัวอักษร/ตัวเลข/_ เท่านั้น */
function cleanExtra_(extra) {
  var out = {};
  if (!extra || typeof extra !== 'object') return out;
  Object.keys(extra).slice(0, 10).forEach(function (k) {
    if (!/^[A-Za-z0-9_]{1,32}$/.test(k) || USER_COLS.indexOf(k) >= 0) return;
    out[k] = safeCell_(String(extra[k] === undefined ? '' : extra[k]).substring(0, 100));
  });
  return out;
}

/** กันข้อความที่ขึ้นต้นเหมือนสูตรใน Google Sheet */
function safeCell_(v) {
  if (typeof v === 'string') return v.replace(/^[=+\-@\s]+/, '');
  return v === undefined || v === null ? '' : v;
}

function pepper_(clientHash) {
  var props = PropertiesService.getScriptProperties();
  var p = props.getProperty('PEPPER');
  if (!p) {
    p = Utilities.getUuid() + Utilities.getUuid();
    props.setProperty('PEPPER', p);
  }
  var bytes = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, p + ':' + clientHash, Utilities.Charset.UTF_8);
  return bytes.map(function (b) { return ('0' + (b & 0xff).toString(16)).slice(-2); }).join('');
}


// ---------- ชีต ----------

function book_() {
  return SHEET_ID ? SpreadsheetApp.openById(SHEET_ID) : SpreadsheetApp.getActiveSpreadsheet();
}

function sheet_(name) {
  return book_().getSheetByName(name);
}

function ensureSheets_() {
  var ss = book_();
  [[SHEET_USERS, USER_COLS], [SHEET_LOGINS, LOGIN_COLS], [SHEET_RESULTS, RESULT_COLS]].forEach(function (p) {
    var sh = ss.getSheetByName(p[0]);
    if (!sh) sh = ss.insertSheet(p[0]);
    if (sh.getLastRow() === 0) {
      sh.appendRow(p[1]);
      sh.setFrozenRows(1);
      sh.getRange(1, 1, 1, p[1].length).setFontWeight('bold');
    }
  });
  ensureCols_(ss.getSheetByName(SHEET_USERS), USER_COLS);
}

/** เพิ่ม 1 แถวท้ายชีต ตั้งรูปแบบช่องก่อนใส่ค่า */
function addRow_(sh, head, row) {
  var r = sh.getLastRow() + 1;
  if (r > sh.getMaxRows()) sh.insertRowsAfter(sh.getMaxRows(), 100);
  var range = sh.getRange(r, 1, 1, head.length);
  range.setNumberFormats([head.map(function (h) {
    if (/^(time|created_at|last_login)$/.test(h)) return 'yyyy-mm-dd hh:mm:ss';
    return PLAIN_COLS.indexOf(h) >= 0 ? '0' : '@';
  })]);
  range.setValues([head.map(function (h) { return safeCell_(row[h]); })]);
}

/** เพิ่มหัวคอลัมน์ที่ยังไม่มีไว้ท้ายตาราง แล้วคืนหัวคอลัมน์ทั้งหมด */
function ensureCols_(sh, cols) {
  var last = Math.max(sh.getLastColumn(), 1);
  var head = sh.getRange(1, 1, 1, last).getValues()[0].map(String);
  while (head.length && head[head.length - 1] === '') head.pop();
  var add = cols.filter(function (c) { return head.indexOf(c) < 0; });
  if (add.length) {
    sh.getRange(1, head.length + 1, 1, add.length).setValues([add]).setFontWeight('bold');
    head = head.concat(add);
  }
  return head;
}

function setCell_(sh, head, row, col, value) {
  var c = head.indexOf(col);
  if (c < 0) {
    head = ensureCols_(sh, [col]);
    c = head.indexOf(col);
  }
  sh.getRange(row, c + 1).setValue(value);
}

function logLogin_(id, nick, action, req) {
  addRow_(sheet_(SHEET_LOGINS), LOGIN_COLS, {
    time: new Date(), user_id: id, nickname: nick, action: action,
    device: String(req.device || '').substring(0, 60), game_version: String(req.version || '').substring(0, 20)
  });
}
