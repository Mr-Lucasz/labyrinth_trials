class_name Seta
extends StaticBody2D
## Seta giratória. Cada passo vale 90 graus.

signal girada

@export var passos_inicial := 0
@export var passos_alvo := 0

var passos := 0
var travado := false

var _destaque := false
var _tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("arrow")
	_sprite.texture = Arte.tex("itens/setas.png")
	_sprite.hframes = 4
	_sprite.vframes = 4
	_sprite.material = Arte.sem_luz()
	Arte.ajustar(_sprite, global_position)
	definir_passos(passos_inicial)


func correta() -> bool:
	return passos == passos_alvo


## Muda o estado sem animação nem som (usado ao carregar).
func definir_passos(novos: int) -> void:
	if _tween != null:
		_tween.kill()
	passos = posmod(novos, 4)
	Arte.ajustar(_sprite, global_position)
	_vestir()


## Afunda 1 px de arte e volta já apontando para o novo lado.
func girar() -> void:
	passos = posmod(passos + 1, 4)
	if _tween != null:
		_tween.kill()
	Arte.ajustar(_sprite, global_position)
	var casa := _sprite.global_position
	_sprite.global_position = casa + Vector2(0.0, Arte.U)
	_tween = create_tween()
	_tween.tween_interval(0.08)
	_tween.tween_callback(func() -> void:
		_sprite.global_position = casa
		_vestir())
	Som.tocar("girar")
	girada.emit()


func pode_interagir(jogador: Node2D) -> bool:
	return not travado and jogador.carregado == null


func texto_dica() -> String:
	return "[E] Girar"


func interagir(_jogador: Node2D) -> void:
	girar()


func set_destaque(ativo: bool) -> void:
	_destaque = ativo
	_vestir()


func _vestir() -> void:
	_sprite.frame_coords = Vector2i(passos, (2 if _destaque else 0) + (1 if correta() else 0))
