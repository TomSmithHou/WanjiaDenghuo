extends "res://scripts/effects.gd"
const Score=Town.Score
const WARD_COLORS=[Color("ffba87"), Color("7ee5d8"), Color("c3bbff"), Color("ffa3ac"), Color("f7d981")]

func _studio(g):
	var s=game.studio
	draw_rect(FULL,C("020915bb"))
	panel(R(64,36,1472,828),C("091c29fd"),GOLD,22,2)
	panel(R(75,47,1450,806),Color.TRANSPARENT,C("cba46e52"),15)
	label("灯龙合奏",106,94,52,CREAM,0,BRUSH)
	seal(V(350,94),"云津",17)
	label("点地点编曲   /   右键调音   /   拖动谱面换序",399,97,20,CLOUD)
	icon(V(1026,95),0,19,HONEY)
	label("灯火  "+Town.pretty(g.cash),1058,95,21,HONEY)
	action(R(1275,70,142,48),"keys","龙乐 · "+["关","轻","中","响"][game.music.key_volume],0,18)
	action(R(1432,70,63,48),"close","×",0,27)
	rule(135,103,1392)
	_players(g,s)
	line(V(498,157),V(498,645),C("617071"),1.1)
	_keys(g,s)
	_roll(s)
	_judges(g,s)
	if s.tuning>=0:_tuner(s)

func _badge(at: Vector2,d: int):
	var paint=Score.COLORS[d]
	glow(at,52,C(paint,.32))
	for k in 6:
		var dot=at+V(11-k*5,1+sin(.92*k)*7)
		draw_circle(dot,5.5-.48*k,paint)
		draw_circle(dot,2.7-.27*k,C("183746"))
	draw_arc(at,23,-.48,4.81,42,C(paint,.75),1.3,true)
	line(at+V(7,-1),at+V(-6,-15),paint,2.3)
	line(at+V(0,-9),at+V(0,-16),paint,1.8)
	poly([at+V(4,-6),at+V(14,-8),at+V(20,-3),at+V(24,-2),at+V(24,3),at+V(12,4)],paint)
	draw_circle(at+V(14,-3),2,INK)

func _players(g,s):
	var n=s.paths.size()
	label("十全十美 · 十龙同游" if s.count==10 else "出奏 %d 条  ·  已请 %d / 10"%[s.count,n],104,164,20,HONEY)
	action(R(362,146,116,36),"stagger","一键错峰",3,17)
	for d in Score.NAMES.size():
		var x=103+(d%2)*192
		var y=189+43*(d/2)
		var owned=d<s.paths.size()
		var active=s.selection==d
		var tint=Score.COLORS[d] if owned else C("80919b")
		var r=R(x,y,183,38)
		var id="dragon:"+str(d)
		var fill=C("224451") if active else (C("112b38") if owned else C("0a1a27"))
		if over==id:fill=fill.lightened(.09)
		panel(r,fill,tint if active else C("3d535e"),8,2 if active else 1)
		if active:
			draw_set_transform(V(x+21,y+19),0,V(.53,.53))
			_badge(Vector2.ZERO,d)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		else:diamond(V(x+20,y+19),5,tint,1.37)
		label(Score.NAMES[d],x+40,y+19,18,tint)
		var text=Town.pretty(Score.FEES[d])
		var color=tint
		if owned:
			buttons.append([r,id])
			text="%d 站 ×%s"%[s.paths[d].size(),String.num(Score.SPEED[s.speeds[d]],1)]
			color=CREAM
			if not s.enabled[d]:
				text="休息中"
				color=CLOUD
			elif s.shadow[d]>=0:
				text="重合"
				color=RED
			elif s.listening and s.cursor<s.cues[d]:text="待发"
		label(text,x+171,y+19,16,color,2)
	if n<Score.NAMES.size():
		action(R(103,406,183,43),"hire","请%s · %s"%[Score.NAMES[n],Town.pretty(Score.FEES[n])],3 if g.cash>=Score.FEES[n] else 4,17)
	else:
		label("十龙齐聚",194,428,19,HONEY,1)
	if g.tempo_rank<2:
		var fee=Score.TEMPO_FEES[g.tempo_rank]
		action(R(295,406,183,43),"license",("解锁调速" if g.tempo_rank==0 else "解锁 ×2")+" · "+Town.pretty(fee),3 if g.cash>=fee else 4,17)
	else:label("步速已全开",387,428,17,MINT,1)
	var sel=s.selection
	var speed=s.speeds[sel]
	label(Score.NAMES[sel],105,475,22,Score.COLORS[sel])
	label("每站 %.2f 秒"%(g.dragon_period()/Score.SPEED[speed]),170,475,18,CREAM)
	action(R(362,457,116,36),"rest","休息" if s.enabled[sel] else "归队",0 if s.enabled[sel] else 3,18)
	for i in 4:
		var locked=Score.RANK[i]>g.tempo_rank
		action(R(103+i*96,499,87,38),"speed:"+str(i),"×"+String.num(Score.SPEED[i],1),4 if locked else (3 if speed==i else 0),18)
	var cue=s.cues[sel]
	label("出发  "+Score.cue_text(cue),105,562,19,HONEY)
	label("%.2f 秒"%(cue*g.dragon_period()/Score.BEAT),353,562,16,CLOUD,2)
	action(R(366,545,112,33),"reset_cue","即刻出发",0,16)
	for j in 4:
		var k=[-6,-1,1,6][j]
		action(R(103+j*96,584,87,38),"cue:"+str(k),["- 1 拍","- 1/6","+ 1/6","+ 1 拍"][j],0,17)
	var note="购买立即生效，其余改动回车保存。"
	if not s.enabled[sel]:note="休息时保留乐谱，点击归队恢复。"
	elif s.shadow[sel]>=0:note="与"+Score.NAMES[s.shadow[sel]]+"完全重合，只算一条龙。"
	elif over=="stagger":note="每隔半拍出发，重合时自动微调。"
	elif over.begins_with("cue:"):note="可延后 0 至 12 拍，最细调到 1/6 拍。"
	elif over=="license":note="首次解锁半速和 1.5 倍速，再解锁 2 倍速。"
	elif s.count==10:note="十全十美 · 花火压轴多放十朵彩焰。"
	label(note,291,646,17,RED if s.shadow[sel]>=0 else CLOUD,1)

