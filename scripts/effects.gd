extends "res://scripts/paper.gd"
var floats = []
var bursts = []
var rockets = []
var lines = []
var waves = []
var answers = []
var scheduled = 0
var cool = 0.0
var drift = []
var rng = RandomNumberGenerator.new()
const SKY_COLORS = [Color("ffab59"),Color("ff7b61"),Color("ffdb87"),Color("7fe5df"),Color("f8aec4")]

func clear_fx():
	floats.clear()
	bursts.clear()
	rockets.clear()
	lines.clear()
	waves.clear()
	answers.clear()
	scheduled=0

func thread(a: int,b: int):
	lines.append([a,b,0.])
	if lines.size()>8:lines.pop_front()

func gain(site: int,amount: float,kind: String):
	if kind=="dragon" and game.minimal:return
	# One amount per channel on a roof. A house's gift gets the lower lane.
	for j in range(floats.size()-1,-1,-1):
		var f=floats[j]
		if f[0]!=site:continue
		if kind=="dragon" and f[3]=="reply":return
		if kind=="reply" and f[3]=="dragon":
			floats.remove_at(j)
		elif f[3]==kind:
			if f[1]<.39:
				f[2]+=amount
				return
			floats.remove_at(j)
	floats.append([site,0.,amount,kind])
	if floats.size()>11:floats.pop_front()
	if kind!="dragon":waves.append([site,0.,ROLES[site%3]])

func upgrade(site: int):
	waves.append([site,0.,CREAM])

func response(ward: int, amount: float):
	answers.append([ward,amount,.16+answers.size()*.29])

func spark_fair(site: int):
	var here = game.city.picks[site]
	_firework(here+V(0,-96),.78)
	game.music.boom()
	for i in game.g.recent:waves.append([i,0.,HONEY])

func dazzle(count: int):
	scheduled=mini(22,scheduled+count)

func _firework(p: Vector2,k: float,color=null):
	if color==null:color=SKY_COLORS[rng.randi_range(0,SKY_COLORS.size()-1)]
	bursts.append([p,0.,color,k,rng.randf_range(.8,1.6)])
	if bursts.size()>21:bursts.pop_front()

func launch(ward: int,fan: int):
	var origin: Vector2=game.city.picks[ward*3+rng.randi_range(0,2)]
	origin=origin.clamp(V(118,340),V(1482,680))
	var sky=V(clampf(origin.x+rng.randf_range(-133,133),125.,1475.),rng.randf_range(158.,origin.y-125))
	var tint=SKY_COLORS[ward]
	if fan>=0:
		origin=V(800+(fan-4.5)*43,646)
		sky=V(158+fan*142,152+pow(fan-4.5,2)*11.)
		tint=Town.Score.COLORS[fan]
	rockets.append([origin,sky,0.,tint,fan>=0])
	game.music.fire_sound(sky.x,true,fan>=0)

func advance(dt: float):
	if drift.is_empty():
		rng.seed=2701
		for i in 74:
			drift.append(Vector4(rng.randf_range(0,1600),rng.randf_range(-100,970),rng.randf_range(.36,1.45),rng.randf_range(0,6)))
	t=game.clock
	cool-=dt
	if game.page=="":
		for i in range(rockets.size()-1,-1,-1):
			var q=rockets[i]
			q[2]+=dt
			if q[2]>=.46:
				_firework(q[1],1.16 if q[4] else rng.randf_range(.83,1.21),q[3])
				game.music.fire_sound(q[1].x,false,q[4])
				rockets.remove_at(i)
		for a in answers:
			a[2]-=dt
			if a[2]<=0.:
				var target=a[0]*3+2
				for k in 3:
					game.city.pulse(a[0]*3+k,1.14)
				waves.append([target,0.,HONEY])
				gain(target,a[1],"reply")
				game.music.note(4+a[0],true)
		while not answers.is_empty() and answers.front()[2]<=0.:
			answers.pop_front()
	if game.page=="" and cool<=0. and scheduled>0:
		var large=game.mode=="ending"
		_firework(V(rng.randf_range(250,1490),rng.randf_range(90,309 if large else 490)),1.45 if large else .92)
		if scheduled>0:scheduled-=1
		game.music.boom()
		cool=.39 if large else .78
	for group in [[floats,1,1.18],[lines,2,1.08],[bursts,1,1.76],[waves,1,.63]]:
		for k in range(group[0].size()-1,-1,-1):
			var a = group[0][k]
			a[group[1]]+=dt
			if a[group[1]]>=group[2]:group[0].remove_at(k)
	over=game.hit(game.pointer)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over!="" else Input.CURSOR_ARROW)
	queue_redraw()

