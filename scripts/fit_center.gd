class_name FitCenter
extends Container
## วางหน้าต่างกลางจอ และย่อให้พอดีถ้าสูง/กว้างเกินจอ (จอโทรศัพท์) — ใช้แทน CenterContainer กับหน้าต่างเต็มจอ

var gap := Vector2(16, 12)
var pop := 1.0:              # ตัวคูณสำหรับอนิเมชันเด้งตอนเปิด
	set(v):
		pop = v
		queue_sort()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	for c in get_children():
		if not c is Control or c.top_level:
			continue
		var ms: Vector2 = c.get_combined_minimum_size()
		var k := minf(1.0, minf((size.x - gap.x * 2) / maxf(ms.x, 1), (size.y - gap.y * 2) / maxf(ms.y, 1))) * pop
		c.pivot_offset = Vector2.ZERO
		c.size = ms
		c.scale = Vector2.ONE * k
		c.position = ((size - ms * k) * 0.5).round()
