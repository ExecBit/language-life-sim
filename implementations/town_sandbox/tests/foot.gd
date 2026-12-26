extends Node
## Opt-in functional run. Use the same input paths and colliders as the player.
## Only read position and state. No placement, teleport, inventory or graph hooks.
var g
var args=OS.get_cmdline_user_args()
var dir=OS.get_environment("LINDENKAI_CAPTURE")
var failed=false
var held={}
var started=0

func run(game):
	g=game
	await delay(1.0)
	started=Time.get_ticks_msec()
	await shot("title")
	await click("Новая игра")
	await delay(.55)
	await layout()
	if not failed: print("PASS on foot ",Time.get_ticks_msec()-started," ms")
	get_tree().quit(int(failed))

func delay(t=.12):
	await get_tree().create_timer(t).timeout

func check(condition,reason):
	if not condition:
		print("FAIL ",reason," at ",g.p.position," ",g.mode)
		failed=true
		get_tree().quit(1)

func shot(title):
	if dir=="" or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var pic=get_viewport().get_texture().get_image()
	pic.save_png(dir.path_join(title+".png"))

func click(prefix):
	await delay(.2)
	for b in g.ui.root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.begins_with(prefix):
			var scroll=b.get_parent()
			while scroll and not scroll is ScrollContainer: scroll=scroll.get_parent()
			if scroll:
				scroll.ensure_control_visible(b)
				await get_tree().process_frame
			await press_at(b.get_global_rect().get_center())
			return
	check(false,"button "+prefix)

func press_at(point):
	var motion=InputEventMouseMotion.new()
	motion.position=point
	get_viewport().push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=point
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		get_viewport().push_input(e,true)
		await get_tree().process_frame

func push(code,down,unicode=0):
	if down: held[code]=true
	else: held.erase(code)
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.unicode=unicode
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(k):
	push(k,true)
	await get_tree().process_frame
	push(k,false)
	await delay(.09)

func turn(t:Vector3,smooth=false):
	var dir3=t-g.p.camera.global_position
	var yaw=atan2(-dir3.x,-dir3.z)
	var pitch=atan2(dir3.y,Vector2(dir3.x,dir3.z).length())
	var diff=Vector2(-angle_difference(g.p.body.rotation.y,yaw),pitch-g.p.head.rotation.x)
	if not g.p.INVERT_Y_AXIS: diff.y*=-1
	var ev=InputEventMouseMotion.new()
	ev.relative=(diff.limit_length(.135) if smooth else diff)/deg_to_rad(g.p.MOUSE_SENS)
	ev.screen_relative=ev.relative
	get_viewport().push_input(ev,true)
	return diff.length()

func face(t):
	for f in 30:
		if turn(t,true)<.005: break
		await get_tree().process_frame
	await delay(.14)

func walk(x,z):
	var target=Vector3(x,1.51,z)
	var start=Time.get_ticks_msec()
	var dist=Vector2(g.p.position.x-x,g.p.position.z-z).length()
	if dist<.35: return
	await face(target)
	push(KEY_W,true)
	var best=dist
	while true:
		await get_tree().physics_frame
		var now=Vector2(g.p.position.x-x,g.p.position.z-z).length()
		if now<.46 or (best<.67 and now>best+.08): break
		best=minf(best,now)
		if Time.get_ticks_msec()-start>dist*530+2700:
			await shot("blocked")
			check(false,"walk to "+str(target))
			return
		turn(target,true)
	push(KEY_W,false)
	await delay(.24)
	if "survey" in args:
		await shot("at_%d_%d"%[x,z])
	print("WALK ",g.p.position.snapped(Vector3.ONE*.1)," → ",x,",",z)

func via(points):
	for pt in points: await walk(pt[0],pt[1])

func layout():
	await shot("arrival")
	await key(KEY_M)
	await shot("chart")
	await key(KEY_ESCAPE)
	await walk(-27,-24)
	await shot("home")
	await walk(-27,-16)
	await face(Vector3(-12,2,-19))
	await shot("lane")
	await walk(-12,-16)
	await face(Vector3(-12,3,-23))
	await shot("schoolfront")
	await walk(-12,-23.7)
	await shot("school")
	if "slice" in args:
		await face(Vector3(-9,1,-29))
		await shot("desk")
		await face(Vector3(-12,1.35,-26))
		await key(KEY_E)
		await delay(.92)
		await shot("ida")
		return
	await via([[-12,-16],[0,-16],[12,-16],[12,-24],[12,-16],[28,-16],[28,-23],[28,-16],[21,-16],[21,-4],[26,-4],[21,-4],[21,5],[12,5],[12,-2],[12,6]])
	await face(Vector3(-7,1,6))
	await shot("south")
	await via([[6,6],[6,22],[16,23],[19,24],[16,24],[16,30]])
	await face(Vector3(-8,4,44))
	await shot("sea")
	await via([[16,23],[6,22],[6,6]])
	await via([[-6,6],[-6,19],[-12,19],[-12,13],[-12,19],[-15,21.15],[-21,21.15],[-27,19],[-27,12],[-27,19],[-35,19],[-35,4.95],[-23,4.95],[-23,-16],[-27,-16]])
