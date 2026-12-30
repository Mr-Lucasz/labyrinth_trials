# Labyrinth Trials

Jogo 2D de labirinto e quebra-cabeças feito em Godot com GDScript. São duas fases:
a Masmorra, onde você carrega e posiciona objetos, e as Ruínas, com três puzzles
contra o relógio. O tempo total entra no ranking local.

![Fase 1](docs/tela_fase1.png)

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Mover | WASD ou setas | analógico esquerdo ou direcional |
| Correr | Shift | X |
| Pegar, soltar, girar, abrir puzzle | E ou Espaço | A |
| Puzzles da fase 2 | mouse (no das cores, também 1, 2 e 3) | mouse |
| Ver o mapa | Tab | Back |
| Dica (custa 15 s) | H | Y |
| Pausa | Esc | Start |

Os puzzles da fase 2 precisam de mouse.

## Objetivos

**Fase 1, A Masmorra.** Leve cada forma ao painel, coloque os três números na ordem
que as pistas indicam e gire as setas até copiar o gabarito. Depois atravesse o portal.

**Fase 2, As Ruínas.** Resolva os três puzzles em 5 minutos: a grade de formas, os
pinos coloridos e o quebra-cabeça (clique em duas peças para trocá-las). Observe os
objetos espalhados pelo mapa. Depois siga até o portal.

O progresso é salvo ao entrar em cada fase, a cada puzzle resolvido, em
"Salvar e sair" e quando o tempo acaba.

## Como abrir

1. Instale o Godot 4.4 ou mais novo.
2. No gerenciador de projetos, importe o arquivo `project.godot`.
3. Rode com F5.

Na primeira importação podem aparecer erros sobre o tema e a fonte, porque o tema é
lido antes de a fonte ser importada. Eles somem ao reabrir o projeto.

## Arte

Toda a arte do jogo é pixel art gerada por código. Um pixel de arte vale 5 unidades
do mundo.

- `arte/`: PNGs e `mapa.json` que o jogo usa. É gerada; o que for retocado à mão é
  sobrescrito na próxima geração (para manter o retoque, tire o arquivo de
  `ferramentas/arte/gerar_tudo.py`).
- `ferramentas/arte/`: geradores em Python (Pillow e numpy).
- `arte_original/`: a arte anterior, guardada e fora do jogo.

Para gerar de novo, na raiz do projeto:

```bash
python -B ferramentas/arte/gerar_tudo.py
```

O mapa não é pintado no editor do Godot. Para mudar uma parede, edite
`ferramentas/arte/dados/fase1.json` (ou `fase2.json`), em pixels da imagem antiga de
1536x1024, e rode o gerador: o desenho e a colisão saem do mesmo arquivo. Tochas,
adereços e plantas ficam em `ferramentas/arte/fases.py`.

Em Configurações, "Efeitos visuais: Reduzidos" desliga sombras de luz, tremulação,
partículas e vinheta, para máquinas mais fracas.

## Testes

Rode os testes numa **cópia** do projeto se a sua versão do Godot for mais nova que
a 4.4, para o editor não converter arquivos. Na pasta do projeto, com `godot` sendo
o executável:

```bash
godot --headless --path . --import
godot --headless --path . res://tests/teste_fluxo.tscn
```

O comando termina com código 0 se tudo passar. Para rodar só alguns testes,
acrescente `-- T5 T6`. Os testes usam `user://teste/` e esvaziam apenas essa pasta.

As capturas de tela, para conferência visual, precisam de janela:

```bash
godot --path . res://tests/capturas.tscn
```

As imagens ficam em `tests/saida/`.

O custo de quadro (1920x1080, sem vsync, efeitos completos e reduzidos) sai no
terminal com:

```bash
godot --path . res://tests/desempenho.tscn
```

## Exportar

1. No editor, abra *Editor > Gerenciar modelos de exportação* e instale os modelos da
   sua versão.
2. Em *Projeto > Exportar*, escolha o preset `Windows Desktop` e exporte, ou rode:

```bash
godot --headless --path . --export-release "Windows Desktop" build/labyrinth_trials.exe
```

A pasta `build/` precisa existir.

## Onde ficam os saves

No Windows, em `%APPDATA%\Godot\app_userdata\labyrinth_trials\`:

- `savegame_<apelido>.dat`: um por apelido;
- `ranking_completo.dat`: os melhores tempos;
- `config.cfg`: volume, tela cheia e efeitos visuais.

Saves e rankings de versões antigas continuam sendo lidos.

## Créditos

- Lucas Rodrigues e Breno Coelho
- Música: GarnaVutka, "Moment of Inspiration"
