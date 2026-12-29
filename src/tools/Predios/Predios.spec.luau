--!strict
-- Testes dos prédios (VOX-29): cabem no lote, saem sempre iguais e dá para entrar.

local Academia = require(script.Parent.Academia)
local Agencia = require(script.Parent.Agencia)
local AgenciaCenas = require(script.Parent.AgenciaCenas)
local AgenciaProfissoes = require(script.Parent.AgenciaProfissoes)
local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local AreaVerde = require(script.Parent.AreaVerde)
local Carros = require(script.Parent.CarrosPecas)
local CasaDoReality = require(script.Parent.CasaDoReality)
local Casas = require(script.Parent.Casas)
local CentralDeTaxi = require(script.Parent.CentralDeTaxi)
local Chales = require(script.Parent.Chales)
local Concessionaria = require(script.Parent.Concessionaria)
local Delegacia = require(script.Parent.Delegacia)
local Elevador = require(script.Parent.Elevador)
local Empresas = require(script.Parent.Empresas)
local EstacaoCentro = require(script.Parent.EstacaoCentro)
local EstacaoGare = require(script.Parent.EstacaoGare)
local EstacaoLeste = require(script.Parent.EstacaoLeste)
local EstacaoLesteNatureza = require(script.Parent.EstacaoLesteNatureza)
local EstacaoNatureza = require(script.Parent.EstacaoNatureza)
local EstudioMaletas = require(script.Parent.EstudioMaletas)
local EstudioMilhao = require(script.Parent.EstudioMilhao)
local Estudios = require(script.Parent.Estudios)
local EstudiosTerreno = require(script.Parent.EstudiosTerreno)
local Fachada = require(script.Parent.Fachada)
local Faculdade = require(script.Parent.Faculdade)
local Forum = require(script.Parent.Forum)
local Galeria = require(script.Parent.Galeria)
local Hospital = require(script.Parent.Hospital)
local Hotel = require(script.Parent.Hotel)
local Igreja = require(script.Parent.Igreja)
local Imobiliaria = require(script.Parent.Imobiliaria)
local ImobiliariaMaquetes = require(script.Parent.ImobiliariaMaquetes)
local Jornal = require(script.Parent.Jornal)
local Kit = require(script.Parent.Kit)
local Lanchonete = require(script.Parent.Lanchonete)
local LargoDoTeatro = require(script.Parent.LargoDoTeatro)
local Lista = require(script.Parent.Parent.Lotes.Lista)
local LojaDeArmas = require(script.Parent.LojaDeArmas)
local LojaDeMoveis = require(script.Parent.LojaDeMoveis)
local Loteamento = require(script.Parent.Loteamento)
local Lotes = require(script.Parent.Parent.Lotes)
local Machines = require(game:GetService("ReplicatedStorage").Modules.Gym.Machines)
local MansaoCasa = require(script.Parent.MansaoCasa)
local Mansoes = require(script.Parent.Mansoes)
local MataDaEncosta = require(script.Parent.MataDaEncosta)
local MataTerreno = require(script.Parent.MataTerreno)
local Mercado = require(script.Parent.Mercado)
local Oficina = require(script.Parent.Oficina)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local ParqueDasMansoes = require(script.Parent.ParqueDasMansoes)
local PasseioDaAvenida = require(script.Parent.PasseioDaAvenida)
local Plenarios = require(script.Parent.PrefeituraPlenarios)
local Pontos = require(script.Parent.Pontos)
local Posto = require(script.Parent.Posto)
local Praca = require(script.Parent.PrefeituraPraca)
local PracaCentral = require(script.Parent.Praca)
local Predios = require(script.Parent)
local Prefeitura = require(script.Parent.Prefeitura)
local QuadraDoForum = require(script.Parent.QuadraDoForum)
local RuaDoRetorno = require(script.Parent.Parent.Lotes.RuaDoRetorno)
local Ruas = require(script.Parent.Parent.Ruas)
local Teatro = require(script.Parent.Teatro)
local TeatroMedidas = require(script.Parent.TeatroMedidas)
local Terreno = require(script.Parent.PracaTerreno)
local Terrenos = require(script.Parent.Terrenos)
local VerdeDoViaduto = require(script.Parent.VerdeDoViaduto)

local function lote(id: string, tipo: string, x: number, largura: number, fundo: number): Lotes.Lote
	return {
		id = id,
		nome = id,
		tipo = tipo,
		distrito = "Teste",
		historia = "VOX-29",
		area = false,
		agua = false,
		cf = CFrame.new(x, 10, 0),
		largura = largura,
		fundo = fundo,
	} :: any
end

-- Maior distância, em x e z, de qualquer canto de peça ao meio do prédio.
local function alcance(modelo: Model, cf: CFrame): (number, number, number)
	local mx, frente, tras = 0, 0, 0
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Calcamento" then
			for _, a in { -0.5, 0.5 } do
				for _, b in { -0.5, 0.5 } do
					for _, c in { -0.5, 0.5 } do
						-- a cunha não tem o canto de cima da frente
						if p:IsA("WedgePart") and b > 0 and c < 0 then
							continue
						end
						local v = cf:PointToObjectSpace(p.CFrame * (p.Size * Vector3.new(a, b, c)))
						mx = math.max(mx, math.abs(v.X))
						frente = math.max(frente, -v.Z)
						tras = math.max(tras, v.Z)
					end
				end
			end
		end
	end
	return mx, frente, tras
end

