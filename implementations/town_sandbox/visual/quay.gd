extends Node3D
## Hand placed buildings, using a local coordinate frame for each facade.
const Book=preload("../data/town.gd")
const Interaction=preload("res://addons/cogito/Components/Interactions/BasicInteraction.gd")
const Avatar=preload("avatar.gd")
const WOOD="754639"
const OAK="bc7744"
const TRIM="fff0c8"
const INK="224754"
const GREEN="468562"
const GOLD="ffbd54"
const RED="d24e3e"
const PROFILES={"A":"res://assets/characters/anna.vrm","B":"res://implementations/town_sandbox/local_models/b.vrm","C":Avatar.FALLBACK_AVATAR_PATH}
const SPOTS={
	"home":[-10,-10,0],"school":[0,-10,0],"bakery":[10,-10,0],
	"garden":[-13,0,90],"work":[13,0,-90],"cafe":[-10,10,180],"shop":[10,10,180]}
const PEOPLE={"leni":[9,-7],"ida":[-1,-7],"mila":[-10,1],"tom":[10,-1],
	"nika":[9,7],"pia":[-9,7],"ben":[-4,12],"otto":[4,11]}
signal interact(key:String)
var targets={}
var actors={}
var rewards={}
var graphics={}
var basis_local=Transform3D.IDENTITY
var sun=DirectionalLight3D.new()
var env=Environment.new()
var rng=RandomNumberGenerator.new()
var display:Node3D
var decoration:Node3D
var sign:Label3D
var current_hour=-1

func loc(x,y,z,angle=0):
	basis_local=Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),Vector3(x,y,z))

func piece(color,x,y,z,w,h,d,kind="box",rot=Vector3.ZERO):
	var t=basis_local*Transform3D(Basis.from_euler(rot).scaled_local(Vector3(w,h,d)),Vector3(x,y,z))
	if not graphics.has(kind): graphics[kind]=[]
	graphics[kind].append([t,Color(color)])

func orb(color,x,y,z,w,h,d):
	piece(color,x,y,z,w,h,d,"ball")

func post(color,x,y,z,w,h):
	piece(color,x,y,z,w,h,w,"pole")

func flush(parent=self):
	for kind in graphics:
		var mesh
		match kind:
			"box": mesh=BoxMesh.new()
			"pole","spire":
				mesh=CylinderMesh.new()
				mesh.height=1
				mesh.radial_segments=12
				if kind=="spire": mesh.top_radius=0
			"ball":
				mesh=SphereMesh.new()
				mesh.radial_segments=10
				mesh.rings=5
		var material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=.92
		mesh.material=material
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=mesh
		m.instance_count=graphics[kind].size()
		for i in m.instance_count:
			m.set_instance_transform(i,graphics[kind][i][0])
			m.set_instance_color(i,graphics[kind][i][1])
		var group=MultiMeshInstance3D.new()
		group.multimesh=m
		parent.add_child(group)
	graphics.clear()

func solid(x,y,z,w,h,d,key=""):
	var body=StaticBody3D.new()
	body.transform=basis_local*Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=Vector3(w,h,d)
	body.add_child(hit)
	if key!="":
		body.collision_layer=3
		targets[key]=body
		body.set_meta("key",key)
		var action=Interaction.new()
		body.add_child(action)
		action.basic_signal.connect(func(): interact.emit(key))
	add_child(body)
	return body

func label(text,x,y,z,size=.006):
	var l=Label3D.new()
	l.text=text
	l.transform=basis_local*Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	l.font_size=64
	l.pixel_size=size
	l.outline_size=9
	l.outline_modulate=Color("193337")
	l.modulate=Color(TRIM)
	add_child(l)
	return l

func window_at(x,y,z,tint):
	piece(WOOD,x,y,z,1.52,1.62,.14)
	piece("78b4bc",x,y,z+.09,1.34,1.44,.05)
	piece(TRIM,x,y,z+.13,.068,1.5,.04)
	piece(TRIM,x,y+.2,z+.13,1.35,.065,.04)
	for k in [-1,1]:
		piece(tint,x+k*.99,y,z,.41,1.56,.19)
		for j in [-1,1]: piece(WOOD,x+k*.99,y+j*.52,z+.1,.44,.08,.04)
	piece(OAK,x,y-.76,z+.2,1.74,.26,.38)
	for i in 8:
		orb(GREEN,x+i*.2-.7,y-.59,z+.21,.34,.28,.39)
		orb([RED,TRIM,GOLD][i%3],x+i*.2-.7,y-.43+.075*sin(i),z+.34,.2,.2,.21)

