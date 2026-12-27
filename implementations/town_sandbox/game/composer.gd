# Adapted from Communication Lab 9974b969, word_composer.gd.
extends VBoxContainer
const Vocabulary = preload("res://implementations/town_sandbox/data/words.gd")
signal submitted(text: String)
signal cancelled
signal help_requested
signal point_requested
signal focus_changed
var phrase: LineEdit
var prefix: LineEdit
var matches: ItemList
var help_button: Button
var opener_key := 0
var busy := false
var picker := VBoxContainer.new()
var toggle: Button
var hint := Label.new()
var submit_button: Button

func set_busy(value: bool) -> void:
	busy = value
	phrase.editable = not value
	prefix.editable = not value
	for button in find_children("*", "Button", true, false): button.disabled = value

func _ready() -> void:
	add_theme_constant_override("separation",5)
	var phrase_row := HBoxContainer.new()
	add_child(phrase_row)
	phrase = LineEdit.new()
	phrase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phrase.max_length = 280
	phrase.placeholder_text = "Напишите реплику по-немецки…"
	phrase.keep_editing_on_text_submit = true
	phrase_row.add_child(phrase)
	phrase.clear_button_enabled=true
	toggle=add_button(phrase_row,"Слова  ↓",toggle_picker)
	toggle.tooltip_text="Поиск и добавление слов · ↓ или Ctrl+Tab"
	submit_button=add_button(phrase_row,"Отправить   ↵",send)
	submit_button.tooltip_text="Отправить реплику · Enter"
	add_child(picker)
	prefix = LineEdit.new()
	prefix.max_length = 60
	prefix.placeholder_text = "Введите начало немецкого слова…"
	prefix.keep_editing_on_text_submit = true
	picker.add_child(prefix)
	matches = ItemList.new()
	matches.custom_minimum_size.y = 62
	matches.max_columns = 4
	matches.same_column_width = true
	picker.add_child(matches)
	prefix.text_changed.connect(update_matches)
	prefix.text_submitted.connect(func(_text): prefix_enter())
	phrase.text_submitted.connect(func(_text): send())
	matches.item_activated.connect(func(index): matches.select(index); choose_word())
	for field in [phrase,prefix]:
		field.focus_entered.connect(func(): focus_changed.emit())
		field.focus_exited.connect(func(): focus_changed.emit.call_deferred())
	hint.text = "↑ ↓   сменить строку      Tab   выбрать слово      Пробел   добавить из поиска"
	hint.add_theme_font_size_override("font_size", 14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color",Color("3b5f62"))
	picker.add_child(hint)
	update_matches("")
	picker.hide()

func start_typing(field:LineEdit):
	field.grab_focus()
	# Arrow-key focus navigation can leave a focused LineEdit out of edit
	# mode. Characters typed immediately after Down must reach the field.
	if field.editable and not field.is_editing(): field.edit()

func show_picker():
	picker.show()
	toggle.text="Слова  ↑"
	start_typing(prefix)
	prefix.caret_column=prefix.text.length()

func toggle_picker():
	if not picker.visible:
		show_picker()
		return
	if not prefix.text.is_empty():
		# Typed words must never remain hidden or disappear from a request.
		var draft=(phrase.text+" "+prefix.text).strip_edges()
		if draft.length()>phrase.max_length:
			hint.text="Реплика длиннее 280 знаков. Сократите её."
			return
		phrase.text=draft
		prefix.clear()
		update_matches("")
	picker.hide()
	toggle.text="Слова  ↓"
	start_typing(phrase)
	phrase.caret_column=phrase.text.length()
	phrase.deselect()

func add_button(row: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.pressed.connect(action)
	row.add_child(button)
	return button

func update_matches(value: String) -> void:
	matches.clear()
	for word in Vocabulary.suggestions(value): matches.add_item(word)
	if matches.item_count > 0: matches.select(0)
	hint.text="Tab   выбрать     ·     Пробел   добавить     ·     ↑   к реплике" if matches.item_count else "Совпадений нет. Измените начало слова или проверьте словарь F1."

func choose_word() -> void:
	if busy: return
	var chosen := matches.get_selected_items()
	if chosen.is_empty(): return
	var draft=(phrase.text+" "+matches.get_item_text(chosen[0])).strip_edges()
	if draft.length()>phrase.max_length:
		hint.text="Реплика длиннее 280 знаков. Сократите её."
		return
	phrase.text=draft
	phrase.caret_column=draft.length()
	prefix.clear()
	update_matches("")
	start_typing(prefix)

func prefix_enter() -> void:
	send()

func send() -> void:
	if busy: return
	# Never silently drop an unconfirmed token such as 'nicht', and never
	# replace it with the first autocomplete suggestion on Enter.
	var text := (phrase.text+" "+prefix.text).strip_edges()
	if text.is_empty(): return
	if text.length()>phrase.max_length:
		show_picker()
		hint.text="Реплика длиннее 280 знаков. Сократите её."
		return
	phrase.text = text
	prefix.clear()
	update_matches("")
	if picker.visible: toggle_picker()
	submitted.emit(text)

func suppress_opener(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		opener_key = event.physical_keycode if event.physical_keycode != 0 else event.keycode

func consume_opener(event: InputEvent) -> bool:
	if opener_key == 0 or not event is InputEventKey: return false
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code != opener_key: return false
	if not event.pressed: opener_key = 0
	get_viewport().set_input_as_handled()
	return true

func editing() -> bool:
	return is_visible_in_tree() and (phrase.has_focus() or prefix.has_focus())

func release() -> void:
	phrase.release_focus()
	prefix.release_focus()

func clear() -> void:
	picker.hide()
	toggle.text="Слова  ↓"
	phrase.clear()
	prefix.clear()
	update_matches("")

func route_key(event: InputEvent) -> bool:
	if consume_opener(event): return true
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed: return false
	if event.keycode==KEY_ESCAPE and picker.visible:
		get_viewport().set_input_as_handled()
		if not event.echo: toggle_picker()
		return true
	if event.keycode == KEY_F1 and (editing() or matches.has_focus()):
		get_viewport().set_input_as_handled()
		if not event.echo: help_requested.emit()
		return true
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and (editing() or matches.has_focus()):
		get_viewport().set_input_as_handled()
		if not event.echo: send()
		return true
	if event.keycode == KEY_TAB and event.ctrl_pressed and (editing() or matches.has_focus()):
		get_viewport().set_input_as_handled()
		if not event.echo:
			if phrase.has_focus(): show_picker()
			else:
				start_typing(phrase)
				phrase.caret_column = phrase.text.length()
				phrase.deselect()
		return true
	if event.keycode == KEY_DOWN and phrase.has_focus():
		show_picker()
		get_viewport().set_input_as_handled()
		return true
	if event.keycode == KEY_UP and prefix.has_focus():
		start_typing(phrase)
		phrase.caret_column = phrase.text.length()
		phrase.deselect()
		get_viewport().set_input_as_handled()
		return true
	if event.keycode == KEY_TAB and picker.visible and (editing() or matches.has_focus()):
		get_viewport().set_input_as_handled()
		if not event.echo and matches.item_count > 0:
			var selected := matches.get_selected_items()
			var index := int(selected[0]) if not selected.is_empty() else -1
			index = posmod(index + (-1 if event.shift_pressed else 1), matches.item_count)
			matches.select(index)
			matches.ensure_current_is_visible()
			start_typing(prefix)
		return true
	if event.keycode == KEY_SPACE and (prefix.has_focus() or matches.has_focus()):
		get_viewport().set_input_as_handled()
		if not event.echo: choose_word()
		return true
	if event.keycode in [KEY_UP,KEY_DOWN] and matches.item_count > 0 and (prefix.has_focus() or matches.has_focus()):
		var selected := matches.get_selected_items()
		var index := int(selected[0]) if not selected.is_empty() else 0
		index = clampi(index+(-1 if event.keycode == KEY_UP else 1),0,matches.item_count-1)
		matches.select(index)
		matches.ensure_current_is_visible()
		get_viewport().set_input_as_handled()
		return true
	return false
