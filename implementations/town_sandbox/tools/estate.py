"""Original two-tone touring wagon. Run tools/blender -b -t 2 -P tools/estate.py.
Coordinates in metres, Godot axes. Each moving assembly is one vertex-colour mesh.
"""
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1] / "art"
ink, tyre, navy, blue, trim = "18262e", "222630", "17455a", "23828b", "e4e6cc"
light, roof, brass, leather, cloth = "40a9a9", "ffe3a9", "cf9043", "7d4333", "b9603b"
metal, shadow, black = "91acb3", "102330", "101b24"
verts, faces, colors = [], [], []


def face(c, points, outward):
    a, b, d = map(Vector, points[:3])
    if (b-a).cross(d-a).dot(outward) < 0:
        points = points[::-1]
    faces.append(tuple(range(len(verts), len(verts)+len(points))))
    verts.extend((x, -z, y) for x, y, z in points)
    colors.extend([tuple((i/255)**2.2 for i in bytes.fromhex(c))+(1.,)]*len(points))


def hull(c, rings, closed=True):
    centers = [sum(map(Vector, r), Vector())/len(r) for r in rings]
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(len(a)):
            face(c if isinstance(c, str) else c[j], [a[j-1], a[j], b[j], b[j-1]],
                 (Vector(a[j])+Vector(a[j-1]))*.5-centers[i])
    if closed:
        for i, n in [(0, 1), (-1, -2)]:
            face(c if isinstance(c, str) else c[0], rings[i], centers[i]-centers[n])


def box(c, x, y, z, w, h, d, cut=0.):
    u, v = w/2, h/2
    pts = [(-u,-v),(u,-v),(u,v),(-u,v)] if not cut else [
        (-u+cut,-v),(u-cut,-v),(u,-v+cut),(u,v-cut),
        (u-cut,v),(-u+cut,v),(-u,v-cut),(-u,-v+cut)]
    hull(c, [[(x+a,y+b,z+t) for a,b in pts] for t in [-d/2,d/2]])


def rod(c, a, b, radius, sides=10):
    axis = Vector(b)-Vector(a)
    u = axis.orthogonal().normalized()*radius
    v = axis.normalized().cross(u)
    hull(c, [[Vector(p)+u*cos(tau*j/sides)+v*sin(tau*j/sides) for j in range(sides)]
             for p in (a,b)])


def export(name, alpha=1.):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    layer = mesh.color_attributes.new(name="Paint", type="BYTE_COLOR", domain="POINT")
    for item, color in zip(layer.data, colors):
        item.color = color
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    col = tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Paint"
    shader = tree.nodes.get("Principled BSDF")
    tree.links.new(col.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = .44
    shader.inputs["Metallic"].default_value = .14
    if alpha < 1:
        mat.surface_render_method = "BLENDED"
        shader.inputs["Alpha"].default_value = alpha
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")), use_selection=True,
                              export_format="GLB", export_yup=True, export_cameras=False)
    obj.select_set(False)
    verts.clear()
    faces.clear()
    colors.clear()


# The wings follow the wheel wells. Keep the centre tunnel below the cabin.
box(ink,0,.323,0,1.31,.16,3.98,.042)
box(navy,0,.567,0,1.29,.422,3.97,.047)
sections = [(-2.01,.726,.781,.416),(-1.94,.821,.831,.299),(-1.756,.864,.853,.279)]
for axle in (-1.285,1.285):
    for j in range(13):
        t = pi*j/12
        z = axle-.426*cos(t)
        sections.append((z,.876+.011*sin(t),min(.922,.873+.041*(z+1.711)),.314+.426*sin(t)))
    if axle < 0:
        sections.extend([(-.838,.878,.916,.281),(.838,.878,.922,.281)])
