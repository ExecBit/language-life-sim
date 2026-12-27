extends "streets.gd"
const Valley=preload("../data/valley.gd")
var titles={}
var district_chunks=[]
var dial=[]
var weather_vane:Node3D
var budget_quality=1
var previous_eye=INF

# Group each stretch along the road separately. A single MultiMesh for the
# entire valley would be submitted even from inside a closed bedroom.
func district():
	loc(0,0,0)
	solid(-418,-.31,-16,757,.62,118)
	for z in [-75,43]: solid(-418,1.5,z,759,3,.94)
	solid(-796,1.5,-16,1,3,118)
	solid(-39.52,1.5,37,1,3,13)
	solid(-39.52,1.5,-54,1,3,43)
	piece("99ad68",-418,-.123,-16,758,.24,118)
	flush()
	for block in 19:
		var first=get_child_count()
		var base=-39.-block*40.
		for i in 10:
			var x=base-i*4.
			var a=Valley.road(x)
			var b=Valley.road(x-4)
			var delta=a-b
			loc(x-2.,0,(a+b)*.5,-rad_to_deg(atan2(delta,4.)))
			var length=sqrt(16.+delta*delta)+.69
			piece("ceb891",0,.001,0,length,.024,10.31)
			piece("565d63",0,.012,0,length,.024,8.24)
			if i%2==0: piece("fff4d8",0,.028,0,3.54,.007,.117)
			for k in [-1,1]:
				piece("eddab4",0,.028,k*3.86,length,.005,.108)
				if i%4==0 and open_country(x):
					post(TRIM,0,.316,k*4.83,.143,.63)
					post(INK,0,.528,k*4.83,.151,.156)
					orb("e79838",0,.532,k*4.836,.166,.081,.167)
			if i%2==0 and open_country(x):
				for k in [-1,1]:
					var dz=k*rng.randf_range(7.7,14.)
					loc(x,0,a+dz)
					pine(rng.randf_range(3.38,7.54),i+block)
					if i%4==0:
						piece(WOOD,0,.652,3*k,.144,1.304,.136)
					for j in 4:
						orb(["648246","8aa454","dfb55d"][j%3],j*1.6,.129,-k*1.8,1.6,.65,1.68)
		for side in [-1,1]:
			var edge=-16+side*59
			loc(base-20,0,edge)
			piece("7b8b42",0,.51,0,40,1.18,1.59)
			orb("63836c",0,-1.7,side*17,68,31+cos(block)*13,39)
			orb("7d9670",-19,-2,side*14,45,19,32)
			for j in 6:
				loc(base-j*6.71,0,edge-side*rng.randf_range(.43,5.))
				pine(rng.randf_range(5.2,9.3),j,false)
		flush()
		district_chunks.append([base-20,get_children().slice(first),true])
	for index in 3:
		shelter(index)
		if index>0: village(index)
	for info in [[-36.91,-19.67,"‹  BUS   ·   P    10 m",0],[-82,-21.96,"Westbrück   250 m",-90],[-294,-21.99,"Westbrück",90],[-697,-21.58,"Weiden",90],[-771,-22.38,"Lindenkai   ›",0]]:
		loc(info[0],0,info[1],info[3])
		piece(INK,0,1.94,0,3.53,.783,.18)
		for k in [-1,1]: post(WOOD,k*1.12,.84,0,.119,1.68)
		label(info[2],0,1.94,.101,.0047)
	flush()
	loc(-789,0,-16)
	for k in range(-5,6):
		piece(WOOD,0,.57,k*2,.129,1.14,.136)
		if k==0: pine(7.,k,false)
	piece(WOOD,0,.73,0,.159,.178,21)
	solid(0,.64,0,.2,1.28,21)
	flush()
	loc(0,0,0)

func open_country(x):
	return x < -76 and absf(x+330)>42 and absf(x+740)>43

