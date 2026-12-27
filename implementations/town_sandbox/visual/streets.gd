extends "building.gd"
const Atlas=preload("../data/atlas.gd")
var titles={}
var fleet=[]
var clock=0.

func outdoors():
	loc(0,0,0)
	for k in [-1,1]:
		solid(k*22,-.3,0,36,.6,66)
		pave(k*22,.008,0,36,66,"c4aea1" if k<0 else "cdbb98",1)
		if k==1: solid(39.5,2,0,1,4,66)
		else:
			solid(-39.5,2,-27,1,4,12)
			solid(-39.5,2,11,1,4,44)
		solid(0,2,k*32.5,80,4,1)
		for edge in [[-25.75,14.5],[-5,17],[20.75,24.5]]:
			solid(k*4.05,.51,edge[0],.18,1.02,edge[1])
			piece("807974",k*4,-.78,edge[0],.5,1.76,edge[1])
			for h in [.39,.87]: piece(INK,k*4,h,edge[0],.086,.072,edge[1])
			for i in range(ceil(edge[1])):
				post(INK,k*4,.51,edge[0]-edge[1]*.5+i,.096,1.02)
	for z in Atlas.BRIDGES:
		solid(0,-.2,z,8,.4,5)
		pave(0,.01,z,8,.5*10,"bd8756",2)
		for side in [-1,1]:
			solid(0,.52,z+side*2.48,8.05,1.04,.15)
			bridge(z,side)
	for i in Atlas.BLOCKS.size():
		var v=Atlas.BLOCKS[i]
		solid(v[0],3,v[1],v[2],6,v[3])
		loc(v[0],0,v[1])
		house(["a","b","c","b"][i])
		loc(0,0,0)
	rim()
	water()
	harbour()
	linden()
	trade_street()
	flush()
	promenade()

func bridge(z,k):
	var rail=z+k*2.46
	for h in [.14,.98]:
		piece("82503c",0,h,rail,8.44,.13,.23)
	for i in range(-9,10): piece(INK,i*.44,.53,rail,.064,.83,.08)
	piece("553a32",0,-.17,rail,8.39,.45,.28)
	for j in [-1,1]:
		piece("6b5551",j*3.94,.04,rail,.44,2.38,.49)
		piece(GOLD,j*3.94,1.24,rail,.5,.09,.55)
		item("lantern",j*3.94,1.29,rail,-.47)
		piece("79462f",j*3.16,-.64,rail,.28,2.22,.31,"box",Vector3(0,0,j*.84))

func rim():
	# Side and rear streets continue behind the garden walls.
	for k in [-1,1]:
		loc(39*k,0,0,-k*90)
		for span in ([[0,66]] if k>0 else [[27,12],[-11,44]]):
			piece("a4553f",span[0],.89,0,span[1],1.78,.44)
			piece("e5c28c",span[0],1.8,0,span[1],.19,.56)
		for j in range(-5,6):
			if k<0 and j in [2,3]: continue
			piece("713c32",j*6,.96,0,.68,2,.61)
			piece(TRIM,j*6,1.99,0,.79,.12,.77)
			item("tree-oak-dark" if j%2 else "tree-oak",j*6,0,-2,-rng.randf_range(4.5,8.23),j*27)
		for j in range(-2,3):
			if k<0: continue
			loc(k*(49+abs(j)*.74),-.5,j*14,-k*90)
			house(["a","b","c"][posmod(j,3)])
	loc(0,0,0)
	piece("91584b",0,1.4,-32,80,2.81,.55)
	piece(TRIM,0,2.86,-32,80,.15,.62)
	for j in range(-4,5):
		item("tree-pinerounda",j*8.95,0,-34,-rng.randf_range(6.,10.),j*68)
		orb("548578",j*15,-2,-53,43,rng.randf_range(21.,41.),35)
	# Wharves at the water's edge
	for k in [-1,1]:
		piece(WOOD,k*21.6,-.64,32,35.6,1.31,.53)
		for j in range(18):
			post(WOOD,k*(4.4+j*2),-.21,31.9,.37,2.31)
			post(INK,k*(4.4+j*2),.87,31.9,.399,.15)
		for h in [.39,.71]: piece(INK,k*21.4,h,31.9,34,.069,.069)
		pave(k*21.59,.026,29,35.1,6,"ae7954",2)
		for j in range(7):
			item("rock-largea" if j%2 else "rock-largec",k*(13+j*6),-1.42,61+sin(j)*6,8+j*.42)
	# Low islands leave channels between the headlands. Keep the same
	# number of draws from the seeded generator as the old backdrop.
	for j in range(-4,5):
		var relief=rng.randf_range(13,31)
		var x=j*26.
		var z=114.+12.*sin(j*3.7)
		orb("507a76",x,-4,z,46,relief,28)
		orb("bdab80",x,-3.18,z-1.,54,5.3,34)
		for a in 6:
			var u=(a-2.5)*3.
			var level=-4.+relief*.5*sqrt(1.-u*u/529.)
			var height=4.+1.8*cos(5.1*j+a*1.67)
			piece("345f57",x+u,level+height*.31,z,2.8,height,2.8,"spire")
	flush()

