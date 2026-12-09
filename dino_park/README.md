# Parque Jurássico 3D — ALFA 1.0.0

Projeto Android nativo em Godot 4.7.2. O projeto é organizado em cenas, scripts e recursos próprios do Godot. Não utiliza HTML.

## Estrutura do projeto

- `scenes/`: cenas principais e cenas de personagens 3D.
- `scripts/`: lógica do jogo, separada em sistemas.
- `assets/materials/`: materiais 3D reutilizáveis.
- `export_presets.cfg`: configurações de exportação Android.

## Nova jogabilidade ALFA 1.0.0

- Guarda do parque com modelo 3D próprio, colisão e movimento independente.
- Direcionais táteis para movimentar o guarda.
- Arrastar em uma área livre da tela gira a câmera sem substituir o movimento do personagem.
- A câmera acompanha o guarda enquanto o jogador pode controlar sua rotação separadamente.
- Colisão física básica do personagem com o terreno.
- Posição do guarda salva junto com o parque.
- Salvamento automático periódico e ao pausar/fechar o aplicativo.

## Sistemas mantidos

- Parque 3D com caminhos, lagoa, centro de visitantes, vegetação, árvores, rochas e visitantes.
- Cercas e portões de madeira, ferro e pedra.
- Construção em modo de cercado ou linha, colocação de criaturas, alimentação, tratadores, fome e saúde.
- Dez dinossauros com cartas, atributos, níveis e progressão.
- Arena de combate 3D, movimento direcional, ataques por espécie, ataque especial, esquiva, barras de vida e cronômetro.
- Salvamento de créditos, nível, experiência, cartas, construções, criaturas e equipe.

## Compilação Android

O workflow do GitHub Actions importa e valida o projeto Godot, exporta o APK Android, verifica o pacote e publica o APK como artefato e Release. A compilação precisa terminar com sucesso antes de considerar o APK ALFA pronto para instalação.
