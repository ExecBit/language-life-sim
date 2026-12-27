extends "district.gd"
# One metre in the plan = one world unit. Front is local +Z.
var doors={}
var furniture={}
var switches={}
var lamps_on={}
var active_doors={}
var held=""
var preview_ok=false
var facing=0.
var flag=Node3D.new()
var provisions=[]
var glazing:StandardMaterial3D

func homes():
	add_child(flag)
	for id in Valley.HOMES:
		basis_local=Atlas.frame(id)
		var accent={"home":"39736d","farm":"a64d37","studio":"476692"}[id]
		var wall={"home":"fbdea9","farm":"ecb565","studio":"f6e8d1"}[id]
		pave(0,.036,0,9,8,"e2b982",2)
		for k in [-1,1]:
			solid(k*4.5,1.55,0,.26,3.1,8)
			if k<0: solid(0,1.55,-4,9,3.1,.27)
			else: solid(0,2.64,4,9,.76,.27)
			solid(k*2.575,1.14,4,3.85,2.28,.27)
			for side in [-1,1]:
				var sx=k*4.5
				# Window walls have actual reveals and views through to the next street.
				var old=basis_local
				basis_local=old*Transform3D(Basis(Vector3.UP,k*PI*.5),Vector3(sx,0,side*2))
				bay(4.,wall,accent,side==1 and k==-1)
				basis_local=old
			for side in [-1,1]:
				var old=basis_local
				basis_local=old*Transform3D(Basis(Vector3.UP,PI if side<0 else 0.),Vector3(k*(2.25 if side<0 else 2.575),0,side*4))
				bay(4.5 if side<0 else 3.85,wall,accent,side>0 and k<0)
				basis_local=old
			for side in [-1,1]:
				piece(WOOD,k*4.49,1.53,side*4,.31,3.06,.31)
			piece(WOOD,k*4.5,3.02,0,.3,.28,8.35)
			piece(WOOD,0,3.02,k*4,9.3,.28,.3)
		piece(wall,0,2.66,4,1.3,.84,.26)
		piece("ffeed3",0,3.10,0,9.3,.18,8.35)
		for x in [-3.65,-1.82,0,1.82,3.65]: piece("935d41",x,2.93,0,.14,.18,8.04)
		solid(0,3.14,0,9,.28,8)
		roof(id,wall,accent)
		porch(id,accent)
		yard(id,accent)
		# Two rear rooms with a common service wall, trim and thresholds.
		piece("f7ebd3",0,1.51,-2.14,.16,3.,3.52)
		solid(0,1.51,-2.14,.16,3.,3.52)
		for k in [-1,1]:
			partition(.249*k,.498,-.42)
			partition(3.088*k,2.76,-.42)
			piece("f7ebd3",k*1.103,2.62,-.42,1.21,.82,.16)
			for x in [.498,1.708]: piece(WOOD,x*k,1.12,-.42,.09,2.23,.23)
			piece(WOOD,k*1.103,2.237,-.42,1.30,.12,.232)
			piece(OAK,k*1.103,.049,-.42,1.28,.02,.22)
			post(INK,k*2,2.78,-1.82,.024,.4)
			post(accent,k*2,2.57,-1.82,.44,.17)
			orb("ffe4a3",k*2,2.474,-1.82,.24,.18,.24)
		flush()
		hinge(id,"entry",-.582,4.,1.164,1,-1,accent,id=="home","Вход")
		hinge(id,"bedroom",-.557,-.42,1.10,-1,1,"bc8356",true,"Спальня")
		hinge(id,"kitchen",.557,-.42,1.10,1,1,"b37548",true,"Кухня")
		bath(id,accent)
		interior(id,accent)
		flush()
	loc(0,0,0)

