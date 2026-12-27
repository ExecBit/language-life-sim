extends Node
## Opt-in functional run. Use the same input paths and colliders as the player.
## Only read position and state. No placement, teleport, inventory or graph hooks.
var g
var args=OS.get_cmdline_user_args()
var dir=OS.get_environment("LINDENKAI_CAPTURE")
var failed=false
var held={}
var started=0

func run(game):
	g=game
	if OS.get_environment("LINDENKAI_WIDTH")=="1280":
		await delay(.25)
		get_window().size=Vector2i(1280,720)
	await delay(1.0)
	started=Time.get_ticks_msec()
	print("VIEW ",get_window().size," ",get_viewport().get_texture().get_size())
	await shot("title")
	if "english" in args:
		await click("Язык")
		await delay()
		check(g.s.en,"English slot")
	await click("Новая игра")
	await delay(.55)
	check(g.mode=="walk","new game")
	if "movie" in args: RenderingServer.frame_post_draw.connect(record)
	if "eco" in args:
		await key(KEY_ESCAPE)
		await click("Настройки")
		await click("Графика")
		await click("Графика")
		await key(KEY_ESCAPE)
		check(g.map.budget_quality==0,"low setting")
	if "coast" in args: await courtyard()
	elif "housing" in args: await housing()
	elif "trip" in args: await road_trip()
	elif "regional" in args: await regional()
	elif "debug" in args: await developer()
	elif "perf" in args:
		last_frame=Time.get_ticks_usec()
		await layout()
		await visit("home")
		await interact("bed")
		await click("19∶")
		await visit("ida")
		await interact("ida")
		check(g.mode=="talk","school is open before 20")
		await delay(1.7)
		await key(KEY_ESCAPE)
		await save_reload()
		await visit("nika")
		await interact("bench")
		await click("20∶")
		await lobby()
		await interact("nika")
		check(g.mode=="talk","shop is open before 21")
		await delay(1.65)
		await key(KEY_ESCAPE)
		await visit("stall")
		await key(KEY_TAB)
		await delay(1)
		await key(KEY_ESCAPE)
		await visit("home")
		measure()
	elif "screens" in args: await screens()
	elif "route" in args or "drill" in args: await journey()
	else:
		last_frame=Time.get_ticks_usec()
		if "cafe" not in args: await layout()
		measure()
		if "cafe" in args or "survey" in args: await cafe()
	finish_recording()
	if not failed:
		for path in [g.slot,g.slot+".bak",g.slot+".new"]:
			if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	if not failed: print("PASS on foot ",Time.get_ticks_msec()-started," ms")
	get_tree().quit(int(failed))

func delay(t=.12):
	await get_tree().create_timer(t).timeout

func check(condition,reason):
	if not condition:
		print("FAIL ",reason," at ",g.p.position," ",g.mode)
		failed=true
		get_tree().quit(1)

var last_frame=0
var timings=[]
var previous=0
var captured=0
var peak=-100.0
var foot_peak=-100.0
# Only the game's output bus. No desktop, microphone or other applications.
var tape:AudioEffectRecord
var bus_slot=0
func finish_recording():
	if not tape: return
	RenderingServer.frame_post_draw.disconnect(record)
	tape.set_recording_active(false)
	var recording=tape.get_recording()
	AudioServer.remove_bus_effect(0,bus_slot)
	tape=null
	if recording:
		var result=recording.save_to_wav(dir.path_join("bus.wav"))
		print("RECORD ",captured," frames and ",recording.get_length()," seconds, WAV status ",result)

func record():
	var ms=Time.get_ticks_msec()
	if ms-started>207000:
		finish_recording()
		return
	if ms-previous<65: return
	if captured==0:
		tape=AudioEffectRecord.new()
		bus_slot=AudioServer.get_bus_effect_count(0)
		AudioServer.add_bus_effect(0,tape)
		tape.set_recording_active(true)
	previous=ms
	var image=get_viewport().get_texture().get_image()
	image.save_jpg(dir.path_join("motion-%09d.jpg"%ms),.86)
	captured+=1

func _process(_dt):
	if last_frame==0: return
	peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(0,0))
	foot_peak=maxf(foot_peak,AudioServer.get_bus_peak_volume_left_db(1,0))
	var t=Time.get_ticks_usec()
	if g.ui.talk.ticket.is_empty(): timings.append((t-last_frame)/1000.)
	last_frame=t

func measure():
	last_frame=0
	if timings.is_empty(): return
	timings.sort()
	print("AUDIO bus peak dB ",peak," SFX ",foot_peak)
	var total=timings.reduce(func(a,b): return a+b)
	print("MEASURE ",get_window().size," frames ",timings.size()," seconds ",total*.001," mean fps ",1000.*timings.size()/total," median ms ",timings[timings.size()/2]," p95 ",timings[int(.95*timings.size())]," p99 ",timings[int(.99*timings.size())]," worst ",timings.back())
	var file=FileAccess.open("/proc/self/status",FileAccess.READ)
	if file:
		for i in 60:
			var line=file.get_line()
			if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"): print("MEASURE ",line)

