extends Node3D
const Book=preload("../data/town.gd")
const Work=preload("../data/work.gd")
const State=preload("state.gd")
const SLOT="user://lindenkai_port_v2.save"
var slot=SLOT
var map=preload("../visual/quay.gd").new()
var ui=preload("interface.gd").new()
var p
var ray
var s
var mode="start"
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
	prefs.load(PREFS)
	get_window().title="Lindenkai  •  Своя лавка"
	get_tree().auto_accept_quit=false
	add_child(fx)
	add_child(map)
	p=preload("res://addons/cogito/PackedScenes/cogito_player_simple.tscn").instantiate()
	add_child(p)
	p.player_hud.hide()
	p.INVERT_Y_AXIS=false
	apply_settings()
	ray=p.player_interaction_component.interaction_raycast
	ray.target_position=Vector3(0,0,-2.95)
	ray.collision_mask=3
	ray.add_exception(p)
	p.collision_layer=16
	s=State.new(p.inventory_data)
	add_child(portrait)
	add_child(ui)
	ui.talk.changed.connect(reaction)
	ui.talk.reference.connect(reference)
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
	ui.bar.text="День %d    %02d∶%02d     •     %d €     •     %s" % [d.day,int(d.minute/60),int(d.minute)%60,d.coins,"Лавка открыта" if d.opened else "Tab   ·   сумка"]
	ui.tip.text=map.Atlas.quarter(p.position)
	ui.tip.anchor_left=.976
	ui.tip.anchor_right=.976
	ui.tip.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	ui.tip.anchor_top=.059
	ui.tip.anchor_bottom=.059
	ui.tip.show()

func freeze(next):
	if next!="walk" and active: fx.hit("page")
	ui.toast.hide()
	ui.until=0
	fishing=false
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
	ui.line(v,"С В О Я   Л А В К А      /      Северное побережье",17,ui.GOLD)
	ui.line(v,goal())
	if start:
		ui.line(v,"WASD   идти      Мышь   осмотреться      E   действие      M   карта      Tab   сумка      F1   словарь\nРеплики в разговоре получит ChatGPT. Вводите только игровые фразы.",16)
	if not start:
		ui.button(v,"Вернуться    ·    Esc",walk)
		ui.button(v,"Сохранить",func(): done("Игра сохранена" if save() else "Ошибка записи"))
	var has=FileAccess.file_exists(slot)
	if has:
		if s.read_slot(slot).is_empty(): ui.line(v,"Сохранение повреждено. Восстановите резервную копию или начните заново.")
		else: ui.button(v,"Продолжить" if start else "Загрузить с диска",load_game.bind(slot))
	if FileAccess.file_exists(slot+".bak"): ui.button(v,"Восстановить предыдущую копию",load_game.bind(slot+".bak"))
	ui.button(v,"Новая игра",confirm_new if has or active else new_game)
	var tools=ui.row(v)
	ui.button(tools,"Настройки",settings)
	ui.button(tools,"Подключение ChatGPT",account)
	ui.button(v,"Выйти с сохранением" if active else "Выйти",quit_game)

func apply_settings():
	var scale_ui=float(prefs.get_value("game","text",100))
	get_window().content_scale_size=Vector2i(1060,roundi(81000/scale_ui))
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,float(prefs.get_value("game","volume",75))*.01)))
	p.MOUSE_SENS=float(prefs.get_value("game","look",.12))

func settings():
	var v=ui.page("Настройки")
	for spec in [["volume","Громкость",0,100,5,75],["look","Чувствительность мыши",.03,.32,.01,.12],["text","Размер интерфейса, %",85,120,5,100]]:
		var label=ui.line(v,spec[1]+"    "+str(prefs.get_value("game",spec[0],spec[5])))
		var slider=HSlider.new()
		slider.min_value=spec[2]
		slider.max_value=spec[3]
		slider.step=spec[4]
		slider.value=prefs.get_value("game",spec[0],spec[5])
		slider.custom_minimum_size.y=30
		v.add_child(slider)
		slider.value_changed.connect(func(value):
			label.text=spec[1]+"    "+str(snappedf(value,.01))
			prefs.set_value("game",spec[0],value)
			apply_settings()
			if spec[0]=="volume": ui.sound()
			if slot==SLOT: prefs.save(PREFS))
	ui.button(v,"Переключить полный экран",func():
		get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN)
	ui.button(v,"Назад",menu.bind(not active))

