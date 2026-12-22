# PHYSICS PLAYGROUND v0.6.0

Projeto 3D original para Android, feito em Godot 4.3. Sandbox arcade em primeira pessoa.

## Conteúdo
- 4 mapas: cidade industrial, floresta, deserto e neve.
- O cenário começa vazio. O menu permite adicionar civis, fugitivos, patrulheiros, NPCs sombrios e zumbis cartoon.
- Ao mirar em NPCs comuns, eles percebem a mira, levantam os braços e tentam correr para longe.
- 6 veículos diferentes: sedã, picape, viatura, van, esportivo e buggy.
- Carros com física de corpo rígido, colisões e marcas visuais de amassado.
- 10 ferramentas fictícias: 2 de contato e 8 de efeitos coloridos (espuma, tinta, ímã, gelo, confete, bolhas, som e gel mutante).
- O gel verde transforma o personagem em zumbi cartoon. Não há armas reais, sangue ou ferimentos gráficos.
- Caixas físicas empurráveis, movimento, pulo, mira e direção com controles de toque.

## Abrir o projeto
Abra esta pasta no Godot 4.3. A cena principal é `main.tscn`.

## APK Android
O workflow `.github/workflows/build-gorebox-test.yml` valida o projeto, executa um teste curto e exporta um APK arm64. Quando a compilação termina com sucesso, o APK fica disponível no artefato da execução do GitHub Actions.