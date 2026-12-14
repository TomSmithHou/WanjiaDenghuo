extends RefCounted
## One ruleset for the live city, input replays and balancing runs. No rendering or wall clock.

signal harvest(site: int, amount: float, kind: String)
signal ward_opened(index: int)
signal event(text: String)
signal keepsake(ward: int)
signal answer(ward: int, reward: float)
signal finished
signal sounded(player: int, site: int)
signal backing(half_beat: int, midi: int)
signal rocket(ward: int, fan: int)

const Score = preload("res://scripts/score.gd")
const WARDS = ["杏花里","柳叶渡","栖霞坊","长乐市","望月台"]
const SITES = ["灯坊","渡口","戏台"]
const STORIES = [
	"卖灯的阿婆说，今晚第一盏，要留给赶路的人。",
	"旧渡重新开船了。对岸的孩子提着一盏鱼灯，等你过江。",
	"染坊送来了晚霞色的绸缎。街坊们在桥上扎起了长长的灯带。",
	"茶楼满座，画舫靠岸。戏班约好，今晚唱到月上中天。",
	"山顶的钟声传到江心。五坊的灯匠，都在等一场团圆。",
]
const GIFTS = ["杏花灯树","鲤鱼灯船","流霞灯桥","梨园花棚","望月宝轮"]
const NEED = [3,4,5,6,7]
const LETTERS = [
	"灯阿婆把旧杏树挂满了灯，晚归的客人隔着江也能认得家。",
	"小渡把鱼灯系上了船头。两岸的孩子追着船跑了半条街。",
	"染坊姑娘把最后一匹霞绸剪成了灯带，给桥披上了新衣。",
	"台上的小生唱完《归舟》，台下的老船家悄悄抹了眼睛。",
	"五坊各送来一瓣金纸，合成了月亮。今晚，云津有两轮月。",
]
const GOALS = [0.0, 3600.0, 68000.0, 1080000.0, 16500000.0, 100_000_000_000.0]
const PRICE = [30.0, 40.0, 54.0]
const BASE = [5.0, 6.0, 7.0]
const LIMIT = 26
const GRACE = 4.8
const CAP = 14
const NOTES = [
	[["邻里团圆","同坊办灯会，大奖 ×2.4"],["百舸争流","每多跨一坊，大奖再 ×1.9"]],
	[["长街不夜","手动连灯每步 ×1.13，续时多 2 秒"],["风帆夜航","合奏基准拍加快一倍，巡游收益 ×1.6"]],
	[["百工齐鸣","三业最低等级每级增加 6% 总收益"],["名角压轴","每场灯会的大奖再 ×2.6"]],
	[["花火满城","花火只需 5 心愿，持续 12 秒"],["细水长流","街铺常收 ×5，巡游大奖 ×2，花火需 10 心愿"]],
]
const NOTE_AT = [2, 3, 4, 5]
const FAIR_STEPS = 3
const FINALE_ORDER = [0, 1, 3, 2, 4]

var cash = 0.0
var total = 0.0
var levels = [0,0,0]
var districts = 1
var lit = 0
var year = 1
var years_done = 0
var choices = [0,0,0,0]
var visits = [0,0,0,0,0]
var lots = [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]
var touched = 0
var combo = 0
var best = 0
var fairs = 0
var timer = 0.0
var prev = -1
var trail: Array = []
var route: Array = []
var recent: Array = []
var record = false
var other_routes: Array = []
var tempos = Score.defaults()
var cues = Score.CUES.duplicate()
var enabled = Score.defaults(true)
var pitches = Score.complete(lots,5,Score.MIDI)
var tempo_rank = 0
var music_clock = -6.0
var score_extra = 0.0
var best_score = 0
var music_grade = {}
var playing = []
var voices = []
var shadow = []
var active_count = 0
var auto_total = 0.0
var joy = 0.0
var feast = 0.0
var play_time = 0.0
var idle_time = 0.0
var ceremony = -1
var won = false
var auto_count = 0
var prize = 0.0
var lanterns_sent = 0
var gift_total = 0.0

