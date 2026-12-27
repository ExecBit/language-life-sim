extends Control
## Analogue tachometer around a digital speed display. Only drawn while driving.
var velocity=0
var ratio="N"
var rev=0.
var lights=false
var brake=false

func _init():
	custom_minimum_size=Vector2(164,154)
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func display(speed,gear,rpm,lamps,braking):
	velocity=roundi(absf(speed)*3.6)
	ratio="R" if speed<-.03 else "N" if absf(speed)<.03 else str(gear)
	rev=clampf(rpm/6200.,.0,1.)
	lights=lamps
	brake=braking
	queue_redraw()

func _draw():
	var c=Vector2(82,77)
	draw_circle(c,74,Color("101d35e7"),true,-1,true)
	var font=get_theme_default_font()
	var a=PI*.759
	var b=PI*2.241
	draw_arc(c,64,a,b,76,Color("415274"),5.,true)
	draw_arc(c,64,a,lerpf(a,b,rev),76,Color("82ebd2" if rev<.88 else "ff9478"),5.,true)
	for i in 13:
		var t=lerpf(a,b,i/12.)
		var v=Vector2(cos(t),sin(t))
		draw_line(c+v*54,c+v*58,Color("ff8368" if i>10 else "c3d6e8"),1.6,true)
	draw_string(font,Vector2(18,83),str(velocity),HORIZONTAL_ALIGNMENT_CENTER,128,41,Color.WHITE)
	draw_string(font,Vector2(18,101),"км/ч",HORIZONTAL_ALIGNMENT_CENTER,128,14,Color("b8cce6"))
	var accent=Color("ff917a" if brake else "fcd48d")
	draw_circle(Vector2(82,126),13,accent,true,-1,true)
	draw_string(font,Vector2(65,132),ratio,HORIZONTAL_ALIGNMENT_CENTER,34,17,Color("172339"))
	if lights:
		draw_arc(Vector2(47,104),6,-PI/2,PI/2,16,Color("95ffe0"),2,true)
		for j in 3: draw_line(Vector2(39,102+j*4),Vector2(45,100+j*4),Color("95ffe0"),1.6,true)
