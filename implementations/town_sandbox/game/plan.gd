extends Control
const Atlas=preload("../data/atlas.gd")
const NAMES={"home":"Дом","school":"Schule","shop":"Laden","office":"Amt","garden":"Garten","work":"Holz","bakery":"Brot","cafe":"Café"}
const INK=Color("173743")
const WATER=Color("549496")
const PAPER=Color("f2dfb6")
var player:Vector3
var yaw:float
var unit:float

func _init(pos:Vector3,angle:float):
	player=pos
	yaw=angle
	custom_minimum_size.y=460

func point(x,z):
	return size/2+Vector2(x,z)*unit

func patch(x,z,w,d,color):
	draw_rect(Rect2(point(x-w*.5,z-d*.5),Vector2(w,d)*unit),color)

func caption(title,pt,color,font_size=15):
	draw_string(get_theme_default_font(),pt+Vector2(-56,font_size*.34),title,HORIZONTAL_ALIGNMENT_CENTER,112,font_size,color)

func _draw():
	unit=minf(size.x/82,size.y/70)
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	patch(0,0,8,70,WATER)
	draw_rect(Rect2(0,point(0,32).y,size.x,size.y-point(0,32).y),WATER)
	for b in Atlas.BLOCKS: patch(b[0],b[1],b[2],b[3],Color("c9ac85"))
	for z in Atlas.BRIDGES:
		patch(0,z,9,5,Color("865642"))
		patch(0,z,9,4,Color("dbc498"))
	for id in Atlas.PLACES:
		var v=Atlas.PLACES[id]
		var w=v[3] if v[2]==0 else v[4]
		var d=v[4] if v[2]==0 else v[3]
		patch(v[0],v[1],w,d,Color(v[6]).darkened(.24))
		var door=Atlas.frame(id)*Vector3(0,0,v[4]*.5)
		draw_circle(point(door.x,door.z),4,Color("fff8e6"))
		caption(NAMES[id],point(v[0],v[1]),Color.WHITE)
	caption("Markt",point(-7,24),INK,18)
	caption("Steg",point(19,26),INK,18)
	caption("N ↑",point(-36,27),INK,18)
	caption("Lindenhof",point(-25,-16),Color("915a42"))
	caption("Hafen",point(-22,26),Color("915a42"))
	var you=point(player.x,player.z)
	var front=Vector2.UP.rotated(-yaw)
	draw_circle(you,11,Color("fff8e6"))
	draw_colored_polygon(PackedVector2Array([you+front*15,you+front.rotated(2.4)*10,you+front.rotated(-2.4)*10]),Color("db4c24"))
