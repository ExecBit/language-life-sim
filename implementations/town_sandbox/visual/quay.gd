extends "streets.gd"
const SPOTS=Atlas.PLACES
const Wardrobe=preload("wardrobe.gd")
const PROFILES=Wardrobe.PROFILES
const PEOPLE={"leni":[12,-26],"ida":[-12,-26],"mila":[28,-26],"tom":[29,-4],
	"nika":[12,-4],"pia":[-27,10],"ben":[19,26],"otto":[-12,11]}
const PATHS={
	"ida":[[.74,-3.22],[-1.73,-3.22]],"tom":[[-1.36,-2.98],[1.68,-2.88]],"leni":[[-.86,-2.56],[.84,-2.61]],
	"mila":[[-1.22,-3.15],[1.15,-3.08]],"pia":[[.71,-2.61],[-1.69,.55]],"nika":[[1.7,-2.61],[-.71,-2.63]],
	"ben":[[1.87,.14],[-1.36,2.51]],"otto":[[1.17,-.87],[-1.16,-.87]]
}
const MOTIONS=Wardrobe.MOTIONS
const ACTIONS=Wardrobe.ACTIONS
var habits={}
var ready_time=0.
func people():
	loc(0,0,0)
	for id in PEOPLE:
		var at=PEOPLE[id]
		var spec=Book.PEOPLE[id]
		var body=solid(at[0],.93,at[1],.74,1.86,.71,id)
		var actor=Avatar.new()
		actor.avatar_path=PROFILES.get(spec[7],"res://implementations/town_sandbox/local_models/"+spec[7]+".vrm")
		actor.position=Vector3(at[0],.04,at[1])
		actor.rotation.y=PI if id!="tom" else PI*.5
		habits[id]={"stop":0,"time":rng.randf_range(3.,11.),"working":true,"move":false,"acted":false}
		add_child(actor)

		actors[id]=actor
		var tag=Node3D.new()
		add_child(tag)
		body.set_meta("tag",tag)
		var reward=Node3D.new()
		add_child(reward)
		rewards[id]=reward
		reward.hide()

func refresh(s):
	display.visible=s.node("otto") in ["stock","open"]
	sign.visible=display.visible
	sign.text=s.d.name.left(16)+"   •   "+("MARKT" if s.d.opened else "Aufbau")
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
	var h=float(s.d.minute)/60.
	var day=clampf(minf(h-5,22-h)*.28,0,1)
	for glow in lamps: glow.visible=day<.64
	env.fog_light_color=Color("657e98").lerp(Color("fceacf"),day)
	finish(0,"ffffff").set_shader_parameter("evening",1.-day)
	sun.light_energy=.47*day
	sun.light_color=Color("ffb682").lerp(Color("fff3db"),day)
	env.ambient_light_energy=.34+.17*day
	env.background_energy_multiplier=.13+.87*day
	env.ambient_light_color=Color("98a9de").lerp(Color("ecf2ff"),day)

func rest(a):
	if a.active_animation_id=="stride": a.play_motion("standing","")

func focus(eye,dt=0.):
	ready_time+=dt
	for id in actors:
		var a=actors[id]
		var distance=a.position.distance_to(eye)
		a.visible=distance<24
		var habit=habits[id]
		a.process_mode=PROCESS_MODE_INHERIT if distance<15 or ready_time<.45 else PROCESS_MODE_DISABLED
		if dt<=0 or distance>=15: continue
		var m=Vector3(PEOPLE[id][0],.04,PEOPLE[id][1])
		var rot=Atlas.frame(Atlas.FACES[id]).basis if id!="ben" else Basis.IDENTITY
		var stops=PATHS[id]
		var pt=stops[0 if habit.stop==1 else 1]
		var goal=m if habit.stop%2==0 else m+rot*Vector3(pt[0],0,pt[1])
		var dir=goal-a.position
		var close=distance<3.56
		if close:
			dir=eye-a.position
		elif not habit.move:
			dir=rot*(Vector3.BACK if habit.stop%2==0 else Vector3(signf(pt[0]),0,signf(pt[1])*.66))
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
				targets[id].position=a.position+Vector3.UP*.89
		else:
			habit.time-=dt
			if habit.time<2.8 and not habit.acted:
				habit.acted=true
				var act=ACTIONS[id] if habit.working and habit.stop%2 else "Locomotion/idle_looking_around"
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
	people()


