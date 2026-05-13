local ScreenGui = script.Parent

local ObjectForceBox = ScreenGui.ObjForce
local CarForceBox = ScreenGui.CarForce

local StartButton = ScreenGui.Start
local StopButton = ScreenGui.Stop
local ResetButton = ScreenGui.Reset

local ObjectDistance = ScreenGui.DisObj
local CarDistance = ScreenGui.DisCar

local Pressure1 = ScreenGui.P1
local Pressure2 = ScreenGui.P2
local Force2 = ScreenGui.F2

local Remote = game.ReplicatedStorage:WaitForChild("SimulationData")

local CarBillboard = workspace.Car.Chassis.FloorPanel.Amount.TextLabel
local ObjectBillboard = workspace.Cube.Amount.TextLabel

local RunService = game:GetService("RunService")

local SmallArea = 3
local LargeArea = 10
local AreaRatio = LargeArea / SmallArea

local IsRunning = false

local PlatformDown = workspace:WaitForChild("PlatformDown")
local PlatformUp = workspace:WaitForChild("PlatformUp")

local OriginalDownY = PlatformDown.Position.Y
local OriginalUpY = PlatformUp.Position.Y

local function GetNumber(Text)
	return tonumber(Text:gsub("%D", "")) or 0
end

local function FormatBox(Box)
	Box:GetPropertyChangedSignal("Text"):Connect(function()
		local Number = Box.Text:gsub("%D", "")
		Box.Text = Number .. "N"
	end)
end

local function UpdatePressure()
	local Force1 = GetNumber(ObjectForceBox.Text)
	local Weight = GetNumber(CarForceBox.Text)
	local ResultForce = Force1 * AreaRatio

	Pressure1.Text = string.format(
		"P1 = F1 / A1 = %dN / %dm² = %.2f Pa",
		Force1,
		SmallArea,
		Force1 / SmallArea
	)

	Pressure2.Text = string.format(
		"P2 = W / A2 = %dN / %dm² = %.2f Pa",
		Weight,
		LargeArea,
		Weight / LargeArea
	)

	Force2.Text = string.format(
		"F2 = F1 × (A2/A1) = %dN × (%dm²/%dm²) = %.0fN",
		Force1,
		LargeArea,
		SmallArea,
		ResultForce
	)
end

FormatBox(ObjectForceBox)
FormatBox(CarForceBox)

ObjectForceBox:GetPropertyChangedSignal("Text"):Connect(UpdatePressure)
CarForceBox:GetPropertyChangedSignal("Text"):Connect(UpdatePressure)

UpdatePressure()

task.spawn(function()
	while true do
		task.wait()

		CarBillboard.Text = CarForceBox.Text
		ObjectBillboard.Text = ObjectForceBox.Text
	end
end)

RunService.Heartbeat:Connect(function()
	if not IsRunning then
		return
	end

	local DownDistance = OriginalDownY - PlatformDown.Position.Y
	local UpDistance = PlatformUp.Position.Y - OriginalUpY

	ObjectDistance.Text = string.format("d1 = %.2fm", DownDistance)
	CarDistance.Text = string.format("d2 = %.2fm", UpDistance)
end)

StartButton.MouseButton1Click:Connect(function()
	local ObjectForce = GetNumber(ObjectForceBox.Text)
	local CarForce = GetNumber(CarForceBox.Text)

	local LiftForce = ObjectForce * AreaRatio
	local MinimumForce = math.ceil(CarForce / AreaRatio)

	IsRunning = true

	Remote:FireServer("Start", {
		ObjWeight = ObjectForce,
		CarWeight = CarForce,
		MinObjForce = MinimumForce,
		CanLift = LiftForce >= CarForce
	})
end)

StopButton.MouseButton1Click:Connect(function()
	IsRunning = false
	Remote:FireServer("Stop")
end)

ResetButton.MouseButton1Click:Connect(function()
	IsRunning = false

	ObjectDistance.Text = "d1 = 0.00m"
	CarDistance.Text = "d2 = 0.00m"

	Remote:FireServer("Reset")

	task.wait(0.2)

	OriginalDownY = PlatformDown.Position.Y
	OriginalUpY = PlatformUp.Position.Y
end)