func bay(span,wall,accent,privacy):
	var sill=1.79 if privacy else 1.02
	var top=2.44
	var width=1.58
	for k in [-1,1]:
		piece(wall,k*(span+width)*.25,1.5,0,(span-width)*.5,3,.26)
		piece("f6ead2",k*.811,(sill+top)*.5,0,.108,top-sill+.15,.36)
		piece("fff0d6",0,top if k==1 else sill,0,1.8,.093,.405)
		piece("955d45",0,.23,k*.111,span,.39,.066)
		piece("f8dfaf",0,.423,k*.115,span,.038,.079)
		for i in 5:
			piece(accent,k*1.1,(sill+top)*.5+(top-sill)*(i-2)/5.,.172,.46,(top-sill)*.188,.073)
		for x in [.88,1.32]: piece(WOOD,k*x,(sill+top)*.5,.18,.05,top-sill,.09)
		if not privacy:
			for i in 5: piece("fff1c8" if i%2 else "edd3a4",k*(.67+i*.062),1.69,-.235+sin(i*3.)*.03,.076,1.72,.085)
	piece(wall,0,sill*.5,0,width,sill,.26)
	piece(wall,0,(top+3.)*.5,0,width,3.-top,.26)
	piece(TRIM,0,(top+sill)*.5,0,.058,top-sill,.122)
	piece(TRIM,0,top-.39,0,width,.048,.12)
	if not glazing:
		glazing=StandardMaterial3D.new()
		glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glazing.albedo_color=Color(.44,.8,.86,.19)
		glazing.cull_mode=BaseMaterial3D.CULL_DISABLED
		glazing.roughness=.08
	var glass=MeshInstance3D.new()
	glass.mesh=QuadMesh.new()
	glass.mesh.size=Vector2(width,top-sill)
	glass.material_override=glazing
	glass.transform=basis_local.translated_local(Vector3(0,(top+sill)*.5,0))
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	if not privacy:
		piece(WOOD,0,.886,.308,1.76,.206,.323)
		for i in range(-2,3):
			post(GREEN,i*.31,1.063,.31,.033,.23)
			orb(GREEN,i*.31,1.048,.33,.32,.16,.22)
			orb(GOLD if i%2 else RED,i*.31,1.19,.33,.18,.143,.15)

func roof(id,wall,accent):
	var tile={"home":"a14634","farm":"773b2e","studio":"37586a"}[id]
	for k in [-1,1]:
		var rot=Vector3(k*.558,0,0)
		piece(tile,0,4.19,k*2.32,10.22,.19,5.51,"box",rot)
		for i in 14:
			var z=i*.327+.16
			piece(tile if i%2 else Color(tile).darkened(.14).to_html(false),0,5.76-z*.624,k*z,10.31,.064,.089,"box",rot)
		for i in 32:
			var span=8.24-i*.253
			piece(wall,k*4.49,3.12+i*.079,0,.23,.084,span)
		for side in [-1,1]:
			piece(TRIM,side*5.09,4.18,k*2.34,.145,.278,5.56,"box",rot)
			piece(WOOD,side*4.68,4.12,k*2.26,.205,.226,5.45,"box",rot)
		piece(WOOD,0,2.76,k*4.63,10.28,.163,.15)
		piece(INK,0,2.725,k*4.74,10.38,.116,.13)
		post(INK,k*4.51,1.38,k*4.34,.133,2.73)
		for j in range(-6,7): piece(WOOD,j*.751,2.83,k*4.29,.115,.141,.86,"box",rot)
	piece(tile,0,5.72,0,10.41,.2,.26)
	for i in 11: piece("ad5737" if i%2 else "ba704d",2.93,4.32+i*.177,-1.88,.75,.168,.77)
	piece("633f38",2.93,6.21,-1.88,.93,.16,.92)
	# Projecting attic dormer
	piece(accent,0,4.37,2.71,2.16,1.37,1.22)
	piece(TRIM,0,4.41,3.36,1.64,1.13,.14)
	piece("376476",0,4.43,3.44,1.48,.93,.045)
	for i in [-1,0,1]: piece(TRIM,i*.37,4.43,3.48,.038,1,.057)
	piece(TRIM,0,4.46,3.48,1.49,.044,.058)
	piece(tile,0,5.197,2.44,2.63,.19,2.7,"box",Vector3(.1,0,0))

