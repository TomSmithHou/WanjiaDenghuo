extends SceneTree
## Normal speed. Only send viewport events; never credit money or call the economy.
## Pass -- seed, before, after, start, resume or finish, optionally followed by a PNG directory.
## seed -> before / after use copies of one save. start -> resume play through one year.

class Session extends "res://scripts/game.gd":
	var slot = ""
	func save_name() -> String:
		return "user://qa_lantern_"+slot+".dat"

var game
var g
var phase = ""
var pictures = ""
var passed = true

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["seed","before","after","start","resume","finish"]:
		print("Pass -- seed | before | after | start | resume | finish [screenshot directory]")
		quit(2)
		return
	phase=args[0]
	if args.size()>1:
		pictures=args[1]
		DirAccess.make_dir_recursive_absolute(pictures)
	boot.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		passed=false
		push_error("FAIL: "+label)
		quit(1)

func key(code: int, down: bool):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)

func press(code: int):
	key(code,true)
	key(code,false)

func button(at: Vector2, down: bool, kind=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.button_index=kind
	e.pressed=down
	e.position=at
	e.global_position=at
	root.push_input(e,true)

func click(at: Vector2):
	button(at,true)
	button(at,false)

func drag(at: Vector2):
	var e=InputEventMouseMotion.new()
	e.position=at
	e.global_position=at
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	e.relative=at-game.pointer
	root.push_input(e,true)

func choose(id: String):
	await process_frame
	await process_frame
	for item in game.ui.buttons:
		if item[1]==id:
			click(item[0].get_center())
			return
	check(false,"button missing: "+id+" page="+game.page)

func snap(name: String):
	if pictures=="" or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	check(img.save_png(pictures.path_join(name+".png"))==OK,"frame "+name)

func report(tag: String):
	print("%s time=%.2f total=%.2f cash=%.2f wards=%d taps=%d fairs=%d levels=%s dragon=%d route=%s homes=%s fps=%d"%[
		tag,g.play_time,g.total,g.cash,g.districts,g.touched,g.fairs,str(g.levels),g.auto_count,str(g.route),str(g.visits),Engine.get_frames_per_second()])

func boot():
	game=Session.new()
	game.slot="start" if phase=="resume" else phase
	var path=game.save_name()
	if phase!="resume":
		for suffix in ["",".tmp",".bak"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(path+suffix)
	if phase=="finish":
		check(DirAccess.copy_absolute("user://qa_lantern_start.dat",path)==OK,"checkpoint exists")
	elif phase in ["before","after"]:
		check(DirAccess.copy_absolute("user://qa_lantern_seed.dat",path)==OK,"seed save exists")
	root.add_child(game)
	g=game.g
	await create_timer(1.04).timeout
	check(not game.save_warn and game.mode=="title","title")
	if phase=="start":
		await snap("01-title")
		await choose("help")
		check(game.page=="help","help from title")
		press(KEY_ESCAPE)
		await choose("pause")
		await choose("effects")
		check(game.minimal,"visual setting")
		await choose("effects")
		press(KEY_ESCAPE)
	check(game.has_save==(phase in ["before","after","resume","finish"]),"fresh or persisted save")
	report("loaded "+phase)
	if phase=="resume":
		press(KEY_ENTER)
	else:
		await choose("begin")
	await create_timer(.48).timeout
	check(game.mode=="play","entered")
	match phase:
		"seed":
			for i in 6:
				click(game.city.picks[0])
				await create_timer(.25).timeout
			check(g.total==30.0 and g.cash==30.0 and g.touched==6,"seed earned by six clicks")
		"before","after":await measure()
		"start":await introduction()
		"resume","finish":await full_run()
	report("PASS "+phase if passed else "FAIL "+phase)
	if passed:
		game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

func measure():
	check(g.cash==30.0 and g.total==30.0 and g.touched==6,"same saved point")
	if phase=="after":
		press(KEY_Z)
		press(KEY_Z)
		check(g.levels==[1,0,0] and g.cash==0.0 and g.total==30.0,"one paid, failed second free")
	var start=Time.get_ticks_msec()
	var at=start+250
	while g.total<630.0 and Time.get_ticks_msec()-start<35000:
		await process_frame
		if Time.get_ticks_msec()>=at:
			press(KEY_1)
			at+=250
	var ms=Time.get_ticks_msec()-start
	check(g.total>=630.0 and g.districts==1 and g.fairs==0,"fixed 600 target")
	print("CLOCK ",phase," elapsed_ms=",ms," income=",g.total-30," target=600 actual_taps=",g.touched-6)

func introduction():
	await snap("02-first")
	click(game.city.picks[0])
	check(g.total==5.0,"mouse click")
	press(KEY_Z)
	check(g.cash==5.0 and g.levels[0]==0,"no debit when unaffordable")
	button(game.city.picks[0],true)
	await create_timer(1.37).timeout
	button(game.city.picks[0],false)
	check(g.touched>=5,"mouse hold repeats")
	var count=g.touched
	await create_timer(.52).timeout
	check(count==g.touched,"mouse release")
	press(KEY_3)
	press(KEY_2)
	press(KEY_2)
	check(g.route.is_empty() and g.touched>=8,"mistaken order")
	await create_timer(.45).timeout
	await snap("03-detour")
	button(game.city.picks[0],true)
	await create_timer(.22).timeout
	drag(game.city.picks[1])
	await create_timer(.25).timeout
	drag(game.city.picks[2])
	button(game.city.picks[2],false)
	check(g.fairs==1 and g.route==[0,1,2],"drag started automatic route")
	await create_timer(.55).timeout
	await snap("04-dragon")
	await choose("up:0")
	check(g.levels[0]==1,"mouse upgrade")
	await create_timer(.35).timeout
	check(game.city.accent[0][0].visible,"first lanterns erected")
	button(Vector2(740,400),true,MOUSE_BUTTON_WHEEL_UP)
	check(game.city.zoom<1.0,"zoom")
	press(KEY_HOME)
	check(game.city.zoom==1.0,"home")
	press(KEY_ESCAPE)
	var past=g.total
	await create_timer(.45).timeout
	check(game.page=="pause" and g.total==past,"pause")
	await choose("help")
	press(KEY_ESCAPE)
	check(game.page=="pause","return to pause")
	press(KEY_ESCAPE)
	key(KEY_1,true)
	await create_timer(1.06).timeout
	key(KEY_1,false)
	check(g.touched-count>=10,"keyboard hold")
	await create_timer(3.39).timeout
	check(g.auto_count>0 and g.auto_total>0.0,"first automatic fair")
	await choose("homes")
	await snap("05-neighbours")
	await choose("close")
	await choose("pause")
	await choose("title")
	check(game.mode=="title" and FileAccess.file_exists(game.save_name()) and not game.save_warn,"saved on exit")

func expand_parade():
	var n=g.routes().size()
	var costs=g.Score.FEES
	if n>=costs.size() or g.cash<costs[n]+40000.:return
	press(KEY_R)
	while g.tempo_rank<2:await choose("license")
	while n<costs.size() and g.cash>=costs[n]:
		await choose("hire")
		n+=1
	for d in n:
		if game.studio.speeds[d]!=3:
			await choose("dragon:"+str(d))
			await choose("speed:3")
	await choose("stagger")
	await choose("join")
	press(KEY_ENTER)
	check(game.page=="" and g.routes().size()==n,"invest in late-game parade")
	print("parade size=",n," active=",g.active_count," score=",g.music_grade.total," projected/s=",roundi(g.auto_per_sec()))

func full_run():
	if phase=="resume":
		check(g.levels[0]==1 and g.route==[0,1,2] and g.fairs==1 and g.auto_count>0,"resume after process exit")
	var last=g.districts if phase=="finish" else 0
	var moves=0
	var display_gift=false
	var started=Time.get_ticks_msec()
	while not g.ready_for_final() and g.play_time<720.0 and passed:
		if last!=g.districts:
			last=g.districts
			report("open "+str(last))
			await create_timer(1.26).timeout
			await snap("06-ward-"+str(last))
			if last>=2:
				press(KEY_K)
				await choose("select:"+str(last-1))
				check(game.focus==last-1,"select new ward")
				press(KEY_J)
				if last==3:
					await choose("tune:1")
					await choose("tune:3")
				if last==5:
					await choose("tune:7")
				await snap("07-pacts-"+str(last))
				await choose("close")
				var quick=InputEventKey.new()
				quick.keycode=KEY_R
				quick.shift_pressed=true
				quick.pressed=true
				root.push_input(quick,true)
				quick.pressed=false
				root.push_input(quick,true)
				check(g.record,"record armed")
				for j in 3:
					var w=last-1 if last<3 else last-3+j
					click(game.city.picks[w*3+j])
					await create_timer(.33).timeout
				check(not g.record and g.route[2]==last*3-1,"new route")
				moves=0
		var role=moves%3
		var ward=last-1 if last<3 else last-3+role
		if game.page!="" or game.photo or game.mode!="play":
			check(false,"unexpected view %s %s photo=%s"%[game.mode,game.page,str(game.photo)])
			return
		if moves%15==0 and last==5:report("late %d"%moves)
		if moves%5==0:
			for i in g.districts:
				if game.focus==ward:break
				press(KEY_E)
			if game.focus!=ward:
				check(false,"change ward from %d to %d (open %d)"%[game.focus,ward,g.districts])
				return
			press(KEY_1+role)
		else:
			click(game.city.picks[ward*3+role])
		moves+=1
		if moves%3==0:
			for k in 3:
				if g.cash>=g.cost(k):press([KEY_Z,KEY_X,KEY_C][k])
			if last==5 and g.saved_lights()==5:await expand_parade()
			if g.joy>=g.joy_goal() and g.feast<=0:
				var was=g.lanterns_sent
				press(KEY_SPACE)
				check(g.lanterns_sent==was+1 and g.feast>0,"fireworks")
				if last==5 and g.saved_lights()==5 and not display_gift:
					display_gift=true
					await create_timer(.77).timeout
					await snap("08-five-replies")
		await create_timer(.46 if moves%17 else 1.6).timeout
	check(g.ready_for_final(),"final goal")
	report("final available")
	print("real elapsed_ms=",Time.get_ticks_msec()-started," gifts=",g.gift_total," fireworks=",g.lanterns_sent)
	check(g.saved_lights()==5 and g.gift_total>0 and g.best==g.CAP,"all gifts and chain max")
	await create_timer(1.6).timeout
	await snap("09-festival")
	press(KEY_TAB)
	await create_timer(.28).timeout
	await snap("10-town")
	press(KEY_V)
	await create_timer(.28).timeout
	await snap("11-old")
	press(KEY_TAB)
	check(not game.photo and not game.city.old_view,"photo exit")
	await choose("final")
	await choose("cancel_final")
	check(g.ready_for_final(),"cancel ritual")
	press(KEY_ENTER)
	for ward in g.FINALE_ORDER:
		await create_timer(.68).timeout
		check(game.mode=="play" and g.ceremony>=0,"ritual open")
		click(game.city.picks[ward*3+2])
	check(g.won and game.mode=="ending","finished manually")
	await create_timer(2.2).timeout
	await snap("12-ending")
	await create_timer(7.15).timeout
	check(game.page=="success","end screen")
	await snap("13-result")
	var previous=g.state()
	await choose("year")
	await snap("14-newyear")
	await choose("close")
	check(game.page=="success" and previous==g.state(),"cancel year restores everything")
	await choose("year")
	await choose("newyear")
	check(g.year==2 and not g.won and g.levels==[0,0,0] and g.route==previous.route and g.total==0.0,"new year route")
	await create_timer(maxf(5.4,g.route.size()*g.dragon_period()/g.Score.SPEED[g.tempos[0]]+.5)).timeout
	check(g.auto_count>0 and g.total>0 and g.touched==0 and not game.save_warn,"inherited route works on its own")
	await snap("15-spring")
