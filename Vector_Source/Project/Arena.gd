extends Node3D

const SPAWN = Vector3(0,18.82,195)
const ROUTE = [Vector3(0,21,154),Vector3(-5,24,100),Vector3(6,18,44),Vector3(2,30,-10),Vector3(-6,20,-65),Vector3(0,26,-119),Vector3(4,19,-178),Vector3(32,44,-150),Vector3(44,32,-77),Vector3(44,22,2),Vector3(44,36,74),Vector3(0,23,170)]
var rig=preload("res://RigAudio.gd").new()
var latched:=[false,false]
var assist:=true
var sens:=0.0018
var boosting:=false
var expired:=false
var help_time:=0.0
var hint:=""
var hall = preload("res://Hall.gd").new()
var player = preload("res://Pilot.cs").new()
var cam := Camera3D.new()
var state := 0
var race := false
var gate := 0
var elapsed := 0.0
var best := 0.0
var gas := 100.0
var debug := false
var held := [false,false]
var points := [Vector3.ZERO,Vector3.ZERO]
var lengths := [0.0,0.0]
var lines := []
var rings := []
var markers := []
var record_path := "user://records.cfg"
var cfg := ConfigFile.new()
var hud
var can_hit := false

func _ready():
	add_child(rig)
	add_child(hall)
	hall.build()
	add_child(player)
	var hit := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius=0.38
	capsule.height=1.8
	hit.shape=capsule
	player.add_child(hit)
	player.add_child(cam)
	player.Setup(cam)
	cam.position.y=0.62
	cam.near=0.045
	cam.fov=80
	cam.current=true
	cfg.load(record_path)
	best=cfg.get_value("race","best",0.0)
	for i in 2:
		var c = hall.CYAN if i==0 else hall.ORANGE
		var wire := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size=Vector3(0.033,0.033,1)
		wire.mesh=mesh
		wire.material_override=hall.paint(c,true)
		wire.visible=false
		add_child(wire)
		lines.append(wire)
		var dot := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius=0.18
		ball.height=0.36
		dot.mesh=ball
		dot.material_override=wire.material_override
		dot.visible=false
		add_child(dot)
		markers.append(dot)
		var grip := MeshInstance3D.new()
		var grip_box := BoxMesh.new()
		grip_box.size=Vector3(0.18,0.19,0.46)
		grip.mesh=grip_box
		grip.material_override=hall.paint("482e25")
		cam.add_child(grip)
		grip.position=Vector3((2*i-1)*0.52,-0.44,-0.58)
		grip.rotation.y=(2*i-1)*0.25
		var band := MeshInstance3D.new()
		var strip := BoxMesh.new()
		strip.size=Vector3(0.182,0.195,0.04)
		band.mesh=strip
		band.material_override=wire.material_override
		grip.add_child(band)
		for j in range(4):
			var rib := MeshInstance3D.new()
			var part := BoxMesh.new()
			part.size=Vector3(0.185,0.198,0.017)
			rib.mesh=part
			rib.material_override=hall.paint("90683e")
			grip.add_child(rib)
			rib.position.z=-0.07+j*0.05
		for j in 2:
			var emitter := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.top_radius=0.066 if j==0 else 0.043
			tube.bottom_radius=tube.top_radius
			tube.height=0.15 if j==0 else 0.035
			emitter.mesh=tube
			emitter.material_override=hall.paint("77645b") if j==0 else wire.material_override
			grip.add_child(emitter)
			emitter.rotation.x=PI/2
			emitter.position.z=-0.27-j*0.087
		band.position.z=-0.16
	for p in ROUTE:
		var ring := MeshInstance3D.new()
		var donut := TorusMesh.new()
		donut.inner_radius=6.5
		donut.outer_radius=6.94
		ring.mesh=donut
		add_child(ring)
		ring.position=p
		ring.rotation.x=PI/2
		rings.append(ring)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud=preload("res://Panel.gd").new()
	hud.game=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset(false)
	command(4)

func reset(timed: bool):
	race=timed
	gate=0
	elapsed=0
	gas=100
	player.Restart(SPAWN)
	update_rings()
	switch(1)

func switch(mode: int):
	state=mode
	boosting=false
	for i in 2: release(i)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if state==1 else Input.MOUSE_MODE_VISIBLE
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE if state==1 else Control.MOUSE_FILTER_STOP

