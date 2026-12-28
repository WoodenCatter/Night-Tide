"""blender --background --factory-startup --python-exit-code 1 --python workshop/build_helm.py"""
from math import cos, sin, tau, pi, radians
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError("Use a new factory-startup background process")

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
sys.path.insert(0, str(root / "workshop"))
from marine_parts import (Batch, mint, amber, navy, seal, iron, alloy,
                          clay, oxide, cream, brass, teal, jade, ice)


def steering(merchant):
    wheel = Batch("Wheel")
    metal = brass if merchant else alloy
    leather = "994426" if merchant else navy
    # The coloured binding at 12 o'clock indicates straight ahead.
    for i in range(48):
        binding = i in (11, 12)
        ferrule = i % 12 in (2, 9) if merchant else i in (10, 13)
        r = .025 if binding or ferrule else .022
        tone = cream if binding and merchant else brass if binding else metal if ferrule else leather
        rings = []
        for j in (i, i+1):
            a = j*tau/48
            axis = Vector((cos(a), 0, sin(a)))
            rings.append([axis*(.21+r*cos(k*tau/8))+Vector((0,r*sin(k*tau/8),0))
                          for k in range(8)])
        wheel.add(rings, [tone], caps=binding or ferrule)
    for i in range(3):
        a = pi/6+i*tau/3
        u, v = Vector((cos(a),0,sin(a))), Vector((-sin(a),0,cos(a)))
        for side in (-1,1):
            wheel.bar(u*.051+v*.022, u*.208+v*.012, .011, metal)
        wheel.bar(u*.166,u*.205,.021,teal if merchant else iron)
    wheel.turn(0,0,[(-.176,.064,None),(-.118,.08,seal),(-.106,.068,iron),
                    (-.088,.046,metal),(-.026,.048,navy),(-.019,.071,seal),
                    (.015,.071,navy),(.024,.064,metal),(.025,.053,seal),
                    (.031,.048,jade if merchant else clay)], 30)
    for i in range(6):
        a = tau*i/6
        wheel.stud(.059*cos(a),.059*sin(a),.023,.005,iron,6)
    # Two crests stamped into the horn button.
    for z in (-.01,.006):
        for j in range(3):
            wheel.bar((j*.02-.03,-.032,z+(-1)**j*.005),
                      (j*.02-.01,-.032,z-(-1)**j*.005),.005,cream,6)
    obj = wheel.finish()
    obj.location = (-.21,.18,.98)
    obj.rotation_euler.x = -.55


def dashboard(merchant):
    base = Vector((.235,.525,1.014))
    tilt = -.98
    panel = Batch("Dashboard")
    trim = brass if merchant else alloy
    panel.panel(0,0,.482,.286,-.147,.025,.052,trim,.011,navy)
    panel.panel(0,0,.46,.264,.022,.034,.044,teal if merchant else navy,.005)
    for side in (-1,1):
        for end in (-1,1):
            panel.stud(side*.202,end*.101,.033,.008,trim,6)
    for x, name, color in [(-.109, "SpeedNeedle", amber), (.109, "HullNeedle", mint)]:
        panel.turn(x,0,[(.033,.105,None),(.055,.105,seal),(.065,.096,trim),
                        (.066,.089,cream),(.061,.083,iron),(.062,.08,seal)],32)
        for i in range(21):
            angle = radians(205-11.5*i)
            offset = Vector((x,-.063,0))
            axis = Vector((cos(angle),0,sin(angle)))
            major = i%5==0
            tone = "ff5733" if x>0 and i<=6 else ice if x>0 else cream
            panel.bar(offset+axis*(.057 if major else .067),offset+axis*.077,
                      .0048 if major else .0024,tone,5)
        if x < 0:
            for j in range(2):
                for sign in (-1,1):
                    panel.bar((x-.013+j*.015,-.064,-.036+sign*.012),
                              (x+j*.015,-.064,-.036),.004,brass)
        else:
            for dx,dz in [(.014,0),(0,.014)]:
                panel.bar((x-dx,-.064,-.036-dz),(x+dx,-.064,-.036+dz),.005,ice)
        needle = Batch(name, color)
        needle.bar((0,0,-.018),(0,0,.064),.006,cream)
        needle.turn(0,0,[(-.005,.012,None),(.009,.012,cream)],12)
        pin = needle.finish()
        pin.location = base+Matrix.Rotation(tilt,3,'X')@Vector((x,-.075,0))
        pin.rotation_euler.x = tilt
    obj = panel.finish()
    obj.location, obj.rotation_euler.x = base, tilt


def locker(merchant):
    # Hatch on the aft face of the existing procedural plinth.
    case = Batch("Locker")
    case.panel(.194,.52,.366,.415,-.248,-.214,.045,navy,.008,seal)
    case.panel(.194,.52,.339,.385,-.218,-.207,.036,jade if merchant else clay,.005)
    case.panel(.194,.639,.165,.058,-.209,-.198,.02,seal,.004)
    case.bar((.129,.192,.65),(.259,.192,.65),.012,brass if merchant else alloy)
    for side in (-1,1):
        case.panel(.194+side*.098,.329,.055,.042,-.213,-.193,.009,iron,.003)
        case.stud(.194+side*.098,.331,-.194,.007,alloy)
    for j in range(4):
        case.panel(-.205,.391+j*.056,.269,.032,-.239,-.217,.014,seal,.003)
        case.bar((-.327,.215,.407+j*.056),(-.083,.215,.407+j*.056),.009,teal if merchant else oxide)
    case.finish()


for merchant in (False, True):
    # Both assets have identical pivots and node names for the in-game rig.
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    name = "Merchant" if merchant else "Company"
    steering(merchant)
    dashboard(merchant)
    locker(merchant)
    for obj in scene.objects:
        obj.select_set(True)
    triangles = sum(len(face.vertices)-2 for obj in scene.objects for face in obj.data.polygons)
    print("HELM", name, len(scene.objects), "meshes,", triangles, "triangles")
    assert triangles < 8500
    bpy.ops.wm.save_as_mainfile(filepath=str(root/"workshop"/(name+"Helm.blend")), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(root/"art"/(name.lower()+"_helm.glb")),
                              export_format="GLB", export_apply=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=True,
                              export_cameras=False, export_lights=False, export_animations=False)
