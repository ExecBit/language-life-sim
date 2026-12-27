extends Node3D
## Direct fixtures for regression checks. Input-only coverage lives in foot.gd.
var g=preload("../town.tscn").instantiate()
var args=OS.get_cmdline_user_args()
var dir="res://implementations/town_sandbox/.local/review/legacy-fixtures/"
var failed=false

func _ready():
	g.slot="user://lindenkai_test.save"
	add_child(g)
	run.call_deferred()

func pause(t=.18):
	await get_tree().create_timer(t).timeout

func shot(name):
	if DisplayServer.get_name()=="headless": return
	await pause(.35)
	get_viewport().get_texture().get_image().save_png(dir+name+".png")

func check(x,msg):
	print("CHECK " if x else "FAIL ",msg)
	if not x:
		failed=true
		get_tree().quit(1)

func key(k,letter=0):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.unicode=letter
	e.pressed=true
	Input.parse_input_event(e)
	await get_tree().process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await pause(.09)

func point(id,delta=Vector3(0,0,2.1)):
	var t=g.map.targets[id].global_position
	g.p.position=Vector3(t.x,.82,t.z)+delta
	g.p.velocity=Vector3.ZERO
	g.p.body.rotation.y=atan2(delta.x,delta.z)
	g.p.head.rotation.x=atan2(t.y-1.54,delta.length())
	await pause(.28)
	check(g.aim()==id,"aim "+id+" got "+str(g.aim())+" "+str(g.p.camera.global_position))

func run():
	if "valley" in args:
		await valley()
		return
	if "lifecycle" in args:
		await lifecycle()
		return
	if "places" in args:
		await pause(2)
		g.new_game(1)
		await pause(.7)
		for id in ["mila","stem_t","bind","otto","ben","nika"]:
			await go(id)
			print("TEST ",id," ",g.mode," ",g.ui.talk.cloud.problem)
			if g.mode!="walk": await key(KEY_ESCAPE)
		get_tree().quit(int(failed))
		return
	if "live" in args:
		await play(int(args[-1]))
		return
	await pause(1)
	await shot("menu")
	g.new_game(0)
	await pause(1)
	await shot("walk")
	await point("leni")
	await shot("near")
	await key(KEY_E)
	check(g.mode=="talk","E "+g.mode)
	await shot("talk")
	await key(KEY_F1)
	check(g.ui.help_panel.visible,"F1")
	await shot("dict")
	await key(KEY_ESCAPE)
	await key(KEY_F2)
	check(g.ui.help_panel.visible,"F2")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(g.mode=="walk","return")
	await point("flour")
	await key(KEY_E)
	check(g.s.amount("flour")==1,"flour")
	await point("mix",Vector3(.4,0,1.9))
	await key(KEY_E)
	check(g.s.amount("dough")==1,"dough")
	check(g.save(),"save %.2f ms"%g.save_ms)
	g.load_game(g.slot)
	check(g.s.amount("dough")==1,"restore")
	if not failed: print("PASS smoke")
	get_tree().quit(int(failed))

func click(prefix):
	for b in g.ui.main.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with(prefix):
			b.pressed.emit()
			await pause(.06)
			return
	check(false,"button "+prefix)

func go(id,k=KEY_E):
	var delta=Vector3(0,0,1.94)
	if id in ["saw","join","wood","tom"]: delta=Vector3(-1.85,0,0)
	if id in ["stem_t","stem_r","bind","mila"]: delta=Vector3(1.9,0,0)
	if id in ["ben","stall"]: delta=Vector3(0,0,-1.95)
	if id=="saw": delta.z=.62
	if id=="wood": delta=Vector3(0,0,1.85)
	if id=="flour": delta=Vector3(1.75,0,0)
	if id=="lessons": delta=Vector3(-1.32,0,1.1)
	if id=="bind": delta=Vector3(-1.84,0,.26)
	await point(id,delta)
	await key(k)

func say(act,phrase,expected):
	var t=g.ui.talk
	check(g.mode=="talk" and t.cloud.available,"speaking "+act+" mode="+g.mode+" "+t.cloud.problem)
	for i in t.menu.item_count:
		if t.menu.get_item_metadata(i)==act: t.menu.select(i)
	t.composer.phrase.grab_focus()
	t.composer.phrase.text=phrase
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	var response=await t.finished
	var record=response[0]
	print("LIVE ",phrase," ",response[1]," ",t.speech.text)
	check(not record.is_empty() and g.s.node(t.npc)==expected,"node "+expected+" got "+g.s.node(t.npc))
	await pause(.17)

