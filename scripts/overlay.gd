extends "res://scripts/music_sheet.gd"

const NUM = ["一","二","三","四","五"]
const UP = ["添彩灯","开画舫","请戏班"]
const HOT = ["Z","X","C"]
const CREW = ["扎灯","送灯","开戏"]
const SEASONS = ["春风入巷","两岸相逢","霞满长街","灯市如昼","万家团圆"]

func step(dt: float):
	advance(dt)

func _draw():
	buttons.clear()
	var g = game.g
	var city = game.city
	_aura()
	if game.page in ["studio","build"]:
		if game.page=="studio":_studio(g)
		else:_build(g)
		if game.save_warn:label("存档写入失败",800,22,18,RED,1)
		return
	if city.title:_lanterns()
	if game.mode=="title":
		_title(g)
	elif game.mode=="ending":
		_fireworks()
		_ending(g)
	elif game.photo:
		_photo(g)
	else:
		_traces(g,city.picks)
		_fireworks()
		if g.ceremony>=0:
			_ritual(g,city.picks)
		else:
			_numbers(city.picks)
			_map(g,city.picks)
			_top(g)
			_deck(g)
	if game.page!="":
		buttons.clear()
		_sheet(g)
	if game.save_warn:
		label("未能写入存档，请检查磁盘权限",800,28,20,RED,1,BODY,4)

func _title(g):
	mist(V(0,0),V(910,0),C("05101bf5"),C("06111d00"))
	mist(V(0,900),V(0,-200),C("021022ac"),C("030c1700"))
	rule(126,128,59)
	rule(126,411,59)
	label("云 津  ·  十 全 十 美",299,124,20,HONEY,1)
	var y=260.+sin(t*.9)*3.
	for pair in [["万",198,0],["家",350,-6],["灯",253,138],["火",404,132]]:
		var x=pair[1]
		var pos=pair[2]+y
		label(pair[0],x+4,pos+6,169,C("0a1019c1"),1,BRUSH)
		label(pair[0],x,pos,169,CREAM if pair[2]<100 else HONEY,1,BRUSH)
	seal(V(492,283),"岁时",20)
	label("一盏入江，山城不夜",303,506,27,CREAM,1,BRUSH,2)
	var continuing=game.has_save
	action(R(117,570,377,76),"begin","续  旧  梦" if continuing else "点  第  一  盏  灯",1,28)
	if continuing:
		label("第 %d 年  ·  %s  ·  繁华 %s"%[g.year,Town.WARDS[g.districts-1],Town.pretty(g.total)],305,667,18,CLOUD,1)
		if game.migrating:label("已找到旧城  ·  入城后另存为十龙版进度",305,793,17,MINT,1)
	var sy = 700 if continuing else 676
	action(R(117,sy,180,57),"help","灯 市 小 记",0,20)
	action(R(314,sy,180,57),"pause","设     置",0,20)
	action(R(1452,815,107,48),"quit","退出",0,19)
	label("回车入城   /   F11 全屏",117,842,17,C("adc3c5"))

