extends "streets.gd"
const Valley=preload("../data/valley.gd")
var lanes=Valley.lanes()
var district_chunks=[]
var plots=RandomNumberGenerator.new()

# The asphalt and coast use continuous strips. Shared edge coordinates prevent
# cracks at curves. Roads, field paths and shoreline use separate heights.
func ribbon(points,lo,hi,height,color,field=false):
	var verts=PackedVector3Array()
	var faces=PackedInt32Array()
	var normals=PackedVector3Array()
	for i in points.size():
		var pt=points[i]
		var along=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if points.size()==21 or absf(height-.034)<.00001:
			along=Vector2(-2,Valley.road(pt.x-1.)-Valley.road(pt.x+1.)).normalized()
		var normal=Vector2(-along.y,along.x)
		for edge in [lo,hi]:
			var q=pt+normal*edge if not edge is Array else Vector2(pt.x,edge[i])
			verts.append(Vector3(q.x,height,q.y))
			normals.append(Vector3.UP)
		if i:
			var j=2*i
			faces.append_array(PackedInt32Array([j-2,j,j-1,j-1,j,j+1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_INDEX]=faces
	arrays[Mesh.ARRAY_NORMAL]=normals
	var m=MeshInstance3D.new()
	m.mesh=ArrayMesh.new()
	m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if not materials.has("coast"+color):
		var mat=ShaderMaterial.new()
		mat.shader=preload("land.gdshader")
		mat.set_shader_parameter("tint",Color(color))
		mat.set_shader_parameter("field",field)
		materials["coast"+color]=mat
	m.material_override=materials["coast"+color]
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func line_bar(a,b,height,width,col,base=0.,collides=false):
	var d=b-a
	var p=(a+b)*.5
	loc(p.x,0,p.y,-rad_to_deg(d.angle()))
	piece(col,0,base+height*.5,0,d.length()+.045,height,width)
	if collides: solid(0,base+height*.5,0,d.length()+.045,height,width)

func fence(a,b,bright=false):
	var count=ceili(a.distance_to(b)/2.74)
	var c="f4dfb4" if bright else "865a3d"
	line_bar(a,b,.094,.1,c,.36)
	line_bar(a,b,.096,.1,c,.75)
	barrier(a,b)
	for j in count+1:
		var q=a.lerp(b,float(j)/count)
		loc(q.x,0,q.y)
		piece(c,0,.49,0,.144,.98,.14)

func barrier(a,b):
	var d=b-a
	var p=(a+b)*.5
	loc(p.x,0,p.y,-rad_to_deg(d.angle()))
	solid(0,1.15,0,d.length()+.16,2.38,.19)

func shore_tree(x,z,seed_value,h=5.,collides=true):
	loc(x,0,z)
	var colors=[["2e5240","547949","94a24f"],["416453","639758","9dae63"],["745130","be622e","ed993e"]][seed_value%3]
	post("65463b",0,h*.32,0,h*.055,h*.64)
	if collides: solid(0,h*.3,0,.42,h*.68,.42)
	for j in 4:
		var a=j*2.39+seed_value
		var r=h*(.163 if j!=3 else .04)
		var xx=cos(a)*r
		var zz=sin(a)*r
		var y=h*(.59+j*.094)
		piece("614233",xx*.46,y-.21*h,zz*.46,h*.025,h*.42,h*.025,"pole",Vector3(.51*sin(a),0,-.51*cos(a)))
		orb(colors[0],xx,y,zz,h*.44,h*.358,h*.442)
		orb(colors[1],xx,y+.059*h,zz,h*.456,h*.363,h*.454)
		orb(colors[2],xx*.91,y+.144*h,zz*.89,h*.336,h*.235,h*.316)

func safe_plot(q,buffer):
	if q.y<Valley.inland(-q.x)+buffer or q.y>Valley.edge(-q.x)-buffer: return false
	if absf(q.y-Valley.road(q.x))<buffer+5.: return false
	for lane in lanes:
		for j in range(1,lane.size()):
			if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,lane[j-1],lane[j]))<pow(buffer+3.45,2): return false
	return true

