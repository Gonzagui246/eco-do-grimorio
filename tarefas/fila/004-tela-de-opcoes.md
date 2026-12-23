---
titulo: Tela de opções
arquivos: lio/scripts/ui/tela_opcoes.gd
prova: lio/testes/auto/tela_opcoes.gd
---
Crie `lio/scripts/ui/tela_opcoes.gd`, com `class_name TelaOpcoes` e `extends CanvasLayer`. Ela mostra e guarda as opções de `lio/scripts/systems/opcoes.gd` (classe `Opcoes`, já pronta; leia antes). Copie o visual de `lio/scripts/ui/menu.gd`: fundo preto com 0.35 de opacidade, caixa à esquerda, mesmas fontes e cores (`Interface.FONTE`, `Interface.CLARO`, `Interface.OURO`), sem painel nem moldura.

- Sinal: `fechou`.
- `static func valores() -> Opcoes`: sempre o mesmo objeto. Na primeira chamada ele é criado e lê `user://opcoes.cfg` com `abrir()`.
- `static func aplicar_volume() -> void`: `AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))`, com o volume de `valores()`.
- `var itens: Dictionary`: nome da opção para o controle. São três: `"sensibilidade"` e `"volume"` são `HSlider` com `min_value` e `max_value` de `Opcoes.LIMITES`, `step` 0.05 e largura mínima 420; `"inverter_y"` é `CheckButton` sem texto. Criados no `_ready`. Não inclua `legenda`.
- Textos na tela: título "Opções" (tamanho 110), e em tamanho 28 "Sensibilidade da câmera", "Volume" e "Inverter o eixo vertical", cada um num `Label` acima do seu controle. Embaixo, um botão "Voltar" igual aos do menu (34), guardado em `var voltar: Button`.
- No `_ready`: `layer = 11`, `process_mode = Node.PROCESS_MODE_ALWAYS`, chama `aplicar_volume()` e fica escondida.
- `func abrir() -> void`: põe nos controles os valores atuais sem disparar mudanças (`set_value_no_signal`, `set_pressed_no_signal`), mostra, põe `Input.mouse_mode = Input.MOUSE_MODE_VISIBLE` e dá o foco ao primeiro controle.
- Mexer num controle chama `valores().mudar(nome, valor)` na hora. Mudar o volume também chama `aplicar_volume()`.
- `func fechar() -> void`: se está visível, grava com `valores().gravar()`, esconde e emite `fechou`. Escondida, não faz nada. O botão "Voltar" chama `fechar()`. Em `_input`, a ação `soltar_mouse` (Esc) também, só com a tela visível, e marca o evento como tratado (`get_viewport().set_input_as_handled()`).
