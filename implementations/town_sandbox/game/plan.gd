extends Control
## A walking map drawn from the very same footprints and entrances as the town.
const Atlas=preload("../data/atlas.gd")
const NAMES={"home":"Дом","school":"Schule","shop":"Laden","office":"Amt","garden":"Garten","work":"Holz","bakery":"Brot","cafe":"Café"}
const INK=Color("193f47")
const WATER=Color("72b8bd")
const PAPER=Color("ecdfbf")
const ROAD=Color("fff6db")
var en=false
var player:Vector3
var yaw:float
var unit:float

func _init(pos:Vector3,angle:float):
	player=pos
	yaw=angle
	mouse_filter=MOUSE_FILTER_IGNORE

func point(x,z):
	return size/2+Vector2(x,z)*unit

func patch(x,z,w,d,color):
	draw_rect(Rect2(point(x-w*.5,z-d*.5),Vector2(w,d)*unit),color)

func caption(title,pt,color,font_size=15):
	draw_string(get_theme_default_font(),pt+Vector2(-56,font_size*.34),title,HORIZONTAL_ALIGNMENT_CENTER,112,font_size,color)

func _draw():
	unit=minf(size.x/82,size.y/70)
	var area=Rect2(point(-40,-33),Vector2(80,66)*unit)
	var edge=StyleBoxFlat.new()
	edge.bg_color=PAPER
	edge.set_corner_radius_all(14)
	draw_style_box(edge,area)
	# Terraces, canal-side paths and the two separate street crossings.
	patch(0,-16,78,4,ROAD)
	patch(-23,-4,3.8,25,ROAD)
	patch(21,-4,3.8,25,ROAD)
	patch(-35,11,3.8,17,ROAD)
	patch(-23,5,29,2.8,ROAD)
	patch(-21,19,32,3,ROAD)
	patch(13,6,18,3.5,ROAD)
	patch(13,22,18,3,ROAD)
	for i in [-1,1]:
		patch(i*6,2,4,59,ROAD)
		patch(i*4.25,0,.53,66,Color("d4b28b"))
	patch(0,0,8,66,WATER)
	patch(0,32,77,2,WATER)
	for i in range(-10,11):
		var start=point(sin(i*3)*1.6,i*3)
		draw_line(start-Vector2(5,0),start+Vector2(5,0),Color("b1ded5"),1.7,true)
	for b in Atlas.BLOCKS:
		patch(b[0],b[1],b[2],b[3],Color("c6ae88"))
		patch(b[0],b[1]-.5,b[2]-.6,b[3]-.65,Color("ddc59f"))
	for z in Atlas.BRIDGES:
		patch(0,z,9,5,Color("905e42"))
		patch(0,z,9,4,Color("f7c883"))
		for i in range(-4,5): patch(i,z,.095,4,Color("c48454"))
	for p in Atlas.TREES:
		var at=point(p[0],p[1])
		draw_circle(at,unit*1.14,Color("77976a"),true,-1,true)
		draw_circle(at-Vector2(1.4,1.9),unit*.92,Color("abc080"),true,-1,true)
	for id in Atlas.PLACES:
		var v=Atlas.PLACES[id]
		var w=v[3] if v[2]==0 else v[4]
		var d=v[4] if v[2]==0 else v[3]
		var door=Atlas.frame(id)*Vector3(0,0,v[4]*.5)
		var dest=point(door.x,door.z)
		var road=point(door.x,-16 if door.z<-19 else 19 if door.z>10 else 6)
		if id=="work": road=point(21,door.z)
		draw_line(dest,road,ROAD,unit*2.7,true)
		patch(v[0],v[1]+.3,w,d,Color("a48662"))
		patch(v[0],v[1]-.2,w,d,Color(v[6]).darkened(.21))
		patch(v[0],v[1]-d*.5,w,.56,Color(v[6]).lightened(.35))
		draw_circle(dest,5,INK,true,-1,true)
		draw_circle(dest,3.7,ROAD,true,-1,true)
		caption(preload("../data/english.gd").PLACES[id] if en else NAMES[id],point(v[0],v[1]-.3),ROAD,clampi(int(unit*2.35),13,17))
	var stall=Atlas.STALL
	var pier=Atlas.PIER
	patch(stall.x,stall.y,3.8,1.8,Color("b45b34"))
	patch(pier.x,pier.y,4,1.6,Color("ad7e58"))
	caption("Market" if en else "Markt",point(-11,27),INK,16)
	caption("Pier" if en else "Steg",point(19,29),INK,16)
	caption("N ↑",point(-35,26),INK,17)
	if player.x< -39: return
	var you=point(player.x,player.z)
	var front=Vector2.UP.rotated(-yaw)
	draw_circle(you,13,INK,true,-1,true)
	draw_circle(you,11.5,Color.WHITE,true,-1,true)
	draw_colored_polygon(PackedVector2Array([you+front*15,you+front.rotated(2.4)*10,you+front.rotated(-2.4)*10]),Color("d64423"))