static func pretty(v: float) -> String:
	for unit in [[1e16,"京"],[1e12,"兆"],[1e8,"亿"],[1e4,"万"]]:
		if v >= unit[0]:
			var x: float = floor(v * 100.0 / unit[0] + 0.00000001) / 100.0
			return String.num(x, 2).trim_suffix(".0") + unit[1]
	return str(floori(v + 0.000001))

func has_note(slot: int, pick: int) -> bool:
	return districts >= NOTE_AT[slot] and choices[slot] == pick

func tune(slot: int, pick: int) -> bool:
	if slot < 0 or slot >= 4 or pick < 0 or pick > 1 or districts < NOTE_AT[slot] or choices[slot] == pick:
		return false
	choices[slot] = pick
	if slot==1:_rescore()
	joy = minf(joy, joy_goal())
	idle_time = 0.0
	return true

func bonus(lv: Array) -> float:
	var m = pow(1.35, min(year-1, 12)) * (1.0 + (districts-1) * 0.22)
	if has_note(2,0):
		m *= 1.0 + 0.06*lv.min()
	return m

func base(role: int, lv: Array) -> float:
	return BASE[role] * pow(1.41, lv[role])

func key_value(site: int) -> float:
	if site>=Score.BRIDGE:return base(1,levels)*1.8
	if site>=Score.BELLS:return base(lots[site-Score.BELLS],levels)*1.8
	return base(site%3,levels)*(1.8 if site>=15 else 1.)

func site_total() -> int:
	var n=districts*3
	for slot in districts*2:
		if lots[slot]>=0:n+=2
	for w in Score.BANK:
		if w<districts:n+=1
	return n

func design_pitch(slot: int) -> int:
	if lots[slot]>=0:return pitches[Score.hall(slot,lots[slot])]
	return Score.SEVEN[slot/2][3+slot%2]

func next_lot(ward: int) -> int:
	return ward*2+int(lots[ward*2]>=0 and lots[ward*2+1]<0)

func build_fee(slot: int) -> float:
	return Score.BUILD_COST[slot/2] if lots[slot]<0 else 0.

func build(slot: int,kind: int,connect_lead: bool) -> bool:
	if slot<0 or slot>=districts*2 or kind not in [0,1,2] or ceremony>=0:return false
	if lots[slot]==kind or lots[slot^1]==kind or cash<build_fee(slot):return false
	var old=lots[slot]
	var site=Score.hall(slot,kind)
	cash-=build_fee(slot)
	pitches[site]=design_pitch(slot)
	lots[slot]=kind
	if old>=0:
		var prior=Score.hall(slot,old)
		# A rebuilt hall stays on the same plot and in the same score slot.
		for path in routes():
			var index=path.find(prior)
			if index>=0:path[index]=site
		if trail.has(prior):
			trail.clear()
			combo=0
			prev=-1
		if recent.has(prior):recent.clear()
		lit &= ~(1<<prior)
	if connect_lead and not route.is_empty():
		for key in [site,Score.BELLS+slot]:
			if not route.has(key):
				Score.weave(route,key,pitches)
				music_clock=-1.
	lit|=1<<site
	idle_time=0.
	_rescore()
	return true

func cost(role: int) -> float:
	return ceil(PRICE[role] * pow(2.04,levels[role]))

func next_value(role: int) -> Array:
	var other = levels.duplicate()
	other[role] += 1
	return [base(role, levels) * bonus(levels), base(role, other) * bonus(other)]

func improve(role: int) -> bool:
	if role < 0 or role > 2 or levels[role] >= LIMIT or cash < cost(role):
		return false
	cash -= cost(role)
	levels[role] += 1
	idle_time = 0.0
	return true

