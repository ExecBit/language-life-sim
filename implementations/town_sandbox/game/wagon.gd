extends Node3D
# All four mesh assemblies use the same local origin and scale as the physics body.
var wheels=[]
var helm=preload("../art/helm.glb").instantiate()
var needle=Node3D.new()
var lamps=[]
var headlights=false
var rotation_angle=0.
var brakes=StandardMaterial3D.new()
var reverse=StandardMaterial3D.new()
var beam=StandardMaterial3D.new()

func lens(material,color,at,size,round_lens=false):
	var node=MeshInstance3D.new()
	if round_lens:
		node.mesh=CylinderMesh.new()
		node.mesh.bottom_radius=size.x*.5
		node.mesh.top_radius=size.x*.5
		node.mesh.radial_segments=16
		node.mesh.height=size.z
		node.rotation.x=PI*.5
	else:
		node.mesh=BoxMesh.new()
		node.mesh.size=size
	node.position=at
	node.material_override=material
	material.albedo_color=Color(color)
	material.emission_enabled=true
	material.emission=Color(color)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

var enamel=ShaderMaterial.new()
func paint(root):
	for child in root.find_children("*","MeshInstance3D",true,false):
		child.material_override=enamel

func _ready():
	enamel.shader=preload("../visual/enamel.gdshader")
	var body=preload("../art/tourer.glb").instantiate()
	add_child(body)
	paint(body)
	var glazing=preload("../art/glazing.glb").instantiate()
	add_child(glazing)
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.19,.42,.49,.21)
	for pane in glazing.find_children("*","MeshInstance3D",true,false):
		pane.material_override=glass
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in [-1,1]:
		for z in [-1.285,1.285]:
			var wheel=preload("../art/roadwheel.glb").instantiate()
			add_child(wheel)
			paint(wheel)
			wheel.position=Vector3(k*.792,.319,z)
			wheels.append(wheel)
		var light=SpotLight3D.new()
		light.position=Vector3(k*.615,.698,-2.116)
		light.rotation=Vector3(-.093,-k*.071,0)
		light.spot_range=34.
		light.light_energy=3.1
		light.spot_angle=28.
		light.light_color=Color("ffe7b5")
		light.hide()
		add_child(light)
		lamps.append(light)
		lens(beam,"ffe2a8",Vector3(k*.615,.698,-2.065),Vector3(.219,.219,.009),true)
		lens(brakes,"d32415",Vector3(k*.692,.688,2.091),Vector3(.204,.125,.01))
		lens(reverse,"ebc38a",Vector3(k*.692,.581,2.091),Vector3(.204,.061,.01))
	var hub=Node3D.new()
	add_child(hub)
	hub.position=Vector3(-.418,.858,-.329)
	hub.rotation.x=-.44
	hub.add_child(helm)
	paint(helm)
	add_child(needle)
	needle.position=Vector3(-.418,.992,-.441)
	var pointer=lens(StandardMaterial3D.new(),"ff6026",Vector3(0,.039,0),Vector3(.006,.094,.005))
	pointer.reparent(needle,false)
	update(0.,0.,0.,false)

func lights(enabled):
	headlights=enabled
	for lamp in lamps: lamp.visible=enabled
	beam.emission_energy_multiplier=1.8 if enabled else .08

func update(dt,speed,steer,braking):
	rotation_angle=fposmod(rotation_angle-speed*dt/.322,TAU)
	for w in wheels:
		w.rotation=Vector3(rotation_angle,steer if w.position.z<0 else 0.,0.)
	helm.rotation.z=steer*3.6
	needle.rotation.z=2.285-4.57*absf(speed)*3.6/120.
	brakes.emission_energy_multiplier=2.3 if braking else .43 if headlights else .02
	reverse.emission_energy_multiplier=1.6 if speed<-.08 else 0.
