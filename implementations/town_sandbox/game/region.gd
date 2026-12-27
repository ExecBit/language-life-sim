extends Control
const Valley=preload("../data/valley.gd")
var player
var car
func _init():
	custom_minimum_size.y=158
	size_flags_horizontal=Control.SIZE_EXPAND_FILL

func point(x,z):
	return Vector2((x+806)/846.*size.x,(-77.-z)*-1.19+8.)

func _draw():
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("dfdfbf")
	bg.set_corner_radius_all(16)
	draw_style_box(bg,Rect2(Vector2.ZERO,size))
	var route=PackedVector2Array()
	for x in range(-790,-38,3): route.append(point(x,Valley.road(x)))
	draw_polyline(route,Color("faf1d5"),11,true)
	draw_polyline(route,Color("397371"),3,true)
	for i in 3:
		var pt=point(Valley.STOPS[i],-16)
		draw_circle(pt,10.,Color("397371"))
		draw_circle(pt,6.,Color("fff6db"))
		var at=clampf(pt.x-52.,5.,size.x-112.)
		draw_string(get_theme_default_font(),Vector2(at,31),Valley.NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,107,17,Color("214451"))
	var marker=point(car.x,car.z)
	draw_rect(Rect2(marker-Vector2(7,5),Vector2(14,10)),Color("284466"))
	draw_circle(point(player.x,player.z),7.,Color("fff2d6"))
	draw_circle(point(player.x,player.z),5.,Color("c24735"))