func shot(title):
	if "perf" in args: return
	if dir=="" or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var pic=get_viewport().get_texture().get_image()
	pic.save_png(dir.path_join(title+".png"))

func click(prefix):
	await delay(.2)
	for b in g.ui.root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with(prefix):
			var scroll=b.get_parent()
			while scroll and not scroll is ScrollContainer: scroll=scroll.get_parent()
			if scroll:
				scroll.ensure_control_visible(b)
				await get_tree().process_frame
			await press_at(b.get_global_rect().get_center())
			return
	check(false,"button "+prefix)

func press_at(point):
	var motion=InputEventMouseMotion.new()
	motion.position=point
	get_viewport().push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=point
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func push(code,down,unicode=0):
	if down: held[code]=true
	else: held.erase(code)
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.unicode=unicode
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(k):
	push(k,true)
	await get_tree().process_frame
	push(k,false)
	await delay(.09)

func turn(t:Vector3,smooth=false):
	var dir3=t-g.p.camera.global_position
	var yaw=atan2(-dir3.x,-dir3.z)
	var pitch=atan2(dir3.y,Vector2(dir3.x,dir3.z).length())
	var diff=Vector2(-angle_difference(g.p.body.rotation.y,yaw),pitch-g.p.head.rotation.x)
	if not g.p.INVERT_Y_AXIS: diff.y*=-1
	var ev=InputEventMouseMotion.new()
	ev.relative=(diff.limit_length(.135) if smooth else diff)/deg_to_rad(g.p.MOUSE_SENS)
	ev.screen_relative=ev.relative
	get_viewport().push_input(ev,true)
	return diff.length()

func face(t):
	for f in 30:
		if turn(t,true)<.005: break
		await get_tree().process_frame
	await delay(.14)

func walk(x,z):
	var target=Vector3(x,1.51,z)
	var start=Time.get_ticks_msec()
	var dist=Vector2(g.p.position.x-x,g.p.position.z-z).length()
	if dist<.35: return
	await face(target)
	push(KEY_W,true)
	var best=dist
	while true:
		await get_tree().physics_frame
		var now=Vector2(g.p.position.x-x,g.p.position.z-z).length()
		if now<.46 or (best<.67 and now>best+.08): break
		best=minf(best,now)
		if Time.get_ticks_msec()-start>dist*530+2700:
			await shot("blocked")
			check(false,"walk to "+str(target))
			return
		turn(target,true)
	push(KEY_W,false)
	await delay(.24)
	if "survey" in args:
		await shot("at_%d_%d"%[x,z])
	print("WALK ",g.p.position.snapped(Vector3.ONE*.1)," → ",x,",",z)

func via(points):
	for pt in points: await walk(pt[0],pt[1])

func layout():
	await shot("arrival")
	await key(KEY_M)
	await shot("chart")
	await key(KEY_ESCAPE)
	await walk(-27,-24)
	await shot("home")
	await walk(-27,-16)
	await face(Vector3(-12,2,-19))
	await shot("lane")
	await walk(-12,-16)
	await face(Vector3(-12,3,-23))
	await shot("schoolfront")
	await walk(-12,-23.7)
	await shot("school")
	if "slice" in args:
		await face(Vector3(-9,1,-29))
		await shot("desk")
		await face(Vector3(-12,1.35,-26))
		await key(KEY_E)
		await delay(.92)
		await shot("ida")
		return
	await via([[-12,-16],[0,-16],[12,-16],[12,-24],[12,-16],[28,-16],[28,-23],[28,-16],[21,-16],[21,-4],[26,-4],[21,-4],[21,5],[12,5],[12,-2],[12,6]])
	await face(Vector3(-7,1,6))
	await shot("south")
	await via([[6,6],[6,22],[16,23],[19,24],[16,24],[16,30]])
	await face(Vector3(-8,4,44))
	await shot("sea")
	await via([[16,23],[6,22],[6,6]])
	await via([[-6,6],[-6,19],[-12,19],[-12,13],[-12,19],[-15,21.15],[-21,21.15],[-27,19],[-27,12],[-27,19],[-35,19],[-35,4.95],[-23,4.95],[-23,-16],[-27,-16]])

# Street intersections and interior approach points, in metres.
const STREET={"home":[-27,-16],"ida":[-12,-16],"leni":[12,-16],"mila":[28,-16],
	"east":[21,-16],"tom":[21,-4],"bend":[21,6],"nika":[12,6],"bridge":[6,6],
	"west":[-6,6],"north":[-6,-16],"quay":[-6,19],"otto":[-12,19],
	"pia":[-27,19],"f1":[-15,21.15],"f2":[-21,21.15],"stall":[-6,21.65],
	"south":[6,22],"dock":[16,23],"ben":[19,24],"westend":[-35,19],"alley":[-35,4.95],"corner":[-23,4.95],"cross":[-23,-16]}
const LINES=[["home","cross","ida","north","leni","east","mila"],["east","tom","bend","nika","bridge","west","quay","stall"],
	["north","west"],["quay","otto","f1","f2","pia","westend","alley","corner","cross"],["bridge","south","dock","ben"]]
