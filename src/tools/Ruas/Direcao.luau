--!strict
-- Teste de direção das vias geradas (VOX-25): passa um carro e um caminhão pelo centro de
-- cada faixa de cada via, no mundo já gerado (Workspace.Ruas), e confere se:
--   * os cantos e os lados do veículo estão sobre a pista (não saem da via nem sobem na
--     calçada), com degraus pequenos entre eles;
--   * não há obstáculo (poste, guarda-corpo, pilar, estação) na caixa do veículo.
-- Não testa a conversão de uma via para outra nos cruzamentos: só o caminho de cada via.

local Tracado = require(script.Parent.Tracado)

local Direcao = {}

export type Veiculo = { nome: string, largura: number, comprimento: number }

Direcao.VEICULOS = {
	{ nome = "carro", largura = 8, comprimento = 16 },
	{ nome = "caminhão", largura = 10, comprimento = 30 },
} :: { Veiculo }

Direcao.PASSO = 4
Direcao.DEGRAU = 1.2 -- maior diferença de altura entre os cantos do veículo

local PISTA = {
	Asfalto = true,
	Cruzamento = true,
	Retorno = true,
	Faixa = true,
	FaixaDePedestre = true,
	Trilho = true,
	Dormente = true,
	Lastro = true,
	PassagemDeNivel = true,
}

export type Falha = { via: string, veiculo: string, faixa: number, s: number, motivo: string, onde: Vector3 }
export type Relatorio = { amostras: number, falhas: { Falha }, porMotivo: { [string]: number } }

local function pontoEm(via: any, s: number): (Vector3, Vector3)
	local am, ys = via.am, via.ys
	local n = #am
	local passo = am[n].s / math.max(n - 1, 1)
	local f = math.clamp(s / passo, 0, n - 1)
	local i = math.clamp(math.floor(f) + 1, 1, n - 1)
	local t = f - (i - 1)
	local a, b = am[i], am[i + 1]
	local p = Vector3.new(a.x + (b.x - a.x) * t, ys[i] + (ys[i + 1] - ys[i]) * t, a.z + (b.z - a.z) * t)
	local d = Vector3.new(b.x - a.x, 0, b.z - a.z)
	d = if d.Magnitude > 1e-6 then d.Unit else Vector3.new(0, 0, 1)
	return p, Vector3.new(d.Z, 0, -d.X)
end

-- Centros das faixas, em studs a partir do eixo da via (os dois sentidos).
function Direcao.faixas(via: any): { number }
	local lista = {}
	if via.t.mao or via.t.faixas == 0.75 then -- a rua de serviço é estreita: pelo meio
		return { 0 }
	end
	local k = via.t.faixas
	if k <= 0 then
		return lista
	end
	for i = 1, k do
		local o = Tracado.FAIXA * (i - 0.5)
		table.insert(lista, o)
		table.insert(lista, -o)
	end
	return lista
end

