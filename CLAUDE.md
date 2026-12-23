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
- Autoload `Recursos` vem primeiro: ele junta `arte.pck` antes dos outros scripts. Não mudar a ordem.
- Lançar versão: subir `config/version`, atualizar `NOVIDADES.md` e enviar para `main`.
