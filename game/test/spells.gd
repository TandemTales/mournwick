extends SceneTree

const Main = preload("res://code/main.gd")
const World = preload("res://code/journey.gd")
const Profile = preload("res://code/profile.gd")
const TICK = 1./90.
var errors = []
var app

func _initialize():
	call_deferred("run")

func expect(ok, detail):
	if not ok:
		errors.append(detail)
		printerr("FAIL ",detail)

func read():
	var disk=Profile.new()
	disk.read_from_disk()
	return disk

func key(code, joy=false):
	var e
	if joy:
		e=InputEventJoypadButton.new()
		e.button_index=code
	else:
		e=InputEventKey.new()
		e.keycode=code
	e.pressed=true
	app._input(e)

func exercise():
	var w = World.new()
	w.start(0,1)
	var m = w.magic
	expect(m.level()==1 and m.learned(m.WISP) and not m.learned(m.MEND),"new journey")
	w.step(TICK,{"cast":true})
	expect(w.shots.size()==1 and m.mana==24 and w.charge==2,"wisp cost")
	for j in 140:
		w.step(TICK,{"cast":true})
	expect(w.kills==1 and m.xp==10 and w.shots.is_empty() and m.mana>28 and m.mana<31,"one guided bolt while held")
	w.step(TICK,{"cycle":true})
	expect(m.selected==m.WISP,"skip locked")
	var foe=w.actors[0]
	w._smite(foe,1,true,true)
	expect(m.xp==10,"no XP for a hit")
	w._smite(foe,8,true,true)
	w._smite(foe,8,true,true)
	expect(m.level()==2 and m.xp==20 and m.capacity()==40 and m.mana==40 and m.mana_bonus==4 and m.notice.contains("Mend"),"kill awarded once")
	w.stop=0.03
	w.step(TICK,{"cast":true})
	for i in 5:
		w.step(TICK,{})
	expect(w.shots.size()==1 and m.mana==28,"buffered cast")
	m.cooldown=0
	m.mana=40
	w.step(TICK,{"cycle":true,"cast":true})
	expect(m.selected==m.MEND and m.mana==40 and m.cooldown==0,"full hearts")
	w.step(TICK,{})
	w.hp=3
	w.step(TICK,{"cast":true})
	expect(w.hp==5 and m.mana==10,"mend")
	m.cooldown=0
	m.cast(w)
	expect(w.hp==5 and m.mana==10 and m.feedback.contains("mana"),"reject insufficient MP")
	m.mana=1
	w._shatter(w.items.filter(func(i): return i.kind=="lamp")[0])
	expect(m.mana==9,"lamp")
	var rest=w.items.filter(func(i):return i.kind=="rest")[0]
	w.p=rest.p
	w._collect()
	expect(m.mana==40 and w.hp==w.max_hp,"shrine")
	m.award(w,140)
	expect(m.learned(m.WARD) and not m.learned(m.STARS),"level four")
	m.selected=m.WARD
	m.cast(w)
	expect(m.ward>0 and m.mana==26,"ward cast")
	m.tick(2.)
	var reserve=m.mana
	m.cast(w)
	expect(m.mana==reserve,"no ward stacking")
	w._damage(w.p.x)
	expect(w.hp==w.max_hp and m.ward==0,"ward absorbed hit")
	w.inv=0
	w._damage(w.p.x)
	expect(w.hp==w.max_hp-1,"ward broken")
	m.tick(1.)
	m.selected=m.MEND
	m.cast(w)
	expect(w.hp==w.max_hp and w.hurt_count==1,"healing does not restore untouched status")
	m.award(w,30,true)
	var xp=m.xp
	m.award(w,30,true)
	expect(m.xp==xp and m.fonts()==1 and m.learned(m.WINTER) and not m.learned(m.ROSE),"first font and duplicate")
	m.secrets=7
	w.chapter=3
	m.award(w,30,true)
	expect(m.fonts()==4 and m.learned(m.ROSE),"fourth font")
	m.award(w,1500)
	expect(m.level()==10 and m.capacity()==84 and m.learned(m.STARS),"max level")
	m.tick(120)
	expect(m.mana==84,"max mana")
	w=World.new()
	w.start(0,1)
	m=w.magic
	m.restore({"xp":580,"secrets":15,"spell":m.WINTER})
	foe=w.actors[1]
	foe.p=w.p+Vector2(130,0)
	w.missile(w.center(),Vector2.ZERO)
	m.cast(w)
	expect(foe.hp==2 and foe.stun==3 and w.shots[0].life==0,"winterbind")
	w._smite(foe,1,false)
	expect(foe.stun==3,"strike kept freeze")
	m.tick(2.)
	w.hp=3
	m.selected=m.ROSE
	m.cast(w)
	expect(w.hp==4 and foe.hp<=0 and w.kills==1,"bloodrose")
	m.tick(2.)
	reserve=m.mana
	m.cast(w)
	expect(m.mana==reserve,"no targets")
	m.tick(2.)
	m.selected=m.STARS
	w.actors[0].p=w.p+Vector2(150,0)
	w.actors[2].p=w.p+Vector2(340,0)
	m.cast(w)
	expect(w.kills==3 and m.xp==610 and w.actors[3].hp>0,"starfall area")
	w=World.new()
	w.start(3,1)
	m=w.magic
	m.restore({"xp":580,"secrets":0,"spell":m.STARS})
	w.p.x=720
	m.cast(w)
	expect(w.boss.hp==w.boss.max and m.mana==m.capacity(),"respect protected phase")
	m.selected=m.WISP
	m.cast(w)
	expect(w.shots.is_empty() and m.mana==m.capacity(),"no wasted wisp during entrance")
	m.selected=m.STARS
	w.boss.state="idle"
	w.boss.hp=9
	m.cast(w)
	w._boss_hit(9,true,true)
	expect(w.boss.hp==0 and w.kills==1 and m.xp==630,"warden reward once")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	exercise()
	var cfg=ConfigFile.new()
	cfg.set_value("journey","started",true)
	cfg.set_value("journey","room",5)
	cfg.set_value("journey","unlocked",5)
	cfg.set_value("journey","clear",1)
	cfg.set_value("journey","kills",13)
	cfg.set_value("bindings","attack",[KEY_F,KEY_J,-1,JOY_BUTTON_LEFT_SHOULDER,-1])
	cfg.save(Profile.PATH)
	var old=read()
	expect(old.data.xp==170 and old.data.room==5 and old.data.secrets==0,"legacy XP")
	expect(old.bindings.keyboard.get(KEY_F)=="attack" and old.bindings.buttons.get(JOY_BUTTON_LEFT_SHOULDER)=="attack" and "cast" in old.bindings.keyboard.values(),"legacy rebind")
	old.bindings.defaults()
	old.save()
	app=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app._activate()
	expect(app.game.magic.level()==4,"continue")
	key(KEY_Q)
	app._physics_process(TICK)
	expect(app.game.magic.selected==1,"keyboard cycle")
	app.game.hp-=3
	key(JOY_BUTTON_LEFT_SHOULDER,true)
	app._physics_process(TICK)
	expect(app.game.hp==app.game.max_hp-1,"controller cast")
	key(KEY_ESCAPE)
	app.focus=app.menu.find("Spellbook")
	key(KEY_ENTER)
	expect(app.panel=="spellbook" and app.focus==1,"spellbook")
	app.focus=3
	key(KEY_ENTER)
	expect(app.state=="pause" and app.game.magic.selected==1,"locked spell")
	app.focus=2
	key(KEY_ENTER)
	expect(app.state=="play" and read().data.spell==2,"save equipped spell")
	app.game.magic.award(app.game,10)
	app._retry()
	expect(app.game.magic.xp==180 and app.game.magic.selected==2,"retry progress")
	key(JOY_BUTTON_RIGHT_STICK,true)
	app._physics_process(TICK)
	expect(app.game.magic.selected==0,"controller cycle wraps")
	key(KEY_F)
	app._physics_process(TICK)
	expect(app.game.magic.mana==36,"keyboard cast")
	app.game.result="dead"
	app._physics_process(TICK)
	expect(read().data.xp==180 and read().data.spell==0,"death")
	var data=read().data
	app._title()
	app._practice_select()
	app._enter(0)
	app.game.magic.award(app.game,30,true)
	app._pause()
	app._title()
	expect(read().data==data and app.save.data==data,"practice isolation")
	app._begin_vigil()
	app.game.magic.award(app.game,50)
	app.game.magic.selected=1
	app.game.result="clear"
	app._next_vigil()
	expect(app.game.magic.selected==1,"Vigil carries equipment")
	app._pause()
	app._title()
	expect(app.save.data==data and read().data==data,"Vigil isolation")
	app._begin()
	expect(read().data.xp==0 and read().data.secrets==0 and app.game.magic.level()==1,"new game reset")
	app.game.magic.award(app.game,20)
	app.game.result="clear"
	app._physics_process(TICK)
	app._advance()
	expect(app.game.magic.selected==0 and app.game.magic.notice.contains("Mend") and app.game.magic.notice_time>0,"gate carries new spell notice")
	app.sound.silence()
	await create_timer(.24).timeout
	print("Spell and progression failures ",errors)
	quit(0 if errors.is_empty() else 1)