const ENTRANCE={"home":[-27,-24],"ida":[-12,-23.8],"leni":[12,-23.89],"mila":[28,-23.92],
	"tom":[26.75,-4],"nika":[12,-1.92],"otto":[-12,13.07],"pia":[-27,12.12]}
const CHAIR={"lessons":[-9.51,-27.03],"flour":[9.79,-24.43],"mix":[10.04,-27.38],"oven":[13.98,-27.42],
	"wood":[27.2,-6.81],"saw":[30.12,-6.84],"join":[30.01,-1.23],
	"stem_t":[25.37,-28.39],"stem_r":[25.45,-25.34],"bind":[30.03,-27.18],
	"coffee":[-24.93,9.25],"bench":[10.3,-2.62],"bed":[-28.03,-27.21],"store":[-24.96,-28.17]}
var place="home"
var inside=false
var side=""
var alternate=false
var drill=false
var event=[]
var turns=0
var tokens=0

func street(id):
	var search=[place]
	var via_node={place:""}
	while search:
		var here=search.pop_front()
		if here==id: break
		for line in LINES:
			var idx=line.find(here)
			if idx<0: continue
			for i in [idx-1,idx+1]:
				if i<0 or i>=line.size() or line[i] in via_node: continue
				via_node[line[i]]=here
				search.append(line[i])
	var order=[]
	var node=id
	while node!=place:
		order.push_front(STREET[node])
		node=via_node[node]
	await via(order)
	place=id

func lobby():
	if inside and side!="":
		var t=ENTRANCE[place]
		if side in ["saw","join"]: await walk(27.27,-6.36 if side=="saw" else -1.32)
		elif side in ["stem_t","stem_r"]: await walk(25.51,-24.6)
		elif side in ["bed","store"]: await walk(-28.09 if side=="bed" else -25.9,-25.5)
		elif side in ["mix","oven","lessons","bind"]: await walk(CHAIR[side][0],t[1])
		await walk(t[0],t[1])
		side=""

func visit(id):
	await lobby()
	if id!=place and inside:
		await walk(STREET[place][0],STREET[place][1])
		inside=false
	await street(id)
	if not inside and id in ENTRANCE:
		await walk(ENTRANCE[id][0],ENTRANCE[id][1])
		inside=true

func approach(id):
	if id==side: return
	await lobby()
	var t=CHAIR[id]
	if id in ["saw","join"]: await walk(27.27,-6.36 if id=="saw" else -1.32)
	elif id in ["bed","store"]: await via([[-28.09 if id=="bed" else -25.9,-25.5],[-28.09 if id=="bed" else -25.9,-27.1]])
	elif id in ["mix","oven","lessons","bind","stem_t"]: await walk(t[0],ENTRANCE[place][1])
	await walk(t[0],t[1])
	side=id

func interact(id,k=KEY_E):
	if id in CHAIR: await approach(id)
	var actor=id in g.map.actors
	var body=g.map.targets[id]
	var pt=body.global_position
	if actor:
		# Aim from the customer side. Wait for a busy worker to walk over,
		# never steer through a counter towards the back of the room.
		if id in ENTRANCE:
			for tick in 32:
				await face(body.global_position+Vector3.UP*.34)
				if g.aim()==id: break
		else:
			pt=body.global_position
			if pt.distance_to(g.p.camera.global_position)>2.65:
				var offset=g.p.position-pt
				offset.y=0
				var approach_point=pt+offset.normalized()*1.87
				await walk(approach_point.x,approach_point.z)
				side="resident"
			await face(body.global_position+Vector3.UP*.34)
	else:
		await face(pt)
	if g.aim()!=id:
		await shot("miss-"+id)
		print("DEBUG ",pt," ",g.p.camera.global_position," ",g.ray.get_collision_point()," ",g.p.head.rotation.x," ",g.ray.get_collider())
		check(false,"wanted "+id+" saw "+g.aim())
		return
	await shot("near-"+id)
	await key(k)
	await delay()

func typed(words):
	for letter in words:
		var value=letter.unicode_at(0)
		var code=letter.to_upper().unicode_at(0)
		push(code,true,value)
		push(code,false)
		if "movie" in args: await delay(.044)
	await delay(.1)

func say(act,words,next,can_confirm=true):
	var talk=g.ui.talk
	if g.s.en:
		words={"yes":"Yes.","offer":"I would like to help you.","ask_work":"Is there any work for me?","ask_who":"Who is it for?","decline":"I want to decline this job.","want_stand":"Can I rent a market stall?","name":"My name is Elin.","ask_time":"When should I come?","request":"Please give me a "+g.s.word(g.s.d.lamp)+"."}.get(act,words)
		if act=="set_time": words="I will come at "+words.get_slice(" ",3)+":00."
	for i in talk.menu.item_count:
		if talk.menu.get_item_metadata(talk.menu.selected)==act: break
		await click("›")
	check(talk.menu.get_item_metadata(talk.menu.selected)==act,"intent "+act)
	await typed(words)
	check(talk.composer.phrase.text==words,"full keyboard sentence")
	await shot("input-"+act)
	event=[]
	await key(KEY_ENTER)
	await shot("waiting")
	for i in 950:
		if event: break
		await delay(.1)
	if not event or not event[0]:
		print("SERVICE ",talk.status.text)
		await shot("service-error")
		check(false,"provider turn")
		return
	var record=event[0]
	var result=event[1]
	turns+=1
	tokens+=result.usage.total_tokens
	print("TURN ",turns," ",record.id," ",act," ",record.act," ",record.to," ",result.ms," ",result.usage.total_tokens," ",record.effects," used ",result.used)
	await delay(.4)
	await shot("answer-"+act)
	if record.to!=next and can_confirm and g.s.pending.get("kind")=="meaning":
		var proposal=g.s.pending.extra.act
		if proposal==act or (act=="yes" and proposal=="commit"):
			await say("yes","Ja.",next,false)
			return
	check(record.to==next,"expected "+next)

