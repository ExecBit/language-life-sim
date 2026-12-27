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
signal interact(key:String)
var targets={}
var actors={}
var rewards={}
var graphics={}
var basis_local=Transform3D.IDENTITY
var sun=DirectionalLight3D.new()
var env=Environment.new()
var rng=RandomNumberGenerator.new()
var lamps=[]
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

func produce(key,x,y,z):
	match key:
		"red_lantern","blue_lantern":
			var enamel=RED if key=="red_lantern" else "3072ac"
			post(INK,x,y+.027,z,.365,.055)
			post(enamel,x,y+.083,z,.31,.065)
			post("ffcf76",x,y+.239,z,.26,.25)
			for k in 6:
				var angle=k*PI/3
				post(enamel,x+sin(angle)*.132,y+.24,z+cos(angle)*.132,.024,.267)
			post(enamel,x,y+.378,z,.338,.041)
			piece(enamel,x,y+.455,z,.375,.129,.375,"spire")
			post(GOLD,x,y+.521,z,.061,.061)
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
		"wood":
			for i in 3:
				piece(OAK,x,y+.047+i*.099,z,.88,.088,.36)
				for k in [-1,1]: piece("cd905a",x+k*.431,y+.047+i*.099,z,.026,.088,.36)
			for k in [-1,1]: piece(TRIM,x+k*.24,y+.149,z,.034,.298,.38)
		"box":
			piece(WOOD,x,y+.032,z,.55,.064,.47)
			for k in [-1,1]:
				for i in 3:
					piece(OAK,x,y+.115+i*.105,z+k*.235,.56,.091,.029)
					piece(OAK,x+k*.258,y+.115+i*.105,z,.029,.091,.44)
				for j in [-1,1]:
					piece(WOOD,x+j*.214,y+.196,z+k*.248,.059,.39,.042)
					for h in [.09,.32]: piece(GOLD,x+j*.214,y+h,z+k*.272,.017,.017,.009)
		"tulip","rose":
			# One purchased unit is one flower. Paper cuff and ribbon mark a wrapped stem.
			post(GREEN,x,y+.235,z,.026,.47)
			for k in [-1,1]:
				piece("6a9c46",x+k*.056,y+.315,z,.063,.193,.054,"ball",Vector3(0,0,-k*.68))
				piece("e2be86",x+k*.039,y+.153,z,.107,.301,.104,"box",Vector3(0,0,-k*.27))
				piece(RED,x+k*.059,y+.134,z+.061,.123,.064,.043,"ball",Vector3(0,0,k*.4))
			post(RED,x,y+.122,z,.192,.03)
			var petal=RED if key=="rose" else GOLD
			orb(petal,x,y+.447,z,.182,.151,.181)
			for i in 5:
				var a=i*TAU/5
				orb(petal,x+cos(a)*.068,y+.473,z+sin(a)*.068,.107,.116 if key=="rose" else .19,.111)
			if key=="rose": orb("b53438",x,y+.507,z,.097,.083,.086)
		"fish":
			orb("729fb6",x,y+.14,z,.54,.22,.19)
			orb(INK,x+.17,y+.17,z+.076,.045,.045,.04)
		_:
			orb(TRIM,x,y+.16,z,.38,.36,.32)
			post(OAK,x,y+.33,z,.18,.09)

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
	tray.position=Vector3(.229,-.374,-.46)
	tray.create_tween().set_trans(Tween.TRANS_SINE).tween_property(tray,"position:y",-.218,.26)
	tray.scale=Vector3.ONE*.245
	tray.rotation.y=-.35
	tray.rotation.x=.066
	loc(0,0,0)
	piece(WOOD,0,-.044,0,.89,.075,.68)
	piece(OAK,0,0,0,.94,.037,.73)
	produce(key,0,.02,0)
	flush(tray)
	for node in tray.get_children(): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const ART="res://implementations/town_sandbox/art/"
const SURFACE=preload("surface.gdshader")
var library={}
var materials={}
func finish(kind,color):
	var key=str(kind)+color
	if not key in materials:
		var mat=ShaderMaterial.new()
		mat.shader=SURFACE
		mat.set_shader_parameter("tint",Color(color))
		mat.set_shader_parameter("kind",kind)
		materials[key]=mat
	return materials[key]

