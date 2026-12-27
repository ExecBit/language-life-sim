# Adapted from Communication Lab 9974b969, game/characters/.
extends Node3D
const SemanticResolver = preload("res://implementations/town_sandbox/visual/semantic_bone_resolver.gd")
const MirrorRetarget = preload("res://implementations/town_sandbox/visual/lab_mirror_retarget.gd")
const IDLE_CLIP: PackedScene = preload("res://assets/animations/motifect/Locomotion/idle_neutral.fbx")
const RIG_SCENE: PackedScene = preload("res://assets/animations/motifect/drink_from_cup.fbx")
const FALLBACK_AVATAR_PATH := "res://assets/characters/fallback.vrm"
@export_file("*.vrm") var avatar_path := FALLBACK_AVATAR_PATH
const MAP := {"Hips":"J_Bip_C_Hips", "Spine1":"J_Bip_C_Spine", "Spine2":"J_Bip_C_Chest", "Chest":"J_Bip_C_UpperChest", "Neck2":"J_Bip_C_Neck", "Head":"J_Bip_C_Head", "LeftShoulder":"J_Bip_L_Shoulder", "LeftArm":"J_Bip_L_UpperArm", "LeftForeArm":"J_Bip_L_LowerArm", "LeftHand":"J_Bip_L_Hand", "RightShoulder":"J_Bip_R_Shoulder", "RightArm":"J_Bip_R_UpperArm", "RightForeArm":"J_Bip_R_LowerArm", "RightHand":"J_Bip_R_Hand", "LeftLeg":"J_Bip_L_UpperLeg", "LeftShin":"J_Bip_L_LowerLeg", "LeftFoot":"J_Bip_L_Foot", "LeftToeBase":"J_Bip_L_ToeBase", "RightLeg":"J_Bip_R_UpperLeg", "RightShin":"J_Bip_R_LowerLeg", "RightFoot":"J_Bip_R_Foot", "RightToeBase":"J_Bip_R_ToeBase"}
var rig_skeleton: Skeleton3D
var target_skeleton: Skeleton3D
var animation_player: AnimationPlayer
var library := AnimationLibrary.new()
var skeleton_path := ""
var avatar_path_in_use := ""
var face_mesh: MeshInstance3D
var emotion_state := "neutral"
var active_animation_id := "standing"
var expression_channels: Dictionary = {}
## AvatarSample_A/B/C, VRM 0.0. Godot imports the morphs as morph_N.
var expression_presets := {"angry":"morph_1", "fun":"morph_2", "joy":"morph_3", "sorrow":"morph_4", "surprised":"morph_5"}
var expression_from: Dictionary = {}
var expression_target: Dictionary = {}
var pace := 1.36
var short_stride := false
var syllable := -1
var mouth_time := 0.0
var blink := 13
var blink_due := randf_range(1.0,4.0)
var expression_tween := 1.0

# Calibrate the rig, not its hair, ears or headwear. Measurements in metres.
var eye_height:=1.57
var role:=""
var standing_height:=1.73

func fit_stature(target:float):
	var eye=target_skeleton.find_bone("J_Adj_L_FaceEye")
	var head=SemanticResolver.find(target_skeleton,SemanticResolver.HEAD)
	var joint=eye if eye>=0 else head
	if joint<0: return
	var y=to_local(target_skeleton.to_global(target_skeleton.get_bone_global_rest(joint).origin)).y
	if eye<0: y+=.065
	if y<.1: return
	var ratio=target/y
	eye_height=target
	standing_height=target+.155
	scale=Vector3.ONE*ratio
	# Match the contact phase of the walk clip on the fitted leg length.
	var hips=SemanticResolver.find(target_skeleton,SemanticResolver.HIPS)
	var foot=SemanticResolver.find(target_skeleton,SemanticResolver.LEFT_FOOT)
	if hips>=0 and foot>=0:
		var leg=target_skeleton.get_bone_global_rest(hips).origin.y-target_skeleton.get_bone_global_rest(foot).origin.y
		pace=leg*ratio*(1.05 if short_stride else 1.312 if blink==0 else 1.35)

