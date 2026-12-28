"""Night Tide | isolated Blender 4.3 build, metres, facing -Y in Blender.

blender --background --factory-startup --python-exit-code 1 --python workshop/build_gull_receiver.py
The editable source is under workshop/. Godot only imports the runtime GLB.
"""
from math import cos, sin, tau, pi
from pathlib import Path
import sys

import bpy
from mathutils import Vector

if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError("Use a new factory-startup background process")

root = Path(__file__).resolve().parents[1]
source = root / "workshop/GullReceiver.blend"
runtime = root / "art/gull_receiver.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.world = bpy.data.worlds.new("Blue hour")
scene.world.color = (.25, .36, .5)


sys.path.insert(0, str(root / "workshop"))
from marine_parts import (Batch, mint, amber, navy, seal, iron, alloy,
                          clay, oxide, cream, brass, teal, jade, ice)


shell = Batch("Housing")
shell.panel(0, 0, 1.28, 1.20, -.375, .118, .127, clay, .037, oxide)
shell.panel(0, 0, 1.175, 1.09, .11, .149, .095, cream, .008, brass)
shell.panel(0, 0, 1.134, 1.05, .146, .173, .084, navy, .013, iron)
shell.panel(0, .105, .967, .49, .171, .209, .128, seal, .015, iron)
shell.panel(0, .105, .892, .44, .206, .228, .144, iron, .01, navy)
# Overhanging weather shield with a dark lining and an enamel rolled edge.
shell.panel(0, .608, 1.37, .09, -.336, .505, .033, cream, .012, alloy)
shell.panel(0, .561, 1.255, .033, -.03, .448, .012, navy, .003)
shell.panel(0, .611, 1.175, .018, .501, .513, .007, brass, .002)
# The old rescue station's life ring hangs from a cleat above the hood.
# Each section follows the same torus, including four reflective bindings.
for i in range(32):
    binding = i % 8 in (3, 4)
    width = .085 if binding else .078
    rings = []
    for j in (i, i+1):
        a = j*tau/32
        center = Vector((.313*cos(a), .136, 1.58+.313*sin(a)))
        outward = Vector((cos(a), 0, sin(a)))
        rings.append([center + width*(cos(t*tau/10)*outward + Vector((0,sin(t*tau/10),0)))
                      for t in range(10)])
    shell.add(rings, [cream if binding else clay], caps=binding)
shell.panel(0, 1.935, .248, .136, -.32, -.209, .024, iron)
shell.bar((0,.236,1.87),(0,.04,1.87),.025,brass)
shell.bar((0,.04,1.87),(0,.04,1.985),.025,brass)
for side in (-1, 1):
    for i in range(4):
        shell.panel(.551*side,1.404+.102*i,.187,.049,-.305,-.244,.015,iron)
    shell.stud(.62*side,1.985,-.283,.036,alloy,6)
for sign in (-1, 1):
    # Guard rails clear both focusing barrels, with contrasting grips.
    x = sign*.637
    for z in (-.302, .314):
        shell.panel(x, z, .116, .116, .023, .159, .025, iron, .006)
        shell.bar((x, -.147, z), (x, -.305, z*.83), .031, alloy)
    shell.bar((x, -.305, -.252), (x, -.305, .261), .034, alloy)
    shell.bar((x, -.305, -.173), (x, -.305, .176), .039, seal, 12)
    for z in (-.173, .169):
        shell.bar((x, -.305, z), (x, -.305, z+.018), .043, brass)
    for z in (-.448, .446):
        shell.stud(sign*.489, z, .171, .026, alloy, 6)
        shell.bar((sign*.489-.01, -.181, z-.006), (sign*.489+.01, -.181, z+.006), .0034, navy, 4)
    # Hinges.
    for z in (-.43, .43):
        shell.bar((x, .038, z-.06), (x, .038, z+.06), .041, iron)
        shell.bar((x, .038, z-.018), (x, .038, z+.018), .044, brass)
    # Knee rail following the ledge, with high-visibility end bands.
    x = sign*.54
    shell.panel(x, -.745, .135, .196, -.125, .173, .027, oxide)
    shell.bar((x,-.155,-.745),(x,-.704,-.745),.041,iron,12)
    shell.bar((x,-.628,-.745),(x,-.699,-.745),.046,brass,12)
    shell.bar((x,-.695,-.745),(x*.88,-.76,-.745),.043,cream,12)
    shell.bar((x*.89,-.76,-.745),(x*.69,-.76,-.745),.042,cream,12)
    shell.bar((x*.82,-.76,-.745),(x*.76,-.76,-.745),.044,clay,12)
shell.bar((-.38,-.76,-.745),(.38,-.76,-.745),.044,iron,12)
shell.bar((-.253,-.76,-.745),(.253,-.76,-.745),.048,seal,12)

