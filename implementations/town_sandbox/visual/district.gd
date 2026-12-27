extends "coast.gd"
var dial=[]
var weather_vane:Node3D
var budget_quality=1
var previous_eye=INF

func district():
	countryside()
	estates()
	for index in 3:
		shelter(index)
		if index>0: village(index)
	for info in [[-37.6,-20.3,"‹   Bus   7     ·     P",0],[-81,-22.3,"Westbrück   1,1 km",90],[-1092,-22.25,"Westbrück",90],[-1648,-22.04,"Weiden",90],[-1734,-22.38,"Lindenkai   ›",0]]:
		loc(info[0],0,info[1],info[3])
		piece(INK,0,1.94,0,3.53,.783,.18)
		for k in [-1,1]: post(WOOD,k*1.12,.84,0,.119,1.68)
		label(info[2],0,1.94,.101,.0047)
	flush()
	loc(-1746,0,-16)
	for k in range(-5,6):
		piece(WOOD,0,.57,k*2,.129,1.14,.136)
	piece(WOOD,0,.73,0,.159,.178,21)
	solid(0,.64,0,.2,1.28,21)
	flush()
	loc(0,0,0)

func shelter(index):
	var x=Valley.STOPS[index]
	loc(x,0,-10,180)
	pave(0,.025,0,5.46,2.4,"c8b3a5",1)
	for side in [-1,1]:
		post(INK,side*2.,1.22,-.67,.113,2.44)
		piece(OAK,side*1.,.232,-.235,.097,.464,.513)
	piece("c3894b",0,.479,-.281,2.7,.1,.56)
	for j in 5: piece("a2704b",0,.897+.197*j,-.67,4.15,.167,.112)
	piece(INK,0,2.427,0,4.68,.176,2.47,"box",Vector3(.13,0,0))
	piece("347377",0,2.,-.522,4.19,.512,.175)
	label(Valley.NAMES[index],0,2.02,-.427,.00484)
	post(INK,1.96,1.28,.6,.126,2.56)
	orb(GOLD,1.96,2.286,.6,.796,.79,.126)
	label("H",1.96,2.286,.683,.009).modulate=Color(INK)
	piece(TRIM,1.956,1.344,.628,.69,.879,.11)
	var board=label("BUS  7\n06 – 22\n30 min",1.956,1.344,.706,.0022)
	board.modulate=Color(INK)
	board.outline_size=0
	var key="bus"+str(index)
	solid(0,1.22,-.03,4.42,2.44,1.67,key)
	titles[key]="Автобус   ·   "+Valley.NAMES[index]
	flush()

