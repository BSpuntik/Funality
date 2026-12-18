do
local ctx
local _G=SharedState
local W=Workspace
local R=RunService
local function spiderConnect(signal,callback)
 if signal==RunService.Heartbeat then return ctx:connect(callback)end
 return ctx:listen(signal,callback)
end
local SpiderLegs,SpiderLegsSolve,SpiderLegsFoothold,SpiderLegsMoveInput,SpiderLegsWallAbove,SpiderLegsFindWallTop,SpiderLegsJumpHeld,SpiderLegsJumpAim,SpiderLegsCreateJumpButton,SpiderLegsCreate,SpiderLegsAlignToy,SpiderLegsDestroy
SpiderLegs = {
	session = 0,
	parts = {},
	legs = {},
	folder = nil,
	conn = nil,
	lift = nil,
	toyType = "LadderLightBrown",
	rotation = CFrame.identity,
	autoFit = true,
	toyLength = 22,
	height = 18,
	segLength = 20.240000000000002,
	spread = 5,
	frontSpread = 6,
	legCount = 4,
	segCount = 3,
	activeSegCount = nil,
	stepDistance = 7,
	stepTime = 0.3,
	stepHeight = 4,
	climbEnabled = true,
	climbDistance = 0.5,
	climbSpeed = 20,
	uprightTime = 0,
	exitForward = nil,
	climbState = nil,
	ceilNormal = nil,
	ceilPoint = nil,
	ceilReflect = false,
	ceilAxis = nil,
	wallFlip = false,
	holdUntilRelease = false,
	arc = nil,
	climbTarget = nil,
	climbUp = nil,
	climbForward = nil,
	climbNormal = nil,
	climbWallPoint = nil,
	surfaceUp = nil,
	orient = nil,
	platformStandSet = false,
	jumpEnabled = true,
	jumpHeight = 60,
	jumpChargeTime = 1,
	jumpState = nil,
	jumpCharge = 0,
	jumpArmed = false,
	jump = nil,
	groundY = nil,
	landTime = 0,
	jumpGui = nil,
	jumpFill = nil,
	jumpTouch = false,
	jumpTouchInput = nil
}

do
	SpiderLegsSolve = function(p544, p545, p546, p547, p548)
		local v1994 = p547 * p548
		local v1995 = p545 - p544
		local Magnitude = v1995.Magnitude

		if Magnitude < 0.01 then
			p545 = p544 - Vector3.new(0, 0.01, 0)
			v1995 = p545 - p544
			Magnitude = 0.01
		end

		if v1994 * 0.999 < Magnitude then
			p545 = p544 + v1995.Unit * v1994 * 0.999
		end

		local t79 = {}

		for i = 1, p548 + 1 do
			local v1999 = (i - 1) / p548

			t79[i] = p544:Lerp(p545, v1999) + p546 * p547 * math.sin(math.pi * v1999) * (1.2 - 0.6 * v1999)
		end

		for i = 1, 10 do
			t79[p548 + 1] = p545

			for i2 = p548, 1, -1 do
				t79[i2] = t79[i2 + 1] + (t79[i2] - t79[i2 + 1]).Unit * p547
			end

			t79[1] = p544

			for i2 = 2, p548 + 1 do
				t79[i2] = t79[i2 - 1] + (t79[i2] - t79[i2 - 1]).Unit * p547
			end
		end

		return t79
	end
end

SpiderLegsFoothold = function(p549, p550, p551, p552, p553, p554, p555)
	local v2003 = p549 + p550
	local Magnitude = p550.Magnitude

	if p555 and Magnitude > 0.1 then
		local hit_ = W:Raycast(p549, p550.Unit * (Magnitude + 2), p554)

		if hit_ then
			return hit_.Position, hit_.Normal
		end
	end

	local hit_ = W:Raycast(v2003 + p551 * 5, -p551 * (5 + p552 + p553), p554)

	if hit_ then
		return hit_.Position, hit_.Normal
	end

	if p555 and Magnitude > 0.1 then
		for _, v in ipairs({
			0.5,
			2.5
		}) do
			local hit_2 = W:Raycast(v2003 - p551 * (p552 + v), -p550.Unit * (Magnitude + 2), p554)

			if hit_2 then
				return hit_2.Position, hit_2.Normal
			end
		end
	end

	return nil
end

do
	local u2010

	SpiderLegsMoveInput = function(p556)
		if u2010 == nil then
			local PlayerModule = LocalPlayer:FindFirstChild("PlayerScripts") and LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")

			if PlayerModule then
				local ok, result2 = pcall(function()
					return require(PlayerModule):GetControls()
				end)

				u2010 = ok and result2 or false
			end
		end

		if u2010 and W.CurrentCamera then
			local ok, result2 = pcall(u2010.GetMoveVector, u2010)

			if ok and typeof(result2) == "Vector3" then
				if result2.Magnitude < 0.01 then
					local MoveDirection = p556 and p556.MoveDirection or Vector3.zero

					return MoveDirection
				end

				local _, v2018 = W.CurrentCamera.CFrame:ToEulerAnglesYXZ()
				local v2019 = CFrame.Angles(0, v2018, 0):VectorToWorldSpace(Vector3.new(result2.X, 0, result2.Z))
				local Unit = v2019.Magnitude > 1 and v2019.Unit or v2019

				return Unit
			end
		end

		local MoveDirection = p556 and p556.MoveDirection or Vector3.zero

		return MoveDirection
	end
end

SpiderLegsWallAbove = function(p557, p558, p559, p560, p561)
	local v2022 = Vector3.yAxis - p558 * p558.Y
	local v2023 = (v2022.Magnitude > 0.01 and v2022.Unit or Vector3.yAxis) * (p561 or 1)

	for i = 2, 12, 2 do
		local hit_ = W:Raycast(p557 + v2023 * i, -p558 * p559, p560)

		if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
			return true
		end
	end

	return false
end
SpiderLegsFindWallTop = function(p562, p563, p564, p565)
	local Position

	for _, v in ipairs({
		0.25,
		0.75,
		1.5,
		3
	}) do
		local hit_ = W:Raycast(p562 - p563 * v + Vector3.yAxis * 4, Vector3.new(0, -8, 0), p565)

		if hit_ and hit_.Normal.Y > 0.6 then
			Position = hit_.Position

			break
		end
	end

	if not Position then
		return nil
	end

	local vector3 = Vector3.new(p562.X, Position.Y, p562.Z)
	local hit_ = W:Raycast(vector3 - p563 * p564 + Vector3.yAxis * 4, Vector3.new(0, -8, 0), p565)

	return vector3, hit_ and hit_.Normal.Y > 0.6 and hit_.Position.Y or nil
end

do
	SpiderLegsJumpHeld = function()
		local UserInputService2 = game:GetService("UserInputService")

		if UserInputService2:GetFocusedTextBox() then
			return false
		end

		if SpiderLegs.jumpTouchInput and (SpiderLegs.jumpTouchInput.UserInputState == Enum.UserInputState.End or SpiderLegs.jumpTouchInput.UserInputState == Enum.UserInputState.Cancel) then
			SpiderLegs.jumpTouch = false
			SpiderLegs.jumpTouchInput = nil
		end

		return SpiderLegs.jumpTouch or UserInputService2:IsKeyDown(Enum.KeyCode.Space) or UserInputService2:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
	end
end

SpiderLegsJumpAim = function(p566, p567, p568, p569, p570, p571)
	local vector3 = Vector3.new(p567.Normal.X, 0, p567.Normal.Z)

	if vector3.Magnitude < 0.01 then
		return nil
	end

	local Unit = vector3.Unit
	local Position = p567.Position
	local v2036 = p566.Y + p568 + 2

	if v2036 <= Position.Y then
		return nil
	end

	local Y
	local v2038, v2039, v2040 = ipairs({
		1,
		2.5
	})
	local v2041 = geniter(v2038, v2039, v2040)

	while true do
		local v2042 = table.pack(v2041())

		if not v2042[1] then
			break
		end

		local v2043 = Position - Unit * v2042[3]
		local hit_ = W:Raycast(Vector3.new(v2043.X, v2036, v2043.Z), Vector3.new(0, Position.Y - v2036, 0), p571)

		if hit_ and hit_.Normal.Y > 0.6 and Position.Y < hit_.Position.Y then
			Y = hit_.Position.Y

			break
		end
	end

	if not Y or p568 < Y + p569 + 2 - p566.Y then
		return nil
	end

	local vector32 = Vector3.new(Position.X - p566.X, 0, Position.Z - p566.Z)

	if vector32.Magnitude > 0.01 then
		if W:Raycast(Vector3.new(p566.X, Y + 1.5, p566.Z), vector32.Unit * (vector32.Magnitude + 3), p571) then
			return nil
		end
	end

	local v2046, v2047, v2048 = ipairs({
		p570,
		4,
		2
	})

	for _, v in v2046, v2047, v2048 do
		local v2051 = Position - Unit * v
		local hit_ = W:Raycast(Vector3.new(v2051.X, Y + 3, v2051.Z), Vector3.new(0, -6, 0), p571)

		if hit_ and hit_.Normal.Y > 0.6 and math.abs(hit_.Position.Y - Y) < 2 then
			return {
				face = Position,
				n = Unit,
				edgeY = Y + 4,
				landY = hit_.Position.Y + p569,
				land = hit_.Position
			}
		end
	end

	return nil
