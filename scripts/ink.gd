extends RefCounted
## Small architectural drawing kit. Each neighbourhood is one coloured mesh.

var points = PackedVector3Array()
var colors = PackedColorArray()
var data = PackedVector2Array()
var lamps: Array = []
var phase = 0.0
var rng = RandomNumberGenerator.new()
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const ROOF = Color("284760")
const TRIM = Color("6b98a4")
const RED = Color("b0452e")
const WOOD = Color("572d31")
const POST = Color("75332b")
const GOLD = Color("fac275")
const STONE = Color("456073")
const INK = Color("122033")

func build(parent: Node3D, material: Material) -> MeshInstance3D:
	var buffers = []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = points
	buffers[Mesh.ARRAY_COLOR] = colors
	buffers[Mesh.ARRAY_TEX_UV] = data
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buffers)
	var result = MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = material
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	return result

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color,glow=0.0):
	points.append(a)
	points.append(b)
	points.append(c)
	var tag = Vector2(glow,phase)
	for j in 3:
		colors.append(col)
		data.append(tag)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,glow=0.0):
	tri(a,b,c,col,glow)
	tri(a,c,d,col,glow)

func slab(o: Vector3,u: Vector3,v: Vector3,col: Color,glow=0.0):
	quad(o-u-v,o+u-v,o+u+v,o-u+v,col,glow)

func block(o: Vector3,s: Vector3,col: Color,glow=0.0):
	var a = X*s.x*.5
	var b = Y*s.y*.5
	var c = Z*s.z*.5
	slab(o+b,a,c,col*1.16,glow)
	slab(o-b,a,c,col*.55,glow)
	slab(o+c,a,b,col,glow)
	slab(o-c,a,b,col*.76,glow)
	slab(o+a,c,b,col*.91,glow)
	slab(o-a,c,b,col*.70,glow)

func beam(a: Vector3,b: Vector3,w: float,col: Color,glow=0.0):
	var line = (b-a).normalized()
	var u = line.cross(X if absf(line.y)>.95 else Y).normalized()*w*.5
	var v = line.cross(u)
	quad(a-u-v,b-u-v,b+u-v,a+u-v,col,glow)
	quad(a-u+v,b-u+v,b+u+v,a+u+v,col*.88,glow)
	quad(a-u-v,a-u+v,b-u+v,b-u-v,col*.83,glow)
	quad(a+u-v,a+u+v,b+u+v,b+u-v,col*1.16,glow)

func jewel(o: Vector3,r: Vector3,col: Color,glow=0.0,n=7):
	var before = r*X
	for j in range(1,n+1):
		var az = j*TAU/n
		var after = r*Vector3(cos(az),0,sin(az))
		var side = col*(.87+.15*cos(az-1.1))
		var h = Y*r.y*.44
		tri(o+Y*r.y,o+before+h,o+after+h,side*1.18,glow)
		quad(o+before+h,o+before-h,o+after-h,o+after+h,side,glow)
		tri(o-Y*r.y,o+before-h,o+after-h,side*.76,glow)
		before = after

func lamp(o: Vector3,r: float,hot=Color("ff6625"),detail=true):
	jewel(o,Vector3(r,r*1.34,r),hot,1.0,6)
	slab(o+Z*r*.97,X*r*.42,Y*r*.66,Color("ffda79"),1.0)
	if detail:
		block(o+Y*r*1.19,Vector3(1,.3,1)*r,GOLD,.6)
		block(o-Y*r*1.19,Vector3(1,.3,1)*r,GOLD,.6)
		beam(o-Y*r*1.18,o-Y*r*2.35,r*.2,RED,.6)
	lamps.append([o,r*9.0,phase,hot])

func string_lights(a: Vector3,b: Vector3,n: int,r: float):
	var last = a
	for i in range(1,n+1):
		var t = float(i)/float(n+1)
		var p = a.lerp(b,t)-Y*sin(t*PI)*r*2.4
		beam(last,p,.026,WOOD)
		lamp(p-Y*r,r,Color("ffc460") if i%3==0 else Color("ff5526"),false)
		last = p
	beam(last,b,.026,WOOD)

func footing(o: Vector3,w: float,d: float):
	var mid = o+Y*.046
	slab(mid-X*w*.10-Z*d*.11,X*w*.62,Z*d*.61,Color("182d40"),-1.)
	slab(mid+Y*.007,X*w*.54,Z*d*.54,Color("142438"),-1.)