func order(id,refuse):
	await visit(id)
	await interact(id)
	check(g.mode=="talk","talk "+id)
	await shot("talk-"+id)
	if refuse:
		await say("ask_work","Gibt es Arbeit für mich?","brief")
		await say("decline","Den Auftrag möchte ich ablehnen.","start")
		await key(KEY_ESCAPE)
		await interact(id)
	await say("offer" if alternate else "ask_work","Ich würde dir gern helfen." if alternate else "Hast du Arbeit für mich?","brief")
	await say("ask_who","Für wen denn?" if alternate else "Für wen?","terms")
	await key(KEY_ESCAPE)
	await interact(id)
	await say("yes","Ja, gern." if not alternate else "Ja.","active")
	await key(KEY_ESCAPE)
	await save_reload()
	check(g.s.node(id)=="active","saved order")
	var work=g.s.d.people[id].order
	await craft(work.item,int(work.qty))
	await visit(work.to)
	await interact(work.to,KEY_R)
	await shot("delivery-"+id)
	if id=="mila" and g.s.amount("flour"):
		var coins=g.s.d.coins
		await click("1 × "+g.s.word("flour"))
		await shot("wrong-delivery")
		check(g.s.amount("flour")==1 and g.s.node(id)=="active" and coins==g.s.d.coins,"wrong item unchanged")
		await interact(work.to,KEY_R)
	await click(str(int(work.qty))+" × "+g.s.word(work.item,work.qty!=1))
	check(g.s.node(id)=="paid","pay "+id)
	await shot("delivered-"+id)

func save_reload():
	await key(KEY_ESCAPE)
	await shot("pause")
	await click("Сохранить")
	await delay(.17)
	await key(KEY_ESCAPE)
	var stamp=Time.get_ticks_usec()
	await click("Загрузить")
	print("RESUME click including 200ms driver poll ",(Time.get_ticks_usec()-stamp)*.001)
	await delay(.28)
	check(g.mode=="walk","reload")
	print("SAVE ",g.save_ms)

func craft(item,qty):
	print("CRAFT ",item," ",qty)
	match item:
		"bread","roll":
			await visit("leni")
			for i in range(qty-g.s.amount("flour")): await interact("flour")
			for i in qty: await interact("mix")
			await interact("oven")
			await click("Порций   "+str(qty))
			await click("180" if item=="bread" else "210")
			await click("Испечь   "+g.item_name(item))
			check(g.s.amount("dough")==qty,"correctable heat")
			await shot("oven-error")
			await click("210" if item=="bread" else "180")
			await click("Испечь   "+g.item_name(item))
		"stool","box":
			await visit("tom")
			for i in qty:
				await interact("wood")
				await interact("saw")
				await shot("saw")
				for tick in 10:
					var cut=g.ui.main.find_children("*","Button",true,false).filter(func(b): return b.text=="Сделать распил")[0]
					if not cut.disabled: break
					await key(KEY_RIGHT)
				await click("Сделать распил")
				await interact("join")
				await click(g.item_name("cut")+"  × 1     →     "+g.item_name(item))
		"rose","tulip":
			await visit("mila")
			var stem="stem_r" if item=="rose" else "stem_t"
			for i in qty: await interact(stem)
			for i in qty:
				await interact("bind")
				await click(g.item_name(stem))
	await delay(.21)
	check(g.s.amount(item)>=qty,"crafted "+item)
	await shot("hold-"+item)

