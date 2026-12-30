class_name Pickable
extends StaticBody2D
## Item que o jogador carrega (formas e números da fase 1).

@export var item_type: String = ""   # "Triangulo", "Circulo", "Quadrado" ou "Numero1".."Numero3"

## Peça certa já encaixada não sai mais do lugar.
var travado := false
var slot_atual: Slot = null
var carregado := false

var _destaque := false
var _nome := ""

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("pickable")
	_nome = item_type.to_lower()
	_sprite.material = Arte.sem_luz()
	_vestir()


func _process(_delta: float) -> void:
	Arte.ajustar(_sprite, global_position)


## Textura conforme o estado: no chão, em destaque ou na mão.
func _vestir() -> void:
	var sufixo := "_destaque" if _destaque else ""
	if carregado and not eh_forma():
		sufixo = "_mao"
	_sprite.texture = Arte.tex("itens/%s%s.png" % [_nome, sufixo])
	Arte.ajustar(_sprite, global_position)


func eh_forma() -> bool:
	return not item_type.begins_with("Numero")


func pode_interagir(jogador: Node2D) -> bool:
	return not travado and not carregado and jogador.carregado == null


func texto_dica() -> String:
	return "[E] Pegar"


func interagir(jogador: Node2D) -> void:
	jogador.pegar(self)


func set_destaque(ativo: bool) -> void:
	_destaque = ativo
	_vestir()


func ser_pego() -> void:
	if slot_atual != null:
		slot_atual.liberar()
	carregado = true
	_destaque = false
	$CollisionShape2D.set_deferred("disabled", true)
	z_index = 101
	_vestir()


func deixar_no_chao(posicao: Vector2) -> void:
	carregado = false
	global_position = posicao
	z_index = 1
	$CollisionShape2D.set_deferred("disabled", false)
	_vestir()


## Pisca em vermelho quando a ordem dos números está errada.
func piscar_erro() -> void:
	var tween := create_tween()
	_sprite.self_modulate = Color(1.0, 0.35, 0.3)
	tween.tween_interval(0.4)
	tween.tween_property(_sprite, "self_modulate", Color.WHITE, 0.1)
