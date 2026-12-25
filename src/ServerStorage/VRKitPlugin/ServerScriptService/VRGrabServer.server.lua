local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("VRGrab")

local held = {}

local function release(root)
	held[root] = nil
	root:SetAttribute("Held", nil)
	task.delay(3, function()
		if not held[root] and root:IsDescendantOf(workspace) and not root.Anchored then
			root:SetNetworkOwnershipAuto()
		end
	end)
end

remote.OnServerInvoke = function(player, action, part)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return false
	end
	local root = part.AssemblyRootPart
	if action == "release" then
		if held[root] == player then release(root) end
		return true
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if action ~= "grab" or not hrp or held[root] or root.Anchored then return false end
	if not CollectionService:HasTag(part, "Grabbable") then return false end
	if (part.Position - hrp.Position).Magnitude > 15 then return false end
	held[root] = player
	root:SetAttribute("Held", player.UserId)
	root:SetNetworkOwner(player)
	return true
end

Players.PlayerRemoving:Connect(function(player)
	for root, owner in held do
		if owner == player then release(root) end
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterRemoving:Connect(function()
		for root, owner in held do
			if owner == player then release(root) end
		end
	end)
end)
