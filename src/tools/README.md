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
- **`curva = true`** numa via faz ela passar por todos os pontos numa curva suave. Sem isso, ela vai reta de ponto a ponto, e cada dobra fora de um nó vira um arco (raio do meio-fio de dentro: 30 studs, `Ruas.RAIO_DAS_DOBRAS`, ou o `raio` da via). A **Rua do Comércio** (o U pelo distrito comercial) usa `raio = 55`: com 30, o caminhão de entrega subia na calçada nas curvas de 90°.
- **Emenda:** um nó com só duas vias (uma rua que vira outra) é uma curva, não um cruzamento: asfalto, calçadas e sinalização seguem o arco (raio do meio-fio de dentro: 22 studs), sem faixa de pedestre.
- **Balão de retorno** (`retorno = true`): asfalto redondo no fim da via, com calçada em volta.
- **Cruzamentos** são no nível: as vias se encontram nos nós com o mesmo nome (`Ruas/Cruzamentos.luau`). Cada via para no ponto exato em que a calçada da vizinha começa; o meio do cruzamento é um asfalto único, com o meio-fio arredondado (raio de 9 studs) e a calçada dobrando a esquina. Faixas de pedestre aparecem em cada braço com calçada, quando o nó tem 3 vias ou mais. Se uma via chega quase paralela a outra, o gerador avisa no Output (`[Ruas] … recuo limitado`). **Pontes** aparecem sozinhas onde a via passa sobre a água, com guarda-corpo e pilares.
- **Postes** têm a tag `LuzNoturna` e acendem à noite (VOX-23). **Estações** têm a tag `EstacaoDeTrem`.
- **Modelos** (low poly, mas com cara de coisa de verdade), cada um num arquivo, montados com as peças de `Ruas/Pecas.luau`:
  - `Estacao.luau`: plataforma com borda branca e faixa tátil, cobertura de aço com colunas e luzes, bancos (dá para sentar), lixeiras, placas com o nome, escadas nas pontas e o prédio da bilheteria (tijolo, frisos brancos, telhado de duas águas) com porta para a plataforma e outra para a cidade. Se uma via passa logo atrás, o prédio fica mais raso e a escada desce direto na calçada dela (como na estação Industrial). Se o chão atrás da plataforma sobe mais de 2,5 studs, um muro de arrimo de pedra segura o barranco (`Estacao.MURO_MINIMO`), para o terreno nunca cair por cima da estação.
  - `Boca.luau`: as bocas do túnel, com paredão de pedra do tamanho da rocha, vão em arco chanfrado, aduelas e pedra de fecho em arenito, cornija e muros de ala. Os pés do paredão, das alas e dos pilaretes descem até 16 studs abaixo do trilho (`Boca.FUNDO`), para nunca ficarem soltos acima do chão.
  - `Levadica.luau`: a **ponte de içamento** da Avenida da Praia até a ilhota (`levadica = true` na via, em `Tracado.luau`). O vão do meio (56 studs) sobe 30 studs entre duas torres de aço, com polias, contrapesos, cabos e farol. Não há nada por cima do vão (nem cabines nem vigas): cabe qualquer veículo. Cada canto tem a sua torre treliçada, fora da pista, com a polia num console. Nas cabeceiras ficam sinais vermelhos e cancelas que fecham só sobre o tabuleiro, salvas abertas e giradas pela dobradiça (atributos `Open` e `Closed`). Quem move é o módulo Bridge (`/bridge up` e `/bridge down`), pelos nomes de `ReplicatedStorage.Modules.Bridge.Layout`.
  - As luzes das estações, das torres e da cobertura acendem à noite (tag `LuzNoturna`).
- **Trem:** anel de ~7.300 studs pela costa, por fora da montanha, com 5 estações (Montanha, Leste, Centro, Industrial, Aeroporto), 2 passagens de nível e um túnel curto onde um "dente" da montanha chega ao mar. Rampa máxima de 3,5%. Em cada estação o trilho fica reto por 130 studs, para a plataforma acompanhar o trilho, com 30 studs de transição (`Ruas.ESTACAO_TRANSICAO`). A Estação Centro é diferente (`reta` e `propria` em `Tracado.TREM.estacoes`): o trilho fica reto por 445 studs, e o prédio dela vem de `Predios`, não de `Ruas`; aqui nasce só a marca com a tag `EstacaoDeTrem`. Nenhuma curva tem raio menor que 100 studs (`Ruas.RAIO_MINIMO_TREM`, conferido no teste). A estação Montanha fica na praia, do lado do mar, com a encosta do outro lado do trilho. O túnel tem teto e paredes de rocha por fora, revestimento de concreto por dentro (a rocha é escavada 6 studs além dele, para o terreno não atravessar) e luminárias no teto, sempre acesas; as bocas têm o atributo `Tunel`. O trilho passa longe das vias e só as cruza quase em ângulo reto (2 passagens de nível, até 15° fora do reto). Na **passagem de nível** o gerador calcula o ponto exato do cruzamento: o asfalto recebe uma laje de concreto (`PassagemDeNivel`) da largura da brita, a brita e os dormentes param na borda da laje, os trilhos ficam rentes a ela, e cada calçada é cortada no ponto em que o trilho passa por ela (mesmo com o trilho em diagonal).
- **Recortes de uma via** (`Ruas.livres(via, tipos?, margem?, margemNo?, lado?)`): os trechos sem cruzamento (`"no"`), sem passagem de nível (`"trem"`), sem retorno (`"retorno"`) e sem o vão da ponte de içamento (`"levadica"`). O asfalto usa os de cruzamento e o do vão; calçadas e postes, todos. Com `lado` (1 ou -1), os recortes de passagem de nível valem só para a calçada daquele lado.

