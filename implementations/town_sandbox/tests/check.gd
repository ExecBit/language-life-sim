extends Node
const State=preload("../game/state.gd")
const Book=preload("../data/town.gd")
var failures=0
var checks=0
func test(x,what):
	checks+=1
	if not x:
		print("FAIL ",what)
		failures+=1

func frame(act,extra={}):
	var f={"act":act,"status":"clear","actor":"player","recipient":"none","negated":false,"modality":"statement","item":"none","quantity":null,"hour":null,"name":"","missing":[],"inferred":[]}
	f.merge(extra,true)
	return f

func turn(s,id,a,options={}):
	return s.submit(id,options.get("name","test"),a,frame(a,options))

func _ready():
	for id in Book.PEOPLE:
		for edge in Book.edges(id):
			test(edge[1] in Book.LABEL or edge[1] in ["handover","install","display","reject_goods"],edge)
	for i in 12:
		var s=State.new(null,i)
		var total=2
		for id in Book.TRADES:
			turn(s,id,"ask_work")
			turn(s,id,"ask_who",{"missing":["recipient"],"modality":"question"})
			test(s.node(id)=="terms","question")
			s.clear_question()
			test(turn(s,id,"yes").effects.is_empty(),"stale")
			s.renew_question(id)
			test(turn(s,id,"yes").effects==["contract"],"accept")
			turn(s,id,"decline")
			turn(s,id,"no")
			test(s.node(id)=="active","refuse cancellation")
			var o=s.d.people[id].order
			test(s.change({},{o.item:o.qty}),"stock")
			s.handover(o.to,o.item,4)
			s.handover(id,o.item,o.qty)
			test(s.d.people[id].last=="Das ist nicht für mich." and s.node(id)=="active","remember refusal")
			test(s.d.coins==total and s.amount(o.item)==o.qty,"wrong count and person")
			s.handover(o.to,o.item,o.qty)
			s.handover(o.to,o.item,o.qty)
			total+=o.price
			test(s.d.coins==total and s.amount(o.item)==0,"single exchange")
		turn(s,"otto","want_stand")
		turn(s,"otto","name",{"name":"Sam"})
		turn(s,"otto","ask_time")
		turn(s,"otto","set_time",{"hour":s.d.hour,"negated":true})
		test(s.node("otto")=="date","negation")
		turn(s,"otto","set_time",{"hour":s.d.hour})
		turn(s,"otto","yes")
		test(s.node("otto")=="permit","permit")
		s.change({},{s.d.lamp:1})
		s.install(s.d.lamp)
		test(not s.d.opened,"wrong time")
		s.wait_until(s.d.hour)
		s.install(s.d.lamp)
		s.install(s.d.lamp)
		test(not s.d.opened and s.node("otto")=="stock" and s.d.coins==total-12,"one payment")
		var goods=s.window_goods()
		test(not s.exhibit("fish"),"not requested")
		var item=goods[i%2]
		s.change({},{item:2})
		test(s.exhibit(item) and not s.exhibit(item) and s.amount(item)==1 and s.d.opened,"one sample")
		test(s.sale(item,true)>=4 and s.sale(item,true)==0,"single sale")
		s.change({},{"dough":2})
		test(not s.bake(0,2,180) and not s.bake(1,3,180) and s.amount("dough")==2,"oven correction")
		test(s.bake(1,2,180) and s.amount("roll")==2 and s.amount("dough")==0,"batch")
		var special=s.special()
		s.change({},{special:2})
		s.wait_until(6)
		special=s.special()
		s.change({},{special:2})
		test(s.sale(special,true)==7 and s.sale(special,true)<7,"once per day")
	var shop=State.new()
	shop.d.people.otto.node="permit"
	var request={"actor":"npc","recipient":"ida","item":"blue_lantern","modality":"request","quantity":1}
	test(turn(shop,"nika","have",{"item":"red_lantern"}).answer.contains("hast schon"),"possession is no request")
	test(turn(shop,"nika","request",request).answer.contains("nur für dich") and not shop.inventory(),"third party gets no lamp")
	request.recipient="player"
	request.quantity=2
	test(turn(shop,"nika","request",request).answer.contains("pro Farbe") and not shop.inventory(),"not two")
	request.quantity=1
	turn(shop,"nika","request",request)
	turn(shop,"nika","request",request)
	test(shop.amount("blue_lantern")==1,"one lamp even after repeated requests")
	shop.transfer("blue_lantern",false)
	turn(shop,"nika","request",request)
	test(shop.amount("blue_lantern")==0 and shop.d.storage.get("blue_lantern")==1,"deposited lamp still counts")
	var assent=State.new()
	turn(assent,"leni","ask_work")
	turn(assent,"leni","ask_who")
	test(assent.submit("leni","Ja, vier.","yes",frame("yes",{"quantity":4})).effects.is_empty(),"wrong quantity inside assent")
	test(assent.submit("leni","Ich nehme vier.","yes",frame("commit",{"quantity":4})).effects.is_empty(),"promise differs")
	assent.renew_question("leni")
	test(assent.submit("leni","Das mache ich.","yes",frame("commit")).effects==["contract"],"commit answers live proposal")
	var conversation=State.new()
	var candidate=frame("help",{"recipient":"npc"})
	var first=conversation.submit("tom","Ich helfe dir","name",candidate)
	test(first.effects.is_empty() and conversation.pending.kind=="meaning","resolve mismatch before effect")
	test(turn(conversation,"tom","yes").effects==["offer"],"actual meaning")
	turn(conversation,"tom","ask_who")
	test(turn(conversation,"tom","yes",{"negated":true}).effects.is_empty(),"negated assent")
	var valley=preload("../data/valley.gd")
	test(valley.trip(540,0,2)==[540,30,false],"outbound")
	test(valley.trip(552,1,2)==[552,18,false],"connection")
	test(valley.trip(1314,2,0)==[360,30,true],"last bus")
	for lang in [false,true]:
		var family=State.new(null,1,lang)
		for id in Book.PEOPLE:
			var gift=valley.SOCIAL[id][0]
			test(turn(family,id,"personal").answer==valley.SOCIAL[id][2 if lang else 1],"preference "+id)
			turn(family,id,"personal")
			test(family.d.people[id].friend==1,"repeat conversation")
			test(family.change({},{gift:2}),"test gifts")
			family.offer_gift(id,gift)
			family.offer_gift(id,gift)
			test(family.amount(gift)==1 and family.d.people[id].friend==3,"gift once "+id)
			family.change({gift:1},{})
			test(turn(family,id,"invite").effects==["meeting"],"meeting")
			test(family.hangout(id)!="" and family.hangout(id)=="" and family.d.people[id].friend==4,"memory once")
			test(family.node(id)=="start","interaction preserves state")
			test(family.d.social[id].letter==family.d.day+1,"next morning mail")
		family.d.minute=21*60
		test(not turn(family,"leni","ask_work").effects and family.node("leni")=="start","off duty")
		var english=State.new(null,0,true)
		var proposal=turn(english,"leni","ask_work")
		test(proposal.answer.contains("euros") and proposal.answer.begins_with("Bake"),"English instructions")
		test(turn(english,"leni","ask_who").answer.contains(" for "),"English recipient")
		test(turn(english,"leni","yes").answer.contains("deal"),"English assent")
		english.d.car=[-1690.,-16.,1.]
		english.d.position=[-1687.,.83,-23.,0.,0.]
		var savefile="user://valley-%s.save"%OS.get_process_id()
		test(english.save(savefile) and english.restore(savefile),"English at distance")
		test(not State.new().restore(savefile),"isolated German save")
		DirAccess.remove_absolute(savefile)
	var previous=State.new()
	previous.d.people.erase("eve")
	previous.d.people.erase("finn")
	for field in previous.extra_defaults(): previous.d.erase(field)
	previous.d.coins=37
	previous.d.car=[-740.,-16.,1.]
	previous.d.position=[-330.,.83,-29.,0.,0.]
	previous.d.placed={"farm_mug":[-737.6,.5,-28.,0.]}
	var legacy_path="user://legacy-port-%s.save"%OS.get_process_id()
	test(previous.save(legacy_path),"write v2 fixture")
	var migrated=State.new()
	test(migrated.restore(legacy_path) and migrated.d.people.has("finn") and migrated.d.coins==37,"read v2 fixture")
	test(not State.new(null,0,true).restore(legacy_path),"legacy belongs to DE")
	test(migrated.d.position[0]==-1160 and migrated.d.position[2]==-29,"studio location")
	test(migrated.d.car[0]==-1690 and is_equal_approx(migrated.d.placed.farm_mug[0],-1687.6),"farm and parking")
	test(migrated.save(legacy_path) and migrated.restore(legacy_path) and migrated.d.car[0]==-1690,"migrate once")
	DirAccess.remove_absolute(legacy_path+".bak")
	DirAccess.remove_absolute(legacy_path)
	var distance=0.
	var clearance=INF
	for x in range(-1690,-54):
		var z=valley.road(x)
		clearance=minf(clearance,minf(valley.edge(-x)-z,z-valley.inland(-x)))
		distance+=Vector2(1.,valley.road(x+1)-z).length()
	test(clearance>=8.69 and distance>1700.,"land either side of road")
	print("Road length ",distance," min verge to centre ",clearance)
	var world=State.new()
	world.change({},{"wood":1})
	world.make("saw",0)
	var path="user://lindenkai_check.save"
	test(world.save(path),"save")
	world.make("join",1)
	test(world.save(path),"rotation")
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("damaged")
	f.close()
	test(not world.restore(path) and world.amount("stool")==1,"corrupt file")
	test(world.restore(path+".bak") and world.amount("cut")==1,"backup")
	for file in [path,path+".bak"]: DirAccess.remove_absolute(file)
	print("TEST ",checks," failures ",failures)
	get_tree().quit(int(failures>0))