func chain() -> float:
	return pow(1.13 if has_note(1,0) else 1.095, max(0,combo-1))

func next_role() -> int:
	return (prev+1) % 3

func street() -> float:
	if levels.max() == 0:
		return 0.0
	var income = 0.0
	for role in 3:
		income += base(role,levels) * (0.15 if levels[role]>0 else 0.0)
	return income * bonus(levels) * (5.0 if has_note(3,1) else 1.0)

func dragon_period() -> float:
	return 0.65 if has_note(1,1) else 1.30

func routes() -> Array:
	return [] if route.is_empty() else [route]+other_routes

func current_route() -> Array:
	return [] if active_count==0 else voices[lead_player()]

func lead_player() -> int:
	for d in voices.size():
		if not voices[d].is_empty():return d
	return 0

func _rescore() -> void:
	playing=[]
	for path in routes():
		playing.append(Score.heard(path,districts))
	var cast=Score.cast(playing,tempos,cues,enabled)
	voices=cast.voices
	shadow=cast.shadow
	active_count=cast.count
	music_grade=Score.analyze(voices,tempos,pitches,cues,dragon_period())

func music_factor() -> float:
	return Score.multiplier(music_grade.get("total",0))

func hire() -> bool:
	var n=playing.size()
	if n==0 or n>=Score.NAMES.size() or ceremony>=0 or cash<Score.FEES[n]:return false
	cash-=Score.FEES[n]
	other_routes.append(Score.air(districts,n,lots,pitches))
	music_clock=-1.
	idle_time=0.
	_rescore()
	return true

func buy_tempo() -> bool:
	if route.is_empty() or ceremony>=0 or tempo_rank>=Score.TEMPO_FEES.size():return false
	if cash<Score.TEMPO_FEES[tempo_rank]:return false
	cash-=Score.TEMPO_FEES[tempo_rank]
	tempo_rank+=1
	idle_time=0.
	return true

static func valid_parts(speeds: Array,starts: Array,flags: Array,rank: int,size: int) -> bool:
	for values in [speeds,starts,flags]:
		if values.size()!=Score.NAMES.size():return false
	for i in Score.NAMES.size():
		if not speeds[i] is int or speeds[i] not in [0,1,2,3] or Score.RANK[speeds[i]]>rank:return false
		if not starts[i] is int or starts[i]<0 or starts[i]>Score.MAX_CUE or not flags[i] is bool:return false
	return size==0 or flags.slice(0,size).has(true)

func arrange(paths: Array,speeds: Array,starts: Array,flags: Array,notes: Array) -> bool:
	if route.is_empty() or ceremony>=0 or paths.size()!=playing.size():return false
	if not valid_parts(speeds,starts,flags,tempo_rank,paths.size()) or not Score.valid_tuning(notes):return false
	var saved=routes()
	for d in paths.size():
		# An intact, inherited route may still have stops in unopened wards.
		if not paths[d] is Array or (paths[d]!=saved[d] and not Score.playable(paths[d],districts,lots)):return false
	if paths!=saved or speeds!=tempos or starts!=cues or flags!=enabled or notes!=pitches:
		route=paths[0].duplicate()
		other_routes=paths.slice(1).duplicate(true)
		tempos=speeds.duplicate()
		cues=starts.duplicate()
		enabled=flags.duplicate()
		pitches=notes.duplicate()
		music_clock=-1.
		_rescore()
	record=false
	idle_time=0.
	return true

func saved_lights() -> int:
	var count = 0
	for ward in districts:
		if visits[ward]>=NEED[ward]:
			count += 1
	return count

func _meet(path: Array) -> void:
	# A fair counts once in every ward on the way, even if it stops there twice.
	var seen = 0
	for i in path:
		var ward: int = Score.ward(i)
		if seen & (1<<ward) or visits[ward]>=NEED[ward]:
			continue
		seen |= 1<<ward
		visits[ward]+=1
		if visits[ward]==NEED[ward]:
			keepsake.emit(ward)