func goal():
	if s.node("otto")=="stock": return "Лавка готова к оформлению. Прочитайте запись Отто и выставьте одно изделие."
	if s.node("otto")=="permit": return "Место забронировано. Сверьтесь с записью Отто перед встречей."
	if s.d.opened: return "Лавка открыта. Продавайте изделия на своём прилавке, украшайте дом и берите новые заказы."
	return "Откройте свою лавку. Выполните заказы любых двух мастеров и обратитесь к Отто в порту. Бесплатные уроки у Иды в Sprachschule, за столом Kurs."

func confirm_new():
	var v=ui.page("Начать заново?")
	ui.line(v,"Новое сохранение заменит текущее.")
	ui.button(v,"Начать",new_game)
	ui.button(v,"Назад",menu.bind(not active))

func new_game(variation=-1):
	s.change(s.inventory(),{})
	s=State.new(p.inventory_data,randi_range(0,11) if variation<0 else variation)
	active=true
	arrive()
	walk()
	ui.message("Ваш дом прямо перед вами. Справа по улице — школа.   M  ·  карта")

func load_game(path):
	var reload_at=Time.get_ticks_usec()
	if not s.restore(path):
		ui.line(ui.main,"Не удалось прочитать файл. Выберите другую копию.")
		return
	active=true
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
	if not active: return true
	var begin=Time.get_ticks_usec()
	s.d.position=[p.position.x,p.position.y,p.position.z,p.body.rotation.y,p.head.rotation.x]
	var ok=s.save(slot)
	save_ms=(Time.get_ticks_usec()-begin)/1000.0
	return ok

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): quit_game()

func quit_game():
	freeze("menu")
	if not save():
		menu()
		ui.line(ui.main,"Не удалось сохранить. Проверьте место на диске.")
		ui.button(ui.main,"Выйти без сохранения",get_tree().quit)
		return
	get_tree().quit()

func _process(delta):
	fx.room(p.position,map.Atlas.at(p.position)!="",delta)
	if fishing:
		fish_bar.value=50+48*sin(Time.get_ticks_msec()*.003)
	if mode!="walk" or ui.help_panel.visible: return
	elapsed+=delta
	if elapsed>5:
		elapsed=0
		s.advance(1)
		sync()
	if absf(p.position.x)>41 or absf(p.position.z)>34 or p.position.y < -2: arrive()
	map.focus(p.position,delta)
	var place=map.Atlas.at(p.position)
	ui.tip.text=map.Atlas.quarter(p.position) if place.is_empty() else map.SPOTS[place][5]
	target=aim()
	ui.aim.visible=target!=""
	if target!="":
		ui.aim.text=(("E   "+Book.PEOPLE[target][0]+"     R   передать") if s.is_open(target) else "Смена закончилась   ·   M   расписание") if target in Book.PEOPLE else "E   "+Work.TITLES[target]

func aim():
	ray.force_raycast_update()
	var thing=ray.get_collider()
	return thing.get_meta("key","") if thing else ""

func route(event):
	if event is InputEventMouseMotion:
		if mode=="walk" and not ui.help_panel.visible: p.on_input(event)
		return
	if not event is InputEventKey: return
	if not ui.help_panel.visible and mode=="talk" and ui.talk.composer.route_key(event): return
	if not event.pressed or event.echo: return
	var code=event.physical_keycode if event.physical_keycode else event.keycode
	if ui.help_panel.visible:
		if code in [KEY_ESCAPE,KEY_F1,KEY_F2]: close_help()
		else: return
	elif code==KEY_F1: reference()
	elif code==KEY_F2: inspector(last if last!="" else "ida")
	elif code==KEY_ESCAPE:
		if mode=="walk": menu()
		elif active: walk()
		else: menu(true)
	elif mode=="walk":
		match code:
			KEY_TAB: journal()
			KEY_M: town_map()
			KEY_E:
				if aim()!="":
					ray.get_collider().get_child(1).interact(p.player_interaction_component)
					if mode=="talk": ui.talk.composer.suppress_opener(event)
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
	var sk=a.target_skeleton
	var eye=sk.get_bone_global_rest(a.SemanticResolver.find(sk,a.SemanticResolver.HEAD)).origin.y
	portrait.position=a.position+front*1.42+Vector3.UP*(eye+.08)
	portrait.fov=52
	portrait.h_offset=(.5-ui.dialog_panel.anchor_left*.5)*2*1.42*tan(deg_to_rad(26))*ui.root.size.x/ui.root.size.y
	portrait.look_at(a.position+Vector3.UP*(eye-.21))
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