func _keys(g,s):
	var sel=s.selection
	var path=s.effective[sel]
	label(Score.NAMES[sel]+"谱",520,170,22,Score.COLORS[sel])
	var borrowed=0
	for i in path.size():
		if path[i]!=s.paths[sel][i]:borrowed+=1
	var count="原谱 %d 站 · %d 站借道"%[path.size(),borrowed] if borrowed else "已连 %d / %d 站"%[path.size(),g.site_total()]
	label(count,609,170,17,CREAM)
	action(R(810,148,109,43),"tuner","选音中" if s.tune_mode else "调音",3 if s.tune_mode else 0,18)
	action(R(930,148,131,43),"seven","补齐七声",3,18)
	action(R(1072,148,163,43),"join","一键全连",2,20)
	action(R(1246,148,100,43),"undo","撤销",0,17)
	action(R(1357,148,137,43),"clear","清空本路",0,17)
	for w in 5:
		var x=519+w*197
		var active=w<g.districts
		var color=WARD_COLORS[w] if active else C("85929a")
		label(Town.WARDS[w]+" · "+Score.TIMBRE[w],x+93,211,18,color,1)
		if not active:
			panel(R(x,230,185,207),C("0b1722"),C("354551"),11)
			icon(V(x+92,307),0,19,color)
			label("繁华 "+Town.pretty(Town.GOALS[w]),x+92,356,18,CLOUD,1)
			label("开坊得三音",x+92,394,17,color,1)
			continue
		for r in 7:
			var y=229+r*30
			var rect=R(x,y,185,27)
			var slot=w*2+(r-3)%2
			if r>=3 and g.lots[slot]<0:
				if r<5:action(rect,"vacant:"+str(slot),"+ 营造"+("西址" if r==3 else "东址"),4,15)
				else:label(("西铃" if r==5 else "东铃")+" · 落成解锁",x+92,y+13,15,C("748e99"),1)
				continue
			var site=w*3+r if r<3 else (Score.hall(slot,g.lots[slot]) if r<5 else Score.BELLS+slot)
			var id="pad:"+str(site)
			var step=path.find(site)
			var fill=C("122837") if step<0 else C("112631").lerp(color,.125)
			if over==id:fill=fill.lightened(.12)
			if s.lit.has(site):fill=fill.lerp(color,.54)
			panel(rect,fill,color if step>=0 or over==id else C("51626b"),6)
			if r>=5:diamond(V(x+15,y+14),4,color,1.5)
			else:icon(V(x+15,y+14),site%3,8,color)
			label(Score.title(site),x+30,y+13,16,CLOUD)
			label(Score.tone(s.pitches[site]),x+115,y+13,16,CREAM,1)
			if step>=0:
				draw_circle(V(x+165,y+13),10.6,color)
				label(str(step+1),x+165,y+13,14,INK,1)
			buttons.append([rect,id])
	for j in 3:
		var x=519+j*329
		var site=Score.BRIDGE+j
		var rect=R(x,445,317,41)
		var id="pad:"+str(site)
		var active=g.districts>Score.BANK[j]
		var step=path.find(site)
		var col=HONEY if active else CLOUD
		var fill=C("333329") if step>=0 else C("152632")
		if over==id or s.lit.has(site):fill=fill.lightened(.17)
		panel(rect,fill,col if step>=0 else C("72644f"),8)
		label(Score.title(site)+" · "+Score.instrument(site),x+15,465,17,col)
		if active:
			var note=s.pitches[site]
			label(Score.tone(note)+"  %.1f 秒"%Score.hold_seconds(note),x+215,465,16,CREAM,1)
			buttons.append([rect,id])
		else:label(Town.WARDS[Score.BANK[j]]+"开放",x+241,465,16,CLOUD,1)
		if step>=0:
			draw_circle(V(x+295,465),11,col)
			label(str(step+1),x+295,465,14,INK,1)