sections.extend([(1.76,.876,.922,.29),(1.976,.86,.922,.32),(2.03,.788,.886,.39)])
for k in [-1,1]:
    def section(z,w,h,f):
        return [(k*x,y,z) for x,y in [(.568,f),(w-.072,f),(w-.008,f+.045),(w,.774),
                                      (w-.016,h-.052),(w-.068,h),(.568,h)]]
    hull([navy,ink,navy,blue,light,blue,blue], [section(*s) for s in sections])
    for axle in [-1.285,1.285]:
        for j in range(12):
            def arch(n):
                t = pi*n/12
                return k*.879,.339+.427*sin(t),axle-.426*cos(t)
            rod(navy,arch(j),arch(j+1),.023,6)
    box(ink,.882*k,.381,0,.028,.066,1.67)
    box(trim,.888*k,.795,0,.023,.029,3.875)
    box(navy,.885*k,.752,0,.021,.049,3.875)
    for z in [-.817,.391,1.478]:
        box(navy,k*.892,.654 if z>1 else .596,z,.009,.251 if z>1 else .565,.01)
    for z in [.232,1.189]:
        box(ink,k*.895,.853,z,.018,.048,.193)
        rod(trim,(k*.912,.859,z-.082),(k*.912,.859,z+.082),.016)
    # Front and rear seats with stitched vertical rolls.
    for z in [.365,1.339]:
        x = k*.414
        box(leather,x,.645,z-.192,.631,.159,.52,.056)
        box(leather,x,.933,z,.64,.584,.143,.073)
        box(cloth,x,.954,z-.073,.514,.474,.045,.045)
        for i in range(-2,3):
            box("d87849",x+.091*i,.963,z-.099,.071,.396,.023,.009)
        for dx in [-.109,.109]:
            rod(metal,(x+dx,1.21,z),(x+dx,1.31,z),.014)
        box(leather,x,1.319,z,.347,.171,.139,.058)
    # Sloped A and D pillars meet the narrow roof.
    for z,t,r in [(-.975,-.471,.049),(.382,.394,.048),(1.31,1.295,.034),(1.942,1.746,.084)]:
        rod(blue,(k*.787,.889,z),(k*.687,1.516,t),r,8)
    rod(ink,(k*.793,.927,-.965),(k*.793,.927,1.958),.026)
    rod(trim,(k*.727,1.516,-.499),(k*.727,1.516,1.8),.025)
    rod(ink,(k*.772,.953,-.731),(k*.967,1.043,-.748),.026)
    box(navy,k*.98,1.083,-.761,.211,.14,.088,.035)
    box("b4d7da",k*.98,1.089,-.714,.184,.109,.011,.029)
    rod(metal,(k*.538,1.666,-.173),(k*.538,1.666,1.56),.021)
    for z in [-.12,1.5]:
        box(ink,k*.538,1.603,z,.072,.126,.101)
        rod(ink,(-.61,1.654,z),(.61,1.654,z),.02)

# Bonnet, luggage floor and roof, curved in two directions.
for z,d,y in [(-1.49,.994,.792),(1.735,.531,.836)]:
    box(blue,0,y-.059,z,1.371,.136,d,.039)
hull(blue, [[(-w,.739,z),(w,.739,z),(w,y-.027,z),(.47,y,z),(-.47,y,z),(-w,y-.027,z)]
            for z,w,y in [(-2,.673,.81),(-1.85,.792,.872),(-.93,.79,.928)]])
hull(roof, [[(-w,1.487,z),(w,1.487,z),(w,1.523,z),(.88*w,y,z),(-.88*w,y,z),(-w,1.523,z)]
            for z,w,y in [(-.518,.675,1.535),(-.347,.739,1.576),(1.62,.742,1.578),(1.847,.68,1.533)]])