func house(id,title,wall,roof,tint):
	var v=SPOTS[id]
	loc(v[0],0,v[1],v[2])
	for k in [-1,1]:
		piece(wall,k*4,1.65,0,.2,3.3,6)
		solid(k*4,1.65,0,.2,3.3,6)
		for z in [-3,0,3]: piece(WOOD,k*4,1.6,z,.3,3.2,.27)
		for i in 2:
			piece(roof,0,7-i*.06,k*1.83,8.95,.19,4.52,"box",Vector3(k*.58,0,0))
		for j in 8:
			piece(Color(roof).lightened(.1),0,8.22-j*.296,k*(.15+j*.45),9,.12,.17)
		piece(WOOD,k*4.05,4.5,3.09,.24,2.7,.24)
	piece(wall,0,4.48,0,8.18,2.65,6.1)
	piece(wall,0,1.6,-3,8.1,3.2,.21)
	solid(0,1.6,-3,8.1,3.2,.21)
	solid(0,4.5,0,8,2.7,6)
	for i in 12:
		piece(wall,0,5.9+i*.19,0,8.05,.2,6-i*.5)
	for i in 21:
		piece(["d39765","dba674","e5b585"][i%3],0,.012,i*.29-2.85,7.99,.04,.282)
	piece("b46751",2.84,7.15,-.7,.74,3.25,.78)
	piece(TRIM,2.84,8.8,-.7,.91,.2,.92)
	for x in [-2.7,0,2.7]: window_at(x,4.58,3.06,tint)
	for x in [-2.36,2.36]: window_at(x,1.78,-2.83,tint)
	piece(WOOD,0,5.76,3.12,8.3,.24,.25)
	piece(WOOD,0,3.38,3.15,8.48,.78,.28)
	piece(tint,0,3.38,3.31,7.92,.59,.07)
	label(title,0,3.38,3.36,.007)
	for i in 17:
		var c=TRIM if i%2 else tint
		piece(c,(i-8)*.49,2.87,3.43,.49,.11,1.17,"box",Vector3(.32,0,0))
		piece(c,(i-8)*.49,2.58,3.94,.49,.21,.08)
		orb(c,(i-8)*.49,2.5,3.94,.49,.25,.08)
	for i in [-1,1]:
		post(WOOD,i*3,2.82,1,.04,.77)
		orb(GOLD,i*3,2.45,1,.45,.47,.45)

func table(key,x,z,title,c=OAK,width=1.65):
	piece(c,x,.43,z,width-.12,.84,.82)
	piece(WOOD,x,.07,z,width,.13,.95)
	piece(TRIM,x,.9,z,width,.12,1)
	piece(INK,x,.53,z+.43,width-.2,.38,.04)
	label(title,x,.53,z+.465,.0038)
	solid(x,.67,z,width,1.34,1,key)

func produce(key,x,y,z):
	match key:
		"red_lantern","blue_lantern":
			orb(RED if key=="red_lantern" else "3072ac",0,y+.23,0,.38,.42,.38)
			post(INK,0,y+.45,0,.27,.06)
			post(GOLD,0,y+.5,0,.057,.05)
		"dough": orb(TRIM,x,y+.1,z,.59,.22,.52)
		"cut":
			for i in 2: piece(OAK,x,y+.06+i*.098,z,.72,.08,.28)
		"stem_t","stem_r":
			for i in 3: piece(GREEN,x,y+.05+i*.04,z,.6,.04,.05)
			orb(GOLD if key=="stem_t" else RED,x+.28,y+.1,z,.22,.21,.23)
		"stool":
			post(OAK,x,y+.35,z,.51,.099)
			for i in 3: post(WOOD,x+cos(i*2.094)*.17,y+.155,z+sin(i*2.094)*.17,.06,.33)
		"roll": orb("e39444",x,y+.135,z,.37,.295,.33)
		"bread":
			orb("bd662c",x,y+.12,z,.5,.28,.32)
			for i in 3: piece("ffdc87",x-.1+i*.11,y+.25,z,.046,.026,.13)
		"box","stool","wood":
			for i in 3: piece(OAK,x,y+.09+i*.11,z,.55,.1,.51)
			for i in [-1,1]: piece(WOOD,x+i*.19,y+.19,z+.27,.06,.36,.04)
		"tulip","rose":
			for i in 4:
				post(GREEN,x+i*.09-.14,y+.19,z,.026,.38)
				orb(RED if key=="rose" else GOLD,x+i*.09-.14,y+.36+sin(i)*.07,z,.17,.22,.18)
		"fish":
			orb("729fb6",x,y+.14,z,.54,.22,.19)
			orb(INK,x+.17,y+.17,z+.076,.045,.045,.04)
		_:
			orb(TRIM,x,y+.16,z,.38,.36,.32)
			post(OAK,x,y+.33,z,.18,.09)