func roof(o: Vector3,w: float,d: float,rise: float,tiles: Color,ornate=false):
	# Swept eaves; slopes run from an offset ridge out to the four rising corners.
	var rw = w*.52
	for side in [-1,1]:
		var front = Z*side*d
		var shade = tiles*(1.0 if side>0 else .72)
		var seg = 10 if ornate else 6
		for i in seg:
			var a = 2.*i/seg-1.
			var b = 2.*(i+1)/seg-1.
			var l = o+X*w*a+front+Y*pow(abs(a),3)*rise*.42
			var r = o+X*w*b+front+Y*pow(abs(b),3)*rise*.42
			var top_l = o+X*rw*a+Y*rise*(1.0+.08*pow(abs(a),4))
			var top_r = o+X*rw*b+Y*rise*(1.0+.08*pow(abs(b),4))
			var ml = l.lerp(top_l,.55)-Y*rise*.17
			var mr = r.lerp(top_r,.55)-Y*rise*.17
			var paint = shade*(1.09 if i%2 else .98)
			quad(l,r,mr,ml,paint)
			quad(ml,mr,top_r,top_l,paint*1.23)
			quad(l,r,r-Y*.092,l-Y*.092,INK)
			quad(l+Y*.017,r+Y*.017,r-Y*.023,l-Y*.023,TRIM if not ornate else GOLD,.16)
			if ornate:
				beam(l,ml,.028,tiles*1.5)
				beam(ml,top_l,.031,tiles*1.6)
		var tip = o+X*side*rw+Y*rise*1.08
		var mid = o+X*side*w
		var far = mid + Z*d + Y*rise*.42
		var near = mid - Z*d + Y*rise*.42
		tri(mid,near,tip,tiles*.82)
		tri(mid,far,tip,tiles*.92)
		for corner in [far,near]:
			beam(corner,tip,.06 if ornate else .045,TRIM)
			if ornate:
				beam(corner,corner+(corner-mid)*.12+Y*.15,.07,GOLD,.16)
				beam(corner,mid,.066,GOLD,.12)
	beam(o-X*rw*1.14+Y*rise*1.07,o+X*rw*1.14+Y*rise*1.07,.11 if ornate else .065,TRIM)
	if ornate:
		for sign_x in [-1,1]:
			var p = o+X*sign_x*rw*1.12+Y*rise*1.08
			beam(p,p+X*sign_x*.16+Y*.18,.09,GOLD,.35)

func house(o: Vector3,w: float,d: float,h: float,floors: int,tiles: Color,ornate=false,role=0):
	var rise = w*(.215 if ornate else .25)
	var beams = RED if ornate else WOOD
	if not ornate:
		footing(o,w*1.18,d*1.23)
	block(o-Y*.035,Vector3(w*1.22,.16,d*1.25),STONE*.86)
	var storey = o+Y*.06
	for k in floors:
		var center = storey+Y*h*.5
		block(center,Vector3(w,h,d),beams if ornate else Color("7c7670"))
		var front = center+Z*(d*.5+.018)
		var panels = 5 if ornate else 3
		for i in panels:
			var p = front+X*w*((i+.5)/panels-.5)
			var c = [Color("ffbd5a"),Color("ffdf8a"),Color("ff9946")][rng.randi_range(0,2)]
			if i==panels/2 and k==0:
				slab(p-Y*h*.06,X*w/panels*.47,Y*h*.43,INK)
				slab(p+Z*.015-Y*.03,X*w/panels*.37,Y*h*.37,Color("d35428"),.75)
			else:
				slab(p,X*w/panels*.4,Y*h*.28,c,1.0)
			if ornate:
				slab(p+Z*.04,X*w/panels*.5,Y*.023,beams)
				slab(p+Z*.04,X*.017,Y*h*.37,beams)
			else:
				slab(p+Z*.035,X*.016,Y*h*.29,WOOD)
				slab(p+Z*.035+Y*h*.13,X*w/panels*.43,Y*.015,WOOD)
		lamps.append([front+Z*.05,w*1.36,phase,Color("ff933a")])
		for side in [-1,1]:
			var wall = center+X*side*(w*.5+.016)
			slab(wall,Z*d*.37,Y*h*.25,GOLD,.85)
			for sign_z in [-1,1]:
				var column = center + X*side*w*.5+Z*sign_z*d*.5
				block(column,Vector3(.093,h+.04,.095),beams)
			if ornate:
				var pillar = front+X*w*side*.303+Z*.12
				block(pillar,Vector3(.11,h,.12),POST)
				lamp(front+X*side*w*.5+Z*.24+Y*h*.16,.13*w/2.65,Color("ff4730") if role!=1 else Color("ffb84c"))
		block(storey+Y*.018,Vector3(w*1.1,.08,d*1.18),WOOD)
		slab(front+Y*h*.394+Z*.03,X*w*.55,Y*.045,WOOD)
		if ornate:
			slab(front+Y*h*.341+Z*.07,X*w*.19,Y*.127,Color("163042"))
			for ix in [-1,0,1]:
				slab(front+Y*h*.341+Z*.08+X*.145*ix,X*.041,Y*.063,GOLD,.75)
		roof(storey+Y*h,w*.69,d*.71,rise if k==floors-1 else rise*.54,tiles,ornate)
		storey += Y*(h+rise*.36)
		w *= .84
		d *= .84
		h *= .91
		rise *= .86
	if floors>2:
		beam(storey,storey+Y*.94,.056,GOLD,.6)
		jewel(storey+Y*.84,Vector3(.13,.19,.13),GOLD,.82)

