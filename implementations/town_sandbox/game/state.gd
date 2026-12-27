extends RefCounted
const Book = preload("../data/town.gd")
const English=preload("../data/english.gd")
const Valley=preload("../data/valley.gd")
var en=false
var d := {}
func line(key:String) -> String:
	return English.REPLIES.get(key,key) if en else key

func word(key:String,plural=false) -> String:
	return (English.GOODS if en else Book.GOODS)[key][1 if plural else 0]

func greeting(id,tip=false) -> String:
	if en: return English.PEOPLE[id][2 if tip else 1]
	return Book.PEOPLE[id][6 if tip else 5]

func quantity(o:Dictionary) -> String:
	return English.NUMBERS[int(o.qty)]+" "+word(o.item,o.qty>1) if en else Book.phrase(o)

var bag: CogitoInventory
var icon: Texture2D
var pending := {}
var revision := 0


func _init(inventory: CogitoInventory = null, variation:int = 0,english=false):
	en=english
	bag = inventory if inventory else CogitoInventory.new()
	bag.inventory_slots.resize(18)
	var pixel := Image.create(16,16,false,Image.FORMAT_RGBA8)
	pixel.fill(Color("d99c44"))
	icon = ImageTexture.create_from_image(pixel)
	d = {"version":2,"day":1,"minute":540,"coins":2,"name":"","people":{},"badges":[],
		"storage":{},"history":[],"notes":[],"lessons":{},"decor":false,"wins":0,"seed":variation,
		"hour":16 if variation%2==0 else 18,"lamp":"red_lantern" if variation%2==0 else "blue_lantern",
		"theme":"","fair":0,"fair_day":0,"opened":false,"options":{},"deliveries":{},"draft":{},"position":[],"caught":0}
	d.merge(extra_defaults())
	for id in Book.PEOPLE:
		d.people[id]={"node":"start","last":greeting(id),"met":false,"count":0,"order":{},"friend":0}

func extra_defaults():
	return {"coast":1,"language":"en" if en else "de","placed":{},"doors":{},"lights":{},"car":[],"journal":{},"social":{},"cooked":0,"harvest":0,"exhibits":0,"apples":0}

func clear_question():
	pending = {}

func inventory() -> Dictionary:
	var result := {}
	for slot in bag.inventory_slots:
		if slot: result[slot.inventory_item.name] = slot.quantity
	return result

func amount(item:String) -> int:
	return int(inventory().get(item,0))

func can_change(cost:Dictionary, adds:Dictionary) -> bool:
	var counts := inventory()
	for key in cost:
		if int(counts.get(key,0)) < cost[key]: return false
		counts[key] -= cost[key]
		if counts[key]==0: counts.erase(key)
	for key in adds:
		counts[key] = int(counts.get(key,0)) + int(adds[key])
		if counts[key]>99 or not Book.GOODS.has(key): return false
	return counts.size()<=bag.inventory_slots.size()

func change(cost:Dictionary, adds:Dictionary) -> bool:
	if not can_change(cost,adds): return false
	for i in bag.inventory_slots.size():
		var slot = bag.inventory_slots[i]
		if not slot: continue
		var key = slot.inventory_item.name
		if cost.has(key):
			slot.quantity -= int(cost[key])
			if slot.quantity==0: bag.inventory_slots[i]=null
	for key in adds:
		var item := InventoryItemPD.new()
		item.name=key
		item.icon=icon
		item.is_stackable=true
		item.stack_size=99
		var slot := InventorySlotPD.new()
		slot.create(item,int(adds[key]))
		if not bag.pick_up_slot_data(slot): push_error("Inventory invariant")
	revision+=1
	return true

func is_open(id:String) -> bool:
	var spec: Array = Book.PEOPLE[id]
	return d.minute>=spec[3]*60 and d.minute<spec[4]*60

func advance(minutes:int):
	d.minute+=minutes
	if d.minute>=1320:
		d.minute=360
		d.day+=1
		d.caught=0
	revision+=1

func node(id:String) -> String:
	return d.people[id].node

func next_node(id:String,act:String) -> String:
	for row in Book.edges(id):
		if row[1]==act and row[0] in [node(id),"*"]:
			return node(id) if row[2]=="=" else row[2]
	return ""

