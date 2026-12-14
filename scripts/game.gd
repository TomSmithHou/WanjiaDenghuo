extends Node
const Town = preload("res://scripts/town.gd")
const City = preload("res://scripts/city.gd")
const Overlay = preload("res://scripts/overlay.gd")
const Sound = preload("res://scripts/music.gd")
const Studio = preload("res://scripts/studio.gd")
const SKY_TEXTURE = preload("res://art/sky.png")
var g = Town.new()
var city = City.new()
var ui = Overlay.new()
var music = Sound.new()
var studio = Studio.new()
var mode = "title"
var page = ""
var from_page = ""
var focus = 0
var has_save = false
var minimal = false
var photo = false
var show_concert = true
var clock = 0.0
var save_timer = 0.0
var message = ""
var message_left = 0.0
var chapter_time = 0.0
var chapter_id = 0
var gift_ward = -1
var gift_time = 0.0
var hold = ""
var hold_key = 0
var hold_delay = 0.0
var pointer = Vector2(-1,-1)
var last_visit = -1
var last_tap = -1.0
var end_time = 0.0
var save_warn = false
var archived = false
var migrating = false
var build_message = ""
var link_hall = true

func save_name() -> String:
	return "user://lanterns_ten.dat"

func legacy_name() -> String:
	return "user://lanterns_music.dat" if save_name()=="user://lanterns_ten.dat" else ""

func _ready():
	Engine.max_fps = 60
	get_window().min_size=Vector2i(960,540)
	get_tree().auto_accept_quit=false
	var bg = CanvasLayer.new()
	bg.layer = -5
	add_child(bg)
	var backdrop = TextureRect.new()
	backdrop.texture = SKY_TEXTURE
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.size=Vector2(1600,900)
	bg.add_child(backdrop)
	add_child(city)
	city.init_world()
	add_child(music)
	_load_game()
	var screen = CanvasLayer.new()
	screen.layer = 3
	add_child(screen)
	ui.game = self
	screen.add_child(ui)
	g.harvest.connect(_harvest)
	g.sounded.connect(_sound_key)
	g.rocket.connect(ui.launch)
	g.backing.connect(func(beat,midi):music.festival(beat,midi,g.districts))
	g.ward_opened.connect(_unlock)
	g.event.connect(say)
	g.keepsake.connect(_keepsake)
	g.answer.connect(ui.response)
	g.finished.connect(_finish)
	city.step(0.0,g,false)

func _load_game():
	var candidates=[save_name(),save_name()+".bak"]
	if legacy_name()!="":candidates.append_array([legacy_name(),legacy_name()+".bak"])
	if save_name()=="user://lanterns_ten.dat":candidates.append_array(["user://lanterns.dat","user://lanterns.dat.bak"])
	for file in candidates:
		if not FileAccess.file_exists(file): continue
		var f = FileAccess.open(file,FileAccess.READ)
		if f==null or f.get_length()<=4:continue
		var d = f.get_var(false)
		f.close()
		if not d is Dictionary or not d.get("city") is Dictionary or not g.load_state(d.city):continue
		music.volume = clampi(d.get("music",2),0,3)
		music.key_volume=clampi(d.get("keys",2),0,3)
		music.fx = d.get("fx",true)
		minimal = d.get("minimal",false)
		focus = clampi(d.get("focus",0),0,g.districts-1)
		has_save=d.get("started",true)
		migrating=file!=save_name() and file!=save_name()+".bak"
		archived = file.ends_with(".bak")
		return

func save_game():
	if migrating and mode=="title":return
	var file = save_name()
	var tmp = file+".tmp"
	var f = FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:
		save_warn=true
		return
	f.store_var({"city":g.state(),"focus":focus,"music":music.volume,"keys":music.key_volume,"fx":music.fx,"minimal":minimal,"started":has_save})
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if ok:
		var dir = DirAccess.open("user://")
		if dir.file_exists(file):
			if archived:
				dir.remove(file)
			else:
				if dir.file_exists(file+".bak"): dir.remove(file+".bak")
				ok = dir.rename(file,file+".bak")==OK
		if ok: ok = dir.rename(tmp,file)==OK
	save_warn = not ok
	if ok:
		archived = false
		migrating=false
	save_timer=0.0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		_close()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release()
		city.drag=false
		if has_save and mode=="play": save_game()
	elif what==NOTIFICATION_WM_MOUSE_EXIT and is_node_ready():
		if hold_key==0:_release()
		studio.release()
		pointer=Vector2(-1,-1)
		city.drag=false