func porch(id,accent):
	pave(0,.044,4.87,3.53,1.86,"c08b5b",2)
	for k in [-1,1]:
		piece(WOOD,k*.675,1.176,4,.194,2.35,.448)
		piece(accent,k*1.52,1.23,5.37,.167,2.46,.163)
		piece(TRIM,k*1.52,.34,5.37,.26,.66,.26)
		item("pottedplant",k*3.84,.392 if id=="home" else .04,4.603,-1.06)
		solid(k*3.84,.57,4.603,.62,1.14,.62)
		solid(k*1.52,1.22,5.37,.24,2.44,.24)
		piece(WOOD,k*1.259,2.142,5.37,.122,.844,.129,"box",Vector3(0,0,k*.73))
		item("lantern",k*.904,1.65,4.29,-.39)
	piece(accent,0,2.43,5.37,3.4,.2,.189)
	piece("67443a",0,2.625,4.88,3.91,.158,2.16,"box",Vector3(.129,0,0))
	piece(WOOD,0,2.435,5.98,1.91,.333,.093)
	label({"home":"Lindenhof   4","farm":"Apfelhof   3","studio":"Atelier   8"}[id],0,2.432,6.038,.0034)
	item("rugrectangle",0,.055,4.62,1.14)

	for k in [-1,1]:
		for i in 4:
			piece("b36a4a",k*1.53,.462+i*.166,4.666,.1,.132,1.34)
	piece("9f4935",-1.56,1.12,5.51,.478,.34,.24)
	piece(INK,-1.56,1.174,5.64,.36,.055,.025)
	if id=="home":
		solid(-1.56,1.12,5.59,.48,.35,.231,"mail")
		titles.mail="Почтовый ящик"
		flush()
		piece(GOLD,-1.358,1.38,5.53,.042,.417,.047)
		piece(GOLD,-1.272,1.529,5.53,.183,.124,.047)
		flush(flag)

func partition(x,w,z):
	piece("f2dfbe",x,1.5,z,w,3,.16)
	piece(WOOD,x,.117,z,w,.16,.202)
	piece(OAK,x,2.86,z,w,.12,.218)
	solid(x,1.5,z,w,3,.16)

func hinge(id,room,x,z,width,sign_x,direction,paint,opened,title,yaw=0.):
	var key=id+"_"+room
	var old=basis_local
	basis_local=basis_local*Transform3D(Basis(Vector3.UP,yaw),Vector3(x,0,z))
	var h=1.86 if room=="fridge" else 2.17
	var leaf=solid(0,0,0,width,h,.092,key)
	leaf.get_child(0).position=Vector3(width*.5*sign_x,.041+h*.5,0)
	loc(0,0,0)
	var cx=width*.5*sign_x
	if room=="fridge":
		piece(paint,cx,.971,0,width,h,.085)
		piece(INK,cx,1.41,-.047,width,.02,.012)
		for y in [1.035,1.63]:
			piece(INK,-.766,y,-.079,.054,.36,.078)
			piece(TRIM,-.766,y,-.13,.052,.365,.035)
		piece("ffefb6",-.352,1.148,-.052,.216,.281,.012,"box",Vector3(0,0,-.153))
		for i in 4: piece(WOOD,-.359,1.186-i*.037,-.063,.132-i*.008,.009,.012,"box",Vector3(0,0,-.153))
		for i in 3: orb([RED,GOLD,GREEN][i],-.323+i*.093,1.27+i*.12,-.073,.063,.063,.038)
	else:
		piece(paint,cx,1.128,0,width,2.166,.084)
		for k in [-1,1]:
			for i in [0,1]:
				var y=.604+i*1.06
				piece(WOOD,cx,y,k*.047,width-.21,.917,.029)
				piece(paint,cx,y,k*.066,width-.262,.858,.021)
			var end=sign_x*(width-.158)
			piece(INK,end,1.052,k*.084,.083,.194,.028)
			piece(GOLD,end-sign_x*.051,1.09,k*.122,.174,.038,.086)
			for y in [.29,1.93]: post(INK,sign_x*.044,y,k*.051,.048,.14)
	flush(leaf)
	basis_local=old
	doors[key]=[leaf.rotation.y,leaf.rotation.y+direction*sign_x*PI*.5,opened,title]
	leaf.rotation.y=doors[key][int(opened)]
	titles[key]=title