func furnish():
	display=Node3D.new()
	decoration=Node3D.new()
	sign=Label3D.new()
	for node in [display,decoration,sign]: add_child(node)
	for id in SPOTS:
		var v=SPOTS[id]
		basis_local=Atlas.frame(id)
		var w=v[3]
		var d=v[4]
		house(id)
		for k in [-1,1]:
			solid(k*w*.5,1.8,0,.32,3.6,d)
			solid(k*(w*.25+.56),1.8,d*.5,w*.5-1.12,3.6,.41)
			item("lantern",k*1.16,2.1,d*.5+.42,-.39)
		solid(0,1.8,-d*.5,w,3.6,.32)
		solid(0,4.52,0,w,2,d)
		label(v[5],0,3.04,d*.5+.515,.0059).outline_size=0
		pave(0,.036,0,w,d,"e2b982" if id in ["home","work","school","office"] else "ead19d",2 if id in ["home","work","school","office"] else 3)
		post(INK,0,3.18,0,.025,.7)
		post(GOLD,0,2.87,0,.64,.105)
		orb("ffe2a1",0,2.84,0,.47,.29,.47)
		var lamp=OmniLight3D.new()
		lamp.position=basis_local*Vector3(0,2.65,.83)
		lamp.omni_range=7
		lamp.omni_attenuation=1.28
		lamp.light_energy=.36
		lamp.light_color=Color("ffdbad")
		add_child(lamp)
		rooms(id,w,d)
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
			label("Guten Morgen!   •   9 Uhr",0,2.47,-4.615,.0045).outline_size=0
			label("ich bin      du bist      wir sind",0,1.83,-4.61,.0035).outline_size=0
			for i in range(-2,3):
				piece(TRIM,.14*i,1.13,-4.615,.081,.017,.024)
			for k in [-1,1]:
				item("bookcaseopen",k*4.68,.04,back,-2.36)
				solid(k*4.68,1,back,1.78,2,.75)
				for row in [0,1,2,3]:
					for col in 10:
						var height=rng.randf_range(.27,.39)
						piece([INK,WOOD,GREEN,GOLD,RED][rng.randi_range(0,4)],k*4.68+(col-4.5)*.11,.16+row*.568+height*.5,back,.097,height,.26)
				for z in [-1.6,1.21]:
					var h=item("desk",k*4.29,.04,z,-.75,180).y+.04
					item("books",k*4.37,h,z,.34,15*k)
					item("chair",k*4.26,.04,z+.79,-1.01,180)
					solid(k*4.29,.44,z+.32,1.85,.89,1.73)
			item("rugrectangle",0,.05,.62,3.36)
		"home":
			item("loungesofa",2.77,.04,1.56,2.52,-90)
			solid(2.77,.49,1.56,1,1,2.42)
			item("rugrectangle",.29,.04,.74,3.8)
			item("tablecoffee",1.56,.067,1.53,.81)
			solid(1.56,.31,1.53,.81,.62,.66)
			item("lamproundfloor",3.64,.04,-.11,-1.82)
			item("bookcaseclosedwide",.2,.04,back,-2.14)
			solid(.2,1.1,back,2.5,2.2,.84)
			item("cabinetbeddrawer",-1.56,.04,-2.7,-.61)
			item("lamproundtable",-1.56,.65,-2.7,-.53)
		"bakery","shop","cafe":
			for i in range(-1,2):
				var top=item("kitchencabinet" if i or id=="shop" else "kitchensink",i*1.34,.04,back,1.34).y+.04
				if id=="bakery":
					item("kitchencabinetupper",i*1.34,2,back-.08,1.34)
					if i: item("loaf-round",i*1.34,top,back,.53)
				elif id=="cafe":
					if i: item("cake" if i>0 else "pie",i*1.34,top,back,.65)
					piece(INK,i*1.34,2.38,back-.08,1.31,1.04,.12)
					var offer=preload("../data/work.gd").CAFE[i+1]
					label(offer[0],i*1.34,2.49,back,.0033)
					label(str(offer[1])+" €",i*1.34,2.11,back,.0038)
				else:
					for j in 3:
						var shelf=top+j*.64
						if j: piece(OAK,i*1.34,shelf-.046,back,1.34,.092,.66)
						for k in range(-1,2):
							item(["bag","honey","apple","loaf","pear"][j+i+1],i*1.34+k*.4,shelf,back,.312)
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
				item("bookcaseopen",k*2.9,.04,back,-2.52)
				item("loungechair",k*3.03,.04,1.1,1.3,-90*k)
			item("rugrectangle",0,.05,.2,3.88)
			item("coatrackstanding",-3.63,.04,-.75,-1.91)
			var h=item("desk",0,.04,-1.91,-.9).y+.04
			item("books",-.52,h,-1.91,.54,18)
			item("mug",0,h,-1.91,.22)
			item("boat-sail-a",.43,h,-1.97,.65,56)
			solid(0,.47,-1.91,2,.91,1)
		"garden":
			for j in 8:
				var h=item("hedge",j*1.29-4.5,.04,back,1.32).y+.04
				item("flower-purplea",j*1.29-4.5,h,back,-.42)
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

func station(key,x,z):
	var rot=0
	var dims
	match key:
		"store": dims=item("chest",x,.04,z,1.3)
		"bed": dims=item("bedsingle",x,.04,z,2.21)
		"rest","bench": dims=item("benchcushion",x,.04,z,1.85,90)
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
					item("books",x-.51,y,z,.38,23)
					item("lamproundtable",x+.5,y,z,-.6)
					piece(TRIM,x,y+.015,z,.38,.024,.35)
					piece(INK,x,y+.14,z+.37,.84,.26,.049)
					label("Kurs",x,y+.14,z+.402,.003)
				"wood","saw","join":
					for i in 3: piece(OAK,x,y+.044+i*.09,z,.44 if rot else 1.51,.086,1.51 if rot else .44)
					if key=="join": item("tool-hammer",x,y+.27,z,-.48,15)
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
					item("bowl",x,y+.035,z,.53)
					item("egg",x-.52,y,z,-.12)
					item("cooking-spoon",x+.42,y,z,.45,35)
				"stem_r","stem_t","bind":
					for j in range(-2,3):
						item("flower-reda" if key=="stem_r" else "flower-yellowb",x if rot else x+j*.29,y,z+j*.31 if rot else z,-.47)
				"coffee":
					item("kitchencoffeemachine",x+.36,y,z,-.69)
					item("cup-coffee",x-.32,y,z,.31)
					item("croissant",x-.66,y,z,.28)
				"shelf":
					for i in 4: item(["apple","honey","cheese","pear"][i],x-.56+i*.37,y,z,.28)
	if rot: dims=Vector3(dims.z,dims.y,dims.x)
	var h=maxf(1.05,dims.y+.25)
	solid(x,h*.5,z,maxf(dims.x,1),h,maxf(dims.z,1),key)
