extends RefCounted
## Editor transaction: paths and speeds are drafts. Purchases are permanent
## and immediately saved by the game, even if the draft is later discarded.
const Score=preload("res://scripts/score.gd")
var town
var audio
var paths=[]
var speeds=[]
var pitches=[]
var cues=[]
var enabled=[]
var effective=[]
var voices=[]
var shadow=[]
var count=0
var tune_mode=false
var tuning=-1
var sample=0
var grade={}
var selection=0
var history=[]
var listening=false
var cursor=0.
var report=""
var report_left=0.
var dragging=-1
var held_key=-1
var ready=false
var projected=0.
var point_gain=0.
var lit={}

func begin(g,music):
	town=g
	audio=music
	stop()
	paths=g.routes().duplicate(true)
	speeds=g.tempos.duplicate()
	cues=g.cues.duplicate()
	enabled=g.enabled.duplicate()
	pitches=g.pitches.duplicate()
	tune_mode=false
	tuning=-1
	selection=0
	history.clear()
	report_left=0.
	release()
	refresh()

func release():
	dragging=-1
	held_key=-1

func stop():
	listening=false
	lit.clear()
	audio.silence_keys()

func tell(s: String):
	report=s
	report_left=2.6

func remember():
	history.append([paths.duplicate(true),speeds.duplicate(),selection,pitches.duplicate(),cues.duplicate(),enabled.duplicate()])
	if history.size()>48:history.pop_front()

func changed() -> bool:
	return town.routes()!=paths or town.tempos!=speeds or town.cues!=cues or town.enabled!=enabled or town.pitches!=pitches

func refresh():
	if listening:stop()
	lit.clear()
	report_left=0.
	ready=true
	effective=[]
	for d in paths.size():
		if paths[d].size()<3:ready=false
		effective.append(Score.heard(paths[d],town.districts))
	var cast=Score.cast(effective,speeds,cues,enabled)
	voices=cast.voices
	shadow=cast.shadow
	count=cast.count
	ready=ready and count>0
	grade=Score.analyze(voices,speeds,pitches,cues,town.dragon_period())
	var plain=town.rate_for(voices,speeds,1.)
	projected=town.rate_for(voices,speeds,Score.multiplier(grade.total))
	point_gain=projected-plain

func pad(site: int):
	if not Score.available(site,town.districts,town.lots):return
	if tune_mode:
		open_tuner(site)
		return
	var path=paths[selection]
	if path!=effective[selection]:
		tell("旧路还有未开的坊。可清空重编，或一键全连。")
	elif not path.has(site):
		remember()
		path.append(site)
		refresh()
	else:
		tell("已在第 %d 站。拖动下方音符换序，单击音符可移除。"%(path.find(site)+1))
	lit[site]=.42
	audio.strike(site,pitches[site])

func open_tuner(site: int):
	if not Score.available(site,town.districts,town.lots):return
	stop()
	release()
	tune_mode=false
	tuning=site
	sample=pitches[site]
	audio.strike(site,sample)

func finish_tuner(apply: bool):
	if tuning<0:return
	if apply and pitches[tuning]!=sample:
		remember()
		pitches[tuning]=sample
		refresh()
		tell(Score.title(tuning)+"改为"+Score.tone(sample)+"，所有经过这里的龙都会奏新音。")
	audio.silence_keys()
	tuning=-1

func drop(target: int):
	var path=paths[selection]
	if dragging<0 or dragging>=path.size() or target<0 or target>=path.size():return
	if path!=effective[selection]:
		tell("旧路还有未开的坊。可清空重编，或一键全连。")
		return
	remember()
	var site=path.pop_at(dragging)
	if dragging!=target:path.insert(target,site)
	refresh()
	audio.strike(site,pitches[site])

func preview():
	if listening:
		stop()
		return
	if audio.key_volume==0:
		tell("龙乐已关闭。点击右上角「龙乐」打开声音。")
		return
	if not ready:
		tell("每条龙至少需要 3 站，请先补齐或一键全连。")
		return
	stop()
	tune_mode=false
	report_left=0.
	listening=true
	cursor=-.001

