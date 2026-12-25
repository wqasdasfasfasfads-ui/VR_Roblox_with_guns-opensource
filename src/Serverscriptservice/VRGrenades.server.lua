-- Гранати: взяти рукою, кинути (відпустити) -> вибух через Fuse секунд
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")

local tableTop = workspace:WaitForChild("GunTable")
local npcs = workspace:WaitForChild("NPCs")

local RS = game:GetService("ReplicatedStorage")
local pinEvent = RS:FindFirstChild("VRPin") or Instance.new("RemoteEvent")
pinEvent.Name = "VRPin"
pinEvent.Parent = RS

pinEvent.OnServerEvent:Connect(function(player, body)
	if typeof(body) ~= "Instance" or not body:IsA("BasePart") or body.Name ~= "Grenade" then return end
	if body:GetAttribute("Held") ~= player.UserId then return end
	local pin = body:FindFirstChild("Pin")
	if not pin then return end
	body:SetAttribute("Armed", true)
	pin.Name = "PulledPin"
	pin.PinWeld:Destroy()
	pin.Parent = workspace
	Debris:AddItem(pin, 5)
end)

local function detail(body, name, size, offset, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = body.CFrame * offset
	p.Color = color
	p.Material = Enum.Material.Metal
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = body, p
	w.Parent = p
	p.Parent = body
	return p
end

local function particles(parent, color, size, speed, life, count)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new(size, size * 2.5)
	e.Transparency = NumberSequence.new(0.2, 1)
	e.Speed = NumberRange.new(speed / 3, speed)
	e.Lifetime = NumberRange.new(life / 2, life)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Enabled = false
	e.Parent = parent
	e:Emit(count)
end

local function effects(pos)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
	p.Size = Vector3.one
	p.Position = pos
	p.Parent = workspace
	local sound = Instance.new("Sound")
	sound.SoundId = script:GetAttribute("ExplosionSound")
	sound.Volume = 2
	sound.RollOffMaxDistance = 400
	sound.Parent = p
	sound:Play()
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 80)
	light.Range, light.Brightness = 30, 8
	light.Parent = p
	Debris:AddItem(light, 0.15)
	task.wait() -- щоб клієнти отримали деталь до часток
	particles(p, Color3.fromRGB(255, 190, 80), 0.25, 60, 0.6, 60) -- іскри
	particles(p, Color3.fromRGB(70, 65, 60), 2, 18, 3, 40) -- дим і пил
	Debris:AddItem(p, 5)
end

local function covered(npc, pos)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {npcs}
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(pos + Vector3.yAxis * 0.5, npc:GetPivot().Position - pos - Vector3.yAxis * 0.5, rp)
	return hit ~= nil and hit.Instance.Anchored
end

local function explode(pos)
	local radius = script:GetAttribute("Radius")
	task.spawn(effects, pos)
	local boom = Instance.new("Explosion")
	boom.Visible = false
	boom.Position = pos
	boom.BlastRadius = radius
	boom.BlastPressure = 0 -- гравців не чіпає
	boom.DestroyJointRadiusPercent = 0
	boom.Parent = workspace
	for _, npc in npcs:GetChildren() do
		local hum = npc:IsA("Model") and npc:FindFirstChildOfClass("Humanoid")
		local offset = if hum then npc:GetPivot().Position - pos else Vector3.zero
		if hum and offset.Magnitude <= radius and not covered(npc, pos) then
			hum.Health = 0
			local torso = npc:FindFirstChild("UpperTorso")
			if torso then
				torso:ApplyImpulse((offset.Unit + Vector3.yAxis) * torso.AssemblyMass * 40)
			end
		end
	end
end

local function spawnGrenade(index)
	local body = Instance.new("Part")
	body.Name = "Grenade"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * 0.7
	body.Color = Color3.fromRGB(60, 90, 45)
	body.Material = Enum.Material.Metal
	body.CustomPhysicalProperties = PhysicalProperties.new(2, 1, 0.2)
	local top = tableTop.Position.Y + tableTop.Size.Y / 2
	local home = Vector3.new(tableTop.Position.X, top + 0.4, tableTop.Position.Z + 2.6 + index * 1.2)
	body.Position = home

	local dark = Color3.fromRGB(45, 62, 35)
	body.Position = home
	local upright = CFrame.Angles(0, 0, math.rad(90))
	detail(body, "Band", Vector3.new(0.07, 0.72, 0.72), upright, dark, Enum.PartType.Cylinder)
	detail(body, "Stripe", Vector3.new(0.05, 0.62, 0.62), CFrame.new(0, 0.18, 0) * upright, Color3.fromRGB(230, 190, 30), Enum.PartType.Cylinder)
	detail(body, "Neck", Vector3.new(0.18, 0.28, 0.28), CFrame.new(0, 0.4, 0) * upright, Color3.fromRGB(90, 90, 85), Enum.PartType.Cylinder)
	detail(body, "Lever", Vector3.new(0.06, 0.55, 0.14), CFrame.new(-0.34, 0.27, 0) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(110, 110, 100))

	local cap = Instance.new("Part")
	cap.Size = Vector3.new(0.25, 0.25, 0.25)
	cap.Color = Color3.fromRGB(180, 180, 180)
	cap.CanCollide = false
	cap.Massless = true
	cap.Position = home + Vector3.new(0, 0.45, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, cap
	weld.Parent = body
	cap.Parent = body

	local pin = Instance.new("Part")
	pin.Name = "Pin"
	pin.Shape = Enum.PartType.Cylinder
	pin.Size = Vector3.new(0.08, 0.3, 0.3)
	pin.Color = Color3.fromRGB(255, 200, 0)
	pin.Material = Enum.Material.Metal
	pin.CanCollide = false
	pin.CanQuery = false
	pin.Massless = true
	pin.Position = home + Vector3.new(0.3, 0.45, 0)
	local pinWeld = Instance.new("WeldConstraint")
	pinWeld.Name = "PinWeld"
	pinWeld.Part0, pinWeld.Part1 = body, pin
	pinWeld.Parent = pin
	pin.Parent = body

	CollectionService:AddTag(body, "Grabbable")
	body.Parent = workspace

	local wasHeld, armed, done = false, false, false
	local function respawn()
		if done then return end
		done = true
		body:Destroy()
		task.delay(script:GetAttribute("RespawnTime"), spawnGrenade, index)
	end

	body:GetAttributeChangedSignal("Held"):Connect(function()
		if body:GetAttribute("Held") then
			wasHeld = true
		elseif wasHeld and not armed and body:GetAttribute("Armed") then
			armed = true
			local lever = body:FindFirstChild("Lever")
			if lever then
				lever.WeldConstraint:Destroy()
				lever.Parent = workspace
				lever.Massless, lever.CanCollide = false, true
				lever.AssemblyLinearVelocity = body.AssemblyLinearVelocity + Vector3.new(math.random(-6, 6), 12, math.random(-6, 6))
				lever.AssemblyAngularVelocity = Vector3.new(20, 5, 25)
				Debris:AddItem(lever, 5)
			end
			local click = Instance.new("Sound")
			click.SoundId = "rbxasset://sounds/clickfast.wav"
			click.Volume = 1.5
			click.Parent = body
			click:Play()
									task.delay(script:GetAttribute("Fuse"), function()
				if done then return end
				explode(body.Position)
				respawn()
			end)
		end
	end)

	task.spawn(function()
		while not done do
			task.wait(0.5)
			if not done and (not body.Parent or body.Position.Y < -20) then respawn() end
		end
	end)
end

for i = 1, script:GetAttribute("Count") do
	spawnGrenade(i)
end