func _roll(s):
	var sel=s.selection
	var path=s.effective[sel]
	var tint=Score.COLORS[sel]
	var playhead=Score.position(s.cursor,s.speeds[sel],s.cues[sel])
	var index=floori(playhead)%path.size() if s.listening and playhead>=0 and not s.voices[sel].is_empty() else -1
	label("巡游顺序",520,506,19,CREAM)
	label("拖动换序，点按移除   ·   上点高音，下点低音",622,506,16,CLOUD)
	diamond(V(1082,506),5,RED)
	label("撞音",1096,506,16,RED)
	diamond(V(1166,506),5,HONEY)
	label("大跳",1180,506,16,HONEY)
	label("每龙 3 至 38 站",1491,506,16,CLOUD,2)
	panel(R(519,524,974,130),C("061723"),C("354e59"),11)
	for j in 4:line(V(533,550+j*18),V(1478,550+j*18),C("28404a"))
	var previous=Vector2.ZERO
	var columns=maxi(15,path.size())
	var width=960./columns
	for i in columns:
		var x=526+(i+.5)*width
		var rect=R(x-width*.49,528,width*.98,121)
		if i>=path.size():
			label(str(i+1),x,561,17,C("5b7380"),1)
			continue
		var site=path[i]
		var id="bar:"+str(i)
		var hit=over==id or s.dragging==i
		var col=WARD_COLORS[Score.ward(site)]
		var status=0 if s.grade.marks[sel].is_empty() else s.grade.marks[sel][i]
		var midi=s.pitches[site]
		var p=V(x,605-(midi-50)*1.62)
		if index==i or hit:panel(rect,C(tint,.18),tint,8)
		if i>0:line(previous,p,C(tint,.67),2.1)
		previous=p
		if index==i:glow(p,50.,tint)
		draw_circle(p,11,col)
		label(str(i+1),x,p.y,14,INK,1)
		line(p+V(0,11),V(x,617),C(col,.53))
		label(Score.tone(midi,true),x,632,16,col,1)
		if midi<62 or midi>=74:draw_circle(V(x,644 if midi<62 else 620),1.85,col)
		if status:diamond(V(x,531),3.5,RED if status==2 else HONEY)
		buttons.append([rect,id])
	if path.is_empty():label("按喜欢的顺序点上方地点，或按住鼠标一路划过。",1006,621,18,MINT,1)