func auto_factor() -> float:
	return (1.6 if has_note(1,1) else 1.0) * 0.82 * pow(1.35,saved_lights())

func joy_goal() -> float:
	return 5.0 if has_note(3,0) else 10.0

func burst() -> bool:
	if joy < joy_goal() or feast>0.0 or ceremony>=0:
		return false
	joy = 0.0
	feast = 12.0 if has_note(3,0) else 8.0
	idle_time = 0.0
	lanterns_sent += 1
	var gift = answer_value()
	var count = saved_lights()
	if count>0:
		for ward in districts:
			if visits[ward]>=NEED[ward]:
				answer.emit(ward,gift)
		_pay(gift*count)
		gift_total += gift*count
		event.emit("满城花火 ×3  ·  %d 坊回礼 +%s"%[count,pretty(gift*count)])
	else:
		event.emit("满城花火 · 所有进账 ×3")
	return true

func cross(path: Array) -> float:
	var stops = {}
	for i in path:
		stops[Score.ward(i)] = true
	if stops.size()==1 and has_note(0,0):
		return 2.4
	return pow(1.9 if has_note(0,1) else 1.22, max(0,stops.size()-1))

func fair_base(path: Array) -> float:
	var pot = 0.0
	for i in path:
		pot += key_value(i)
	return pot * 1.28 * cross(path) * (2.6 if has_note(2,1) else 1.0)

func festival_factor() -> float:
	return 3.0 if feast>0.0 else 1.0

func dragon_prize(path: Array) -> float:
	return fair_base(path)*(2.0 if has_note(3,1) else 1.0)

func answer_value() -> float:
	# A family's firework gift covers three stops on the active lead's road.
	var path=current_route()
	return dragon_prize(path) * bonus(levels) * auto_factor() * 3.0 * 3.0 / maxi(3,path.size())

func auto_per_sec() -> float:
	return rate_for(voices,tempos,music_factor())

func rate_for(paths: Array,speeds: Array,harmony: float) -> float:
	var profit=0.
	for d in paths.size():
		var p=paths[d]
		if p.is_empty():continue
		var lap=dragon_prize(p)
		for i in p:lap+=key_value(i)
		profit+=lap*Score.SPEED[speeds[d]]/p.size()
	return profit * bonus(levels) * auto_factor() * harmony / dragon_period()

func _pay(gain: float) -> void:
	cash += gain
	total += gain
	while districts<5 and total >= GOALS[districts]:
		districts += 1
		_rescore()
		joy = minf(joy,joy_goal())
		ward_opened.emit(districts-1)

func _add_joy(n: float) -> void:
	joy = minf(joy_goal(), joy+n)

func visit(site: int) -> bool:
	if site>=Score.BELLS or not Score.available(site,districts,lots) or ceremony >= 0:
		return false
	var role = site % 3
	idle_time = 0.0
	touched += 1
	lit |= 1 << site
	if role == next_role():
		combo = mini(CAP,combo+1)
	elif role != prev:
		combo = 1
	if role == 0:
		trail = [site]
	elif role == trail.size():
		trail.append(site)
	elif role == trail.size()-1:
		trail[-1] = site
	else:
		trail.clear()
	prev = role
	best = maxi(best,combo)
	timer = GRACE + (2.0 if has_note(1,0) else 0.0)
	var factor = bonus(levels)*chain()*festival_factor()
	var gain = key_value(site)*factor
	var fair = trail.size()==FAIR_STEPS
	if fair:
		fairs += 1
		_add_joy(1.0)
		recent = trail.duplicate()
		trail.clear()
		prize = fair_base(recent)*factor
		gain += prize
		if route.is_empty() or record:
			route = recent.duplicate()
			music_clock = -float(Score.GAP[tempos[0]])
			_rescore()
			record = false
			event.emit("灯龙开奏  ·  按 R 编曲，能把全城连成一条灯路")
		_meet(recent)
	_pay(gain)
	harvest.emit(site, gain,"fair" if fair else "touch")
	return true

