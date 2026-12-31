import bpy, sys, math
bpy.ops.wm.read_factory_settings(use_empty=True)
# Closed, faceted surface of revolution. Dimensions in metres.
profile = [(0.26,0),(.34,.06),(.34,.14),(.28,.18),(.18,.65),(.24,.69),(.24,.75),(.15,.77),(.15,1.02),(.25,1.04),(.02,1.20)]
n=16
verts=[(r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n),z) for r,z in profile for i in range(n)]
faces=[tuple(reversed(range(n)))]
for j in range(len(profile)-1):
    for i in range(n):
        a,b=j*n+i,j*n+(i+1)%n
        faces.append((a,b,b+n,a+n))
faces.append(tuple(range(len(verts)-n,len(verts))))
mesh=bpy.data.meshes.new('SignalMesh')
mesh.from_pydata(verts,[],faces)
mesh.update()
obj=bpy.data.objects.new('Beacon',mesh)
bpy.context.collection.objects.link(obj)
assert len(mesh.polygons)==162
assert 'FINISHED' in bpy.ops.export_scene.fbx(filepath=sys.argv[-1],object_types={'MESH'},bake_anim=False,add_leaf_bones=False)
print('BEACON_EXPORTED',len(verts))
