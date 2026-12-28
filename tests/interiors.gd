extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func run():
	var s=preload("res://main.tscn").instantiate()
	root.add_child(s)
	s.resume()
	s.events.next_event=99999.
	var l=s.life
	var p=s.player
	var car=s.driving.car
	p.set_physics_process(false)
	for i in 5:await physics_frame
	var seen=[]
	for shop in s.street.venues:
		var side=signf(shop.at.x)
		p.position=shop.at-Vector3.RIGHT*side
		l.threshold()
		var ready=l.prepared
		var cmd="venue:"+str(s.street.venues.find(shop))
		check(ready and l.nearby()[0][0]==cmd,shop.kind+" ready")
		if shop.kind=="cafe":
			s.district_fx.search()
			l.use("entry")
			for i in 32:await physics_frame
			p.position=shop.at
			p.velocity=Vector3.RIGHT*side
			l.threshold()
		else:l.use(cmd)
		check(l.inside==3 and l.room==ready and l.wait==0 and l.curtain.color.a==0,shop.kind+" direct entry")
		if not l.inside:continue
		p.position=l.ORIGIN+Vector3(0,.01,.5)
		if shop.kind!="flat":
			var guest=l.room.guests[0].actor
			var start=guest.position
			for i in 10:await physics_frame
			check(guest.position!=start and l.room.merchant!=null,shop.kind+" active customers")
		if shop.kind not in seen:
			seen.append(shop.kind)
			l.wallet=200
			match shop.kind:
				"garage":
					car.position=shop.at+Vector3.BACK*16
					l.use("repair98")
					check(l.wallet==200,"distant car rejected")
					car.position=shop.at-Vector3.RIGHT*side*5
					car.dynamics.damage=.7
					l.use("repair98")
					check(l.wallet==100 and car.dynamics.damage==0.,"garage repairs car")
				"clothes":
					l.use("coat1")
					l.use("coat0")
					l.use("coat1")
					check(l.wallet==125 and l.coat==1,"owned clothes free")
					l.wallet=1
					l.use("coat2")
					check(l.wallet==1 and l.coat==1,"insufficient funds")
				"restaurant":
					s.fight.hp=20
					l.use("dinner")
					check(l.wallet==145 and s.fight.hp==75,"dinner restores health")
				"bar":
					l.use("drink98")
					check(l.wallet==180,"bar serves drinks")
				"flat":
					p.position=l.ORIGIN+Vector3(-3.,.01,2.)
					l.use("hat")
					check(not l.hat,"second apartment wardrobe")
		p.position=l.ORIGIN+Vector3(0,.03,3.21)
		p.velocity=Vector3.BACK
		l.threshold()
		check(l.inside==0 and p.position.distance_to(shop.at)<1.2,shop.kind+" correct exit")
	check(seen.size()==6,"six venue types")
	s.pause_game()
	s.city.hush()
	car.park()
	s.life.latch.stop()
	s.life.music.stop()
	for a in s.sound.get_children():
		if a is AudioStreamPlayer3D:a.stop()
	OS.delay_msec(350)
	s.queue_free()
	for i in 5:await process_frame
	print("INTERIORS FAILURES ",failures)
	quit(failures)
