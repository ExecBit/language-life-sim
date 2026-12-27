extends VBoxContainer

signal changed
signal finished(record:Dictionary,metrics:Dictionary)
signal reference
signal leave
const Book = preload("../data/town.gd")
var composer = preload("composer.gd").new()
var cloud = preload("cloud.gd").new()
var state
var npc := ""
var ticket := {}
var session := 0
var serial := 0
var heading := Label.new()
var speech := Label.new()
var menu := OptionButton.new()
var status := Label.new()
var cancel := Button.new()
var note := Label.new()
var started := 0
var previous_line := ""
var more=Button.new()

func _ready():
	add_theme_constant_override("separation",8)
	add_child(cloud)
	cloud.completed.connect(receive)
	cloud.refreshed.connect(func():
		if ticket.is_empty() and npc!="": plan())
	var top=HBoxContainer.new()
	add_child(top)
	top.add_child(heading)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color",Color("ffcf85"))
	heading.add_theme_font_size_override("font_size",19)
	for label in ["Словарь   F1","Уйти   Esc"]:
		var b=Button.new()
		top.add_child(b)
		b.text=label
		b.flat=true
		b.add_theme_color_override("font_color",Color("bcd2ed"))
		b.add_theme_font_size_override("font_size",16)
		if label.begins_with("Словарь"): b.pressed.connect(func(): reference.emit())
		else: b.pressed.connect(func(): leave.emit())
	note.add_theme_color_override("font_color",Color("c2d5ee"))
	note.add_theme_font_size_override("font_size",16)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.max_lines_visible=2
	note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(note)
	status.add_theme_font_size_override("font_size",16)
	status.add_theme_color_override("font_color",Color("f9b398"))
	add_child(speech)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var rule=ColorRect.new()
	rule.color=Color("364964")
	rule.custom_minimum_size.y=1
	add_child(rule)
	var intents=HBoxContainer.new()
	add_child(intents)
	var prompt=Label.new()
	prompt.text="Тема"
	prompt.add_theme_font_size_override("font_size",16)
	prompt.add_theme_color_override("font_color",Color("b6cbe4"))
	intents.add_child(prompt)
	intents.add_child(menu)
	menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	menu.fit_to_longest_item=false
	menu.clip_text=true
	menu.add_theme_font_size_override("font_size",17)
	more.text="›"
	more.tooltip_text="Следующая тема"
	more.custom_minimum_size.x=43
	more.pressed.connect(func():
		if menu.disabled: return
		menu.select((menu.selected+1)%menu.item_count)
		composer.start_typing(composer.phrase))
	intents.add_child(more)
	menu.item_selected.connect(func(_i): composer.start_typing(composer.phrase))
	add_child(composer)
	composer.picker.visibility_changed.connect(func(): intents.visible=not composer.picker.visible)
	composer.submitted.connect(send)
	composer.help_requested.connect(func(): reference.emit())
	var row=HBoxContainer.new()
	add_child(row)
	row.add_child(status)
	status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.add_child(cancel)
	cancel.text="Отмена"
	cancel.pressed.connect(abort)

	hide()

func open(s,id):
	close()
	state=s
	composer.vocabulary=preload("../data/english.gd") if s.en else preload("../data/words.gd")
	composer.phrase.placeholder_text="Напишите реплику по-английски…" if s.en else "Напишите реплику по-немецки…"
	composer.prefix.placeholder_text="Начните вводить слово или перевод…"
	npc=id
	show()
	heading.text=Book.PEOPLE[id][0]+"    ·    "+Book.PEOPLE[id][1]
	if state.node(id) in ["terms","release","confirm"]:
		state.d.people[id].last=state.renew_question(id)
	note.text=""
	note.hide()
	composer.clear()
	var draft=state.d.draft.get(id,"")
	composer.phrase.text=draft.left(composer.phrase.max_length)
	if draft.length()>composer.phrase.max_length:
		composer.prefix.text=draft.substr(composer.phrase.max_length).strip_edges()
		composer.update_matches(composer.prefix.text)
		composer.show_picker()
	composer.phrase.caret_column=composer.phrase.text.length()
	redraw()
	plan()
	composer.start_typing(composer.phrase)
	if not cloud.available and not cloud.checking: cloud.refresh()

func plan():
	status.text="" if cloud.available else cloud.problem
	status.visible=not cloud.available
	status.get_parent().visible=status.visible
	cancel.hide()

func redraw():
	speech.text=state.d.people[npc].last
	menu.clear()
	var actions=state.options(npc)
	if state.pending.get("kind")=="meaning": actions=["yes","no"]+actions
	for act in actions:
		menu.add_item(Book.LABEL[act])
		menu.set_item_metadata(menu.item_count-1,act)
	menu.select(0)

func abort():
	ticket={}
	cloud.cancel()
	composer.set_busy(false)
	menu.disabled=false
	more.disabled=false
	cancel.hide()
	if npc!="":
		if state.pending.get("kind")=="meaning":
			state.d.people[npc].last=previous_line
		state.clear_question()
		redraw()
		status.get_parent().show()
		status.show()
		status.text="Отменено. Черновик сохранён. Чтобы вернуть вопрос, попросите повторить."
		composer.start_typing(composer.phrase)

func close():
	session+=1
	if npc!="":
		state.d.draft[npc]=(composer.phrase.text+" "+composer.prefix.text).strip_edges()
		abort()
		npc=""
		composer.release()
	hide()

func _process(_dt):
	if visible and not ticket.is_empty():
		var elapsed=(Time.get_ticks_msec()-started)*.001
		status.text="ChatGPT    ·    Ждём ответ   %d с     %s"%[int(elapsed),"·".repeat(1+int(elapsed*3)%3)]

func send(text:String):
	if not ticket.is_empty() or npc=="": return
	state.d.draft[npc]=text
	if not cloud.available:
		plan()
		await cloud.refresh()
		if npc!="" and ticket.is_empty(): plan()
		return
	serial+=1
	var id="%d:%s:%d:%d:%d" % [session,npc,serial,state.revision,Time.get_ticks_usec()]
	ticket={"id":id,"revision":state.revision,"text":text,"choice":menu.get_item_metadata(menu.selected)}
	composer.set_busy(true)
	menu.disabled=true
	more.disabled=true
	cancel.show()
	status.get_parent().show()
	status.show()
	started=Time.get_ticks_msec()
	status.text="ChatGPT   ·   "+cloud.model+"   /   Ждём ответ…"
	cloud.submit(state.request_data(npc,text,id))

func receive(id,result):
	if ticket.get("id")!=id: return
	var t=ticket
	ticket={}
	composer.set_busy(false)
	menu.disabled=false
	more.disabled=false
	cancel.hide()
	composer.start_typing(composer.phrase)
	if result.has("error") or t.revision!=state.revision:
		status.get_parent().show()
		status.show()
		status.text="Не применено · "+str(result.get("error","Состояние изменилось"))
		if cloud.available: status.text+="   /   Enter — повторить"
		finished.emit({},result)
		return
	if state.pending.get("kind")!="meaning": previous_line=state.d.people[npc].last
	var record=state.submit(npc,t.text,t.choice,result.meaning)
	note.show()
	note.text="Вы   ·   "+t.text
	if record.answer.begins_with("Das kann"): note.text+="   /   Здесь так сделать нельзя"
	if result.meaning.status=="unsupported": note.text+="   /   Попробуйте одну просьбу по теме"
	state.d.draft.erase(npc)
	composer.clear()
	redraw()
	plan()
	result.ms=Time.get_ticks_msec()-started
	changed.emit()
	finished.emit(record,result)
