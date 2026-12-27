extends Node
## A metrology fixture. The input-only route in foot.gd is a separate test.
const EXPECTED={"ida":1.565,"leni":1.535,"mila":1.59,"tom":1.675,"ben":1.655,"nika":1.51,"pia":1.55,"otto":1.70,"eve":1.58,"finn":1.66}
const STATIONS={"mix":.94,"saw":.94,"lessons":.88,"wood":.94,"coffee":.94,"bench":.97}
var failed=false
var game
var out=OS.get_environment("LINDENKAI_CAPTURE")

func _ready():
	probe.call_deferred()

func check(ok,msg):
	if not ok:
		failed=true
		print("FAIL ",msg)

func probe():
	game=preload("../town.tscn").instantiate()
	add_child(game)
	await get_tree().create_timer(.6).timeout
	var actors=game.map.actors
	check(actors.size()==EXPECTED.size(),"cast size")
	for id in EXPECTED:
		if not actors.has(id):
			check(false,id+" missing")
			continue
		var actor=actors[id]
		var sk=actor.target_skeleton
		var bones={}
		check(actor.avatar_path_in_use==actor.avatar_path,id+" profile")
		check(actor.scale.is_equal_approx(Vector3.ONE*actor.scale.y),id+" proportions")
		for n in ["J_Adj_L_FaceEye","J_Adj_R_FaceEye"]:
			var i=sk.find_bone(n)
			if i<0:
				check(false,id+" no "+n)
				continue
			var y=sk.to_global(sk.get_bone_global_rest(i).origin).y-actor.global_position.y
			bones[n]=snappedf(y,.001)
			check(absf(y-EXPECTED[id])<.02,id+" eye height "+str(y))
		print("SIZE ",id," ",JSON.stringify(bones))
		var body=game.map.targets[id]
		var shape=body.get_child(0).shape
		check(absf(body.position.y-shape.size.y*.5-actor.position.y)<.01,id+" collision base")
		check(shape.size.y>EXPECTED[id] and shape.size.y<EXPECTED[id]+.26,id+" collision top")
	var cam=game.p.camera
	print("CAM ",cam.global_position," ",cam.fov)
	check(cam.global_position.y>1.55 and cam.global_position.y<1.68,"player eye")
	for k in STATIONS:
		var shape=game.map.targets[k].get_child(0).shape
		print("HIT ",k," ",shape.size)
		check(absf(shape.size.y-STATIONS[k])<.025,k+" hit height")
	if "stride" in OS.get_cmdline_user_args():
		await measure_stride()
		await measure_faces()
	if out!="" and DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(out)
		await compare()
	await check_counters()
	check_roads()
	var size_checked=actors.size()
	game.queue_free()
	await get_tree().process_frame
	# --fixed-fps can finish the last frames before the audio thread mixes.
	# Let the audio server release playback references after scene removal.
	for tick in 12:
		if DisplayServer.get_name()=="headless": OS.delay_msec(15)
		await get_tree().process_frame
	if not failed: print("PASS scale ",size_checked)
	get_tree().quit(int(failed))

func check_counters():
	# Regression: a busy worker paused out of reach, behind a solid table.
	# Start at each back-room stop, then cast the normal interaction ray from
	# a fixed customer position on the public side, including the rotated shop.
	var map=game.map
	var count=0
	for id in map.Atlas.FACES:
		var actor=map.actors[id]
		var body=map.targets[id]
		var point=map.PEOPLE[id]
		var home=Vector3(point[0],actor.position.y,point[1])
		var rot=map.Atlas.frame(map.Atlas.FACES[id]).basis
		var customer=home+rot*Vector3(0,.76,2.52)
		for stop in map.PATHS[id].size():
			var coords=map.PATHS[id][stop]
			actor.position=home+rot*Vector3(coords[0],0,coords[1])
			body.position=actor.position+Vector3.UP*actor.standing_height*.5
			actor.rotation.y=rot.get_euler().y
			map.habits[id].working=true
			map.habits[id].stop=1+2*stop
			map.habits[id].move=false
			for tick in 360: map.focus(customer,1./60)
			await get_tree().physics_frame
			check(actor.position.distance_to(home)<.06,id+" return to counter")
			var eye=customer+Vector3.UP*.8
			var target=body.global_position+Vector3.UP*.34
			var ray=PhysicsRayQueryParameters3D.create(eye,eye+eye.direction_to(target)*game.ray.target_position.length(),game.ray.collision_mask)
			var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
			check(hit.get("collider")==body,id+" reach customer side "+str(stop))
			count+=1
	print("COUNTERS ",count)

func capture(key):
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(out.path_join(key+".png"))==OK,"capture "+key)

func compare():
	var cam=Camera3D.new()
	add_child(cam)
	cam.fov=game.p.camera.fov
	game.ui.hide()
	for hour in [10,20]:
		game.s.d.minute=hour*60
		game.map.refresh(game.s)
		for id in EXPECTED:
			var a=game.map.actors[id]
			var front=Vector3.LEFT if id=="tom" else Vector3.BACK
			game.map.focus(a.position+front*2.35)
			a.rotation.y=atan2(-front.x,-front.z)
			cam.current=true
			cam.position=a.position+front*2.35+Vector3.UP*1.56
			cam.look_at(a.position+Vector3.UP*.99)
			await get_tree().create_timer(.23).timeout
			await capture("%d-%s"%[hour,id])
			cam.position=a.position+front*1.24+Vector3.UP*(a.eye_height+.035)
			cam.look_at(a.position+Vector3.UP*(a.eye_height-.13))
			await capture("%d-%s-close"%[hour,id])

