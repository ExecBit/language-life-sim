extends Control
# One group for time and weather, a separate wallet readout below the clock.
var day=1
var minute=540
var coins=0

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(184,79)

func update_clock(d,t,c):
	day=int(d)
	minute=int(t)
	coins=int(c)
	queue_redraw()

func _draw():
	var font=get_theme_default_font()
	var pale=Color("f4f7ff")
	var gold=Color("ffd491")
	var ink=Color("101c33eb")
	var box=StyleBoxFlat.new()
	box.bg_color=ink
	box.set_corner_radius_all(13)
	box.shadow_color=Color("07102237")
	box.shadow_size=5
	var label="День %d"%day
	var extent=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	draw_style_box(box,Rect2(0,0,131+extent,44))
	var pt=Vector2(22,22)
	if minute<1080:
		draw_circle(pt,6.1,gold,true,-1,true)
		for i in 8:
			var r=Vector2.UP.rotated(i*TAU/8.)
			draw_line(pt+r*8.6,pt+r*11.4,gold,1.9,true)
	else:
		draw_circle(pt,10,pale,true,-1,true)
		draw_circle(pt+Vector2(4,-4),8,ink,true,-1,true)
		draw_circle(pt+Vector2(8,-6),1.7,gold,true,-1,true)
	draw_string(font,Vector2(42,30),"%02d:%02d"%[minute/60,minute%60],HORIZONTAL_ALIGNMENT_LEFT,-1,23,pale)
	draw_line(Vector2(106,14),Vector2(106,30),Color("ffffff55"),1,true)
	draw_string(font,Vector2(118,27),label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("c4d6ef"))
	var money=str(coins)+" €"
	var width=font.get_string_size(money,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	box.set_corner_radius_all(10)
	draw_style_box(box,Rect2(0,49,width+46,30))
	draw_circle(Vector2(18,64),7,gold,true,-1,true)
	draw_arc(Vector2(18,64),4.7,0,TAU,24,Color("bb7e35"),1.2,true)
	draw_string(font,Vector2(33,70),money,HORIZONTAL_ALIGNMENT_LEFT,-1,17,gold)
