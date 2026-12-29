# Configs do painel do Roblox

<!-- Arquivo gerado pelo ConfigTemplate (src/shared/Core/ConfigTemplate.luau). Não edite à mão. -->

Uma chave por módulo, **tipo JSON**, com todos os valores. Para mudar um valor, edite só o número ou texto dentro do JSON e publique.

Onde: [Creator Hub](https://create.roblox.com/dashboard/creations) → a experiência → **Configs**. Faça nas duas experiências (DEV e oficial).

## Bridge

- **Chave:** `Bridge`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Bridge. blinkSeconds: Intervalo do pisca-pisca dos sinais (de 0.2 a 2). Padrão: 0.5 | clearSeconds: Quanto esperar o vão ficar vazio antes de desistir de subir (de 5 a 120). Padrão: 20 | gateSeconds: Segundos para as cancelas fecharem (ou abrirem) (de 2 a 30). Padrão: 6 | liftSeconds: Segundos para o vão subir (ou descer) inteiro (de 4 a 120). Padrão: 15

```json
{
  "blinkSeconds": 0.5,
  "clearSeconds": 20,
  "gateSeconds": 6,
  "liftSeconds": 15
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `blinkSeconds` | Intervalo do pisca-pisca dos sinais (de 0.2 a 2) | `0.5` |
| `clearSeconds` | Quanto esperar o vão ficar vazio antes de desistir de subir (de 5 a 120) | `20` |
| `gateSeconds` | Segundos para as cancelas fecharem (ou abrirem) (de 2 a 30) | `6` |
| `liftSeconds` | Segundos para o vão subir (ou descer) inteiro (de 4 a 120) | `15` |

## Cash

- **Chave:** `Cash`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Cash. energeticoPrice: Preço do Energético, em Cash (inteiro; de 1 a 100000). Padrão: 25 | energeticoSeconds: Segundos para tomar um Energético (de 0 a 10). Padrão: 2 | kitPrice: Preço do Kit médico premium, em Cash (inteiro; de 1 a 100000). Padrão: 30 | kitWaitMinutes: Minutos de espera entre um Kit médico premium e outro (de 0 a 1440). Padrão: 10

```json
{
  "energeticoPrice": 25,
  "energeticoSeconds": 2,
  "kitPrice": 30,
  "kitWaitMinutes": 10
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `energeticoPrice` | Preço do Energético, em Cash (inteiro; de 1 a 100000) | `25` |
| `energeticoSeconds` | Segundos para tomar um Energético (de 0 a 10) | `2` |
| `kitPrice` | Preço do Kit médico premium, em Cash (inteiro; de 1 a 100000) | `30` |
| `kitWaitMinutes` | Minutos de espera entre um Kit médico premium e outro (de 0 a 1440) | `10` |

## Chat

- **Chave:** `Chat`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Chat. bubbleSeconds: Segundos que o balão fica em cima da cabeça (de 2 a 60). Padrão: 10 | sayDistance: Alcance da fala normal e do /me, em studs (de 5 a 1000). Padrão: 70 | shoutDistance: Alcance do grito (/g), em studs (de 5 a 2000). Padrão: 140 | tagOrder: Ordem das etiquetas no chat e em cima da cabeça: staff, job (profissão), tag (especial) e vip. Quem ficar de fora não aparece. Padrão: "staff,job,tag,vip" | whisperDistance: Alcance do sussurro (/s), em studs (de 3 a 1000). Padrão: 15

```json
{
  "bubbleSeconds": 10,
  "sayDistance": 70,
  "shoutDistance": 140,
  "tagOrder": "staff,job,tag,vip",
  "whisperDistance": 15
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `bubbleSeconds` | Segundos que o balão fica em cima da cabeça (de 2 a 60) | `10` |
| `sayDistance` | Alcance da fala normal e do /me, em studs (de 5 a 1000) | `70` |
| `shoutDistance` | Alcance do grito (/g), em studs (de 5 a 2000) | `140` |
| `tagOrder` | Ordem das etiquetas no chat e em cima da cabeça: staff, job (profissão), tag (especial) e vip. Quem ficar de fora não aparece | `"staff,job,tag,vip"` |
| `whisperDistance` | Alcance do sussurro (/s), em studs (de 3 a 1000) | `15` |

## Cities

- **Chave:** `Cities`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Cities. cities: Cidades iniciais: lista de { id, kind } (kind: general, experienced ou vip). Depois que a staff muda a lista pelo jogo (/city create, delete, lock), vale a do jogo. Padrão: [{"id": "geral-1", "kind": "general"}, {"id": "experientes-1", "kind": "experienced"}, {"id": "vip-1", "kind": "vip"}] | experiencedHours: Horas globais para entrar nas cidades Experientes (de 0 a 10000). Padrão: 50 | heartbeatSeconds: De quanto em quanto tempo cada cidade avisa que está viva (segundos) (de 2 a 30; não vai para o jogador). Padrão: 5 | lobbyRefreshSeconds: De quanto em quanto tempo o Lobby atualiza a lista e a fila (segundos) (de 1 a 30; não vai para o jogador). Padrão: 3 | maintenanceKickSeconds: Manutenção: em quanto tempo quem não é staff nem whitelist sai das cidades para o Lobby (segundos) (inteiro; de 10 a 600). Padrão: 60 | maxPlayers: Lotação de cada cidade (igual ao Max Players do lugar Cidade) (inteiro; de 1 a 200). Padrão: 50 | offlineAfterSeconds: Sem sinal de vida por esse tempo, a cidade conta como desligada (segundos) (de 10 a 120; não vai para o jogador). Padrão: 20 | queueMinutes: Quanto tempo um lugar na fila vale sem o Lobby renovar (minutos) (de 1 a 60; não vai para o jogador). Padrão: 10 | restartHours: Horas depois de abrir para a cidade reiniciar (0 = sem restart automático) (de 0 a 48). Padrão: 3 | restartKickSeconds: Quem não foi levado ao servidor novo nesse tempo sai do jogo com um aviso (segundos) (inteiro; de 30 a 600; não vai para o jogador). Padrão: 90 | restartLockSeconds: Nos últimos segundos antes do restart, compras grandes ficam bloqueadas (inteiro; de 0 a 600). Padrão: 60 | restartWarnings: Avisos antes do restart, em segundos (ex.: [600, 300, 60]). Padrão: [600, 300, 60] | stateRefreshSeconds: De quanto em quanto tempo cada servidor relê a lista de cidades, a manutenção e a whitelist (segundos) (de 10 a 300; não vai para o jogador). Padrão: 30 | ticketSeconds: Quanto tempo o jogador chamado da fila tem para chegar (segundos) (de 15 a 300; não vai para o jogador). Padrão: 60

```json
{
  "cities": [
    {
      "id": "geral-1",
      "kind": "general"
    },
    {
      "id": "experientes-1",
      "kind": "experienced"
    },
    {
      "id": "vip-1",
      "kind": "vip"
    }
  ],
  "experiencedHours": 50,
  "heartbeatSeconds": 5,
  "lobbyRefreshSeconds": 3,
  "maintenanceKickSeconds": 60,
  "maxPlayers": 50,
  "offlineAfterSeconds": 20,
  "queueMinutes": 10,
  "restartHours": 3,
  "restartKickSeconds": 90,
  "restartLockSeconds": 60,
  "restartWarnings": [
    600,
    300,
    60
  ],
  "stateRefreshSeconds": 30,
  "ticketSeconds": 60
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `cities` | Cidades iniciais: lista de { id, kind } (kind: general, experienced ou vip). Depois que a staff muda a lista pelo jogo (/city create, delete, lock), vale a do jogo | `[{"id": "geral-1", "kind": "general"}, {"id": "experientes-1", "kind": "experienced"}, {"id": "vip-1", "kind": "vip"}]` |
| `experiencedHours` | Horas globais para entrar nas cidades Experientes (de 0 a 10000) | `50` |
| `heartbeatSeconds` | De quanto em quanto tempo cada cidade avisa que está viva (segundos) (de 2 a 30; não vai para o jogador) | `5` |
| `lobbyRefreshSeconds` | De quanto em quanto tempo o Lobby atualiza a lista e a fila (segundos) (de 1 a 30; não vai para o jogador) | `3` |
| `maintenanceKickSeconds` | Manutenção: em quanto tempo quem não é staff nem whitelist sai das cidades para o Lobby (segundos) (inteiro; de 10 a 600) | `60` |
| `maxPlayers` | Lotação de cada cidade (igual ao Max Players do lugar Cidade) (inteiro; de 1 a 200) | `50` |
| `offlineAfterSeconds` | Sem sinal de vida por esse tempo, a cidade conta como desligada (segundos) (de 10 a 120; não vai para o jogador) | `20` |
| `queueMinutes` | Quanto tempo um lugar na fila vale sem o Lobby renovar (minutos) (de 1 a 60; não vai para o jogador) | `10` |
| `restartHours` | Horas depois de abrir para a cidade reiniciar (0 = sem restart automático) (de 0 a 48) | `3` |
| `restartKickSeconds` | Quem não foi levado ao servidor novo nesse tempo sai do jogo com um aviso (segundos) (inteiro; de 30 a 600; não vai para o jogador) | `90` |
| `restartLockSeconds` | Nos últimos segundos antes do restart, compras grandes ficam bloqueadas (inteiro; de 0 a 600) | `60` |
| `restartWarnings` | Avisos antes do restart, em segundos (ex.: [600, 300, 60]) | `[600, 300, 60]` |
| `stateRefreshSeconds` | De quanto em quanto tempo cada servidor relê a lista de cidades, a manutenção e a whitelist (segundos) (de 10 a 300; não vai para o jogador) | `30` |
| `ticketSeconds` | Quanto tempo o jogador chamado da fila tem para chegar (segundos) (de 15 a 300; não vai para o jogador) | `60` |

## Doors

- **Chave:** `Doors`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Doors. autoCloseSeconds: Segundos até a porta automática e a cancela fecharem depois que o último sai de perto (de 0.5 a 30). Padrão: 1.5 | autoDistance: Distância (studs) em que a porta de vidro abre sozinha (de 3 a 20). Padrão: 8 | closeSeconds: Segundos até uma porta comum fechar sozinha (de 1 a 120). Padrão: 5 | gateSeconds: Segundos até um portão da prisão fechar sozinho (de 3 a 300). Padrão: 15 | reach: Distância (studs) para abrir uma porta com o botão (de 3 a 15). Padrão: 7 | vehicleDistance: Distância (studs) em que a cancela sobe para um veículo (de 8 a 30). Padrão: 24

```json
{
  "autoCloseSeconds": 1.5,
  "autoDistance": 8,
  "closeSeconds": 5,
  "gateSeconds": 15,
  "reach": 7,
  "vehicleDistance": 24
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `autoCloseSeconds` | Segundos até a porta automática e a cancela fecharem depois que o último sai de perto (de 0.5 a 30) | `1.5` |
| `autoDistance` | Distância (studs) em que a porta de vidro abre sozinha (de 3 a 20) | `8` |
| `closeSeconds` | Segundos até uma porta comum fechar sozinha (de 1 a 120) | `5` |
| `gateSeconds` | Segundos até um portão da prisão fechar sozinho (de 3 a 300) | `15` |
| `reach` | Distância (studs) para abrir uma porta com o botão (de 3 a 15) | `7` |
| `vehicleDistance` | Distância (studs) em que a cancela sobe para um veículo (de 8 a 30) | `24` |

## Eco

- **Chave:** `Eco`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Eco. deathLoss: Quanto da carteira se perde ao morrer, em % (de 0 a 100). Padrão: 50 | handLimit: O pagamento em mãos também conta no limite por hora. Padrão: false | handReach: Até quantos studs dá para pagar em mãos (de 3 a 60). Padrão: 12 | reach: Até quantos studs de um caixa dá para sacar e depositar (de 5 a 60). Padrão: 14 | startingBank: Dinheiro no banco de quem entra na cidade pela primeira vez na temporada (inteiro; de 0 a 1000000). Padrão: 500 | transferLimit: Quanto cada jogador pode transferir com /pay por hora (inteiro; de 0 a 1000000000). Padrão: 1500

```json
{
  "deathLoss": 50,
  "handLimit": false,
  "handReach": 12,
  "reach": 14,
  "startingBank": 500,
  "transferLimit": 1500
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `deathLoss` | Quanto da carteira se perde ao morrer, em % (de 0 a 100) | `50` |
| `handLimit` | O pagamento em mãos também conta no limite por hora | `false` |
| `handReach` | Até quantos studs dá para pagar em mãos (de 3 a 60) | `12` |
| `reach` | Até quantos studs de um caixa dá para sacar e depositar (de 5 a 60) | `14` |
| `startingBank` | Dinheiro no banco de quem entra na cidade pela primeira vez na temporada (inteiro; de 0 a 1000000) | `500` |
| `transferLimit` | Quanto cada jogador pode transferir com /pay por hora (inteiro; de 0 a 1000000000) | `1500` |

## Elevator

- **Chave:** `Elevator`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Elevator. doorSeconds: Segundos para a porta abrir (ou fechar) (de 0.3 a 5). Padrão: 1 | floorSeconds: Segundos de viagem por andar (de 0.3 a 10). Padrão: 1.2 | openSeconds: Segundos com a porta aberta em cada parada (de 2 a 30). Padrão: 5 | reach: Distância máxima para apertar um botão, em studs (de 4 a 20). Padrão: 10

```json
{
  "doorSeconds": 1,
  "floorSeconds": 1.2,
  "openSeconds": 5,
  "reach": 10
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `doorSeconds` | Segundos para a porta abrir (ou fechar) (de 0.3 a 5) | `1` |
| `floorSeconds` | Segundos de viagem por andar (de 0.3 a 10) | `1.2` |
| `openSeconds` | Segundos com a porta aberta em cada parada (de 2 a 30) | `5` |
| `reach` | Distância máxima para apertar um botão, em studs (de 4 a 20) | `10` |

## Fall

- **Chave:** `Fall`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Fall. enabled: Cair de um lugar alto machuca. Padrão: true | lethalStuds: Altura, em studs, que tira 100 de vida (de 10 a 1000). Padrão: 60 | limpDamage: A partir deste dano o jogador manca (de 1 a 200). Padrão: 40 | limpSeconds: Segundos mancando (de 0 a 60). Padrão: 3 | limpSpeed: Velocidade de quem manca (a normal é 16) (de 2 a 15). Padrão: 8 | safeStuds: Até esta altura, em studs, a queda não machuca (de 8 a 200). Padrão: 16

```json
{
  "enabled": true,
  "lethalStuds": 60,
  "limpDamage": 40,
  "limpSeconds": 3,
  "limpSpeed": 8,
  "safeStuds": 16
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `enabled` | Cair de um lugar alto machuca | `true` |
| `lethalStuds` | Altura, em studs, que tira 100 de vida (de 10 a 1000) | `60` |
| `limpDamage` | A partir deste dano o jogador manca (de 1 a 200) | `40` |
| `limpSeconds` | Segundos mancando (de 0 a 60) | `3` |
| `limpSpeed` | Velocidade de quem manca (a normal é 16) (de 2 a 15) | `8` |
| `safeStuds` | Até esta altura, em studs, a queda não machuca (de 8 a 200) | `16` |

## Gym

- **Chave:** `Gym`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Gym. cardioDecay: Quanto a barra da stamina desce por segundo, em % (de 1 a 100). Padrão: 25 | cardioFloor: A partir de quanto a barra da stamina conta, em % (de 1 a 95). Padrão: 25 | cardioSeconds: Duração do treino de stamina, em segundos (de 5 a 300). Padrão: 25 | cardioShare: Quanto do treino de stamina precisa ficar com a barra boa, em % (de 1 a 100). Padrão: 70 | loseMinutes: Minutos de jogo sem treinar para perder 1 treino (0: não perde). O /gym loss vale mais que este valor (de 0 a 100000). Padrão: 20 | passDays: Dias reais que a mensalidade vale (de 1 a 365). Padrão: 7 | price: Preço da mensalidade (inteiro; de 0 a 10000000). Padrão: 500 | repSeconds: Segundos para subir o peso em cada repetição (de 2 a 60). Padrão: 10 | restMinutes: Minutos de descanso depois de um treino completo (de 0 a 240). Padrão: 10 | strengthDecay: Quanto a barra da força desce por segundo, em % (de 0 a 100). Padrão: 30

```json
{
  "cardioDecay": 25,
  "cardioFloor": 25,
  "cardioSeconds": 25,
  "cardioShare": 70,
  "loseMinutes": 20,
  "passDays": 7,
  "price": 500,
  "repSeconds": 10,
  "restMinutes": 10,
  "strengthDecay": 30
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `cardioDecay` | Quanto a barra da stamina desce por segundo, em % (de 1 a 100) | `25` |
| `cardioFloor` | A partir de quanto a barra da stamina conta, em % (de 1 a 95) | `25` |
| `cardioSeconds` | Duração do treino de stamina, em segundos (de 5 a 300) | `25` |
| `cardioShare` | Quanto do treino de stamina precisa ficar com a barra boa, em % (de 1 a 100) | `70` |
| `loseMinutes` | Minutos de jogo sem treinar para perder 1 treino (0: não perde). O /gym loss vale mais que este valor (de 0 a 100000) | `20` |
| `passDays` | Dias reais que a mensalidade vale (de 1 a 365) | `7` |
| `price` | Preço da mensalidade (inteiro; de 0 a 10000000) | `500` |
| `repSeconds` | Segundos para subir o peso em cada repetição (de 2 a 60) | `10` |
| `restMinutes` | Minutos de descanso depois de um treino completo (de 0 a 240) | `10` |
| `strengthDecay` | Quanto a barra da força desce por segundo, em % (de 0 a 100) | `30` |

## Hello

- **Chave:** `Hello`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Hello. greeting: Texto do cumprimento (chave de tradução) (um destes: hello.greeting). Padrão: "hello.greeting" | maxNameLength: Quantas letras do nome aparecem no cumprimento (inteiro; de 1 a 50). Padrão: 20

```json
{
  "greeting": "hello.greeting",
  "maxNameLength": 20
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `greeting` | Texto do cumprimento (chave de tradução) (um destes: hello.greeting) | `"hello.greeting"` |
| `maxNameLength` | Quantas letras do nome aparecem no cumprimento (inteiro; de 1 a 50) | `20` |

## Hospital

- **Chave:** `Hospital`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Hospital. bedSeconds: Segundos desmaiado na maca, sem nenhum desconto (de 1 a 1800). Padrão: 120 | bill: Conta do hospital de quem não tem plano, por desmaio (inteiro; de 0 a 10000000). Padrão: 300 | downSeconds: Segundos caído na rua antes de ir para o Hospital (de 1 a 300). Padrão: 5 | leastSeconds: O mínimo na maca, com todos os descontos (de 1 a 600). Padrão: 10 | maxPrice: Preço do plano Max, em Cash (inteiro; de 0 a 1000000). Padrão: 100 | maxSeconds: Segundos a menos na maca com o plano Max (de 0 a 1800). Padrão: 60 | maxUses: Quantos desmaios o plano Max cobre (inteiro; de 1 a 100). Padrão: 5 | medicoSeconds: Segundos a menos na maca para o Médico (de 0 a 1800). Padrão: 30 | padraoPrice: Preço do plano Padrão, no saldo do banco (inteiro; de 0 a 10000000). Padrão: 900 | padraoSeconds: Segundos a menos na maca com o plano Padrão (de 0 a 1800). Padrão: 30 | padraoUses: Quantos desmaios o plano Padrão cobre (inteiro; de 1 a 100). Padrão: 3 | vipSeconds: Segundos a menos na maca para o VIP (de 0 a 1800). Padrão: 40

```json
{
  "bedSeconds": 120,
  "bill": 300,
  "downSeconds": 5,
  "leastSeconds": 10,
  "maxPrice": 100,
  "maxSeconds": 60,
  "maxUses": 5,
  "medicoSeconds": 30,
  "padraoPrice": 900,
  "padraoSeconds": 30,
  "padraoUses": 3,
  "vipSeconds": 40
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `bedSeconds` | Segundos desmaiado na maca, sem nenhum desconto (de 1 a 1800) | `120` |
| `bill` | Conta do hospital de quem não tem plano, por desmaio (inteiro; de 0 a 10000000) | `300` |
| `downSeconds` | Segundos caído na rua antes de ir para o Hospital (de 1 a 300) | `5` |
| `leastSeconds` | O mínimo na maca, com todos os descontos (de 1 a 600) | `10` |
| `maxPrice` | Preço do plano Max, em Cash (inteiro; de 0 a 1000000) | `100` |
| `maxSeconds` | Segundos a menos na maca com o plano Max (de 0 a 1800) | `60` |
| `maxUses` | Quantos desmaios o plano Max cobre (inteiro; de 1 a 100) | `5` |
| `medicoSeconds` | Segundos a menos na maca para o Médico (de 0 a 1800) | `30` |
| `padraoPrice` | Preço do plano Padrão, no saldo do banco (inteiro; de 0 a 10000000) | `900` |
| `padraoSeconds` | Segundos a menos na maca com o plano Padrão (de 0 a 1800) | `30` |
| `padraoUses` | Quantos desmaios o plano Padrão cobre (inteiro; de 1 a 100) | `3` |
| `vipSeconds` | Segundos a menos na maca para o VIP (de 0 a 1800) | `40` |

## Historico

- **Chave:** `Historico`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Historico. flushSeconds: De quanto em quanto tempo cada servidor grava o histórico (segundos) (de 5 a 300; não vai para o jogador). Padrão: 30 | maxQueryDays: Maior período que o /logs aceita (dias) (inteiro; de 1 a 31). Padrão: 7 | retentionDays: Por quantos dias o histórico fica guardado (inteiro; de 7 a 3650). Padrão: 90

```json
{
  "flushSeconds": 30,
  "maxQueryDays": 7,
  "retentionDays": 90
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `flushSeconds` | De quanto em quanto tempo cada servidor grava o histórico (segundos) (de 5 a 300; não vai para o jogador) | `30` |
| `maxQueryDays` | Maior período que o /logs aceita (dias) (inteiro; de 1 a 31) | `7` |
| `retentionDays` | Por quantos dias o histórico fica guardado (inteiro; de 7 a 3650) | `90` |

## Inventory

- **Chave:** `Inventory`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Inventory. dropOnDeath: Os itens de quem morre caem no chão, para qualquer um pegar, em vez de sumir. Padrão: false | groundMax: Máximo de itens no chão da cidade. Passou disso, o mais antigo some (inteiro; de 10 a 1000). Padrão: 200 | groundSeconds: Segundos que um item largado fica no chão antes de sumir (de 5 a 3600). Padrão: 120 | loseOnDeath: Quem morre perde todos os itens. Padrão: true | pickupStuds: A quantos studs de um item no chão o jogador pega ele (de 1 a 15). Padrão: 5.5 | snapshots: Quantos inventários perdidos ficam guardados por jogador, para o /inv restore (inteiro; de 0 a 20; não vai para o jogador). Padrão: 8 | useSeconds: Segundos entre um uso de item e outro (de 0 a 30). Padrão: 1

```json
{
  "dropOnDeath": false,
  "groundMax": 200,
  "groundSeconds": 120,
  "loseOnDeath": true,
  "pickupStuds": 5.5,
  "snapshots": 8,
  "useSeconds": 1
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `dropOnDeath` | Os itens de quem morre caem no chão, para qualquer um pegar, em vez de sumir | `false` |
| `groundMax` | Máximo de itens no chão da cidade. Passou disso, o mais antigo some (inteiro; de 10 a 1000) | `200` |
| `groundSeconds` | Segundos que um item largado fica no chão antes de sumir (de 5 a 3600) | `120` |
| `loseOnDeath` | Quem morre perde todos os itens | `true` |
| `pickupStuds` | A quantos studs de um item no chão o jogador pega ele (de 1 a 15) | `5.5` |
| `snapshots` | Quantos inventários perdidos ficam guardados por jogador, para o /inv restore (inteiro; de 0 a 20; não vai para o jogador) | `8` |
| `useSeconds` | Segundos entre um uso de item e outro (de 0 a 30) | `1` |

## Level

- **Chave:** `Level`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Level. afkMinutes: Minutos sem fazer nada até o jogador ficar ausente (o tempo para de contar) (de 0.05 a 120). Padrão: 10 | minutesPerXp: Minutos ativos para ganhar 1 XP (de 0.05 a 600). Padrão: 10 | moveStuds: Quantos studs o jogador precisa andar ou dirigir para contar como ativo (pular no lugar não conta) (de 1 a 50; não vai para o jogador). Padrão: 6 | xpPerLevel: Quantos XP viram 1 nível (inteiro; de 1 a 100). Padrão: 6

```json
{
  "afkMinutes": 10,
  "minutesPerXp": 10,
  "moveStuds": 6,
  "xpPerLevel": 6
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `afkMinutes` | Minutos sem fazer nada até o jogador ficar ausente (o tempo para de contar) (de 0.05 a 120) | `10` |
| `minutesPerXp` | Minutos ativos para ganhar 1 XP (de 0.05 a 600) | `10` |
| `moveStuds` | Quantos studs o jogador precisa andar ou dirigir para contar como ativo (pular no lugar não conta) (de 1 a 50; não vai para o jogador) | `6` |
| `xpPerLevel` | Quantos XP viram 1 nível (inteiro; de 1 a 100) | `6` |

## Outfit

- **Chave:** `Outfit`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Outfit. bulkyAccessories: Deixa usar asas, mochilas, espadas e outros acessórios das costas, da cintura, do ombro e da frente (vale quando o personagem nasce). Padrão: false | changeSeconds: Segundos segurando o botão para trocar de roupa no vestiário (de 0 a 10; só vale no próximo início do servidor). Padrão: 1 | standardBody: Todos com o mesmo tamanho e formato de corpo (vale quando o personagem nasce). Padrão: true

```json
{
  "bulkyAccessories": false,
  "changeSeconds": 1,
  "standardBody": true
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `bulkyAccessories` | Deixa usar asas, mochilas, espadas e outros acessórios das costas, da cintura, do ombro e da frente (vale quando o personagem nasce) | `false` |
| `changeSeconds` | Segundos segurando o botão para trocar de roupa no vestiário (de 0 a 10; só vale no próximo início do servidor) | `1` |
| `standardBody` | Todos com o mesmo tamanho e formato de corpo (vale quando o personagem nasce) | `true` |

## Phone

- **Chave:** `Phone`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Phone. noticeSeconds: Quantos segundos cada notificação do celular fica na tela (de 2 a 20). Padrão: 5

```json
{
  "noticeSeconds": 5
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `noticeSeconds` | Quantos segundos cada notificação do celular fica na tela (de 2 a 20) | `5` |

## Punish

- **Chave:** `Punish`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Punish. historyLimit: Quantas punições ficam guardadas por jogador (as mais velhas saem) (inteiro; de 10 a 500). Padrão: 100 | historyShown: Quantas linhas o /history mostra (inteiro; de 5 a 50). Padrão: 15 | kickWindowSeconds: Um kick para quem está em outra cidade vale por esse tempo (segundos) (inteiro; de 10 a 600; não vai para o jogador). Padrão: 60 | muteNoticeSeconds: Intervalo mínimo entre os avisos de mute para quem tenta falar (segundos) (de 2 a 120; não vai para o jogador). Padrão: 10 | warnBanSeconds: Duração do tempban automático por advertências (segundos) (inteiro; de 60 a 2592000). Padrão: 3600 | warnLimit: Advertências ativas que dão o tempban automático (o contador zera depois) (inteiro; de 1 a 20). Padrão: 3

```json
{
  "historyLimit": 100,
  "historyShown": 15,
  "kickWindowSeconds": 60,
  "muteNoticeSeconds": 10,
  "warnBanSeconds": 3600,
  "warnLimit": 3
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `historyLimit` | Quantas punições ficam guardadas por jogador (as mais velhas saem) (inteiro; de 10 a 500) | `100` |
| `historyShown` | Quantas linhas o /history mostra (inteiro; de 5 a 50) | `15` |
| `kickWindowSeconds` | Um kick para quem está em outra cidade vale por esse tempo (segundos) (inteiro; de 10 a 600; não vai para o jogador) | `60` |
| `muteNoticeSeconds` | Intervalo mínimo entre os avisos de mute para quem tenta falar (segundos) (de 2 a 120; não vai para o jogador) | `10` |
| `warnBanSeconds` | Duração do tempban automático por advertências (segundos) (inteiro; de 60 a 2592000) | `3600` |
| `warnLimit` | Advertências ativas que dão o tempban automático (o contador zera depois) (inteiro; de 1 a 20) | `3` |

## Shop

- **Chave:** `Shop`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Shop. holdSeconds: Segundos segurando o botão para comprar (de 0 a 5; só vale no próximo início do servidor). Padrão: 0.2

```json
{
  "holdSeconds": 0.2
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `holdSeconds` | Segundos segurando o botão para comprar (de 0 a 5; só vale no próximo início do servidor) | `0.2` |

## Sprint

- **Chave:** `Sprint`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Sprint. boost: Quanto correr é mais rápido que andar, em % (de 10 a 90). Padrão: 60 | minimum: Stamina para voltar a correr depois que ela acaba (de 1 a 100). Padrão: 15 | runSeconds: Segundos de corrida com 100 de stamina (de 1 a 600). Padrão: 20

```json
{
  "boost": 60,
  "minimum": 15,
  "runSeconds": 20
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `boost` | Quanto correr é mais rápido que andar, em % (de 10 a 90) | `60` |
| `minimum` | Stamina para voltar a correr depois que ela acaba (de 1 a 100) | `15` |
| `runSeconds` | Segundos de corrida com 100 de stamina (de 1 a 600) | `20` |

## Staff

- **Chave:** `Staff`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Staff. announceSeconds: Quanto tempo o /announce fica na tela (segundos) (de 3 a 30). Padrão: 8 | maxSpeed: Maior velocidade que o /speed aceita (studs/s; o normal é 16) (inteiro; de 16 a 500). Padrão: 150 | seenTickSeconds: De quanto em quanto tempo a última vez visto é atualizada (segundos) (inteiro; de 15 a 600; não vai para o jogador). Padrão: 60

```json
{
  "announceSeconds": 8,
  "maxSpeed": 150,
  "seenTickSeconds": 60
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `announceSeconds` | Quanto tempo o /announce fica na tela (segundos) (de 3 a 30) | `8` |
| `maxSpeed` | Maior velocidade que o /speed aceita (studs/s; o normal é 16) (inteiro; de 16 a 500) | `150` |
| `seenTickSeconds` | De quanto em quanto tempo a última vez visto é atualizada (segundos) (inteiro; de 15 a 600; não vai para o jogador) | `60` |

## Report

- **Chave:** `Report`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Report. chatMessages: Quantas mensagens de chat de cada um vão como prova (inteiro; de 0 a 50; não vai para o jogador). Padrão: 20 | chatSeconds: De até quantos segundos atrás vêm as mensagens da prova (inteiro; de 30 a 1800; não vai para o jogador). Padrão: 300 | cooldownSeconds: Tempo mínimo entre duas denúncias do mesmo jogador (segundos) (inteiro; de 10 a 3600). Padrão: 60 | listSize: Quantas denúncias o /reports mostra de uma vez (inteiro; de 5 a 50; não vai para o jogador). Padrão: 15 | maxOpen: Quantas denúncias abertas um jogador pode ter ao mesmo tempo (inteiro; de 1 a 20). Padrão: 3 | nearbyStuds: Distância (studs) para listar quem estava perto (de 0 a 500; não vai para o jogador). Padrão: 50 | retentionDays: Por quantos dias as denúncias fechadas ficam guardadas (inteiro; de 7 a 365; não vai para o jogador). Padrão: 90 | sameTargetSeconds: Tempo para denunciar de novo a mesma pessoa (segundos) (inteiro; de 0 a 86400). Padrão: 600

```json
{
  "chatMessages": 20,
  "chatSeconds": 300,
  "cooldownSeconds": 60,
  "listSize": 15,
  "maxOpen": 3,
  "nearbyStuds": 50,
  "retentionDays": 90,
  "sameTargetSeconds": 600
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `chatMessages` | Quantas mensagens de chat de cada um vão como prova (inteiro; de 0 a 50; não vai para o jogador) | `20` |
| `chatSeconds` | De até quantos segundos atrás vêm as mensagens da prova (inteiro; de 30 a 1800; não vai para o jogador) | `300` |
| `cooldownSeconds` | Tempo mínimo entre duas denúncias do mesmo jogador (segundos) (inteiro; de 10 a 3600) | `60` |
| `listSize` | Quantas denúncias o /reports mostra de uma vez (inteiro; de 5 a 50; não vai para o jogador) | `15` |
| `maxOpen` | Quantas denúncias abertas um jogador pode ter ao mesmo tempo (inteiro; de 1 a 20) | `3` |
| `nearbyStuds` | Distância (studs) para listar quem estava perto (de 0 a 500; não vai para o jogador) | `50` |
| `retentionDays` | Por quantos dias as denúncias fechadas ficam guardadas (inteiro; de 7 a 365; não vai para o jogador) | `90` |
| `sameTargetSeconds` | Tempo para denunciar de novo a mesma pessoa (segundos) (inteiro; de 0 a 86400) | `600` |

## Steps

- **Chave:** `Steps`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Steps. enabled: Som de passos conforme o piso (desligado, volta o som padrão do Roblox). Padrão: true | runStuds: Distância, em studs, em que se ouve alguém correndo (de 0 a 150). Padrão: 50 | walkStuds: Distância, em studs, em que se ouve alguém andando (de 0 a 150). Padrão: 30

```json
{
  "enabled": true,
  "runStuds": 50,
  "walkStuds": 30
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `enabled` | Som de passos conforme o piso (desligado, volta o som padrão do Roblox) | `true` |
| `runStuds` | Distância, em studs, em que se ouve alguém correndo (de 0 a 150) | `50` |
| `walkStuds` | Distância, em studs, em que se ouve alguém andando (de 0 a 150) | `30` |

## Tags

- **Chave:** `Tags`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Tags. distance: Até quantos studs se vê o nome em cima da cabeça (de 5 a 300). Padrão: 60

```json
{
  "distance": 60
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `distance` | Até quantos studs se vê o nome em cima da cabeça (de 5 a 300) | `60` |

## Time

- **Chave:** `Time`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Time. dawn: Hora em que amanhece (0 a 23) (de 0 a 23). Padrão: 5 | dayMinutes: Minutos reais do dia (do amanhecer ao anoitecer) (de 1 a 240). Padrão: 16 | dusk: Hora em que anoitece (1 a 24) (de 1 a 24). Padrão: 21 | nightMinutes: Minutos reais da noite (de 1 a 240). Padrão: 8

```json
{
  "dawn": 5,
  "dayMinutes": 16,
  "dusk": 21,
  "nightMinutes": 8
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `dawn` | Hora em que amanhece (0 a 23) (de 0 a 23) | `5` |
| `dayMinutes` | Minutos reais do dia (do amanhecer ao anoitecer) (de 1 a 240) | `16` |
| `dusk` | Hora em que anoitece (1 a 24) (de 1 a 24) | `21` |
| `nightMinutes` | Minutos reais da noite (de 1 a 240) | `8` |

## Vehicles

- **Chave:** `Vehicles`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Vehicles. leaveSpeed: Velocidade máxima (studs/s) para sair do carro (de 1 a 300). Padrão: 20 | lethalSpeed: Velocidade (studs/s) em que a batida tira 100 de vida (de 10 a 400). Padrão: 80 | maxCars: Quantos carros a staff pode criar num servidor (inteiro; de 1 a 300). Padrão: 60 | safeSpeed: Até esta velocidade (studs/s; o dobro no painel, em km/h) o carro só empurra quem está a pé (de 5 a 300). Padrão: 22

```json
{
  "leaveSpeed": 20,
  "lethalSpeed": 80,
  "maxCars": 60,
  "safeSpeed": 22
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `leaveSpeed` | Velocidade máxima (studs/s) para sair do carro (de 1 a 300) | `20` |
| `lethalSpeed` | Velocidade (studs/s) em que a batida tira 100 de vida (de 10 a 400) | `80` |
| `maxCars` | Quantos carros a staff pode criar num servidor (inteiro; de 1 a 300) | `60` |
| `safeSpeed` | Até esta velocidade (studs/s; o dobro no painel, em km/h) o carro só empurra quem está a pé (de 5 a 300) | `22` |

## Vip

- **Chave:** `Vip`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Vip. days: Quantos dias uma compra de VIP soma (inteiro; de 1 a 365). Padrão: 30 | salary: Salário extra do VIP, no banco, a cada nível ganho jogando (1 hora ativa) (inteiro; de 1 a 1000000). Padrão: 2000 | warnDays: Quantos dias antes de acabar o jogador recebe o aviso (0 = sem aviso) (inteiro; de 0 a 30). Padrão: 3

```json
{
  "days": 30,
  "salary": 2000,
  "warnDays": 3
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `days` | Quantos dias uma compra de VIP soma (inteiro; de 1 a 365) | `30` |
| `salary` | Salário extra do VIP, no banco, a cada nível ganho jogando (1 hora ativa) (inteiro; de 1 a 1000000) | `2000` |
| `warnDays` | Quantos dias antes de acabar o jogador recebe o aviso (0 = sem aviso) (inteiro; de 0 a 30) | `3` |

## Vitals

- **Chave:** `Vitals`
- **Tipo:** JSON
- **Descrição** (copie para o campo de descrição): Módulo Vitals. bandageHeal: Quanto de vida a bandagem recupera (inteiro; de 1 a 200). Padrão: 25 | breadFood: Quanto de fome o pão mata (de 1 a 100). Padrão: 40 | combatSeconds: Segundos sem levar dano para a vida voltar a regenerar (de 0 a 120). Padrão: 10 | cookieFood: Quanto de fome o biscoito mata (de 1 a 100). Padrão: 20 | drinkMinutes: Minutos para a sede ir de 100 a 0 (de 1 a 1440). Padrão: 40 | eatSeconds: Segundos para comer ou beber (de 0 a 10). Padrão: 2 | foodMinutes: Minutos para a fome ir de 100 a 0 (de 1 a 1440). Padrão: 60 | half: Até onde a vida regenera com fome, e a stamina com sede (de 1 a 100). Padrão: 50 | juiceDrink: Quanto de sede o suco mata (de 1 a 100). Padrão: 70 | lifeSeconds: Segundos para recuperar 1 de vida (de 0.1 a 60). Padrão: 2 | low: Abaixo disto o jogador está com fome (ou sede) e a barra fica vermelha (de 1 a 90). Padrão: 20 | mealFood: Quanto de fome a refeição mata (de 1 a 100). Padrão: 100 | medkitHeal: Quanto de vida o kit médico recupera (inteiro; de 1 a 200). Padrão: 100 | respawnFood: Fome e sede de quem volta depois de morrer (de 1 a 100). Padrão: 100 | snackFood: Quanto de fome o lanche mata (de 1 a 100). Padrão: 18 | sodaDrink: Quanto de sede o refrigerante mata (de 1 a 100). Padrão: 40 | staminaFillSeconds: Segundos parado ou andando para encher 100 de stamina (de 1 a 600). Padrão: 10 | waterDrink: Quanto de sede a água mata (de 1 a 100). Padrão: 60

```json
{
  "bandageHeal": 25,
  "breadFood": 40,
  "combatSeconds": 10,
  "cookieFood": 20,
  "drinkMinutes": 40,
  "eatSeconds": 2,
  "foodMinutes": 60,
  "half": 50,
  "juiceDrink": 70,
  "lifeSeconds": 2,
  "low": 20,
  "mealFood": 100,
  "medkitHeal": 100,
  "respawnFood": 100,
  "snackFood": 18,
  "sodaDrink": 40,
  "staminaFillSeconds": 10,
  "waterDrink": 60
}
```

| Campo | O que faz | Padrão |
| --- | --- | --- |
| `bandageHeal` | Quanto de vida a bandagem recupera (inteiro; de 1 a 200) | `25` |
| `breadFood` | Quanto de fome o pão mata (de 1 a 100) | `40` |
| `combatSeconds` | Segundos sem levar dano para a vida voltar a regenerar (de 0 a 120) | `10` |
| `cookieFood` | Quanto de fome o biscoito mata (de 1 a 100) | `20` |
| `drinkMinutes` | Minutos para a sede ir de 100 a 0 (de 1 a 1440) | `40` |
| `eatSeconds` | Segundos para comer ou beber (de 0 a 10) | `2` |
| `foodMinutes` | Minutos para a fome ir de 100 a 0 (de 1 a 1440) | `60` |
| `half` | Até onde a vida regenera com fome, e a stamina com sede (de 1 a 100) | `50` |
| `juiceDrink` | Quanto de sede o suco mata (de 1 a 100) | `70` |
| `lifeSeconds` | Segundos para recuperar 1 de vida (de 0.1 a 60) | `2` |
| `low` | Abaixo disto o jogador está com fome (ou sede) e a barra fica vermelha (de 1 a 90) | `20` |
| `mealFood` | Quanto de fome a refeição mata (de 1 a 100) | `100` |
| `medkitHeal` | Quanto de vida o kit médico recupera (inteiro; de 1 a 200) | `100` |
| `respawnFood` | Fome e sede de quem volta depois de morrer (de 1 a 100) | `100` |
| `snackFood` | Quanto de fome o lanche mata (de 1 a 100) | `18` |
| `sodaDrink` | Quanto de sede o refrigerante mata (de 1 a 100) | `40` |
| `staminaFillSeconds` | Segundos parado ou andando para encher 100 de stamina (de 1 a 600) | `10` |
| `waterDrink` | Quanto de sede a água mata (de 1 a 100) | `60` |
