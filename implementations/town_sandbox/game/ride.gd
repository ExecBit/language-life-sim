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
var wagon=preload("wagon.gd").new()
var look=Vector2.ZERO
var chase=0.
var acceleration=0.
var gear=1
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
	shape.shape.size=Vector3(1.82,1.54,4.14)
	car.add_child(shape)
	g.map.targets.car=car
	g.map.titles.car="За руль"
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.125,.296,.356,.66)
	glass.roughness=.08
	car.add_child(wagon)
	build_bus(bus)
	bus.hide()
	var loop=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	var noise=RandomNumberGenerator.new()
	noise.seed=1804
	var air=0.
	for i in 16000:
		var t=i*TAU/16000.
		air=lerpf(air,noise.randf_range(-1.,1.),.147)
		var pulse=t*44.+.43*sin(t*12)+.19*sin(t*7.)
		var motor=36.*sin(pulse)+17.*sin(2.*pulse)+9.*sin(3.*pulse)
		motor+=6.*sin(t*22.)+5.*sin(t*177.)+air*(26.+14.*cos(pulse))
		bytes.append(clampi(int(128.+motor),0,255))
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

func build_bus(root):
	var m=g.map
	m.loc(0,0,0)
	var u=1.21
	var length=3.92
	var top=2.84
	var hip=1.32
	var paint="e1a739"
	var roof=3.82
	var center=.0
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
			wheel.position=Vector3(k*u,.378,j*length*.65)
			m.flush(root)
			var radius=.394
			for i in 3:
				var diameter=radius*[2.,1.24,.468][i]
				m.piece(["222732","d8d1b3","344653"][i],i*.062*k,0,0,diameter,.21,diameter,"pole",Vector3(0,0,PI*.5))
			for n in 5: m.orb("929ca0",k*.194,.131*sin(n*TAU/5.),.131*cos(n*TAU/5.),.04,.04,.04)
			m.flush(wheel)
			bus_wheels.append(wheel)
		var count=6
		for i in count+1:
			m.piece(paint,k*(u-.067),(top+hip)*.5,center-roof+2.*roof*i/count,.084,top-hip,.116)
		m.piece("272f34",k*(u+.093),hip+.167,center-roof+.19,.245,.144,.123)
		for i in count:
			m.piece("455871",k*(u-.43),hip+.211,center-roof+(i+.73)*2*roof/count,.59,.509,.175)
			m.piece("533a34",k*(u-.43),hip+.473,center-roof+(i+.73)*2*roof/count,.34,.211,.116)
	m.piece("152c38",0,hip+.06,center-roof+.099,u*1.77,.165,.33)
	m.piece("c99c5c",-.418,hip+.123,center-roof+.343,.41,.074,.053)
	for k in [-1,1]:
		m.piece("1e373f",0,top-.24,k*roof,1.584,.427,.126)
		for i in 3:
			m.piece("ffe297",0 if i==0 else .09,top-.123-i*.099,k*(roof+.072),.284 if i==0 else .067,.063,.029)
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
	look=Vector2.ZERO
	chase=bus.rotation.y if bus_route else car.rotation.y
	gear=1
	if not bus_route and (g.s.d.minute<420 or g.s.d.minute>=1140): wagon.lights(true)
	acceleration=0.
	camera.current=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	hum.play()
	follow()

func route(event):
	if event is InputEventMouseMotion:
		look-=event.relative*deg_to_rad(g.p.MOUSE_SENS)
		look.y=clampf(look.y,-.45,.42)
		look.x=clampf(look.x,-PI,PI)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		look=Vector2.ZERO
	if not event is InputEventKey or event.echo: return
	var code=event.physical_keycode if event.physical_keycode else event.keycode
	keys[code]=event.pressed
	if not event.pressed: return
	if code==KEY_V:
		seats=not seats
		look=Vector2.ZERO
	if code==KEY_L and not bus_route: wagon.lights(not wagon.headlights)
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
			wagon.lights(false)
			wagon.update(0.,0.,steering,false)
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
	g.ui.quiet(g.ui.button(v,"Карта побережья",g.life.region))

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

