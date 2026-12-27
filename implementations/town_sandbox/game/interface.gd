extends CanvasLayer
const GOLD=Color("ffb592")
const LIGHT=Color("f7f8ff")
const GREEN=Color("8cebd9")
const MUTED=Color("b1c6df")
const PAPER=Color("f7f8ff")
const SUN=Color("ffda98")
const INK=Color("101c33")
var dial=preload("speed.gd").new()
var cover=false
var paused=false
var sunset=TextureRect.new()
var heading:HBoxContainer
var paper_style:StyleBoxFlat
var cover_style=StyleBoxEmpty.new()
var is_wide=false
var root=Control.new()
var hud=Control.new()
var bar=preload("clock.gd").new()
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
var book=SystemFont.new()
var sans=SystemFont.new()
var shade=ColorRect.new()
var speech_scroll=ScrollContainer.new()

func box(tint:String,pad=9):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(tint)
	style.set_corner_radius_all(9)
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	style.content_margin_left=pad+6
	style.content_margin_right=pad+6
	return style

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme=Theme.new()
	sans.font_names=PackedStringArray(["Adwaita Sans","Noto Sans","DejaVu Sans"])
	book.font_names=PackedStringArray(["Adwaita Sans","Noto Sans","DejaVu Sans"])
	book.font_weight=700
	theme.default_font=sans
	theme.default_font_size=19
	theme.set_stylebox("panel","ItemList",box("0e1c32",4))
	theme.set_stylebox("selected_focus","ItemList",box("255771",3))
	theme.set_stylebox("selected","ItemList",box("255771",3))
	theme.set_color("font_color","ItemList",LIGHT)
	theme.set_color("font_selected_color","ItemList",PAPER)
	theme.set_constant("separation","VBoxContainer",8)
	for control in ["Button","OptionButton","LineEdit"]:
		theme.set_font_size("font_size",control,18)
	theme.set_color("font_selected_color","LineEdit",PAPER)
	theme.set_color("font_hover_color","ItemList",GREEN)
	theme.set_color("font_hovered_color","ItemList",GREEN)
	theme.set_stylebox("hovered","ItemList",box("32516b",3))
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		var track=box("354b67" if state=="slider" else "77dece",0)
		track.set_content_margin_all(4)
		track.set_corner_radius_all(4)
		theme.set_stylebox(state,"HSlider",track)
	theme.set_constant("separation","HBoxContainer",12)
	theme.set_stylebox("panel","PopupMenu",box("10223a"))
	theme.set_stylebox("hover","PopupMenu",box("32516b",3))
	theme.set_color("font_color","PopupMenu",LIGHT)
	theme.set_color("font_hover_color","PopupMenu",GREEN)
	theme.set_constant("v_separation","PopupMenu",13)
	theme.set_color("font_color","LineEdit",LIGHT)
	theme.set_color("clear_button_color","LineEdit",MUTED)
	theme.set_constant("clear_button_margin","LineEdit",9)
	theme.set_color("clear_button_color_pressed","LineEdit",GREEN)
	theme.set_constant("modulate_arrow","OptionButton",1)
	theme.set_constant("arrow_margin","OptionButton",10)
	theme.set_color("font_placeholder_color","LineEdit",MUTED)
	theme.set_color("caret_color","LineEdit",GREEN)
	theme.set_color("font_uneditable_color","LineEdit",MUTED)
	theme.set_color("selection_color","LineEdit",Color("315e82"))
	var focus_edge=box("00000000")
	focus_edge.set_border_width_all(2)
	focus_edge.border_color=Color("fed299")
	theme.set_stylebox("focus","LineEdit",focus_edge)
	theme.set_color("font_color","ItemList",LIGHT)
	theme.set_color("font_color","HSlider",LIGHT)
	theme.set_color("font_color","Button",LIGHT)
	theme.set_color("font_color","CheckButton",LIGHT)
	for kind in ["Button","OptionButton"]:
		for k in ["normal","hover","pressed","disabled","focus"]:
			var bg=box({"normal":"243b57","hover":"345371","pressed":"3b617a","disabled":"1a2c46","focus":"00000000"}[k],10)
			theme.set_stylebox(k,kind,focus_edge if k=="focus" else bg)
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			theme.set_color(state,kind,LIGHT)
		theme.set_color("font_disabled_color",kind,Color("72859c"))
	for k in ["normal","read_only"]:
		var field=box("0b182c",12)
		field.set_border_width_all(1)
		field.border_color=Color("47637e")
		theme.set_stylebox(k,"LineEdit",field)
	theme.set_color("font_color","Label",LIGHT)
	theme.set_color("font_color","OptionButton",GREEN)
	var rail=box("2c425c",0)
	rail.set_content_margin_all(3)
	theme.set_stylebox("scroll","VScrollBar",rail)
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		var grab=box("7297af",0)
		grab.set_content_margin_all(3)
		theme.set_stylebox(state,"VScrollBar",grab)
	root.theme=theme
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dial)
	dial.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dial.offset_left=-186
	dial.offset_right=-22
	dial.offset_top=-176
	dial.offset_bottom=-22
	dial.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	dial.grow_vertical=Control.GROW_DIRECTION_BEGIN
	hud.add_child(bar)
	bar.position=Vector2(26,22)
	hud_label(tip,.976,.066)
	tip.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	hud_label(aim,.5,.884)
	hud_label(toast,.5,.924)
	hud_label(cross,.5,.5)
	cross.text="•"
	cross.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	cross.add_theme_color_override("font_outline_color",Color("153344"))
	cross.add_theme_constant_override("outline_size",6)
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.color=Color("0914249f")
	var fade=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array([0.,.26,.57,.97])
	fade.gradient.colors=PackedColorArray([Color("0b152dfc"),Color("0d1934ef"),Color("0e20387f"),Color("08183300")])
	fade.fill_from=Vector2(0,0)
	fade.fill_to=Vector2(1,0)
	sunset.texture=fade
	sunset.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sunset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(sunset)
	sunset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sunset.hide()
	pair_panels()
	panel.visibility_changed.connect(backdrop)
	help_panel.visibility_changed.connect(backdrop)
	backdrop()
	add_child(audio)