func countryside():
	plots.seed=30778
	var water_plane=MeshInstance3D.new()
	water_plane.mesh=PlaneMesh.new()
	# One plane beyond the camera's far clip, also when looking down
	# from the upper limit of the developer camera.
	water_plane.mesh.size=Vector2(12000,12000)
	water_plane.mesh.subdivide_width=23
	water_plane.mesh.subdivide_depth=23
	water_plane.position=Vector3(-949,-1.07,26)
	water_plane.material_override=ShaderMaterial.new()
	water_plane.material_override.shader=preload("tide.gdshader")
	water_plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_plane)
	loc(0,0,0)
	solid(-899.5,-.32,25,1721,.64,425)
	solid(-1760,1,25,1,3,425)
	solid(-39.52,1,67,1,3,68)
	solid(-39.52,1,-101,1,3,141)
	for road in lanes:
		ribbon(road,-3.22,3.22,.013,"b79363")
		ribbon(road,-2.61,2.61,.017,"9b8c75")
		for k in [-1,1]: ribbon(road,k*1.24-.24,k*1.24+.24,.02,"b5a286")
	for b in 43:
		var first=get_child_count()
		var base=39.+b*40.
		var path=[]
		var low=[]
		var high=[]
		var rim=[]
		var dune=[]
		for j in 21:
			var u=base+j*2
			var z=Valley.road(-u)
			var near=Valley.edge(u)
			var far=Valley.inland(u)
			path.append(Vector2(-u,z))
			low.append(far-1.)
			high.append(near+1.)
			rim.append(near+2.55)
			dune.append(far-3.1)
			if j:
				barrier(Vector2(-u,near),Vector2(-u+2.,high[j-1]-1.))
				barrier(Vector2(-u,far),Vector2(-u+2.,low[j-1]+1.))
			if j%2==0 and j<20:
				var rock=plots.randf_range(1.46,2.61)
				loc(-u,0,near+1.18)
				piece("a79065",0,-.644,0,4.16,1.183,2.39)
				orb("938772",0,-.42,0,5.67,rock,3.16)
				orb("b9a784",.36,-.46,1.56,4.87,rock*.85,2.39)
				if u<707 or u>841:
					loc(-u,0,far-5.)
					orb("537b50",0,-.38,0,18,8.+cos(u*.067)*5.,13)
					if j%4==0: shore_tree(-u,far-1.,b%2,plots.randf_range(5.,9.),false)
				else:
					loc(-u,0,far-.8)
					orb("988578",0,-.43,0,5.74,2.,3.12)
		ribbon(path,low,high,-.002,"91ae61",true)
		ribbon(path,high,rim,-.047,"dfc390")
		ribbon(path,dune,low,-.041,"b4a36e")
		ribbon(path,-4.86,4.86,.023,"bda88b")
		ribbon(path,-4.06,4.06,.029,"535a5c")
		for k in [-1,1]: ribbon(path,3.79*k-.056,3.79*k+.056,.034,"f5ecd4")
		for i in range(0,20,4):
			ribbon(path.slice(i,i+3),-.059,.059,.034,"f8edc8")
		for i in 5:
			var u=base+4.+i*8.
			var z=Valley.road(-u)
			if u>704 and u<842:
				for k in [-1,1]:
					var dz=6.11*k
					for j in [0,4]:
						loc(-u+j,0,Valley.road(-u+j)+dz)
						post("424f59",0,.542,0,.126,1.084)
					for h in [.49,.928]:
						line_bar(Vector2(-u,z+dz),Vector2(-u+8,Valley.road(-u+8)+dz),.113,.14,"738b93",h,true)
				continue
			if u<204 or absf(u-1160)<84 or absf(u-1690)<73: continue
			for side in [-1,1]:
				var offset=side*plots.randf_range(9.,19.)
				var q=Vector2(-u,z+offset)
				if not safe_plot(q,2.2): continue
				if plots.randf()<.46: shore_tree(-u,q.y,b%2 if i%4 else 2,plots.randf_range(4.6,8.4))
				for j in 6:
					loc(-u+plots.randf_range(-4.,4.),0,q.y+plots.randf_range(-2.,2.))
					orb(["506e39","91a449","668c4b"][j%3],0,.231,0,2.04,plots.randf_range(.8,1.54),1.71)
				if i%2==0:
					loc(-u,0,z+side*5.99)
					post(TRIM,0,.399,0,.147,.798)
					post(INK,0,.643,0,.153,.177)
					orb(GOLD,0,.636,0,.165,.076,.165)
			# Shade trees merge into copses inland. Keep verges and lanes clear.
			for j in 3:
				var q=Vector2(-u+plots.randf_range(-3,3),z-plots.randf_range(34,137))
				if safe_plot(q,4.): shore_tree(q.x,q.y,j%2,plots.randf_range(5.,10.))
		flush()
		district_chunks.append([-base-20,get_children().slice(first),true])
	loc(0,0,0)
