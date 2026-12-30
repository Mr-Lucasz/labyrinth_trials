class_name Seta
extends StaticBody2D
## Seta giratória. Cada passo vale 90 graus.

signal girada

@export var passos_inicial := 0
@export var passos_alvo := 0

var passos := 0
var travado := false

var _angulo := 0.0
var _cor := Color.WHITE
var _escala_sprite := Vector2.ONE
var _tween_giro: Tween
var _tween_destaque: Tween

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("arrow")
	_cor = modulate
	_escala_sprite = _sprite.scale
	definir_passos(passos_inicial)


func correta() -> bool:
	return passos == passos_alvo


## Muda o estado sem animação nem som (usado ao carregar).
func definir_passos(novos: int) -> void:
	if _tween_giro != null:
		_tween_giro.kill()
	passos = posmod(novos, 4)
	_angulo = passos * 90.0
	_sprite.rotation_degrees = _angulo
	_colorir()


func girar() -> void:
	passos = posmod(passos + 1, 4)
	_angulo += 90.0
	if _tween_giro != null:
		_tween_giro.kill()
	_tween_giro = create_tween()
	_tween_giro.tween_property(_sprite, "rotation_degrees", _angulo, 0.15)
	_colorir()
	Som.tocar("girar")
	girada.emit()


func pode_interagir(jogador: Node2D) -> bool:
	return not travado and jogador.carregado == null


func texto_dica() -> String:
	return "[E] Girar"


func interagir(_jogador: Node2D) -> void:
	girar()


func set_destaque(ativo: bool) -> void:
	modulate = Color(1.35, 1.35, 1.0) if ativo else _cor
	if _tween_destaque != null:
		_tween_destaque.kill()
	_tween_destaque = create_tween()
	_tween_destaque.tween_property(_sprite, "scale", _escala_sprite * (1.06 if ativo else 1.0), 0.12)


func _colorir() -> void:
	_sprite.self_modulate = Color(0.35, 1.0, 0.35) if correta() else Color.WHITE
