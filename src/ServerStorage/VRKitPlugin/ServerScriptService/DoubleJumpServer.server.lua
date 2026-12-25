local event = game:GetService("ReplicatedStorage"):WaitForChild("DoubleJumpEvent")

event.OnServerEvent:Connect(function(player)
	event:FireAllClients(player)
end)
