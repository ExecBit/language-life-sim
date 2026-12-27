extends Node3D
const Book=preload("../data/town.gd")
const Work=preload("../data/work.gd")
const State=preload("state.gd")
const SLOT="user://lindenkai_port_v2.save"
const Valley=preload("../data/valley.gd")
const English=preload("../data/english.gd")
const EN_SLOT="user://lindenkai_port_en_v2.save"
var life=preload("life.gd").new()
var flight=preload("flight.gd").new()
var ride=preload("ride.gd").new()
var slot=SLOT
var probe_slot=false
var fps_label=Label.new()
var monitor_at=0
var map=preload("../visual/quay.gd").new()
var ui=preload("interface.gd").new()
var p
var ray
var s
var mode="start"
var open_book=""
var target=""
var last=""
var last_good=""
var elapsed=0.0
var active=false
var fish_bar
var fishing=false
var save_ms=0.0
var portrait=Camera3D.new()
var prefs=ConfigFile.new()
var fx=preload("acoustics.gd").new()
const PREFS="user://lindenkai_port.cfg"

func _ready():
	var args=OS.get_cmdline_user_args()
	probe_slot="foot" in args or "verify-local" in args or get_tree().current_scene!=self
	if not probe_slot:
		prefs.load(PREFS)
		if prefs.get_value("game","en",false): slot=EN_SLOT
	get_window().title="Lindenkai  •  Своя лавка"
	get_tree().auto_accept_quit=false
	add_child(fx)
	add_child(map)
	p=preload("res://addons/cogito/PackedScenes/cogito_player_simple.tscn").instantiate()
	add_child(p)
	p.player_hud.hide()
	p.INVERT_Y_AXIS=false
	p.camera.fov=61
	p.camera.position.y=.108
	apply_settings()
	ray=p.player_interaction_component.interaction_raycast
	ray.target_position=Vector3(0,0,-2.95)
	ray.collision_mask=3
	ray.add_exception(p)
	p.collision_layer=16
	s=State.new(p.inventory_data,0,slot==EN_SLOT)
	add_child(portrait)
	add_child(ui)
	ui.hud_label(fps_label,.5,.057)
	fps_label.hide()
	add_child(flight)
	add_child(ride)
	ride.setup(self)
	add_child(life)
	life.setup(self)
	ui.talk.changed.connect(reaction)
	ui.talk.reference.connect(reference)
	ui.talk.leave.connect(walk)
	map.interact.connect(use)
	InputRouter.push(route)
	arrive()
	if "verify-local" in OS.get_cmdline_user_args():
		slot="user://lindenkai_probe_%s.save"%OS.get_process_id()
		if "depart" in OS.get_cmdline_user_args() or "return" in OS.get_cmdline_user_args():
			slot="user://lindenkai_relaunch_test.save"
		var probe=preload("../tests/package.gd").new()
		add_child(probe)
		probe.run.call_deferred(self)
	if "foot" in OS.get_cmdline_user_args():
		slot="user://lindenkai_walk_%s.save"%OS.get_process_id()
		var runner=preload("../tests/foot.gd").new()
		add_child(runner)
		runner.run.call_deferred(self)
	menu(true)

func arrive():
	p.position=map.Atlas.START
	p.body.rotation.y=0
	p.head.rotation.x=.06
	p.camera.current=true
	p.velocity=Vector3.ZERO
	sync()

func sync():
	var stock=s.inventory().keys()
	if last_good not in stock: last_good=stock.back() if stock else ""
	map.carry(p.camera,last_good)
	map.refresh(s)
	if mode=="talk": map.targets[last].get_meta("tag").hide()
	map.focus(p.position)
	var d=s.d
	ui.bar.update_clock(d.day,d.minute,d.coins)
	ui.tip.text=map.Atlas.quarter(p.position)
	ui.tip.show()

func freeze(next):
	if map.held!="": map.release(s,false)
	if next!="walk" and active: fx.hit("page")
	ui.toast.hide()
	ui.until=0
	fishing=false
	if next!="walk":
		for a in map.actors.values(): map.rest(a)
	var tray=p.camera.get_node_or_null("Tray")
	if tray: tray.visible=next=="walk"
	if mode=="talk":
		map.targets[last].get_meta("tag").show()
		ui.talk.close()
		p.camera.current=true
	ui.dialog_panel.hide()
	ui.help_panel.hide()
	ui.panel.hide()
	mode=next
	open_book=""
	ui.hud.visible=mode=="walk"
	p.is_movement_paused=mode!="walk"
	p.is_showing_ui=mode!="walk"
	p.set_physics_process(mode=="walk")
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="walk" else Input.MOUSE_MODE_VISIBLE
	if mode=="walk":
		ui.aim.hide()
		sync()

func walk():
	freeze("walk")

