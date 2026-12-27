extends "household.gd"
const SPOTS=Atlas.PLACES
const Wardrobe=preload("wardrobe.gd")
const PROFILES=Wardrobe.PROFILES
# Receiving positions in world metres. Paths are in the local frame of each room.
const PEOPLE={"eve":[-740.,-29.1],"finn":[-330.,-29.1],"leni":[12,-26.44],"ida":[-13.06,-26.68],"mila":[28.48,-26.34],"tom":[29.42,-4.23],
	"nika":[11.79,-4.38],"pia":[-26.63,9.52],"ben":[19,26],"otto":[-12.14,10.36]}
const PATHS={
	"eve":[[1.2,.04],[-.57,.82]],"finn":[[-.77,-.32],[.56,1.2]],
	"ida":[[1.9,-2.97],[-.65,-2.91]],"tom":[[-1.28,-2.77],[1.39,-2.76]],
	"mila":[[-1.76,-2.98],[1.27,-2.74]],"leni":[[-1.31,-2.47],[1.24,-2.46]],
	"nika":[[1.56,-2.5],[-1.12,-2.5]],"pia":[[-1.71,-2.4],[.88,-2.49]],
	"ben":[[1.74,.22],[-1.59,1.4]],"otto":[[-1.54,-1.37],[1.48,-1.36]]
}
const MOTIONS=Wardrobe.MOTIONS
const ACTIONS=Wardrobe.ACTIONS
var habits={}
var ready_time=0.
var clips={}
var last_eye=Vector3.INF
var last_minute=-99
func contact(actor):
	var shadow=ground_shadow(actor,Vector2(1.09,.64),true)
	shadow.position.y=.008

func people():
	loc(0,0,0)
	for id in PEOPLE:
		var at=PEOPLE[id]
		var spec=Book.PEOPLE[id]

		var actor=Avatar.new()
		actor.motion_cache=clips
		actor.role=id
		actor.avatar_path=PROFILES.get(spec[7],"res://implementations/town_sandbox/local_models/"+spec[7]+".vrm")
		var floor_level=.04 if id=="ben" else (.056 if id in ["ida","otto"] else .039)
		actor.position=Vector3(at[0],floor_level,at[1])
		actor.rotation.y=PI if id!="tom" else PI*.5
		habits[id]={"stop":0,"time":rng.randf_range(3.,11.),"working":true,"move":false,"acted":false}
		add_child(actor)

		actor.fit_stature(Wardrobe.EYES[id])
		var height=actor.standing_height
		var body=solid(at[0],actor.position.y+height*.5,at[1],.74,height,.71,id)
		contact(actor)
		actors[id]=actor
		var tag=Node3D.new()
		add_child(tag)
		body.set_meta("tag",tag)
		var reward=Node3D.new()
		add_child(reward)
		rewards[id]=reward
		reward.hide()

