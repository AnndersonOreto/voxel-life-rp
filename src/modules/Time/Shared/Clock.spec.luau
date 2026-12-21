--!strict
-- Testes do relógio (Clock) e do visual por hora (Look).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	local expect = t.expect
	local Clock = require(ReplicatedStorage.Modules.Time.Clock)
	local Look = require(ReplicatedStorage.Modules.Time.Look)

	-- O ciclo do Brief: dia das 5h às 21h em 16 min, noite das 21h às 5h em 8 min.
	local CYCLE = { dawn = 5, dusk = 21, dayMinutes = 16, nightMinutes = 8 }

	t.describe("Clock.hourAt", function()
		t.test("o ciclo completo dura 24 minutos", function()
			expect.equal(Clock.length(CYCLE), 24 * 60)
		end)

		t.test("começa no amanhecer e anda 1 hora por minuto", function()
			expect.near(Clock.hourAt(0, 0, CYCLE), 5, 1e-6)
			expect.near(Clock.hourAt(60, 0, CYCLE), 6, 1e-6)
			expect.near(Clock.hourAt(7 * 60, 0, CYCLE), 12, 1e-6)
		end)

		t.test("anoitece em 16 minutos e amanhece de novo em 24", function()
			expect.near(Clock.hourAt(16 * 60, 0, CYCLE), 21, 1e-6)
			expect.near(Clock.hourAt(19 * 60, 0, CYCLE), 0, 1e-6)
			expect.near(Clock.hourAt(24 * 60, 0, CYCLE), 5, 1e-6)
		end)

		t.test("noite mais rápida que o dia quando o ciclo muda", function()
			local cycle = { dawn = 6, dusk = 18, dayMinutes = 12, nightMinutes = 4 }
			-- 12 horas de noite em 4 minutos: 3 horas por minuto.
			expect.near(Clock.hourAt(12 * 60 + 60, 0, cycle), 21, 1e-6)
		end)
	end)

	t.describe("Clock.offsetFor", function()
		t.test("volta a hora pedida, de dia e de noite", function()
			for _, hour in { 0, 3.5, 5, 9.25, 12, 20.99, 21, 23.5 } do
				local now = 1797873000 + hour * 17
				local offset = Clock.offsetFor(hour, now, CYCLE)
				expect.near(Clock.hourAt(now, offset, CYCLE), hour, 1e-4)
			end
		end)

		t.test("depois de mudar, o relógio continua andando", function()
			local now = 1000
			local offset = Clock.offsetFor(20, now, CYCLE)
			expect.near(Clock.hourAt(now + 60, offset, CYCLE), 21, 1e-4)
			expect.near(Clock.hourAt(now + 120, offset, CYCLE), 22, 1e-4)
		end)
	end)

	t.describe("Clock.hour e isNight", function()
		t.test("relógio parado fica na hora parada", function()
			local state = { offset = 0, frozen = true, frozenHour = 22 }
			expect.equal(Clock.hour(state, 0, CYCLE), 22)
			expect.equal(Clock.hour(state, 99999, CYCLE), 22)
		end)

		t.test("noite das 21h às 5h", function()
			expect.falsy(Clock.isNight(5, CYCLE))
			expect.falsy(Clock.isNight(12, CYCLE))
			expect.falsy(Clock.isNight(20.9, CYCLE))
			expect.truthy(Clock.isNight(21, CYCLE))
			expect.truthy(Clock.isNight(0, CYCLE))
			expect.truthy(Clock.isNight(4.9, CYCLE))
		end)
	end)

	t.describe("Clock.sunHour", function()
		t.test("o sol nasce no amanhecer e se põe no anoitecer do jogo", function()
			expect.near(Clock.sunHour(5, CYCLE), 6, 1e-6)
			expect.near(Clock.sunHour(13, CYCLE), 12, 1e-6)
			expect.near(Clock.sunHour(21, CYCLE), 18, 1e-6)
			expect.near(Clock.sunHour(1, CYCLE), 0, 1e-6)
		end)

		t.test("anda sempre para a frente", function()
			local previous = Clock.sunHour(5, CYCLE)
			for step = 1, 239 do
				local value = Clock.sunHour(5 + step / 10, CYCLE)
				local delta = (value - previous) % 24
				expect.truthy(delta > 0 and delta < 0.2, `às {5 + step / 10}h`)
				previous = value
			end
		end)
	end)

	t.describe("Clock.format e parse", function()
		t.test("formata com dois dígitos", function()
			expect.equal(Clock.format(20.5), "20:30")
			expect.equal(Clock.format(5), "05:00")
			expect.equal(Clock.format(24), "00:00")
		end)

		t.test("aceita os jeitos comuns de escrever a hora", function()
			expect.equal(Clock.parse("20"), 20)
			expect.equal(Clock.parse("8"), 8)
			expect.equal(Clock.parse("20:30"), 20.5)
			expect.equal(Clock.parse("20h"), 20)
			expect.equal(Clock.parse("20h30"), 20.5)
			expect.equal(Clock.parse("8,5"), 8.5)
			expect.equal(Clock.parse("8.5"), 8.5)
			expect.equal(Clock.parse("24"), 0)
		end)

		t.test("recusa o que não é hora", function()
			for _, text in { "", "25", "20:60", "abc", "-3", "24:30", "noite" } do
				expect.equal(Clock.parse(text), nil, text)
			end
		end)
	end)

	t.describe("Look.at", function()
		t.test("meio-dia claro e meia-noite escura, mas visível", function()
			local noon, midnight = Look.at(12), Look.at(0)
			expect.truthy(noon.Brightness > midnight.Brightness)
			expect.truthy(midnight.Brightness > 0)
			-- "dá para ver": a luz de fora à noite não chega perto do preto.
			local outdoor = midnight.OutdoorAmbient
			expect.truthy(outdoor.R + outdoor.G + outdoor.B > 0.9)
		end)

		t.test("muda sem saltos entre as horas", function()
			local previous = Look.at(0).Brightness
			for step = 1, 24 * 20 do
				local value = Look.at(step / 20).Brightness
				expect.truthy(math.abs(value - previous) < 0.2, `salto às {step / 20}h`)
				previous = value
			end
		end)

		t.test("os momentos estão em ordem e têm os mesmos campos", function()
			local fields = {}
			for key in Look.KEYS[1].frame do
				table.insert(fields, key)
			end
			for index, key in Look.KEYS do
				if index > 1 then
					expect.truthy(key.hour > Look.KEYS[index - 1].hour)
				end
				for _, field in fields do
					expect.truthy((key.frame :: any)[field] ~= nil, field)
				end
			end
		end)
	end)
end
