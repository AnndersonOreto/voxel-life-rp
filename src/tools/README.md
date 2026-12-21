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

**Retoques à mão** no terreno (com as ferramentas de terreno do Studio) se perdem ao gerar de novo. Por isso, quando o mapa começar a ser retocado à mão, ligue a trava (veja *Mapa feito à mão*, abaixo): o `gerar()` passa a recusar, a não ser com `gerar({ forcar = true })`.

**Ligações que o terreno não faz** (vêm com as ruas, no VOX-25): a ponte da estrada até a ilhota da praia (oeste, y ≈ 1000 px) e o calçadão de madeira saindo do Residencial.

## Cores da natureza (VOX-23)

O terreno é natureza: tem textura, tufos de grama e as cores do Minecraft (grama das planícies, pedra, areia e a água azul). Cores lisas são só para o que é construído (veja o README principal). Para trocar as cores sem desenhar a ilha de novo, mude `Ilha.MATERIAIS` e rode:

```lua
require(game.ServerStorage.Ferramentas.Ilha).aplicarCores()
```

## Mapa feito à mão (VOX-115)

O gerador é só o primeiro rascunho. Depois dos retoques à mão (rio, cachoeira, forma da ilha, construções, vegetação), **o mapa de verdade é o que está salvo no lugar Cidade da DEV**. O Rojo cuida só do código e nunca mexe no `Workspace` nem no terreno. Tudo abaixo roda no Studio do lugar Cidade, **sem Play**, pela barra de comandos:

```lua
local Mapa = require(game.ServerStorage.Ferramentas.Mapa)
```

**Trava do gerador.** Antes do primeiro retoque à mão:

```lua
Mapa.marcarRetocado()        -- liga (atributo MapaRetocado no Workspace); salve o lugar
Mapa.marcarRetocado(false)   -- desliga
```

Com a trava ligada, `Ilha.gerar()` recusa e explica o motivo. Para gerar mesmo assim (apaga os retoques do terreno): faça uma cópia antes e use `Ilha.gerar({ forcar = true })`.

**Cópia de segurança.** Faça uma depois de cada sessão grande de retoques:

1. `Mapa.exportar()` cria em ServerStorage o modelo `MapaCopia_<data>` e o seleciona. Ele leva o terreno inteiro (`TerrainRegion`), as cores dos materiais, a água, os tufos de grama e tudo do Workspace (construções, vegetação, `Marcadores`, SpawnLocation), menos a câmera e os personagens.
2. Botão direito no modelo → **Save to File…** → salve na pasta **`Documents\Chumiga\Projects\voxel-life-rp-mapas`** (fora do git), com o nome da data: `mapa-2026-12-21.rbxm`.
3. `Mapa.limpar()` tira a cópia de ServerStorage. **Não salve o lugar com a cópia dentro**: ServerStorage vai junto no jogo publicado e pesa na memória do servidor.

**Voltar uma cópia ou levar o mapa para outro lugar** (DEV → oficial no lançamento):

1. No lugar de destino, salve antes (para poder voltar pelo histórico de versões).
2. Botão direito em ServerStorage → **Insert from File…** → escolha o `.rbxm`.
3. `Mapa.importar()` mostra o que vai trocar, sem mexer em nada. Confira e rode `Mapa.importar({ confirmar = true })`: apaga o terreno e o Workspace do lugar (menos a câmera), coloca os da cópia, aplica as cores e a água, liga a trava se a cópia era de um mapa retocado e tira a cópia de ServerStorage (`manter = true` deixa a cópia lá).
4. Confira no Play e salve.

Exportar e importar levam menos de 1 segundo cada com a ilha inteira.

**Histórico do Roblox.** Cada vez que o lugar é salvo, o Roblox guarda uma versão. Se um retoque der errado: Creator Hub → a experiência DEV → **Places** → Cidade → **Version History** → escolha a versão → **Restore**. Depois, no Studio, feche e abra o lugar de novo. No Studio também dá: File → **Version History**.