func hall(kind: int):
	# All three can occupy either stone terrace in any ward.
	var o=Y*.18
	block(Y*.09,Vector3(3.42,.18,2.82),STONE)
	match kind:
		0:
			for x in [-1,1]:
				for z in [-1,1]:
					var end=o+X*x*1.14+Z*z*.91
					beam(end,end+Y*1.96,.13,Color("219387"))
					lamp(end+Y*1.49+X*.18*x,.18,Color("65f7d0"))
				beam(o+X*x*1.14-Z,o+X*x*1.14+Z,.14,TRIM)
			roof(o+Y*1.92,1.86,1.43,.93,Color("128980"),true)
			for i in 7:
				var top=o+X*(i-3)*.24+Z*.04+Y*1.87
				beam(top,top-Y*(.94-.09*i),.089,GOLD,.83)
			jewel(o+Y*2.98,Vector3(.15,.28,.15),GOLD,.81)
		1:
			house(o,2.15,1.79,1.01,3,Color("754b93"),true,1)
			for j in 3:
				for side in [-1,1]:
					lamp(o+X*side*(1.26-j*.16)+Y*(.79+j*1.01)+Z*.92,.135,Color("ff9cdb"))
			jewel(o+Y*4.3,Vector3.ONE*.23,Color("fff6c2"),1.,10)
		2:
			block(o+Y*.32,Vector3(3.02,.64,2.53),RED,.28)
			for x in [-1,1]:
				flag(o+X*x*1.42,2.86,GOLD)
				lamp(o+X*x*1.28+Y*.84+Z*1.05,.22)
			var c=o+Y*1.67
			for j in 24:
				var a=X*cos(j*TAU/24.)+Y*sin(j*TAU/24.)
				var b=X*cos((j+1)*TAU/24.)+Y*sin((j+1)*TAU/24.)
				quad(c+a-Z*.61,c+b-Z*.61,c+b+Z*.61,c+a+Z*.61,RED,.55)
				tri(c+Z*.61,c+a+Z*.61,c+b+Z*.61,Color("ffde94"),.71)
				beam(c+a+Z*.64,c+b+Z*.64,.12,GOLD,1.)
				if j%3==0:jewel(c+a*.82+Z*.65,Vector3.ONE*.064,POST)
			jewel(c+Z*.63,Vector3(.36,.36,.08),RED,.86)

func tree(o: Vector3,s: float,tint: Color):
	footing(o,s,s*.95)
	beam(o,o+Y*s*1.26,s*.12,WOOD)
	for j in 5:
		var angle = j*2.38
		var p = o+s*Vector3(sin(angle)*.37,.9+.18*j,cos(angle)*.35)
		if j<3:
			beam(o+Y*.52*s,p,.076*s,WOOD)
		jewel(p,s*Vector3(.56,.48,.52),tint*rng.randf_range(.73,1.25),0.0,7)