func options(id:String) -> Array:
	var result := []
	for row in Book.edges(id):
		var a = row[1]
		if a=="ask_who" and node(id)=="terms" and not pending.is_empty(): continue
		if row[0] != node(id) or a in ["handover","install","display"] or result.has(a): continue
		if a in ["yes","no"] and pending.is_empty(): continue
		result.append(a)
	for a in Book.COMMON:
		if a not in result: result.append(a)
	return result

func request_data(id:String,text:String,turn:String) -> Dictionary:
	var recent := []
	for entry in d.history:
		if entry.id!=id or entry.text.is_empty(): continue
		recent.append(["player",entry.text])
		recent.append(["npc",entry.answer])
	var refs = [id]
	var p:Dictionary=d.people[id]
	if not p.order.is_empty():
		refs.append(p.order.item)
		if p.node in ["terms","active","release"]: refs.append(p.order.to)
	return {"id":turn,"language":d.language,"npc":id,"text":text,"last":p.last,"recent":recent.slice(maxi(0,recent.size()-6)),
		"question":pending.get("line","") if pending.get("id")==id else "","referents":refs}

func details(id:String,recipient:bool) -> String:
	var o:Dictionary = d.people[id].order
	return "%s %s%s." % [English.VERBS[id] if en else Book.TRADES[id][2],quantity(o),line(" für ")+Book.PEOPLE[o.to][0] if recipient else ""]

func propose(id:String,line:String,kind:String,extra:Dictionary={}) -> String:
	pending={"id":id,"line":line,"node":node(id),"revision":revision,"kind":kind,"extra":extra}
	return line

func submit(id:String,text:String,choice:String,frame:Dictionary) -> Dictionary:
	var p:Dictionary=d.people[id]
	var before:String=p.node
	var old=pending
	clear_question()
	var effects := []
	var act:String=frame.act
	if act=="help" and frame.actor=="player" and frame.recipient=="npc": act="offer"
	# The requested field itself may be labelled missing in a clear question.
	var missing=frame.missing.duplicate()
	if frame.modality=="question":
		missing.erase({"ask_who":"recipient","ask_time":"hour","ask_count":"quantity","ask_what":"item"}.get(act,""))
	var reply:String
	var valid_question:bool=old.get("id")==id and old.get("node")==before and old.get("revision")==revision
	revision+=1
	if act=="help" and frame.actor=="player" and frame.recipient=="unknown" and missing==["recipient"] and not frame.negated and frame.status=="unclear":
		reply=propose(id,line("Willst du mir helfen?"),"meaning",{"act":"offer","frame":frame})
	elif frame.status=="unclear" and act=="request" and id=="nika":
		reply=line("Welche Laterne möchtest du? Rot oder blau?")
	elif frame.status=="unclear" and act=="set_time":
		reply=line("Um wie viel Uhr?")
	elif frame.status=="unsupported":
		reply=line("Bitte nur eine Sache. Was möchtest du?")
	elif frame.status!="clear" or not missing.is_empty() or act=="unknown":
		reply=line("Was genau meinst du? Bitte sag es noch einmal.")
	elif act in ["yes","no"]:
		if valid_question and old.kind=="contract" and act=="yes" and not frame.negated and not matches_order(frame,p.order):
			reply=renew_question(id)
		elif not valid_question or (act=="yes" and frame.negated):
			reply=line("Welche Frage meinst du?")
		elif old.kind=="meaning":
			if act=="yes":
				act=old.extra.act
				reply=resolve(id,act,old.extra.frame,effects)
			else: reply=line("Gut. Was möchtest du?")
		else: reply=resolve(id,act,frame,effects)
	elif act=="name" and (frame.name.is_empty() or not text.to_lower().contains(frame.name.to_lower())):
		reply=line("Wie heißt du?")
	elif frame.negated and act not in ["lack","decline"]:
		reply=line("In Ordnung. Dann nicht.")
	# A promise that answers an open work proposal can be the same speech
	# act as assent. Still check explicitly stated goods, party and count.
	elif act=="commit" and valid_question and old.kind=="contract" and choice=="yes" and before=="terms":
		reply=resolve(id,act,frame,effects)
	elif act=="claim_delivery":
		reply=line("Zeig mir bitte die Sachen.")
	elif act=="help":
		reply=line("Du brauchst Hilfe? Frag Ida in der Schule.")
	elif not next_node(id,act).is_empty() and choice!=act and act in ["ask_work","offer","commit","decline","want_stand","set_time","request","name","lack"]:
		var question:String={"ask_work":line("Suchst du Arbeit?"),"offer":line("Willst du mir helfen?"),"commit":line("Nimmst du den Auftrag an?"),
			"decline":line("Willst du absagen?"),"want_stand":line("Möchtest du einen Stand?"),"set_time":line("Meinst du %s Uhr?") % str(frame.hour),
			"request":line("Möchtest du ")+(word(frame.item) if frame.item in Book.GOODS else ("something" if en else "etwas"))+line(" von mir?"),"name":line("Heißt du ")+frame.name+"?","lack":line("Fehlt dir etwas?")}[act]
		reply=propose(id,question,"meaning",{"act":act,"frame":frame})
	else:
		reply=resolve(id,act,frame,effects)
	p.met=true
	p.last=reply
	var record = {"id":id,"text":text,"answer":reply,"choice":choice,"act":act,"from":before,"to":p.node,"frame":frame,"effects":effects,"day":d.day}
	d.history.append(record)
	if d.history.size()>160: d.history.pop_front()
	return record

