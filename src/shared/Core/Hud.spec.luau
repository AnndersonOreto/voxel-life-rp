--!strict
-- Testes das regras da HUD: medidas, conta das barras, destaque dos avisos e a pilha deles.

local Hud = require(script.Parent.Hud)
local Style = require(script.Parent.Parent.Style)

return function(t)
	local expect = t.expect

	t.describe("Hud.scale", function()
		-- Na tela de referência a HUD tem o tamanho do desenho.
		t.test("vale 1 na tela de referência", function()
			expect.equal(Hud.scale(Hud.PC, Vector2.new(1396, 779)), 1)
			expect.equal(Hud.scale(Hud.TOUCH, Vector2.new(844, 390)), 1)
		end)

		-- O lado mais apertado manda, para nada sair da tela.
		t.test("cresce e diminui pelo lado mais apertado, com limites", function()
			expect.equal(Hud.scale(Hud.PC, Vector2.new(1745, 779)), 1)
			expect.equal(Hud.scale(Hud.PC, Vector2.new(3840, 2160)), 1.4)
			expect.equal(Hud.scale(Hud.PC, Vector2.new(640, 360)), 0.6)
			expect.equal(Hud.scale(Hud.TOUCH, Vector2.new(480, 200)), 0.8)
		end)

		-- Celular em pé: a referência vira junto.
		t.test("em pé usa a referência em pé", function()
			expect.equal(Hud.scale(Hud.TOUCH, Vector2.new(390, 844)), 1)
		end)
	end)

	t.describe("Hud.bar", function()
		-- Cheia é 1, no máximo que for.
		t.test("enche conforme o máximo", function()
			expect.equal((Hud.bar({ value = 72 })), 0.72)
			expect.equal((Hud.bar({ value = 80, max = 160 })), 0.5)
			expect.equal((Hud.bar({ value = 500 })), 1)
			expect.equal((Hud.bar({ value = -3 })), 0)
		end)

		-- O risco só aparece dentro da barra.
		t.test("põe o risco no lugar", function()
			local _, mark = Hud.bar({ value = 150, max = 160, mark = 100 })
			expect.equal(mark, 0.625)
			local _, full = Hud.bar({ value = 100, max = 100, mark = 100 })
			expect.equal(full, nil)
			local _, none = Hud.bar({ value = 50 })
			expect.equal(none, nil)
		end)

		-- Valor quebrado não quebra a tela.
		t.test("aguenta valores inválidos", function()
			expect.equal((Hud.bar({ value = 0 / 0 })), 0)
			expect.equal((Hud.bar({ value = 10, max = 0 })), 0)
		end)
	end)

	t.describe("Hud.stars", function()
		-- Sempre de 0 a 5, sem fração.
		t.test("fica entre 0 e 5", function()
			expect.equal(Hud.stars(3.9), 3)
			expect.equal(Hud.stars(9), 5)
			expect.equal(Hud.stars(-1), 0)
			expect.equal(Hud.stars(nil), 0)
		end)
	end)

	t.describe("Hud.rich", function()
		-- Entre asteriscos, na cor de destaque.
		t.test("destaca o que está entre asteriscos", function()
			expect.equal(
				string.lower(Hud.rich("Vá até a *Agência*.")),
				'vá até a <font color="#ff9cb4">agência</font>.'
			)
		end)

		-- Um nome não consegue virar marcação.
		t.test("escapa marcação no texto", function()
			expect.equal(Hud.rich("<b>&"), "&lt;b&gt;&amp;")
		end)
	end)

	t.describe("Hud.edge", function()
		-- 0 graus é em cima, no sentido do relógio.
		t.test("anda pela borda do retângulo", function()
			local size = Vector2.new(240, 134)
			expect.equal(math.round(Hud.edge(0, size).Y), -67)
			expect.equal(math.round(Hud.edge(90, size).X), 120)
			expect.equal(math.round(Hud.edge(180, size).Y), 67)
			local diagonal = Hud.edge(45, size)
			expect.equal(math.round(diagonal.X), 67)
			expect.equal(math.round(diagonal.Y), -67)
		end)
	end)

	t.describe("Hud.checkLabel", function()
		-- Lugar, texto e tempo conferidos antes de mandar.
		t.test("recusa aviso mal feito", function()
			expect.equal(Hud.checkLabel("baixo", "oi"), nil)
			expect.equal(Hud.checkLabel("centro", "oi", { sub = "x", seconds = 3 }), nil)
			expect.truthy(Hud.checkLabel("topo", "oi"))
			expect.truthy(Hud.checkLabel("baixo", ""))
			expect.truthy(Hud.checkLabel("baixo", "oi", { seconds = 0 }))
			expect.truthy(Hud.checkLabel("baixo", "oi", { seconds = 9999 }))
			expect.equal(Hud.checkLabel("baixo", "oi", { sound = "erro", accent = "espera" }), nil)
			expect.truthy(Hud.checkLabel("baixo", "oi", { sound = "buzina" }))
			expect.truthy(Hud.checkLabel("baixo", "oi", { accent = "burro_quando_foge" }))
		end)
	end)

	t.describe("Hud.labels", function()
		-- O mais novo aparece; quando sai, o anterior volta.
		t.test("volta para o aviso anterior", function()
			local labels = Hud.labels()
			labels.set("baixo", "Taxi", "Leve o passageiro")
			labels.set("baixo", "Policia", "Pare o carro")
			expect.equal((labels.top("baixo") :: any).text, "Pare o carro")
			expect.equal(labels.clear("baixo", "Policia"), true)
			expect.equal((labels.top("baixo") :: any).text, "Leve o passageiro")
			expect.equal(labels.top("centro"), nil)
		end)

		-- O tempo de um aviso antigo não apaga o novo do mesmo dono.
		t.test("o tempo do aviso antigo não apaga o novo", function()
			local labels = Hud.labels()
			local old = labels.set("centro", "Taxi", "A")
			labels.set("centro", "Taxi", "B")
			expect.equal(labels.clear("centro", "Taxi", old), false)
			expect.equal((labels.top("centro") :: any).text, "B")
		end)

		t.test("o destaque sai na cor pedida", function()
			expect.contains(Hud.rich("falta *9:02*", "espera"), Style.Colors.espera:ToHex())
			expect.contains(Hud.rich("vá à *Agência*"), Style.Colors.vida:ToHex())
		end)
	end)
end
