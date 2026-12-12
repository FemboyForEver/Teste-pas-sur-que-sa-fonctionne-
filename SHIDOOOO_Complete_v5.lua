-- ========= SERVICES =========
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- ========= CONFIG GÉNÉRALE =========
local velocityMult = 0.5      -- puissance boost basique
local velocityMult2 = 0.4     -- puissance frein
local jumpPower = 50          -- puissance saut
local maxMPH = 1000           -- vitesse max pour speed changer
local accelerationMPH = 300   -- accélération MPH/s

local showTouchPedals = UserInputService.TouchEnabled

local function MPHtoStuds(mph)
	return mph / 0.626
end

-- ========= BINDS (MANETTE & CLAVIER) =========
local binds = {
	-- Manette
	boost = Enum.KeyCode.ButtonA,
	accel = Enum.KeyCode.ButtonR2,
	brake = Enum.KeyCode.ButtonB,
	stop  = Enum.KeyCode.ButtonX,
	jump  = Enum.KeyCode.ButtonY,
	flyBoost = Enum.KeyCode.ButtonL1,

	-- Clavier (PC)
	pc_boost = Enum.KeyCode.LeftShift,
	pc_accel = Enum.KeyCode.Z,
	pc_brake = Enum.KeyCode.S,
	pc_stop  = Enum.KeyCode.X,
	pc_jump  = Enum.KeyCode.Space,
	pc_flyBoost = Enum.KeyCode.A
}

-- ========= DÉTECTION UNIVERSELLE DES VÉHICULES =========
local function GetSeat()
	local char = LocalPlayer.Character
	if not char then return nil end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	if not hum or not hum.SeatPart then return nil end
	return hum.SeatPart
end

local function IsPartInCharacter(part, char)
	return char and part:IsDescendantOf(char)
end

local function GetVehicleModel(seat)
	if not seat then return nil end
	local char = LocalPlayer.Character
	local current = seat.Parent
	local bestModel = nil

	while current and current ~= Workspace do
		if current:IsA("Model") and current ~= char then
			bestModel = current
			if current.PrimaryPart or current:FindFirstChildWhichIsA("VehicleSeat", true) then
				break
			end
		end
		current = current.Parent
	end

	return bestModel or seat.Parent
end

local function GetVehicleRoot(seat)
	if not seat then return nil end
	local model = GetVehicleModel(seat)
	if model and model:IsA("Model") and model.PrimaryPart then
		return model.PrimaryPart
	end
	if seat.AssemblyRootPart then
		return seat.AssemblyRootPart
	end
	return seat
end

local function GetVehicleParts(seat)
	local list = {}
	if not seat then return list end
	local char = LocalPlayer.Character
	local model = GetVehicleModel(seat)

	if model then
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") and not IsPartInCharacter(desc, char) then
				table.insert(list, desc)
			end
		end
	end

	if #list == 0 then
		table.insert(list, seat)
	end
	return list
end

local function ApplyImpulseToVehicle(seat, linearDelta, angularDelta)
	local root = GetVehicleRoot(seat)
	if not root then return end

	if linearDelta then
		root.AssemblyLinearVelocity += linearDelta
	end
	if angularDelta then
		root.AssemblyAngularVelocity += angularDelta
	end
end

-- ========= ACTIONS VÉHICULE =========
local accelerating = false
local braking = false

local function Boost()
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end
	root.AssemblyLinearVelocity += root.CFrame.LookVector * (velocityMult * 120)
end

local function Brake()
	accelerating = false
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end
	root.AssemblyLinearVelocity *= math.clamp(1 - velocityMult2, 0, 1)
end

local function Stop()
	accelerating = false
	braking = false
	local seat = GetSeat()
	if not seat then return end
	for _, part in ipairs(GetVehicleParts(seat)) do
		if not part.Anchored then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

local function Jump()
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end
	root.AssemblyLinearVelocity += Vector3.new(0, jumpPower, 0)
end

-- ========= ACCÉLÉRATION PROGRESSIVE / SPEED CHANGER =========
local realisticMode = false

RunService.Heartbeat:Connect(function(dt)
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end

	if braking then
		root.AssemblyLinearVelocity *= math.clamp(1 - (velocityMult2 * 2.5 * dt), 0.1, 1)
	end

	if accelerating then
		if realisticMode then
			local forward = root.CFrame.LookVector
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + forward * (accelerationMPH * dt / 2)
		else
			local targetSpeed = MPHtoStuds(maxMPH)
			local accelStuds = MPHtoStuds(accelerationMPH)
			local forward = root.CFrame.LookVector
			local vel = root.AssemblyLinearVelocity
			local currentSpeed = vel:Dot(forward)
			local newSpeed = math.min(currentSpeed + accelStuds * dt, targetSpeed)
			root.AssemblyLinearVelocity = Vector3.new(
				forward.X * newSpeed,
				vel.Y,
				forward.Z * newSpeed
			)
		end
	end
end)

-- ========= RAYFIELD =========
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
	Name = "SHIDOOOO",
	LoadingTitle = "Chargement...",
	LoadingSubtitle = "by Shido",
	ConfigurationSaving = { Enabled = true, FolderName = "ShidoMenu", FileName = "Config" },
	KeySystem = false
})

-- ========= PAGES =========
local BoostPage = Window:CreateTab("Boost", 4483362458)
local BrakePage = Window:CreateTab("Frein", 4483362458)
local JumpPage = Window:CreateTab("Jump", 4483362458)
local SpeedPage = Window:CreateTab("Speed", 4483362458)

-- ========= SLIDERS =========
BoostPage:CreateSlider({
	Name = "Vehicule Boost",
	Range = {0, 100},
	Increment = 1,
	Suffix = "%",
	CurrentValue = velocityMult * 100,
	Callback = function(v) velocityMult = v / 100 end
})

BrakePage:CreateSlider({
	Name = "brake power",
	Range = {0, 100},
	Increment = 1,
	Suffix = "%",
	CurrentValue = velocityMult2 * 100,
	Callback = function(v) velocityMult2 = v / 100 end
})

JumpPage:CreateSlider({
	Name = "vehicule jump",
	Range = {0, 200},
	Increment = 1,
	Suffix = " stud",
	CurrentValue = jumpPower,
	Callback = function(v) jumpPower = v end
})

SpeedPage:CreateSlider({
	Name = "Max vehicule speed",
	Range = {100, 2000},
	Increment = 50,
	Suffix = " MPH",
	CurrentValue = maxMPH,
	Callback = function(v) maxMPH = v end
})

SpeedPage:CreateSlider({
	Name = "vrum vrum",
	Range = {50, 1000},
	Increment = 50,
	Suffix = " MPH/s",
	CurrentValue = accelerationMPH,
	Callback = function(v) accelerationMPH = v end
})

SpeedPage:CreateToggle({
	Name = "Mode Réaliste",
	CurrentValue = false,
	Callback = function(value) realisticMode = value end
})

-- ========= REBIND SYSTEM (MANETTE & PC) =========
local waitingBind = nil
local rebindButtons = {}

local function startBind(action)
	waitingBind = action
	Rayfield:Notify({
		Title = "Rebind",
		Content = "Appuie sur une touche (Clavier ou Manette)",
		Duration = 3
	})
end

local function getBindText(action, keyGamepad, keyPC)
	return "Changer " .. action .. " (" .. keyGamepad.Name .. " / " .. keyPC.Name .. ")"
end

rebindButtons.boost = BoostPage:CreateButton({
	Name = getBindText("Boost", binds.boost, binds.pc_boost),
	Callback = function() startBind("boost") end
})

rebindButtons.brake = BrakePage:CreateButton({
	Name = getBindText("Frein", binds.brake, binds.pc_brake),
	Callback = function() startBind("brake") end
})

rebindButtons.stop = BrakePage:CreateButton({
	Name = getBindText("Stop", binds.stop, binds.pc_stop),
	Callback = function() startBind("stop") end
})

rebindButtons.jump = JumpPage:CreateButton({
	Name = getBindText("Jump", binds.jump, binds.pc_jump),
	Callback = function() startBind("jump") end
})

rebindButtons.accel = SpeedPage:CreateButton({
	Name = getBindText("Accélération", binds.accel, binds.pc_accel),
	Callback = function() startBind("accel") end
})

-- ========= BOOST DIRECTIONNEL (CAMERA FLY BOOST + LIFT) =========
local flyBoostPower = 180
local flyBoosting = false
local keepVehicleUpright = true
local liftForce = 65
local originalPhysicalProps = nil
local flyGyro = nil

local function StartFlyBoost()
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end

	flyBoosting = true

	if originalPhysicalProps == nil then
		originalPhysicalProps = root.CustomPhysicalProperties
	end

	if originalPhysicalProps then
		root.CustomPhysicalProperties = PhysicalProperties.new(
			originalPhysicalProps.Density,
			0,
			originalPhysicalProps.Elasticity,
			originalPhysicalProps.FrictionWeight,
			originalPhysicalProps.ElasticityWeight
		)
	end

	if keepVehicleUpright and not flyGyro then
		flyGyro = Instance.new("BodyGyro")
		flyGyro.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
		flyGyro.P = 6000
		flyGyro.D = 400
		flyGyro.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(root.Orientation.Y), 0)
		flyGyro.Parent = root
	end

	root.AssemblyLinearVelocity += Vector3.new(0, liftForce, 0)
end

local function StopFlyBoost()
	flyBoosting = false

	local seat = GetSeat()
	local root = seat and GetVehicleRoot(seat)
	if root and originalPhysicalProps then
		root.CustomPhysicalProperties = originalPhysicalProps
	end

	if flyGyro then
		flyGyro:Destroy()
		flyGyro = nil
	end
end

RunService.Heartbeat:Connect(function(dt)
	if not flyBoosting then return end
	local seat = GetSeat()
	local root = seat and GetVehicleRoot(seat)
	if not root then return end

	local camDir = Camera.CFrame.LookVector
	root.AssemblyLinearVelocity += camDir * flyBoostPower * dt
	root.AssemblyLinearVelocity += Vector3.new(0, liftForce * 0.15 * dt, 0)

	if keepVehicleUpright and flyGyro then
		flyGyro.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(root.Orientation.Y), 0)
	end
end)

local DirBoostPage = Window:CreateTab("Boost Directionnel", 4483362458)

DirBoostPage:CreateSlider({
	Name = "fly boost (directionnel)",
	Range = {50, 500},
	Increment = 10,
	Suffix = " Force",
	CurrentValue = flyBoostPower,
	Callback = function(v) flyBoostPower = v end
})