func bath(id,accent):
	partition(-3.31,2.22,1.24)
	for i in [1.476,3.52]:
		var d=.55 if i<2 else .8
		piece("f7edce",-2.19,1.5,i,.16,3,d)
		solid(-2.19,1.5,i,.16,3,d)
	piece("f7edce",-2.19,2.64,2.43,.16,.78,1.54)
	pave(-3.28,.049,2.56,2.13,2.55,"accccc",3)
	for i in range(10):
		piece(accent if i%2 else "90beb4",-4.34,.78,1.46+i*.245,.048,1.42,.238)
	# Washbasin, mirror with a recessed shelf, towel and tub
	piece("c98653",-3.61,.457,1.633,1.04,.826,.53)
	orb("fff9e4",-3.61,.886,1.638,.96,.175,.61)
	post(INK,-3.61,1.,1.438,.059,.325)
	piece(INK,-3.61,1.145,1.534,.05,.05,.25)
	piece(WOOD,-3.61,1.656,1.36,.91,.878,.072)
	piece("a4cbd0",-3.61,1.656,1.412,.845,.815,.044)
	piece("fef5e2",-3.32,.19,3.32,1.84,.32,.81)
	for k in [-1,1]:
		piece(TRIM,-3.32,.42,3.32+k*.398,1.86,.34,.113)
		piece(TRIM,-3.32+.869*k,.42,3.32,.123,.34,.81)
	piece("73b8cd",-3.32,.335,3.32,1.62,.06,.68)
	solid(-3.32,.32,3.32,1.84,.63,.87)
	solid(-3.61,.47,1.64,1.,.92,.59,id+"_tap")
	titles[id+"_tap"]="Умыться"
	flush()
	hinge(id,"bath",-2.19,3.031,1.213,1,-1,accent,false,"Ванная",PI*.5)
func pantry(id,accent):
	# A wall rack over the storage chest leaves the sink and hob accessible.
	for x in [1.935,3.105]:
		piece(WOOD,x,1.584,-.575,.061,1.174,.094)
		for y in [1.143,1.635]: piece(OAK,x,y,-.736,.056,.069,.365)
	for y in [1.208,1.710]: piece(WOOD,2.52,y,-.731,1.38,.059,.414)
	for i in 5: post(TRIM,2.183,1.259+.037*i,-.767,.303,.032)
	for i in 3:
		var x=2.522+i*.208
		post([accent,TRIM,accent][i],x,1.355,-.726,.146,.219)
		post(OAK,x,1.476,-.726,.156,.029)
		item("mug",2.029+i*.221,1.744,-.754,.185,26+i*31)
	item("honey",2.922,1.745,-.738,-.276)
	# Enamel refrigerator, recessed shelves, double skin and a hinged door.
	var x0=3.756
	piece(INK,x0,.964,-.604,.913,1.85,.131)
	piece("e0f1df",x0,.967,-.682,.836,1.79,.047)
	for k in [-1,1]:
		piece(accent,x0+k*.426,.977,-.917,.067,1.86,.757)
		piece(accent,x0,.976+k*.902,-.917,.908,.067,.757)
	for i in 4: piece("acd6cf",x0,.423+i*.355,-.953,.788,.032,.529)
	for i in 3:
		post([TRIM,accent,TRIM][i],x0-.184+.177*i,1.286,-.962,.121,.254)
		post(RED,x0-.184+.177*i,1.428,-.962,.086,.031)
	item("bowl",x0,.799,-.974,.414)
	for i in 3:
		var fruit=Node3D.new()
		add_child(fruit)
		provisions.append([fruit,"apple",i])
		item("apple",x0+(i-1)*.125,.879,-.964,.137,i*89,fruit)
	var loaf=Node3D.new()
	add_child(loaf)
	provisions.append([loaf,"bread",0])
	item("loaf",x0,.444,-.958,.468,11,loaf)
	# Only the recessed front accepts input. Neither side gives access.
	solid(x0,.977,-.858,.906,1.88,.62)
	solid(x0,.977,-1.233,.774,1.759,.128,id+"_shelf")
	for k in [-1,1]: solid(x0+k*.424,.977,-1.226,.07,1.88,.136)
	titles[id+"_shelf"]="Проверить продукты"
	flush()
	hinge(id,"fridge",4.191,-1.366,.87,-1,1,accent,false,"Холодильник")