func _judges(g,s):
	var grade=s.grade
	var col=HONEY if grade.total<85 else MINT
	panel(R(101,675,1398,154),C("112c38"),C("7d755c"),14)
	label("合奏评分",131,708,20,CREAM)
	label(str(grade.total) if s.ready else "—",172,759,57,col,1)
	label("巡游 ×%.2f"%Score.multiplier(grade.total) if s.ready else "待成曲",172,806,18,col,1)
	line(V(252,696),V(252,809),C("50636b"))
	for i in 4:
		var value=[grade.melody,grade.harmony,grade.rhythm,grade.variety][i]
		var cap=[40,30,15,15][i]
		var x=278+i*151
		label("%s %d/%d"%[["旋律","和声","节拍","丰富"][i],value,cap],x,707,18,CREAM)
		bar(R(x,725,125,4),float(value)/cap,MINT if value>=cap*.8 else HONEY)
	var msg=grade.hint
	if not s.ready:msg="每条龙都要连够 3 站。换条龙看看，或一键全连。"
	if s.report_left>0:msg=s.report
	elif over=="seven":msg="把已开街坊按七声重新定音。每坊两座建筑、两串檐铃，正好凑齐七音。"
	elif over=="join":msg="为全部灯龙重编灯路，尽量错开撞音。保留音高、步速和出发时机。"
	elif over.begins_with("pad:"):
		var target=over.get_slice(":",1).to_int()
		msg=Score.title(target)+" · "+Score.instrument(target)+" · "+Score.tone(s.pitches[target])+"    左键写入或试听，右键调音。"
	elif over.begins_with("bar:"):
		var idx=over.get_slice(":",1).to_int()
		if idx<s.effective[s.selection].size():
			var site=s.effective[s.selection][idx]
			var row=grade.marks[s.selection]
			var where=Town.WARDS[Score.ward(site)]+Score.title(site)
			var status="未单独出奏" if row.is_empty() else ["顺畅","跳进较大","有不和谐的同拍音"][row[idx]]
			msg="第 %d 站 · %s · %s · %s · %s"%[idx+1,where,Score.instrument(site),Score.tone(s.pitches[site]),status]
	elif s.shadow.has(s.selection) or s.shadow[s.selection]>=0:msg="同速、同路、同位置只算一条龙。调整出发时机或步速，让它们分开。"
	label(msg,278,757,18,HONEY if s.report_left>0 else CREAM)
	var tip="预计巡游 %s → %s / 秒   ·   其中评分多赚 %s / 秒"%[Town.pretty(g.auto_per_sec()),Town.pretty(s.projected),Town.pretty(s.point_gain)]
	label(tip if s.ready else "谱子尚未写完  ·  Esc 放弃修改",278,799,19,MINT)
	action(R(1052,697,195,69),"preview","停止试听" if s.listening else "试听合奏",3 if s.ready else 4,21)
	action(R(1262,697,214,69),"apply","保存巡游",1 if s.ready else 4,22)
	label("空格试听  ·  回车保存  ·  Esc 放弃改谱",1262,799,17,CLOUD,1)

func _tuner(s):
	buttons.clear()
	var site=s.tuning
	var midi=s.sample
	draw_rect(FULL,C("030912d5"))
	panel(R(208,159,1184,581),C("0c2331"),GOLD,21,2)
	label("为地点调音",255,218,34,HONEY)
	var where=Town.WARDS[Score.ward(site)]+" · "+Score.title(site)+" · "+Score.instrument(site)
	label(where,486,221,23,CREAM)
	action(R(1264,193,80,47),"cancel","×",0,25)
	var info="长音约 %.1f 秒"%Score.hold_seconds(midi) if site>=Score.BRIDGE else "所有灯龙共用"
	label("点一下试听    /    亮格是七声，暗格是升音    /    "+info,255,276,19,CLOUD)
	for octave in 3:
		var y=312+octave*89
		label(["低","中","高"][octave]+"音",256,y+39,20,HONEY)
		for pitch in 12:
			var note=50+octave*12+pitch
			var x=332+pitch*85
			var id="sample:"+str(note)
			var chosen=note==midi
			var plain=pitch in Score.SCALE
			var fill=C("1b4150") if plain else C("071926")
			var rect=R(x,y,77,80)
			if id==over:fill=fill.lightened(.1)
			panel(rect,HONEY if chosen else fill,CREAM if chosen else (C("638087") if plain else C("314b58")),9)
			label(Score.NUMBERS[pitch],x+38,y+24,22,INK if chosen else CREAM,1)
			label(Score.LABELS[pitch],x+38,y+56,17,INK if chosen else CLOUD,1)
			buttons.append([rect,id])
	label("原音  "+Score.tone(s.pitches[site])+"    →    "+Score.tone(midi),257,625,24,MINT)
	label("空格重听，Esc 取消。返回乐谱后，回车保存整份合奏。",257,681,18,CLOUD)
	action(R(841,605,211,72),"sample:"+str(s.pitches[site]),"重听原音",0,21)
	action(R(1072,605,269,72),"accept","用这个音 · 回车",1,21)

