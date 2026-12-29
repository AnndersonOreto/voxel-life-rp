--!strict
-- Runtime do Hospital no cliente: a tela e a câmera de quem desmaiou, e o balcão dos planos. O tempo, a
-- conta e onde o corpo está quem decide é o servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chart = require(script.Chart)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Plans = require(script.Plans)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local View = require(script.View)

local Hospital = {}

local STEP_SECONDS = 0.1
local FADE = 0.35
local NEAR_STUDS = 4 -- o corpo já chegou na maca
local LATE_SECONDS = 8 -- não chegou: mostra a tela assim mesmo

type State = { phase: string, till: number, report: any, bed: CFrame?, plan: string, uses: number }

local state: State = { phase = "", till = 0, report = {}, plan = "", uses = 0 }

local function minus(seconds: number): string
	return `-{Text.clock(seconds)}`
end

-- As linhas do prontuário.
local function rowsOf(ctx: Types.Context, report: any): { Chart.Row }
	-- O que ele pagou ou perdeu vai com o sinal: -$300.
	local function paid(amount: number): string
		return Text.money(ctx.language(), if amount > 0 then -amount else 0)
	end
	local rows: { Chart.Row } = { { name = ctx.text("hospital.chart.total"), value = Text.clock(report.total or 0) } }
	for _, cut in report.cuts or {} do
		table.insert(rows, {
			name = ctx.text(`hospital.chart.cut.{cut.id}`),
			value = minus(cut.seconds),
			look = "gain",
		})
	end
	local bill, lost = report.bill or 0, report.lost or 0
	table.insert(rows, {
		name = ctx.text("hospital.chart.bill"),
		value = paid(bill),
		look = if bill > 0 then "loss" else "gain",
	})
	if report.uses then
		table.insert(rows, {
			name = ctx.text("hospital.chart.uses"),
			value = ctx.text("hospital.chart.uses.left", { uses = report.uses, most = report.most }),
		})
	else
		table.insert(rows, {
			name = ctx.text("hospital.chart.noPlan"),
			value = ctx.text("hospital.chart.noPlan.value"),
		})
	end
	table.insert(rows, {
		name = ctx.text("hospital.chart.lost"),
		short = ctx.text("hospital.chart.lost.short"),
		value = paid(lost),
		look = if lost > 0 then "loss" else nil,
	})
	return rows
end

function Hospital.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local chart = Chart.new(me:WaitForChild("PlayerGui"), me.UserId)
	local plans = Plans.start(ctx, function()
		return state.plan, state.uses
	end)
	-- Desmaiado, as teclas das janelas não fazem nada.
	local keys = Keys.context("VoxelDesmaiado", { Enabled = false, Priority = 3000, Sink = true })
	Keys.bind(keys, "Nada", {
		Enum.KeyCode.E,
		Enum.KeyCode.ButtonX,
		Enum.KeyCode.X,
		Enum.KeyCode.DPadUp,
		Enum.KeyCode.G,
		Enum.KeyCode.ButtonY,
	}, function() end)
	Keys.mount(keys)

	local shown = "" -- a fase que a tela mostra
	local since = 0
	local leaveView: (() -> ())? = nil
	local arrived = false

	local function left(): number
		return math.max(0, state.till - workspace:GetServerTimeNow())
	end

	local function stay() end

	local function fill()
		if shown == "bed" and arrived then
			chart.show(ctx.text("hospital.out"), ctx.text("hospital.out.bed"), false)
			chart.setChart({
				name = me.DisplayName,
				title = ctx.text("hospital.chart"),
				state = ctx.text("hospital.chart.state"),
				leave = ctx.text("hospital.chart.leave"),
				rows = rowsOf(ctx, state.report),
			})
		end
	end

	local function enter(phase: string)
		local before = shown
		shown, since, arrived = phase, os.clock(), false
		if phase == "" then
			if before ~= "" then
				chart.curtain(true, 0)
				if leaveView then
					leaveView()
					leaveView = nil
				end
				chart.hide()
				keys.Enabled = false
				ctx.hud.cover(nil)
				ctx.interact.window(nil)
				task.delay(0.15, function()
					if shown == "" then
						chart.curtain(false, FADE * 2)
					end
				end)
			end
			return
		end
		plans.close()
		keys.Enabled = true
		ctx.hud.cover(stay, true)
		ctx.interact.window(stay)
		if phase == "bed" then
			chart.curtain(true, 0)
			chart.hide()
		end
	end

	local function step()
		if shown == "down" then
			chart.show(
				ctx.text("hospital.out"),
				ctx.text("hospital.out.down", { seconds = math.max(1, math.ceil(left())) }),
				true
			)
			if left() <= FADE then
				chart.curtain(true, FADE)
			end
		elseif shown == "bed" then
			chart.setTime(Text.clock(math.ceil(left())))
			if arrived then
				return
			end
			local bed = state.bed
			local character = me.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if bed and character and root and (root.Position - bed.Position).Magnitude < NEAR_STUDS then
				arrived = true
				leaveView = View.open(bed)
			elseif os.clock() - since > LATE_SECONDS then
				arrived = true
			end
			if arrived then
				fill()
				chart.curtain(false, FADE * 2)
			end
		end
	end

	ctx.net:on("State", function(sent: State)
		local before = state.phase
		state = sent
		if sent.phase ~= before then
			enter(sent.phase)
		end
		step()
		plans.render()
	end)
	ctx.languageChanged:Connect(fill)

	while true do
		task.wait(STEP_SECONDS)
		if shown ~= "" then
			step()
		end
	end
end

return Hospital
