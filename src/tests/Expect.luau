--!strict
-- Verificações dos testes. Cada uma lança um erro claro quando falha.
--   t.expect.equal(atual, esperado)        t.expect.deepEqual(atual, esperado)
--   t.expect.truthy(v)  t.expect.falsy(v)  t.expect.near(atual, esperado, tolerancia)
--   t.expect.throws(fn, trecho?)           t.expect.contains(textoOuLista, item)

local function show(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

-- Procura a primeira diferença entre duas tabelas. Devolve o caminho e os dois valores.
local function firstDifference(actual: any, expected: any, path: string): (string?, any, any)
	if actual == expected then
		return nil, nil, nil
	end
	if type(actual) ~= "table" or type(expected) ~= "table" then
		return path, actual, expected
	end
	for key, value in expected do
		local where, a, e = firstDifference(actual[key], value, `{path}.{tostring(key)}`)
		if where then
			return where, a, e
		end
	end
	for key, value in actual do
		if expected[key] == nil then
			return `{path}.{tostring(key)}`, value, nil
		end
	end
	return nil, nil, nil
end

local Expect = {}

function Expect.equal(actual: any, expected: any)
	if actual ~= expected then
		error(`esperado {show(expected)}, recebido {show(actual)}`, 2)
	end
end

function Expect.notEqual(actual: any, unexpected: any)
	if actual == unexpected then
		error(`esperado algo diferente de {show(unexpected)}`, 2)
	end
end

function Expect.deepEqual(actual: any, expected: any)
	local where, a, e = firstDifference(actual, expected, "valor")
	if where then
		error(`diferença em {where}: esperado {show(e)}, recebido {show(a)}`, 2)
	end
end

-- message (opcional) explica o que deu errado, ex.: "Economy.salary sem description".
function Expect.truthy(value: any, message: string?)
	if not value then
		error(message or `esperado verdadeiro, recebido {show(value)}`, 2)
	end
end

function Expect.falsy(value: any, message: string?)
	if value then
		error(message or `esperado falso, recebido {show(value)}`, 2)
	end
end

function Expect.near(actual: any, expected: number, tolerance: number?)
	local limit = tolerance or 1e-6
	if type(actual) ~= "number" or math.abs(actual - expected) > limit then
		error(`esperado {show(expected)} (± {limit}), recebido {show(actual)}`, 2)
	end
end

-- Confere que fn lança erro. Com "trecho", confere também que a mensagem contém o trecho.
function Expect.throws(fn: () -> ...any, fragment: string?): string
	local ok, err = pcall(fn)
	if ok then
		error("esperado um erro, mas a função terminou normalmente", 2)
	end
	local message = tostring(err)
	if fragment and not string.find(message, fragment, 1, true) then
		error(`o erro não contém {show(fragment)}: {message}`, 2)
	end
	return message
end

function Expect.contains(container: any, item: any)
	if type(container) == "string" then
		if not string.find(container, tostring(item), 1, true) then
			error(`{show(container)} não contém {show(item)}`, 2)
		end
	elseif type(container) == "table" then
		if not table.find(container, item) then
			error(`a lista não contém {show(item)}`, 2)
		end
	else
		error(`contains() aceita texto ou lista, recebeu {typeof(container)}`, 2)
	end
end

return table.freeze(Expect)