func menu(start=false):
	freeze("start" if start else "menu")
	var v=ui.page("Lindenkai" if start else "Пауза")
	var has=FileAccess.file_exists(slot)
	var resumable=has and not s.read_slot(slot).is_empty()
	var backup=FileAccess.file_exists(slot+".bak")
	if start:
		# A view down the canal keeps the right side of the title clear.
		portrait.position=Vector3(-2.7,3.3,14)
		portrait.h_offset=0.
		portrait.fov=52
		portrait.look_at(Vector3(4.3,1.65,-4))
		portrait.current=true
		var actions=VBoxContainer.new()
		actions.custom_minimum_size.x=333
		actions.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		actions.add_theme_constant_override("separation",7)
		v.add_child(actions)
		if resumable:
			ui.choice(actions,"Продолжить",load_game.bind(slot),"play",true)
		if has and not resumable:
			ui.line(v,"Не удалось открыть сохранение.",18,ui.SUN)
		if backup and not resumable:
			ui.accent(ui.button(actions,"Восстановить копию",load_game.bind(slot+".bak")),true)
		ui.choice(actions,"Новая игра",confirm_new if has else new_game,"plus",not resumable and not backup)
		ui.choice(actions,"Язык   /   "+("English" if s.en else "Deutsch"),switch_language,"globe")
		ui.choice(actions,"Настройки",settings,"settings")
		ui.choice(actions,"Выйти",quit_game,"exit")
		ui.gap(v,15)
		var link=ui.quiet(ui.button(v,"Подключение ChatGPT   ›",account),true)
		link.alignment=HORIZONTAL_ALIGNMENT_LEFT
		link.add_theme_font_size_override("font_size",17)
		ui.line(v,"Реплики отправляются в ChatGPT.\nВводите только игровые фразы.",16,Color("d4e4e6"))
	else:
		var d=s.d
		var address=map.Atlas.at(p.position)
		var location=map.Atlas.quarter(p.position)
		if address in map.SPOTS: location+="   /   "+map.SPOTS[address][5]
		if address in Valley.ESTATES: location+="   /   "+Valley.ESTATES[address][5]
		ui.line(v,location,22,ui.GREEN)
		ui.line(v,"День %d    ·    %02d∶%02d     /     %s"%[d.day,int(d.minute/60),int(d.minute)%60,"Тестовая копия" if life.debug else "English" if s.en else "Deutsch"],17,Color("d4e4e6"))
		ui.gap(v,10)
		ui.choice(v,"Продолжить игру",walk,"play",true)
		if life.debug:
			pause_item(v,"Инструменты     F8",life.developer)
			pause_item(v,"Завершить тест",life.leave)
			pause_item(v,"Выйти без сохранения теста",quit_game)
		else:
			var saves=v
			pause_item(saves,"Сохранить",func(): done("Игра сохранена" if save() else "Ошибка записи"))
			if resumable: pause_item(saves,"Загрузить",load_game.bind(slot))
			if has and not resumable: ui.line(v,"Не удалось открыть сохранение.",18,ui.SUN)
			pause_item(v,"Настройки",settings)
			pause_item(v,"Другие действия   ›",other_actions.bind(backup))
			ui.gap(v,7)
			ui.choice(v,"Выйти с сохранением",quit_game,"exit")
	ui.focus_first(v)

func pause_item(parent,text,action):
	var symbols={"Сохранить":"save","Загрузить":"load","Настройки":"settings","Новая":"plus","Подключение":"globe","Режим":"tools","Завершить":"exit","Инструменты":"tools"}
	return ui.choice(parent,text,action,symbols.get(text.get_slice(" ",0),"more"))

func other_actions(backup):
	var v=ui.page("Другие действия")
	ui.gap(v,10)
	pause_item(v,"Подключение ChatGPT",account)
	pause_item(v,"Режим разработчика    F8",life.developer)
	if backup: pause_item(v,"Восстановить предыдущую копию",load_game.bind(slot+".bak"))
	pause_item(v,"Новая игра",confirm_new)
	ui.gap(v,7)
	ui.accent(ui.button(v,"Назад",menu),true)
	ui.focus_first(v)

func switch_language():
	var en=not s.en
	s=State.new(p.inventory_data,0,en)
	if not probe_slot:
		slot=EN_SLOT if en else SLOT
		prefs.set_value("game","en",en)
		prefs.save(PREFS)
	map.refresh(s)
	menu(true)

func graphics(key,value):
	prefs.set_value("game",key,value)
	if not probe_slot: prefs.save(PREFS)
	apply_settings()
	settings.call_deferred()

func apply_settings():
	var quality=int(prefs.get_value("game","quality",1))
	map.quality(quality)
	get_viewport().scaling_3d_scale=[.66,.84,1.][quality]
	Engine.max_fps=int(prefs.get_value("game","fps",120 if probe_slot else 90))
	var scale_ui=float(prefs.get_value("game","text",100))
	get_window().content_scale_size=Vector2i(1060,roundi(81000/scale_ui))
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,float(prefs.get_value("game","volume",75))*.01)))
	p.MOUSE_SENS=float(prefs.get_value("game","look",.12))

