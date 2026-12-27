extends Node
## Opt-in release smoke test. Only its disposable slot is touched. No inference.
var game
var failed=false

func check(condition,label):
	print("CHECK " if condition else "FAIL ",label)
	if not condition: failed=true

func key(code,pressed):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	await get_tree().process_frame

func click(prefix):
	await get_tree().create_timer(.35).timeout
	for b in game.ui.main.find_children("*","Button",true,false):
		if not b.text.begins_with(prefix): continue
		var scroll=b.get_parent()
		while scroll and not scroll is ScrollContainer: scroll=scroll.get_parent()
		if scroll:
			scroll.ensure_control_visible(b)
			await get_tree().process_frame
		var point=b.get_global_rect().get_center()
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
		return
	check(false,"button "+prefix)

func run(g):
	game=g
	await get_tree().create_timer(1.25).timeout
	var args=OS.get_cmdline_user_args()
	if "return" in args:
		await click("Продолжить")
		check(g.mode=="walk" and g.p.position.z<g.map.Atlas.START.z-.7,"continue after process exit")
		check(g.ui.talk.cloud.available,"connection after process exit")
		if not failed:
			cleanup()
			print("PASS fresh process")
		get_tree().quit(int(failed))
		return
	if "depart" in args and FileAccess.file_exists(g.slot):
		check(false,"relaunch slot exists, run return first")
		get_tree().quit(1)
		return
	await click("Новая игра")
	check(g.active and g.mode=="walk","new game")
	var pos=g.p.position
	await key(KEY_W,true)
	await get_tree().create_timer(.55).timeout
	await key(KEY_W,false)
	await get_tree().create_timer(.55).timeout
	check(g.p.position.z<pos.z-.7 and g.p.is_on_floor(),"W and floor")
	var frames=[]
	var start=Time.get_ticks_usec()
	var prev=start
	while Time.get_ticks_usec()-start<5000000:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		frames.append((now-prev)/1000.0)
		prev=now
	frames.sort()
	var mem=FileAccess.open("/proc/self/status",FileAccess.READ)
	var rss="unknown"
	if mem:
		for i in 50:
			var line=mem.get_line()
			if line.begins_with("VmRSS:"):
				rss=line
				break
	var c=g.ui.talk.cloud
	print("MEASURE ",get_window().size," fps ",1000000.0*frames.size()/(prev-start)," p95 ms ",frames[int(frames.size()*.95)]," ",rss," ",c.model)
	check(c.available,"connected plan")
	await key(KEY_ESCAPE,true)
	await key(KEY_ESCAPE,false)
	await click("Сохранить")
	check(FileAccess.file_exists(g.slot),"save %.2f ms"%g.save_ms)
	if "depart" in args:
		if not failed:
			await key(KEY_ESCAPE,true)
			await key(KEY_ESCAPE,false)
			await click("Выйти с сохранением")
		if failed: get_tree().quit(1)
		return
	pos=g.p.position
	g.menu(true)
	await click("Продолжить")
	check(g.mode=="walk" and g.p.position.distance_to(pos)<.2,"continue")
	print("TEST profile ",g.map.actors.leni.avatar_path_in_use.get_file())
	cleanup()
	if not failed: print("PASS local build")
	get_tree().quit(int(failed))

func cleanup():
	for path in [game.slot,game.slot+".bak",game.slot+".new"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