func refresh(s):
	refresh_homes(s)
	for hand in dial: hand[0].rotation.z=-TAU*s.d.minute/(60. if hand[1] else 720.)
	for board in translated: board.text=translated[board][int(s.en)]
	display.visible=s.node("otto") in ["stock","open"]
	sign.visible=display.visible
	sign.text=s.d.name.left(16)+"   •   "+(("MARKET" if s.d.opened else "Setup") if s.en else ("MARKT" if s.d.opened else "Aufbau"))
	var showcase=s.d.lamp+s.d.theme if display.visible else ""
	if display.get_meta("goods","")!=showcase:
		display.set_meta("goods",showcase)
		if display.has_node("Exhibit"):
			var old=display.get_node("Exhibit")
			display.remove_child(old)
			old.queue_free()
		if display.visible:
			var rack=Node3D.new()
			rack.name="Exhibit"
			display.add_child(rack)
			loc(-6,0,24,180)
			produce(s.d.lamp,-.916,1.058,0)
			piece(WOOD,0,1.092,0,.82,.072,.67)
			piece(TRIM,0,1.139,0,.78,.024,.63)
			if s.d.opened:
				produce(s.d.theme,0,1.151,0)
				post("a95642",.91,1.184,0,.233,.258)
				post("bf704a",.91,1.303,0,.278,.065)
				for k in [-1,0,1]:
					post(GREEN,.91+k*.066,1.418,0,.025,.228)
					orb("fff2cb" if k else GOLD,.91+k*.067,1.53-absf(k)*.05,0,.118,.123,.132)
			flush(rack)
			loc(0,0,0)
	decoration.visible=s.d.decor
	for id in actors:
		var working=s.is_open(id)
		var habit=habits[id]
		var stage="work" if working else ("morning" if s.d.minute<Book.PEOPLE[id][3]*60 else "evening")
		if stage!=habit.get("stage","work"):
			habit.stage=stage
			var spot=Vector2(PEOPLE[id][0],PEOPLE[id][1]) if working else leisure(id,stage)
			var actor=actors[id]
			var next=Vector3(spot.x,actor.position.y,spot.y)
			habit.route=[]
			# After sleep or a jump in time, resume at the scheduled location.
			# At an observed boundary, walk the customer's route around the counter.
			if s.d.minute==last_minute+1 and actor.position.distance_to(last_eye)<16. and id not in ["eve","finn"]:
				habit.route=commute(id,actor.position.y,working,next)
			else: actor.position=next
			targets[id].position=actor.position+Vector3.UP*actor.standing_height*.5
			habit.stop=0
			habit.move=true
			habit.acted=false
		habits[id].working=working
		targets[id].collision_layer=3
		targets[id].get_meta("tag").visible=working
		var r=rewards[id]
		var key=s.d.deliveries.get(id,"")
		var count=clampi(int(s.d.people[id].get("received",1)),1,3)
		var receipt=key+str(count)
		if r.get_meta("last","")!=receipt:
			r.set_meta("last",receipt)
			for child in r.get_children(): child.queue_free()
			if key!="":
				var place=PEOPLE[id]
				loc(place[0]+(1.88 if id!="ben" else -2.12),0,place[1]+1.43)
				var w=.62*count+.14
				for leg in [-1,1]:
					piece(WOOD,leg*(w/2-.13),.36,0,.071,.68,.44)
				piece(OAK,0,.74,0,w,.098,.71)
				for i in count:
					produce(key,.62*(i-(count-1)*.5),.79,0)
				flush(r)
		r.visible=key!=""
	last_minute=s.d.minute
	var h=float(s.d.minute)/60.
	var day=clampf(minf(h-5,22-h)*.28,0,1)
	for glow in lamps: glow.visible=day<.64
	env.fog_light_color=Color("657e98").lerp(Color("fceacf"),day)
	finish(0,"ffffff").set_shader_parameter("evening",1.-day)
	sun.light_energy=.41*day
	sun.light_color=Color("ffb682").lerp(Color("fff3db"),day)
	env.ambient_light_energy=.34+.17*day
	env.background_energy_multiplier=.13+.87*day
	env.ambient_light_color=Color("98a9de").lerp(Color("ecf2ff"),day)

# Shift boundaries move a resident to the next venue. Within a venue an
# actor always moves on foot and the interaction body follows its feet.
const EVENING={"ida":[-10,-19],"tom":[22,-1],"ben":[15,26],"leni":[-24,17.6],"mila":[26,-18],"nika":[11,2],"pia":[-28,16.3],"otto":[-10,17],"finn":[-334,-22.27],"eve":[-737.6,-36.5]}
func leisure(id,stage):
	var pt=EVENING[id]
	if stage=="morning" and id!="ben":
		var frame=Atlas.frame(Atlas.FACES[id])
		var q=frame*Vector3(0,0,7.88 if id in ["finn","eve"] else 6.1)
		return Vector2(q.x,q.z)
	return Vector2(pt[0],pt[1])

