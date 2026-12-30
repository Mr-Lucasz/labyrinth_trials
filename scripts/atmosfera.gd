class_name Atmosfera
extends Node2D
## Luz ambiente, luzes que seguem coisas, partículas e vinheta. Obedece a "Efeitos visuais".

const AMBIENTE := {
	"fase1": Color(0.64, 0.65, 0.57),
	"fase2": Color(0.93, 0.97, 1.0),
}
const AMBIENTE_REDUZIDO := {
	"fase1": Color(0.82, 0.83, 0.75),
	"fase2": Color(0.95, 0.98, 1.0),
}

@export var cenario: Cenario
@export var jogador: Node2D
@export var portal: Portal
## Só na fase 2.
@export var cristal: Node2D

var reduzidos := false

var _ambiente: CanvasModulate
var _luz_jogador: PointLight2D
var _luz_portal: PointLight2D
var _luz_cristal: PointLight2D
var _particulas: Array[CPUParticles2D] = []
var _poeira: CPUParticles2D
var _vinheta: CanvasLayer
var _sol: Sprite2D
var _tempo := 0.0


func _ready() -> void:
	# A raiz da fase 2 é escalada; luzes e partículas são medidas em unidades do mundo.
	global_transform = Transform2D.IDENTITY
	_ambiente = CanvasModulate.new()
	add_child(_ambiente)
	_luz_jogador = _luz("luz_74.png", Color(1.0, 0.84, 0.58), 0.42)
	_luz_portal = _luz("luz_70.png", Color(0.3, 1.0, 0.6), 0.8)
	_luz_portal.visible = false
	if cristal != null:
		_luz_cristal = _luz("luz_56.png", Color(1.0, 0.78, 0.25), 0.2)
	# Nas ruínas já é dia: luz somada em excesso estoura o arenito.
	if cenario.fase == "fase2":
		_luz_jogador.energy = 0.16
	_criar_particulas()
	_criar_vinheta()
	if cenario.fase == "fase2":
		_criar_sol()
	Config.efeitos_mudaram.connect(aplicar)
	aplicar.call_deferred()


func aplicar() -> void:
	reduzidos = Config.efeitos_visuais == "reduzidos"
	_ambiente.color = (AMBIENTE_REDUZIDO if reduzidos else AMBIENTE)[cenario.fase]
	for luz: PointLight2D in get_tree().get_nodes_in_group("luz_com_sombra"):
		luz.shadow_enabled = not reduzidos
	for p in _particulas:
		p.emitting = not reduzidos
		p.visible = not reduzidos
	_luz_jogador.visible = not reduzidos
	if _luz_cristal != null:
		_luz_cristal.visible = not reduzidos
	_vinheta.visible = not reduzidos
	if _sol != null:
		_sol.visible = not reduzidos


func _process(delta: float) -> void:
	_tempo += delta
	var camera := get_viewport().get_camera_2d()
	if _poeira != null and camera != null:
		_poeira.global_position = camera.get_screen_center_position()
	if jogador != null:
		_luz_jogador.global_position = jogador.global_position + Vector2(0.0, 20.0)
	if _luz_cristal != null:
		_luz_cristal.global_position = cristal.to_global((cristal as Sprite2D).offset)
	if portal != null:
		_luz_portal.visible = portal.ativo
		_luz_portal.global_position = portal.centro_desenho()
		var forca := 0.8 if cenario.fase == "fase1" else 0.45
		_luz_portal.energy = forca + 0.08 * sin(_tempo * 3.0)


func _luz(textura: String, cor: Color, energia: float) -> PointLight2D:
	var luz := PointLight2D.new()
	luz.texture = Arte.tex("luz/" + textura)
	luz.color = cor
	luz.energy = energia
	add_child(luz)
	return luz


## Poeira na masmorra; vaga-lumes nas ruínas.
func _criar_particulas() -> void:
	if cenario.fase == "fase1":
		# Uma tela e pouco de poeira, que acompanha a câmera.
		_poeira = _particula(jogador.global_position, Vector2(1000.0, 580.0), 26, 6.0, Color(1.0, 0.93, 0.7, 0.4))
		_poeira.direction = Vector2(1.0, 0.4)
		_poeira.initial_velocity_min = 6.0
		_poeira.initial_velocity_max = 18.0
		return
	for ponto: Array in cenario.dados["vagalumes"]:
		var p := _particula(cenario.mundo(Vector2(ponto[0], ponto[1])), Vector2(90.0, 70.0), 3, 3.5,
				Color(0.95, 1.0, 0.45, 0.95))
		p.direction = Vector2.UP
		p.spread = 180.0
		p.initial_velocity_min = 8.0
		p.initial_velocity_max = 30.0


func _particula(onde: Vector2, meia: Vector2, quantas: int, vida: float, cor: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = onde
	p.amount = quantas
	p.lifetime = vida
	p.preprocess = vida
	p.texture = Arte.tex("luz/ponto.png")
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = meia
	p.gravity = Vector2.ZERO
	p.scale_amount_min = Arte.U
	p.scale_amount_max = Arte.U
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	rampa.colors = PackedColorArray([Color(cor, 0.0), cor, cor, Color(cor, 0.0)])
	p.color_ramp = rampa
	p.material = Arte.sem_luz()
	p.z_index = 102
	add_child(p)
	_particulas.append(p)
	return p


func _criar_vinheta() -> void:
	_vinheta = CanvasLayer.new()
	_vinheta.layer = 5          # abaixo do HUD
	var degrade := Gradient.new()
	degrade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	degrade.offsets = PackedFloat32Array([0.0, 0.68, 0.76, 0.84, 0.92])
	degrade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.08), Color(0, 0, 0, 0.16),
			Color(0, 0, 0, 0.26), Color(0, 0, 0, 0.36)])
	var textura := GradientTexture2D.new()
	textura.gradient = degrade
	textura.width = 384
	textura.height = 216
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.08, 1.08)
	var quadro := TextureRect.new()
	quadro.texture = textura
	quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quadro.stretch_mode = TextureRect.STRETCH_SCALE
	quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vinheta.add_child(quadro)
	add_child(_vinheta)


func _criar_sol() -> void:
	_sol = Sprite2D.new()
	_sol.texture = Arte.tex("fase2/sol.png")
	_sol.centered = false
	_sol.position = cenario.origem
	_sol.scale = Vector2(Arte.U, Arte.U)
	_sol.z_index = Cenario.Z_SOL
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sol.material = soma
	add_child(_sol)
