extends Node3D
const Score = preload("res://scripts/score.gd")
const Pen = preload("res://scripts/ink.gd")
const BUILDING = preload("res://scripts/town.gdshader")
const WATER = preload("res://scripts/water.gdshader")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const INK = Color("122337")
const STONE = Color("41576b")
const WOOD = Color("672f28")
const BRICK = Color("bd4936")
const GOLD = Color("ffbc61")
const ROOFS = [Color("324e69"),Color("1b4456"),Color("315569"),Color("223654"),Color("3c5a6e")]
const TREES = [Color("165356"),Color("286367"),Color("204956"),Color("b24c39"),Color("dc8664"),Color("196461")]
const LAYOUT = [
	Vector2(-20,11),Vector2(-5.5,11.2),Vector2(-12.8,4.7),
	Vector2(20,11),Vector2(8,11.2),Vector2(14,4.7),
	Vector2(-22,-.7),Vector2(-8.3,-.7),Vector2(-15.7,-6.7),
	Vector2(18.3,-.7),Vector2(5.5,-.7),Vector2(11.2,-6.7),
	Vector2(-23,-13.1),Vector2(13.8,-13.1),Vector2(-6.0,-10.9)
]
const TREASURES = [Vector3(-16.1,.61,7.05),Vector3.ZERO,Vector3(.53,.61,2.1),Vector3(16.3,1.24,-5.6),Vector3(5.4,2.36,-13.5)]
const PLOTS = [
	Vector2(-20.6,4.74),Vector2(-6.8,4.85), Vector2(7.35,4.7),Vector2(21.6,4.85),
	Vector2(-22.5,-6.55),Vector2(-8.55,-6.55), Vector2(5.25,-6.48),Vector2(21.72,-6.68),
	Vector2(-14.6,-13.15),Vector2(21.75,-13.15)]
var halls=[]
var hall_meshes=[]
var terraces=[]
var lot_pins=[]
var preview_slot=-1
var preview_kind=0
var camera: Camera3D
var reflect_cam: Camera3D
var mirror: SubViewport
var liquid: ShaderMaterial
var anchors = []
var picks = []
var materials = []
var base_material: ShaderMaterial
var lanterns = []
var accent = []
var keepsakes = []
var beats = []
var boats = []
var walkers = []
var bridges = []
var kongs = []
var rng = RandomNumberGenerator.new()
var title = true
var old_view = false
var t = 0.0
var dims = 29.0
var center = Vector2.ZERO
var zoom = 1.0
var offset = Vector2.ZERO
var drag = false
var frame = 0
var intensity = []
var ready_cam = false

func river(z: float) -> float:
	return 1.62*sin(z*.16)

func height(z: float) -> float:
	return .61 + (.63 if z < -3.7 else 0.0) + (1.12 if z < -9.7 else 0.0)

func init_world():
	rng.seed = 4285
	var env = WorldEnvironment.new()
	var setup = Environment.new()
	setup.background_mode = Environment.BG_CANVAS
	setup.background_canvas_max_layer = -1
	env.environment = setup
	add_child(env)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.far = 170
	base_material = ShaderMaterial.new()
	base_material.shader = BUILDING
	_land()
	_blocks()
	_terraces()
	for i in 5:
		var pen = Pen.new()
		pen.rng.seed = 301+i
		pen.keepsake(i,TREASURES[i])
		keepsakes.append(pen.build(self,base_material))
		if i!=1:_add_lamps(pen.lamps,-2-i)
	_river()
	_movers()
	set_title(true)

func _add_lamps(list: Array,site: int):
	for l in list:
		lanterns.append([l[0],l[1],l[2],l[3],site])

