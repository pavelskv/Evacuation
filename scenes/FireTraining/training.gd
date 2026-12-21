extends Node3D

const Kit := preload("res://models/interiors/kit.gd")

enum Step { ALERT, CALL, DOOR, TAKE, CHECK, SEAL, PIN, AIM, LEAVE, END }
const FIRE := Vector3(-0.38,0.24,-3.45)
const DOOR := Vector3(0.44,1.2,0.38)
const MENU := "res://scenes/UI/MainMenu/main_menu.tscn"
const TASKS := [
	"F   Предупредите людей о пожаре",
	"Наберите 112   •   Сообщите адрес, этаж, кабинет, что горит и свою фамилию",
	"Подойдите к двери 105 и откройте её   •   E",
	"Выйдите в коридор и возьмите огнетушитель у красного знака   •   E",
	"1   Электрооборудование, очаг мал, выход свободен, ОУ-5 подходит      X   Отказаться",
	"Q   Сорвите пломбу",
	"R   Выдерните предохранительную чеку",
	"Направьте раструб на основание огня   •   Удерживайте ЛКМ и ведите струю из стороны в сторону",
	"Отойдите в коридор и закройте дверь   •   E",
	"Enter   Повторить            Esc   В меню"
]
@onready var view: Camera3D = $View
@onready var extinguisher: Node3D = $Extinguisher
var hands = preload("res://scenes/FireTraining/hands.gd").new()
var step := Step.ALERT
var yaw := 0.0
var pitch := -0.42
var digits := ""
var door: Node3D
var flame := ShaderMaterial.new()
var glow := OmniLight3D.new()
var charge := 8.0
var zones := [1.0,1.0,1.0]
var elapsed := 0.0
var message := ""
var until := 0.0
var hud := CanvasLayer.new()
var title := Label.new()
var hint := Label.new()
var status := Label.new()
var cross := Label.new()
var target := Label.new()
var result := ""

func _ready():
	GameState.resume_game()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var room = preload("res://scenes/Cabinets/cabinet_2.tscn").instantiate()
	room.set_script(null)
	for path in ["Door","Waypoints"]:
		room.get_node(path).free()
	for child in room.find_children("*","Node",true,false):
		if child.get_script(): child.set_script(null)
	for lamp in room.find_children("*","Light3D",true,false):
		lamp.visible=false
	var room_gi: LightmapGI = room.get_node("LightmapGI")
	var original := room_gi.light_data
	var data := LightmapGIData.new()
	data.lightmap_textures=original.lightmap_textures
	data.probe_data=original.probe_data
	data.uses_spherical_harmonics=original.uses_spherical_harmonics
	var links: Array = original.user_data
	var valid := []
	for i in range(0,links.size(),4):
		if room_gi.has_node(links[i]):
			valid.append_array(links.slice(i,i+4))
	data.user_data=valid
	room_gi.light_data=data
	
	add_child(room)
	Kit.dress_room(room)
	var corridor := LightmapGI.new()
	var baked := preload("res://scenes/FireTraining/light.res") as LightmapGIData
	baked.lightmap_textures=[preload("res://scenes/FireTraining/corridor.exr")] as Array[TextureLayered]
	corridor.light_data=baked
	add_child(corridor)
	door=preload("res://models/doors/4_et_door.glb").instantiate()
	door.position=Vector3(0.88,0,0)
	door.rotation.y=PI
	add_child(door)
	var env := Environment.new()
	env.tonemap_exposure=0.87
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b3d4ed")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff7ec")
	env.ambient_light_energy=0.72
	view.environment=env
	sign_text("105",Vector3(0.44,2.18,0.79))
	sign_text("ОГНЕТУШИТЕЛЬ\n↓",Vector3(2.55,1.61,0.79))
	sign_text("105",Vector3(0.44,2.18,-0.04),PI)
	var equipment := Kit.place(self,"Tower",FIRE + Vector3(0.035,-0.24,-0.24),-1.0)
	equipment.name = "Equipment"
	Kit.contact(equipment,Vector3(0.,.012,0.),Vector2(.39,.63),.53)
	var sprite := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(1.08,1.08)
	sprite.mesh=quad
	sprite.position=FIRE+Vector3.UP*0.49
	flame.shader=preload("res://scenes/FireTraining/flame.gdshader")
	flame.set_shader_parameter("noise_tile",Kit.TILE)
	sprite.material_override=flame
	add_child(sprite)
	glow.position=FIRE+Vector3.UP*0.28
	glow.light_color=Color("ff6524")
	glow.omni_range=3
	add_child(glow)
	view.add_child(hands)
	add_child(hud)
	panel(0,124)
	panel(934,146)
	label(title,16,35)
	label(status,69,24)
	label(hint,950,30)
	label(Label.new(),1011,22).text="WASD   Движение     •     Мышь   Обзор     •     X   Прекратить тушение и эвакуироваться     •     Esc   Меню"
	label(cross,513,36).text="+"
	label(target,0,23)
	target.add_theme_color_override("font_color",Color("ffdc82"))
	_update_view()

