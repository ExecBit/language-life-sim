extends Control
## Painted daylight arc, clock, and wallet. Nothing here captures input.
var day=1
var minute=540
var coins=0

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(268,52)

func update_clock(d,t,c):
	day=int(d)
	minute=int(t)
	coins=int(c)
	queue_redraw()

func _draw():
	var font=get_theme_default_font()
	var cream=Color("fff9e7")
	var gold=Color("ffcc75")
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("0a2634e6")
	bg.set_corner_radius_all(24)
	var money=str(coins)+" €"
	var day_width=maxf(68,font.get_string_size("День %d"%day,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+14)
	var width=font.get_string_size(money,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	draw_style_box(bg,Rect2(0,0,166+day_width+width,50))
	var pt=Vector2(27,25)
	if minute<1080:
		draw_circle(pt,7.5,gold,true,-1,true)
		for i in 8:
			var r=Vector2.UP.rotated(i*TAU/8.)
			draw_line(pt+r*10.,pt+r*13.5,gold,2,true)
	else:
		draw_circle(pt,11,cream,true,-1,true)
		draw_circle(pt+Vector2(5,-4),9.5,Color("122f3b"),true,-1,true)
		draw_circle(pt+Vector2(9,-7),2,gold,true,-1,true)
	draw_string(font,Vector2(52,32),"%02d:%02d"%[minute/60,minute%60],HORIZONTAL_ALIGNMENT_LEFT,-1,21,cream)
	draw_string(font,Vector2(125,31),"День %d"%day,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d4e4e6"))
	draw_line(Vector2(125+day_width,14),Vector2(125+day_width,36),Color("ffffff55"),1,true)
	draw_circle(Vector2(147+day_width,25),9,gold,true,-1,true)
	draw_arc(Vector2(147+day_width,25),6,0,TAU,24,Color("a86821"),1.4,true)
	draw_string(font,Vector2(163+day_width,32),money,HORIZONTAL_ALIGNMENT_LEFT,-1,19,cream)