func _ready() -> void:
	var driver := RIG_SCENE.instantiate()
	add_child(driver)
	rig_skeleton = driver.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	animation_player = driver.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	skeleton_path = str(animation_player.get_node(animation_player.root_node).get_path_to(rig_skeleton))
	for i in rig_skeleton.get_bone_count():
		var original := str(rig_skeleton.get_bone_name(i))
		if MAP.has(original): rig_skeleton.set_bone_name(i, MAP[original])
	animation_player.remove_animation_library("")
	animation_player.add_animation_library("motion", library)
	avatar_path_in_use = avatar_path if ResourceLoader.exists(avatar_path) else FALLBACK_AVATAR_PATH
	if avatar_path_in_use != avatar_path:
		push_warning("Selected avatar is unavailable; Town diagnostic selected AvatarSample_C.")
	var avatar := (load(avatar_path_in_use) as PackedScene).instantiate()
	target_skeleton = avatar.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	if not avatar.has_node("VRMSpringBoneController") and not avatar_path_in_use.contains("/art/residents/"):
		var cache := "res://implementations/town_sandbox/runtime_springs/" + avatar_path_in_use.get_file() + ".scn"
		if not ResourceLoader.exists(cache) and FileAccess.file_exists(avatar_path_in_use):
			cache = "res://implementations/town_sandbox/.local/" + FileAccess.get_sha256(avatar_path_in_use) + ".scn"
		if ResourceLoader.exists(cache):
			var springs := (load(cache) as PackedScene).instantiate()
			avatar.add_child(springs)
			springs.skeleton = springs.get_path_to(target_skeleton)
	var secondary=avatar.get_node_or_null("VRMSpringBoneController")
	if secondary and avatar_path_in_use.get_file() in HEM_PROFILES:
		# Older sample skirts swing through the knees in a fast turn. Follow
		# the legs via the rig instead, preserving the original hair chains.
		var keep=secondary.spring_bones.duplicate()
		for chain in secondary.spring_bones:
			if "Skirt" in chain.comment or "Skirt" in str(chain.joint_nodes): keep.erase(chain)
		secondary.spring_bones=keep
	var face_meshes := avatar.find_children("*", "MeshInstance3D", true, false)
	for candidate in face_meshes:
		var mesh_node := candidate as MeshInstance3D
		if mesh_node.mesh != null and mesh_node.mesh.get_blend_shape_count() > 0:
			face_mesh = mesh_node
			for shape_index in mesh_node.mesh.get_blend_shape_count():
				expression_channels["morph_%d" % shape_index] = shape_index
			break
	match expression_channels.size():
		6: blink=0
		7:
			blink=0
			syllable=6
		39:
			expression_presets={"angry":"morph_2","joy":"morph_3","sorrow":"morph_1","fun":"morph_0"}
			blink=10
		41:
			expression_presets={"angry":"morph_0","joy":"morph_2","sorrow":"morph_3","fun":"morph_1"}
			blink=12
	for m in face_meshes:
		if not m.mesh: continue
		if avatar_path_in_use.contains("/art/residents/"):
			var matte=ShaderMaterial.new()
			matte.shader=preload("canvas.gdshader")
			if m.mesh.get_blend_shape_count()==0:
				var outline=ShaderMaterial.new()
				outline.shader=preload("ink.gdshader")
				matte.next_pass=outline
			m.material_override=matte
			continue
		if m.skin and m.mesh.get_blend_shape_count()==0 and avatar_path_in_use==avatar_path:
			tailor(m)
		for i in m.mesh.get_surface_count():
			var source=m.get_active_material(i)
			if source is StandardMaterial3D and source.albedo_texture:
				dress(m,i,source)
	short_stride=expression_channels.size()==41
	var modifier := MirrorRetarget.new()
	modifier.name = "TownRetarget"
	modifier.follow_hem=expression_channels.size()==41
	modifier.bone_pairs = SemanticResolver.build_retarget_pairs(target_skeleton, SemanticResolver.SEMANTIC_ORDER)
	rig_skeleton.add_child(modifier)
	# Keep the VRM tree intact so its spring controller retains the original NodePath.
	modifier.bind_target(target_skeleton)
	modifier.add_child(avatar)
	var idle_source := IDLE_CLIP.instantiate()
	var source_player := (idle_source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer)
	var animation := source_player.get_animation(source_player.get_animation_list()[0]).duplicate(true) as Animation
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		if path.get_subname_count() > 0:
			var source_bone := str(path.get_subname(0))
			if MAP.has(source_bone): source_bone = MAP[source_bone]
			animation.track_set_path(track, NodePath(skeleton_path + ":" + source_bone))
		if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D: continue
		var target_bone := str(animation.track_get_path(track).get_subname(0))
		if target_bone not in ["J_Bip_L_UpperArm", "J_Bip_R_UpperArm"]: continue
		var clearance_angle=18.0 if avatar_path_in_use.get_file() in ["HairSample_Female.vrm","Victoria_Rubin.vrm"] else 10.0
		if avatar_path_in_use.contains("/art/residents/"):
			clearance_angle=6.5
		var angle := deg_to_rad(clearance_angle if target_bone == "J_Bip_L_UpperArm" else -clearance_angle)
		var clearance := Quaternion(Vector3(0, 0, 1), angle)
		for key in animation.track_get_key_count(track):
			var rotation: Quaternion = animation.track_get_key_value(track, key)
			animation.track_set_key_value(track, key, (clearance * rotation).normalized())
	animation.loop_mode = Animation.LOOP_LINEAR
	library.add_animation("standing", animation)
	idle_source.free()
	animation_player.animation_finished.connect(func(_name):
		active_animation_id = "standing"
		animation_player.play("motion/standing", 0.3))
	animation_player.play("motion/standing")
	animation_player.seek(randf()*animation.length,true)
	animation_player.advance(0)
	active_animation_id = "standing"
	set_emotion("neutral")