func _map(g,pins):
	for i in g.districts*3:
		var pos: Vector2=pins[i]
		if pos.y<119 or pos.y>674 or pos.x<20 or pos.x>1580:continue
		var k = i%3
		var selected = game.focus==i/3
		var need = k==g.trail.size()
		var hot = over=="site:"+str(i)
		var guide = need and (selected or g.record or g.has_note(0,1) and hot)
		var col: Color=ROLES[k]
		var large=g.districts==1
		var span = 135 if large else (132 if selected else 106)
		var r = R(pos-V(span*.5,24),V(span,48)) if selected else R(pos-V(span*.5,20),V(span,40))
		line(pos+V(0,16),pos+V(0,41),C(col,.95),1.8)
		diamond(pos+V(0,40),5.3,col)
		if guide:
			glow(pos,103.,C(col,.42))
			panel(r.grow(4.5+sin(t*4)*1.7),Color.TRANSPARENT,C(col,.61),14)
		panel(r,C("143a46fa") if hot else C("081c2cef"),CREAM if hot else (col if guide or selected else C(col,.56)),11,2 if guide or hot else 1)
		var marker = r.position.x+18
		if not large:
			var lit = g.visits[i/3]>=Town.NEED[i/3]
			draw_circle(V(marker,pos.y),12,STAMP if lit else C("304856"))
			label(NUM[i/3],marker,pos.y,16,CREAM,1)
			marker+=26
		icon(V(marker,pos.y),k,14 if large else 10,col)
		label(Town.SITES[k],marker+(22 if large else 14),pos.y,24 if large else (21 if selected else 19),CREAM)
		if selected:
			var xp = r.end.x-14 if not large else r.end.x-21
			label(str(k+1),xp,pos.y,17,col,1)
		if guide:
			var p = pos - V(0,38+3*sin(t*4))
			poly([p+V(-7,-3),p+V(7,-3),p+V(0,5)],col)
	for slot in g.districts*2:
		var kind=g.lots[slot]
		if kind<0:
			var stone=game.city.camera.unproject_position(game.city.terraces[slot])
			if stone.y>152 and stone.y<660 and stone.x>65 and stone.x<1535:
				var rect=R(stone-V(38,19),V(76,38))
				if rect.has_point(game.pointer) and not g.route.is_empty() and game.hold=="":
					action(rect,"vacant:"+str(slot),"+ 营造",3,16)
			continue
		var site=Score.hall(slot,kind)
		var p=pins[site]
		if p.y<119 or p.y>670 or p.x<20 or p.x>1580:continue
		var id="site:"+str(site)
		var r=R(p-V(49,17),V(98,34))
		var tone=WARD_COLORS[slot/2]
		panel(r,C("225653") if id==over else C("102334f5"),tone,9)
		icon(p-V(33,0),kind,9,ROLES[kind])
		label(Score.HALLS[kind],p.x+9,p.y,17,tone,1)
		buttons.append([r,id])
	for j in 3:
		if g.districts<=Score.BANK[j]:continue
		var site=Score.BRIDGE+j
		var p=pins[site]-V(0,25)
		if p.y<130 or p.y>677 or p.x<67 or p.x>1533:continue
		var id="bridge:"+str(site)
		var box=R(p-V(64,16),V(128,32))
		var hot=over==id or game.city.beats[site]>.14
		line(p+V(0,16),p+V(0,29),HONEY)
		panel(box,C("73492df5") if hot else C("211e20ec"),HONEY if hot else GOLD,14)
		label(Score.title(site)+" · "+Score.instrument(site),p.x,p.y,16,HONEY,1)
		buttons.append([box,id])

