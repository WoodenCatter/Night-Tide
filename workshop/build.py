"""Twinfin | run with Blender --background --factory-startup --python-exit-code 1 --python workshop/build.py"""
import bpy, random, math, os, numpy as np
from math import sin, cos, pi, sqrt, exp, atan2, tau
from mathutils import Vector as V, Matrix
from pathlib import Path
assert bpy.app.background, "Use an isolated background process"
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
sc.render.engine='BLENDER_EEVEE_NEXT'
random.seed(819)
r=random.uniform
pick=random.choice
def clamp(a): return max(0,min(1,a))
def sm(a,b,v):
    t=clamp((v-a)/(b-a))
    return t*t*(3-2*t)
def col(h):return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
mats={}
def mat(name,h,glow=0,metal=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value=m.diffuse_color=col(h)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=.52
    if glow:
        p.inputs['Emission Color'].default_value=col(h)
        p.inputs['Emission Strength'].default_value=glow
    mats[name]=m
    return name
def palette(key,colors):
    return [mat(key+str(i),h) for i,h in enumerate(colors.split())]
def group(name):
    global coll
    coll=bpy.data.collections.new(name)
    sc.collection.children.link(coll)
class Batch:
    def __init__(self,name,bevel=0,x=0,y=0,z=0,a=0,smooth=False):
        self.name=name
        self.v=[]; self.f=[]; self.m=[]; self.c=[]
        self.loc=(x,y,z); self.a=a; self.b=bevel; self.smooth=smooth
    def geo(self,v,f,m,c=None):
        i=len(self.v); self.v.extend(v)
        self.f.extend(tuple(i+j for j in face) for face in f)
        self.m.extend(m if isinstance(m,list) else [m]*len(f))
        if c:self.c.extend(c)
    def box(self,p,d,m,a=0):
        x,y,z=p; w,h,l=[t*.5 for t in d]
        self.geo([(x+i*cos(a)-j*sin(a),y+i*sin(a)+j*cos(a),z+k) for k in (-l,l) for i,j in [(-w,-h),(w,-h),(w,h),(-w,h)]],
            [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
    def loft(self,rings,m,c=None,caps=True):
        n=len(rings[0]); end=n*(len(rings)-1)
        f=[(i+j,i+(j+1)%n,i+n+(j+1)%n,i+n+j) for i in range(0,end,n) for j in range(n)]
        if caps:f.extend([tuple(reversed(range(n))),tuple(range(end,end+n))])
        self.geo([p for ring in rings for p in ring],f,m,c)
    def rod(self,a,b,w,m,t=None,n=8):
        u=V(a); v=V(b); axis=(v-u).normalized()
        h=axis.orthogonal().normalized(); k=axis.cross(h)
        sides=[h*cos(tau*i/n)+k*sin(tau*i/n) for i in range(n)]
        self.loft([[p+s*rad for s in sides] for p,rad in [(u,w),(v,w if t==None else t)]],m)
    def finish(self):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.v,[],self.f)
        mesh.update()
        assert not mesh.validate(verbose=True), self.name
        idx={m:i for i,m in enumerate(dict.fromkeys(self.m))}
        for m in idx:mesh.materials.append(mats[m])
        mesh.polygons.foreach_set("material_index",[idx[k] for k in self.m])
        if self.smooth:mesh.polygons.foreach_set("use_smooth",[True]*len(self.f))
        if self.c:
            attr=mesh.color_attributes.new(name="COLOR",type='FLOAT_COLOR',domain='POINT')
            attr.data.foreach_set("color",np.array(self.c,dtype=np.float32).ravel())
        o=bpy.data.objects.new(self.name,mesh); coll.objects.link(o)
        o.location=self.loc; o.rotation_euler.z=self.a
        if self.b:
            mod=o.modifiers.new("Rolled edges","BEVEL")
            mod.width=self.b;mod.segments=3;mod.harden_normals=True
            o.modifiers.new("Panel normals","WEIGHTED_NORMAL")
        return o
group("01 | Cove")
sand=mat("Strand","ffce91")
stones=palette("Lava","505362 555a66 636371 79717a 68616a 495361")
def ground(x,y):
    bank=3.25-.083*(y-6)**2+.18*sin(1.7*y)+.12*sin(2.7*x+y)
    a=min(x-bank,20-x,29-y,y+9,x+1.1,1.2*(x+2)+.92*y+2.65)
    cliff=min(y-16.5-.55*sin(x*.8),x+6.55+.34*sin(y),27-y)
    d=max(a,cliff)
    z=d*(.14+.05*sm(0,6,-d)) +.035*sin(2.4*y+x)*cos(1.4*x)
    if d>0:
        z=.32*sm(0,3,d)+2.28*sm(1.9,8.3,d)+.11*sin(x+y)*sin(.6*y)*sm(0,4,d)
    z=max(z,2.55*sm(-.4,1.65,cliff)-.18+.12*sin(.74*x)) if cliff>-.35 else z
    pad=sm(0,2,min(x-1.2,17.8-x,y-10.55,23.4-y))
    z=z*(1-pad)+2.62*pad
    z+=sm(1,6,d)*(.28*sin(y*.52+x*.67)+.4*sin(x))*(1-pad)
    path=abs(x-6.66-1.05*sin(y*.89)-.28*(y-9))
    green=sm(.36,.86,z+.18*sin(3*x-y)+.12*sin(x+5*y))*(.06+.94*sm(.35,.91,path) if y<15.65 else 1)
    return z,green
g=Batch("Littoral",smooth=True)
N=256
for j in range(N+1):
    for i in range(N+1):
        x,y=i*.22-27,j*.22-18
        z,k=ground(x,y)
        g.v.append((x,y,z));g.c.append((k,1,1,1))
        if i*j:
            q=len(g.v)-1
            g.f.append((q-N-2,q-N-1,q,q-1));g.m.append(sand)
g.finish()
# Keep the surface texture, but walk on a continuous, lightly filtered relief.
elev=np.array(g.v)[:,2].reshape(N+1,N+1)
soft=elev.copy()
for _ in range(3):
    for axis in (0,1):
        soft=(np.roll(soft,1,axis)+soft*2+np.roll(soft,-1,axis))*.25
proxy=Batch("WalkSurface-colonly")
stride=N//2+1
for j in range(0,N+1,2):
    for i in range(0,N+1,2):
        x,y,z=g.v[j*(N+1)+i]
        proxy.v.append((x,y,z+float(np.clip(soft[j,i]-z,-.055,.055))))
        if i*j:
            q=len(proxy.v)-1
            proxy.f.append((q-stride-1,q-stride,q,q-1));proxy.m.append(sand)
walk=proxy.finish()
walk.display_type='WIRE'
walk.hide_render=True
def rock(b,x,y,z,w,d,h,m,n=7,flat=False):
    a=r(0,6)
    L=[(cos(a+i*tau/n)*r(.82,1.19)*w,sin(a+i*tau/n)*r(.86,1.1)*d,r(-.1,.09)) for i in range(n)]
    b.loft([[(x+i*scale+t*.15*w,y+j*scale,z+h*(t+k*noise)) for i,j,k in L] for t,scale,noise in
            ([(0,.9,0),(.8,1,.6),(.95,.96,.44),(1,.85,.4)] if flat else [(0,1,0),(.55,.93,1),(.93,.55,1),(1,.34,.8)])],m)
b=Batch("Basalt")
shingle=Batch("Shingle")
for j in range(3):
    for i in range(17):
        x=-6.45+i*.61+r(-.16,.16)
        y=16.8+.56*sin(.8*x)-.8*j+r(-.38,.38)
        height_limit=2.45 if -7.3<x<-1.16 else 5
        rock(b,x,y,-.65,r(.52,.98),r(.55,1),min(height_limit,r(2.8,3.42)-j*.84),pick(stones),flat=True)
for i in range(13):rock(b,-6.55+r(-.4,.3),17+i*.79,-1,1,.85,min(2.75 if i<4 else 4,r(2.4,3.6)),pick(stones),flat=True)
for i in range(560):
    x,y=r(-12,18),r(-5,24);z,k=ground(x,y)
    if (-5<x<1 and y<8) or 2<x<15.5 and 11<y<22 or (4<x<10 and 4<y<13):continue
    w=r(.04,.56)*(1.9 if x<0 or x>9 else .45)
    width,height=w*r(.7,1.5),w*r(.57,1.13)
    target=shingle if height-.42*w<.18 else b
    rock(target,x,y,z-.42*w-(2.8 if -7<x<-1 and 12<y<19.2 else 0),w,width,height,pick(stones))
for i in range(470):
    x,y=r(-1,8),r(0,14);z,k=ground(x,y)
    w=r(.014,.072)
    rock(shingle,x,y,z-.3*w,w,w*.69,w*.68,pick(stones[2:]),5)
shingle.finish()
b.finish()
b=Batch("Twins")
for x,y,h,w in [(-69,92,21,6.15),(-52,94,12,3.8)]:
    for j in range(6):
        f=j/6; rings=[]
        a=r(0,.4)
        shape=[(cos(a+tau*i/12)*r(.89,1.04),sin(a+tau*i/12)*r(.76,1.13)) for i in range(12)]
        for i in range(16):
            t=i/15; scale=w*((1-t)**.75+.025)*(1.17 if i==0 else 1)*r(.94,1.04)
            rings.append([(x+scale*dx*.64+w*(f-.5)*(1-t)+w*1.23*t*t,y+scale*(dy+sin(j*2)),(h*(1-f*.17)+2)*t-2) for dx,dy in shape])
        b.loft(rings,pick(stones))
    rings=[]
    for i in range(26):
        t=i/25; rr=w*(1-t)**.755+.13
        rings.append([(x+rr*cos(tau*j/16)+w*1.23*t*t,y+rr*sin(tau*j/16)*1.2,(h+1)*t-1) for j in range(16)])
    b.loft(rings,stones[1])
    for i in range(43):rock(b,x+r(-2,2)*w,y+r(-1.5,1.5)*w,-2,r(1,4),r(1,4),r(2,4.6),pick(stones))
b.finish()
group("02 | Habitat")
white=mat("Porcelain","f6ebd4"); gray=mat("Rail","596171",0,.27);black=mat("Gasket","27313e")
gold=mat("Marigold","f6ab34");wood=mat("Teak","b26a42")
cream=mat("Linen","f5c381");tan=mat("Oak","df9d61")
lamp=mat("Lamp","ffb357",4); ice=mat("Reef","47eaff",2); aqua=mat("Pool","127094",.85)
books=palette("Book","3c6472 af5542 fdd183 79866b e8ab53")
cx,cy,cz,ca=10.6,18.4,2.86,-.759
def house(n,w):return Batch(n,w,cx,cy,cz,ca)
b=house("Shell",.043); trim=house("Details",.009)
def rim(o,x,y,z,w,h,t,depth,m,cut):
    def ring(offset,dy):
        u=w/2-offset;v=h/2-offset;c=cut-offset*.45
        return [(x+i,y+dy,z+j) for i,j in [(-u+c,-v),(u-c,-v),(u,-v+c),(u,v-c),(u-c,v),(-u+c,v),(-u,v-c),(-u,-v+c)]]
    o.loft([ring(0,0),ring(0,depth),ring(t,depth),ring(t,0),ring(0,0)],m,caps=False)
for x in (-2,2):
    for i in [-1.62,1.62]:
        for j in [-1.55,1.55]:
            b.box((x+i,j,-.21),(.43,.55,.48),gray)
    b.box((x,0,-.07),(3.98,4,.23),white)
    b.box((x,0,3.23),(3.98,4,.27),white)
    b.box((x,0,3.4),(3.76,3.7,.12),gray)
    b.box((x,0,3.49),(3.31,3.39,.12),white)
    b.box((x,1.9,1.6),(3.98,.18,3.2),cream)
    rim(b,x,-2.09,1.62,3.99,3.47,.32,.28,white,.35)
    rim(trim,x,-2.105,1.62,3.48,2.97,.115,.19,black,.21)
    rim(trim,x,-2.113,1.62,3.4,2.89,.04,.06,gray,.19)
    trim.box((x,-2.12,.24),(2.98,.09,.07),gray)
    for s in [-1,1]:
        trim.box((x+s*1.86,-2.1,1.18),(.23,.025,.12),gold)
        for j in range(5):
            trim.box((x+s*1.18+j*.048,-2.1,3.19),(.024,.025,.085),gray)
    for j in range(9):
        trim.box((x,-1.78+j*.425,.046),(3.99,.412,.04),tan)
    b.box((x,-.3,3.09),(1.42,.48,.072),gray)
    trim.box((x,-.3,3.044),(1.3,.38,.022),lamp)
    for z in (.22,2.99):
        trim.box((x,1.76,z),(3.96,.11,.105),wood)
for s in [-1,1]:
    b.box((s*3.91,0,1.61),(.18,3.99,3.2),white)
    for yy in [-1.78,1.78]:b.box((s*4,yy,1.57),(.14,.28,3.22),gray)
    b.box((s*4.03,0,1.35),(.1,1.65,2.71),black)
    b.box((s*4.09,0,1.34),(.07,1.47,2.52),white)
    b.box((s*4.14,0,1.83),(.07,.94,.68),gray)
    trim.box((s*4.186,0,1.84),(.026,.8,.57),lamp)
    b.box((s*4.16,-.5,1.14),(.09,.09,.3),gray)
    trim.box((s*4.07,1.3,1.18),(.038,.96,.12),gold)
    for i in range(8):trim.box((s*4.06,-1.32,.31+.05*i),(.05,.45,.03),black)
b.finish();trim.finish()
b=house("Lounge",.028);deco=house("Objects",.007)
# armchair, cushion and floor lamp
b.box((-2.71,-.75,.31),(1.09,.9,.44),wood)
b.box((-2.71,-.8,.55),(.93,.77,.17),cream)
b.box((-2.71,-.39,.86),(.94,.23,.8),gold)
for x in [-3.21,-2.21]:b.box((x,-.84,.59),(.14,.9,.37),tan)
b.box((-2.56,-.62,.86),(.53,.25,.46),cream,.24)
b.rod((-3.33,.28,.06),(-3.33,.28,1.76),.033,black)
b.rod((-3.33,.28,1.53),(-3.33,.28,1.95),.335,lamp,.21,18)
for z in [.22,.84,1.46,2.08,2.7]:
    deco.box((-.87,1.44,z),(1.61,.62,.072),wood)
    if z<2.6:
        x=-1.51
        while x<-.28:
            w=r(.048,.12);h=r(.26,.49)
            deco.box((x,1.35,z+.04+h/2),(w-.007,.33,h),pick(books))
            deco.box((x,1.18,z+.12),(w*.8,.01,.024),cream)
            x+=w
for x in [-1.69,-.06]:b.box((x,1.44,1.4),(.083,.6,2.61),wood)
b.box((1.96,-.98,.54),(2.49,.95,.93),wood)
for i in range(3):
    x=1.16+.8*i
    b.box((x,-1.47,.56),(.77,.052,.84),tan)
    deco.box((x,-1.52,.78),(.22,.055,.034),gray)
b.box((1.96,-.99,1.04),(2.56,1.04,.12),cream)
b.box((1.96,-.68,1.59),(2.22,.09,1.03),aqua)
for z in [1.14,2.09]:b.box((1.96,-1.02,z),(2.34,.84,.088),black)
deco.box((1.96,-1.38,2.03),(2.19,.033,.038),ice)
for x in [.85,3.07]:deco.box((x,-1.42,1.6),(.047,.044,.99),gray)
for i in range(44):
    x=r(.97,2.98);y=r(-1.31,-.89)
    deco.rod((x,y,1.17),(x+r(-.13,.14),y,1.25+r(.02,.34)),.048,pick(books+[ice]),.003,5)
for i in range(6):
    x=r(1.12,2.83);z=r(1.54,1.92)
    deco.rod((x,-1.2,z),(x+.19,-1.2,z+.015),.044,pick([gold,ice,cream]),.005)
    deco.rod((x+.16,-1.2,z),(x+.23,-1.2,z+.01),.007,ice,.055,4)
# Low reading table, enamel mug and inset rug.
b.rod((-.91,-.66,.07),(-.91,-.66,.495),.052,gray)
b.rod((-.91,-.66,.46),(-.91,-.66,.54),.463,tan,n=24)
deco.rod((-.99,-.77,.54),(-.99,-.77,.706),.081,cream,n=18)
deco.rod((-.99,-.77,.703),(-.99,-.77,.709),.065,wood,n=18)
deco.box((-.78,-.56,.565),(.24,.33,.04),books[0],.25)
deco.box((-1.82,-.38,.079),(2.87,1.89,.017),books[3])
for j in range(3):
    deco.box((-1.82,-1.18+j*.061,.09),(2.78,.02,.006),cream)
b.finish();deco.finish()
group("03 | Lookout")
b=Batch("Jetty",.022)
for x in [-6.05,-2.15]:
    for y in [13.25,16.42,18.1]:
        b.rod((x,y,-1),(x,y,2),.112,gray,n=12)
        b.rod((x,y,1.52),(x,y,1.9),.17,white,n=12)
        b.rod((x,y,1.67),(x,y,1.76),.177,gold,n=12)
    b.box((x,15.75,1.93),(.16,5.52,.28),gray)
for j in range(24):b.box((-4.1,13.09+.234*j,2.1),(4.28,.223,.12),tan)
b.box((-4.1,13,1.97),(4.38,.16,.34),white)
for x in [-6,-4.1,-2.2]:
    b.box((x,12.91,1.96),(.29,.048,.31),gray)
    b.box((x,12.87,1.97),(.18,.045,.066),lamp)
b.finish()
b=Batch("Sunchair",.013,-4.06,14.1,2.16,-.62)
for x in [-.34,.34]:
    b.rod((x,-.4,.03),(x,.32,.66),.026,gray)
    b.rod((x,.42,.03),(x,-.34,.55),.026,white)
    b.rod((x,.17,.44),(x,.51,1.14),.024,gray)
    b.box((x,0,.66),(.081,.71,.055),tan)
b.box((0,-.048,.46),(.68,.63,.06),gold)
b.rod((-.36,.49,1.12),(.36,.49,1.12),.03,white)
for i in range(11):
    y=.17+i*.032; z=.46+i*.065
    b.geo([(x,y+dy,z+dz) for dz,dy in [(0,0),(.068,.034)] for x in [-.33,.33]],[(0,1,3,2)],cream if i==9 else gold)
b.finish()
group("04 | Botanical")
bark=palette("Bark","64473e 83543c 986140")
leaf=mat("Frond","ffffff")
blades=mat("Sedge","ffffff")
b=Batch("Trunks");l=Batch("Fans")
def fan(x,y,z,h,a):
    axis=V((cos(a),sin(a),0));front=V((-sin(a),cos(a),0));up=V((0,0,1))
    foot=V((x,y,z-.12))
    if h>1.6:
        for i in range(17):
            t=i/17
            p=foot+up*h*t-axis*(sin(pi*t)*.103*h)
            q=foot+up*h*(t+.061)-axis*(sin(pi*(t+.061))*.103*h)
            b.rod(p,q,h*(.064-.038*t),pick(bark),h*(.057-.038*t),9)
        foot=q
    for j in range(24):
        t=j/23; dr=axis*cos(t*pi)+front*r(-.64,.64)
        length=r(.44,.69)*h
        height=length*(.7+.39*sin(pi*t))
        tone=r(.76,1.15)
        v=[];c=[];f=[]
        for i in range(9):
            u=i/8
            center=foot+up*height*(1.63*u-u*u*(1.1-.34*sin(pi*t)))+dr*length*u**1.53
            width=length*.108*(sin(u*pi*.97)**.7+.026)
            side=(axis*(t-.5)*1.7+front*.42+up*cos(pi*t)*.65).normalized()
            red=.08+.19*u+.66*sm(.66,1,u);green=.145+.21*u
            for s in [-1,0,1]:
                v.append(center+side*s*width+front*abs(s)*width*.49)
                c.append((red*tone,green*tone,.095+.06*u,1))
            if i:
                for k in range(2):
                    m=3*i+k;f.append((m-3,m-2,m+1,m))
        l.geo(v,f,leaf,c)
for x,y,h,a in [(15.7,15.6,5.65,.15),(16,20,4,.32),(2,20,2.7,.23),(.78,21,1.8,.04),(-1,22,1.15,.42),(4.7,23,2.8,.25),(8,23,3.1,.1),(13,9,4,.57),(6.81,7.7,1.29,.15),(9,-3,5,1),(6,-5,4,.3),(12,1,3,-.9),(16,21,5,.22)]:
    fan(x,y,ground(x,y)[0],h,a)
for i in range(45):
    x=r(3,18);y=r(-6,24)
    z,k=ground(x,y)
    if k>.85 and not(4<x<16 and 11<y<22):fan(x,y,z,r(.48,1.42),r(-1,1))
for x,y,h,a in [(6.27,6.8,.9,.31),(6.9,6.7,1.32,.6),(5.49,8,.58,.22),(5.24,4.6,.68,.44),(5.55,4.7,.53,-.5),(3.3,12,1.34,.2)]:
    fan(x,y,ground(x,y)[0],h,a)
b.finish();l.finish()
flowers=palette("Bud","fff4bd ffb550 f49055")
b=Batch("Grass"); f=Batch("Bloom")
for i in range(47000):
    x,y=r(-10,19),r(-7,27)
    z,k=ground(x,y)
    if k<.35 or 5.9<x<15.5 and 14.7<y<22.1 or -6.4<x<-1.9 and 14<y<19:continue
    light=.81+.21*sin(x*4)*cos(y*3)+r(-.21,.2)
    h=r(.079,.276)*k
    for j in range(5):
        xx=x+r(-.1,.1); yy=y+r(-.1,.1);a=r(0,6.28);w=r(.012,.029);H=h*r(.7,1.32)
        v=[(xx-w*cos(a),yy-w*sin(a),z-.048),(xx+w*cos(a),yy+w*sin(a),z-.048),(xx+.09+r(-.08,.08),yy+r(-.13,.13),z+H)]
        base=(.11*light,.185*light,.027,1)
        b.geo(v,[(0,1,2)],blades,[base,base,(.55*light,.64*light,.135*light,1)])
    if i%13==0:
        for j in range(3):
            u=V((x+r(-.12,.12),y+r(-.12,.12),z+h*r(1,1.5)))
            f.rod((u.x,u.y,z-.04),u,.007,bark[0],.004,3)
            f.rod(u,u+V((.005,0,.03)),.016,pick(flowers),.038,6)
b.finish();f.finish()
group("05 | Shoal")
scale=mat("Silver","79d9fc",.19);fin=mat("Fin","3097ce",.32); eye=mat("Eye","182639")
b=Batch("Minnow",smooth=True)
b.loft([[(x,w*cos(i*tau/12),w*1.23*sin(i*tau/12)) for i in range(12)] for x,w in [(-.31,.008),(-.248,.05),(-.14,.054),(.026,.044),(.22,.015),(.25,.01)]],scale)
for s in [-1,1]:
    b.rod((-.23,.047*s,.012),(-.23,.061*s,.012),.014,eye)
    b.rod((.2,0,0),(.379,0,.112*s),.028,fin,.006,4)
    b.rod((-.14,.061*s,0),(-.04,.106*s,-.04),.024,fin,.002,4)
for sign in (-1,1):
    b.rod((-.19,.053*sign,.012),(.201,.02*sign,.006),.009,ice,.004,5)
    b.geo([(.18,0,0),(.354,0,.117*sign),(.294,0,.009*sign)],[(0,1,2)],fin)
b.rod((-.04,0,.032),(.09,0,.126),.04,fin,.004,4)
b.finish()
# Working camera in Blender. Sky, sea and lighting for the game live in Godot.
cam=bpy.data.cameras.new("Strand")
o=bpy.data.objects.new("Strand view",cam);sc.collection.objects.link(o);sc.camera=o
o.location=(0,-1.25,1.764);o.rotation_euler=(math.radians(85),0,0);cam.lens=17.53
cam.clip_end=500
sc.world=bpy.data.worlds.new("Preview");sc.world.color=(.48,.51,.68)
light=bpy.data.lights.new('Sun','SUN');light.energy=3;light.color=(1,.67,.43)
o=bpy.data.objects.new('Evening',light);sc.collection.objects.link(o)
o.rotation_euler=V((.74,-1,-.45)).to_track_quat('-Z','Y').to_euler()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'workshop/Twinfin.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'art/cove.glb'),export_apply=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_cameras=False,export_lights=False)
