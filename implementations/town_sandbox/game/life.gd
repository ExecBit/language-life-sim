extends Node
const Valley=preload("../data/valley.gd")
const Book=preload("../data/town.gd")
const EVENING={"ida":"у школы","leni":"терраса кафе","tom":"перед мастерской","mila":"цветники","ben":"рядом с причалом","nika":"у магазина","pia":"терраса кафе","otto":"площадь у порта","finn":"перед мастерской","eve":"яблоневый сад"}
var g
var ui
var original={}
var debug=false

func setup(game):
	g=game
	ui=g.ui

func region():
	var v=g.page("Побережье   ·   Маршрут 7",true)
	v.add_theme_constant_override("separation",9)
	g.open_book="map"
	ui.line(v,"Вы здесь   ·   "+g.map.Atlas.quarter(g.p.position)+"       /       Машина   ·   "+Valley.place(g.ride.car.position)+"   "+str(roundi(g.p.position.distance_to(g.ride.car.position)))+" м",19,ui.GREEN)
	var map=preload("region.gd").new()
	map.custom_minimum_size.y=clampf(ui.root.size.y-420.,163.,233.)
	map.player=g.p.position
	map.yaw=g.p.body.rotation.y
	map.car=g.ride.car.position
	v.add_child(map)
	var cols=ui.row(v)
	cols.add_theme_constant_override("separation",19)
	for i in [2,1,0]:
		var col=VBoxContainer.new()
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		ui.line(col,Valley.NAMES[i],22,ui.GREEN)
		ui.line(col,["Западные ворота\nШкола   ·   рынок   ·   порт","Часовая башня\nФинн   ·   09–18   ·   ателье","Ветряная мельница\nЕва   ·   06–16   ·   сад"][i],17)
		ui.line(col,"Остановка в %d м"%roundi(g.p.position.distance_to(Vector3(Valley.STOPS[i],.8,-10))),17,ui.MUTED)
	ui.line(v,"P   парковка машины      /      H   автобус каждые 30 минут      /      E   сесть",16)
	ui.line(v,"© OpenStreetMap contributors   ·   openstreetmap.org/copyright   ·   ODbL 1.0",13,ui.MUTED)
	var row=ui.row(v)
	ui.button(row,"План Линденкая",g.town_map.bind(true))
	ui.button(row,"Жители и расписание",contacts)

func contacts():
	var v=g.page("Знакомые",true)
	g.open_book="bag"
	ui.line(v,"До работы жители у входа. После смены их можно встретить на прогулке. Наведите взгляд и нажмите G, чтобы провести время вместе.",17,ui.MUTED)
	for id in Book.PEOPLE:
		var record=Book.PEOPLE[id]
		var row=ui.row(v)
		ui.line(row,record[0]+"   ·   "+str(g.s.d.people[id].friend)+" ♥",18,ui.GREEN)
		ui.line(row,"%02d–%02d    "%[record[3],record[4]]+(g.English.PEOPLE[id][0] if g.s.en else record[2]),17)
		ui.line(row,"Затем   ·   "+EVENING[id],17)
		if id in g.s.d.journal: ui.line(v,g.s.d.journal[id],17,ui.MUTED)

func social(id):
	var s=g.s
	var p=s.d.people[id]
	var record=s.d.social.get(id,{})
	var v=g.page(Book.PEOPLE[id][0]+"     ·     "+str(p.friend)+" ♥")
	ui.line(v,"Близкие друзья" if p.friend>=5 else "Приятели" if p.friend>=2 else "Знакомые" if p.met else "Первая встреча",21,ui.GREEN)
	if id in s.d.journal: ui.line(v,s.d.journal[id],18)
	if record.has("talk"): ui.line(v,Valley.SOCIAL[id][2 if s.en else 1],19,ui.GREEN)
	else: ui.line(v,"Спросите в разговоре, что нравится вашему собеседнику.",17)
	ui.button(v,"Поговорить",g.chat.bind(id))
	if not p.met: return
	if record.get("visit",0)==s.d.day: ui.line(v,"Сегодня вы уже встречались.",18,ui.MUTED)
	elif record.get("plan",0)==s.d.day:
		ui.accent(ui.button(v,Valley.SOCIAL[id][3]+"   ·   30 мин",spend.bind(id)))
	else: ui.line(v,"Пригласите провести время вместе в разговоре, когда доверие достигнет 2 ♥.",17,ui.MUTED)
	if record.get("gift",0)==s.d.day:
		ui.line(v,"Сегодня вы подарили "+s.word(record.last)+".",18)
	else:
		ui.divider(v)
		var count=0
		for k in g.Work.TRADEABLE:
			if s.amount(k)>0:
				ui.button(v,"Подарить   ·   "+g.item_name(k),gift.bind(id,k))
				count+=1
		if count==0: ui.line(v,"В сумке пока нет подарков. Подойдут цветы, еда и изделия.",17,ui.MUTED)

