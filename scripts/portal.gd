class_name Portal
extends Area2D
## Saída da fase. Só funciona depois de ativado.

signal atravessado

const QUADROS := 4

## Meio eixo horizontal e vertical da elipse desenhada.
@export var raio_desenho := Vector2(80, 100)
## Centro da elipse em relação à área de detecção.
@export var deslocamento_desenho := Vector2.ZERO
## Vão aberto do arco (4 quadros lado a lado) e onde fica o seu canto, no mundo.
@export var espiral: Texture2D
@export var canto_espiral := Vector2.ZERO

var ativo := false

var _usado := false
var _tempo := 0.0
var _particulas: CPUParticles2D
var _quadros_para_conferir := 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_ao_entrar)
	material = Arte.sem_luz()
	_particulas = CPUParticles2D.new()
	_particulas.position = deslocamento_desenho
	_particulas.amount = 24
	_particulas.lifetime = 1.4
	_particulas.emitting = false
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particulas.emission_rect_extents = raio_desenho * 0.6
	_particulas.direction = Vector2.UP
	_particulas.spread = 20.0
	_particulas.gravity = Vector2.ZERO
	_particulas.initial_velocity_min = 15.0
	_particulas.initial_velocity_max = 40.0
	_particulas.scale_amount_min = 5.0
	_particulas.scale_amount_max = 10.0
	_particulas.texture = Arte.tex("luz/ponto.png")
	_particulas.color = Color(0.7, 1.0, 0.8, 0.8)
	add_child(_particulas)
	queue_redraw()


func ativar(com_som := true) -> void:
	if ativo:
		return
	ativo = true
	_particulas.emitting = true
	queue_redraw()
	if com_som:
		Som.tocar("portal")
	# O jogador pode já estar dentro: confere depois de a física atualizar.
	_quadros_para_conferir = 3


## Centro visível do portal, para a luz.
func centro_desenho() -> Vector2:
	if espiral == null:
		return global_transform * deslocamento_desenho
	return canto_espiral + Vector2(espiral.get_width() / float(QUADROS), espiral.get_height()) * Arte.U / 2.0


func _physics_process(_delta: float) -> void:
	if _quadros_para_conferir > 0:
		_quadros_para_conferir -= 1
		if _quadros_para_conferir == 0:
			for corpo in get_overlapping_bodies():
				_ao_entrar(corpo)


func _process(delta: float) -> void:
	if ativo:
		_tempo += delta
		queue_redraw()


func _draw() -> void:
	# Fechado, o arco do cenário fica escuro; aberto, a espiral gira dentro dele.
	if not ativo or espiral == null:
		return
	var tam := Vector2(espiral.get_width() / float(QUADROS), espiral.get_height())
	var quadro := int(_tempo * 8.0) % QUADROS
	draw_set_transform_matrix(global_transform.affine_inverse())
	draw_texture_rect_region(espiral, Rect2(canto_espiral, tam * Arte.U),
			Rect2(Vector2(tam.x * quadro, 0.0), tam))


func _ao_entrar(corpo: Node2D) -> void:
	if ativo and not _usado and corpo.is_in_group("player"):
		_usado = true
		atravessado.emit()