# Hand placed plots face their own driveways. Two longhouses, a granary,
# a sawtooth shed and the narrow-fronted market buildings share joinery.
func cottage(x,z,yaw,kind,tint):
	loc(x,0,z,yaw)
	var longhouse=kind==1
	var shed=kind==2
	var w=13.64 if shed else 11.84 if longhouse else 7.72
	var d=7.51 if longhouse else 8.84
	var h=4.46 if shed else 3.02 if longhouse else 5.86
	var rise=2.28 if shed else 2.71
	var pitch=atan2(rise,d*.5)
	var tile="425360" if longhouse else "733e33" if shed else "ae5338"
	piece("675550",0,.224,0,w+.18,.45,d+.18)
	piece(tint,0,(h+.39)*.5,0,w,h-.39,d)
	solid(0,h*.5,0,w,h,d)
	for k in [-1,1]:
		var rot=Vector3(k*pitch,0,0)
		var r=sqrt(d*d*.25+rise*rise)
		piece(tile,0,h+rise*.5,k*d*.25,w+1,.18,r+.82,"box",rot)
		for j in 17:
			var dist=j*d/32.
			piece(Color(tile).darkened(.14).to_html(false),0,h+rise*(1.-j/16.)+.101,k*dist,w+1.04,.037,.089,"box",rot)
		for j in 30:
			piece(tint,k*(w*.5-.056),h+rise*(j+.5)/30.,0,.113,rise/29.,d*(1.-j/30.))
		piece(TRIM,0,h-.19,k*(d*.5+.056),w+.14,.147,.162)
		for side in [-1,1]:
			piece("dfbc88",side*(w*.5+.474),h+rise*.5-.021,k*d*.25,.113,.259,r+.83,"box",rot)
			piece(WOOD,k*w*.49,h*.51,side*d*.5,.204,h,.15)
		for j in 3:
			var sx=w*(j-1)*.321
			if j==1 and k==1: continue
			for floor_id in (2 if kind==0 else 1):
				var y=1.628+floor_id*2.52
				var zz=k*(d*.5+.096)
				piece("ffdfa2",sx,y,zz,1.79,1.83,.14)
				piece("436271",sx,y,zz+k*.082,1.54,1.61,.067)
				piece(TRIM,sx,y,zz+k*.14,.065,1.6,.049)
				piece(TRIM,sx,y+.226,zz+k*.14,1.62,.064,.051)
				piece(TRIM,sx,y-.89,zz+k*.14,1.946,.135,.252)
				if longhouse:
					for side in [-1,1]: piece("436254",sx+side*1.05,y,zz,.399,1.69,.122)
		for j in [-1,1]:
			piece(TRIM,k*(w*.5+.03),1.81,j*d*.22,.15,1.56,1.45)
			piece("3c6674",k*(w*.5+.119),1.81,j*d*.22,.05,1.35,1.249)
			piece(TRIM,k*(w*.5+.151),1.81,j*d*.22,.057,.089,1.3)
		piece(WOOD,k*(w*.5+.05),h+.21,0,.172,.12,d-.32)
		piece(TRIM,k*(w*.5+.112),h+1.14,0,.126,1.23,1.24)
		piece("334d5e",k*(w*.5+.192),h+1.14,0,.064,1.037,1.052)
	piece(tile,0,h+rise+.09,0,w+1.093,.218,.153)
	piece("844539",w*.28,h+rise-.09,-.85,.657,2.1,.721)
	piece("523c39",w*.28,h+rise+1.,-.85,.815,.26,.893)
	var front=d*.5
	var width=3.76 if shed else 1.53
	var height=3.72 if shed else 2.34
	piece(WOOD,0,height*.5,front+.05,width+.22,height+.21,.217)
	piece("335b54" if not shed else "653837",0,height*.5,front+.18,width,height,.112)
	if shed:
		for k in [-1,1]:
			piece("e9cf9f",.88*k,1.872,front+.255,.13,3.8,.084,"box",Vector3(0,0,.46*k))
			piece("d6b787",k*.058,1.87,front+.258,.108,3.74,.092)
	else:
		piece("6e9697",0,1.728,front+.25,.827,.692,.047)
		piece(TRIM,0,1.73,front+.279,.046,.712,.032)
		orb(GOLD,.537,1.048,front+.266,.112,.104,.096)
		piece(tile,0,2.517,front+.55,2.37,.142,1.45,"box",Vector3(.158,0,0))
		piece("a98b71",0,.074,front+.544,2.19,.148,1.002)
		# No floating entrances. Join each doorstep to the nearest street in front.
		var e=basis_local*Vector3(0,0,front+.51)
		var entry=Vector2(e.x,e.z)
		var f=basis_local.basis.z
		var forward=Vector2(f.x,f.z)
		var closest=entry+forward*21.
		var probe=entry+forward*4.6
		for road in lanes:
			for i in range(1,road.size()):
				var q=Geometry2D.get_closest_point_to_segment(probe,road[i-1],road[i])
				if (q-entry).dot(forward)>0 and q.distance_squared_to(entry)<closest.distance_squared_to(entry): closest=q
		for u in range(-10,11,2):
			var q=Vector2(probe.x+u,Valley.road(probe.x+u))
			if (q-entry).dot(forward)>0 and q.distance_squared_to(entry)<closest.distance_squared_to(entry): closest=q
		if closest.distance_to(entry)>20.: closest=entry+forward*4.6
		var yard=entry.distance_to(closest)
		var side=1 if int(x)%2 else -1
		var tw=w*.297
		for edge in [-1,1]:
			var sill=tw*edge
			piece("805137",sill,.719,front+.366,1.779,.228,.329)
			for j in 7:
				var fx=sill+(j-3)*.232
				orb("56743a",fx,.891,front+.38,.319,.267,.33)
				orb("f9d263" if (j+int(z))%3 else "cd4833",fx+.054,.999,front+.463,.16,.177,.167)
			if not longhouse and int(x)%3:
				for k in [-1,1]:
					piece("485953",sill+k*1.12,4.14,front+.159,.418,1.67,.17)
					for i in 6: piece("739984",sill+k*1.12,3.54+i*.229,front+.257,.398,.046,.048)
		if yard>6.:
			var tx=1.96*side
			var tz=front+clampf(yard-4.,1.34,4.91)
			post(WOOD,tx,.64,tz,.116,1.28)
			piece("863a32",tx,1.187,tz,.468,.376,.326)
			piece("263737",tx,1.249,tz+.174,.345,.051,.056)
			piece("f7c58c",tx,1.39,tz,.558,.078,.426)
			for j in 7:
				var pos=side*(2.08+(j%3)*.538)
				var foliage=.69+.39*absf(sin(x+j*5.87))
				orb("4e7645" if j%2 else "749044",pos,foliage*.383,front+.891+j*.36,1.51,foliage,1.58)
		var step=entry+forward*minf(1.38,yard*.3)
		ribbon([entry,step,closest],-.755,.755,.007,"c4aa80")
	flush()

