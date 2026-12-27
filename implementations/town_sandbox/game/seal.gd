extends Control
## Painted chapter mark. Scales with the book's type.
func _init():
	custom_minimum_size=Vector2(56,56)
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():
	var ink=Color("113340")
	var gold=Color("ffc773")
	var paper=Color("ffeed0")
	draw_circle(Vector2(28,28),26,gold,true,-1,true)
	draw_colored_polygon(PackedVector2Array([Vector2(19,38),Vector2(24,16),Vector2(32,16),Vector2(37,38)]),ink)
	draw_line(Vector2(21,17),Vector2(35,17),ink,3,true)
	draw_line(Vector2(26,12),Vector2(30,12),ink,3,true)
	draw_line(Vector2(23,27),Vector2(33,24),paper,4,true)
	for j in 2:
		var pts=PackedVector2Array()
		for i in 30: pts.append(Vector2(13+i,37+j*5+sin(i*.46)*1.5))
		draw_polyline(pts,ink,2.4,true)
