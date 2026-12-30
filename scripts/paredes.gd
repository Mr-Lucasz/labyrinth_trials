extends StaticBody2D
## Cria as colisões das paredes a partir dos mesmos retângulos que desenham o cenário.

## res://arte/<fase>/mapa.json: retângulos em pixels da imagem do mapa original.
@export_file("*.json") var dados := ""
@export var mapa: Sprite2D


func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dados))
	var escala := mapa.global_scale.abs()
	var meio := mapa.texture.get_size() / 2.0
	for lista: String in ["retangulos", "agua", "moldura"]:
		for r: Array in d[lista]:
			var retangulo := Rect2(r[0], r[1], r[2], r[3])
			var forma := RectangleShape2D.new()
			forma.size = retangulo.size * escala
			var colisor := CollisionShape2D.new()
			colisor.shape = forma
			add_child(colisor)
			colisor.global_transform = Transform2D(0.0, mapa.to_global(retangulo.get_center() - meio))
