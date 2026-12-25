local CS = game:GetService("CollectionService")

return function(pkg)
	local SS = game:GetService("ServerStorage")
	local targets = {
		Workspace = workspace,
		ReplicatedStorage = game:GetService("ReplicatedStorage"),
		ServerScriptService = game:GetService("ServerScriptService"),
		StarterPlayerScripts = game:GetService("StarterPlayer").StarterPlayerScripts,
		StarterCharacterScripts = game:GetService("StarterPlayer").StarterCharacterScripts,
		Lighting = game:GetService("Lighting"),
	}
	local old = {
		Workspace = {"VRDemo"},
		ReplicatedStorage = {"JumpPlatform", "VRKitTemplates"},
		ServerScriptService = {"DoubleJump - Server"},
		StarterPlayerScripts = {"HideHeadwear"},
	}
	local record = {added = {}, moved = {}, cameraMode = game.StarterPlayer.CameraMode}
	local backup = Instance.new("Folder")
	backup.Name = "VRKitBackup"
	record.backup = backup

	for folderName, target in targets do
		local names = {}
		for _, x in pkg[folderName]:GetChildren() do names[x.Name] = true end
		for _, n in old[folderName] or {} do names[n] = true end
		for _, x in target:GetChildren() do
			if names[x.Name] then
				table.insert(record.moved, {x, target})
				x.Parent = backup
			end
		end
	end
	if #record.moved > 0 then backup.Parent = SS end

	local spawnAt = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if not spawnAt then
		for _, x in pkg.Optional:GetChildren() do
			if not workspace:FindFirstChild(x.Name) then
				local c = x:Clone()
				c.Parent = workspace
				table.insert(record.added, c)
			end
		end
	end

	for folderName, target in targets do
		for _, x in pkg[folderName]:GetChildren() do
			local c = x:Clone()
			if c:IsA("BaseScript") then c.Enabled = true end
			if folderName == "Workspace" and spawnAt then
				local delta = spawnAt.Position - pkg.Optional.SpawnLocation.Position
				for _, p in c:GetDescendants() do
					if p:IsA("BasePart") then p.CFrame += delta end
				end
			end
			c.Parent = target
			table.insert(record.added, c)
		end
	end

	game.StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	return record
end
