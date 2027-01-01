extends Node
## Hazır zemin: her arazi parçası bir kez küçük bir dokuya boyanır (terrain.gdshader), ekranda
## yalnızca bu doku gösterilir (zemin.gdshader). Eskiden bütün desen her karede ekranın her
## noktası için yeniden hesaplanıyordu; telefonu en çok o ısıtıyordu.
## Güneş ve bulutlar yavaş değiştiği için görünen parçalar sırayla, teker teker tazelenir.

const SIZE := 256.0

var mat: ShaderMaterial          # boyayan gölgelendirici
var res := 512
var used: Array = []             # ekrandaki parçaların yuvaları
var pool: Array = []             # boşta bekleyen yuvalar
var tick := 0
var turn := 0


class Quad:
	extends Node2D
	var tex: Texture2D

	func _draw() -> void:
		if tex != null:
			draw_texture_rect(tex, Rect2(0, 0, 256, 256), false)


class Slot:
	extends RefCounted
	var vp: SubViewport
	var quad: Quad
	var rect := Rect2()
	var dirty := true


func set_res(r: int) -> void:
	if r == res:
		return
	res = r
	for s in used + pool:
		s.vp.size = Vector2i(res, res)
		_aim(s)
	all_dirty()


func _aim(s: Slot) -> void:
	var k := res / SIZE
	s.vp.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, -s.rect.position * k)


func take(pos: Vector2, tex: Texture2D) -> Slot:
	var s: Slot
	if pool.is_empty():
		s = Slot.new()
		s.vp = SubViewport.new()
		s.vp.size = Vector2i(res, res)
		s.vp.disable_3d = true
		s.vp.transparent_bg = true      # alfa kanalında su/çimen bilgisi taşınır
		s.vp.gui_disable_input = true
		s.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		s.quad = Quad.new()
		s.quad.material = mat
		s.quad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.vp.add_child(s.quad)
		add_child(s.vp)
	else:
		s = pool.pop_back()
	s.rect = Rect2(pos, Vector2(SIZE, SIZE))
	s.quad.position = pos
	s.quad.tex = tex
	s.quad.queue_redraw()
	_aim(s)
	s.dirty = true
	used.append(s)
	return s


func drop(s: Slot) -> void:
	used.erase(s)
	s.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pool.append(s)


func all_dirty() -> void:
	for s in used:
		s.dirty = true


func _paint(s: Slot) -> void:
	s.dirty = false
	s.vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## view: ekranda görünen dünya alanı
func update(view: Rect2) -> void:
	tick += 1
	var near := view.grow(24.0)
	var extra := 2
	var seen: Array = []
	for s in used:
		var vis: bool = near.intersects(s.rect)
		if vis:
			seen.append(s)
		if s.dirty and (vis or extra > 0):
			if not vis:
				extra -= 1
			_paint(s)
	if tick % 10 == 0 and not seen.is_empty():
		turn = (turn + 1) % seen.size()
		_paint(seen[turn])