func commute(id,y,working,next):
	var path=[]
	if id=="ben":
		path.append(next)
		return path
	var frame=Atlas.frame(Atlas.FACES[id])
	var offset={"tom":1.1,"mila":-1.42,"ida":-1.53}.get(id,-1.47)
	var outside=Atlas.PLACES[Atlas.FACES[id]][4]*.5+1.24
	for q in [[offset,-.87],[offset,1.53],[0,2.4],[0,outside]]:
		path.append(frame*Vector3(q[0],y,q[1]))
	if working: path.reverse()
	elif id=="leni":
		for q in [[12,-16],[-6,-16],[-6,19],[-14,21.14],[-21,21.14],[-24,19]]:
			path.append(Vector3(q[0],y,q[1]))
	path.append(next)
	return path

func rest(a):
	if a.active_animation_id=="stride": a.play_motion("standing","")

func focus(eye,dt=0.):
	stream(eye,dt)
	last_eye=eye
	ready_time+=dt
	for id in actors:
		var a=actors[id]
		var distance=a.position.distance_to(eye)
		var habit=habits[id]
		var traveling=not habit.get("route",[]).is_empty()
		if traveling and distance>=20:
			a.position=habit.route.back()
			targets[id].position=a.position+Vector3.UP*a.standing_height*.5
			habit.route.clear()
			traveling=false
			distance=a.position.distance_to(eye)
		if a.visible!=(distance<20): a.visible=distance<20
		var tick=PROCESS_MODE_INHERIT if distance<20 or ready_time<.45 else PROCESS_MODE_DISABLED
		if a.process_mode!=tick: a.process_mode=tick
		if dt<=0 or distance>=20: continue
		var m=Vector3(PEOPLE[id][0],a.position.y,PEOPLE[id][1])
		var rot=Atlas.frame(Atlas.FACES[id]).basis if id!="ben" else Basis.IDENTITY
		# A customer in front of the counter must be able to reach the worker
		# even when the last animation took them to the shelves at the back.
		if not habit.working:
			var spot=leisure(id,habit.stage)
			m=Vector3(spot.x,m.y,spot.y)
			rot=Basis.IDENTITY
		var local=rot.inverse()*(eye-m)
		var serving=not traveling and id!="ben" and local.z>.15 and local.z<3.6 and absf(local.x)<1.65
		if serving:
			habit.stop=0
			habit.move=(a.position-m).length()>.05
			habit.time=3.2
			habit.acted=false
		var stops=PATHS[id]
		var pt=stops[0 if habit.stop==1 else 1]
		var goal=m if habit.stop%2==0 else m+rot*Vector3(pt[0],0,pt[1])
		if not habit.working: goal=m+Vector3((0.82 if habit.stop==1 else -.82) if habit.stop%2 else 0.,0,.18 if habit.stop%2 else 0.)
		if traveling:
			goal=habit.route.front()
			habit.move=true
			if a.position.distance_to(goal)<.052:
				habit.route.pop_front()
				continue
		var dir=goal-a.position
		var close=distance<.92 if traveling else (not habit.move if serving else distance<2.74)
		if close:
			dir=eye-a.position
		elif not habit.move:
			dir=rot*(Vector3.BACK if habit.stop%2==0 else Vector3(0,0,-1) if id!="ben" else Vector3.RIGHT)
		var angle=atan2(-dir.x,-dir.z)
		a.rotation.y=rotate_toward(a.rotation.y,angle,dt*4.25)
		if close:
			rest(a)
			continue
		if habit.move:
			if dir.length()<.05:
				rest(a)
				habit.move=false
				habit.time=rng.randf_range(3.2,6.85) if habit.working else 16.
				habit.acted=false
			elif absf(angle_difference(a.rotation.y,angle))<.32:
				if a.active_animation_id!="stride": a.play_motion("stride",MOTIONS+"Locomotion/walk_forward.fbx")
				a.position=a.position.move_toward(goal,dt*a.pace)
				targets[id].position=a.position+Vector3.UP*a.standing_height*.5
		else:
			habit.time-=dt
			if habit.time<2.8 and not habit.acted:
				habit.acted=true
				var act="Locomotion/idle_looking_around"
				if habit.working and (habit.stop%2 or id in ["leni","mila","nika","tom"]): act=ACTIONS[id]
				a.play_motion(act.get_file(),MOTIONS+act+".fbx")
			if habit.time<0:
				habit.stop=(habit.stop+1)%4
				habit.move=true

