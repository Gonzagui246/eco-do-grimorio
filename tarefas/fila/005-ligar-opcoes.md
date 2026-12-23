---
titulo: Opções no menu e na câmera
arquivos: lio/scripts/ui/menu.gd, lio/scripts/camera/camera_controller.gd
prova: lio/testes/auto/ligar_opcoes.gd
---
A tela `TelaOpcoes` (`lio/scripts/ui/tela_opcoes.gd`) já existe; leia antes. Ligue-a ao jogo com a menor mudança possível. Não mude nada além do que está aqui.

Em `lio/scripts/ui/menu.gd`:
- `var tela := TelaOpcoes.new()`, adicionada como filha no `_ready`.
- `abrir()` acrescenta um botão "Opções" igual aos outros, logo antes do último botão da lista. Com uma lista de um botão só, ele também vem antes. Não altere o dicionário recebido.
- Apertar "Opções" esconde o menu e chama `tela.abrir()`. Não emite `escolheu` e não captura o mouse.
- Quando `tela` emite `fechou`, o menu volta a aparecer, com o mouse visível e o foco no botão "Opções". `tela` é um `CanvasLayer` próprio e tem o seu `visible`.

Em `lio/scripts/camera/camera_controller.gd`, só na função `virar`:
- `h` e `v` são multiplicados por `TelaOpcoes.valores().ler("sensibilidade")`.
- O eixo vertical inverte se `inverter_y` for diferente de `TelaOpcoes.valores().ler("inverter_y")` (um ou outro, não os dois).