func job(id,n):
	await go(id)
	if n==1 and id=="mila":
		await say("ask_work","Gibt es hier Arbeit für mich?","brief")
		await say("decline","Den Auftrag möchte ich ablehnen.","start")
	if n==0:
		await say("ask_work","Hast du Arbeit für mich?","brief")
	else:
		await say("offer","Ich würde dir gern helfen.","brief")
	await say("ask_who","Für wen denn?" if n else "Für wen?","terms")
	await shot("terms")
	await key(KEY_ESCAPE)
	await go(id)
	await say("yes","Ja, gern.","active")
	await key(KEY_ESCAPE)
	await produce(id)

func produce(id):
	var o=g.s.d.people[id].order
	check(g.save(),"contract save %.2f ms"%g.save_ms)
	g.load_game(g.slot)
	check(g.s.node(id)=="active","reload contract")
	for i in int(o.qty):
		match id:
			"leni":
				if not g.s.amount("flour"): await go("flour")
				await go("mix")
				await go("oven")
				await click("210" if o.item=="bread" else "180")
				await click("Испечь   "+g.item_name(o.item))
			"tom":
				await go("wood")
				await go("saw")
				await click_recipe("saw","cut")
				await go("join")
				await click_recipe("join",o.item)
			"mila":
				await go("stem_t" if o.item=="tulip" else "stem_r")
				await go("bind")
				await click_recipe("bind",o.item)
		check(g.s.amount(o.item)==i+1,"made "+o.item)
	await go(o.to,KEY_R)
	await shot("delivery")
	await click(str(int(o.qty))+" × "+g.Book.GOODS[o.item][0 if o.qty==1 else 1])
	check(g.s.node(id)=="paid","paid "+id)

func click_recipe(station,item):
	var recipes=g.Work.RECIPES[station]
	for i in recipes.size():
		if recipes[i][1]==item:
			var buttons=g.ui.main.find_children("*","Button",true,false).filter(func(b): return b.get_parent()!=g.ui.heading)
			if station=="saw":
				var blade=g.ui.main.find_children("*","HSlider",true,false)[0]
				for tick in 11:
					blade.value=tick
					if not buttons[i].disabled: break
				check(not buttons[i].disabled,"blade aligned")
			buttons[i].pressed.emit()
			await pause(.07)
			return
	check(false,item)

func play(n):
	await pause(2)
	if not g.ui.talk.cloud.available: await g.ui.talk.cloud.refresh()
	g.new_game(n)
	await pause(.55)
	if "continue" in args:
		g.load_game(g.slot)
		check(g.s.node("leni")=="active" and g.s.d.seed==n,"resume active")
		await produce("leni")
	elif n==0:
		await go("lessons")
		await click("01")
		await shot("lesson")
		await click("Juri")
		check(g.s.d.lessons.get("0")==1,"lesson")
		await key(KEY_ESCAPE)
		await go("flour")
		check(g.s.amount("flour")==1,"found first")
		await job("leni",n)
		await job("tom",n)
	else:
		await job("mila",n)
		await job("leni",n)
	check(g.s.d.badges.size()==2,"two trades")
	await go("otto")
	await say("want_stand","Ich möchte einen Marktstand." if not n else "Kann ich einen Stand mieten?","sign")
	await say("name","Ich heiße Elin." if not n else "Mein Name ist Yara.","hour")
	await say("ask_time","Wann soll ich kommen?","date")
	if not n: await say("set_time","Ich komme um 18 Uhr.","date")
	await say("set_time","Ich komme um %d Uhr."%g.s.d.hour,"confirm")
	await say("yes","Ja.","permit")
	await key(KEY_ESCAPE)
	await go("nika")
	if n and "continue" in args:
		await say("request","Ich habe eine blaue Laterne.","start")
		await say("request","Gib mir zwei rote Laternen.","start")
		check(not g.s.amount("blue_lantern") and not g.s.amount("red_lantern"),"presence and amount")
	await say("request","Gib mir bitte eine rote Laterne." if not n else "Könnte ich eine blaue Laterne bekommen?","issued")
	check(g.s.amount(g.s.d.lamp)==1,"lamp")
	await key(KEY_ESCAPE)
	await go("bed")
	await click(str(g.s.d.hour)+"∶")
	await go("stall")
	await click(g.item_name(g.s.d.lamp))
	check(g.s.node("otto")=="stock","fitting")
	var sample=g.s.window_goods()[0]
	if sample in ["bread","roll"]:
		await go("flour")
		await go("mix")
		await go("oven")
		await click("210" if sample=="bread" else "180")
		await click("Испечь   "+g.item_name(sample))
	else:
		await go("stem_r" if sample=="rose" else "stem_t")
		await go("bind")
		await click_recipe("bind",sample)
	await go("stall")
	await click("Выставить   "+g.item_name(sample))
	check(g.s.d.opened,"opened")
	await shot("open")
	await key(KEY_ESCAPE)
	check(g.save(),"final save %.2f ms"%g.save_ms)
	g.load_game(g.slot)
	check(g.s.d.opened and g.mode=="walk","sandbox")
	await shot("won")
	if not failed: print("PASS route ",n)
	get_tree().quit(int(failed))