func set_emotion(state: String) -> void:
	var preset: Dictionary = {
		"neutral": {}, "surprised_soft": {"surprised": 0.45},
		"friendly": {"fun": 0.35}, "curious": {"surprised": 0.25, "fun": 0.15},
		"happy": {"joy": 0.7}, "tired": {"sorrow": 0.45},
		"concerned": {"sorrow": 0.35}, "playful": {"fun": 0.55},
		"grateful": {"joy": 0.5}, "farewell": {"joy": 0.4}
	}.get(state, {})
	emotion_state = state if state in ["neutral", "surprised_soft", "friendly", "curious", "happy", "tired", "concerned", "playful", "grateful", "farewell"] else "neutral"
	expression_from.clear()
	expression_target.clear()
	for channel in expression_channels:
		var current := face_mesh.get_blend_shape_value(expression_channels[channel]) if is_instance_valid(face_mesh) else 0.0
		expression_from[channel] = current
		expression_target[channel] = 0.0
	for emotion in preset:
		var channel: String = expression_presets.get(str(emotion), "")
		if expression_channels.has(channel): expression_target[channel] = float(preset[emotion])
	expression_tween = 0.0

## Keep the reaction visible briefly, then ease the face back to rest.
## The semantic emotion remains available for diagnostics and the next response.
func fade_expression_to_rest() -> void:
	if not is_instance_valid(face_mesh): return
	expression_from.clear()
	expression_target.clear()
	for channel in expression_channels:
		expression_from[channel] = face_mesh.get_blend_shape_value(expression_channels[channel])
		expression_target[channel] = 0.0
	expression_tween = 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(face_mesh): return
	blink_due-=delta
	if blink_due<-.2: blink_due=randf_range(2.6,5.1)
	if blink<expression_channels.size():
		var close=clampf((.10-absf(blink_due+.10))/.078,0,1)
		if syllable>=0:
			# The smile morph already closes the eyes partway.
			close*=1.-.52*face_mesh.get_blend_shape_value(3)
		face_mesh.set_blend_shape_value(blink,close)
	# A brief silent mouth gesture follows the two existing speaking clips.
	if syllable>=0 and mouth_time>0.:
		mouth_time=maxf(0.,mouth_time-delta)
		var pulse=.43+.34*sin(mouth_time*28.)+.18*sin(mouth_time*17.)
		var weight=pulse*smoothstep(0.,.16,mouth_time)
		face_mesh.set_blend_shape_value(syllable,weight)
	if expression_tween>=1.: return
	expression_tween = minf(1.0, expression_tween + delta * 3.0)
	var blend := smoothstep(0.0, 1.0, expression_tween)
	for channel in expression_target:
		if expression_channels[channel] in [blink,syllable]: continue
		var value := lerpf(float(expression_from[channel]), float(expression_target[channel]), blend)
		face_mesh.set_blend_shape_value(expression_channels[channel], value)

