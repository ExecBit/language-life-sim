extends Camera3D
## Detached from the character controller. Never move a saved body into a wall.
const Valley=preload("../data/valley.gd")
var g
var held={}
var gain=1.

func start(game):
	g=game
	if not g.life.debug: return
	g.freeze("flight")
	held.clear()
	fov=g.p.camera.fov
	near=.035
	global_transform=g.p.camera.global_transform
	current=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	g.ui.hud.show()
	g.ui.cross.show()
	g.ui.aim.show()
	g.ui.aim.text="WASD   полёт     E / Q   высота     Shift   быстрее     Колесо   скорость     F9   посадка     Esc   назад"

func route(event):
	if event is InputEventMouseMotion:
		var motion=event.relative*deg_to_rad(g.p.MOUSE_SENS)
		rotation=Vector3(clampf(rotation.x-motion.y,-1.553,1.553),rotation.y-motion.x,0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: gain=minf(4.,gain*1.35)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: gain=maxf(.125,gain/1.35)
	elif event is InputEventKey and not event.echo:
		var key=event.physical_keycode if event.physical_keycode else event.keycode
		held[key]=event.pressed
		if event.pressed and key in [KEY_ESCAPE,KEY_F8,KEY_F9]:
			finish(key==KEY_F9)
			if key==KEY_F8: g.life.developer()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: held.clear()

func down(code):
	return 1. if held.get(code,false) else 0.

func _process(dt):
	if g==null or g.mode!="flight": return
	var dir=basis*Vector3(down(KEY_D)-down(KEY_A),0,down(KEY_S)-down(KEY_W))
	dir.y+=maxf(down(KEY_E),down(KEY_SPACE))-maxf(down(KEY_Q),down(KEY_CTRL))
	var speed=(52. if down(KEY_SHIFT) else 8.)*gain
	position+=dir.normalized()*speed*minf(dt,.06)
	position=position.clamp(Vector3(-1850,-80,-280),Vector3(178,320,387))
	g.map.focus(position,dt)
	g.ui.tip.text="NOCLIP    %d м/с    ·    высота %.1f м"%[roundi(speed),position.y]

func landing():
	var q=Vector3(position.x,.83,position.z)
	if not Valley.contains(q): return null
	if q.x< -39. and (q.z<Valley.inland(-q.x)+.52 or q.z>Valley.edge(-q.x)-.52): return null
	var space=get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.create(q+Vector3.UP*.15,q-Vector3.UP*1.15,1)
	var hit=space.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y)>.12 or hit.normal.y<.92: return null
	var probe=PhysicsShapeQueryParameters3D.new()
	probe.collision_mask=3
	probe.shape=CapsuleShape3D.new()
	probe.shape.radius=.414
	probe.shape.height=1.57
	probe.transform=Transform3D(Basis.IDENTITY,q)
	if not space.intersect_shape(probe,1).is_empty(): return null
	return q

func finish(place):
	held.clear()
	var pad=landing() if place else null
	g.p.camera.current=true
	if pad!=null:
		g.p.position=pad
		g.p.body.rotation.y=rotation.y
		g.p.head.rotation.x=clampf(rotation.x,-1.2,1.2)
	g.p.velocity=Vector3.ZERO
	g.walk()
	if place and pad==null: g.ui.message("Здесь нельзя встать. Вернулись в точку взлёта.")