func journey():
	alternate="alt" in args
	drill="drill" in args
	g.ui.talk.finished.connect(func(a,b): event=[a,b])
	await shot("start")
	await key(KEY_M)
	await shot("map")
	await key(KEY_ESCAPE)
	await visit("home")
	await interact("store")
	await shot("chest")
	await key(KEY_ESCAPE)
	await visit("ida")
	await interact("lessons")
	await shot("course")
	await click("01")
	await shot("question")
	await click("Jan")
	await shot("feedback")
	await click("Juri")
	check(g.s.d.lessons.get("0")==1,"course answer")
	await key(KEY_ESCAPE)
	await key(KEY_F1)
	await typed("bread" if g.s.en else "Brot")
	await shot("dictionary")
	await key(KEY_ESCAPE)
	if g.s.en:
		await lobby()
		await interact("ida")
		await say("personal","What do you like?","start")
		check(g.s.d.people.ida.friend==1,"learned Ida's preference")
		await key(KEY_ESCAPE)
		await craft("tulip",1)
		await visit("ida")
		await interact("ida",KEY_G)
		await click("Подарить")
		check(g.s.d.people.ida.friend==3 and not g.s.amount("tulip"),"favourite gift")
		await interact("ida")
		await say("invite","Would you like to spend some time together?","start")
		await key(KEY_ESCAPE)
		await interact("ida",KEY_G)
		await click("Читать у школы")
		await shot("memory")
		check(g.s.d.journal.has("ida"),"shared activity")
		await key(KEY_ESCAPE)
	await visit("leni")
	await interact("flour")
	check(g.s.amount("flour")==1,"early flour")
	if drill:
		await craft("bread",2)
		await craft("box",1)
		await craft("tulip",2)
		await save_reload()
		await visit("nika")
		await interact("bench")
		await click("20∶")
		await visit("otto")
		await interact("otto")
		await shot("evening")
		await key(KEY_ESCAPE)
		await visit("stall")
		await interact("stall")
		await shot("empty-stand")
		return
	if alternate:
		await order("mila",true)
		await order("leni",false)
	else:
		await order("leni",false)
		await order("tom",false)
	await key(KEY_TAB)
	await shot("journal")
	await click("Дела")
	await shot("contracts")
	check(g.s.d.badges.size()>=2 and g.goal().contains("Отто") and not g.goal().contains("урока"),"next goal after two deliveries")
	await key(KEY_ESCAPE)
	await visit("otto")
	await interact("otto")
	await say("want_stand","Kann ich einen Stand mieten?" if alternate else "Ich möchte einen Marktstand.","sign")
	await say("name","Mein Name ist Yara." if alternate else "Ich heiße Elin.","hour")
	await say("ask_time","Wann soll ich kommen?","date")
	var hour=int(g.s.d.hour)
	if not alternate: await say("set_time","Ich komme um %d Uhr."%(34-hour),"date")
	await say("set_time","Ich komme um %d Uhr."%hour,"confirm")
	await say("yes","Ja.","permit")
	await key(KEY_ESCAPE)
	await save_reload()
	await visit("nika")
	await interact("nika")
	var lamp=g.s.d.lamp
	var colour="rote" if lamp=="red_lantern" else "blaue"
	await say("request","Gib mir bitte eine "+colour+" Laterne.","issued")
	check(g.s.amount(lamp)==1,"correct lamp")
	await key(KEY_ESCAPE)
	await save_reload()
	var sample=g.s.window_goods()[0]
	await craft(sample,2)
	await visit("nika")
	await interact("bench")
	await click(str(hour)+"∶")
	await visit("stall")
	await interact("stall")
	await click(g.item_name(lamp))
	check(g.s.node("otto")=="stock","fitting")
	await shot("mounted")
	await interact("stall")
	await click("Выставить   "+g.item_name(sample))
	check(g.s.d.opened,"opening")
	await shot("celebration")
	await key(KEY_ESCAPE)
	await save_reload()
	check(g.s.d.opened and g.s.d.theme==sample,"continue after opening")
	await shot("market")
	await interact("stall")
	await shot("sales")
	var wallet=g.s.d.coins
	var price=7 if g.s.special()==sample else 4
	await click(g.item_name(sample))
	check(g.s.d.coins==wallet+price and not g.s.amount(sample),"post-opening sale")
	await shot("sold")
	await save_reload()
	check(g.s.d.coins==wallet+price and g.s.d.opened and not g.s.amount(sample),"sale persists")
	print("LEDGER ",turns," turns ",tokens," tokens")

func screens():
	await key(KEY_ESCAPE)
	await shot("pause-regular")
	await click("Настройки")
	await shot("options")
	var sliders=g.ui.main.find_children("*","HSlider",true,false)
	for i in 3:
		var b=sliders[i].get_global_rect()
		await press_at(b.position+b.size*Vector2(.94 if i==2 else .26,.5))
		await delay(.16)
	await shot("enlarged")
	print("OPTIONS ",g.p.MOUSE_SENS," ",AudioServer.get_bus_volume_db(0)," ",get_window().content_scale_size)
	await click("Назад")
	await shot("pause-large")
	await click("Другие действия")
	await shot("other")
	await click("Подключение")
	await shot("account")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await shot("empty-bag")
	await key(KEY_M)
	await shot("chart-large")
	await click("Побережье")
	await delay(.16)
	await shot("region-large")
	check(not g.ui.main.get_parent().get_v_scroll_bar().visible,"coast map fits")
	await key(KEY_TAB)
	await click("Разговоры")
	await shot("empty-history")
	await key(KEY_ESCAPE)
	await visit("ida")
	await interact("ida")
	await typed("Käse und Brot. ".repeat(17))
	await shot("long")
	await key(KEY_DOWN)
	await typed("Kä")
	await shot("picker")
	check(g.ui.talk.composer.prefix.text=="Kä","type after Down")
	await key(KEY_ESCAPE)
	check(g.mode=="talk" and not g.ui.talk.composer.picker.visible,"keep composer open")
	check(g.ui.talk.composer.phrase.text.ends_with("Kä"),"retain prefix")
	await key(KEY_F1)
	await typed("фонарь")
	await shot("lookup")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await interact("ida")
	check(g.ui.talk.composer.phrase.text.length()>250,"long draft")
	await key(KEY_F2)
	await shot("graph")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await visit("home")
	await interact("bed")
	await click("20∶")
	await shot("room-night")
	await visit("nika")
	await shot("street-night")
	await interact("nika")
	await delay(1.56)
	await shot("night-talk")
	await key(KEY_ESCAPE)
	await visit("stall")
	await shot("night-market")

