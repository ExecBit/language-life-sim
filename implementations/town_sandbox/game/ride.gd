extends Node
const Valley=preload("../data/valley.gd")
var g
var car=CharacterBody3D.new()
var bus=Node3D.new()
var camera=Camera3D.new()
var speed=0.
var steering=0.
var seats=false
var bus_route=[]
var progress=0.
var keys={}
var wheel_nodes=[]
var bus_wheels=[]
var hum=AudioStreamPlayer.new()
var glass=StandardMaterial3D.new()

func setup(game):
	g=game
	add_child(car)
	add_child(bus)
	add_child(camera)
	add_child(hum)
	camera.fov=65
	camera.near=.042
	car.position=Valley.CAR
	car.rotation.y=PI*.5
	car.collision_layer=3
	car.collision_mask=1
	car.set_meta("key","car")
	var shape=CollisionShape3D.new()
	shape.position.y=.79
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.82,1.51,3.98)
	car.add_child(shape)
	g.map.targets.car=car
	g.map.titles.car="За руль"
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.125,.296,.356,.66)
	glass.roughness=.08
	build(car,false)
	build(bus,true)
	bus.hide()
	var loop=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	for i in 16000:
		var t=i*TAU/16000.
		bytes.append(clampi(int(128.+36.*sin(44*t+.43*sin(t*12))+17.*sin(88*t)+9.*sin(132*t)),0,255))
	loop.data=bytes
	loop.mix_rate=16000
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=16000
	hum.stream=loop
	hum.volume_db=-23.

func window_panel(root,at,yaw,width,h):
	var surface=MeshInstance3D.new()
	surface.mesh=QuadMesh.new()
	surface.mesh.size=Vector2(width,h)
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.position=at
	surface.rotation.y=yaw
	surface.material_override=glass
	root.add_child(surface)

func build(root,coach):
	var m=g.map
	m.loc(0,0,0)
	var u=1.21 if coach else .89
	var length=3.92 if coach else 1.98
	var top=2.84 if coach else 1.655
	var hip=1.32 if coach else .94
	var paint="e1a739" if coach else "287477"
	var roof=3.82 if coach else 1.32
	var center=.0 if coach else .36
	m.piece("293637",0,.361,0,u*1.88,.18,length*1.95)
	m.piece(paint,0,(.39+hip)*.5,0,u*2,hip-.39,length*2.)
	m.piece("f5e1b5",0,top,center,u*2,.115,roof*2.08)
	m.piece("1a333d",0,hip+.039,-length+.153,1.44,.08,.28)
	for k in [-1,1]:
		var z=length*k
		window_panel(root,Vector3(0,(top+hip)*.5,center+roof*k),0. if k==1 else PI,u*2-.094,top-hip)
		window_panel(root,Vector3((u-.065)*k,(top+hip)*.5,center),PI*.5*k,roof*2,top-hip)
		m.piece("374046",k*(u-.068),hip+.04,center,.092,.057,roof*2.1)
		m.piece(paint,0,top-.061,center+roof*k,u*1.967,.083,.086)
		if not coach:
			m.piece("273f42",k*.563,top+.102,center,.052,.082,roof*1.75)
			m.piece("273f42",0,top+.14,center+k*.754,1.392,.07,.07)
			m.piece("ffe8a6",k*.863,.773,0,.066,.059,3.985)
			m.piece("183439",k*.891,.48,0,.048,.065,3.976)
			m.piece("435362",k*.958,.523,1.31,.1,.049,.696)
			m.piece("435362",k*.958,.523,-1.31,.1,.049,.696)
		m.piece("435362",0,.416,z,u*2.07,.15,.166)
		m.piece("f9ecc6",0,.482,z*1.046,.53,.129,.054)
		m.piece("1a3641",0,.721,z,.864,.232,.057)
		for j in [-1,1]:
			m.piece("fff2bd" if k<0 else "ea4429",j*u*.767,.721,z,.319,.206,.098)
			m.piece("2d444a",j*(u+.037),hip-.113,k*length*.361,.045,.045,.198)
			m.piece("e2d9bf",u*k,.556,0,.048,.077,length*1.96)
			m.piece("244348",u*k,hip-.19,0,.051,.041,length*2.)
			var wheel=Node3D.new()
			root.add_child(wheel)
			wheel.position=Vector3(k*u,.378 if coach else .319,j*length*.65)
			m.flush(root)
			var radius=.394 if coach else .328
			for i in 3:
				var diameter=radius*[2.,1.24,.468][i]
				m.piece(["222732","d8d1b3","344653"][i],i*.062*k,0,0,diameter,.21,diameter,"pole",Vector3(0,0,PI*.5))
			for n in 5: m.orb("929ca0",k*.194,.131*sin(n*TAU/5.),.131*cos(n*TAU/5.),.04,.04,.04)
			m.flush(wheel)
			if not coach: wheel_nodes.append(wheel)
			else: bus_wheels.append(wheel)
		var count=6 if coach else 2
		for i in count+1:
			m.piece(paint,k*(u-.067),(top+hip)*.5,center-roof+2.*roof*i/count,.084,top-hip,.116)
		m.piece("272f34",k*(u+.093),hip+.167,center-roof+.19,.245,.144,.123)
		for i in count:
			m.piece("7c4331" if not coach else "455871",k*(u-.43),hip+.211,center-roof+(i+.73)*2*roof/count,.59,.509,.175)
			m.piece("533a34",k*(u-.43),hip+.473,center-roof+(i+.73)*2*roof/count,.34,.211,.116)
	m.piece("152c38",0,hip+.06,center-roof+.099,u*1.77,.165,.33)
	m.piece("c99c5c",-.418,hip+.123,center-roof+.343,.41,.074,.053)
	if coach:
		for k in [-1,1]:
			m.piece("1e373f",0,top-.24,k*roof,1.584,.427,.126)
			for i in 3:
				m.piece("ffe297",0 if i==0 else .09,top-.123-i*.099,k*(roof+.072),.284 if i==0 else .067,.063,.029)
	else:
		for i in 34:
			m.orb("192c31",-.418+.166*cos(TAU*i/34),1.107+.166*sin(TAU*i/34),-.621,.047,.049,.047)
		m.piece("1a2529",-.418,1.114,-.632,.327,.055,.057)
		m.piece("c0915a",-.418,1.114,-.592,.129,.072,.036)
		for j in [-1,1]:
			m.piece("f7c472",-.418+j*.092,1.117,-.724,.103,.119,.078,"pole",Vector3(PI/2,0,0))
		m.piece("193439",0,1.532,-.87,.346,.096,.068)
	m.flush(root)