func _close():
	save_game()
	for player in music.layers+music.voices+music.instruments+music.sustain:
		player.stop()
	get_tree().quit()

func say(text: String,duration=3.2):
	message=text
	message_left=duration

func _keepsake(i: int):
	gift_time=4.6
	gift_ward=i
	for k in 3:city.pulse(i*3+k,.96)
	music.fanfare()
	ui.dazzle(3)
	save_timer=6.

func _unlock(i: int):
	chapter_id=i
	chapter_time=5.6
	city.home()
	music.fanfare()
	ui.dazzle(4)
	save_timer=6.0

func _sound_key(d: int,i: int):
	music.strike(i,g.pitches[i],g.active_count)
	if not minimal:ui.waves.append([i,0.,Town.Score.COLORS[d]])

func _harvest(i: int,amount: float,kind: String):
	var auto = kind=="dragon"
	city.pulse(i,.53 if auto and i<Town.Score.BRIDGE else 1.)
	if not auto:
		music.strike(i,g.pitches[i],g.active_count)
		if last_visit>=0 and last_visit!=i and clock-last_tap<7:
			ui.thread(last_visit,i)
		last_visit=i
		last_tap=clock
	if kind=="fair":
		ui.spark_fair(i)
	ui.gain(i,amount,kind)

func _finish():
	mode="ending"
	end_time=0
	music.fanfare()
	city.set_title(true)
	ui.clear_fx()
	ui.dazzle(18)
	_release()
	save_game()

func _release():
	hold=""
	hold_key=0
	hold_delay=0
	studio.release()

func _hold(id: String,keycode=0):
	_release()
	if id.begins_with("site:") or id.begins_with("up:"):
		hold=id
		hold_key=keycode
		hold_delay=.47
	activate(id)

func open_panel(which: String):
	_release()
	city.drag=false
	if page=="studio":studio.stop()
	if page=="build":city.preview_slot=-1
	if which=="studio":studio.begin(g,music)
	page=which

func _lot(slot: int):
	if slot<0 or slot>=g.districts*2:return
	city.preview_slot=slot
	city.preview_kind=g.lots[slot] if g.lots[slot]>=0 else (1 if g.lots[slot^1]==0 else 0)
	build_message=""
	music.strike(Town.Score.hall(slot,city.preview_kind),g.design_pitch(slot))

func _open_build(slot: int):
	if g.ceremony>=0 or mode!="play":return
	if page=="studio" and studio.changed():
		studio.tell("先回车保存这份谱子，再按 B 营造。")
		return
	open_panel("build")
	city.home()
	city.ready_cam=false
	link_hall=not g.route.is_empty()
	_lot(slot)

func _place():
	var slot=city.preview_slot
	var kind=city.preview_kind
	var site=Town.Score.hall(slot,kind)
	if g.lots[slot]==kind:
		build_message="这座建筑已落成。选另一种样式可免费改建。"
	elif g.lots[slot^1]==kind:
		build_message="同一坊内不能重复建造，换一个音吧。"
	elif not g.build(slot,kind,link_hall):
		build_message="还需 "+Town.pretty(ceil(g.build_fee(slot)-g.cash))+" 灯火"
	else:
		focus=slot/2
		open_panel("")
		chapter_time=0.
		gift_time=0.
		city.pulse(site,1.35)
		ui.upgrade(site)
		music.strike(site,g.pitches[site])
		var next="先按 1 2 3 解锁灯龙" if g.route.is_empty() else ("已接入金鳞灯路 · R 试听" if g.route.has(site) else "按 R 编入灯路")
		say(Town.WARDS[focus]+" · "+Town.Score.HALLS[kind]+"落成！"+next)
		save_game()