func cafe():
	await visit("pia")
	await interact("coffee")
	await shot("prices")
	var cash=g.s.d.coins
	await click("Kuchen")
	check(g.s.d.coins==cash and g.s.d.people.pia.friend==0,"declined payment")
	await shot("declined-payment")
	await interact("coffee")
	await click("Kaffee")
	await delay(.54)
	check(g.s.d.coins==cash-1 and g.s.d.people.pia.friend==1,"coffee payment")
	await shot("paid-coffee")
	await delay(1.5)
	await save_reload()
	check(g.s.d.coins==cash-1 and g.s.d.people.pia.friend==1,"purchase persists")
func aim_use(id,point):
	await face(point)
	check(g.aim()==id,"expected "+id+" saw "+g.aim())
	await key(KEY_E)
	await delay(.38)

func housing():
	await shot("arrival")
	await visit("home")
	await shot("rooms")
	await face(Vector3(-24,.92,-24))
	await shot("living")
	await aim_use("home_mug",Vector3(-24.521,.561,-23.93))
	check(g.map.held=="home_mug","lift mug")
	await face(Vector3(-27.9,.15,-25.72))
	await key(KEY_Q)
	await shot("place")
	check(g.map.preview_ok,"safe placement "+str(g.map.targets.home_mug.position))
	await key(KEY_E)
	check(g.s.d.placed.has("home_mug"),"place mug")
	await aim_use("home_light",Vector3(-26.04,1.38,-22.23))
	check(not g.map.lamps_on.home.visible,"turn off light")
	await face(Vector3(-29.19,1.2,-23.6))
	await shot("bath-closed")
	await aim_use("home_bath",Vector3(-29.19,1.2,-23.6))
	check(g.s.d.doors.get("home_bath",false),"open bathroom")
	await face(Vector3(-30.74,1.25,-24.12))
	await shot("bath")
	await save_reload()
	check(g.s.d.placed.has("home_mug") and not g.map.lamps_on.home.visible and g.s.d.doors.home_bath,"house restored")
	await interact("bed")
	await shot("bed")
	await key(KEY_ESCAPE)
	await lobby()
	await interact("store")
	await shot("storage")
	await key(KEY_ESCAPE)
	await walk(-25.54,-27.12)
	await face(Vector3(-24,.405,-28))
	await shot("kitchen-before-angle")
	await face(Vector3(-24.18,1.12,-29.67))
	await shot("kitchen")
	await walk(-24.96,-28.17)
	await aim_use("home_cook",Vector3(-24.48,.899,-29.39))
	check(g.mode=="use","reach worktop")
	await key(KEY_ESCAPE)
	await face(Vector3(-23.38,1.14,-26.887))
	check(g.aim()!="home_shelf","no access through fridge side")
	await walk(-23.92,-28.34)
	await face(Vector3(-23.32,1.147,-27.366))
	check(g.aim()=="home_fridge","door blocks shelf")
	await shot("pantry")
	await aim_use("home_fridge",Vector3(-23.24,1.345,-27.366))
	check(g.s.d.doors.get("home_fridge",false),"open fridge")
	await face(Vector3(-23.27,1.011,-27.14))
	await shot("fridge")
	await aim_use("home_shelf",Vector3(-23.26,1.22,-26.963))
	check(g.mode=="use","reach refrigerator shelf")
	await shot("breakfast")
	await key(KEY_ESCAPE)
	await aim_use("home_fridge",Vector3(-22.81,1.352,-27.923))
	check(not g.s.d.doors.get("home_fridge",true),"close fridge")
	await walk(-24.96,-28.17)
	await lobby()
	await walk(-27,-17.8)
	await face(Vector3(-27,1.94,-23.))
	await shot("front")
	await walk(-27,-19.46)
	await aim_use("home_entry",Vector3(-27.58,1.04,-21.22))
	check(not g.s.d.doors.get("home_entry",true),"close front door")
	await shot("closed")

func road_trip():
	await walk(-27,-16)
	await walk(-42,-16)
	await face(Vector3(-45,.94,-14.45))
	await shot("car")
	await walk(-42.45,-16)
	await aim_use("car",Vector3(-45,.94,-14.45))
	check(g.mode=="ride" and g.ui.dial.visible,"enter car")
	check(g.ride.motor.stems[0].playing and g.ride.motor.stems[5].playing,"starter and idle")
	await shot("ride")
	await key(KEY_L)
	check(g.ride.wagon.headlights,"lights")
	await shot("lamps")
	last_frame=Time.get_ticks_usec()
	push(KEY_W,true)
	await delay(1.97)
	await key(KEY_V)
	await shot("driver")
	await key(KEY_V)
	if "highway" in args:
		await highway()
		return
	push(KEY_D,true)
	await delay(.28)
	push(KEY_D,false)
	await delay(.57)
	push(KEY_W,false)
	push(KEY_SPACE,true)
	await delay(1.94)
	push(KEY_SPACE,false)
	measure()
	print("DRIVE ",g.ride.car.position)
	check(g.ride.car.position.x< -64,"car movement")
	await key(KEY_E)
	check(g.mode=="walk","park")
	await save_reload()
	check(g.ride.car.position.x< -64 and g.p.position.x< -62,"vehicle restore")

