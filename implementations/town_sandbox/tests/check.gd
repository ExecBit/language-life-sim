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
			test(edge[1] in Book.LABEL or edge[1] in ["handover","install"],edge)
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
		test(s.d.opened and s.d.coins==total-12,"one payment")
	var conversation=State.new()
	var candidate=frame("help",{"recipient":"npc"})
	var first=conversation.submit("tom","Ich helfe dir","name",candidate)
	test(first.effects.is_empty() and conversation.pending.kind=="meaning","resolve mismatch before effect")
	test(turn(conversation,"tom","yes").effects==["offer"],"actual meaning")
	turn(conversation,"tom","ask_who")
	test(turn(conversation,"tom","yes",{"negated":true}).effects.is_empty(),"negated assent")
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