func resolve(id:String,act:String,f:Dictionary,effects:Array) -> String:
	var p:Dictionary=d.people[id]
	var target := next_node(id,act)
	var before:String=p.node
	if act in ["personal","invite"]: return social_talk(id,act,effects)
	if not is_open(id) and act not in Book.COMMON: return "I'm off duty. Let's talk tomorrow." if en else "Ich habe Feierabend. Bis morgen!"
	if target=="": return line("Das kann ich hier nicht machen.")
	if act=="offer" and (f.actor!="player" or f.recipient not in ["npc","unknown"]): return line("Wem möchtest du helfen?")
	match act:
		"greet": return line("Hallo%s! %s") % [" "+d.name if p.met and d.name!="" else "",greeting(id,true) if p.met else greeting(id)]
		"name":
			if f.actor!="player" or f.name.strip_edges().is_empty() or "name" in f.inferred: return line("Wie heißt du?")
			d.name=f.name.strip_edges()
			p.node=target
			effects.append("name")
			if target=="hour": return line("Gut, %s. Wir brauchen noch einen Termin.") % d.name
			return line("Freut mich, %s!") % d.name
		"ask_place": return greeting(id,true)
		"thanks": return line("Gern geschehen!")
		"bye": return line("Bis bald!")
		"repeat":
			if before in ["terms","release","confirm"]: return renew_question(id)
			return p.last
		"ask_work","offer":
			if before=="terms": return renew_question(id)
			if before in ["active","brief"]: return details(id,before!="brief")
			p.order=Book.order(id,int(d.seed)+int(p.count))
			p.node=target
			effects.append("offer")
			return line("%s Du bekommst %d Euro.") % [details(id,false),p.order.price]
		"ask_what","ask_count": return renew_question(id) if before=="terms" else details(id,before!="brief")
		"ask_who":
			p.node=target
			if target=="terms": return renew_question(id)
			return details(id,true)
		"yes","no","commit","decline":
			if target=="active" and before=="terms":
				if act=="commit" and (f.actor!="player" or not matches_order(f,p.order)):
					return line("Das stimmt nicht. ")+details(id,true)
				p.node=target
				effects.append("contract")
				return line("Abgemacht! ")+details(id,true)
			if target=="release":
				p.node=target
				return renew_question(id)
			if target=="start":
				p.node=target
				p.order={}
				effects.append("declined")
				return line("Kein Problem. Komm später wieder!")
			if target=="permit":
				p.node=target
				effects.append("permit")
				return permit_line()
			p.node=target
			return line("Gut. ")+(time_line() if id=="otto" else details(id,true))
		"lack":
			var item=Book.TRADES[id][3]
			if f.item!=item or "item" in f.inferred or f.actor!="player" or amount(item)>0: return line("Was fehlt dir genau?")
			if not change({},{item:1}): return line("Deine Tasche ist voll.")
			effects.append("pickup:"+item)
			return line("Hier ist ")+word(item)+"."
		"want_stand":
			if d.badges.size()<2 or d.coins<12: return greeting("otto",true)
			p.node=target
			return line("Ein Stand für dich! Wie heißt du?")
		"ask_time":
			p.node=target
			return permit_line() if target=="permit" else time_line()
		"set_time":
			if f.hour!=d.hour or "hour" in f.inferred or f.actor not in ["player","unknown"]: return line("Das geht nicht. ")+time_line()
			p.node=target
			return renew_question(id)
		"have": return line("Gut, du hast schon eine Laterne.") if f.item in ["lantern","blue_lantern","red_lantern"] else line("Gut, danke.")
		"request":
			if node("otto")!="permit": return line("Frag zuerst Otto am Hafen.")
			if f.recipient in Book.PEOPLE: return line("Die Laterne ist nur für dich.")
			# "Give me" and "may I receive" have opposite verb actors.
			if f.actor not in ["npc","player"] or f.recipient!="player" or f.modality not in ["request","question"] or f.item not in ["red_lantern","blue_lantern"] or "item" in f.inferred:
				return line("Welche Laterne möchtest du? Rot oder blau?")
			if f.quantity!=null and int(f.quantity)!=1: return line("Nur eine Laterne pro Farbe.")
			if amount(f.item)>0 or d.storage.get(f.item,0)>0: return line("Du hast schon eine.")
			if not change({},{f.item:1}): return line("Deine Tasche ist voll.")
			p.node=target
			effects.append("pickup:"+f.item)
			return line("Hier ist die ")+word(f.item)+"."
	return line("Bitte noch einmal.")

