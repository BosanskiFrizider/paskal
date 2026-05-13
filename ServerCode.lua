local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remote = ReplicatedStorage:WaitForChild("SimulationData")

local PlatformDown = workspace:WaitForChild("PlatformDown")
local PlatformUp = workspace:WaitForChild("PlatformUp")

local PlatformDownWater = workspace:WaitForChild("PlatformDownWater")
local PlatformUpWater = workspace:WaitForChild("PlatformUpWater")

local Car = workspace:WaitForChild("Car")
local Cube = workspace:WaitForChild("Cube")

local CarSet = workspace:WaitForChild("CarSet")
local CubeSet = workspace:WaitForChild("CubeSet")

local SmallArea = 3
local LargeArea = 10
local AreaRatio = LargeArea / SmallArea

local MinHeight = 0
local MaxHeight = 10

local IsRunning = false
local ObjectWeight = 0
local VehicleWeight = 0

local DownDistance = 0
local UpDistance = 0

local Original = {
	DownPosition = PlatformDown.Position,
	UpPosition = PlatformUp.Position,

	DownWaterSize = PlatformDownWater.Size,
	DownWaterPosition = PlatformDownWater.Position,

	UpWaterSize = PlatformUpWater.Size,
	UpWaterPosition = PlatformUpWater.Position,
}

local DownLimit = Original.DownPosition.Y - MinHeight
local UpLimit = MaxHeight - Original.UpPosition.Y

local function MoveDown(DeltaTime)
	local Force = ObjectWeight - (VehicleWeight / AreaRatio)

	if Force <= 0 then
		return 0
	end

	if DownDistance >= DownLimit then
		return 0
	end

	local WaterSize = PlatformDownWater.Size

	if WaterSize.Y <= 0.2 then
		return 0
	end

	local Speed = math.clamp(Force * 0.01, 0.01, 2)
	local Move = math.min(Speed * DeltaTime, DownLimit - DownDistance)

	local NewHeight = math.max(0.2, WaterSize.Y - Move)
	local ActualMove = WaterSize.Y - NewHeight

	if ActualMove <= 0 then
		return 0
	end

	DownDistance += ActualMove

	PlatformDown.Position -= Vector3.new(0, ActualMove, 0)

	PlatformDownWater.Size = Vector3.new(
		WaterSize.X,
		NewHeight,
		WaterSize.Z
	)

	PlatformDownWater.Position -= Vector3.new(0, ActualMove / 2, 0)

	return ActualMove
end

local function MoveUp(DownMove)
	local LiftForce = ObjectWeight * AreaRatio

	if LiftForce <= VehicleWeight then
		return
	end

	local TargetHeight = (DownDistance / DownLimit) * UpLimit
	local Remaining = TargetHeight - UpDistance

	if Remaining <= 0 then
		return
	end

	local UpMove = math.min(
		DownMove * (UpLimit / DownLimit),
		Remaining
	)

	UpDistance += UpMove

	PlatformUp.Position += Vector3.new(0, UpMove, 0)

	local WaterSize = PlatformUpWater.Size

	PlatformUpWater.Size = Vector3.new(
		WaterSize.X,
		WaterSize.Y + UpMove,
		WaterSize.Z
	)

	PlatformUpWater.Position += Vector3.new(0, UpMove / 2, 0)
end

local function ResetSimulation()
	IsRunning = false

	DownDistance = 0
	UpDistance = 0

	PlatformDown.Position = Original.DownPosition
	PlatformUp.Position = Original.UpPosition

	PlatformDownWater.Size = Original.DownWaterSize
	PlatformDownWater.Position = Original.DownWaterPosition

	PlatformUpWater.Size = Original.UpWaterSize
	PlatformUpWater.Position = Original.UpWaterPosition

	if Car.PrimaryPart then
		Car:PivotTo(CarSet.CFrame)
	end

	if Cube:IsA("Model") then
		Cube:PivotTo(CubeSet.CFrame)
	else
		Cube.Position = CubeSet.Position
	end
end

RunService.Heartbeat:Connect(function(DeltaTime)
	if not IsRunning then
		return
	end

	local DownMove = MoveDown(DeltaTime)

	if DownMove > 0 then
		MoveUp(DownMove)
	end
end)

Remote.OnServerEvent:Connect(function(Player, Action, Data)
	if Action == "Start" then
		IsRunning = true

		ObjectWeight = tonumber(Data.ObjWeight) or 0
		VehicleWeight = tonumber(Data.CarWeight) or 0

	elseif Action == "Stop" then
		IsRunning = false

	elseif Action == "Reset" then
		ResetSimulation()
	end
end)
