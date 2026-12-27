extends VBoxContainer

signal changed
signal finished(record:Dictionary,metrics:Dictionary)
signal reference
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
var recap=Label.new()

func _ready():
	add_theme_constant_override("separation",10)
	add_child(cloud)
	cloud.completed.connect(receive)
	cloud.refreshed.connect(func():
		if ticket.is_empty() and npc!="": plan())
	add_child(heading)
	heading.add_theme_color_override("font_color",Color("ffcb81"))
	heading.add_theme_font_size_override("font_size",20)
	var rule=ColorRect.new()
	rule.color=Color("577e84")
	rule.custom_minimum_size.y=1
	add_child(rule)
	note.add_theme_color_override("font_color",Color("acd1cd"))
	note.add_theme_font_size_override("font_size",17)
	status.add_theme_font_size_override("font_size",16)
	status.add_theme_color_override("font_color",Color("ffc773"))
	add_child(speech)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size",24)
	add_child(note)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var intents=HBoxContainer.new()
	add_child(intents)
	intents.add_child(menu)
	menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var more=Button.new()
	more.text="›"
	more.tooltip_text="Следующее намерение"
	more.custom_minimum_size.x=54
	more.pressed.connect(func():
		if menu.disabled: return
		menu.select((menu.selected+1)%menu.item_count)
		composer.phrase.grab_focus())
	intents.add_child(more)
	menu.item_selected.connect(func(_i): composer.phrase.grab_focus())
	add_child(composer)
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
	add_child(recap)
	recap.add_theme_font_size_override("font_size",16)
	recap.add_theme_color_override("font_color",Color("acd1cd"))
	recap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	recap.max_lines_visible=4
	recap.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	hide()

func open(s,id):
	close()
	state=s
	npc=id
	show()
	heading.text=Book.PEOPLE[id][0].to_upper()+"     ·     "+Book.PEOPLE[id][1]+"       /       "+Book.PEOPLE[id][2]
	if state.node(id) in ["terms","release","confirm"]:
		state.d.people[id].last=state.renew_question(id)
	note.text="Выберите тему и напишите свою реплику."
	composer.clear()
	composer.phrase.text=state.d.draft.get(id,"")
	composer.phrase.caret_column=composer.phrase.text.length()
	redraw()
	plan()
	composer.phrase.grab_focus()
	if not cloud.available and not cloud.checking: cloud.refresh()

func plan():
	status.text="●    ChatGPT подключён      ·      F1   словарь      /      Esc   уйти" if cloud.available else "○    "+cloud.problem
	cancel.hide()

func redraw():
	speech.text=state.d.people[npc].last
	recap.text=""
	for i in range(state.d.history.size()-1,-1,-1):
		var past=state.d.history[i]
		if past.id==npc and past.answer!=speech.text:
			recap.text="Ранее    ·    "+past.answer
			break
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
	cancel.hide()
	if npc!="":
		if state.pending.get("kind")=="meaning":
			state.d.people[npc].last=previous_line
		state.clear_question()
		redraw()
		status.text="Отменено. Черновик сохранён. Чтобы вернуть вопрос, попросите повторить."
		composer.phrase.grab_focus()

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
	cancel.show()
	started=Time.get_ticks_msec()
	status.text="ChatGPT   ·   "+cloud.model+"   /   Ждём ответ…"
	cloud.submit(state.request_data(npc,text,id))

func receive(id,result):
	if ticket.get("id")!=id: return
	var t=ticket
	ticket={}
	composer.set_busy(false)
	menu.disabled=false
	cancel.hide()
	composer.phrase.grab_focus()
	if result.has("error") or t.revision!=state.revision or not state.is_open(npc):
		status.text="Не применено · "+str(result.get("error","Состояние изменилось"))
		if cloud.available: status.text+="   /   Enter — повторить"
		finished.emit({},result)
		return
	if state.pending.get("kind")!="meaning": previous_line=state.d.people[npc].last
	var record=state.submit(npc,t.text,t.choice,result.meaning)
	note.text="Вы · "+t.text
	if record.answer.begins_with("Das kann"): note.text+="   /   Здесь так сделать нельзя"
	if result.meaning.status=="unsupported": note.text+="   /   Попробуйте одну просьбу по теме"
	state.d.draft.erase(npc)
	composer.clear()
	redraw()
	plan()
	result.ms=Time.get_ticks_msec()-started
	changed.emit()
	finished.emit(record,result)
