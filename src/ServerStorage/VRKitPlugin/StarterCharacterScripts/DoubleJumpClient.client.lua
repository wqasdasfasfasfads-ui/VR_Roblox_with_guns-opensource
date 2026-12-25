local RS = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
local tween = game:GetService("TweenService")

local player = game:GetService("Players").LocalPlayer
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local settings = require(RS:WaitForChild("DoubleJumpSettings"))
local event = RS:WaitForChild("DoubleJumpEvent")
local oriPlatform = RS:WaitForChild("VRKitTemplates"):WaitForChild("JumpPlatform")

if #settings.WhiteList > 0 and not table.find(settings.WhiteList, player.UserId) then return end

local function jumpEffect(jumpingChar)
	local root = jumpingChar and jumpingChar.PrimaryPart
	if not root then return end
	local platform = oriPlatform:Clone()
	platform.CFrame = (root.CFrame - Vector3.new(0, hum.HipHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	platform.Parent = workspace
	tween:Create(platform, TweenInfo.new(0.5), {Size = Vector3.new(0.2, 10, 10)}):Play()
	tween:Create(platform, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Transparency = 1}):Play()
	local decal = platform:FindFirstChildOfClass("Decal")
	if decal then tween:Create(decal, TweenInfo.new(0.5), {Transparency = 1}):Play() end
	task.wait(0.8)
	platform:Destroy()
end

local jumps = 0
local function jump()
	if hum.FloorMaterial ~= Enum.Material.Air or jumps >= settings.ExtraJumps then return end
	jumps += 1
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	event:FireServer()
	jumpEffect(char)
end

hum.StateChanged:Connect(function(_, state)
	if state == Enum.HumanoidStateType.Landed then jumps = 0 end
end)

local connections = {}
table.insert(connections, uis.InputBegan:Connect(function(key)
	if key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonA then jump() end
end))

if uis.TouchEnabled then
	task.spawn(function()
		local gui = player:WaitForChild("PlayerGui"):WaitForChild("TouchGui", 10)
		local frame = gui and gui:WaitForChild("TouchControlFrame", 10)
		local button = frame and frame:WaitForChild("JumpButton", 10)
		if button then table.insert(connections, button.MouseButton1Down:Connect(jump)) end
	end)
end

table.insert(connections, event.OnClientEvent:Connect(function(other)
	if other ~= player then jumpEffect(other.Character) end
end))

script.Destroying:Connect(function()
	for _, c in connections do c:Disconnect() end
end)