var samples={}
var frame_number=0

func measure_stride():
	# Sample the modifier's applied pose, before Godot restores the base tracks.
	for id in game.map.actors:
		var actor=game.map.actors[id]
		actor.process_mode=PROCESS_MODE_INHERIT
		samples[id]=[]
		actor.play_motion("stride",game.map.MOTIONS+"Locomotion/walk_forward.fbx")
		actor.rig_skeleton.get_node("TownRetarget").modification_processed.connect(sample.bind(id,actor))
	for tick in 117:
		frame_number=tick
		await get_tree().process_frame
	for id in samples:
		var actor=game.map.actors[id]
		actor.rig_skeleton.get_node("TownRetarget").modification_processed.disconnect(sample.bind(id,actor))
		var speeds=[]
		var peak=0.
		var old=[]
		for row in samples[id]:
			peak=maxf(peak,absf(minf(row[0],row[2])))
			if old:
				var k=1 if row[0]<row[2] else 3
				speeds.append((row[k]-old[k])*60.)
			old=row
		if speeds.size()<70:
			check(false,id+" short stride sample")
			continue
		speeds.sort()
		var speed=speeds[speeds.size()/2]
		print("STRIDE ",id," n ",samples[id].size()," heel/toe m ",peak," contact m/s ",speed," pace ",actor.pace)
		check(peak<.015,id+" support height")
		check(absf(speed-actor.pace)<.075,id+" contact speed (use --fixed-fps 60)")
		game.map.rest(actor)

func measure_faces():
	# Sample the actual imported morphs, including a blink during a smile.
	var peaks={}
	for id in game.map.actors:
		var actor=game.map.actors[id]
		if not actor.avatar_path_in_use.contains("/art/residents/"): continue
		if actor.syllable!=6 or actor.blink!=0 or actor.expression_channels.size()!=7:
			check(false,id+" expression channels")
			continue
		actor.process_mode=PROCESS_MODE_INHERIT
		actor.set_emotion("happy")
		actor.blink_due=.46
		actor.play_motion("talk",game.map.MOTIONS+"EmotesSocial/talk_animate_hands.fbx")
		peaks[id]=Vector2.ZERO
	for tick in 96:
		await get_tree().process_frame
		for id in peaks:
			var face=game.map.actors[id].face_mesh
			var mouth=face.get_blend_shape_value(6)
			var lid=face.get_blend_shape_value(0)
			peaks[id]=Vector2(maxf(peaks[id].x,mouth),maxf(peaks[id].y,lid))
	for id in peaks:
		var actor=game.map.actors[id]
		check(peaks[id].x>.5,id+" mouth movement")
		check(peaks[id].y>.5 and peaks[id].y<.7,id+" blink with smile")
		check(is_zero_approx(actor.face_mesh.get_blend_shape_value(6)),id+" mouth did not settle")
		actor.set_emotion("neutral")
		game.map.rest(actor)
	print("FACES ",peaks.size())

func sample(id,a):
	if frame_number<36: return
	var t=a.target_skeleton
	var row=[]
	for side in ["L","R"]:
		var foot=t.find_bone("J_Bip_"+side+"_Foot")
		var toe=t.find_bone("J_Bip_"+side+"_ToeBase")
		if foot<0 or toe<0: return
		var pos=t.get_bone_global_pose(foot).origin
		var point=t.get_bone_global_pose(toe).origin
		row.append(minf(pos.y-t.get_bone_global_rest(foot).origin.y,point.y-t.get_bone_global_rest(toe).origin.y)*a.scale.y)
		row.append(pos.z*a.scale.z)
	samples[id].append(row)

# Probe real colliders rather than testing only a diagram of the roads.
func check_roads():
	var space=game.get_world_3d().direct_space_state
	var query=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=1
	query.exclude=[game.ride.car.get_rid(),game.p.get_rid()]
	query.shape=BoxShape3D.new()
	query.shape.size=Vector3(2.16,1.52,4.23)
	var points=0
	var seen={}
	var roads=game.map.lanes.duplicate()
	for k in [-1,1]:
		var highway=[]
		for x in range(-1742,-41):
			highway.append(Vector2(x,game.Valley.road(x)+1.78*k))
		roads.append(highway)
	for road in roads:
		for i in range(1,road.size()):
			var dir=road[i]-road[i-1]
			var steps=ceili(dir.length())
			for n in steps:
				var at=road[i-1].lerp(road[i],float(n)/steps)
				query.transform=Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.y)),Vector3(at.x,.86,at.y))
				for hit in space.intersect_shape(query,4):
					if hit.collider in seen: continue
					seen[hit.collider]=true
					check(false,"road "+str(at)+" blocked by "+str(hit.collider.position))
				points+=1
	print("ROAD samples ",points," obstacles ",seen.size())
