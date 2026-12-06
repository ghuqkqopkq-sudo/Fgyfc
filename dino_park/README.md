# Parque Jurássico 3D — atualização 2.0

Projeto Android em Godot 4.7.2. A versão 2.0 combina gestão de parque, coleção de cartas e combate 3D com interface de texto, sem emojis.

## Parque e construção

- Parque 3D com caminhos, lagoa, centro de visitantes, vegetação, árvores, rochas e visitantes em movimento.
- Cercas de madeira, ferro e pedra, com portões de cada material.
- Modo **Cercado completo**: marque dois cantos opostos e o jogo fecha automaticamente os quatro lados; escolha um portão para incluir uma entrada.
- Modo **Linha**: construa segmentos conectados, com alinhamento horizontal ou vertical.
- Preços por segmento e portão; as construções ficam salvas ao fechar o jogo.
- Posicione as criaturas no parque; posições e quantidade também são salvas.
- Página de alimentação com estoque, tratadores, fome e fornecimento de comida.

## Cartas e progressão

- Dez dinossauros, cada um com retrato 3D, classe, atributos, ataques e nível de desbloqueio.
- Nível 1 começa com Triceratops e Velociraptor.
- Nível 2 libera Stegosaurus e Allosaurus.
- Níveis posteriores liberam Brachiosaurus e Pteranodon, depois Tyrannosaurus rex e Mosasaurus, e por fim Ankylosaurus e Spinosaurus.
- Pacotes de captura, cartas duplicadas, experiência, créditos e progressão persistente.

## Combate

- Arena 3D com piso de areia, cercas, rochas e vegetação.
- Movimento direcional livre, quatro direções, ataques próprios por espécie, especial, esquiva e janela de reação do adversário.
- Barras de vida, temporizador de 60 segundos, impactos, marcas no chão e recompensa por vitória.
- Comandos posicionados na parte inferior e opção de ocultar/mostrar para ampliar a área da batalha.

## APK

O workflow `Build Parque Jurássico 3D APK` valida o projeto Godot, exporta para Android, verifica o pacote e publica o APK como artefato e Release. O APK de depuração é destinado à instalação e validação; distribuição comercial requer uma chave de lançamento própria.
