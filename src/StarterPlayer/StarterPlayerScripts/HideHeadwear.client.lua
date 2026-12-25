
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")
local player = game:GetService("Players").LocalPlayer

if not VRService.VREnabled then
	VRService:GetPropertyChangedSignal("VREnabled"):Wait()
end

VRService.ControllerModelsEnabled = false


local function hide(x)
	if x:IsA("BasePart") or x:IsA("Decal") then
		x.Transparency = 1
	elseif x:IsA("ParticleEmitter") or x:IsA("Trail") or x:IsA("Beam") then
		x.Enabled = false
	end
end

local function onCharacter(char)
	char.DescendantAdded:Connect(hide)
	for _, x in char:GetDescendants() do hide(x) end
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then onCharacter(player.Character) end

RunService:BindToRenderStep("HideBody", Enum.RenderPriority.Last.Value, function()
	local char = player.Character
	if not char then return end
	for _, x in char:GetDescendants() do
		if x:IsA("BasePart") then x.LocalTransparencyModifier = 1 end
	end
end)