function Direcao.testar(rede: any, pasta: Instance?): Relatorio
	local ruas = pasta or workspace:FindFirstChild("Ruas")
	assert(ruas, "gere as ruas antes (Workspace.Ruas)")
	local raio = RaycastParams.new()
	raio.FilterType = Enum.RaycastFilterType.Include
	raio.FilterDescendantsInstances = { ruas :: Instance }
	local sobre = OverlapParams.new()
	sobre.FilterType = Enum.RaycastFilterType.Include
	sobre.FilterDescendantsInstances = { ruas :: Instance }

	local rel: Relatorio = { amostras = 0, falhas = {}, porMotivo = {} }
	local function falhar(via: string, v: Veiculo, faixa: number, s: number, motivo: string, onde: Vector3)
		rel.porMotivo[motivo] = (rel.porMotivo[motivo] or 0) + 1
		if #rel.falhas < 400 then
			table.insert(
				rel.falhas,
				{ via = via, veiculo = v.nome, faixa = faixa, s = s, motivo = motivo, onde = onde }
			)
		end
	end

	for _, via in rede.vias do
		local total = via.am[#via.am].s
		for _, off in Direcao.faixas(via) do
			for _, v in Direcao.VEICULOS do
				local meio = v.comprimento / 2
				-- As pontas que terminam num cruzamento ficam de fora: ali o veículo já
				-- estaria virando para a outra via.
				local inicio, final = 0, total
				for _, c in via.cortes do
					if c.de <= 1 then
						inicio = math.max(inicio, c.ate)
					elseif c.ate >= total - 1 then
						final = math.min(final, c.de)
					end
				end
				local s = inicio + meio + 2
				local fim = final - meio - 2
				while s <= fim do
					local pt, nt = pontoEm(via, s - meio)
					local pf, nf = pontoEm(via, s + meio)
					local tras, frente = pt + nt * off, pf + nf * off
					local eixo = Vector3.new(frente.X - tras.X, 0, frente.Z - tras.Z)
					if eixo.Magnitude > 1 then
						rel.amostras += 1
						local dir = eixo.Unit
						local lado = Vector3.new(dir.Z, 0, -dir.X) * (v.largura / 2)
						local centro = (tras + frente) / 2
						local base = centro - dir * meio
						local topoMin, topoMax = math.huge, -math.huge
						local motivo: string? = nil
						local onde = centro
						for _, u in { 0, 0.5, 1 } do
							for _, w in { -1, 1 } do
								local q = base + dir * (v.comprimento * u) + lado * w
								local y = tras.Y + (frente.Y - tras.Y) * u
								local r = workspace:Raycast(Vector3.new(q.X, y + 6, q.Z), Vector3.new(0, -14, 0), raio)
								if not r then
									-- bem na emenda de duas peças o raio passa direto: tenta ao lado
									r = workspace:Raycast(
										Vector3.new(q.X + 0.07, y + 6, q.Z + 0.05),
										Vector3.new(0, -14, 0),
										raio
									)
								end
								if not r then
									motivo, onde = "fora da via", q
								elseif r.Instance.Name == "Calcada" then
									motivo = motivo or "sobe na calçada"
									onde = q
								elseif not PISTA[r.Instance.Name] then
									motivo = motivo or ("bate em " .. r.Instance.Name)
									onde = q
								else
									topoMin, topoMax = math.min(topoMin, r.Position.Y), math.max(topoMax, r.Position.Y)
								end
							end
						end
						if not motivo and topoMax - topoMin > Direcao.DEGRAU + math.abs(frente.Y - tras.Y) then
							motivo = "degrau"
						end
						if not motivo then
							local y = (topoMin + topoMax) / 2
							local caixa = CFrame.lookAt(
								Vector3.new(centro.X, y + 4.5, centro.Z),
								Vector3.new(centro.X, y + 4.5, centro.Z) + dir
							)
							local partes =
								workspace:GetPartBoundsInBox(caixa, Vector3.new(v.largura, 6, v.comprimento), sobre)
							for _, p in partes do
								if not PISTA[p.Name] and p.Name ~= "Calcada" then
									motivo = "bate em " .. p.Name
									onde = p.Position
									break
								end
							end
						end
						if motivo then
							falhar(via.nome, v, off, s, motivo, onde)
						end
					end
					s += Direcao.PASSO
				end
			end
		end
	end
	return rel
end

function Direcao.resumo(rel: Relatorio): string
	local linhas = { string.format("Teste de direção: %d posições, %d falhas", rel.amostras, #rel.falhas) }
	for motivo, n in rel.porMotivo do
		table.insert(linhas, string.format("  %s: %d", motivo, n))
	end
	local porVia: { [string]: { n: number, ex: Falha } } = {}
	for _, f in rel.falhas do
		local chave = f.via .. " | " .. f.veiculo .. " | " .. f.motivo
		local e = porVia[chave]
		if e then
			e.n += 1
		else
			porVia[chave] = { n = 1, ex = f }
		end
	end
	for chave, e in porVia do
		table.insert(
			linhas,
			string.format(
				"  %s: %d (ex.: faixa %+d, s %.0f, em %.0f, %.0f, %.0f)",
				chave,
				e.n,
				e.ex.faixa,
				e.ex.s,
				e.ex.onde.X,
				e.ex.onde.Y,
				e.ex.onde.Z
			)
		)
	end
	return table.concat(linhas, "\n")
end

return Direcao
