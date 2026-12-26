extends Control
var driving=false
signal turn(delta)
var left=-1
var right=-1
var axis=Vector2.ZERO
var origin=Vector2.ZERO
var running=false
var factor=1.0
var clean=false

func reset():
	left=-1
	right=-1
	axis=Vector2.ZERO
	queue_redraw()

func _draw():
	if clean or driving: return
	var center=origin if left>=0 else Vector2(151,size.y-144)
	draw_circle(center,86*factor,Color(0,0,0,.2))
	draw_arc(center,86*factor,0,TAU,64,Color(1,1,1,.6),3,true)
	draw_circle(center+axis*61*factor,35*factor,Color(1,1,1,.5))

func _gui_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if not driving and e.position.x<size.x*.45 and left<0:
				left=e.index
				origin=e.position
			elif e.position.x>=size.x*.45 and right<0:
				right=e.index
		else:
			if left==e.index:
				left=-1
				axis=Vector2.ZERO
			if right==e.index: right=-1
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index==left:
			axis=((e.position-origin)/(75*factor)).limit_length()
			queue_redraw()
		elif e.index==right: turn.emit(e.relative)
	elif e is InputEventMouseMotion and e.button_mask and not OS.has_feature("mobile"):
		turn.emit(e.relative)
