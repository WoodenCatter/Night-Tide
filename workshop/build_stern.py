"""blender --background --factory-startup --python-exit-code 1 --python workshop/build_stern.py
Aft equipment shares one GLB. Origin on the transom at the waterline.
"""
from math import cos, sin, pi, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError("Use a fresh Blender background process")

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
sys.path.insert(0, str(root / "workshop"))
from marine_parts import Batch, navy, seal, cream, iron, alloy, brass, clay, oxide, ice

# Blender Y points toward the bow. The engine turns around its vertical post.
post = Vector((0,-.175,.502))
hub = Vector((0,-.434,-.244))
clamp = Batch("Transom")
drive = Batch("Outboard", pivot=post)
cowl = Batch("Livery", pivot=post)
prop = Batch("Propeller", pivot=hub)
rescue = Batch("LifeRing")


def shell(batch, levels):
    # Rounded horizontal cross sections, bottom to top, with raked cowling.
    rows = []
    for height, width, fore, aft, radius, _ in levels:
        ring = []
        for q in range(4):
            cx = (1 if q in (0,3) else -1)*(width*.5-radius)
            cy = -fore-radius if q<2 else -aft+radius
            for j in range(4):
                a = q*pi/2+j*pi/6
                ring.append((cx+radius*cos(a), cy+radius*sin(a),height))
        rows.append(ring)
    batch.add(rows,[s[-1] for s in levels[1:]])


def cable(batch, points, radius, tone):
    for a,b in zip(points,points[1:]):
        batch.bar(a,b,radius,tone)


# Mount the two clamps over the gunwale, including an inboard backing plate.
clamp.panel(0,.50,.73,.343,-.184,-.137,.044,iron,.012,seal)
clamp.panel(0,.479,.69,.329,-.028,.05,.038,navy,.015,seal)
clamp.bar((-.305,-.112,.525),(.305,-.112,.525),.046,alloy,12)
clamp.bar((0,-.175,.361),(0,-.175,.717),.077,iron,12)
for s in (-1,1):
    x = .229*s
    clamp.panel(x,.536,.077,.312,-.213,.085,.018,alloy,.008,iron)
    clamp.bar((x,-.059,.373),(x,-.121,.528),.041,iron)
    clamp.bar((x,-.121,.528),(.045*s,-.175,.537),.032,iron)
    clamp.bar((x,.191,.477),(x,.256,.477),.026,seal)
    clamp.bar((x-.066,.263,.477),(x+.066,.263,.477),.015,alloy)
    clamp.stud(x,.381,.087,.022,brass,6)
    clamp.stud(x,.603,.082,.022,brass,6)
    clamp.bar((s*.301,-.112,.525),(s*.321,-.112,.525),.036,brass)
    clamp.bar((.12*s,-.076,.645),(.12*s,.185,.649),.019,seal)
    cable(clamp,[(.12*s,.185,.649),(.13*s,.29,.528),(.172*s,.314,.268),
                 (.34*s,.34,.196),(.485*s,.421,.196),(.51*s,.44,.167)],.018,seal)
    # Sealed strain relief where the control lines pass under the deck.
    for z,top,r,tone in [(.14,.165,.071,iron),(.165,.177,.054,brass),(.177,.191,.034,seal)]:
        clamp.bar((.51*s,.44,z),(.51*s,.44,top),r,tone,12)
    clamp.bar((s*.34,.34,.151),(s*.34,.34,.207),.025,alloy,8)
    clamp.bar((s*.34,.34,.207),(s*.34,.34,.214),.018,iron,8)
    clamp.bar((.12*s,.18,.647),(.125*s,.198,.628),.023,brass)

shell(drive,[
    (-.427,.036,.247,.388,.012,None),(-.26,.077,.16,.39,.023,navy),
    (-.118,.086,.125,.399,.036,iron),(.069,.116,.113,.362,.046,navy),
    (.416,.194,.104,.344,.047,navy),(.553,.225,.106,.34,.057,iron),
    (.714,.264,.079,.378,.069,navy)])
drive.turn(0,-.244,[(.089,.008,None),(.194,.074,iron),(.29,.078,navy),
                   (.393,.069,navy),(.433,.051,alloy)],16)
shell(drive,[(-.106,.281,.112,.529,.038,None),(-.084,.272,.117,.518,.036,iron)])
shell(drive,[(.674,.295,.06,.393,.07,None),(.759,.467,-.015,.499,.083,navy),
             (.79,.497,-.033,.522,.096,iron),(.925,.52,-.043,.546,.11,seal),
             (.943,.523,-.043,.546,.11,alloy)])