DirBoostPage:CreateToggle({
	Name = "Véhicule toujours droit",
	CurrentValue = true,
	Callback = function(v)
		keepVehicleUpright = v
		if not v and flyGyro then
			flyGyro:Destroy()
			flyGyro = nil
		end
	end
})

rebindButtons.flyBoost = DirBoostPage:CreateButton({
	Name = getBindText("Boost Directionnel", binds.flyBoost, binds.pc_flyBoost),
	Callback = function() startBind("flyBoost") end
})

-- ========= INPUTS (MANETTE & PC) =========
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end

	if waitingBind then
		if input.UserInputType == Enum.UserInputType.Gamepad1 then
			binds[waitingBind] = input.KeyCode
		elseif input.UserInputType == Enum.UserInputType.Keyboard then
			binds["pc_" .. waitingBind] = input.KeyCode
		else
			return
		end

		if rebindButtons[waitingBind] then
			local cleanName = waitingBind:sub(1, 1):upper() .. waitingBind:sub(2)
			rebindButtons[waitingBind]:Set(getBindText(cleanName, binds[waitingBind], binds["pc_" .. waitingBind]))
		end
		waitingBind = nil
		Rayfield:Notify({ Title = "Rebind", Content = "Touche configurée !", Duration = 2 })
		return
	end

	local isGamepad = (input.UserInputType == Enum.UserInputType.Gamepad1)
	local isKeyboard = (input.UserInputType == Enum.UserInputType.Keyboard)

	if (isGamepad and input.KeyCode == binds.boost) or (isKeyboard and input.KeyCode == binds.pc_boost) then
		Boost()
	elseif (isGamepad and input.KeyCode == binds.accel) or (isKeyboard and input.KeyCode == binds.pc_accel) then
		accelerating = true
	elseif (isGamepad and input.KeyCode == binds.brake) or (isKeyboard and input.KeyCode == binds.pc_brake) then
		braking = true
		Brake()
	elseif (isGamepad and input.KeyCode == binds.stop) or (isKeyboard and input.KeyCode == binds.pc_stop) then
		Stop()
	elseif (isGamepad and input.KeyCode == binds.jump) or (isKeyboard and input.KeyCode == binds.pc_jump) then
		Jump()
	elseif (isGamepad and input.KeyCode == binds.flyBoost) or (isKeyboard and input.KeyCode == binds.pc_flyBoost) then
		StartFlyBoost()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local isGamepad = (input.UserInputType == Enum.UserInputType.Gamepad1)
	local isKeyboard = (input.UserInputType == Enum.UserInputType.Keyboard)

	if (isGamepad and input.KeyCode == binds.accel) or (isKeyboard and input.KeyCode == binds.pc_accel) then
		accelerating = false
	elseif (isGamepad and input.KeyCode == binds.brake) or (isKeyboard and input.KeyCode == binds.pc_brake) then
		braking = false
	elseif (isGamepad and input.KeyCode == binds.flyBoost) or (isKeyboard and input.KeyCode == binds.pc_flyBoost) then
		StopFlyBoost()
	end
end)

-- ========= EXTENSION : ESP JOUEURS =========
local State = {
	ESP = {
		Enabled = true,
		Glow = true,
		Name = true,
		Health = true,
		Distance = true,
		Range = 500000,
		Color = Color3.fromRGB(255, 170, 60),
		Transparency = 0.7,
		ShowLookLine = true,
		LookLineLength = 15,
		VisibleColor = Color3.fromRGB(0, 255, 0),
		HiddenColor = Color3.fromRGB(255, 0, 0)
	},
	TrackedCharacters = {}
}

local Config = {
	LookLineDistance = 1.5
}

local function cleanupESP(character)
	local data = State.TrackedCharacters[character]
	if data and data.Visuals then
		data.Visuals:Destroy()
	end
	State.TrackedCharacters[character] = nil
end

local function checkVisibility(targetCharacter, targetRoot)
	if not LocalPlayer.Character or not Camera then return false end

	local rayOrigin = Camera.CFrame.Position
	local rayDirection = targetRoot.Position - rayOrigin

	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = { LocalPlayer.Character, targetCharacter }
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.IgnoreWater = true

	local raycastResult = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)
	return not raycastResult
end