func matches_order(f:Dictionary,o:Dictionary) -> bool:
	return (f.item in ["none","unknown",o.item] and (f.quantity==null or f.quantity==o.qty)
		and f.recipient in ["unknown","none","npc",o.to] and f.hour==null)

func time_line() -> String:
	return line("Nicht um %d Uhr. Komm um %d Uhr zum Stand.") % [34-int(d.hour),d.hour]

func permit_line() -> String:
	return line("Um %d Uhr am Stand. Hol bei Nika eine %s. Bring zwölf Euro mit.") % [d.hour,word(d.lamp)]

func renew_question(id:String) -> String:
	match node(id):
		"terms": return propose(id,details(id,true)+line(" Machst du das?"),"contract")
		"release": return propose(id,line("Willst du den Auftrag wirklich absagen?"),"release")
		"confirm": return propose(id,line("Also um %d Uhr. Einverstanden?") % d.hour,"date")
	return d.people[id].last

func event(id:String,act:String,line:String,effects:Array):
	var p:Dictionary=d.people[id]
	var before:String=p.node
	p.node=next_node(id,act)
	p.last=line
	clear_question()
	if d.history.size()>=160: d.history.pop_front()
	d.history.append({"id":id,"text":"","answer":line,"choice":"","act":act,"from":before,"to":p.node,
		"frame":{},"effects":effects,"day":d.day})
	revision+=1

func refused(person:String,line:String) -> String:
	event(person,"reject_goods",line,[])
	return line

func handover(person:String,item:String,qty:int) -> String:
	if not is_open(person): return "Сейчас закрыто"
	for id in Book.TRADES:
		var p:Dictionary=d.people[id]
		var o:Dictionary=p.order
		if p.node!="active" or o.to!=person or o.item!=item: continue
		if int(o.qty)!=qty: return refused(person,line("Die Menge stimmt nicht."))
		if not change({item:qty},{}): return "Не хватает вещей в сумке"
		d.coins+=int(o.price)
		if not id in d.badges: d.badges.append(id)
		p.count+=1
		p.friend+=1
		d.people[person].friend+=1
		d.deliveries[person]=item
		d.people[person]["received"]=qty
		d.people[person].last=line("Danke für die Lieferung!")
		var reward := line("Danke! +%d €") % o.price
		event(id,"handover",line("Danke für deine Arbeit!"),["give:"+item,"to:"+person,"pay:"+str(o.price)])
		p.order={}
		return reward
	return refused(person,line("Das ist nicht für mich."))

