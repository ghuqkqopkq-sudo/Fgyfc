# GOREBOX TEST v0.1

Protótipo 3D original em Godot 4.3, pensado para Android em modo paisagem.

## Conteúdo desta versão
- Uma área de teste pequena, plana e cercada.
- Personagem em primeira pessoa com braços em segmentos quadrados, mãos, palmas e dedos cúbicos.
- Movimento, câmera por arrasto e pulo.
- Pistola arcade estilizada e faca de treino quadrada, com troca pela tela.
- Dois NPCs-alvo simples para testar os comandos. Ao acertar, eles piscam e mostram a contagem; não há sangue nem ferimentos gráficos.
- Controles de toque: joystick esquerdo, arrastar no lado direito, PULAR, AÇÃO e TROCAR.

Os itens são props fictícios e as ações usam regras abstratas de videogame, sem simular o funcionamento de armas reais.

## Abrir no Godot
Abra esta pasta no Godot 4.3. A cena principal é `main.tscn`.

## APK Android
O workflow `.github/workflows/build-gorebox-test.yml` compila esta pasta e publica o APK como artefato do GitHub Actions.