func _land():
	var p = Pen.new()
	p.rng.seed = 1140
	for side in [-1,1]:
		var edge = 49*side
		for k in range(-39,26):
			var z = k+.3
			var v = height(z+.5)
			var a = Vector3(river(z)+3.35*side,v,z)
			var b = Vector3(river(z+1)+3.35*side,v,z+1)
			var color = Color("24394b") * rng.randf_range(.96,1.035)
			p.quad(a,b,Vector3(edge,v,z+1),Vector3(edge,v,z),color)
			p.quad(a,a-Y*3,b-Y*3,b,STONE*.72)
			p.quad(b,b-Y*2,Vector3(edge,v-2,z+1),Vector3(edge,v,z+1),STONE*.81)
			p.beam(a+Y*.045,b+Y*.045,.15,Color("728291"))
			for j in 3:
				var low = a+X*side*(.25+j*.41)+Y*.018
				var high = b+X*side*(.25+j*.41)+Y*.018
				p.quad(low,low+X*.38*side,high+X*.38*side-Z*.04,high-Z*.04,STONE*rng.randf_range(.81,1.09))
			if k%3==0:
				p.block(a+Y*.46,Vector3(.11,.96,.11),WOOD)
				p.lamp(a+Y*1.05,.125,Color("ff8d36"),false)
			if rng.randf()<.52:
				p.jewel(a-Y*v+X*(-side*.14),Vector3(.38,.22,.5),STONE*.64)
		for z in [14.4,8.1,2.1,-3.3,-9.4,-15.8]:
			var x0 = river(z)+side*3.6
			for j in 46:
				var o=Vector3(x0+side*(j+.5)*.66,height(z)+.019,z)
				p.slab(o,X*.321,Z*.54,STONE*rng.randf_range(.75,1.05))
				if j%6==0:
					p.block(o+Z*.67+Y*.17,Vector3(.16,.36,.2),STONE)
			for m in [-1,1]:
				p.beam(Vector3(x0,height(z)+.027,z+m*.6),Vector3(x0+side*31,height(z)+.027,z+m*.6),.063,Color("80776d"))
		# Foothills, far woods, hillside roofs and silhouettes above the last cliff.
		for j in 115:
			var a = Vector3(side*rng.randf_range(31,43),0,rng.randf_range(-29,20))
			if j%2==0:
				a = Vector3(side*rng.randf_range(4.8,40),0,rng.randf_range(-39,-21))
			var r = rng.randf_range(2.1,6.1)
			p.jewel(a,Vector3(r,r*rng.randf_range(.86,1.53),r),Color("193c50")*rng.randf_range(.64,1.11),0.0,8)
		for j in 26:
			var z = rng.randf_range(-21.3,-16.8)
			var a = Vector3(side*(4.5+j%13*2.5),height(z),z)
			p.house(a,1.64,1.62,1.06,1+j%2,ROOFS[j%5],false)
		for j in 120:
			var z = rng.randf_range(-19,20)
			var a = Vector3(side*rng.randf_range(26.5,31),height(z),z)
			if j%3==0:
				p.house(a,1.76,1.55,1.0,1+j%2,ROOFS[j%5])
			else:
				p.tree(a,rng.randf_range(.75,2.4),TREES[j%6])
		for j in 22:
			var z = rng.randf_range(15.8,20.2)
			var a = Vector3(side*rng.randf_range(6,26),height(z),z)
			if j%2: p.house(a,1.85,1.48,1.15,1,ROOFS[j%5])
			else: p.tree(a,rng.randf_range(.78,1.52),TREES[j%6])
		for j in 14:
			var z = rng.randf_range(-15,14)
			var a = Vector3(river(z)+side*4.94,height(z),z)
			if _clearance(a)>2.65:
				p.tree(a,rng.randf_range(.65,1.18),TREES[j%6])
	for z in [2.1,14.4,-9.4]:
		_bridge(p,z)
	_add_lamps(p.lamps,-1)
	p.build(self,base_material)

func _bridge(p,z: float):
	var o = Vector3(river(z),height(z),z)
	var tint = Color("77504a")
	var last = Vector3.ZERO
	for j in 25:
		var dx = (j-12)*.32
		var top = o+Vector3(dx,.09+1.26*sin(j*PI/24.0),0)
		p.block(top,Vector3(.33,.16,1.37),Color("83513b") if j%2 else Color("956449"))
		if abs(dx)>2.5:
			p.block(Vector3(top.x,top.y*.5-.11,z),Vector3(.32,top.y+.22,1.18),STONE)
		for m in [-1,1]:
			var a = top+Z*.64*m
			p.block(a+Y*.32,Vector3(.062,.56,.06),BRICK)
			if j>0:
				p.beam(last+Z*.64*m-Y*.13,a-Y*.13,.19,tint)
				p.beam(last+Z*.64*m+Y*.57,a+Y*.57,.083,BRICK,.38)
			if j%6==0:
				p.block(a+Y*.48,Vector3(.12,.91,.12),WOOD)
				p.lamp(a+Y*1.05,.127)
		last = top
	for side in [-1,1]:
		var pier = o+X*side*3.72
		for m in [-1,1]:
			p.block(pier+Z*m*.84+Y*.94,Vector3(.145,2,.145),BRICK)
		p.roof(pier+Y*1.95,.78,1.19,.59,ROOFS[1],true)
	bridges.append(o)