func restore():
	var a=g.s.d.car
	car.position=Valley.CAR if not a else Vector3(a[0],.04,a[1])
	car.rotation.y=PI*.5 if not a else a[2]

func remember():
	g.s.d.car=[car.position.x,car.position.z,car.rotation.y]

func begin():
	g.freeze("ride")
	g.ui.hud.show()
	g.ui.aim.show()
	g.ui.cross.hide()
	keys.clear()
	speed=0.
	steering=0.
	camera.current=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	hum.play()
	follow()

func route(event):
	if not event is InputEventKey or event.echo: return
	var code=event.physical_keycode if event.physical_keycode else event.keycode
	keys[code]=event.pressed
	if not event.pressed: return
	if code==KEY_V: seats=not seats
	if code in [KEY_E,KEY_ESCAPE]:
		if bus_route: finish_bus()
		elif absf(speed)<.7 or code==KEY_ESCAPE: park()
		else: g.ui.message("Сначала остановитесь   ·   Пробел")

func stop():
	hum.stop()
	bus.hide()
	g.ui.cross.show()
	g.p.camera.current=true
	g.p.velocity=Vector3.ZERO
	g.walk()

func park():
	speed=0.
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=CapsuleShape3D.new()
	q.shape.radius=.414
	q.shape.height=1.56
	q.collision_mask=1
	var space=car.get_world_3d().direct_space_state
	for offset in [Vector3(-1.59,0,0),Vector3(1.59,0,0),Vector3(0,0,2.77),Vector3(0,0,-2.77)]:
		var p=car.to_global(offset)
		p.y=.839
		q.transform=Transform3D(Basis.IDENTITY,p)
		if Valley.contains(p) and space.intersect_shape(q,1).is_empty():
			g.p.position=p
			g.p.body.rotation.y=atan2(p.x-car.position.x,p.z-car.position.z)
			g.p.head.rotation.x=-.26
			remember()
			stop()
			return
	g.ui.message("Нет места для выхода. Отъедьте на пару метров.")

func timetable(index):
	var v=g.page(Valley.NAMES[index]+"   ·   Автобус 7")
	g.ui.line(v,"Бесплатный рейс каждые полчаса с 06 до 22. Сейчас "+Valley.time(g.s.d.minute),18)
	for dest in 3:
		if dest==index: continue
		var t=Valley.trip(g.s.d.minute,index,dest)
		var day="завтра   " if t[2] else ""
		g.ui.button(v,Valley.NAMES[dest]+"      "+day+Valley.time(t[0])+"   →   "+Valley.time(t[0]+t[1]),depart.bind(index,dest,t))
	g.ui.quiet(g.ui.button(v,"Карта долины",g.life.region))