func page(text):
	freeze("use")
	var v=ui.page(text)
	ui.line(v,"Esc   /   Вернуться к игре",15,ui.GOLD)
	return v

func use(key):
	if key in Book.PEOPLE:
		if not s.is_open(key):
			done("Смена закончилась. Часы работы указаны на карте · M")
			return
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
			ui.line(v,"Выберите время. Если оно прошло, наступит следующий день.")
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
			ui.line(v,"Pia   /   Die Pause tut gut. Nika kauft Fisch und Brot.")
			ui.line(v,"Перерыв с Пией · 30 минут. Еду и напитки подают здесь.")
			for offer in Work.CAFE:
				ui.button(v,offer[0]+"   ·   "+str(offer[1])+" €",coffee.bind(offer))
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
					ui.line(v,"Сегодняшний заказ выполнен" if s.d.fair_day==s.d.day else "Tagesangebot    /    "+Book.GOODS[s.special()][0]+"    ·    7 €")
					ui.line(v,"За первый товар дня платят больше. Остальные изделия продаются по 3 €.")
				else: ui.line(v,"Продать готовое изделие или рыбу за 1 €")
				var count=0
				for k in Work.TRADEABLE:
					if s.amount(k):
						count+=1
						ui.button(v,item_name(k),sell.bind(k,key=="stall"))
				if not count: ui.line(v,"В сумке пока нет товаров для продажи.")

func item_name(k):
	return Book.GOODS[k][0]+" · "+Book.GOODS[k][2]

func oven():
	if s.amount("dough")==0:
		done("Сначала приготовьте тесто за столом с миской")
		fx.hit("error")
		return
	var v=page("Backstube    /    Печь")
	ui.line(v,"Brot    210 Grad       ·       Brötchen    180 Grad",23,ui.GOLD)
	ui.line(v,"На каждую порцию нужна одна заготовка. Выберите, сколько теста формовать, настройте печь и отправьте противень внутрь.")
	var batch=[1,180]
	var sheet=ui.line(v,"",24)
	var temp=ui.line(v,"",21,ui.GOLD)
	var hint=ui.line(v,"",18)
	var update=func():
		sheet.text="Заготовки     "+"●   ".repeat(batch[0])+"    /    "+str(s.amount("dough"))
		temp.text="Температура    "+str(batch[1])+" °C"
		hint.text=""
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
		ui.button(tray,"Испечь   "+item_name(product),func():
			if s.bake(i,batch[0],batch[1]):
				last_good=product
				done("+ %d   %s"%[batch[0],item_name(product)])
				fx.hit("oven")
			else:
				fx.hit("error")
				hint.text="Проверьте температуру и место в сумке. Тесто осталось у вас.")

func saw():
	if not s.amount("wood"):
		done("Нужна доска · Holz")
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
	done("+  "+item_name(recipe[1])+"   × "+str(s.amount(recipe[1]))+"\n"+Work.TIPS.get(key,""))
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
		done("Ben   /   Ein Fisch! +1")

func coffee(offer):
	if s.d.coins<offer[1]:
		done("Не хватает монет")
		fx.hit("error")
		return
	s.d.coins-=offer[1]
	s.d.people.pia.friend+=1
	s.d.people.pia.last="Danke für die Pause!"
	s.advance(30)
	done("Pia   /   "+offer[0]+"   ·   −%d €     Danke! Bis bald!"%offer[1])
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
	ui.line(v,"Прилавок теперь ваш. Теперь у вас есть специальность и заказ дня. Возвращайтесь к прилавку для продажи и к мастерам за новыми поручениями.")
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
			ui.button(h,str(n)+" × "+Book.GOODS[k][0 if n==1 else 1],deliver.bind(id,k,n))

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

func town_map():
	var v=page("Линденкай   /   север вверху")
	v.add_child(preload("plan.gd").new(p.position,p.body.rotation.y))
	ui.line(v,"Стрелка — вы. Белые точки — входы. Markt — лавка, Steg — причал.",16,ui.GOLD)
	ui.line(v,"Отдохнуть до нужного часа можно дома, в кафе и в магазине. Ночью в 22∶00 начинается следующий день.")
	for row in Book.PEOPLE.values():
		ui.line(v,"%s    ·    %s    /    %s     %02d–%02d"%[row[0],row[1],row[2],row[3],row[4]])

