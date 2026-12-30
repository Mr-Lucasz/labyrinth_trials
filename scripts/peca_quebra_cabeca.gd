extends Area2D
## Uma peça do quebra-cabeça. Quem decide as trocas é o puzzle.

signal clicada

@export var id_peca_atual: int = 0:
	set(valor):
		id_peca_atual = valor
		if sprite:
			sprite.frame = valor
@export var id_peca_correta: int = 0

## Fundo opaco: várias peças da figura são quase só transparência.
var cor_fundo := Color(0.86, 0.8, 0.62):
	set(valor):
		cor_fundo = valor
		queue_redraw()

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	input_pickable = false
	sprite.frame = id_peca_atual


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicada.emit()


func _draw() -> void:
	draw_set_transform_matrix(sprite.transform)
	draw_rect(sprite.get_rect(), cor_fundo)


func set_interativo(ativo: bool) -> void:
	input_pickable = ativo
