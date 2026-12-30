extends Node
## Volume e tela cheia, gravados em config.cfg.

var musica := 0.6
var efeitos := 0.8
var tela_cheia := false


func _ready() -> void:
	carregar()
	# Os barramentos são criados pelo autoload Som, que entra depois deste.
	aplicar.call_deferred()


func caminho() -> String:
	return Global.pasta + "config.cfg"


func carregar() -> void:
	musica = 0.6
	efeitos = 0.8
	tela_cheia = false
	var arquivo := ConfigFile.new()
	if not FileAccess.file_exists(caminho()) or arquivo.load(caminho()) != OK:
		return
	musica = clampf(float(arquivo.get_value("audio", "musica", musica)), 0.0, 1.0)
	efeitos = clampf(float(arquivo.get_value("audio", "efeitos", efeitos)), 0.0, 1.0)
	tela_cheia = bool(arquivo.get_value("video", "tela_cheia", tela_cheia))


func salvar() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("audio", "musica", musica)
	arquivo.set_value("audio", "efeitos", efeitos)
	arquivo.set_value("video", "tela_cheia", tela_cheia)
	DirAccess.make_dir_recursive_absolute(Global.pasta)
	if arquivo.save(caminho()) != OK:
		push_warning("Não foi possível salvar as configurações.")


func aplicar() -> void:
	_aplicar_volume("Musica", musica)
	_aplicar_volume("Efeitos", efeitos)
	if DisplayServer.get_name() == "headless":
		return
	var modo := DisplayServer.window_get_mode()
	var em_tela_cheia := modo == DisplayServer.WINDOW_MODE_FULLSCREEN
	if tela_cheia != em_tela_cheia:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)


func definir_musica(valor: float) -> void:
	musica = clampf(valor, 0.0, 1.0)
	aplicar()
	salvar()


func definir_efeitos(valor: float) -> void:
	efeitos = clampf(valor, 0.0, 1.0)
	aplicar()
	salvar()


func definir_tela_cheia(valor: bool) -> void:
	tela_cheia = valor
	aplicar()
	salvar()


func _aplicar_volume(barramento: String, valor: float) -> void:
	var indice := AudioServer.get_bus_index(barramento)
	if indice < 0:
		return
	AudioServer.set_bus_mute(indice, valor <= 0.0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(valor, 0.0001)))