func _top(g):
	mist(Vector2.ZERO,V(0,139),C("06101cef"),C("06101c00"))
	var c = g.districts-1
	panel(R(26,23,369,83),NIGHT,C("94704c"),13)
	glow(V(68,64),66,C("fd802f5e"))
	icon(V(68,64),0,25,HONEY)
	label(Town.pretty(g.cash),113,52,33,CREAM)
	label("灯火",365,52,20,HONEY,2)
	var rate = (g.street()+g.auto_per_sec())*g.festival_factor()
	label("常收  +"+(String.num(rate,1) if rate<10 else Town.pretty(rate))+" / 秒",113,86,17,MINT)
	var next = "万灯会" if c==4 else Town.WARDS[c+1]
	var x=487
	panel(R(x,23,626,83),NIGHT,C("967750"),13)
	label(NUM[c]+"  ·  "+Town.WARDS[c],x+24,49,25,CREAM)
	label("今年繁华  "+Town.pretty(g.total)+" / "+Town.pretty(Town.GOALS[c+1]) if not g.won else "上元圆满    第 %d 年"%g.year, x+601,50,19,HONEY,2)
	if g.ready_for_final():
		action(R(x+204,65,218,44),"final","开万灯会  回车",1,20)
	else:
		bar(R(x+24,79,428,8),(g.total-Town.GOALS[c])/(Town.GOALS[c+1]-Town.GOALS[c]),HONEY)
		label("通往 "+next if not g.won else "万家长明",x+601,81,17,CLOUD,2)
	action(R(1156,27,110,54),"book","城志 J",3 if g.districts>1 else 0,20)
	action(R(1276,27,110,54),"homes","家灯 K",3 if g.saved_lights()>0 else 0,20)
	action(R(1396,27,84,54),"home","归位",0,19)
	action(R(1490,27,84,54),"pause","菜单",0,19)
	var ward=game.focus
	var lamps = "家灯已亮" if g.visits[ward]==Town.NEED[ward] else "家灯 %d/%d"%[g.visits[ward],Town.NEED[ward]]
	var move="  Q / E 换坊" if g.districts>1 else ""
	label("第 %d 年  ·  %s  ·  %s%s"%[g.year,Town.WARDS[ward],lamps,move],1564,105,17,CREAM,2,BODY,3)
	if g.ready_for_final() and game.message_left<=0 and game.chapter_time<=0:return
	if game.chapter_time>0:
		var i = game.chapter_id
		panel(R(445,114,710,74),C("091925f5"),GOLD,12)
		label(Town.WARDS[i]+" · 新音色「"+Score.TIMBRE[i]+"」   B 营造  /  R 全连  /  J 乡约",800,134,22,HONEY,1)
		label(Town.STORIES[i],800,166,18,CREAM,1)
	elif game.gift_time>0:
		_tip(Town.WARDS[game.gift_ward]+"送来「"+Town.GIFTS[game.gift_ward]+"」  巡游 ×1.35  ·  按 K 看家书")
	elif game.message_left>0:
		_tip(game.message)
	elif g.fairs==0 and g.touched==0:
		_tip("点亮灯坊，给杏花里送去第一盏灯。" if g.route.is_empty() else "去岁的灯龙已经出发  ·  按 1 2 3 亲手办场灯会")
	elif g.fairs==0 and g.touched>=8:
		_tip(["试着连按 1 → 2 → 3，让灯龙替你巡街。","下一站：渡口（2），再点戏台（3）。","快点戏台（3），让灯龙替你巡街！"][g.trail.size()])
	elif g.fairs==0:
		_tip(["从灯坊起笔，再经过渡口、戏台。也能按 1 2 3。","灯扎好了，趁热交给渡口。","船已靠岸，点戏台开一场灯会！"][g.trail.size()])
	elif g.levels.max()==0 and g.cash>=30:
		_tip("有灯火了！点下方「添彩灯」升级，街上就会挂起花灯。")
	elif g.record:
		_tip("记灯路  ·  "+["从任意灯坊起笔","任选一处渡口","点戏台定下新路线"][g.trail.size()]+"   /   Shift + R 取消")
	elif g.feast>0:
		_tip("%d 坊花火  ·  鼓板伴奏     全城 ×3    %.1f 秒"%[g.districts,g.feast])
	elif g.joy>=g.joy_goal() and g.lanterns_sent==0:
		_tip("心愿已满！按空格放花火，收家灯回礼。")
	elif over.begins_with("site:"):
		var site=over.get_slice(":",1).to_int()
		var w=Score.ward(site)
		var where=Town.WARDS[w]+" · "+Score.title(site)+"   /   "+Score.instrument(site)+" · "+Score.tone(g.pitches[site])
		if g.trail.size()==2 and site%3==2:
			var path=g.trail+[site]
			_tip(where+"    灯会大奖 ×%.2f"%_fair_factor(g,path))
		else:
			var left=Town.NEED[w]-g.visits[w]
			_tip(where+"    "+("再经此办 %d 场灯会，可得「%s」"%[left,Town.GIFTS[w]] if left else "家灯已亮 · "+Town.GIFTS[w]))
	elif over.begins_with("bridge:"):
		_tip("点桥试听长音，按 R 编进灯路。灯龙离桥后，余音仍在。")
	elif g.lots.count(-1)==10 and g.cash>=Score.BUILD_COST[0]:
		_tip("试试按 B 选址，给杏花里添一座有声音的建筑。")
	elif g.idle_time>14.:
		_tip("按 K 看哪一坊还没点亮家灯，再按 R 改巡游路线。" if c>0 and g.saved_lights()<g.districts else "没空点灯？按 J 看城志，换一份适合巡游的乡约。" if c>1 else "按 Z、X、C 升级三业，灯龙也能多收灯火。")
	elif g.districts>=2 and g.saved_lights()<g.districts and g.fairs%5==1:
		_tip("试试到新街坊办灯会。每点亮一盏家灯，灯龙进账 ×1.35。")

func _tip(text: String):
	var w=BODY.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+64.
	panel(R(800-w/2,120,w,48),C("091d2cf2"),C("b39569"),12)
	label(text,800,143,21,CREAM,1)

func _fair_factor(g,path: Array) -> float:
	return 1.28*g.cross(path)*(2.6 if g.has_note(2,1) else 1.)

