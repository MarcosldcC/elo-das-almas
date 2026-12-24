# Elo das Almas

RPG de ação 3D, Godot 4.8, GDScript tipado. Nomes de código em português.

- Rodar: `godot`; testar: `godot --headless res://testes/roteiro.tscn` (apaga a gravação local).
- Dados de jogo ficam em `scripts/dados/`; estado global em `scripts/nucleo/jogo.gd`.
- O mundo e a interface são montados por código, sem cenas editadas à mão.
- `Jogo.bloqueado` para personagens durante diálogos e menus.
- Interface em couro e ouro, gerada por `ferramentas/desenhar_interface.py`; não copiar o pacote de referência, que é pago.
- Texturas com "normal" no nome de arquivo colorido não podem ser importadas como mapa de normais.
- Sem verde na arte: preferência do dono do projeto.
- Nomes, enredo e visual são próprios. Não usar nomes ou personagens de O Rei Caído (@dorben.ia).
- O reino é carregado em pedaços de 96 m por distância (`scripts/mundo/pedacos.gd`), nunca por giro de câmera: carregar ao virar causaria trancos.
- `Terreno`, `Plantas` (contas) e `Pedacos._calcular` rodam em outras threads: só ler dados prontos, nada de nós ou sorteio global.
- Mudou `Regioes` ou `Terreno`: refazer `mapa.webp` com `ferramentas/desenhar_mapa.tscn`.
- As cinco primeiras `FOGUEIRAS` e a ordem de `Lugares.escolher()` estão na gravação dos jogadores: não reordenar.
- `Regioes` guarda só o reino atual (0 = Umbraval, 1 a 7 = reinos): trocar é `Regioes.usar(n)` e recarregar a cena por `Jogo.recarregar()`.
- Dungeons ficam a y = -400 no mesmo mundo, com a superfície escondida. Só lá `Jogo.mundo.masmorra` não é nulo.
- Modelos, animações e retratos novos vão em `extras/`; vozes em `vozes/`. Nome do arquivo de voz vem de `Falas.codigo()`: mudar o texto muda o nome.
- `Jogo` grava na versão 3 e converte as antigas. Mudou o formato: subir a versão e converter.
- Mudou dano, vida ou arma: medir com `testes/equilibrio.tscn -- todos` (alvo: chefe entre 25 e 90 s).
- Imagens novas do código ficam em `sombreadores/imagens/`: mexer em `modelos`, `texturas`, `sons` ou `fontes` faz todos baixarem 111 MB de arte de novo.
- Teleportar alguém exige `await mundo.aguardar(ponto)` antes, com a tela escura.
- Quem nada tem `nada` em `criaturas.gd`; sem isso, para na margem.
- Autoload `Recursos` vem primeiro: ele junta `arte.pck` antes dos outros scripts. Não mudar a ordem.
- Lançar versão: subir `config/version`, atualizar `NOVIDADES.md` e enviar para `main`.