# Follow the lane by observing the car and sending steering keys. No position
# or velocity is assigned by this test, including while braking or reversing.
func highway():
	var stamp=Time.get_ticks_msec()
	var car=g.ride.car
	var west=false
	var peak_error=0.
	var fastest=0.
	var views=[-141,-341,-586,-715,-781,-895,-1084,-1260,-1390,-1560]
	while car.position.x> -1656.:
		if g.ride.speed>fastest:
			fastest=g.ride.speed
			if fastest>=30.:
				check(g.ride.motor.gear==5 and g.ui.dial.velocity==108,"fifth gear and speed readout")
		await get_tree().physics_frame
		var point=car.position.x-8.5
		# Pull away from the gate onto the right-hand lane.
		var lane=lerpf(1.62,-1.62,smoothstep(68.,100.,-point))
		var goal=Vector3(point,.04,g.Valley.road(point)+lane)
		var heading=atan2(car.position.x-goal.x,car.position.z-goal.z)
		var change=angle_difference(car.rotation.y,heading)-g.ride.steering*.43
		for k in [KEY_A,KEY_D]:
			var steer=change>.008 if k==KEY_A else change<-.008
			if held.has(k)!=steer: push(k,steer)
		var deviation=absf(car.position.z-g.Valley.road(car.position.x)-lane)
		peak_error=maxf(peak_error,deviation)
		if views and car.position.x<views.front():
			var mark=views.pop_front()
			print("MARK ",mark," error ",peak_error)
			await shot("km"+str(mark))
		if car.position.x< -1139 and not west:
			west=true
			await shot("west-by-road")
		if Time.get_ticks_msec()-stamp>143000:
			await shot("road-fail")
			check(false,"road "+str(car.position))
			return
	for k in [KEY_W,KEY_A,KEY_D]: push(k,false)
	push(KEY_SPACE,true)
	await delay(2.42)
	push(KEY_SPACE,false)
	measure()
	print("HIGHWAY ",car.position," max lateral error ",peak_error," peak km/h ",fastest*3.6)
	check(is_equal_approx(fastest,30.) and is_zero_approx(g.ride.speed),"top speed and brakes")
	check(west and absf(car.position.x+1690.)<9 and peak_error<2.32,"stay on the highway")
	await shot("road-end")
	push(KEY_S,true)
	await delay(.72)
	push(KEY_S,false)
	push(KEY_SPACE,true)
	await delay(.47)
	push(KEY_SPACE,false)
	await key(KEY_E)
	check(g.mode=="walk" and g.p.position.x< -1670,"leave car in Weiden")
	check(not g.ui.dial.visible,"parked instruments")
	for stem in g.ride.motor.stems: check(not stem.playing,"engine stopped")
	await save_reload()
	check(g.ride.car.position.x< -1670 and g.p.position.x< -1670,"resume in Weiden")

func regional():
	await walk(-27,-16)
	await walk(-42,-16.72)
	await walk(-51,-16.86)
	await walk(-54,-12.1)
	await face(Vector3(-54,1.48,-10))
	await shot("stop")
	await interact("bus0")
	await shot("timetable")
	await click("Westbrück")
	await delay(1.)
	check(g.mode=="ride","bus")
	await shot("bus")
	last_frame=Time.get_ticks_usec()
	await delay(5.)
	await shot("hills")
	await delay(7.5)
	await key(KEY_E)
	measure()
	check(g.mode=="walk" and absf(g.p.position.x+1160)<1.,"arrival at studio")
	await shot("west")
	await key(KEY_M)
	await shot("region")
	await key(KEY_ESCAPE)
	await walk(-1160,-24.11)
	await aim_use("studio_entry",Vector3(-1160,1.23,-26))
	check(g.s.d.doors.get("studio_entry",false),"studio door")
	await walk(-1160,-27.13)
	await face(Vector3(-1160,1.31,-29.1))
	await shot("studio")
	await interact("finn",KEY_G)
	await shot("friends")
	await key(KEY_ESCAPE)
	await walk(-1160,-12)
	await walk(-1156.1,-13.14)
	await face(Vector3(-1160,5.1,1.))
	await shot("tower")
	await walk(-1160,-12.1)
	await interact("bus1")
	await click("Weiden")
	await delay(1.5)
	await key(KEY_E)
	check(g.mode=="walk" and absf(g.p.position.x+1690)<1.,"village")
	await walk(-1685.62,-13.16)
	await face(Vector3(-1690,4.,1.))
	await shot("mill")
	await face(Vector3(-1690,2.,-30))
	await shot("farm")
	await via([[-1690,-21],[-1695.64,-21],[-1695.64,-35.41],[-1691.53,-35.41]])
	await face(Vector3(-1690,1.75,-42))
	await shot("orchard")
	await interact("harvest")
	check(g.s.d.get("apples",0)==3,"apples")
	await save_reload()

