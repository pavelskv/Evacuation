import bpy,bmesh,os,math
from mathutils import Vector,Matrix
arm=bpy.data.objects['caucasian_male_1']
obj=bpy.data.objects['caucasian_male_1:Body']
def point(name):
 return arm.matrix_world@arm.data.bones[name+'.R'].head_local
origin=point('hand')
y=(point('f_middle.01')-origin).normalized()
z=(point('f_index.01')-point('f_pinky.01')).normalized()
x=y.cross(z).normalized()
z=x.cross(y)
rot=Matrix([x,y,z])
def space(v): return (rot@(v-origin))*.096
mesh=obj.data.copy()
groups=[g.name for g in obj.vertex_groups]
def bent(p,group):
 if group.startswith('thumb.'):
  pivot=space(point('thumb.01'))
  p=pivot+Matrix.Rotation(-.48,3,'X')@(p-pivot)
  return p
 if not group.startswith('f_'):return p
 name,num,side=group.split('.')
 for i in reversed(range(1,int(num)+1)):
  pivot=space(point(name+'.0'+str(i)))
  p=pivot+Matrix.Rotation([0,0.92,1.24,0.68][i],3,'Z')@(p-pivot)
 return p
for v in mesh.vertices:
 pos=obj.matrix_world@v.co
 p=space(pos)
 if pos.x<3: v.co=Vector((0,-1,0));continue
 weights=[(g.weight,groups[g.group]) for g in v.groups if g.weight>0]
 if weights:
  p=sum((w*bent(p,g) for w,g in weights),Vector())/sum(w for w,g in weights)
 if p.y<0:
  p.x-=p.y*0.82
  p.z+=p.y*0.55
 v.co=p-Vector((-0.024,0.092,0))
bm=bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y<-.32],context='VERTS')
bm.to_mesh(mesh)
bm.free()
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT')
hand=bpy.data.objects.new('Grip',mesh)
bpy.context.collection.objects.link(hand)
hand.select_set(True)
bpy.context.view_layer.objects.active=hand
mesh.materials.clear()
m=bpy.data.materials.new('Skin')
m.use_nodes=True
node=m.node_tree.nodes.new("ShaderNodeTexImage")
node.image=bpy.data.images.load(os.path.abspath('.godot/new_diff.png'))
shader=m.node_tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.74
m.node_tree.links.new(node.outputs[0],shader.inputs['Base Color'])
mesh.materials.append(m)
for f in mesh.polygons:f.material_index=0;f.use_smooth=True
bpy.ops.export_scene.gltf(filepath=os.path.abspath('scenes/FireTraining/grip.glb'),use_selection=True,export_format='GLB',export_animations=False)