func water():
	# The regional tide surface continues through the canal and out to sea.
	for b in [["boat-sail-a",27,39,9,-66],["boat-sail-b",-19,49,12,25],["boat-row-large",-1.56,13,4,0],
			["boat-fishing-small",15,36,6.1,80],["boat-row-large",2,-8,3.8,9],["buoy",0,38,1.4,0],["buoy",-4,38,1.4,0]]:
		item(b[0],b[1],-1.29,b[2],b[3],b[4])
		fleet.append(get_child(-1))
	loc(-8,-1.13,44)
	post("58545a",0,.26,0,8.7,1.34)
	for i in 7: post("da4c38" if i%2 else "fce5b5",0,1.52+i*1.72,0,4.87-i*.36,1.73)
	post(INK,0,12.88,0,4.25,.36)
	post("ffcf74",0,14.05,0,2.05,2.02)
	for j in 12:
		post(INK,sin(j*PI/6)*1.01,14,cos(j*PI/6)*1.01,.087,2.19)
		post(INK,sin(j*PI/6)*1.94,13.43,cos(j*PI/6)*1.94,.074,.81)
	post(INK,0,15,0,3.16,.22)
	piece("a7392d",0,15.92,0,3.39,1.84,3.39,"spire")
	post(INK,0,16.9,0,.088,1.89)
	loc(0,0,0)
	flush()

func _process(dt):
	clock+=dt
	for i in fleet.size():
		var boat=fleet[i]
		boat.position.y=-1.29+sin(clock*1.76+i)*.053
		boat.rotation.z=.034*sin(clock+i)

func harbour():
	loc(-6,0,24,180)
	solid(0,.61,0,3.2,1.22,1,"stall")
	piece(WOOD,0,.52,0,3.34,.991,1)
	for i in 13: piece(OAK,(i-6)*.25,.53,.52,.225,.84,.062)
	piece("cb884c",0,.99,0,3.53,.1,1.16)
	for j in [-1,1]:
		post(WOOD,j*1.48,1.3,0,.14,2.6)
		post(GOLD,j*1.48,2.42,0,.18,.26)
	flush()
	for i in 9: piece(INK if i%2 else TRIM,(i-4)*.42,2.63,0,.42,.13,1.97,"box",Vector3(.18,0,0))
	piece(INK,0,2.45,.97,3.78,.5,.08)
	sign.font_size=64
	# Linen runner and nameplate are visible from normal interaction distance.
	piece(INK,0,1.049,0,2.61,.017,1.18)
	piece(INK,0,.852,.597,2.61,.414,.028)
	for i in [-1,1]:
		piece(GOLD,i*1.217,1.061,0,.038,.009,1.18)
		piece(GOLD,i*1.217,.852,.614,.038,.418,.01)
		piece(GOLD,i*1.105,.857,.62,.086,.086,.026,"box",Vector3(0,0,PI/4))
	piece(GOLD,0,.683,.615,2.39,.026,.008)
	sign.transform=basis_local*Transform3D(Basis.IDENTITY,Vector3(0,.881,.632))
	sign.pixel_size=.0022
	flush(display)
	loc(0,0,0)
	solid(22,.6,26,1.6,1.2,1,"fish")
	var fish_height=item("table",22,.04,26,1.72).y
	item("barrel-open",23.41,.03,26,-1.09)
	item("fish",22,.04+fish_height,26,.76,42)
	for pos in [[-13,25],[-23,25],[-32,25],[31,24]]:
		loc(pos[0],0,pos[1],180)
		var food=pos[0]==-23
		solid(0,.56,0,4.18,1.12,1.86)
		var h=item("tablecloth",0,.03,0,2.57).y+.03
		item("barrel",-1.83,.04,.05,-1.1)
		item("box-open",1.94,.04,0,.86)
		for i in range(-2,3):
			item((["pie","loaf","cake","loaf-round","loaf-baguette"] if food else ["bag","pear","apple","honey","cheese"])[i+2],i*.45,h,0,.375,i*18)
		for k in [-1,1]: post(WOOD,k*1.46,1.35,0,.13,2.7)
		for i in range(-4,5):
			var tint=TRIM if i%2 else (RED if food else GREEN)
			piece(tint,i*.39,2.73,0,.39,.11,2.78,"box",Vector3(.14,0,0))
			piece(tint,i*.39,2.41,1.36,.39,.24,.065)
		flush()
	loc(0,0,0)
	for pt in [[6,30],[8,29],[12,30],[-12,30],[-24,29],[35,29]]:
		item("box",pt[0],.04,pt[1],1.22,pt[0])
		item("barrel",pt[0]+1.27,.04,pt[1],-.95)
		solid(pt[0]+.49,.62,pt[1],2.42,1.24,1.22)
	item("fountain-round-detail",-18,.021,19,3.87)
	solid(-18,.69,19,3.5,1.38,3.5)