func _clearance(o: Vector3):
	var near = 999.0
	for places in [LAYOUT,PLOTS]:
		for pos in places:
			near = minf(near,Vector2(o.x,o.z).distance_to(pos))
	return near

func _terraces():
	for kind in 3:
		var p=Pen.new()
		p.rng.seed=443+kind
		p.hall(kind)
		var model=p.build(self,base_material)
		hall_meshes.append(model.mesh)
		model.free()
	var yard=Pen.new()
	for pt in PLOTS:
		var o=Vector3(pt.x,height(pt.y)+.03,pt.y)
		terraces.append(o)
		yard.footing(o,3.6,2.9)
		yard.block(o,Vector3(3.55,.12,2.88),INK)
		# A patterned stone courtyard is visible even before a hall is built.
		for row in 4:
			for col in 5:
				var tile=o+Vector3((col-2)*.69,.064,(row-1.5)*.69)
				yard.slab(tile,X*.334,Z*.334,STONE*(.84+.08*((row+col)%2)))
		var mid=o+Y*.073
		for i in 4:
			var a=X*cos(i*PI*.5)+Z*sin(i*PI*.5)
			var b=X*cos((i+1)*PI*.5)+Z*sin((i+1)*PI*.5)
			yard.beam(mid+a,mid+b,.043,GOLD,.24)
			yard.tri(mid+a*.87,mid+a*.34+b*.19,mid+a*.34-b*.19,GOLD,.26)
		for side in [-1,1]:
			yard.block(o+X*side*1.78,Vector3(.11,.28,2.92),Pen.TRIM)
			yard.tree(o+X*side*2.06-Z*.76,.73,Color("287073"))
			var post=o+X*side*1.76+Z*1.38
			yard.block(post+Y*.28,Vector3(.21,.55,.21),STONE)
			yard.lamp(post+Y*.62,.116,GOLD,false)
		var mat=ShaderMaterial.new()
		mat.shader=BUILDING
		var hall=MeshInstance3D.new()
		hall.position=o
		hall.material_override=mat
		hall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hall)
		halls.append(hall)
		materials.append(mat)
	yard.build(self,base_material)
	_add_lamps(yard.lamps,-1)
	for i in range(15,Score.MIDI.size()):
		anchors.append(Vector3.ZERO)
		beats.append(0.)
	for j in 3:
		anchors[Score.BRIDGE+j]=bridges[[1,0,2][j]]+Y*2.24

func _houses(dt: float,g):
	for id in range(15,beats.size()):
		var decay=1./Score.hold_seconds(g.pitches[id]) if id>=Score.BRIDGE else 1.25
		beats[id]=maxf(0.,beats[id]-dt*decay)
	for slot in 10:
		var preview=slot==preview_slot
		var kind=preview_kind if preview else g.lots[slot]
		var hall=halls[slot]
		hall.visible=kind>=0 and slot<2*g.districts and not old_view
		if not hall.visible:continue
		if hall.mesh!=hall_meshes[kind]:hall.mesh=hall_meshes[kind]
		var id=g.Score.hall(slot,kind)
		anchors[id]=terraces[slot]+Y*([3.15,4.66,3.15][kind])
		var bell=Score.BELLS+slot
		anchors[bell]=anchors[id]+X*(-1.35 if slot%2==0 else 1.35)-Y*.88+Z*.95
		hall.material_override.set_shader_parameter("pulse",.65+.16*sin(t*4) if preview else maxf(beats[id],beats[bell]))