func _deck(g):
	mist(V(0,900),V(0,-210),C("030d19ff"),C("06142100"))
	var chain = g.chain()
	var route = g.current_route()
	var color = HONEY if g.combo>=6 else CREAM
	var y = 725
	panel(R(26,y-27,362,54),C("081826e7"),C("69827e"),10)
	label("%d 连灯"%g.combo,47,y-3,23,color)
	label("× %.2f"%chain,363,y-3,25,HONEY,2)
	bar(R(43,y+17,324,4),g.timer/(Town.GRACE+(2 if g.has_note(1,0) else 0)),MINT)
	panel(R(407,y-27,674,54),C("081826ee"),C("977353"),11)
	label("记路中" if g.record else ("办灯会" if g.fairs==0 else "第 %s 场"%Town.pretty(g.fairs+1)),426,y,18,RED if g.record else CLOUD)
	for k in 3:
		var x=573+153*k
		var done=g.trail.size()>k
		var now=g.trail.size()==k
		var col=ROLES[k] if done or now else CLOUD
		if now: panel(R(x-11,y-20,114,40),C(col,.13),C(col,.68),8)
		label(str(k+1)+"  "+CREW[k],x,y-1,20,col)
		if done:diamond(V(x+87,y),5,MINT)
		if k!=2:
			line(V(x+114,y),V(x+131,y),GOLD,1.7)
			diamond(V(x+132,y),3,GOLD)
	var shown=g.trail.duplicate()
	if shown.is_empty():shown=g.recent
	elif shown.size()==2:shown.append(game.focus*3+2)
	label("大奖 ×%.2f"%_fair_factor(g,shown),1062,y,17,HONEY,2)
	action(R(1100,y-27,155,54),"build","营造  B",3,20)
	action(R(1265,y-27,152,54),"photo","赏景  Tab",0,18)
	action(R(1427,y-27,147,54),"result" if g.won else "help","上元留念" if g.won else "玩法  H",0,18)
	for k in 3:
		var id = "up:"+str(k)
		var x=26+k*356
		var col = ROLES[k]
		var limit = g.levels[k]>=Town.LIMIT
		var can = g.cash>=g.cost(k) and not limit
		var r=R(x,765,343,112)
		panel(r,C("224252") if over==id else (C("102d3b") if can else NIGHT),col if can else C("527282"),13,2 if can else 1)
		glow(V(x+43,812),52,C(col,.2))
		icon(V(x+44,811),k,22,col)
		label(UP[k],x+82,792,23,CREAM)
		label("Lv."+str(g.levels[k]),x+182,794,17,CLOUD)
		panel(R(x+295,779,31,29),C("ffffff0d"),C("a7b5af91"),6)
		label(HOT[k],x+311,793,16,CLOUD,1)
		var offer=g.next_value(k)
		label("单点 "+Town.pretty(offer[0]) + ("  →  "+Town.pretty(offer[1]) if not limit else ""),x+82,825,17,CLOUD)
		label("圆满" if limit else "升一级 · "+Town.pretty(g.cost(k))+" 灯火",x+82,854,18,col if can else C("9faeab"))
		if not limit:bar(R(x+16,859,52,4),g.cash/g.cost(k),col)
		buttons.append([r,id])
	var rec_id="record" if g.record else "studio"
	var r=R(1100,765,213,112)
	panel(r,C("244757") if over==rec_id else NIGHT,RED if g.record else C("648a89"),12)
	icon(V(1129,796),4,16,MINT)
	label("取消记路" if g.record else "灯龙合奏 R",1156,795,21,CREAM)
	var name="办灯会后可编曲"
	if not route.is_empty():
		name="%d 分 · 巡游 ×%.2f"%[g.music_grade.total,g.music_factor()]
		label("%d 龙  ·  主路 %d 站"%[g.active_count,route.size()],1207,826,17,CLOUD,1)
	label(name if not g.record else "等你画一条新路",1207,851 if not route.is_empty() else 842,17,MINT,1)
	buttons.append([r,rec_id])
	var charged = g.joy>=g.joy_goal() and g.feast<=0
	var v=R(1324,765,250,112)
	panel(v,(C("c34a2b") if charged else C("512e2b")).lightened(.09 if over=="burst" else 0.),HONEY if charged else C("9b6343"),12,2)
	icon(V(1363,806),3,20,HONEY)
	label("%d 坊花火  空格"%g.districts,1394,796,20,CREAM)
	var state = "可燃放" if charged else "%d / %d 心愿"%[g.joy,g.joy_goal()]
	if g.feast>0.:state="还剩 %.1f 秒"%g.feast
	label("进账 ×3 · "+state,1400,833,16,HONEY)
	bar(R(1348,854,201,6),g.joy/g.joy_goal(),HONEY)
	buttons.append([v,"burst"])