func _aura():
	var c=game.city
	var stage = c.title
	var unit = 1600./c.dims
	for e in c.lanterns:
		var id: int=e[4]
		if id<=-2 and not c.keepsakes[-id-2].visible:continue
		if id>=15 and not c.accent[(id-15)*3][0].visible:continue
		var weight: float=1.0 if id<0 else c.intensity[id%15]
		if c.old_view or weight < e[2]+.065:continue
		var q: Vector3=e[0]
		if stage and (q.z>19.9 or q.z < -14 or absf(q.x)>23.):continue
		if not stage and (q.z < -16. or absf(q.x)>26.4):continue
		if not stage and absf(q.x-c.center.x)>c.dims*.58:continue
		var pos: Vector2=c.camera.unproject_position(q)
		if not R(-99,-90,1798,1080).has_point(pos):continue
		var r: float=e[1]*(minf(76.,984./(24.-q.z)) if stage else unit)
		var alpha = (.21+.25*weight)*(.89+.11*sin(t*2+q.x))
		if e[1]>=2.16:alpha*=.52
		if stage:alpha*=clampf(1.0+q.z*.029,.51,.94)
		glow(pos,r*1.12,C(e[3],clampf(alpha,0,.54)))
		if r>19.0 and weight>.31 and e[1]<2.16:
			glow(pos,r*.31,C("fff4af7c"))
	for b in c.boats:
		if not b.visible or c.old_view:continue
		var p=c.camera.unproject_position(b.position+Vector3.UP*.58)
		glow(p,52 if stage else unit*1.35,C("ff8c2c6a"))
	if not stage and not c.old_view:
		for i in 3:
			var id=Town.Score.BRIDGE+i
			var energy=c.beats[id]
			if energy<=0:continue
			var mid=c.picks[id]
			for k in range(-4,5):
				var dot=mid+V(k*.93,.45+abs(k)*.18)*unit
				glow(dot,unit*1.58,C(HONEY,energy*.78))
				draw_circle(dot,3.4,C(CREAM,energy))
		for slot in game.g.districts*2:
			if game.g.lots[slot]<0:continue
			var bell=Town.Score.BELLS+slot
			var p=c.picks[bell]
			glow(p,unit*(.72+c.beats[bell]),C(HONEY,.48))
			line(p-V(0,9),p+V(0,8),GOLD,1.3)
			diamond(p,3.6+2.*c.beats[bell],HONEY,1.26)
	for k in c.kongs:
		if not k.visible:continue
		var l=c.camera.unproject_position(k.position)
		glow(l,28 if stage else 17.,C("ff903981"))
	for d in drift:
		var slide=V(d.x+sin(t*.24+d.w)*36, fposmod(d.y-t*(7.+9.*d.z),940.)-20.)
		var a=clampf((.57+.40*sin(d.w+t*1.7))*(.74 if stage else .59),.04,.91)
		draw_circle(slide,d.z*1.36,Color(HONEY,a))
		if d.z>.86:glow(slide,d.z*11,C(GOLD,a*.45))
	draw_texture_rect(SHADE,FULL,false,Color(1,1,1,.63 if stage else .53))

func _lanterns():
	for d in drift:
		if d.z<.55 or d.x<470:continue
		var y=fposmod(d.y-t*(10.+d.z*9.),965.)-32.
		if y>596: continue
		var a=V(d.x+sin(t*.3+d.w)*38,y)
		if a.distance_to(V(1130,152))<69:continue
		var r=d.z*d.z*4.25
		glow(a,r*7,C("ff96324d"))
		draw_set_transform(a,sin(t*.6+d.w)*.17,Vector2.ONE*r)
		poly([V(-.89,-1.26),V(-.97,-.85),V(-.62,1.),V(.61,1.),V(.97,-.91),V(.82,-1.26)],C("fa6737"))
		poly([V(-.49,-1.23),V(-.31,.98),V(.32,.98),V(.5,-1.23)],C("ffb444"))
		draw_circle(V(0,.62),.48,C("fff8ae"))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _fireworks():
	for q in rockets:
		var ratio=q[2]/.46
		var tip=q[0].lerp(q[1],1.-pow(1.-ratio,1.7))
		for i in (4 if game.minimal else 12):
			var alpha=1.-i/12.
			var at=tip.lerp(q[0],i*.019)+V(sin(i*2.+t*22.)*1.88,0)
			draw_circle(at,alpha*2.8,C(q[3],alpha))
		glow(tip,38,C(q[3],.87))
	for a in bursts:
		var p: Vector2=a[0]
		var col: Color=a[2]
		var age: float=a[1]
		var k: float=a[3]
		var fade=1.-smoothstep(.45,1.72,age)
		var rad=118.*k*(1.-exp(-age*3.1))
		var count=14 if game.minimal else (30 if bursts.size()>9 else 44)
		glow(p,57*k,C(col,clampf(1.-age*2.,0.,.6)))
		for i in count:
			var d=Vector2.RIGHT.rotated(i*TAU/count+a[4])
			var r=rad*(.48 if i%3==1 else .78+sin(i*16.4)*.17)
			var end=p+d*r+V(0,49*age*age*k)
			var previous=p+d*r*(.89+.05*sin(age*4.))+V(0,49*max(0.,age-.085)**2*k)
			var lit=col if i%4 else CREAM
			line(previous,end,C(lit,fade*.91),1.67)
			draw_circle(end,1.7*k,C(lit,fade))
			if not game.minimal:glow(end,13.,C(col,.37*fade))