-- Alguma peça que colide encosta na caixa (centro e tamanho em coordenadas da obra)?
local function bloqueio(modelo: Model, cf: CFrame, centro: Vector3, tamanho: Vector3): string?
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and not Kit.ehDePorta(p) then
			if (p.Position - cf * centro).Magnitude > (p.Size.Magnitude + tamanho.Magnitude) / 2 then
				continue
			end
			local cunha = p:IsA("WedgePart")
			for i = 0, 4 do
				for j = 0, 4 do
					for k = 0, 4 do
						local d = Vector3.new(i / 4 - 0.5, j / 4 - 0.5, k / 4 - 0.5) * tamanho
						local rel = p.CFrame:PointToObjectSpace(cf * (centro + d))
						local meia = p.Size / 2
						if math.abs(rel.X) < meia.X and math.abs(rel.Y) < meia.Y and math.abs(rel.Z) < meia.Z then
							-- numa cunha só conta o que está embaixo da rampa
							if cunha and rel.Y / meia.Y > rel.Z / meia.Z then
								continue
							end
							return p.Name
						end
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local expect = t.expect

	t.test("fachada: cabe no lote e o toldo não passa da calçada", function()
		for semente = 1, 25 do
			local w, d = 24 + (semente * 7) % 60, 30 + (semente * 13) % 110
			local modelo = Instance.new("Model")
			local cf = CFrame.new(50, 5, 30) * CFrame.Angles(0, semente, 0)
			Fachada.construir(
				modelo,
				cf,
				{ largura = w, fundo = d, semente = semente, esquerda = true, direita = true }
			)
			local mx, frente, tras = alcance(modelo, cf)
			modelo:Destroy()
			expect.truthy(mx <= w / 2 + 1.5)
			expect.truthy(frente <= d / 2 + 5)
			expect.truthy(tras <= d / 2 + 0.5)
		end
	end)

	t.test("fachada: o mesmo lote sai sempre igual, e lotes diferentes variam", function()
		local alvo = lote("fachada-1", "fachada", 0, 44, 60)
		local a = Predios.montar(alvo, { alvo }, 10) :: Model
		local b = Predios.montar(alvo, { alvo }, 10) :: Model
		local pa, pb = a:GetDescendants(), b:GetDescendants()
		expect.equal(#pa, #pb)
		for i, p in pa do
			local q = pb[i]
			if p:IsA("BasePart") and q:IsA("BasePart") then
				expect.equal(p.Color, q.Color)
				expect.equal(p.Size, q.Size)
			end
		end
		local andares: { [any]: boolean } = {}
		local n = 0
		for i = 1, 20 do
			local outro = lote(`fachada-{i}`, "fachada", 0, 44, 60)
			local m = Predios.montar(outro, { outro }, 10) :: Model
			local k = m:GetAttribute("Andares")
			if not andares[k] then
				andares[k] = true
				n += 1
			end
			m:Destroy()
		end
		expect.truthy(n >= 3)
		a:Destroy()
		b:Destroy()
	end)

	t.test("pontos: ids únicos, iguais a cada construção e o que o centro precisa", function()
		local vistos = {}
		for id in Pontos.EXIGIDOS do
			local l = lote(id, "servico", 0, 60, 60)
			local a = Predios.montar(l, { l }, 10) :: Model
			for _, problema in Pontos.conferir(a, id, vistos) do
				error(problema)
			end
			if id == "banco" then
				local b = Predios.montar(l, { l }, 10) :: Model
				local antes = {}
				for _, p in Pontos.doModelo(a).caixa do
					antes[p:GetAttribute("id") :: string] = p.Position
				end
				for _, p in Pontos.doModelo(b).caixa do
					expect.near((antes[p:GetAttribute("id") :: string] - p.Position).Magnitude, 0, 0.01)
				end
				expect.truthy(vistos["banco-cofre-1"])
				b:Destroy()
			end
			a:Destroy()
			task.wait()
		end
		expect.truthy(vistos["hotel-porta_do_quarto-301"]) -- o número do quarto vai no id
	end)

	t.test("recortar: vão fora da faixa não muda nada", function()
		local r = Kit.recortar(0, 10, 0, 5, { { 2, 4, 7, 9 }, { 6, 8, -3, -1 } })
		local area = 0
		for _, q in r do
			expect.truthy(q[3] >= 0 and q[4] <= 5)
			area += (q[2] - q[1]) * (q[4] - q[3])
		end
		expect.near(area, 50, 0.01)
	end)

	t.test("lado com vizinho encostado não ganha janelas; lado livre ganha", function()
		local meio = lote("a", "fachada", 0, 40, 60)
		local vizinho = lote("b", "fachada", 40, 40, 60)
		expect.falsy(Predios.livre(meio, { meio, vizinho }, 1, 0))
		expect.truthy(Predios.livre(meio, { meio, vizinho }, -1, 0))
		expect.truthy(Predios.livre(meio, { meio, vizinho }, 0, 1))
	end)

	local function contar(modelo: Model): { [string]: number }
		local pontos: { [string]: number } = {}
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if tipo then
				pontos[tipo] = (pontos[tipo] or 0) + 1
			end
		end
		return pontos
	end

	-- Caixa do tamanho de um personagem, com folga, em cada lugar por onde é preciso passar.
	local function livreEm(modelo: Model, cf: CFrame, lugares: { [string]: Vector3 })
		for nome, onde in lugares do
			local quem = bloqueio(modelo, cf, onde, Vector3.new(2.4, 5.2, 2.4))
			if quem then
				error(`{nome}: bloqueado por {quem}`)
			end
		end
	end

	t.test("recortar: parede com vãos cobre só o que sobra", function()
		local area = 0
		local vaos = { { 2, 4, 0, 5 }, { 6, 8, 3, 6 } }
		for _, r in Kit.recortar(0, 10, 0, 8, vaos) do
			area += (r[2] - r[1]) * (r[4] - r[3])
			for _, v in vaos do
				local dentro = r[1] < v[2] - 0.01 and r[2] > v[1] + 0.01 and r[3] < v[4] - 0.01 and r[4] > v[3] + 0.01
				expect.falsy(dentro)
			end
		end
		expect.truthy(math.abs(area - (80 - 10 - 6)) < 0.01)
	end)

	t.test("banco: dá para chegar aos caixas, atrás deles, ao 2º andar e ao cofre no subsolo", function()
		local alvo = lote("banco", "servico", 0, 131, 112)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local t1, t2, sub = 4.2 + 3, 19.2 + 3, -15 + 3
		livreEm(modelo, alvo.cf, {
			caminho = Vector3.new(0, 3, -45),
			entrada = Vector3.new(0, t1, -11.5),
			caixas = Vector3.new(0, t1, 19),
			atm1 = Vector3.new(-47.4, t1, -7.6),
			atm2 = Vector3.new(-47.4, t1, -2.4),
			funcionariosE = Vector3.new(-26, t1, 22.5),
			funcionariosD = Vector3.new(26, t1, 22.5),
			atrasDosCaixas = Vector3.new(0, t1, 29),
			hallDosFundos = Vector3.new(-42, t1, 22.5),
			portaDosFundos = Vector3.new(-42, t1, 47.5),
			hallParaCaixas = Vector3.new(-30.5, t1, 29),
			copa = Vector3.new(30.5, t1, 29),
			tesouraria = Vector3.new(-17, t1, 38.4),
			portaDoCofre = Vector3.new(26.6, t1, 38.4),
			topoDaEscada = Vector3.new(48, t2, 24.5),
			galeria = Vector3.new(-19.4, t2, 5),
			gerencia = Vector3.new(-22.5, t2, 5),
			reunioes = Vector3.new(-22.5, t2, 24.8),
			contabilidade = Vector3.new(-22.5, t2, 37),
			investimentos = Vector3.new(22.5, t2, 5),
			credito = Vector3.new(-4, t2, 28.2),
			passagemDoCredito = Vector3.new(-6, t2, 34),
			diretoria = Vector3.new(29, t2, 28.2),
			corredorDoSubsolo = Vector3.new(-14, sub, 43),
			grade = Vector3.new(-22.75, sub, 38.4),
			seguranca = Vector3.new(0, sub, 30),
			portaRedonda = Vector3.new(7, sub, 21.5),
			cofre = Vector3.new(7, sub, 5),
			particulares = Vector3.new(-22.75, sub, 21.5),
		})
		local pontos = contar(modelo)
		expect.equal(pontos.caixa, 5)
		expect.equal(pontos.atm, 2)
		expect.equal(pontos.informacoes, 1)
		expect.equal(pontos.gerencia, 1)
		expect.equal(pontos.investimentos, 1)
		expect.equal(pontos.cofre, 1)
		-- o cofre fica mesmo debaixo da terra
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "cofre" and p:IsA("BasePart") then
				expect.truthy(p.Position.Y < alvo.cf.Position.Y - 8)
			end
		end
		modelo:Destroy()
	end)

	t.test("estacionamento: 13 vagas livres, com entrada", function()
		local alvo = lote("banco-estacionamento", "estacionamento", 0, 80, 54)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		expect.equal(contar(modelo).vaga, 13)
		local cf = alvo.cf
		expect.equal(bloqueio(modelo, cf, Vector3.new(0, 4, -28), Vector3.new(14, 6, 6)), nil)
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "vaga" and p:IsA("BasePart") then
				local rel = cf:PointToObjectSpace(p.Position)
				expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4, rel.Z), Vector3.new(8, 6, 14)), nil)
			end
		end
		modelo:Destroy()
	end)

	t.test("Lavanderia e Gráfica: salão, estoque e escritório são entráveis", function()
		local alvo = lote("empresa-3", "empresa", 0, 45, 45)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		livreEm(modelo, alvo.cf, {
			porta = Vector3.new(0, 3.3, -22),
			loja = Vector3.new(0, 3.3, -8),
			estoque = Vector3.new(-3, 3.3, 8.5),
			carga = Vector3.new(-17.5, 3.3, 22),
			pertoDaEscada = Vector3.new(-11.9, 3.3, 18.5),
			escritorio = Vector3.new(17.5, 16.4, 18.5),
		})
		modelo:Destroy()
	end)

	t.test("empresas: 9 ramos diferentes, com vagas, portão livre para o caminhão e letreiro com nome", function()
		-- o jogador vai usar estes de verdade em outros lugares: não podem ser empresa
		local proibidos = { "PADARIA", "ROUPA", "PET", "FLORICULTURA", "LAVA-", "MECÂNICA", "OFICINA" }
		local nomes: { [string]: boolean } = {}
		local n = 0
		for i = 1, 9 do
			local id = "empresa-" .. i
			local ficha = Empresas.FICHAS[id]
			local w, d = 45, 45
			if ficha then
				w, d = ficha.largura, ficha.fundo
				for _, l in Lista.LOTES :: { any } do
					if l.id == id then
						expect.equal(l.frente, w)
						expect.equal(l.fundo, d)
					end
				end
			end
			local alvo = lote(id, "empresa", 0, w, d)
			local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
			local placa = modelo:FindFirstChild("LetreiroDaEmpresa", true) :: BasePart
			local texto = (placa:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel).Text
			expect.falsy(nomes[texto])
			nomes[texto] = true
			n += 1
			for _, p in proibidos do
				expect.falsy(string.find(texto, p, 1, true))
			end
			expect.truthy(modelo:FindFirstChild("AVenda", true))
			if ficha then
				expect.truthy(ficha.x <= w / 2 and ficha.z1 <= d)
				local base = alvo.cf * CFrame.new(0, 0, -d / 2)
				for _, q in ficha.carga do
					-- um caminhão (8 x 10) da rua até a área de entrega
					local x = ficha.s * (q[1] + q[2]) / 2
					expect.equal(
						bloqueio(modelo, base, Vector3.new(x, 5.8, ficha.z0 / 2 + 5), Vector3.new(8, 10, ficha.z0 + 8)),
						nil
					)
				end
				for _, v in ficha.vagas do
					expect.equal(
						bloqueio(modelo, base, Vector3.new(ficha.s * v, 3.4, 8.6), Vector3.new(7.4, 5, 15)),
						nil
					)
				end
			end
			modelo:Destroy()
			task.wait()
		end
		expect.equal(n, 9)
	end)

	t.test("Fusion: 6 modelos no salão alto, com espaço em volta de cada um, e a rampa de entrega livre", function()
		local alvo = lote("concessionaria", "servico", 0, 180, 72)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local base = alvo.cf * CFrame.new(Concessionaria.MEIO, 0, -36)
		local vistos: { [string]: boolean } = {}
		local carros = 0
		for _, c in modelo:GetDescendants() do
			local id = c:GetAttribute("modelo")
			if c.Name == "Carro" and type(id) == "string" then
				carros += 1
				expect.falsy(vistos[id])
				vistos[id] = true
				expect.truthy(Carros.FICHAS[id])
				for _, p in c:GetDescendants() do
					if p:IsA("BasePart") then
						local v = base:PointToObjectSpace(p.Position)
						expect.truthy(math.abs(v.X) < Concessionaria.X - 1)
						expect.truthy(v.Z > Concessionaria.Z0 + 1 and v.Z < Concessionaria.MURO)
						-- luxo de um lado, popular do outro
						expect.equal(v.X > 0, Carros.FICHAS[id].classe == "luxo")
					end
				end
			end
		end
		expect.equal(carros, 6)
		local luxo = 0
		for _, d in modelo:GetDescendants() do
			if d:GetAttribute("classe") == "luxo" then
				luxo += 1
			end
		end
		expect.equal(luxo, 2)
		-- pedido do dono: poucos degraus e a altura de 2 a 3 andares
		expect.truthy(Concessionaria.PISO <= 3)
		expect.truthy(Concessionaria.ALTO - Concessionaria.PISO >= 28)
		local alvos = Concessionaria.alvos()
		for nome, v in alvos do
			alvos[nome] = v + Vector3.yAxis * 2.7
		end
		alvos.porta = Vector3.new(0, Concessionaria.PISO + 2.8, Concessionaria.Z0 + 0.4)
		livreEm(modelo, base, alvos)
		-- o carro comprado sai do cubo até a rua
		local y = Concessionaria.PISO
		expect.equal(bloqueio(modelo, base, Vector3.new(-86, y + 3.4, 50), Vector3.new(8, 5, 26)), nil)
		expect.equal(bloqueio(modelo, base, Vector3.new(-86, 3.4, 8), Vector3.new(9, 5, 30)), nil)
		modelo:Destroy()
	end)

	t.test("oficina: portões, elevadores, cabine e guincho com passagem, e um ponto para cada etapa", function()
		local alvo = lote("oficina", "servico", 0, Oficina.LARGURA, Oficina.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local base = alvo.cf * CFrame.new(0, 0, -Oficina.FUNDO / 2)
		local pontos = contar(modelo)
		expect.equal(pontos.elevador, 4)
		for _, tipo in { "pintura", "guincho", "tunagem", "pneus", "bancada" } do
			expect.equal(pontos[tipo], 1)
		end
		local alvos = Oficina.alvos()
		for nome, v in alvos do
			alvos[nome] = v + Vector3.yAxis * 2.7
		end
		alvos.porta = Vector3.new(-63, 2.8, Oficina.Z0 + 0.5)
		livreEm(modelo, base, alvos)
		-- pedido do dono: a altura de dois andares e os elevadores longe da entrada
		expect.truthy(Oficina.ALTO >= 24)
		expect.truthy(Oficina.BOXES[1] - Oficina.Z0 > 30)
		-- o corredor deixa passar um caminhão, da rua até o fundo
		expect.equal(bloqueio(modelo, base, Vector3.new(1, 5.4, 56), Vector3.new(12, 9, 118)), nil)
		-- do corredor até cada elevador e até dentro da cabine
		for _, z in Oficina.BOXES do
			expect.equal(bloqueio(modelo, base, Vector3.new(-13, 4.4, z), Vector3.new(10, 7, 7.4)), nil)
		end
		expect.equal(bloqueio(modelo, base, Vector3.new(-28, 4.9, Oficina.BOXES[3]), Vector3.new(24, 7, 7.2)), nil)
		expect.equal(bloqueio(modelo, base, Vector3.new(17, 4.4, 77), Vector3.new(14, 7, 8)), nil)
		-- entrada dos pneus e a saída do guincho
		expect.equal(bloqueio(modelo, base, Vector3.new(-31, 4.4, 24), Vector3.new(8, 7, 26)), nil)
		expect.equal(bloqueio(modelo, base, Vector3.new(30, 5, -4), Vector3.new(8.4, 8, 10)), nil)
		modelo:Destroy()
		-- o dono pediu a oficina longe da concessionária
		local distrito: { [string]: string } = {}
		for _, l in Lista.LOTES :: { any } do
			distrito[l.id] = l.distrito
		end
		expect.equal(distrito.oficina, "Industrial")
		expect.falsy(distrito.concessionaria == distrito.oficina)
	end)

	t.test("loja de móveis: 25 ambientes que não se encostam, caixas, retirada e a faixa dos carros livre", function()
		local L = LojaDeMoveis
		local alvo = lote("loja-de-moveis", "servico", 0, L.LARGURA, L.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local base = alvo.cf * CFrame.new(L.MEIO, 0, -L.FUNDO / 2)
		local pontos = contar(modelo)
		expect.equal(pontos.exposicao_de_moveis, 25)
		expect.equal(pontos.caixa_da_loja_de_moveis, #L.CAIXAS)
		expect.equal(pontos.vaga, #L.VAGAS)
		for i, a in L.AMBIENTES do
			expect.truthy(a.x[1] >= -L.X and a.x[2] <= L.X and a.z[1] >= L.Z0 and a.z[2] <= L.Z1)
			for j = i + 1, #L.AMBIENTES do
				local b = L.AMBIENTES[j]
				local cruza = a.andar == b.andar
					and a.x[1] < b.x[2] - 0.01
					and b.x[1] < a.x[2] - 0.01
					and a.z[1] < b.z[2] - 0.01
					and b.z[1] < a.z[2] - 0.01
				expect.falsy(cruza)
			end
		end
		local alvos = L.alvos()
		for nome, v in alvos do
			alvos[nome] = v + Vector3.yAxis * 2.7
		end
		livreEm(modelo, base, alvos)
		-- a faixa dos carros, da rua até a última vaga
		expect.equal(bloqueio(modelo, base, Vector3.new(71, 3.4, 38), Vector3.new(8, 5, 74)), nil)
		modelo:Destroy()
	end)

	t.test("imobiliária: maquetes da cidade e de 8 casas, os 15 terrenos no mapa e espaço em volta", function()
		local I = Imobiliaria
		local alvo = lote("imobiliaria", "servico", 0, I.LARGURA, I.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local base = alvo.cf * CFrame.new(0, 0, -I.FUNDO / 2)
		local pontos = contar(modelo)
		expect.equal(pontos.maquete_da_cidade, 1)
		expect.equal(pontos.maquete_de_casa, #I.MESAS)
		expect.equal(#I.MESAS, #ImobiliariaMaquetes.CASAS)
		local terrenos: { [any]: boolean } = {}
		local n = 0
		for _, p in modelo:GetDescendants() do
			local id = p:GetAttribute("terreno")
			if p.Name == "TerrenoNoMapa" and id ~= nil then
				expect.falsy(terrenos[id])
				terrenos[id] = true
				n += 1
			end
		end
		expect.equal(n, 15)
		local alvos = I.alvos()
		for nome, v in alvos do
			alvos[nome] = v + Vector3.yAxis * 2.7
		end
		alvos.porta = Vector3.new(0, I.PISO + 2.8, I.Z0 + 0.5)
		livreEm(modelo, base, alvos)
		modelo:Destroy()
	end)

	t.test("agência: todas as profissões têm cena, painel e lugar para parar na frente", function()
		local alvo = lote("agencia", "servico", 0, 164, 160)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local y = Agencia.PISO + 3
		livreEm(modelo, alvo.cf, {
			calcada = Vector3.new(0, 3, -76),
			jardim = Vector3.new(0, 3, -62),
			entrada = Vector3.new(0, y, -39.5),
			recepcao = Vector3.new(-19, y, -32.4),
			ladoDoPalco = Vector3.new(16, y, -7),
			saidaDosFundos = Vector3.new(-48, y, 27.5),
			foodTruck = Vector3.new(-66.6, 3, -57.8),
			patio = Vector3.new(-36, 3, 50),
			bosque = Vector3.new(11.5, 3.6, 78),
		})
		local vagas: { [string]: Vector3 } = {}
		local paineis: { [string]: number } = {}
		for _, d in modelo:GetDescendants() do
			local id = d:GetAttribute("profissao")
			if type(id) == "string" and d:IsA("BasePart") then
				if d:GetAttribute("tipo") == "vagas" then
					vagas[id] = alvo.cf:PointToObjectSpace(d.Position) * Vector3.new(1, 0, 1) + Vector3.new(0, y, 0)
				else
					paineis[id] = (paineis[id] or 0) + 1
				end
			end
		end
		livreEm(modelo, alvo.cf, vagas)
		for _, p in AgenciaProfissoes.LISTA do
			expect.truthy(AgenciaCenas.LISTA[p.id])
			expect.truthy(vagas[p.id])
			expect.equal(paineis[p.id], if p.grupo == "vip" then 2 else 1)
			expect.truthy(modelo:FindFirstChild("Cena", true))
		end
		local pontos = contar(modelo)
		expect.equal(pontos.treino, 4)
		expect.equal(pontos.food_truck, 3)
		modelo:Destroy()
	end)

	t.test("agência: abre espaço sozinha quando entram profissões novas", function()
		local antes = #AgenciaProfissoes.LISTA
		for i = 1, 5 do
			table.insert(AgenciaProfissoes.LISTA, {
				id = `nova{i}`,
				nome = "Nova",
				grupo = if i <= 3 then "honestas" else "criminosas",
				level = i * 5,
				salario = "$ 0",
				descricao = "Teste",
			})
		end
		local alvo = lote("agencia", "servico", 0, 164, 160)
		local ok, erro = pcall(function()
			local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
			local vagas: { [string]: Vector3 } = {}
			for _, d in modelo:GetDescendants() do
				if d:IsA("BasePart") and d:GetAttribute("tipo") == "vagas" then
					local onde = alvo.cf:PointToObjectSpace(d.Position)
					vagas[d:GetAttribute("profissao") :: string] = Vector3.new(onde.X, Agencia.PISO + 3, onde.Z)
				end
			end
			for i = 1, 5 do
				expect.truthy(vagas[`nova{i}`])
			end
			livreEm(modelo, alvo.cf, vagas)
			modelo:Destroy()
		end)
		for i = #AgenciaProfissoes.LISTA, antes + 1, -1 do
			table.remove(AgenciaProfissoes.LISTA, i)
		end
		if not ok then
			error(erro)
		end
	end)

	t.test("agência: cada seção em ordem de level, sem perder nenhuma profissão", function()
		local total = 0
		for grupo in AgenciaProfissoes.GRUPOS do
			local antes = -1
			for _, p in AgenciaProfissoes.doGrupo(grupo) do
				expect.truthy(p.level >= antes)
				antes = p.level
				total += 1
			end
		end
		expect.equal(total, #AgenciaProfissoes.LISTA)
		-- reparte pelas paredes sem passar do que cabe em cada uma
		for n = 0, Agencia.lugares(49) + Agencia.lugares(85) do
			local partes = Agencia.repartir(n, { 49, 85 })
			expect.equal(partes[1] + partes[2], n)
			expect.truthy(partes[1] <= Agencia.lugares(49) and partes[2] <= Agencia.lugares(85))
		end
		-- sem lugar, avisa em vez de sumir com a profissão
		expect.falsy((pcall(Agencia.repartir, 17, { 49, 85 })))
	end)

	t.test("prefeitura: dá para chegar a tudo, do Congresso no subsolo ao gabinete no topo", function()
		local alvo = lote("prefeitura", "servico", 0, 230, 168)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		local n = Prefeitura.NIVEIS
		local terreo, nobre, topo = n.terreo + 3, n.nobre + 3, n.topo + 3
		local lugares: { [string]: Vector3 } = {
			caminho = Vector3.new(0, 3, -60),
			entrada = Vector3.new(0, terreo, -14),
			portaDosFundos = Vector3.new(0, terreo, 44),
			corredorSalao = Vector3.new(0, nobre, 27),
			frenteDoSalao = Vector3.new(0, nobre, -9),
			patamar = Vector3.new(0, -9.8 + 3, 28),
			salaoNegro = Vector3.new(0, n.subsolo + 3, -12),
			antessala = Vector3.new(0, topo, 31),
			mesaDoPresidente = Vector3.new(3.6, topo, 3.6),
			gabinete = Vector3.new(0, topo, 11.8),
			sacada = Vector3.new(10, topo, 1),
		}
		for _, s in { -1, 1 } do
			local lado = if s > 0 then "leste" else "oeste"
			lugares[`ala_{lado}`] = Vector3.new(s * 27, terreo, -3)
			lugares[`lateral_{lado}`] = Vector3.new(s * 56, terreo, 16)
			lugares[`corredor_{lado}`] = Vector3.new(s * 27, terreo, 16)
			lugares[`salaDosFundos_{lado}`] = Vector3.new(s * 41, terreo, 20)
			lugares[`descida_{lado}`] = Vector3.new(s * 11.5, terreo, -1.5)
			lugares[`salaNobre_{lado}`] = Vector3.new(s * 27, nobre, -0.4)
			lugares[`terraco_{lado}`] = Vector3.new(s * 25.5, n.cobertura + 3, 25)
			lugares[`ponteDeTras_{lado}`] = Vector3.new(s * 8.5, n.a2 + 3, 24.5)
			lugares[`ponteDaFrente_{lado}`] = Vector3.new(s * 8.5, n.a3 + 3, 10)
			lugares[`sala1_{lado}`] = Vector3.new(s * 13, n.cobertura + 3, 20)
			lugares[`sala2_{lado}`] = Vector3.new(s * 13, n.a2 + 3, 20)
			lugares[`chegadaNoTopo_{lado}`] = Vector3.new(s * 21.2, topo, 27)
			lugares[`portaDoGabinete_{lado}`] = Vector3.new(s * 9.3, topo, 23.8)
			for nivel, y in n do
				lugares[`elevador_{nivel}_{lado}`] = Vector3.new(s * 21.2, y + 3, 14)
			end
			-- plenário: entra por cima, desce até a frente da Mesa e sobe até o presidente
			lugares[`plenario_{lado}`] = Plenarios.lugar(s, 0, 3, 0)
			lugares[`fundoDoPlenario_{lado}`] = Plenarios.lugar(s, 0, 3, 6)
			lugares[`frenteDaMesa_{lado}`] = Plenarios.lugar(s, 0, -9, 57.5)
			lugares[`aoLadoDoPresidente_{lado}`] = Plenarios.lugar(s, 3.6, -3, 79)
			lugares[`mezanino_{lado}`] = Plenarios.lugar(s, 0, 14, 10)
		end
		livreEm(modelo, cf, lugares)

		local pontos = contar(modelo)
		for _, tipo in { "mural_leis", "painel_tesouro", "heliponto", "gabinete_presidencial", "sancao" } do
			expect.equal(pontos[tipo], 1)
		end
		for _, casa in { "camara", "senado" } do
			expect.equal(pontos[`plenario_{casa}`], 1)
			expect.equal(pontos[`mesa_{casa}`], 1)
			expect.equal(pontos[`tribuna_{casa}`], 2)
			expect.truthy(pontos[`imprensa_{casa}`] >= 1)
			expect.truthy(pontos[`galeria_{casa}`] >= 1)
		end
		expect.equal(pontos.urna, 5)
		expect.equal(pontos.atendimento, 4)
		expect.equal(pontos.vaga, 16)
		-- em cima do heliponto não há nada; as vagas estão livres
		local h = Praca.HELIPONTO
		expect.equal(bloqueio(modelo, cf, h + Vector3.new(0, 20, 0), Vector3.new(30, 38, 30)), nil)
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "vaga" and p:IsA("BasePart") then
				local rel = cf:PointToObjectSpace(p.Position)
				expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4, rel.Z), Vector3.new(8, 6, 14)), nil)
			end
		end
		modelo:Destroy()
	end)

	t.test("plenários: filas em degraus, presidente no alto e nenhuma cadeira dentro da Mesa", function()
		local alvo = lote("prefeitura", "servico", 0, 230, 168)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		for _, nome in { "CamaraDosDeputados", "Senado" } do
			local casa = modelo:FindFirstChild(nome, true) :: Instance
			local mesas, cadeiras = {}, {}
			for _, p in casa:GetDescendants() do
				if p:IsA("BasePart") then
					if p.Name == "MesaDiretora" or p.Name == "MesaDoPresidente" then
						table.insert(mesas, p)
					elseif p.Name == "Poltrona" or p.Name == "Trono" then
						table.insert(cadeiras, p)
					end
				end
			end
			expect.truthy(#mesas >= 6 and #cadeiras >= 50)
			local menor, maior = math.huge, -math.huge
			for _, c in cadeiras do
				-- (as poltronas do mezanino não contam)
				if c.Name == "Poltrona" and c.Position.Y < alvo.cf.Position.Y + Plenarios.MEZANINO then
					menor, maior = math.min(menor, c.Position.Y), math.max(maior, c.Position.Y)
				end
				for _, m in mesas do
					for i = -2, 2 do
						for j = -2, 2 do
							for k = -2, 2 do
								local canto = c.CFrame * (c.Size * Vector3.new(i, j, k) / 4.05)
								local rel = m.CFrame:PointToObjectSpace(canto)
								local h = m.Size / 2
								if math.abs(rel.X) < h.X and math.abs(rel.Y) < h.Y and math.abs(rel.Z) < h.Z then
									error(`{nome}: {c.Name} dentro de {m.Name}`)
								end
							end
						end
					end
				end
			end
			-- a última fila fica pelo menos 8 studs acima da primeira
			expect.truthy(maior - menor >= 8)
		end
		modelo:Destroy()
	end)

	t.test("elevadores: um por torre, com os mesmos sete andares do prédio", function()
		local alvo = lote("prefeitura", "servico", 0, 230, 168)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local total = 0
		for _, m in modelo:GetDescendants() do
			if m:IsA("Model") and m:HasTag(Elevador.ETIQUETA) then
				total += 1
				local alturas: { [number]: boolean } = {}
				local andares = 0
				for _, andar in m:GetChildren() do
					local centro = andar:GetAttribute("Centro")
					if typeof(centro) == "CFrame" then
						andares += 1
						alturas[math.round(alvo.cf:PointToObjectSpace(centro.Position).Y * 10)] = true
					end
				end
				expect.equal(andares, 7)
				for _, y in Prefeitura.NIVEIS do
					expect.truthy(alturas[math.round(y * 10)])
				end
			end
		end
		expect.equal(total, 2)
		modelo:Destroy()
	end)

	t.test("hospital: dá para chegar a todas as salas, às macas e ao heliponto", function()
		local alvo = lote("hospital", "servico", 0, 194, 135)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		local n = Hospital.NIVEIS
		local t1, t2, t3, topo = n.terreo + 3, n.a2 + 3, n.a3 + 3, n.cobertura + 3
		local lugares = {
			caminho = Vector3.new(0, 3, -60),
			embarque = Vector3.new(0, 3.2, -37),
			entrada = Vector3.new(0, t1, -21.5),
			recepcao = Vector3.new(0, t1, -0.6),
			atrasDoBalcao = Vector3.new(0, t1, 9),
			planoDeSaude = Vector3.new(12.8, t1, -10.6),
			caixaEletronico = Vector3.new(-16.3, t1, 0),
			portaDaEmergencia = Vector3.new(-22, t1, 10),
			portaDaAmbulancia = Vector3.new(-55.5, t1, 0),
			enfermagem = Vector3.new(-38, t1, 4.4),
			portaDosExames = Vector3.new(-44.5, t1, 17),
			raioX = Vector3.new(-37.6, t1, 26),
			portaDaReanimacao = Vector3.new(-28.4, t1, 17),
			reanimacao = Vector3.new(-28.4, t1, 21.5),
			frenteDaReanimacao = Vector3.new(-28.4, t1, 13.6),
			portaDaFarmacia = Vector3.new(22, t1, -3.3),
			balcaoDaFarmacia = Vector3.new(39.4, t1, -11),
			farmaceutico = Vector3.new(47, t1, -11),
			lanchonete = Vector3.new(41, t1, 12),
			portaDaLanchonete = Vector3.new(22, t1, 8.6),
			portaDoJardim = Vector3.new(55.5, t1, 20),
			banheiro1 = Vector3.new(-15.3, t1, 17.7),
			banheiro2 = Vector3.new(-15.3, t1, 25.1),
			portaDosFundos = Vector3.new(0, t1, 29.5),
			chegadaDaEscada2 = Vector3.new(22.2, t2, 13),
			chegadaDaEscada3 = Vector3.new(22.2, t3, 13),
			portaDoTeto = Vector3.new(22, topo, 14.8),
			corredor2 = Vector3.new(-50, t2, 10),
			corredor3 = Vector3.new(50, t3, 10),
			cirurgia1 = Vector3.new(-43.75, t2, 14.8),
			cirurgia2 = Vector3.new(-20.75, t2, 14.8),
			uti = Vector3.new(40.25, t2, 14.8),
			laboratorio = Vector3.new(-43.6, t3, 24.4),
			medicos = Vector3.new(-24.6, t3, 24),
			fisioterapia = Vector3.new(41, t3, 17),
			diretoria = Vector3.new(44.8, t3, 5),
		}
		for i, x in { -44, -22, 22, 44 } do
			lugares[`quarto{i}`] = Vector3.new(x, t2, 5)
			lugares[`meioDoQuarto{i}`] = Vector3.new(x, t2, -8)
		end
		for i, x in { -44.8, -22.8, 22.8 } do
			lugares[`consultorio{i}`] = Vector3.new(x, t3, 5)
		end
		for i, x in { -4.8, 4.8 } do
			for nivel, y in n do
				lugares[`elevador{i}_{nivel}`] = Vector3.new(x, y + 3, 12)
			end
		end
		livreEm(modelo, cf, lugares)
		local pontos = contar(modelo)
		expect.equal(pontos.maca, 5)
		expect.equal(pontos.reanimacao, 2)
		expect.equal(pontos.leito, 12)
		expect.equal(pontos.uti, 3)
		expect.equal(pontos.cirurgia, 2)
		expect.equal(pontos.consulta, 2)
		expect.equal(pontos.ambulancia, 3)
		expect.equal(pontos.vaga, 16)
		expect.equal(pontos.vaga_reservada, 2)
		for _, tipo in
			{ "recepcao", "triagem", "farmacia", "plano_de_saude", "plano_max", "uniforme_medico", "heliponto" }
		do
			expect.equal(pontos[tipo], 1)
		end
		-- os pontos de uso ficam livres, e em cima do heliponto não há nada
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo then
				local rel = cf:PointToObjectSpace(p.Position)
				if tipo == "vaga" or tipo == "vaga_reservada" then
					expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4, rel.Z), Vector3.new(8, 6, 14)), nil)
				elseif tipo == "heliponto" then
					expect.equal(bloqueio(modelo, cf, rel + Vector3.new(0, 20, 0), Vector3.new(30, 38, 30)), nil)
				elseif table.find({ "consulta", "plano_max", "diretoria", "senha", "maquina_de_lanches" }, tipo) then
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
		-- as duas entradas da alça, a das ambulâncias e a do estacionamento
		for _, c in { { -46.5, -68, 10, 6 }, { 46.5, -68, 10, 6 }, { -98, -10, 6, 14 }, { -98, 42, 6, 12 } } do
			expect.equal(bloqueio(modelo, cf, Vector3.new(c[1], 4, c[2]), Vector3.new(c[3], 7, c[4])), nil)
		end
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 97 + 16 and frente <= 67.5 + 18 and tras <= 67.5 + 1)
		modelo:Destroy()
	end)

	t.test("delegacia: dá para chegar às celas, às solitárias, ao pátio, ao comando e ao heliponto", function()
		local alvo = lote("delegacia", "servico", 0, 150, 120)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		local n = Delegacia.NIVEIS
		local s, t1, t2, topo = n.subsolo + 3, n.terreo + 3, n.a2 + 3, n.cobertura + 3
		local lugares = {
			caminho = Vector3.new(0, 3, -50),
			entrada = Vector3.new(0, t1, -26),
			recepcao = Vector3.new(0, t1, -8),
			atrasDoBalcao = Vector3.new(-2.7, t1, 1.6),
			portaDoAtendente = Vector3.new(0, t1, 4),
			passagemDaRecepcao = Vector3.new(14, t1, 4),
			portaDaFianca = Vector3.new(-18, t1, -12.2),
			portaDoParlatorio = Vector3.new(-32, t1, -19.8),
			portaDoPreso = Vector3.new(-42.2, t1, 4),
			portao1 = Vector3.new(-6.4, t1, 9),
			portao2 = Vector3.new(-20, t1, 9),
			portao3 = Vector3.new(-34, t1, 9),
			revista = Vector3.new(-13.8, t1, 14.8),
			controle = Vector3.new(-23.8, t1, 14.8),
			portaDoPavilhao = Vector3.new(-42.8, t1, 30),
			portao5 = Vector3.new(-41.2, t1, 39),
			copa = Vector3.new(-26.4, t1, 33.7),
			banho = Vector3.new(0, t1, 39),
			choque = Vector3.new(18, t1, 35.2),
			choquePorDentro = Vector3.new(12.8, t1, 39),
			saidaParaOPatio = Vector3.new(-14, t1, 59),
			portaDoPatio = Vector3.new(-14, t1, 70),
			galeria = Vector3.new(-20, 13.4, 56.7),
			oficina = Vector3.new(-30.8, 13.4, 39),
			biblioteca = Vector3.new(-1.8, 13.4, 39),
			portaDoFichamento = Vector3.new(20.3, t1, -8.2),
			portaDoInterrogatorio = Vector3.new(33, t1, -7.2),
			portaDaObservacao = Vector3.new(33, t1, -21.4),
			fichamentoParaGaragem = Vector3.new(28.2, t1, -3),
			portaDaGaragem = Vector3.new(20.3, t1, 9.4),
			portaDeServico = Vector3.new(25.2, t1, 30),
			gradeFederal = Vector3.new(-6.4, s, 9),
			gradeDasSolitarias = Vector3.new(-17.6, s, 9),
			triagem = Vector3.new(-11.6, s, 14.8),
			corredorDasGaiolas = Vector3.new(-42, s, -2),
			portaDoEstande = Vector3.new(40.2, s, 4),
			portaDasProvas = Vector3.new(26.2, s, 14.8),
			chegadaDaEscada1 = Vector3.new(16.2, t1, 13),
			chegadaDaEscada2 = Vector3.new(16.2, t2, 13),
			portaDoTeto = Vector3.new(16.1, topo, 14.8),
			cursos = Vector3.new(-23.8, t2, 4),
			operacoes = Vector3.new(0.6, t2, 4),
			investigacao = Vector3.new(17.8, t2, 4),
			comandante = Vector3.new(26.2, t2, 4),
			arsenal = Vector3.new(-29.8, t2, 14.8),
			vestiario = Vector3.new(-9.8, t2, 14.8),
			gam = Vector3.new(24.2, t2, 14.8),
		}
		for nivel, y in n do
			lugares[`elevador_{nivel}`] = Vector3.new(-0.8, y + 3, 12.4)
		end
		livreEm(modelo, cf, lugares)
		local pontos = contar(modelo)
		expect.equal(pontos.cela_comum, 12)
		expect.equal(pontos.cela_federal, 7)
		expect.equal(pontos.exercicio_federal, 3)
		expect.equal(pontos.formacao, 32)
		expect.equal(pontos.viatura, 3)
		expect.equal(pontos.vaga_de_viatura, 24)
		expect.equal(pontos.tiro, 5)
		expect.equal(pontos.vaga, 5)
		expect.equal(pontos.vaga_reservada, 1)
		for _, tipo in
			{
				"recepcao",
				"denuncia",
				"fianca",
				"advogado",
				"visita",
				"preso_em_visita",
				"fichamento",
				"interrogatorio",
				"uniforme_policial",
				"arsenal",
				"coletes",
				"curso",
				"central_190",
				"comandante",
				"gam",
				"heliponto",
				"banho_de_sol",
				"revista",
				"carcereiro",
				"controle_da_prisao",
				"triagem_federal",
				"vaga_do_comandante",
				"palanque",
				"comando_da_tropa",
				"cafe",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		local carros = { "vaga", "vaga_reservada", "viatura", "vaga_de_viatura", "vaga_do_comandante" }
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo then
				local rel = cf:PointToObjectSpace(p.Position)
				if tipo == "vaga" or tipo == "vaga_reservada" or tipo == "vaga_do_comandante" then
					expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4, rel.Z), Vector3.new(13, 6, 8)), nil)
				elseif tipo == "heliponto" then
					expect.equal(bloqueio(modelo, cf, rel + Vector3.new(0, 20, 0), Vector3.new(30, 38, 30)), nil)
				elseif not table.find(carros, tipo) then
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
		-- a vaga do meio da garagem, a entrada do público e a das viaturas (com a cancela aberta)
		-- e as pistas entre as fileiras de vagas
		for _, c in
			{
				{ 36, 13.4, 17, 7 },
				{ -72.5, -61, 11, 8 },
				{ 67.4, -47, 11, 24 },
				{ 58, 13.4, 14, 8 },
				{ 120, -17, 100, 20 },
				{ 110, 41, 120, 18 },
				{ 171, 10, 12, 80 },
			}
		do
			expect.equal(bloqueio(modelo, cf, Vector3.new(c[1], 4.4, c[2]), Vector3.new(c[3], 6, c[4])), nil)
		end
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 190 + 1 and frente <= 60 + 16 and tras <= 200)
		modelo:Destroy()
	end)

	t.test("hotel: saguão, 20 quartos de 4 tipos, garagem, eventos, tênis e Salão de Jogos", function()
		local alvo = lote("hotel", "servico", 0, Hotel.LARGURA, Hotel.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		local n = Hotel.NIVEIS
		local t1, mez, topo = n.terreo + 3, n.mezanino + 3, n.terraco + 3
		local lugares = {
			entrada = Vector3.new(0, t1, -31),
			-- a recepção fica reto na porta, com o caminho livre até ela
			caminhoDaRecepcao = Vector3.new(0, t1, -24),
			portaDoRestaurante = Vector3.new(-32, t1, -5),
			portaDoTerraco = Vector3.new(-100, t1, -5),
			portaDaCozinha = Vector3.new(-32, t1, 3.6),
			saidaDaCozinha = Vector3.new(-24, t1, 21),
			corredorDaGerencia = Vector3.new(32, t1, -5),
			portaDaPiscina = Vector3.new(21.5, t1, 21),
			portaDoBar = Vector3.new(46.2, t1, 21),
			passagemDosEventos = Vector3.new(-80, t1, 27),
			portaDoSalaoDeEventos = Vector3.new(-80, t1, 49),
			eventosPelaRua = Vector3.new(-106, t1, 41.5),
			eventosPeloJardim = Vector3.new(-54, t1, 73.5),
			portaDaAcademia = Vector3.new(-64, mez, -5),
			portaDoCoworking = Vector3.new(-38, mez, -19.5),
			portaDaReuniao1 = Vector3.new(38, mez, -17.5),
			portaDaReuniao2 = Vector3.new(27, mez, 6.5),
			jardimSuspenso = Vector3.new(-64, n.a3 + 3, -5),
			portaDaPresidencial = Vector3.new(-17, n.a5 + 3, -5),
			portaDoLounge = Vector3.new(22.2, n.a5 + 3, -1),
			deckDoSalao = Vector3.new(30, topo, -5.7),
			varandaDoSalao = Vector3.new(-15.8, topo, -30),
			portaoDoTenis = Vector3.new(-4, 3.1, 96),
		}
		for nivel, y in n do
			lugares[`elevador1_{nivel}`] = Vector3.new(-8.9, y + 3, 1.6)
			lugares[`elevador2_{nivel}`] = Vector3.new(-1.1, y + 3, 1.6)
			lugares[`escada_{nivel}`] = Vector3.new(13.5, y + 3, 1.4)
			lugares[`servico_{nivel}`] = Vector3.new(-14.9, y + 3, 2)
		end
		livreEm(modelo, cf, lugares)
		-- o saguão é aberto do térreo ao teto do mezanino (longe das árvores e do piano)
		expect.equal(bloqueio(modelo, cf, Vector3.new(0, n.mezanino, -20), Vector3.new(12, 14, 8)), nil)

		local pontos = contar(modelo)
		for _, tipo in { "porta_do_quarto", "cama_do_quarto", "bau_do_quarto", "vaga_do_hotel" } do
			expect.equal(pontos[tipo], 20)
		end
		for tipo, total in
			{
				fliperama = 10,
				basquete = 3,
				boliche = 3,
				hoquei_de_mesa = 4,
				vaga = 6,
				tenis = 2,
				sala_de_reuniao = 2,
				massagem = 2,
			}
		do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in
			{
				"recepcao_do_hotel",
				"gerencia",
				"restaurante",
				"cozinha",
				"bar",
				"bar_da_piscina",
				"bar_do_terraco",
				"lounge_executivo",
				"academia_do_hotel",
				"sauna",
				"coworking",
				"jardim_suspenso",
				"piscina",
				"evento",
				"manobrista",
				"entrada_da_garagem",
				"giro_diario",
				"balcao_de_premios",
				"lanchonete_do_salao",
				"sinuca",
				"danca",
				"dardos",
				"vaga_reservada",
			}
		do
			expect.equal(pontos[tipo], 1)
		end

		-- quatro tipos de quarto
		local tipos = {} :: { [string]: number }
		for _, g in modelo:GetDescendants() do
			local tipo = g:GetAttribute("TipoDeQuarto") :: string?
			if tipo then
				tipos[tipo] = (tipos[tipo] or 0) + 1
			end
		end
		for tipo, total in { economico = 12, executivo = 4, suite = 3, presidencial = 1 } do
			expect.equal(tipos[tipo], total)
		end

		-- cada quarto tem porta, cama, baú e vaga com o mesmo número; um de cada tipo é percorrido
		local quartos = {} :: { [number]: number }
		local amostra =
			{ [301] = true, [307] = true, [401] = true, [403] = true, [405] = true, [501] = true, [502] = true }
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo then
				local rel = cf:PointToObjectSpace(p.Position)
				local quarto = p:GetAttribute("quarto") :: number?
				if quarto then
					quartos[quarto] = (quartos[quarto] or 0) + 1
				end
				if tipo == "vaga" or tipo == "vaga_reservada" or tipo == "vaga_do_hotel" then
					local meio = Vector3.new(rel.X, n.garagem + 4, rel.Z)
					expect.equal(bloqueio(modelo, cf, meio, Vector3.new(8, 6, 13)), nil)
				elseif not quarto or amostra[quarto] then
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
		for andar, total in { [300] = 12, [400] = 6, [500] = 2 } do
			for i = 1, total do
				expect.equal(quartos[andar + i], 4)
			end
		end
		-- pista da garagem, boca da rampa, embarque e entradas da rua
		for _, c in
			{
				{ -21, n.garagem + 4.4, -13, 168, 16 },
				{ 57, n.garagem + 4.4, -5, 14, 16 },
				{ 112, 4.4, -5, 8, 15 },
				{ 0, 4.4, -48, 90, 11 },
				{ 40, 4.4, -64, 11, 14 },
				{ -40, 4.4, -64, 11, 14 },
			}
		do
			expect.equal(bloqueio(modelo, cf, Vector3.new(c[1], c[2], c[3]), Vector3.new(c[4], 6, c[5])), nil)
		end
		-- a água da piscina fica dentro do buraco cavado, abaixo do deck
		local buraco, agua = Hotel.SUBSOLO[3], Hotel.AGUA[1]
		for i = 1, 5, 2 do
			expect.truthy(agua[i] >= buraco[i] and agua[i + 1] <= buraco[i + 1])
		end
		expect.truthy(agua[4] < 0)
		-- a quadra inteira, sem passar da calçada das ruas
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 122 + 13 and frente <= 75 + 13 and tras <= 131 + 1)
		modelo:Destroy()
	end)

	t.test("faculdade: 12 salas, 4 cursos, provas, pátio, quadra e estacionamento", function()
		local alvo = lote("faculdade", "servico", 0, Faculdade.LARGURA, Faculdade.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf, n, meio = alvo.cf, Faculdade.NIVEIS, Faculdade.MEIO
		local lugares = {
			entrada = Vector3.new(0, n.terreo + 3, meio - 34.2),
			saguao = Vector3.new(6, n.terreo + 3, meio - 26),
		}
		for nivel, y in { terreo = n.terreo, a2 = n.a2, a3 = n.a3 } do
			-- porta de cada uma das quatro salas do andar
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					lugares[`sala_{nivel}_{sx}_{sz}`] = Vector3.new(sx * Faculdade.PORTA, y + 3, meio + sz * 4.2)
				end
			end
			lugares[`elevador_{nivel}`] = Vector3.new(-3.3, y + 3, meio + 14)
			lugares[`escada_{nivel}`] = Vector3.new(11.3, y + 3, meio + 14)
		end
		livreEm(modelo, cf, lugares)

		local pontos = contar(modelo)
		for tipo, total in
			{ aula = 4, professor = 4, prova = 15, estudo = 2, maca_de_pratica = 2, quadra = 2, vaga = 13 }
		do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in
			{
				"recepcao",
				"mural_de_cursos",
				"matricula",
				"mensalidade",
				"diploma",
				"biblioteca",
				"cantina",
				"maquina_de_lanches",
				"informatica",
				"laboratorio",
				"sala_dos_professores",
				"reitoria",
				"formatura",
			}
		do
			expect.equal(pontos[tipo], 1)
		end

		-- cada curso tem a sala e o professor; cada carteira de prova tem o seu número
		local cursos, carteiras = {} :: { [string]: number }, {} :: { [number]: boolean }
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo then
				local rel = cf:PointToObjectSpace(p.Position)
				local curso, lugar = p:GetAttribute("curso") :: string?, p:GetAttribute("lugar") :: number?
				if curso then
					cursos[curso] = (cursos[curso] or 0) + 1
				end
				if lugar then
					expect.equal(carteiras[lugar], nil)
					carteiras[lugar] = true
				end
				if tipo == "vaga" then
					expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4.4, rel.Z), Vector3.new(8, 6, 13)), nil)
				elseif tipo ~= "maca_de_pratica" then
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
		for _, curso in { "medicina", "direito", "pedagogia", "politica" } do
			expect.equal(cursos[curso], 2)
		end
		for i = 1, 15 do
			expect.truthy(carteiras[i])
		end
		-- entrada de carros pela Avenida Central
		expect.equal(bloqueio(modelo, cf, Vector3.new(-122, 4.4, 78.5), Vector3.new(12, 6, 11)), nil)
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 143 and frente <= 55 and tras <= 152)
		modelo:Destroy()
	end)

	t.test("jornal: recepção, gráfica, redação, estúdio, banca e pátio da van", function()
		local alvo = lote("jornal", "servico", 0, Jornal.LARGURA, Jornal.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf, n = alvo.cf, Jornal.NIVEIS
		local lugares = { entrada = Vector3.new(0, n.terreo + 3, -26) }
		for nivel, y in { terreo = n.terreo, a2 = n.a2, a3 = n.a3 } do
			lugares[`elevador_{nivel}`] = Vector3.new(12.2, y + 3, -2.6)
			lugares[`escada_{nivel}`] = Vector3.new(24.2, y + 3, -2.6)
		end
		livreEm(modelo, cf, lugares)

		local pontos = contar(modelo)
		for tipo, total in { redacao = 8, diagramacao = 2, vaga = 2 } do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in
			{
				"recepcao",
				"atm",
				"banca",
				"grafica",
				"expedicao",
				"pauta",
				"arquivo",
				"editor_chefe",
				"estudio",
				"foto",
				"copa",
				"maquina_de_lanches",
				"van_de_reportagem",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo and tipo ~= "van_de_reportagem" then
				local rel = cf:PointToObjectSpace(p.Position)
				if tipo == "vaga" then
					expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4.4, rel.Z), Vector3.new(8, 6, 13)), nil)
				else
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 48 and frente <= 43.5 and tras <= 68)
		modelo:Destroy()
	end)

	-- Todos os pontos com lugar para ficar em pé (as vagas, com lugar para um carro).
	local function pontosLivres(modelo: Model, cf: CFrame, menos: { [string]: boolean }?)
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if p:IsA("BasePart") and tipo and not (menos and menos[tipo]) then
				local rel = cf:PointToObjectSpace(p.Position)
				if tipo == "vaga" then
					local deitada = math.abs(cf:VectorToObjectSpace(p.CFrame.LookVector).X) > 0.5
					local carro = if deitada then Vector3.new(13, 6, 8) else Vector3.new(8, 6, 13)
					expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4.4, rel.Z), carro), nil)
				else
					livreEm(modelo, cf, { [tipo] = rel })
				end
			end
		end
	end

	t.test("mercado: prateleiras, caixas, doca, mezanino e estacionamento", function()
		local alvo = lote("mercado", "servico", 0, 72, 66)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for tipo, total in { caixa_do_mercado = #Mercado.CAIXAS, vaga = 16, prateleira = #Mercado.PRATELEIRAS } do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in
			{
				"atm",
				"autoatendimento",
				"entrega_de_mercadoria",
				"lanchonete",
				"gerencia",
				"seguranca",
				"copa",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 106 and frente <= 39 and tras <= 134)
		modelo:Destroy()
	end)

	t.test("loja de armas: balcão, porte, prova, estande e depósito", function()
		local alvo = lote("loja-de-armas", "servico", 0, LojaDeArmas.LARGURA, LojaDeArmas.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for tipo, total in { tiro = 4, prova_de_porte = 6 } do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in
			{
				"loja_de_armas",
				"municao",
				"porte",
				"curso_de_tiro",
				"psicotecnico",
				"deposito_de_armas",
				"armeiro",
				"gerencia",
				"entrega_de_mercadoria",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 28 and frente <= 35 and tras <= 31)
		modelo:Destroy()
	end)

	t.test("academia: 3 de cada aparelho com espaço livre, vestiários e jardim", function()
		local alvo = lote("academia", "servico", 0, Academia.LARGURA, Academia.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local lugares = {}
		for nivel, y in Academia.NIVEIS do
			lugares[`elevador_{nivel}`] = Vector3.new(Academia.ELEVADOR.x, y + 3, Academia.ELEVADOR.z)
			lugares[`escada_{nivel}`] = Vector3.new(Academia.ESCADA.x, y + 3, Academia.ESCADA.z)
		end
		livreEm(modelo, alvo.cf, lugares)

		-- O módulo Gym põe os aparelhos: aqui se confere que cada um cabe, sem parede nem móvel no meio.
		local total: { [string]: number } = {}
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { modelo }
		params.RespectCanCollide = true
		modelo.Parent = workspace
		for _, p in modelo:GetDescendants() do
			local qual = p:GetAttribute("aparelho")
			if qual and p:IsA("BasePart") then
				total[qual] = (total[qual] or 0) + 1
				local size = Machines.LIST[qual].size
				local meio = p.CFrame * CFrame.new(0, -2.8 + size.Y / 2, 0)
				local dentro = workspace:GetPartBoundsInBox(meio, size, params)
				if #dentro > 0 then
					error(`{qual} em {p.Position}: {dentro[1]:GetFullName()} no lugar`)
				end
			end
		end
		expect.deepEqual(total, { supino = 3, terra = 3, esteira = 3, bicicleta = 3 })
		local pontos = contar(modelo)
		expect.equal(pontos.vestiario, 2)
		for _, tipo in { "recepcao", "mensalidade_da_academia", "gerencia" } do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 104 and frente <= 46 and tras <= 111)
		modelo:Destroy()
	end)

	t.test("parque: spawn no canto, letreiro, estacionamento e nada mais escrito", function()
		local alvo = lote("praca", "praca", 0, PracaCentral.LARGURA, PracaCentral.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local olhar = CFrame.Angles(0, math.rad(PracaCentral.OLHAR), 0).LookVector
		-- noroeste: entre a Agência (oeste, +x) e a estação (norte, +z)
		expect.truthy(olhar.X > 0.5 and olhar.Z > 0.5)
		local spawns = 0
		for _, s in modelo:GetDescendants() do
			if s:IsA("SpawnLocation") then
				spawns += 1
				expect.truthy(alvo.cf:VectorToObjectSpace(s.CFrame.LookVector):Dot(olhar) > 0.999)
				local p = alvo.cf:PointToObjectSpace(s.Position)
				expect.truthy(Terreno.canto(p.X, p.Z) < -4)
				livreEm(modelo, alvo.cf, { spawn = Vector3.new(p.X, 3, p.Z) })
			end
			-- quem cai no lago sai andando por qualquer margem
			expect.falsy(s.Name == "Pedra" and (s :: BasePart).CanCollide)
			-- pedido do dono: só o letreiro "Voxel Life", que é feito de blocos
			expect.falsy(s:IsA("TextLabel"))
		end
		expect.equal(spawns, PracaCentral.SPAWNS)
		local pontos = contar(modelo)
		for tipo, total in { vaga = 10, vaga_reservada = 1, retirada_de_veiculo = 2, pedalinho = 1 } do
			expect.equal(pontos[tipo], total)
		end
		pontosLivres(modelo, alvo.cf, { vaga_reservada = true })
		livreEm(modelo, alvo.cf, {
			portico = Vector3.new(23, 3, 29),
			sul = Vector3.new(-4, 3, -94),
			leste = Vector3.new(-117, 3, 28),
			oeste = Vector3.new(117, 3, -38),
			norte = Vector3.new(-40, 3, 94),
		})
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 132 and frente <= 104 and tras <= 109)
		modelo:Destroy()
	end)

	t.test("parque: o lago fecha a volta, a trilha é plana e as árvores ficam fora dos caminhos", function()
		local volta = Terreno.margem(10, 4)
		expect.truthy(#volta > 60)
		local a, b = volta[1], volta[#volta]
		expect.truthy(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) < 8)
		for _, p in volta do
			local h, _, agua = Terreno.chao(p[1], p[2])
			expect.equal(agua, nil)
			expect.truthy(h > Terreno.AGUA + 2 and h <= 0)
			expect.truthy(Terreno.beira(p[1], p[2]) > 5)
			expect.truthy(Terreno.canto(p[1], p[2]) > 0)
		end
		local fundo, _, agua = Terreno.chao(-50, 30)
		expect.equal(agua, Terreno.AGUA)
		expect.truthy(fundo < Terreno.AGUA - 5)
		local arvores = PracaCentral.arvores()
		expect.truthy(#arvores >= 60)
		for _, p in arvores do
			expect.truthy(Terreno.trilha(p[1], p[2]) > 2 and Terreno.tijolo(p[1], p[2]) > 2)
		end
	end)

	t.test("posto: 8 bombas, conveniência, lava-rápido e estacionamento", function()
		local alvo = lote("posto-1", "posto", 0, Posto.LARGURA, Posto.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for tipo, total in { bomba = 8, vaga = Posto.VAGAS } do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in { "conveniencia", "cafe", "atm", "estoque", "lava_rapido", "calibrador" } do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		-- cada bomba tem o próprio número, e um caminhão (6 de largura, 13 de altura) cabe ao lado
		local numeros: { [number]: boolean } = {}
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "bomba" then
				numeros[p:GetAttribute("numero") :: number] = true
				local rel = alvo.cf:PointToObjectSpace((p :: BasePart).Position)
				local fora = if (p :: BasePart).CFrame.LookVector.Z > 0 then -3 else 3
				expect.equal(
					bloqueio(modelo, alvo.cf, Vector3.new(rel.X, 7.4, rel.Z + fora), Vector3.new(16, 13, 6)),
					nil
				)
			end
		end
		expect.equal(#numeros, 8)
		-- as duas entradas da avenida, a da rua curta e a boca do lava-rápido
		for _, e in { { -20, -47 }, { 36, -47 }, { -44, -2 }, { 27, 12 } } do
			expect.equal(bloqueio(modelo, alvo.cf, Vector3.new(e[1], 4.4, e[2]), Vector3.new(9, 6, 9)), nil)
		end
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 216 and frente <= 76 and tras <= 55)
		modelo:Destroy()
	end)

	t.test("lanchonete: balcão, cozinha, jukebox e as duas entradas", function()
		local alvo = lote("lanchonete", "servico", 0, Lanchonete.LARGURA, Lanchonete.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for _, tipo in { "lanchonete", "cozinha", "jukebox", "entrega_de_mercadoria" } do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		livreEm(modelo, alvo.cf, { avenida = Vector3.new(-4.1, 3.1, -13.5), patio = Vector3.new(0.1, 3.1, 13.5) })
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 25.5 and frente <= 28 and tras <= 15.6)
		modelo:Destroy()
	end)

	t.test("galeria: 4 lojas que atravessam o prédio e o terraço", function()
		local alvo = lote("galeria", "servico", 0, Galeria.LARGURA, Galeria.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for tipo, total in { cadeira_de_barbeiro = 3, provador = 2 } do
			expect.equal(pontos[tipo], total)
		end
		for _, tipo in { "floricultura", "barbearia", "loja_de_roupas", "lavadora", "secadora" } do
			expect.equal(pontos[tipo], 1)
		end
		pontosLivres(modelo, alvo.cf)
		local lugares = { passagem = Vector3.new(-2, 3.1, 0), terraco = Vector3.new(-3, Galeria.TERRACO + 3, 0) }
		for _, x in { -37, -16, 16, 37 } do
			for _, z in { -12, 0, 12 } do
				lugares[`loja_{x}_{z}`] = Vector3.new(x, 3.1, z)
			end
		end
		livreEm(modelo, alvo.cf, lugares)
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 48.5 and frente <= 17 and tras <= 15)
		modelo:Destroy()
	end)

	t.test("fórum: tribunal do júri, cartório, fiança e sala dos advogados", function()
		local alvo = lote("forum", "servico", 0, Forum.LARGURA, Forum.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * Forum.ORIGEM
		local pontos = contar(modelo)
		for _, tipo in
			{
				"protocolo",
				"cartorio",
				"pagar_fianca",
				"advogado",
				"gabinete_do_juiz",
				"conciliacao",
				"biblioteca_juridica",
				"juiz",
				"reu",
				"defesa",
				"acusacao",
				"testemunha",
				"jurados",
				"publico_do_juri",
				"galeria_do_juri",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		expect.equal(pontos.mesa_do_advogado, 2)
		pontosLivres(modelo, cf)
		local terreo, a2 = Forum.PISO + 3.1, Forum.A2 + 3.1
		livreEm(modelo, cf, {
			portico = Vector3.new(0, terreo, -45.6),
			corredor = Vector3.new(0, terreo, -8),
			porta_do_juri = Vector3.new(0, terreo, 2),
			meio_do_plenario = Vector3.new(0, terreo, 33),
			porta_dos_reus = Vector3.new(-21, terreo, 48),
			chegada_da_escada = Vector3.new(-23, a2, -17),
			galeria = Vector3.new(0, a2, 8.6),
		})
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 33.1 and frente <= 64 and tras <= 62)
		modelo:Destroy()
	end)

	t.test("quadra do Fórum: vagas, entrada da avenida e Central de Táxi", function()
		local alvo = lote("quadra-do-forum", "servico", 0, QuadraDoForum.LARGURA, QuadraDoForum.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * QuadraDoForum.LOTE:Inverse()
		local pontos = contar(modelo)
		for _, tipo in { "central_de_taxi", "chamar_taxi", "despacho", "ponto_de_taxi" } do
			expect.equal(pontos[tipo], 1)
		end
		expect.equal(pontos.vaga_de_taxi, CentralDeTaxi.VAGAS)
		expect.truthy(pontos.vaga >= 18)
		pontosLivres(modelo, cf, { vaga_de_taxi = true })
		-- um caminhão entra pela avenida, anda pelas pistas e um táxi cabe em cada vaga
		local avenida = cf * QuadraDoForum.AVENIDA
		for z = 4, 124, 12 do
			expect.equal(bloqueio(modelo, avenida, Vector3.new(50, 7.6, z), Vector3.new(14, 13, 11)), nil)
		end
		for i = 0, CentralDeTaxi.VAGAS - 1 do
			expect.equal(bloqueio(modelo, avenida, Vector3.new(-13 + i * 10, 4.4, 62), Vector3.new(8, 6, 13)), nil)
		end
		for _, x in { 387, 441 } do
			for z = -132, -76, 14 do
				expect.equal(bloqueio(modelo, cf, Vector3.new(x, 7.6, z), Vector3.new(12, 13, 13)), nil)
			end
		end
		modelo:Destroy()
	end)

	t.test("terreno dos estúdios: plano nos prédios, morro no fim da avenida e água só na piscina", function()
		local T = EstudiosTerreno
		for _, r in T.PLANOS do
			for i = 0, 4 do
				for k = 0, 4 do
					local x, z = r[1] + (r[2] - r[1]) * i / 4, r[3] + (r[4] - r[3]) * k / 4
					local h, _, agua = T.chao(x, z)
					if not agua then
						expect.near(h, -1.1, 0.01)
						expect.truthy(not T.mata(x, z, 3))
					end
				end
			end
		end
		expect.truthy(T.altura(T.MORRO.x, T.MORRO.z) > 12)
		local _, _, agua = T.chao(632, 36)
		expect.equal(agua, T.AGUA)
		local _, _, seco = T.chao(600, 36)
		expect.equal(seco, nil)
		-- os lotes dos prédios caem nas áreas planas
		for id, r in { ["estudio-1"] = T.ESTUDIO1, ["estudio-2"] = T.ESTUDIO2, ["casa-do-reality"] = T.CASA } do
			local achou = false
			for _, l in Lista.LOTES :: { any } do
				if l.id == id then
					achou = true
					expect.near(l.centro[1] * 2.5 - 1750, (r[1] + r[2]) / 2, 0.6)
					expect.near(l.centro[2] * 2.5 - 1600, (r[3] + r[4]) / 2, 0.6)
				end
			end
			expect.truthy(achou)
		end
	end)

	t.test("Estúdios Voxel: portaria, arena e cenários, e um caminhão passa pelo portão", function()
		local alvo = lote("estudios", "servico", 0, Estudios.LARGURA, Estudios.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * Estudios.LOTE:Inverse()
		local pontos = contar(modelo)
		expect.equal(pontos.portaria_dos_estudios, 1)
		expect.equal(pontos.set_de_filmagem, 1)
		expect.equal(pontos.prova_largada, 2)
		expect.equal(pontos.prova_chegada, 2)
		expect.equal(pontos.prova_resistencia, 8)
		pontosLivres(modelo, cf)
		for x = 232, 356, 12 do
			expect.equal(bloqueio(modelo, cf, Vector3.new(x, 6.8, 2), Vector3.new(11, 12, 10)), nil)
		end
		modelo:Destroy()
	end)

	t.test("estúdios 1 e 2: 16 prêmios, 26 maletas, plateia e bastidores", function()
		expect.equal(#EstudioMilhao.PREMIOS, 16)
		for id, esperado in
			{
				["estudio-1"] = { apresentador = 1, participante = 1, universitario = 3, cabine_de_som = 1 },
				["estudio-2"] = { maleta = 26, botao_topa = 1, telefone_do_banqueiro = 1, cabine_do_banqueiro = 1 },
			} :: { [string]: { [string]: number } }
		do
			local alvo = lote(id, "servico", 0, 100, 74)
			local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
			local pontos = contar(modelo)
			for tipo, total in esperado do
				expect.equal(pontos[tipo], total)
			end
			local assentos, numeros = 0, {}
			for _, p in modelo:GetDescendants() do
				if p:HasTag("Assento") then
					assentos += 1
				end
				local n = p:GetAttribute("numero")
				if n and p:GetAttribute("tipo") == "maleta" then
					expect.equal(numeros[n], nil)
					numeros[n] = true
				end
			end
			expect.truthy(assentos >= 60)
			local mx, frente, tras = alcance(modelo, alvo.cf)
			expect.truthy(mx <= 52.5 and frente <= 44 and tras <= 38)
			modelo:Destroy()
		end
		local menores, maiores = EstudioMaletas.VALORES[1], EstudioMaletas.VALORES[2]
		expect.equal(#menores + #maiores, 26)
	end)

	t.test("casa vigiada: quartos, confessionário, líder, jardim e corredor das câmeras", function()
		local alvo = lote("casa-do-reality", "servico", 0, CasaDoReality.LARGURA, CasaDoReality.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for _, tipo in
			{
				"confessionario",
				"despensa",
				"lider",
				"monitores_do_lider",
				"big_fone",
				"apresentador",
				"eliminado",
				"central_do_reality",
				"piscina",
				"dj",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		expect.equal(pontos.cama_da_casa, 8)
		expect.equal(pontos.camera_da_casa, 2)
		pontosLivres(modelo, alvo.cf)
		livreEm(modelo, alvo.cf, {
			porta_da_casa = Vector3.new(0, 4, -28),
			passagem_norte = Vector3.new(20, 3.5, 4.5),
			passagem_sul = Vector3.new(-20, 3.5, 4.5),
			porta_da_arena = Vector3.new(-57, 3.3, 28),
			escada_do_lider = Vector3.new(53, 15.6, 5),
			corredor_das_cameras = Vector3.new(30, 3.5, -23.4),
		})
		local mx, frente, tras = alcance(modelo, alvo.cf)
		expect.truthy(mx <= 58.4 and frente <= 66.5 and tras <= 65.6)
		modelo:Destroy()
	end)

	t.test("teatro: dois balcões, camarotes, ensaio, bastidores e o palco vazio", function()
		local D = TeatroMedidas
		local alvo = lote("teatro", "servico", 0, Teatro.LARGURA, Teatro.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local pontos = contar(modelo)
		for _, tipo in
			{
				"bilheteria_do_teatro",
				"cafe_do_teatro",
				"palco_do_teatro",
				"plateia",
				"cabine_de_luz",
				"sala_de_ensaio",
				"figurino",
				"oficina_de_cenarios",
			}
		do
			expect.equal(pontos[tipo], 1)
		end
		expect.equal(pontos.camarote, 12)
		expect.equal(pontos.coxia, 2)
		local assentos, numeros = 0, {}
		for _, p in modelo:GetDescendants() do
			if p:HasTag("Assento") then
				assentos += 1
			end
			if p.Name == "camarote" then
				numeros[p:GetAttribute("numero")] = true
			end
		end
		expect.equal(#numeros, 12)
		expect.truthy(assentos >= 440)
		pontosLivres(modelo, alvo.cf)
		local terreo, alto, topo = D.PISO + 3.1, D.ANDAR + 3.1, D.ANDAR2 + 3.1
		local corredor = (D.CORREDOR[1] + D.CORREDOR[2]) / 2
		livreEm(modelo, alvo.cf, {
			porta = Vector3.new(0, terreo, D.ZF),
			porta_do_terraco = Vector3.new(D.MX, terreo, -36.2),
			porta_da_plateia = Vector3.new(13.8, terreo, D.ZS),
			porta_do_balcao = Vector3.new(13.8, alto, D.ZS),
			porta_dos_camarotes = Vector3.new(-corredor, alto, D.ZS),
			porta_das_coxias = Vector3.new(corredor, terreo, D.ZP),
			porta_do_ensaio = Vector3.new(corredor, topo, D.ZS),
			porta_do_segundo_balcao = Vector3.new(D.HX, topo, -29.1),
			ao_lado_da_escada = Vector3.new(-41.6, alto, -20),
			ao_lado_do_furo = Vector3.new(-41.6, topo, -18),
			saida_do_palco = Vector3.new(38, terreo, D.ZB),
			atras_da_rotunda = Vector3.new(0, terreo, 52.8),
			volta_da_escada = Vector3.new(41.6, topo, -26),
			entrada_do_balcao_norte = Vector3.new(41.4, topo, -29.1),
			entrada_do_balcao_sul = Vector3.new(-41.4, topo, -29.1),
			corredor_dos_camarins = Vector3.new(34, terreo, 56.6),
		})
		-- quem sobe a escada do 2º balcão não bate a cabeça na laje
		for i = 0, 6 do
			local sobe = i / 6
			local y = D.ANDAR + (D.ANDAR2 - D.ANDAR) * sobe
			local z = D.ESCADA[2] + (D.ESCADA[3] - D.ESCADA[2]) * sobe
			expect.equal(bloqueio(modelo, alvo.cf, Vector3.new(46.4, y + 4.4, z), Vector3.new(2, 4, 1)), nil)
		end
		-- nada no palco: só o tablado, da boca de cena até a rotunda
		local caixa = Instance.new("Part")
		caixa.Size = Vector3.new(40, 18, 17)
		caixa.CFrame = alvo.cf * CFrame.new(0, D.PISO + 10, 42)
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "palco_do_teatro" then
				local rel = caixa.CFrame:PointToObjectSpace(p.Position)
				local dentro = math.abs(rel.X) < 20 and math.abs(rel.Y) < 9 and math.abs(rel.Z) < 8.5
				expect.equal(if dentro then p.Name else nil, nil)
			end
		end
		-- o cenário passa da doca para o palco
		local doca = Vector3.new(-D.MX + 0.5, 10, 37)
		expect.equal(bloqueio(modelo, alvo.cf, doca, Vector3.new(6, 10, 10)), nil)
		local mx, frente, tras = alcance(modelo, alvo.cf)
		-- a guia rebaixada da doca vai até a rua, 14 studs além do lote; dos lados, só folhas
		expect.truthy(mx <= 65.5 and frente <= 84 and tras <= 71)
		modelo:Destroy()
	end)

	t.test("Largo do Teatro: praça rente à calçada, caminhos livres e nada na concessionária", function()
		local L = LargoDoTeatro
		local alvo = lote("largo-do-teatro", "jardim", 0, L.LARGURA, L.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * CFrame.new(-L.ORIGEM[1], 0, -L.ORIGEM[2])
		for _, pontos in L.CAMINHOS do
			for i = 1, #pontos - 1 do
				for k = 0, 4 do
					local x = pontos[i][1] + (pontos[i + 1][1] - pontos[i][1]) * k / 4
					local z = pontos[i][2] + (pontos[i + 1][2] - pontos[i][2]) * k / 4
					expect.equal(bloqueio(modelo, cf, Vector3.new(x, L.solo(x, z) + 3.4, z), Vector3.new(3, 4, 3)), nil)
				end
			end
		end
		-- troncos e bancos ficam no largo; perto da calçada o chão não faz degrau
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide then
				local rel = cf:PointToObjectSpace(p.Position)
				expect.truthy(rel.X >= 64 and L.doLimite(rel.X, rel.Z) > 0)
			end
		end
		for x = 108, 140, 8 do
			expect.near(L.solo(x, L.calcada(x) + 2), -0.4, 0.4)
		end
		modelo:Destroy()
	end)

	t.test("Estação Centro: o trem passa, as duas plataformas se ligam e as pontas ficam fechadas", function()
		local alvo = lote("estacao-centro", "servico", 0, EstacaoCentro.LARGURA, EstacaoCentro.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * EstacaoCentro.ORIGEM
		-- a barreira é só para quem anda: o trem passa por ela
		local barreiras = 0
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p:HasTag(EstacaoGare.TAG_BARREIRA) then
				expect.truthy(p.CanCollide and p.Transparency == 1)
				barreiras += 1
				p.Parent = nil
			end
		end
		expect.equal(barreiras, 2)
		-- o vão do trem (12 x 14, a partir do topo do trilho), na reta e nas curvas da mata
		for x = -140, 300, 10 do
			expect.equal(bloqueio(modelo, cf, Vector3.new(x, 6.9, 0), Vector3.new(10, 13.9, 10.4)), nil)
		end
		for _, p in EstacaoNatureza.TRILHO do
			expect.equal(bloqueio(modelo, cf, Vector3.new(p[1], 6.9, p[2]), Vector3.new(9, 13.9, 9)), nil)
		end
		local piso = 4.8
		livreEm(modelo, cf, {
			calcada = Vector3.new(0, 3, 54),
			porta = Vector3.new(0, piso, 43),
			saguao = Vector3.new(16, piso, 34),
			embarque_sul = Vector3.new(0, piso, 11),
			embarque_norte = Vector3.new(0, piso, -11),
			passarela = Vector3.new(63.5, 19.2, 0),
			chegada_da_escada = Vector3.new(63.5, 19.2, 18.3),
			cafe = Vector3.new(-46, piso, -25),
			memorial = Vector3.new(18, piso, -25),
			sala_de_espera = Vector3.new(-58, piso, 25),
			corredor = Vector3.new(70, piso, 25.6),
			extensao_sul = Vector3.new(220, piso, 9.6),
			extensao_norte = Vector3.new(220, piso, -9.6),
			jardim = Vector3.new(230, 2, 36),
		})
		local pontos = {}
		for _, p in modelo:GetDescendants() do
			if p:HasTag(Kit.TAG_PONTO) then
				local tipo = p:GetAttribute("tipo") :: string
				pontos[tipo] = (pontos[tipo] or 0) + 1
			end
		end
		expect.equal(pontos.embarque, 12)
		expect.equal(pontos.bilheteria, 3)
		for _, tipo in { "informacoes", "guarda_volumes", "encomendas", "chefia", "maquinistas", "restaurante" } do
			expect.equal(pontos[tipo], 1)
		end
		modelo:Destroy()
	end)

	t.test("Estação Centro: a mata acompanha o trilho de Ruas", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local trem = rede.trem :: any
		for _, a in trem.am do
			local x, z = a.x - 49, a.z + 662.5
			if x > -318 and x < 466 and z > -80 and z < 60 then
				expect.truthy(EstacaoNatureza.doTrilho(x, z) < 1.6)
				-- na linha do trem o chão fica embaixo da brita
				local h = EstacaoNatureza.altura(x, z)
				expect.truthy(h <= -1.2 and h >= -2.01)
				if x < -143 or x > 142 then
					expect.near(h, -2, 0.01)
				end
			end
		end
	end)

	t.test("mata da Rua Norte: o relevo respeita a rua, o trilho e a mata da estação", function()
		-- o lote da lista fica onde MataTerreno pensa que está
		local achou = false
		for _, def in Lista.LOTES :: { any } do
			if def.id == "mata-rua-norte" then
				achou = true
				expect.near(def.centro[1] * 2.5 - 1750, MataTerreno.CENTRO[1], 0.01)
				expect.near(def.centro[2] * 2.5 - 1600, MataTerreno.CENTRO[2], 0.01)
				expect.near(def.angulo, -MataTerreno.GIRO, 0.001)
			end
		end
		expect.truthy(achou)
		local cf = CFrame.new(MataTerreno.CENTRO[1], 0, MataTerreno.CENTRO[2])
			* CFrame.Angles(0, math.rad(MataTerreno.GIRO), 0)
		local trem = Ruas.montar(Ruas.chaoDaIlha()).trem :: any
		for _, a in trem.am do
			local p = cf:PointToObjectSpace(Vector3.new(a.x, 0, a.z))
			if p.X > -165 and p.X < 135 and p.Z > -30 and p.Z < 60 then
				expect.truthy(MataTerreno.doTrilho(p.X, p.Z) < 1)
				expect.equal(MataTerreno.altura(p.X, p.Z), nil)
			end
		end
		local menor, maior = math.huge, -math.huge
		for x = -136, 122, 3 do
			local beira = MataTerreno.altura(x, -21)
			if beira and math.abs(x - MataTerreno.VALETA[1]) > 7 then
				expect.near(beira, MataTerreno.CHAO, 0.05)
			end
			for z = -21, 44, 3 do
				local h = MataTerreno.altura(x, z)
				if h then
					menor, maior = math.min(menor, h), math.max(maior, h)
				end
			end
		end
		expect.truthy(menor < -3.5 and maior > 3 and maior < 9)
	end)

	t.test("mata da Rua Norte: nada na linha do trem nem na rua, e as trilhas ficam livres", function()
		local alvo = lote("mata-rua-norte", "jardim", 0, 270, 42)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		for _, p in MataTerreno.TRILHO do
			expect.equal(bloqueio(modelo, cf, Vector3.new(p[1], 5.9, p[2]), Vector3.new(10, 13.8, 10)), nil)
		end
		for x = -130, 110, 5 do -- a calçada
			expect.equal(bloqueio(modelo, cf, Vector3.new(x, 3.2, -24.5), Vector3.new(5, 5.6, 6)), nil)
		end
		for _, trilha in MataTerreno.TRILHAS do
			for i = 1, #trilha - 1 do
				local a, b = trilha[i], trilha[i + 1]
				for k = 0, 4 do
					local x, z = a[1] + (b[1] - a[1]) * k / 4, a[2] + (b[2] - a[2]) * k / 4
					local y = MataTerreno.solo(x, z) + 3.8
					expect.equal(bloqueio(modelo, cf, Vector3.new(x, y, z), Vector3.new(2.4, 5, 2.4)), nil)
				end
			end
		end
		-- sem prédio, sem texto e leve
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		expect.truthy(#modelo:GetDescendants() < 3500)
		modelo:Destroy()
	end)

	for i = 1, 21 do
		local id = "mansao-" .. i
		t.test("mansões: " .. id .. " tem casa, vagas e cozinha, cabe no terreno e dá para entrar", function()
			local ficha = Mansoes.FICHAS[id]
			local vagas = MansaoCasa.vagas(ficha.casa)
			local alvo = lote(id, "casa", 0, 84, 80)
			local a = Predios.montar(alvo, { alvo }, 10) :: Model
			expect.equal(contar(a).casa, 1)
			expect.truthy(vagas >= 2)
			expect.equal(contar(a).garagem, vagas)
			expect.equal(contar(a).cozinha, 1)
			expect.equal(#Pontos.conferir(a, id, {}), 0)
			for _, p in a:GetDescendants() do
				if p:GetAttribute("tipo") == "casa" then
					expect.equal(p:GetAttribute("classe"), "luxo")
					expect.equal(p:GetAttribute("vagas"), vagas)
				end
			end
			local erros = Mansoes.conferir(id)
			if #erros > 0 then
				error(table.concat(erros, "\n"))
			end
			livreEm(a, alvo.cf, Mansoes.livres(id))
			-- a mesma casa sai sempre igual
			local b = Predios.montar(alvo, { alvo }, 10) :: Model
			local pa, pb = a:GetDescendants(), b:GetDescendants()
			expect.equal(#pa, #pb)
			for k, p in pa do
				local q = pb[k]
				if p:IsA("BasePart") and q:IsA("BasePart") then
					expect.truthy((p.Position - q.Position).Magnitude < 0.01)
				end
			end
			a:Destroy()
			b:Destroy()
		end)
	end

	t.test("mansões: nenhuma igual à outra, tamanhos variados e a maior no fim da rua", function()
		local vistas, andares, telhas, retos, piscinas = {}, {}, 0, 0, {}
		local areas = {}
		for id, f in Mansoes.FICHAS do
			local area, alto = 0, 0
			local telha = false
			local desenho = {}
			for _, v in f.casa.volumes do
				area += (v.x[2] - v.x[1]) * (v.z[2] - v.z[1])
				alto = math.max(alto, v.y or 0)
				telha = telha or v.teto == "quatro" or v.teto == "duasx" or v.teto == "duasz"
				table.insert(desenho, `{v.x[1]},{v.x[2]},{v.z[1]},{v.z[2]},{v.y or 0}`)
			end
			local chave = table.concat(desenho, ";")
			expect.equal(vistas[chave], nil)
			vistas[chave] = id
			areas[id] = area
			andares[alto] = (andares[alto] or 0) + 1
			if telha then
				telhas += 1
			else
				retos += 1
			end
			if f.quintal.piscina then
				piscinas[f.quintal.piscina.forma] = true
			end
		end
		for id, area in areas do
			expect.truthy(id == "mansao-21" or area < areas["mansao-21"])
		end
		expect.truthy(telhas >= 6 and retos >= 6)
		expect.truthy((andares[0] or 0) >= 3) -- térreas
		expect.truthy((andares[24] or 0) >= 3) -- de três andares
		local formas = 0
		for _ in piscinas do
			formas += 1
		end
		expect.truthy(formas >= 6)
	end)

	t.test("parque das mansões: caminho com degraus que dão para subir e nada no meio dele", function()
		local ctx = Mansoes.contexto()
		local modelo = Instance.new("Model")
		ParqueDasMansoes.construir(modelo, CFrame.identity)
		local lajes = {}
		for _, p in modelo:GetDescendants() do
			if p.Name == "Laje" and p:IsA("BasePart") then
				table.insert(lajes, p)
			end
		end
		expect.truthy(#lajes > 30)
		for i, p in lajes do
			local topo = p.Position + Vector3.yAxis * (p.Size.Y / 2)
			local antes = lajes[i - 1]
			if antes then
				local y = antes.Position.Y + antes.Size.Y / 2
				expect.truthy(math.abs(topo.Y - y) <= 1)
			end
			expect.equal(bloqueio(modelo, CFrame.new(topo), Vector3.new(0, 4, 0), Vector3.new(2.4, 5, 2.4)), nil)
		end
		-- as pontas chegam na calçada da rua
		for k, i in { 1, #lajes } do
			local s = ParqueDasMansoes.CAMINHO[k]
			local calcada = Ruas.pontoEm(ctx.via.am, ctx.via.ys, s).Y + Ruas.TOPO_CALCADA
			expect.near(lajes[i].Position.Y + lajes[i].Size.Y / 2, calcada, 1)
		end
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)

	for i = 1, 5 do
		local id = "casa-encosta-" .. i
		t.test("encosta: " .. id .. " tem casa, 2 vagas, cozinha, varanda e dá para entrar", function()
			local alvo = lote(id, "casa", 0, 56, 52)
			local a = Predios.montar(alvo, { alvo }, 10) :: Model
			expect.equal(contar(a).casa, 1)
			expect.equal(contar(a).garagem, 2)
			expect.equal(contar(a).cozinha, 1)
			expect.equal(#Pontos.conferir(a, id, {}), 0)
			for _, p in a:GetDescendants() do
				if p:GetAttribute("tipo") == "casa" then
					expect.equal(p:GetAttribute("classe"), "media")
					expect.equal(p:GetAttribute("vagas"), 2)
				end
			end
			expect.truthy(a:FindFirstChild("Deque", true))
			expect.truthy(a:FindFirstChild("Chamine", true))
			expect.equal(a:FindFirstChild("Piscina", true), nil)
			local erros = Chales.conferir(id)
			if #erros > 0 then
				error(table.concat(erros, "\n"))
			end
			livreEm(a, alvo.cf, Chales.livres(id))
			a:Destroy()
		end)
	end

	t.test("encosta: casas diferentes, telhado inclinado e varanda virada para o vale", function()
		local telhas, guardas, cercas = {}, {}, {}
		local n = 0
		for id, f in Chales.FICHAS do
			n += 1
			local telha = tostring(f.casa.cores.telha)
			expect.equal(telhas[telha], nil)
			telhas[telha] = id
			expect.equal(guardas[f.quintal.guarda], nil)
			guardas[f.quintal.guarda] = id
			cercas[f.quintal.cerca.estilo] = true
			local inclinado = false
			for _, v in f.casa.volumes do
				inclinado = inclinado or (v.teto == "duasx" or v.teto == "duasz")
			end
			expect.truthy(inclinado)
			-- a varanda sai pelos fundos, por cima da encosta, e é grande
			local area = 0
			for _, a in f.quintal.varandas do
				area += (a[2] - a[1]) * (a[4] - a[3])
				expect.truthy(a[4] >= 58)
			end
			expect.truthy(area >= 700)
			-- e lá embaixo o chão fica longe: tem vista
			local p = Chales.contexto().parcelas[id]
			local w = p.cf * Vector3.new(0, 0, 80)
			expect.truthy(p.cf.Position.Y - Chales.solo(w.X, w.Z) > 15)
		end
		expect.equal(n, 5)
		expect.truthy(cercas.tora and cercas.pedra and cercas.xis and cercas.tabuas)
	end)

	t.test("mata da encosta: longe das casas, sem tapar a vista e sem texto", function()
		local modelo = Instance.new("Model")
		MataDaEncosta.construir(modelo, CFrame.identity)
		local ctx = Chales.contexto()
		local folhas = 0
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Folhas" then
				folhas += 1
				for _, q in ctx.parcelas do
					local l = q.cf:PointToObjectSpace(p.Position)
					expect.truthy(Parcela.dentro(q, l.X, l.Z) < 0)
					if l.X > q.esq[2][1] and l.X < q.dir[2][1] and l.Z > 60 then
						expect.truthy(p.Position.Y < q.cf.Position.Y)
					end
				end
			end
		end
		expect.truthy(folhas > 300)
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)

	t.test("verde do viaduto: nada em cima das pistas nem do trilho, e sem texto", function()
		local modelo = Instance.new("Model")
		VerdeDoViaduto.construir(modelo, CFrame.identity)
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local troncos, ruins = 0, 0
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Tronco" then
				troncos += 1
				for _, via in rede.vias do
					local s, d = Alcas.projetar(via.am, p.Position.X, p.Position.Z)
					-- no trecho do viaduto não há calçada: a beira é o asfalto e a mureta
					local v = via.viaduto
					local semCalcada = v ~= nil and s > v.de and s < v.ate
					if d < (if semCalcada then via.asfalto / 2 + 4 else via.total / 2) then
						ruins += 1
					end
				end
				local _, d = Alcas.projetar((rede.trem :: any).am, p.Position.X, p.Position.Z)
				if d < 16 then
					ruins += 1
				end
			end
		end
		expect.truthy(troncos > 60)
		expect.equal(ruins, 0)
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)

	for i = 1, Casas.TOTAL do
		local id = "casa-" .. i
		t.test("residencial: " .. id .. " tem casa, vagas, cozinha, quintal e dá para entrar", function()
			local p = Casas.contexto().parcelas[id]
			local alvo = lote(id, "casa", 0, p.meia * 2, p.z1 - p.z0)
			local a = Predios.montar(alvo, { alvo }, 10) :: Model
			local ficha = Casas.FICHAS[id].casa
			local vagas = MansaoCasa.vagas(ficha)
			expect.equal(contar(a).casa, 1)
			expect.equal(contar(a).garagem, vagas)
			expect.equal(contar(a).cozinha, 1)
			expect.equal(#Pontos.conferir(a, id, {}), 0)
			for _, q in a:GetDescendants() do
				if q:GetAttribute("tipo") == "casa" then
					expect.equal(q:GetAttribute("classe"), ficha.classe)
					expect.equal(q:GetAttribute("vagas"), vagas)
				end
			end
			expect.truthy(a:FindFirstChild("Correio", true))
			expect.equal(a:FindFirstChild("Muro", true), nil)
			local erros = Casas.conferir(id)
			if #erros > 0 then
				error(table.concat(erros, "\n"))
			end
			livreEm(a, alvo.cf, Casas.livres(id))
			a:Destroy()
		end)
	end

	t.test("residencial: simples e médias, e vizinho nenhum repete planta ou cor", function()
		local parcelas = Casas.contexto().parcelas
		local classes: { [string]: number } = {}
		local iguais: { [string]: string } = {}
		for id, f in Casas.FICHAS do
			local classe = f.casa.classe :: string
			classes[classe] = (classes[classe] or 0) + 1
			expect.equal(MansaoCasa.vagas(f.casa), if classe == "media" then 2 else 1)
			-- a mesma planta com a mesma cor não aparece duas vezes no bairro
			local chave = f.planta .. tostring(f.casa.cores.parede)
			expect.equal(iguais[chave], nil)
			iguais[chave] = id
			for outro, g in Casas.FICHAS do
				if outro ~= id and (parcelas[id].cf.Position - parcelas[outro].cf.Position).Magnitude < 62 then
					expect.truthy(f.planta ~= g.planta)
					expect.truthy(f.casa.cores.parede ~= g.casa.cores.parede)
				end
			end
		end
		expect.equal(classes.media, 6)
		expect.equal(classes.simples, 17)
	end)

	t.test("área verde: caminhos ligados à calçada, árvores fora deles e sem texto", function()
		-- três caminhos saem da beira do lote e chegam ao largo
		for i = 1, 3 do
			local de, ate = AreaVerde.CAMINHOS[i][1], AreaVerde.CAMINHOS[i][4]
			expect.truthy(math.abs(de[1]) > AreaVerde.LOTE[1] or math.abs(de[2]) > AreaVerde.LOTE[2])
			local x, z = ate[1] - AreaVerde.LARGO[1], ate[2] - AreaVerde.LARGO[2]
			expect.truthy(math.sqrt(x * x + z * z) < AreaVerde.LARGO[3])
		end
		for _, lista in { AreaVerde.POSTES, AreaVerde.BANCOS } do
			for _, q in lista do
				expect.truthy(AreaVerde.atePiso(q[1], q[2]) > 0.4)
			end
		end
		for _, q in AreaVerde.ARVORES do
			expect.truthy(AreaVerde.atePiso(q[2], q[3]) > 1.4)
		end
		-- as árvores da calçada não tapam caminho nem entrada de carros
		local calcadas = AreaVerde.calcadas()
		expect.truthy(#calcadas >= 40)
		for _, q in calcadas do
			for id, p in Casas.contexto().parcelas do
				local l = p.cf:PointToObjectSpace(q.p)
				if l.Z > -20 and l.Z < 8 then
					local f = Casas.FICHAS[id].quintal
					expect.truthy(math.abs(l.X - f.portao) > 4)
					for _, c in f.carros do
						expect.truthy(math.abs(l.X - c.x) > c.w / 2 + 2)
					end
				end
			end
		end
		local modelo = Instance.new("Model")
		AreaVerde.construir(modelo, CFrame.new(941, 12, 310))
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)

	t.test("terrenos: 15 à venda, três tamanhos, colados e com a área de construção dentro deles", function()
		local parcelas = Terrenos.contexto().parcelas
		local conta: { [string]: number } = {}
		local menor: { [string]: number }, maior: { [string]: number } = {}, {}
		for _, q in RuaDoRetorno.TERRENOS do
			local p, f, a = parcelas[q.id], Terrenos.FICHAS[q.id], Terrenos.area(q.id)
			conta[q.tamanho] = (conta[q.tamanho] or 0) + 1
			local studs = (a.x1 - a.x0) * (a.z1 - a.z0)
			menor[q.tamanho] = math.min(menor[q.tamanho] or math.huge, studs)
			maior[q.tamanho] = math.max(maior[q.tamanho] or 0, studs)
			expect.truthy(a.x1 - a.x0 >= 24 and a.z1 - a.z0 >= 26)
			for _, x in { a.x0, a.x1 } do
				for _, z in { a.z0, a.z1 } do
					expect.truthy(Parcela.dentro(p, x, z) >= 3.4)
				end
			end
			-- a entrada chega na área e a placa não fica no meio dela
			expect.truthy(f.entrada > a.x0 and f.entrada < a.x1)
			expect.truthy(math.abs(f.placa - f.entrada) > 7)
			expect.truthy(Parcela.dentro(p, f.placa, Parcela.frente(p, f.placa) + 3) > 2.5)
		end
		expect.deepEqual(conta, { pequeno = 8, medio = 4, grande = 3 })
		expect.truthy(maior.pequeno < menor.medio and maior.medio < menor.grande)
		-- sem vão entre os vizinhos do mesmo lado da rua
		for i = 1, 14 do
			local a, b = RuaDoRetorno.TERRENOS[i], RuaDoRetorno.TERRENOS[i + 1]
			if a.s1 and b.s0 and a.lado == b.lado then
				-- entre o 6 e o 7 fica a praça da Estação Leste
				local estacao = a.s1 == RuaDoRetorno.ESTACAO[1] and b.s0 == RuaDoRetorno.ESTACAO[2]
				expect.truthy(a.s1 == b.s0 or a.s0 == b.s1 or estacao)
			end
		end
	end)

	t.test("terrenos: placa com o número, pontos com id, nada na entrada e nada marcando a casa", function()
		for _, q in RuaDoRetorno.TERRENOS do
			local p, f, a = Terrenos.contexto().parcelas[q.id], Terrenos.FICHAS[q.id], Terrenos.area(q.id)
			local modelo = Instance.new("Model")
			Terrenos.construir(q.id, modelo, CFrame.new(0, 0, (p.z0 + p.z1) / 2))
			Pontos.identificar(modelo, q.id, CFrame.identity)
			local pontos = Pontos.doModelo(modelo)
			local dono = pontos.terreno[1]
			expect.equal(dono:GetAttribute("id"), q.id .. "-terreno-1")
			expect.equal(dono:GetAttribute("tamanho"), q.tamanho)
			expect.truthy(dono:GetAttribute("vagas") >= 2)
			local area = pontos.area_de_construcao[1]
			expect.equal(area:GetAttribute("largura"), a.x1 - a.x0)
			expect.equal(area:GetAttribute("fundo"), a.z1 - a.z0)
			local textos = {}
			for _, d in modelo:GetDescendants() do
				if d:IsA("TextLabel") then
					textos[d.Text] = true
				end
				expect.truthy(d.Name ~= "Estaca" and d.Name ~= "Corda" and d.Name ~= "Marcacao")
			end
			expect.truthy(textos["VENDE-SE"] and textos[string.match(q.id, "%d+$") :: string])
			-- um carro passa pela entrada e para na área
			local z0 = Parcela.frente(p, f.entrada) + 1
			for z = z0, a.z0 + 4, 2 do
				expect.equal(bloqueio(modelo, CFrame.identity, Vector3.new(f.entrada, 3, z), Vector3.new(7, 5, 2)), nil)
			end
			modelo:Destroy()
		end
	end)

	t.test("terrenos: cerca de madeira em todas as divisas, sem repetir e fora da rua", function()
		local todas: { { de: Vector3, ate: Vector3 } } = {}
		for _, q in RuaDoRetorno.TERRENOS do
			for _, c in Terrenos.cercas(q.id) do
				table.insert(todas, c)
				for k = 0, 10 do
					expect.truthy(Terrenos.ateCalcada(c.de:Lerp(c.ate, k / 10)) > 1)
				end
			end
		end
		-- quantas cercas passam por um ponto
		local function conta(w: Vector3): number
			local n = 0
			for _, c in todas do
				local d = c.ate - c.de
				local k = math.clamp((w - c.de):Dot(d) / d:Dot(d), 0, 1)
				n += if (c.de + d * k - w).Magnitude < 1.4 then 1 else 0
			end
			return n
		end
		for _, q in RuaDoRetorno.TERRENOS do
			local p = Terrenos.contexto().parcelas[q.id]
			for _, l in { { p.esq[1], p.esq[2] }, { p.dir[1], p.dir[2] }, { p.esq[2], p.dir[2] } } do
				for k = 1, 9 do
					local u = k / 10
					local x, z = l[1][1] + (l[2][1] - l[1][1]) * u, l[1][2] + (l[2][2] - l[1][2]) * u
					local w = p.cf * Vector3.new(x, Terrenos.CHAO, z)
					if Terrenos.ateCalcada(w) > 2.5 then
						expect.truthy(conta(w) >= 1)
					end
				end
				-- no meio da divisa há uma cerca só
				local meio = p.cf * Vector3.new((l[1][1] + l[2][1]) / 2, Terrenos.CHAO, (l[1][2] + l[2][2]) / 2)
				if Terrenos.ateCalcada(meio) > 2.5 then
					expect.equal(conta(meio), 1)
				end
			end
		end
	end)

	t.test("Estação Leste: da rua ao trem, com a linha livre e a mata fora dos terrenos", function()
		local L, N = EstacaoLeste, EstacaoLesteNatureza
		local modelo = Instance.new("Model")
		L.construir(modelo, CFrame.identity)
		local cf = N.eixo()
		local barreiras, embarques = 0, 0
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p:HasTag(EstacaoGare.TAG_BARREIRA) then
				barreiras += 1
				p.Parent = nil
			elseif p.Name == "embarque" then
				embarques += 1
			end
		end
		expect.equal(barreiras, 2)
		expect.equal(embarques, 5)
		-- o trem passa: na reta da plataforma e nas curvas da mata
		local fim = N.PLATAFORMA
		for _, q in N.trilho() do
			if q[1] > N.DE and q[1] < N.ATE then
				local reta = q[1] > fim[1] - 6 and q[1] < fim[2] + 6
				local tamanho = if reta then Vector3.new(6, 13.9, 10.4) else Vector3.new(9, 13.9, 9)
				expect.equal(bloqueio(modelo, cf, Vector3.new(q[1], 6.9, q[2]), tamanho), nil)
				-- no leito da linha o chão fica embaixo da brita
				expect.near(N.altura(q[1], q[2], 20), -2, 0.05)
			end
		end
		-- a plataforma fica na reta
		for x = fim[1], fim[2], 4 do
			expect.near(N.doTrilho(x, 10), 10, 0.3)
		end
		livreEm(modelo, cf, {
			calcada = Vector3.new(4, 3, L.beira(4) - 3),
			praca = Vector3.new(6, 3, 56),
			alpendre = Vector3.new(L.MEIO, 4.8, 38),
			porta_da_rua = Vector3.new(L.MEIO, 4.8, 33.5),
			saguao = Vector3.new(L.MEIO, 4.8, 26),
			porta_da_plataforma = Vector3.new(L.MEIO, 4.8, 17.5),
			embarque = Vector3.new(L.MEIO, 4.8, 9),
		})
		-- nada sólido em cima dos terrenos à venda
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Copa" then
				for id, q in Terrenos.contexto().parcelas do
					local l = q.cf:PointToObjectSpace(p.Position)
					if Parcela.dentro(q, l.X, l.Z) > 0.3 then
						error(`{p.Name} da estação dentro do {id}`)
					end
				end
			end
		end
		modelo:Destroy()
	end)

	t.test("loteamento: caminho livre do balão ao mirante, árvores fora das entradas e sem texto", function()
		-- debaixo da calçada do balão não há grama: os tufos furam o piso
		for g = 0, 330, 30 do
			local e = Loteamento.eixo() * CFrame.Angles(0, math.rad(g), 0) * Vector3.new(0, 0, 30)
			local d = e - Loteamento.CENTRO
			local _, material = Loteamento.terreno(d.X, d.Z)
			expect.equal(material, Enum.Material.Ground)
		end
		local L = Loteamento
		local modelo = Instance.new("Model")
		L.construir(modelo, CFrame.identity)
		local eixo = L.eixo()
		for _, trilha in L.TRILHAS do
			for _, p in trilha do
				expect.equal(bloqueio(modelo, eixo, Vector3.new(p[1], 3.6, p[2]), Vector3.new(3, 5, 3)), nil)
			end
		end
		for _, lista in { L.BANCOS, L.POSTES } do
			for _, q in lista do
				expect.truthy(L.atePiso(q[1], q[2]) > -0.3 or math.abs(q[1] - L.RECANTO[1]) < L.RECANTO[3] + 1)
			end
		end
		for _, q in L.ARVORES do
			expect.truthy(L.atePiso(q[2], q[3]) > 1.4)
		end
		local calcadas = L.calcadas()
		expect.truthy(#calcadas >= 20)
		for _, q in calcadas do
			for id, p in Terrenos.contexto().parcelas do
				local l = p.cf:PointToObjectSpace(q.p)
				if l.Z > -20 and l.Z < 8 then
					expect.truthy(math.abs(l.X - Terrenos.FICHAS[id].entrada) > 7)
				end
			end
		end
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)

	t.test("Passeio da Avenida: calçadão livre, só decoração urbana e sem texto", function()
		local A = PasseioDaAvenida
		local alvo = lote("passeio-da-avenida", "jardim", 0, A.LARGURA, A.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * CFrame.new(0, 0, A.RECUO)
		-- dá para correr o calçadão de ponta a ponta, dos dois lados das floreiras
		for x = -118, 118, 4 do
			for _, z in { -36.4, -25.4 } do
				if math.abs(x + 118) > 1 and math.abs(x - 74) > 3 or z > -30 then
					expect.equal(bloqueio(modelo, cf, Vector3.new(x, 3.6, z), Vector3.new(2, 5, 2)), nil)
				end
			end
		end
		-- os caminhos de trás e da esquina também ficam livres
		for _, trilha in A.TRILHAS do
			for _, p in trilha do
				expect.equal(bloqueio(modelo, cf, Vector3.new(p[1], 3.6, p[2]), Vector3.new(3, 5, 3)), nil)
				expect.truthy(A.atePiso(p[1], p[2]) < 0)
			end
		end
		for _, q in A.ARVORES do
			expect.truthy(A.dentro(q[2], q[3]) and A.atePiso(q[2], q[3]) > 1)
		end
		local jatos, mesas, paineis = 0, 0, 0
		for _, p in modelo:GetDescendants() do
			expect.truthy(not p:IsA("SurfaceGui") and p.Name ~= "Porta" and p.Name ~= "Telhado")
			jatos += if p.Name == "Bico" then 1 else 0
			mesas += if p.Name == "Tabuleiro" then 1 else 0
			paineis += if p.Name == "Painel" then 1 else 0
			-- nada sólido passa da beira da área
			if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Calcadao" and p.Name ~= "Pavimento" then
				local l = cf:PointToObjectSpace(p.Position)
				expect.truthy(A.dentro(l.X, l.Z))
			end
		end
		expect.equal(jatos, 20)
		expect.equal(mesas, #A.MESAS)
		expect.equal(paineis, #A.PAINEIS)
		modelo:Destroy()
	end)

	t.test("Igreja: 30 lugares, altar, sino e 5 vagas, com os corredores livres e sem texto", function()
		local A = Igreja
		local alvo = lote("igreja", "servico", 0, A.LARGURA, A.FUNDO)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf * CFrame.new(A.NAVE[1], 0, A.NAVE[2] + A.RECUO)
		local lugares, sinos, vagas, noivos = 0, 0, 0, 0
		for _, p in modelo:GetDescendants() do
			expect.truthy(not p:IsA("SurfaceGui"))
			lugares += if p.Name == "Assento" then 1 else 0
			sinos += if p.Name == "Badalo" then 1 else 0
			vagas += if p.Name == "vaga" then 1 else 0
			noivos += if p:GetAttribute("noivos") then 1 else 0
			-- nada sólido passa do lote (a guia rebaixada e a entrada vão até a rua)
			if p:IsA("BasePart") and p.CanCollide and p.Name ~= "GuiaRebaixada" then
				local l = alvo.cf:PointToObjectSpace(p.Position)
				expect.truthy(math.abs(l.X) <= A.LARGURA / 2 and l.Z >= -35 and l.Z <= A.FUNDO / 2)
			end
		end
		expect.equal(lugares, A.LUGARES)
		expect.equal(sinos, 1)
		expect.equal(vagas, A.VAGAS)
		expect.equal(noivos, 1)
		local piso, alto = A.PISO + 2.7, A.CORO + 2.7
		livreEm(modelo, cf, {
			porta = Vector3.new(0, piso, 0.7),
			corredor = Vector3.new(0, piso, 20),
			corredor_esquerdo = Vector3.new(-10, piso, 20),
			corredor_direito = Vector3.new(10, piso, 20),
			frente_do_altar = Vector3.new(0, alto, 35),
			atras_do_altar = Vector3.new(0, alto, 42.2),
			porta_lateral = Vector3.new(12.3, piso, 5),
			porta_da_torre = Vector3.new(-12.3, piso, 3.8),
		})
		modelo:Destroy()
	end)

	t.test("lote sem planta não é construído", function()
		local alvo = lote("sem-planta", "servico", 0, 100, 70)
		expect.equal(Predios.montar(alvo, { alvo }, 10), nil)
	end)
end