func _photo(g):
	if not game.city.old_view:_fireworks()
	if not game.city.old_view and not g.playing.is_empty():
		if game.show_concert:
			_traces(g,game.city.picks)
			var number=0
			for d in g.voices.size():
				var row=g.voices[d]
				if row.is_empty():continue
				var tick=floori(Score.position(g.music_clock,g.tempos[d],g.cues[d]))
				var site=row[posmod(tick,row.size())]
				var tone=Score.COLORS[d]
				var ward=Score.ward(site)
				var y=48+number%5*42
				var x=39 if number<5 else 1245
				number+=1
				panel(R(x,y-18,316,36),C("091523da"),C(tone,.57),10)
				label(Score.NAMES[d],x+16,y,17,tone)
				var place=Score.title(site) if site>=Score.BRIDGE else Town.WARDS[ward]
				var caption=place+" · "+Score.instrument(site)+" · "+Score.tone(g.pitches[site])
				label(caption if tick>=0 else "再等 %.1f 秒"%((g.cues[d]-g.music_clock)*g.dragon_period()/Score.BEAT),x+75,y,17,CREAM)
		action(R(272,811,214,57),"concert","隐去灯龙  M" if game.show_concert else "灯龙合奏  M",0,19)
		var hint="%.1f 秒"%g.feast if g.feast>0 else ("空格" if g.joy>=g.joy_goal() else "%d/%d"%[g.joy,g.joy_goal()])
		action(R(1102,811,221,57),"burst","花火  "+hint,3 if g.joy>=g.joy_goal() else 0,19)
	action(R(45,811,212,57),"memory","重回盛景  V" if game.city.old_view else "追忆旧街  V",0,19)
	action(R(1341,811,213,57),"photo","返回  Tab",0,19)
	var title="初 灯" if game.city.old_view else ("十 全 十 美" if g.active_count==10 and game.show_concert else "今 宵")
	label("云 津   •   "+title,800,80,36,CREAM,1,BRUSH,4)

func _ritual(g,pins):
	var ward: int = Town.FINALE_ORDER[g.ceremony]
	var pos: Vector2 = pins[3*ward+2]
	panel(R(482,26,636,93),NIGHT,GOLD,16)
	label("五 坊 祈 愿    ·    %d / 5"%g.ceremony,800,53,26,HONEY,1)
	label("点亮「"+Town.WARDS[ward]+"」的祈愿灯   /   回车",800,91,22,CREAM,1)
	for j in 5:
		var p = pins[Town.FINALE_ORDER[j]*3+2]
		if j<g.ceremony:
			glow(p,90,C("ffb635aa"))
			icon(p,0,24,HONEY)
		if j>0 and j<=g.ceremony:_path(pins[Town.FINALE_ORDER[j-1]*3+2],p,.78,1.,HONEY)
	glow(pos,126,C("ffb440be"))
	draw_circle(pos,46,C("a33720ec"))
	draw_arc(pos,52.+sin(t*3.)*5,0,TAU,64,HONEY,2.,true)
	icon(pos,0,30,CREAM)
	label(Town.WARDS[ward],pos.x,pos.y+78,27,HONEY,1,BRUSH,4)
	action(R(1336,810,213,52),"cancel_final","暂缓祈愿",0,19)

func _ending(g):
	mist(V(0,900),V(0,-320),C("071423e5"),C("07142300"))
	label("万 家 灯 火",800,694,96,CREAM,1,BRUSH,4)
	label("那年你亲手点亮的第一盏灯，如今已有满城回应。",800,794,27,HONEY,1,BRUSH,3)
	action(R(1370,818,189,52),"skip","上元留念",0,18)