func lifecycle():
	g.new_game(0)
	await pause(.7)
	await key(KEY_M)
	await shot("map")
	await key(KEY_ESCAPE)
	await go("mila")
	var t=g.ui.talk
	check(t.composer.phrase.text=="","opener suppressed")
	await key(KEY_DOWN)
	check(t.composer.prefix.has_focus(),"picker focus")
	for ch in "Arb": await key(ch.to_upper().unicode_at(0),ch.unicode_at(0))
	check(t.composer.prefix.text=="Arb","type after opening word picker")
	await key(KEY_SPACE)
	check(t.composer.phrase.text=="Arbeit","autocomplete")
	await key(KEY_ESCAPE)
	check(g.mode=="talk" and not t.composer.picker.visible,"close picker in place")
	await shot("mila")
	t.composer.phrase.text="a".repeat(279)
	await key(KEY_DOWN)
	for ch in "nein": await key(ch.to_upper().unicode_at(0),ch.unicode_at(0))
	var before=t.serial
	await key(KEY_ENTER)
	check(t.serial==before and t.composer.phrase.text.length()==279 and t.composer.prefix.text=="nein" and t.composer.picker.visible,"overflow preserves both fields without a request")
	t.composer.phrase.text="Ich sage"
	await key(KEY_ESCAPE)
	check(t.composer.phrase.text=="Ich sage nein","unconfirmed word stays literal")
	t.composer.phrase.text="Test"
	var old_time=g.s.d.minute
	await key(KEY_F1)
	await shot("words")
	var field=g.ui.overlay.find_children("*","LineEdit",true,false)[0]
	check(g.ui.overlay.find_children("*","Label",true,false).size()>200,"full glossary")
	for q in ["вежливая","фонарь","Laternen"]:
		field.text=q
		field.text_changed.emit(q)
		check(g.ui.overlay.find_children("*","Label",true,false).size()>1,"lookup "+q)
	await shot("lookup")
	check(g.s.d.minute==old_time,"clock paused")
	await key(KEY_ESCAPE)
	t.cloud.file="user://missing_town_session"
	t.cloud.available=true
	t.composer.send()
	check(t.composer.phrase.text=="Test" and t.status.text.contains("Не применено"),"transport failure keeps draft")
	await shot("transport-error")
	var fixture={"id":"old","revision":g.s.revision,"text":"Test","choice":"ask_work"}
	var response={"meaning":{"act":"ask_work","actor":"player","status":"clear","negated":false,"missing":[],"modality":"question"}}
	t.ticket=fixture
	t.abort()
	await shot("cancelled")
	t.receive("old",response)
	check(g.s.d.history.is_empty(),"cancel stale")
	t.ticket=fixture
	await key(KEY_ESCAPE)
	await go("tom")
	t.receive("old",response)
	check(g.s.d.history.is_empty() and g.s.d.draft.mila=="Test","switch stale")
	await shot("tom")
	t.ticket=fixture
	g.s.advance(1)
	t.receive("old",response)
	check(g.s.d.history.is_empty(),"revision stale")
	await key(KEY_ESCAPE)
	await go("otto")
	await shot("otto")
	await key(KEY_ESCAPE)
	await go("flour")
	await shot("tray")
	await go("wood")
	await go("saw")
	await shot("saw")
	await click_recipe("saw","cut")
	check(g.s.amount("cut")==1,"sawn")
	g.save()
	await go("leni")
	t.ticket=fixture
	await key(KEY_ESCAPE)
	g.load_game(g.slot)
	t.receive("old",response)
	check(g.s.d.history.is_empty() and g.s.amount("flour")==1,"load stale")
	await go("leni")
	t.ticket=fixture
	await key(KEY_ESCAPE)
	g.new_game(1)
	t.receive("old",response)
	check(g.s.d.history.is_empty() and g.s.amount("flour")==0,"new stale")
	check(g.goal().contains("Kurs"),"initial suggestion")
	g.s.d.badges.append("leni")
	check(g.goal().contains("ещё одного"),"one recommendation")
	g.s.d.badges.append("mila")
	check(g.goal().contains("аренду"),"two recommendations, insufficient rent")
	g.s.d.coins=12
	check(g.goal().contains("Отто") and not g.goal().contains("Kurs"),"ready to rent")
	g.s.d.people.otto.node="date"
	check(g.goal().contains("Продолжите"),"negotiation in progress")
	# Stop the audio mix and let the scene detach before the headless driver exits.
	g.queue_free()
	await get_tree().process_frame
	await pause(.2)
	if not failed: print("PASS lifecycle")
	get_tree().quit(int(failed))
