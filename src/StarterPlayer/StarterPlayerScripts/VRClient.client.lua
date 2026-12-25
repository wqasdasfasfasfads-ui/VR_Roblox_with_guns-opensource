local VRService = game:GetService("VRService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

if not VRService.VREnabled then return end

local player = Players.LocalPlayer
local remote = RS:WaitForChild("VRGrab")
local input = RS:WaitForChild("VRInput")

local function makeHand(userCFrame, action)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 0.5
	p.Color = Color3.fromRGB(0, 170, 255)
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Parent = workspace
	return {part = p, id = userCFrame, velocity = Vector3.zero, action = input:WaitForChild(action)}
end

local hands = {
	makeHand(Enum.UserCFrame.LeftHand, "GrabLeft"),
	makeHand(Enum.UserCFrame.RightHand, "GrabRight"),
}

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	for _, hand in hands do
		local cf = VRService:GetUserCFrame(hand.id)
		local world = camera.CFrame * (cf.Rotation + cf.Position * camera.HeadScale)
		hand.velocity = hand.velocity:Lerp((world.Position - hand.part.Position) / dt, 0.4)
		hand.part.CFrame = world
		if hand.grab then
			hand.grab.position.Position = world.Position
			hand.grab.orientation.CFrame = world.Rotation
		end
	end
end)

local Reload = require(script.Parent:WaitForChild("VRReload"))
Reload.start(hands)

local function drop(hand)
	Reload.release(hand)
	local grab = hand.grab
	if not grab then return end
	hand.grab = nil
	for _, item in grab.items do item:Destroy() end
	if grab.root.Parent then
		grab.root.AssemblyLinearVelocity = hand.velocity * (if grab.root.Name == "Grenade" then 1.8 else 1)
		remote:InvokeServer("release", grab.root)
	end
end

local function take(hand)
	if hand.grab or hand.busy then return end
	local other = if hand == hands[1] then hands[2] else hands[1]
	local held = other.grab and other.grab.root
	if held and held.Name == "Grenade" then
		local pin = held:FindFirstChild("Pin")
		if pin and (pin.Position - hand.part.Position).Magnitude < 1 then
			RS:WaitForChild("VRPin"):FireServer(held)
			return
		end
	end
	if Reload.press(hand, if hand == hands[1] then hands[2] else hands[1]) then return end
	local nearest, best = nil, 2
	for _, part in CollectionService:GetTagged("Grabbable") do
		if part:IsDescendantOf(workspace) then
			local localPos = part.CFrame:PointToObjectSpace(hand.part.Position)
			local half = part.Size / 2
			local closest = part.CFrame:PointToWorldSpace(localPos:Max(-half):Min(half))
			local distance = (closest - hand.part.Position).Magnitude
			if distance < best then nearest, best = part, distance end
		end
	end
	if not nearest then return end

	hand.busy = true
	local ok = remote:InvokeServer("grab", nearest)
	hand.busy = false
	if not ok then return end
	local root = nearest.AssemblyRootPart
	if not hand.action:GetState() then
		remote:InvokeServer("release", root)
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.CFrame = if root.Name == "Handle" then CFrame.identity else root.CFrame:ToObjectSpace(hand.part.CFrame)
	attachment.Parent = root

	local position = Instance.new("AlignPosition")
	position.Mode = Enum.PositionAlignmentMode.OneAttachment
	position.Attachment0 = attachment
	position.Position = hand.part.Position
	position.MaxForce = 100000
	position.Responsiveness = 100
	position.Parent = root

	local orientation = Instance.new("AlignOrientation")
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.CFrame = hand.part.CFrame.Rotation
	orientation.MaxTorque = 100000
	orientation.Responsiveness = 100
	orientation.Parent = root

	local items = {attachment, position, orientation}

	for _, body in player.Character:GetDescendants() do
		if body:IsA("BasePart") then
			for _, piece in root:GetConnectedParts(true) do
				local nc = Instance.new("NoCollisionConstraint")
				nc.Part0, nc.Part1 = body, piece
				nc.Parent = root
				table.insert(items, nc)
			end
		end
	end

	hand.grab = {root = root, position = position, orientation = orientation, items = items}
end

for _, hand in hands do
	hand.action.Pressed:Connect(function() take(hand) end)
	hand.action.Released:Connect(function() drop(hand) end)
end

local shoot = RS:WaitForChild("VRShoot")
for i, name in {"FireLeft", "FireRight"} do
	local hand, action = hands[i], input:WaitForChild(name)
	action.Pressed:Connect(function()
		repeat
			local root = hand.grab and hand.grab.root
			if not root or root.Name ~= "Handle" then return end
			shoot:FireServer(root)
			task.wait(root.Parent.Name == "Rifle" and 0.11 or 1)
		until root.Parent.Name ~= "Rifle" or not action:GetState()
	end)
end

player.CharacterRemoving:Connect(function()
	for _, hand in hands do drop(hand) end
end)