func village(index):
	var x=Valley.STOPS[index]
	for k in [-1,1]:
		loc(x,0,-16)
		pave(0,.031,7.98*k,57 if index==1 else 24,7.25,"c7b591" if index==1 else "cfb279",1)
		for i in 2:
			loc(x+k*7.66,0,-24-i*6)
			if not i: canopy(5.2,index+int(k))
			else: item("barrel",0,.04,0,-.896)
			solid(0,.64,0,.64,1.28,.64)
		shore_tree(x+k*6.01,-8.33,1 if k==1 else 2,5.63)
	loc(x,0,.8)
	if index==1:
		piece("a5573c",0,5,0,5.6,10,5.61)
		solid(0,5,0,5.6,10,5.6)
		for h in [1.32,6.17,9.69]: piece(TRIM,0,h,0,6.12,.285,6.12)
		piece(INK,0,12,0,8.66,4.26,8.66,"spire")
		post(GOLD,0,14.31,0,.157,1.25)
		for k in 4:
			loc(x,0,.8,k*90)
			for side in [-1,1]:
				piece("813c32",side*2.56,4.96,2.827,.431,9.78,.16)
				for course in 21:
					piece("c78055",side*2.58,.27+course*.451,2.923,.36 if course%2 else .54,.407,.067)
				for floor_id in [2.67,4.88]:
					var tx=side*1.32
					piece("723d35",tx,floor_id,2.838,1.22,1.94,.142)
					orb("763633",tx,floor_id+.84,2.838,1.225,1.064,.133)
					orb(TRIM,tx,floor_id+.84,2.904,.94,.838,.094)
					piece(TRIM,tx,floor_id,2.909,.936,1.745,.106)
					piece(INK,tx,floor_id,2.977,.782,1.608,.078)
					piece(OAK,tx,floor_id,3.027,.073,1.628,.049)
					for r in 5: piece("57717b",tx,floor_id-.587+r*.292,3.018,.792,.064,.038)
					piece("efc991",tx,floor_id-.918,2.975,1.37,.153,.332)
			piece("70392b",0,1.43,2.818,1.53,2.88,.191)
			piece("344752",0,1.345,2.93,1.274,2.71,.122)
			piece(GOLD,0,2.44,3.01,1.221,.086,.084)
			for side in [-1,1]: orb(GOLD,side*.116,1.03,3.033,.125,.125,.131)
			for j in 17: piece("f0c489",-2.72+j*.34,9.454,2.861,.175,.273,.207)
			piece(INK,0,8,2.83,3.132,3.104,.156)
			piece(TRIM,0,8,2.901,2.865,2.82,.11)
			orb("f9d282",0,8,2.966,2.71,2.71,.105)
			for j in 12:
				var a=j*TAU/12
				piece(WOOD,sin(a)*1.178,8+cos(a)*1.178,3.019,.11,.21,.08,"box",Vector3(0,0,-a))
			for j in 2:
				var hand=Node3D.new()
				add_child(hand)
				hand.transform=basis_local.translated_local(Vector3(0,8,3.08+j*.049))
				dial.append([hand,j])
		flush()
		loc(0,0,0)
		for hand in dial:
			piece(INK,0,.336+.156*hand[1],0,.091,.68+.31*hand[1],.051)
			flush(hand[0])
		item("fountain-round-detail",x,.021,-5.58,3.63)
		solid(x,.74,-5.58,3.34,1.48,3.34)
	else:
		post("eed2a1",0,3.62,0,5.41,7.25)
		for y in [.28,2.83,6.76,7.18]:
			post("824430",0,y,0,5.62,.48 if y<1. else .167)
		for side in 8:
			loc(x,0,.8,45*side)
			if side==0:
				piece("8b513a",0,1.45,2.703,1.62,2.88,.194)
				piece("3c605e",0,1.352,2.81,1.39,2.73,.123)
				for j in [-1,1]: piece(TRIM,0,1.413,2.89,.119,2.89,.086,"box",Vector3(0,0,j*.462))
			for y in ([4.09] if side==0 else [1.32,4.09]):
				piece("914a33",0,y,2.705,1.065,1.524,.147)
				piece(INK,0,y,2.792,.848,1.283,.072)
				piece(TRIM,0,y,2.849,.07,1.28,.071)
				piece(TRIM,0,y+.142,2.849,.879,.079,.063)
				piece("d69453",0,y-.761,2.793,1.28,.144,.364)
		loc(x,0,.8)
		solid(0,3.62,0,5.39,7.25,5.39)
		piece("9e4936",0,8.38,0,6.12,2.54,6.12,"spire")
		flush()
		loc(0,0,0)
		weather_vane=Node3D.new()
		weather_vane.position=Vector3(x,5.76,-2.58)
		add_child(weather_vane)
		piece(INK,0,0,-.13,.61,.296,.61,"pole",Vector3(PI*.5,0,0))
		orb(GOLD,0,0,-.276,.36,.36,.147)
		for j in 4:
			var a=j*PI*.5
			for r in [[WOOD,0,2.26,.178,4.56],["9a4f30",.44,2.923,.823,3.12],[TRIM,.403,2.932,.674,3.04],[WOOD,.843,2.88,.064,3.22]]:
				piece(r[0],r[1]*cos(a)+r[2]*sin(a),r[2]*cos(a)-r[1]*sin(a),-.04 if r[0]==TRIM else 0.,r[3],r[4],.066,"box",Vector3(0,0,-a))
			for step in 10:
				var p=1.356+step*.347
				piece("7e412e",.427*cos(a)+p*sin(a),p*cos(a)-.427*sin(a),-.093,1.041,.051,.035,"box",Vector3(0,0,-a))
		flush(weather_vane)
		for row in 4:
			for j in range(-2,3):
				loc(x+j*3.54,0,-39-row*5)
				post(WOOD,0,.97,0,.241,1.95)
				solid(0,1.,0,.47,2,.47)
				for side in [-1,1]:
					piece(WOOD,side*.462,1.745,0,.149,1.48,.174,"pole",Vector3(.1,0,-side*.71))
					orb("4e793f",side*.837,2.37,0,1.81,1.62,2.18)
					orb("86a747",side*.681,2.737,.06,2.,1.62,2.27)
				orb("a0be52",0,3.16,0,2.33,1.66,2.319)
				for k in 9:
					var a=k*2.39+row+j*.94
					orb("cd3925" if k%3 else "eb8c38",1.374*sin(a),1.946+.629*absf(sin(a)),1.012*cos(a),.223,.232,.235)
		loc(x,0,-36.52)
		item("box-open",0,.04,0,1.26)
		for k in [-1,0,1]: item("apple",k*.269,.464,0,.252)
		solid(0,.42,0,1.22,.84,.964,"harvest")
		titles["harvest"]="Собрать яблоки"
	flush()

func range_setup():
	for child in find_children("*","MeshInstance3D",true,false):
		if child.material_override is ShaderMaterial:
			if not child.mesh is PlaneMesh: child.visibility_range_end=219
			continue
		child.visibility_range_end=31
		if child.get_aabb().size.length()<.48: child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for cluster in find_children("*","MultiMeshInstance3D",true,false):
		if cluster.get_aabb().size.length()<18.: cluster.visibility_range_end=68
	for l in find_children("*","Label3D",true,false):
		l.visibility_range_end=39
	for light in find_children("*","OmniLight3D",true,false):
		light.distance_fade_enabled=true
		light.distance_fade_begin=12
		light.distance_fade_length=6

func quality(level):
	budget_quality=level
	previous_eye=INF
	sun.shadow_enabled=level>0
	sun.directional_shadow_max_distance=43 if level==2 else 26
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level==2 else DirectionalLight3D.SHADOW_ORTHOGONAL

func stream(eye,dt):
	if weather_vane and absf(eye.x+1690)<111: weather_vane.rotation.z+=dt*.32
	if absf(eye.x-previous_eye)<5: return
	previous_eye=eye.x
	var far=290 if budget_quality==2 else 218 if budget_quality==1 else 157
	for stretch in district_chunks:
		var show_section=absf(eye.x-stretch[0])<far
		if stretch[2]==show_section: continue
		stretch[2]=show_section
		for child in stretch[1]:
			if child is GeometryInstance3D: child.visible=show_section