func lamp(x,z):
	post(INK,x,1.41,z,.096,2.82)
	post(INK,x,.32,z,.32,.64)
	for h in [.68,2.74]: post(GOLD,x,h,z,.19,.12)
	post(INK,x,2.82,z,.36,.15)
	post("ffcf77",x,3.083,z,.31,.44)
	for i in 6:
		post(INK,x+.153*sin(i*PI/3),3.08,z+.153*cos(i*PI/3),.028,.45)
	piece(INK,x,3.44,z,.52,.33,.52,"spire")
	orb(GOLD,x,3.65,z,.087,.13,.087)
	solid(x,1.62,z,.33,3.24,.33)
	var bulb=OmniLight3D.new()
	bulb.position=basis_local*Vector3(x,2.71,z)
	bulb.light_color=Color("ffd083")
	bulb.omni_range=6.7
	add_child(bulb)
	lamps.append(bulb)

func canopy(h,seed_number):
	# A branching trunk and light-facing clusters, batched with the planters.
	var ochre=posmod(seed_number,4)==1
	var colors=["9c4a31","d67530","efa542","ffd477"] if ochre else ["315d48","4b844d","77a65a","acc967"]
	post("634532",0,h*.36,0,.32,h*.72)
	for j in 6:
		var theta=seed_number+j*2.4
		var r=.82+.2*sin(j*6.7+seed_number)
		var x=cos(theta)*r
		var z=sin(theta)*r
		var lift=j*.116
		piece("664333",x*.43,h*.548+lift*.51,z*.43,.14,1.66,.14,"pole",Vector3(z*.61,0,-x*.61))
		orb(colors[0],x,h*.686+lift,z,1.61,1.32,1.54)
		orb(colors[1],x*1.03,h*.72+lift,z*.95,1.73,1.42,1.67)
		orb(colors[2],x*.93,h*.789+lift,z*.97,1.45,1.29,1.51)
		orb(colors[3],x*.79,h*.872+lift,z*.72,.87,.8,1.14)
	orb(colors[2],0,h*.87,0,2.1,1.61,2.05)
	orb(colors[3],.09,h*.97,-.16,1.48,1.21,1.46)

func linden():
	for pt in Atlas.TREES:
		loc(pt[0],0,pt[1])
		canopy(rng.randf_range(4.72,5.86),int(pt[0]+pt[1]*3))
		solid(0,1,0,1.54,2,1.54)
		post("af7856",0,.126,0,1.93,.246)
		post("674d3d",0,.237,0,1.73,.062)
		for i in 9:
			item("grass-leafs",sin(i*2.1)*.52,.245,cos(i*2.1)*.52,.54,i*41)
			if i%2: item("flower-purplea" if pt[0]<0 else "flower-reda",sin(i*2.1)*.54,.26,cos(i*2.1)*.54,-.48)
		flush()
	loc(0,0,0)
	for pt in [[-24,-19],[-4.72,-12],[-4.67,2],[-4.67,17],[-32,16],[4.62,9],[4.64,-19],[19,-12],[24,4],[12,25],[29,25],[-16,22]]:
		lamp(pt[0],pt[1])
	# Backrests go on the building side. Leave room to pass on the street.
	for pt in [[-31,-11.24,180],[-13,-10.93,180],[-33.46,3.07,0],[24,19,0],[-19,29.3,0]]:
		loc(pt[0],0,pt[1],pt[2])
		for k in [-1,1]:
			for j in [-1,1]: post(INK,k*.81,.266,.235*j,.067,.5)
			piece(INK,k*.81,.76,-.246,.073,.61,.077)
			piece(INK,k*.81,.66,.01,.067,.071,.585)
			post(INK,k*.81,.567,.236,.055,.219)
			piece(INK,k*.81,.429,0,.082,.08,.54)
		for j in 4:
			piece("b0623a",0,.48,j*.133-.196,2.26,.051,.118)
			if j<3: piece("ac5734",0,.67+j*.148,-.288,2.23,.113,.065)
		var key="seat_"+str(pt[0])
		solid(0,.52,0,2.22,1.04,.61,key)
		titles[key]="Отдохнуть на скамейке"
		flush()
	for q in Atlas.PLACES:
		if q=="home": continue
		var v=Atlas.PLACES[q]
		basis_local=Atlas.frame(q)
		for k in [-1,1]:
			var x=k*(v[3]*.25+1)
			var z=v[4]*.5
			piece("8b513a",x,.56,z+.45,2.25,.39,.44)
			for i in range(-3,4):
				item("flower-yellowb" if i%2 else "flower-reda",x+i*.29,.75,z+.48,-.41)
			solid(x,.48,z+.45,2.25,.96,.53)
		flush()