func pave(x,y,z,w,d,color,kind):
	var m=MeshInstance3D.new()
	m.mesh=PlaneMesh.new()
	m.mesh.size=Vector2(w,d)
	m.material_override=finish(kind,color)
	m.transform=basis_local*Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func house(id):
	var house_root=load(ART+id+".glb").instantiate()
	add_child(house_root)
	house_root.transform=basis_local
	# Match the 2.48 m authored panels to a 2.16 m leaf, lintel at 2.34 m.
	house_root.scale.y=.87
	for m in house_root.find_children("*","MeshInstance3D",true,false):
		m.material_override=finish(0,"ffffff")

# Positive size is overall width/depth, negative is height. Origin on supporting plane.
func item(id,x,y,z,size,yaw=0,parent=self,counter_depth=0.):
	if not library.has(id): library[id]=load(ART+"props/"+id+".glb")
	var root=Node3D.new()
	var model=library[id].instantiate()
	root.add_child(model)
	var bounds=AABB()
	for m in root.find_children("*","MeshInstance3D",true,false):
		for index in m.mesh.get_surface_count():
			var source=m.mesh.surface_get_material(index)
			if not source: continue
			var key=source.resource_name
			if key in PALETTE:
				if not materials.has(key):
					var matte=StandardMaterial3D.new()
					matte.roughness=.92
					matte.albedo_color=Color(PALETTE[key])
					materials[key]=matte
				m.set_surface_override_material(index,materials[key])
		var t=m.transform
		var father=m.get_parent()
		while father!=root:
			t=father.transform*t
			father=father.get_parent()
		var rect=t*m.get_aabb()
		bounds=bounds.merge(rect) if bounds.has_surface() else rect
	var factor=absf(size)/(bounds.size.y if size<0 else maxf(bounds.size.x,bounds.size.z))
	# Horizontal footprint and usable surface are independent for furniture.
	var factors=Vector3.ONE*factor
	var levels={"rugrectangle":.012,"table":.82,"tablecloth":.81,"tableround":.75,"desk":.76,
		"kitchencabinet":.86,"kitchensink":.86,"tablecoffee":.43}
	if id in levels: factors.y=levels[id]/bounds.size.y
	if counter_depth>0.:
		# Meet edge to edge. Match the sink rim to the worktop, not the faucet.
		factors.x=absf(size)/bounds.size.x
		factors.z=counter_depth/bounds.size.z
		if id=="kitchensink": factors.y*=.49/.45
	if id=="benchcushion":
		factors.x=1.62/bounds.size.x
		factors.z=.61/bounds.size.z
	model.position-=bounds.get_center()-Vector3.UP*bounds.size.y*.5
	root.transform=basis_local*Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)).scaled_local(factors),Vector3(x,y,z))
	parent.add_child(root)
	if parent==self and id in ["table","desk","tableround","chest","benchcushion","bedsingle","loungesofa","tablecoffee","bookcaseopen","kitchencabinet","chaircushion","pottedplant","barrel","chair"]:
		var size3=bounds.size*factors
		var shade=ground_shadow(root,Vector2(size3.x+.58,size3.z+.56))
		shade.scale=Vector3.ONE/factors
		shade.position.y=(.049-y)/factors.y
	return bounds.size*factors

const PALETTE={"wood":"a8653f","woodDark":"6d473a","woodBark":"754734","woodBirch":"cfab7a","woodBarkDark":"533632","woodInner":"dfab57",
	"leafsFall":"de7a39","leafsDark":"276551","leafsGreen":"6b9845","grass":"6a9842","plant":"498754","carpet":"914344",
	"carpetWhite":"efc491","carpetDarker":"543141","metal":"264457","colorRed":"d9363f","colorYellow":"fcb932","colorPurple":"855482"}

var shadows={}
func ground_shadow(parent:Node3D,footprint:Vector2,strong=false):
	if not shadows.has(strong):
		var gradient=GradientTexture2D.new()
		gradient.gradient=Gradient.new()
		gradient.gradient.offsets=PackedFloat32Array([0.,.34,.72,1.])
		gradient.gradient.colors=PackedColorArray([Color("311e19bf" if strong else "35251a81"),
			Color("341d1a81" if strong else "35261b67"),Color("341e1522"),Color("341e1500")])
		gradient.fill=GradientTexture2D.FILL_RADIAL
		gradient.fill_from=Vector2(.5,.5)
		gradient.fill_to=Vector2(.98,.5)
		var mat=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture=gradient
		shadows[strong]=mat
	var shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=footprint
	shadow.material_override=shadows[strong]
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)
	return shadow
