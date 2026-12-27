"""Author the ten original coastal residents. Standard library only, no input assets.
Metres, right-handed VRM 0 T pose facing -Z. Bodies use weighted ring sections.
The little moving details of the face have their own compact morph mesh.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, tau
import json
import struct
import sys

# Complexion, hair, iris, jacket, trim, trousers, silhouette and head shape
CAST = {
    'ida': ('edb390','53302b','456f6b','315d69','e89140','39384b',.96,1.00),
    'leni': ('f0ae80','ae4926','4c8182','c55239','fff0c8','764736',1.09,1.03),
    'tom': ('c78a60','4b2b21','436453','317578','945129','333c53',1.16,1.06),
    'mila': ('99583f','362332','553425','407055','dfa735','39494e',.95,.96),
    'ben': ('d89673','bfc0ae','384e68','2f4d66','ed9c36','313748',1.18,1.08),
    'pia': ('ac6948','3e2530','463338','ad413c','ffe3ae','59313a',1.03,1.02),
    'otto': ('dca07c','666371','3a555e','233f54','c88638','283b48',1.13,1.04),
    'nika': ('f7c09a','312c40','4a8769','de923c','2b666b','4a3b46',.93,1.05),
    'finn': ('e7b08b','ac602d','387677','4a7083','a23937','30475a',1.01,.96),
    'eve': ('d4976b','814226','557245','cad39a','385f50','634531',1.09,1.)
}
CREAM='fff1cc'
INK='332635'
BRASS='efb453'
phase_names=['blink','angry','fun','joy','sorrow','surprised']

def shade(c,f):
    return bytes(min(255,round(x*f)) for x in bytes.fromhex(c)).hex()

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
        self.v,self.colors,self.weights,self.faces=[],[],[],[]
        self.shapes=[[] for _ in phase_names]

    def vertex(self,pos,col,bone,shape=None):
        self.v.append(pos)
        self.colors.append(tuple((i/255)**2.2 for i in bytes.fromhex(col)))
        self.weights.append((bone,bone,1.) if isinstance(bone,str) else bone)
        if shape:
            for i,arr in enumerate(self.shapes):
                arr.append(shape(i,*pos))

    def lathe(self,bone,c,rows,n=12,center=(0,0,0),angle=0,tilt=0,shape=None):
        """Rows contain height, two radii, and offsets for the local axis."""
        base=len(self.v)
        for j,(y,rx,rz,*offset) in enumerate(rows):
            ox,oz=(offset+[0,0])[:2]
            for i in range(n):
                t=tau*i/n
                x,z=ox+max(.0001,rx)*sin(t),oz-max(.0001,rz)*cos(t)
                a,b=x*cos(angle)-y*sin(angle),x*sin(angle)+y*cos(angle)
                pos=(center[0]+a,center[1]+b*cos(tilt)-z*sin(tilt),center[2]+z*cos(tilt)+b*sin(tilt))
                self.vertex(pos,c[j] if isinstance(c,list) else c,bone(y) if callable(bone) else bone,shape)
                if j:
                    p=base+(j-1)*n+i
                    q=base+(j-1)*n+(i+1)%n
                    self.faces.extend([(p,p+n,q+n),(p,q+n,q)])
        end=base+n*(len(rows)-1)
        for i in range(1,n-1):
            self.faces.extend([(base,base+i,base+i+1),(end,end+i+1,end+i)])

    def oval(self,b,c,x,y,z,w,h,d,a=0,t=0,n=10,r=6,shape=None):
        rows=[]
        for i in range(r+1):
            q=pi*(i/r-.5)
            rows.append((sin(q)*h,cos(q)*w,cos(q)*d))
        self.lathe(b,c,rows,n,(x,y,z),a,t,shape)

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
        skin,hair,iris,coat,trim,denim,w,jaw=CAST[name]
        self.body=b=Surface()
        self.face=f=Surface()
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
            add('UpperLeg','UpperLeg','hips',.088,.817)
            add('LowerLeg','LowerLeg',side+'UpperLeg',.091,.452,-.019)
            add('Foot','Foot',side+'LowerLeg',.091,.104,.001)
            add('Toes','ToeBase',side+'Foot',.091,.043,-.136)
            add('Shoulder','Shoulder','upperChest',.073,1.323)
            add('UpperArm','UpperArm',side+'Shoulder',.18*w,1.319)
            add('LowerArm','LowerArm',side+'UpperArm',.18*w+.243,1.319)
            add('Hand','Hand',side+'LowerArm',.18*w+.471,1.319)
            add('Eye','FaceEye','head',.049,1.55,-.132)
        def torso(y):
            for i,(pivot,p,q) in enumerate([(.972,'hips','spine'),(1.114,'spine','chest'),(1.254,'chest','upperChest')]):
                if y<pivot+.069:
                    return (p,q,min(1,max(0,(pivot+.069-y)/.138)))
            return 'upperChest'
        bib=name in ['leni','tom','mila','pia','eve']
        shirt=coat
        hem=shade(coat,.74)
        b.lathe('hips',denim,[(.768,.124*w,.08),(.81,.164*w,.111),(.916,.157*w,.115)])
        for side,k in [('left',-1),('right',1)]:
            def leg(y):
                return (side+'UpperLeg',side+'LowerLeg',min(1,max(0,(y-.389)/.126)))
            x=.09*k
            cuff=.309 if name in ['ben','eve','mila'] else .166
            b.lathe(leg,denim,[(.13,.061,.071),(.228,.064,.079),(.404,.079,.077,0,-.013),
                (.459,.08,.08,0,-.019),(.54,.075,.075),(.758,.091,.103),(.839,.089,.092)],12,(x,0,0))
            boot=trim if name=='ben' else '5d3830' if name in ['tom','eve','finn','leni'] else '373240'
            b.lathe(side+'LowerLeg',boot,[(.077,.063,.078),(cuff-.023,.082,.085),(cuff,.078,.084)],12,(x,0,0))
            b.lathe(side+'LowerLeg',shade(boot,1.32),[(cuff-.029,.084,.089),(cuff,.084,.089)],12,(x,0,0))
            foot=side+'Foot'
            b.lathe(foot,'282636',[(.004,.074,.131,0,-.05),(.023,.081,.14,0,-.051),
                (.042,.08,.14,0,-.051)],14,(x,0,0))
            b.lathe(foot,boot,[(.039,.081,.14,0,-.051),(.076,.081,.135,0,-.05),
                (.103,.074,.123,0,-.046),(.134,.065,.082),(.157,.063,.07)],14,(x,0,0))
            for i in range(2):
                b.oval(foot,shade(boot,1.55),x,.104+.013*i,-.126+i*.023,.049,.008,.01)
            def arm(y):
                return (side+'UpperArm',side+'LowerArm',min(1,max(0,(.292-y)/.102)))
            rolled=name in ['eve','tom','pia','leni','finn']
            end=.277 if rolled else .452
            pt=(.18*w*k,1.319,0)
            a=-k*pi*.5
            if rolled:
                b.lathe(side+'LowerArm',skin,[(.22,.047,.045),(.313,.056,.055),(.5,.041,.039)],12,pt,a)
            b.lathe(arm,coat,[(-.09,.043,.058),(-.012,.077,.081),(.068,.076,.073),
                (.181,.063,.063),(end-.048,.067,.062),(end,.055,.057)],12,pt,a)
            b.lathe(arm,CREAM if rolled else shade(coat,.72),[(end-.037,.069,.069),(end,.066,.062)],12,pt,a)
            if name in ['ben','finn','otto']:
                for y in [.148,.197]:
                    b.lathe(arm,CREAM if name=='finn' else trim,[(y,.071,.071),(y+.021,.071,.071)],12,pt,a)
            hand=side+'Hand'
            b.lathe(side+'LowerArm',skin,[(.409,.038,.036),(.508,.034,.037)],10,pt,a)
            b.oval(hand,skin,k*(.18*w+.501),1.319,0,.072,.036,.049)
            for i in range(4):
                b.oval(hand,skin,k*(.18*w+.561),1.312,.022*i-.034,.045-.004*abs(i-1),.019,.014)
            b.oval(hand,skin,k*(.18*w+.514),1.299,-.046,.043,.021,.022,-k*.53)
        b.lathe(torso,[hem,coat,coat,coat,coat,coat,coat],[(.799,.177*w,.135),(.843,.185*w,.137),
            (1.027,.149*w,.11),(1.173,.166*w,.127),(1.284,.187*w,.119),(1.361,.171*w,.091),(1.398,.071,.072)],18)
        b.lathe('neck',skin,[(1.331,.066,.066),(1.486,.064,.064)])
        if bib:
            b.lathe(torso,trim,[(.787,.206*w,.167),(.865,.197*w,.155),(1.036,.159*w,.118)],18)
            b.lathe(torso,shade(trim,.77),[(1.016,.163*w,.125),(1.054,.162*w,.124)],18)
            b.lathe(torso,trim,[(1.02,.108,.022,0,-.113),(1.169,.101,.022,0,-.128),
                (1.272,.098,.019,0,-.129)],12)
            for k in [-1,1]:
                b.oval('upperChest',trim,.09*k,1.313,-.109,.021,.097,.012,-k*.24,.44)
                b.oval('upperChest',BRASS,.080*k,1.248,-.145,.011,.011,.006)
            b.lathe('hips',shade(trim,.84),[(.85,.094,.019,0,-.154),(.939,.107,.027,0,-.141)],12)
            if name=='tom':
                for i in range(2):
                    b.oval('hips',['d79640',INK][i],.047+i*.024,.978,-.149,.009,.071,.008,-.09)
        else:
            for k in [-1,1]:
                b.oval('chest',shade(coat,.74),k*.092,1.089,-.096,.065,.017,.017,k*.15)
            for i in range(5):
                b.oval(torso(.91+.086*i),BRASS,0,.91+.086*i,-[.132,.119,.122,.129,.124][i],.013,.013,.008)
        b.lathe('upperChest',trim,[(1.317,.081,.093),(1.382,.109,.106),(1.417,.087,.085)],16)
        if name in ['ida','finn','nika','ben']:
            for k in (-1,1):
                b.lathe('upperChest',[shade(trim,.76),trim,trim,shade(trim,.84)],[
                    (1.157+.06*k,.004,.004,.059*k,-.142),
                    (1.206+.049*k,.027,.014,.042*k,-.145),
                    (1.289,.023,.013,.024*k,-.147),(1.344,.017,.024,0,-.099)],9)
            b.oval('upperChest',shade(trim,1.13),0,1.319,-.13,.027,.026,.026)
        if name in ('ida','nika','finn','otto','ben'):
            # Lined lapels meeting the stand collar, belted tunics and coat hems.
            for k in (-1,1):
                b.lathe('upperChest',[hem,shade(coat,1.23),coat],[
                    (1.162,.002,.001,k*.024,-.131),
                    (1.288,.041,.013,k*.084,-.116),
                    (1.371,.018,.02,k*.081,-.064)],8)
            b.lathe(torso,hem,[(.79,.179*w,.136),(.812,.182*w,.138)],18)
            if name in ('ida','nika'):
                hem_from=len(b.v)
                b.lathe(torso,[hem,coat,shade(coat,1.19),coat],[(.735,.223*w,.165),(.749,.221*w,.163),
                    (.839,.19*w,.143),(.976,.167*w,.122)],24)
                b.lathe(torso,trim,[(.753,.221*w,.164),(.763,.218*w,.162)],24)
                # The front panels must follow the leading thigh in a full stride.
                # Blend onto the pelvis at the centre seam and above the hip.
                for i in range(hem_from,len(b.v)):
                    x,y,z=b.v[i]
                    pull=max(0,min(.92,(.843-y)*10))*min(1,abs(x)/.066)
                    b.weights[i]=('hips','rightUpperLeg' if x>=0 else 'leftUpperLeg',1-pull)
                b.lathe(torso,denim,[(.966,.171*w,.129),(1.014,.159*w,.121)],18)
                b.oval('spine',BRASS,0,.987,-.128,.032,.021,.006)
                b.oval('spine',denim,0,.987,-.133,.022,.012,.005)
        else:
            for k in (-1,1):
                b.lathe('upperChest',[hem,shade(CREAM,1.06),CREAM],[
                    (1.276,.001,.001,k*.071,-.142),
                    (1.331,.031,.013,k*.046,-.108),(1.39,.012,.013,k*.079,-.078)],7)
        # Taper the hems and cuffs without disturbing any joint positions.
        slim=name in ('ida','mila','pia','eve','nika','leni')
        for i,((x,y,z),(bone,_,_)) in enumerate(zip(b.v,b.weights)):
            if 'Leg' in bone or 'Foot' in bone:
                scale=(.77 if slim else .88) if y<.47 else (.84 if slim else .95)
                # The two legs nearly meet in the bind pose.
                pivot=.09 if bone.startswith('right') else -.09
                x=pivot+(x-pivot)*scale
                z*=.94
            elif 'Arm' in bone or 'Hand' in bone:
                scale=.79 if slim else .9
                y=1.319+(y-1.319)*scale
                z*=scale
            elif bone=='neck':
                x*=.75
                z*=.73
            else:
                x*=1.-(.115 if slim else .035)*max(0,1.-abs(y-1.03)*2.65)
                z*=.9
            b.v[i]=(x,y,z)
        self.portrait(*CAST[name])

    def joint(self,key,suffix,parent,*v):
        self.joints[key]=(len(self.joints),('J_Adj_' if key.endswith('Eye') else 'J_Bip_')+suffix,parent,v)

    def portrait(self,skin,hair,iris,coat,trim,denim,w,jaw):
        b,f,name=self.body,self.face,self.name
        mature=name in ('tom','ben','otto')
        long=name in ('ida','mila','pia','eve','nika','leni')
        hair={'ida':'64344b','nika':'2e315a','mila':'392436','ben':'b3cad6',
              'leni':'b64232','pia':'48243d','finn':'ad542e'}.get(name,hair)
        light={'nika':'6459a3','ida':'ac6278','mila':'7c4464','leni':'f79860',
               'pia':'934566','ben':'e3eeff'}.get(name,shade(hair,1.52))
        iris={'ida':'3298a1','nika':'2db795','mila':'bd7827','leni':'2283ae',
              'pia':'c55248','eve':'729e42','finn':'2fa5c7'}.get(name,shade(iris,1.35))
        def oval(c,x,y,z,rx,ry,rz,a=0,t=0,n=12,r=7):
            b.oval('head',c,x,1.55+y,z,rx,ry,rz,a,t,n,r)
        def lock(c,rows,n=9):
            b.lathe('head',c,rows,n,(0,1.55,0))
        def blink(i,x,y,z):
            v=1.55-y
            return (0,[.965*v,.19*v,.24*v,.66*v+.003,0,-.106*v][i],0)
        def brow(i,x,y,z):
            slant=abs(x)-.051
            return (0,[0,slant*.43-.005,.005,.009,-slant*.46+.001,.012][i],0)
        def smile(i,x,y,z):
            arc=(abs(x)/.025)**2
            return (x*[0,-.12,.06,.17,-.22,-.48][i],
                    [0,-.009*arc,.004*arc,.007*arc,-.008*arc,2.6*(y-1.487)][i],0)
        def ink(fn,col,x0,x1,edge,depth,steps=14):
            # Two curved rails make a stroke with individually tapered ends.
            s=f if fn else b
            for j in range(steps+1):
                u=2*j/steps-1
                x=x0+(x1-x0)*j/steps
                z=depth+3.46*x*x
                for m,y in enumerate(edge(u)):
                    s.vertex((x,1.55+y,z),col[m] if isinstance(col,list) else col,'head',fn)
                p=len(s.v)-4
                if j: s.faces.extend([(p,p+1,p+3),(p,p+3,p+2)])
        def dot(fn,col,x,y,width,h,depth):
            ink(fn,col,x-width,x+width,lambda t:(y-h*sqrt(1-t*t),y+h*sqrt(1-t*t)),depth,12)
        # From pointed chin to a wide forehead. The eyes sit just outside
        # the upper cheek and follow its curvature, including from the side.
        base=shade(skin,1.04)
        lock([shade(skin,.91),skin,base,base,base,base,skin,skin],[
            (-.109,.011,.014,0,-.078),(-.097,.043*jaw,.049,0,-.057),
            (-.073,.081*jaw,.085,0,-.035),(-.042,.109*jaw,.111,0,-.018),
            (-.008,.121,.124,0,-.008),(.052,.126,.128),(.105,.108,.103),(.14,.051,.056)],30)
        for k in (-1,1):
            oval(skin,.121*k,-.015,.001,.022,.035,.02)
            oval(shade(skin,.81),.127*k,-.017,-.015,.009,.019,.005)
            if long:
                oval(BRASS,.13*k,-.046,-.016,.008,.01,.007)
                lock([trim,CREAM,BRASS],[(-.083,.001,.001,k*.13,-.018),
                    (-.065,.007,.007,k*.13,-.016),(-.051,.002,.002,k*.13,-.015)],6)
            x=k*.049
            h=.65 if mature else .83 if not long else 1.
            tilt=.006 if name in ['nika','tom','mila','otto'] else .002
            def upper(t): return .004+tilt*t+.017*h*(1-t*t)**.63
            def lower(t): return .004+tilt*t-.023*h*(1-t*t)**.79
            ink(blink,['fff8ee','dedcef'],x-.033,x+.033,lambda t:(lower(k*t),upper(k*t)),-.1354)
            cx=x-.002*k
            dot(blink,INK,cx,0,.018,.021*h,-.1362)
            dot(blink,[shade(iris,1.46),'242239'],cx,.0006,.0156,.019*h,-.137)
            dot(blink,'271d33',cx,.004*h,.009,.013*h,-.1379)
            dot(blink,'fffffa',cx-.007,.01*h,.0054,.0053,-.1388)
            dot(blink,'fff6c1',cx+.009,-.007*h,.0025,.0029,-.1395)
            ink(blink,'281b2d',x-.033,x+.033,
                lambda t:(upper(k*t)-.002,upper(k*t)+.0027*(1+k*t)+.001),-.1403)
            ink(blink,'281b2d',x-.030,x+.030,
                lambda t:(lower(k*t*.91)-.0012*(1+k*t),lower(k*t*.91)),-.136)
            a,bx=sorted([.074*k,.093*k])
            ink(blink,'281b2d',a,bx,lambda t:(.007+tilt+.005*k*t,.012+tilt),-.1408,3)
            def arch(t):
                y=.035+(.007 if mature else .003)*t-.006*t*t
                return y,y+(.008 if mature else .005)*(1.-.83*t*t)
            ink(brow,shade(hair,.63),x-.033,x+.033,lambda t:arch(t*k),-.1346)
            for i in range(3):
                px=k*(.059+i*.006)
                ink(None,'d77d6e' if name not in ('mila','pia') else '91474c',
                    px-.0024,px+.0024,lambda t:(-.032+t*.003,-.030+t*.003),-.134,2)
            if name in ('ida','finn','otto'):
                metal='593044' if name=='ida' else '3b3142'
                for j in range(24):
                    a=tau*j/24
                    px=x+.041*sin(a)
                    oval(metal,px,.032*cos(a),-.154+1.86*px*px,.0063,.0019,.002,-a,n=6,r=4)
                oval(metal,k*.111,.004,-.074,.0025,.003,.071,0,.0)
                oval(metal,k*.099,.004,-.138,.014,.0026,.002)
        if name in ('ida','finn','otto'): oval('563444',0,.006,-.155,.012,.002,.002)
        lock([shade(skin,.81),skin,base],[(-.041,.005,.005,0,-.128),
             (-.034,.009,.011,0,-.13),(-.013,.003,.002,0,-.128)],6)
        ink(smile,'863e41' if name not in ('mila','pia') else '602634',-.024,.024,
            lambda t:(-.065+.005*t*t,-.061+.002*t*t),-.126)
        # The nape and temples have different lengths and follow the head bone.
        oval(shade(hair,.89),0,.044,.046,.138,.133,.122,n=22,r=11)
        oval(hair,0,.101,-.008,.142,.077,.14,n=22,r=9)
        length={'ida':.222,'nika':.276,'pia':.144,'leni':.097,'mila':.156,'eve':.094}.get(name,.072)
        for j in range(13):
            a=pi*(j/12-.5)
            end=-length+(.026 if long else .012)*cos(5*a+len(name))
            width=.109 if not long else .125 if name in ('leni','eve') else .14+.034*sin(3*a+len(name))
            tail=.104 if not long else .141
            side,back=sin(a),cos(a)
            lock([shade(hair,.76),hair,hair,shade(hair,1.2),hair],[
                (end,.0004,.0004,width*side,tail*back+.032),
                (end*.72,.025,.025,(.131 if long else .118)*side,tail*back+.027),
                (.001,.032,.032,.124*side,.11*back+.051),
                (.095,.037,.036,.105*side,.102*back+.029),
                (.159,.02,.018,.042*side,.051*back+.021)])
        for k in (-1,1):
            end=-length if long else -.035
            lock([shade(hair,.76),hair,hair,light,hair,hair],[
                (end,.001,.001,k*(.108 if long else .122),-.081 if long else -.045),
                (.55*end,.016,.018,k*.127,-.065),
                (.034,.031,.048,k*.112,-.053),
                (.084,.031,.048,k*.111,-.053),(.094,.031,.047,k*.108,-.052),
                (.141,.017,.024,k*.069,-.038)])
        # Individually swept fringe; pastel bands follow each lock.
        fringe={'nika':[.008,.036,.021,-.006,.032,.017,-.021],
                'leni':[-.018,.033,.026,.031,.022,.037,-.025],
                'mila':[-.021,.067,.042,.024,.056,.044,-.029],
                'ida':[-.015,.036,.052,.043,.018,.042,-.01],
                'tom':[.002,.048,.041,.067,.031,.006,-.016],
                'finn':[.001,.029,.035,.011,.041,.052,-.014],
                'pia':[-.039,.02,.037,.057,.032,.051,-.02]}
        sweep=-1 if name in ('ida','mila','ben','tom') else 1
        for j,tip in enumerate(fringe.get(name,[-.012,.052,.056,.038,.06,.033,-.006])):
            x=(j-3)*.035
            end=x+.009*sweep if 0<j<6 else x
            if abs(end)<.033 and long: tip-=.017
            tip=max(tip,.017) if .036<abs(end)<.079 else tip
            root=x*.66-.029*sweep
            z=-.144+3.86*x*x
            c=shade(hair,1.12 if j%2 else 1.)
            lock([shade(c,.7),c,c,light,c,c,c],[
                (tip,.0004,.0005,end,z-.005),(.063+(tip-.04)*.42,.022,.012,x,z-.001),
                (.083+.006*sin(j),.028,.018,x-.007*sweep,z+.001),
                (.09+.006*sin(j),.029,.018,x-.009*sweep,z+.002),
                (.099+.005*sin(j),.03,.019,x-.012*sweep,z+.003),
                (.134,.029,.023,root,-.106+root*root*3.),
                (.166-.021*abs(j-3)/3,.023,.02,root*.67,-.037)])
        if name in ('nika','ida','tom','mila','pia'):
            for j in range(2 if name=='tom' else 1):
                lock([hair,light,hair],[(.142,.022,.027,-.03,.002),
                    (.186,.014,.014,.004+j*.034,-.012),(.206-j*.014,.0005,.001,.061+j*.048,-.022)])
        if name=='tom':
            for j in range(7):
                x=(j-3)*.035
                lock([hair,shade(hair,1.3),hair],[
                    (.102,.026,.033,x,-.059),
                    (.14-.014*abs(j-3),.028,.027,x*1.14,-.048),
                    (.21-.023*abs(j-3),.001,.001,x*1.43+.03,-.034)])
        if name=='mila':
            for k in (-1,1):
                for i in range(6):
                    oval(hair if i%2 else shade(hair,1.14),(.154+.011*cos(3*i))*k,
                         -.073-.031*i,.077,.03,.037,.035,k*.35)
                oval(trim,.15*k,-.237,.072,.036,.015,.037)
            for j in range(6):
                a=tau*j/6
                oval(CREAM,-.111+.022*cos(a),.101+.022*sin(a),-.118,.014,.014,.01)
            oval(BRASS,-.111,.101,-.129,.012,.012,.008)
        elif name=='nika':
            for k in (-1,1):
                lock([hair,light,hair,hair],[
                    (-.283,.001,.001,k*.216,.148),(-.193,.043,.033,k*.187,.116),
                    (.042,.046,.048,k*.169,.078),(.117,.012,.017,k*.127,.072)])
                oval(trim,k*.152,.076,.079,.031,.013,.047,k*.47)
            for j in range(2): oval(trim,.112,.059+j*.015,-.113,.029,.004,.006,.42)
        elif name=='leni':
            oval(CREAM,0,.174,.047,.154,.064,.148)
            for j in range(7): oval('fff7e2',sin(tau*j/7)*.09,.205,cos(tau*j/7)*.078,.069,.061,.074)
            oval('f9d79c',0,.149,-.006,.154,.022,.148)
        elif name=='finn':
            oval(trim,-.017,.153,.017,.166,.057,.162,.26)
            oval(shade(trim,.74),-.036,.21,.012,.012,.017,.012)
        elif name in ('tom','ben','otto'):
            for k in (-1,1):
                lock([shade(hair,.71),hair,hair],[(-.079,.001,.001,k*.049,-.113),
                    (-.057,.025,.008,k*.025,-.126),(-.046,.01,.007,k*.012,-.127)])
            if name=='tom':
                lock([hair,hair,shade(hair,.86)],[(-.138,.002,.001,0,-.074),
                    (-.105,.039,.025,0,-.084),(-.085,.024,.01,0,-.111)])
            elif name=='ben':
                oval(trim,0,.144,.016,.157,.082,.157)
                lock(shade(trim,.87),[(.105,.157,.156),(.141,.159,.156)],24)
            else:
                oval(coat,0,.143,0,.158,.057,.153)
                oval('273442',0,.103,-.113,.139,.012,.108)
                oval(BRASS,0,.139,-.147,.018,.019,.008)
        elif name=='eve':
            oval('d69a4b',0,.144,.013,.149,.092,.146)
            oval('edbd65',0,.119,.007,.249,.016,.223)
            lock(trim,[(.12,.15,.152),(.151,.146,.146)],24)
        elif name=='pia':
            for k in (-1,1):
                oval(hair,k*.12,.127,.072,.067,.07,.07)
                oval(trim,k*.142,.106,.022,.046,.014,.031,k*.42)
        elif name=='ida':
            oval(hair,0,.127,.139,.084,.08,.092)
            oval(BRASS,0,.116,.135,.091,.013,.093)

    def save(self,path):
        blob=bytearray()
        views,access,nodes,meshes=[],[],[],[]
        def attr(data,kind='VEC3',fmt='f',bounds=False):
            off=len(blob)
            pack=struct.Struct('<'+str(len(data[0]))+fmt).pack
            for row in data: blob.extend(pack(*row))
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
                       TEXCOORD_0=attr([(.5+.47*x,.98-.51*y) for x,y,z in surface.v],'VEC2'),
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
                 meta=dict(title=self.name.title(),author="Lindenkai",version="1",licenseName="Other",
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
        print(self.name,len(self.body.v),len(self.face.v),path.stat().st_size)

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'art'/'residents'
    dest.mkdir(exist_ok=True)
    for name in sys.argv[1:] or CAST:
        Resident(name).save(dest/(name+'.vrm'))
