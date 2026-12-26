extends CanvasLayer
const GOLD=Color("ffcf83")
const LIGHT=Color("fff1d2")
var root=Control.new()
var hud=Control.new()
var bar=Label.new()
var tip=Label.new()
var toast=Label.new()
var aim=Label.new()
var cross=Label.new()
var panel:PanelContainer
var help_panel:PanelContainer
var dialog_panel:PanelContainer
var main:VBoxContainer
var overlay:VBoxContainer
var talk=preload("dialogue.gd").new()
var audio=AudioStreamPlayer.new()
var until=0

func box(tint:String,pad=9):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(tint)
	style.set_corner_radius_all(10)
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	style.content_margin_left=pad+6
	style.content_margin_right=pad+6
	return style

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme=Theme.new()
	theme.default_font_size=18
	for kind in ["Button","OptionButton"]:
		for k in ["normal","hover","pressed","disabled","focus"]:
			theme.set_stylebox(k,kind,box({"normal":"285359","hover":"37716b","pressed":"995434","disabled":"233b42","focus":"00000000"}[k]))
		theme.set_color("font_color",kind,LIGHT)
	for k in ["normal","read_only"]: theme.set_stylebox(k,"LineEdit",box("10252f"))
	theme.set_color("font_color","Label",LIGHT)
	root.theme=theme
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_label(bar,.025,.035)
	hud_label(tip,.5,.95)
	hud_label(aim,.5,.63)
	hud_label(toast,.5,.17)
	hud_label(cross,.5,.5)
	cross.text="•"
	cross.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	cross.add_theme_color_override("font_outline_color",Color("153344"))
	cross.add_theme_constant_override("outline_size",6)
	pair_panels()
	add_child(audio)

func hud_label(l,x,y):
	hud.add_child(l)
	l.add_theme_stylebox_override("normal",box("102833e8"))
	l.anchor_left=x
	l.anchor_top=y
	l.anchor_bottom=y
	l.anchor_right=x
	l.grow_horizontal=Control.GROW_DIRECTION_BOTH if x==.5 else Control.GROW_DIRECTION_END
	l.grow_vertical=Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",GOLD if l==aim or l==toast else LIGHT)
	l.add_theme_font_size_override("font_size",16 if l==tip else 19)

func pair_panels():
	panel=frame(.18,.09,.82,.91)
	main=contents(panel)
	dialog_panel=frame(.04,.26,.96,.985)
	var center=CenterContainer.new()
	dialog_panel.add_child(center)
	center.add_child(talk)
	help_panel=frame(.085,.055,.915,.945)
	overlay=contents(help_panel)
	fit()
	root.resized.connect(fit)

func fit():
	talk.custom_minimum_size.x=684
	dialog_panel.anchor_left=maxf(.02,.98-750/maxf(root.size.x,1))
	dialog_panel.anchor_right=.98
	dialog_panel.anchor_top=.1
	dialog_panel.anchor_bottom=.9

func frame(a,b,c,d):
	var p=PanelContainer.new()
	root.add_child(p)
	p.anchor_left=a
	p.anchor_top=b
	p.anchor_right=c
	p.anchor_bottom=d
	var bg=box("102931f8",18)
	bg.border_width_top=3
	bg.border_color=GOLD
	p.add_theme_stylebox_override("panel",bg)
	p.hide()
	return p

func contents(p):
	var scroll=ScrollContainer.new()
	p.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	scroll.add_child(v)
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return v

func empty(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	if parent.get_parent() is ScrollContainer: parent.get_parent().scroll_vertical=0

func line(parent,text:String,size=18,color=LIGHT):
	var l=Label.new()
	parent.add_child(l)
	l.text=text
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return l

func row(parent):
	var h=HBoxContainer.new()
	parent.add_child(h)
	return h

func button(parent,text:String,fn):
	var b=Button.new()
	parent.add_child(b)
	b.text=text
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=41
	b.pressed.connect(fn)
	return b

func page(title:String,help=false):
	var v=overlay if help else main
	empty(v)
	if help: help_panel.show()
	else: panel.show()
	line(v,title,29,GOLD)
	return v

func message(text):
	toast.text=text
	until=Time.get_ticks_msec()+3600
	toast.show()

func _process(_delta):
	toast.visible=until>Time.get_ticks_msec()

func sound(freq=680.0):
	var wav=AudioStreamWAV.new()
	var data=PackedByteArray()
	data.resize(4200)
	for i in data.size():
		var a=exp(-float(i)/940)
		data[i]=int(a*82*sin(TAU*i*(freq+i*.017)/22050)) & 255
	wav.data=data
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	audio.stream=wav
	audio.volume_db=-11
	audio.play()
