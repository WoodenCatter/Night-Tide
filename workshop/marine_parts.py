"""Shared vertex-painted fittings for Night Tide's Blender generators."""
from math import cos, sin, tau, pi

import bpy
from mathutils import Vector


def linear(rgb):
    def channel(v):
        return v/12.92 if v < .04045 else ((v+.055)/1.055)**2.4
    return tuple(channel(int(rgb[i:i+2], 16)/255.) for i in (0, 2, 4)) + (1.,)


def material(name, glow=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .42
    if glow:
        shader.inputs["Base Color"].default_value = linear(glow)
        shader.inputs["Emission Color"].default_value = linear(glow)
        shader.inputs["Emission Strength"].default_value = 1.45
    else:
        colors = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        colors.layer_name = "Paint"
        colors.location = (-470, 265)
        mat.node_tree.links.new(colors.outputs["Color"], shader.inputs["Base Color"])
        shader.inputs["Metallic"].default_value = .16
    return mat


paint = material("Marine enamel")
mint = material("Channel A", "60e6d2")
amber = material("Channel B", "ff9a3e")
navy, seal, iron, alloy = "182c40", "0b1929", "416278", "8eacb3"
clay, oxide, cream, brass = "dc5a34", "90382b", "ffe8b8", "e9a44c"
teal, jade, ice = "175063", "268a90", "89e1cd"


class Batch:
    """Faceted profiles with shared bevel rings. No textures or image dependencies."""
    def __init__(self, name, mat=paint, pivot=(0, 0, 0)):
        self.name, self.mat, self.pivot = name, mat, Vector(pivot)
        self.vertices, self.faces, self.colors = [], [], []

    def add(self, rings, swatches, caps=True):
        n = len(rings[0])
        start = len(self.vertices)
        for ring in rings:
            assert len(ring) == n
            self.vertices.extend(Vector(v)-self.pivot for v in ring)
        for j in range(len(rings)-1):
            base = start + j*n
            for i in range(n):
                a, b = base+i, base+(i+1)%n
                self.faces.append((a, b, b+n, a+n))
                self.colors.append(swatches[j])
        if caps:
            self.faces.append(tuple(reversed(range(start, start+n))))
            end = len(self.vertices)
            self.faces.append(tuple(range(end-n, end)))
            self.colors.extend((swatches[0], swatches[-1]))

    def panel(self, x, z, w, h, back, front, radius, color, lip=.006, trim=None):
        # Sections run from the wall toward the player. Chamfer the face too.
        def ring(y, inset):
            points = []
            for i in range(4):
                a = i*pi/2
                cx = x + (1 if i in (0, 3) else -1)*(w/2-radius)
                cz = z + (1 if i<2 else -1)*(h/2-radius)
                for j in range(4):
                    t = a + j*pi/6
                    points.append((cx+(radius-inset)*cos(t), -y, cz+(radius-inset)*sin(t)))
            return points
        assert 0 < lip < min(radius, front-back) and radius < min(w, h)*.5
        self.add([ring(back, 0), ring(front-lip, 0), ring(front, lip)],
                 [trim or color, color])

    def turn(self, x, z, profile, sides=24, angle=0.):
        rings = [[(x+r*cos(angle+i*tau/sides), -d, z+r*sin(angle+i*tau/sides))
                  for i in range(sides)] for d, r, _ in profile]
        self.add(rings, [tone for _, _, tone in profile[1:]])

    def stud(self, x, z, depth, radius, color, n=8):
        self.turn(x, z, [(depth, radius, None), (depth+.006, radius, color),
                         (depth+.01, radius*.78, color)], n, pi/n)

    def bar(self, a, b, r, tone, n=8):
        first, last = Vector(a), Vector(b)
        axis = (last-first).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        radial = [r*(u*cos(i*tau/n)+v*sin(i*tau/n)) for i in range(n)]
        self.add([[p+j for j in radial] for p in (first, last)], [tone])

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        assert not mesh.validate(), self.name
        assert all(p.area > .00000001 for p in mesh.polygons), self.name
        mesh.materials.append(self.mat)
        if self.mat == paint:
            attr = mesh.color_attributes.new(name="Paint", type="BYTE_COLOR", domain="CORNER")
            for p, color in zip(mesh.polygons, self.colors, strict=True):
                rgba = linear(color)
                for loop in p.loop_indices:
                    attr.data[loop].color = rgba
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.location = self.pivot
        return obj
