extends RefCounted
# Simulation state belongs to an address, never to a rented character rig.
var graph=AStar3D.new()
var crossings={}
var stores={}
var population=[]
var events=[]
var replans=0
var completed=0
var distant_steps=0
var cursor=0

class Mind:
	var hp=100
	var home:int
	var prev:int
	var next:int
	var target=-1
	var plan=PackedInt64Array()
	var task="walk"
	var pos:Vector3
	var hunger:float
	var social:float
	var energy:float
	var updated=0.
	var active=false
	var stop=0.
	var last_seen=0.
	var threat=Vector3.ZERO
	var favourite=-1
	var last_store=-1
	var memory=0.
	var wait=0.
	var steer=0.
	var check_at=0.
	var committed=false
	var trips=0
	var style:int
	var id:int

func link(a,b,road=false):
	graph.connect_points(a,b)
	if road:
		crossings[Vector2i(a,b)]=true
		crossings[Vector2i(b,a)]=true

func setup(routes,shops):
	for pair in routes:
		var j=graph.get_point_count()
		for p in pair:graph.add_point(graph.get_point_count(),p)
		link(j,j+1)
	for i in graph.get_point_count():
		for j in i:
			if j/2==i/2:continue
			var d=(graph.get_point_position(i)-graph.get_point_position(j)).abs()
			if d.length_squared()<20.:link(i,j)
			elif minf(d.x,d.z)<.15 and maxf(d.x,d.z)<=16.1:link(i,j,true)
	for shop in shops:
		var mid=shop.path[1].slide(Vector3.UP)
		var dist=36.
		var edge=-1
		for i in routes.size():
			var pair=routes[i]
			var delta=Geometry3D.get_closest_point_to_segment(mid,pair[0],pair[1]).distance_squared_to(mid)
			if delta<dist:
				dist=delta
				edge=i*2
		if edge<0:continue
		var m=graph.get_point_count()
		graph.add_point(m,mid)
		graph.add_point(m+1,shop.door.slide(Vector3.UP))
		link(edge,m)
		link(edge+1,m)
		link(m,m+1)
		stores[m+1]=shop
	for id in routes.size()*3:
		var r=Mind.new()
		r.id=id
		r.style=id%4
		r.home=id/3*2+id%2
		r.prev=r.home
		r.next=r.home^1
		r.pos=routes[id/3][0].lerp(routes[id/3][1],[.18,.52,.84][id%3])
		r.hunger=fposmod(id*.63,1.)
		r.social=fposmod(id*.21,1.)
		r.energy=.45+fposmod(id*.17,.55)
		population.append(r)

func remember(p,kind,now,radius):
	if events.size()>=16:events.pop_front()
	events.append({"at":p,"kind":kind,"time":now,"radius":radius})
	for r in population:
		if r.pos.distance_squared_to(p)>radius*radius:continue
		r.threat=p
		r.memory=now+(9. if kind=="crash" else 32.)
		r.stop=0.
		r.plan.clear()
		r.target=-1

func choose(r,hour,now):
	var origin=graph.get_point_position(r.prev)
	var home_score=(1.15 if hour<6. or hour>=21.+r.style*.5 else .12)+(1.-r.energy)*.48
	var best=-INF
	r.task="walk"
	r.target=-1
	if r.prev!=r.home:
		r.target=r.home
		best=home_score
		r.task="home"
	for id in stores:
		var shop=stores[id]
		if id==r.prev or hour<shop.opens or hour>=shop.closes:continue
		var score=r.hunger+(.37 if r.style==1 else .08)-origin.distance_to(graph.get_point_position(id))*.009
		if id==r.favourite:score+=.16
		if id==r.last_store:score-=.23
		if now<r.memory and graph.get_point_position(id).distance_to(r.threat)<13.:continue
		if score>best:
			best=score
			r.task="shop"
			r.target=id
	# Sample a bounded set of reachable street corners, favouring distance
	# from the last witnessed threat. No path search per candidate.
	for k in 8:
		var id=(r.id*31+k*53+r.trips*37)% (population.size()/3*2)
		if id==r.prev:continue
		var p=graph.get_point_position(id)
		var away=r.memory>now
		var score=(p.distance_to(r.threat)*.05+2. if away else .32+r.social*.52)-origin.distance_to(p)*(.037 if away else .003)
		if score>best:
			best=score
			r.task="shelter" if away else ("meet" if r.social>.5 else "walk")
			r.target=id
	r.trips+=1