func hud_label(l,x,y):
	hud.add_child(l)
	var backing=box("101c33e6",8)
	backing.set_corner_radius_all(11)
	backing.content_margin_left=18
	backing.content_margin_right=18
	backing.shadow_color=Color("07102237")
	backing.shadow_size=4
	l.add_theme_stylebox_override("normal",backing)
	l.anchor_left=x
	l.anchor_top=y
	l.anchor_bottom=y
	l.anchor_right=x
	l.grow_horizontal=Control.GROW_DIRECTION_BOTH if x==.5 else Control.GROW_DIRECTION_END
	l.grow_vertical=Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",GREEN if l==aim else PAPER)
	l.add_theme_font_size_override("font_size",16 if l==tip else 18)

func backdrop():
	sunset.visible=cover and panel.visible
	shade.visible=help_panel.visible or (panel.visible and (paused or not cover))
	shade.color=Color("081e2b3d" if paused and not help_panel.visible else "0914249f")

func pair_panels():
	panel=frame(.18,.09,.82,.91)
	paper_style=panel.get_theme_stylebox("panel")
	main=contents(panel)
	dialog_panel=frame(.11,.59,.89,.953)
	var speech_box=dialog_panel.get_theme_stylebox("panel").duplicate()
	speech_box.bg_color=Color("0d192fef")
	speech_box.border_color=Color("718daa66")
	dialog_panel.add_theme_stylebox_override("panel",speech_box)
	dialog_panel.add_child(speech_scroll)
	speech_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	speech_scroll.follow_focus=true
	speech_scroll.add_child(talk)
	talk.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	accent(talk.composer.submit_button)
	talk.speech.add_theme_font_override("font",book)
	talk.speech.add_theme_font_size_override("font_size",24)
	help_panel=frame(.085,.055,.915,.945)
	overlay=contents(help_panel)
	fit()
	root.resized.connect(fit)

func fit():
	var w=maxf(root.size.x,1)
	var half=minf(.448,472/w)
	dialog_panel.anchor_left=.5-half
	dialog_panel.anchor_right=.5+half
	half=minf(.456,480/w)
	help_panel.anchor_left=.5-half
	help_panel.anchor_right=.5+half
	if paused:
		panel.anchor_left=.072
		panel.anchor_right=.072+minf(.86,362/w)
	elif cover:
		panel.anchor_left=.084
		panel.anchor_right=.084+minf(.75,478/w)
	else:
		half=minf(.46,(532 if is_wide else 359)/w)
		panel.anchor_left=.5-half
		panel.anchor_right=.5+half

