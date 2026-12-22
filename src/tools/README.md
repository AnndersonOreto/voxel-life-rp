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

**Ligações que o terreno não faz** ficam com as ruas (veja *Ruas e trem*, abaixo): a ponte da avenida até a ilhota da praia e o calçadão de madeira saindo do Residencial.

## Ruas e trem (VOX-25)

Ruas, avenidas, estradas, o calçadão e a linha de trem saem de outro gerador, que roda **depois** do da ilha. Ele aplaina o terreno embaixo das vias e põe as peças na pasta `Workspace.Ruas` (uma pasta por via). No Studio do lugar Cidade, sem Play:

```lua
local Ruas = require(game.ServerStorage.Ferramentas.Ruas)
Ruas.gerar()                      -- peças + terreno embaixo das vias
Ruas.gerar({ terreno = false })   -- só refaz as peças (não mexe no terreno)
```

Com a trava do mapa ligada (*Mapa feito à mão*, abaixo), `Ruas.gerar()` recusa, porque mexe no terreno; `terreno = false` continua valendo. Para refazer tudo do zero: `Ilha.gerar()` e depois `Ruas.gerar()` (o terreno de vias antigas que mudaram de lugar só some assim).

- **O traçado** fica em `Ruas/Tracado.luau`, em px do esboço: os cruzamentos com nome (`NOS`), as vias (`VIAS`, cada uma com tipo e pontos) e o anel do trem (`TREM`: pontos, estações e túnel). Mudou um ponto? Gere de novo.
- **Larguras** (faixa de 14 studs): avenida 2 + 2 faixas com calçadas (76 studs), rua 1 + 1 (44), estrada da montanha 1 + 1 sem calçada (32), calçadão de madeira (16). Ficam em `Tracado.TIPOS`.
- **`curva = true`** numa via faz ela passar por todos os pontos numa curva suave. Sem isso, ela vai reta de ponto a ponto, e cada dobra fora de um nó vira um arco (raio do meio-fio de dentro: 30 studs, `Ruas.RAIO_DAS_DOBRAS`).
- **Emenda:** um nó com só duas vias (uma rua que vira outra) é uma curva, não um cruzamento: asfalto, calçadas e sinalização seguem o arco (raio do meio-fio de dentro: 22 studs), sem faixa de pedestre.
- **Balão de retorno** (`retorno = true`): asfalto redondo no fim da via, com calçada em volta.
- **Cruzamentos** são no nível: as vias se encontram nos nós com o mesmo nome (`Ruas/Cruzamentos.luau`). Cada via para no ponto exato em que a calçada da vizinha começa; o meio do cruzamento é um asfalto único, com o meio-fio arredondado (raio de 9 studs) e a calçada dobrando a esquina. Faixas de pedestre aparecem em cada braço com calçada, quando o nó tem 3 vias ou mais. Se uma via chega quase paralela a outra, o gerador avisa no Output (`[Ruas] … recuo limitado`). **Pontes** aparecem sozinhas onde a via passa sobre a água, com guarda-corpo e pilares.
- **Postes** têm a tag `LuzNoturna` e acendem à noite (VOX-23). **Estações** têm a tag `EstacaoDeTrem`.
- **Modelos** (low poly, mas com cara de coisa de verdade), cada um num arquivo, montados com as peças de `Ruas/Pecas.luau`:
  - `Estacao.luau`: plataforma com borda branca e faixa tátil, cobertura de aço com colunas e luzes, bancos (dá para sentar), lixeiras, placas com o nome, escadas nas pontas e o prédio da bilheteria (tijolo, frisos brancos, telhado de duas águas) com porta para a plataforma e outra para a cidade. Se uma via passa logo atrás, o prédio fica mais raso e a escada desce direto na calçada dela (como na estação Industrial). Se o chão atrás da plataforma sobe mais de 2,5 studs, um muro de arrimo de pedra segura o barranco (`Estacao.MURO_MINIMO`), para o terreno nunca cair por cima da estação.
  - `Boca.luau`: as bocas do túnel, com paredão de pedra do tamanho da rocha, vão em arco chanfrado, aduelas e pedra de fecho em arenito, cornija e muros de ala. Os pés do paredão, das alas e dos pilaretes descem até 16 studs abaixo do trilho (`Boca.FUNDO`), para nunca ficarem soltos acima do chão.
  - `Levadica.luau`: a **ponte de içamento** da Avenida da Praia até a ilhota (`levadica = true` na via, em `Tracado.luau`). O vão do meio (56 studs) sobe 30 studs entre duas torres de aço, com polias, contrapesos, cabos e farol. Não há nada por cima do vão (nem cabines nem vigas): cabe qualquer veículo. Cada canto tem a sua torre treliçada, fora da pista, com a polia num console. Nas cabeceiras ficam sinais vermelhos e cancelas que fecham só sobre o tabuleiro, salvas abertas e giradas pela dobradiça (atributos `Open` e `Closed`). Quem move é o módulo Bridge (`/bridge up` e `/bridge down`), pelos nomes de `ReplicatedStorage.Modules.Bridge.Layout`.
  - As luzes das estações, das torres e da cobertura acendem à noite (tag `LuzNoturna`).
