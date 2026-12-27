extends SceneTree
## Personal rendering test. Only writes into ignored local review directory.
const Quay=preload("../visual/wardrobe.gd")
const Avatar=preload("../visual/avatar.gd")
const Book=preload("../data/town.gd")
var out=OS.get_environment("LINDENKAI_CAPTURE")
var lineup=[]
var camera
var view

func _initialize(): run.call_deferred()

func photo(id):
	await RenderingServer.frame_post_draw
	var pic=view.get_texture().get_image()
	pic.save_png(out.path_join("cast-"+id+".png"))

func run():
	if out.is_empty(): out="res://implementations/town_sandbox/.local/review/"
	DirAccess.make_dir_recursive_absolute(out)
	view=SubViewport.new()
	view.size=Vector2i(2048,520)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	camera=Camera3D.new()
	view.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.19
	camera.position=Vector3(0,1.02,6)
	var scene=WorldEnvironment.new()
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.51
	env.ambient_light_color=Color("ecf2ff")
	scene.environment=env
	view.add_child(scene)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-37,25,0)
	sun.light_energy=.45
	view.add_child(sun)
	RenderingServer.set_default_clear_color(Color("89a9ab"))
	for id in Book.PEOPLE:
		var a=Avatar.new()
		a.role=id
		var profile=Book.PEOPLE[id][7]
		a.avatar_path=Quay.PROFILES.get(profile,"res://implementations/town_sandbox/local_models/"+profile+".vrm")
		a.position.x=(lineup.size()-3.5)*1.047
		a.rotation.y=PI
		view.add_child(a)
		a.fit_stature(Quay.EYES[id])
		if a.avatar_path!=a.avatar_path_in_use:
			print("FAIL missing ",profile)
			quit(1)
			return
		lineup.append(a)
		print("MODEL ",id," ",profile," ",a.expression_channels.size()," ",a.blink)
	await create_timer(.85).timeout
	await photo("standing")
	for task in ["stride","talk","work","turn","thanks"]:
		for i in lineup.size():
			var a=lineup[i]
			var id=Book.PEOPLE.keys()[i]
			var clip={"stride":"Locomotion/walk_forward","talk":"EmotesSocial/talk_animate_hands",
				"work":Quay.ACTIONS[id],"turn":"idle","thanks":"bow_greeting"}[task]
			if task=="turn":
				a.play_motion("standing","")
				a.create_tween().tween_property(a,"rotation:y",PI*.5,.92)
			else:
				if task=="thanks":
					a.create_tween().tween_property(a,"rotation:y",PI,.45)
				a.play_motion(task,Quay.MOTIONS+clip+".fbx")
			a.set_emotion("happy" if task=="thanks" else "curious" if task=="talk" else "neutral")
		for n in 4:
			await create_timer(.29).timeout
			await photo(task+str(n))
	print("PASS rendered ",lineup.size())
	quit()