end
SpiderLegsCreateJumpButton = function()
	if not game:GetService("UserInputService").TouchEnabled or SpiderLegs.jumpGui and SpiderLegs.jumpGui.Parent then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")

	ScreenGui.Name = "SpiderLegsJump"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 10

	local ViewportSize = W.CurrentCamera and W.CurrentCamera.ViewportSize or Vector2.new(1000, 1000)
	local v2055 = math.min(ViewportSize.X, ViewportSize.Y) <= 500
	local v2056 = v2055 and 70 or 120
	local TextButton = Instance.new("TextButton")

	TextButton.Name = "JumpButton"
	TextButton.Size = UDim2.fromOffset(v2056, v2056)
	TextButton.Position = v2055 and UDim2.new(1, -(v2056 * 1.5 - 10), 1, -v2056 - 20) or UDim2.new(1, -(v2056 * 1.5 - 10), 1, -v2056 * 1.75)
	TextButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	TextButton.BackgroundTransparency = 0.45
	TextButton.AutoButtonColor = false
	TextButton.Text = ""
	TextButton.Parent = ScreenGui
	Instance.new("UICorner", TextButton).CornerRadius = UDim.new(1, 0)

	local UIStroke = Instance.new("UIStroke")

	UIStroke.Color = Color3.fromRGB(255, 255, 255)
	UIStroke.Transparency = 0.3
	UIStroke.Thickness = 2
	UIStroke.Parent = TextButton

	local Frame = Instance.new("Frame")

	Frame.AnchorPoint = Vector2.new(0.5, 0.5)
	Frame.Position = UDim2.fromScale(0.5, 0.5)
	Frame.Size = UDim2.fromScale(0, 0)
	Frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Frame.BackgroundTransparency = 0.55
	Frame.BorderSizePixel = 0
	Frame.Parent = TextButton
	Instance.new("UICorner", Frame).CornerRadius = UDim.new(1, 0)

	local TextLabel = Instance.new("TextLabel")

	TextLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	TextLabel.Position = UDim2.fromScale(0.5, 0.5)
	TextLabel.Size = UDim2.fromScale(0.7, 0.35)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.GothamBold
	TextLabel.Text = "JUMP"
	TextLabel.TextScaled = true
	TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	TextLabel.Parent = TextButton
	spiderConnect(TextButton.InputBegan,function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end

		SpiderLegs.jumpTouch = true
		SpiderLegs.jumpTouchInput = input

		local connection

		connection = spiderConnect(input:GetPropertyChangedSignal("UserInputState"),function()
			local UserInputState = input.UserInputState

			if UserInputState == Enum.UserInputState.End or UserInputState == Enum.UserInputState.Cancel then
				connection:Disconnect()

				if SpiderLegs.jumpTouchInput == input then
					SpiderLegs.jumpTouch = false
					SpiderLegs.jumpTouchInput = nil
				end
			end
		end)
	end)
	ScreenGui.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	SpiderLegs.jumpGui = ScreenGui
	SpiderLegs.jumpFill = Frame
