# Elo das Almas

RPG de ação 3D feito em Godot 4.8. História completa: Umbraval, sete reinos e o abismo.

## Jogar

Abra `Elo das Almas.exe`. Ele procura a versão mais nova, baixa só o que mudou e abre o jogo. Sem internet, abre a versão já instalada. Os progressos ficam guardados entre as versões.

## Lançar uma versão

1. Aumente `config/version` em `project.godot` (exemplo: 0.3.0 para 0.3.1).
2. Escreva o que mudou em `NOVIDADES.md`.
3. Envie para a branch `main`. O GitHub testa, empacota e publica sozinho.

Não apague versões antigas em Releases: a arte de uma versão pode estar guardada em outra anterior.

## Abrir no editor

1. Baixe a Godot 4.8 (versão padrão, sem .NET) em godotengine.org.
2. Na tela inicial, clique em Importar e escolha o arquivo `project.godot`.
3. Aperte F5 para jogar.

## Controles

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Mover / olhar | WASD / mouse | Analógicos |
| Correr | Shift | L3 |
| Esquivar | Espaço | B |
| Golpe / golpe pesado | Botão esquerdo / direito | RB / LB |
| Bloquear e aparar | C | LT |
| Técnica da arma | V | RT |
| Trocar de arma | X | direcional esquerdo |
| Mostrar o caminho | G | |
| Interagir, prender alma | E | A |
| Poder da alma / trocar alma | Q / R | Y / direcional direito |
| Poção | F | X |
| Travar mira | T | R3 |
| Montar no cervo | H | direcional para baixo |
| Personagem / mapa / pausa | Tab / M / Esc | Back / direcional para cima / Start |

As teclas podem ser trocadas em Configurações, dentro do jogo.

## Onde mexer

| Quero mudar | Arquivo |
|---|---|
| Vida, dano e golpes dos inimigos | `scripts/dados/criaturas.gd` |
| Bichos e chefes dos reinos e do abismo | `scripts/dados/bestiario.gd` |
| Armas e golpes | `scripts/dados/armas.gd` |
| Itens e raridades | `scripts/dados/itens.gd` |
| Árvores de habilidade | `scripts/dados/talentos.gd` |
| Os sete reinos | `scripts/dados/reinos.gd` |
| Dungeons | `scripts/mundo/masmorra.gd` |
| Perigos de cada reino | `scripts/mundo/mecanica.gd` |
| Missões | `scripts/dados/missoes.gd` |
| Posição de regiões, estradas, rios, inimigos e fogueiras | `scripts/dados/regioes.gd` |
| Forma do relevo e da água | `scripts/mundo/terreno.gd` |
| Lugares com baú | `scripts/mundo/lugares.gd` |
| Alcance e peso do mundo por qualidade | `scripts/mundo/pedacos.gd` |
| Clima e raios | `scripts/mundo/clima.gd` |
| Chance de captura | `CHANCES` em `scripts/nucleo/jogo.gd` |
| Opções e teclas de fábrica | `scripts/nucleo/opcoes.gd` |
| Falas | `scripts/dados/falas.gd` |
| Andamento da história | `scripts/principal.gd` |
| Árvores e capim | `scripts/mundo/plantas.gd` |
| Casas e vilas | `scripts/mundo/casas.gd` e `scripts/mundo/cenarios.gd` |
| Luz, pontes e pedaços do mundo | `scripts/mundo/mundo.gd` |
| Combate e câmera do herói | `scripts/personagens/jogador.gd` |
| Telas e menus | `scripts/interface/` |
| Molduras, barras e ícones | `ferramentas/desenhar_interface.py` |
| Desenho das folhas | `ferramentas/desenhar_folhas.py` |
| Moradores e retratos | `scripts/dados/elenco.gd` e `testes/retratos.tscn` |

## Testes

    godot --headless res://testes/roteiro.tscn      # joga a história inteira
    godot --headless res://testes/roteiro.tscn -- --parte=_dungeon   # só uma parte
    godot --headless res://testes/equilibrio.tscn   # mede a dificuldade dos chefes
    godot --headless res://testes/equilibrio.tscn -- todos   # inclui os 21 chefes novos

    godot --headless res://testes/peso.tscn         # trancos ao atravessar o reino a galope
    godot --headless res://testes/reino.tscn        # tamanho das estradas e ladeiras

Depois de mudar `regioes.gd` ou `terreno.gd`, refaça o mapa:

    godot --headless res://ferramentas/desenhar_mapa.tscn             # todos
    godot --headless res://ferramentas/desenhar_mapa.tscn -- 3        # só o reino 3

Atenção: `roteiro.tscn` apaga a gravação local do jogo.

## Vozes

O jogo procura cada fala em `vozes/<código>.ogg`. Sem o arquivo, usa a voz do computador. Para listar falas e códigos:

    godot --headless res://ferramentas/listar_falas.tscn -- falas.csv

## Créditos

Pode vender o jogo. As licenças CC BY e MIT exigem manter estes créditos com ele. Os textos completos estão em `licencas/`.

**CC0 (sem exigência)**

- Quaternius (quaternius.com): árvores e plantas, corpos, roupas, animações, lobo, cervo, aranha e dragão
- Poly Haven (polyhaven.com): texturas, rochas, estátua, barris e outros objetos
- Kenney (kenney.nl): cripta, grades e peças do cemitério
- Kay Lousberg (kaylousberg.com): ossos, caveiras e outras peças das dungeons
- "Staff - Low Poly Medieval, CC0", de Avramania

**MIT**

- The Lost Storm contributors: casas, muros, colunas e parte das armas (github.com/marginsystems/the-lost-storm)

**CC BY 4.0 (creativecommons.org/licenses/by/4.0), modelos do Sketchfab adaptados**

- "Free Pack - Human Skeleton", de PolyOne Studio
- "Skull downloadable", de martinjario
- "Evil Helmet", de Pappak
- "Visored Barbuta Helmet", de Multipainkiller Studio
- "Stylized Necromancer Staff", de RoyArcane
- "Silver Bladed weapons - Fantasy weapon set", de Peter Nox
- "High Templar Fantasy Greatsword", de Joan LP
- "Damascus Longsword", de Aparicio Silva 3D

**SIL Open Font License**: Cinzel e Alegreya Sans.

Interface, ícones, folhas, sons, músicas, história e código foram feitos para este projeto.
