--!strict
-- Runway approach strobes: at night, the parts inside a model tagged "LuzSequencial" flash one
-- after another, in the order of their "Ordem" attribute (1 = first). The parts are Neon and
-- stay invisible (Transparency 1) when off. Works with streaming: the list is rebuilt whenever
-- something inside the model comes or goes.

local CollectionService = game:GetService("CollectionService")

local Sequence = {}

Sequence.TAG = "LuzSequencial"
Sequence.PERIOD = 1.1 -- seconds from one run to the next
Sequence.STEP = 0.034 -- seconds each light stays on

type Run = { byOrder: { [number]: BasePart }, last: number, lit: BasePart?, dirty: boolean }

local runs: { [Instance]: Run } = {}

-- Which light is on at time t (0 = none: the pause between two runs).
function Sequence.index(t: number, count: number): number
	local i = math.floor((t % Sequence.PERIOD) / Sequence.STEP) + 1
	return if i <= count then i else 0
end

local function rebuild(model: Instance, run: Run)
	run.byOrder = {}
	run.last = 0
	run.dirty = false
	for _, item in model:GetDescendants() do
		local order = item:GetAttribute("Ordem")
		if item:IsA("BasePart") and type(order) == "number" then
			run.byOrder[order] = item
			run.last = math.max(run.last, order)
		end
	end
end

local function light(run: Run, part: BasePart?)
	if run.lit == part then
		return
	end
	if run.lit then
		run.lit.Transparency = 1
	end
	if part then
		part.Transparency = 0
	end
	run.lit = part
end

function Sequence.step(isNight: boolean, now: number)
	for model, run in runs do
		if run.dirty then
			rebuild(model, run)
		end
		light(run, if isNight then run.byOrder[Sequence.index(now, run.last)] else nil)
	end
end

function Sequence.start()
	local function add(model: Instance)
		if runs[model] then
			return
		end
		local run: Run = { byOrder = {}, last = 0, lit = nil, dirty = true }
		runs[model] = run
		local function changed()
			run.dirty = true
		end
		model.DescendantAdded:Connect(changed)
		model.DescendantRemoving:Connect(changed)
	end
	for _, model in CollectionService:GetTagged(Sequence.TAG) do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal(Sequence.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Sequence.TAG):Connect(function(model: Instance)
		runs[model] = nil
	end)
end

return Sequence
