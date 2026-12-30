extends Node
## Sessão do jogo, saves e ranking.

const VERSAO_SAVE := 2
const TEMPO_FASE2 := 300.0
const TEMPO_MINIMO_RETORNO := 120.0
const MAX_APELIDO := 12
const MAX_RANKING := 50
const CUSTO_DICA := 15.0
const CENA_MENU := "res://scenes/main_menu.tscn"
const CENA_FASE1 := "res://scenes/Level1.tscn"
const CENA_FASE2 := "res://scenes/Level_2.tscn"
const CENA_FINAL := "res://scenes/tela_final.tscn"
const PUZZLES_FASE1: Array[String] = ["formas", "numeros", "setas"]
const PUZZLES_FASE2: Array[String] = ["formas", "cores", "quebra"]

## Pasta dos arquivos do jogo. Os testes trocam para não tocar nos saves reais.
var pasta := "user://"
var player_nickname := ""
var fase_atual := 1
var tempo_total := 0.0
var concluido := false
var estado_fase1: Dictionary = {}
var estado_fase2: Dictionary = {}
## Lido pela tela final.
var resultado: Dictionary = {}
## Dicas já pagas nesta sessão.
var dicas_vistas: Dictionary = {}


static func limpar_apelido(texto: String) -> String:
	var limpo := ""
	for caractere in texto.strip_edges():
		if _caractere_valido(caractere.unicode_at(0)):
			limpo += caractere
	limpo = limpo.strip_edges()
	return limpo.left(MAX_APELIDO).strip_edges()


static func _caractere_valido(c: int) -> bool:
	if c >= 48 and c <= 57:
		return true
	if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
		return true
	# Letras acentuadas (Latin-1 e Latin estendido), sem os sinais × e ÷.
	if c >= 0x00C0 and c <= 0x024F and c != 0x00D7 and c != 0x00F7:
		return true
	return c == 32 or c == 95 or c == 45


static func formatar_tempo(s: float) -> String:
	var total := int(maxf(s, 0.0))
	return "%02d:%02d" % [floori(total / 60.0), total % 60]


func caminho_save(apelido: String) -> String:
	return pasta + "savegame_%s.dat" % limpar_apelido(apelido)


func existe_save(apelido: String) -> bool:
	if limpar_apelido(apelido).is_empty():
		return false
	var caminho := caminho_save(apelido)
	return FileAccess.file_exists(caminho) or FileAccess.file_exists(caminho.get_basename() + ".save")


func novo_jogo(apelido: String) -> void:
	player_nickname = limpar_apelido(apelido)
	fase_atual = 1
	tempo_total = 0.0
	concluido = false
	estado_fase1 = {}
	estado_fase2 = {}
	resultado = {}
	dicas_vistas = {}


## Devolve o texto da dica. A primeira vez custa 15 s no tempo total.
func usar_dica(chave: String, texto: String) -> String:
	if dicas_vistas.has(chave):
		return texto
	dicas_vistas[chave] = true
	tempo_total += CUSTO_DICA
	return "%s (+%d s)" % [texto, int(CUSTO_DICA)]


func cena_da_fase() -> String:
	return CENA_FASE2 if fase_atual == 2 else CENA_FASE1


func salvar() -> bool:
	if limpar_apelido(player_nickname).is_empty():
		return false
	var caminho := caminho_save(player_nickname)
	_guardar_copia_antiga(caminho)
	var dados := {
		"versao": VERSAO_SAVE,
		"nickname": player_nickname,
		"fase_atual": fase_atual,
		"tempo_total": tempo_total,
		"concluido": concluido,
		"timestamp": Time.get_unix_time_from_system(),
		"fase1": estado_fase1,
		"fase2": estado_fase2,
	}
	return _gravar_texto(caminho, JSON.stringify(dados))


func carregar_save(caminho: String) -> bool:
	var dados := _ler_save(caminho)
	if dados.is_empty():
		return false
	player_nickname = dados["nickname"]
	fase_atual = dados["fase_atual"]
	tempo_total = dados["tempo_total"]
	concluido = dados["concluido"]
	estado_fase1 = dados["fase1"]
	estado_fase2 = dados["fase2"]
	resultado = {}
	return true


## Saves que podem ser carregados, do mais recente para o mais antigo.
func listar_saves() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var dir := DirAccess.open(pasta)
	if dir == null:
		return lista
	var arquivos := dir.get_files()
	var por_apelido := {}
	for arquivo in arquivos:
		var extensao := arquivo.get_extension()
		if not arquivo.begins_with("savegame_") or (extensao != "dat" and extensao != "save"):
			continue
		# O formato .save só vale quando não há .dat do mesmo apelido.
		if extensao == "save" and arquivos.has(arquivo.get_basename() + ".dat"):
			continue
		var caminho := pasta + arquivo
		var dados := _ler_save(caminho)
		if dados.is_empty():
			push_warning("Save ilegível ignorado: %s" % arquivo)
			continue
		var fase: int = dados["fase_atual"]
		var estado: Dictionary = dados["fase2"] if fase == 2 else dados["fase1"]
		var resolvidos := 0
		for nome in (PUZZLES_FASE2 if fase == 2 else PUZZLES_FASE1):
			if estado.get(nome, false):
				resolvidos += 1
		var item := {
			"caminho": caminho,
			"apelido": dados["nickname"],
			"fase": fase,
			"resolvidos": resolvidos,
			"timestamp": dados["timestamp"],
			"concluido": dados["concluido"],
		}
		var chave := limpar_apelido(item["apelido"]).to_lower()
		if not por_apelido.has(chave) or por_apelido[chave]["timestamp"] < item["timestamp"]:
			por_apelido[chave] = item
	for item in por_apelido.values():
		if not item["concluido"]:
			item.erase("concluido")
			lista.append(item)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["timestamp"] > b["timestamp"])
	return lista