func _build(g):
	var city=game.city
	var slot=city.preview_slot
	var kind=city.preview_kind
	var ward=slot/2
	var current=g.lots[slot]
	var site=Score.hall(slot,kind)
	var linked=g.route.has(Score.hall(slot,current)) and current>=0
	mist(V(0,0),V(0,205),C("030e1bfa"),C("030e1b00"))
	panel(R(31,25,1538,87),NIGHT,GOLD,13)
	label("坊 间 营 造",65,68,39,HONEY,0,BRUSH)
	label("点地块选址，选建筑看实景、听新音。每坊能建两座。",338,68,20,CREAM)
	icon(V(1050,68),0,20,HONEY)
	label(Town.pretty(g.cash)+" 灯火",1081,68,22,HONEY)
	action(R(1351,40,195,57),"close","返回 · Esc",0,20)
	for i in g.districts*2:
		var p=city.lot_pins[i]
		var id="lot:"+str(i)
		var selected=slot==i
		var text=Town.WARDS[i/2]+" · "+("西" if i%2==0 else "东")
		var tint=WARD_COLORS[i/2]
		var r=R(p-V(79,22),V(158,44))
		var end=city.camera.unproject_position(city.terraces[i])
		if selected:
			var ring=PackedVector2Array()
			for j in 49:
				var a=TAU*j/48
				ring.append(end+V(cos(a)*2.67,sin(a)*1.47)*1600./city.dims)
			draw_polyline(ring,HONEY,2.4,true)
			glow(end,110,C(HONEY,.29))
		else:line(p,end,C(tint,.6),1.4)
		buttons.append([R(end-V(42,32),V(84,60)),id])
		panel(r,C("f5cd84") if selected else (C("195052") if id==over else NIGHT),CREAM if selected else tint,10,2)
		label(("+" if g.lots[i]<0 else "•")+" "+text,p.x,p.y,19,INK if selected else CREAM,1)
		buttons.append([r,id])
	panel(R(27,666,1546,213),C("0a1d2bfa"),GOLD,15)
	var current_name="空地" if current<0 else Score.HALLS[current]
	var head=Town.WARDS[ward]+" · "+("西址" if slot%2==0 else "东址")+"   /   "+current_name+"    ·    "+Score.TIMBRE[ward]+"  "+Score.tone(g.design_pitch(slot))+"   +   檐铃 "+Score.tone(g.pitches[Score.BELLS+slot])
	label(head,57,703,22,WARD_COLORS[ward])
	var hint="每座楼添两音，单站灯火 ×1.8。按 R 可自由调音。"
	if game.build_message!="":hint=game.build_message
	label(hint,1544,703,20,RED if game.build_message!="" else CREAM,2)
	for k in 3:
		var x=52+317*k
		var r=R(x,736,304,115)
		var used=g.lots[slot^1]==k
		var id="design:"+str(k)
		var c=ROLES[k] if not used else CLOUD
		panel(r,C("244445") if kind==k else (C("18394a") if id==over else NIGHT),c if kind==k else C("506577"),11,2)
		icon(V(x+39,771),k,19,c)
		label(str(k+1)+"  "+Score.HALLS[k],x+74,770,23,c)
		label(["回声","泛音","鼓点"][k],x+279,770,19,CREAM,2)
		var desc="随"+Town.SITES[k]+"升级  ·  每站 +"+Town.pretty(g.key_value(Score.hall(slot,k))*g.bonus(g.levels))
		label("另一块地已建" if used else desc,x+152,819,18,CLOUD,1)
		buttons.append([r,id])
	if linked or g.route.is_empty():
		label("改建会保留原谱位置" if linked else "先办灯会可解锁巡游",1141,793,19,MINT,1)
	else:
		action(R(1013,758,246,69),"link","接入金鳞灯路 · "+("是" if game.link_hall else "否"),3 if game.link_hall else 0,18)
	var buy="建造 · "+Town.pretty(g.build_fee(slot))+" 灯火" if current<0 else ("已落成" if current==kind else "免费改建")
	action(R(1274,758,271,69),"place",buy,1 if kind!=current and g.cash>=g.build_fee(slot) else 4,20)
