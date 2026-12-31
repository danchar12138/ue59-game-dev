import unreal as u
import os
folder='/Game/Probe'
path=folder+'/Beacon'
level=folder+'/Bay'
levels=u.get_editor_subsystem(u.LevelEditorSubsystem)
actors=u.get_editor_subsystem(u.EditorActorSubsystem)
lib=u.EditorAssetLibrary
if not lib.does_asset_exist(path):
    t=u.AssetImportTask()
    for key,v in dict(filename=os.environ['UE59_FBX'],destination_path=folder,automated=True,save=True).items():
        t.set_editor_property(key,v)
    u.AssetToolsHelpers.get_asset_tools().import_asset_tasks([t])
    u.log(str(t.get_editor_property('imported_object_paths')))
mesh=u.load_asset(path)
assert isinstance(mesh,u.StaticMesh), mesh
box=mesh.get_bounding_box()
size=box.max-box.min
assert abs(size.z-120)<1 and abs(size.x-68)<1, size
if not lib.does_asset_exist(level):
    assert levels.new_level(level)
else:
    assert levels.load_level(level)
def place(name,cls,xyz,angle=0):
    found=[a for a in actors.get_all_level_actors() if a.get_actor_label()==name]
    assert len(found)<=1
    if found: return found[0]
    a=actors.spawn_actor_from_class(cls,u.Vector(*xyz),u.Rotator(0,angle,0))
    assert a, name
    a.set_actor_label(name)
    return a
beacon=place('SignalAsset',u.StaticMeshActor,(0,0,0))
if not beacon.static_mesh_component.static_mesh:
    beacon.static_mesh_component.set_static_mesh(mesh)
place('SignalKey',u.PointLight,(-160,90,160))
place('SignalStart',u.PlayerStart,(-215,0,100))
assert levels.save_current_level()
assert levels.load_level(level)
items=[a for a in actors.get_all_level_actors() if a.get_actor_label()=='SignalAsset']
assert len(items)==1 and items[0].static_mesh_component.static_mesh==mesh
u.log('SIGNAL_OK '+str(size))