shell(cowl,[(.943,.525,-.043,.546,.11,None),(.976,.539,-.047,.551,.113,"ffffff"),
            (1.067,.508,-.019,.539,.118,"ffffff"),(1.103,.452,.012,.509,.111,"ffffff")])
# Marine air intake, recoil handle, raised ribs, foil stripe and reinforcing bands.
drive.panel(0,.836,.362,.084,.51,.545,.033,navy,.005)
for i in range(7):
    drive.panel((i-3)*.044,.835,.026,.056,.541,.554,.009,alloy,.003)
drive.panel(0,.867,.24,.067,-.066,-.025,.024,iron,.009)
for s in (-1,1):
    drive.bar((s*.085,.057,.869),(s*.085,.096,.869),.019,seal)
    for i in range(3):
        drive.bar((s*.259,-.324-.037*i,.905),(s*.259,-.288-.037*i,.816),.009,iron)
    drive.bar((s*.173,-.118,1.102),(s*.173,-.392,1.102),.014,navy)
    drive.bar((s*.173,-.13,1.107),(s*.173,-.209,1.107),.014,brass)
    drive.bar((s*.086,-.207,1.103),(0,-.265,1.103),.016,cream)
    drive.bar((s*.086,-.276,1.103),(0,-.334,1.103),.016,cream)
drive.bar((-.101,.098,.869),(.101,.098,.869),.018,brass)
drive.panel(0,1.012,.236,.045,.538,.557,.019,cream,.006,iron)
# Propeller blades sweep and change pitch as they widen.
prop.turn(0,-.244,[(.429,.041,None),(.477,.044,brass),(.51,.019,alloy)],12)
for index in range(3):
    rings = []
    for r,chord,sweep,pitch in [(.031,.02,0.,.017),(.082,.042,.12,.023),
                                (.129,.049,.28,.016),(.15,.028,.46,.013),(.156,.009,.49,.005)]:
        a = tau*index/3+sweep
        radial = Vector((cos(a),0,sin(a)))
        tangent = Vector((-sin(a),0,cos(a)))
        rings.append([hub+r*radial+tangent*(chord*cos(t*tau/8))-
                      Vector((0,.024+.006*sin(t*tau/8)+pitch*cos(t*tau/8),0)) for t in range(8)])
    prop.add(rings,[iron,alloy,alloy,brass])

# Merchant's horseshoe rack. Local front turns inboard, feet land on the planks.
rescue.panel(0,-.087,.735,.433,-.139,-.081,.057,navy,.016,iron)
rescue.panel(0,-.19,.704,.135,-.083,-.061,.028,iron,.008)
for side in (-1,1):
    x = side*.237
    rescue.panel(x,-.102,.073,.509,-.113,-.06,.023,alloy,.007)
    rescue.panel(x,-.351,.186,.042,-.122,.123,.018,seal,.006)
    rescue.stud(x,-.212,-.061,.026,brass)
    cable(rescue,[(x,-.018,-.318),(x,-.113,-.29),(x,-.116,-.177)],.017,alloy)
    rescue.bar((x,-.116,-.177),(x,-.116,-.151),.02,brass)
    rescue.bar((x,.103,.057),(x,.222,.162),.017,iron)
for i in range(40):
    strap = i%10 in (4,5)
    r = .075 if strap else .071
    rings = []
    rope = []
    for j in (i,i+1):
        a = j*tau/40
        radial = Vector((cos(a),0,sin(a)))
        rings.append([radial*(.226+r*cos(k*tau/10))+Vector((0,-.012+r*sin(k*tau/10),0))
                      for k in range(10)])
        rope.append(radial*(.329-.018*cos(4*(a-pi/4)))+Vector((0,0,-.008)))
    rescue.add(rings,[cream if strap else "fa6128"],caps=strap)
    rescue.bar(rope[0],rope[1],.01,"fcd58a",6)
    if i%10==5:
        rescue.bar(rope[0],rope[0]*.902,.018,oxide)

clamp.finish()
engine = drive.finish()
for obj in (cowl.finish(),prop.finish()):
    obj.parent = engine
    obj.location -= post
rack = rescue.finish()
rack.location = (-.734,1.45,.52)
rack.rotation_euler.z = pi/2
triangles = sum(len(f.vertices)-2 for o in scene.objects for f in o.data.polygons)
print("STERN",len(scene.objects),"meshes",triangles,"triangles")
assert triangles < 8200
bpy.ops.wm.save_as_mainfile(filepath=str(root/"workshop/SternGear.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/"art/stern_gear.glb"),export_format="GLB",
                          export_apply=True,export_yup=True,export_vertex_color="ACTIVE",
                          export_all_vertex_colors=True,export_cameras=False,export_lights=False,
                          export_animations=False)