func _blocks():
	var taken = []
	for i in LAYOUT.size():
		var p = Pen.new()
		p.rng.seed = 361+i
		var pt: Vector2 = LAYOUT[i]
		var o = Vector3(pt.x,height(pt.y),pt.y)
		var role = i%3
		var floors = [2,1,2][role] if i!=14 else 4
		var w = [2.45,2.65,3.55][role] if i!=14 else 3.17
		var tone = [ROOFS[0],Color("166866"),Color("6f3e35")][role]
		p.footing(o,w*1.44,3.5)
		p.block(o+Y*.12,Vector3(w*1.46,.24,3.5),STONE)
		p.house(o+Y*.25,w,1.96,1.25,floors,tone,true,role)
		anchors.append(o+Y*([3.53,2.35,3.98][role] if i!=14 else 3.7))
		var mat = ShaderMaterial.new()
		mat.shader=BUILDING
		materials.append(mat)
		beats.append(0.0)
		intensity.append(0.0)
		for n in [-1,1]:
			p.flag(o+X*n*w*.58+Z*1.53,1.82,BRICK if role!=1 else Color("0c908b"))
			var edge = o+X*(w*.62+.55)*n+Z*.98
			if abs(edge.x-river(edge.z))>3.85:
				p.tree(edge,1.24,TREES[(i*3+n+6)%6])
		p.phase = .34
		p.string_lights(o-X*w*.64+Y*1.83+Z*1.42,o+X*w*.64+Y*1.83+Z*1.42,6,.115)
		# Each light also tends a cluster of neighbouring homes.
		for n in 120:
			var z = rng.randf_range(-15.9,15.75)
			var x = rng.randf_range(-26.3,26.3)
			if abs(x-river(z))<5.67 or _clearance(Vector3(x,0,z))<3.0:
				continue
			var loc = Vector2(x,z)
			if loc.distance_to(pt)>9 or abs(z+3.7)<.72 or abs(z+9.7)<.72:
				continue
			var ok = true
			for j in [0,3,4]:
				var q = TREASURES[j]
				if absf(x-q.x)<2.75 and absf(z-q.z)<2.05:ok=false
			for primary in LAYOUT:
				if absf(x-primary.x)<2.16 and z>primary.y and z-primary.y<4.6:ok=false
			if not ok:continue
			for prev in taken:
				if abs(loc.x-prev.x)<2.18 and abs(loc.y-prev.y)<1.9:
					ok=false
					break
			if not ok: continue
			taken.append(loc)
			var pos = Vector3(x,height(z),z)
			var j = taken.size()
			p.phase = rng.randf_range(.27,.88)
			if j%4==0:
				p.tree(pos,rng.randf_range(1.12,1.87),TREES[j%6])
			else:
				p.house(pos,rng.randf_range(1.21,1.83),1.34,rng.randf_range(.79,1.10),2 if j%3==0 else 1,ROOFS[j%5])
				p.lamp(pos+Vector3(.68,.67,.96),.11,Color("ff8930"),false)
		_add_lamps(p.lamps,i)
		p.build(self,mat)
		# Milestone architecture physically extends the street, not just the counter.
		for tier in 3:
			var a = Pen.new()
			a.rng.seed = i*44+tier
			var front = o+Z*2.01
			if tier==0:
				for side in [-1,1]:
					var end = front+X*side*(w*.64+.05)
					a.beam(end,end+Y*2.2,.082,WOOD)
					a.lamp(end+Y*2.27,.211)
				a.string_lights(front+X*w*.64+Y*2.14,front-X*w*.64+Y*2.14,7,.141)
			elif tier==1:
				var stall = o+Z*2.22 + X*(-1.4 if o.x<0 else 1.4)
				a.block(stall+Y*.37,Vector3(1.77,.72,.82),BRICK,.24)
				for side in [-1,1]: a.beam(stall+X*side*.78,stall+X*side*.78+Y*1.47,.055,WOOD)
				a.roof(stall+Y*1.4,1.13,.68,.32,Color("a54625"),true)
				a.string_lights(stall+X*.88+Y*1.34+Z*.52,stall-X*.88+Y*1.34+Z*.52,4,.115)
			else:
				var pole = o+X*signf(o.x)*(w*.62+.09)
				a.beam(pole,pole+Y*3.73,.11,WOOD)
				for k in 5:
					a.lamp(pole+Y*(1.66+k*.48),.22,Color("ff5826") if k%2 else GOLD)
			accent.append([a.build(self,mat),i,tier])
			if tier==0:_add_lamps(a.lamps,15+i)