func settings():
	var v=ui.page("Настройки")
	for spec in [["volume","Громкость",0,100,5,75],["look","Чувствительность мыши",.03,.32,.01,.12],["text","Размер интерфейса, %",85,120,5,100]]:
		var row=ui.row(v)
		ui.line(row,spec[1].trim_suffix(", %"))
		var pattern="%.2f" if spec[0]=="look" else "%d %%"
		var label=ui.line(row,pattern%prefs.get_value("game",spec[0],spec[5]),18,ui.GREEN)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		label.size_flags_stretch_ratio=.32
		var slider=HSlider.new()
		slider.min_value=spec[2]
		slider.max_value=spec[3]
		slider.step=spec[4]
		slider.value=prefs.get_value("game",spec[0],spec[5])
		slider.custom_minimum_size.y=30
		v.add_child(slider)
		slider.value_changed.connect(func(value):
			label.text=pattern%value
			prefs.set_value("game",spec[0],value)
			apply_settings()
			if spec[0]=="volume": ui.sound()
			if not probe_slot: prefs.save(PREFS))
	ui.divider(v)
	var q=int(prefs.get_value("game","quality",1))
	var values=[45,60,90,120,0]
	var limit=int(prefs.get_value("game","fps",120 if probe_slot else 90))
	var row2=ui.row(v)
	ui.button(row2,"Графика   ·   "+["Лёгкая","Баланс","Высокая"][q],graphics.bind("quality",(q+1)%3))
	ui.button(row2,("До %d FPS"%limit if limit else "Без лимита"),graphics.bind("fps",values[(values.find(limit)+1)%values.size()]))
	var show_fps=prefs.get_value("game","meter",false)
	var switches=ui.row(v)
	ui.button(switches,"Скрыть FPS" if show_fps else "Показывать FPS",graphics.bind("meter",not show_fps))
	ui.button(switches,"Оконный режим" if get_window().mode==Window.MODE_FULLSCREEN else "На весь экран",func():
		get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		settings.call_deferred())
	ui.accent(ui.button(v,"Назад",menu.bind(not active)))

func goal():
	if s.node("otto")=="stock": return "Лавка готова к оформлению. Прочитайте запись Отто и выставьте одно изделие."
	if s.node("otto")=="permit": return "Место забронировано. Сверьтесь с записью Отто перед встречей."
	if s.d.opened: return "Лавка открыта. Продавайте изделия на своём прилавке, украшайте дом и берите новые заказы."
	if s.node("otto") in ["sign","hour","date","confirm"]: return "Продолжите разговор с Отто о месте на рынке. Последняя реплика есть в разделе «Разговоры»."
	if s.d.badges.size()>=2:
		if s.d.coins<12: return "Мастера вас рекомендуют. Заработайте на аренду, продав изделия или взяв новый заказ."
		return "Мастера вас рекомендуют. Обсудите с Отто в порту место на рынке."
	if s.d.badges.size()==1: return "Одна рекомендация уже есть. Выполните заказ ещё одного мастера."
	for id in Book.TRADES:
		if s.node(id) in ["active","release"]: return "Выполните первый заказ. Условия записаны в разделе «Дела»."
		if s.node(id) in ["brief","terms"]: return "Уточните условия у мастера и договоритесь о заказе."
	return "Выполните заказы двух мастеров и поговорите с Отто в порту. Начать можно с бесплатного урока за столом %s в школе."%("Class" if s.en else "Kurs")

func confirm_new():
	var v=ui.page("Начать заново?")
	ui.line(v,"Новое сохранение заменит текущее.")
	ui.button(v,"Начать",new_game)
	ui.accent(ui.button(v,"Назад",menu.bind(not active)))

func new_game(variation=-1):
	s.change(s.inventory(),{})
	s=State.new(p.inventory_data,randi_range(0,11) if variation<0 else variation,s.en)
	ride.restore()
	active=true
	arrive()
	walk()
	ui.message("E   действие        M   карта        Tab   дневник",4.)

func load_game(path):
	var reload_at=Time.get_ticks_usec()
	if not s.restore(path):
		ui.line(ui.main,"Не удалось прочитать файл. Выберите другую копию.")
		return
	active=true
	ride.restore()
	arrive()
	var pos=s.d.position
	if pos.size()==5:
		p.position=Vector3(pos[0],pos[1],pos[2])
		p.body.rotation.y=pos[3]
		p.head.rotation.x=pos[4]
	walk()
	ui.message("С возвращением!")
	if slot!=SLOT: print("RESUME ms ",(Time.get_ticks_usec()-reload_at)/1000.)

func save():
	if not active or life.debug: return true
	var begin=Time.get_ticks_usec()
	s.d.position=[p.position.x,p.position.y,p.position.z,p.body.rotation.y,p.head.rotation.x]
	var ok=s.save(slot)
	save_ms=(Time.get_ticks_usec()-begin)/1000.0
	return ok

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): quit_game()

func quit_game():
	if mode=="ride":
		if ride.bus_route: ride.finish_bus()
		else: ride.park()
	freeze("menu")
	if not save():
		menu()
		ui.line(ui.main,"Не удалось сохранить. Проверьте место на диске.")
		ui.button(ui.main,"Выйти без сохранения",get_tree().quit)
		return
	get_tree().quit()

func _process(delta):
	var eye=ride.camera.global_position if mode=="ride" else flight.position if mode=="flight" else p.position
	fx.room(eye,map.Atlas.at(eye)!="",delta)
	if Time.get_ticks_msec()>monitor_at:
		monitor_at=Time.get_ticks_msec()+300
		fps_label.visible=life.debug or prefs.get_value("game","meter",false)
		if fps_label.visible:
			fps_label.text=("%d FPS"%Engine.get_frames_per_second())+("   ·   F8   ТЕСТ    %d, %d"%[eye.x,eye.z] if life.debug else "")
	if fishing:
		fish_bar.value=50+48*sin(Time.get_ticks_msec()*.003)
	if mode!="walk" or ui.help_panel.visible: return
	elapsed+=delta
	if elapsed>5:
		elapsed=0
		s.advance(1)
		sync()
	if not Valley.contains(p.position) or p.position.y < -2: arrive()
	map.focus(p.position,delta)
	var place=map.Atlas.at(p.position)
	ui.tip.text=map.Atlas.quarter(p.position)
	if place in map.SPOTS: ui.tip.text=English.PLACES[place] if s.en else map.SPOTS[place][5]
	if place in Valley.ESTATES: ui.tip.text=Valley.ESTATES[place][5]
	if map.held!="":
		map.placement(p.camera)
		ui.aim.show()
		ui.aim.text=("E   поставить" if map.preview_ok else "Нужно свободное место")+ "      Q   повернуть      Esc   отменить"
		return
	target=aim()
	ui.aim.visible=target!=""
	if target in Book.PEOPLE:
		ui.aim.text="E   "+Book.PEOPLE[target][0]+"     G   общение"+("     R   передать" if s.is_open(target) else "     ·   вне смены")
	elif target!="": ui.aim.text="E   "+map.titles.get(target,Work.TITLES.get(target,""))