local function createVisualForCharacter(character, player)
	if not character or character:FindFirstChild("ESPVisual") then return end

	local folder = Instance.new("Folder")
	folder.Name = "ESPVisual"
	folder.Parent = character

	local highlight = Instance.new("Highlight")
	highlight.Parent = folder
	highlight.Name = "Highlight"
	highlight.Adornee = character
	highlight.FillColor = State.ESP.Color
	highlight.OutlineColor = State.ESP.Color
	highlight.FillTransparency = State.ESP.Transparency
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

	local billboard = Instance.new("BillboardGui")
	billboard.Parent = folder
	billboard.Name = "ESPBillboard"
	billboard.Size = UDim2.new(0, 200, 0, 80)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true

	local frame = Instance.new("Frame")
	frame.Parent = billboard
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Parent = frame
	nameLabel.Size = UDim2.new(1, 0, 0.33, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextColor3 = State.ESP.Color
	nameLabel.TextStrokeTransparency = 0
	nameLabel.Text = player.Name

	local healthLabel = Instance.new("TextLabel")
	healthLabel.Parent = frame
	healthLabel.Position = UDim2.new(0, 0, 0.33, 0)
	healthLabel.Size = UDim2.new(1, 0, 0.33, 0)
	healthLabel.BackgroundTransparency = 1
	healthLabel.Font = Enum.Font.Gotham
	healthLabel.TextStrokeTransparency = 0

	local distanceLabel = Instance.new("TextLabel")
	distanceLabel.Parent = frame
	distanceLabel.Position = UDim2.new(0, 0, 0.66, 0)
	distanceLabel.Size = UDim2.new(1, 0, 0.34, 0)
	distanceLabel.BackgroundTransparency = 1
	distanceLabel.Font = Enum.Font.Gotham
	distanceLabel.TextStrokeTransparency = 0

	local lookLineFolder = Instance.new("Folder")
	lookLineFolder.Parent = folder
	lookLineFolder.Name = "LookLine"

	for i = 1, State.ESP.LookLineLength do
		local part = Instance.new("Part")
		part.Parent = lookLineFolder
		part.Name = "LookLinePart" .. i
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = Enum.Material.Neon
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(0.15, 0.15, 0.15)
		part.Color = State.ESP.Color
	end

	State.TrackedCharacters[character] = {
		Player = player,
		Visuals = folder,
		Highlight = highlight,
		Billboard = billboard,
		NameLabel = nameLabel,
		HealthLabel = healthLabel,
		DistanceLabel = distanceLabel,
		LookLineFolder = lookLineFolder
	}
end

local function updateLookLine(character, lookLineFolder)
	if not State.ESP.ShowLookLine or not State.ESP.Enabled then
		for _, part in ipairs(lookLineFolder:GetChildren()) do
			if part:IsA("BasePart") then part.Transparency = 1 end
		end
		return
	end

	local head = character:FindFirstChild("Head")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid then return end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local lookVector = (humanoid.MoveDirection.Magnitude > 0.1 and humanoid.MoveDirection.Unit)
		or (rootPart and rootPart.CFrame.LookVector)
		or head.CFrame.LookVector

	for i, part in ipairs(lookLineFolder:GetChildren()) do
		if part:IsA("BasePart") then
			local distance = i * Config.LookLineDistance
			part.Position = head.Position + (lookVector * distance)
			local fade = (i - 1) / math.max(State.ESP.LookLineLength - 1, 1)
			part.Transparency = 0.3 + (fade * 0.7)
			local scale = 1 - (fade * 0.5)
			part.Size = Vector3.new(0.15 * scale, 0.15 * scale, 0.15 * scale)
			part.Color = State.ESP.Color
		end
	end
end

local function updateVisual(character)
	local data = State.TrackedCharacters[character]
	if not data or not data.Player then return end

	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
	local statusColor = State.ESP.Color
	if State.ESP.Enabled and root then
		local isVisible = checkVisibility(character, root)
		statusColor = isVisible and State.ESP.VisibleColor or State.ESP.HiddenColor
	end

	if not State.ESP.Enabled then
		data.Highlight.Enabled = false
		data.Billboard.Enabled = false
		updateLookLine(character, data.LookLineFolder)
		return
	end

	if not root then return end

	local myCharacter = LocalPlayer.Character
	local myRoot = myCharacter and (myCharacter:FindFirstChild("HumanoidRootPart") or myCharacter:FindFirstChild("Head"))
	local distance = 0

	if myRoot then
		distance = (root.Position - myRoot.Position).Magnitude
		if distance > State.ESP.Range then
			data.Highlight.Enabled = false
			data.Billboard.Enabled = false
			return
		end
	end

	data.Highlight.Enabled = State.ESP.Glow
	data.Highlight.FillColor = statusColor
	data.Highlight.OutlineColor = statusColor
	data.Highlight.FillTransparency = State.ESP.Transparency

	data.Billboard.Enabled = true
	data.Billboard.Adornee = root

	data.NameLabel.Visible = State.ESP.Name
	data.NameLabel.Text = data.Player.Name
	data.NameLabel.TextColor3 = statusColor

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local hpPercent = humanoid.Health / math.max(humanoid.MaxHealth, 1)
		data.HealthLabel.Visible = State.ESP.Health
		data.HealthLabel.Text = "HP: " .. math.floor(humanoid.Health) .. "/" .. math.floor(humanoid.MaxHealth)
		data.HealthLabel.TextColor3 = Color3.new(1 - hpPercent, hpPercent, 0)
	else
		data.HealthLabel.Visible = false
	end

	data.DistanceLabel.Visible = State.ESP.Distance
	data.DistanceLabel.Text = math.floor(distance) .. "m"
	data.DistanceLabel.TextColor3 = statusColor

	updateLookLine(character, data.LookLineFolder)
end

local function onCharacterAdded(character, player)
	if player == LocalPlayer then return end
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then return end
	task.wait(0.1)
	createVisualForCharacter(character, player)
end

local function onCharacterRemoving(character)
	cleanupESP(character)
end

for _, player in ipairs(Players:GetPlayers()) do
	if player ~= LocalPlayer then
		if player.Character then onCharacterAdded(player.Character, player) end
		player.CharacterAdded:Connect(function(char) onCharacterAdded(char, player) end)
		player.CharacterRemoving:Connect(onCharacterRemoving)
	end
end

Players.PlayerAdded:Connect(function(player)
	if player == LocalPlayer then return end
	player.CharacterAdded:Connect(function(char) onCharacterAdded(char, player) end)
	player.CharacterRemoving:Connect(onCharacterRemoving)
	if player.Character then onCharacterAdded(player.Character, player) end
end)

Players.PlayerRemoving:Connect(function(player)
	if player.Character then cleanupESP(player.Character) end
end)

RunService.Heartbeat:Connect(function()
	for character in pairs(State.TrackedCharacters) do
		if character and character.Parent then
			updateVisual(character)
		else
			cleanupESP(character)
		end
	end
end)

local ESPPage = Window:CreateTab("ESP Joueurs", 4483362458)

ESPPage:CreateToggle({
	Name = "ESP",
	CurrentValue = State.ESP.Enabled,
	Callback = function(v) State.ESP.Enabled = v end
})

ESPPage:CreateToggle({
	Name = "Effet de Brillance (Glow)",
	CurrentValue = State.ESP.Glow,
	Callback = function(v) State.ESP.Glow = v end
})

ESPPage:CreateToggle({
	Name = "Show name",
	CurrentValue = State.ESP.Name,
	Callback = function(v) State.ESP.Name = v end
})

ESPPage:CreateToggle({
	Name = "Show life",
	CurrentValue = State.ESP.Health,
	Callback = function(v) State.ESP.Health = v end
})

ESPPage:CreateToggle({
	Name = "Show range",
	CurrentValue = State.ESP.Distance,
	Callback = function(v) State.ESP.Distance = v end
})

ESPPage:CreateToggle({
	Name = "Look Line",
	CurrentValue = State.ESP.ShowLookLine,
	Callback = function(v) State.ESP.ShowLookLine = v end
})

ESPPage:CreateSlider({
	Name = "range ESP",
	Range = {100, 99999999},
	Increment = 100,
	Suffix = "m",
	CurrentValue = State.ESP.Range,
	Callback = function(v) State.ESP.Range = v end
})

ESPPage:CreateSlider({
	Name = "Transparence Remplissage",
	Range = {0, 100},
	Increment = 5,
	Suffix = "%",
	CurrentValue = State.ESP.Transparency * 100,
	Callback = function(v) State.ESP.Transparency = v / 100 end
})

ESPPage:CreateColorPicker({
	Name = "Couleur LookLine",
	Color = State.ESP.Color,
	Callback = function(v) State.ESP.Color = v end
})

-- ========= EXTENSION : VEHICLE FLY (CAMÉRA + PITCH + INCLINAISON DYNAMIQUE) =========
local velocityHandlerName = "VehicleFlyVelocity32"
local gyroHandlerName = "VehicleFlyGyro64"
local VelocityHandler = nil
local GyroHandler = nil

local FlyEnabled = false
local flightWithoutFlyEnabled = false
local isAntiLockOn = false
local isPitchOn = true -- Activé par défaut pour suivre l'angle haut/bas de la caméra

local seatConnection = nil
local unseatConnection = nil

local flySpeedMultiplier = 2
local forwardVelocity = 100
local leftVelocity = 100
local rightVelocity = 100
local upVelocity = 60
local downVelocity = 60
local rotationSpeed = 5
local cameraLeanIntensity = 0.35 -- Inclinaison latérale (bank) selon le virage / déplacement horizontal

local flyMovementDirection = {}

local function DisableFlight()
	if VelocityHandler then VelocityHandler:Destroy() VelocityHandler = nil end
	if GyroHandler then GyroHandler:Destroy() GyroHandler = nil end
end

local function setupFlyInstances(character)
	if not character then return end
	local seat = GetSeat()
	local targetPart = (seat and GetVehicleRoot(seat)) or character:FindFirstChild("HumanoidRootPart")
	if not targetPart then return end

	local existingVelocity = targetPart:FindFirstChild(velocityHandlerName)
	local existingGyro = targetPart:FindFirstChild(gyroHandlerName)
	if existingVelocity then existingVelocity:Destroy() end
	if existingGyro then existingGyro:Destroy() end

	VelocityHandler = Instance.new("BodyVelocity")
	VelocityHandler.Name = velocityHandlerName
	VelocityHandler.Parent = targetPart
	VelocityHandler.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	VelocityHandler.Velocity = Vector3.zero

	GyroHandler = Instance.new("BodyGyro")
	GyroHandler.Name = gyroHandlerName
	GyroHandler.Parent = targetPart
	GyroHandler.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	GyroHandler.P = 8000
	GyroHandler.D = 350
	GyroHandler.CFrame = targetPart.CFrame
end

local function EnableFlight()
	if LocalPlayer.Character then
		setupFlyInstances(LocalPlayer.Character)
	end
end

local function handleFlyInput()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local seat = GetSeat()
	if FlyEnabled and (seat or flightWithoutFlyEnabled) then
		local anchorPart = (seat and GetVehicleRoot(seat)) or character:FindFirstChild("HumanoidRootPart")
		if not anchorPart then return end

		if not VelocityHandler or VelocityHandler.Parent ~= anchorPart then
			setupFlyInstances(character)
		end
		if not VelocityHandler or not GyroHandler then return end

		local speed = flySpeedMultiplier
		local cam = workspace.CurrentCamera
		local camLook = cam and cam.CFrame.LookVector or anchorPart.CFrame.LookVector
		local camRight = cam and cam.CFrame.RightVector or anchorPart.CFrame.RightVector
		local camUp = cam and cam.CFrame.UpVector or Vector3.new(0, 1, 0)

		-- Vecteur de direction complet (incluant haut/bas si isPitchOn est actif, ou horizontal sinon)
		local aimForward = isPitchOn and camLook or Vector3.new(camLook.X, 0, camLook.Z).Unit
		if aimForward ~= aimForward then aimForward = Vector3.new(0, 0, -1) end

		local moveDir = Vector3.zero
		local strafeAmount = 0

		for _, direction in ipairs(flyMovementDirection) do
			if direction == "forward" then
				moveDir += aimForward * forwardVelocity
			elseif direction == "backward" then
				moveDir += -aimForward * forwardVelocity
			elseif direction == "left" then
				moveDir += -camRight * leftVelocity
				strafeAmount -= 1
			elseif direction == "right" then
				moveDir += camRight * rightVelocity
				strafeAmount += 1
			elseif direction == "up" then
				moveDir += Vector3.new(0, upVelocity, 0)
			elseif direction == "down" then
				moveDir += Vector3.new(0, -downVelocity, 0)
			end
		end

		local thumbstickDirection = Vector2.zero
		pcall(function()
			local controlModule = require(LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
			thumbstickDirection = controlModule:GetMoveVector()
		end)

		if thumbstickDirection.Magnitude > 0.02 then
			-- Avancer / reculer suit l'angle de la caméra (regarder en bas + avancer = descend ; regarder en haut + avancer = monte)
			local forwardInput = -thumbstickDirection.Z
			local rightInput = thumbstickDirection.X
			moveDir += (aimForward * forwardInput * forwardVelocity * 1.4) + (camRight * rightInput * rightVelocity * 1.4)
			strafeAmount += rightInput
		end

		if moveDir.Magnitude > 0.01 then
			VelocityHandler.Velocity = moveDir * speed
		else
			VelocityHandler.Velocity = Vector3.zero
		end

		-- Orientation du véhicule / personnage : l'avant (LookVector) pointe là où regarde la caméra, avec pitch et inclinaison (bank)
		if not isAntiLockOn then
			local targetLook = aimForward
			if moveDir.Magnitude > 0.05 then
				targetLook = moveDir.Unit
			end
			local baseCFrame = CFrame.lookAt(anchorPart.Position, anchorPart.Position + targetLook, Vector3.new(0, 1, 0))
			local leanAngle = math.clamp(-strafeAmount * cameraLeanIntensity, -0.55, 0.55)
			GyroHandler.CFrame = baseCFrame * CFrame.Angles(0, 0, leanAngle)
		elseif seat then
			local vRoot = GetVehicleRoot(seat)
			if vRoot and moveDir.Magnitude > 0.01 then
				VelocityHandler.Velocity = moveDir * speed
			end
		end
	else
		if VelocityHandler then VelocityHandler.Velocity = Vector3.zero end
	end
end

RunService.RenderStepped:Connect(handleFlyInput)

local FlyTab = Window:CreateTab("Vehicle Fly", 4483362458)

local FlyToggle = FlyTab:CreateToggle({
	Name = "vehicule fly",
	CurrentValue = false,
	Callback = function(state)
		FlyEnabled = state
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		if FlyEnabled then
			if flightWithoutFlyEnabled then
				EnableFlight()
			elseif humanoid then
				if seatConnection then seatConnection:Disconnect() end
				if unseatConnection then unseatConnection:Disconnect() end

				if humanoid.SeatPart then
					EnableFlight()
				else
					seatConnection = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
						if humanoid.SeatPart then EnableFlight() end
					end)
				end

				unseatConnection = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					if not humanoid.SeatPart and not flightWithoutFlyEnabled then DisableFlight() end
				end)
			end
		else
			DisableFlight()
			if seatConnection then seatConnection:Disconnect() seatConnection = nil end
			if unseatConnection then unseatConnection:Disconnect() unseatConnection = nil end
		end
	end
})

FlyTab:CreateToggle({
	Name = "FwF simple fly no vehicule",
	CurrentValue = false,
	Callback = function(state)
		flightWithoutFlyEnabled = state
		if FlyEnabled then
			if state then
				EnableFlight()
			elseif not GetSeat() then
				DisableFlight()
			end
		end
	end
})

local flySpeedSlider = FlyTab:CreateSlider({
	Name = "speed vehicule fly",
	Range = {1, 50},
	Increment = 1,
	Suffix = "x",
	CurrentValue = flySpeedMultiplier,
	Callback = function(value)
		flySpeedMultiplier = value
	end
})

FlyTab:CreateSlider({
	Name = "Inclinaison Caméra (Penche)",
	Range = {0, 100},
	Increment = 5,
	Suffix = "%",
	CurrentValue = math.floor(cameraLeanIntensity * 100),
	Callback = function(value)
		cameraLeanIntensity = value / 100
	end
})

FlyTab:CreateToggle({
	Name = "Suivre Haut / Bas Caméra (Pitch)",
	CurrentValue = isPitchOn,
	Callback = function(state)
		isPitchOn = state
	end
})

FlyTab:CreateToggle({
	Name = "Anti-Lock",
	CurrentValue = false,
	Callback = function(state)
		isAntiLockOn = state
	end
})

-- Keybind Vehicle Fly
local flyBinds = {
	pc = Enum.KeyCode.F,
	gamepad = Enum.KeyCode.ButtonL3
}
local waitingFlyBind = false

