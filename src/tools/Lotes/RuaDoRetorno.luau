--!strict
-- Os 15 terrenos à venda da Rua do Retorno (VOX-30), sem nada construído: o jogador compra e
-- depois faz a casa. Vão colados um no outro, em três tamanhos: pequenos e médios ao longo da
-- rua, grandes em volta do balão de retorno, com vista para o mar.
--
-- Mesmo formato de RuaDasMansoes: trechos da rua, de `s0` a `s1`, do lado do trilho (`lado` 1)
-- ou do outro (-1). `balao`: a frente acompanha a calçada do balão. `canto`: terreno depois do
-- balão, com a frente a `canto[1]` studs do eixo da rua e `canto[2]` de largura; entre os dois
-- cantos passa o caminho do mirante. A numeração sobe por um lado e volta pelo outro.

local RuaDasMansoes = require(script.Parent.RuaDasMansoes)

export type Terreno = RuaDasMansoes.Terreno & { tamanho: string }

local Rua = {}

Rua.VIA = "Rua do Retorno"
Rua.INICIO = { [1] = 108, [-1] = 96 } -- antes disso, de cada lado, é a entrada do loteamento
Rua.FIM = 432.05 -- a ponta da rua, no meio do balão

-- studs da frente e do fundo, vagas de garagem que a casa pode ter
Rua.TAMANHOS = {
	pequeno = { nota = "terreno pequeno, casa com garagem para 2", vagas = 2 },
	medio = { nota = "terreno médio, casa com garagem para 2", vagas = 2 },
	grande = { nota = "terreno grande com vista para o mar, casa com garagem para 3", vagas = 3 },
} :: { [string]: { nota: string, vagas: number } }

Rua.TERRENOS = {} :: { Terreno }

local function por(tamanho: string, onde: { [string]: any })
	local n = #Rua.TERRENOS + 1
	table.insert(Rua.TERRENOS, {
		id = "terreno-" .. n,
		nome = "Terreno " .. n,
		tamanho = tamanho,
		s0 = onde.s0,
		s1 = onde.s1,
		lado = onde.lado,
		fundo = onde.fundo,
		balao = onde.balao,
		canto = onde.canto,
		esquina = onde.esquina,
		nota = Rua.TAMANHOS[tamanho].nota,
	})
end

-- 1 a 6: por fora da curva; 7: em frente à Estação Leste
for i, q in { { 108, 141 }, { 141, 183 }, { 183, 214 }, { 214, 252 }, { 252, 283 }, { 283, 314 } } do
	por(if i == 4 then "medio" else "pequeno", { s0 = q[1], s1 = q[2], lado = 1, fundo = if i == 4 then 52 else 46 })
end
por("medio", { s0 = 314, s1 = 362, lado = 1, fundo = 52 })
por("grande", { s0 = 362, s1 = Rua.FIM, lado = 1, fundo = 62, balao = true })
-- 8, 9 e 10: em volta do balão; entre o 9 e o 10 passa o caminho do mirante
por("grande", { lado = 1, canto = { 9, 75 }, fundo = 98 })
por("grande", { lado = -1, canto = { 9, 75 }, fundo = 98 })
-- 11 a 15: voltando pelo lado de dentro da curva
por("grande", { s0 = 368, s1 = Rua.FIM, lado = -1, fundo = 62, balao = true })
por("medio", { s0 = 300, s1 = 368, lado = -1, fundo = 50 })
por("pequeno", { s0 = 206, s1 = 300, lado = -1, fundo = 46, esquina = true })
por("medio", { s0 = 151, s1 = 206, lado = -1, fundo = 50 })
por("medio", { s0 = 96, s1 = 151, lado = -1, fundo = 50 })

return Rua