func _return():
	if page=="studio" and studio.tuning>=0:
		studio.finish_tuner(false)
	elif page=="year":
		open_panel("success")
	elif page=="help" and from_page=="pause":
		from_page=""
		open_panel("pause")
	elif page=="success":
		activate("stay")
	elif page!="":
		open_panel("")
	elif photo:
		activate("photo")
	elif mode=="ending":
		open_panel("success")
	else:
		open_panel("pause")

func activate(id: String,repeating=false):
	if id=="": return
	var k = id.get_slice(":",1).to_int() if ":" in id else 0
	var cmd = id.get_slice(":",0)
	if cmd=="build" or cmd=="vacant":
		_open_build(k if cmd=="vacant" else g.next_lot(focus))
		return
	if page=="build" and cmd!="screen":
		match cmd:
			"close":_return()
			"lot":_lot(k)
			"design":
				if g.lots[city.preview_slot^1]==k:
					build_message="同一坊内不能重复建造，换一个音吧。"
				else:
					city.preview_kind=k
					build_message=""
					music.strike(Town.Score.hall(city.preview_slot,k),g.design_pitch(city.preview_slot))
			"link":link_hall=not link_hall
			"place":_place()
		return
	if page=="studio" and cmd!="screen":
		match cmd:
			"close":_return()
			"hire","license":
				if studio.purchase(cmd=="hire"):save_game()
			"apply":
				if studio.ready and g.arrange(studio.paths,studio.speeds,studio.cues,studio.enabled,studio.pitches):
					open_panel("")
					var team="十全十美" if g.active_count==10 else "%d 条灯龙启程"%g.active_count
					say("合奏 %d 分  ·  巡游 ×%.2f  ·  %s"%[g.music_grade.total,g.music_factor(),team])
					save_game()
				else:studio.tell("每条龙要连至少 3 个不同地点，或试试一键全连。")
			"keys":
				music.key_volume=(music.key_volume+1)%4
				studio.stop()
				var note=studio.effective[studio.selection].front() if not studio.effective[studio.selection].is_empty() else 0
				music.strike(note,studio.pitches[note])
			_:studio.command(cmd,k)
		return
	if cmd=="bridge":
		music.strike(k,g.pitches[k])
		city.pulse(k)
		ui.upgrade(k)
		say("%s · %s  %s     长音 %.1f 秒   /   按 R 编进灯路"%[Town.Score.title(k),Town.Score.instrument(k),Town.Score.tone(g.pitches[k]),Town.Score.hold_seconds(g.pitches[k])])
		return
	if cmd == "site":
		if mode!="play" or page!="" or photo: return
		if g.ceremony>=0:
			if g.wish(k/3):
				city.pulse(k,1.5)
				ui.dazzle(2)
				music.note(k/3+4)
				_release()
			return
		if g.visit(k):
			focus=Town.Score.ward(k)
		return
	if cmd == "up":
		if mode!="play" or page!="" or g.ceremony>=0:return
		if g.improve(k):
			for j in g.districts: city.pulse(j*3+k,.95)
			music.note(k+5)
			if g.levels[k] in [1,6,13]:
				say(["街上挂起了新灯笼","街口搭起了彩棚","百福灯柱落成"][ [1,6,13].find(g.levels[k])] + " · "+Town.SITES[k])
			ui.upgrade(focus*3+k)
			save_timer=6.0
		elif not repeating:
			say("这门手艺已圆满" if g.levels[k]>=Town.LIMIT else "再收 "+Town.pretty(ceil(g.cost(k)-g.cash))+" 灯火可升一级",1.6)
		return
	if not repeating: music.note(4,true)
	match cmd:
		"begin":
			has_save=true
			mode="play"
			city.set_title(false)
			ui.clear_fx()
			if migrating and not g.route.is_empty():say("旧梦已续  ·  按 R 加入三桥长音，安排十龙出发",7.)
			elif archived: say("已从上一份备份接续")
			if g.touched==0:music.fanfare()
			save_game()
		"pause": open_panel("pause")
		"help":
			from_page=page
			open_panel("help")
		"book","homes":
			if mode=="play" and g.ceremony<0:open_panel(cmd)
		"select":
			focus=k
			city.home()
			open_panel("")
			say("已选 "+Town.WARDS[k]+"  ·  按 1 2 3 在这里办灯会",2.3)
		"close":_return()
		"music":music.volume=(music.volume+1)%4
		"keys":
			music.key_volume=(music.key_volume+1)%4
			music.silence_keys()
			music.strike(0,g.pitches[0])
		"sfx":music.fx=not music.fx
		"effects":minimal=not minimal
		"screen":
			var w = get_window()
			w.mode=Window.MODE_FULLSCREEN if w.mode!=Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
		"quit":_close()
		"title":
			save_game()
			open_panel("")
			mode="title"
			chapter_time=0
			gift_time=0
			message_left=0
			last_visit=-1
			city.set_title(true)
			ui.clear_fx()
		"tune":
			if g.tune(k/2,k%2):save_timer=6.
		"studio","record":
			if g.route.is_empty():
				say("先按 1 → 2 → 3 办一场灯会，解锁灯龙合奏。")
			elif cmd=="studio":
				open_panel("studio")
			else:
				g.record_next()
				say("从任意灯坊开始，依次选渡口、戏台 · Shift + R 取消" if g.record else "保留原来的巡游路线")
		"burst":
			if g.burst():
				if g.active_count==10:say("十全十美  ·  十龙压轴，十色连焰")
			elif g.feast>0.:
				say("花火正盛  ·  还有 %.1f 秒"%g.feast,1.4)
			else:say("办一场灯会得 1 颗心愿，灯龙办会也能积攒",2.4)
		"focus":
			focus=posmod(focus+k,g.districts)
			city.home()
			say("落笔处 · "+Town.WARDS[focus],1.4)
		"home":city.home()
		"photo":
			photo=not photo
			city.old_view=false
			_release()
		"memory":city.old_view=not city.old_view
		"concert":show_concert=not show_concert
		"final":
			if g.ready_for_final():
				_release()
				city.home()
				g.start_final()
				chapter_time=0
				gift_time=0
				message_left=0
				ui.clear_fx()
				music.fanfare()
				save_game()
		"cancel_final":
			g.ceremony=-1
			save_game()
		"skip":open_panel("success")
		"result":open_panel("success")
		"stay":
			mode="play"
			city.set_title(false)
			open_panel("")
			ui.clear_fx()
		"year":open_panel("year")
		"newyear":
			if g.next_year():
				focus=0
				last_visit=-1
				activate("stay")
				say("新岁第一灯 · 灯龙已记住去岁的路",4.0)
				music.fanfare()
				save_game()