local function getFlyBindText()
	return "Touche d'activation (" .. flyBinds.pc.Name .. " / " .. flyBinds.gamepad.Name .. ")"
end

local flyBindButton = FlyTab:CreateButton({
	Name = getFlyBindText(),
	Callback = function()
		waitingFlyBind = true
		Rayfield:Notify({
			Title = "Raccourci Fly",
			Content = "Appuie sur une touche du clavier ou un bouton de manette...",
			Duration = 3
		})
	end
})

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end

	if waitingFlyBind then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			flyBinds.pc = input.KeyCode
			waitingFlyBind = false
		elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
			flyBinds.gamepad = input.KeyCode
			waitingFlyBind = false
		end

		if not waitingFlyBind then
			flyBindButton:Set(getFlyBindText())
			Rayfield:Notify({ Title = "Raccourci Fly", Content = "Nouvelle touche enregistrée !", Duration = 2 })
		end
		return
	end

	local isPCKey = (input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == flyBinds.pc)
	local isGamepadKey = (input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == flyBinds.gamepad)

	if (isPCKey or isGamepadKey) and FlyToggle then
		FlyToggle:Set(not FlyEnabled)
	end
end)

-- ========= NOCLIP TOTAL (VÉHICULE + JOUEUR) =========
local wallNoclipEnabled = false
local noclipConnection = nil
local originalCollides = {}

local function applyTotalNoclip()
	local seat = GetSeat()
	if seat then
		for _, part in ipairs(GetVehicleParts(seat)) do
			if originalCollides[part] == nil then
				originalCollides[part] = part.CanCollide
			end
			part.CanCollide = false
		end
	end

	local char = LocalPlayer.Character
	if char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if originalCollides[part] == nil then
					originalCollides[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	end
end

local function disableTotalNoclip()
	for part, originalState in pairs(originalCollides) do
		if part and part.Parent then
			part.CanCollide = originalState
		end
	end
	originalCollides = {}
end

local NoclipPage = Window:CreateTab("Noclip", 4483362458)
local NoclipToggle = NoclipPage:CreateToggle({
	Name = "vahicule noclip",
	CurrentValue = false,
	Callback = function(value)
		wallNoclipEnabled = value
		if wallNoclipEnabled then
			noclipConnection = RunService.Stepped:Connect(applyTotalNoclip)
			Rayfield:Notify({ Title = "Noclip", Content = "Noclip Global Activé (Voiture + Perso) !", Duration = 2 })
		else
			if noclipConnection then
				noclipConnection:Disconnect()
				noclipConnection = nil
			end
			disableTotalNoclip()
			Rayfield:Notify({ Title = "Noclip", Content = "UnNoclip", Duration = 2 })
		end
	end
})

NoclipPage:CreateKeybind({
	Name = "Raccourci Clavier Noclip",
	CurrentKeybind = "N",
	HoldToInteract = false,
	Flag = "NoclipKeybind",
	Callback = function()
		if NoclipToggle then
			NoclipToggle:Set(not wallNoclipEnabled)
		end
	end
})

-- ========= MODE BÉLIER PHYSIQUE =========
local ramImpactEnabled = false
local ramConnection = nil
local ramPower = 150

local function applyRamImpact()
	local mySeat = GetSeat()
	if not mySeat then return end
	local myRoot = GetVehicleRoot(mySeat)
	local myModel = GetVehicleModel(mySeat)
	if not myRoot then return end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if (obj:IsA("VehicleSeat") or obj:IsA("Seat")) and obj ~= mySeat then
			local otherModel = GetVehicleModel(obj)
			if otherModel ~= myModel then
				local distance = (myRoot.Position - obj.Position).Magnitude
				if distance <= 14 then
					for _, part in ipairs(GetVehicleParts(obj)) do
						if not part.Anchored then
							part.AssemblyLinearVelocity = Vector3.new(
								math.random(-ramPower, ramPower),
								ramPower * 1.5,
								math.random(-ramPower, ramPower)
							)
							part.AssemblyAngularVelocity = Vector3.new(ramPower, ramPower, ramPower)
						end
					end
				end
			end
		end
	end
end

local RamTab = Window:CreateTab("Bélier", 4483362458)
RamTab:CreateSection("Options de Combat")

local RamToggle = RamTab:CreateToggle({
	Name = "Activer le Mode Bélier (Fling au Contact)",
	CurrentValue = false,
	Callback = function(value)
		ramImpactEnabled = value
		if ramImpactEnabled then
			ramConnection = RunService.Heartbeat:Connect(applyRamImpact)
			Rayfield:Notify({ Title = "Mode Bélier", Content = "Activé ! Touchez un véhicule pour l'envoyer valser.", Duration = 2 })
		else
			if ramConnection then
				ramConnection:Disconnect()
				ramConnection = nil
			end
			Rayfield:Notify({ Title = "Mode Bélier", Content = "Désactivé. Conduite pacifique.", Duration = 2 })
		end
	end
})

RamTab:CreateKeybind({
	Name = "Raccourci Mode Bélier",
	CurrentKeybind = "K",
	HoldToInteract = false,
	Flag = "RamKeybind",
	Callback = function()
		if RamToggle then
			RamToggle:Set(not ramImpactEnabled)
		end
	end
})

-- ========= HUD TACTILE TÉLÉPHONE (PÉDALES & BOUTONS) =========
local function CreateTouchHUD()
	local parentGui = LocalPlayer:WaitForChild("PlayerGui")
	local existing = parentGui:FindFirstChild("ShidoTouchHUD")
	if existing then existing:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ShidoTouchHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 50
	screenGui.Enabled = showTouchPedals
	screenGui.Parent = parentGui

	-- Pédale FREIN (gauche)
	local brakePedal = Instance.new("TextButton")
	brakePedal.Name = "BrakePedal"
	brakePedal.Size = UDim2.new(0, 88, 0, 130)
	brakePedal.Position = UDim2.new(1, -210, 1, -165)
	brakePedal.BackgroundColor3 = Color3.fromRGB(185, 45, 45)
	brakePedal.TextColor3 = Color3.new(1, 1, 1)
	brakePedal.Font = Enum.Font.GothamBold
	brakePedal.TextSize = 15
	brakePedal.Text = "FREIN"
	brakePedal.Parent = screenGui
	Instance.new("UICorner", brakePedal).CornerRadius = UDim.new(0, 12)

	-- Pédale GAZ / ACCÉLÉRATION (droite)
	local gasPedal = Instance.new("TextButton")
	gasPedal.Name = "GasPedal"
	gasPedal.Size = UDim2.new(0, 88, 0, 155)
	gasPedal.Position = UDim2.new(1, -110, 1, -190)
	gasPedal.BackgroundColor3 = Color3.fromRGB(35, 165, 75)
	gasPedal.TextColor3 = Color3.new(1, 1, 1)
	gasPedal.Font = Enum.Font.GothamBold
	gasPedal.TextSize = 15
	gasPedal.Text = "GAZ"
	gasPedal.Parent = screenGui
	Instance.new("UICorner", gasPedal).CornerRadius = UDim.new(0, 12)

	local function makeActionButton(name, text, pos, color, callback)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(0, 74, 0, 44)
		btn.Position = pos
		btn.BackgroundColor3 = color
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Text = text
		btn.Parent = screenGui
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		btn.MouseButton1Click:Connect(callback)
		return btn
	end

	makeActionButton("BoostBtn", "BOOST", UDim2.new(1, -110, 1, -245), Color3.fromRGB(230, 130, 20), Boost)
	makeActionButton("JumpBtn", "JUMP", UDim2.new(1, -210, 1, -220), Color3.fromRGB(50, 120, 215), Jump)
	makeActionButton("StopBtn", "STOP", UDim2.new(1, -295, 1, -165), Color3.fromRGB(85, 85, 95), Stop)
	makeActionButton("FlyBtn", "FLY", UDim2.new(1, -295, 1, -220), Color3.fromRGB(130, 55, 200), function()
		if FlyToggle then
			FlyToggle:Set(not FlyEnabled)
		end
	end)

	gasPedal.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			accelerating = true
			gasPedal.BackgroundColor3 = Color3.fromRGB(55, 210, 100)
		end
	end)

	gasPedal.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			accelerating = false
			gasPedal.BackgroundColor3 = Color3.fromRGB(35, 165, 75)
		end
	end)

	brakePedal.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			braking = true
			Brake()
			brakePedal.BackgroundColor3 = Color3.fromRGB(225, 65, 65)
		end
	end)

	brakePedal.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			braking = false
			brakePedal.BackgroundColor3 = Color3.fromRGB(185, 45, 45)
		end
	end)

	return screenGui
end

local touchHUD = CreateTouchHUD()

local MobileTab = Window:CreateTab("Mobile / Pédales", 4483362458)
MobileTab:CreateToggle({
	Name = "Afficher Pédales & Touches Tactiles",
	CurrentValue = showTouchPedals,
	Callback = function(v)
		showTouchPedals = v
		if touchHUD then
			touchHUD.Enabled = v
		end
	end
})

-- ========= AIMBOT BY SHIDO =========
local mouse = LocalPlayer:GetMouse()

_G.megaAimbotEnabled = false
_G.megaAimKeyMobile = true
_G.megaWallCheck = true
_G.megaTeamCheck = false
_G.megaIgnoreFriends = false
_G.megaPrioritizeClosest = true
_G.megaPrioritizeLowestHP = false

_G.megaTargetPart = "Head"
_G.megaSmoothness = 5
_G.megaPrediction = 165
_G.megaFOV = 180

_G.megaShowFOV = true
_G.megaRGBFOV = false
_G.megaFOVColor = Color3.fromRGB(255, 50, 50)
_G.megaFOVSides = 64
_G.megaFOVThickness = 2

_G.megaAutoShoot = false
_G.megaTriggerBot = false
_G.megaAirshot = false
_G.megaKnockback = false

local fovCircle = Drawing.new("Circle")
fovCircle.Visible = false
fovCircle.Radius = _G.megaFOV
fovCircle.Thickness = _G.megaFOVThickness
fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
fovCircle.NumSides = _G.megaFOVSides
fovCircle.Filled = false

local function isTargetVisible(targetPart, targetCharacter)
	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = { LocalPlayer.Character, Camera }
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.IgnoreWater = true

	local startPos = Camera.CFrame.Position
	local direction = (targetPart.Position - startPos)
	local raycastResult = Workspace:Raycast(startPos, direction, raycastParams)

	if not raycastResult then return true end
	if raycastResult.Instance:IsDescendantOf(targetCharacter) then return true end
	return false
end