func depart(origin,dest,t):
	if t[2]: g.s.advance(1320-g.s.d.minute)
	g.s.advance(t[0]-g.s.d.minute)
	g.sync()
	bus_route=[origin,dest,t[0],t[1]]
	progress=0.
	bus.show()
	seats=false
	update_bus(0.)
	begin()

func update_bus(delta):
	for wheel in bus_wheels: wheel.rotation.x-=delta*23./.394
	var a=Valley.STOPS[bus_route[0]]
	var b=Valley.STOPS[bus_route[1]]
	progress=minf(1.,progress+delta*23./absf(a-b))
	var x=lerpf(a,b,progress)
	var sign_x=signf(b-a)
	bus.position=Vector3(x,.049,Valley.road(x)+1.81*sign_x)
	bus.rotation.y=atan2(-sign_x,Valley.road(x)-Valley.road(x+sign_x))
	var now=bus_route[2]+floori(bus_route[3]*progress)
	if now!=g.s.d.minute:
		g.s.advance(now-g.s.d.minute)
		g.ui.bar.update_clock(g.s.d.day,now,g.s.d.coins)
	if progress>=1: finish_bus()

func finish_bus():
	var dest=bus_route[1]
	g.s.advance(bus_route[2]+bus_route[3]-g.s.d.minute)
	g.p.position=Vector3(Valley.STOPS[dest],.83,-11.92)
	g.p.body.rotation.y=0
	g.p.head.rotation.x=.021
	bus_route=[]
	stop()
	g.ui.message(Valley.NAMES[dest]+"   ·   "+Valley.time(g.s.d.minute))

func down(key):
	return 1. if keys.get(key,false) else 0.

func drive(dt):
	var throttle=down(KEY_W)-down(KEY_S)
	var across=absf(car.position.z-Valley.road(car.position.x))
	var limit=17. if across<4.2 and car.position.x< -40 else 6.
	speed=move_toward(speed,0. if down(KEY_SPACE) or throttle==0 else (limit if throttle>0 else -5.),dt*(14. if down(KEY_SPACE) else 3.2 if throttle==0 else 6.7))
	steering=move_toward(steering,(down(KEY_A)-down(KEY_D))*.55,dt*1.9)
	var previous=car.rotation.y
	car.rotation.y+=dt*steering*speed/(2.39+absf(speed)*.27)
	if car.test_move(car.global_transform,Vector3.ZERO,null,.001,true): car.rotation.y=previous
	var delta=-car.basis.z*speed*dt
	if car.position.x+delta.x> -41.14:
		if speed>1: g.ui.message("Пешеходный центр   ·   E выйти")
		speed=0.
	elif car.move_and_collide(delta): speed=0.
	for wheel in wheel_nodes: wheel.rotation.x-=speed*dt/.328
	hum.pitch_scale=.88+absf(speed)*.112

func follow():
	var riding=not bus_route.is_empty()
	var root=bus if riding else car
	if riding: hum.pitch_scale=1.86
	if seats:
		camera.position=root.to_global(Vector3(-.413,1.403,.047) if not riding else Vector3(.476,2.31,-3.39))
		camera.rotation=Vector3(-.094,root.rotation.y,0)
	else:
		var pivot=root.position+Vector3.UP*(3.28 if riding else 1.93)
		var dest=root.to_global(Vector3(0,5.91 if riding else 3.56,10.96 if riding else 6.78))
		var query=PhysicsRayQueryParameters3D.create(pivot,dest,1,[car.get_rid()])
		var barrier=car.get_world_3d().direct_space_state.intersect_ray(query)
		camera.position=barrier.position.lerp(pivot,.11) if barrier else dest
		camera.look_at(pivot-root.basis.z*3.06)
	g.map.focus(root.position)
	g.ui.tip.text=Valley.place(root.position)
	g.ui.aim.text=("7   ›   "+Valley.NAMES[bus_route[1]]+"      V   вид       E   доехать") if riding else ("%d км/ч     WASD   ехать     Пробел   тормоз     V   вид     E   выйти"%roundi(absf(speed)*3.6))

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		keys.clear()
		speed=0.

func _physics_process(dt):
	if g==null or g.mode!="ride": return
	if bus_route: update_bus(dt)
	else:
		drive(dt)
		g.elapsed+=dt
		if g.elapsed>5.:
			g.s.advance(1)
			g.elapsed=0.
			g.map.refresh(g.s)
			g.ui.bar.update_clock(g.s.d.day,g.s.d.minute,g.s.d.coins)
	if g.mode=="ride": follow()
