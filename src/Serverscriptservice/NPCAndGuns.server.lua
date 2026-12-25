local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ev = game.ReplicatedStorage.VRShoot

local Reload = require(script.Parent.GunReload)
local stats = {
	Pistol = {dmg = 25, rate = 0.3, mag = 12, reload = 1.2, n = 1, spread = 1},
	Shotgun = {dmg = 14, rate = 0.9, mag = 6, reload = 2.2, n = 8, spread = 5},
	Rifle = {dmg = 20, rate = 0.11, mag = 30, reload = 2, n = 1, spread = 2},
	Sniper = {dmg = 100, rate = 1.4, mag = 5, reload = 2.5, n = 1, spread = 0},
}
local npcs = Instance.new("Folder") npcs.Name = "NPCs" npcs.Parent = workspace
local fx = Instance.new("Folder") fx.Name = "Fx" fx.Parent = workspace
local spawnAt = workspace.SpawnLocation.Position
local center = Vector3.new(spawnAt.X, 0, spawnAt.Z - 35)
local purple = Color3.fromRGB(140, 30, 200)

local table_ = Instance.new("Part")
table_.Name = "GunTable" table_.Anchored = true table_.Size = Vector3.new(4, 3, 14)
table_.Position = Vector3.new(spawnAt.X + 9, 1.5, spawnAt.Z)
table_.Material = Enum.Material.WoodPlanks table_.Color = Color3.fromRGB(150, 112, 70)
table_.Parent = workspace
local guns = {}
for i, name in {"Pistol", "Shotgun", "Sniper"} do
	local m = game.ServerStorage.VRGuns[name]:Clone()
	local home = CFrame.new(table_.Position + Vector3.new(0, 1.8, (i - 2.5) * 3.2)) * CFrame.Angles(0, math.rad(90), math.rad(90))
	m:PivotTo(home)
	m.Parent = workspace
	Reload.setup(m)
	guns[m.PrimaryPart] = {model = m, home = home, last = 0}
end

local function disc(pos, d)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder p.Size = Vector3.new(0.04, d, d)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	p.Color = purple p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
	p.Parent = fx
	Debris:AddItem(p, 30)
end

local function loose(j)
	if j:IsA("Motor6D") and j.Enabled then
		local a0 = Instance.new("Attachment") a0.CFrame = j.C0 a0.Parent = j.Part0
		local a1 = Instance.new("Attachment") a1.CFrame = j.C1 a1.Parent = j.Part1
		local bs = Instance.new("BallSocketConstraint")
		bs.Attachment0 = a0 bs.Attachment1 = a1 bs.LimitsEnabled = true bs.UpperAngle = 60
		bs.Parent = j.Part0
		j.Enabled = false
	elseif j:IsA("AnimationConstraint") then
		j.Enabled = false
	end
end

local function ragdoll(m)
	if m:GetAttribute("down") then return end
	m:SetAttribute("down", true)
	for _, j in m:GetDescendants() do
		if j:IsA("BallSocketConstraint") then j.Enabled = true elseif j.Name ~= "Root" then loose(j) end
	end
	local hrp, lower = m.HumanoidRootPart, m.LowerTorso
	local w = Instance.new("WeldConstraint") w.Part0 = hrp w.Part1 = lower w.Parent = hrp
	hrp.CanCollide = false
	for _, x in m:GetChildren() do
		if x:IsA("BasePart") and x ~= hrp then x.CanCollide = true end
	end
	m.Humanoid.PlatformStand = true
	m.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

local function relax(m)
	for _, x in m:GetDescendants() do
		if x.Name == "react" then x:Destroy() end
	end
end

local function reach(m, side, part, at)
	local a = Instance.new("Attachment") a.Name = "react" a.Position = at a.Parent = part
	local c = Instance.new("IKControl") c.Name = "react"
	c.Type = Enum.IKControlType.Position
	c.ChainRoot = m:FindFirstChild(side .. "UpperArm")
	c.EndEffector = m:FindFirstChild(side .. "Hand")
	c.Target = a c.SmoothTime = 0.12
	c.Parent = m.Humanoid
end

local function crawl(m, from)
	local torso, hum = m.UpperTorso, m.Humanoid
	local att = Instance.new("Attachment") att.Parent = torso
	local go = Instance.new("LinearVelocity")
	go.Attachment0 = att go.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	go.PrimaryTangentAxis = Vector3.xAxis go.SecondaryTangentAxis = Vector3.zAxis
	go.RelativeTo = Enum.ActuatorRelativeTo.World go.MaxForce = 2500 go.Parent = torso
	task.spawn(function()
		local t = 0
		while m.Parent and hum.Health > 0 do
			t += task.wait(0.1)
			local away = (torso.Position - from) * Vector3.new(1, 0, 1)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
			go.Enabled = not m.HumanoidRootPart:GetAttribute("Held")
			go.PlaneVelocity = Vector2.new(away.X, away.Z) * (0.6 + math.max(0, math.sin(t * 5)) * 3)
		end
		go:Destroy()
	end)
