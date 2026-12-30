extends Area2D
## Uma peça do quebra-cabeça. Quem decide as trocas é o puzzle.

signal clicada

@export var id_peca_atual: int = 0:
	set(valor):
		id_peca_atual = valor
		if sprite:
			sprite.frame = valor
@export var id_peca_correta: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	input_pickable = false
	sprite.frame = id_peca_atual


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicada.emit()


## Contorno da peça: certa (verde com visto), marcada (amarelo) ou nenhum.
func marcar(selecionada: bool, certa: bool) -> void:
	var marca: Sprite2D = $FeedbackSprite
	marca.visible = selecionada or certa
	marca.frame = 1 if selecionada else 0


func set_interativo(ativo: bool) -> void:
	input_pickable = ativo