func furnish():
	house("school","SCHULE","f4ca83","496582",INK)
	table("lessons",1.65,1.43,"Kurs",INK,2.26)
	piece(GREEN,0,1.86,-2.77,2.72,1.6,.12)
	label("Guten Tag!\nA B C",0,1.9,-2.68,.005)
	for i in 5: piece([RED,INK,GOLD][i%3],1.3,1+i*.08,1.4,.51,.077,.32)
	house("bakery","BÄCKEREI","ffdaa4","b44f36",RED)
	table("flour",-2.65,.03,"Mehl")
	table("mix",.2,-1.34,"Teig")
	table("oven",2.6,1.1,"Ofen","9f4f3e")
	for x in [-3,-2.42]: produce("flour",x,.96,.04)
	orb(TRIM,.2,1,-1.33,.79,.4,.64)
	piece("a25340",2.6,1.32,1,1.56,.96,.95)
	piece(WOOD,2.6,1.25,1.5,1.23,.54,.06)
	orb("ff952a",2.6,1.16,1.56,.81,.31,.05)
	for x in [2.26,2.9]: produce("bread",x,1.8,1)
	house("work","WERKSTATT","efbf88","824330","487884")
	table("wood",2.59,1.3,"Holz")
	table("saw",.2,-1.25,"Säge",INK,2.05)
	table("join",-2.55,0,"Bauen")
	for i in 5: piece(OAK,2.6,.99+i*.1,1.29,1.32,.08,.7)
	for i in 9: piece("748591",i*.15-.42,1,-1.2,.13,.16,.03,"box",Vector3(0,0,.72))
	produce("box",-2.58,.96,0)
	house("home","ZU HAUSE","f0a482","914734","328573")
	table("store",2.1,1.2,"Lager")
	table("decor",0,-1.38,"Tisch")
	piece(WOOD,-2.54,.29,.2,1.8,.58,2.65)
	piece("6099a3",-2.54,.61,.2,1.92,.31,2.69)
	orb(TRIM,-2.54,.8,-.69,1.46,.32,.6)
	solid(-2.54,.58,.2,1.94,1.16,2.72,"bed")
	label("Schlafen",-2.54,.4,1.56,.004)
	flush()
	decoration=Node3D.new()
	add_child(decoration)
	produce("rose",0,1.09,-1.38)
	post("377a9b",0,1.08,-1.38,.33,.32)
	flush(decoration)
	house("garden","BLUMENGARTEN","f8dfa7","506b60","bc4b6a")
	table("bind",0,-1.36,"Binden",GREEN)
	for j in [-1,1]:
		table("stem_r" if j==-1 else "stem_t",2.43*j,.86,"Rosen" if j==-1 else "Tulpen",GREEN,2)
		for i in 5: produce("rose" if j==-1 else "tulip",j*2.43+(i-2)*.34,.97,.9+.2*sin(i))
	house("shop","LADEN","fce39d","964237","368796")
	table("bench",2.45,.49,"Pause",INK)
	table("shelf",-2.52,1.16,"Markt")
	for i in 3: produce(["bread","box","tulip"][i],-3+i*.55,.96,1.16)
	house("cafe","CAFÉ","ffe4bc","344f66","299b88")
	table("coffee",2.15,1.34,"Kaffee",GREEN)
	table("rest",-2.58,.13,"Pause",OAK)
	for i in 3:
		post(TRIM,1.7+i*.42,1.08,1.3,.25,.24)
		post(WOOD,1.7+i*.42,1.205,1.3,.23,.012)
	flush()

func tree(x,z):
	post(WOOD,x,1.51,z,.44,3.05)
	for i in 8:
		orb(["568653","82ae50","9ac75b","588958"][i%4],x+cos(i*2.7),3.3+rng.randf(),z+sin(i*2.7),2.6,2.7,2.4)
	solid(x,1,z,.61,2,.61)

