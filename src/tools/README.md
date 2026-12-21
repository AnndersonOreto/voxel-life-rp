# Ferramentas do Studio

Código que roda no Studio, no modo de edição (sem Play), pela barra de comandos (View → Command Bar). Fica em `ServerStorage.Ferramentas`: vai junto no jogo publicado, mas só no servidor, e nenhum jogador recebe.

## Ilha (VOX-22)

Desenha o terreno da ilha a partir da planta aprovada (Brief › Planta da cidade).

```lua
require(game.ServerStorage.Ferramentas.Ilha).gerar()
```

Leva ~10 s. **Apaga todo o terreno do lugar antes** (peças, construções e pontos não são tocados). Depois, salve o lugar (Ctrl+S). Use no lugar **Cidade** da DEV e, no lançamento, na oficial.

- **Escala:** 1 px do esboço = 2,5 studs. Ilha de ~3.160 x 2.700 studs, com 1.500 studs de mar em volta. O centro do esboço (700, 640) é o ponto (0, 0) do mundo; o norte do esboço é −Z.
- **Alturas:** mar em Y = 0; cidade (planície) em Y = 10; topo da montanha (18, base jump) em ~Y = 240, em terraços de 40 studs.
- **Costa irregular:** o contorno da planta é liso e o gerador o deforma com ruído (`Planta.DEFORMACAO`: amplitude, ondas e semente). Trocar a `semente` dá outra costa com o mesmo jeito; `amplitude = 0` volta ao contorno liso. A pista do aeroporto e as áreas de `Planta.SEM_DEFORMAR` (a enseada do sul) são protegidas (`noPlano`), e a borda da areia nas praias usa uma deformação mais suave (`DEFORMACAO_PRAIA`).
- **Montanha:** em degraus (`Planta.TERRACOS = true`) ou com encosta natural (`false`). Para testar a outra sem mudar a planta: `gerar({ terracos = false })`.
- **Rio (opcional):** `Planta.RIO` (pontos com nível da água e largura) cava o leito e põe água. Hoje está vazio: o rio e a cachoeira vão ser feitos à mão no Studio.
- **Pista do aeroporto:** a península oeste é plana, com ~1.300 studs de comprimento (de y = 70 a y = 590 px).
- **A planta** fica em `Ilha/Planta.luau`, em px do esboço: contorno da costa, a ilhota da praia (Bar, Club, Palco), as praias, as áreas planas e a crista da montanha com as alturas. Mudou um ponto? Gere de novo.
- **As regras** (descida até a costa, praias, terraços e materiais) ficam em `Ilha/Altura.luau`, com testes em `Ilha.spec.luau`.
- **Cores dos materiais:** `Ilha.MATERIAIS` (grama, grama da montanha, pedra, areia, fundo do mar) e `Ilha.AGUA`.
- **Achar uma posição do esboço no jogo:** `Ilha.posicao(px, py)` devolve o ponto no chão. Ex.: a Praça central (1) é `Ilha.posicao(725, 455)`.

**Retoques à mão** no terreno (com as ferramentas de terreno do Studio) se perdem ao gerar de novo. Prefira mudar a planta. O que precisar ser à mão fica para depois do mapa pronto, e cada história de mapa diz se mexeu no terreno.

**Ligações que o terreno não faz** (vêm com as ruas, no VOX-25): a ponte da estrada até a ilhota da praia (oeste, y ≈ 1000 px) e o calçadão de madeira saindo do Residencial.

## Materiais lisos (VOX-23)

O `gerar()` também troca a textura dos materiais do terreno (grama, pedra, areia) por cor chapada, com uma MaterialVariant sem imagem para cada um em MaterialService (`LisoGrass`, `LisoRock`...). Isso vale para o lugar todo, inclusive para peças feitas com esses materiais. Para voltar às texturas sem gerar a ilha de novo:

```lua
require(game.ServerStorage.Ferramentas.Ilha).materiaisLisos(false) -- true liga de novo
```