end

local function flee(m, from)
	m:SetAttribute("till", os.clock() + 9)
	if m:GetAttribute("running") then return end
	m:SetAttribute("running", true)
	local hum, root = m.Humanoid, m.HumanoidRootPart
	task.spawn(function()
		while m.Parent and hum.Health > 0 and not m:GetAttribute("down") and os.clock() < m:GetAttribute("till") do
			hum.WalkSpeed = m:GetAttribute("limp") and 5 or 18
			local away = (root.Position - from) * Vector3.new(1, 0, 1)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
			local to = root.Position + CFrame.Angles(0, math.rad(math.random(-35, 35)), 0) * away * 25
			if (to - center).Magnitude > 80 then to = center + Vector3.new(math.random(-50, 50), 0, math.random(-50, 50)) end
			hum:MoveTo(to)
			task.wait(0.7)
		end
		if m.Parent then
			m:SetAttribute("running", nil)
			hum.WalkSpeed = m:GetAttribute("limp") and 3 or 8
		end
	end)
end

local function spawnNpc()
	local d = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(214, 214, 218)
	d.HeadColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin
	d.TorsoColor = Color3.fromRGB(182, 160, 220)
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	end)
	if not ok then warn(m) return end
	local names = {"Nabil", "Oleh", "Marko", "Ivan", "Sam", "Leo", "Artem", "Max"}
	m.Name = names[math.random(#names)]
	for _, x in m:GetDescendants() do
		if x:IsA("Decal") then x:Destroy() elseif x:IsA("BasePart") then x.Material = Enum.Material.SmoothPlastic end
	end
	m:PivotTo(CFrame.new(center + Vector3.new(math.random(-30, 30), 4, math.random(-20, 20))))
	m.Parent = npcs
	for _, n in {"UpperTorso", "LowerTorso", "Head"} do m[n]:AddTag("Grabbable") end
	local hum, root = m.Humanoid, m.HumanoidRootPart
	hum.WalkSpeed = 8 hum.BreakJointsOnDeath = false hum.RequiresNeck = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m:SetAttribute("blood", 100)
	m:SetAttribute("bleed", 0)
	local anim = Instance.new("Animation") anim.AnimationId = "rbxassetid://507777826"
	local walk = hum:WaitForChild("Animator"):LoadAnimation(anim)
	walk.Looped = true
	hum.Running:Connect(function(s)
		if s > 1 then if not walk.IsPlaying then walk:Play() end else walk:Stop() end
	end)
	hum.Died:Connect(function()
		relax(m) ragdoll(m)
		task.delay(8, spawnNpc)
		Debris:AddItem(m, 25)
	end)
	task.spawn(function()
		local nextWalk = 0
		while m.Parent and hum.Health > 0 do
			task.wait(0.4)
			local held = root:GetAttribute("Held")
			if not m:GetAttribute("down") then
				hum.PlatformStand = held ~= nil
				if not held and os.clock() > nextWalk and not m:GetAttribute("running") and not m:GetAttribute("scared") then
					nextWalk = os.clock() + math.random(2, 5)
					hum:MoveTo(center + Vector3.new(math.random(-50, 50), 0, math.random(-40, 40)))
				end
			end
			local blood = m:GetAttribute("blood")
			if m:GetAttribute("bleed") > 0 then
				blood -= m:GetAttribute("bleed") * 0.4
				m:SetAttribute("blood", blood)
				local t = m:FindFirstChild("LowerTorso")
				if t and t.Position.Y < 3 then disc(Vector3.new(t.Position.X, 0.05 + math.random() / 100, t.Position.Z), math.random(10, 30) / 10) end
				if blood <= 40 then hum.Health = 0 end
			end
			if m:GetPivot().Position.Y < -30 then hum.Health = 0 m:Destroy() task.delay(8, spawnNpc) end
		end
	end)
end

local function scare(m, from)
	local hum, root = m.Humanoid, m.HumanoidRootPart
	if hum.Health <= 0 or m:GetAttribute("scared") or m:GetAttribute("down") or root:GetAttribute("Held") then return end
	m:SetAttribute("scared", true)
	hum:MoveTo(root.Position)
	root.CFrame = CFrame.lookAt(root.Position, Vector3.new(from.X, root.Position.Y, from.Z))
	reach(m, "Left", m.Head, Vector3.new(-0.35, -0.1, -1))
	reach(m, "Right", m.Head, Vector3.new(0.35, 0.2, -1))
	task.delay(3, function()
		if not m.Parent or hum.Health <= 0 then return end
		relax(m)
		m:SetAttribute("scared", nil)
		if not m:GetAttribute("down") then flee(m, from) end
	end)
end

local function wound(m, part, pos, dmg, from)
	local hum = m.Humanoid
	for i = 1, 8 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball p.Size = Vector3.one * 0.12 p.Position = pos p.Color = purple
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = fx
		p.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(2, 16), math.random(-12, 12))
		Debris:AddItem(p, 0.8)
	end
	if hum.Health <= 0 then return end
	local n = part.Name
	if n == "Head" then hum.Health = 0 return end
	local rate = if n:find("Torso") then 5 elseif n:find("Upper") then 2.5 else 1
	m:SetAttribute("bleed", m:GetAttribute("bleed") + rate)
	m:SetAttribute("blood", m:GetAttribute("blood") - dmg * 0.25)
	relax(m)
	if n:find("Arm") or n:find("Hand") then
		local side = n:find("^Left") and "Left" or "Right"
		for _, j in m:GetDescendants() do
			local arm = m:FindFirstChild(side .. "UpperArm")
			if (j:IsA("Motor6D") and j.Part1 == arm) or (j:IsA("AnimationConstraint") and j.Attachment1 and j.Attachment1.Parent == arm) then loose(j) end
		end
		if not m:GetAttribute("down") then
			reach(m, side == "Left" and "Right" or "Left", m.UpperTorso, Vector3.new(side == "Left" and -0.8 or 0.8, 0.3, -0.7))
			flee(m, from)
		end
	elseif not m:GetAttribute("down") then
		if n:find("Leg") or n:find("Foot") then m:SetAttribute("limp", true) end
		ragdoll(m)
		crawl(m, from)
	end
end

local function cast(from, dir, gun)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {gun, fx}
	for _, p in Players:GetPlayers() do if p.Character then table.insert(ignore, p.Character) end end
	for _, m in npcs:GetChildren() do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r then table.insert(ignore, r) end
	end
	rp.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, dir * 600, rp)