func pine(h,i,collides=true):
	post("71513c",0,h*.31,0,.32,h*.62)
	if collides: solid(0,h*.34,0,.49,h*.68,.49)
	var tints=["315c51","46805d","619665"] if i%3 else ["995832","db8a39","ffb648"]
	for j in 3:
		var w=h*(.54-j*.095)
		piece(tints[j],0,h*(.46+j*.153),0,w,h*.521,w,"spire")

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
	loc(x,0,-16)
	pave(0,.018,-8,59,7.56,"bea38c",1)
	pave(0,.018,8,59,7.56,"d7ba88",1)
	for k in [-1,1]:
		for j in (3 if index==1 else 1):
			var u=x+k*(13+j*10.83)
			loc(u,0,-30.68)
			house(["b","a","c"][(j+index)%3])
			solid(0,3,0,9.45,6,9.52)
			loc(u,0,-1.15,180)
			house(["c","b","a"][(j+index)%3])
			solid(0,3,0,9.52,6,10.43)
		for i in 6:
			loc(x+k*6.76,0,-24-i*3)
			if i%2==0:
				canopy(4.5+i*.47,i+index)
				solid(0,1,0,.47,2,.47)
			else:
				item("barrel",0,.04,0,-.896)
		for i in [0,1,2]:
			loc(x+k*(4.4+i*8.34),0,-9)
			canopy(5.33,i)
			solid(0,1,0,.46,2,.46)
	loc(x,0,.8)
	if index==1:
		piece("a5573c",0,5,0,5.6,10,5.61)
		solid(0,5,0,5.6,10,5.6)
		for h in [1.32,6.17,9.69]: piece(TRIM,0,h,0,6.12,.285,6.12)
		piece(INK,0,12,0,8.66,4.26,8.66,"spire")
		post(GOLD,0,14.31,0,.157,1.25)
		for k in 4:
			loc(x,0,.8,k*90)
			piece(TRIM,0,8,2.84,2.83,2.76,.18)
			for j in 12:
				var a=j*TAU/12
				piece(WOOD,sin(a)*1.13,8+cos(a)*1.13,2.96,.11,.21,.08,"box",Vector3(0,0,-a))
			for j in 2:
				var hand=Node3D.new()
				add_child(hand)
				hand.transform=basis_local.translated_local(Vector3(0,8,3.03+j*.04))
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
		solid(0,3.62,0,5.39,7.25,5.39)
		piece("9e4936",0,8.38,0,6.12,2.54,6.12,"spire")
		flush()
		loc(0,0,0)
		weather_vane=Node3D.new()
		weather_vane.position=Vector3(x,5.76,-2.14)
		add_child(weather_vane)
		for j in 4:
			for i in range(1,13):
				piece(WOOD if i<4 else TRIM,sin(j*PI*.5)*i*.364,cos(j*PI*.5)*i*.364,0,.66 if j%2==0 else .388,.66 if j%2 else .388,.132)
		flush(weather_vane)
		for row in 4:
			for j in range(-5,6):
				loc(x+j*4,0,-39-row*5)
				post(WOOD,0,.97,0,.241,1.95)
				solid(0,1.,0,.47,2,.47)
				orb("629750",0,2.45,0,3.33,2.54,3.09)
				for k in 5: orb("cb4833",1.28*sin(k*1.256),1.87,1.28*cos(k*1.256),.249,.243,.249)
		loc(x,0,-36.52)
		item("box-open",0,.04,0,1.26)
		for k in [-1,0,1]: item("apple",k*.269,.464,0,.252)
		solid(0,.42,0,1.22,.84,.964,"harvest")
		titles["harvest"]="Собрать яблоки"
	flush()

func range_setup():
	for child in find_children("*","MeshInstance3D",true,false):
		if child.material_override is ShaderMaterial:
			if not child.mesh is PlaneMesh: child.visibility_range_end=119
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
	if weather_vane and absf(eye.x+740)<111: weather_vane.rotation.z+=dt*.32
	if absf(eye.x-previous_eye)<5: return
	previous_eye=eye.x
	var far=175 if budget_quality==2 else 121
	for stretch in district_chunks:
		var show_section=absf(eye.x-stretch[0])<far
		if stretch[2]==show_section: continue
		stretch[2]=show_section
		for child in stretch[1]:
			if child is MultiMeshInstance3D: child.visible=show_section