func _ready():
	rng.seed=5184
	var world=WorldEnvironment.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("307cb4")
	sky.ground_horizon_color=Color("d4e5e6")
	env.fog_enabled=true
	env.fog_density=.0043
	env.fog_sky_affect=.07
	sky.sky_horizon_color=Color("f7efcf")
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-44,28,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=43
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity=.82
	add_child(sun)
	furnish()
	outdoors()
	district()
	homes()
	range_setup()
	people()
	var terms={"Guten Morgen!   •   9 Uhr":"Good morning!   •   9 am","ich bin      du bist      wir sind":"I am      you are      we are","Kurs":"Class","Holz & Handwerk":"Wood & craft","Kaffee":"Coffee","Kuchen":"Cake","Tee":"Tea"}
	for k in SPOTS: terms[SPOTS[k][5]]=preload("../data/english.gd").PLACES[k]
	for l in find_children("*","Label3D",true,false):
		if l.text in terms: translated[l]=[l.text,terms[l.text]]

var translated={}


func furnish():
	display=Node3D.new()
	decoration=Node3D.new()
	sign=Label3D.new()
	for node in [display,decoration,sign]: add_child(node)
	for id in SPOTS:
		if id=="home": continue
		var v=SPOTS[id]
		basis_local=Atlas.frame(id)
		var w=v[3]
		var d=v[4]
		house(id)
		for k in [-1,1]:
			solid(k*w*.5,1.8,0,.32,3.6,d)
			solid(k*(w*.25+.56),1.8,d*.5,w*.5-1.12,3.6,.41)
			item("lantern",k*1.16,1.835,d*.5+.42,-.36)
		solid(0,1.8,-d*.5,w,3.6,.32)
		solid(0,4.073,0,w,2,d)
		label(v[5],0,2.644,d*.5+.515,.00535).outline_size=0
		pave(0,.036,0,w,d,"e2b982" if id in ["home","work","school","office"] else "ead19d",2 if id in ["home","work","school","office"] else 3)
		post(INK,0,2.778,0,.025,.62)
		post(GOLD,0,2.49,0,.54,.088)
		orb("ffe2a1",0,2.45,0,.405,.26,.405)
		var lamp=OmniLight3D.new()
		lamp.position=basis_local*Vector3(0,2.34,.83)
		lamp.omni_range=7
		lamp.omni_attenuation=1.28
		lamp.light_energy=.32
		lamp.light_color=Color("ffdbad")
		add_child(lamp)
		rooms(id,w,d)
		workplace(id)
		flush()
	for key in Atlas.HALLS:
		var spec=Atlas.HALLS[key]
		basis_local=Atlas.frame(spec[0])
		station(key,spec[1],spec[2])
	flush()