func journal():
	var v=page("Сумка   /   Записи")
	ui.line(v,goal())
	ui.line(v,"E — говорить или работать. R — передать вещи жителю. Прицеливайтесь в человека или стол. F1 — словарь. Чтение останавливает часы.")
	if s.inventory().is_empty(): ui.line(v,"В сумке пока пусто.",18,ui.GOLD)
	for k in s.inventory(): ui.line(v,item_name(k)+"   × "+str(s.amount(k)),17,ui.GOLD)
	for id in Book.TRADES:
		if s.node(id) in ["active","release"]: ui.line(v,Book.PEOPLE[id][0]+"    /    "+s.details(id,true),21)
	if s.node("otto")=="permit": ui.line(v,"Otto    /    "+s.permit_line(),21)
	if s.node("otto")=="stock": ui.line(v,"Otto    /    "+s.opening_line(),21)
	var rows=s.d.history.duplicate()
	rows.reverse()
	for e in rows: ui.line(v,"%d   ·   %s    /    %s\n%s"%[e.day,Book.PEOPLE[e.id][0],e.text,e.answer],17)

func account():
	var v=ui.page("ChatGPT   /   Подписка")
	var c=ui.talk.cloud
	ui.line(v,c.model+"    ·    запросов с подключения   "+str(c.used)+"   "+c.problem)
	ui.line(v,"Отправка реплики передаёт текст и недавний контекст этого разговора модели. Не вводите личные данные. Enter отправляет один запрос. Повтор после ошибки только вручную. Отмена не гарантирует возврата лимита.")
	ui.line(v,"Чтобы отключиться, выйдите из игры и выполните ./town disconnect в каталоге варианта. Для входа используйте ./town login.")
	ui.button(v,"Использование плана ↗",OS.shell_open.bind("https://chatgpt.com/settings/usage"))
	ui.button(v,"Обновить статус",refresh_account)
	ui.button(v,"Назад",menu.bind(not active))

func refresh_account():
	await ui.talk.cloud.refresh()
	if mode in ["start","menu"]: account()

func help_page(title):
	ui.dialog_panel.hide()
	ui.panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	p.set_physics_process(false)
	var v=ui.page(title,true)
	ui.button(v,"Закрыть   ·   Esc",close_help)
	return v

func close_help():
	ui.help_panel.hide()
	if mode=="walk": walk()
	elif mode=="talk":
		ui.dialog_panel.show()
		ui.talk.composer.phrase.grab_focus()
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
	var v=help_page("F1   /   Карманный словарь")
	var field=LineEdit.new()
	field.placeholder_text="Поиск по слову, форме или переводу"
	v.add_child(field)
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size.y=ui.root.size.y*.61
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
	for pattern in preload("../data/words.gd").PATTERNS:
		if q.is_empty() or pattern.to_lower().contains(q.to_lower()): ui.line(list,pattern,18,ui.GOLD)
	for k in preload("../data/words.gd").WORDS:
		var t=k+"   /   "+preload("../data/words.gd").WORDS[k]
		if q.is_empty() or t.to_lower().contains(q.to_lower()): ui.line(list,t)

const Lessons=preload("../data/lessons.gd")

func course():
	var v=page("Schule    /    Уроки Иды")
	ui.line(v,"Можно пробовать сколько угодно. Правильный выбор здесь ещё не означает, что вы сможете сами написать реплику. Проверьте себя в городе.")
	for i in Lessons.UNITS.size():
		var count=s.d.lessons.get(str(i),0)
		ui.button(v,"%02d     %s      ·      пройдено примеров   %d"%[i+1,Lessons.UNITS[i][0],count],lesson.bind(i))

func lesson(i):
	var u=Lessons.UNITS[i]
	var v=page("Ida    /    "+u[0])
	ui.line(v,"01     Правило",17,ui.GOLD)
	ui.line(v,u[1])
	ui.line(v,u[2],20,ui.GOLD)
	var example=u[3][int(s.d.lessons.get(str(i),0))%u[3].size()]
	ui.line(v,"02     Попробуйте сами",17,ui.GOLD)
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
				feedback.text="Верно. "+u[4]
				ui.sound()
				ui.button(v,"Другой пример",lesson.bind(i))
			else:
				feedback.text="Попробуйте ещё раз. "+u[1]
				ui.sound(217))
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	v.add_child(feedback)
	ui.button(v,"Все занятия",course)