func sign_text(text: String, pos: Vector3, angle:=0.0):
	var sign3 := Label3D.new()
	sign3.text=text
	sign3.font_size=42
	sign3.pixel_size=0.002
	sign3.outline_size=12
	sign3.outline_modulate=Color("b52419")
	sign3.position=pos
	sign3.rotation.y=angle
	add_child(sign3)

func panel(y: float, height: float):
	var bg := ColorRect.new()
	bg.color=Color(0.035,0.07,0.12,0.91)
	bg.position.y=y
	bg.size=Vector2(1920,height)
	hud.add_child(bg)

func label(l: Label,y: float,size: int) -> Label:
	l.position.y=y
	l.size=Vector2(1920,48)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_constant_override("outline_size",6)
	hud.add_child(l)
	return l

func _update_view():
	view.rotation=Vector3(pitch,yaw,0)

func notify(text: String):
	message=text
	until=elapsed+2.3

func _input(event):
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*0.0024
		pitch=clampf(pitch-event.relative.y*0.0024,-1.35,1.25)
		_update_view()
	if event is InputEventMouseButton and event.pressed and step!=Step.END:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		act(event.physical_keycode)

func act(key: int):
	if key==KEY_ESCAPE:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(MENU)
		return
	if step==Step.END:
		if key==KEY_ENTER: get_tree().reload_current_scene()
		return
	if key==KEY_X:
		finish("Тушение прекращено. Покиньте здание и сообщите о пожаре по 112.")
		return
	match step:
		Step.ALERT:
			if key==KEY_F:
				step=Step.CALL
				notify("Пожар! Всем выйти из здания!")
		Step.CALL:
			if digits=="112":
				if key==KEY_1:
					step=Step.DOOR
					notify("Учебный вызов принят. Данные о пожаре переданы.")
				elif key==KEY_2:
					notify("Одного номера кабинета недостаточно. Укажите адрес и сведения о пожаре.")
				return
			if key>=KEY_0 and key<=KEY_9:
				digits+=str(key-KEY_0)
				if not "112".begins_with(digits):
					digits=""
					notify("Неверный номер. Наберите 112.")
				if digits=="112": until=0.0
		Step.DOOR:
			if key==KEY_E and view.position.distance_to(DOOR)<2.0:
				door.visible=false
				step=Step.TAKE
		Step.TAKE:
			if key==KEY_E and view.position.z>0.94 and view.position.distance_to(extinguisher.position+Vector3.UP*0.3)<1.55:
				extinguisher.hide()
				hands.equip()
				step=Step.CHECK
		Step.CHECK:
			if key==KEY_1: step=Step.SEAL
		Step.SEAL:
			if key==KEY_Q:
				hands.break_seal()
				step=Step.PIN
		Step.PIN:
			if key==KEY_R:
				hands.pull_pin()
				step=Step.AIM
		Step.LEAVE:
			if key==KEY_E and view.position.z>0.98 and view.position.distance_to(DOOR)<2.1:
				door.show()
				finish("Очаг потушен. Дверь закрыта. Эвакуируйтесь и встретьте пожарных.")

func finish(text: String):
	result=text
	step=Step.END
	hands.stop()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func walkable(p: Vector3) -> bool:
	if p.z>=0.97:
		return absf(p.x)<6.0 and p.z<2.53
	if p.z> -0.23:
		return not door.visible and p.x>0.18 and p.x<0.70
	if p.x < -3.62 or p.x>1.02 or p.z< -5.38: return false
	if p.x>0.87 and p.z< -2.62: return false
	if p.x< -1.63 and (p.z> -1.9 or p.z< -3.95): return false
	# The training camera uses manual movement instead of physics.
	if p.x< -3.30 and absf(p.z+2.93)<.63: return false
	return Vector2(p.x-FIRE.x,p.z-FIRE.z).length()>1.25