func aim():
	ray.force_raycast_update()
	var thing=ray.get_collider()
	return thing.get_meta("key","") if thing else ""

func route(event):
	if mode=="flight":
		flight.route(event)
		get_viewport().set_input_as_handled()
		return
	if mode=="ride":
		ride.route(event)
		return
	if event is InputEventMouseMotion:
		if mode=="walk" and not ui.help_panel.visible: p.on_input(event)
		return
	if not event is InputEventKey: return
	if not ui.help_panel.visible and mode=="talk" and ui.talk.composer.route_key(event): return
	if not event.pressed or event.echo: return
	var code=event.physical_keycode if event.physical_keycode else event.keycode
	if map.held!="":
		if code==KEY_Q: map.facing+=PI*.25
		elif code==KEY_ESCAPE or (code==KEY_E and map.preview_ok):
			map.release(s,code==KEY_E)
			walk()
		return
	if ui.help_panel.visible:
		if code in [KEY_ESCAPE,KEY_F1,KEY_F2]: close_help()
		else: return
	elif code==KEY_F9 and life.debug and mode in ["walk","use","menu"]: flight.start(self)
	elif code==KEY_F8 and mode in ["walk","menu","use"] and active:
		if open_book=="developer": walk()
		else: life.developer()
	elif code==KEY_F1: reference()
	elif code==KEY_F2: inspector(last if last!="" else "ida")
	elif mode=="use" and code in [KEY_M,KEY_TAB] and open_book!="":
		if (code==KEY_M and open_book=="map") or (code==KEY_TAB and open_book=="bag"): walk()
		elif code==KEY_M: town_map()
		else: journal()
	elif code==KEY_ESCAPE:
		if mode=="walk": menu()
		elif active: walk()
		else: menu(true)
	elif mode=="walk":
		match code:
			KEY_TAB: journal()
			KEY_M: town_map()
			KEY_E:
				if aim()=="car": ride.begin()
				elif aim()!="":
					ray.get_collider().get_child(1).interact(p.player_interaction_component)
					if mode=="talk": ui.talk.composer.suppress_opener(event)
			KEY_G:
				if aim() in Book.PEOPLE: life.social(aim())
			KEY_R:
				if aim() in Book.PEOPLE and s.is_open(aim()): hand_menu(aim())
			_: return
	else: return
	get_viewport().set_input_as_handled()

func chat(id):
	freeze("talk")
	last=id
	ui.dialog_panel.show()
	ui.speech_scroll.scroll_vertical=0
	ui.talk.open(s,id)
	map.targets[id].get_meta("tag").hide()
	var a=map.actors[id]
	var front=p.position-a.position
	front.y=0
	front=front.normalized()
	a.rotation.y=atan2(-front.x,-front.z)
	# Use the fitted skeleton in world space. Keep the eyes in the upper quarter,
	# also when a long answer or the word picker grows up from the bottom.
	var height=a.eye_height
	var distance=clampf(Vector2(p.position.x-a.position.x,p.position.z-a.position.z).length()-.12,.94,1.26)
	portrait.h_offset=0.
	portrait.fov=48.
	portrait.position=a.position+front*distance+Vector3.UP*(height+.035)
	portrait.look_at(a.position+Vector3.UP*(height-distance*.215))
	portrait.current=true
	a.set_emotion("friendly")
	a.play_motion("wave","res://assets/animations/motifect/wave_hello.fbx")

func reaction():
	var record=s.d.history.back()
	for effect in record.effects:
		if effect.begins_with("pickup:"): last_good=effect.trim_prefix("pickup:")
	var a=map.actors[last]
	a.set_emotion("happy" if record.effects else "curious")
	a.play_motion("talk","res://assets/animations/motifect/EmotesSocial/talk_animate_hands.fbx")
	fx.hit("pick" if record.effects else "page")
	sync()

func done(text):
	walk()
	ui.message(text)
	fx.hit("pick")

func page(text,wide=false):
	freeze("use")
	var v=ui.page(text,false,wide)
	ui.close_action(walk)
	return v

