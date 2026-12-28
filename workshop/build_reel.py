"""blender --background --factory-startup --python-exit-code 1 --python workshop/build_reel.py
Night Tide baitcasting reel. X is the transverse axle in Blender and Godot.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError("Use a fresh Blender background process")

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
sys.path.insert(0, str(root / "workshop"))
from marine_parts import Batch, navy, seal, cream, iron, alloy, brass, jade, ice, teal

white = "ffffff"
frame = Batch("Frame")
trim = Batch("Trim")
drum = Batch("Drum")
crank = Batch("Crank")
signal = Batch("Signal")
clutch = Batch("Clutch")


def transverse(batch, start=0, facing=1):
    rot = Matrix.Rotation(facing*pi/2, 3, 'Z')
    for i in range(start,len(batch.vertices)):
        batch.vertices[i] = rot @ batch.vertices[i]


# Two fixed cheek plates with recessed hubs, radial slots and a click adjuster.
for side in (-1,1):
    f, t = len(frame.vertices), len(trim.vertices)
    frame.turn(0,0,[(.039,.052,None),(.042,.061,iron),(.05,.062,navy),
                    (.055,.057,navy),(.0555,.049,iron),(.0556,.043,seal),
                    (.058,.033,navy),(.059,.029,iron)],32)
    trim.turn(0,0,[(.053,.059,None),(.057,.055,white),(.0571,.051,white),
                   (.0558,.049,white)],32)
    # Only leave the thin annular trim. No opaque cap across the dial.
    del trim.faces[-2:]
    del trim.colors[-2:]
    for i in range(10):
        a = tau*i/10
        frame.bar((.039*cos(a-.114),-.056,.039*sin(a-.114)),
                  (.039*cos(a+.114),-.056,.039*sin(a+.114)),.003,alloy,6)
    for i in range(4):
        a = pi/4+pi*i/2
        frame.turn(.048*cos(a),.048*sin(a),[(.055,.0035,None),(.06,.0035,brass)],6)
    if side<0:
        frame.turn(0,0,[(.058,.029,None),(.064,.028,teal),(.067,.023,alloy),
                        (.069,.021,navy),(.0695,.018,seal)],20)
        for i in range(12):
            a = tau*i/12
            frame.bar((.028*cos(a),-.059,.028*sin(a)),(.027*cos(a),-.064,.027*sin(a)),.0023,iron,6)
        for z in (-.005,.004):
            for s in (-1,1):
                trim.bar((s*.012,-.07,z-.003),(0,-.07,z+.003),.0025,white,6)
    else:
        # Star drag below the handle.
        frame.turn(0,0,[(.058,.024,None),(.068,.023,iron),(.072,.019,seal)],18)
        for i in range(5):
            a = i*tau/5
            frame.bar((.02*cos(a),-.064,.02*sin(a)),(.039*cos(a+.24),-.064,.039*sin(a+.24)),.005,brass)
    transverse(frame,f,side)
    transverse(trim,t,side)

# Segmented outer clutch ring faces the angler. Fitted on the final tier.
for i in range(4):
    rings = []
    for j in range(9):
        a = i*pi/2+(j-4)*.158
        axis = Vector((cos(a),0,sin(a)))
        rings.append([axis*(.039+.004*cos(k*tau/8))+Vector((0,-.06+.003*sin(k*tau/8),0))
                      for k in range(8)])
    clutch.add(rings,[white]*8)
transverse(clutch,facing=-1)

# Cross braces and thumb bar. Nothing here follows the line drum.
for x in (-.043,.043):
    frame.bar((x,.039,-.031),(x,.068,.005),.01,iron)
    frame.bar((x,-.033,-.03),(x,-.059,-.02),.011,navy)
frame.bar((-.047,.066,.005),(.047,.066,.005),.006,alloy)
frame.panel(0,-.021,.097,.034,.046,.069,.011,navy,.005,iron)
frame.panel(0,-.019,.079,.019,.066,.073,.007,seal,.003)
signal.panel(0,-.018,.061,.009,.071,.076,.003,white,.001)
for s in (-1,1):
    frame.bar((s*.033,-.071,-.019),(s*.037,-.071,-.019),.004,brass)
    trim.bar((s*.044,-.05,.014),(s*.044,-.056,-.018),.004,white)

# Chamfered spool with a crossed lay. Thin wound strands expose the rotation
# even though the end caps and the two bearings stay still.
drum.turn(0,0,[(-.039,.038,None),(-.036,.05,seal),(-.032,.05,brass),
               (-.031,.045,teal),(.031,.045,jade),(.032,.05,teal),
               (.036,.05,brass),(.039,.038,seal)],28)
for i in range(7):
    d = (i-3)*.0085
    rings = []
    for j in range(33):
        a = j*tau/32
        axis = Vector((cos(a),0,sin(a)))
        depth = d+.003*sin(a*2+i*.42)
        rings.append([axis*(.045+.0015*cos(k*tau/5))+
                      Vector((0,-depth+.0015*sin(k*tau/5),0)) for k in range(5)])
    drum.add(rings,[ice if (j+i*2)%32<19 else "4fb9b4" for j in range(32)],caps=False)
transverse(drum)

# Offset double paddle handle. The drum can freewheel without the handle.
crank.turn(0,0,[(.071,.018,None),(.082,.018,iron),(.086,.013,alloy),(.089,.01,brass)],12)
for s in (-1,1):
    p = s*.056
    crank.bar((0,-.078,0),(s*.009,-.081,p*.54),.009,iron)
    crank.bar((s*.009,-.081,p*.54),(s*.005,-.089,p),.008,alloy)
    crank.turn(s*.005,p,[(.081,.009,None),(.09,.012,brass),(.097,.009,seal),
                        (.101,.014,"a35131"),(.12,.016,"c57c44"),
                        (.131,.014,"eaac61"),(.134,.01,brass),(.135,.006,seal)],14)
    for d in (.105,.121):
        crank.turn(s*.005,p,[(d,.016,None),(d+.003,.0165,navy)],14)
transverse(crank)

for batch in (frame,trim,drum,crank,signal,clutch):
    batch.finish()
triangles = sum(len(f.vertices)-2 for o in scene.objects for f in o.data.polygons)
print("REEL",len(scene.objects),"meshes",triangles,"triangles")
assert triangles<9000
bpy.ops.wm.save_as_mainfile(filepath=str(root/"workshop/Baitcaster.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/"art/baitcaster.glb"),export_format="GLB",
                          export_apply=True,export_yup=True,export_vertex_color="ACTIVE",
                          export_all_vertex_colors=True,export_animations=False)