func gift(id,k):
	g.map.actors[id].play_motion("nod",g.map.MOTIONS+"nod_yes.fbx")
	g.done(g.s.offer_gift(id,k))

func spend(id):
	var memory=g.s.hangout(id)
	if memory=="": return
	g.sync()
	var v=g.page(Valley.SOCIAL[id][3])
	ui.line(v,memory,21)
	ui.line(v,"+1 ♥    ·    Воспоминание добавлено в дневник",18,ui.GREEN)
	if g.s.d.social[id].letter>g.s.d.day: ui.line(v,"Завтра проверьте почтовый ящик у крыльца.",17,ui.MUTED)
	ui.button(v,"К знакомым",contacts)

func action(key):
	var m=g.map
	var s=g.s
	if key=="mail":
		var v=g.page("Письма")
		var count=0
		for id in s.d.social:
			var record=s.d.social[id]
			if record.get("letter",INF)>s.d.day: continue
			count+=1
			ui.line(v,Book.PEOPLE[id][0]+"     ·     День %d"%record.letter,19,ui.GREEN)
			ui.line(v,Valley.LETTERS[id][int(s.en)],21)
			record.read=true
		if count==0: ui.line(v,"Пока пусто. Наутро после первой встречи с другом загляните сюда снова.")
		ui.quiet(ui.button(v,"Знакомые",contacts))
		m.refresh_homes(s)
	elif key=="car": g.ride.begin()
	elif key.begins_with("bus"): g.ride.timetable(int(key.right(1)))
	elif key in m.switches:
		var id=m.switches[key]
		s.d.lights[id]=not s.d.lights.get(id,true)
		g.fx.hit("pick")
		g.sync()
	elif key in m.furniture:
		m.lift(key)
		var tray=g.p.camera.get_node_or_null("Tray")
		if tray: tray.hide()
	elif key in m.doors:
		var error=m.swing(key,s)
		if error!="": ui.message(error)
		else: g.fx.hit("fold")
	elif key.ends_with("_sofa") or key.begins_with("seat_"): g.use("rest")
	elif key.ends_with("_chest"): g.done("Здесь чужие вещи. Оставлю их на месте.")
	elif key.ends_with("_tap"):
		s.advance(5)
		g.done("Свежая вода   ·   5 минут")
	elif key.ends_with("_cook") or key.ends_with("_shelf"):
		var v=g.page("На кухне")
		ui.line(v,"Для тоста нужны яблоко из Вайдена и хлеб из пекарни. Соседи купят порцию за 5 €.")
		ui.line(v,"%s   × %d      ·      %s   × %d"%["Apples" if s.en else "Äpfel",s.d.get("apples",0),s.word("bread"),s.amount("bread")],18,ui.GREEN)
		if s.d.get("apples",0)>0 and s.amount("bread")>0:
			ui.button(v,"Приготовить   ·   20 минут",cook)
	elif key=="harvest":
		if s.d.harvest==s.d.day: g.done("Яблоки собраны. Приходите завтра.")
		else:
			s.d.harvest=s.d.day
			s.d.apples=s.d.get("apples",0)+3
			s.advance(12)
			g.done("Яблоки   × 3   ·   пригодятся на кухне")
	elif key=="print":
		if s.d.exhibits==s.d.day: g.done("Краска должна высохнуть до завтра.")
		elif not s.change({"rose":1},{}): g.done("Для красной краски нужна роза из цветочной лавки")
		else:
			s.d.exhibits=s.d.day
			s.d.coins+=4
			s.advance(15)
			g.done("Открытки Вестбрюка   ·   +4 €")

func cook():
	var s=g.s
	if s.d.get("apples",0)>0 and s.change({"bread":1},{}):
		s.d.apples-=1
		s.d.coins+=5
		s.d.cooked+=1
		s.advance(20)
		g.done("Тост с яблоками   ·   +5 €")

