extends StaticBody2D
## Cria as colisões das paredes a partir de retângulos medidos na imagem do mapa.

@export var mapa: Sprite2D
@export var retangulos: Array[Rect2] = []   # em pixels da imagem do mapa


func _ready() -> void:
	var escala := mapa.global_scale.abs()
	var meio := mapa.texture.get_size() / 2.0
	for retangulo in retangulos:
		var forma := RectangleShape2D.new()
		forma.size = retangulo.size * escala
		var colisor := CollisionShape2D.new()
		colisor.shape = forma
		add_child(colisor)
		colisor.global_transform = Transform2D(0.0, mapa.to_global(retangulo.get_center() - meio))
