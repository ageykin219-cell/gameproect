extends Control

var game
var font := ThemeDB.fallback_font
const MINT := Color("79e1d2")
const GOLD := Color("ffb651")
const WHITE := Color("f3f8ff")
const SOFT := Color("b6cee5")
const DARK := Color("14282ef5")
var buttons := []

func words(s: String, x: float,y: float, px: int, color := WHITE, center := false):
	var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p := Vector2(x-w*0.5 if center else x,y)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func button(r: Rect2, s: String, action: int, hot: bool):
	var hover = r.has_point(get_local_mouse_position())
	var color := MINT if hot else Color("3c555a")
	if hover: color = color.lightened(0.22)
	draw_rect(r,color)
	words(s,r.get_center().x,r.position.y+34,19,DARK if hot else WHITE,true)
	buttons.append([r,action])

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for b in buttons:
			if b[0].has_point(e.position):
				game.command(b[1])
				accept_event()
				return

func _process(_dt):
	queue_redraw()

func _draw():
	if game==null: return
	var view = game.get_status()
	var center := size*0.5
	buttons.clear()
	if view.state != 1:
		draw_rect(Rect2(Vector2.ZERO,size),Color("05132754"))
		var left := 50.0
		var y := center.y-283
		draw_rect(Rect2(left,y,480,566),DARK)
		draw_rect(Rect2(left,y,5,566),MINT)
		words("ПОРТОВЫЙ КВАРТАЛ    /    УПМ",left+35,y+48,16,MINT)
		words(["ВЕКТОР","","ПАУЗА","ФИНИШ"][view.state],left+31,y+125,62)
		if view.state==0:
			words("Целься в крышу или башню.",left+35,y+173,19)
			words("Удерживай кнопку мыши для тяги.",left+35,y+203,19)
			words("ЛКМ / ПКМ     левый и правый трос",left+35,y+254,17,SOFT)
			words("W / S   коррекция      A / D   в стороны",left+35,y+283,17,SOFT)
			words("Пробел   газ (зажать)     F   помощь     M   звук",left+35,y+312,17,SOFT)
			button(Rect2(left+35,y+348,406,52),"1    /    Свободный полёт",1,true)
			button(Rect2(left+35,y+413,406,52),"2    /    Трасса на время",2,false)
		else:
			words("Кольца    %d / %d" % [view.gate,view.count] if view.race else "Свободный полёт",left+35,y+182,22)
			words("%.2f с" % view.time,left+35,y+242,41,GOLD)
			button(Rect2(left+35,y+304,406,52),"Продолжить" if view.state==2 else "Повторить",3,true)
			button(Rect2(left+35,y+369,406,52),"Главное меню",4,false)
		words("Рекорд    "+("%.2f с" % view.best if view.best>0 else "—"),left+35,y+525,17,GOLD)
		button(Rect2(left+331,y+493,110,46),"Выход",5,false)
		return
	draw_rect(Rect2(25,24,295,87),DARK)
	words("КОЛЬЦА    %02d / %02d"%[view.gate,view.count] if view.race else "СВОБОДНЫЙ ПОЛЁТ",44,55,17,MINT)
	words("%.2f с"%view.time,43,94,28)
	draw_rect(Rect2(size.x-295,24,270,87),DARK)
	words("ГАЗ   %d%%"%view.gas,size.x-275,60,20,GOLD)
	words("%d м/с"%view.speed,size.x-128,60,20)
	draw_rect(Rect2(size.x-274,80,228,8),Color("384d61"))
	draw_rect(Rect2(size.x-274,80,2.28*view.gas,8),GOLD)
	if view.marker.x>0:
		draw_arc(view.marker,5,0,TAU,20,DARK,4,true)
		draw_arc(view.marker,5,0,TAU,20,GOLD,2,true)
	if view.hint!="":
		draw_rect(Rect2(center.x-180,115,360,36),DARK)
		words(view.hint,center.x,140,17,WHITE,true)
	var color := MINT if view.aim else Color("ff796f")
	draw_arc(center,7,0,TAU,30,DARK,5,true)
	draw_arc(center,7,0,TAU,30,color,2,true)
	draw_circle(center,1.7,WHITE)
	for i in 2:
		var start := PI*0.62 if i==0 else -PI*0.38
		draw_arc(center,17,start,start+PI*(0.76 if view.latched[i] or not view.held[i] else 0.3),30,(MINT if i==0 else GOLD) if view.held[i] else Color("ffffff70"),3,true)
	if view.race:
		var p: Vector2 = view.target
		var q := p.clamp(Vector2(80,150),size-Vector2(80,110))
		draw_rect(Rect2(q.x-51,q.y-47,102,32),DARK)
		words("%02d   ·   %d м" % [view.gate+1,view.distance],q.x,q.y-25,15,GOLD,true)
		if p.distance_to(q)>5:
			var dir := (p-q).normalized()
			draw_line(q,q+dir*18,GOLD,4)
			draw_line(q+dir*18,q+dir*10+dir.orthogonal()*7,GOLD,3)
			draw_line(q+dir*18,q+dir*10-dir.orthogonal()*7,GOLD,3)
	draw_rect(Rect2(center.x-294,size.y-58,588,39),DARK)
	words("W / S   вверх / вниз     •     F   помощь     •     + / −   мышь     •     R   заново     •     Esc",center.x,size.y-32,15,SOFT,true)
	if view.debug:
		draw_rect(Rect2(25,130,295,116),DARK)
		words("F3     /     %d FPS" % Engine.get_frames_per_second(),44,161,16,MINT)
		words("X %.1f    Y %.1f    Z %.1f" % [view.pos.x,view.pos.y,view.pos.z],44,192,16)
		words("Тросы    %.1f м    /    %.1f м"%[view.lens[0],view.lens[1]],44,222,16)

