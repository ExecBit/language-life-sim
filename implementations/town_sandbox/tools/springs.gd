extends SceneTree
## The 4.7.1 editor can import the VRM 0 mesh without the VRM post-import hook.
## Prepare just its controller with the project's parser, using unchanged glTF rest poses.
const Setup = preload("res://addons/vrm/importer/v0/vrm_spring_bone_controller_setup.gd")
const PATHS := ["res://assets/characters/anna.vrm", "res://assets/characters/fallback.vrm"]
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var paths=PATHS.duplicate()
	var directory="res://implementations/town_sandbox/local_models/"
	if DirAccess.dir_exists_absolute(directory):
		for file in DirAccess.get_files_at(directory):
			if file.ends_with(".vrm"): paths.append(directory+file)
	for path in paths:
		if not FileAccess.file_exists(path): continue
		if FileAccess.file_exists("res://implementations/town_sandbox/.local/"+FileAccess.get_sha256(path)+".scn"): continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
		if doc.append_from_file(path, state, 8) != OK:
			quit(1)
			return
		var model := doc.generate_scene(state)
		var skeleton := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var bases: Array[Basis] = []
		bases.resize(skeleton.get_bone_count())
		bases.fill(Basis.IDENTITY)
		var controller := Node3D.new()
		controller.name = "VRMSpringBoneController"
		model.add_child(controller)
		Setup.parse_spring_bone_controller(controller,state.json.extensions.VRM,state,skeleton,bases,true)
		var packed := PackedScene.new()
		var dest := "res://implementations/town_sandbox/.local/" + FileAccess.get_sha256(path) + ".scn"
		if controller.get("spring_bones").is_empty() or packed.pack(controller) != OK or ResourceSaver.save(packed,dest) != OK:
			quit(1)
			return
		print("Prepared ",path.get_file()," ",controller.get("spring_bones").size())
		model.free()
	quit()