func outdoors():
	loc(0,0,0)
	solid(0,-.21,0,36,.42,29)
	piece("b59777",0,-.24,0,36,.45,29)
	for i in 32:
		for j in 35:
			piece(["cdb392","cfb99b","cbb799","cbb496"][rng.randi()%4],i-.25*(j%2)-15.35,-.031,j*.61-9, .977,.057,.59)
	for i in [-1,1]:
		solid(17*i,3,0,.33,6,30)
		solid(0,3,i*13.9,36,6,.35)
		for j in [-1,1]:
			tree(6*i,5.48*j)
			tree(15.1*i,6.1*j)
			piece("88b664",i*6,.044,j*5.48,1.71,.09,1.75)
			for k in 6:
				orb(GREEN,i*6+cos(k)*.57,.23,j*5.48+sin(k)*.56,.69,.45,.69)
		for j in 13: tree(20*i,rng.randf_range(-18,10))
	for i in 16: tree(i*2-15,-16)
	for j in [-1,1]:
		for i in 32:
			var h=5.75-1.42*sin(i*PI/31)
			piece(WOOD,i*.59-9.15,h,j*3,.61,.025,.024)
			piece([GREEN,GOLD,RED,TRIM][i%4],i*.59-9.15,h-.21,j*3,.36,.41,.026,"box",Vector3(0,0,cos(i*.1)*.26))
	post("b69673",-3.5,.31,0,3.55,.62)
	post("55bfca",-3.5,.627,0,3.21,.04)
	post(TRIM,-3.5,1.03,0,.55,1.4)
	post("b69673",-3.5,1.54,0,1.52,.23)
	orb("75d1ce",-3.5,1.75,0,.64,.65,.64)
	solid(-3.5,.56,0,3.14,1.12,3.14)
	for i in 42:
		piece(OAK,i*.8-16.4,.001,13.07,.786,.024,2.92)
		if i%3==0: post(WOOD,i*.8-16.4,.48,14,.32,1.27)
	piece(WOOD,0,.85,14,34,.15,.13)
	piece("378eab",0,-.87,26,160,.12,90)
	for i in 240:
		piece("8ad8d7",rng.randf_range(-46,46),-.79,rng.randf_range(15,51),rng.randf_range(.27,2.1),.023,.095)
	for i in 28:
		orb("669699",i*5-69,-3,60+rng.randf_range(-5,5),18,rng.randf_range(12,29),18)
	for i in range(-2,3):
		var x=i*9+1
		var z=22+abs(i)*4
		orb(WOOD,x,-.54,z,5,1.3,1.9)
		post(WOOD,x,1.54,z,.1,4.4)
		for j in 13:
			piece([TRIM,RED,GOLD][abs(i)],x-.9+j*.067,.42+j*.23,z,1.81-j*.13,.24,.065)
	for i in 6: post(RED if i%2 else TRIM,-11,1.05+i*1.7,34,4-i*.32,1.72)
	post(INK,-11,10.48,34,3.7,.3)
	post(GOLD,-11,11.46,34,2.05,1.85)
	piece(INK,-11,13,34,3.5,2,3.5,"spire")
	loc(-6,0,12,180)
	table("fish",0,0,"Angeln",INK)
	produce("fish",0,.96,0)
	loc(0,0,9,180)
	table("stall",0,0,"Stand",OAK,3)
	for j in [-1,1]: post(WOOD,j*1.48,1.3,0,.14,2.6)
	flush()
	display=Node3D.new()
	add_child(display)
	for i in 9: piece(INK if i%2 else TRIM,(i-4)*.42,2.63,0,.42,.13,1.97,"box",Vector3(.18,0,0))
	piece(INK,0,2.45,.97,3.78,.5,.08)
	sign=label("",0,2.46,1.03,.005)
	orb(GOLD,-1.47,1.86,.24,.48,.65,.48)
	for i in 5: produce(["bread","box","rose","roll","tulip"][i],(i-2)*.55,.96,0)
	flush(display)

