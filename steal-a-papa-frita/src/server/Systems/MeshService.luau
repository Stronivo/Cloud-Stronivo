--!strict
-- Loads the generated 3D character models (Config/Papas assetId) once at server
-- start and stores them, normalised, in ReplicatedStorage.PapaMeshes so that
-- PapaModels.build on the server and the client can clone them. A character whose
-- model fails to load keeps the procedural look.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Papas = require(Shared.Config.Papas)
local PapaModels = require(Shared.PapaModels)

local MeshService = {}

local function normalise(source: Instance, id: string): Model?
	local model = Instance.new("Model")
	model.Name = id
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Parent = model
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	if #model:GetChildren() == 0 then
		model:Destroy()
		return nil
	end
	-- Scale to the standard height, then put the bottom-centre at the origin.
	local _, size = model:GetBoundingBox()
	if size.Y <= 0 then
		model:Destroy()
		return nil
	end
	model:ScaleTo(model:GetScale() * PapaModels.HEIGHT / size.Y)
	local box, scaled = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.Position.X, box.Position.Y - scaled.Y / 2, box.Position.Z)
	model:PivotTo(CFrame.identity)
	return model
end

function MeshService.init(_self: any)
	local folder = Instance.new("Folder")
	folder.Name = PapaModels.MESH_FOLDER
	-- Load every model in parallel (one request each), then wait for all of them.
	local pending = 0
	for _, def in Papas.LIST do
		local assetId = def.assetId
		if assetId then
			pending += 1
			task.spawn(function()
				local ok, result = pcall(function()
					return InsertService:LoadAsset(assetId)
				end)
				if ok and result then
					local model = normalise(result, def.id)
					if model then
						model.Parent = folder
					end
					result:Destroy()
				else
					warn(
						`[MeshService] {def.id}: model {assetId} did not load ({result}); using the procedural look`
					)
				end
				pending -= 1
			end)
		end
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 20 do
		task.wait(0.05)
	end
	folder.Parent = ReplicatedStorage
end

return MeshService