func use(key):
	if key in map.titles:
		life.action(key)
		return
	if key in Book.PEOPLE:
		chat(key)
		return
	if Work.HOSTS.has(key) and not s.is_open(Work.HOSTS[key]):
		done("Сейчас закрыто. Расписание на карте · M")
		return
	if key=="lessons":
		course()
		return
	if key=="oven":
		oven()
		return
	if key=="saw":
		saw()
		return
	if key in Work.RECIPES:
		if Work.RECIPES[key].size()==1:
			make(key,0)
		else:
			var v=page(Work.TITLES[key])
			for i in Work.RECIPES[key].size():
				var recipe=Work.RECIPES[key][i]
				ui.button(v,"%s  × %d     →     %s" % [item_name(recipe[0]),s.amount(recipe[0]),item_name(recipe[1])],make.bind(key,i))
		return
	var v=page(Work.TITLES[key])
	match key:
		"bed","rest","bench":
			ui.line(v,"Выберите время. Если оно уже прошло, наступит следующий день.")
			for i in 4:
				var h=ui.row(v)
				for j in 4:
					var hour=6+i*4+j
					ui.button(h,"%02d∶00"%hour,wait_until.bind(hour))
		"store":
			for take in [false,true]:
				var stock=s.d.storage if take else s.inventory()
				ui.line(v,"Сундук" if take else "Сумка",21,ui.GOLD)
				if stock.is_empty(): ui.line(v,"Пока пусто")
				for k in stock:
					ui.button(v,"%s   %s   × %d"%["Забрать" if take else "Положить",item_name(k),stock[k]],store.bind(k,take))
		"decor":
			ui.line(v,"На столе стоят цветы" if s.d.decor else "Украсьте стол букетом из сада.")
			if not s.d.decor: ui.button(v,"Поставить одну розу",decorate)
		"fish":
			ui.line(v,"Подсекайте, когда поплавок между 35 и 65. До трёх рыб за день.")
			fish_bar=ProgressBar.new()
			v.add_child(fish_bar)
			fishing=true
			ui.button(v,"Подсечь",catch_fish)
		"coffee":
			ui.line(v,"Pia   /   A break feels good. Nika buys fish and bread." if s.en else "Pia   /   Die Pause tut gut. Nika kauft Fisch und Brot.")
			ui.line(v,"Перерыв с Пией · 30 минут. Еду и напитки подают здесь.")
			for offer in Work.CAFE:
				ui.button(v,drink(offer)+"   ·   "+str(offer[1])+" €",coffee.bind(offer))
		"stall","shelf":
			if key=="stall" and s.node("otto")=="stock":
				ui.line(v,s.opening_line(),24,ui.GOLD)
				ui.line(v,"Выставьте одно изделие. Оно останется на прилавке и определит специальность лавки.")
				for k in Work.TRADEABLE:
					if s.amount(k): ui.button(v,"Выставить   "+item_name(k),exhibit.bind(k))
			elif key=="stall" and not s.d.opened:
				ui.line(v,"Оплатить место и установить фонарь. Условия у Отто.")
				for k in ["red_lantern","blue_lantern"]:
					if s.amount(k): ui.button(v,item_name(k),install.bind(k))
			else:
				if key=="stall":
					ui.line(v,"Профиль лавки    ·    "+item_name(s.d.theme)+"   ×   4 €",23,ui.GOLD)
					ui.line(v,"Сегодняшний заказ выполнен" if s.d.fair_day==s.d.day else ("Today    /    " if s.en else "Tagesangebot    /    ")+s.word(s.special())+"    ·    7 €")
					ui.line(v,"За первый товар дня платят больше. Остальные изделия продаются по 3 €.")
				else: ui.line(v,"Продать готовое изделие или рыбу за 1 €")
				var count=0
				for k in Work.TRADEABLE:
					if s.amount(k):
						count+=1
						ui.button(v,item_name(k),sell.bind(k,key=="stall"))
				if not count: ui.line(v,"В сумке пока нет товаров для продажи.")

func item_name(k):
	return s.word(k)+" · "+Book.GOODS[k][2]

func oven():
	if s.amount("dough")==0:
		done("Сначала приготовьте тесто за столом с миской")
		fx.hit("error")
		return
	var v=page("Bakery    /    Печь" if s.en else "Backstube    /    Печь")
	ui.line(v,"Bread    210 °C       ·       Rolls    180 °C" if s.en else "Brot    210 Grad       ·       Brötchen    180 Grad",23,ui.GOLD)
	ui.line(v,"Выберите порции, температуру и выпечку. Одна порция расходует одну заготовку.",17,ui.MUTED)
	var batch=[1,180]
	var counters=ui.row(v)
	var sheet=ui.line(counters,"",20)
	var temp=ui.line(counters,"",20,ui.GOLD)
	var hint=ui.line(v,"",18,ui.GOLD)
	var update=func():
		sheet.text="Тесто    %d из %d"%[batch[0],s.amount("dough")]
		temp.text="Печь    "+str(batch[1])+" °C"
		hint.text=""
		hint.hide()
	update.call()
	var row=ui.row(v)
	for n in range(1,mini(3,s.amount("dough"))+1):
		ui.button(row,"Порций   "+str(n),func():
			batch[0]=n
			fx.hit("fold")
			update.call())
	var heat=ui.row(v)
	for value in [180,210]:
		ui.button(heat,str(value)+" °C",func():
			batch[1]=value
			fx.hit("pick")
			update.call())
	var tray=ui.row(v)
	for i in 2:
		var product=Work.RECIPES.oven[i][1]
		var bake=ui.button(tray,"Испечь   "+item_name(product),func():
			if s.bake(i,batch[0],batch[1]):
				last_good=product
				done("+ %d   %s"%[batch[0],item_name(product)])
				fx.hit("oven")
			else:
				fx.hit("error")
				hint.show()
				hint.text="Проверьте температуру и место в сумке. Тесто осталось у вас.")
		ui.accent(bake)

