extends Area2D
## Peça do puzzle de formas: cada clique troca a forma.

signal forma_alterada
enum Formas { CIRCULO, QUADRADO, TRIANGULO }

@export var forma_atual: Formas = Formas.CIRCULO:
	set(value):
		forma_atual = value
		if sprite:
			sprite.frame = forma_atual

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	sprite.frame = forma_atual
	input_pickable = false


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		avancar()


func avancar() -> void:
	forma_atual = ((forma_atual + 1) % 3) as Formas
	Som.tocar("girar")
	forma_alterada.emit()


func set_interativo(ativo: bool) -> void:
	input_pickable = ativo
