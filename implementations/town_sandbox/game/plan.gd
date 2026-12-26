extends Control
const Book=preload("../data/town.gd")
const Quay=preload("../visual/quay.gd")
var player:Vector3
var yaw:float

func _init(pos:Vector3,angle:float):
	player=pos
	yaw=angle
	custom_minimum_size.y=305

func _draw():
	var center=size/2
	var font=ThemeDB.fallback_font
	var scale_map=Vector2(minf(size.x/36,15),9.2)
	draw_rect(Rect2(Vector2.ZERO,size),Color("e7d0ac"))
	draw_rect(Rect2(0,size.y-32,size.x,32),Color("56999a"))
	for id in Quay.SPOTS:
		var at=Quay.SPOTS[id]
		var point=center+Vector2(at[0],at[1])*scale_map
		var title={"school":"Schule","home":"Дом","bakery":"Bäckerei","work":"Werkstatt","garden":"Garten","cafe":"Café","shop":"Laden"}[id]
		draw_rect(Rect2(point-Vector2(45,23),Vector2(90,46)),Color("995248"))
		draw_string(font,point+Vector2(-45,6),title,HORIZONTAL_ALIGNMENT_CENTER,90,16)
	draw_circle(center+Vector2(-3.5,0)*scale_map,16,Color("56999a"))
	draw_string(font,center+Vector2(-45,90),"Порт",HORIZONTAL_ALIGNMENT_CENTER,90,16,Color("203642"))
	for spot in Quay.PEOPLE.values():
		draw_circle(center+Vector2(spot[0],spot[1])*scale_map,4,Color("3b5547"))
	var you=center+Vector2(player.x,player.z)*scale_map
	var forward=Vector2(0,-1).rotated(-yaw)
	draw_circle(you,10,Color("fff1cd"))
	draw_colored_polygon(PackedVector2Array([you+forward*14,you+forward.rotated(2.4)*10,you+forward.rotated(-2.4)*10]),Color("155880"))
