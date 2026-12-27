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
            add('Eye','FaceEye','head',.059,1.55,-.149)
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
                b.lathe(side+'LowerArm',skin,[(.22,.047,.045),(.313,.056,.055),(.48,.039,.037)],12,pt,a)
            b.lathe(arm,coat,[(-.09,.043,.058),(-.012,.077,.081),(.068,.076,.073),
                (.181,.063,.063),(end-.048,.067,.062),(end,.055,.057)],12,pt,a)
            b.lathe(arm,CREAM if rolled else shade(coat,.72),[(end-.037,.069,.069),(end,.066,.062)],12,pt,a)
            if name in ['ben','finn','otto']:
                for y in [.148,.197]:
                    b.lathe(arm,CREAM if name=='finn' else trim,[(y,.071,.071),(y+.021,.071,.071)],12,pt,a)
            hand=side+'Hand'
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
            b.oval('upperChest',trim,.049,1.273,-.133,.033,.116,.024,.4)
            b.oval('upperChest',shade(trim,.84),-.006,1.283,-.14,.033,.094,.018,-.22)
        self.portrait(*CAST[name])

    def joint(self,key,suffix,parent,*v):
        self.joints[key]=(len(self.joints),('J_Adj_' if key.endswith('Eye') else 'J_Bip_')+suffix,parent,v)

    def portrait(self,skin,hair,iris,coat,trim,denim,w,jaw):
        b,f,name=self.body,self.face,self.name
        def oval(c,x,y,z,rx,ry,rz,a=0,t=0,n=12,r=7):
            b.oval('head',c,x,1.55+y,z,rx,ry,rz,a,t,n,r)
        def feature(fn,c,x,y,z,rx,ry,rz,a=0):
            f.oval('head',c,x,1.55+y,z,rx,ry,rz,a,0,10,5,fn)
        def blink(i,x,y,z):
            v=1.55-y
            return (0,v*.943 if i==0 else .44*v if i in (2,3) else -.22*v if i==5 else 0,0)
        def brow(i,x,y,z):
            slant=abs(x)-.059
            return (0,[0,slant*.43-.007,.007,.012,-slant*.52+.002,.014][i],0)
        def smile(i,x,y,z):
            arc=(abs(x)/.038)**2
            return (x*[0,-.17,.08,.23,-.27,-.55][i],
                    [0,-.012*arc,.008*arc,.019*arc,-.015*arc,.92*(y-1.487)][i],0)
        def ring(c,x,y,z,r,thick):
            for i in range(20):
                a=tau*i/20
                oval(c,x+r*sin(a),y+r*cos(a),z,.17*r*1.04,thick,thick,-a,n=6,r=4)
        face=shade(skin,1.03)
        b.lathe('head',[shade(skin,.9),skin,face,face,face,face,skin],[
            (-.123,.042,.049,0,-.048),(-.109,.086*jaw,.085,0,-.034),
            (-.057,.132*jaw,.13,0,-.021),(-.009,.143*jaw,.143,0,-.014),
            (.066,.147,.147,0,-.007),(.121,.126,.118),(.149,.067,.067)],24,(0,1.55,0))
        highlight=shade(hair,1.26)
        for k in [-1,1]:
            oval(skin,.144*k,-.02,-.001,.032,.043,.027)
            oval(shade(skin,.88),.153*k,-.022,-.021,.013,.024,.009)
            if name in ['pia','mila','nika','ida']:
                oval(BRASS,.157*k,-.061,-.024,.011,.016,.009)
            x=k*.059
            scale=.91 if name in ['tom','ben','otto'] else 1.0
            feature(blink,INK,x,.001,-.146,.025,.034*scale,.011)
            feature(blink,'fff6df',x,-.002,-.148,.023,.03*scale,.012)
            feature(blink,iris,x-k*.002,-.001,-.157,.016,.025*scale,.008)
            feature(blink,'201e2b',x-k*.002,.002,-.162,.011,.018*scale,.005)
            feature(blink,'ffffff',x-.006,.012,-.167,.0058,.007,.003)
            feature(brow,shade(hair,.76),k*.063,.05,-.146,.033,.008 if name in ['tom','otto'] else .006,.007,-k*.118)
            blush='c76d56' if skin not in ['99583f','ac6948'] else '9a453f'
            oval(blush,.088*k,-.041,-.122,.023,.011,.006,0,.26)
            if name in ['leni','finn','eve']:
                for i in range(3): oval('9a4c32',k*(.068+i*.013),-.034-i%2*.008,-.139+i*.008,.003,.003,.003,n=6,r=4)
        oval(shade(skin,.94),0,-.029,-.156,.017,.017,.019)
        for j in range(-4,5):
            feature(smile,'863e36' if name not in ['mila','pia'] else '542232',.008*j,-.071+j*j*.00049,-.148+.00023*j*j,.0065,.0036,.003,.11*j)
        if name in ['ida','otto','finn']:
            for k in [-1,1]:
                ring('423039' if name!='finn' else '895127',.061*k,.001,-.174,.047 if name=='ida' else .043,.004)
                oval('453633',.132*k,.012,-.095,.004,.005,.089)
                oval('453633',.119*k,.009,-.171,.018,.005,.005)
            oval('453633',0,.006,-.175,.021,.005,.004)
        # Scalp and hairline. Each hairstyle has a different outline in side view too.
        oval(hair,0,.061,.038,.159,.139,.149,n=20,r=10)
        oval(hair,0,.111,-.024,.163,.088,.148,n=20)
        long=name in ['ida','leni','mila','pia','eve','nika']
        for k in [-1,1]:
            oval(hair,k*.133,.055,.003,.042,.099,.107,-k*.16)
            if long:
                oval(hair,k*.119,-.013,.064,.061,.125,.088,k*.15)
                oval(highlight,k*.137,.015,-.085,.019,.082,.026,-k*.069)
            elif name!='otto':
                oval(hair,.132*k,.034,-.042,.024,.066,.059,.08*k)
        if name=='mila':
            for j in range(10):
                a=tau*j/10
                oval(hair if j%2 else highlight,sin(a)*.147,.123+.066*cos(a),.023-.084*cos(a),.076,.088,.096)
            for k in [-1,1]:
                for j in range(6):
                    oval(hair,.15*k,-.025-.044*j,.04+.018*sin(j),.046-.003*j,.052,.044)
                oval(trim,.15*k,-.238,.034,.038,.016,.036)
            for j in range(6):
                a=tau*j/6
                oval(CREAM,-.137+.031*cos(a),.123+.031*sin(a),-.124,.018,.018,.011)
            oval(BRASS,-.137,.123,-.134,.018,.018,.009)
        elif name in ['tom','finn','leni','nika']:
            for j in range(7):
                x=-.136+.041*j
                oval(highlight if j in [1,5] else hair,x,.11+.019*cos(j*1.4),-.131+x*x*2.7,.044,.058,.045,-.68)
            if name=='leni':
                oval(hair,0,.136,.164,.124,.113,.1)
                oval(CREAM,0,.209,.038,.157,.087,.164)
                for j in range(5): oval('fff7e2',sin(tau*j/5)*.094,.265,cos(tau*j/5)*.083,.081,.072,.088)
                oval('f9d79c',0,.184,-.017,.17,.029,.167)
            elif name=='nika':
                for k in [-1,1]:
                    oval(hair,k*.126,-.035,.051,.056,.139,.109,k*.28)
                for j in range(2): oval(trim,.14,.075+j*.019,-.097,.031,.007,.008,.28)
            elif name=='finn':
                oval(trim,-.012,.188,.014,.194,.073,.175,.21)
                oval(shade(trim,.74),-.026,.258,.012,.014,.019,.014)
            else:
                for k in [-1,1]: oval(hair,k*.034,-.055,-.146,.038,.014,.01,-k*.22)
                oval(hair,0,-.11,-.077,.065,.028,.046)
        else:
            oval(hair,-.051,.109,-.13,.098,.047,.049,.46)
            oval(highlight,.084,.105,-.106,.084,.045,.049,-.69)
            if name in ['ben','otto','eve']:
                brim=trim if name=='ben' else coat if name=='otto' else 'd69a4b'
                if name=='ben':
                    oval(hair,0,-.092,-.041,.134,.067,.102)
                    for k in [-1,1]: oval(hair,k*.032,-.057,-.142,.044,.018,.019,-k*.26)
                    oval(brim,0,.15,.016,.179,.104,.18)
                    b.lathe('head',shade(brim,.9),[(1.648,.177,.169),(1.691,.18,.174)],24)
                elif name=='otto':
                    oval(coat,0,.164,0,.182,.066,.177)
                    oval('273442',0,.112,-.107,.162,.014,.121)
                    oval(BRASS,0,.16,-.177,.022,.021,.008)
                    for k in [-1,1]: oval(hair,k*.037,-.055,-.145,.044,.019,.014,-k*.21)
                else:
                    oval(brim,0,.157,.013,.17,.106,.166)
                    oval('edbd65',0,.123,.007,.279,.019,.246)
                    b.lathe('head',trim,[(1.677,.17,.172),(1.709,.163,.163)],24)
                    for i in range(6): oval(hair,.134,.018-i*.043,.125,.051-i*.004,.056,.056)
            elif name=='ida':
                oval(hair,0,.145,.154,.107,.099,.103)
                oval(BRASS,0,.135,.134,.114,.019,.104)
            else:
                for k in [-1,1]:
                    for i in range(4): oval(hair,k*(.129+.008*i),.063-i*.046,.068,.071,.073,.079)
                oval(trim,-.111,.176,-.068,.083,.026,.057,-.21)
                oval(trim,-.132,.188,-.066,.027,.073,.042,.04)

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