# Retargeted clips are immutable. Share only across identical source rigs,
# stride edits and hem corrections within this scene.
var motion_cache={}
func play_motion(clip: String, path: String) -> void:
	if syllable>=0:
		mouth_time=1.42 if clip=="talk" else .85 if clip=="wave" else 0.
		face_mesh.set_blend_shape_value(syllable,0.)
	var skirt=avatar_path_in_use.get_file() in ["HairSample_Female.vrm","Victoria_Rubin.vrm"]
	var key_id=[clip,path,skeleton_path,skirt,short_stride]
	if not library.has_animation(clip) and motion_cache.has(key_id):
		library.add_animation(clip,motion_cache[key_id])
	if not library.has_animation(clip):
		var source := (load(path) as PackedScene).instantiate()
		var player := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var animation := player.get_animation(player.get_animation_list()[0]).duplicate(true) as Animation
		for i in animation.get_track_count():
			var track := animation.track_get_path(i)
			if not track.get_subname_count(): continue
			var bone := str(track.get_subname(0))
			animation.track_set_path(i, NodePath(skeleton_path + ":" + str(MAP.get(bone, bone))))
			if animation.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
			# Wider dresses need clearance during the approach as well as at rest.
			var full_skirt=skirt
			if full_skirt and bone in ["LeftArm","RightArm"] and (clip=="stride" or path.ends_with("pick_up_object_table.fbx") or path.ends_with("idle_looking_around.fbx")):
				var spread=Quaternion(Vector3.BACK,deg_to_rad(15. if bone=="LeftArm" else -15.))
				for k in animation.track_get_key_count(i):
					animation.track_set_key_value(i,k,(spread*animation.track_get_key_value(i,k)).normalized())
			var greeting=clip in ["wave","talk"] and bone in ["Spine1","Spine2","Chest","Neck2","Head"]
			var short_bow=full_skirt and path.ends_with("bow_greeting.fbx") and bone in ["Hips","LeftLeg","RightLeg","LeftShin","RightShin"]
			if greeting or short_bow:
				var idle=library.get_animation("standing")
				var ref=idle.find_track(animation.track_get_path(i),Animation.TYPE_ROTATION_3D)
				if ref!=-1:
					var stance:Quaternion=idle.track_get_key_value(ref,0)
					for key in animation.track_get_key_count(i):
						animation.track_set_key_value(i,key,stance.slerp(animation.track_get_key_value(i,key),.39))
		if clip=="stride":
			for i in animation.get_track_count():
				if animation.track_get_type(i)==Animation.TYPE_ROTATION_3D and short_stride:
					var bone_name=str(animation.track_get_path(i).get_subname(0))
					if bone_name.ends_with("_UpperLeg") or bone_name.ends_with("_LowerLeg"):
						var rest=rig_skeleton.get_bone_rest(rig_skeleton.find_bone(bone_name)).basis.get_rotation_quaternion()
						for k in animation.track_get_key_count(i):
							animation.track_set_key_value(i,k,rest.slerp(animation.track_get_key_value(i,k),.76))
				if animation.track_get_type(i)!=Animation.TYPE_POSITION_3D: continue
				var origin:Vector3=animation.track_get_key_value(i,0)
				for key in animation.track_get_key_count(i):
					var v:Vector3=animation.track_get_key_value(i,key)
					animation.track_set_key_value(i,key,Vector3(origin.x,v.y,origin.z))
		animation.loop_mode = Animation.LOOP_LINEAR if clip=="stride" else Animation.LOOP_NONE
		motion_cache[key_id]=animation
		library.add_animation(clip, animation)
		source.free()
	active_animation_id = clip
	animation_player.play("motion/" + clip, 0.25)