**Teste de direção.** Depois de gerar, confira se um carro (8 × 16) e um caminhão (10 × 30) cabem em todas as faixas, sem sair da pista, subir na calçada ou bater em poste:

```lua
local Direcao = require(game.ServerStorage.Ferramentas.Ruas.Direcao)
print(Direcao.resumo(Direcao.testar(Ruas.montar(Ruas.chaoDaIlha()))))
```

Ele não testa a conversão de uma via para outra nos cruzamentos.

**Altura do terreno.** O terreno do Roblox mostra a superfície 2 studs acima da altura da planta (a cidade planejada em y = 10 aparece em y = 12). O gerador das ruas já conta com isso (`Ruas.SUPERFICIE`). Embaixo das vias, ele grava o terreno bloco a bloco (`ReadVoxels`/`WriteVoxels`), porque o `FillBlock` arredonda para blocos inteiros de 4 studs e o chão subia por cima do asfalto.

## Lotes das construções (VOX-25)

Uma peça para cada construção do esboço (Prefeitura, Casa 12, Terreno 3...), com o nome, o tipo e a frente virada para a rua. **Quem constrói lê a posição e o tamanho de cada construção destas peças, no lugar**, e não do código. Se você mexer numa rua à mão, arraste o lote junto: a construção segue o lote. Roda **depois** das ruas, no Studio do lugar Cidade, sem Play:

```lua
local Lotes = require(game.ServerStorage.Ferramentas.Lotes)
Lotes.gerar()                    -- cria os lotes que faltam; os que já existem ficam onde estão
Lotes.gerar({ refazer = true })  -- refaz todos pela lista (desfaz o que foi arrastado à mão)
Lotes.conferir()                 -- confere os lotes como estão no lugar
Lotes.ler()                      -- a lista dos lotes do lugar (para quem constrói)
```

- **No lugar:** `Workspace.Lotes/<distrito>/<id>`, com a etiqueta `Lote`. Cada lote é uma placa fina, meio transparente, na cor do distrito, com o nome escrito em cima e uma **faixa branca na borda da frente** (a porta fica desse lado). A frente é a face Front da peça (`LookVector`). Tamanho: X = largura da frente, Z = fundo.
- **Atributos:** `id`, `nome`, `tipo` (servico, casa, terreno, empresa, predio, posto, trabalho, ...), `distrito`, `historia` (a história que constrói ali), `pino` (o número do esboço), `nota`, `via` (a rua da frente), `area` e `agua`.
- **No jogo** o servidor tira a pasta `Lotes` do Workspace logo ao iniciar: ninguém vê os lotes.
- **A lista** fica em `Lotes/Lista.luau`, em px do esboço: um lote de frente para uma via (`via` + `em`), uma fileira de lotes iguais ao longo de uma via (`fileira`) ou um lote solto (`centro` + `angulo`), para áreas e para o que ainda não tem rua. O gerador encosta o lote na calçada (4 studs de recuo) e o vira para a rua.
- **O conferidor** (`Lotes.conferir()`, e o `gerar()` no fim) acusa como **erro** lote em cima de via, do trilho, de uma estação (do lado da plataforma), na água ou encavalado com outro; e como **aviso** lote com desnível de mais de 6 studs (vai precisar de base ou de aplainar o chão) e lote solto a mais de 60 studs da via mais perto. Áreas (`area = true`: Praça, floresta, fazendas, Favela, pista) podem ter ruas e lotes dentro e só são conferidas quanto à água.
- **Fachadas** (pedido de 22/12: cidade densa, quadras cheias): depois dos lotes da lista, `Lotes.preencher` enche as quadras com prédios de fachada (tipo `fachada`, cinza, em `Workspace.Lotes/Fachadas/<distrito>`). São prédios de verdade por fora, com porta trancada e sem interior, e qualquer um pode virar empresa, apartamento ou loja depois: é só trocar o `tipo`. As regras ficam em `Lista.PREENCHER`, uma por via, com as larguras de frente em rodízio, o fundo inicial e os limites (`fundoMax`, `larguraMax`; casas e quiosques da praia são menores). O gerador põe as fachadas coladas ao longo de cada via, dos dois lados, onde couberem (mais estreitas nas esquinas). Depois, todas crescem juntas para o miolo da quadra e para os lados até encostarem no vizinho, num lote da lista, numa rua, no trilho ou na água. A ordem das regras conta: quem vem antes pega as esquinas. O `gerar()` sem `refazer` mantém as fachadas que já existem e só põe novas onde ainda houver espaço.
- **As 10 empresas** ficam cada uma num canto da cidade (Industrial, Sul, centro, Rua do Comércio, Residencial, praia), para terem distâncias diferentes até o depósito de mercadorias e valores diferentes na negociação.
- **Contagem:** 119 lotes da lista e cerca de 240 fachadas. 39 casas (21 mansões, 5 na encosta, 13 no Residencial), 2 prédios (40 apartamentos), 15 terrenos, 10 empresas, os prédios do centro, a costa, a montanha, a Favela, a zona industrial e rural, o aeroporto e os 3 postos. Os testes `lista real` conferem a contagem e que não há erro, com e sem as fachadas.

