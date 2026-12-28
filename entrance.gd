extends AnimatableBody3D
# Move the original batched panels with their physical hinge.
var pieces=[]
var angle=0.
var opened=false
var side=1.
var sweep
var center
func setup(base,out):
	center=base-out*.49
	side=signf(base.x)
	position=center+Vector3.BACK*.86
	sync_to_physics=false
	collision_mask=0
	var shape=CollisionShape3D.new()
	shape.position=Vector3(0,1.5,-.86)
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.16,3.,1.72)
	add_child(shape)
	sweep=PhysicsShapeQueryParameters3D.new()
	sweep.shape=shape.shape
	sweep.collision_mask=2|4|8|64
	process_mode=Node.PROCESS_MODE_PAUSABLE
	set_physics_process(false)

func swing():
	opened=not opened
	set_physics_process(true)

func _physics_process(dt):
	var target=-side*1.38 if opened else 0.
	var next=move_toward(angle,target,dt*2.7)
	var rot=Basis(Vector3.UP,next)
	sweep.transform=Transform3D(rot,position+rot*Vector3(0,1.5,-.86))
	if get_world_3d().direct_space_state.intersect_shape(sweep,1):
		set_physics_process(false)
		return
	angle=next
	basis=rot
	for piece in pieces:
		var rest=piece[2]
		piece[0].set_instance_transform(piece[1],Transform3D(rot*rest.basis,position+rot*(rest.origin-position)))
	if angle==target:set_physics_process(false)
