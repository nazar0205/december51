extends Node
# Render the above-ground part of the world into a small mirrored camera.
# The road is never in the reflection mask, so there is no framebuffer feedback.
const LAYER=1<<17
const PLANE=.009
const INTERVAL=1./12.
var buffer:SubViewport
var mirror:Camera3D
var world
var road:ShaderMaterial
var timer=0.
var active=false
var frames=0

static func reflected(t:Transform3D)->Transform3D:
	var b=t.basis
	# Keep right handedness by reversing the reflected up vector.
	return Transform3D(Basis(b.x.bounce(Vector3.UP),-b.y.bounce(Vector3.UP),b.z.bounce(Vector3.UP)),
		Vector3(t.origin.x,2.*PLANE-t.origin.y,t.origin.z))

func setup(scene):
	world=scene
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_priority=80
	road=scene.street.surface("66788c")
	for owner_node in [scene.driving.car,scene.player.model]:
		for part in owner_node.find_children("*","MeshInstance3D",true,false):
			if part.layers==1:part.layers|=LAYER
	for item in scene.street.garage.fleet+scene.street.garage.district:
		if item.node.layers==1:item.node.layers|=LAYER
		item.glass.layers|=LAYER

func configure(level:int):
	var enabled=level==3 and DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="mobile"
	set_process(enabled)
	if not enabled:
		stop()
		if buffer:
			road.set_shader_parameter("mirror_view",null)
			buffer.queue_free()
			buffer=null
			mirror=null
		return
	if buffer:return
	buffer=SubViewport.new()
	buffer.name="WetPavement"
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	buffer.gui_disable_input=true
	buffer.mesh_lod_threshold=5.
	buffer.positional_shadow_atlas_size=0
	add_child(buffer)
	RenderingServer.viewport_set_disable_2d(buffer.get_viewport_rid(),true)
	mirror=Camera3D.new()
	mirror.cull_mask=LAYER|(1<<18)
	buffer.add_child(mirror)
	mirror.current=true
	road.set_shader_parameter("mirror_view",buffer.get_texture())

func stop():
	if active:
		road.set_shader_parameter("planar",false)
		active=false
		timer=0.
		if buffer:buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _process(dt):
	if not buffer:return
	var camera=get_viewport().get_camera_3d()
	if world.life.inside or not camera or camera.global_position.y<=.08:
		stop()
		return
	timer-=dt
	if timer>.00001:return
	timer=INTERVAL
	# If all four corner rays point above the pavement no visible road
	# fragment can sample the mirror. Resume immediately when needed.
	var rect=get_viewport().get_visible_rect()
	var road_visible:=false
	for point in [rect.position,rect.position+Vector2(rect.size.x,0.),rect.end,rect.position+Vector2(0.,rect.size.y)]:
		if camera.project_ray_normal(point).y<0.:
			road_visible=true
			break
	if not road_visible:
		stop()
		return
	var size=get_viewport().get_visible_rect().size
	var target=Vector2i(320,clampi(roundi(320.*size.y/maxf(1.,size.x)),96,320))
	if target!=buffer.size:buffer.size=target
	mirror.global_transform=reflected(camera.get_camera_transform())
	mirror.keep_aspect=camera.keep_aspect
	mirror.set_perspective(minf(116.,camera.fov+5.),.08,58.)
	var view_projection=mirror.get_camera_projection()*Projection(mirror.global_transform.affine_inverse())
	road.set_shader_parameter("reflected_vp",view_projection)
	if not active:road.set_shader_parameter("planar",true)
	buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
	active=true
	frames+=1
