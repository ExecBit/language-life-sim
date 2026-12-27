extends RefCounted

# Coordinates in metres, north = -Z. Facades look towards positive local Z.
# center x,z / yaw / frontage / depth / street name / civic colour
const PLACES={
	"home":[-27,-26,0,9,8,"Lindenhof  4","ab5b4b"],
	"school":[-12,-26,0,12,10,"Sprachschule","286c75"],
	"bakery":[12,-26,0,10,9,"Backstube","c56236"],
	"garden":[28,-26,0,13,10,"Gärtnerei","51774d"],
	"work":[29,-4,-90,12,10,"Tischlerei","855037"],
	"shop":[12,-4,0,10,9,"Kaufmann","467a77"],
	"cafe":[-27,10,0,10,9,"Café Möwe","b04c44"],
	"office":[-12,11,0,9,8,"Hafenamt","395579"]
}
const BRIDGES=[-16,6]
const Valley=preload("valley.gd")
const TREES=[[-33,-20],[-20,-18.96],[-29,-11.8],[-8,-11.4],[-6,-19.13],[-37,1],[-25,-1],[-18,4],[-31,3.05],[-19.4,12],[-37,15],
			[7,-19.21],[19,-22],[34,-16],[7,2],[20,12],[32,5],[36,20],[-36,22],[-10,23],[10,24]]
# Courtyards between inhabited streets. This also supplies map footprints.
const BLOCKS=[[-32,-4,10,12],[-16,-5,9,10],[14,14,12,7],[32,13,9,10]]
const START=Vector3(-27,.82,-14)
const BOUNDS=Vector2(39,32)
const STALL=Vector2(-6,24)
const PIER=Vector2(19,26)
const FACES={"finn":"studio","eve":"farm","ida":"school","leni":"bakery","mila":"garden","tom":"work","nika":"shop","pia":"cafe","otto":"office"}
const HALLS={"store":["home",2.52,-.963],"bed":["home",-2.65,-2.36],"decor":["home",-3.22,.55],
	"lessons":["school",3,-2.7],"flour":["bakery",-3.78,1.35],"mix":["bakery",-2.9,-2.7],"oven":["bakery",3.41,-2.84],
	"wood":["work",-4.6,1.8],"saw":["work",-3.2,-2.7],"join":["work",3.5,-2.6],
	"stem_r":["garden",-4.38,.55],"stem_t":["garden",-4.38,-2.7],"bind":["garden",3.75,-1.7],
	"coffee":["cafe",3,-2.52],"rest":["cafe",-3,1.4],"bench":["shop",-3.5,1.4],"shelf":["shop",3.5,-1.7]}

static func frame(id):
	var v=PLACES[id] if id in PLACES else Valley.ESTATES[id]
	return Transform3D(Basis(Vector3.UP,deg_to_rad(v[2])),Vector3(v[0],0,v[1]))

static func at(pos:Vector3):
	if pos.x < -39:
		for id in Valley.ESTATES:
			if absf(pos.x-Valley.HOMES[id])<4.5 and absf(pos.z+30)<4: return id
		return ""
	for id in PLACES:
		var offset=frame(id).affine_inverse()*pos
		if absf(offset.x)<PLACES[id][3]*.5 and absf(offset.z)<PLACES[id][4]*.5: return id
	return ""

static func quarter(pos:Vector3):
	if pos.x < -39: return Valley.place(pos)
	if pos.z>=17: return "Старая гавань"
	if absf(pos.x)<4: return "Канал"
	if pos.x<0: return "Липовый двор" if pos.z<-10 else "Рыночный переулок"
	return "Садовый квартал" if pos.z<-10 else "Ремесленная улица"