func rooms(id,w,d):
	for k in [-1,1]:
		var sill=d*.5-.24
		var point=k*(w*.25+.72)
		piece(OAK,point,2.12,sill,1.49,1.26,.089)
		piece("f7da99",point,2.12,sill-.05,1.37,1.14,.04)
		piece(SPOTS[id][6],point,2.13,sill-.083,1.26,.96,.031)
		var heading=SPOTS[id][5] if k<0 else "Lindenkai"
		var board=label(heading,point,2.30,sill-.11,.00226)
		board.rotate_object_local(Vector3.UP,PI)
		piece(GOLD,point,2.07,sill-.104,.84,.026,.025)
		for j in [-1,0,1]:
			piece(TRIM,point+j*.17,1.904,sill-.11,.067,.067,.029,"box",Vector3(0,0,PI*.25))
	var back=-d*.5+.64
	for side in [-1,1]:
		item("pottedplant",side*(w*.5-.86),.045,d*.5-.84,-1.23)
		solid(side*(w*.5-.86),.56,d*.5-.84,.66,1.12,.66)
	match id:
		"school":
			label("Guten Morgen!   •   9 Uhr",0,2.13,-4.615,.0045).outline_size=0
			label("ich bin      du bist      wir sind",0,1.58,-4.61,.0035).outline_size=0
			for i in range(-2,3):
				piece(TRIM,.14*i,.991,-4.615,.081,.017,.024)
			for k in [-1,1]:
				item("bookcaseopen",k*4.68,.04,back,-2.36)
				solid(k*4.68,1,back,1.78,2,.75)
				for row in [0,1,2,3]:
					for col in 10:
						var height=rng.randf_range(.27,.39)
						piece([INK,WOOD,GREEN,GOLD,RED][rng.randi_range(0,4)],k*4.68+(col-4.5)*.11,.16+row*.568+height*.5,back,.097,height,.26)
				for z in [-1.6,1.21]:
					var h=item("desk",k*4.29,.04,z,-.75,180).y+.04
					item("books",k*4.37,h,z,.237,15*k)
					item("chair",k*4.26,.04,z+.79,-1.01,180)
					solid(k*4.29,.44,z+.32,1.85,.89,1.73)
			item("rugrectangle",0,.04,.62,3.36)
		"bakery","shop","cafe":
			for i in range(-1,2):
				var top=item("kitchencabinet" if i or id=="shop" else "kitchensink",i*1.34,.04,back,1.34).y+.04
				if id=="bakery":
					item("kitchencabinetupper",i*1.34,1.66,back-.08,1.34)
					if i: item("loaf-round",i*1.34,top,back,.53)
				elif id=="cafe":
					if i: item("cake" if i>0 else "pie",i*1.34,top,back,.65)
					piece(INK,i*1.34,2.18,back-.08,1.31,.91,.12)
					var offer=preload("../data/work.gd").CAFE[i+1]
					label(offer[0],i*1.34,2.31,back,.0033)
					label(str(offer[1])+" €",i*1.34,1.995,back,.0035)
				else:
					for j in 3:
						var shelf=top+j*.5
						if j: piece(OAK,i*1.34,shelf-.046,back,1.34,.092,.66)
						for k in range(-1,2):
							item(["bag","honey","apple","loaf","pear"][j+i+1],i*1.34+k*.4,shelf,back,.235)
			solid(0,.52,back,4,1,.97)
			for k in [-1,1]:
				if id=="cafe":
					var z=.81 if k>0 else -.88
					item("tableround",k*3.16,.04,z,1.06)
					item("chaircushion",k*4.02,.04,z,-1,-90*k)
					solid(k*3.52,.46,z,1.81,.92,1.02)
				else:
					item("barrel",k*3.94,.04,-.31,-.85)
		"office":
			for k in [-1,1]:
				item("bookcaseopen",k*2.9,.04,back,-2.25)
				for row in 4:
					for j in 7:
						var height=.27+.038*posmod(j*23+row,4)
						piece([INK,RED,OAK,GREEN][posmod(j+row,4)],k*2.9+(j-3)*.125,.137+row*.54+height*.5,back,.115,height,.23)
				solid(k*2.9,1.08,back,1.54,2.16,.54)
				item("loungechair",k*3.03,.04,1.1,1.3,-90*k)
			item("rugrectangle",0,.04,.2,3.88)
			item("coatrackstanding",-3.63,.04,-.75,-1.91)
			var h=item("desk",0,.04,.12,-.9).y+.04
			item("books",-.52,h,.12,.281,18)
			item("mug",-.2,h,.17,.16)
			item("boat-sail-a",.51,h,.05,.38,56)
			solid(0,.43,.12,1.68,.86,.92)
		"garden":
			for j in 8:
				var h=item("hedge",j*1.29-4.5,.04,back,1.32).y+.04
				for k in [-1,0,1]:
					item(["flower-reda","flower-yellowb","flower-purplea"][posmod(j+k,3)],j*1.29-4.5+k*.37,h-.05,back,-(.34+.14*cos(j*2+k)))
			solid(0,.49,back,10.43,.98,1.)
			for k in [-1,1]:
				item("pottedplant",k*5.61,.04,1.85,-2.14)
				item("pottedplant",k*5.61,.04,-1.15,-1.79)
			for j in 5: item("crops-wheatstageb",2.61+j*.57,.04,1.84,.6)
		"work":
			for j in range(-3,4):
				for row in 4: piece("ae7340",j*.97,.16+row*.27,back,.95,.23,.87)
			solid(0,.61,back,6.85,1.22,1.)
			piece("90533b",0,2.04,back-.32,3.56,1.38,.13)
			for k in range(-2,3):
				post(GOLD,k*.67,1.72,back-.17,.073,.15)
				item(["tool-axe","tool-shovel","tool-hammer"][posmod(k,3)],k*.67,1.77,back-.14,-.69)
			label("Holz & Handwerk",0,2.97,back-.28,.004)
			item("cart-high",4.56,.04,.67,2.27,32)
			solid(4.56,.55,.67,1.72,1.12,1.81)

