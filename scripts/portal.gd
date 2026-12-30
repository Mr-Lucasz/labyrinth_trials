class_name Portal
extends Area2D
## Saída da fase. Só funciona depois de ativado.

signal atravessado

## Meio eixo horizontal e vertical da elipse desenhada.
@export var raio_desenho := Vector2(80, 100)
## Centro da elipse em relação à área de detecção.
@export var deslocamento_desenho := Vector2.ZERO

var ativo := false

var _usado := false
var _tempo := 0.0
var _particulas: CPUParticles2D
var _quadros_para_conferir := 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_ao_entrar)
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
	_particulas.scale_amount_min = 4.0
	_particulas.scale_amount_max = 8.0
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
	var cor := Color(0.03, 0.05, 0.02, 0.6)
	var raio := raio_desenho
	if ativo:
		var pulso := 0.5 + 0.5 * sin(_tempo * 3.0)
		cor = Color(0.2, 0.95, 0.5, 0.55 + 0.25 * pulso)
		raio *= 0.94 + 0.06 * pulso
	var pontos := PackedVector2Array()
	for i in 40:
		var angulo := TAU * i / 40.0
		pontos.append(deslocamento_desenho + Vector2(cos(angulo), sin(angulo)) * raio)
	draw_colored_polygon(pontos, cor)


func _ao_entrar(corpo: Node2D) -> void:
	if ativo and not _usado and corpo.is_in_group("player"):
		_usado = true
		atravessado.emit()
