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
	local p = game.ReplicatedStorage.VRKitTemplates[shell and "ShellCasing" or "Casing"]:Clone()
	p.Name = "Casing"
	p.Anchored = false
	p.CanCollide = true
	p.CanQuery = false p.CanTouch = false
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