func install(item:String) -> String:
	if node("otto")!="permit" or d.opened: return "Нужно договориться с Отто"
	if int(d.minute/60)!=int(d.hour): return time_line()
	if item!=d.lamp: return line("Die Farbe stimmt nicht.")
	if d.coins<12 or not change({item:1},{}): return "Не хватает денег или фонаря"
	d.coins-=12
	event("otto","install",opening_line(),["-12 €","mounted"])
	return opening_line()

# The first display defines the shop. Players can choose either of two trades.
func window_goods():
	var result=[]
	for i in mini(2,d.badges.size()):
		var pair=Book.TRADES[d.badges[i]][0]
		result.append(pair[posmod(int(d.seed/2)+i,2)])
	return result

func opening_line():
	var goods=window_goods()
	if goods.size()!=2: return ""
	var excluded=Book.TRADES[d.badges[0]][0]
	var wrong=excluded[0] if goods[0]==excluded[1] else excluded[1]
	return line("Zum Start: %s %s. Zeig uns %s oder %s!") % ["no" if en else "keine" if wrong in ["box","rose","tulip"] else "kein",word(wrong),quantity({"item":goods[0],"qty":1}),quantity({"item":goods[1],"qty":1})]

func exhibit(item):
	if node("otto")!="stock" or d.opened or item not in window_goods(): return false
	if not change({item:1},{}): return false
	d.opened=true
	d.theme=item
	event("otto","display",line("Herzlichen Glückwunsch, %s! Heute beginnt der Markt.") % d.name,["exhibit:"+item,"open"])
	return true

func special():
	var pool=preload("../data/work.gd").TRADEABLE
	return pool[posmod(int(d.seed)+int(d.day)*3,pool.size())]

func sale(k,at_stall):
	if k not in preload("../data/work.gd").TRADEABLE or (at_stall and not d.opened): return 0
	if not change({k:1},{}): return 0
	var price=1
	if at_stall:
		price=4 if k==d.theme else 3
		if k==special() and d.fair_day!=d.day:
			d.fair_day=d.day
			d.fair+=1
			price=7
	d.coins+=price
	advance(5)
	return price

func save(path:String) -> bool:
	var payload=JSON.stringify({"world":d,"bag":inventory()})
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if not f: return false
	f.store_line(payload.sha256_text())
	f.store_string(payload)
	f.close()
	if read_slot(path+".new").is_empty(): return false
	if not read_slot(path).is_empty():
		if DirAccess.rename_absolute(path,path+".bak")!=OK: return false
	return DirAccess.rename_absolute(path+".new",path)==OK

func read_slot(path:String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>2000000: return {}
	var checksum=f.get_line()
	var payload=f.get_buffer(f.get_length()-f.get_position()).get_string_from_utf8()
	if payload.sha256_text()!=checksum: return {}
	var data=JSON.parse_string(payload)
	if not data is Dictionary or not data.get("world") is Dictionary or not data.get("bag") is Dictionary: return {}
	var w:Dictionary=data.world
	# Extend v2 in memory, keeping German saves and backup checksums intact.
	if w.get("version")!=2 or not w.get("people") is Dictionary: return {}
	for key in ["finn","eve"]:
		if key not in w.people:
			w.people[key]={"node":"start","last":greeting(key),"met":false,"count":0,"order":{},"friend":0}
	var legacy=not w.has("coast")
	var extras=extra_defaults()
	if not w.has("language") and en: return {}
	w.merge(extras)
	if w.language!=extras.language or not w.car is Array or w.car.size() not in [0,3]: return {}
	for key in ["placed","doors","lights","journal","social"]:
		if not w[key] is Dictionary: return {}
	for n in ["apples","exhibits","cooked","harvest"]:
		if typeof(w[n]) not in [TYPE_FLOAT,TYPE_INT] or w[n]<0: return {}
	for key in w.social:
		if key not in Book.PEOPLE or not w.social[key] is Dictionary: return {}
	for section in ["doors","lights"]:
		for value in w[section].values():
			if not value is bool: return {}
	for row in w.placed.values():
		if not row is Array or row.size()!=4: return {}
		for n in row:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n): return {}
	if w.car:
		for n in w.car:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n): return {}
		if not Valley.contains(Vector3(w.car[0],0,w.car[1])): return {}
	if w.get("version")!=2 or not w.has_all(d.keys()) or not w.people is Dictionary or not w.people.has_all(Book.PEOPLE.keys()): return {}
	if not w.position is Array or w.position.size() not in [0,5]: return {}
	for value in w.position:
		if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value): return {}
	if w.position and (not Valley.contains(Vector3(w.position[0],0,w.position[2])) or w.position[1] < -.25 or w.position[1]>5): return {}
	for key in data.bag:
		if not Book.GOODS.has(key) or not int(data.bag[key]) in range(1,100): return {}
	if legacy:
		Valley.relocate(w.position,2)
		Valley.relocate(w.car,1)
		if w.car and w.position and absf(w.car[0]-w.position[0])<2.9 and absf(w.car[1]-w.position[2])<2.9:
			w.position[2]=Valley.road(w.position[0])+(-2.87 if w.car[1]>=Valley.road(w.car[0]) else 2.87)
		for key in w.placed:
			var room=key.get_slice("_",0)
			if room in ["studio","farm"]: w.placed[key][0]-=830. if room=="studio" else 950.
	return data

