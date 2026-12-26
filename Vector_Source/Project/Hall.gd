extends Node3D
const CYAN = "50ead3"
const ORANGE = "ffad42"
const STONE = "c7b79e"
const TILE = ["b84932","cb613a","ad422e","924333","53717a"]
const WALL = ["efcfa1","e2a374","faf0d7","d6b898","e4bd83","eab49b","eed8b9"]
var mats := {}
var groups := {}
var rng := RandomNumberGenerator.new()
var cube := BoxMesh.new()
var water: MeshInstance3D

func paint(hex: String, lit := false) -> StandardMaterial3D:
	var k = hex + str(lit)
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.83
		if lit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[k] = m
	return mats[k]

func collider(t: Transform3D, size: Vector3):
	var body := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=size
	s.shape=box
	body.add_child(s)
	add_child(body)
	body.transform=t

func block(p: Vector3, size: Vector3, tint: String, solid := false, rotation_z := 0.0):
	var basis := Basis(Vector3.BACK,rotation_z)
	if solid: collider(Transform3D(basis,p),size)
	if not groups.has(tint): groups[tint]=[]
	groups[tint].append(Transform3D(basis*Basis.from_scale(size),p))

func batch():
	for tint in groups:
		var mesh := MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=cube
		mesh.instance_count=groups[tint].size()
		for i in mesh.instance_count:mesh.set_instance_transform(i,groups[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh=mesh
		node.material_override=paint(tint)
		if mesh.instance_count>400:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	groups.clear()

func cone(pos: Vector3, radius: float, h: float, color: String, top:=0.0, sides:=8, solid:=false):
	var n := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments=sides
	mesh.top_radius=top
	mesh.bottom_radius=radius
	mesh.height=h
	n.mesh=mesh
	n.material_override=paint(color)
	n.position=pos
	add_child(n)
	if solid:n.create_trimesh_collision()
	return n

func house(x:float,z:float,h:float,w:float,d:float):
	var facade: String=WALL[rng.randi_range(0,WALL.size()-1)]
	var roof: String=TILE[rng.randi_range(0,TILE.size()-1)]
	block(Vector3(x,h/2,z),Vector3(w,h,d),facade,true)
	block(Vector3(x,1.1,z),Vector3(w+0.2,2.2,d+0.2),"957c68")
	block(Vector3(x,h-0.5,z),Vector3(w+0.45,0.7,d+0.45),"f6e1ba")
	var slope=0.37
	for s in [-1,1]:
		block(Vector3(x+s*w/4,h+tan(slope)*w/4,z),Vector3((w*0.5+0.9)/cos(slope),0.62,d+1.1),roof,true,-s*slope)
		for j in 6:
			var ww=w*(1-(j+0.5)/6.0)
			block(Vector3(x,h+(j+0.5)/6.0*tan(slope)*w/2,z+s*(d/2-0.15)),Vector3(ww,tan(slope)*w/12+0.08,0.28),facade)
		for level in range(4,int(h)-1,4):
			for ix in range(2,int(w)-1,4):
				var u=Vector3(x-w/2+ix,level,z+s*(d/2+0.06))
				block(u,Vector3(1.42,2.25,0.12),"355060")
				block(u+Vector3(0,-1.18,0),Vector3(1.85,0.22,0.55),"f6e1ba")
				if level%8==0:
					block(u+Vector3(0.95,0,0),Vector3(0.44,2.2,0.14),"547a72")
					block(u-Vector3(0.95,0,0),Vector3(0.44,2.2,0.14),"547a72")
			for iz in range(2,int(d)-1,4):
				var u=Vector3(x+s*(w/2+0.08),level,z-d/2+iz)
				block(u,Vector3(0.16,2.25,1.35),"355060")
				block(u+Vector3(0,-1.18,0),Vector3(0.52,0.22,1.76),"f6e1ba")
		block(Vector3(x,1.65,z+s*(d/2+0.09)),Vector3(2.1,3.3,0.17),"634439")
	var chimney=Vector3(x+w*0.25,h+2.3,z+2.5)
	block(chimney,Vector3(1.4,4.8,1.5),"99563d",true)
	block(chimney+Vector3.UP*2.4,Vector3(1.72,0.38,1.8),"783e31")

func tower(x:float,z:float,h:float):
	block(Vector3(x,h/2,z),Vector3(10,h,10),"e6b779",true)
	for y in [3,h-15,h-12,h-1]:
		block(Vector3(x,y,z),Vector3(11.3,0.9,11.3),"fae2ba",true)
	for s in [-1,1]:
		for dx in [-2.7,0,2.7]:
			block(Vector3(x+dx,h-6,z+s*5.05),Vector3(1.7,6.8,0.2),"473b33")
			block(Vector3(x+s*5.05,h-6,z+dx),Vector3(0.2,6.8,1.7),"473b33")
		var pos=Vector3(x,h-21,z+5.12*s)
		var dial=cone(pos,3.8,0.24,"463c37",3.8,32)
		dial.rotation.x=PI/2
		var face=cone(pos+Vector3(0,0,s*0.17),3.38,0.15,"fff1c8",3.38,32)
		face.rotation.x=PI/2
		for j in 12:
			var a=j*PI/6
			block(pos+Vector3(sin(a)*2.88,cos(a)*2.88,s*0.28),Vector3(0.22,0.55,0.09),"735137",false,-a)
		block(pos+Vector3(0.75,0.75,s*0.38),Vector3(0.19,2.45,0.13),"463c37",false,-PI/4)
		block(pos+Vector3(-0.64,0.37,s*0.38),Vector3(0.26,1.77,0.13),"463c37",false,PI/3)
	cone(Vector3(x,h+6,z),8.8,13,"3e7577",1.2,4,true).rotation.y=PI/4
	cone(Vector3(x,h+14,z),0.9,5,"d4903d",0,8,true)

func build():
	rng.seed=81
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var sm:=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("368ada")
	sm.sky_horizon_color=Color("f3debb")
	sm.sky_curve=0.29
	sm.ground_horizon_color=Color("f4dbae")
	sm.ground_bottom_color=Color("8cbcc9")
	sky.sky_material=sm
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c5dbff")
	env.ambient_light_energy=0.49
	env.fog_enabled=true
	env.fog_density=0.0019
	env.fog_light_energy=0.74
	env.fog_sun_scatter=0.0
	env.fog_light_color=Color("a5c2ce")
	env.fog_sky_affect=0.08
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-41,-38,0)
	sun.light_color=Color("ffecd2")
	sun.light_energy=0.60
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=165
	add_child(sun)
	water=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2800,2800)
	water.mesh=plane
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
uniform float clock;
void fragment(){
	vec2 p=UV*2800.0;
	float a=sin(p.x*0.9+sin(p.y*3.0)+clock*1.6)+sin(p.y*4.8+sin(p.x*0.6)+clock*1.4)+sin(p.y*1.9-p.x*0.4-clock);
	ALBEDO=mix(vec3(0.025,0.28,0.37),vec3(0.13,0.64,0.64),0.45+0.15*a)+vec3(smoothstep(2.56,2.94,a)*0.45);
	ROUGHNESS=0.4;
}"""
	var material=ShaderMaterial.new()
	material.shader=shader
	water.material_override=material
	water.position.y=-1.15
	add_child(water)
	for side in [-1,1]:
		block(Vector3(side*87,-3,0),Vector3(150,6,436),STONE,true)
		block(Vector3(side*12.6,0.25,0),Vector3(1.2,0.55,436),"f6e1ba",true)
		for i in range(-6,7):
			var z=i*32
			if (i==3 and side==-1) or (i==0 and side==1) or (i==-4 and side==-1):
				tower(28*side,z,64 if i==3 else 58)
			elif i%4!=0:
				house(29*side,z,rng.randi_range(18,36),18,21)
			for j in range(1,5):
				var x=(29+30*j)*side
				if (i+j*side)%7==0:continue
				house(x,z,rng.randi_range(12,39),rng.randi_range(16,23),rng.randi_range(16,25))
		for i in range(-12,13):
			var z=i*16+4
			block(Vector3(side*15,2,z),Vector3(0.57,4,0.57),"634439",true)
			cone(Vector3(side*15,6.5,z),1.92,9,"447455",0.6,7)
			cone(Vector3(side*15,10,z),1.31,6,"50835c")
	for z in [-168,-68,40,160]:
		block(Vector3(0,2,z),Vector3(26,3.9,9),STONE,true)
		for s in [-1,1]:
			block(Vector3(0,4.48,z+s*4.1),Vector3(26,1.2,0.7),"ffe2b9",true)
			for x in [-11,11]:
				block(Vector3(x,4,z+s*4.1),Vector3(1.45,3.6,1.45),"996c4f",true)
	for i in 21:
		var z=i*19-191
		var x=6*sin(i*8)
		block(Vector3(x,-0.75,z),Vector3(2.7,1.4,6.6),"80482c",true)
		block(Vector3(x,0,z),Vector3(2.2,0.23,6),"cd9254")
		block(Vector3(x,0.36,z+1),Vector3(2.45,0.49,2.6),"fff1c8" if i%2 else "cb613a")
	# Стартовая терраса смотрит вдоль канала.
	block(Vector3(0,8,198),Vector3(24,19,18),"cc9564",true)
	block(Vector3(0,17.6,198),Vector3(25,0.5,19),"ffe2b9",true)
	for i in range(48):
		var angle=TAU*i/48
		var r=rng.randf_range(420,660)
		var h=rng.randf_range(76,198)
		cone(Vector3(sin(angle)*r,0,cos(angle)*r),rng.randf_range(110,205),h,"63808b",3,6)
	batch()

func _process(_dt):
	water.material_override.set_shader_parameter("clock",Time.get_ticks_msec()/1000.0)