const RESIDENT_SHADER=preload("resident.gdshader")
const HEM_PROFILES=["HairSample_Female.vrm","HairSample_Male.vrm","Victoria_Rubin.vrm","Sendagaya_Shino.vrm","Sakurada_Fumiriya.vrm"]
const THREAD={"eve":"81924b","finn":"3c838f","leni":"d58c49","tom":"995f40","mila":"4d9676","otto":"48798c",
	"pia":"ba5650","nika":"417c78","ida":"d0b782","ben":"38667c"}

# Rest-space coordinates are an attribute on the instance, so the designs stay
# stitched to the garment through bending, walking and gestures. No asset writes.
const APRONS={"eve":"9d542d","finn":"f6e1bb","leni":"ffebc4","mila":"285540","tom":"713f27","nika":"ad5833","pia":"f1ddba"}
func tailor(m:MeshInstance3D):
	var source=m.mesh
	var eligible=false
	for i in source.get_surface_count():
		var mat=m.get_active_material(i)
		if mat and ("_CLOTH" in mat.resource_name or ("_Body" in mat.resource_name and role in ["nika","eve"])):
			eligible=true
	if not eligible: return
	var eye=target_skeleton.find_bone("J_Adj_L_FaceEye")
	if eye<0: return
	var h=target_skeleton.get_bone_global_rest(eye).origin.y
	if h<=0: return
	var fitted=ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays=source.surface_get_arrays(i)
		var pattern=PackedFloat32Array()
		for v in arrays[Mesh.ARRAY_VERTEX]:
			pattern.append(v.x/h)
			pattern.append(v.y/h)
			pattern.append(v.z/h)
		arrays[Mesh.ARRAY_CUSTOM0]=pattern
		var flags=(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (source.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		fitted.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,[],{},flags)
		fitted.surface_set_material(i,source.surface_get_material(i))
	m.mesh=fitted
	m.set_meta("tailored",true)

func dress(m:MeshInstance3D,index:int,source:StandardMaterial3D):
	var key=source.resource_name
	# Eyelids, brows and iris decals need the original alpha and depth order.
	if source.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA,BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] or "_EYE" in key or "_FACE" in key:
		var decal=source.duplicate() as StandardMaterial3D
		decal.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		decal.roughness=1.
		decal.metallic_specular=0.
		m.set_surface_override_material(index,decal)
		return
	var surface=ShaderMaterial.new()
	surface.shader=RESIDENT_SHADER
	surface.set_shader_parameter("fabric",source.albedo_texture)
	surface.set_shader_parameter("base",source.albedo_color)
	surface.set_shader_parameter("cutoff",source.alpha_scissor_threshold if source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED else 0.)
	surface.set_shader_parameter("hair","_HAIR" in key)
	surface.set_shader_parameter("skin","_SKIN" in key)
	if m.has_meta("tailored") and ("_CLOTH" in key or (role in ["nika","eve"] and "_Body" in key)):
		surface.set_shader_parameter("outfit",{"finn":1,"eve":9}.get(role,["","leni","mila","tom","nika","pia","ben","otto","ida"].find(role)))
		surface.set_shader_parameter("apron",Color(APRONS.get(role,"ffdb8d")))
	if "_CLOTH" in key:
		# Some older VRMs combine an entire outfit into the shoe material.
		var one_piece=key.begins_with("N00_")
		var primary="_Tops_" in key or one_piece
		var pigment=THREAD.get(role,"547886") if primary else "423939"
		surface.set_shader_parameter("dye",Color(pigment))
		surface.set_shader_parameter("recolor",(.64 if one_piece else .79) if primary else .3)
	m.set_surface_override_material(index,surface)
