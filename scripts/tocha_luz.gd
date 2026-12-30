class_name TochaLuz
extends PointLight2D
## Luz de tocha ou braseiro: tremula e anima a chama.

const COR := Color(1.0, 0.62, 0.27)
const ENERGIA := 1.05
const ABAIXO_DA_CHAMA := 70.0

var _chama: Sprite2D
var _fase := 0.0
var _tempo := 0.0
var _base := ENERGIA


func configurar(chama: Sprite2D, onde: Vector2, forca: float) -> void:
	_chama = chama
	_base = ENERGIA * forca
	_fase = fposmod(onde.x * 0.013 + onde.y * 0.007, TAU)
	position = onde + Vector2(0.0, ABAIXO_DA_CHAMA)
	texture = Arte.tex("luz/luz_108.png")
	color = COR
	energy = _base
	shadow_enabled = true
	shadow_color = Color(0.0, 0.0, 0.0, 0.88)
	add_to_group("luz_com_sombra")

	var halo := Sprite2D.new()
	halo.texture = Arte.tex("luz/halo_15.png")
	halo.scale = Vector2(Arte.U, Arte.U)
	halo.position = Vector2(0.0, -ABAIXO_DA_CHAMA)
	halo.modulate = Color(1.0, 0.6, 0.2, 0.3)
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	halo.material = soma
	halo.z_index = -2
	add_child(halo)


func _process(delta: float) -> void:
	_tempo += delta
	energy = _base * (1.0 + 0.07 * sin(7.0 * _tempo + _fase) + 0.04 * sin(13.0 * _tempo + 2.0 * _fase))
	_chama.frame = int(_tempo * 8.0 + _fase) % 4