func keepsake(ward: int,at: Vector3):
	match ward:
		0:
			# A venerable apricot tree with festoons hanging off the branches.
			var trunk = at+Y*2.16
			beam(at,trunk,.24,WOOD)
			for i in 15:
				var a = i*2.4
				var limb = trunk+Vector3(cos(a)*1.35,sin(a*1.3)*.69+.52,sin(a)*.8)
				beam(trunk-Y*.69,limb,.103,WOOD)
				jewel(limb,Vector3(.73,.59,.66),Color("ff9388")*rng.randf_range(.7,1.1),.4,8)
				beam(limb,limb-Y*.94,.024,GOLD,.53)
				lamp(limb-Y*(.84+.19*(i%3)),.135,GOLD if i%3 else Color("ff4b1f"))
				for n in 6:
					var flower = Vector3(rng.randf_range(-.6,.6),rng.randf_range(-.4,.57),.59)
					jewel(limb+flower,Vector3.ONE*.09,Color("ffe5bf"),.88,5)
		1:
			boat(false,1.1)
			var fish = at+Y*1.5
			beam(at,fish,.065,GOLD)
			jewel(fish,Vector3(.93,.51,.36),Color("ff5627"),.97,10)
			tri(fish-X*.55,fish-X*1.38+Y*.56,fish-X*1.36-Y*.52,GOLD,.9)
			tri(fish-X*.54+Y*.12,fish-X*.35+Y*.76,fish+X*.46+Y*.28,RED,1.)
			for side in [-1,1]:
				var eye = fish+X*.53+Y*.09+Z*.35*side
				jewel(eye,Vector3.ONE*.125,GOLD,1.)
				jewel(eye+Z*side*.06,Vector3.ONE*.077,INK)
				for i in 3:
					var fin = fish-X*.28+X*.25*i+Z*.38*side
					beam(fin+Y*.2,fin+X*.09-Y*.16,.065,GOLD,1.)
		2:
			for side in [-1,1]:
				var t = at+Z*side*.85
				for j in [-1,1]:
					beam(t+X*3.69*j,t+X*3.69*j+Y*4.,.1,POST)
					lamp(t+X*3.69*j+Y*4.02,.19)
				string_lights(t-X*3.69+Y*3.86,t+X*3.69+Y*3.86,14,.165)
				for j in 14:
					var pin = t+X*(-3.5+j*.54)+Y*3.79
					tri(pin,pin+X*.49,pin+X*.25-Y*.41,RED if j%2 else GOLD,.75)
		3:
			for k in [-1,1]:
				var rail = at+Z*1.1*k
				for j in [-1,1]:beam(rail+X*2.16*j,rail+X*2.16*j+Y*2.67,.13,POST)
				string_lights(rail-X*2.16+Y*2.36,rail+X*2.16+Y*2.36,8,.14)
			for j in 10:
				var tip = at+X*(j-5)*.48+Y*3.05
				var col = Color("ed4833") if j%2 else Color("ffb349")
				for side in [-1,1]:
					var lower = tip+Z*1.42*side-Y*.49
					quad(tip,tip+X*.48,lower+X*.48,lower,col,.73)
					quad(lower,lower+X*.48,lower+X*.48-Y*.25,lower-Y*.25,col,.62)
			flag(at+X*2.16,3.83,RED)
		4:
			var c = at+Y*5.
			beam(at,c,.18,POST)
			for j in 40:
				var a = j*TAU/40
				var b = (j+1)*TAU/40
				var u = X*cos(a)+Y*sin(a)
				var v = X*cos(b)+Y*sin(b)
				beam(c+u*1.96,c+v*1.96,.114,GOLD,1.)
				beam(c+u*1.67,c+v*1.67,.057,GOLD,1.)
				if j%4==0:
					lamp(c+u*1.83,.171)
					beam(c+u*.44,c+u*1.62,.059,GOLD,1.)
			jewel(c,Vector3.ONE*.58,Color("fff6bc"),1.,16)

func flag(o: Vector3,s: float,col: Color):
	beam(o,o+Y*s,.058,WOOD)
	beam(o+Y*s-X*.11,o+Y*s+X*s*.39,.052,GOLD)
	slab(o+Y*s*.714+X*s*.17,X*s*.144,Y*s*.26,col,.29)
	slab(o+Y*s*.73+X*s*.17+Z*.024,X*s*.038,Y*s*.127,GOLD,.7)

func boat(sail: bool,scale: float):
	var s = scale
	var c = Vector3.ZERO
	block(c,Vector3(.8,.25,1.86)*s,WOOD)
	for m in [-1,1]:
		block(c+X*m*.38*s+Y*.12*s,Vector3(.074,.2,2.1)*s,RED)
		beam(c+Z*m*.85*s,c+Z*m*1.4*s+Y*.22*s,.2*s,WOOD)
		beam(c+Z*m*.91*s,c+Z*m*.91*s+Y*.68*s,.045*s,POST)
		lamp(c+Z*m*.91*s+Y*.7*s,.154*s,Color("ffae37"))
	if sail:
		var mast = c+Z*.12*s
		beam(mast,mast+Y*2.32*s,.059*s,WOOD)
		for k in 5:
			var left = mast+Y*(.59+k*.32)*s
			var right = left+(X*.88+Z*.32)*s*(1.0-k*.101)
			quad(left-X*.36*s,right,right+Y*s*.337,left-X*.36*s+Y*s*.30,Color("e05026") if k%2==0 else Color("f48137"),.57)
			beam(left-X*.36*s,right,.033*s,GOLD,.62)
	else:
		block(c+Y*.42*s,Vector3(.64,.52,1.12)*s,Color("ffbd54"),.85)
		roof(c+Y*.7*s,.57*s,.75*s,.2*s,ROOF)