func step(dt: float):
	report_left=maxf(0.,report_left-dt)
	for k in lit.keys():
		lit[k]-=dt
		if lit[k]<=0.:lit.erase(k)
	if not listening:return
	var first=floori(cursor)+1
	cursor+=dt*Score.BEAT/town.dragon_period()
	for pulse in range(first,floori(cursor)+1):
		for note in Score.arrivals(voices,speeds,pulse,cues):
			var site=note[2]
			audio.strike(site,pitches[site],count)
			lit[site]=Score.hold_seconds(pitches[site]) if site>=Score.BRIDGE else .32

func command(cmd: String,k: int):
	if tuning>=0:
		match cmd:
			"sample":
				sample=k
				audio.silence_keys()
				audio.strike(tuning,k)
			"accept":finish_tuner(true)
			"cancel":finish_tuner(false)
		return
	match cmd:
		"dragon":
			if k<paths.size():
				selection=k
				report_left=0.
		"join":
			remember()
			paths=Score.round_song(town.districts,paths.size(),town.lots,pitches,speeds,cues)
			tune_mode=false
			refresh()
			tell("已为所有灯龙连好全城。空格试听，回车保存，撤销可找回原谱。")
		"tuner":
			stop()
			tune_mode=not tune_mode
			if tune_mode:tell("点选要调音的建筑、檐铃或桥。也可以直接右键点音。")
		"seven":
			remember()
			pitches=Score.complete(town.lots,town.districts,pitches)
			tune_mode=false
			refresh()
			tell("五坊按七声定音。每坊建满两座，连同檐铃凑齐 1 到 7。桥音保留。")
		"rest":
			if enabled[selection] and enabled.slice(0,paths.size()).count(true)==1:
				tell("请留一条灯龙领奏。先让另一条归队吧。")
				return
			remember()
			enabled[selection]=not enabled[selection]
			refresh()
		"cue","reset_cue":
			var value=clampi(cues[selection]+k,0,Score.MAX_CUE) if cmd=="cue" else 0
			if value!=cues[selection]:
				remember()
				cues[selection]=value
				refresh()
		"stagger":
			remember()
			cues=Score.stagger(effective,speeds,cues,enabled)
			refresh()
			tell("已错峰出发。仍有重合时，可试着换路或调速。" if shadow.max()>=0 else "已按半拍依次出发，遇到重合自动微调。")
		"clear":
			if not paths[selection].is_empty():
				remember()
				paths[selection]=[]
				refresh()
		"undo":
			if history.is_empty():
				tell("还没有改动。")
			else:
				var prior=history.pop_back()
				paths=prior[0]
				speeds=prior[1]
				selection=prior[2]
				pitches=prior[3]
				cues=prior[4]
				enabled=prior[5]
				refresh()
		"speed":
			if Score.RANK[k]>town.tempo_rank:
				tell("先在左侧解锁调速，再为这条龙选择步速。")
			elif speeds[selection]!=k:
				remember()
				speeds[selection]=k
				refresh()
		"preview":preview()
		"pad":
			held_key=k
			pad(k)
		"bar":dragging=k

func purchase(dragon: bool) -> bool:
	if dragon:
		var n=paths.size()
		if n>=Score.NAMES.size():return false
		if not town.hire():
			tell("再攒 %s 灯火可请%s。"%[town.pretty(ceil(Score.FEES[n]-town.cash)),Score.NAMES[n]])
			return false
		paths.append(town.routes()[n].duplicate())
		for prior in history:prior[0].append(paths[n].duplicate())
		selection=n
		refresh()
		tell("十全十美！十龙同游，花火压轴多放十朵彩焰。" if n==9 else Score.NAMES[n]+"已入队。试试一键全连，再试听合奏。")
	else:
		if town.tempo_rank>=Score.TEMPO_FEES.size():return false
		if not town.buy_tempo():
			tell("再攒 %s 灯火可解锁调速。"%town.pretty(ceil(Score.TEMPO_FEES[town.tempo_rank]-town.cash)))
			return false
		tell("步速已解锁。点选一条龙，再为它单独调速。")
	return true