func command(id: int):
	match id:
		1,2: reset(id==2)
		3:
			if state==2: switch(1)
			else: reset(race)
		4:
			switch(0)
			player.position=Vector3(16,55,155)
			player.rotation.y=0.15
			cam.rotation.x=-0.34
			for i in rings.size():
				rings[i].visible=false
				rings[i].material_override=hall.paint(hall.CYAN,true)
		5:
			rig.stop_all()
			await get_tree().create_timer(0.17).timeout
			get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state==1: switch(2)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				if state==1: switch(2)
				elif state==2: switch(1)
				elif state==3: command(4)
			KEY_R:
				if state!=0: reset(race)
			KEY_1,KEY_2:
				if state==0: command(1 if e.physical_keycode==KEY_1 else 2)
			KEY_ENTER:
				if state==0: command(1)
				elif state!=1: command(3)
			KEY_F3: debug=not debug
			KEY_F:
				assist=not assist
				player.SetAssist(assist)
				notice("Помощь при наведении  •  "+("вкл." if assist else "выкл."))
			KEY_M:
				rig.muted=not rig.muted
				notice("Звук  •  "+("выкл." if rig.muted else "вкл."))
			KEY_EQUAL,KEY_MINUS,KEY_KP_ADD,KEY_KP_SUBTRACT:
				sens=clamp(sens+(0.00015 if e.physical_keycode in [KEY_EQUAL,KEY_KP_ADD] else -0.00015),0.00045,0.0045)
				notice("Чувствительность  •  %d%%" % round(100*sens/0.0018))
	if state!=1: return
	if e is InputEventMouseMotion:
		player.rotate_y(-e.relative.x*sens)
		cam.rotation.x=clamp(cam.rotation.x-e.relative.y*sens,-1.50,1.50)
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var i := 0 if e.button_index==MOUSE_BUTTON_LEFT else 1
		if e.pressed: attach(i)
		else: release(i)

func notice(text):
	hint=text
	help_time=1.5

func attach(i):
	if player.Aim(i):
		held[i]=true
		latched[i]=false
		rig.effect("fire")
		points[i]=player.Anchor(i)
		markers[i].position=cam.global_position
		markers[i].visible=true
	else:notice("Нет опоры  •  наведи на крышу или стену")

func release(i):
	if held[i] and state==1 and latched[i]:rig.effect("off")
	latched[i]=false
	player.Release(i)
	held[i]=false
	lengths[i]=0.0
	lines[i].visible=false
	markers[i].visible=false

func update_rings():
	for i in rings.size():
		rings[i].visible=race and (i==gate or i==gate+1)
		rings[i].material_override=hall.paint(hall.ORANGE if i==gate else hall.CYAN,true)

func down(key):
	return float(Input.is_physical_key_pressed(key))

func _physics_process(dt):
	if state!=1: return
	elapsed+=dt
	can_hit=player.Aim(-1)
	var old: Vector3=player.position
	var stick := Vector2(down(KEY_D)-down(KEY_A),down(KEY_W)-down(KEY_S))
	player.Fly(dt,stick,Input.is_physical_key_pressed(KEY_SPACE))
	boosting=player.GasOn()
	if player.position.y<-1.75 or abs(player.position.x)>209 or abs(player.position.z)>265:
		rig.effect("splash")
		for i in 2:release(i)
		if race and gate>0:
			var prev:Vector3=ROUTE[gate-1]
			player.Restart(prev)
			player.rotation.y=PI if gate>=7 else 0.0
			elapsed+=3.0
			notice("Возврат к кольцу   +3 с")
		else:
			player.Restart(SPAWN)
			notice("Возврат на террасу")
		return
	gas=player.Fuel()
	for i in 2:
		if held[i] and player.Latched(i) and not latched[i]:
			latched[i]=true
			rig.effect("lock")
		lengths[i]=player.RopeLength(i)
	if race: check_gate(old,player.position)

func check_gate(old: Vector3, now: Vector3):
	if not player.Crossed(old,now,ROUTE[gate]):return
	rig.effect("gate")
	gate+=1
	update_rings()
	if gate==ROUTE.size():
		if best<=0 or elapsed<best:
			best=elapsed
			cfg.set_value("race","best",best)
			cfg.save(record_path)
		switch(3)

func _process(_dt):
	if not rig.stopped:rig.sound(player.velocity.length() if state==1 else 0.0,boosting,_dt)
	help_time=max(0,help_time-_dt)
	if state!=1: return
	for i in 2:
		if not held[i]:continue
		var tip := cam.to_global(Vector3((2*i-1)*0.43,-0.44,-0.94))
		var wire: MeshInstance3D=lines[i]
		var end: Vector3=tip.lerp(points[i],player.Progress(i))
		markers[i].position=end
		var diff: Vector3=end-tip
		if diff.length()<0.01: continue
		wire.visible=true
		wire.global_position=tip+diff*0.5
		wire.look_at(end,Vector3.RIGHT if abs(diff.normalized().y)>0.99 else Vector3.UP)
		wire.scale=Vector3(1,1,diff.length())

func get_status():
	var target := Vector2.ZERO
	var distance := 0.0
	if race and gate<ROUTE.size():
		var point: Vector3=ROUTE[gate]
		distance=player.position.distance_to(point)
		if cam.is_position_behind(point):
			target=Vector2(-1000 if cam.to_local(point).x<0 else 3000,360)
		else:target=cam.unproject_position(point)
	var aim_marker:=Vector2(-1,-1)
	if can_hit and player.Assisted() and not cam.is_position_behind(player.Sight()):
		aim_marker=cam.unproject_position(player.Sight())
	return {"marker":aim_marker,"hint":hint if help_time>0 else "","latched":latched,"state":state,"race":race,"gate":gate,"count":ROUTE.size(),"time":elapsed,"best":best,"gas":gas,"speed":player.velocity.length(),"aim":can_hit,"held":held,"target":target,"distance":distance,"debug":debug,"pos":player.position,"lens":lengths}