optics = Batch("TwinOptics")
for sign in (-1, 1):
    x, z = sign*.205, .09
    optics.turn(x, z, [(.211,.185,None),(.247,.188,navy),(.269,.171,alloy),
                       (.286,.171,brass),(.294,.166,iron),(.377,.158,navy),
                       (.396,.173,iron),(.42,.173,cream),(.431,.162,alloy),
                       (.432,.141,navy),(.455,.154,seal),(.478,.157,navy),
                       (.485,.144,iron),(.486,.123,seal),(.454,.114,seal),
                       (.452,.106,brass),(.445,.099,teal)], 32)
    for i in range(20):
        a = i*tau/20.
        dx, dz = cos(a), sin(a)
        optics.bar((x+.166*dx,-.298,z+.166*dz),(x+.157*dx,-.374,z+.157*dz),.008,iron,5)
    # Recessed curved glass with off-axis reflections and an inner aperture.
    optics.turn(x,z,[(.444,.10,None),(.455,.096,jade),(.464,.077,teal),
                     (.47,.06,navy),(.472,.043,seal)], 28)
    optics.stud(x-.044,z+.043,.466,.016,ice,12)
    optics.stud(x-.02,z+.061,.466,.006,cream,8)
    optics.bar((x+.042,-.465,z-.06),(x+.064,-.465,z-.029),.004,ice,5)
    for i in range(6):
        a = pi*i/3.
        optics.stud(x+.151*cos(a),z+.151*sin(a),.426,.008,navy,6)

# Raised crest on the rain hood and a bank of drainage slots.
for i in (-1, 1):
    shell.bar((0,-.185,.405),(.094*i,-.185,.45),.012,cream,6)
    shell.bar((.094*i,-.185,.45),(.147*i,-.185,.441),.009,cream,6)
    for j in range(3):
        shell.panel(i*.335,-.322-j*.046,.182,.024,.172,.181,.01,seal,.002)
    shell.panel(i*.335,-.228,.213,.085,.17,.193,.019,iron,.006)
    shell.panel(i*.335,-.228,.177,.057,.19,.202,.014,seal,.004)

wheel = Batch("FocusWheel", pivot=(0,-.24,-.314))
wheel.turn(0,-.314,[(.17,.144,None),(.197,.148,seal),(.216,.139,alloy),
                     (.226,.126,navy),(.286,.126,brass),(.299,.113,cream),
                     (.304,.089,iron),(.31,.074,navy)], 32)
for i in range(24):
    t = i*tau/24.
    x,z = .126*cos(t), -.314+.126*sin(t)
    wheel.bar((x,-.235,z),(x,-.281,z),.007,oxide,5)
wheel.bar((0,-.314,-.30),(0,-.314,-.218),.011,cream,6)
shell.bar((-.023,-.193,-.14),(0,-.193,-.158),.007,brass)
shell.bar((.023,-.193,-.14),(0,-.193,-.158),.007,brass)

for sign, mat, name in [(-1,mint,"Reference"),(1,amber,"ReturnSignal")]:
    lamp = Batch(name, mat)
    lamp.panel(sign*.335,-.228,.147,.029,.198,.211,.009,ice,.003)
    for i in range(10):
        t = pi*.10+i*pi*.8/9
        x,z = sign*.205+.083*cos(t), .09-.083*sin(t)
        lamp.stud(x,z,.457,.005,ice,6)
    lamp.finish()
shell.finish()
optics.finish()
wheel.finish()

for obj in scene.objects:
    obj.select_set(True)
triangles = sum(len(face.vertices)-2 for obj in scene.objects for face in obj.data.polygons)
print("GULL geometry", len(scene.objects), "meshes,", triangles, "triangles")
assert triangles < 13000

cam = bpy.data.cameras.new("Inspection")
view = bpy.data.objects.new("Inspection",cam)
scene.collection.objects.link(view)
scene.camera = view
view.location = (1.08,-3.9,.49)
view.rotation_euler = (-view.location).to_track_quat("-Z","Y").to_euler()
cam.lens = 65
for i, point in enumerate([(-2,-3,3),(2,-1,1)]):
    light = bpy.data.lights.new("Studio", "AREA")
    light.energy = (260.,80.)[i]
    light.size = 3.
    ob = bpy.data.objects.new("Studio", light)
    scene.collection.objects.link(ob)
    ob.location = point
    ob.rotation_euler = (-ob.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)
bpy.ops.export_scene.gltf(filepath=str(runtime), export_format="GLB",
                          export_apply=True, export_yup=True, use_selection=True,
                          export_vertex_color="ACTIVE", export_all_vertex_colors=True,
                          export_cameras=False, export_lights=False, export_animations=False)