func developer():
	var before=g.p.position
	await key(KEY_F8)
	check(g.life.debug,"enter dev mode")
	await shot("debug")
	await key(KEY_F8)
	check(g.mode=="walk" and g.life.debug,"close test panel")
	await key(KEY_F8)
	await click("Noclip")
	check(g.mode=="flight" and g.flight.current,"flight entered in copy")
	push(KEY_W,true)
	await delay(1.43)
	push(KEY_W,false)
	check(g.flight.position.z< -24. and g.p.position.distance_to(before)<.22,"pass through closed door")
	await shot("through-door")
	push(KEY_E,true)
	await delay(2.37)
	push(KEY_E,false)
	check(g.flight.position.y>7.5,"ascend through roof")
	var pitch=InputEventMouseMotion.new()
	pitch.relative=Vector2(0,1.27)/deg_to_rad(g.p.MOUSE_SENS)
	pitch.screen_relative=pitch.relative
	get_viewport().push_input(pitch,true)
	await delay(.12)
	check(g.flight.rotation.x<-.92,"free look")
	await shot("roof")
	var inland=InputEventMouseMotion.new()
	inland.relative=Vector2(2.42,-.8)/deg_to_rad(g.p.MOUSE_SENS)
	inland.screen_relative=inland.relative
	get_viewport().push_input(inland,true)
	await delay(.25)
	await shot("above-town")
	var wheel=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	get_viewport().push_input(wheel,true)
	await delay(.12)
	check(g.flight.gain>1.3,"wheel speed")
	wheel=wheel.duplicate()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	get_viewport().push_input(wheel,true)
	await delay(.12)
	check(is_equal_approx(g.flight.gain,1.),"wheel reset")
	push(KEY_Q,true)
	await delay(1.82)
	push(KEY_Q,false)
	check(g.flight.position.y<8.,"descend")
	await key(KEY_ESCAPE)
	check(g.mode=="walk" and g.p.position.distance_to(before)<.22,"flight cancel")
	await key(KEY_F9)
	push(KEY_D,true)
	await delay(.53)
	push(KEY_D,false)
	await key(KEY_F9)
	check(g.mode=="walk" and g.p.position.x>before.x+2.7,"safe landing")
	var prior=g.p.position
	await key(KEY_F9)
	push(KEY_SHIFT,true)
	push(KEY_W,true)
	await delay(.86)
	push(KEY_W,false)
	push(KEY_SHIFT,false)
	await key(KEY_F9)
	check(g.p.position.distance_to(prior)<.35,"unsafe landing refused")
	await key(KEY_F8)
	await click("Предметы")
	await key(KEY_F8)
	await click("16∶00")
	await key(KEY_F8)
	await click("Eve")
	await delay()
	await shot("evening")
	check(g.p.position.x< -1600 and g.s.d.coins==102 and g.s.d.minute==960,"test world")
	await key(KEY_F8)
	await click("Завершить тест")
	check(not g.life.debug and g.s.d.coins==2 and g.p.position.distance_to(before)<.25 and g.s.inventory().is_empty(),"restore original state")
	await key(KEY_F9)
	check(g.mode=="walk","flight disabled outside test")
	if "english" not in args: return
	await visit("ida")
	await interact("lessons")
	await click("01")
	await shot("english-lesson")
	await key(KEY_ESCAPE)
	await lobby()
	await interact("ida")
	await shot("english-chat")
	check(g.ui.talk.composer.phrase.placeholder_text.contains("английски"),"English composer")
	if "live" in args:
		g.ui.talk.finished.connect(func(a,b): event=[a,b])
		await say("personal","What do you like?","start")
		check(g.s.d.people.ida.friend==1,"one friendly question")
	await key(KEY_ESCAPE)
	await save_reload()
	check(g.s.en,"English save")

func courtyard():
	await shot("home")
	await walk(-27,-15)
	await walk(-28.45,-13.21)
	await face(Vector3(-31,.69,-12))
	await shot("bench")
	await walk(-31,-13.29)
	await interact("seat_-31")
	check(g.mode=="use","street bench faces street")
	await key(KEY_ESCAPE)
	await face(Vector3(-43,1.3,-16))
	await shot("gate")
	await key(KEY_ESCAPE)
	await shot("pause-port")
	await key(KEY_ESCAPE)
	await walk(-28,-16)
	await walk(-42,-16)
	await face(Vector3(-45,.94,-14.45))
	await shot("car")
	await walk(-47.9,-16.9)
	await face(Vector3(-45,.918,-14.45))
	await shot("front")
	await walk(-51,-16.86)
	await walk(-54,-12.1)
	await interact("bus0")
	await click("Weiden")
	await delay(1.5)
	await key(KEY_E)
	await face(Vector3(-1690,1.7,-30))
	await shot("village")
	await key(KEY_ESCAPE)
	await shot("pause-village")
	await key(KEY_ESCAPE)
	await key(KEY_M)
	await shot("roadmap")
	await key(KEY_ESCAPE)