func _sheet(g):
	draw_rect(FULL,C("020c18ad"))
	var book = game.page in ["book","homes"]
	var w=1020. if book else 856.
	var left=800-w*.5
	panel(R(left,69,w,762),C("0b202efc"),GOLD,21,2)
	panel(R(left+10,79,w-20,742),Color.TRANSPARENT,C("c5a57559"),14)
	var heading={"pause":"歇一歇","book":"云津城志","homes":"五坊家灯","help":"灯市小记","success":"上元留念","year":"迎新一岁"}[game.page]
	label(heading,800,136,51,CREAM,1,BRUSH)
	rule(138,549,113)
	rule(138,938,113)
	if game.page!="success": action(R(left+w-91,101,56,48),"close","×",0,27)
	match game.page:
		"book":_book(g,left)
		"homes":_homes(g,left)
		"help":
			var lessons=[
				["灯从何来","点城里的灯坊、渡口、戏台，或按 1、2、3。按住会连点。","依次扎灯、送灯、开戏，办成一场灯会，灯龙会记下首条路。"],
				["留住连灯","按顺序在续时内继续循环，至多 14 连。按住鼠标可划过三家。","连灯倍率与灯会大奖、花火加成相乘。办灯会攒心愿，空格放花火。"],
				["慢慢养城","按 Z、X、C 升级三业。每级单点基础产出 ×1.41，带动日常进账。","花掉灯火不减繁华。第 1、6、13 级挂灯、搭棚、立灯柱。"],
				["十龙合奏","B 造楼添铃，R 编曲，右键调音。三桥奏长音。空格试听，回车开奏。","选龙可调步速、错峰出发或休息。完全重合只算一条。J 乡约，K 家灯。"],
				["赏景与团圆","滚轮缩放，右键拖动，Home 归位。Tab 赏景，V 对照旧街。","繁华达 %s 后亲手放飞五坊的祈愿灯。每 6 秒及退出时自动保存。"%Town.pretty(Town.GOALS[5])]
			]
			for i in lessons.size():
				var y=203+i*105
				var l=lessons[i]
				label(l[0],426,y,23,HONEY)
				label(l[1],426,y+34,19,CREAM)
				label(l[2],426,y+63,19,CLOUD)
			action(R(648,741,304,57),"close","知 道 了",1,21)
		"pause":
			label("上元夜 · "+("城中时光已停驻" if game.mode=="play" else "万家灯火"),800,194,22,CLOUD,1)
			var rows=[
				["背景乐",["关","轻","中","响"][game.music.volume],"music"],
				["灯龙与地点",["关","轻","中","响"][game.music.key_volume],"keys"],
				["音效","开" if game.music.fx else "关","sfx"],
				["画面动效","轻柔" if game.minimal else "丰富","effects"],
				["显示","全屏" if get_window().mode==Window.MODE_FULLSCREEN else "窗口","screen"]]
			for i in rows.size():
				var y=249+i*64
				label(rows[i][0],502,y,24,CREAM)
				action(R(838,y-26,253,53),rows[i][2],rows[i][1],0,20)
			action(R(475,560,309,61),"help","玩法与按键",0)
			action(R(816,560,309,61),"title" if game.mode=="play" else "quit","保存并回到标题" if game.mode=="play" else "退出游戏",0)
			action(R(475,649,650,70),"close","回 到 云 津",1)
			label("音乐与画面设置会随游戏一起保存",800,770,19,CLOUD,1)
		"success":
			label("第 %d 年 • 万灯会"%g.year,800,222,34,HONEY,1,BRUSH)
			label("山河入夜，五坊长明。",800,288,27,CREAM,1)
			for j in 3:
				var x=540+j*260
				label([Town.pretty(g.total),str(g.fairs),str(g.best)][j],x,379,38,HONEY,1)
				label(["繁华","亲办灯会","最高连灯"][j],x,427,20,CLOUD,1)
			label("灯龙替你巡游了 %d 圈，带回 %s 灯火。"%[g.auto_count,Town.pretty(g.auto_total)],800,544,23,MINT,1)
			label("收下 %d 盏家灯，花火回礼共 %s 灯火。"%[g.saved_lights(),Town.pretty(g.gift_total)],800,585,20,HONEY,1)
			label("合奏最高 %d 分  ·  评分额外带来 %s 灯火"%[g.best_score,Town.pretty(g.score_extra)],800,490,20,CREAM,1,BODY,4)
			action(R(468,634,310,71),"stay","留城赏灯",3,23)
			if g.year<13:action(R(822,634,310,71),"year","迎新岁 · 查看",1,23)
			label("可以留城继续经营，随时再来这里",800,758,20,CLOUD,1)
		"year":
			var lines=[
				["辞旧","灯火、繁华、等级、街坊、家灯、心愿和乡约重置。"],
				["留存","保留建筑、灯龙、乐谱、调音、出发设置和圆满次数。"],
				["迎新","新一年的所有进账永久 ×1.35，可逐年叠乘。"],
				["启程","灯龙从开局起自动巡游，未开街坊暂借杏花里。"]]
			for i in lines.size():
				label(lines[i][0],443,249+i*83,25,HONEY)
				label(lines[i][1],533,249+i*83,21,CREAM)
			label("确认后本年进度将被新岁存档替代。",800,612,22,RED,1)
			action(R(459,694,321,66),"close","取消 · 留在今年",0)
			action(R(819,694,321,66),"newyear","确认迎新",1)