func _route_point(a: Vector2,b: Vector2,q: float) -> Vector2:
	return a.lerp(b,q)-V(0,minf(67.,a.distance_to(b)*.134)*sin(q*PI))

func _path(a: Vector2,b: Vector2,alpha: float,progress: float,tint: Color):
	var prev=a
	for i in 18:
		var tip=_route_point(a,b,(i+1)/18.*progress)
		line(prev,tip,C(tint,alpha),2.1)
		if i%4==3:diamond(tip,3.,C(tint,alpha))
		prev=tip

func _traces(g,pins):
	for a in lines:
		_path(pins[a[0]],pins[a[1]],.79*(1.-a[2]/1.08),minf(a[2]*5.,1.),HONEY)
	for a in waves:
		draw_arc(pins[a[0]],28.+a[1]*79.,0,TAU,54,C(a[2],.83*(1.-a[1]/.63)),2.1,true)
	if g.trail.size()==2:
		_path(pins[g.trail[0]],pins[g.trail[1]],.8,1.,MINT)
	if g.route.is_empty() or g.ceremony>=0:return
	var drawn={}
	for d in g.voices.size():
		var path=g.voices[d]
		var tint=Town.Score.COLORS[d]
		for i in path.size():
			var a=path[i-1]
			var b=path[i]
			var tag=mini(a,b)*Town.Score.MIDI.size()+maxi(a,b)
			if a==b or drawn.has(tag):continue
			drawn[tag]=true
			var arc=PackedVector2Array()
			for j in 15:arc.append(_route_point(pins[a],pins[b],j/14.))
			draw_polyline(arc,C(tint,.29 if d==g.lead_player() else .14),1.85,true)
			diamond(arc[7],2.6,C(tint,.58))
	for d in g.voices.size():
		if g.voices[d].is_empty() or g.music_clock<g.cues[d]:continue
		var progress=Town.Score.position(g.music_clock,g.tempos[d],g.cues[d])
		_dragon(pins,g.voices[d],progress,d)

func _dragon(pins,path: Array,progress: float,d: int):
	var tint=Town.Score.COLORS[d]
	var body=[C("e14d21"),C("0a867c"),C("b03567")][d] if d<3 else tint.darkened(.52)
	var last=Vector2.ZERO
	for n in range(18,-1,-1):
		var u=progress-n*.021
		var k=posmod(floori(u),path.size())
		var point = _route_point(pins[path[k]],pins[path[(k+1)%path.size()]],fposmod(u,1.))
		var size = 8.2-n*.29
		point.y+=sin(t*7.-n*.64+d*2.)*7.+[0.,-16.,16.,-26.,26.,-36.,36.,-46.,46.,-56.][d]*sin(PI*fposmod(u,1.))
		if n<18:
			line(point,last,C(tint,.66),size*.94)
		glow(point,size*3.9,C(tint,.36))
		if n%2==0:
			draw_circle(point,size,body)
			draw_circle(point,size*.64,tint)
			line(point+V(0,size),point+V(0,size*1.88),tint,1.44)
		if n==0:
			var f=1 if point.x>=last.x else -1
			draw_set_transform(point,0,V(f,1))
			for s in [-1,1]:
				line(V(2,s*3),V(-11,s*15),tint,2.7)
				line(V(-3,s*8),V(-3,s*14),tint,1.9)
				var whiskers=PackedVector2Array()
				for m in 14:whiskers.append(V(19.-m*2.32,s*(7.+sin(m*.38+t*4.)*3.+m*.64)))
				draw_polyline(whiskers,tint,1.64,true)
			poly([V(-7,-7),V(1,-11),V(8,-7),V(20,-5),V(21,5),V(6,7),V(2,10),V(-7,7)],tint)
			draw_circle(V(5,-4),2.91,INK)
			draw_circle(V(18,-2),1.74,STAMP)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		last=point

func _numbers(pins):
	for f in floats:
		var p: Vector2=pins[f[0]]
		var reply=f[3]=="reply"
		var big=f[3]=="fair" or reply
		var auto=f[3]=="dragon"
		var fade=1.-smoothstep(.59,1.18,f[1])
		var y=maxf(126,p.y-(47.+f[1]*47.))
		if p.y<255:y=p.y+96.-f[1]*32.
		if reply:y=p.y+(144. if p.y<255 else 92.)-f[1]*34.
		if auto:y=p.y+(132. if p.y<255 else 59.)-f[1]*16.
		var s=("回礼 +" if reply else ("灯会 +" if big else "+"))+Town.pretty(f[2])
		if auto:s=Town.Score.tone(game.g.pitches[f[0]])+"  "+s
		var color=MINT if auto else (HONEY if big else CREAM)
		label(s,p.x,y,(29 if big else 23) if not auto else 17,Color(color,fade),1,BODY,5 if fade>.19 else 0)
