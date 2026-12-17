do
local ctx
local featherCount=6
local activeFeatherCount=6
local wingRotation
local wingTurnResponse=14
local _G=SharedState
local leftWing,rightWing,wings_partsTable,wingsDistance,wingsFollowMovement,createWings,flapWings,destroyWings,flapWingsC,flapWingsC2
leftWing = nil
rightWing = nil
wings_partsTable = {}
wingsDistance = 10

local RunService2 = {Heartbeat={Connect=function(_,callback)return ctx:step(RunService.PreSimulation or RunService.Heartbeat,callback)end}}
local n28 = 0.5
local n29 = 0.07
local n30 = 25
local n31 = 25

wingsFollowMovement = false

local t66 = {
	phase = 0,
	freq = 0.5,
	amp = 10,
	center = 15,
	flapping = false,
	cFreq = 1,
	cAmp = 30,
	cCenter = 8,
	showParts = false,
	segSpacing = 8,
	toyRotation = CFrame.identity
}

do
	local function v1698(p458)
		local v1699 = p458 % 1
		local v1700

		if v1699 < n28 then
			v1700 = 0.5 * v1699 / n28
		else
			v1700 = 0.5 + 0.5 * (v1699 - n28) / (1 - n28)
		end

		return math.cos(v1700 * 2 * math.pi), math.sin(v1700 * 2 * math.pi)
	end
	local function v1701(p459, p460)
		local AssemblyLinearVelocity = p459.AssemblyLinearVelocity
		local Magnitude = Vector3.new(AssemblyLinearVelocity.X, 0, AssemblyLinearVelocity.Z).Magnitude
		local n32, n33, n34

		if not t66.flapping then
			n32 = 0.3
			n33 = 0
			n34 = 15
		elseif not wingsFollowMovement then
			n32 = t66.cFreq
			n33 = t66.cAmp
			n34 = t66.cCenter
		elseif AssemblyLinearVelocity.Y < -15 then
			n32 = 0.35
			n33 = 6
			n34 = 3
		elseif AssemblyLinearVelocity.Y > 6 then
			n32 = 2.4
			n33 = 60
			n34 = 8
		elseif Magnitude > 2 then
			local v1707 = math.clamp(Magnitude / 40, 0, 1)

			n32 = 0.9 + 1.2 * v1707
			n33 = 30 + 25 * v1707
			n34 = 10 - 6 * v1707
		else
			n32 = 0.45
			n33 = 8
			n34 = 18
		end

		local v1708 = 1 - math.exp(-3 * p460)

		t66.freq += (n32 - t66.freq) * v1708
		t66.amp += (n33 - t66.amp) * v1708
		t66.center += (n34 - t66.center) * v1708
		t66.phase = (t66.phase + t66.freq * p460) % 1
	end
	local function v1709(p461, p462, p463)
		local cFrame = p461 * CFrame.new(p463 * 2, 1.5, 0.5)

		p462.CFrame = cFrame
		p462.AssemblyLinearVelocity = Vector3.zero

		local t67 = {}

		for _, v in ipairs(wings_partsTable) do
			if v.dir == p463 then
				table.insert(t67, v)
			end
		end

		local v1714 = t66.amp / 60
		local n35 = 0
		local n36 = 0

		for i, v in ipairs(t67) do
			local part = v.part

			if part.Parent then
				local v1720, v1721 = v1698(t66.phase - (i - 1) * n29)
				local v1722 = (i - 1) / math.max(#t67 - 1, 1)
				local v1723 = t66.center + v1720 * t66.amp * (1 + 0.15 * v1722)
				local v1724 = math.max(0, -v1721) * n31 * (0.4 + 0.6 * v1722) * v1714
				local v1725 = -v1721 * n30 * (0.3 + 0.7 * v1722) * v1714
				local offset = v.offset

				if i == 1 then
					offset += wingsDistance - 2
				end

				cFrame = cFrame * CFrame.Angles(0, -p463 * math.rad(v1724 - n36), p463 * math.rad(v1723 - n35)) * CFrame.new(p463 * offset, 0, 0)
				n35 = v1723
				n36 = v1724
				part.CFrame = cFrame * CFrame.Angles(math.rad(v1725), 0, 0) * CFrame.Angles(math.pi, 0, 0)
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end

	createWings = function()
		if leftWing and rightWing then
			return
		end

		local function createPart()
			local Part_ = Instance.new("Part")

			Part_.Size = Vector3.new(1, 1, 1)
			Part_.Anchored = true
			Part_.CanQuery = false
			Part_.CanCollide = false
			Part_.CanTouch = false
			Part_.Massless = true
			Part_.Material = Enum.Material.Neon
			Part_.Color = Color3.fromRGB(0, 170, 255)
			Part_.Transparency = t66.showParts and 0.3 or 1

			local Attachment = Instance.new("Attachment", Part_)

			Attachment.Name = "Attachment"
			Attachment.CFrame = t66.toyRotation
			Part_.Parent = workspace

			return Part_
		end

		leftWing = createPart()
		leftWing.Name="FunalityWingRootLeft"
		rightWing = createPart()
		rightWing.Name="FunalityWingRootRight"

		for _, v in ipairs({
			1,
			-1
		}) do
			for i = 0, activeFeatherCount - 1 do
				table.insert(wings_partsTable, {
					part = createPart(),
					offset = i + t66.segSpacing,
					dir = v
				})
			end
		end

		flapWingsC2 = RunService2.Heartbeat:Connect(function(dt)
			if not leftWing or not rightWing then
				flapWingsC2:Disconnect()
				flapWingsC2 = nil

				return
			end

			if not _G.UniversalPlayerRoot then
				return
			end

			v1701(_G.UniversalPlayerRoot, dt)

			local rootFrame=_G.UniversalPlayerRoot.CFrame
            local desired=rootFrame.Rotation
            wingRotation=wingRotation and wingRotation:Lerp(desired,1-math.exp(-wingTurnResponse*dt))or desired
            local CFrame_=CFrame.new(rootFrame.Position)*wingRotation

			v1709(CFrame_, rightWing, 1)
			v1709(CFrame_, leftWing, -1)
			ctx:followSlots(wings_partsTable,dt)
		end)
	end
end

do
	flapWings = function()
		t66.flapping = t66.debugFlap ~= false
	end
end

do
	destroyWings = function()
		if flapWingsC then
			flapWingsC:Disconnect()
			flapWingsC = nil
		end

		if flapWingsC2 then
			flapWingsC2:Disconnect()
			flapWingsC2 = nil
		end

		t66.flapping = false

		if leftWing then
			leftWing:Destroy()
			leftWing = nil
		end

		if rightWing then
			rightWing:Destroy()
			rightWing = nil
		end

		for _, v in pairs(wings_partsTable) do
			if v.part then
				v.part:Destroy()
			end

			if v.gyro then
				v.gyro:Destroy()
			end
		end

		table.clear(wings_partsTable)
	end
end

local wingTab=Window:DrawTab({Name="Wings",Icon="feather"})
local wingMain=wingTab:AddSection({Name="Wings",Position="left"})
local wingSettings=wingTab:AddSection({Name="Animation",Position="right"})
ctx=Rig.new("Wings",wingMain)
ctx.followOwnedSlots=true
local wingToy="PalletLightBrown"
local function restartWings()
    if ctx.enabled or ctx.working or ctx.queuedBuilder then ctx:stop();ctx:sync(false);notify("Wings","Settings changed. Enable Wings or use Retry Wings to rebuild.")end
end
ctx.onStop=function() destroyWings();wingRotation=nil end
ctx:bindToggle(wingMain,function(gen)
    updateSharedCharacter()
    assert(characterRoot(),"Character is not ready.")
    ctx.needsPlot=false
    ctx.inventoryMode=wingToy=="FireworkSparkler"and"outside"or nil
    if wingToy=="FireworkSparkler"then
        local inPlot=LocalPlayer:FindFirstChild("InPlot")
        if inPlot and inPlot.Value then
        for _,other in ipairs(FunControllers)do
            if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All")then other:stop();other:sync(false)end
        end
        ctx:leavePlot(gen)
        end
    end
    activeFeatherCount=wingToy=="FireworkSparkler"and ctx:fitToyCount(wingToy,featherCount*2,2)/2 or featherCount
    createWings()
    flapWings()
    for i,slot in ipairs(wings_partsTable)do
        ctx:statusText("building "..i.."/"..#wings_partsTable)
        ctx:attach(slot,wingToy,gen)
    end
    ctx:watchSlots(wings_partsTable)
end)
wingMain:AddDropdown({Name="Toy",Values={"PalletLightBrown","FireworkSparkler"},Default="PalletLightBrown",Multi=false,Callback=function(value)
    if value~=wingToy then restartWings();wingToy=value end
end})
sectionSlider(wingMain,"Feathers per wing",1,6,6,function(value)
    value=math.floor(value)
    if value~=featherCount then restartWings();featherCount=value end
end)
local rotations={
    Default=CFrame.identity,Flat=CFrame.Angles(math.pi/2,0,0),Standing=CFrame.Angles(0,0,math.pi/2),
    Sideways=CFrame.Angles(0,math.pi/2,0),["Upside Down"]=CFrame.Angles(math.pi,0,0),
    ["Tilted Forward"]=CFrame.Angles(math.pi/4,0,0),["Tilted Back"]=CFrame.Angles(-math.pi/4,0,0),
    Diagonal=CFrame.Angles(0,0,math.pi/4),
}
wingMain:AddDropdown({Name="Toy rotation",Values={"Default","Flat","Standing","Sideways","Upside Down","Tilted Forward","Tilted Back","Diagonal"},Default="Default",Multi=false,Callback=function(value)
    t66.toyRotation=rotations[value] or CFrame.identity
    for _,slot in ipairs(wings_partsTable)do
        local att=slot.part:FindFirstChild("Attachment")
        if att then att.CFrame=t66.toyRotation end
    end
end})
wingSettings:AddToggle({Name="Flap wings",Default=true,Callback=function(value)t66.debugFlap=value;t66.flapping=value end})
sectionSlider(wingSettings,"Turn smoothing",0,100,60,function(value)wingTurnResponse=6+(100-value)*.2 end)
wingSettings:AddToggle({Name="React to movement",Default=false,Callback=function(value)wingsFollowMovement=value end})
sectionSlider(wingSettings,"Flap speed",.1,4,1,function(v)t66.cFreq=v end,1)
sectionSlider(wingSettings,"Flap height",0,90,30,function(v)t66.cAmp=v end)
sectionSlider(wingSettings,"Wing angle",-45,60,8,function(v)t66.cCenter=v end)
sectionSlider(wingSettings,"Flap snap",0,100,0,function(v)n28=.5-v/100*.2 end)
sectionSlider(wingSettings,"Flexibility",0,100,28,function(v)n29=v/100*.25 end)
sectionSlider(wingSettings,"Feather twist",0,60,25,function(v)n30=v end)
sectionSlider(wingSettings,"Wing fold",0,60,25,function(v)n31=v end)
sectionSlider(wingSettings,"Wing size",1,20,8,function(v)
    t66.segSpacing=v
    local counts={}
    for _,slot in ipairs(wings_partsTable)do
        counts[slot.dir]=(counts[slot.dir]or 0)+1
        slot.offset=v+counts[slot.dir]-1
    end
end)
sectionSlider(wingSettings,"Distance from body",0,30,10,function(v)wingsDistance=v end)
local capacityLabel=wingMain:AddLabel("Firework inventory: reading capacity")
local function showCapacity()
    local free=inventoryCapacity()
    capacityLabel:Edit(free and string.format("Free: %d points | Firework: 20 each | fits %d",free,math.floor(free/20))or"Inventory capacity is unavailable")
end
showCapacity()
for _,name in ipairs({"UsedToyPoints","ToysLimitCap"})do
    local value=LocalPlayer:FindFirstChild(name)
    if value then table.insert(lifecycle,value:GetPropertyChangedSignal("Value"):Connect(showCapacity))end
end
wingMain:AddParagraph({Name="Toys",Content="Grabbed parts are recovered and removed parts are rebuilt. FireworkSparkler is built outside houses and uses 20 inventory points per piece. The wing count is reduced to an equal number on each side when space is limited."})

end
