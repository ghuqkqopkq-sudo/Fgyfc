# GOREBOX TEST v0.3

Protótipo 3D em Godot 4.3 para Android.

## O que mudou nesta versão
- Câmera em primeira pessoa, mãos visíveis e controles de toque.
- Arena fechada com paredes e coberturas.
- Dois inimigos com comportamentos diferentes:
  - **Rastreador:** patrulha e começa a perseguir quando percebe o jogador.
  - **Sentinela:** protege uma área e só avança quando o jogador chega perto.
- Os inimigos podem alcançar o jogador; a vida diminui e o jogador retorna ao ponto inicial quando ela acaba.
- Lanterna e scanner são ferramentas de distração: cada uma interrompe brevemente o inimigo mais próximo.
- Objetivo de coletar três núcleos e chegar ao portão de saída.
- Interface mostra vida, núcleos coletados e ferramenta equipada.

## Controles
- Setas na tela: movimentar.
- Arrastar o lado direito: olhar ao redor.
- PULAR: saltar.
- TROCAR: alternar entre lanterna e scanner.
- USAR: ativar a ferramenta equipada.

O projeto fica isolado em `gorebox_test/` para não alterar os outros projetos do repositório.

Abra esta pasta no Godot 4.3 ou use o workflow de GitHub Actions para exportar o APK Android.