## Marca o jogo como concluído e devolve a posição no ranking.
func registrar_vitoria() -> int:
	concluido = true
	salvar()
	return add_score(player_nickname, tempo_total)


## Guarda o menor tempo do apelido e devolve a posição (a partir de 1).
func add_score(apelido: String, tempo: float) -> int:
	var ranking := load_ranking()
	var melhor := tempo
	for i in range(ranking.size() - 1, -1, -1):
		if ranking[i]["nickname"] == apelido:
			melhor = minf(melhor, ranking[i]["time"])
			ranking.remove_at(i)
	var posicao := 0
	while posicao < ranking.size() and ranking[posicao]["time"] <= melhor:
		posicao += 1
	ranking.insert(posicao, {"nickname": apelido, "time": melhor})
	if ranking.size() > MAX_RANKING:
		ranking.resize(MAX_RANKING)
	_gravar_texto(pasta + "ranking_completo.dat", JSON.stringify(ranking))
	return posicao + 1


func load_ranking() -> Array:
	return _ler_ranking(pasta + "ranking_completo.dat")


## Recordes da versão 1.0, que só contavam a fase 1. O arquivo nunca é alterado.
func load_ranking_antigo() -> Array:
	return _ler_ranking(pasta + "ranking.dat")


func _ler_ranking(caminho: String) -> Array:
	var lista: Array = []
	if not FileAccess.file_exists(caminho):
		return lista
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(caminho)) != OK or typeof(json.data) != TYPE_ARRAY:
		push_warning("Ranking ilegível: %s" % caminho)
		return lista
	for entrada in json.data:
		if typeof(entrada) == TYPE_DICTIONARY and entrada.has("nickname") and entrada.has("time"):
			lista.append({"nickname": str(entrada["nickname"]), "time": float(entrada["time"])})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] < b["time"])
	return lista


func _gravar_texto(caminho: String, texto: String) -> bool:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var temporario := caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		push_error("Não foi possível gravar %s" % temporario)
		return false
	arquivo.store_string(texto)
	arquivo.close()
	var erro := DirAccess.rename_absolute(temporario, caminho)
	if erro != OK:
		push_error("Não foi possível substituir %s (erro %d)" % [caminho, erro])
		return false
	return true


## Antes de sobrescrever um save da versão 1.0, guarda uma cópia .bak.
func _guardar_copia_antiga(caminho: String) -> void:
	if not FileAccess.file_exists(caminho) or FileAccess.file_exists(caminho + ".bak"):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(caminho)) == OK:
		if typeof(json.data) == TYPE_DICTIONARY and json.data.has("versao"):
			return
	DirAccess.copy_absolute(caminho, caminho + ".bak")


## Lê qualquer formato de save e devolve no formato atual. Vazio se ilegível.
func _ler_save(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var bruto: Dictionary = {}
	if caminho.get_extension() == "save":
		bruto = _ler_binario(caminho)
	else:
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(caminho)) == OK and typeof(json.data) == TYPE_DICTIONARY:
			bruto = json.data
	if bruto.is_empty():
		return {}
	var apelido := str(bruto.get("nickname", bruto.get("player_name", "")))
	if limpar_apelido(apelido).is_empty():
		apelido = caminho.get_file().get_basename().trim_prefix("savegame_")
	apelido = limpar_apelido(apelido)
	if apelido.is_empty():
		return {}
	var dados := {
		"nickname": apelido,
		"fase_atual": clampi(int(_numero(bruto.get("fase_atual"), 1.0)), 1, 2),
		"tempo_total": maxf(_numero(bruto.get("tempo_total"), 0.0), 0.0),
		"concluido": bool(bruto.get("concluido", false)),
		"timestamp": _numero(bruto.get("timestamp"), float(FileAccess.get_modified_time(caminho))),
		"fase1": {},
		"fase2": {},
	}
	if bruto.has("versao"):
		for chave in ["fase1", "fase2"]:
			if typeof(bruto.get(chave)) == TYPE_DICTIONARY:
				dados[chave] = bruto[chave]
	else:
		_migrar(bruto, dados, caminho.get_extension() == "save")
	return dados


## Saves antigos: as posições são descartadas, porque o mapa mudou.
func _migrar(bruto: Dictionary, dados: Dictionary, binario: bool) -> void:
	dados["fase1"] = {
		"formas": bool(bruto.get("shape_completed", false)),
		"numeros": bool(bruto.get("number_completed", false)),
		"setas": bool(bruto.get("arrow_completed", false)),
	}
	dados["concluido"] = false
	if binario:
		dados["fase_atual"] = 1
		dados["tempo_total"] = 0.0
		return
	var tempo := 0.0
	if bruto.has("timestamp") and bruto.has("start_time"):
		tempo = clampf(_numero(bruto["timestamp"], 0.0) - _numero(bruto["start_time"], 0.0), 0.0, 3600.0)
	dados["tempo_total"] = tempo


func _ler_binario(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null or arquivo.get_length() < 8:
		return {}
	# Confere o cabeçalho antes do get_var, para lixo não gerar erro do motor.
	var tamanho := arquivo.get_32()
	var tipo := arquivo.get_32() & 0xFF
	if tamanho != arquivo.get_length() - 4 or tipo != TYPE_DICTIONARY:
		return {}
	arquivo.seek(0)
	var valor: Variant = arquivo.get_var()
	return valor if typeof(valor) == TYPE_DICTIONARY else {}


func _numero(valor: Variant, padrao: float) -> float:
	if typeof(valor) == TYPE_FLOAT or typeof(valor) == TYPE_INT:
		return float(valor)
	return padrao