func record_next() -> void:
	if route.is_empty() or ceremony >= 0:
		return
	record = not record
	trail.clear()
	if record:
		prev = -1
		combo = 0
	idle_time = 0.0

func _auto_visit(d: int, index: int, site: int) -> void:
	var path = playing[d]
	var amount = key_value(site)
	if index==path.size()-1:
		amount += dragon_prize(path)
		auto_count += 1
		_add_joy(.35*path.size()/3.)
	var plain = amount*auto_factor()*festival_factor()*bonus(levels)
	var gain = plain*music_factor()
	score_extra+=gain-plain
	best_score=maxi(best_score,music_grade.total)
	if index==path.size()-1:
		_meet(path)
	lit |= 1<<site
	auto_total += gain
	_pay(gain)
	sounded.emit(d,site)
	harvest.emit(site,gain,"dragon")

func _accompany(pulse: int) -> void:
	# Follow the most recently struck lead note, including a delayed entry.
	for d in voices.size():
		if voices[d].is_empty() or pulse<cues[d]:continue
		var index=floori(Score.position(pulse,tempos[d],cues[d]))%voices[d].size()
		backing.emit(pulse/3,pitches[voices[d][index]])
		return
	backing.emit(pulse/3,62)

func _salute(dt: float) -> void:
	# All launch times are keyed to remaining festival time, so a save or
	# pause midway cannot repeat the fan. Each ward fires once per 2s round.
	var left=maxf(0.,feast-dt)
	for wave in range(floori(left/2.),floori(feast/2.)+1):
		for w in districts:
			var at=wave*2.+1.96-w*.29
			if left<at and at<=feast:rocket.emit(w,-1)
	if active_count==Score.NAMES.size() and left<2.:
		for d in active_count:
			var at=1.84-d*.15
			if left<at and at<=feast:rocket.emit(d%districts,d)
	feast=left

func tick(dt: float) -> void:
	if ceremony>=0:
		return
	play_time += dt
	idle_time += dt
	if timer>0.0:
		timer = maxf(0.0,timer-dt)
		if timer<=0.0:
			combo = 0
			prev = -1
			trail.clear()
			if record:
				event.emit("续灯时间到了 · 从灯坊重新起笔")
	_pay(street()*festival_factor()*dt)
	if not route.is_empty():
		var first=maxi(0,floori(music_clock)+1)
		music_clock+=dt*Score.BEAT/dragon_period()
		for pulse in range(first,floori(music_clock)+1):
			if feast>0. and pulse%3==0:_accompany(pulse)
			for key in Score.arrivals(voices,tempos,pulse,cues):
				_auto_visit(key[0],key[1],key[2])
	if feast>0.:_salute(dt)

func ready_for_final() -> bool:
	return total >= GOALS[5] and not won and ceremony < 0

func start_final() -> void:
	if ready_for_final():
		ceremony = 0
		record = false
		trail.clear()
		combo = 0
		prev = -1
		feast = 0.0

func wish(ward: int) -> bool:
	if ceremony<0 or ward != FINALE_ORDER[ceremony]:
		return false
	ceremony += 1
	if ceremony == 5:
		won = true
		years_done = year
		ceremony = -1
		finished.emit()
	return true

func next_year() -> bool:
	if not won or year>=13:
		return false
	var inherited = route.duplicate()
	var fresh = get_script().new()
	fresh.year = year+1
	fresh.years_done = year
	fresh.route = inherited
	fresh.other_routes = other_routes.duplicate(true)
	fresh.tempos = tempos.duplicate()
	fresh.cues = cues.duplicate()
	fresh.enabled = enabled.duplicate()
	fresh.pitches = pitches.duplicate()
	fresh.tempo_rank = tempo_rank
	fresh.lots = lots.duplicate()
	fresh.music_clock = -1.
	return load_state(fresh.state())