func _river():
	mirror = SubViewport.new()
	mirror.size=Vector2i(736,414)
	mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(mirror)
	reflect_cam=Camera3D.new()
	reflect_cam.cull_mask=1
	reflect_cam.far=170
	var e = Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("1b4a62")
	reflect_cam.environment=e
	mirror.add_child(reflect_cam)
	reflect_cam.current=true
	var lake = MeshInstance3D.new()
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(24,80)
	lake.mesh=mesh
	lake.layers=2
	liquid=ShaderMaterial.new()
	liquid.shader=WATER
	liquid.set_shader_parameter("reflection",mirror.get_texture())
	lake.material_override=liquid
	add_child(lake)

func _movers():
	for i in 13:
		var p = Pen.new()
		p.boat(i%3==1, rng.randf_range(.56,.82))
		boats.append(p.build(self,base_material))
	for i in 45:
		var p = Pen.new()
		var coat = [BRICK,Color("18717b"),Color("cb813a"),Color("956074")][i%4]
		p.jewel(Y*.235,Vector3(.113,.21,.112),coat,.28,5)
		p.jewel(Y*.48,Vector3.ONE*.093,GOLD,.53,6)
		p.jewel(Y*.54,Vector3(.11,.072,.11),INK)
		p.beam(Y*.34,Y*.3+X*.23,.046,coat)
		p.lamp(Y*.251+X*.23,.07,Color("ffbf56"),false)
		walkers.append(p.build(self,base_material))
	for i in 86:
		var p = Pen.new()
		p.lamp(Vector3.ZERO,rng.randf_range(.063,.147),Color("ff863b") if i%3 else GOLD,false)
		kongs.append(p.build(self,base_material))

func set_title(on: bool):
	title=on
	ready_cam=false
	liquid.set_shader_parameter("panoramic",1.0 if on else 0.0)
	for m in materials+[base_material]:
		m.set_shader_parameter("panorama",1.0 if on else 0.0)
	home()

func home():
	offset=Vector2.ZERO
	zoom=1.0

func pan(delta: Vector2):
	offset -= Vector2(delta.x,delta.y*1.68)*dims/1600.
	offset=offset.clamp(Vector2(-27,-15),Vector2(27,15))

func zoom_at(factor: float, cursor: Vector2):
	var was = zoom
	zoom=clampf(zoom*factor,.48,1.46)
	pan((cursor-Vector2(800,450))*(zoom/was-1.))

func _framing(dt: float,wards: int):
	var speed = 1.0-exp(-dt*4.6) if ready_cam else 1.
	if title:
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.keep_aspect=Camera3D.KEEP_HEIGHT
		camera.fov=48
		camera.position=Vector3(2.75+sin(t*.118)*1.65,5.5+.24*sin(t*.17),23.9)
		camera.look_at(Vector3(-2.5,2.3,-10.0))
	else:
		var goal: Vector2 = [Vector2(-12.75,4.74),Vector2(0,2.8),Vector2(-.5,-.9),Vector2(-.5,-1.),Vector2(-1.,-4.02)][wards-1]
		var target = [29.,54.,57.,58.,64.][wards-1]
		dims = lerpf(dims,target*zoom,speed)
		center = center.lerp(goal+offset,speed)
		var pitch = deg_to_rad(37.0)
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect=Camera3D.KEEP_WIDTH
		camera.size=dims
		camera.position=Vector3(center.x,sin(pitch)*82.0,center.y+cos(pitch)*82.)
		camera.rotation=Vector3(-pitch,0,0)
	ready_cam=true
	if frame%3==0 or frame<3 or speed==1.0:
		reflect_cam.projection=camera.projection
		reflect_cam.keep_aspect=camera.keep_aspect
		reflect_cam.size=camera.size
		reflect_cam.fov=camera.fov
		reflect_cam.position = camera.position*Vector3(1,-1,1)
		reflect_cam.rotation = camera.rotation*Vector3(-1,1,-1)
		mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	picks.clear()
	for a in anchors:
		picks.append(camera.unproject_position(a))
	lot_pins.clear()
	for o in terraces:lot_pins.append(camera.unproject_position(o+Y*4.62))

