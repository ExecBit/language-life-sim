"""Author the ten original coastal residents. Standard library only, no input assets.
Metres, right-handed VRM 0 T pose facing -Z. Bodies use weighted ring sections.
The little moving details of the face have their own compact morph mesh.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, tau, isfinite
import json
import struct
import sys

# Profiles define individual palettes, shoulder breadth and face width.
#     Skin      Hair     Tips     Eye      Fabric   Lining   Detail   Leg      Width  Face
CAST = {
 'ida': ('ffe0d2','462945','bf6778','279eaa','184763','f5ebd8','2da498','312444',.90,1.00),
 'leni':('ffdbbd','bc4233','ffb36b','2872ad','af3547','fff3db','71bec0','4a2b47',.88,.97),
 'tom': ('c58562','402635','c16045','6aaa76','24616a','f7e4c7','a15a38','393650',1.14,1.04),
 'mila':('a8644d','322340','985a88','efa133','176054','ffedca','e69139','352442',.88,1.00),
 'ben': ('d99270','9daeca','fff0d3','2864a4','22334f','f1e4c8','db7a35','252940',1.12,1.06),
 'pia': ('bd7557','522236','e15c74','d87059','783044','ffe5ce','cd5972','362337',.91,.982),
 'otto':('e4a783','545674','c5bddd','3f8688','212b4a','f4ecd8','bb4b48','252439',1.06,1.02),
 'nika':('ffe1d2','332659','a761cd','16bca0','ed9041','fff0d7','237686','34284b',.86,.952),
 'finn':('f7c4a4','a74d31','ffc671','349bc4','385783','fff0ce','b8384b','273450',.949,.97),
 'eve': ('eeb48b','ae602f','ffcf75','749e3b','426755','fff1c9','da7735','51353b',.919,1.00)
}
GOLD='f2b862'
INK='2d1f39'
PEARL='fff6db'
phase_names=['blink','angry','fun','joy','sorrow','surprised','a']

def shade(c,f):
    return bytes(min(255,round(x*f)) for x in bytes.fromhex(c)).hex()

def tint(c,d,f):
    t=min(1.,max(0.,f))
    return bytes(round(a+(b-a)*t) for a,b in zip(bytes.fromhex(c),bytes.fromhex(d))).hex()

def vec(a,b):
    return tuple(x-y for x,y in zip(a,b))

def unit(a):
    s=sqrt(sum(v*v for v in a)) or 1
    return tuple(v/s for v in a)

def cross(a,b):
    x,y,z=a
    u,v,w=b
    return (y*w-z*v,z*u-x*w,x*v-y*u)

class Surface:
    def __init__(self):
        self.v,self.colors,self.weights,self.faces,self.uv=[],[],[],[],[]
        self.shapes=[[] for _ in phase_names]

    def vertex(self,pos,col,bone,shape=None,uv=(.5,.5)):
        self.uv.append(uv)
        self.v.append(pos)
        self.colors.append(tuple((i/255)**2.2 for i in bytes.fromhex(col)))
        self.weights.append((bone,bone,1.) if isinstance(bone,str) else bone)
        if shape:
            for i,arr in enumerate(self.shapes):
                arr.append(shape(i,*pos))

    def loft(self,bone,c,rows,n=12,center=(0,0,0),angle=0,tilt=0,uv=None,sculpt=None,caps=True):
        """Join closed cross-sections. A point at either end uses one vertex."""
        prev=[]
        for j,(y,rx,rz,*offset) in enumerate(rows):
            ox,oz=(offset+[0,0])[:2]
            row=[]
            for i in range(1 if rx==rz==0 else n):
                u=tau*i/n
                x,z=ox+rx*sin(u),oz-rz*cos(u)
                a,b=x*cos(angle)-y*sin(angle),x*sin(angle)+y*cos(angle)
                pos=(center[0]+a,center[1]+b*cos(tilt)-z*sin(tilt),center[2]+z*cos(tilt)+b*sin(tilt))
                col=c[j] if isinstance(c,list) else c
                joint=bone(y) if callable(bone) else bone
                if sculpt: pos,col,joint=sculpt(pos,col,joint,j,i,u)
                row.append(len(self.v))
                self.vertex(pos,col,joint,uv=uv(i,j,pos) if uv else (.5,.5))
            if prev:
                for i in range(n):
                    a,b=[prev[k%len(prev)] for k in (i,i+1)]
                    d,e=[row[k%len(row)] for k in (i,i+1)]
                    if d!=e: self.faces.append((a,d,e))
                    if a!=b: self.faces.append((a,e,b))
            if caps and j in [0,len(rows)-1]:
                for i in range(1,len(row)-1):
                    face=row[0],row[i],row[i+1]
                    self.faces.append(face if not j else face[::-1])
            prev=row

    def gem(self,bone,c,x,y,z,w,h,d,a=0,n=7):
        self.loft(bone,[shade(c,.74),c,shade(c,1.11),c],
                  [(-h,0,0),(-h*.33,w,d),(h*.44,w*.89,d*.92),(h,0,0)],n,(x,y,z),a)

    def wire(self,bone,c,path,r=.002,n=5,loop=False):
        """Continuous tubing for glasses, piping and chains, no overlapping beads."""
        start=len(self.v)
        for j,v in enumerate(path):
            q=path[(j-1)%len(path)] if j or loop else v
            t=path[(j+1)%len(path)] if j<len(path)-1 or loop else v
            tangent=unit(vec(t,q))
            normal=unit(cross(tangent,(0,0,1) if abs(tangent[2])<.98 else (0,1,0)))
            up=cross(tangent,normal)
            for i in range(n):
                b=tau*i/n
                self.vertex(tuple(v[k]+r*(normal[k]*cos(b)+up[k]*sin(b)) for k in range(3)),c,bone)
                if j or loop:
                    prev=start+((j-1)%len(path))*n
                    this=start+j*n
                    a,m=prev+i,prev+(i+1)%n
                    d,e=this+i,this+(i+1)%n
                    self.faces.extend([(a,m,e),(a,e,d)])

    def normals(self):
        result=[[0,0,0] for _ in self.v]
        for face in self.faces:
            a,b,c=[self.v[i] for i in face]
            normal=cross(vec(b,a),vec(c,a))
            for index in face:
                for k in range(3): result[index][k]+=normal[k]
        return [unit(s) for s in result]

class Resident:
    def __init__(self,name):
        self.name=name
        w=CAST[name][-2]
        self.body=Surface()
        self.face=Surface()
        self.joints={}
        self.joint('hips','C_Hips',None,0,.865,0)
        self.joint('spine','C_Spine','hips',0,.981,0)
        self.joint('chest','C_Chest','spine',0,1.114,0)
        self.joint('upperChest','C_UpperChest','chest',0,1.264,0)
        self.joint('neck','C_Neck','upperChest',0,1.372,0)
        self.joint('head','C_Head','neck',0,1.474,-.012)
        for side,s in [('left',-1),('right',1)]:
            l=side[0].upper()+'_'
            add=lambda key,suffix,parent,x,y,z=0: self.joint(side+key,l+suffix,parent,x*s,y,z)
            add('UpperLeg','UpperLeg','hips',.083,.817)
            add('LowerLeg','LowerLeg',side+'UpperLeg',.083,.452,-.019)
            add('Foot','Foot',side+'LowerLeg',.083,.104,.001)
            add('Toes','ToeBase',side+'Foot',.083,.043,-.136)
            add('Shoulder','Shoulder','upperChest',.073,1.323)
            add('UpperArm','UpperArm',side+'Shoulder',.177*w,1.33)
            add('LowerArm','LowerArm',side+'UpperArm',.177*w+.243,1.33)
            add('Hand','Hand',side+'LowerArm',.177*w+.471,1.33)
            add('Eye','FaceEye','head',.043,1.55,-.109)
        def torso(y):
            for i,(pivot,p,q) in enumerate([(.972,'hips','spine'),(1.114,'spine','chest'),(1.254,'chest','upperChest')]):
                if y<pivot+.069:
                    return (p,q,min(1,max(0,(pivot+.069-y)/.138)))
            return 'upperChest'
        self.portrait()
        self.outfit(torso)

    def joint(self,key,suffix,parent,*v):
        self.joints[key]=(len(self.joints),('J_Adj_' if key.endswith('Eye') else 'J_Bip_')+suffix,parent,v)

    def outfit(self,torso):
        name,b=self.name,self.body
        skin,hair,tip,iris,coat,linen,accent,legs,w,jaw=CAST[name]
        slim=name in ('ida','leni','mila','pia','nika','eve')
        leather='513041' if slim else '4a3040'
        edge=shade(coat,.62)
        metals='e5c181' if name!='ben' else 'f3a347'
        light=tint(coat,linen,.19)
        tall=name in ('nika','ben','eve','mila','otto')
        skirt=name in ('ida','leni','mila','pia')
        boot=accent if name=='ben' else '47304a' if name in ('ida','nika') else '673938'
        for side,k in [('left',-1),('right',1)]:
            thigh,shin,foot=side+'UpperLeg',side+'LowerLeg',side+'Foot'
            def leg(y):
                return (thigh,shin,min(1,max(0,(y-.397)/.11)))
            x=.083*k
            cuff=.382 if tall else .244 if slim else .198
            calf=.9 if slim else 1.12
            trouser=[(.127,.047,.058),(.22,.047,.053),(.318,.061,.061,0,.006),
                      (.395,.056,.055,0,-.011),(.445,.054,.053,0,-.021),(.488,.058,.06,0,-.019),
                      (.563,.066,.071,0,-.013),(.72,.083,.086),(.816,.083,.089)]
            b.loft(leg,[legs,legs,legs,shade(legs,.92),legs,legs,shade(legs,1.08),legs,legs],
                   [(y,r*calf,d*calf,*p) for y,r,d,*p in trouser],10,(x,0,0))
            b.loft(shin,[leather,boot,shade(boot,1.09),boot,leather,metals],[
                (.089,.052*calf,.057),(.154,.054*calf,.061),(.163,.048*calf,.058),
                (max(.174,cuff-.047),.069*calf,.072),(cuff-.014,.074*calf,.074),(cuff,.073*calf,.074)],10,(x,0,0))
            b.loft(shin,edge if slim else leather,[(cuff-.026,.078*calf,.078),(cuff-.009,.078*calf,.078)],10,(x,0,0),caps=False)
            b.gem(shin,metals,x+k*.047*calf,cuff-.017,-.064,.013,.012,.007,pi/4,n=4)
            boot_width=.059 if slim else .072
            sole=[(.004,.91*boot_width,.127,0,-.052),(.024,boot_width,.134,0,-.055),(.034,boot_width,.133,0,-.055)]
            b.loft(foot,[INK,leather,metals if name in ('nika','otto','mila') else leather],sole,12,(x,0,0))
            b.loft(foot,[boot,boot,shade(boot,1.24),boot,boot],[(.033,boot_width,.133,0,-.055),
                   (.061,boot_width,.129,0,-.054),(.08,.947*boot_width,.107,0,-.041),
                   (.117,.048*calf,.068,0,-.013),(.148,.051*calf,.054)],12,(x,0,0))
            b.loft(foot,leather,[(.095,.055*calf,.083,0,-.024),(.111,.055*calf,.078,0,-.016)],10,(x,0,0),caps=False)
            arm,elbow,hand=side+'UpperArm',side+'LowerArm',side+'Hand'
            def sleeve(y):
                return (arm,elbow,min(1,max(0,(.303-y)/.116)))
            pt=(.177*w*k,1.33,0)
            a=-k*pi*.5
            cuff_y={'leni':.174,'mila':.162,'tom':.255,'pia':.156,'eve':.27,'finn':.304}.get(name,.438)
            puff=name in ('leni','mila','pia','nika','eve')
            shell=linen if puff or name=='finn' else coat
            if name=='tom': shell=light
            rad=.87 if slim else 1.
            b.loft(sleeve,[skin,skin,tint(skin,leather,.12),skin,skin],
                [(.119,.043*rad,.046*rad),(.211,.04*rad,.041*rad),(.249,.037*rad,.036*rad),
                 (.31,.042*rad,.043*rad),(.49,.026*rad,.026*rad)],9,pt,a)
            if puff:
                b.loft(sleeve,[shell,shell,shade(shell,.91),shell],[
                    (-.061,.024,.024),(.025,.069,.069),(.088,.075,.075),(.128,.051,.056)],11,pt,a)
            b.loft(sleeve,[shell,shell,shade(shell,.92),shell,shade(shell,.81)],[
                (-.062,.023,.025),(.007,.062*rad,.066*rad),(.104,.055*rad,.059*rad),
                (.233 if cuff_y>.256 else cuff_y-.049,.056*rad,.057*rad),(cuff_y,.057*rad,.062*rad)],10,pt,a)
            cuff_color=coat if puff else edge
            b.loft(sleeve,[cuff_color,metals,cuff_color,cuff_color,metals],
                   [(cuff_y-.044,.06,.065),(cuff_y-.038,.062,.066),(cuff_y-.033,.062,.066),
                    (cuff_y-.008,.056,.061),(cuff_y,.057,.061)],10,pt,a)
            if name in ('tom','nika','mila','ben','eve','finn'):
                size=.401 if name not in ('nika','mila') else .299
                b.loft(elbow,[leather,accent if slim else coat,leather,metals],
                       [(size,.044,.047),(size+.012,.045,.047),(.456,.032,.034),(.47,.032,.034)],9,pt,a)
            glove=name in ('tom','ben','otto','nika')
            glove_color=(linen if name=='otto' else leather) if glove else skin
            # Thin separate fingers. The four knuckles sit on a shallow arc.
            b.loft(hand,glove_color,[(.46,.025,.026),(.497,.023,.039),(.55,.018,.036)],8,pt,a)
            for i in range(4):
                length=[.603,.612,.605,.593][i]
                z=(i-1.5)*.017
                b.loft(hand,skin if name in ('tom','nika') else glove_color,[
                    (.535,.014,.009,0,z),(.569,.011,.008,0,z),
                    (length-.005,.008,.007,-.009,z*.97),(length,0,0,-.012,z*.955)],6,pt,a)
            b.gem(hand,glove_color,pt[0]+k*.516,pt[1]-.016,-.035,.035,.013,.016,-k*.51)

        # Fine embroidery is indexed by the circumferential UV of one garment.
        def woven(n,rows):
            return lambda i,j,p:(5.03+.94*i/n,j/(rows-1))
        def pleat(p,c,joint,j,i,t):
            x,y,z=p
            fold=(1 if i%2 else -1)*max(.0,.9-y)*.051
            x+=fold*sin(t)
            z-=fold*cos(t)
            if name=='mila': y+=max(.0,.87-y)*.19*sin(t+.7)
            if name=='ida': y+=max(0.,.86-y)*.15*cos(t)
            lift=min(1.,abs(x)*16)*min(.93,max(0.,(.85-y)*12.))
            return (x,y,z),shade(c,.82 if i%4==0 else 1.),('hips','rightUpperLeg' if x>=0 else 'leftUpperLeg',1-lift)
        b.loft('hips',legs,[(.766,.124*w,.081),(.819,.158*w,.096),(.94,.148*w,.091)],14)
        if skirt:
            hem={'ida':.585,'leni':.608,'mila':.654,'pia':.623}[name]
            skirt_color=coat if name!='mila' else accent
            for layer in (0,1):
                y=hem+.041*layer
                radius=(.248+.011*layer)*w
                c=skirt_color if layer else linen
                edge_color=metals if layer else tint(linen,coat,.28)
                b.loft('hips',[edge_color,c,c,edge_color,c,shade(c,.74)],[
                    (y,radius,.197+layer*.009),(y+.013,radius-.003,.195+layer*.008),
                    (y+.035,radius-.009,.188+layer*.01),(y+.041,radius-.009,.188+layer*.01),
                    (.814,.19*w+.01*layer,.141+layer*.009),(.946,.139*w,.106)],
                    32,sculpt=pleat,caps=False,uv=woven(32,6) if layer else None)
        elif name in ('nika','eve'):
            for side,k in [('left',-1),('right',1)]:
                color=coat if name=='eve' else legs
                b.loft(side+'UpperLeg',[metals,color,color,shade(color,.81)],[
                    (.66,.086,.092,0,-.006),(.692,.09,.096),(.782,.095,.105),(.859,.076,.094)],
                    11,(k*.082,0,0))
            b.loft('hips',[color,color,leather],[(.752,.156,.118),(.823,.177,.125),
                   (.946,.154*w,.112)],16)
        fabric=linen if name in ('leni','mila','pia','eve','nika') else coat
        band=leather if name in ('eve','tom','finn','ben') else edge
        # The bust, waist, ribcage and shoulders retain separate profiles in motion.
        rows=[(.877,.144*w,.091),(.928,.147*w,.102),(1.016,.126*w,.084),
              (1.091,.131*w,.091),(1.182,.16*w,.111,0,-.012),
              (1.246,.173*w,.118,0,-.012),(1.302,.186*w,.1),
              (1.354,.161*w,.078),(1.386,.059,.054)]
        b.loft(torso,[shade(fabric,.83),fabric,fabric,fabric,shade(fabric,.9),fabric,fabric,fabric,fabric],rows,18)
        b.loft('neck',[shade(skin,.85),tint(skin,leather,.21),skin],
               [(1.342,.057,.052),(1.41,.039,.043),(1.489,.043,.046)],13)
        if name in ('nika','ida','ben','otto','finn'):
            # Split travelling mantle. A central opening shows the contrast placket.
            def mantle(p,c,joint,j,i,t):
                x,y,z=p
                front=abs(cos(t)) if z<0 else 0
                y+=front**5*max(0,1.36-y)*.61
                if name=='ida' and y<1.36: y-=.131*max(0.,-cos(t))**2
                if name=='ben' and x<0: y-=.72*max(0,1.36-y)*(-x/.27)
                if name=='finn': y+=max(.0,1.36-y)*.38
                if name=='nika': y+=max(.0,1.36-y)*.26
                return (x,y,z),c,joint
            b.loft('upperChest',[edge,metals,light,coat,coat],[
                   (1.228,.238*w,.165),(1.237,.239*w,.165),(1.256,.239*w,.162),
                   (1.361,.201*w,.119),(1.407,.071,.074)],24,sculpt=mantle,caps=False,uv=woven(24,5))
            for k in (-1,1):
                b.loft('upperChest',[metals,linen,linen],[(1.188,0,0,.062*k,-.135),
                    (1.284,.033,.01,.067*k,-.136),(1.381,.013,.012,.048*k,-.061)],6)
                b.wire('upperChest',metals,[(k*.031,1.333,-.16),(k*.067,1.292,-.16),
                       (k*.118,1.283,-.153),(k*.147,1.307,-.117)],.0027)
            if name in ('otto','ben'):
                for j in range(3):
                    for k in (-1,1):
                        b.gem('chest',metals,.061*k,1.102+.051*j,-.09-.017*j,.009,.009,.006)
        else:
            # Fitted waistcoat with a front panel, two rows of lacing and a shoulder yoke.
            vest=coat if name!='tom' else accent
            b.loft(torso,[edge,vest,vest,shade(vest,1.18),vest],[
                    (.902,.158*w,.114),(.938,.151*w,.105),(1.018,.133*w,.096),
                    (1.128,.154*w,.112),(1.174,.161*w,.127)],16)
            for k in (-1,1):
                b.loft('upperChest',[vest,vest,vest,vest],[
                    (1.136,.027,.014,.093*k,-.098),(1.239,.028,.012,.096*k,-.111),
                    (1.332,.023,.02,.114*k,-.071),(1.363,.022,.015,.11*k,-.041)],7)
                b.gem('upperChest',metals,.098*k,1.247,-.126,.01,.012,.005)
            if name in ('pia','mila'):
                for k in (-1,1):
                    b.wire('chest',metals,[(.037*k*(-1)**i,1.027+i*.033,-.099-i*.007) for i in range(5)],.003)
            if name in ('leni','pia'):
                def apron(p,c,joint,j,i,t):
                    x,y,z=p
                    y+=max(0.,.912-y)*.49*abs(sin(t))**4
                    return pleat((x,y,z),c,joint,j,i,t)
                b.loft('hips',[linen,shade(linen,.86),linen,linen,linen],[
                    (.685,.216,.224),(.699,.209,.218),(.721,.209,.216),
                    (.831,.184,.174),(.957,.137,.116)],28,sculpt=apron,caps=False,uv=woven(28,5))
        # Belts, hip pouches, buckles and asymmetric key fobs.
        b.loft(torso,[metals,band,band,metals],[(.934,.158*w,.122),(.941,.158*w,.122),
               (.988,.147*w,.112),(.995,.145*w,.111)],18,caps=False)
        b.gem('spine',metals,0,.965,-.119,.038,.033,.009,n=6)
        b.gem('spine',accent,0,.965,-.126,.022,.02,.005,n=6)
        if name not in ('ida','pia','otto'):
            k=-1 if name in ('nika','mila') else 1
            q=k*.121*w
            b.loft('hips',[leather,shade(leather,1.33),leather],[
                (.823,.056,.029),(.842,.062,.032),(.946,.057,.034)],8,(q,0,-.112))
            b.loft('hips',[leather,shade(leather,1.56),leather],[
                (.87,0,0),(.906,.056,.011),(.945,.055,.012)],7,(q,0,-.141))
            b.gem('hips',metals,q,.893,-.154,.008,.009,.004)
            if name=='tom':
                for i in range(2):
                    b.loft('hips',('d79640',INK)[i],[(.911,.007,.006),(1.008,.007,.006)],6,(q-.017*i,0,-.13))
        else:
            b.wire('hips',metals,[(0,.956,-.124),(-.057,.886,-.149),
                    (-.111,.876,-.124),(-.145*w,.947,-.076)],.003)
            b.gem('hips',accent,-.075,.874,-.152,.011,.029,.008)
        # Separate neck silhouettes read at dialogue distance. Place the
        # brooch and the embroidered ribbon in front of the shoulder cape.
        uc='upperChest'
        silk=accent if name!='ben' else 'ba3844'
        if name in ('ida','mila','pia','otto','nika','leni'):
            collar=linen if name in ('ida','mila','leni') else edge
            b.loft(uc,[edge,collar,collar,metals,collar],
                   [(1.37,.081,.093),(1.4,.066,.071),(1.419,.061,.064),(1.424,.063,.066),
                    (1.429,.063,.067)],16,caps=False)
        elif name in ('finn','ben'):
            b.loft(uc,[shade(silk,.62),silk,shade(silk,1.14),silk,shade(silk,1.1)],
                   [(-.052,.116,.139),(.007,.129,.14),(.019,.106,.114),
                    (.029,.109,.104),(.057,.085,.092)],16,(0,1.37,0),angle=-.085)
        else:
            for k in (-1,1):
                b.loft(uc,[shade(linen,.71),linen,linen],[(1.261,0,0,k*.041,-.137),
                      (1.332,.042,.014,k*.062,-.095),(1.394,.014,.028,k*.052,-.057)],7)
        if name in ('ida','leni','pia','nika'):
            # Folded bow with two flared tails and a coloured lining.
            for k in (-1,1):
                b.loft(uc,[shade(silk,.72),silk,shade(silk,1.21),silk,shade(silk,.85)],
                      [(0,.011,.01),(.032,.025,.014),(.069,.038,.019),
                       (.078,.038,.016),(.088,.032,.011)],8,(0,1.348,-.149),-k*1.35)
                b.loft(uc,[edge,silk,shade(silk,1.1),silk],[
                      (1.19+.017*k,0,0,k*.069,-.148),(1.226+.017*k,.029,.008,k*.05,-.156),
                      (1.291,.021,.009,k*.039,-.169),(1.35,.014,.015,0,-.153)],6)
                b.wire(uc,metals,[(k*.02,1.336,-.164),(k*.065,1.339,-.16),
                                   (k*.078,1.353,-.168)],.0018)
        elif name=='otto':
            b.loft(uc,[linen,edge,linen,linen,shade(linen,.76)],[(1.159,0,0,0,-.134),
                     (1.211,.042,.01,0,-.139),(1.237,.048,.013,0,-.137),
                     (1.334,.02,.018,0,-.15),(1.376,.051,.017,0,-.115)],9)
        elif name in ('mila','eve'):
            for j in range(6):
                a=tau*j/6
                b.gem(uc,silk,.032*sin(a),1.335+.032*cos(a),-.13,.014,.037,.014,-a,n=6)
        elif name=='finn':
            for j in range(2):
                b.loft(uc,[silk,metals,silk,silk,silk],[(1.019+j*.104,.034,.013,-.089+j*.15,-.13),
                    (1.038+j*.104,.034,.013,-.089+j*.15,-.134),(1.055+j*.105,.034,.013,-.09+j*.15,-.135),
                    (1.239,.028,.022,-.107+j*.14,-.143),(1.386,.032,.023,-.053,-.125)],7)
        elif name=='tom':
            b.loft(uc,[leather,shade(leather,1.34),leather],[(1.174,.036,.012,.091,-.122),
                   (1.249,.03,.013,.024,-.147),(1.357,.034,.017,-.119,-.081)],7)
        if name!='tom':
            px=-.053 if name=='finn' else 0
            py=1.374 if name=='finn' else 1.346
            depth=-.162 if name in ('ida','leni','pia','nika','finn') else -.151 if name=="ben" else -.142
            b.gem(uc,metals,px,py,depth,.024,.029,.012,n=6)
            b.gem(uc,iris,px,py,depth-.011,.016,.02,.008,n=6)
            b.gem(uc,PEARL,px-.004,py+.007,depth-.019,.004,.004,.002,n=5)

    def portrait(self):
        b,f,name=self.body,self.face,self.name
        skin,hair,tip,iris,coat,linen,accent,_,w,jaw=CAST[name]
        mature=name in ('tom','ben','otto')
        head='head'
        def blink(i,x,y,z):
            v=1.55-y
            # Close on an arch, following the lower lid in a smile.
            arch=.002-.005*((abs(x)-.044)/.029)**2
            return (0,[.995*v+arch,.14*v,.11*v,.52*v+.57*arch,.05*v,-.125*v,0][i],0)
        def lash(i,x,y,z):
            # Keep the outline legible when the two eye rails meet.
            dx,dy,dz=blink(i,x,y,z)
            thickness=.00245 if i==0 else .0012 if i==3 else 0
            return dx,dy+(thickness if y>1.55+upper((x-center)*k/.029) else -thickness),dz
        def brow(i,x,y,z):
            t=abs(x)-.044
            return (0,[0,t*.43-.005,.005,.009,-t*.43+.001,.012,0][i],0)
        def smile(i,x,y,z):
            t=(x/.021)**2
            if i==6:
                return (-.12*x, (.002 if y>1.4925+.0033*t else -.011)*(1-t),-.001)
            return (x*[0,-.12,.10,.21,-.19,-.56][i],
                    [0,-.006*t,.004*t,.005*t+1.6*(y-1.493),-.007*t,2.7*(y-1.493)][i],0)
        def draw(fn,c,lo,hi,edge,z,steps=10,eye=False,mouth=False):
            # Two rails for each tapered stroke, with a continuous eye UV.
            for j in range(steps+1):
                u=2*j/steps-1
                x=lo+(hi-lo)*j/steps
                for m,y in enumerate(edge(u)):
                    uv=(2.5+.46*u,.5+y/.064) if eye else (.5,.5)
                    if mouth: uv=(6.5+.45*u,float(m))
                    f.vertex((x,1.55+y,z+4.08*x*x+2.2*y*y),c,head,fn,uv)
                p=len(f.v)-4
                if j: f.faces.extend([(p,p+1,p+3),(p,p+3,p+2)])
        def face_uv(i,j,p):
            return 1.5+p[0]*3.8,.5+(p[1]-1.55)*3.1
        # A continuous cheek plane with highlights painted by the material.
        warm=tint(skin,'e37b79',.28)
        base=tint(skin,'ffede0',.09)
        deep=tint(skin,'a54555',.23)
        b.loft(head,[warm,skin,base,base,skin,base,base,deep,deep,skin],[
            (-.101,0,0,0,-.071),(-.095,.019*jaw,.03,0,-.06),
            (-.078,.049*jaw,.064,0,-.037),(-.055,.079*jaw,.089,0,-.017),
            (-.032,.093*jaw,.099,0,-.011),(-.005,.104*jaw,.108,0,-.004),
            (.031,.106*jaw,.109,0,-.002),(.072,.103,.101),(.109,.076,.068),(.132,0,0)],26,
            (0,1.55,0),uv=face_uv)
        for k in (-1,1):
            b.gem(head,skin,k*.099,1.532,-.004,.018,.032,.016,k*.29)
            b.gem(head,deep,k*.106,1.53,-.018,.006,.016,.004,k*.25)
            if name in ('ida','mila','pia','eve','nika','finn'):
                b.wire(head,GOLD,[(k*.106,1.51,-.015),(k*.11,1.487,-.023)],.00175)
                b.gem(head,accent,k*.11,1.482,-.023,.0048,.012,.005)
            x=center=k*.043
            size=.68 if mature else .925 if name in ('finn','ida','mila') else 1.055
            wing=.005 if name in ('tom','nika','mila','otto') else -.001 if name in ('eve','leni') else .002
            def upper(t): return .001+wing*t+.0185*size*max(0.,1-t*t)**.63
            def lower(t): return .001+wing*t-.016*size*max(0.,1-t*t)**.74
            draw(blink,iris,x-.029,x+.029,lambda t:(lower(k*t),upper(k*t)),-.1158,14,k)
            ink=tint(hair,'191329',.82)
            draw(lash,ink,x-.029,x+.029,
                 lambda t:(upper(k*t)-.0021,upper(k*t)+.0021*(1+k*t)+.0008),-.117,14)
            draw(blink,tint(ink,'954354',.29),x-.025,x+.025,
                 lambda t:(lower(k*t*.862)-.00102*(1+k*t),lower(k*t*.862)),-.1167,9)
            # Eyelash flicks extend beyond the outside corner.
            for j in range(1 if mature else 2):
                start=.064+j*.003
                end=.081-j*.003
                top=wing+.012+j*.005
                draw(blink,ink,min(k*start,k*end),max(k*start,k*end),
                     lambda t:(wing+.001+.5*(top-wing-.001)*(1+t*k),top+.001*(1-t*k)),-.1175,3)
            def arch(t):
                y=.031+(.007 if mature else .002)*t-.006*t*t
                return y,y+(.007 if mature else .004)*(1-.86*t*t)
            draw(brow,tint(hair,INK,.37),x-.026,x+.026,lambda t:arch(t*k),-.1156)
            if name in ('ben','otto'):
                draw(blink,tint(skin,INK,.3),x-.023,x+.023,
                     lambda t:(-.017+.004*t*t,-.016+.003*t*t),-.1157,7)
            if name in ('ida','otto','finn'):
                metal='693143' if name=='ida' else '403040' if name=='otto' else '925737'
                h=.022 if name=='otto' else .0275
                path=[]
                for j in range(24):
                    a=tau*j/24
                    px=x+.0364*sin(a)
                    py=.0005+h*cos(a)+.0025*k*sin(a)
                    path.append((px,1.55+py,-.129+2.45*px*px))
                b.wire(head,metal,path,.0018,5,True)
                b.wire(head,metal,[(.079*k,1.553,-.113),(.099*k,1.556,-.104),
                       (.112*k,1.556,-.013),(.11*k,1.542,.016)],.0022)
                b.gem(head,GOLD,.088*k,1.555,-.112,.005,.003,.003)
        if name in ('ida','otto','finn'):
            b.wire(head,'77433b',[(-.008,1.555,-.129),(0,1.558,-.13),(.008,1.555,-.129)],.0015)
        b.loft(head,[deep,warm,base,skin],[(-.038,0,0,0,-.109),(-.033,.005,.004,0,-.111),
               (-.029,.004,.006,0,-.111),(-.012,0,0,0,-.111)],6,(0,1.55,0))
        lip=tint(skin,'511e34',.73)
        draw(smile,lip,-.021,.021,lambda t:(-.059+.0049*t*t,-.056+.002*t*t),-.115,12,mouth=True)
        self.hairstyle()

    def hairstyle(self):
        b,name=self.body,self.name
        skin,hair,tip,iris,coat,linen,accent,_,w,jaw=CAST[name]
        h='head'
        gold='ffd083'
        dark=tint(hair,'180e32',.27)
        def charm(x,y,z,c,scale=1.):
            for i in range(4):
                t=i*pi*.5+.32
                b.gem(h,c,x+.012*scale*sin(t),1.55+y+.012*scale*cos(t),z,
                      .006*scale,.017*scale,.004,-t,5)
            b.gem(h,gold,x,1.55+y,z-.006,.007,.008,.004)
        def strand(root,guide,end,width,depth,twist=0,dye=None,fall=False,steps=6):
            # Curved locks with a thin lens cross-section. The flanks and
            # streaks share one strip of UVs instead of separate hair cards.
            n=6
            rows=[]
            palette=[]
            color=dye or hair
            for i in range(steps+1):
                t=i/steps
                x,y,z=[a*t*t+2*m*t*(1-t)+c*(1-t)**2 for a,m,c in zip(root,guide,end)]
                fac=sin(pi*t*.88)**.72*(1.13-.19*t) if i else 0
                rows.append((y,fac*width,fac*depth,x,z))
                palette.append(tint(color,tip,(max(0.,1-t*1.72)**1.4)*(.94 if fall else .49)))
            def bend(p,c,joint,j,i,t):
                x,y,z=p
                _,_,_,ox,oz=rows[j]
                u=x-ox
                v=z-oz
                a=twist*(1.14-j/steps*.39)
                col=tint(c,dark,.31*abs(sin(t))**3)
                return (ox+u*cos(a)-v*sin(a),1.55+y,oz+v*cos(a)+u*sin(a)),col,joint
            first=len(b.faces)
            b.loft(h,palette,rows,n,uv=lambda i,j,p:((4.5 if fall else 3.5)+.46*sin(i*tau/n),j/steps),sculpt=bend)
            # The crown spikes and flyaways grow upwards. Their tapered
            # sections run in the opposite direction to the hanging locks.
            if end[1]>root[1]:
                b.faces[first:]=[(a,c,d) for a,d,c in b.faces[first:]]
        # Scalp curves up over the forehead and falls low on the nape.
        def scalp(p,c,joint,j,i,a):
            v=j/9
            start=-.99+1.48*((cos(a)+1.)*.5)**2
            q=start+v*(pi*.5-start)
            tone=tint(dark,hair,min(1,v*3))
            return (.119*sin(a)*cos(q),1.574+.127*sin(q),.011-.128*cos(a)*cos(q)),tone,h
        b.loft(h,hair,[(j,1,1) for j in range(9)]+[(9,0,0)],26,sculpt=scalp,caps=False)
        lengths=dict(ida=.23,leni=.12,tom=.063,mila=.106,ben=.092,pia=.08,otto=.064,nika=.111,finn=.14,eve=.083)
        length=lengths[name]
        for j in range(13):
            a=pi*(j/12-.5)
            side,z=sin(a),cos(a)
            flare=.13 if name in ('finn','leni','tom') else .09
            bottom=-length+.024*sin(j*4+len(name))
            strand((.047*side,.112,.057*z+.03),(.172*side,.025,.166*z+.026),
                   ((flare+.016*sin(j))*side,bottom,.122*z+.046),.042,.024,a,dark,steps=5)
        # The part, sweep and tip heights are designed separately for each face.
        part,sweep,fringe={
            'ida':(-.053,.014,[.012,.024,.044,.035,.005,.037,.021,-.021]),
            'leni':(.034,-.01,[-.011,.029,.019,.023,.024,.014,.028,-.028]),
            'tom':(.021,-.031,[-.012,.044,.023,.006,.031,.062,.047,-.019]),
            'mila':(-.036,.025,[-.018,.032,.054,.041,.016,.034,.023,-.01]),
            'ben':(-.016,.031,[-.012,.024,.031,.023,.044,.024,.031,-.018]),
            'pia':(.047,-.018,[-.018,.026,.037,.014,.028,.052,.045,.009]),
            'otto':(.049,-.018,[.009,.048,.045,.034,.054,.063,.059,-.014]),
            'nika':(.012,-.005,[-.026,.028,.017,.007,-.009,.021,.029,-.014]),
            'finn':(-.026,.023,[-.015,.031,.023,.026,-.002,.022,.014,-.011]),
            'eve':(.017,-.014,[-.012,.028,.024,.012,.021,.036,.023,-.006])
        }[name]
        for j,ty in enumerate(fringe):
            x=(j-3.5)*.0255+.0045*sin(j*4+len(name))
            y=.142-.021*abs(x)/.09
            root=(x*.56+part*.56,y,-.021)
            guide=(x-sweep*1.36,.1+.009*sin(j*1.5),-.164+4.8*x*x)
            end=(x+sweep*.14,ty,-.13+4.4*x*x)
            col=tint(hair,tip,.11 if j%3==0 else .015)
            strand(root,guide,end,.023 if j%2 else .027,.013,6*x,col,steps=8)
            # Narrow flyaways break the combed bottom edge.
            if j in (0,2,4,6):
                strand(root,(x-sweep-.009,.09,guide[2]-.017),
                       (end[0]+.012,ty-.009,end[2]-.001),.005,.004,5*x,tint(hair,tip,.23))
        for k in (-1,1):
            side_length={'ida':.168,'leni':.091,'mila':.159,'pia':.104,'eve':.155,'nika':.202,'finn':.092}.get(name,.038)
            for i in range(3):
                x=k*(.089+.012*i)
                strand((.037*k,.133,-.025),((.149+.019*i)*k,.065,-.076+.037*i),
                       (x+(.008 if i else -.001)*k,-side_length+.022*i,-.102+.053*i),
                       .019+i*.004,.015,k*.72,tint(hair,tip,.13 if not i else .03))
        if name in ('ida','mila','nika','tom','pia'):
            strand((-.036,.132,.007),(.022,.196,-.019),(.062,.175,-.016),.007,.006,0,tint(hair,tip,.12))
        if name=='nika':
            # Long, flared twin tails in three layers, tied just above the ears.
            for k in (-1,1):
                for i in range(7):
                    a=i*tau/7
                    strand((k*.104,.085,.064),(k*(.21+.047*cos(a)),-.05,.098+.067*sin(a)),
                           (k*(.152+.075*sin(i*1.7)),-.473+.087*cos(a),.173+.066*sin(a)),
                           .036,.023,k*.72+sin(a),tint(hair,tip,.15*(i%3)),True,9)
                b.gem(h,accent,k*.132,1.626,.063,.044,.037,.048)
                for j in range(2):
                    b.gem(h,accent,k*(.139+j*.014),1.659-j*.037,-.006,.015,.048,.014,-k*(.38+j*.91))
                charm(.132*k,.074,-.039,gold,.78)
            for j in range(2):
                b.wire(h,gold,[(.074,1.592+j*.01,-.116),(.103,1.611+j*.01,-.092)],.0026)
        elif name=='ida':
            for j in range(9):
                x=(j-4)*.026
                strand((.34*x,.062,.1),(x*1.69,-.19,.124),(x*1.02+.037,-.41+.051*cos(j*2.7),.173+.033*cos(j)),
                       .038,.019,x*7,tint(hair,tip,.095*(j%3)),True,8)
            b.gem(h,dark,-.056,1.631,.112,.075,.069,.059)
            for j in range(3):
                b.gem(h,accent,-.121-j*.008,1.651-j*.026,-.058,.014,.047,.013,.32+j*.52)
            charm(-.107,.061,-.092,gold)
            b.wire(h,gold,[(-.126,1.612,-.079),(-.132,1.566,-.074),(-.133,1.501,-.084)],.0014)
            b.gem(h,iris,-.133,1.494,-.084,.005,.015,.005)
        elif name in ('mila','eve'):
            for k in ([-1,1] if name=='mila' else [-1]):
                for i in range(10):
                    x=k*(.12+.043*sin(i*.36)+.012*(-1)**i)
                    b.gem(h,tint(hair,tip,.06*i),x,1.55-.033*i,.094+.011*sin(i),.031-i*.0013,.049,.036,-.62*(-1)**i)
                b.gem(h,accent,k*.124,1.227,.092,.032,.021,.033)
                strand((k*.124,-.297,.092),(k*.116,-.377,.119),(k*.16,-.417,.102),.027,.023,fall=True)
            if name=='mila':
                for k in range(3): charm(-.115,.091-k*.027,-.058-k*.017,['ffda9d','f58056','fff0c1'][k],1.3-k*.22)
            else:
                b.loft(h,['bd7539','ffe4a3','f1b85a','ffc979','ffe4a3'],[
                       (.094,.212,.211),(.104,.212,.211),(.109,.13,.132),
                       (.172,.112,.122),(.187,.071,.083)],23,(0,1.55,0))
                b.loft(h,coat,[(.107,.135,.137),(.136,.129,.135)],20,(0,1.55,0),caps=False)
                charm(.08,.123,-.108,'ff8c35')
        elif name=='pia':
            for k in (-1,1):
                b.gem(h,hair,k*.105,1.653,.07,.057,.063,.061,n=12)
                for j in range(3):
                    strand((.11*k,.081,.099),(.21*k,.015,.06+j*.031),
                           (.15*k,-.212+.034*j,.124+j*.014),.03,.024,k*.53,fall=True)
                b.wire(h,gold,[(k*.062,1.613,.008),(k*.17,1.725,.026)],.003)
                charm(k*.17,.171,.026,accent,.65)
                charm(k*.116,.065,-.044,'ffcfbe')
        elif name=='leni':
            b.loft(h,[linen,'e0bfa5',linen,'fff9e8',linen],[(.096,.113,.121),(.111,.126,.118),
                   (.124,.136,.132),(.171,.125,.129),(.19,.084,.093)],19,(0,1.55,0),.19)
            for j in range(8):
                a=tau*j/8
                b.gem(h,linen,.098*sin(a),1.704+.013*sin(a),.102*cos(a),.052,.049,.05,n=8)
            b.gem(h,coat,.092,1.659,-.107,.043,.012,.011,-.54)
            charm(.096,.096,-.109,accent,.76)
        elif name=='tom':
            for i in range(13):
                a=tau*i/13
                strand((.031*sin(a),.089,.046*cos(a)),(.092*sin(a),.151,.112*cos(a)),
                       (.117*sin(a)+.035,.162+.023*cos(3*a),.105*cos(a)),.023,.019,pi-a,steps=5)
            for k in (-1,1):
                for i in range(3):
                    strand((k*(.063+.009*i),-.04-.003*i,-.063),((.038+i*.009)*k,-.092,-.092),
                           ((.008+.004*i)*k,-.112-.004*i,-.079),.02,.019,k*.71)
            b.loft(h,[dark,hair,hair],[(-.125,0,0,0,-.074),(-.101,.031,.018,0,-.081),
                   (-.085,.019,.008,0,-.099)],9,(0,1.55,0))
        elif name=='finn':
            b.loft(h,[dark,accent,accent,'db5b64',accent],[(.099,.123,.119),(.122,.153,.149),
                   (.145,.155,.145),(.173,.109,.114),(.183,0,0)],22,(0,1.55,.007),-.24)
            b.gem(h,GOLD,-.106,1.692,-.106,.013,.016,.006)
            b.gem(h,linen,-.11,1.719,-.103,.009,.038,.009,.45)
        else:
            if name=='ben':
                for k in (-1,1):
                    for j in range(4):
                        strand((k*(.05+j*.014),-.033,-.074),((.03+j*.007)*k,-.092,-.101),
                               (k*(j-.5)*.009,-.132+.005*j,-.078),.021,.02,.56*k)
            for k in (-1,1):
                b.loft(h,hair,[(-.069,0,0,.044*k,-.098),(-.054,.021,.007,.022*k,-.109),
                       (-.047,0,0,.015*k,-.108)],6,(0,1.55,0))
            c=coat if name=='otto' else linen
            b.loft(h,[coat,coat,c,c,shade(c,1.13)],[(.083,.135,.143),(.106,.137,.144),
                   (.116,.139,.149),(.153,.153,.152),(.171,.116,.118)],21,(0,1.55,0))
            b.loft(h,[GOLD,coat],[(.081,.123,.119),(.096,.127,.12)],22,(0,1.55,-.073))
            charm(0,.122,-.153,GOLD,.86)

    def validate(self):
        triangles=len(self.body.faces)+len(self.face.faces)
        if triangles>10_000:
            raise ValueError(f"{self.name}: {triangles} triangles exceeds the resident budget")
        if any(len(shape)!=len(self.face.v) for shape in self.face.shapes):
            raise ValueError(f"{self.name}: incomplete expression channel")
        # Catch accessory coordinates accidentally exported in head-local space.
        for surface in (self.body,self.face):
            if any(not 0<=index<len(surface.v) for face in surface.faces for index in face):
                raise ValueError(f"{self.name}: invalid vertex index")
            for (x,y,z),(bone,other,weight) in zip(surface.v,surface.weights,strict=True):
                if not 0<=weight<=1 or bone not in self.joints or other not in self.joints:
                    raise ValueError(f"{self.name}: invalid skin weight")
                if bone=='head' and not ((.975 if self.name=='nika' else 1.05)<y<1.88 and abs(x)<.31 and abs(z)<.32):
                    raise ValueError(f"{self.name}: misplaced head detail {(x,y,z)}")

    def save(self,path):
        self.validate()
        blob=bytearray()
        views,access,nodes,meshes=[],[],[],[]
        def attr(data,kind='VEC3',fmt='f',bounds=False):
            off=len(blob)
            pack=struct.Struct('<'+str(len(data[0]))+fmt).pack
            for row in data:
                if not all(map(isfinite,row)):
                    raise ValueError(f"{self.name}: non-finite attribute")
                blob.extend(pack(*row))
            views.append(dict(buffer=0,byteOffset=off,byteLength=len(blob)-off))
            while len(blob)%4: blob.append(0)
            access.append(dict(type=kind,count=len(data),componentType=5126 if fmt=='f' else 5123,
                               bufferView=len(views)-1))
            if bounds:
                access[-1].update(min=list(map(min,zip(*data))),max=list(map(max,zip(*data))))
            return len(access)-1
        matrices=[]
        bones=[]
        for key,(idx,name,parent,p) in self.joints.items():
            x,y,z=p
            v=vec(p,self.joints[parent][3]) if parent else p
            nodes.append(dict(name=name,translation=v))
            if parent: nodes[self.joints[parent][0]].setdefault('children',[]).append(idx)
            matrices.append((1,0,0,0,0,1,0,0,0,0,1,0,-x,-y,-z,1))
            bones.append(dict(bone=key,node=idx,useDefaultValues=True))
        skin=dict(inverseBindMatrices=attr(matrices,'MAT4'),joints=list(range(len(nodes))),skeleton=0)
        scene=[0]
        for i,surface in enumerate([self.body,self.face]):
            weights=surface.weights
            props=dict(POSITION=attr(surface.v,bounds=True),NORMAL=attr(surface.normals()),
                       COLOR_0=attr(surface.colors),
                       TEXCOORD_0=attr(surface.uv,'VEC2'),
                       JOINTS_0=attr([(self.joints[a][0],self.joints[b][0],0,0) for a,b,w in weights],'VEC4','H'),
                       WEIGHTS_0=attr([(w,1-w,0,0) for _,_,w in weights],'VEC4'))
            prim=dict(attributes=props,indices=attr([(v,) for f in surface.faces for v in f],'SCALAR','H'),material=0)
            name=('Silhouette','Expression')[i]
            meshes.append(dict(name=name,primitives=[prim]))
            if i:
                prim['targets']=[dict(POSITION=attr(shape,bounds=True)) for shape in surface.shapes]
                meshes[-1].update(weights=[0]*len(phase_names),extras=dict(targetNames=phase_names))
            scene.append(len(nodes))
            nodes.append(dict(name=name,mesh=i,skin=0))
        shapes=[dict(name=n,presetName=n if n!='surprised' else 'unknown',isBinary=False,
                     binds=[dict(mesh=1,index=i,weight=100)],materialValues=[]) for i,n in enumerate(phase_names)]
        vrm=dict(specVersion="0.0",exporterVersion="Lindenkai 1",
                 meta=dict(title=self.name.title(),author="Lindenkai",version="2",licenseName="Other",
                           allowedUserName="Everyone",violentUssageName="Disallow",sexualUssageName="Disallow",
                           commercialUssageName="Allow",otherLicenseUrl="https://github.com/ExecBit/language-life-sim"),
                 humanoid=dict(humanBones=bones),firstPerson=dict(firstPersonBone=self.joints['head'][0],
                                  firstPersonBoneOffset=dict(x=0,y=.07,z=.05),meshAnnotations=[],lookAtTypeName='Bone'),
                 blendShapeMaster=dict(blendShapeGroups=shapes),secondaryAnimation=dict(colliderGroups=[],boneGroups=[]),
                 materialProperties=[dict(name="Canvas",shader="VRM_USE_GLTFSHADER",renderQueue=2000,
                         floatProperties={},vectorProperties={},textureProperties={},keywordMap={},tagMap={})])
        tree=dict(asset=dict(version="2.0",generator="Lindenkai"),scene=0,scenes=[dict(nodes=scene)],
                  skins=[skin],nodes=nodes,meshes=meshes,materials=[dict(name="Canvas",
                  pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.92))],
                  extensionsUsed=['VRM'],extensions=dict(VRM=vrm),
                  buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=access)
        desc=json.dumps(tree,separators=(',',':')).encode()
        desc+=b' '*(-len(desc)%4)
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(desc)+len(blob),len(desc),b'JSON')+desc+
                         struct.pack('<I4s',len(blob),b'BIN\0')+blob)
        print(self.name,len(self.body.faces)+len(self.face.faces),"triangles",path.stat().st_size,"bytes")

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'art'/'residents'
    dest.mkdir(exist_ok=True)
    for name in sys.argv[1:] or CAST:
        Resident(name).save(dest/(name+'.vrm'))
