class_name Pickable
extends StaticBody2D
## Item que o jogador carrega (formas e números da fase 1).

const ESCALA_CARREGADO := 0.55

@export var item_type: String = ""   # "Triangulo", "Circulo", "Quadrado" ou "Numero1".."Numero3"

## Peça certa já encaixada não sai mais do lugar.
var travado := false
var slot_atual: Slot = null
var carregado := false

var _escala := Vector2.ONE
var _cor := Color.WHITE
var _escala_sprite := Vector2.ONE
var _tween: Tween

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("pickable")
	_escala = scale
	_cor = modulate
	_escala_sprite = _sprite.scale


func eh_forma() -> bool:
	return not item_type.begins_with("Numero")


func pode_interagir(jogador: Node2D) -> bool:
	return not travado and not carregado and jogador.carregado == null


func texto_dica() -> String:
	return "[E] Pegar"


func interagir(jogador: Node2D) -> void:
	jogador.pegar(self)


func set_destaque(ativo: bool) -> void:
	modulate = Color(1.35, 1.35, 1.0) if ativo else _cor
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_sprite, "scale", _escala_sprite * (1.06 if ativo else 1.0), 0.12)


func ser_pego() -> void:
	if slot_atual != null:
		slot_atual.liberar()
	set_destaque(false)
	carregado = true
	$CollisionShape2D.set_deferred("disabled", true)
	z_index = 101
	scale = _escala * ESCALA_CARREGADO


func deixar_no_chao(posicao: Vector2) -> void:
	carregado = false
	global_position = posicao
	scale = _escala
	z_index = 1
	$CollisionShape2D.set_deferred("disabled", false)


## Pisca em vermelho quando a ordem dos números está errada.
func piscar_erro() -> void:
	var tween := create_tween()
	_sprite.self_modulate = Color(1.0, 0.35, 0.3)
	tween.tween_interval(0.4)
	tween.tween_property(_sprite, "self_modulate", Color.WHITE, 0.1)
