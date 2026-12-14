# GOREBOX TEST v0.4

Protótipo 3D em Godot 4.3 para Android.

## O que mudou nesta versão
- Câmera em primeira pessoa, mãos visíveis e controles de toque.
- Duas armas equipáveis com modelos 3D visíveis: pistola e espingarda 12.
- Botão ATIRAR e botão TROCAR ARMA na tela.
- Acertos reduzem a resistência dos inimigos; eles são removidos da arena quando derrotados.
- A pistola tem disparo mais rápido; a espingarda tem impacto de jogo mais forte e alcance menor.
- Arena fechada com paredes e coberturas.
- Dois inimigos com comportamentos diferentes: Rastreador persegue o jogador; Sentinela protege uma área e avança quando o jogador se aproxima.
- Vida do jogador e objetivo de coletar três núcleos e chegar ao portão de saída.

## Controles
- Setas na tela: movimentar.
- Arrastar o lado direito: olhar ao redor.
- PULAR: saltar.
- ATIRAR: usar a arma equipada.
- TROCAR ARMA: alternar entre pistola e espingarda 12.
- USAR: ativar a lanterna.

Os disparos usam regras simplificadas de videogame, sem simular funcionamento real de armas.

O projeto fica isolado em `gorebox_test/` para não alterar os outros projetos do repositório.

Abra esta pasta no Godot 4.3 ou use o workflow de GitHub Actions para exportar o APK Android.
