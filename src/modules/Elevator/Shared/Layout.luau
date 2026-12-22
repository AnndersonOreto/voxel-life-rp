--!strict
-- Como o modelo de um elevador se organiza (o gerador de prédios monta, o módulo Elevator
-- usa). Um elevador é um Model com a etiqueta TAG e o atributo LABEL (o nome dele). Cada
-- andar tem uma cabine igual, num Model FLOOR com os atributos:
--   * ORDER: 1 = o andar mais baixo; LABEL e SHORT: nome e sigla ("Térreo", "T").
--   * CENTER: CFrame do meio do piso da cabine, com a porta em -Z; SIZE: medidas da cabine.
-- Dentro do FLOOR, pelos nomes:
--   * LEAF: as duas folhas da porta, salvas FECHADAS (atributos CLOSED, WIDTH e SIDE: o lado
--     para onde a folha corre). O módulo encolhe a folha para dentro da parede.
--   * CALL: botão de chamar, do lado de fora. DISPLAY: visores, com um TextLabel dentro.
--   * BUTTON: botões da cabine, com o atributo TARGET (o ORDER do destino).

local Layout = {}

Layout.TAG = "Elevador"
Layout.FLOOR = "Andar"
Layout.LEAF = "Folha"
Layout.CALL = "Chamar"
Layout.DISPLAY = "Visor"
Layout.BUTTON = "Botao"

-- Atributos
Layout.ORDER = "Ordem"
Layout.LABEL = "Nome"
Layout.SHORT = "Sigla"
Layout.CENTER = "Centro"
Layout.SIZE = "Medidas"
Layout.CLOSED = "Fechada"
Layout.WIDTH = "Largura"
Layout.SIDE = "Lado"
Layout.TARGET = "Destino"

-- O ProximityPrompt do botão de chamar (o servidor cria, o cliente traduz).
Layout.PROMPT = "ChamarElevador"

-- Cores do botão apagado e aceso (pedido).
Layout.BUTTON_OFF = Color3.fromRGB(55, 58, 62)
Layout.BUTTON_ON = Color3.fromRGB(224, 97, 1)

return Layout