const SAVE_FIELDS = ["cash","total","levels","districts","lit","year","years_done","choices",
	"touched","combo","best","fairs","timer","prev","trail","route","recent","record",
	"auto_total","joy","feast","play_time","idle_time","ceremony",
	"won","auto_count","prize","lanterns_sent","visits","gift_total",
	"other_routes","tempos","tempo_rank","music_clock","score_extra","best_score","lots","pitches","cues","enabled"]

func state() -> Dictionary:
	var result = {"version":3}
	for key in SAVE_FIELDS:
		result[key] = get(key)
	return result.duplicate(true)

func load_state(d: Dictionary) -> bool:
	if d.get("version")==1:
		if d.get("dragon_step") not in [0,1,2] or not d.get("dragon_left") is float:return false
		d=d.duplicate(true)
		var beat=1.65
		if d.get("choices") is Array and d.choices.size()==4 and d.choices[1]==1 and d.get("districts",1)>=3:beat=.8
		d.merge({"other_routes":[],"tempos":[1,1,1],"tempo_rank":0,"score_extra":0.,"best_score":0,"lots":[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1],
			"music_clock":Score.BEAT*(d.dragon_step-clampf(d.dragon_left/beat,.00001,1.))})
	if d.get("version") in [1,2]:
		if not d.get("tempos") is Array or d.tempos.size()!=3:return false
		d=d.duplicate(true)
		d.tempos.append_array(Score.defaults().slice(3))
		d.pitches=Score.MIDI.duplicate()
		d.cues=Score.CUES.duplicate()
		d.enabled=Score.defaults(true)
	elif d.get("version")!=3:
		return false
	for key in SAVE_FIELDS:
		if not d.has(key) or typeof(d[key])!=typeof(get(key)):
			return false
	if d.levels.size()!=3 or d.choices.size()!=4 or d.districts<1 or d.districts>5 or d.visits.size()!=5:
		return false
	if d.year<1 or d.year>13 or d.combo<0 or d.combo>CAP or d.prev not in [-1,0,1,2]:
		return false
	if d.trail.size()>2 or d.recent.size() not in [0,3] or d.ceremony not in [-1,0,1,2,3,4]:
		return false
	if d.other_routes.size()>=Score.NAMES.size() or d.tempo_rank not in [0,1,2]:
		return false
	if d.route.is_empty() and not d.other_routes.is_empty():return false
	if not valid_parts(d.tempos,d.cues,d.enabled,d.tempo_rank,0 if d.route.is_empty() else 1+d.other_routes.size()):return false
	if not Score.valid_tuning(d.pitches):return false
	if d.lots.size()!=10:return false
	for i in 10:
		if not d.lots[i] is int or d.lots[i] not in [-1,0,1,2]:return false
		if d.lots[i]>=0 and d.lots[i]==d.lots[i^1]:return false
	for path in ([] if d.route.is_empty() else [d.route])+d.other_routes:
		if not path is Array or not Score.playable(path,5,d.lots):return false
	for path in [d.trail,d.recent]:
		for k in path.size():
			var site = path[k]
			if not site is int or site>=Score.BELLS or site%3!=k or not Score.available(site,d.districts,d.lots):
				return false
	for i in 5:
		if not d.visits[i] is int or d.visits[i]<0 or d.visits[i]>NEED[i]:
			return false
	for option in d.choices:
		if option not in [0,1]:
			return false
	for key in SAVE_FIELDS:
		if d[key] is float and not is_finite(d[key]):
			return false
	for lv in d.levels:
		if not lv is int or lv<0 or lv>LIMIT:
			return false
	for key in SAVE_FIELDS:
		set(key,d[key].duplicate(true) if d[key] is Array else d[key])
	_rescore()
	return true
