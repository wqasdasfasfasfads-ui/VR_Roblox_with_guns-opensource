local Debris = game:GetService("Debris")
local Config = require(game.ReplicatedStorage.GunConfig)
local M = {}

local function magPart(model)
	local c = Config[model.Name]
	if c.shells then return nil end
	return model:FindFirstChild(c.mag or "Magazine")
end

function M.setup(model)
	local c, handle = Config[model.Name], model.PrimaryPart
	if not c.shells and not c.mag then
		local p = Instance.new("Part")
		p.Name = "Magazine" p.Size = Vector3.new(0.23, 0.6, 0.3)
		p.Color = Color3.fromRGB(35, 35, 38) p.Material = Enum.Material.Metal
		p.CanCollide = false p.Massless = true
		p.CFrame = handle.CFrame * CFrame.new(c.well)
		p.Parent = model
		local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = p w.Parent = p
	end
	if c.slide then
		local s = model[c.slide]
		for _, x in s:GetChildren() do if x:IsA("WeldConstraint") then x:Destroy() end end
		local w = Instance.new("Weld")
		w.Name = "SlideWeld" w.Part0 = handle w.Part1 = s
		w.C0 = handle.CFrame:ToObjectSpace(s.CFrame)
		w:SetAttribute("Base", w.C0)
		w.Parent = s
	end
	handle:SetAttribute("Gun", model.Name)
	handle:SetAttribute("Rounds", c.cap)
	handle:SetAttribute("HasMag", true)
	handle:SetAttribute("Chamber", 1)
	handle:SetAttribute("Spent", false)
end

local function eject(handle, live)
	local shell = handle:GetAttribute("Gun") == "Shotgun"
	local p = Instance.new("Part")
	p.Name = "Casing" p.Shape = Enum.PartType.Cylinder
	p.Size = shell and Vector3.new(0.3, 0.14, 0.14) or Vector3.new(0.18, 0.06, 0.06)
	p.Color = shell and Color3.fromRGB(180, 40, 40) or Color3.fromRGB(215, 170, 70)
	p.Material = Enum.Material.Metal
	p.CanQuery = false p.CanTouch = false
	-- стріляна гільза коротша за цілий патрон
	if not live then p.Size *= Vector3.new(0.75, 1, 1) end
	p.CFrame = handle.CFrame * CFrame.new(0.25, 0.35, -0.3) * CFrame.Angles(0, math.rad(90), 0)
	p.AssemblyLinearVelocity = handle.CFrame:VectorToWorldSpace(Vector3.new(9, 6, 2))
	p.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-20, 20), 10)
	p.Parent = workspace
	Debris:AddItem(p, 8)
end

function M.fire(handle)
	if handle:GetAttribute("Chamber") ~= 1 then return false end
	local c = Config[handle:GetAttribute("Gun")]
	handle:SetAttribute("Chamber", 0)
	if c.auto then
		eject(handle, false)
		if handle:GetAttribute("HasMag") and handle:GetAttribute("Rounds") > 0 then
			handle:SetAttribute("Rounds", handle:GetAttribute("Rounds") - 1)
			handle:SetAttribute("Chamber", 1)
		end
	else
		handle:SetAttribute("Spent", true)
	end
	return true
end

function M.action(model, action, rounds)
	local handle = model.PrimaryPart
	local c = Config[model.Name]
	local mag = magPart(model)
	if action == "pull" and not c.shells and handle:GetAttribute("HasMag") then
		handle:SetAttribute("HasMag", false)
		handle:SetAttribute("Rounds", 0)
		mag.Transparency = 1
	elseif action == "insert" and not c.shells then
		handle:SetAttribute("HasMag", true)
		handle:SetAttribute("Rounds", c.cap)
		mag.Transparency = 0
	elseif action == "shell" and c.shells and handle:GetAttribute("Rounds") < c.cap then
		handle:SetAttribute("Rounds", handle:GetAttribute("Rounds") + 1)
	elseif action == "rack" then
		if handle:GetAttribute("Chamber") == 1 then
			eject(handle, true)
		elseif handle:GetAttribute("Spent") then
			eject(handle, false)
		end
		handle:SetAttribute("Spent", false)
		handle:SetAttribute("Chamber", 0)
		if handle:GetAttribute("HasMag") and handle:GetAttribute("Rounds") > 0 then
			handle:SetAttribute("Rounds", handle:GetAttribute("Rounds") - 1)
			handle:SetAttribute("Chamber", 1)
		end
	end
end

return M