func saw():
	if not s.amount("wood"):
		done("Нужна доска · "+s.word("wood"))
		return
	var v=page("Säge    /    Раскрой доски")
	var mark=2+posmod(int(s.d.seed)+s.amount("cut")*3+s.d.minute,7)
	ui.line(v,"Совместите пилу с латунной меткой и сделайте распил. Можно двигать мышью или стрелками.")
	var marks=ui.row(v)
	for i in 11:
		var tick=ui.line(marks,"◆" if i==mark else "│",26,ui.GOLD if i==mark else ui.LIGHT)
		tick.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var blade=HSlider.new()
	blade.max_value=10
	blade.step=1
	blade.tick_count=11
	blade.custom_minimum_size.y=50
	var track=ui.box("985e3a")
	track.set_content_margin_all(9)
	blade.add_theme_stylebox_override("slider",track)
	v.add_child(blade)
	var cut=ui.button(v,"Сделать распил",make.bind("saw",0))
	cut.disabled=true
	blade.value_changed.connect(func(value): cut.disabled=int(value)!=mark)
	blade.grab_focus()

func make(key,i):
	var recipe=Work.RECIPES[key][i]
	if not s.make(key,i):
		done("Сумка полна" if recipe[0]=="" or s.amount(recipe[0]) else "Нужно взять · "+item_name(recipe[0]))
		return
	last_good=recipe[1]
	done("+  "+item_name(recipe[1])+"   × "+str(s.amount(recipe[1]))+"\n"+Work.TIPS.get(key,"").replace("Binden","Wrap" if s.en else "Binden"))
	fx.hit({"saw":"saw","mix":"fold","join":"tray","bind":"fold"}.get(key,"pick"))

func wait_until(hour):
	s.wait_until(hour)
	done("День %d   /   %02d∶00"%[s.d.day,hour])

func store(k,take):
	if s.transfer(k,take):
		ui.sound()
		use("store")
	else: done("Не хватает места")

func decorate():
	if s.d.decor or not s.change({"rose":1},{}):
		done("Нужна роза")
		return
	s.d.decor=true
	done("Теперь дома уютнее")

func catch_fish():
	if s.d.caught>=3:
		done("Бен ждёт вас завтра")
		return
	if absf(fish_bar.value-50)>15:
		ui.sound(210)
		return
	if s.change({},{"fish":1}):
		s.d.caught+=1
		s.advance(15)
		done("Ben   /   A fish! +1" if s.en else "Ben   /   Ein Fisch! +1")

func drink(offer):
	return {"Kaffee":"Coffee","Kuchen":"Cake","Tee":"Tea"}[offer[0]] if s.en else offer[0]

func coffee(offer):
	if s.d.coins<offer[1]:
		done("Не хватает монет")
		fx.hit("error")
		return
	s.d.coins-=offer[1]
	s.d.people.pia.friend+=1
	s.d.people.pia.last="Thanks for taking a break!" if s.en else "Danke für die Pause!"
	s.advance(30)
	done("Pia   /   "+drink(offer)+"   ·   −%d €     "%offer[1]+("Thank you! See you!" if s.en else "Danke! Bis bald!"))
	fx.hit("coin")
	map.actors.pia.set_emotion("happy")
	var serving=Node3D.new()
	p.camera.add_child(serving)
	serving.position=Vector3(-.14,-.38,-.53)
	serving.scale=Vector3.ONE*.28
	map.loc(0,0,0)
	map.item("plate-dinner",0,0,0,.63,0,serving)
	map.item(offer[2],0,.036,0,.38,45,serving)
	var motion=serving.create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(serving,"position:y",-.206,.32)
	motion.tween_interval(1.3)
	motion.tween_property(serving,"position:y",-.49,.35)
	motion.tween_callback(serving.queue_free)

func sell(k,stall):
	var earned=s.sale(k,stall)
	if earned:
		done("+ %d €"%earned)
		fx.hit("coin")

func install(k):
	var result=s.install(k)
	done(result)
	fx.hit("tray" if s.node("otto")=="stock" else "error")

func exhibit(k):
	if not s.exhibit(k):
		done("Otto    ·    "+s.opening_line())
		fx.hit("error")
		return
	sync()
	var v=page("Лавка открыта!")
	ui.line(v,s.d.people.otto.last,24)
	ui.line(v,"Прилавок теперь ваш. У лавки есть специальность и заказ дня. Возвращайтесь к прилавку для продажи и к мастерам за новыми поручениями.")
	ui.button(v,"Остаться в Линденкае",walk)
	ui.sound(970)

func hand_menu(id):
	var v=page("Передать   /   "+Book.PEOPLE[id][0])
	ui.line(v,"Выберите предмет и количество. Ошибочную доставку можно исправить.")
	if s.inventory().is_empty(): ui.line(v,"Сумка пуста")
	for k in s.inventory():
		var h=ui.row(v)
		ui.line(h,item_name(k))
		for n in range(1,mini(s.amount(k),3)+1):
			ui.button(h,str(n)+" × "+s.word(k,n!=1),deliver.bind(id,k,n))

func deliver(id,k,n):
	var result=s.handover(id,k,n)
	if result.contains("+"):
		map.actors[id].set_emotion("grateful")
		map.actors[id].play_motion("bow","res://assets/animations/motifect/bow_greeting.fbx")
	else:
		map.actors[id].set_emotion("concerned")
		map.actors[id].play_motion("no","res://assets/animations/motifect/shake_head_no.fbx")
	done(result)
	fx.hit("coin" if "+" in result else "error")

