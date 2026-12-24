class_name MiniGame
extends Control
## ฐานของมินิเกมตอนกลับห้อง — จบเกมแล้วปล่อย finished({score, max, good})
## เล่นได้ทั้งแตะ คลิก และคีย์บอร์ด (ปุ่ม/พื้นที่แตะใหญ่พอสำหรับโทรศัพท์)

signal finished(result: Dictionary)

var auto := false
var score := 0
var over := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func end(max_score: int, good_at: int) -> void:
	if over:
		return
	over = true
	S.play("cheer" if score >= good_at else "ok")
	await get_tree().create_timer(0.7).timeout
	finished.emit({"score": score, "max": max_score, "good": score >= good_at})
	queue_free()


## ข้อความเด้งลอยขึ้นแล้วหาย
func pop(t: String, at: Vector2, col: Color = Color.WHITE, sz: int = 28) -> void:
	var l := UI.title(t, sz, col, UI.INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	add_child(l)
	l.reset_size()
	l.position.x -= l.size.x * 0.5
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", at.y - 46, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


static func key_of(e: InputEvent) -> int:
	return e.physical_keycode if e is InputEventKey and e.pressed and not e.echo else 0
