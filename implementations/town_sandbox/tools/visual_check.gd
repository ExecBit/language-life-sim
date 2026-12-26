extends SceneTree
## Only the shared VRMs and an optional ignored local model are loaded.
const Avatar = preload("res://implementations/town_sandbox/visual/avatar.gd")
const Resolver = Avatar.SemanticResolver
const CLIPS := {
	"walk": "Locomotion/walk_forward",
	"wave": "wave_hello",
	"talk": "EmotesSocial/talk_animate_hands",
	"point": "EmotesSocial/point_at_opponent",
	"bow": "bow_greeting"
}
const PROFILES := {
	"A": "res://assets/characters/anna.vrm",
	"B": "res://implementations/town_sandbox/local_models/b.vrm",
	"C": Avatar.FALLBACK_AVATAR_PATH
}
var actors := []
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func show_profile(slot: int, profile: String) -> void:
	if actors[slot]:
		actors[slot].free()
	var actor := Avatar.new()
	actor.avatar_path = PROFILES.get(profile, "res://missing.vrm")
	actor.rotation.y = PI
	actor.position.x = (slot - (actors.size() - 1) * 0.5) * 1.48
	actors[slot] = actor
	root.add_child(actor)
	var skeleton := actor.target_skeleton
	var head := Resolver.find(skeleton,Resolver.HEAD)
	var foot := Resolver.find(skeleton,Resolver.LEFT_FOOT)
	check(head >= 0 and foot >= 0 and is_instance_valid(actor.face_mesh), "humanoid or face missing")
	check(actor.avatar_path_in_use == PROFILES.get(profile, PROFILES.C), "profile mismatch")
	var springs = actor.find_child("VRMSpringBoneController", true, false)
	check(springs != null and springs.skel == skeleton and springs.spring_bone_adapter != null, "spring adapter")
	if springs: print("SPRINGS ", springs.spring_bones.size())
	var height := skeleton.get_bone_global_rest(head).origin.y
	check(height > 1.0 and height < 2.1, "height")
	print("PROFILE ",profile," bones=",skeleton.get_bone_count()," head_y=",height," face=",actor.expression_channels.size())

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png("res://implementations/town_sandbox/.local/" + label + ".png") == OK, "capture")

func run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0,1.05,4.2)
	camera.look_at(Vector3(0,0.93,0))
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 59
	var light := DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees = Vector3(-38,-27,0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.scale = Vector3(5,1,5)
	root.add_child(floor_mesh)
	RenderingServer.set_default_clear_color(Color("547386"))
	actors.resize(3 if ResourceLoader.exists(PROFILES.B) and not "--fallback" in OS.get_cmdline_user_args() else 2)
	show_profile(0,"A")
	show_profile(1,"C")
	if actors.size()==3: show_profile(2,"B")
	await create_timer(1).timeout
	for actor in actors:
		check(actor.target_skeleton.has_node("VRMSpringBoneSimulation"), "native simulation")
	await capture("idle")
	for clip in CLIPS:
		for actor in actors:
			actor.set_emotion("happy")
			actor.play_motion(clip,"res://assets/animations/motifect/" + CLIPS[clip] + ".fbx")
		var duration: float = actors[0].animation_player.current_animation_length
		check(duration > 0.2,"empty clip")
		await create_timer(duration*0.42).timeout
		await capture(clip)
		for actor in actors:
			check(actor.face_mesh.get_blend_shape_value(3) > 0.1, "joy")
			check(actor.active_animation_id == clip, "clip not active")
			actor.fade_expression_to_rest()
		await create_timer(duration*0.58+0.55).timeout
		for actor in actors:
			check(actor.active_animation_id == "standing", "return to idle")
		print("CLIP ",clip," duration=",duration," fps=",Engine.get_frames_per_second())
	show_profile(0,"missing")
	show_profile(1,"A")
	await create_timer(1).timeout
	await capture("swap")
	for actor in actors: actor.free()
	await process_frame
	print("VISUAL failures=",failures)
	quit(1 if failures else 0)
