extends CanvasLayer
const GOLD=Color("ffc773")
const LIGHT=Color("ffeed2")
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
var book=SystemFont.new()
var sans=SystemFont.new()
var shade=ColorRect.new()
var speech_scroll=ScrollContainer.new()

func box(tint:String,pad=9):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(tint)
	style.set_corner_radius_all(6)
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
	book.font_names=PackedStringArray(["C059","FreeSerif","Noto Serif"])
	book.font_weight=700
	theme.default_font=sans
	theme.default_font_size=19
	theme.set_stylebox("panel","ItemList",box("112e3a",3))
	theme.set_stylebox("selected_focus","ItemList",box("25655d",2))
	theme.set_stylebox("selected","ItemList",box("25655d",2))
	theme.set_color("font_color","ItemList",LIGHT)
	theme.set_color("font_selected_color","ItemList",GOLD)
	theme.set_constant("h_separation","HBoxContainer",11)
	theme.set_stylebox("panel","PopupMenu",box("122f3a"))
	theme.set_color("font_color","PopupMenu",LIGHT)
	theme.set_color("font_color","LineEdit",Color("153749"))
	theme.set_color("font_placeholder_color","LineEdit",Color("456268"))
	theme.set_color("caret_color","LineEdit",Color("153749"))
	theme.set_color("font_uneditable_color","LineEdit",Color("456268"))
	var focus_edge=box("00000000")
	focus_edge.set_border_width_all(2)
	focus_edge.border_color=GOLD
	theme.set_stylebox("focus","LineEdit",focus_edge)
	for kind in ["Button","OptionButton"]:
		for k in ["normal","hover","pressed","disabled","focus"]:
			var bg=box({"normal":"235158","hover":"307068","pressed":"9f5039","disabled":"233b42","focus":"00000000"}[k])
			bg.border_width_bottom=2
			bg.border_color=Color("367571")
			theme.set_stylebox(k,kind,focus_edge if k=="focus" else bg)
		theme.set_color("font_color",kind,LIGHT)
	for k in ["normal","read_only"]: theme.set_stylebox(k,"LineEdit",box("f5e4c4"))
	theme.set_color("font_color","Label",LIGHT)
	root.theme=theme
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_label(bar,.024,.059)
	hud_label(tip,.5,.95)
	tip.hide()
	hud_label(aim,.5,.842)
	hud_label(toast,.5,.939)
	hud_label(cross,.5,.5)
	cross.text="•"
	cross.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	cross.add_theme_color_override("font_outline_color",Color("153344"))
	cross.add_theme_constant_override("outline_size",6)
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("06182662")
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pair_panels()
	panel.visibility_changed.connect(func(): shade.visible=panel.visible or help_panel.visible)
	help_panel.visibility_changed.connect(func(): shade.visible=panel.visible or help_panel.visible)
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
	dialog_panel.add_child(speech_scroll)
	speech_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	speech_scroll.add_child(talk)
	talk.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	talk.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	talk.speech.add_theme_font_override("font",book)
	talk.speech.add_theme_font_size_override("font_size",27)
	help_panel=frame(.085,.055,.915,.945)
	overlay=contents(help_panel)
	fit()
	root.resized.connect(fit)

func fit():
	talk.custom_minimum_size.x=0
	dialog_panel.anchor_left=maxf(.38,.96-734/maxf(root.size.x,1))
	dialog_panel.anchor_right=.96
	dialog_panel.anchor_top=.149
	dialog_panel.anchor_bottom=.851

func frame(a,b,c,d):
	var p=PanelContainer.new()
	root.add_child(p)
	p.anchor_left=a
	p.anchor_top=b
	p.anchor_right=c
	p.anchor_bottom=d
	var bg=box("102d3afa",22)
	bg.shadow_color=Color("081e2570")
	bg.shadow_size=11
	bg.shadow_offset=Vector2(0,7)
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
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=41
	b.pressed.connect(fn)
	return b

func page(title:String,help=false):
	var v=overlay if help else main
	empty(v)
	if help: help_panel.show()
	else: panel.show()
	if not help:
		var cover=title=="Lindenkai" and root.size.x>1190
		panel.anchor_left=.047 if cover else .18
		panel.anchor_right=.53 if cover else .82

	var top=row(v)
	top.add_child(preload("seal.gd").new())
	var h=line(top,title,53 if title=="Lindenkai" else 36,LIGHT)
	h.add_theme_font_override("font",book)
	h.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var rule=ColorRect.new()
	rule.custom_minimum_size.y=1
	rule.color=Color("608486")
	v.add_child(rule)
	return v

func message(text):
	toast.text=text
	toast.add_theme_font_size_override("font_size",18)
	until=Time.get_ticks_msec()+3600
	toast.show()

func _process(_delta):
	if panel.visible and root.size.y>0:
		# Use the actual localized, wrapped text height. Long lists still scroll.
		var total=main.get_combined_minimum_size().y+61.
		var share=clampf(total/root.size.y,.28,.84)
		panel.anchor_top=(1.-share)*.5
		panel.anchor_bottom=1.-panel.anchor_top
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