func trade_street():
	loc(0,0,0)
	for x in [-22,-31]:
		var y=item("tableround",x,.03,16.8,1.25).y+.03
		item("plate-dinner",x,y,16.8,.33)
		for i in [-1,1]:
			item("chaircushion",x+i*1.08,.04,16.8,-1,-i*90)
			item("cup-coffee",x+i*.27,y,16.8,.26,i*90)
		solid(x,.54,16.8,2.94,1.08,1.45)
	for x in [23,31]:
		for z in [-17.96,-19.63]:
			piece("674937",x,.25,z,3.3,.51,1.21)
			solid(x,.38,z,3.3,.76,1.21)
			for i in range(-3,4):
				item("flower-purplea" if x==23 else "flower-yellowb",x+i*.41,.51,z,-.59,i*18)
	item("cart-high",16.3,.02,-18.84,2.5,33)
	solid(16.3,.63,-18.84,2.1,1.26,2.1)
	for i in 4:
		item("box",23.04,.02,-8.51+i*.72,.72)
		item("tree-log",22.81,.74,-8.51+i*.72,.71)
	solid(23,.64,-7.41,.8,1.28,2.98)

func promenade():
	loc(0,0,0)
	# Brick drainage channels and a brass inlay at either entrance to the two bridges.
	for k in [-1,1]:
		for z in [-18.35,-13.65,3.91,8.07]:
			var center=18 if z<0 else 13
			var width=27 if z<0 else 17
			piece("906955",k*center,.014,z,width,.009,.245)
			for i in width:
				piece("d6af87",k*(center-width*.5+i+.5),.022,z,.96,.01,.087)
		piece("b38464",k*4.86,.02,0,.29,.02,62.8)
		for z in Atlas.BRIDGES:
			post("c59a51",k*5,.031,z,1.02,.022)
			post(INK,k*5,.045,z,.89,.008)
			for j in range(4):
				piece(TRIM,k*5,.051,z,.052,.007,.77 if j%2==0 else .58,"box",Vector3(0,j*PI/4,0))
	flush()
	# Short, sagging strands of signal flags over the port. No collision at head height.
	for v in [[-15,23,-7.8,24],[-32,24,-22,24],[13,26,23,26]]:
		var span=Vector2(v[2]-v[0],v[3]-v[1])
		loc(v[0],0,v[1],-rad_to_deg(span.angle()))
		var length=span.length()
		for x in [0,length]:
			post(WOOD,x,2.23,0,.132,4.46)
			orb(GOLD,x,4.47,0,.19,.19,.19)
			solid(x,2.23,0,.18,4.46,.18)
		for i in 16:
			var t=(i+.5)/16.
			var y=4.34-.72*sin(t*PI)
			var slope=-.72*PI*cos(t*PI)/length
			piece(WOOD,t*length,y,0,length/15.14,.033,.036,"box",Vector3(0,0,slope))
			if i in [0,15]: continue
			var col=[TRIM,RED,GOLD,"2e8992"][i%4]
			for j in 7:
				piece(col,t*length,y-.035-j*.058,j*.015,length*.049*(1.-j/7.),.061,.026,"box",Vector3(0,0,slope))
		flush()
	loc(0,0,0)
	for pos in [[-30,15,-58],[26,18,-65],[-65,23,-4],[74,17,7],[32,19,77],[-44,16,67]]:
		for i in range(-3,4):
			orb("fffaea",pos[0]*2.1+i*6.2,pos[1]*3.1,pos[2]*2.1+sin(i)*6,24.5,16.-2.8*absf(i),20.36)
	flush()
