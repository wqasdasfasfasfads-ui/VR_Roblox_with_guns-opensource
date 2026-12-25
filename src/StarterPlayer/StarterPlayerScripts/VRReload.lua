local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local VRService = game:GetService("VRService")
local Debris = game:GetService("Debris")
local Config = require(game.ReplicatedStorage:WaitForChild("GunConfig"))
local remote = game.ReplicatedStorage:WaitForChild("VRReload")

local M = {}
local REACH = 0.5

local function gunOf(hand)
	local root = hand and hand.grab and hand.grab.root
	if root and root:GetAttribute("Gun") then return root, Config[root:GetAttribute("Gun")] end
end

local function pouchCFrame()
	local cam = workspace.CurrentCamera
	local head = VRService:GetUserCFrame(Enum.UserCFrame.Head)
	local world = cam.CFrame * (head.Rotation + head.Position * cam.HeadScale)
	local look = world.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or -Vector3.zAxis
	local flat = CFrame.lookAt(world.Position, world.Position + look)
	return flat * CFrame.new(Vector3.new(-1, -2, -0.5) * cam.HeadScale)
end

local function atBelt(pos)
	return (pouchCFrame().Position - pos).Magnitude < 1.6 * workspace.CurrentCamera.HeadScale
end

-- цівка дробовика: вистачає схопити будь-де вздовж неї, а не в одну точку
local function nearPump(handle, pos)
	local p = handle.CFrame:PointToObjectSpace(pos)
	local closest = Vector3.new(0, 0.05, math.clamp(p.Z, -2.5, -1.1))
	return (p - closest).Magnitude
end

local function ghost(handle, c)
	local p
	if c.shells then
		p = Instance.new("Part")
		p.Size = Vector3.new(0.14, 0.14, 0.32) p.Color = Color3.fromRGB(180, 40, 40)
	else
		p = handle.Parent:FindFirstChild(c.mag or "Magazine"):Clone()
		for _, x in p:GetChildren() do
			if x:IsA("JointInstance") or x:IsA("WeldConstraint") then x:Destroy() end
		end
		p.Transparency = 0
	end
	p.Anchored = true p.CanCollide = false p.CanQuery = false
	p.Parent = workspace
	return p
end

local function drop(p)
	p.Anchored = false p.CanCollide = true
	Debris:AddItem(p, 6)
end

-- повертає true, якщо натискання пішло на перезарядку
function M.press(hand, other)
	local handle, c = gunOf(other)
	if not handle then return false end
	local pos = hand.part.Position
	local toRack = (handle.CFrame:PointToWorldSpace(c.rack) - pos).Magnitude
	local toWell = (handle.CFrame:PointToWorldSpace(c.well) - pos).Magnitude
	if c.shells then toRack = nearPump(handle, pos) end

	if not c.shells and handle:GetAttribute("HasMag") and toWell < REACH and toWell <= toRack then
		hand.item = {part = ghost(handle, c), handle = handle, fresh = false, start = pos}
		remote:FireServer("pull", handle)
		return true
	end
	if toRack < (c.shells and 0.8 or REACH) then
		local z = handle.CFrame:PointToObjectSpace(pos).Z
		hand.rack = {handle = handle, z = z, far = z, pulled = false}
		return true
	end
	if atBelt(pos) then
		hand.item = {part = ghost(handle, c), handle = handle, fresh = true}
		return true
	end
	return false
end

function M.release(hand)
	if hand.item then drop(hand.item.part) hand.item = nil end
	if hand.rack then
		-- пістолет і гвинтівка: відтягнув і відпустив
		local r = hand.rack
		local c = Config[r.handle:GetAttribute("Gun")]
		if r.pulled and not c.pump then remote:FireServer("rack", r.handle) end
		hand.rack = nil
	end
end

function M.start(hands)
	local pouch = Instance.new("Part")
	pouch.Name = "AmmoPouch" pouch.Size = Vector3.new(0.6, 0.45, 0.35)
	pouch.Color = Color3.fromRGB(70, 82, 50) pouch.Material = Enum.Material.Fabric
	pouch.Anchored = true pouch.CanCollide = false pouch.CanQuery = false
	pouch.Parent = workspace

	-- видимі руки: копії кистей аватара на місці контролерів
	local player = game:GetService("Players").LocalPlayer
	local gloves = {}
	local function glove(i)
		if gloves[i] then return gloves[i] end
		local char = player.Character
		local src = char and char:FindFirstChild(i == 1 and "LeftHand" or "RightHand")
		if not src then return nil end
		local g = src:Clone()
		for _, x in g:GetChildren() do
			if not x:IsA("SurfaceAppearance") then x:Destroy() end
		end
		g.Name = "VRGlove" g.Transparency = 0 g.LocalTransparencyModifier = 0
		g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false
		g.Parent = workspace
		gloves[i] = g
		return g
	end
	RunService.RenderStepped:Connect(function()
		local offsets = {}
		pouch.CFrame = pouchCFrame()
		for i, hand in hands do
			local g = glove(i)
			if g then g.CFrame = hand.part.CFrame * CFrame.Angles(math.rad(90), 0, 0) end
			hand.part.Transparency = g and 1 or 0
		end
		for _, hand in hands do
			local item, rack = hand.item, hand.rack
			if item then
				local c = Config[item.handle:GetAttribute("Gun")]
				item.part.CFrame = hand.part.CFrame
				local d = (item.handle.CFrame:PointToWorldSpace(c.well) - hand.part.Position).Magnitude
				if item.fresh and d < (c.shells and 0.75 or REACH * 0.8) then
					remote:FireServer(c.shells and "shell" or "insert", item.handle)
					item.part:Destroy()
					hand.item = nil
				end
			end
			if rack then
				local c = Config[rack.handle:GetAttribute("Gun")]
				local z = rack.handle.CFrame:PointToObjectSpace(hand.part.Position).Z
				-- відлік від найпереднішої точки руки, щоб помпа не "збивалась"
				if not rack.pulled then rack.z = math.min(rack.z, z) end
				local back = math.clamp(z - rack.z, 0, 0.4)
				offsets[rack.handle] = back
				if not rack.pulled and back > (c.pump and 0.2 or 0.28) then
					rack.pulled = true
					rack.far = z
				end
				-- помпа і болт: назад і вперед
				if c.pump and rack.pulled then
					rack.far = math.max(rack.far, z)
					if rack.far - z > 0.15 then
						remote:FireServer("rack", rack.handle)
						rack.pulled = false
						rack.z = z
					end
				end
			end
		end
		for _, handle in CollectionService:GetTagged("Grabbable") do
			local c = handle.Parent and Config[handle:GetAttribute("Gun") or ""]
			local s = c and c.slide and handle.Parent:FindFirstChild(c.slide)
			local w = s and s:FindFirstChild("SlideWeld")
			if w then
				local back = offsets[handle] or 0
				-- пістолет порожній: затвор лишається відтягнутим
				if c.auto and handle:GetAttribute("Chamber") == 0 and handle:GetAttribute("Rounds") == 0 then
					back = math.max(back, 0.25)
				end
				w.C0 = CFrame.new(0, 0, back) * w:GetAttribute("Base")
			end
		end
	end)
end

return M