func _physics_process(dt):
	if step==Step.END: return
	var v := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	v=v.normalized().rotated(Vector3.UP,yaw)*dt*2.45
	for delta in [Vector3(v.x,0,0),Vector3(0,0,v.z)]:
		if walkable(view.position+delta): view.position+=delta
	hands.position.y=sin(elapsed*11)*0.006 if v.length()>0 else 0.0

func aim_zone() -> int:
	var p := view.position
	var dir := -view.basis.z
	if dir.z>=-0.1 or p.z>0.8 or p.z< -1.85: return -1
	var hit := p+dir*((FIRE.z-p.z)/dir.z)
	if p.z>0 and not is_zero_approx(dir.z):
		var aperture := p.x-dir.x*p.z/dir.z
		if aperture<0 or aperture>0.88: return -1
	if absf(hit.y-FIRE.y)>0.27 or absf(hit.x-FIRE.x)>0.48: return -1
	return clampi(int((hit.x-FIRE.x+0.48)/0.32),0,2)

func spray(dt: float, zone: int):
	charge=maxf(0,charge-dt)
	if zone>=0:
		zones[zone]=maxf(0,zones[zone]-dt*1.65)
	if zones.max()==0:
		step=Step.LEAVE
		hands.stop()
	elif charge<=0:
		finish("Заряд исчерпан. Прекратите тушение и эвакуируйтесь.")

func _process(dt):
	elapsed+=dt
	var zone := aim_zone()
	var trigger := step==Step.AIM and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	var distance := 3.0
	if view.basis.z.z > 0.1:
		distance = clampf((view.position.z - FIRE.z) / view.basis.z.z, 1.2, 5.0)
	if step != Step.END and hands.advance(dt, trigger, distance):
		spray(dt,zone)
	var power: float=(zones[0]+zones[1]+zones[2])/3.0
	flame.set_shader_parameter("strength",power)
	glow.light_energy=power*(2.3+sin(elapsed*19)*0.28)
	title.text="ПОЖАРОТУШЕНИЕ     /     1 ЭТАЖ     /     КАБИНЕТ 105      •      %d / 9" % mini(step+1,9)
	hint.text=TASKS[step]
	status.text="Учебная ситуация   •   При дыме, росте огня или угрозе пути отхода немедленно выходите"
	if step==Step.CALL: status.text="Учебный вызов   •   "+digits+"   •   Адрес объекта, кабинет 105, горит электрооборудование, имя звонящего"
	if step==Step.CALL and digits=="112":
		status.text="112   •   Какие сведения передадите диспетчеру?"
		hint.text="1   Адрес, этаж, кабинет, что горит, угроза людям, фамилия     /     2   Только номер кабинета"
	if step==Step.AIM:
		status.text="Заряд %d%%     •     Левый край %d%%     Центр %d%%     Правый край %d%%" % [ceil(charge*12.5),100-zones[0]*100,100-zones[1]*100,100-zones[2]*100]
		if view.position.z>0.8: status.text="Вернитесь к двери 105. Держите путь отхода свободным."
		elif view.position.z< -1.85: status.text="Слишком близко. Отойдите к двери."
		if not hands.ready_to_aim():
			hint.text="Извлечение чеки и наведение раструба…"
	if elapsed<until and step<Step.AIM: status.text=message
	if step==Step.END:
		status.text=result
		title.text="ИТОГ ТРЕНИРОВКИ   /   КАБИНЕТ 105"
	cross.modulate=Color.GREEN if step==Step.AIM and hands.ready_to_aim() and zone>=0 else Color.WHITE
	target.visible=step in [Step.DOOR,Step.TAKE,Step.LEAVE] or (step==Step.AIM and view.position.z>0.8)
	if target.visible:
		var take := step==Step.TAKE and view.position.z>0.92
		var point := extinguisher_position() if take else DOOR
		target.text=("Огнетушитель" if take else "Дверь 105")+"  •  %.1f м" % view.position.distance_to(point)
		var screen := view.unproject_position(point) if not view.is_position_behind(point) else Vector2(-1,540)
		if screen.x<0 or screen.x>1920:
			var right := view.to_local(point).x>0
			screen.x=1700 if right else 220
			target.text=("→  " if right else "←  ")+target.text
		target.position=Vector2(clampf(screen.x,200,1720)-960,clampf(screen.y-90,140,860))

func extinguisher_position() -> Vector3:
	return extinguisher.position+Vector3.UP*0.53
