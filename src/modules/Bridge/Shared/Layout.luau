--!strict
-- Como o modelo de uma ponte de içamento se organiza (o gerador de ruas monta, o módulo
-- Bridge mexe). Uma ponte é um Model com a etiqueta TAG e o atributo LIFT (quanto o vão
-- sobe, em studs). Dentro dele, pelos nomes:
--   * SPAN: o Model do vão móvel (asfalto, calçadas, treliças). Sobe LIFT studs.
--   * COUNTERWEIGHT: Models dos contrapesos. Descem LIFT studs enquanto o vão sobe.
--   * CABLE: peças dos cabos, refeitas a cada passo entre o atributo Top (Vector3, ponto
--     fixo na polia) e o atributo Bottom (Vector3, ponto preso ao grupo Group quando a
--     ponte está baixa); Group é SPAN ou COUNTERWEIGHT.
--   * GATE: Models das cancelas, salvos ABERTOS, com os atributos Open e Closed (CFrame da
--     dobradiça aberta e fechada). O módulo gira o Model em volta da dobradiça.
--   * SIGNAL: peças das luzes vermelhas dos sinais, que piscam com a ponte em movimento.
--   * BARRIER: paredes invisíveis nas pontas fixas, que só colidem com o vão fora do lugar.

local Layout = {}

Layout.TAG = "PonteLevadica"
Layout.LIFT = "Altura"
Layout.SPAN = "Vao"
Layout.COUNTERWEIGHT = "Contrapeso"
Layout.CABLE = "Cabo"
Layout.GATE = "Cancela"
Layout.SIGNAL = "LuzDoSinal"
Layout.BARRIER = "Barreira"

-- Atributos
Layout.TOP = "Top"
Layout.BOTTOM = "Bottom"
Layout.GROUP = "Group"
Layout.OPEN = "Open"
Layout.CLOSED = "Closed"

-- Cores das luzes do sinal (apagada e acesa).
Layout.SIGNAL_OFF = Color3.fromRGB(70, 18, 18)
Layout.SIGNAL_ON = Color3.fromRGB(255, 40, 30)

return Layout