func estates():
	# Port edge, Redentin hamlet, Kirchdorf market and western farmsteads.
	for lot in [
		[-49,-31,5,0,"c8835b"],[-65,-28,-4,0,"edc08a"],[-47,-1.7,184,1,"d58c60"],
		[-69,2,165,2,"a25542"],[-101,-27,4,1,"d8ad77"],[-132,-16,-31,1,"e5c592"],
		[-94,-69,28,2,"904536"],[-145,-71,-14,1,"e7d19f"],[-161,25,142,0,"cc7643"],
		[-221,14,-6,1,"f7cc97"],[-243,53,176,1,"c77648"],
		[-387,26,-16,2,"944432"],[-410,-19,-12,1,"e6bb85"],[-469,-4,14,1,"af7357"],
		[-661,87,20,1,"e6d3ac"],[-677,66,8,2,"844039"],[-873,-2,-18,1,"eecc97"],
		[-1100,-66,53,1,"ac6551"],[-1124,-78,-35,0,"d49056"],[-1152,-67,171,1,"e2ad72"],
		[-1183,-55,-72,0,"b57459"],[-1213,-49,88,0,"d1b987"],
		[-1219,-30,18,0,"b55942"],[-1185,-31,-11,0,"e4b575"],[-1173,-30,-4,0,"e99562"],
		[-1147,-30,7,0,"dfad77"],[-1122,-32,-12,0,"d8905d"],[-1094,0,163,1,"cc8053"],
		[-1140,1,199,0,"f1c99b"],[-1180,.2,169,0,"bb6949"],[-1218,1,145,1,"edc590"],
		[-1496,-100,-33,2,"964936"],[-1527,-109,152,1,"ead0a2"],
		[-1676,-49,-3,1,"ece1b6"],[-1690,-67,13,2,"963c33"],[-1727,-39,65,1,"e3b584"],
		[-1734,2,172,2,"924537"],[-1673,9,180,1,"c8a479"],[-1660,33,203,1,"e6ce9a"]]:
		cottage(lot[0],lot[1],lot[2],lot[3],lot[4])
	for pt in [[-49,-23],[-59,-24],[-75,-8],[-95,-21],[-104,-37],[-112,-42],[-142,11],[-193,37],
			[-1146,-23],[-1176,-23.9],[-1182,-20.98],[-1152,8],[-1169,11],[-1120,-48],
			[-1214,15],[-1721,-6],[-1677,-30],[-1671,-24],[-1700,-34],[-1682,1],[-1719,-20]]:
		shore_tree(pt[0],pt[1],posmod(roundi(pt[0]),3),plots.randf_range(5.1,7.36))
	for pt in [[-41,-23,-47,-23],[-50,-23,-63,-23],[-67,-23,-73,-23],[-71,-7,-82,-7],[-110,-41,-141,-43],[-1670,-24,-1680,-24],
			[-1681,-26,-1681,-52],[-1699,-26,-1699,-55],[-1699,-26,-1706,-26],[-1699,-59,-1681,-59],
			[-1443,-114,-1461,-124],[-214,24,-243,24],[-1646,-72,-1597,-112]]:
		fence(Vector2(pt[0],pt[1]),Vector2(pt[2],pt[3]),pt[0]<-1600)
	flush()
	# Grain rows, hay bales and orchard hedges break up the pastures.
	for locn in [[-300,-5],[-576,36],[-637,33],[-958,-57],[-1020,-42],[-1332,-103],[-1577,1],[-1706,38]]:
		var x=locn[0]
		var z=locn[1]
		for i in range(-9,10):
			loc(x+i*1.49,0,z,0)
			piece("d7ac53" if i%2 else "b99848",0,.23,0,1.4,.42,26.8)
			for j in 16:
				orb("e6c46c",0,.46,j*1.67-12.54,1.47,.28,1.921)
		flush()
		for i in 4:
			loc(x+18,0,z-8+i*3.1)
			piece("cfa254",0,.752,0,1.53,1.61,1.53,"pole",Vector3(0,0,PI*.5))
			for k in [-1,1]: piece("886432",k*.48,.752,0,1.557,.067,1.557,"pole",Vector3(0,0,PI*.5))
			solid(0,.751,0,1.62,1.5,1.51)
		flush()
	# Harbour apron and moored boats at the second settlement.
	loc(-1163,0,31)
	pave(0,.027,0,39.6,15.2,"c2a887",1)
	for i in 10: post(INK,-18+i*4,.65,7.35,.17,1.3)
	for j in [-1,1]:
		item("barrel",j*6,.043,2.1,-.956)
		item("box",j*8,.043,1.67,1.21)
		item("boat-sail-a" if j==1 else "boat-fishing-small",j*7,-1.241,32,8.48,j*71)
		fleet.append(get_child(-1))
	flush()
	loc(0,0,0)