- **Trem:** anel de ~7.300 studs pela costa, por fora da montanha, com 5 estações (Montanha, Leste, Centro, Industrial, Aeroporto), 2 passagens de nível e um túnel curto onde um "dente" da montanha chega ao mar. Rampa máxima de 3,5%. Em cada estação o trilho fica reto por 130 studs, para a plataforma acompanhar o trilho, com 30 studs de transição (`Ruas.ESTACAO_TRANSICAO`). Nenhuma curva tem raio menor que 100 studs (`Ruas.RAIO_MINIMO_TREM`, conferido no teste). A estação Montanha fica na praia, do lado do mar, com a encosta do outro lado do trilho. O túnel tem teto e paredes de rocha por fora, revestimento de concreto por dentro (a rocha é escavada 6 studs além dele, para o terreno não atravessar) e luminárias no teto, sempre acesas; as bocas têm o atributo `Tunel`. O trilho passa longe das vias e só as cruza quase em ângulo reto (2 passagens de nível, até 15° fora do reto). Na **passagem de nível** o gerador calcula o ponto exato do cruzamento: o asfalto recebe uma laje de concreto (`PassagemDeNivel`) da largura da brita, a brita e os dormentes param na borda da laje, os trilhos ficam rentes a ela, e cada calçada é cortada no ponto em que o trilho passa por ela (mesmo com o trilho em diagonal).
- **Recortes de uma via** (`Ruas.livres(via, tipos?, margem?, margemNo?, lado?)`): os trechos sem cruzamento (`"no"`), sem passagem de nível (`"trem"`), sem retorno (`"retorno"`) e sem o vão da ponte de içamento (`"levadica"`). O asfalto usa os de cruzamento e o do vão; calçadas e postes, todos. Com `lado` (1 ou -1), os recortes de passagem de nível valem só para a calçada daquele lado.

**Teste de direção.** Depois de gerar, confira se um carro (8 × 16) e um caminhão (10 × 30) cabem em todas as faixas, sem sair da pista, subir na calçada ou bater em poste:

```lua
local Direcao = require(game.ServerStorage.Ferramentas.Ruas.Direcao)
print(Direcao.resumo(Direcao.testar(Ruas.montar(Ruas.chaoDaIlha()))))
```

Ele não testa a conversão de uma via para outra nos cruzamentos.

**Altura do terreno.** O terreno do Roblox mostra a superfície 2 studs acima da altura da planta (a cidade planejada em y = 10 aparece em y = 12). O gerador das ruas já conta com isso (`Ruas.SUPERFICIE`). Embaixo das vias, ele grava o terreno bloco a bloco (`ReadVoxels`/`WriteVoxels`), porque o `FillBlock` arredonda para blocos inteiros de 4 studs e o chão subia por cima do asfalto.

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