end
SpiderLegsCreate = function()
	if SpiderLegs.folder and SpiderLegs.folder.Parent then
		return
	end

	local Folder = Instance.new("Folder")

	Folder.Name = "SpiderLegsRig"
	Folder.Parent = W
	SpiderLegs.folder = Folder
	table.clear(SpiderLegs.parts)
	table.clear(SpiderLegs.legs)
	SpiderLegs.activeSegCount = SpiderLegs.segCount
	SpiderLegsCreateJumpButton()

	local v2064 = SpiderLegs.legCount == 4 and {
		{
			side = 1,
			front = 1,
			group = 1
		},
		{
			side = -1,
			front = 1,
			group = 2
		},
		{
			side = 1,
			front = -1,
			group = 2
		},
		{
			side = -1,
			front = -1,
			group = 1
		}
	} or {
		{
			side = 1,
			front = 0,
			group = 1
		},
		{
			side = -1,
			front = 0,
			group = 2
		}
	}

	for i, v in ipairs(v2064) do
		SpiderLegs.legs[i] = {
			side = v.side,
			front = v.front,
			group = v.group,
			planted = nil,
			foot = nil,
			stepping = false
		}

		for i2 = 1, SpiderLegs.segCount do
			local Part_ = Instance.new("Part")

			Part_.Size = Vector3.new(1, 1, 1)
			Part_.Anchored = false
			Part_.CanCollide = false
			Part_.CanQuery = false
			Part_.CanTouch = false
			Part_.Massless = true
			Part_.Transparency = 1

			local Attachment = Instance.new("Attachment", Part_)

			Attachment.Name = "Attachment"
			Attachment.CFrame = SpiderLegs.rotation

			local BodyVelocity = Instance.new("BodyVelocity", Part_)

			BodyVelocity.Velocity = Vector3.zero
			BodyVelocity.MaxForce = Vector3.new(100000, 100000, 100000)
			BodyVelocity.P = 1250
			Part_.Parent = Folder
			table.insert(SpiderLegs.parts, {
				part = Part_,
				leg = i,
				seg = i2
			})
		end
	end

	local raycastParams = RaycastParams.new()

	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.IgnoreWater = false
	SpiderLegs.conn = spiderConnect(R.Heartbeat,function(dt)
		if not _G.UniversalPlayerRoot or not _G.UniversalPlayerRoot.Parent then
			return
		end

		local CFrame_ = _G.UniversalPlayerRoot.CFrame
		local Humanoid = _G.UniversalPlayerRoot.Parent:FindFirstChildOfClass("Humanoid")
		local v2074 = SpiderLegsMoveInput(Humanoid)
		local filterDescendantsInstances = {
			Folder,
			_G.UniversalPlayerRoot.Parent
		}
		local v2076 = W:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")

		if v2076 then
			table.insert(filterDescendantsInstances, v2076)
		end

		local PlotPlayerIsOwner = _G.PlotPlayerIsOwner and W.PlotItems:FindFirstChild(tostring(_G.PlotPlayerIsOwner))

		if PlotPlayerIsOwner then
			table.insert(filterDescendantsInstances, PlotPlayerIsOwner)
		end

		raycastParams.FilterDescendantsInstances = filterDescendantsInstances

		local activeSegCount = SpiderLegs.activeSegCount or SpiderLegs.segCount
		local v2079 = SpiderLegs.segLength * activeSegCount
		local v2080 = math.min(SpiderLegs.height, v2079 * 0.85)
		local v2081 = v2080 * SpiderLegs.climbDistance
		local v2082 = #SpiderLegs.parts > 0
		local v2083, v2084, v2085 = ipairs(SpiderLegs.parts)
		local v2086 = geniter(v2083, v2084, v2085)

		while true do
			local v2087 = table.pack(v2086())

			if not v2087[1] then
				break
			end

			local v2088 = v2087[3]

			if not v2088.toy or not v2088.toy.Parent then
				v2082 = false

				break
			end
		end

		local v2089 = math.max(4, v2080 - v2081)
		local Unit = v2074.Magnitude > 0.1 and v2074.Unit or Vector3.zero

		local function v2091(p572, p573, p574)
			local hit_ = W:Raycast(p572, -p573 * p574, raycastParams)

			return hit_ and math.abs(hit_.Normal.Y) < 0.7 and hit_ or nil
		end
		local function v2093(p575)
			local n39 = 0

			for _, leg in ipairs(SpiderLegs.legs) do
				if leg.planted and not (leg.stepping or leg.noTarget) then
					local v2097 = leg.planted - _G.UniversalPlayerRoot.Position

					if v2097:Dot(p575) < 0 then
						n39 = math.max(n39, v2097.Magnitude / v2079)
					end
				end
			end

			local v2098 = math.clamp((0.8 - n39) / 0.2, 0.3, 1)

			if SpiderLegs.climbTarget and (_G.UniversalPlayerRoot.Position - SpiderLegs.climbTarget).Magnitude > 6 then
				v2098 = math.min(v2098, 0.3)
			end

			return SpiderLegs.climbSpeed * v2098 * dt
		end
		local function v2099()
			local v2100 = -(SpiderLegs.climbNormal or CFrame_.LookVector)
			local vector3 = Vector3.new(v2100.X, 0, v2100.Z)

			SpiderLegs.exitForward = vector3.Magnitude > 0.01 and vector3.Unit or Vector3.new(0, 0, -1)
			SpiderLegs.uprightTime = 0.6
			SpiderLegs.climbState = nil
			SpiderLegs.arc = nil
		end
		local function v2102(p576)
			SpiderLegs.exitForward = p576
			SpiderLegs.uprightTime = 0.1
			SpiderLegs.climbState = nil
			SpiderLegs.arc = nil
		end
		local function v2103(p577, p578, p579, p580)
			local Unit2 = Vector3.new(p579.X, 0, p579.Z).Unit
			local v2105 = Vector3.yAxis:Cross(Unit2)
			local climbTarget = SpiderLegs.climbTarget
			local v2107 = p577 + v2105 * (climbTarget - p577):Dot(v2105)
			local v2108 = climbTarget - v2107
			local v2109 = math.atan2(p580:Dot(Vector3.yAxis), p580:Dot(Unit2))
			local Magnitude = v2108.Magnitude
			local vector3 = Vector3.yAxis
			local v2112 = v2108 - (Unit2 * math.cos(v2109) + vector3 * math.sin(v2109)) * Magnitude

			SpiderLegs.climbState = "over"
			SpiderLegs.arc = {
				edge = v2107,
				nh = Unit2,
				right = v2105,
				a0 = v2109,
				rho0 = Magnitude,
				corr = v2112,
				len = math.max(1, (1.5707963267948966 - v2109) * (Magnitude + v2080) / 2 + v2112.Magnitude),
				q = 0,
				uEnd = p578 and SpiderLegs.frontSpread + 4 or 0,
				roofY = p578 or v2107.Y
			}
			SpiderLegs.climbUp = p580
			SpiderLegs.climbForward = Vector3.yAxis * math.cos(v2109) - Unit2 * math.sin(v2109)
		end

		local v2113 = math.max(2, v2081 * 0.4)

		if v2074.Magnitude < 0.1 then
			SpiderLegs.idleTime = (SpiderLegs.idleTime or 0) + dt

			if SpiderLegs.idleTime > 0.15 then
				SpiderLegs.wallFlip = false
				SpiderLegs.ceilReflect = false
			end
		else
			SpiderLegs.idleTime = 0
		end

		local function v2114(p581)
			local vector3 = Vector3.new(p581.X, 0, p581.Z)

			return vector3.Magnitude > 0.01 and vector3.Unit or nil
		end
		local function v2116(p582, p583, p584)
			local hit_ = W:Raycast(p582, -p583 * p584, raycastParams)

			return hit_ and hit_.Normal.Y < -0.7 and hit_ or nil
		end
		local function v2118(p585, p586, p587, p588, p589)
			if p585 ~= "wall" then
				local v2119 = v2074

				if p588 and p589 then
					v2119 -= p589 * (2 * v2119:Dot(p589))
				end

				return v2119 - p586 * v2119:Dot(p586)
			end

			local v2120 = Vector3.yAxis - p586 * Vector3.yAxis:Dot(p586)
			local Unit2 = v2120.Magnitude > 0.01 and v2120.Unit or Vector3.yAxis
			local v2122 = Unit2:Cross(p586)

			return Unit2 * (v2074:Dot(-p586) * (p587 and -1 or 1)) + v2122 * v2074:Dot(v2122)
		end
		local function v2123(p590, p591, p592)
			local v2124 = p592

			if p590 and p591 then
				v2124 = p592 - p591 * (2 * p592:Dot(p591))
			end

			return v2124:Dot(p592) > 0
		end
		local function v2125(p593, p594, p595, p596, p597)
			local v2126 = p596.Normal - p595 * p596.Normal:Dot(p595)

			if v2126.Magnitude < 0.3 then
				return false
			end

			local Unit2 = v2126.Unit
			local v2128 = p597 - p595 * (p597 - p594):Dot(p595)
			local v2129 = v2128 - Unit2 * (v2128 - p596.Position):Dot(Unit2)
			local v2130 = (p597 - v2129):Dot(Unit2)
			local v2131 = (p597 - v2128):Dot(p595)

			for _, v in ipairs({
				v2113,
				v2113 * 0.5,
				1
			}) do
				local v2134 = math.min(v, v2130 - v2081)

				if v2134 >= 0.99 then
					local v2135 = v2129 + Unit2 * v2081 + p595 * (v2131 + v2134)
					local v2136

					if p593 == "wall" then
						v2136 = v2116(v2135, Unit2, v2081 + 4)
					else
						v2136 = v2091(v2135, Unit2, v2081 + 4)
					end

					if not v2136 then
						continue
					end

					SpiderLegs.climbState = "corner"
					SpiderLegs.arc = {
						aKind = p593,
						base = v2129,
						nA = p595,
						nB = Unit2,
						right = p595:Cross(Unit2),
						h = v2131,
						r = v2134,
						s = -(v2130 - v2081 - v2134),
						lat = 0,
						flip = SpiderLegs.wallFlip,
						reflect = SpiderLegs.ceilReflect,
						axis = SpiderLegs.ceilAxis
					}
					SpiderLegs.climbTarget = p597
					SpiderLegs.climbUp = p595
					SpiderLegs.climbForward = -Unit2

					return true
				end
			end

			return false
		end
		local function v2137(p598, p599, p600, p601, p602, p603, p604)
			local v2138 = p600:Cross(p601)

			if v2138.Magnitude < 0.3 then
				return false
			end

			local Unit2 = v2138.Unit
			local v2140 = p599 + Unit2 * (p604 - p599):Dot(Unit2)
			local v2141 = p604 - v2140
			local v2142 = v2141 - Unit2 * v2141:Dot(Unit2)
			local Magnitude = v2142.Magnitude
			local v2144 = math.acos(math.clamp(p600:Dot(p601), -1, 1))
			local v2145 = v2142 - p600 * Magnitude

			SpiderLegs.climbState = "lip"
			SpiderLegs.arc = {
				aKind = p598,
				edge = v2140,
				u0 = p600,
				u1 = p601,
				phi = v2144,
				right = Unit2,
				pathA = p602,
				bNormal = p603,
				rho0 = Magnitude,
				corr = v2145,
				q = 0,
				len = math.max(1, v2144 * (Magnitude + v2081) / 2 + v2145.Magnitude),
				flip = SpiderLegs.wallFlip,
				reflect = SpiderLegs.ceilReflect,
				axis = SpiderLegs.ceilAxis
			}
			SpiderLegs.climbTarget = p604
			SpiderLegs.climbUp = p600
			SpiderLegs.climbForward = p602

			return true
		end
		local function v2146(p605, p606, p607, p608, p609)
			local hit_ = W:Raycast(p605.Position + p607 * (p609 + 2) - p606 * 0.5, -p607 * (p609 + 3), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
				if hit_.Normal:Dot(p607) > 0.7 then
					local v2148 = hit_.Normal - p606 * hit_.Normal:Dot(p606)

					if v2148.Magnitude < 0.3 then
						return false
					end

					local Unit2 = v2148.Unit

					return v2137("ceil", hit_.Position + p606 * (p605.Position - hit_.Position):Dot(p606), p606, Unit2, Unit2, hit_.Normal, p608)
				end
			end

			return false
		end
		local function v2150(p610, p611, p612, p613, p614)
			local hit_ = W:Raycast(p610 - p612 * (p614 + 2) - p611 * 0.5, p612 * (p614 + 2.5), raycastParams)

			if not hit_ or not (hit_.Normal.Y < -0.7) then
				return false
			end

			local v2152 = hit_.Normal - p611 * hit_.Normal:Dot(p611)
			local v2153 = p612:Dot(hit_.Normal)

			if v2152.Magnitude < 0.3 or math.abs(v2153) < 0.3 then
				return false
			end

			local Unit2 = v2152.Unit

			return v2137("wall", p610 + p612 * ((hit_.Position - p610):Dot(hit_.Normal) / v2153), p611, Unit2, -p612, hit_.Normal, p613)
		end

		local v2155 = SpiderLegsJumpHeld()
		local v2156 = not SpiderLegs.climbState and SpiderLegs.uprightTime <= 0 and v2082 and SpiderLegs.jumpState ~= "air" and SpiderLegs.groundY ~= nil and _G.UniversalPlayerRoot.Position.Y < SpiderLegs.groundY + v2080 + 3

		local function v2157()
			local v2158 = math.max(SpiderLegs.jumpCharge, 0.25)
			local Position = _G.UniversalPlayerRoot.Position
			local v2160 = SpiderLegs.jumpHeight * v2158
			local vector3 = Unit.Magnitude > 0 and Unit or v2114(CFrame_.LookVector) or Vector3.new(0, 0, -1)
			local WalkSpeed = Humanoid and Humanoid.WalkSpeed or 16
			local vector32 = Vector3.yAxis
			local assemblyLinearVelocity = Unit * math.max(WalkSpeed, 16) * (1 + v2158) + vector32 * math.sqrt(2 * W.Gravity * v2160)
			local v2165
			local hit_ = W:Raycast(Position, vector3 * (Unit.Magnitude > 0 and math.max(20, v2160 * 0.6) or 15), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.5 and vector3:Dot(-hit_.Normal) > 0.5 then
				v2165 = SpiderLegsJumpAim(Position, hit_, v2160, v2080, SpiderLegs.frontSpread + 4, raycastParams)
			end

			if v2165 then
				local v2167 = v2165.landY - Position.Y
				local v2168 = math.max(v2160, v2167 + 3, v2165.edgeY - Position.Y + 2)
				local v2169 = math.sqrt(2 * W.Gravity * v2168)
				local v2170 = v2169 / W.Gravity + math.sqrt(2 * (v2168 - v2167) / W.Gravity)
				local v2171 = Vector3.yAxis * v2169

				assemblyLinearVelocity = Vector3.new(v2165.land.X - Position.X, 0, v2165.land.Z - Position.Z) / v2170 + v2171
			end

			_G.UniversalPlayerRoot.AssemblyLinearVelocity = assemblyLinearVelocity
			_G.UniversalPlayerRoot.AssemblyAngularVelocity = Vector3.zero
			SpiderLegs.jumpState = "air"
			SpiderLegs.jumpCharge = 0
			SpiderLegs.jump = {
				time = 0,
				aim = v2165,
				forward = vector3
			}
		end

		if SpiderLegs.jumpState == "charge" then
			if SpiderLegs.jumpEnabled and v2156 then
				if v2155 then
					SpiderLegs.jumpCharge = math.min(1, SpiderLegs.jumpCharge + dt / SpiderLegs.jumpChargeTime)
				else
					v2157()
				end
			else
				SpiderLegs.jumpState = nil
				SpiderLegs.jumpCharge = 0
			end
		elseif SpiderLegs.jumpEnabled and v2156 and v2155 and SpiderLegs.jumpArmed then
			SpiderLegs.jumpState = "charge"
			SpiderLegs.jumpCharge = 0
		end

		SpiderLegs.jumpArmed = not v2155

		if not SpiderLegs.climbState and not SpiderLegs.jumpState and SpiderLegs.climbEnabled and v2082 and SpiderLegs.uprightTime <= 0 and v2074.Magnitude > 0.1 then
			local hit_ = W:Raycast(_G.UniversalPlayerRoot.Position, Unit * (v2081 + v2089 + 2), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit:Dot(-hit_.Normal) > 0.5 then
				local Unit2 = Vector3.new(hit_.Normal.X, 0, hit_.Normal.Z).Unit
				local v2174 = v2091(_G.UniversalPlayerRoot.Position, Unit2, v2081 + v2089 + 6)
				local hit_2 = W:Raycast(_G.UniversalPlayerRoot.Position, -Vector3.yAxis * (v2080 + 10), raycastParams)
				local v2176 = v2174 and (_G.UniversalPlayerRoot.Position - v2174.Position):Dot(Unit2)
				local v2177 = v2176 and math.clamp(v2176 - v2081, 3, v2089)

				if v2174 then
					local hit_3 = W:Raycast(v2174.Position + Unit2 * v2081, Vector3.yAxis * (v2177 + v2081 + 1), raycastParams)

					if hit_3 then
						v2177 = math.min(v2177, hit_3.Position.Y - v2174.Position.Y - v2081 - 1.5)
					end
				end

				if v2174 and hit_2 and hit_2.Normal.Y > 0.6 and v2177 >= 3 then
					local v2179

					if v2081 + v2177 <= v2176 then
						v2179 = -(v2176 - v2081 - v2177)
					else
						v2179 = math.asin(math.clamp((v2081 + v2177 - v2176) / v2177, 0, 1)) * v2177
					end

					SpiderLegs.climbState = "enter"
					SpiderLegs.climbNormal = v2174.Normal
					SpiderLegs.climbWallPoint = v2174.Position
					SpiderLegs.climbTarget = _G.UniversalPlayerRoot.Position
					SpiderLegs.wallFlip = false
					SpiderLegs.ceilReflect = false
					SpiderLegs.arc = {
						base = Vector3.new(v2174.Position.X, hit_2.Position.Y, v2174.Position.Z),
						nh = Unit2,
						right = Vector3.yAxis:Cross(Unit2),
						h = _G.UniversalPlayerRoot.Position.Y - hit_2.Position.Y,
						r = v2177,
						s = v2179,
						lat = 0
					}
				end
			end
		end

		if SpiderLegs.climbState == "enter" then
			local arc = SpiderLegs.arc
			local nh = arc.nh
			local right = arc.right
			local v2183 = 1.5707963267948966 * arc.r

			local function v2184(p615, p616)
				local h, n40, v2187

				if p615 <= 0 then
					v2187 = v2081 + arc.r - p615
					h = arc.h
					n40 = 0
				elseif p615 < v2183 then
					n40 = p615 / arc.r
					v2187 = v2081 + arc.r - arc.r * math.sin(n40)
					h = arc.h + arc.r - arc.r * math.cos(n40)
				else
					h = arc.h + arc.r + (p615 - v2183)
					n40 = 1.5707963267948966
					v2187 = v2081
				end

				return arc.base + nh * v2187 + Vector3.yAxis * h + right * p616, n40, v2187
			end

			local _, v2189 = v2184(arc.s, arc.lat)
			local v2190 = Vector3.yAxis * math.cos(v2189) + nh * math.sin(v2189)
			local v2191 = Vector3.yAxis * math.sin(v2189) - nh * math.cos(v2189)
			local v2192 = SpiderLegs.wallFlip and -1 or 1
			local v2193 = v2074:Dot(-nh) * v2192
			local v2194 = v2074:Dot(right)
			local v2195 = v2093(v2191 * v2193 + right * v2194)
			local v2196 = v2193 * v2195

			if v2196 > 0 and arc.s + v2196 > 0 and arc.s < arc.r * 0.1 then
				local v2197 = true

				for i = 1, math.min(2, #SpiderLegs.legs) do
					local v2199 = SpiderLegs.legs[i]

					if not v2199.onWall or v2199.stepping then
						v2197 = false
					end
				end

				arc.wait = (arc.wait or 0) + dt

				if not v2197 and arc.wait < 1.2 then
					v2196 = math.max(0, -arc.s)
				end
			end

			local s = arc.s + v2196
			local lat = arc.lat + v2194 * v2195
			local v2202, v2203, v2204 = v2184(s, lat)
			local v2205 = v2091(v2202, nh, v2204 + 4)

			if not (v2205 or lat == arc.lat) then
				lat = arc.lat

				local v2206

				v2202, v2203, v2206 = v2184(s, lat)
				v2205 = v2091(v2202, nh, v2206 + 4)
			end

			if s <= 0 and v2074.Magnitude > 0.1 and Unit:Dot(-nh) * v2192 < 0.3 then
				v2102(nil)

				if v2192 < 0 then
					SpiderLegs.holdUntilRelease = true
					SpiderLegs.holdTime = 0
				end
			elseif v2205 then
				arc.s = s
				arc.lat = lat
				SpiderLegs.climbNormal = v2205.Normal
				SpiderLegs.climbWallPoint = v2205.Position
				SpiderLegs.climbTarget = v2202
				SpiderLegs.climbUp = Vector3.yAxis * math.cos(v2203) + nh * math.sin(v2203)
				SpiderLegs.climbForward = (Vector3.yAxis * math.sin(v2203) - nh * math.cos(v2203)) * (arc.flip and -1 or 1)

				if v2183 <= s then
					SpiderLegs.climbState = "wall"
					SpiderLegs.wallHeading = SpiderLegs.climbForward
					SpiderLegs.arc = nil
				end
			else
				local v2207, v2208 = SpiderLegsFindWallTop(SpiderLegs.climbWallPoint, nh, SpiderLegs.frontSpread + 4, raycastParams)

				if v2207 then
					v2103(v2207, v2208, SpiderLegs.climbNormal, v2190)
				elseif v2189 < math.rad(30) then
					v2102(nil)
				else
					v2099()
				end
			end
		elseif SpiderLegs.climbState == "wall" then
			local climbNormal = SpiderLegs.climbNormal
			local Position
			local v2211 = v2081 + math.max(4, v2081 * 0.5)
			local v2212 = v2091(SpiderLegs.climbTarget, climbNormal, v2211)

			if v2212 then
				climbNormal = v2212.Normal
				Position = v2212.Position
			elseif SpiderLegsWallAbove(SpiderLegs.climbTarget, climbNormal, v2211, raycastParams) then
				Position = SpiderLegs.climbTarget - climbNormal * (SpiderLegs.climbTarget - SpiderLegs.climbWallPoint):Dot(climbNormal)
			end

			if Position then
				SpiderLegs.climbNormal = climbNormal
				SpiderLegs.climbWallPoint = Position

				local v2213 = Vector3.yAxis - climbNormal * Vector3.yAxis:Dot(climbNormal)
				local Unit2 = v2213.Magnitude > 0.01 and v2213.Unit or Vector3.yAxis
				local v2215 = Unit2:Cross(climbNormal)
				local v2216 = v2074:Dot(-climbNormal) * (SpiderLegs.wallFlip and -1 or 1)
				local v2217 = v2074:Dot(v2215)
				local v2218 = Unit2 * v2216 + v2215 * v2217
				local v2219 = v2093(v2218)
				local v2220 = Position + climbNormal * v2081
				local climbTarget = v2220 + v2218 * v2219
				local v2222 = false

				if math.abs(v2217) > 0.01 and not (v2091(climbTarget, climbNormal, v2211) or SpiderLegsWallAbove(climbTarget, climbNormal, v2211, raycastParams)) then
					climbTarget = v2220 + Unit2 * v2216 * v2219
				end

				if v2216 > 0 then
					local hit_ = W:Raycast(v2220, Unit2 * (v2081 + v2113 + 2), raycastParams)

					if hit_ then
						if hit_.Normal.Y < -0.7 and v2125("wall", Position, climbNormal, hit_, v2220) then
							v2222 = true
						elseif (hit_.Position - v2220):Dot(Unit2) < v2081 + 0.5 then
							climbTarget = v2220 + v2215 * v2217 * v2219
						end
					end
				elseif v2216 < 0 then
					local v2224 = v2220 + Unit2 * v2216 * v2219

					if not (v2091(v2224, climbNormal, v2211) or SpiderLegsWallAbove(v2224, climbNormal, v2211, raycastParams, -1)) then
						if v2150(Position, climbNormal, Unit2, v2220, -v2216 * v2219) then
							v2222 = true
						else
							climbTarget = v2220 + v2215 * v2217 * v2219
						end
					end
				end

				local wallHeading = SpiderLegs.wallHeading or Unit2
				local v2226 = wallHeading - climbNormal * wallHeading:Dot(climbNormal)
				local Unit3 = v2226.Magnitude > 0.01 and v2226.Unit or Unit2

				if v2218.Magnitude > 0.1 then
					local Unit4 = v2218.Unit
					local v2229 = math.clamp(math.atan2(Unit3:Cross(Unit4):Dot(climbNormal), Unit3:Dot(Unit4)), -6 * dt, 6 * dt)

					Unit3 = Unit3 * math.cos(v2229) + climbNormal:Cross(Unit3) * math.sin(v2229)
				end

				if not v2222 then
					SpiderLegs.wallHeading = Unit3
					SpiderLegs.climbTarget = climbTarget
					SpiderLegs.climbUp = climbNormal
					SpiderLegs.climbForward = Unit3
				end

				if not v2222 and v2216 < 0 then
					local hit_ = W:Raycast(climbTarget, -Vector3.yAxis * (v2080 + v2089 + 2), raycastParams)

					if hit_ and hit_.Normal.Y > 0.6 and climbTarget.Y - hit_.Position.Y <= v2080 + v2089 then
						local Unit4 = Vector3.new(climbNormal.X, 0, climbNormal.Z).Unit

						SpiderLegs.climbState = "enter"
						SpiderLegs.arc = {
							base = Vector3.new(Position.X, hit_.Position.Y, Position.Z),
							nh = Unit4,
							right = Vector3.yAxis:Cross(Unit4),
							h = v2080,
							r = v2089,
							s = 1.5707963267948966 * v2089,
							lat = 0,
							flip = Unit3:Dot(Unit2) < 0
						}
					end
				end
			else
				local v2232, v2233 = SpiderLegsFindWallTop(SpiderLegs.climbWallPoint, Vector3.new(climbNormal.X, 0, climbNormal.Z).Unit, SpiderLegs.frontSpread + 4, raycastParams)

				if v2232 then
					v2103(v2232, v2233, climbNormal, climbNormal)
				else
					v2099()
				end
			end
		elseif SpiderLegs.climbState == "over" then
			local arc = SpiderLegs.arc
			local nh = arc.nh
			local right = arc.right
			local v2237 = math.min(1, arc.q / arc.len)
			local v2238 = arc.a0 + (1.5707963267948966 - arc.a0) * v2237
			local v2239 = v2237 < 1 and Vector3.yAxis * math.cos(v2238) - nh * math.sin(v2238) or -nh
			local v2240 = v2074:Dot(-nh) * (SpiderLegs.wallFlip and -1 or 1)
			local v2241 = v2074:Dot(right)
			local v2242 = v2093(v2239 * v2240 + right * v2241)

			arc.q = math.max(0, arc.q + v2240 * v2242)
			arc.edge += right * v2241 * v2242

			local v2243 = math.min(1, arc.q / arc.len)
			local v2244 = math.max(0, arc.q - arc.len)
			local v2245 = arc.a0 + (1.5707963267948966 - arc.a0) * v2243
			local climbUp = nh * math.cos(v2245) + Vector3.yAxis * math.sin(v2245)
			local climbTarget = arc.edge + climbUp * (arc.rho0 + (v2080 - arc.rho0) * v2243) + arc.corr * (1 - v2243)

			if v2244 > 0 then
				climbTarget = arc.edge + Vector3.yAxis * (v2080 + (arc.roofY - arc.edge.Y) * (arc.uEnd > 0 and math.min(1, v2244 / arc.uEnd) or 1)) - nh * v2244
			end

			SpiderLegs.climbTarget = climbTarget
			SpiderLegs.climbUp = climbUp
			SpiderLegs.climbForward = Vector3.yAxis * math.cos(v2245) - nh * math.sin(v2245)

			if arc.len + arc.uEnd <= arc.q then
				local wallFlip = SpiderLegs.wallFlip

				v2102(-nh)

				if wallFlip then
					SpiderLegs.holdUntilRelease = true
					SpiderLegs.holdTime = 0
				end
			elseif arc.q <= 0 and v2240 < 0 then
				local climbNormal = SpiderLegs.climbNormal
				local Unit2 = (Vector3.yAxis - climbNormal * Vector3.yAxis:Dot(climbNormal)).Unit

				SpiderLegs.climbState = "wall"
				SpiderLegs.arc = nil
				SpiderLegs.climbTarget = SpiderLegs.climbWallPoint + climbNormal * v2081
				SpiderLegs.climbUp = climbNormal
				SpiderLegs.climbForward = Unit2
				SpiderLegs.wallHeading = Unit2
			end
		elseif SpiderLegs.climbState == "corner" then
			local arc = SpiderLegs.arc
			local nA = arc.nA
			local nB = arc.nB
			local right = arc.right
			local v2255 = arc.aKind == "wall"
			local v2256 = 1.5707963267948966 * arc.r

			local function v2257(p617, p618)
				local h, n41, v2260

				if p617 <= 0 then
					v2260 = v2081 + arc.r - p617
					h = arc.h
					n41 = 0
				elseif p617 < v2256 then
					n41 = p617 / arc.r
					v2260 = v2081 + arc.r - arc.r * math.sin(n41)
					h = arc.h + arc.r - arc.r * math.cos(n41)
				else
					h = arc.h + arc.r + (p617 - v2256)
					n41 = 1.5707963267948966
					v2260 = v2081
				end

				return arc.base + nB * v2260 + nA * h + right * p618, n41, v2260
			end
			local function v2261(p619, p620)
				if v2255 then
					return v2116(p619, nB, p620 + 4)
				end

				return v2091(p619, nB, p620 + 4)
			end

			local v2262 = v2118(arc.aKind, nA, arc.flip, arc.reflect, arc.axis)
			local v2263 = v2262:Dot(-nB)
			local v2264 = v2262:Dot(right)
			local _, v2266 = v2257(arc.s, arc.lat)
			local v2267 = v2093((nA * math.sin(v2266) - nB * math.cos(v2266)) * v2263 + right * v2264)
			local s = arc.s + v2263 * v2267
			local lat = arc.lat + v2264 * v2267
			local v2270, v2271, v2272 = v2257(s, lat)
			local v2273 = v2261(v2270, v2272)

			if not (v2273 or lat == arc.lat) then
				lat = arc.lat

				local v2274

				v2270, v2271, v2274 = v2257(s, lat)
				v2273 = v2261(v2270, v2274)
			end

			if s <= 0 and v2263 < 0 then
				SpiderLegs.arc = nil

				if v2255 then
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = nA
					SpiderLegs.climbWallPoint = v2270 - nA * arc.h
					SpiderLegs.wallFlip = arc.flip
				else
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = nA
					SpiderLegs.ceilPoint = v2270 - nA * arc.h

					local axis = arc.axis

					SpiderLegs.ceilReflect = arc.reflect
					SpiderLegs.ceilAxis = axis
				end

				SpiderLegs.climbTarget = v2270
				SpiderLegs.climbUp = nA
				SpiderLegs.climbForward = nB
				SpiderLegs.wallHeading = nB
			elseif v2273 then
				arc.s = s
				arc.lat = lat
				SpiderLegs.climbTarget = v2270
				SpiderLegs.climbUp = nA * math.cos(v2271) + nB * math.sin(v2271)
				SpiderLegs.climbForward = nA * math.sin(v2271) - nB * math.cos(v2271)

				if v2256 <= s then
					SpiderLegs.arc = nil
					SpiderLegs.wallHeading = SpiderLegs.climbForward

					if v2255 then
						SpiderLegs.climbState = "ceil"
						SpiderLegs.ceilNormal = v2273.Normal
						SpiderLegs.ceilPoint = v2273.Position
						SpiderLegs.ceilReflect = not arc.flip
						SpiderLegs.ceilAxis = v2114(nA)
					else
						SpiderLegs.climbState = "wall"
						SpiderLegs.climbNormal = v2273.Normal
						SpiderLegs.climbWallPoint = v2273.Position
						SpiderLegs.wallFlip = v2123(arc.reflect, arc.axis, -nB)
					end
				end
			end
		elseif SpiderLegs.climbState == "ceil" then
			local ceilNormal = SpiderLegs.ceilNormal
			local v2277 = v2081 + math.max(4, v2081 * 0.5)
			local v2278 = v2116(SpiderLegs.climbTarget, ceilNormal, v2277)

			if v2278 then
				local Normal = v2278.Normal

				SpiderLegs.ceilNormal = Normal
				SpiderLegs.ceilPoint = v2278.Position

				local v2280 = v2118("ceil", Normal, false, SpiderLegs.ceilReflect, SpiderLegs.ceilAxis)
				local v2281 = v2093(v2280)
				local v2282 = v2278.Position + Normal * v2081
				local climbTarget = v2282 + v2280 * v2281
				local v2284 = false

				if v2280.Magnitude > 0.1 then
					local Unit2 = v2280.Unit
					local hit_ = W:Raycast(v2282, Unit2 * (v2081 + v2113 + 2), raycastParams)

					if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
						if hit_.Normal:Dot(Unit2) < -0.3 then
							if v2125("ceil", v2278.Position, Normal, hit_, v2282) then
								v2284 = true
							else
								local v2287 = v2280:Dot(-hit_.Normal)

								if (v2282 - hit_.Position):Dot(hit_.Normal) - v2287 * v2281 < v2081 + 0.5 then
									climbTarget = v2282 + (v2280 + hit_.Normal * v2287) * v2281
								end
							end
						end
					end

					if not (v2284 or v2116(climbTarget, Normal, v2277)) then
						if v2146(v2278, Normal, Unit2, v2282, v2281) then
							v2284 = true
						else
							local v2288 = SpiderLegs.ceilAxis and SpiderLegs.ceilAxis - Normal * SpiderLegs.ceilAxis:Dot(Normal) or Unit2
							local Unit3 = v2288.Magnitude > 0.01 and v2288.Unit or Unit2
							local Unit4 = Unit3:Cross(Normal).Unit
							local v2291 = v2280:Dot(Unit3)
							local v2292 = v2280:Dot(Unit4)
							local v2293 = Unit3 * v2291
							local v2294 = Unit4 * v2292
							local v2295 = math.abs(v2292)

							if math.abs(v2291) < v2295 then
								local v2296 = v2293

								v2293 = v2294
								v2294 = v2296
							end

							climbTarget = v2282

							local v2297, v2298, v2299 = ipairs({
								v2293,
								v2294
							})

							for _, v in v2297, v2298, v2299 do
								if v.Magnitude > 0.05 and v2116(v2282 + v * v2281, Normal, v2277) then
									climbTarget = v2282 + v * v2281

									break
								end
							end
						end
					end

					if not v2284 then
						local v2302 = climbTarget - v2282

						if v2302.Magnitude > 0.001 then
							if W:Raycast(v2282, v2302.Unit * (v2302.Magnitude + v2081 * 0.6), raycastParams) then
								climbTarget = v2282
							end
						end
					end
				end

				if not v2284 then
					local wallHeading = SpiderLegs.wallHeading or v2280
					local v2304 = wallHeading - Normal * wallHeading:Dot(Normal)

					if v2304.Magnitude < 0.01 then
						v2304 = SpiderLegs.ceilAxis or Normal:Cross(Vector3.xAxis)
					end

					local v2305 = v2304 - Normal * v2304:Dot(Normal)
					local Unit2 = v2305.Magnitude > 0.01 and v2305.Unit or Normal:Cross(Vector3.zAxis).Unit

					if v2280.Magnitude > 0.1 then
						local Unit3 = v2280.Unit
						local v2308 = math.clamp(math.atan2(Unit2:Cross(Unit3):Dot(Normal), Unit2:Dot(Unit3)), -6 * dt, 6 * dt)

						Unit2 = Unit2 * math.cos(v2308) + Normal:Cross(Unit2) * math.sin(v2308)
					end

					SpiderLegs.wallHeading = Unit2
					SpiderLegs.climbTarget = climbTarget
					SpiderLegs.climbUp = Normal
					SpiderLegs.climbForward = Unit2
				end
			else
				v2099()
			end
		elseif SpiderLegs.climbState == "lip" then
			local arc = SpiderLegs.arc
			local v2310 = v2118(arc.aKind, arc.u0, arc.flip, arc.reflect, arc.axis)
			local v2311 = v2310:Dot(arc.pathA)
			local v2312 = v2310:Dot(arc.right)

			local function v2313(p621)
				local v2314 = (arc.u0 * math.sin((1 - p621) * arc.phi) + arc.u1 * math.sin(p621 * arc.phi)) / math.max(math.sin(arc.phi), 0.05)
				local Unit2 = v2314.Magnitude > 0.01 and v2314.Unit or arc.u1
				local v2316 = -arc.u0 * math.cos((1 - p621) * arc.phi) + arc.u1 * math.cos(p621 * arc.phi)
				local v2317 = v2316 - Unit2 * v2316:Dot(Unit2)

				return Unit2, v2317.Magnitude > 0.01 and v2317.Unit or -arc.u0
			end

			local _, v2319 = v2313(math.min(1, arc.q / arc.len))
			local v2320 = v2093(v2319 * v2311 + arc.right * v2312)

			arc.q = math.max(0, arc.q + v2311 * v2320)
			arc.edge += arc.right * v2312 * v2320

			local v2321 = math.min(1, arc.q / arc.len)
			local v2322, v2323 = v2313(v2321)
			local climbTarget = arc.edge + v2322 * (arc.rho0 + (v2081 - arc.rho0) * v2321) + arc.corr * (1 - v2321) - arc.u0 * (0.5 * v2321)

			SpiderLegs.climbTarget = climbTarget
			SpiderLegs.climbUp = v2322
			SpiderLegs.climbForward = v2323

			if v2321 >= 1 then
				SpiderLegs.arc = nil
				SpiderLegs.wallHeading = v2323

				if arc.aKind == "ceil" then
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = arc.bNormal
					SpiderLegs.climbWallPoint = climbTarget - arc.u1 * v2081
					SpiderLegs.wallFlip = v2123(arc.reflect, arc.axis, arc.pathA)
				else
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = arc.bNormal
					SpiderLegs.ceilPoint = climbTarget - arc.u1 * v2081
					SpiderLegs.ceilReflect = not arc.flip
					SpiderLegs.ceilAxis = v2114(arc.u0)
				end
			elseif arc.q <= 0 and v2311 < 0 then
				SpiderLegs.arc = nil

				if arc.aKind == "ceil" then
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = arc.u0
					SpiderLegs.ceilPoint = climbTarget - arc.u0 * v2081

					local axis = arc.axis

					SpiderLegs.ceilReflect = arc.reflect
					SpiderLegs.ceilAxis = axis
				else
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = arc.u0
					SpiderLegs.climbWallPoint = climbTarget - arc.u0 * v2081
					SpiderLegs.wallFlip = arc.flip
				end
			end
		end

		if SpiderLegs.climbState and (SpiderLegs.climbState ~= "enter" and v2155 or not v2082 or not SpiderLegs.climbEnabled or (_G.UniversalPlayerRoot.Position - SpiderLegs.climbTarget).Magnitude > 30) then
			v2099()
		end

		local v2326 = SpiderLegs.climbState ~= nil
		local climbUp = v2326 and SpiderLegs.climbUp or Vector3.yAxis
		local surfaceUp = SpiderLegs.surfaceUp or Vector3.yAxis

		if surfaceUp:Dot(climbUp) < -0.5 then
			surfaceUp = CFrame_.UpVector
		end

		local v2329 = surfaceUp:Lerp(climbUp, math.min(1, dt * 10))

		SpiderLegs.surfaceUp = v2329.Magnitude > 0.01 and v2329.Unit or climbUp

		local climbForward

		if v2326 then
			climbForward = SpiderLegs.climbForward
		elseif SpiderLegs.uprightTime > 0 and SpiderLegs.exitForward then
			climbForward = SpiderLegs.exitForward
		else
			local LookVector = CFrame_.LookVector

			climbForward = Vector3.new(LookVector.X, 0, LookVector.Z)
		end

		local v2332 = climbForward - SpiderLegs.surfaceUp * climbForward:Dot(SpiderLegs.surfaceUp)
		local Unit2 = v2332.Magnitude > 0.01 and v2332.Unit or SpiderLegs.surfaceUp:Cross(Vector3.xAxis).Magnitude > 0.01 and SpiderLegs.surfaceUp:Cross(Vector3.xAxis).Unit or Vector3.zAxis
		local v2334 = Unit2:Cross(SpiderLegs.surfaceUp)
		local AssemblyLinearVelocity = _G.UniversalPlayerRoot.AssemblyLinearVelocity
		local v2336 = AssemblyLinearVelocity - SpiderLegs.surfaceUp * AssemblyLinearVelocity:Dot(SpiderLegs.surfaceUp)
		local stepTime = SpiderLegs.stepTime

		if v2336.Magnitude > 0.1 then
			stepTime = math.max(0.08, math.min(SpiderLegs.stepTime, SpiderLegs.stepDistance * 1.5 / v2336.Magnitude))
		end

		local v2338 = v2336 * stepTime * 0.8

		if SpiderLegs.stepDistance < v2338.Magnitude then
			v2338 = v2338.Unit * SpiderLegs.stepDistance
		end

		local v2339 = v2081 + (v2080 - v2081) * math.max(0, SpiderLegs.surfaceUp.Y)
		local v2340 = v2326 and math.max(8, v2081) or v2079 + 10
		local nh

		if SpiderLegs.climbEnabled and v2082 and SpiderLegs.uprightTime <= 0 and not SpiderLegs.jumpState then
			if SpiderLegs.climbState == "enter" and SpiderLegs.arc.s < SpiderLegs.arc.r * 0.35 then
				nh = SpiderLegs.arc.nh
			elseif not SpiderLegs.climbState and v2074.Magnitude > 0.1 then
				local hit_ = W:Raycast(_G.UniversalPlayerRoot.Position, Unit * (v2081 + v2089 + 12), raycastParams)

				if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit:Dot(-hit_.Normal) > 0.5 then
					nh = Vector3.new(hit_.Normal.X, 0, hit_.Normal.Z).Unit
				end
			end
		end

		local n42 = 0
		local n43 = 0
		local v2345, v2346, v2347 = ipairs(SpiderLegs.legs)

		for k, v in v2345, v2346, v2347 do
			local v2350 = CFrame_.Position + v2334 * v.side * 1.2 + Unit2 * v.front - SpiderLegs.surfaceUp * 0.5
			local v2351 = v2334 * v.side * SpiderLegs.spread + Unit2 * v.front * SpiderLegs.frontSpread + v2338
			local Position, Normal = SpiderLegsFoothold(CFrame_.Position, v2351, SpiderLegs.surfaceUp, v2339, v2340, raycastParams, v2326)
			local v2354

			if Position and v2079 * 0.97 < (Position - v2350).Magnitude then
				v2354 = Position
				Position = nil
			end

			if not Position then
				local v2355, v2356, v2357 = ipairs({
					0.6,
					0.3
				})
				local v2358 = geniter(v2355, v2356, v2357)

				while true do
					local v2359 = table.pack(v2358())

					if not v2359[1] then
						break
					end

					local v2360, v2361 = SpiderLegsFoothold(CFrame_.Position, v2351 * v2359[3], SpiderLegs.surfaceUp, v2339, v2340, raycastParams, v2326)

					if v2360 and (v2360 - v2350).Magnitude <= v2079 * 0.97 then
						Position = v2360
						Normal = v2361

						break
					end
				end
			end

			local onWall = false

			if nh and k <= 2 and v.front >= 0 then
				local v2363 = SpiderLegs.legs[1]

				if k == 1 or v.onWall or v.reachStep or v2363.onWall and not v2363.stepping then
					local hit_ = W:Raycast(CFrame_.Position + v2334 * v.side * SpiderLegs.spread + Vector3.yAxis * 2, -nh * (v2081 + v2089 + 20), raycastParams)

					if hit_ and math.abs(hit_.Normal.Y) < 0.7 and (hit_.Position - v2350).Magnitude < v2079 * 0.9 then
						Position = hit_.Position
						Normal = hit_.Normal
						onWall = true
					end
				end
			end

			if not onWall then
				v.onWall = false
			end

			v.noTarget = Position == nil

			if Position and Normal.Y > 0.6 and SpiderLegs.surfaceUp:Dot(Vector3.yAxis) > 0.9 then
				n42 += Position.Y
				n43 += 1
			end

			if v.stepping then
				if Position then
					v.to = Position
					v.toNormal = Normal
				end

				v.t += dt / (v.reachStep and math.max(SpiderLegs.stepTime, 0.3) * 1.4 or stepTime)

				local v2365 = math.min(v.t, 1)

				v.foot = v.from:Lerp(v.to, v2365 * v2365 * (3 - 2 * v2365)) + SpiderLegs.surfaceUp * math.sin(math.pi * v2365) * SpiderLegs.stepHeight * (v.reachStep and 2.5 or 1)

				if v2365 >= 1 then
					v.stepping = false
					v.planted = v.to
					v.normal = v.toNormal
					v.foot = v.to
					v.onWall = onWall
					v.reachStep = false
				end
			elseif Position then
				if v.planted then
					local v2366 = (Position - v.planted).Magnitude > SpiderLegs.stepDistance
					local v2367 = (v.planted - v2350).Magnitude > v2079 * (v2326 and 0.85 or 0.98)
					local v2368 = false
					local v2369, v2370, v2371 = ipairs(SpiderLegs.legs)
					local v2372 = geniter(v2369, v2370, v2371)

					while true do
						local v2373 = table.pack(v2372())

						if not v2373[1] then
							break
						end

						local v2374 = v2373[3]

						if v2374.group ~= v.group and v2374.stepping then
							v2368 = true

							break
						end
					end

					local reachStep = onWall and not v.onWall

					if reachStep or v2366 and not v2368 or v2367 then
						v.stepping = true
						v.reachStep = reachStep
						v.from = v.planted
						v.to = Position
						v.toNormal = Normal
						v.t = 0
					end

					v.foot = v.planted
				else
					v.stepping = true
					v.reachStep = onWall
					v.from = v.foot or Position
					v.to = Position
					v.toNormal = Normal
					v.t = 0
					v.foot = v.from
				end
			elseif v2326 and v.planted and (v.planted - v2350).Magnitude < v2079 * 0.8 then
				v.foot = v.planted
			else
				local v2376

				if v2326 then
					v2376 = CFrame_.Position + v2351 - SpiderLegs.surfaceUp * v2339
				elseif SpiderLegs.jumpState == "air" and AssemblyLinearVelocity.Y > 0 then
					v2376 = v2350 + v2334 * v.side * SpiderLegs.spread * 0.8 + Unit2 * v.front * SpiderLegs.frontSpread * 0.8 - SpiderLegs.surfaceUp * v2079 * 0.4
				elseif v2354 then
					v2376 = v2350 + (v2354 - v2350).Unit * v2079 * 0.95
				else
					v2376 = v2350 + v2334 * v.side * SpiderLegs.spread + Unit2 * v.front * SpiderLegs.frontSpread - SpiderLegs.surfaceUp * v2079 * 0.85
				end

				v.foot = v.foot and v.foot:Lerp(v2376, math.min(1, dt * 8)) or v2376
				v.planted = nil
				v.normal = nil
			end

			local normal = v.normal or SpiderLegs.surfaceUp

			if v.stepping then
				normal = normal:Lerp(v.toNormal or SpiderLegs.surfaceUp, math.min(v.t, 1))
			end

			local Unit3 = normal.Magnitude > 0.01 and normal.Unit or SpiderLegs.surfaceUp
			local v2379 = v.front ~= 0 and v.front * 0.5 or 0.3
			local v2380 = SpiderLegs.surfaceUp * 0.4 + Unit3 * 0.4 + v2334 * v.side * 0.6 + (Unit2 - Unit3 * Unit2:Dot(Unit3)) * v2379

			v.joints = SpiderLegsSolve(v2350, v.foot, v2380.Magnitude > 0.01 and v2380.Unit or SpiderLegs.surfaceUp, SpiderLegs.segLength, activeSegCount)
		end

		SpiderLegs.groundY = n43 > 0 and n42 / n43 or nil

		if SpiderLegs.jumpFill then
			local jumpCharge = SpiderLegs.jumpState == "charge" and SpiderLegs.jumpCharge or 0

			SpiderLegs.jumpFill.Size = UDim2.fromScale(jumpCharge, jumpCharge)
		end

		if SpiderLegs.jumpGui then
			SpiderLegs.jumpGui.Enabled = SpiderLegs.jumpEnabled or v2326 or SpiderLegs.uprightTime > 0
		end

		local v2382, v2383, v2384 = ipairs(SpiderLegs.parts)

		for _, v in v2382, v2383, v2384 do
			local v2387 = SpiderLegs.legs[v.leg]
			local joints = v2387 and v2387.joints

			if joints and v.part.Parent then
				local v2389 = joints[v.seg + 1]

				v.part.CFrame = CFrame.lookAt((joints[v.seg] + v2389) / 2, v2389, Unit2)
				v.part.AssemblyLinearVelocity = Vector3.zero
				v.part.AssemblyAngularVelocity = Vector3.zero
			end
		end

		local lift = SpiderLegs.lift

		if not lift or not lift.Parent or lift.Attachment0 == nil or lift.Attachment0.Parent ~= _G.UniversalPlayerRoot then
			if lift then
				if lift.Attachment0 then
					lift.Attachment0:Destroy()
				end

				lift:Destroy()
			end

			if SpiderLegs.orient then
				SpiderLegs.orient:Destroy()
			end

			local Attachment = Instance.new("Attachment")

			Attachment.Name = "SpiderLegsLiftAttachment"
			Attachment.Parent = _G.UniversalPlayerRoot
			lift = Instance.new("AlignPosition")
			lift.Name = "SpiderLegsLift"
			lift.Mode = Enum.PositionAlignmentMode.OneAttachment
			lift.Attachment0 = Attachment
			lift.ForceLimitMode = Enum.ForceLimitMode.PerAxis
			lift.ForceRelativeTo = Enum.ActuatorRelativeTo.World
			lift.Responsiveness = 40
			lift.Parent = _G.UniversalPlayerRoot
			SpiderLegs.lift = lift

			local AlignOrientation = Instance.new("AlignOrientation")

			AlignOrientation.Name = "SpiderLegsOrientation"
			AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
			AlignOrientation.Attachment0 = Attachment
			AlignOrientation.MaxTorque = math.huge
			AlignOrientation.Responsiveness = 20
			AlignOrientation.Enabled = false
			AlignOrientation.Parent = _G.UniversalPlayerRoot
			SpiderLegs.orient = AlignOrientation
		end

		lift.MaxVelocity = math.max(60, SpiderLegs.climbSpeed * 2)

		local v2393 = SpiderLegs.jumpState == "air"

		if v2326 or SpiderLegs.uprightTime > 0 or SpiderLegs.jumpState or SpiderLegs.jumpEnabled and v2082 then
			if Humanoid and SpiderLegs.jumpBlocked ~= Humanoid then
				Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
				SpiderLegs.jumpBlocked = Humanoid
			end
		elseif SpiderLegs.jumpBlocked then
			local jumpBlocked = SpiderLegs.jumpBlocked

			SpiderLegs.jumpBlocked = nil
			task.spawn(function()
				local UserInputService2 = game:GetService("UserInputService")
				local now = os.clock()

				while true do
					task.wait(0.1)

					if UserInputService2:IsKeyDown(Enum.KeyCode.Space) then
						if os.clock() - now > 3 then
							break
						end
					else
						break
					end
				end

				if jumpBlocked.Parent and SpiderLegs.jumpBlocked ~= jumpBlocked then
					jumpBlocked:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end
			end)
		end

		local n44 = 0

		if SpiderLegs.jumpState == "charge" then
			local jumpCharge = SpiderLegs.jumpCharge

			n44 = v2080 * 0.55 * (1 - (1 - jumpCharge) * (1 - jumpCharge))
		end

		if SpiderLegs.landTime > 0 then
			SpiderLegs.landTime = math.max(0, SpiderLegs.landTime - dt)
			n44 = math.max(n44, v2080 * 0.3 * math.sin(math.pi * (1 - SpiderLegs.landTime / 0.35)))
		end

		local v2399 = math.clamp(n44, 0, math.max(0, v2080 - 4))

		if v2326 or SpiderLegs.uprightTime > 0 or v2393 then
			if Humanoid and not Humanoid.PlatformStand then
				Humanoid.PlatformStand = true
				SpiderLegs.platformStandSet = true
			end

			if v2326 then
				lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
				lift.Enabled = true
				lift.Position = SpiderLegs.climbTarget
				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, SpiderLegs.climbForward, SpiderLegs.climbUp)
				SpiderLegs.orient.Responsiveness = 20
				SpiderLegs.orient.Enabled = true
			elseif v2393 then
				local jump = SpiderLegs.jump
				local Position = _G.UniversalPlayerRoot.Position
				local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity
				local Gravity = W.Gravity
				local v2404 = n43 > 0 and n42 / n43 + v2080
				local u2405 = false

				jump.time += dt
				lift.Enabled = false
				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, jump.forward, Vector3.yAxis)
				SpiderLegs.orient.Responsiveness = 20
				SpiderLegs.orient.Enabled = true

				local function v2406(p622)
					local Normal = p622.Normal
					local v2408 = Vector3.yAxis - Normal * Vector3.yAxis:Dot(Normal)
					local Unit3 = v2408.Magnitude > 0.01 and v2408.Unit or Vector3.yAxis

					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = Normal
					SpiderLegs.climbWallPoint = p622.Position
					SpiderLegs.climbTarget = p622.Position + Normal * v2081
					SpiderLegs.climbUp = Normal
					SpiderLegs.climbForward = Unit3
					SpiderLegs.wallHeading = Unit3
					SpiderLegs.wallFlip = false
					SpiderLegs.ceilReflect = false
					SpiderLegs.jumpState = nil
					SpiderLegs.jump = nil
					_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.zero
					u2405 = true
				end

				if SpiderLegs.climbEnabled and v2082 then
					if AssemblyLinearVelocity2.Y > 0 then
						local hit_ = W:Raycast(Position, Vector3.yAxis * (v2081 + AssemblyLinearVelocity2.Y * dt + 1), raycastParams)

						if hit_ and hit_.Normal.Y < -0.7 then
							local vector3 = v2114(jump.forward) or Vector3.new(0, 0, -1)

							SpiderLegs.climbState = "ceil"
							SpiderLegs.ceilNormal = hit_.Normal
							SpiderLegs.ceilPoint = hit_.Position
							SpiderLegs.ceilReflect = false
							SpiderLegs.ceilAxis = nil
							SpiderLegs.wallFlip = false
							SpiderLegs.climbTarget = hit_.Position + hit_.Normal * v2081
							SpiderLegs.climbUp = hit_.Normal
							SpiderLegs.climbForward = vector3
							SpiderLegs.wallHeading = vector3
							SpiderLegs.jumpState = nil
							SpiderLegs.jump = nil
							_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.zero
							u2405 = true
						end
					end

					if not (u2405 or jump.aim) then
						local v2412

						if jump.wallN then
							v2412 = v2091(Position, jump.wallN, v2081 + 4)

							if not v2412 then
								jump.wallN = nil
							end
						else
							local vector3 = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)

							if vector3.Magnitude > 1 then
								local Unit3 = vector3.Unit
								local hit_ = W:Raycast(Position, Unit3 * (v2081 + vector3.Magnitude * dt + 1), raycastParams)

								if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit3:Dot(-hit_.Normal) > 0.5 then
									v2412 = hit_
								end
							end
						end

						if v2412 then
							if AssemblyLinearVelocity2.Y < 15 then
								v2406(v2412)
							else
								jump.wallN = v2412.Normal

								local v2416 = AssemblyLinearVelocity2:Dot(v2412.Normal)

								if v2416 < 0 then
									AssemblyLinearVelocity2 -= v2412.Normal * v2416
									_G.UniversalPlayerRoot.AssemblyLinearVelocity = AssemblyLinearVelocity2
								end
							end
						end
					end
				end

				if u2405 or not jump.aim then
					if not u2405 and Unit.Magnitude > 0 then
						local vector3 = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)
						local v2418 = math.max(vector3.Magnitude, Humanoid and Humanoid.WalkSpeed or 16)
						local v2419 = vector3 + Unit * 30 * dt

						if v2418 < v2419.Magnitude then
							v2419 = v2419.Unit * v2418
						end

						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(v2419.X, _G.UniversalPlayerRoot.AssemblyLinearVelocity.Y, v2419.Z)
					end
				else
					local aim = jump.aim
					local v2421 = AssemblyLinearVelocity2.Y * AssemblyLinearVelocity2.Y + 2 * Gravity * (Position.Y - aim.landY)

					if v2421 < 0 then
						jump.aim = nil
					else
						local v2422 = math.max((AssemblyLinearVelocity2.Y + math.sqrt(v2421)) / Gravity, 0.05)
						local v2423 = Vector3.new(aim.land.X - Position.X, 0, aim.land.Z - Position.Z) / v2422

						if v2423.Magnitude > 120 then
							v2423 = v2423.Unit * 120
						end

						if Position.Y < aim.edgeY then
							local v2424 = (Position - aim.face):Dot(aim.n)
							local v2425 = -v2423:Dot(aim.n)
							local v2426 = math.max(0, (v2424 - 2.5) / dt)

							if v2426 < v2425 then
								v2423 += aim.n * (v2425 - v2426)
							end
						end

						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(v2423.X, AssemblyLinearVelocity2.Y, v2423.Z)
					end
				end

				if not u2405 then
					if v2404 and AssemblyLinearVelocity2.Y <= 0 and Position.Y <= v2404 + math.max(1, -AssemblyLinearVelocity2.Y * dt * 2) then
						lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
						lift.Enabled = true
						lift.Position = Vector3.new(Position.X, v2404, Position.Z)
						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X * 0.3, 0, AssemblyLinearVelocity2.Z * 0.3)
						SpiderLegs.exitForward = jump.forward
						SpiderLegs.uprightTime = 0.1
						SpiderLegs.landTime = 0.35
						SpiderLegs.jumpState = nil
						SpiderLegs.jump = nil
					elseif jump.time > 8 or not v2082 then
						SpiderLegs.exitForward = jump.forward
						SpiderLegs.uprightTime = 0.1
						SpiderLegs.jumpState = nil
						SpiderLegs.jump = nil
					end
				end
			else
				local Position = _G.UniversalPlayerRoot.Position
				local v2428 = n43 > 0 and n42 / n43 + v2080

				if v2428 and Position.Y < v2428 + 3 then
					lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
					lift.Enabled = true
					lift.Position = Vector3.new(Position.X, v2428 - v2399, Position.Z)
				else
					lift.Enabled = false

					local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity

					if AssemblyLinearVelocity2.Y > 0 then
						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)
					end
				end

				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, SpiderLegs.exitForward or Unit2, Vector3.yAxis)
				SpiderLegs.orient.Responsiveness = 8
				SpiderLegs.orient.Enabled = true

				local v2430 = false

				if SpiderLegs.holdUntilRelease then
					SpiderLegs.holdTime = (SpiderLegs.holdTime or 0) + dt
					v2430 = v2074.Magnitude > 0.1 and SpiderLegs.holdTime < 2.5

					if not v2430 then
						SpiderLegs.holdUntilRelease = false
					end
				end

				if not v2430 then
					SpiderLegs.uprightTime -= dt * (_G.UniversalPlayerRoot.CFrame.UpVector:Dot(Vector3.yAxis) > 0.95 and 1 or 0.25)
				end
			end
		else
			SpiderLegs.orient.Enabled = false

			if SpiderLegs.platformStandSet and Humanoid then
				local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity

				_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X, math.min(AssemblyLinearVelocity2.Y, 0), AssemblyLinearVelocity2.Z)
				_G.UniversalPlayerRoot.AssemblyAngularVelocity = Vector3.zero
				Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
				Humanoid.PlatformStand = false
				task.delay(1, function()
					if Humanoid.Parent then
						Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
					end
				end)
				SpiderLegs.platformStandSet = false
				SpiderLegs.exitForward = nil
			end

			if n43 > 0 and v2082 then
				lift.MaxAxesForce = Vector3.new(0, 10000000, 0)
				lift.Enabled = true

				local Position = _G.UniversalPlayerRoot.Position

				lift.Position = Vector3.new(Position.X, n42 / n43 + v2080 - v2399, Position.Z)
			else
				lift.Enabled = false
			end
		end
	end)
