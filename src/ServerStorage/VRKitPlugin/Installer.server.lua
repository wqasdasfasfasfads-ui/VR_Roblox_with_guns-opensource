if not plugin then return end

local History = game:GetService("ChangeHistoryService")
local button = plugin:CreateToolbar("VR Kit"):CreateButton("VRKitInstall", "Встановити VR Kit у гру", "", "Встановити")
button.ClickableWhenViewportHidden = true

button.Click:Connect(function()
	button:SetActive(false)
	if game:GetService("RunService"):IsRunning() then
		warn("VR Kit: спочатку зупини гру")
		return
	end
	local recording = History:TryBeginRecording("VR Kit")
	local ok, err = pcall(require(script.Parent.Install), script.Parent)
	if recording then
		History:FinishRecording(recording, ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
	end
	if ok then print("VR Kit встановлено") else warn("VR Kit: " .. tostring(err)) end
end)