func interior(id,accent):
	var light=OmniLight3D.new()
	light.position=basis_local*Vector3(0,2.38,1.52)
	light.light_color=Color("ffdbad")
	light.light_energy=.47
	light.omni_range=7.6
	add_child(light)
	lamps_on[id]=light
	post(WOOD,0,2.731,1.52,.04,.57)
	piece(accent,0,2.437,1.52,.62,.279,.62,"spire")
	orb("ffe4a8",0,2.29,1.52,.285,.215,.285)
	var key=id+"_light"
	switches[key]=id
	piece(INK,.958,1.38,3.825,.197,.229,.074)
	piece(TRIM,.958,1.38,3.768,.116,.15,.057)
	solid(.958,1.38,3.801,.246,.279,.115,key)
	titles[key]="Выключатель"
	pantry(id,accent)
	# Kitchen, deep worktop, stove, pots, crockery, tiled floor
	pave(2.22,.048,-2.14,4.24,3.31,"f3ddae",3)
	for j in 3:
		var x=1.+j*1.315
		item("kitchensink" if j==1 else "kitchencabinet",x,.055,-3.411,1.314,0,self,.823)
		if j!=1: item("kitchencabinetupper",x+(j-1)*.081,1.65,-3.57,1.063)
		if j==0:
			item("cutting-board",x+.212,.916,-3.27,.639,8)
			item("kitchencoffeemachine",x-.342,.916,-3.47,-.568)
			item("cooking-spoon",x+.212,.95,-3.27,.378,15)
		if j==2:
			piece(INK,x,.928,-3.38,1.02,.024,.604)
			piece(INK,x,.501,-2.968,.887,.681,.071)
			piece("446572",x,.475,-2.922,.729,.398,.038)
			piece(TRIM,x,.705,-2.881,.68,.044,.058)
			for k in [-1,0,1]: orb(TRIM,x+k*.258,.776,-2.921,.073,.073,.054)
			for k in [-1,1]: post("6d6260",x+.249*k,.95,-3.38,.371,.032)
			item("bowl",x-.249,.973,-3.38,.366)
	solid(2.318,.47,-3.372,3.951,.903,.903,id+"_cook")
	titles[id+"_cook"]="Приготовить завтрак"
	if id!="home":
		item("bedsingle",-2.89,.04,-2.22,2.04)
		solid(-2.89,.39,-2.22,1.,.75,2.03)
		item("sidetabledrawers",-3.63,.04,.436,-.798)
		item("flower-purplea",-3.63,.838,.436,-.53)
		item("chest",2.52,.055,-.963,.843,180)
		solid(2.52,.44,-.963,.827,.796,.843,id+"_chest")
		titles[id+"_chest"]="Заглянуть в сундук"
	item("cabinetbeddrawer",-3.93,.04,-3.14,-.592)
	item("lamproundtable",-3.93,.632,-3.14,-.53)
	item("rugrectangle",-.975,.044,-2.245,1.29)
	item("rugrectangle",2.32,.04,1.865,2.43)
	item("loungesofa",3.72,.04,1.745,2.36,-90)
	solid(3.72,.49,1.745,1.03,.96,2.33,id+"_sofa")
	titles[id+"_sofa"]="Отдохнуть на диване"
	item("tablecoffee",2.425,.061,1.87,1.12)
	solid(2.425,.264,1.87,1.12,.456,.686)
	item("lamproundfloor",3.79,.04,3.275,-1.78)
	item("coatrackstanding",-1.658,.04,3.584,-1.853)
	solid(-1.658,.852,3.584,.39,1.7,.39)
	for k in [-1,1]:
		piece(WOOD,k*3.29,1.801,-.304,1.42,1.139,.091)
		piece(TRIM,k*3.29,1.801,-.24,1.311,1.026,.061)
		piece(accent,k*3.29,1.801,-.198,1.13,.862,.035)
		orb(GOLD,k*3.29-.254,1.954,-.166,.239,.246,.035)
		for j in [-1,0,1]: orb("a8bb76",k*3.29+.311*j,1.552,-.154,.484,.293+j*.054,.048)
	flush()
	moveable(id,"chair","chaircushion","Стул",1.46 if id=="studio" else 1.75,.059,2.45 if id=="studio" else 3.12,-.97,138)
	moveable(id,"pot","pottedplant","Растение",-1.71,.045,1.17,-.874)
	moveable(id,"books","books","Книги",2.372,.499,1.716,.347,13)
	moveable(id,"mug","cup-coffee","Чашка",2.479,.499,2.07,.19)
	if id=="farm":
		moveable(id,"crate","box-open","Ящик",-2.4,.048,.221,.61)
	elif id=="studio":
		item("desk",-2.863,.04,.414,1.751)
		solid(-2.863,.402,.414,1.751,.806,.775,"print")
		titles["print"]="Напечатать открытку"
		for k in 6: post([INK,RED,GOLD,GREEN,WOOD,accent][k],-3.54+.14*k,.897,.486,.105,.165)
	else: moveable(id,"bag","bag","Сумка",-3.89,.059,-1.036,-.567)

