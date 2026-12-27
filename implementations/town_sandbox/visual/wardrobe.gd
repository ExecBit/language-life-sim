extends RefCounted
const Avatar=preload("avatar.gd")
const PROFILES={"A":"res://assets/characters/anna.vrm","C":Avatar.FALLBACK_AVATAR_PATH}
const MOTIONS="res://assets/animations/motifect/"
const ACTIONS={"ida":"present_to_audience","pia":"drink_from_cup","tom":"pick_up_object_table","nika":"pick_up_object_table",
	"mila":"pick_up_object_table","leni":"pick_up_object_table","ben":"Locomotion/idle_looking_around","otto":"nod_yes","finn":"present_to_audience","eve":"nod_yes"}

# Standing eye levels. The same resident keeps their scale across replacement rigs.
const EYES={"ida":1.565,"leni":1.535,"mila":1.59,"tom":1.675,"ben":1.655,"nika":1.51,"pia":1.55,"otto":1.70,"eve":1.58,"finn":1.66}

const SERIES="res://implementations/town_sandbox/art/residents/"
static func appearance(id,original):
	var model=SERIES+id+".vrm"
	if ResourceLoader.exists(model): return model
	return PROFILES.get(original,"res://implementations/town_sandbox/local_models/"+original+".vrm")