func town_map(force=false):
	if p.position.x< -39 and not force:
		life.region()
		return
	var v=page("Линденкай",true)
	open_book="map"
	var row=ui.row(v)
	row.add_theme_constant_override("separation",24)
	var plan=preload("plan.gd").new(p.position,p.body.rotation.y)
	plan.en=s.en
	plan.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	plan.custom_minimum_size.y=clampf(ui.root.size.y*.61,375,517)
	row.add_child(plan)
	var hours=VBoxContainer.new()
	hours.custom_minimum_size.x=331
	hours.add_theme_constant_override("separation",7)
	row.add_child(hours)
	ui.line(hours,"Сегодня    ·    %02d∶%02d"%[int(s.d.minute/60),int(s.d.minute)%60],21,ui.GREEN)
	ui.divider(hours)
	for id in Book.PEOPLE:
		if id in ["eve","finn"]: continue
		var resident=Book.PEOPLE[id]
		var entry=ui.row(hours)
		var color=ui.GREEN if s.is_open(id) else ui.MUTED
		var dot=ui.line(entry,"●" if s.is_open(id) else "○",16,color)
		dot.custom_minimum_size.x=16
		dot.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		ui.line(entry,resident[0],17,color)
		var site=ui.line(entry,English.PEOPLE[id][0] if s.en else resident[2],16,ui.MUTED)
		site.size_flags_stretch_ratio=1.6
		var time=ui.line(entry,"%02d–%02d"%[resident[3],resident[4]],16,color)
		time.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.divider(hours)
	ui.line(hours,"●   На месте       ○   Вне смены",15,ui.MUTED)
	ui.line(hours,"Светлые точки — входы. Стрелка показывает направление взгляда.",16,ui.MUTED)
	ui.accent(ui.button(hours,"Побережье    →",life.region))

func journal(tab=0):
	var v=page("Путевой дневник")
	open_book="bag"
	var tabs=ui.row(v)
	var labels=["Сумка","Дела","Разговоры"]
	for i in labels.size():
		var b=ui.button(tabs,labels[i],journal.bind(i))
		if i==tab: ui.accent(b)
		else: ui.quiet(b)
	ui.quiet(ui.button(tabs,"Знакомые",life.contacts))
	if tab==0:
		if s.d.get("apples",0): ui.line(v,"Яблоки   × %d"%s.d.apples)
		var stock=s.inventory()
		if stock.is_empty():
			ui.gap(v,6)
			ui.line(v,"В сумке пока пусто",22,ui.GREEN)
			ui.line(v,"Здесь появятся материалы, изделия и покупки.",17,ui.MUTED)
			ui.gap(v,10)
		else:
			for k in stock:
				var entry=ui.row(v)
				ui.line(entry,s.word(k),20,ui.GREEN)
				ui.line(entry,Book.GOODS[k][2],18,ui.MUTED)
				var amount=ui.line(entry,"× "+str(stock[k]),19)
				amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
				amount.size_flags_stretch_ratio=.4
			ui.line(v,"Наведитесь на жителя и нажмите R для передачи.",16,ui.MUTED)
	if tab!=2:
		ui.divider(v)
		ui.line(v,"Своя лавка",21,ui.GOLD)
		ui.line(v,goal())
		if tab==0: return
		if not s.d.badges.is_empty():
			var names=[]
			for master in s.d.badges: names.append(Book.PEOPLE[master][0])
			ui.line(v,"Рекомендации    ·    "+", ".join(names),17,ui.MUTED)
		ui.line(v,"Договорённости",21,ui.GREEN)
		var entries=0
		for id in Book.TRADES:
			if s.node(id) in ["active","release"]:
				ui.line(v,Book.PEOPLE[id][0]+"    ·    "+s.details(id,true),19)
				entries+=1
			elif s.node(id) in ["brief","terms"]:
				ui.line(v,Book.PEOPLE[id][0]+"    ·    Заказ обсуждается",18,ui.MUTED)
				entries+=1
		if s.node("otto") in ["permit","stock"]:
			ui.line(v,"Otto    ·    "+(s.permit_line() if s.node("otto")=="permit" else s.opening_line()),19)
			entries+=1
		if not entries: ui.line(v,"Сейчас нет открытых поручений.",17,ui.MUTED)
		return
	if s.d.history.is_empty():
		ui.line(v,"Здесь сохранятся ваши разговоры с жителями.",18,ui.MUTED)
	for index in range(s.d.history.size()-1,-1,-1):
		var e=s.d.history[index]
		ui.line(v,"День %d    ·    %s"%[e.day,Book.PEOPLE[e.id][0]],16,ui.GOLD)
		if not e.text.is_empty(): ui.line(v,"Вы    "+e.text,17,ui.MUTED)
		ui.line(v,e.answer,19)
		ui.divider(v)

func account():
	var v=ui.page("Подключение ChatGPT")
	var c=ui.talk.cloud
	ui.line(v,("Подключено    ·    "+c.model) if c.available else ("Проверяем подключение…" if c.checking else c.problem),20,ui.GREEN if c.available else ui.GOLD)
	if c.available: ui.line(v,"Запросов с подключения    "+str(c.used),17,ui.MUTED)
	ui.line(v,"Отправка реплики передаёт текст и недавний контекст этого разговора модели. Не вводите личные данные. Enter отправляет один запрос. Повтор после ошибки только вручную. Отмена не гарантирует возврата лимита.")
	ui.line(v,"Чтобы отключиться, выйдите из игры и выполните ./town disconnect в каталоге варианта. Для входа используйте ./town login.")
	ui.button(v,"Использование плана ↗",OS.shell_open.bind("https://chatgpt.com/settings/usage"))
	ui.button(v,"Обновить статус",refresh_account)
	ui.accent(ui.button(v,"Назад",menu.bind(not active)))