## Prédios (VOX-29)

Constrói os prédios nos lotes, no estilo de cidade americana, low poly e com cores lisas. Roda depois dos lotes, no Studio do lugar Cidade, sem Play:

```lua
local Predios = require(game.ServerStorage.Ferramentas.Predios)
Predios.gerar({ ids = { "banco", "fachada-9" } })    -- só estes lotes
Predios.gerar({ ids = { "banco" }, refazer = true }) -- constrói de novo (desfaz retoques à mão)
```

- **No lugar:** `Workspace.Predios/<distrito>/<id do lote>`. Prédio que já existe não é tocado sem `refazer`. A placa do lote construído fica invisível (`Lotes.esconder`), mas continua valendo.
- **`Kit.luau`:** as peças comuns (caixas, colunas, frontão, toldo, letreiro, portas, luminárias), em coordenadas do prédio: x = largura, y = altura a partir da calçada, z = fundo, com a rua em -Z.
- **`Fachada.luau`:** prédio sem interior, de 2 a 6 andares. Cores, altura, loja do térreo, escada de incêndio e caixa d'água saem do id do lote, então o mesmo lote sai sempre igual. Lado sem vizinho ganha janelas.
- **Prédios com interior:** um arquivo por prédio, registrado em `Predios.PLANTAS` com o id do lote (`construir`, `semChao` se a planta faz o próprio calçamento, `subsolo` com a caixa tirada do terreno). `Moveis.luau` tem os móveis, o jardim e o caixa eletrônico.
- **Quadra do Banco** (modelo para as próximas: quadra inteira entrável, sem prédio vazio): `Banco.luau` (jardim, 2 andares e cofre no subsolo), `Estacionamento.luau` (13 vagas) e `Empresa.luau` (Empresa 3, à venda).
- **Quadra da Prefeitura** (lote `prefeitura`, 230 x 168, a quadra inteira): `Prefeitura.luau` é o prédio (térreo de atendimento, piso nobre com a sala das comissões e o Salão Nobre, duas torres com pontes; as alturas estão em `Prefeitura.NIVEIS`), `PrefeituraPlenarios.luau` é o subsolo (Salão Negro, Câmara e Senado em degraus, com mezanino de imprensa), `PrefeituraGabinete.luau` é o topo (gabinete presidencial oval e antessala), `PrefeituraPraca.luau` é o lado de fora (praça com espelhos d'água e estátuas, heliponto, bosque e 16 vagas de funcionários) e `PrefeituraPecas.luau` tem as peças comuns. Os dois elevadores vêm de `Elevador.luau`, que serve para qualquer prédio.
- **Quadra da Agência de Empregos** (lote `agencia`, 164 x 160): `Agencia.luau` é um saguão único, moderno, com todas as profissões expostas por seção (honestas em cinza escuro, governamentais em azul, criminosas em vermelho e VIP em dourado, no palco do meio), em ordem de level. `AgenciaProfissoes.luau` é o catálogo (level, salário, estudo, VIP e descrição; mudar o `grupo` muda a seção) e `AgenciaCenas.luau` tem a cena de cada uma, com o manequim. Para incluir uma profissão, basta a entrada no catálogo e a cena: ela entra na ordem de level e os expositores se ajustam. Cada expositor tem o ponto `vagas` e o painel (etiqueta `PainelDaProfissao`), os dois com o atributo `profissao`. `AgenciaPatio.luau` é o lado de fora (jardim com o mural das seções, praça dos food trucks, pátio de treinamento, pergolado e bosque com parquinho). O bosque passa do lote até perto da Rua das Mansões (`alem` na planta). Na Avenida Central ficam o `agencia-estacionamento` (13 vagas, a mesma planta do Banco) e a Empresa 4 (a planta da Empresa 3 com `Empresa.CLARA`).
- **Agência cheia:** cabem 18 honestas, 7 entre governamentais e criminosas e 2 VIP (hoje são 15, 5 e 1). As paredes ao lado da entrada (`extra` em `LADOS`) só abrem quando as outras enchem; até lá, são lugares de espera. Quando não couber mais, o gerador para com um aviso, sem sumir com ninguém. A ala nova vai no gramado entre o prédio e o estacionamento (x de 57 a 81,5 na obra, reservado para isso): abra a parede lateral e acrescente as paredes dela em `LADOS` (`Agencia.luau`).
- **Quadra do Hospital** (lote `hospital`, 194 x 135, na esquina com a Rua Leste; ocupou as fachadas 13, 14 e 32): `Hospital.luau` tem o térreo (recepção, emergência com 5 macas, reanimação, raio-X e tomografia, farmácia, planos de saúde e lanchonete), o 2º andar (4 quartos com 3 leitos, UTI e 2 centros cirúrgicos), o 3º (consultórios, sala do Doutor, diretoria, laboratório, sala dos médicos e fisioterapia) e o heliponto no teto, com escada e dois elevadores (`Hospital.NIVEIS`). `HospitalMoveis.luau` são as peças médicas (maca, leito, monitor, tomógrafo, ambulância etc.) e `HospitalPatio.luau` é o lado de fora: embarque coberto, pátio das ambulâncias, jardim e estacionamento. Pontos do Médico: `maca`, `reanimacao`, `leito`, `uti`, `cirurgia`, `consulta`, `farmacia`, `plano_de_saude`, `plano_max`, `uniforme_medico`, `ambulancia` e `heliponto`.
- **Quadra da Delegacia** (lote `delegacia`, 150 x 120, na Rua do Sul, mais as áreas `delegacia-patio` e `delegacia-prisao`, que guardam o resto da quadra até a Avenida Industrial; `lotes` e `alem` na planta): `Delegacia.luau` tem o térreo (recepção e denúncias, fiança e advogados, parlatório, entrada da prisão, fichamento, interrogatório e garagem com 3 vagas), o 2º andar (cursos, central 190, investigação, Comandante, arsenal, vestiário e Grupamento Aéreo), o subsolo (prisão federal, estande de tiro e depósito de provas) e o heliponto no teto, com escada e elevador (`Delegacia.NIVEIS`). `DelegaciaPrisao.luau` é a prisão: entrada em camadas (portões 1 a 5, com revista e controle entre eles), pavilhão com 12 celas em dois níveis, área comum, cozinha, banho, oficina, biblioteca e a entrada só da polícia, pátio murado com duas torres, e a prisão federal com 7 solitárias e 3 gaiolas de exercício. `DelegaciaPatio.luau` é o lado de fora: praça das bandeiras, estacionamento do público e o pátio da Polícia, murado em toda a volta, com um portão só, 24 vagas, a vaga do comandante, a praça de formatura (palanque e 32 marcas no chão) e a área de descanso com café. `DelegaciaMoveis.luau` são as peças da polícia (grade, cela, solitária, armeiro, viatura, moto, alvo, escudo etc.). Pontos do Policial: `recepcao`, `denuncia`, `fianca`, `advogado`, `visita`, `preso_em_visita`, `revista`, `carcereiro`, `controle_da_prisao`, `embarque_de_preso`, `cela_comum`, `triagem_federal`, `cela_federal`, `exercicio_federal`, `ficha_foto`, `fichamento`, `interrogatorio`, `viatura`, `vaga_de_viatura`, `vaga_do_comandante`, `palanque`, `comando_da_tropa`, `formacao`, `cafe`, `descanso`, `uniforme_policial`, `arsenal`, `coletes`, `curso`, `tiro`, `central_190`, `investigacao`, `provas`, `comandante`, `gam` e `heliponto`. Pontos do preso: `banho_de_sol`, `basquete`, `musculacao`, `refeitorio`, `banho`, `telefone_do_preso`, `biblioteca`, `trabalho_do_preso` e `fuga`.
- **Quadra do Hotel** (lotes `hotel`, 230 x 142, na Rua do Hotel, e a área `hotel-fundos`: a quadra inteira): `Hotel.luau` monta o prédio (casca, escada, dois elevadores, corredores) e chama os outros. Andares em `Hotel.NIVEIS`. `HotelTerreo.luau`: saguão aberto de 2 andares com a recepção de frente para a porta, restaurante, cozinha, bar, gerência e banheiros. `HotelMezanino.luau`: academia, spa, coworking e salas de reunião. `HotelQuartos.luau`: 20 quartos em 4 tipos (atributo `TipoDeQuarto` no grupo do quarto): `economico` (301 a 312), `executivo` (401 a 404), `suite` (405, 406 e 502) e `presidencial` (501), e o lounge executivo. `HotelGaragem.luau`: 27 vagas (20 com o número do quarto) com a sinalização pintada no chão. `HotelTerraco.luau` é o Salão de Jogos (com o deck e o Sky Bar) e `HotelJogos.luau` são os jogos: só de habilidade, sem aposta de sorte, mais a Roda da Fortuna do giro diário grátis (VOX-91). `HotelEventos.luau`: centro de eventos com palco. `HotelPatio.luau` é o lado de fora: muro verde em volta da quadra, embarque, espelhos d'água, rampa da garagem, piscina, jardins e quadra de tênis. `HotelMoveis.luau`: paleta, vidraças, jardins verticais e móveis. Pontos com o atributo `quarto` (número): `porta_do_quarto`, `cama_do_quarto`, `bau_do_quarto` e `vaga_do_hotel`. Outros: `recepcao_do_hotel`, `gerencia`, `restaurante`, `cozinha`, `bar`, `bar_da_piscina`, `bar_do_terraco`, `lounge_executivo`, `piano`, `atm`, `manobrista`, `entrada_da_garagem`, `academia_do_hotel`, `massagem`, `sauna`, `coworking`, `sala_de_reuniao`, `jardim_suspenso`, `jardim_do_hotel`, `piscina`, `tenis`, `evento`, `pista_de_danca`, `mirante`, `giro_diario`, `balcao_de_premios`, `lanchonete_do_salao`, `fliperama`, `basquete`, `hoquei_de_mesa`, `sinuca`, `boliche`, `danca` e `dardos`.
- **Faculdade** (lotes `faculdade`, 120 x 100, e a área `faculdade-campus`): `Faculdade.luau` monta o prédio (casca de tijolo, pórtico, torre do relógio, saguão, corredores, escada e elevador; andares em `Faculdade.NIVEIS`). `FaculdadeSalas.luau`: as 12 salas (térreo: biblioteca, secretaria, cantina e informática; 2º: medicina, direito, pedagogia e política; 3º: laboratório, provas, professores e reitoria). `FaculdadePatio.luau`: jardim da frente, varanda da cantina, chafariz, palco de formatura, quadra e estacionamento com entrada pela Avenida Central. `FaculdadeMoveis.luau`: paleta e móveis de escola. Pontos com o atributo `curso` (`medicina`, `direito`, `pedagogia`, `politica`): `aula` e `professor`. Pontos com o atributo `lugar` (1 a 15): `prova`. Outros: `recepcao`, `mural_de_cursos`, `matricula`, `mensalidade`, `diploma`, `biblioteca`, `estudo`, `cantina`, `maquina_de_lanches`, `informatica`, `laboratorio`, `maca_de_pratica`, `sala_dos_professores`, `reitoria`, `formatura`, `quadra` e `vaga`.
- **Jornal** (lote `jornal`, 60 x 78, na esquina da Avenida Central): `Jornal.luau` monta os 3 andares (térreo: recepção, gráfica e expedição; 2º: redação, pauta e arquivo; 3º: chefia, diagramação, estúdio e copa), a banca na calçada e o pátio da van. `JornalMoveis.luau`: rotativa, capas, banca, estúdio e van. Pontos: `recepcao`, `atm`, `banca`, `grafica`, `expedicao`, `redacao`, `pauta`, `arquivo`, `editor_chefe`, `diagramacao`, `estudio`, `foto`, `copa`, `maquina_de_lanches`, `van_de_reportagem` e `vaga`.
- **Quadra do Mercado, da Loja de Armas e da Academia** (entre a Rua do Hotel, a Rua do Sul e a Rua do Comércio; ocupou as fachadas 26, 53, 54 e 66 a 69). O meio da quadra é um estacionamento só, com saída para as duas ruas.
  - **Mercado** (lotes `mercado`, 72 x 66, e as áreas `mercado-estacionamento` e `mercado-acesso`): `Mercado.luau` monta o salão (5 caixas, 4 corredores, hortifrúti, mochilas e saúde), os balcões (padaria, açougue e frios), o estoque com doca e o mezanino (lanchonete, gerência, segurança, copa). `MercadoMoveis.luau`: gôndolas, geladeiras, caixas, vitrines e caminhão. `MercadoPatio.luau`: calçada, passagem verde, doca e as 16 vagas da quadra. Pontos: `caixa_do_mercado` (com `lugar`), `autoatendimento`, `mercearia`, `bebidas`, `congelados`, `hortifruti`, `mochilas`, `kits_medicos`, `padaria`, `acougue`, `frios`, `lanchonete`, `entrega_de_mercadoria`, `gerencia`, `seguranca`, `copa`, `atm`, `maquina_de_lanches` e `vaga`.
  - **Loja de Armas** (lote `loja-de-armas`, 44 x 60): `LojaDeArmas.luau` tem a loja, o guichê do porte e o estande com 4 pistas no térreo; curso e prova do porte, psicotécnico, oficina, depósito gradeado e gerência no 2º andar. Pontos: `loja_de_armas`, `municao`, `porte`, `tiro` (com `pista`), `curso_de_tiro`, `prova_de_porte` (com `lugar`), `psicotecnico`, `deposito_de_armas`, `armeiro`, `gerencia` e `entrega_de_mercadoria`.
  - **Academia** (lotes `academia`, 64 x 60, e a área `academia-praca`): `Academia.luau` tem recepção com catracas, cardio, musculação, bar de shakes e vestiários no térreo; boxe, dança e yoga, spinning, avaliação física e gerência no 2º andar. `AcademiaMoveis.luau`: os aparelhos. `AcademiaPraca.luau`: pista de corrida e barras ao ar livre. Cada aparelho é um ponto `treino` com o atributo `aparelho` (`esteira`, `bicicleta`, `supino`, `agachamento`, `crossover`, `leg_press`, `puxada`, `halteres`, `saco_de_boxe`, `corrida`, `barra_fixa`, `paralelas`, `abdominal`, `caixa_de_salto`). Outros pontos: `recepcao`, `mensalidade`, `bar_de_shakes`, `vestiario`, `ringue`, `aula_de_danca`, `aula_de_spinning`, `avaliacao_fisica`, `maca_de_exame`, `maquina_de_lanches` e `gerencia`.
- **Parque central** (lote `praca`, em frente à Prefeitura): a quadra onde o jogador nasce. Um lago com trilha de terra em volta, no estilo do Lago Negro de Gramado. Nada escrito, a não ser o letreiro "Voxel Life".
  - `PracaTerreno.luau`: o chão em funções puras de (x, z): lago, trilhas, caminhos de tijolo e morros. Mudou aqui, as peças e as árvores acompanham.
  - `Praca.luau`: o canto do spawn (8 `SpawnLocation` virados para a Agência e a estação), o calçamento, a ponte, a volta do lago e as árvores. A vista do spawn até a Prefeitura fica sem árvores.
  - `PracaPecas.luau`: pinheiros, hortênsias, pedras, postes de ferro, muretas, pórtico, ponte, deque, pedalinhos, letreiro de blocos e totem de veículos.
  - `PracaEstacionamento.luau`: 11 vagas (1 reservada) na diagonal, viradas para a esquina. Entrada pela rua da Agência e saída pela Rua Norte.
  - Os spawns nascem com o parque. Não deixe outro `SpawnLocation` no Workspace: o Roblox sorteia entre todos.
- **Quadra do Posto** (a ponta da quadra da Faculdade, entre a Avenida Central, a Rua do Posto e a Rua Norte; ocupou as fachadas 7, 8, 43, 44 e 45).
  - **Posto 1** (lote `posto-1`, 76 x 100, e a área `posto-1-quadra`): `Posto.luau` tem a cobertura com 4 bombas de dois lados, o lava-rápido, o calibrador, o totem e o chão do resto da quadra (9 vagas para a galeria e a lanchonete, e o largo arborizado). `PostoLoja.luau`: a loja de conveniência, com banheiros e estoque. Pontos: `bomba` (com `numero`, 1 a 8), `conveniencia`, `cafe`, `atm`, `estoque`, `lava_rapido`, `calibrador` e `vaga`. O chão da lanchonete e da galeria nasce com o posto: gere os três juntos.
  - **Lanchonete** (lote `lanchonete`, 48 x 28): `Lanchonete.luau`, com entrada pela avenida e pelo estacionamento. Pontos: `lanchonete`, `cozinha`, `jukebox` e `entrega_de_mercadoria`.
  - **Galeria da Rua Norte** (lote `galeria`, 96 x 25): `Galeria.luau` tem floricultura, barbearia, loja de roupas e lavanderia, que atravessam o prédio da calçada ao estacionamento, e o terraço no telhado. Pontos: `floricultura`, `barbearia`, `cadeira_de_barbeiro`, `loja_de_roupas`, `provador`, `lavadora` e `secadora`.
- **Estação Centro** (área `estacao-centro`, 284 x 100, mais as áreas `estacao-extensao`, `estacao-mata-oeste` e `estacao-mata-leste`): a estação principal. Só se entra pelo saguão, na Rua Norte.
  - `EstacaoCentro.luau`: junta tudo e faz a calçada da frente, as duas faixas de pedestres e a grade da rua. Desenho no eixo do trilho: x ao longo da linha, z = 0 no trilho, +z para a Rua Norte.
  - `EstacaoPredio.luau`: saguão (informações, bilheteria, painel de partidas, ATMs), torre do relógio, alas (sala de espera, guarda-volumes, encomendas, chefia, sanitários, maquinistas) e, do outro lado dos trilhos, o café e o memorial com a locomotiva.
  - `EstacaoGare.luau`: as duas plataformas, a cobertura em arco de aço e vidro, a passarela e a extensão a céu aberto com marquises. Mudou um portal em `EstacaoPredio`? Mude também em `Gare.PORTAIS`, para nenhuma coluna ficar na frente dele.
  - `EstacaoNatureza.luau`: matas, pedras e jardim. `N.TRILHO` acompanha o trilho de `Ruas/Tracado.luau` (há um teste); se o trilho mudar, mude aqui.
  - `EstacaoPecas.luau`: arcos, janelas, telhados, relógios, grades e bancos da estação. As grades têm uma folha de colisão invisível mais alta que elas, para ninguém pular.
  - Nas duas saídas do trem há uma parede invisível com a etiqueta `BarreiraDoTrilho`: o módulo do trem precisa deixar passar o trem e quem está dentro dele.
  - Pontos: `embarque` (12, com `plataforma` e `lugar`), `bilheteria`, `informacoes`, `atm`, `guarda_volumes`, `encomendas`, `chefia`, `maquinistas` e `restaurante`. O painel de partidas é o grupo `PainelDePartidas`.
- **Quadra do Fórum** (ao lado do Hospital, entre a Rua do Comércio e a Avenida Central).
  - **Fórum** (lote `forum`, 60 x 120): `Forum.luau`, com tribunal do júri de pé-direito duplo, galeria do público, cartório, sala dos advogados, biblioteca, gabinete do juiz e a entrada dos réus pelos fundos. Pontos: `protocolo`, `cartorio`, `pagar_fianca`, `advogado`, `mesa_do_advogado`, `biblioteca_juridica`, `gabinete_do_juiz`, `conciliacao`, `juiz`, `acusacao`, `defesa`, `reu`, `testemunha`, `jurados`, `publico_do_juri` e `galeria_do_juri`.
  - **Área `quadra-do-forum`** (mais `central-de-taxi` e `central-de-taxi-patio`): `QuadraDoForum.luau` faz o estacionamento, a entrada pela Avenida Central, os jardins e a passagem a pé para os estúdios, em coordenadas do mundo (`Quadra.LOTE`). `CentralDeTaxi.luau`: guichês, despacho, ponto coberto e 5 vagas. Pontos: `central_de_taxi`, `chamar_taxi`, `despacho`, `ponto_de_taxi`, `vaga_de_taxi` e `vaga`.
- **Estúdios Voxel** (centro de gravações da staff, no lugar do Shopping; lotes `estudios`, `estudio-1`, `estudio-2` e `casa-do-reality`). O Shopping que existiu antes está no commit 4c2fb82.
  - `EstudiosNomes.luau`: **todos** os nomes dos programas, dos estúdios e das letras do morro. Para trocar um nome, mude só aqui e gere de novo.
  - `EstudiosTerreno.luau`: caminhos, áreas planas, morro, mata e piscina (em coordenadas do mundo). `Estudios.luau`: portaria, avenida, largo, letras, mirante, caixa-d'água e mata. `EstudiosCenarios.luau`: cidade cenográfica e arena das provas. `EstudiosPecas.luau`: palmeiras, treliças, câmeras, poltronas, arquibancadas, telas.
  - `EstudioBase.luau`: o galpão comum (hall, camarins, sala de corte, plateia, doca). `EstudioMilhao.luau` e `EstudioMaletas.luau`: os cenários. Um programa novo só precisa de outro arquivo do tipo `Programa`.
  - `CasaDoReality.luau` (palco, casa, quarto do líder, corredor das câmeras e central) e `CasaJardim.luau` (piscina, academia, festa e área externa).
  - As telas que um evento vai mudar são criadas por `E.tela`, e cada uma tem o nome do que mostra.
  - Pontos: `portaria_dos_estudios`, `set_de_filmagem`, `prova_largada`, `prova_chegada`, `prova_apresentador`, `prova_resistencia`; `apresentador`, `participante`, `telao`, `universitario`, `cartas`, `cabine_de_som`; `maleta` (26, com `numero`), `botao_topa`, `telefone_do_banqueiro`, `cabine_do_banqueiro`, `maleta_do_participante`, `torcida`; `eliminado`, `confessionario`, `despensa`, `lider`, `monitores_do_lider`, `big_fone`, `cama_da_casa`, `camera_da_casa`, `central_do_reality`, `piscina` e `dj`, entre outros.
- **Teatro Voxel** (lote `teatro`, 128 x 140): prédio antigo de tijolo escuro com térreo de pedra, arcos, marquise de ferro e mansarda. `TeatroMedidas.luau` tem as medidas e as cores, `TeatroFachada.luau` o lado de fora, `TeatroFoyer.luau` a bilheteria e o café, `TeatroSala.luau` a plateia, os 2 balcões, os 12 camarotes, os corredores e o palco (sempre vazio: o cenário entra pela doca), `TeatroEnsaio.luau` a sala de ensaio e `TeatroBastidores.luau` os camarins, o figurino e a oficina. Pontos: `bilheteria_do_teatro`, `cafe_do_teatro`, `plateia`, `camarote` (com `numero`, 1 a 12), `cabine_de_luz`, `palco_do_teatro`, `coxia`, `sala_de_ensaio`, `camarim`, `figurino` e `oficina_de_cenarios`.
- **Largo do Teatro** (lote `largo-do-teatro`): só decoração, entre o Teatro e a concessionária: pracinha com fonte e jardim com relevo. `LargoDoTeatro.luau` tem o chão (gravado no terreno) e as peças, nas coordenadas do Teatro.
- **Mansões** (lotes `mansao-1` a `mansao-21`, VOX-30): a Rua das Mansões, com muro de vizinho em vizinho e a maior casa no fim. As casas são vazias, só com cozinha e banheiros prontos.
  - `Lotes/RuaDasMansoes.luau` diz onde cada terreno começa e acaba ao longo da via, o lado e o fundo; `Lotes/Parcela.luau` calcula a forma dele, acompanhando a curva da calçada. O relevo do bairro é acertado com a rua em `Ilha.gerarBairros()` (`BAIRROS` em `Ilha/Planta.luau`), sem redesenhar a ilha.
  - `MansoesFichas.luau` tem uma ficha por casa: volumes (com andares, telhado e aberturas de cada lado), escadas, cozinha, banheiros, cores, portões, entrada de carros, piscina, itens de quintal e plantas. Para mudar uma casa, mude só a ficha dela.
  - `MansaoCasa.luau` monta a casa e `MansaoQuintal.luau` o terreno (muros, portões, rampas, escadas, piscina, base de pedra e o chão, gravado no terreno). `MansaoJardim.luau` tem os pavimentos, muros, árvores, plantas, formas de piscina e itens; `MansaoPecas.luau`, telhado, vidraças, cozinha, banheiro e garagem. `Mansoes.luau` junta tudo.
  - Pontos: `casa` (na porta, com `classe` e `vagas`, de 2 a 5; o id dele, `mansao-1-casa-1`, é o da propriedade), `garagem` (com `vaga`) e `cozinha`.
  - `ParqueDasMansoes.luau` (lote de área `parque-das-mansoes`): as palmeiras da calçada, o parque dentro da curva com o caminho que liga as duas partes da rua, os terrenos vazios e as árvores da encosta. Gere depois das casas.
  - `Mansoes.andar(id)` (com a casa já gerada) diz aonde não se chega a pé, saindo da calçada: um corpo do tamanho do jogador explora a casa toda (`Andar.luau`, serve para qualquer prédio). O certo é voltar vazio.
  - Ordem para refazer o bairro: `Ilha.gerarBairros()`, `Ruas.gerar({ so = Ilha.noBairro })`, `Lotes.gerar()` e `Predios.gerar({ ids = ..., refazer = true })`.
- **Casas da Encosta** (lotes `casa-encosta-1` a `casa-encosta-5`, VOX-30): casas de montanha na Estrada da Montanha, de madeira e pedra, com telhado inclinado, chaminé e uma varanda grande sobre estacas virada para a cidade. Classe `media`, 2 vagas, vazias por dentro (só cozinha e banheiros).
  - `Lotes/EstradaDaMontanha.luau` tem os terrenos; `ChalesFichas.luau`, uma ficha por casa; `ChaleQuintal.luau`, o terreno (cerca, entrada, varanda, jardim); `Chales.luau` junta tudo. A casa é montada pelo mesmo `MansaoCasa.luau` das mansões, que também faz toras, telhado colorido, alpendre (`teto = "agua"`), vigas à vista (`vao`) e mezanino.
  - `MataDaEncosta.luau` (lote de área `mata-da-encosta`): os pinheiros e pedras em volta e o mirante no fim da estrada. As árvores debaixo das varandas não passam da altura do piso, para não tapar a vista. Gere depois das casas.
  - `Chales.andar(id)` diz aonde não se chega a pé, como nas mansões. Para refazer só este trecho: `Ilha.gerarBairros(nil, 2)`, `Ruas.gerar({ so = function(x, z) return Ilha.noBairro(x, z, 2) end })`, `Lotes.gerar()` e `Predios.gerar(...)`. Se os terrenos mudaram de lugar, apague antes os marcadores antigos deles em `Workspace.Lotes`: o `Lotes.gerar()` não mexe nos que já existem.
- **Assentos**: as poltronas dos estúdios e do teatro têm a etiqueta `Assento` (`E.TAG_ASSENTO`), para o módulo que vai deixar sentar.
- **Letreiro grande** (`Kit.letreiroGrande`): para letras com mais de 3 studs de altura. O `Kit.letreiro` comum para de crescer em 100 pixels.
- **Altura do piso** (`calcada` na planta): o piso do prédio segue a calçada 7 studs à frente do lote. Se a calçada fica mais longe (a lanchonete), a planta diz a distância; sem calçada, o prédio sai meio stud mais baixo.
- **Mata da Rua Norte** (lotes de área `mata-rua-norte` e `mata-rua-norte-2`, entre a calçada, o trilho e o pé da montanha): só natureza, sem prédio e sem texto. `MataTerreno.luau` tem o relevo, a poça, a valeta e as três trilhas em funções puras; `MataPecas.luau` as árvores tortas, tocos, capim, taboa e flores; `LixoPecas.luau` o lixo (sacos, pneus, colchão, TV, carrinho, entulho); `MataDaRuaNorte.luau` monta a cena com sementes fixas (o resultado é sempre o mesmo). `T.TRILHO` acompanha o trilho de `Ruas/Tracado.luau` (há um teste); se o trilho mudar, mude aqui e em `EstacaoNatureza.luau`.
- **Chão moldado** (`terreno` na planta): função que devolve a altura, o material e o nível da água em cada ponto do `alem`; o gerador apaga o terreno dali e grava de novo. Altura `nil` quer dizer "não mexe aqui" (o leito do trem, por exemplo), e `natural = true` na planta deixa a grama alta crescer no lote. Retoques à mão no terreno do parque se perdem com `refazer`.
- **Água de verdade** (`agua` na planta): caixas do terreno, já cavadas pelo `subsolo`, que ficam cheias de água para nadar (piscina do Hotel). A água passa por baixo do deck, que esconde a borda.
- **Peças do lado de fora** (`PatioPecas.luau`): gramado, cerca-viva, asfalto, linha pintada, entrada de carros e luz de poste, usadas pelo Hospital, pela Delegacia, pelo Hotel, pela Faculdade, pelo Jornal, pela quadra do Mercado e pelo parque central.
- **Fachadas aprovadas da amostra** (22/12), para usar de novo quando precisar: `Fachada.construir(modelo, cf, { largura, fundo, andares, semente = Predios.semente(id) })` com `fachada-9` (44 x 40), `fachada-10` (36 x 100), `fachada-18` (44 x 90), `fachada-19` (36 x 90), `fachada-20` (56 x 60) e `fachada-65` (36 x 40). A mesma semente e o mesmo tamanho dão o mesmo prédio.
- **Poste na frente de uma entrada:** acrescente a entrada em `Tracado.ENTRADAS` (Ruas); o poste anda pela calçada.
- **Luz:** a etiqueta `LuzNoturna` só vai nas fachadas (janelas que acendem à noite). Num prédio com interior ela apagaria as luzes de dentro durante o dia.
- **Portas** (etiqueta `Porta`) guardam a dobradiça, o lado e o ângulo em atributos; por enquanto ficam abertas. **Pontos de função** (etiqueta `PontoDoPredio`, atributo `tipo`: `caixa`, `atm`, `informacoes`, `gerencia`, `investimentos`, `seguranca`, `cofre`, `vaga`...) marcam onde as mecânicas vão funcionar. Cada um ganha um `id` único ao construir (`banco-caixa-1`; `Pontos.luau`), e o módulo o usa com `building` no manifesto (veja `src/modules/README.md`). `Predios.conferirPontos()` confere os ids e se cada prédio do centro tem os pontos que precisa; `Predios.conferirPontos(true)` dá os ids de novo antes.
- **Grama:** o terreno debaixo do prédio vira concreto (só o material), senão os tufos furam o piso.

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