func hammer(x,y,z):
	# A hammer laid on the stack, with the head supported by the boards.
	var extent=item("tool-hammer",x,y,z,-.39)
	var handle=get_child(-1)
	var flat=Basis(Vector3.UP,.09)*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.BACK,PI*.5)
	handle.transform=basis_local*Transform3D(flat.scaled_local(handle.scale),Vector3(x+extent.y*.5,y+extent.z*.5,z-.018))

func workplace(id):
	# Leave the walk-up apron, workstations and both sides of the counter clear.
	if id in ["home","office"]: return
	if id=="school":
		item("pottedplant",-2.85,.04,-3.94,-1.55)
		item("chair",1.24,.04,-3.77,-1.01,15)
		return
	if id=="work":
		var h=item("table",-.33,.04,.37,1.42).y+.04
		solid(-.33,.44,.37,1.42,.88,.76)
		for j in 3: piece(OAK,-.37,h+.028+j*.054,.38,1.08,.052,.25)
		hammer(-.24,h+.162,.37)
		return
	if id=="garden":
		var h=item("table",.41,.04,.41,1.55).y+.04
		solid(.41,.44,.41,1.55,.88,.82)
		for i in 3:
			var x=.74+i*.154
			post("c46b48",x,h+.07,.4,.15,.14)
			post("ed9064",x,h+.136,.4,.171,.035)
			item(["flower-yellowb","flower-purplea","flower-reda"][i],x,h+.146,.4,-.23,i*62)
		item("cutting-board",.31,h,.45,.51,9)
		item("grass-leafs",-.094,h,.52,.32)
		return
	var wood="a26243" if id=="bakery" else "416e67" if id=="shop" else "a4533f"
	var width=1.94 if id!="cafe" else 1.69
	solid(0,.48,.36,width,.96,.62)
	piece(WOOD,0,.49,.36,width,.85,.58)
	piece(wood,0,.48,.66,width-.08,.77,.038)
	for j in range(-4,5): piece(wood,j*(width-.23)/9,.485,.692,(width-.29)/9,.64,.035)
	piece("6c4838",0,.911,.36,width+.12,.057,.69)
	piece("ecb876",0,.951,.36,width+.12,.03,.69)
	piece(GOLD,0,.773,.713,width-.14,.018,.02)
	piece(GOLD,0,.183,.713,width-.14,.018,.02)
	var shadow=ground_shadow(self,Vector2(width+.8,1.35))
	shadow.transform=basis_local*Transform3D(Basis.IDENTITY,Vector3(0,.045,.36))
	match id:
		"bakery":
			item("cutting-board",-.13,.966,.39,.66,9)
			item("loaf",-.24,1.004,.38,.274,16)
			item("plate-dinner",.61,.966,.4,.4)
			for i in [-1,1]: item("croissant",.61+i*.078,1.003,.39,.19,80)
			item("bag",-.71,.966,.37,-.236,-11)
		"shop":
			item("books",.616,.966,.31,.245,9)
			item("apple",-.7,.966,.45,.13)
			item("pear",-.54,.966,.37,.145)
			item("honey",.22,.966,.36,.15)
			piece(TRIM,-.14,.97,.37,.34,.007,.255,"box",Vector3(0,.25,0))
		"cafe":
			item("plate-dinner",-.49,.966,.34,.43)
			item("pie",-.49,1.002,.34,.34)
			for i in 2: item("cup-coffee",.24+i*.23,.966,.39,.19,34+i*25)
			piece(TRIM,-.07,.971,.29,.26,.009,.32)

