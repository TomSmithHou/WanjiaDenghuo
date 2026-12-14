extends "res://checks/play.gd"
## Earn one five-stop city with no street income. Re-open two identical
## copies and change only the speed licence / speed of the lead dragon.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		pictures=args[0]
		DirAccess.make_dir_recursive_absolute(pictures)
	boot.call_deferred()

func launch(slot: String):
	game=Session.new()
	game.slot="pace_"+slot
	var file=game.save_name()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file+suffix):DirAccess.remove_absolute(file+suffix)
	if slot!="seed":check(DirAccess.copy_absolute("user://qa_lantern_pace_seed.dat",file)==OK,"copy seed")
	root.add_child(game)
	g=game.g
	await create_timer(.53).timeout
	press(KEY_ENTER)
	await process_frame
	await process_frame

func boot():
	await launch("seed")
	press(KEY_B)
	press(KEY_ENTER)
	check(game.page=="build" and g.cash==0 and g.lots[0]<0,"no money, no building")
	press(KEY_ESCAPE)
	var start=Time.get_ticks_msec()
	while g.cash<1420 and Time.get_ticks_msec()-start<42000:
		for i in 3:
			press(KEY_1+i)
			await create_timer(.29).timeout
	check(g.cash>=1420. and g.districts==1,"seed goal")
	await snap("1-start")
	press(KEY_B)
	await choose("design:0")
	await choose("link")
	await snap("2-garden")
	await choose("place")
	check(g.cash>=880. and g.route==[0,1,2] and g.lots[0]==0,"keep road for comparison")
	await create_timer(.32).timeout
	await snap("3-courtyard")
	press(KEY_ESCAPE)
	await choose("title")
	report("seed")
	game.queue_free()
	await process_frame
	await process_frame
	var times=[]
	var prev_hash=""
	for slot in ["before","after"]:
		await launch(slot)
		press(KEY_R)
		var hash=FileAccess.get_sha256("user://qa_lantern_pace_seed.dat")
		if slot=="before":prev_hash=hash
		check(hash==prev_hash and g.saved_lights()==1 and g.street()==0,"identical seed / no background income")
		var balance=g.cash
		await choose("hire")
		check(g.cash==balance and g.playing.size()==1,"unaffordable second dragon")
		if slot=="after":
			await choose("license")
			await choose("speed:2")
			check(g.cash==balance-880.,"paid tempo")
		await choose("join")
		await snap("4-"+slot)
		var begin=g.total
		var clock=Time.get_ticks_msec()
		press(KEY_ENTER)
		check(g.route.size()==5 and g.tempos[0]==(1 if slot=="before" else 2),"same five stops")
		while g.total-begin<200. and Time.get_ticks_msec()-clock<26000:await process_frame
		var elapsed=Time.get_ticks_msec()-clock
		check(g.total-begin>=200. and g.districts==1,"same +200")
		print(slot," elapsed_ms=",elapsed," delta=",g.total-begin," score=",g.music_grade.total," route=",g.route," pace=",g.tempos[0])
		times.append(elapsed)
		if slot=="before":
			game.queue_free()
			await process_frame
			await process_frame
	check(times[0]>times[1],"tempo improvement")
	if passed:print("PASS same +200 second time / first = ",float(times[1])/times[0])
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