func road_limit():
	var pos=Vector2(car.position.x,car.position.z)
	if absf(pos.y-Valley.road(pos.x))<4.2: return 17.
	for lane in g.map.lanes:
		for i in range(1,lane.size()):
			if pos.distance_squared_to(Geometry2D.get_closest_point_to_segment(pos,lane[i-1],lane[i]))<10.4: return 10.
	return 5.

func drive(dt):
	var throttle=down(KEY_W)-down(KEY_S)
	var braking=down(KEY_SPACE)>0 or throttle*speed<-.01
	var limit=road_limit()
	var old_speed=speed
	if braking:
		speed=move_toward(speed,0.,dt*14.)
	elif throttle==0:
		speed=move_toward(speed,0.,dt*(1.15+absf(speed)*.089))
	else:
		var pull=6.7 if absf(speed)<9 else 4.1
		speed=move_toward(speed,limit if throttle>0 else -4.7,dt*pull)
	var axis=down(KEY_A)-down(KEY_D)
	var lock_angle=.574/(1.+absf(speed)*.104)
	steering=move_toward(steering,axis*lock_angle,dt*(1.65 if not axis else 1.24))
	var previous=car.rotation.y
	car.rotation.y+=dt*tan(steering)*speed/2.57
	if car.test_move(car.global_transform,Vector3.ZERO,null,.001,true): car.rotation.y=previous
	var delta=-car.basis.z*speed*dt
	if car.position.x+delta.x> -41.14:
		if speed>1: g.ui.message("Пешеходный центр   ·   E выйти")
		speed=0.
	elif car.move_and_collide(delta): speed=0.
	acceleration=lerpf(acceleration,clampf((speed-old_speed)/dt,-12.,7.),1.-exp(-dt*7.))
	wagon.update(dt,speed,steering,braking)
	if speed>13.: gear=3
	elif speed>7.5 and (gear<3 or speed<11.5): gear=2
	elif speed<6.: gear=1
	hum.pitch_scale=lerpf(hum.pitch_scale,.81+absf(speed)*.227/[1.,1.61,2.1][gear-1],1.-exp(-dt*15.))
	hum.volume_db=lerpf(hum.volume_db,-19. if throttle else -25.,1.-exp(-dt*9.))

func follow():
	var riding=not bus_route.is_empty()
	var root=bus if riding else car
	var dt=get_physics_process_delta_time()
	if riding:
		hum.pitch_scale=1.86
		hum.volume_db=-23.
	chase=lerp_angle(chase,root.rotation.y,1.-exp(-dt*9.))
	if seats:
		camera.position=root.to_global(Vector3(-.413,1.32,.187) if not riding else Vector3(.476,2.31,-3.39))
		camera.rotation=Vector3(-.176+look.y,root.rotation.y+look.x,0)
	else:
		var pivot=root.position+Vector3.UP*(3.28 if riding else 1.38)
		var behind=Vector3(0,0,10.96 if riding else 6.63+absf(speed)*.042).rotated(Vector3.UP,chase+look.x)
		var lift=2.63 if riding else 1.87-acceleration*.018
		var dest=pivot+behind+Vector3.UP*(lift-look.y*3.63)
		var query=PhysicsRayQueryParameters3D.create(pivot,dest,1,[car.get_rid()])
		var barrier=car.get_world_3d().direct_space_state.intersect_ray(query)
		camera.position=barrier.position.lerp(pivot,.11) if barrier else dest
		camera.look_at(pivot-behind.normalized()*1.94)
	g.map.focus(root.position)
	g.ui.tip.text=Valley.place(root.position)
	if riding:
		g.ui.aim.text="7   ›   "+Valley.NAMES[bus_route[1]]+"      V   вид       E   доехать"
	else:
		var ratio="R" if speed<-.05 else "D"+str(gear)
		var hints="   ·   L  свет    V  вид    E  выйти" if absf(speed)<.7 else "   ·   Пробел  тормоз    V  вид"
		if seats and absf(speed)>=.7: hints=""
		g.ui.aim.text="%s   %d км/ч"%[ratio,roundi(absf(speed)*3.6)]+("   ☀" if wagon.headlights else "")+hints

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