func restore(path:String) -> bool:
	var data=read_slot(path)
	if data.is_empty(): return false
	if not change(inventory(),data.bag): return false
	d=data.world
	for k in ["minute","day","hour","coins","seed","caught"]: d[k]=int(d[k])
	clear_question()
	return true

func bake(index,portions,heat):
	if portions not in [1,2,3] or index not in [0,1] or heat!=[210,180][index]: return false
	if not change({"dough":portions},{["bread","roll"][index]:portions}): return false
	advance(6+portions)
	return true

func make(station:String,index:int) -> bool:
	var recipe=preload("../data/work.gd").RECIPES[station][index]
	var cost={} if recipe[0]=="" else {recipe[0]:1}
	if not change(cost,{recipe[1]:1}): return false
	advance(3)
	return true

func transfer(item:String,take:bool) -> bool:
	var count=int(d.storage.get(item,0))
	if take:
		if count<=0 or not change({},{item:1}): return false
		if count==1: d.storage.erase(item)
		else: d.storage[item]=count-1
	else:
		if not change({item:1},{}): return false
		d.storage[item]=count+1
	return true

func wait_until(hour:int):
	if hour*60<=d.minute:
		d.day+=1
		d.caught=0
	d.minute=hour*60
	revision+=1
# A personal question reveals a preference. Repetition never farms trust.
func social_talk(id,act,effects):
	var p=d.people[id]
	var record=d.social.get(id,{})
	d.social[id]=record
	if act=="personal":
		if record.get("talk",0)!=d.day:
			record.talk=d.day
			p.friend+=1
			effects.append("trust")
		return Valley.SOCIAL[id][2 if en else 1]
	if p.friend<2: return "Let's get to know each other first." if en else "Lernen wir uns erst kennen."
	if record.get("visit",0)==d.day: return "Tomorrow?" if en else "Morgen?"
	record.plan=d.day
	effects.append("meeting")
	return "Yes! Let's spend some time together." if en else "Gern! Machen wir etwas zusammen."

func offer_gift(id,key):
	var record=d.social.get(id,{})
	if record.get("gift",0)==d.day or not d.people[id].met or not change({key:1},{}): return "Подарок не передан"
	var favorite=key==Valley.SOCIAL[id][0]
	d.social[id]=record
	record.gift=d.day
	record.last=key
	d.people[id].friend+=2 if favorite else 1
	var response=("My favourite! Thank you!" if en else "Mein Lieblingsgeschenk! Danke!") if favorite else ("Thanks!" if en else "Danke!")
	event(id,"thanks",response,["gift:"+key])
	return response+"   ·   +"+("2" if favorite else "1")

func hangout(id):
	var record=d.social.get(id,{})
	if record.get("plan",0)!=d.day or record.get("visit",0)==d.day: return ""
	record.visit=d.day
	if not record.has("letter"): record.letter=d.day+1
	d.people[id].friend+=1
	d.journal[id]=Valley.SOCIAL[id][4]
	event(id,"invite","That was fun!" if en else "Das hat Spaß gemacht!",["memory"])
	advance(30)
	return d.journal[id]