for k in [-1,1]:
    box(ink,0,.408,k*2.016,1.756,.137,.129,.042)
    box(metal,0,.444,k*2.073,1.704,.051,.035,.017)
    box(ink,0,.536,k*2.064,.49,.129,.035,.012)
    box("ffedc5",0,.535,k*2.085,.459,.11,.015)
    # Hand-lettered plate LK 72 reads outward on both ends.
    box("38527e",-.201*k,.535,k*2.096,.045,.11,.007)
    for i, glyph in enumerate(["100100100100111","101101110101101","111001010010010","111001111100111"]):
        for j,bit in enumerate(glyph):
            if bit=="1":
                x=(i-1.5)*.084+.016*(j%3)+.008
                box(ink,k*x,.535+.015*(2-j//3),k*2.097,.016,.015,.006)
    for r,col,z in [(.154,navy,-2.015),(.137,trim,-2.037),(.12,ink,-2.05),(.111,"ffeaa7",-2.063)]:
        rod(col,(k*.615,.698,z+.058),(k*.615,.698,z),r,16)
    box(brass,k*.794,.561,-1.993,.133,.066,.059,.022)
    box(ink,k*.692,.685,2.025,.244,.348,.084,.032)
    for j,c in enumerate(["e78633","c92c28","c7392d","f6ca92"]):
        box(c,k*.692,.794-.071*j,2.073,.208,.063,.029,.015)
box(blue,0,.678,2.012,1.31,.534,.057,.024)
box(navy,0,.624,2.041,1.034,.029,.025)
box(ink,0,.75,2.063,.243,.059,.028,.012)
box(trim,0,.763,2.078,.207,.026,.015)
# Slim trim hides the gap between the wing stampings and the bonnet lid.
for k in [-1,1]:
    rod(light,(.647*k,.808,-2.),(.731*k,.87,-1.85),.011)
    rod(light,(.731*k,.87,-1.85),(.742*k,.922,-.933),.011)
    rod(ink,(.358*k,.93,-.963),(.36*k-.349,.947,-.929),.009)
box(ink,0,.701,-2.018,.923,.197,.082,.043)
for j in range(5):
    box(metal,0,.627+j*.036,-2.065,.872,.012,.018)
for k in [-1,1]:
    rod(brass,(0,.694,-2.082),(.124*k,.74,-2.082),.017)
rod(ink,(.542,.316,1.9),(.542,.316,2.103),.049)
# Padded dash, walnut veneer, recessed cluster, radio, vents, rear-view mirror.
box(ink,0,.841,-.764,1.578,.237,.413,.055)
box(leather,0,.864,-.537,1.509,.142,.037,.018)
box(black,-.414,.971,-.581,.611,.217,.227,.072)
for x in [-.418,-.608,-.228]:
    r=.112 if x==-.418 else .062
    for j,c in enumerate([metal,ink]):
        rod(c,(x,.992,-.5),(x,.992,-.46+j*.009),r-j*.012,24)
    for i in range(13):
        t=(i/12-.5)*4.57
        rod(roof,(x+sin(t)*r*.77,.992+cos(t)*r*.77,-.447),
            (x+sin(t)*r*.91,.992+cos(t)*r*.91,-.447),.003,5)
box(ink,.066,.864,-.502,.276,.114,.038)
box(brass,.066,.868,-.48,.134,.043,.012)
for k in [-1,1]:
    rod(trim,(.066+k*.104,.867,-.488),(.066+k*.104,.867,-.464),.02)
    box(ink,.071+k*.077,.982,-.669,.14,.057,.113,.013)
    for i in [-1,0,1]:
        box(metal,.071+k*.077,.982+i*.013,-.608,.119,.003,.012)
rod(ink,(0,1.489,-.517),(0,1.404,-.539),.014)
box(black,0,1.379,-.539,.301,.083,.045,.019)
box("829ead",0,1.38,-.514,.281,.065,.008,.01)
rod(ink,(-.418,.777,-.525),(-.418,1.01,-.293),.043)
export("tourer")
for k in [-1,1]:
    face("62a3bb",[(k*.79,.939,-.971),(k*.79,.939,1.929),(k*.683,1.497,1.747),
                   (k*.683,1.497,-.478)],(k,0,0))
for a,b,k in [(-.963,-.479,-1),(1.929,1.75,1)]:
    face("77abba",[(-.779,.917,a),(.779,.917,a),(.684,1.491,b),(-.684,1.491,b)],(0,0,k))
export("glazing",.24)
ring = [(-.109,.232),(-.099,.294),(-.074,.322),(.074,.322),(.099,.294),(.109,.232)]
hull(tyre,[[(x,sin(tau*i/28)*r,cos(tau*i/28)*r) for i in range(28)] for x,r in ring])
for k in [-1,1]:
    for j,(c,r) in enumerate([(metal,.219),(ink,.193),(roof,.174),(metal,.098),(navy,.055)]):
        rod(c,(0,0,0),((.113+j*.004)*k,0,0),r,24)
    for j in range(8):
        y,z = sin(tau*j/8)*.139,cos(tau*j/8)*.139
        rod(ink,(.118*k,y,z),(.126*k,y,z),.019,7)
export("roadwheel")
for i in range(32):
    def grip(j):
        return (.176*sin(tau*j/32),.176*cos(tau*j/32),0)
    rod("392b29",grip(i),grip(i+1),.015,7)
for n in [7,16,25]:
    rod(metal,(0,0,0),grip(n),.014)
rod(ink,(0,0,-.024),(0,0,.021),.053,18)
rod(brass,(0,0,.021),(0,0,.026),.025)
export("helm")