func valley():
	g.slot="user://valley-fixture-"+str(OS.get_process_id())+".save"
	g.new_game(0)
	await pause(.38)
	# Exercise both angles with real collision queries for every jamb.
	for key_name in g.map.doors:
		check(g.map.swing(key_name,g.s)=="",key_name+" swing")
	await pause(.48)
	for key_name in g.map.doors:
		check(g.map.swing(key_name,g.s)=="",key_name+" reverse")
	await pause(.48)
	g.s.change({},{"bread":1,"rose":1})
	g.life.action("harvest")
	g.life.action("harvest")
	check(g.s.d.apples==3,"harvest once per day")
	check(g.map.provisions.all(func(prop): return prop[0].visible),"ingredients visible on shelf")
	g.life.cook()
	check(g.s.d.apples==2 and g.s.amount("bread")==0 and g.s.d.coins==7,"meal ingredients")
	check(not g.map.provisions[2][0].visible and not g.map.provisions[3][0].visible,"shelf follows cooking")
	g.life.action("print")
	check(g.s.amount("rose")==0 and g.s.d.coins==11,"printing")
	var state=g.s
	state.d.people.ida.friend=2
	state.social_talk("ida","invite",[])
	g.life.spend("ida")
	check(state.d.social.ida.letter==2 and not g.map.flag.visible,"no mail before morning")
	g.walk()
	g.wait_until(7)
	check(g.map.flag.visible,"flag after morning")
	g.life.action("mail")
	check(state.d.social.ida.read and not g.map.flag.visible,"mark read")
	g.walk()
	check(g.save(),"save regional inventory")
	g.life.developer()
	g.life.stock()
	g.life.hour(16)
	g.life.jump(Vector3(-1160,.83,-16))
	g.map.swing("studio_entry",g.s)
	g.life.leave()
	await pause(.48)
	check(not g.life.debug and g.s==state and not g.s.inventory() and g.s.d.coins==11,"tools isolated")
	check(is_equal_approx(g.map.targets.studio_entry.rotation.y,0.),"no stale door tween")
	g.load_game(g.slot)
	check(g.s.d.apples==2 and g.s.d.social.ida.read and g.s.d.people.ida.friend==3,"restore mail, meal and friendship")
	g.s.d.minute=959
	g.sync()
	var start=g.map.actors.eve.position
	g.s.advance(1)
	g.sync()
	check(start.distance_to(g.map.actors.eve.position)>4. and not g.s.is_open("eve"),"Eve leaves for the orchard")
	g.s.d.minute=1019
	g.sync()
	var origin=g.map.actors.leni.position
	var eye=origin+Vector3.BACK*3.1+Vector3.UP*.78
	g.p.position=eye
	g.map.focus(eye)
	g.s.advance(1)
	g.sync()
	check(g.map.actors.leni.position.distance_to(origin)<.02,"visible shift departure starts in bakery")
	for tick in 230: g.map.focus(eye,1./60)
	check(g.map.actors.leni.position.distance_to(origin)>.65,"walk around counter")
	for path in [g.slot,g.slot+".bak",g.slot+".new"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	g.queue_free()
	await get_tree().process_frame
	await pause(.2)
	if not failed: print("PASS valley")
	get_tree().quit(int(failed))