func moveable(id,suffix,art,title,x,y,z,size,yaw=0):
	var key=id+"_"+suffix
	var old=basis_local
	var body=solid(x,y,z,.2,.2,.2,key)
	loc(0,0,0)
	var dims=item(art,0,0,0,size,0,body)
	var hit=body.get_child(0)
	hit.shape.size=dims.max(Vector3.ONE*.138)
	hit.position.y=hit.shape.size.y*.5
	body.rotation_degrees.y=yaw
	basis_local=old
	furniture[key]=[id,body.transform]
	titles[key]=title+"   ·   поднять"

func refresh_homes(s):
	for prop in provisions:
		prop[0].visible=(s.d.apples if prop[1]=="apple" else s.amount("bread"))>prop[2]
	flag.visible=false
	for record in s.d.social.values():
		if record.get("letter",INF)<=s.d.day and not record.get("read",false): flag.visible=true
	titles.mail="Новое письмо" if flag.visible else "Почтовый ящик"
	for id in lamps_on: lamps_on[id].visible=s.d.lights.get(id,true)
	for key in doors:
		var spec=doors[key]
		var opened=s.d.doors.get(key,spec[2])
		titles[key]=spec[3]+("   ·   закрыть" if opened else "   ·   открыть")
		if key in active_doors and active_doors[key].opened!=opened:
			active_doors[key].tween.kill()
			active_doors.erase(key)
		if key not in active_doors: targets[key].rotation.y=spec[int(opened)]
	for key in furniture:
		if key==held: continue
		var place=s.d.placed.get(key,[])
		targets[key].transform=furniture[key][1] if place.is_empty() else Transform3D(Basis(Vector3.UP,place[3]),Vector3(place[0],place[1],place[2]))

func swing(key,s):
	if active_doors.has(key): return ""
	var body=targets[key]
	var spec=doors[key]
	var opened=not s.d.doors.get(key,spec[2])
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=body.get_child(0).shape
	query.collision_mask=17
	query.exclude=[body.get_rid()]
	var space=get_world_3d().direct_space_state
	for i in range(1,13):
		var angle=lerp_angle(body.rotation.y,spec[int(opened)],i/12.)
		query.transform=Transform3D(Basis(Vector3.UP,angle),body.position)*body.get_child(0).transform
		var hit=space.intersect_shape(query,1)
		if hit:
			if "foot" in OS.get_cmdline_user_args(): print("SWING ",key," ",i," ",hit[0].collider.position)
			return "Освободите место для двери"
	var tween=create_tween()
	active_doors[key]={"tween":tween,"opened":opened}
	s.d.doors[key]=opened
	tween.tween_property(body,"rotation:y",spec[int(opened)],.33).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func(): active_doors.erase(key))
	refresh_homes(s)
	return ""

func lift(key):
	held=key
	var body=targets[key]
	facing=body.rotation.y
	preview_ok=false
	body.collision_layer=0

func placement(camera):
	var body=targets[held]
	var aim=camera.global_position-camera.global_basis.z*1.85
	var query=PhysicsRayQueryParameters3D.create(camera.global_position,aim,1)
	var space=get_world_3d().direct_space_state
	var barrier=space.intersect_ray(query)
	if barrier and barrier.normal.y<.85: aim=barrier.position+barrier.normal*.44
	query.from=Vector3(aim.x,1.25,aim.z)
	query.to=Vector3(aim.x,-.14,aim.z)
	var floor_hit=space.intersect_ray(query)
	body.position=Vector3(aim.x,maxf(.056,floor_hit.get("position",Vector3.ZERO).y+.009),aim.z)
	body.rotation.y=facing
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.shape=body.get_child(0).shape
	shape.transform=body.transform*body.get_child(0).transform
	shape.collision_mask=17
	var room=furniture[held][0]
	var local=body.position-Atlas.frame(room).origin
	preview_ok=not floor_hit.is_empty() and Atlas.at(camera.global_position)==room and Atlas.at(body.position)==room and space.intersect_shape(shape,1).is_empty()
	preview_ok=preview_ok and not (absf(local.x)<.97 and local.z>2.42) and not (absf(local.z+.42)<.56 and absf(local.x)<2.33)
	if floor_hit:
		var base=floor_hit.collider
		# The whole footprint must be supported. A chair cannot balance on the edge of a mug.
		if body.position.y>.1:
			var size=shape.shape.size
			for i in [-1,1]:
				for j in [-1,1]:
					query.from=body.to_global(Vector3(i*size.x*.414,.062,j*size.z*.414))
					query.to=query.from-Vector3.UP*.13
					if space.intersect_ray(query).get("collider")!=base: preview_ok=false
		preview_ok=preview_ok and base.get_meta("key","") not in furniture and base.get_meta("key","") not in doors