func station(key,x,z):
	var rot=0
	var dims
	match key:
		"store": dims=item("chest",x,.055,z,.843,180)
		"bed": dims=item("bedsingle",x,.04,z,2.04)
		"rest","bench":
			rot=90
			dims=item("benchcushion",x,.04,z,-.85,rot)
		"decor":
			dims=item("sidetabledrawers",x,.04,z,-.8,90)
			item("flower-reda",x,.84,z,-.49,0,decoration)
		"oven":
			piece("904034",x,1.41,z,2.07,2.74,1.31)
			piece(INK,x,1.17,z+.66,1.42,.84,.09)
			piece("ed7037",x,1.06,z+.716,1.21,.43,.04)
			for i in 8:
				orb(GOLD,x-.51+i*.143,.95,z+.75,.19,.3+sin(i)*.09,.092)
			piece(INK,x,.8,z+.79,1.93,.11,.41)
			piece(INK,x,2.69,z,2.29,.18,1.46)
			post(INK,x,3.11,z,.55,.88)
			dims=Vector3(2.16,2.8,1.52)
		_:
			rot=90 if key in ["flour","wood","stem_r","stem_t"] else 0
			dims=item("desk" if key=="lessons" else "table",x,.04,z,1.78,rot)
			var y=.04+dims.y
			match key:
				"lessons":
					item("books",x-.51,y,z,.25,23)
					item("lamproundtable",x+.5,y,z,-.6)
					piece(TRIM,x,y+.015,z,.38,.024,.35)
					piece(INK,x,y+.14,z+.37,.84,.26,.049)
					label("Kurs",x,y+.14,z+.402,.003)
				"wood","saw","join":
					for i in 3: piece(OAK,x,y+.044+i*.09,z,.44 if rot else 1.51,.086,1.51 if rot else .44)
					if key=="join": hammer(x,y+.27,z)
					if key=="saw":
						# Upright backsaw in a guide, a brass spine, tooth line and grip.
						piece("b7c8c8",x-.06,y+.415,z,.85,.21,.023)
						piece("cc994d",x-.06,y+.526,z,.89,.031,.039)
						for i in 18:
							piece("859599",x-.465+i*.046,y+.307,z,.029,.045,.02,"box",Vector3(0,0,.58))
						for k in [-1,1]:
							piece(WOOD,x+.49,y+.405+k*.094,z,.28,.053,.069)
							piece(WOOD,x+.49+k*.113,y+.405,z,.054,.21,.068)
							piece(INK,x-.31,y+.352,z+.047*k,.063,.151,.062)
							piece(GOLD,x+.386,y+.421,z+k*.036,.023,.023,.01)
				"flour":
					for i in [-1,0,1]: item("bag",x,y,z+i*.47,-.54)
				"mix":
					item("cutting-board",x,y,z,.695)
					item("bowl",x,y+.035,z,.356)
					item("egg",x-.52,y,z,-.12)
					item("cooking-spoon",x+.42,y,z,.45,35)
				"stem_r","stem_t","bind":
					for j in range(-2,3):
						item("flower-reda" if key=="stem_r" else "flower-yellowb",x if rot else x+j*.29,y,z+j*.31 if rot else z,-.47)
				"coffee":
					item("kitchencoffeemachine",x+.36,y,z,-.69)
					item("cup-coffee",x-.32,y,z,.192)
					item("croissant",x-.66,y,z,.195)
				"shelf":
					for i in 4: item(["apple","honey","cheese","pear"][i],x-.56+i*.37,y,z,.173)
	if rot: dims=Vector3(dims.z,dims.y,dims.x)
	var h=maxf(.76,dims.y+.12)
	solid(x,h*.5,z,maxf(dims.x,.78),h,maxf(dims.z,.78),key)