end

ev.OnServerEvent:Connect(function(plr, handle)
	local g = typeof(handle) == "Instance" and guns[handle]
	if not g or handle:GetAttribute("Held") ~= plr.UserId then return end
	local s = stats[g.model.Name]
	if os.clock() - g.last < s.rate * 0.85 then return end
	g.last = os.clock()
	if not Reload.fire(handle) then return end
	local muzzle = handle.Muzzle.WorldCFrame
	local from = muzzle.Position
	for i = 1, s.n do
		local dir = (muzzle * CFrame.Angles(math.rad((math.random() - 0.5) * s.spread * 2), math.rad((math.random() - 0.5) * s.spread * 2), 0)).LookVector
		local hit = cast(from, dir, g.model)
		local to = hit and hit.Position or from + dir * 600
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.08, 0.08, (to - from).Magnitude) p.CFrame = CFrame.lookAt((from + to) / 2, to)
		p.Color = Color3.fromRGB(255, 220, 120) p.Material = Enum.Material.Neon
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.Parent = fx
		Debris:AddItem(p, 0.05)
		if hit then
			local m = hit.Instance:FindFirstAncestorOfClass("Model")
			if m and m.Parent == npcs then
				wound(m, hit.Instance, hit.Position, s.dmg, from)
			elseif not hit.Instance.Anchored then
				hit.Instance:ApplyImpulse(dir * s.dmg * 3)
			end
		end
	end
	for _, m in npcs:GetChildren() do
		if (m:GetPivot().Position - from).Magnitude < 80 and not m:GetAttribute("down") and not m:GetAttribute("scared") and m.Humanoid.Health > 0 then
			flee(m, from)
		end
	end
end)

game.ReplicatedStorage.VRReload.OnServerEvent:Connect(function(plr, action, handle)
	local g = typeof(handle) == "Instance" and guns[handle]
	if not g or handle:GetAttribute("Held") ~= plr.UserId or type(action) ~= "string" then return end
	Reload.action(g.model, action)
end)

for i = 1, 10 do task.spawn(spawnNpc) end

while task.wait(0.2) do
	for handle, g in guns do
		if handle:GetAttribute("Held") then
			local muzzle = handle.Muzzle.WorldCFrame
			local hit = cast(muzzle.Position, muzzle.LookVector, g.model)
			local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
			if m and m.Parent == npcs and hit.Distance < 80 then scare(m, muzzle.Position) end
		elseif handle.Position.Y < -20 or (handle.Position - g.home.Position).Magnitude > 150 then
			handle.AssemblyLinearVelocity = Vector3.zero
			g.model:PivotTo(g.home)
		end
	end
end
