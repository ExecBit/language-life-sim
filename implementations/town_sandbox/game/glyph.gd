extends Control
var mark=""
var tint=Color.WHITE

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(24,24)

func stroke(points):
	var line=PackedVector2Array()
	for i in range(0,points.size(),2): line.append(Vector2(points[i],points[i+1]))
	draw_polyline(line,tint,1.8,true)

func _draw():
	var c=Vector2(12,12)
	match mark:
		"play": draw_colored_polygon(PackedVector2Array([Vector2(6,3),Vector2(21,12),Vector2(6,21)]),tint)
		"plus":
			draw_circle(c,9,tint,false,1.7,true)
			stroke([7,12,17,12])
			stroke([12,7,12,17])
		"globe":
			draw_circle(c,9.3,tint,false,1.7,true)
			stroke([3,12,21,12])
			for k in [-1,1]:
				stroke([12,3,12+3*k,6,12+4*k,12,12+3*k,18,12,21])
		"settings":
			for i in 3:
				var p=Vector2(7 if i!=1 else 17,5+i*7)
				draw_line(Vector2(2,p.y),p-Vector2(3,0),tint,1.7,true)
				draw_line(p+Vector2(3,0),Vector2(22,p.y),tint,1.7,true)
				draw_circle(p,2.4,tint,false,1.7,true)
		"exit":
			stroke([12,4,4,4,4,20,12,20])
			stroke([9,12,22,12,17,7])
			stroke([22,12,17,17])
		"save":
			stroke([3,3,17,3,21,7,21,21,3,21,3,3])
			stroke([7,3,7,10,16,10,16,3])
			stroke([8,21,8,15,16,15,16,21])
		"load":
			stroke([3,9,4,20,20,20,22,9,3,9,3,4,10,4,13,6,20,6,20,9])
		"flight":
			stroke([2,10,22,2,14,22,11,13,2,10])
			stroke([11,13,22,2])
		"tools":
			stroke([9,6,3,12,9,18])
			stroke([15,6,21,12,15,18])
		_:
			for i in 3: draw_circle(Vector2(5+7*i,12),1.9,tint,true,-1,true)
