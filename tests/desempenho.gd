extends "res://tests/teste_fluxo.gd"
## Custo de quadro nas duas fases, com efeitos completos e reduzidos.
## Rodar como cena, sem --headless: janela 1920x1080 sem vsync.

const AQUECIMENTO := 90
const AMOSTRAS := 600


func _executar() -> void:
	var raiz := get_tree().root
	get_parent().remove_child(self)
	raiz.add_child(self)
	get_tree().current_scene = null
	Global.pasta = "user://teste/"
	Transicao.duracao = 0.0
	load("res://scripts/pausa.gd").pausar_ao_perder_foco = false
	await _preparar()
	Config.musica = 0.0
	Config.efeitos = 0.0
	Config.aplicar()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i(0, 0))
	print("video: %s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	for cena: Array in [[Global.CENA_FASE1, 1], [Global.CENA_FASE2, 2]]:
		Global.novo_jogo("perf")
		Global.fase_atual = cena[1]
		var fase := await _abrir(cena[0])
		for modo: String in ["completos", "reduzidos"]:
			Config.definir_efeitos_visuais(modo)
			for visao: String in ["jogo", "mapa"]:
				if visao == "mapa":
					await _apertar("mapa")
					await _esperar(0.6)
				await _medir("fase%d %s %s" % [cena[1], modo, visao])
				if visao == "mapa":
					await _apertar("mapa")
					await _esperar(0.6)
		Config.definir_efeitos_visuais("completos")
	get_tree().quit(0)


func _medir(rotulo: String) -> void:
	for i in AQUECIMENTO:
		await get_tree().process_frame
	var tempos: Array[float] = []
	var antes := Time.get_ticks_usec()
	for i in AMOSTRAS:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		tempos.append((agora - antes) / 1000.0)
		antes = agora
	var soma := 0.0
	for t in tempos:
		soma += t
	tempos.sort()
	print("PERF %-24s janela %s  media %.2f ms (%.0f q/s)  p95 %.2f ms  p99 %.2f ms" % [rotulo,
			DisplayServer.window_get_size(), soma / AMOSTRAS, 1000.0 * AMOSTRAS / soma,
			tempos[int(AMOSTRAS * 0.95)], tempos[int(AMOSTRAS * 0.99)]])
