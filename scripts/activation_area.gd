class_name AreaPuzzle
extends Area2D
## Região de onde o jogador entra no modo puzzle.

signal solicitado(area: AreaPuzzle)

@export var puzzle: Node2D
@export var zoom_foco := 0.95
## Ajuste do centro da câmera, para peças que passam da moldura.
@export var deslocamento_foco := Vector2.ZERO

var _cor := Color.WHITE


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	_cor = puzzle.modulate


func pode_interagir(jogador: Node2D) -> bool:
	return puzzle != null and not puzzle.resolvido and jogador.carregado == null


func texto_dica() -> String:
	return "[E] Resolver puzzle"


func interagir(_jogador: Node2D) -> void:
	solicitado.emit(self)


## Centro da forma mais próxima (o nó da área fica na origem da fase).
func ponto_interacao(de: Vector2) -> Vector2:
	var melhor := global_position
	var menor := INF
	for filho in get_children():
		var colisor := filho as CollisionShape2D
		if colisor != null and de.distance_to(colisor.global_position) < menor:
			menor = de.distance_to(colisor.global_position)
			melhor = colisor.global_position
	return melhor


func set_destaque(ativo: bool) -> void:
	puzzle.modulate = Color(1.2, 1.2, 1.0) if ativo else _cor
