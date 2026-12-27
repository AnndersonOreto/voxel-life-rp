--!strict
-- Manda uma foto ao Roblox e espera a análise. O Roblox pede, em janelas dele, a permissão da
-- galeria e a confirmação de guardar a foto: só o que está na galeria pode ser enviado.

local CaptureService = game:GetService("CaptureService")

local Upload = {}

local CHECK_SECONDS, LIMIT_SECONDS = 3, 300
local Result = Enum.UploadCaptureResult

-- Por que não deu, em chave de texto.
local PROBLEMS = {
	[Result.NeedPermission] = "voxgram.upload.permission",
	[Result.CaptureModerated] = "voxgram.upload.moderated",
	[Result.CaptureNotInGallery] = "voxgram.upload.permission",
	[Result.UploadQuotaReached] = "voxgram.upload.quota",
} :: { [any]: string }
local OTHER = "voxgram.upload.other"

local function saveAsync(capture: any): boolean
	local thread = coroutine.running()
	local answered = false
	CaptureService:PromptSaveCapturesToGallery({ capture }, function(results: any)
		if answered then
			return
		end
		answered = true
		local saved = false
		for _, ok in results do
			saved = saved or ok == true
		end
		task.spawn(thread, saved)
	end)
	return coroutine.yield()
end

-- O id da imagem, ou nil e a chave do problema.
function Upload.sendAsync(capture: any): (number?, string?)
	local ok, asset, problem = pcall(function(): (number?, string?)
		if not CaptureService:PromptCaptureGalleryPermissionAsync(Enum.CaptureGalleryPermission.ReadAndUpload) then
			return nil, "voxgram.upload.permission"
		end
		if not saveAsync(capture) then
			return nil, "voxgram.upload.permission"
		end
		local result, token = CaptureService:StartUploadCaptureAsync(capture)
		if result ~= Result.Success and result ~= Result.UploadPending then
			return nil, PROBLEMS[result] or OTHER
		end
		local since = os.clock()
		while os.clock() - since < LIMIT_SECONDS do
			local now, id = CaptureService:CheckUploadCaptureStatusAsync(token)
			if now == Result.Success then
				return id, nil
			elseif now ~= Result.UploadPending then
				return nil, PROBLEMS[now] or OTHER
			end
			task.wait(CHECK_SECONDS)
		end
		return nil, OTHER
	end)
	if not ok then
		return nil, OTHER
	end
	return asset, problem
end

return Upload
