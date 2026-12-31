"""Stone lantern for the koi canal. Run in an empty Blender background process."""
import bpy, sys, os
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
os.environ['CAST_ONLY']='Garden'
import cast as c
from math import sin,cos,tau
c.shapes={'Lamp':([],[],[])}
n='Lamp'
stone='414660'
brim='737294'
bronze='b77146'
c.body(n,[(0,24,24),(4,25,25),(8,20,20),(11,18,18),(14,13,13),(15,12,12)],stone,N=16,power=.54)
c.body(n,[(14,10,10),(19,9,9),(23,7,7),(48,6,6),(52,8,8),(55,12,12)],brim,N=12)
for h,r in [(17,11),(51,11),(55,19),(59,21),(88,17),(91,21)]:
 c.body(n,[(h-2,r-2,r-2),(h,r,r),(h+2,r-.8,r-.8)],bronze if h==51 else stone,N=16,power=.56,kind=1)
c.body(n,[(61,12,12),(84,12,12),(89,11,11)],'ffb743',N=16,power=.42,kind=3)
for i in [-1,1]:
 for j in [-1,1]:
  c.pad(n,(i*12,j*12,74),(3,3,28),stone)
 for z in [65,82]:
  c.pad(n,(i*12.2,0,z),(1.6,24,1.3),bronze,1)
  c.pad(n,(0,i*12.2,z),(24,1.6,1.3),bronze,1)
 for angle in range(4):
  a=tau*angle/4
  x,y=cos(a),sin(a)
  c.cord(n,[(12.6*x,12.6*y,68),(12.6*x-4*i*y,12.6*y+4*i*x,74),(12.6*x,12.6*y,80)],[.8,1,.8],bronze,1)
c.body(n,[(90,19,19),(93,28,28),(96,26,26),(99,18,18),(104,11,11),(109,7,7)],stone,N=24,power=.6)
c.body(n,[(92,28,28),(93,28.5,28.5),(94,28,28)],bronze,kind=1,N=24,power=.6)
for i in range(8):
 t=tau*i/8
 c.cord(n,[(r*cos(t),r*sin(t),z) for r,z in [(3,110),(13,103),(25,97),(30,99)]],[1,1.6,1.7,.1],brim)
c.body(n,[(106,6,6),(110,8,8),(114,6,6),(116,7,7),(120,6,6),(125,1,1)],bronze,kind=1)
vs,fs,cs=c.shapes[n]
assert all(len(f)==4 for f in fs)
mesh=bpy.data.meshes.new("Mizudoro")
mesh.from_pydata(vs,[],fs)
mesh.update()
attr=mesh.color_attributes.new(name="Dye",type="FLOAT_COLOR",domain="POINT")
attr.data.foreach_set("color",[v for row in cs for v in row])
mesh.color_attributes.active_color_index=0
ob=bpy.data.objects.new("CanalLamp",mesh)
bpy.context.scene.collection.objects.link(ob)
bpy.ops.wm.save_as_mainfile(filepath=str(Path(sys.argv[-1])/"CanalLamp.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(c.base/"canal_lamp.glb"),export_format="GLB",export_materials="NONE",export_vertex_color="ACTIVE",export_all_vertex_colors=True,export_yup=True,export_animations=False)
