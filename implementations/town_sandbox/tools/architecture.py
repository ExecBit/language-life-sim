"""Blender 4.5. Run from the variant with tools/blender -b -t 2 -P tools/architecture.py.
Metres, local +Z street, converted once on export. Colour attribute carries the palette.
"""
from pathlib import Path
import json
from math import cos, sin, pi, hypot, atan2
import bpy
from mathutils import Vector, Matrix

root = Path(__file__).resolve().parents[1]
places = json.loads((root/'data/atlas.gd').read_text().split('PLACES=')[1].split('const BRIDGES')[0])
cream, gold, oak, iron, tile = 'ffe4b2','e9ab4e','905039','243941','ac4736'
spruce, glass, slate, light = '22706b','538096','3b5261','ffeed2'
V, F, C = [], [], []
basis = Matrix.Identity(4)


def poly(points, faces, color):
    base = len(V)
    for p in points:
        x,y,z = basis @ Vector(p)
        V.append((x,-z,y))
        C.extend([(i/255)**2.2 for i in bytes.fromhex(color)]+[1])
    F.extend([tuple(base+i for i in f) for f in faces])


def box(c,x,y,z,w,h,d,a=0):
    pts = [(x+(i*w*cos(a)-j*h*sin(a))/2,y+(i*w*sin(a)+j*h*cos(a))/2,z+k*d/2)
           for k in (-1,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    poly(pts, [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c)


def beam(c,x,y,u,v,z,w,d):
    box(c,(x+u)/2,(y+v)/2,z,hypot(u-x,v-y)+.025,w,d,atan2(v-y,u-x))


def wheel(c,x,y,z,r,d,n=24):
    poly([(x+cos(i*2*pi/n)*r,y+sin(i*2*pi/n)*r,z+t*d/2) for t in [-1,1] for i in range(n)],
         [range(n-1,-1,-1),range(n,2*n)]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)], c)


def save(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(V, [], F)
    mesh.update()
    colors = mesh.color_attributes.new(name='Palette',type='BYTE_COLOR',domain='POINT')
    colors.data.foreach_set("color", C)
    ob = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    bpy.ops.export_scene.gltf(filepath=str(root/'art'/(name+'.glb')),export_vertex_color='ACTIVE',
                              export_materials='NONE',export_all_vertex_colors=True)
    V.clear()
    F.clear()
    C.clear()


def window(x,y,z,w=1.28,h=1.72,inside=False,shutter=False):
    box(iron,x,y,z,w+.14,h+.14,.12)
    box('a0c9cd' if inside else glass,x,y,z+.055,w,h,.064)
    for k in (-1,1):
        box(light,x+k*(w+.1)/2,y,z+.12,.09,h+.14,.15)
        box(cream,x,y+k*(h+.12)/2,z+.12,w+.35,.105,.29)
        if shutter:
            sx=x+k*(w*.5+.34)
            box(spruce,sx,y,z,.42,h+.1,.14)
            for i in range(7):
                box('409180',sx,y+h*(i-3)/8,z+.08,.34,.075,.05)
    for i in range(1,1+int(w)):
        box(cream,x+w*(i/(int(w)+1)-.5),y,z+.111,.047,h,.062)
    box(cream,x,y+h*.17,z+.111,w,.055,.064)


def awning(x,z,w,c):
    for i in range(9):
        col=c if i%2==0 else light
        u=x+w*(i-4)/9
        poly([(u+w*a/18,3.04-b*.55,z+b*1.3+h) for h in [0,.064]
              for a,b in [(-1,0),(1,0),(1,1),(-1,1)]],
             [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],col)
        box(col,u,2.4,z+1.31,w/9,.2,.08)
        wheel(col,u,2.305,z+1.31,w/18,.08,16)


def gable(x,y,z,w,h,d,c,roof):
    poly([(x+a*w/2,y+b*h,z+k*d/2) for k in (-1,1) for a,b in [(-1,0),(1,0),(0,1)]],
         [(2,1,0),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)],c)
    for k in (-1,1):
        ex=x+k*(w/2+.38)
        ey=y-h*.76/w
        beam(roof,x,y+h,ex,ey,z,.23,d+.85)
        beam(cream,x,y+h-.12,ex,ey-.12,z+d/2+.43,.135,.14)
        for i in range(1,int(h*4)+1):
            t=i/(h*4+1)
            box(roof,x+(ex-x)*t,y+h+(ey-y-h)*t+.14,z,.14,.12,d+.75)
    box(roof,x,y+h+.09,z,.26,.24,d+.95)


def clock(x,y,z,r):
    for scale,depth,c in [(1,.09,iron),(.93,.15,gold),(.85,.18,cream)]:
        wheel(c,x,y,z+depth,r*scale,.09)
    for i in range(12):
        a=i*pi/6
        box(iron,x+r*.71*cos(a),y+r*.71*sin(a),z+.25,r*.16,.056,.05,a)
    beam(iron,x,y,x-.38*r,y+.27*r,z+.27,.08,.05)
    beam(iron,x,y,x+.22*r,y+.52*r,z+.27,.05,.05)
    wheel(gold,x,y,z+.3,.09,.04)


def tower(y,z):
    box(spruce,0,y+.87,z,2.29,1.9,2.35)
    for k in (-1,1):
        box(cream,k*1.05,y+.9,z,.14,2,2.54)
    box(gold,0,y+1.82,z,2.8,.17,2.78)
    clock(0,y+.93,z+1.17,.77)
    poly([(-1.48,y+1.9,z-1.48),(-1.48,y+1.9,z+1.48),(1.48,y+1.9,z+1.48),
          (1.48,y+1.9,z-1.48),(0,y+5.23,z)],[(i,(i+1)%4,4) for i in range(4)],slate)
    box(gold,0,y+5.6,z,.055,1,.055)
    box(tile,.375,y+5.87,z,.75,.41,.052)


def house(name,w,d,c,closed=False):
    global basis
    z=d/2
    shop=name in ('shop','cafe','bakery')
    shed=name in ('work','garden')
    top=3.72 if shed else (7.4 if name=='school' else 6.62)
    wall={'home':'f5b477','school':'c88060','bakery':'f8ca83','shop':'5a9186','office':'6587a4',
          'work':'bd714f','garden':'5c9b8a','cafe':'ea907c'}.get(name,c)
    roof=slate if name in ['school','office','cafe','b'] else tile
    if closed:
        box(wall,0,top/2,0,w,top,d)
    else:
        box(wall,0,1.8,-z,w,3.6,.24)
        for k in (-1,1):
            box(wall,k*w/2,1.8,0,.24,3.6,d)
            box(c,k*(w/4+.56),1.8,z,w/2-1.12,3.6,.24)
        box(c,0,3.15,z,2.245,.91,.24)
        if name!='garden':
            box(wall,0,(3.6+top)/2,0,w,top-3.6,d)
        # Exposed rafters, wainscot, skirting and plaster.
        if name!='garden':
            box(light,0,3.6,0,w,.17,d)
        else:
            for a in range(-1,2):
                ridge=a*w/3
                for side in (-1,1):
                    beam('82b2be',ridge,5.51,ridge+side*w/6,3.41,0,.136,d)
                    for j in range(9):
                        beam(iron,ridge,5.39,ridge+side*w/6,3.32,j*1.22-4.88,.105,.092)
                box(iron,ridge,5.42,0,.2,.26,d)
                box(iron,ridge-w/6,3.32,0,.14,.12,d)
        for i in range(1,5):
            box(oak,0,3.43,-z+d*i/5,w,.2,.19)
        for i in range(4):
            basis=Matrix.Rotation(i*pi/2,4,'Y')
            width,depth=(w,d) if i%2==0 else (d,w)
            for k in [-1,1]:
                half=width/2-(1.12 if i==2 else 0)
                pos=k*(width-half)/2
                for y,h,t,tint in [(1.8,3.44,.27,'ffe1ac' if not shed else 'd2d6c1'),(.53,1.06,.3,c),
                                   (1.07,.075,.41,oak),(.1,.2,.4,iron)]:
                    box(tint,pos,y,-depth/2,half,h,t)
                for j in range(1,int(half*2.7)):
                    box(oak,pos-half/2+j*.37,.55,-depth/2+.16,.029,.87,.023)
                if i!=2 and (i or name!='school'):
                    window(k*width*.26,2.12,-depth/2+.17,width*.27,1.48,True)
        basis=Matrix.Identity(4)
        for k in [-1,1]:
            box(cream,1.15*k,1.4,z,.18,2.8,.55)
            box(iron,1.16*k,.18,z,.23,.36,.62)
            box(gold,1.15*k,2.58,z,.32,.14,.71)
            if not shed:
                box(oak,1.66*k,1.24,z+.19,.93,2.48,.1)
                box(c,1.66*k,1.24,z+.265,.8,2.32,.08)
                box(glass,1.66*k,1.63,z+.32,.59,1.18,.06)
                wheel(gold,k*1.93,.89,z+.38,.054,.1)
                window(k*(w/4+1),1.65,z+.15,w/2-2.67,1.68)
            else:
                window(k*(w/4+.63),1.73,z+.14,w/2-1.87,2.12)
            if shop: awning(k*(w/4+1),z+.23,w/2-2.26,c)
        box(iron,0,3.05,z+.36,4.52,.71,.24)
        for k in [-1,1]:
            box(gold,0,3.05+k*.318,z+.5,4.54,.043,.063)
            wheel(gold,k*2.08,3.05,z+.512,.066,.055)
        if name=='school':
            box(spruce,0,2.04,-z+.23,5.63,1.97,.16)
            for k in [-1,1]:
                box(oak,0,2.04+k,-z+.26,5.72,.1,.25)
                box(oak,k*2.86,2.04,-z+.26,.12,2.09,.21)
    for i in range(4):
        basis=Matrix.Rotation(pi*i/2,4,'Y')
        width,depth=(w,d) if i%2==0 else (d,w)
        front=depth/2
        for y,h,t,color in [(.22,.44,.38,slate),(3.55,.18,.55,cream),(top,.25,.71,oak)]:
            if i==0 and not closed and y<1:
                for k in (-1,1): box(color,k*(w/4+.56),y,front,w/2-1.12,h,t)
            else: box(color,0,y,front,width+.27,h,t)
        for k in [-1,1]:
            box(cream,k*(width/2-.14),top/2,front,.26,top,.34)
            for j in range(1,int(top*1.37)):
                box('e9c494',k*(width/2-.14),j*.72,front,.39,.29,.412)
        n=max(2,round(width/3.05))
        for j in range(n):
            x=width*((j+.5)/n-.5)
            if i or closed: window(x,1.81,front+.14,1.6,1.85)
            if not shed: window(x,5.08,front+.1,1.15,1.82,False,i==0 and name!='school')
    basis=Matrix.Identity(4)
    if shed or name in ('school','shop'):
        n=3 if shed else 2
        for i in range(n):
            x=w*((i+.5)/n-.5)
            h=2.04 if shed else 3.13
            if name=='garden':
                for face in [-1,1]:
                    gable(x,top,face*(d/2-.23),w/n-.18,h,.46,glass,spruce)
                for side in [-1,1]:
                    beam(spruce,x,top+h,x+side*w/6,top,0,.14,d)
            else:
                gable(x,top,0,w/n-.18,h,d,wall,roof)
            wheel(cream,x,top+.73,z+.08,.57,.22)
            wheel(iron,x,top+.73,z+.22,.45,.12)
            for j in range(-2,3): box(gold,x,top+.73+j*.14,z+.29,.62,.053,.08)
        if name=='school': tower(top+.04,z-.69)
    else:
        gable(0,top,0,w,3.24,d,wall,roof)
        for k in (-1,1):
            beam(oak,0,top+.05,2.32*k,top+1.53,z+.17,.115,.14)
            box(oak,2.32*k,top+.72,z+.16,.15,1.56,.14)
        window(0,top+1.21,z+.18,1.29,1.5)
        box(tile,-w*.31,top+1,0,.71,5,.82)
        box(oak,-w*.31,top+3.46,0,.9,.32,1)
        if name in ('home','cafe','office'):
            box(oak,0,3.68,z+.62,w-.45,.2,1.36)
            box(iron,0,4.52,z+1.24,w-.5,.09,.095)
            for j in range(int((w-.6)*5)+1):
                box(iron,(w-.6)/2-j*.2,4.12,z+1.24,.037,.81,.048)
            for k in [-1,1]: box(iron,k*(w/2-.28),4.09,z+.68,.09,.92,1.25)
    save(name)


for name,(_,_,_,w,d,_,c) in places.items():
    house(name,w,d,c)
for name,w,d,c in [('a',10,12,'dfa264'),('b',9,10,'bd6953'),('c',12,7,'6b9794')]:
    house(name,w,d,c,True)