local function getClosestTarget()
	local closestTarget = nil
	local shortestDistance = _G.megaFOV
	local lowestHealth = math.huge

	local mousePos = Vector2.new(mouse.X, mouse.Y)
	if _G.megaAimKeyMobile then
		mousePos = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
	end

	for _, target in ipairs(Players:GetPlayers()) do
		if target ~= LocalPlayer and target.Character then
			local hum = target.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				if _G.megaIgnoreFriends and target:IsFriendsWith(LocalPlayer.UserId) then continue end
				if _G.megaTeamCheck and target.Team == LocalPlayer.Team then continue end

				local targetPart
				if _G.megaTargetPart == "Random" then
					local parts = { "Head", "Torso", "UpperTorso", "HumanoidRootPart" }
					for i = #parts, 1, -1 do
						if not target.Character:FindFirstChild(parts[i]) then
							table.remove(parts, i)
						end
					end
					if #parts > 0 then
						targetPart = target.Character:FindFirstChild(parts[math.random(1, #parts)])
					end
				else
					targetPart = target.Character:FindFirstChild(_G.megaTargetPart)
				end

				if not targetPart then
					targetPart = target.Character:FindFirstChild("Head") or target.Character:FindFirstChild("HumanoidRootPart")
				end

				if targetPart then
					local screenPos, onScreen = Camera:WorldToScreenPoint(targetPart.Position)
					if onScreen then
						local distance = (mousePos - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
						local currentHealth = hum.Health

						if distance < _G.megaFOV then
							if _G.megaWallCheck and not isTargetVisible(targetPart, target.Character) then
								continue
							end

							if _G.megaPrioritizeLowestHP then
								if currentHealth < lowestHealth then
									lowestHealth = currentHealth
									closestTarget = { Part = targetPart, Player = target, ScreenPos = screenPos }
								end
							else
								if distance < shortestDistance then
									shortestDistance = distance
									closestTarget = { Part = targetPart, Player = target, ScreenPos = screenPos }
								end
							end
						end
					end
				end
			end
		end
	end
	return closestTarget
end

RunService.RenderStepped:Connect(function()
	fovCircle.Radius = _G.megaFOV
	fovCircle.Visible = _G.megaShowFOV
	fovCircle.Thickness = _G.megaFOVThickness
	fovCircle.NumSides = _G.megaFOVSides
	fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

	if _G.megaRGBFOV then
		local hue = (tick() % 4) / 4
		fovCircle.Color = Color3.fromHSV(hue, 1, 1)
	else
		fovCircle.Color = _G.megaFOVColor
	end

	if _G.megaAimbotEnabled then
		local targetData = getClosestTarget()
		if targetData then
			local target = targetData.Part
			local targetPos = target.Position

			if _G.megaPrediction > 0 and target.Parent then
				local root = target.Parent:FindFirstChild("HumanoidRootPart")
				if root then
					targetPos = targetPos + (root.AssemblyLinearVelocity * (_G.megaPrediction / 1000))
				end
			end

			if _G.megaAirshot and target.Parent then
				local hum = target.Parent:FindFirstChildOfClass("Humanoid")
				if hum and hum.FloorMaterial == Enum.Material.Air then
					targetPos = targetPos + Vector3.new(0, 2, 0)
				end
			end

			local smoothAlpha = 1 / math.max(_G.megaSmoothness, 1)
			local targetCFrame = CFrame.new(Camera.CFrame.Position, targetPos)
			Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, smoothAlpha)

			if _G.megaAutoShoot then
				local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
				if tool and tool:FindFirstChild("RemoteFunction") then tool:Activate() end
			end

			if _G.megaTriggerBot then
				local centerPos = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
				local distToCenter = (centerPos - Vector2.new(targetData.ScreenPos.X, targetData.ScreenPos.Y)).Magnitude
				if distToCenter < 50 then
					local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
					if tool and tool:FindFirstChild("RemoteFunction") then tool:Activate() end
				end
			end

			if _G.megaKnockback and target.Parent then
				local root = target.Parent:FindFirstChild("HumanoidRootPart")
				if root then
					root.AssemblyLinearVelocity += (root.Position - Camera.CFrame.Position).Unit * 50
				end
			end
		end
	end
end)

local AimTab = Window:CreateTab("aimbot by shido", 4483362458)
AimTab:CreateSection("Activation principale")

AimTab:CreateToggle({
	Name = "Enabled (Activer l'Aimbot)",
	CurrentValue = _G.megaAimbotEnabled,
	Callback = function(v) _G.megaAimbotEnabled = v end
})

AimTab:CreateToggle({
	Name = "AimKeyMobile (Mode Mobile / Centré)",
	CurrentValue = _G.megaAimKeyMobile,
	Callback = function(v) _G.megaAimKeyMobile = v end
})

AimTab:CreateSection("Filtres & Priorités de ciblage")

AimTab:CreateToggle({
	Name = "WallCheck",
	CurrentValue = _G.megaWallCheck,
	Callback = function(v) _G.megaWallCheck = v end
})

AimTab:CreateToggle({
	Name = "TeamCheck",
	CurrentValue = _G.megaTeamCheck,
	Callback = function(v) _G.megaTeamCheck = v end
})

AimTab:CreateToggle({
	Name = "IgnoreFriends",
	CurrentValue = _G.megaIgnoreFriends,
	Callback = function(v) _G.megaIgnoreFriends = v end
})

local ClosestToggle, LowHPToggle
ClosestToggle = AimTab:CreateToggle({
	Name = "PrioritizeClosest (Cible la plus proche)",
	CurrentValue = _G.megaPrioritizeClosest,
	Callback = function(v)
		if v then
			_G.megaPrioritizeClosest = true
			_G.megaPrioritizeLowestHP = false
			if LowHPToggle then LowHPToggle:Set(false) end
		end
	end
})

LowHPToggle = AimTab:CreateToggle({
	Name = "PrioritizeLowestHP",
	CurrentValue = _G.megaPrioritizeLowestHP,
	Callback = function(v)
		if v then
			_G.megaPrioritizeLowestHP = true
			_G.megaPrioritizeClosest = false
			if ClosestToggle then ClosestToggle:Set(false) end
		end
	end
})

AimTab:CreateSection("configuration aimbot")

AimTab:CreateDropdown({
	Name = "TargetPart",
	Options = { "Head", "Torso", "HumanoidRootPart", "Random" },
	CurrentValue = _G.megaTargetPart,
	Callback = function(v) _G.megaTargetPart = v end
})

AimTab:CreateSlider({
	Name = "Smoothness",
	Range = {1, 30},
	Increment = 1,
	Suffix = " Degré",
	CurrentValue = _G.megaSmoothness,
	Callback = function(v) _G.megaSmoothness = v end
})

AimTab:CreateSlider({
	Name = "Prediction",
	Range = {0, 500},
	Increment = 5,
	Suffix = " ms",
	CurrentValue = _G.megaPrediction,
	Callback = function(v) _G.megaPrediction = v end
})

AimTab:CreateSlider({
	Name = "Taille of FOV",
	Range = {10, 800},
	Increment = 10,
	Suffix = " px",
	CurrentValue = _G.megaFOV,
	Callback = function(v) _G.megaFOV = v end
})

AimTab:CreateSection("configuration visual/color FOV")

AimTab:CreateToggle({
	Name = "ShowFOV (Afficher le cercle)",
	CurrentValue = _G.megaShowFOV,
	Callback = function(v) _G.megaShowFOV = v end
})

AimTab:CreateToggle({
	Name = "RGBFOV",
	CurrentValue = _G.megaRGBFOV,
	Callback = function(v) _G.megaRGBFOV = v end
})

AimTab:CreateColorPicker({
	Name = "FOVColor",
	Color = _G.megaFOVColor,
	Callback = function(customColor) _G.megaFOVColor = customColor end
})

AimTab:CreateSlider({
	Name = "FOVThickness",
	Range = {1, 10},
	Increment = 1,
	Suffix = " px",
	CurrentValue = _G.megaFOVThickness,
	Callback = function(v) _G.megaFOVThickness = v end
})

AimTab:CreateSlider({
	Name = "FOVSides",
	Range = {16, 128},
	Increment = 4,
	Suffix = " Côtés",
	CurrentValue = _G.megaFOVSides,
	Callback = function(v) _G.megaFOVSides = v end
})

AimTab:CreateSection("extrat option sa peut ne pas fonctionner")

AimTab:CreateToggle({
	Name = "AutoShoot",
	CurrentValue = _G.megaAutoShoot,
	Callback = function(v) _G.megaAutoShoot = v end
})

AimTab:CreateToggle({
	Name = "TriggerBot (Tir au contact)",
	CurrentValue = _G.megaTriggerBot,
	Callback = function(v) _G.megaTriggerBot = v end
})

AimTab:CreateToggle({
	Name = "Airshot (Aide cibles en l'air)",
	CurrentValue = _G.megaAirshot,
	Callback = function(v) _G.megaAirshot = v end
})

AimTab:CreateToggle({
	Name = "Knockback (Recul provoqué)",
	CurrentValue = _G.megaKnockback,
	Callback = function(v) _G.megaKnockback = v end
})

-- ========= ONGLET SAUVEGARDE =========
local SaveTab = Window:CreateTab("Sauvegarde", 4483362458)
SaveTab:CreateSection("Gestion de la Configuration")

SaveTab:CreateButton({
	Name = "Sauvegarder mes Touches & Options",
	Callback = function()
		pcall(function()
			Rayfield:SaveConfiguration()
		end)
		Rayfield:Notify({
			Title = "Configuration",
			Content = "Toutes vos touches et options ont été sauvegardées dans ShidoMenu !",
			Duration = 2
		})
	end
})

SaveTab:CreateButton({
	Name = "Charger la dernière sauvegarde",
	Callback = function()
		pcall(function()
			Rayfield:LoadConfiguration()
		end)
		Rayfield:Notify({
			Title = "Configuration",
			Content = "Configuration rechargée avec succès !",
			Duration = 2
		})
	end
})

task.spawn(function()
	task.wait(1)
	pcall(function()
		Rayfield:LoadConfiguration()
	end)
end)


-- ========= EXTENSION : NOUVELLES FONCTIONS VÉHICULE & UTILITAIRES =========

-- 1. AUTO-FLIP / REDRESSEMENT VÉHICULE
local function FlipVehicleUpright()
	local seat = GetSeat()
	if not seat then
		Rayfield:Notify({ Title = "Redressement", Content = "Tu dois être dans un véhicule !", Duration = 2 })
		return
	end
	local root = GetVehicleRoot(seat)
	if not root then return end

	local currentYaw = math.rad(root.Orientation.Y)
	local targetCFrame = CFrame.new(root.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(0, currentYaw, 0)
	root.CFrame = targetCFrame
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	Rayfield:Notify({ Title = "Redressement", Content = "Véhicule remis droit !", Duration = 2 })
end

-- 2. COLLAGE AU SOL (STICK TO GROUND / ANTI-VOL)
local stickToGroundEnabled = false
local stickConnection = nil
local stickDownForce = 85

local function applyStickToGround()
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end

	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = GetVehicleParts(seat)
	if LocalPlayer.Character then
		table.insert(rayParams.FilterDescendantsInstances, LocalPlayer.Character)
	end
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local result = Workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rayParams)
	if result then
		root.AssemblyLinearVelocity += Vector3.new(0, -stickDownForce * 0.25, 0)
	end
end

-- 3. DRIFT ASSIST / TOURNANT RAPIDE
local driftAssistEnabled = false
local driftSteerPower = 2.2

local function applyDriftAssist(dt)
	if not driftAssistEnabled then return end
	local seat = GetSeat()
	if not seat then return end
	local root = GetVehicleRoot(seat)
	if not root then return end

	local steer = 0
	if seat:IsA("VehicleSeat") then
		steer = seat.SteerFloat
	end

	if math.abs(steer) < 0.05 then
		local moveVec = Vector2.zero
		pcall(function()
			local controlModule = require(LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
			moveVec = controlModule:GetMoveVector()
		end)
		steer = math.clamp(moveVec.X, -1, 1)
	end

	if math.abs(steer) > 0.05 then
		local forwardSpeed = root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)
		if math.abs(forwardSpeed) > 8 then
			local dirSign = (forwardSpeed >= 0) and -1 or 1
			root.AssemblyAngularVelocity += Vector3.new(0, steer * driftSteerPower * dirSign * dt * 20, 0)
		end
	end
end

RunService.Heartbeat:Connect(applyDriftAssist)

-- 4. TÉLÉPORTATION SUR JOUEUR CIBLE
local function TeleportVehicleToPlayer(targetPlayer)
	if not targetPlayer or not targetPlayer.Character then
		Rayfield:Notify({ Title = "TP Véhicule", Content = "Joueur invalide ou sans personnage.", Duration = 2 })
		return
	end
	local targetRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart") or targetPlayer.Character:FindFirstChild("Head")
	if not targetRoot then return end

	local seat = GetSeat()
	if seat then
		local root = GetVehicleRoot(seat)
		if root then
			root.CFrame = targetRoot.CFrame * CFrame.new(0, 4, -8)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			Rayfield:Notify({ Title = "TP Véhicule", Content = "Téléporté près de " .. targetPlayer.Name .. " !", Duration = 2 })
			return
		end
	end

	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if myRoot then
		myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 2, -5)
		Rayfield:Notify({ Title = "TP Joueur", Content = "Téléporté près de " .. targetPlayer.Name .. " !", Duration = 2 })
	end
end

-- 5. ANTI-AFK AUTOMATIQUE
local antiAfkEnabled = true
LocalPlayer.Idled:Connect(function()
	if not antiAfkEnabled then return end
	pcall(function()
		local vu = game:GetService("VirtualUser")
		vu:CaptureController()
		vu:ClickButton2(Vector2.zero)
	end)
end)

-- ========= ONGLET RAYFIELD : EXTRAS VÉHICULE & UTILITAIRES =========
local ExtrasTab = Window:CreateTab("Extras Véhicule", 4483362458)

ExtrasTab:CreateSection("Contrôle & Stabilité")

ExtrasTab:CreateButton({
	Name = "Redresser le Véhicule (Anti-Tonneau)",
	Callback = FlipVehicleUpright
})

ExtrasTab:CreateToggle({
	Name = "Drift Assist (Rotation Rapide)",
	CurrentValue = driftAssistEnabled,
	Callback = function(v)
		driftAssistEnabled = v
	end
})

ExtrasTab:CreateSlider({
	Name = "Puissance Drift Assist",
	Range = {1, 8},
	Increment = 0.5,
	Suffix = "x",
	CurrentValue = driftSteerPower,
	Callback = function(v)
		driftSteerPower = v
	end
})

ExtrasTab:CreateToggle({
	Name = "Stick to Ground (Adhérence Sol)",
	CurrentValue = stickToGroundEnabled,
	Callback = function(v)
		stickToGroundEnabled = v
		if v then
			if not stickConnection then
				stickConnection = RunService.Heartbeat:Connect(applyStickToGround)
			end
		else
			if stickConnection then
				stickConnection:Disconnect()
				stickConnection = nil
			end
		end
	end
})

ExtrasTab:CreateSlider({
	Name = "Force Stick to Ground",
	Range = {10, 250},
	Increment = 5,
	Suffix = " f",
	CurrentValue = stickDownForce,
	Callback = function(v)
		stickDownForce = v
	end
})

ExtrasTab:CreateSection("Téléportation & Utilitaires")

local selectedTpPlayerName = nil
local function getOtherPlayerNames()
	local names = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			table.insert(names, plr.Name)
		end
	end
	if #names == 0 then
		table.insert(names, "Aucun joueur")
	end
	return names
end

local tpDropdown = ExtrasTab:CreateDropdown({
	Name = "Choisir un Joueur (TP)",
	Options = getOtherPlayerNames(),
	CurrentValue = getOtherPlayerNames()[1],
	Callback = function(v)
		selectedTpPlayerName = v
	end
})

ExtrasTab:CreateButton({
	Name = "Rafraîchir Liste Joueurs",
	Callback = function()
		local list = getOtherPlayerNames()
		selectedTpPlayerName = list[1]
		pcall(function()
			tpDropdown:Refresh(list, true)
		end)
	end
})

ExtrasTab:CreateButton({
	Name = "Téléporter Véhicule / Perso vers Joueur",
	Callback = function()
		if not selectedTpPlayerName or selectedTpPlayerName == "Aucun joueur" then
			Rayfield:Notify({ Title = "TP", Content = "Sélectionne d'abord un joueur.", Duration = 2 })
			return
		end
		local targetPlr = Players:FindFirstChild(selectedTpPlayerName)
		TeleportVehicleToPlayer(targetPlr)
	end
})

ExtrasTab:CreateToggle({
	Name = "Anti-AFK Actif",
	CurrentValue = antiAfkEnabled,
	Callback = function(v)
		antiAfkEnabled = v
	end
})

-- Ajout d'un bouton REDRESSER sur le HUD tactile si présent
task.spawn(function()
	local parentGui = LocalPlayer:WaitForChild("PlayerGui")
	local hud = parentGui:WaitForChild("ShidoTouchHUD", 10)
	if hud and not hud:FindFirstChild("FlipBtn") then
		local flipBtn = Instance.new("TextButton")
		flipBtn.Name = "FlipBtn"
		flipBtn.Size = UDim2.new(0, 74, 0, 44)
		flipBtn.Position = UDim2.new(1, -110, 1, -295)
		flipBtn.BackgroundColor3 = Color3.fromRGB(20, 155, 175)
		flipBtn.TextColor3 = Color3.new(1, 1, 1)
		flipBtn.Font = Enum.Font.GothamBold
		flipBtn.TextSize = 11
		flipBtn.Text = "FLIP"
		flipBtn.Parent = hud
		Instance.new("UICorner", flipBtn).CornerRadius = UDim.new(0, 8)
		flipBtn.MouseButton1Click:Connect(FlipVehicleUpright)
	end
end)


-- ========= EXTENSION : SYSTÈMES PERSONNELS & MOBILITÉ COMPLÈTE =========

-- 1. WATER DRIVE (CONDUITE SUR L'EAU)
local waterDriveEnabled = false
local waterPlatform = nil
local waterConnection = nil

local function updateWaterDrive()
	if not waterDriveEnabled then
		if waterPlatform then
			waterPlatform:Destroy()
			waterPlatform = nil
		end
		return
	end

	local seat = GetSeat()
	local targetPart = (seat and GetVehicleRoot(seat)) or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
	if not targetPart then return end

	-- Détection de l'eau (Terrain Water ou Parts nommées Water/Ocean/Sea)
	local pos = targetPart.Position
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	local isOverWater = false
	local waterSurfaceY = pos.Y - 3.5

	if terrain then
		local region = Region3.new(pos - Vector3.new(4, 12, 4), pos + Vector3.new(4, 2, 4)):ExpandToGrid(4)
		local ok, materials = pcall(function()
			return terrain:ReadVoxels(region, 4)
		end)
		if ok and materials then
			local size = materials.Size
			for x = 1, size.X do
				for y = 1, size.Y do
					for z = 1, size.Z do
						if materials[x][y][z] == Enum.Material.Water then
							isOverWater = true
							waterSurfaceY = region.CFrame.Position.Y - (region.Size.Y / 2) + (y * 4)
						end
					end
				end
			end
		end
	end

	if not isOverWater then
		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = GetVehicleParts(seat)
		if LocalPlayer.Character then
			table.insert(rayParams.FilterDescendantsInstances, LocalPlayer.Character)
		end
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		local res = Workspace:Raycast(pos, Vector3.new(0, -15, 0), rayParams)
		if res and res.Instance and (res.Material == Enum.Material.Water or res.Instance.Name:lower():find("water") or res.Instance.Name:lower():find("ocean")) then
			isOverWater = true
			waterSurfaceY = res.Position.Y
		end
	end

	if isOverWater then
		if not waterPlatform or not waterPlatform.Parent then
			waterPlatform = Instance.new("Part")
			waterPlatform.Name = "ShidoWaterFloat"
			waterPlatform.Anchored = true
			waterPlatform.CanCollide = true
			waterPlatform.Transparency = 1
			waterPlatform.Size = Vector3.new(35, 1.5, 35)
			waterPlatform.Parent = Workspace
		end
		waterPlatform.Position = Vector3.new(pos.X, waterSurfaceY - 0.5, pos.Z)
	elseif waterPlatform then
		waterPlatform.Position = Vector3.new(0, -5000, 0)
	end
end

-- 2. CONTRÔLES COMPLETS FLY (PC / MANETTE / MOBILE TOUCH) POUR VÉHICULE & PERSONNAGE
local flyTouchAscend = false
local flyTouchDescend = false

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
			if not table.find(flyMovementDirection, "forward") then table.insert(flyMovementDirection, "forward") end
		elseif input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then
			if not table.find(flyMovementDirection, "backward") then table.insert(flyMovementDirection, "backward") end
		elseif input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left then
			if not table.find(flyMovementDirection, "left") then table.insert(flyMovementDirection, "left") end
		elseif input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then
			if not table.find(flyMovementDirection, "right") then table.insert(flyMovementDirection, "right") end
		elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
			if not table.find(flyMovementDirection, "up") then table.insert(flyMovementDirection, "up") end
		elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.Q then
			if not table.find(flyMovementDirection, "down") then table.insert(flyMovementDirection, "down") end
		end
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
		if input.KeyCode == Enum.KeyCode.ButtonR1 or input.KeyCode == Enum.KeyCode.ButtonA then
			if not table.find(flyMovementDirection, "up") then table.insert(flyMovementDirection, "up") end
		elseif input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonB then
			if not table.find(flyMovementDirection, "down") then table.insert(flyMovementDirection, "down") end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local function removeDir(d)
		local idx = table.find(flyMovementDirection, d)
		if idx then table.remove(flyMovementDirection, idx) end
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then removeDir("forward")
		elseif input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then removeDir("backward")
		elseif input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left then removeDir("left")
		elseif input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then removeDir("right")
		elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then removeDir("up")
		elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.Q then removeDir("down")
		end
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
		if input.KeyCode == Enum.KeyCode.ButtonR1 or input.KeyCode == Enum.KeyCode.ButtonA then removeDir("up")
		elseif input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonB then removeDir("down")
		end
	end
end)

-- Réactivation automatique du Fly Personnage après mort/reset si FwF est actif
LocalPlayer.CharacterAdded:Connect(function(newChar)
	newChar:WaitForChild("HumanoidRootPart", 5)
	task.wait(0.2)
	if FlyEnabled and flightWithoutFlyEnabled then
		EnableFlight()
	end
end)

-- 3. VITESSE & SAUT PERSONNAGE (PERSISTANT APRÈS MORT/RESET)
local customWalkSpeedEnabled = false
local customWalkSpeed = 32
local customJumpEnabled = false
local customJumpPower = 80
local infiniteJumpEnabled = false

UserInputService.JumpRequest:Connect(function()
	if not infiniteJumpEnabled then return end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not hum.SeatPart then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

-- 4. FORCER LA 3ÈME PERSONNE (PERSISTANT APRÈS MORT/RESET)
local forceThirdPersonEnabled = false
local thirdPersonZoom = 12

local function applyForceThirdPerson()
	if not forceThirdPersonEnabled then return end
	LocalPlayer.CameraMode = Enum.CameraMode.Classic
	if LocalPlayer.CameraMinZoomDistance < thirdPersonZoom then
		LocalPlayer.CameraMinZoomDistance = thirdPersonZoom
	end
	if LocalPlayer.CameraMaxZoomDistance < thirdPersonZoom + 20 then
		LocalPlayer.CameraMaxZoomDistance = math.max(LocalPlayer.CameraMaxZoomDistance, thirdPersonZoom + 20)
	end
end

-- 5. SPIN BOT PERSONNAGE (PERSISTANT APRÈS MORT/RESET)
local spinBotEnabled = false
local spinBotSpeed = 35 -- tours/seconde

-- 6. 360 EN VOITURE
local isDoingCar360 = false
local function DoCar360()
	if isDoingCar360 then return end
	local seat = GetSeat()
	if not seat then
		Rayfield:Notify({ Title = "360 Voiture", Content = "Tu dois être dans un véhicule !", Duration = 2 })
		return
	end
	local root = GetVehicleRoot(seat)
	if not root then return end

	isDoingCar360 = true
	task.spawn(function()
		local duration = 0.45
		local elapsed = 0
		local startCFrame = root.CFrame
		while elapsed < duration and root and root.Parent do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local alpha = math.min(elapsed / duration, 1)
			local angle = math.rad(360 * alpha)
			local currentPos = root.Position
			root.CFrame = CFrame.new(currentPos) * (startCFrame - startCFrame.Position) * CFrame.Angles(0, angle, 0)
		end
		isDoingCar360 = false
	end)
end

-- 7. CRUISE CONTROL (RÉGULATEUR DE VITESSE) & COMPTEUR
local cruiseControlEnabled = false
local cruiseSpeedMPH = 120

RunService.Heartbeat:Connect(function(dt)
	-- Water drive
	if waterDriveEnabled then
		updateWaterDrive()
	end

	-- Force 3ème personne
	if forceThirdPersonEnabled then
		applyForceThirdPerson()
	end

	-- Vitesse & Saut personnage + SpinBot
	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hum then
			if customWalkSpeedEnabled then
				hum.WalkSpeed = customWalkSpeed
			end
			if customJumpEnabled then
				hum.UseJumpPower = true
				hum.JumpPower = customJumpPower
			end
		end
		if spinBotEnabled and hrp and (not hum or not hum.SeatPart) then
			hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(spinBotSpeed * 360 * dt), 0)
		end
	end

	-- Cruise Control véhicule
	if cruiseControlEnabled then
		local seat = GetSeat()
		local root = seat and GetVehicleRoot(seat)
		if root then
			local targetStuds = MPHtoStuds(cruiseSpeedMPH)
			local forward = root.CFrame.LookVector
			local vel = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(forward.X * targetStuds, vel.Y, forward.Z * targetStuds)
		end
	end
end)

-- ========= ONGLETS RAYFIELD POUR LES NOUVELLES FONCTIONS =========
local PlayerPersoTab = Window:CreateTab("Perso & Caméra", 4483362458)

PlayerPersoTab:CreateSection("Caméra & SpinBot (Persistant après mort)")

PlayerPersoTab:CreateToggle({
	Name = "Forcer la 3ème Personne (Auto-Respawn)",
	CurrentValue = forceThirdPersonEnabled,
	Callback = function(v)
		forceThirdPersonEnabled = v
		if v then
			applyForceThirdPerson()
		else
			LocalPlayer.CameraMinZoomDistance = 0.5
		end
	end
})

PlayerPersoTab:CreateSlider({
	Name = "Distance Zoom 3ème Personne",
	Range = {3, 40},
	Increment = 1,
	Suffix = " studs",
	CurrentValue = thirdPersonZoom,
	Callback = function(v)
		thirdPersonZoom = v
	end
})

PlayerPersoTab:CreateToggle({
	Name = "Spin Bot (Auto-Réactivation après mort)",
	CurrentValue = spinBotEnabled,
	Callback = function(v)
		spinBotEnabled = v
	end
})

PlayerPersoTab:CreateSlider({
	Name = "Vitesse du Spin Bot",
	Range = {1, 80},
	Increment = 1,
	Suffix = " tr/s",
	CurrentValue = spinBotSpeed,
	Callback = function(v)
		spinBotSpeed = v
	end
})

PlayerPersoTab:CreateSection("Vitesse & Saut Personnage")

PlayerPersoTab:CreateToggle({
	Name = "Activer Vitesse Personnage (WalkSpeed)",
	CurrentValue = customWalkSpeedEnabled,
	Callback = function(v)
		customWalkSpeedEnabled = v
		if not v and LocalPlayer.Character then
			local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = 16 end
		end
	end
})

PlayerPersoTab:CreateSlider({
	Name = "Vitesse de Marche / Course",
	Range = {16, 250},
	Increment = 2,
	Suffix = " WS",
	CurrentValue = customWalkSpeed,
	Callback = function(v)
		customWalkSpeed = v
	end
})

PlayerPersoTab:CreateToggle({
	Name = "Activer Hauteur de Saut (JumpPower)",
	CurrentValue = customJumpEnabled,
	Callback = function(v)
		customJumpEnabled = v
		if not v and LocalPlayer.Character then
			local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.JumpPower = 50 end
		end
	end
})

PlayerPersoTab:CreateSlider({
	Name = "Puissance de Saut Personnage",
	Range = {50, 300},
	Increment = 5,
	Suffix = " JP",
	CurrentValue = customJumpPower,
	Callback = function(v)
		customJumpPower = v
	end
})

PlayerPersoTab:CreateToggle({
	Name = "Infinite Jump (Saut Infini)",
	CurrentValue = infiniteJumpEnabled,
	Callback = function(v)
		infiniteJumpEnabled = v
	end
})

-- Ajout Water Drive, 360 Voiture & Cruise Control dans Extras Véhicule
ExtrasTab:CreateSection("Eau, 360 & Régulateur")

ExtrasTab:CreateToggle({
	Name = "Water Drive (Rouler sur l'eau)",
	CurrentValue = waterDriveEnabled,
	Callback = function(v)
		waterDriveEnabled = v
		if not v and waterPlatform then
			waterPlatform:Destroy()
			waterPlatform = nil
		end
	end
})

ExtrasTab:CreateButton({
	Name = "Faire un 360° en Voiture",
	Callback = DoCar360
})

ExtrasTab:CreateToggle({
	Name = "Cruise Control (Régulateur de vitesse)",
	CurrentValue = cruiseControlEnabled,
	Callback = function(v)
		cruiseControlEnabled = v
	end
})

ExtrasTab:CreateSlider({
	Name = "Vitesse Cruise Control",
	Range = {20, 1000},
	Increment = 10,
	Suffix = " MPH",
	CurrentValue = cruiseSpeedMPH,
	Callback = function(v)
		cruiseSpeedMPH = v
	end
})

-- Ajout des boutons tactiles Mobile : 360°, Fly Monter (UP) et Fly Descendre (DOWN) + Compteur Vitesse
task.spawn(function()
	local parentGui = LocalPlayer:WaitForChild("PlayerGui")
	local hud = parentGui:WaitForChild("ShidoTouchHUD", 10)
	if hud then
		-- Bouton 360°
		if not hud:FindFirstChild("Spin360Btn") then
			local spin360Btn = Instance.new("TextButton")
			spin360Btn.Name = "Spin360Btn"
			spin360Btn.Size = UDim2.new(0, 74, 0, 44)
			spin360Btn.Position = UDim2.new(1, -210, 1, -275)
			spin360Btn.BackgroundColor3 = Color3.fromRGB(220, 80, 140)
			spin360Btn.TextColor3 = Color3.new(1, 1, 1)
			spin360Btn.Font = Enum.Font.GothamBold
			spin360Btn.TextSize = 12
			spin360Btn.Text = "360°"
			spin360Btn.Parent = hud
			Instance.new("UICorner", spin360Btn).CornerRadius = UDim.new(0, 8)
			spin360Btn.MouseButton1Click:Connect(DoCar360)
		end

		-- Bouton Vitesse Fly (remplace Haut / Bas)
		if not hud:FindFirstChild("FlySpeedCycleBtn") then
			local speedPresets = {1, 2, 5, 10, 20}
			local presetIdx = 2
			local flySpeedBtn = Instance.new("TextButton")
			flySpeedBtn.Name = "FlySpeedCycleBtn"
			flySpeedBtn.Size = UDim2.new(0, 88, 0, 52)
			flySpeedBtn.Position = UDim2.new(0, 20, 0.5, -26)
			flySpeedBtn.BackgroundColor3 = Color3.fromRGB(60, 140, 230)
			flySpeedBtn.TextColor3 = Color3.new(1, 1, 1)
			flySpeedBtn.Font = Enum.Font.GothamBold
			flySpeedBtn.TextSize = 12
			flySpeedBtn.Text = "SPD: " .. flySpeedMultiplier .. "x"
			flySpeedBtn.Parent = hud
			Instance.new("UICorner", flySpeedBtn).CornerRadius = UDim.new(0, 10)

			flySpeedBtn.MouseButton1Click:Connect(function()
				presetIdx = (presetIdx % #speedPresets) + 1
				flySpeedMultiplier = speedPresets[presetIdx]
				flySpeedBtn.Text = "SPD: " .. flySpeedMultiplier .. "x"
				pcall(function()
					flySpeedSlider:Set(flySpeedMultiplier)
				end)
				Rayfield:Notify({ Title = "Vitesse Fly", Content = "Vitesse réglée sur " .. flySpeedMultiplier .. "x", Duration = 1.5 })
			end)
		end

		-- Compteur de vitesse en haut de l'écran
		if not hud:FindFirstChild("SpeedometerLabel") then
			local speedo = Instance.new("TextLabel")
			speedo.Name = "SpeedometerLabel"
			speedo.Size = UDim2.new(0, 170, 0, 34)
			speedo.Position = UDim2.new(0.5, -85, 0, 12)
			speedo.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
			speedo.BackgroundTransparency = 0.25
			speedo.TextColor3 = Color3.fromRGB(255, 255, 255)
			speedo.Font = Enum.Font.GothamBold
			speedo.TextSize = 14
			speedo.Text = "0 MPH | 0 KM/H"
			speedo.Parent = hud
			Instance.new("UICorner", speedo).CornerRadius = UDim.new(0, 8)

			RunService.Heartbeat:Connect(function()
				if not hud.Enabled then return end
				local seat = GetSeat()
				local part = (seat and GetVehicleRoot(seat)) or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
				if part then
					local studsPerSec = part.AssemblyLinearVelocity.Magnitude
					local mph = math.floor(studsPerSec * 0.626)
					local kmh = math.floor(mph * 1.609)
					speedo.Text = mph .. " MPH | " .. kmh .. " KM/H"
				end
			end)
		end
	end
end)


-- ========= EXTENSION : PARAMÈTRES AVANCÉS & GESTION GUI PC =========
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")

local hiddenGuisCache = {}

local function setTouchHudVisible(visible)
	local pGui = LocalPlayer:FindFirstChild("PlayerGui")
	local hud = pGui and pGui:FindFirstChild("ShidoTouchHUD")
	if hud then
		hud.Enabled = visible
	end
end

local function setSpeedoVisible(visible)
	local pGui = LocalPlayer:FindFirstChild("PlayerGui")
	local hud = pGui and pGui:FindFirstChild("ShidoTouchHUD")
	local speedo = hud and hud:FindFirstChild("SpeedometerLabel")
	if speedo then
		speedo.Visible = visible
	end
end

local function toggleOtherPlayerGuis(hideOthers)
	local pGui = LocalPlayer:FindFirstChild("PlayerGui")
	if not pGui then return end

	if hideOthers then
		for _, gui in ipairs(pGui:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Name ~= "ShidoTouchHUD" and gui.Name ~= "Rayfield" then
				if hiddenGuisCache[gui] == nil then
					hiddenGuisCache[gui] = gui.Enabled
				end
				gui.Enabled = false
			end
		end
	else
		for gui, prevEnabled in pairs(hiddenGuisCache) do
			if gui and gui.Parent then
				gui.Enabled = prevEnabled
			end
		end
		hiddenGuisCache = {}
	end
end

local function setCoreGuiElement(coreType, enabled)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(coreType, enabled)
	end)
end

-- Paramètres additionnels de précision pour le Fly & Physique
local gyroResponsivenessP = 8000
local gyroDampingD = 350
local autoLevelOnIdle = true
local autoRespawnVehicleAssist = true
local shadowOptEnabled = false
local savedGlobalShadows = Lighting.GlobalShadows

RunService.Heartbeat:Connect(function()
	if GyroHandler and GyroHandler.Parent then
		GyroHandler.P = gyroResponsivenessP
		GyroHandler.D = gyroDampingD
	end
end)

local SettingsTab = Window:CreateTab("Paramètres & GUI PC", 4483362458)

-- SECTION 1 : RETIRER / GÉRER LES GUI (SPÉCIAL PC & ÉCRAN PROPRE)
SettingsTab:CreateSection("Gestion des GUI (PC & Écran Propre)")

SettingsTab:CreateToggle({
	Name = "Retirer le HUD Tactile Mobile",
	CurrentValue = not showTouchPedals,
	Callback = function(v)
		showTouchPedals = not v
		setTouchHudVisible(not v)
	end
})

SettingsTab:CreateToggle({
	Name = "Retirer le Compteur MPH / KM/H",
	CurrentValue = false,
	Callback = function(v)
		setSpeedoVisible(not v)
	end
})

SettingsTab:CreateToggle({
	Name = "Retirer le Cercle FOV de l'Aimbot",
	CurrentValue = not _G.megaShowFOV,
	Callback = function(v)
		_G.megaShowFOV = not v
		if fovCircle then
			fovCircle.Visible = not v
		end
	end
})

SettingsTab:CreateToggle({
	Name = "Masquer les Autres ScreenGui du Jeu (PC)",
	CurrentValue = false,
	Callback = function(v)
		toggleOtherPlayerGuis(v)
	end
})

SettingsTab:CreateToggle({
	Name = "Retirer Liste des Joueurs Roblox (PlayerList)",
	CurrentValue = false,
	Callback = function(v)
		setCoreGuiElement(Enum.CoreGuiType.PlayerList, not v)
	end
})

SettingsTab:CreateToggle({
	Name = "Retirer le Chat Roblox",
	CurrentValue = false,
	Callback = function(v)
		setCoreGuiElement(Enum.CoreGuiType.Chat, not v)
	end
})

SettingsTab:CreateToggle({
	Name = "Retirer le Backpack / Barre d'Outils",
	CurrentValue = false,
	Callback = function(v)
		setCoreGuiElement(Enum.CoreGuiType.Backpack, not v)
	end
})

-- SECTION 2 : PARAMÈTRES DÉTAILLÉS DU FLY
SettingsTab:CreateSection("Paramètres Avancés du Fly")

SettingsTab:CreateSlider({
	Name = "Vitesse Avant / Arrière Fly",
	Range = {20, 400},
	Increment = 10,
	Suffix = " st/s",
	CurrentValue = forwardVelocity,
	Callback = function(v)
		forwardVelocity = v
	end
})

SettingsTab:CreateSlider({
	Name = "Vitesse Gauche / Droite Fly",
	Range = {20, 400},
	Increment = 10,
	Suffix = " st/s",
	CurrentValue = leftVelocity,
	Callback = function(v)
		leftVelocity = v
		rightVelocity = v
	end
})

SettingsTab:CreateSlider({
	Name = "Vitesse Montée / Descente Fly",
	Range = {10, 300},
	Increment = 10,
	Suffix = " st/s",
	CurrentValue = upVelocity,
	Callback = function(v)
		upVelocity = v
		downVelocity = v
	end
})

SettingsTab:CreateSlider({
	Name = "Réactivité Orientation Fly (Gyro P)",
	Range = {1000, 25000},
	Increment = 500,
	Suffix = " P",
	CurrentValue = gyroResponsivenessP,
	Callback = function(v)
		gyroResponsivenessP = v
	end
})

SettingsTab:CreateSlider({
	Name = "Amortissement Orientation Fly (Gyro D)",
	Range = {50, 2000},
	Increment = 50,
	Suffix = " D",
	CurrentValue = gyroDampingD,
	Callback = function(v)
		gyroDampingD = v
	end
})

-- SECTION 3 : PARAMÈTRES DÉTAILLÉS VÉHICULE & PHYSIQUE
SettingsTab:CreateSection("Paramètres Détaillés Véhicule & Physique")

SettingsTab:CreateSlider({
	Name = "Portée Détection Mode Bélier",
	Range = {5, 45},
	Increment = 1,
	Suffix = " studs",
	CurrentValue = 14,
	Callback = function(v)
		-- Mise à jour dynamique via variable globale si besoin
		_G.shidoRamRange = v
	end
})

SettingsTab:CreateSlider({
	Name = "Puissance Fling Mode Bélier",
	Range = {50, 600},
	Increment = 25,
	Suffix = " f",
	CurrentValue = ramPower,
	Callback = function(v)
		ramPower = v
	end
})

SettingsTab:CreateSlider({
	Name = "Portée Raycast Stick to Ground",
	Range = {4, 30},
	Increment = 1,
	Suffix = " studs",
	CurrentValue = 12,
	Callback = function(v)
		_G.shidoStickRange = v
	end
})

SettingsTab:CreateToggle({
	Name = "Optimisation Ombres (Boost FPS PC)",
	CurrentValue = false,
	Callback = function(v)
		shadowOptEnabled = v
		if v then
			savedGlobalShadows = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
		else
			Lighting.GlobalShadows = savedGlobalShadows
		end
	end
})

SettingsTab:CreateButton({
	Name = "Réinitialiser Tous les Paramètres Par Défaut",
	Callback = function()
		velocityMult = 0.5
		velocityMult2 = 0.4
		jumpPower = 50
		maxMPH = 1000
		accelerationMPH = 300
		flySpeedMultiplier = 2
		forwardVelocity = 100
		leftVelocity = 100
		rightVelocity = 100
		upVelocity = 60
		downVelocity = 60
		cameraLeanIntensity = 0.35
		gyroResponsivenessP = 8000
		gyroDampingD = 350
		customWalkSpeed = 32
		customJumpPower = 80
		spinBotSpeed = 35
		thirdPersonZoom = 12
		cruiseSpeedMPH = 120
		ramPower = 150
		toggleOtherPlayerGuis(false)
		setCoreGuiElement(Enum.CoreGuiType.PlayerList, true)
		setCoreGuiElement(Enum.CoreGuiType.Chat, true)
		setCoreGuiElement(Enum.CoreGuiType.Backpack, true)
		setSpeedoVisible(true)
		Rayfield:Notify({ Title = "Paramètres", Content = "Paramètres réinitialisés !", Duration = 2 })
	end
})
