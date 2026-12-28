--!strict
-- As profissões da cidade (VOX-47): seção, nível exigido e salário por hora ativa, do mapa mental
-- do dono. O nome vem do texto core.job.<id>, a cor de Shared/Jobs e a descrição de
-- jobs.about.<id>. Nível e salário são o padrão: o valor que vale é o do Config do módulo, que o
-- dono muda ao vivo.
--
-- Uma profissão desta lista só abre vaga quando o módulo dela chama Jobs.define (Server).

local Catalog = {}

export type Job = {
	id: string,
	group: string, -- honest, government, criminal ou vip
	level: number,
	salary: number,
	salaryMax: number?, -- o maior, quando muda com o cargo
	extra: boolean?, -- ganha além do salário (texto jobs.extra.<id>)
	study: boolean?, -- pede diploma
	vip: boolean?,
}

Catalog.GROUPS = { "honest", "government", "criminal", "vip" }

local LIST: { Job } = {
	{ id = "desempregado", group = "honest", level = 0, salary = 0 },
	{ id = "pescador", group = "honest", level = 0, salary = 100, extra = true },
	{ id = "lenhador", group = "honest", level = 0, salary = 150, extra = true },
	{ id = "fazendeiro", group = "honest", level = 1, salary = 200, extra = true },
	{ id = "transportador", group = "honest", level = 1, salary = 250, extra = true },
	{ id = "taxista", group = "honest", level = 2, salary = 350, extra = true },
	{ id = "mecanico", group = "honest", level = 3, salary = 400, extra = true },
	{ id = "minerador", group = "honest", level = 4, salary = 450, extra = true },
	{ id = "maquinista", group = "honest", level = 5, salary = 600, extra = true },
	{ id = "promoter", group = "honest", level = 6, salary = 700 },
	{ id = "medico", group = "honest", level = 10, salary = 1200 },
	{ id = "jornalista", group = "honest", level = 12, salary = 1000 },
	{ id = "advogado", group = "honest", level = 17, salary = 2100, extra = true, study = true },
	{ id = "professor", group = "honest", level = 25, salary = 0, extra = true, study = true },
	{ id = "aposentado", group = "honest", level = 100, salary = 10000 },
	{ id = "policial", group = "government", level = 8, salary = 850, salaryMax = 8200, extra = true },
	{
		id = "politico",
		group = "government",
		level = 35,
		salary = 2250,
		salaryMax = 10000,
		extra = true,
		study = true,
	},
	{ id = "contrabandista", group = "criminal", level = 9, salary = 0, extra = true },
	{ id = "assaltante", group = "criminal", level = 13, salary = 0, extra = true },
	{ id = "assassino", group = "criminal", level = 21, salary = 0, extra = true },
	{ id = "piloto", group = "vip", level = 3, salary = 1750, extra = true, vip = true },
}
Catalog.LIST = LIST

local byId: { [string]: Job } = {}
local ids: { string } = {}
for _, job in LIST do
	byId[job.id] = job
	table.insert(ids, job.id)
end
Catalog.IDS = ids

function Catalog.get(id: any): Job?
	return byId[id]
end

-- "pescador" -> "salaryPescador": a chave do Config com o salário (ou o nível, "level").
function Catalog.configKey(kind: string, id: string): string
	return kind .. string.upper(string.sub(id, 1, 1)) .. string.sub(id, 2)
end

return Catalog