func refresh_account():
	await ui.talk.cloud.refresh()
	if mode in ["start","menu"] and ui.main.is_visible_in_tree() and is_instance_valid(ui.heading) and ui.heading.get_child(0).text=="Подключение ChatGPT": account()

func help_page(title):
	ui.dialog_panel.hide()
	ui.panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	p.set_physics_process(false)
	var v=ui.page(title,true)
	ui.close_action(close_help)
	return v

func close_help():
	ui.help_panel.hide()
	if mode=="walk": walk()
	elif mode=="talk":
		ui.dialog_panel.show()
		ui.talk.composer.start_typing(ui.talk.composer.phrase)
	else: ui.panel.show()

func inspector(id):
	var v=help_page("F2   /   "+Book.PEOPLE[id][0]+"   ·   "+s.node(id))
	var h=ui.row(v)
	for key in Book.PEOPLE: ui.button(h,Book.PEOPLE[key][0],inspector.bind(key))
	ui.line(v,"rev %d   /   %s"%[s.revision,str(s.pending) if s.pending.get("id")==id else "—"])
	for row in Book.edges(id):
		var count=0
		for e in s.d.history:
			if e.id==id and e.act==row[1] and row[0] in ["*",e.from] and (e.to==row[2] or (row[2]=="=" and e.to==e.from)): count+=1
		ui.line(v,"%s   %s  — %s →  %s     ×%d"%["●" if row[0]==s.node(id) else " ",row[0],row[1],row[2],count],16,ui.GOLD if count else ui.LIGHT)
	for e in s.d.history:
		if e.id==id: ui.line(v,"%s → %s   /   %s   ·   %s\n%s\n%s   /   %s"%[e.from,e.to,e.text,e.choice,e.frame,e.answer,e.effects],16)

func reference():
	var v=help_page("Карманный словарь")
	var field=LineEdit.new()
	field.placeholder_text="Поиск по слову, форме или переводу"
	v.add_child(field)
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size.y=ui.root.size.y*.55
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var result=VBoxContainer.new()
	result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(result)
	field.text_changed.connect(glossary.bind(result))
	glossary("",result)
	field.grab_focus()

func glossary(q,list):
	ui.empty(list)
	var words=English if s.en else preload("../data/words.gd")
	var filter=q.strip_edges().to_lower()
	var found=0
	for pattern in words.PATTERNS:
		if filter.is_empty() or pattern.to_lower().contains(filter):
			ui.line(list,pattern,18,ui.GOLD)
			found+=1
	if found: ui.divider(list)
	for k in words.WORDS:
		var value=words.WORDS[k]
		if filter.is_empty() or (k+" "+value).to_lower().contains(filter):
			var entry=ui.row(list)
			ui.line(entry,k,19,ui.GREEN)
			var definition=ui.line(entry,value,18)
			definition.size_flags_stretch_ratio=2.7
			found+=1
	if not found: ui.line(list,"Совпадений нет. Попробуйте часть слова или перевод.",18,ui.MUTED)

const Lessons=preload("../data/lessons.gd")

func course():
	var v=page("School    /    Уроки Иды" if s.en else "Schule    /    Уроки Иды")
	ui.line(v,"Выберите тему. Каждое занятие можно повторить с другим примером.",18,ui.MUTED)
	for i in (English.UNITS if s.en else Lessons.UNITS).size():
		var count=s.d.lessons.get(str(i),0)
		var entry=ui.button(v,"%02d      %s"%[i+1,(English.UNITS if s.en else Lessons.UNITS)[i][0]]+("    ·    ✓ %d"%count if count else ""),lesson.bind(i))
		entry.alignment=HORIZONTAL_ALIGNMENT_LEFT

func lesson(i):
	var u=(English.UNITS if s.en else Lessons.UNITS)[i]
	var v=page("Ida    /    "+u[0])
	ui.line(v,"Правило",17,ui.GOLD)
	ui.line(v,u[1])
	ui.line(v,u[2],20,ui.GOLD)
	var example=u[3][int(s.d.lessons.get(str(i),0))%u[3].size()]
	ui.divider(v)
	ui.line(v,"Попробуйте сами",17,ui.GOLD)
	ui.line(v,example[0],22)
	var choices=[1,2]
	choices.shuffle()
	var feedback=Label.new()
	var options=VBoxContainer.new()
	v.add_child(options)
	for n in choices:
		ui.button(options,example[n],func():
			if n==1:
				options.hide()
				s.d.lessons[str(i)]=int(s.d.lessons.get(str(i),0))+1
				feedback.add_theme_color_override("font_color",ui.GREEN)
				feedback.text="Верно. "+u[4]
				ui.sound()
				ui.button(v,"Другой пример",lesson.bind(i))
			else:
				feedback.add_theme_color_override("font_color",ui.GOLD)
				feedback.text="Попробуйте ещё раз. "+u[1]
				ui.sound(217))
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	v.add_child(feedback)
	ui.quiet(ui.button(v,"Все занятия",course))