end

do
	SpiderLegsAlignToy = function(p623, p624, p625, p626)
		local ok, result2, result3 = pcall(function()
			return p624:GetBoundingBox()
		end)

		if not ok then
			return
		end

		local t80 = {
			result2.RightVector * result3.X,
			result2.UpVector * result3.Y,
			result2.LookVector * result3.Z
		}
		local v2437 = t80[1]

		for i = 2, 3 do
			if v2437.Magnitude < t80[i].Magnitude then
				v2437 = t80[i]
			end
		end

		local v2439 = p625.CFrame:VectorToObjectSpace(v2437.Unit)
		local v2440 = p625.CFrame:PointToObjectSpace(result2.Position)

		p626.CFrame = CFrame.lookAt(v2440, v2440 + v2439, math.abs(v2439.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis)
		SpiderLegs.toyLength = v2437.Magnitude

		if SpiderLegs.autoFit then
			SpiderLegs.segLength = v2437.Magnitude * 0.92
		end
	end
end

do
	SpiderLegsDestroy = function()
		if SpiderLegs.conn then
			SpiderLegs.conn:Disconnect()
			SpiderLegs.conn = nil
		end

		if SpiderLegs.lift then
			if SpiderLegs.lift.Attachment0 then
				SpiderLegs.lift.Attachment0:Destroy()
			end

			SpiderLegs.lift:Destroy()
			SpiderLegs.lift = nil
		end

		if SpiderLegs.orient then
			SpiderLegs.orient:Destroy()
			SpiderLegs.orient = nil
		end

		if SpiderLegs.jumpBlocked then
			if SpiderLegs.jumpBlocked.Parent then
				SpiderLegs.jumpBlocked:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			end

			SpiderLegs.jumpBlocked = nil
		end

		if SpiderLegs.platformStandSet then
			if _G.UniversalPlayerRoot and _G.UniversalPlayerRoot.Parent then
				local Humanoid = _G.UniversalPlayerRoot.Parent:FindFirstChildOfClass("Humanoid")

				if Humanoid then
					Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
					Humanoid.PlatformStand = false
					task.delay(1, function()
						if Humanoid.Parent then
							Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
						end
					end)
				end
			end

			SpiderLegs.platformStandSet = false
		end

		SpiderLegs.climbState = nil
		SpiderLegs.arc = nil
		SpiderLegs.climbTarget = nil
		SpiderLegs.wallFlip = false
		SpiderLegs.ceilReflect = false
		SpiderLegs.holdUntilRelease = false
		SpiderLegs.surfaceUp = nil
		SpiderLegs.uprightTime = 0
		SpiderLegs.exitForward = nil
		SpiderLegs.jumpState = nil
		SpiderLegs.jumpCharge = 0
		SpiderLegs.jump = nil
		SpiderLegs.groundY = nil
		SpiderLegs.landTime = 0
		SpiderLegs.jumpTouch = false
		SpiderLegs.jumpTouchInput = nil

		if SpiderLegs.jumpGui then
			SpiderLegs.jumpGui:Destroy()
			SpiderLegs.jumpGui = nil
		end

		SpiderLegs.jumpFill = nil

		if SpiderLegs.folder then
			SpiderLegs.folder:Destroy()
			SpiderLegs.folder = nil
		end

		table.clear(SpiderLegs.parts)
		table.clear(SpiderLegs.legs)
	end
end

local spiderTab=Window:DrawTab({Name="Spider Legs",Icon="bug"})
local main=spiderTab:AddSection({Name="Spider Legs",Position="left"})
local animation=spiderTab:AddSection({Name="Legs and movement",Position="right"})
ctx=Rig.new("Spider Legs",main)
ctx.onStop=function() SpiderLegsDestroy() end
ctx:bindToggle(main,function(gen)
    -- Spider movement and Blobman control both move the character.
    for _,other in ipairs(FunControllers)do
        if(other.title=="Control All"or other.title=="Centipede")and other.enabled then other:stop();other:sync(false)end
    end
    updateSharedCharacter()
    assert(characterRoot(),"Character is not ready.")
    SpiderLegsCreate()
    for i,slot in ipairs(SpiderLegs.parts)do
        ctx:statusText("building "..i.."/"..#SpiderLegs.parts)
        ctx:attach(slot,SpiderLegs.toyType,gen,SpiderLegsAlignToy)
    end
    ctx:watchSlots(SpiderLegs.parts)
end)
local function rebuild()
    if ctx.enabled then ctx:stop();ctx:sync(false);notify("Spider Legs","Settings changed. Enable Spider Legs to rebuild.")end
end
main:AddDropdown({Name="Leg count",Values={"2","4"},Default="4",Multi=false,Callback=function(value)
    local count=tonumber(value)
    if count and count~=SpiderLegs.legCount then rebuild();SpiderLegs.legCount=count end
end})
sectionSlider(main,"Segments per leg",1,6,3,function(value)
    value=math.floor(value)
    if value~=SpiderLegs.segCount then rebuild();SpiderLegs.segCount=value end
end)
main:AddLabel("Ladder toy: LadderLightBrown (fixed)")
main:AddToggle({Name="Auto fit to ladder",Default=true,Callback=function(value)
    SpiderLegs.autoFit=value
    if value and SpiderLegs.toyLength then SpiderLegs.segLength=SpiderLegs.toyLength*.92 end
end})
main:AddToggle({Name="Wall climbing",Default=true,Callback=function(v)SpiderLegs.climbEnabled=v end})
sectionSlider(main,"Climb speed",5,60,20,function(v)SpiderLegs.climbSpeed=v end)
main:AddToggle({Name="Charged jump",Default=true,Callback=function(v)
    SpiderLegs.jumpEnabled=v
    if not v and SpiderLegs.jumpState=="charge"then SpiderLegs.jumpState=nil;SpiderLegs.jumpCharge=0 end
end})
sectionSlider(main,"Jump height",5,150,60,function(v)SpiderLegs.jumpHeight=v end)
sectionSlider(main,"Jump charge time",.2,3,1,function(v)SpiderLegs.jumpChargeTime=v end,1)
main:AddParagraph({Name="Controls",Content="Normal movement keys; hold Space to charge a jump and release to jump. Touch devices get a Jump button. The default configuration uses 12 ladders. Change leg count or segment count while disabled."})
sectionSlider(animation,"Body height",5,150,18,function(v)SpiderLegs.height=v end)
sectionSlider(animation,"Segment length (auto fit off)",4,30,20.24,function(v)SpiderLegs.segLength=v end,2)
sectionSlider(animation,"Side spread",1,15,5,function(v)SpiderLegs.spread=v end,1)
sectionSlider(animation,"Front and back spread",1,15,6,function(v)SpiderLegs.frontSpread=v end,1)
sectionSlider(animation,"Step distance",2,15,7,function(v)SpiderLegs.stepDistance=v end,1)
sectionSlider(animation,"Step duration",.1,1,.3,function(v)SpiderLegs.stepTime=v end,2)
sectionSlider(animation,"Step height",0,10,4,function(v)SpiderLegs.stepHeight=v end,1)
sectionSlider(animation,"Ladder twist",-180,180,0,function(v)
    SpiderLegs.rotation=CFrame.Angles(0,0,math.rad(v))
    for _,slot in ipairs(SpiderLegs.parts)do
        local att=slot.part:FindFirstChild("Attachment")
        if att then att.CFrame=SpiderLegs.rotation end
    end
end)

end