func frame(a,b,c,d):
	var p=PanelContainer.new()
	root.add_child(p)
	p.anchor_left=a
	p.anchor_top=b
	p.anchor_right=c
	p.anchor_bottom=d
	var bg=box("111e35fa",22)
	bg.set_corner_radius_all(19)
	bg.set_border_width_all(1)
	bg.border_color=Color("829db653")
	bg.shadow_color=Color("030a1c51")
	bg.shadow_size=20
	bg.shadow_offset=Vector2(0,8)
	p.add_theme_stylebox_override("panel",bg)
	p.hide()
	return p

func contents(p):
	var scroll=ScrollContainer.new()
	p.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",14)
	scroll.follow_focus=true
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
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=41
	b.pressed.connect(fn)
	return b

func accent(b,bright=false):
	for k in ["normal","hover","pressed"]:
		var bg={"normal":"8cebd9","hover":"b8f5e6","pressed":"5ccfbe"}[k]
		if bright: bg={"normal":"ffda98","hover":"ffe7be","pressed":"f1bd76"}[k]
		b.add_theme_stylebox_override(k,box(bg,11))
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(k,INK)
	b.add_theme_font_override("font",book)
	return b

func quiet(b,on_dark=false):
	b.flat=false
	for k in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(k,box("00000000" if k=="normal" else "ffffff1a",6))
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(k,(PAPER if on_dark else MUTED) if k=="font_color" else SUN)
	return b

func choice(parent,text,action,symbol,primary=false):
	var b=button(parent,text,action)
	b.custom_minimum_size.y=48
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",20)
	if primary: accent(b,true)
	else: quiet(b,true)
	for key in ["normal","hover","pressed"]:
		var st=b.get_theme_stylebox(key)
		st.content_margin_left=54
		st.content_margin_right=19
		if not primary and key=="normal": st.bg_color=Color("cbe4ff0b")
	var icon=preload("glyph.gd").new()
	icon.mark=symbol
	icon.tint=INK if primary else GREEN
	b.add_child(icon)
	icon.position=Vector2(14,12)
	b.resized.connect(func(): icon.position.y=roundf((b.size.y-24)*.5))
	return b

func gap(v,height):
	var pad=Control.new()
	pad.custom_minimum_size.y=height
	v.add_child(pad)

func divider(v):
	var rule=ColorRect.new()
	rule.custom_minimum_size.y=1
	rule.color=Color("384b63")
	v.add_child(rule)

func page(title:String,help=false,wide=false):
	var v=overlay if help else main
	empty(v)
	if help: help_panel.show()
	else:
		paused=title in ["Пауза","Другие действия"]
		cover=title=="Lindenkai" or paused
		is_wide=wide
		panel.add_theme_stylebox_override("panel",cover_style if cover else paper_style)
		main.add_theme_constant_override("separation",7 if cover else 12)
		panel.show()
	fit()
	backdrop()
	if not help and paused:
		heading=null
		var title_label=line(v,title,45 if title=="Пауза" else 33,PAPER)
		title_label.add_theme_font_override("font",book)
		return v
	if not help and cover:
		var brand=row(v)
		brand.add_child(preload("seal.gd").new())
		var mark=line(brand,"С В О Я    Л А В К А",17,SUN)
		mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var title_label=line(v,title,74,PAPER)
		title_label.add_theme_font_override("font",book)
		gap(v,15)
		return v
	heading=row(v)
	var h=line(heading,title,29,LIGHT)
	h.add_theme_font_override("font",book)
	h.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	divider(v)
	return v

func close_action(fn):
	var b=quiet(button(heading,"Закрыть    ×",fn))
	b.tooltip_text="Esc"
	b.add_theme_font_size_override("font_size",16)
	b.size_flags_horizontal=Control.SIZE_SHRINK_END
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	return b

func focus_first(v):
	for b in v.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled:
			b.grab_focus()
			return

func message(text,duration=3.6):
	toast.text=text
	toast.add_theme_font_size_override("font_size",18)
	until=Time.get_ticks_msec()+int(duration*1000)
	toast.show()

func _process(_delta):
	if root.size.y<=0: return
	if dialog_panel.visible:
		var wanted=talk.get_combined_minimum_size().y+49
		dialog_panel.anchor_top=maxf(.367,.953-wanted/root.size.y)
	if panel.visible:
		# Use the actual localized, wrapped text height. Long lists still scroll.
		var total=main.get_combined_minimum_size().y+(12 if cover else 56)
		var share=clampf(total/root.size.y,.19,.91)
		panel.anchor_top=(1.-share)*.5
		panel.anchor_bottom=1.-panel.anchor_top
	toast.visible=until>Time.get_ticks_msec()
	aim.anchor_top=.793 if toast.visible else .888
	aim.anchor_bottom=aim.anchor_top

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