func hit(where: Vector2) -> String:
	var key = ui.button_at(where)
	if key!="" or page!="" or mode!="play" or photo:return key
	if g.ceremony>=0:
		var id = g.FINALE_ORDER[g.ceremony]*3+2
		if where.distance_to(city.picks[id])<82:return "site:"+str(id)
		return ""
	if where.y>734 or where.y<116:return ""
	var i = city.site_at(where,g.districts*3)
	return "site:"+str(i) if i>=0 else ""

func _input(e):
	if not is_node_ready():return
	if e is InputEventMouse:pointer=e.position
	if e is InputEventMouseButton:
		if page=="studio" and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
			var pad=hit(e.position)
			if pad.begins_with("pad:"):studio.open_tuner(pad.get_slice(":",1).to_int())
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: _hold(hit(e.position))
			elif page=="studio":
				var id=hit(e.position)
				if id.begins_with("bar:"):studio.drop(id.get_slice(":",1).to_int())
				studio.release()
			elif hold_key==0: _release()
		elif mode=="play" and page=="" and g.ceremony<0:
			if e.button_index==MOUSE_BUTTON_RIGHT:city.drag=e.pressed
			if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				city.zoom_at(.89 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1236,e.position)
	elif e is InputEventMouseMotion:
		if page=="studio" and studio.held_key>=0:
			var id=hit(e.position)
			if id.begins_with("pad:"):
				var key=id.get_slice(":",1).to_int()
				if studio.held_key!=key:
					studio.held_key=key
					studio.pad(key)
			return
		if city.drag:city.pan(e.relative)
		if hold!="" and hold_key==0:
			var target = hit(e.position)
			if hold.begins_with("site:") and target.begins_with("site:") and target!=hold:
				_hold(target)
			elif hold.begins_with("up:") and target!=hold:
				_release()
	elif e is InputEventKey and not e.echo:
		var key = e.keycode
		if not e.pressed:
			if hold_key==key: _release()
			return
		if key==KEY_ESCAPE: _return()
		elif key==KEY_F11:activate("screen")
		elif page=="build":
			if key==KEY_B:_return()
			elif key==KEY_ENTER:activate("place")
			elif key in [KEY_1,KEY_2,KEY_3]:activate("design:"+str(key-KEY_1))
			elif key in [KEY_Q,KEY_E]:_lot(posmod(city.preview_slot+(1 if key==KEY_E else -1),g.districts*2))
		elif page=="studio":
			if studio.tuning>=0:
				if key==KEY_ENTER:studio.finish_tuner(true)
				elif key==KEY_SPACE:studio.command("sample",studio.sample)
			elif key==KEY_ENTER:activate("apply")
			elif key==KEY_SPACE:activate("preview")
			elif key==KEY_R:_return()
			elif key==KEY_B:activate("build")
			elif key==KEY_Z and e.ctrl_pressed:activate("undo")
		elif page in ["book","homes"] and key in [KEY_J,KEY_K]:
			var sheet="book" if key==KEY_J else "homes"
			open_panel("" if page==sheet else sheet)
		elif page=="help" and key==KEY_H:_return()
		elif page!="":return
		elif mode=="title":
			if key in [KEY_ENTER,KEY_SPACE]:activate("begin")
		elif mode=="ending":activate("skip")
		elif key==KEY_TAB and g.ceremony<0:activate("photo")
		elif key==KEY_HOME:activate("home")
		elif photo:
			if key==KEY_V:activate("memory")
			elif key==KEY_M:activate("concert")
			elif key==KEY_SPACE:activate("burst")
		elif g.ceremony>=0:
			if key==KEY_ENTER: activate("site:"+str(g.FINALE_ORDER[g.ceremony]*3+2))
		elif key in [KEY_1,KEY_2,KEY_3]:
			_hold("site:"+str(focus*3+key-KEY_1),key)
		elif key in [KEY_Z,KEY_X,KEY_C]:
			_hold("up:"+str([KEY_Z,KEY_X,KEY_C].find(key)),key)
		elif key==KEY_SPACE:activate("burst")
		elif key==KEY_Q:activate("focus:-1")
		elif key==KEY_E:activate("focus:1")
		elif key==KEY_R:activate("record" if e.shift_pressed else "studio")
		elif key==KEY_B:activate("build")
		elif key==KEY_J:activate("book")
		elif key==KEY_K:activate("homes")
		elif key==KEY_H:activate("help")
		elif key==KEY_ENTER and g.ready_for_final():activate("final")

func _process(delta):
	var dt = minf(delta,.12)
	clock+=dt
	if page=="":
		if chapter_time>0.0:chapter_time=maxf(0.,chapter_time-dt)
		elif gift_time>0.0:gift_time=maxf(0.,gift_time-dt)
		else:message_left=maxf(0.,message_left-dt)
		if mode=="play":
			if hold!="":
				hold_delay-=dt
				if hold_delay<=0.0:
					if hold_key!=0 or hit(pointer)==hold:
						activate(hold,true)
					hold_delay=.275 if hold.begins_with("site:") else .19
			g.tick(dt)
			save_timer+=dt
			if save_timer>=6.: save_game()
		elif mode=="ending":
			end_time+=dt
			if end_time>=9.0:open_panel("success")
	elif page=="studio":studio.step(dt)
	var festive = mode=="ending" or g.ceremony>=0
	city.step(dt,g,festive)
	music.mix(dt,1. if festive or g.feast>0 else (.28 if mode=="title" else .1*g.districts+.02*g.combo),
		mode=="play" and not festive and not g.route.is_empty(),page in ["studio","build"])
	ui.step(dt)