func route(r,hour,now,blocked=false):
	var a=r.prev
	var b=r.next
	var cut=blocked and graph.are_points_connected(a,b)
	if cut:graph.disconnect_points(a,b)
	if blocked:
		replans+=1
		r.plan.clear()
	if r.target<0 or r.target==a:
		choose(r,hour,now)
	if r.plan.is_empty():
		r.plan=graph.get_id_path(a,r.target)
		if r.plan.size()<2:
			r.target=-1
			for id in graph.get_point_connections(a):
				if not stores.has(id):
					r.target=id
					r.plan=PackedInt64Array([a,id])
					break
	if cut:link(a,b)
	if r.plan.size()>1:
		r.next=r.plan[1]
		r.plan=r.plan.slice(1)
	else:
		r.next=a
		r.target=-1
	r.wait=0.
	r.committed=false
	r.check_at=0.

func arrive(r,hour,now):
	r.prev=r.next
	if r.prev==r.target:
		completed+=1
		if r.task=="home":
			r.energy=1.
			r.stop=now+5.+r.style
		elif r.task=="shop":
			var shop=stores[r.prev]
			if hour>=shop.opens and hour<shop.closes:
				r.last_store=r.prev
				if r.favourite<0:r.favourite=r.prev
				r.hunger=0.
				r.stop=now+4.+r.style
		elif r.task=="meet":
			r.stop=now+2.
		r.plan.clear()
		r.target=-1
	route(r,hour,now)

func needs(r,now):
	var dt=now-r.updated
	r.updated=now
	r.hunger=minf(1.,r.hunger+dt*.007)
	r.social=minf(1.,r.social+dt*(.014 if r.style==2 else .006))
	r.energy=maxf(0.,r.energy-dt*.003)
	return dt

func background(now,hour):
	while events and events[0].time+32.<now:events.pop_front()
	for n in 3:
		var r=population[cursor]
		cursor=(cursor+1)%population.size()
		if r.active or r.hp<=0:continue
		var dt=needs(r,now)
		if r.stop>now:continue
		var p=graph.get_point_position(r.next)
		r.pos=r.pos.move_toward(p,dt*(1.06+r.style*.11))
		if r.pos.is_equal_approx(p):arrive(r,hour,now)
		distant_steps+=1

static func conflict(p,goal,vehicle,velocity):
	var t=clampf((p-vehicle).dot(velocity)/maxf(.01,velocity.length_squared()),0.,2.8)
	var future=vehicle+velocity*t
	var hit=Geometry3D.get_closest_point_to_segment(future,p,goal)
	return hit.distance_squared_to(future)<11.56 or Geometry3D.get_closest_point_to_segment(vehicle,p,goal).distance_squared_to(vehicle)<11.56

func safe(p,goal,city,vans):
	for group in [vans,city.traffic.cars]:
		for c in group:
			if p.distance_squared_to(c.body.position)>1600.:continue
			if conflict(p,goal,c.body.position,c.dir*c.speed):return false
	var car=city.private_car
	return car==null or not conflict(p,goal,car.position,car.velocity)

func guide(w,r,dt,now,hour,city,vans):
	var p=w.visual.position
	r.pos=p
	if now-r.updated>.9:needs(r,now)
	if r.stop>now and w.fear<=0.:return Vector3.ZERO
	if r.memory>now and r.task!="shelter" and not w.in_road:
		r.task="shelter"
		if (graph.get_point_position(r.next)-p).dot(p-r.threat)<0.:r.next=r.prev
		r.plan.clear()
		r.target=-1
	var goal=graph.get_point_position(r.next)
	if w.stalled>1.1 or r.wait>5.:
		route(r,hour,now,true)
		w.stalled=0.
		# Retreat along the last traversable edge before taking the detour.
		if p.distance_squared_to(graph.get_point_position(r.prev))>.36:
			r.plan.insert(0,r.prev)
			r.next=r.prev
		goal=graph.get_point_position(r.next)
	if p.distance_squared_to(goal)<.19:
		arrive(r,hour,now)
		return Vector3.ZERO
	w.in_road=crossings.has(Vector2i(r.prev,r.next))
	if w.in_road and not r.committed:
		r.wait+=dt
		if now<r.check_at:return Vector3.ZERO
		r.check_at=now+.21
		if not safe(p,goal,city,vans):return Vector3.ZERO
		r.committed=true
	var dir=(goal-p).normalized()
	if not w.in_road and now>=r.check_at:
		r.check_at=now+(.14 if p.distance_squared_to(city.player.position)<400. else .37)
		r.steer=0.
		var forward=dir*1.35
		if w.body.test_move(w.body.global_transform,forward):
			var side=dir.cross(Vector3.UP)
			for k in [1.,-1.]:
				if not w.body.test_move(w.body.global_transform,side*k*.92+dir*.42):
					r.steer=k*1.6
					break
	if w.stalled>.28:r.steer=2.2*(-1. if r.id%2 else 1.)
	if not w.in_road and r.steer:dir=(dir+dir.cross(Vector3.UP)*r.steer).normalized()
	w.axis=dir
	w.sign_dir=1.
	w.lateral=dir.cross(Vector3.UP)
	return dir