# The tools operate on a separate world and inventory. No slot is loaded,
# overwritten or backed up until the original world is active again.
func developer():
	if not debug:
		debug=true
		original={"state":g.s,"pos":g.p.position,"yaw":g.p.body.rotation.y,"pitch":g.p.head.rotation.x,"last":g.last,"tray":g.last_good,"elapsed":g.elapsed}
		g.s=g.State.new(null,0,g.s.en)
		g.s.d=original.state.d.duplicate(true)
		g.s.change({},original.state.inventory())
	var v=g.page("Режим разработчика",true)
	g.open_book="developer"
	ui.line(v,"Тестовая копия    /    Сохранение отключено. Реплики отправляются в ChatGPT.",16,ui.MUTED)
	var panes=ui.row(v)
	panes.add_theme_constant_override("separation",28)
	var places=VBoxContainer.new()
	var tools=VBoxContainer.new()
	for column in [places,tools]:
		panes.add_child(column)
		column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation",9)
	places.size_flags_stretch_ratio=1.5
	ui.line(places,"Место",18,ui.GREEN)
	var row=ui.row(places)
	for i in 3: ui.button(row,Valley.NAMES[i],jump.bind(Vector3(Valley.STOPS[i] if i else -27,.83,-14)))
	ui.gap(places,1)
	ui.line(places,"Жители",18,ui.GREEN)
	for i in 2:
		var faces=ui.row(places)
		faces.add_theme_constant_override("separation",6)
		for id in Book.PEOPLE.keys().slice(i*5,i*5+5):
			var person=ui.button(faces,Book.PEOPLE[id][0],near.bind(id))
			person.add_theme_font_size_override("font_size",17)
	ui.gap(places,1)
	ui.line(places,"Время",18,ui.GREEN)
	var times=ui.row(places)
	times.add_theme_constant_override("separation",6)
	for h in [6,9,13,16,19,21]:
		var b=ui.button(times,"%02d∶00"%h,hour.bind(h))
		b.add_theme_font_size_override("font_size",16)
		if int(g.s.d.minute/60)==h: ui.accent(b)
	ui.line(tools,"Инструменты",18,ui.GREEN)
	var fly=ui.choice(tools,"Noclip      F9",g.flight.start.bind(g),"flight",true)
	fly.tooltip_text="Свободный полёт сквозь стены"
	for entry in [["К машине",jump.bind(g.ride.car.to_global(Vector3(-1.68,.78,0)))],
			["Машину к дому",reset_car],["Предметы и 100 €",stock],["Доверие +3",trust]]:
		var tool=ui.button(tools,entry[0],entry[1])
		tool.alignment=HORIZONTAL_ALIGNMENT_LEFT
	ui.divider(v)
	ui.quiet(ui.button(v,"Завершить тест и вернуться в игру",leave),true)
	fly.grab_focus()

func stock():
	for item in Book.GOODS:
		if g.s.amount(item)<4: g.s.change({},{item:4})
	g.s.d.coins+=100
	g.done("Тестовый инвентарь пополнен")

func trust():
	for p in g.s.d.people.values():
		p.friend+=3
		p.met=true
	g.done("Доверие повышено в тестовой копии")

func reset_car():
	g.s.d.car=[]
	g.ride.restore()
	jump(Vector3(-45,.84,-16.42))

func near(id):
	var a=g.map.actors[id]
	var f=g.map.Atlas.frame(g.map.Atlas.FACES[id]).basis if id!="ben" and g.s.is_open(id) else Basis.IDENTITY
	var spot=a.position+f*Vector3(0,0,2.1)
	jump(Vector3(spot.x,.83,spot.z),-PI*.5 if id=="tom" and g.s.is_open(id) else 0.)

func hour(h):
	g.s.d.minute=h*60
	g.done(Valley.time(g.s.d.minute))

func jump(pos,yaw=0.):
	g.p.position=pos
	g.p.body.rotation.y=yaw
	g.p.head.rotation.x=-.14
	g.p.velocity=Vector3.ZERO
	g.walk()

func leave():
	g.s=original.state
	g.last=original.last
	g.last_good=original.tray
	g.elapsed=original.elapsed
	g.ride.restore()
	jump(original.pos,original.yaw)
	g.p.head.rotation.x=original.pitch
	original.clear()
	debug=false
	ui.message("Тест завершён. Вы вернулись в игру.")
