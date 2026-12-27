extends Control
const Valley=preload("../data/valley.gd")
const SEA=Color("82bec3")
const INK=Color("1c464a")
const PAPER=Color("fffae7")
var player
var car
var yaw=0.
func _init():
	custom_minimum_size.y=233
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true

func point(x,z):
	return Vector2((x+1809.)/1906.*size.x,(186.+z)/413.*size.y)

func caption(s,p,tint=INK,h=16):
	var font=get_theme_default_font()
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x
	p.x=clampf(p.x,w*.5+6.,size.x-w*.5-6.)
	var at=p+Vector2(-w*.5,h*.35)
	draw_string_outline(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,4,PAPER)
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,tint)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),SEA)
	for i in 100:
		var p=Vector2(fposmod(i*74.113,size.x),fposmod(i*13.04,size.y))
		draw_line(p,p+Vector2(7,0),Color("b1ddda"),1.1,true)
	var north=PackedVector2Array()
	var south=PackedVector2Array()
	var route=PackedVector2Array()
	for u in range(39,1761,4):
		north.append(point(-u,Valley.inland(u)))
		south.append(point(-u,Valley.edge(u)))
		route.append(point(-u,Valley.road(-u)))
	south.reverse()
	var land=north+south
	draw_colored_polygon(land,Color("d9dfb1"))
	draw_polyline(south,Color("efdeb4"),3.,true)
	draw_rect(Rect2(point(-42,-33),Vector2(size.x*.046,39)),Color("d9dfb1"))
	for i in 115:
		var x=-fposmod(i*324.13,1580.)-106.
		var z=Valley.road(x)-32.-fposmod(i*64.2,112.)
		if z<Valley.inland(-x)+9: continue
		var p=point(x,z)
		for j in 4:
			draw_circle(p+Vector2(sin(j*2.17+i)*4.,cos(j*1.41)*3.),3.8,Color("75975a99"),true,-1,true)
	for lane in Valley.lanes():
		var path=PackedVector2Array()
		for q in lane: path.append(point(q.x,q.y))
		draw_polyline(path,Color("bf9769"),4.,true)
		draw_polyline(path,PAPER,2.,true)
	for i in 3:
		var x=Valley.STOPS[i]
		var pt=point(x,-16)
		for j in range(-4,5):
			for k in [-1,1]:
				if i==2 and j%2==0: continue
				draw_rect(Rect2(pt+Vector2(j*5.25,k*(7+posmod(j*7,4))),Vector2(4,4)),Color("c38054"))
	draw_polyline(route,Color("8c7054"),8.,true)
	draw_polyline(route,PAPER,5.,true)
	for i in 3:
		var pt=point(Valley.STOPS[i],-16)
		draw_circle(pt,7.,INK,true,-1,true)
		draw_circle(pt,3.8,PAPER,true,-1,true)
		caption(Valley.NAMES[i],pt+Vector2(0,-29.),INK,17)
	caption("Дамба",point(-770,131),Color("266d76"),14)
	caption("Луга",point(-472,28),Color("546d3c"),14)
	var park=point(car.x,car.z)
	var badge=park+Vector2(0,27 if park.y<size.y-40 else -27)
	draw_line(park,badge,INK,2.,true)
	draw_circle(badge,10.,INK,true,-1,true)
	draw_string(get_theme_default_font(),badge+Vector2(-4.4,5.3),"P",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
	var pt=point(player.x,player.z)
	var dir=Vector2.UP.rotated(-yaw)
	draw_circle(pt,8.,PAPER,true,-1,true)
	draw_colored_polygon(PackedVector2Array([pt+dir*11.,pt+dir.rotated(2.42)*8.,pt+dir.rotated(-2.42)*8.]),Color("c54e30"))