func people():
	loc(0,0,0)
	for id in PEOPLE:
		var at=PEOPLE[id]
		var spec=Book.PEOPLE[id]
		var body=solid(at[0],.93,at[1],1.02,1.86,.77,id)
		var actor=Avatar.new()
		actor.avatar_path=PROFILES[spec[7]]
		actor.position=Vector3(at[0],.035,at[1])
		add_child(actor)
		headwear(actor,id)
		actors[id]=actor
		var tag=label(spec[0],at[0],2.08,at[1],.0042)
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		body.set_meta("tag",tag)
		var reward=Node3D.new()
		add_child(reward)
		rewards[id]=reward
		reward.hide()

func refresh(s):
	display.visible=s.d.opened
	sign.visible=s.d.opened
	sign.text=s.d.name.left(16)+"   •   MARKT"
	decoration.visible=s.d.decor
	for id in actors:
		var working=s.is_open(id)
		actors[id].visible=working
		targets[id].collision_layer=3 if working else 0
		targets[id].get_meta("tag").visible=working
		var r=rewards[id]
		var key=s.d.deliveries.get(id,"")
		if r.get_meta("last","")!=key:
			r.set_meta("last",key)
			for child in r.get_children(): child.queue_free()
			if key!="":
				loc(PEOPLE[id][0]+.72,0,PEOPLE[id][1],0)
				post(OAK,0,.27,0,.55,.54)
				produce(key,0,.54,0)
				flush(r)
		r.visible=key!=""
	var h=int(s.d.minute/60)
	var day=clampf(minf(h-5,22-h)*.31,0,1)
	sun.light_energy=.58*day
	sun.light_color=Color("ffb682").lerp(Color("fff3db"),day)
	env.ambient_light_energy=.35+.12*day
	env.background_energy_multiplier=.13+.87*day
	env.ambient_light_color=Color("98a9de").lerp(Color("ecf2ff"),day)

func focus(eye):
	for id in actors:
		var a=actors[id]
		var distance=a.position.distance_to(eye)
		var active=a.visible and distance<8
		a.process_mode=PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
		if a.visible and distance>.25:
			a.look_at(Vector3(eye.x,a.position.y,eye.z))

func _ready():
	rng.seed=5184
	var world=WorldEnvironment.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("428fd3")
	sky.sky_horizon_color=Color("f7efcf")
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-52,32,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=43
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity=.82
	add_child(sun)
	furnish()
	outdoors()
	people()

func headwear(actor,id):
	if id not in ["otto","ben","tom","mila","nika"]: return
	var skeleton=actor.target_skeleton
	var bone=Avatar.SemanticResolver.find(skeleton,Avatar.SemanticResolver.HEAD)
	if bone<0: return
	var anchor=BoneAttachment3D.new()
	skeleton.add_child(anchor)
	anchor.bone_idx=bone
	var hat=Node3D.new()
	anchor.add_child(hat)
	hat.basis=(skeleton.global_basis*skeleton.get_bone_global_rest(bone).basis).inverse()
	loc(0,0,0)
	var c=Book.PEOPLE[id][8]
	match id:
		"ben","mila":
			post("e7af60",0,.215,0,.485,.026)
			post("eac27a",0,.264,0,.34,.104)
			post(c,0,.25,0,.348,.042)
		"otto":
			post(INK,0,.195,0,.33,.07)
			post(TRIM,0,.245,0,.357,.076)
			orb(INK,0,.168,-.106,.324,.034,.237)
			orb(GOLD,0,.194,-.173,.057,.055,.022)
		"tom":
			orb(c,0,.205,0,.34,.18,.34)
			post("a95332",0,.19,0,.352,.057)
		"nika":
			for i in 6:
				orb(c,.155+.05*cos(i*TAU/6),.2+.05*sin(i*TAU/6),-.099,.067,.067,.045)
			orb(GOLD,.155,.20,-.13,.048,.048,.047)
	flush(hat)

func carry(camera,key):
	var tray=camera.get_node_or_null("Tray")
	if tray and tray.get_meta("goods")==key: return
	if tray:
		camera.remove_child(tray)
		tray.queue_free()
	if key=="": return
	tray=Node3D.new()
	tray.name="Tray"
	tray.set_meta("goods",key)
	camera.add_child(tray)
	tray.position=Vector3(.229,-.218,-.46)
	tray.scale=Vector3.ONE*.245
	tray.rotation.y=-.35
	loc(0,0,0)
	piece(WOOD,0,-.044,0,.89,.075,.68)
	piece(OAK,0,0,0,.94,.037,.73)
	produce(key,0,.02,0)
	flush(tray)
	for node in tray.get_children(): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