func pulse(i: int,amount=1.0):
	beats[i]=amount

func step(dt: float,g,celebrate: bool):
	t+=dt
	frame+=1
	var wards = 5 if title else g.districts
	_houses(dt,g)
	_framing(dt,wards)
	base_material.set_shader_parameter("lightup",.02 if old_view else (1.12 if title or celebrate else .15+.17*wards))
	for i in 15:
		var level = g.levels[i%3]
		var active = i/3<wards and not old_view
		var hot = (g.lit & (1<<i)) !=0
		var v = .0
		if active:
			v = minf(1.14,(.41 if hot else .049)+level*.035)
			if g.visits[i/3]>=g.NEED[i/3]:v=maxf(v,.95)
		if title or (celebrate or g.won) and not old_view: v=1.12
		beats[i]=maxf(0.,beats[i]-dt*1.25)
		intensity[i]=v
		materials[i].set_shader_parameter("lightup",v)
		materials[i].set_shader_parameter("pulse",0.0 if old_view else beats[i])
	for a in accent:
		a[0].visible = title or (not old_view and a[1]/3<wards and (g.won or g.levels[a[1]%3]>=[1,6,13][a[2]]))
	for i in 5:
		keepsakes[i].visible=title or (not old_view and g.visits[i]>=g.NEED[i])
	var z_fish=7.94+sin(t*.23)*3.65
	keepsakes[1].position=Vector3(river(z_fish),.14+.066*sin(t*1.54),z_fish)
	keepsakes[1].rotation=Vector3(.046*sin(t),.2*sin(t*.6),.032*cos(t))
	for i in boats.size():
		var b: MeshInstance3D = boats[i]
		b.visible = i < (12 if title else (1 if old_view else 2+wards+mini(6,g.levels[1]/2)))
		var z=fposmod(i*13.11+t*(.46+i%4*.14)*(-1 if i%2 else 1),44.)-22.
		b.position=Vector3(river(z)+(1.37 if i%2 else -1.37),.1+.021*sin(t*2+i),z)
		b.rotation=Vector3(0,.26*cos(z*.16)+PI*(i%2),.044*sin(t*1.8+i))
		b.scale.y=.62 if i%3==1 and (absf(z-2.1)<1.5 or absf(z-14.4)<1.5 or absf(z+9.4)<1.5) else 1.
	for i in walkers.size():
		var w: MeshInstance3D = walkers[i]
		w.visible=title or (not old_view and i<5*wards+mini(20,g.levels[2]))
		var x=sin(t*(.084+.011*(i%5))+i*3.7)*24
		var b: Vector3 = bridges[i%3]
		var dx=x-b.x
		var lift=1.26*cos(dx*PI/7.68)+.14 if absf(dx)<3.84 else .04
		w.position=Vector3(x,b.y+lift+.02*sin(t*15+i),b.z+sin(i*2.)*.3)
		w.rotation.z=sin(i+t*7.)*.045
	for i in kongs.size():
		var b: MeshInstance3D=kongs[i]
		b.visible=title or not old_view and (celebrate or i<(36 if g.feast>0 else wards*2))
		var z = -20+fposmod(i*15.33,32.)
		b.position=Vector3(-26.+fposmod(i*16.9,52.)+sin(t*.42+i)*.8,2.+fposmod(t*(.4+.11*(i%5))+i*14.3,16.),z)

func site_at(pos: Vector2,count: int) -> int:
	var winner=-1
	var dist=1.0
	for i in count:
		var d: Vector2 = pos-picks[i]
		if picks[i].y<119 or picks[i].y>674 or picks[i].x<20 or picks[i].x>1580:continue
		var width = maxf(70.,(2.46 if i%3==2 else 1.74)*1600./dims)
		var h = maxf(53.,([3.8,2.75,4.04][i%3])*1600./dims)
		var score = maxf(absf(d.x)/width,absf(d.y)/(30. if d.y<0 else h))
		if score<dist:
			winner=i
			dist=score
	return winner