func _book(g,left):
	label("乡约可随时切换，分文不取  ·  同一行选一项",800,193,21,CLOUD,1)
	for i in 4:
		var y=229+i*102
		var locked = g.districts<Town.NOTE_AT[i]
		for k in 2:
			var r=R(left+39+478*k,y,464,91)
			var id="tune:"+str(i*2+k)
			var selected=g.has_note(i,k)
			panel(r,C("144342") if selected else (C("203a45") if id==over else C("0d1926")),MINT if selected else C("496274"),11)
			var desc=Town.NOTES[i][k]
			label(desc[0],r.position.x+18,y+27,23,HONEY if not locked else CLOUD)
			label(desc[1],r.position.x+18,y+64,18,CREAM if not locked else CLOUD)
			label("到"+Town.WARDS[i+1]+"解锁" if locked else ("已立约" if selected else "改用"),r.end.x-18,y+27,17,MINT if selected else GOLD,2)
			if not locked:buttons.append([r,id])
	var path = g.current_route()
	label("灯龙巡游",left+44,674,21,HONEY)
	if not path.is_empty():
		label("%d 龙   /   主路 %d 站   /   合奏 %d 分 ×%.2f   /   巡游约收 %s 灯火每秒"%[g.active_count,path.size(),g.music_grade.total,g.music_factor(),Town.pretty(g.auto_per_sec())],left+177,674,19,CREAM)
		label("%s每站 %.2f 秒   ·   跨坊大奖 ×%.2f   ·   R 编曲、请龙和调速"%[Score.NAMES[g.lead_player()],g.dragon_period()/Score.SPEED[g.tempos[g.lead_player()]],g.cross(path)],800,711,19,MINT,1)
	else:label("亲手办一场灯会，就有人替你巡街。",left+177,674,19,CREAM)
	action(R(659,751,282,51),"close","回 到 城 中",1,20)

func _homes(g,left):
	label("每场灯会，沿路各坊进度 +1，灯龙巡游也算。点一行即可选中该坊。",800,193,20,CLOUD,1)
	for i in 5:
		var r=R(left+39,226+89*i,942,80)
		var lit=g.visits[i]>=Town.NEED[i]
		var active=g.districts>i
		var id="select:"+str(i)
		panel(r,C("254658") if over==id else (C("193e40") if lit else C("101d2a")),MINT if lit else C("506477"),12)
		icon(V(left+77,r.get_center().y),0,19,HONEY if lit else CLOUD)
		label(NUM[i]+" · "+Town.WARDS[i],left+112,r.position.y+24,22,HONEY if active else CLOUD)
		label(Town.GIFTS[i],left+284,r.position.y+23,21,CREAM if active else CLOUD)
		label((Town.LETTERS[i] if lit else Town.STORIES[i]) if active else "繁华达到 "+Town.pretty(Town.GOALS[i])+" 后，这一坊的街坊就会来信。",left+112,r.position.y+56,18,CREAM if active else CLOUD)
		label("已点亮" if lit else ("%d / %d 场"%[g.visits[i],Town.NEED[i]] if active else "未开坊"),r.end.x-22,r.position.y+25,19,MINT if lit else CLOUD,2)
		bar(R(r.end.x-150,r.position.y+53,126,6),float(g.visits[i])/Town.NEED[i],HONEY)
		if active:buttons.append([r,id])
	var n=g.saved_lights()
	label("家灯 %d / 5   ·   每盏巡游 ×1.35，合计 ×%.2f   ·   回礼按主路的三站大奖折算"%[n,pow(1.35,n)],800,699,20,HONEY,1)
	label("本次可得回礼  +"+Town.pretty(n*g.answer_value()),800,732,18,MINT,1)
	action(R(659,759,282,48),"close","回 到 城 中",1,20)