func release(s,commit):
	if held=="": return
	var body=targets[held]
	if commit and preview_ok: s.d.placed[held]=[body.position.x,body.position.y,body.position.z,facing]
	body.collision_layer=3
	held=""
	refresh_homes(s)
# Objects characteristic of the occupant. Keep the main approach to the
# entrance and the walk from the porch around the west side unobstructed.
func yard(id,accent):
	if id=="home":
		for x in [-3.23,3.23]:
			piece("985938",x,.167,4.783,2.079,.331,1.12)
			piece("714432",x,.355,4.783,1.96,.052,1.03)
			for i in 7:
				var point=x+(i-3)*.286
				orb("62995b",point,.468,5.16,.332,.29,.298)
				item("flower-yellowb" if i%2 else "flower-reda",point,.489,5.157,-.423)
			solid(x,.249,4.783,2.079,.498,1.12)
		for j in 3:
			piece("bc8658",-3.41,.184+j*.14,-.866,1.34,.126,.516)
			piece(WOOD,-3.41,.092+j*.14,-.866,1.4,.034,.561)
	else:
		for side in [-1,1]:
			for i in range(10):
				piece("93613c",side*(1.93+i*.359),.466,6.32,.206,.93,.108)
				piece("b07a4b",side*(1.93+i*.359),.945,6.32,.213,.179,.172,"spire")
			for h in [.22,.705]: piece(WOOD,side*3.54,h,6.238,3.49,.088,.12)
			solid(side*3.54,.45,6.32,3.49,.9,.16)
		pave(0,.035,6.89,2.88,2.3,"d1b085",1)
	if id=="farm":
		# Log rack and a deep roof over the farm's service entrance.
		piece("835140",4.94,2.45,.42,2.55,.14,5.72,"box",Vector3(0,0,-.22))
		for z in [-2.08,2.85]:
			piece(WOOD,6.,1.142,z,.156,2.284,.156)
			solid(6.,1.142,z,.156,2.284,.156)
		for j in 4:
			for i in range(8-j):
				piece("795032",5.34,.236+j*.309,-1.34+i*.354+j*.168,.35,1.09,.35,"pole",Vector3(0,0,PI*.5))
				piece("d6a86f",5.897,.236+j*.309,-1.34+i*.354+j*.168,.266,.034,.266,"pole",Vector3(0,0,PI*.5))
		solid(5.34,.661,-.09,1.123,1.32,2.95)
		item("cart-high",5.34,.041,1.97,1.6,90)
		solid(5.34,.627,1.97,.94,1.24,1.57)
		for i in range(3):
			piece("ae5b39",2.31,1.517+i*.216,-3.792,1.17,.071,.168)
			for j in range(4): item("apple",1.897+j*.275,1.554+i*.216,-3.795,.137)
	elif id=="studio":
		for i in 9:
			piece(accent if i%2 else TRIM,2.58+(i-4)*.277,2.537,4.611,.278,.102,1.08,"box",Vector3(.229,0,0))
			piece(accent if i%2 else TRIM,2.58+(i-4)*.277,2.338,5.124,.277,.189,.055)
		for x in [1.71,2.23,2.75]:
			piece(WOOD,x,1.,3.254,.064,2.01,.087,"box",Vector3(.144,0,0))
		piece(WOOD,2.23,1.39,3.146,1.284,1.23,.093)
		piece(TRIM,2.23,1.39,3.076,1.16,1.124,.053)
		piece("46818c",2.23,1.42,3.04,1.032,.909,.038)
		for j in 5: piece("ddbc72",1.885+.163*j,1.293,3.012,.118,.254+.111*j,.044)
		orb(GOLD,1.973,1.716,3.012,.195,.197,.032)
		solid(2.23,1.,3.207,1.31,2,.271)
