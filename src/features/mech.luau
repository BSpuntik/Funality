do
local MechPartsOrdem,MechPiece,MechPartsFull,MakeMechTestLimb,MechPartsTest,MechBox,MechPartsR6,MechTestMode,MechBigMode,MechParts,MakeMechLimb,MechWallPiece,MechHead,MakeMechR6,MechR6Idle,MechLayout,MechBuildLayout,MechScale,MechRootOffset,MechOffsets,MechLayouts,MechJoints
MechPartsOrdem = {
	"Torso",
	"Head",
	"Right Arm",
	"Left Arm",
	"Right Leg",
	"Left Leg"
}
MechPiece = function(p464, p465)
	local t68 = {
		ToyName = "PalletLightBrown",
		Attach0C = CFrame.new(0, 0, 0),
		Attach1C = p464,
		PartName = "SoundPart"
	}

	if p465 then
		for k, v in pairs(p465) do
			t68[k] = v
		end
	end

	return t68
end

do
	MakeMechLimb = function(p466, p467)
		local cFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))

		return {
			MechPiece(CFrame.new(11.35, 0, 0), {
				Main = true,
				AttachName = p466,
				AttachCFrame = cFrame,
				LimbOffset = p467
			}),
			MechPiece(CFrame.new(11.35, 0, 0)),
			MechPiece(CFrame.new(0, 10.5, 0)),
			MechPiece(CFrame.new(-11.35, 0, 0)),
			MechPiece(CFrame.new(-11.35, 0, 0)),
			MechPiece(CFrame.new(0, -5, -5) * cFrame),
			MechPiece(CFrame.new(0, 0, 11.35)),
			MechPiece(CFrame.new(0, 0, 11.35)),
			MechPiece(CFrame.new(0, -10.5, 0)),
			MechPiece(CFrame.new(0, 0, -11.35)),
			MechPiece(CFrame.new(0, 0, -11.35)),
			MechPiece(nil)
		}
	end
end

MechPartsFull = {
	Torso = {
		MechPiece(CFrame.new(0, 0, 11.35), {
			Main = true,
			AttachName = "NeckAttachment",
			AttachCFrame = CFrame.new(0, 36, 0) * CFrame.Angles(0, math.rad(90), math.rad(-90)),
			LimbOffset = Vector3.new(0, 36, 0),
			Scale = 17,
			SubAttachs = { {
				Name = "Beringela",
				CF = CFrame.new(2, 5, 0) * CFrame.Angles(math.rad(-90), 0, math.rad(90))
			} }
		}),
		MechPiece(CFrame.new(0, 0, -22.7), {
			Attach2C = {
				Name = "Right Leg",
				CF = CFrame.new(11.35, -10.5, 0)
			}
		}),
		MechPiece(CFrame.new(-11.35, 0, 0), {
			Attach2C = {
				Name = "Left Leg",
				CF = CFrame.new(11.35, -10.5, 0)
			}
		}),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, -11.35), {
			Attach2C = {
				Name = "Right Arm",
				CF = CFrame.new(0, -10.5, 11.35)
			}
		}),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, -10.5, 0), {
			Attach2C = {
				Name = "Left Arm",
				CF = CFrame.new(0, -10.5, -11.35)
			}
		}),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 5, 5) * CFrame.Angles(0, math.rad(90), math.rad(-90))),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 33.5, 0)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, -5, -29) * CFrame.Angles(0, math.rad(270), math.rad(-90))),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 35, 0)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(nil)
	},
	["Right Arm"] = MakeMechLimb("RightShoulderAttachment", Vector3.new(22, 59, 0)),
	["Left Arm"] = MakeMechLimb("LeftShoulderAttachment", Vector3.new(-22, 59, 0)),
	["Left Leg"] = MakeMechLimb("LeftFootAttachment", Vector3.new(-11, 27, 0)),
	["Right Leg"] = MakeMechLimb("RightFootAttachment", Vector3.new(11, 27, 0))
}
MakeMechTestLimb = function(p468)
	return {
		MechPiece(CFrame.new(11.35, 0, 0), {
			Main = true,
			AttachName = p468,
			AttachCFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))
		}),
		MechPiece(nil)
	}
end
MechPartsTest = {
	Torso = {
		MechPiece(CFrame.new(0, 0, 11.35), {
			Main = true,
			AttachName = "NeckAttachment",
			AttachCFrame = CFrame.Angles(0, math.rad(90), math.rad(-90)),
			LimbOffset = Vector3.new(-5.675, 25, 0),
			Scale = 11.35,
			Attach2C = {
				Name = "Left Leg",
				CF = CFrame.new(11.35, 0, 0)
			}
		}),
		MechPiece(CFrame.new(-11.35, 0, 0), {
			Attach2C = {
				Name = "Right Leg",
				CF = CFrame.new(11.35, 0, 0)
			}
		}),
		MechPiece(CFrame.new(0, 0, -11.35), {
			Attach2C = {
				Name = "Right Arm",
				CF = CFrame.new(0, 0, 11.35)
			}
		}),
		MechPiece(nil, {
			Attach2C = {
				Name = "Left Arm",
				CF = CFrame.new(0, 0, -11.35)
			}
		})
	},
	["Right Arm"] = MakeMechTestLimb("RightShoulderAttachment"),
	["Left Arm"] = MakeMechTestLimb("LeftShoulderAttachment"),
	["Left Leg"] = MakeMechTestLimb("LeftFootAttachment"),
	["Right Leg"] = MakeMechTestLimb("RightFootAttachment")
}

do
	MechWallPiece = function(p469)
		return {
			ToyName = "PalletLightBrown",
			Attach0C = CFrame.new(0, 0, 0),
			PartName = "SoundPart",
			CF = p469
		}
	end
end

MechBox = function(p470, p471, p472)
	local cFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))
	local v1742 = cFrame * cFrame
	local v1743 = p471 * 11.35 / 2
	local t69 = {}

	for i = 1, p472 do
		local v1746 = p470.Y + (p472 / 2 - i + 0.5) * 11.35

		for i2 = 1, p471 do
			local v1748 = p470.X + (i2 - p471 / 2 - 0.5) * 11.35

			table.insert(t69, MechWallPiece(CFrame.new(v1748, v1746, p470.Z - 5.25) * cFrame))
			table.insert(t69, MechWallPiece(CFrame.new(v1748, v1746, p470.Z + 5.25) * cFrame))
		end

		table.insert(t69, MechWallPiece(CFrame.new(p470.X - v1743 + 0.6, v1746, p470.Z) * v1742))
		table.insert(t69, MechWallPiece(CFrame.new(p470.X + v1743 - 0.6, v1746, p470.Z) * v1742))
	end

	return t69
end

do
	MechHead = function(p473, p474)
		local v1749 = MechBox(p473, p474, p474)
		local v1750 = p473.Y + p474 * 11.35 / 2 + 0.6

		for i = 1, p474 do
			table.insert(v1749, MechWallPiece(CFrame.new(p473.X + (i - p474 / 2 - 0.5) * 11.35, v1750, p473.Z)))
		end

		return v1749
	end
end

do
	MakeMechR6 = function()
		local t70 = {
			Torso = MechBox(Vector3.new(0, 0, 0), 2, 2),
			Head = MechHead(Vector3.new(0, 17.025, 0), 1),
			["Right Arm"] = MechBox(Vector3.new(17.025, 0, 0), 1, 2),
			["Left Arm"] = MechBox(Vector3.new(-17.025, 0, 0), 1, 2),
			["Right Leg"] = MechBox(Vector3.new(5.675, -22.7, 0), 1, 2),
			["Left Leg"] = MechBox(Vector3.new(-5.675, -22.7, 0), 1, 2)
		}
		local v1753 = t70.Torso[1]

		v1753.Scale = 11.35
		v1753.RootOffset = Vector3.new(0, 31.049999999999997, 0)

		return t70
	end
end

MechPartsR6 = MakeMechR6()
MechPartsFull.Head = MechHead(Vector3.new(0, 77, 5.25), 2)
MechPartsTest.Head = { MechWallPiece(CFrame.new(0, 47.7, 0) * CFrame.Angles(0, math.rad(90), math.rad(-90))) }
MechTestMode = false
MechBigMode = false
MechParts = MechPartsR6
MechR6Idle = {
	Torso = CFrame.new(0, 0, 0),
	Head = CFrame.new(0, 1.5, 0),
	["Right Arm"] = CFrame.new(1.5, 0, 0),
	["Left Arm"] = CFrame.new(-1.5, 0, 0),
	["Right Leg"] = CFrame.new(0.5, -2, 0),
	["Left Leg"] = CFrame.new(-0.5, -2, 0)
}
do
	MechLayout = function(p486)
		local t71 = {}
		local cFrame = CFrame.new()

		for i in ipairs(p486) do
			if i > 1 then
				local v1765 = p486[i - 1]

				cFrame = cFrame * v1765.Attach0C:Inverse() * (v1765.Attach1C or CFrame.new())
			end

			t71[i] = cFrame
		end

		return t71
	end
end

MechBuildLayout = function()
	local v1766 = MechParts.Torso[1]

	if v1766.CF then
		MechScale = v1766.Scale
		MechRootOffset = v1766.RootOffset
		MechOffsets = {}

		for k, v in pairs(MechParts) do
			local v1769 = MechR6Idle[k]
			local v1770 = CFrame.new(v1769.Position * MechScale) * v1769.Rotation

			MechOffsets[k] = {}

			for i, v2 in ipairs(v) do
				MechOffsets[k][i] = v1770:Inverse() * v2.CF
			end
		end

		return
	end

	MechLayouts = {}
	MechJoints = {}

	for k, v in pairs(MechParts) do
		MechLayouts[k] = MechLayout(v)
	end

	for i, v in ipairs(MechParts.Torso) do
		local Attach2C = v.Attach2C

		if Attach2C then
			MechJoints[Attach2C.Name] = MechLayouts.Torso[i] * v.Attach0C:Inverse() * Attach2C.CF
		end
	end

	local v1778 = MechParts.Torso[1]
	local t72 = {
		Torso = CFrame.new(v1778.LimbOffset) * v1778.AttachCFrame.Rotation
	}

	for k, v in pairs(MechJoints) do
		t72[k] = CFrame.new((t72.Torso * v).Position) * MechParts[k][1].AttachCFrame.Rotation
	end

	local t73 = {}

	for k, v in pairs(MechParts) do
		t73[k] = {}

		for i, v2 in ipairs(v) do
			t73[k][i] = v2.CF or t72[k] * MechLayouts[k][i] * v2.Attach0C:Inverse()
		end
	end

	local vector3 = Vector3.zero

	for _, v in ipairs(t73.Torso) do
		vector3 += v.Position
	end

	MechScale = v1778.Scale or 17
	MechRootOffset = vector3 / #t73.Torso
	MechOffsets = {}

	for k, v in pairs(t73) do
		local v1792 = MechR6Idle[k]
		local v1793 = CFrame.new(MechRootOffset) * CFrame.new(v1792.Position * MechScale) * v1792.Rotation

		MechOffsets[k] = {}

		for i, v2 in ipairs(v) do
			MechOffsets[k][i] = v1793:Inverse() * v2
		end
	end
end
local mechTab=Window:DrawTab({Name="Mech Suit",Icon="bot"})
local main=mechTab:AddSection({Name="Mech Suit",Position="left"})
local options=mechTab:AddSection({Name="Model",Position="right"})
local ctx=Rig.new("Mech Suit",main)
local chosen="Small (13 pallets)"
local models={["Small (13 pallets)"]=MechPartsTest,["R6"]=MechPartsR6,["Big (92 pallets)"]=MechPartsFull}
local function countParts(spec)
    local count=0
    for _,pieces in pairs(spec)do count+=#pieces end
    return count
end
local counts=options:AddLabel("Required pallets: "..countParts(models[chosen]))
local MechBackOffset=20
local MechTargets={}
local function bodyFrames(character,root)
    local hum=character:FindFirstChildOfClass("Humanoid")
    local origin=root.CFrame*CFrame.new(0,(MechScale-1)*(hum and hum.HipHeight or 0),MechBackOffset)*CFrame.new(MechRootOffset)
    local frames={}
    local r15={Torso="UpperTorso",["Right Arm"]="RightUpperArm",["Left Arm"]="LeftUpperArm",["Right Leg"]="RightUpperLeg",["Left Leg"]="LeftUpperLeg"}
    for _,limb in ipairs(MechPartsOrdem)do
        local part=character:FindFirstChild(limb) or (r15[limb] and character:FindFirstChild(r15[limb]))
        if part then
            local relative=root.CFrame:ToObjectSpace(part.CFrame)
            frames[limb]=origin*CFrame.new(relative.Position*MechScale)*relative.Rotation
        elseif frames.Torso then
            local idle=MechR6Idle[limb]
            frames[limb]=frames.Torso*CFrame.new(idle.Position*MechScale)*idle.Rotation
        end
    end
    return frames
end
ctx.onStop=function()table.clear(MechTargets)end
ctx:bindToggle(main,function(gen)
    assert(characterRoot(),"Character is not ready.")
    ctx.needsPlot=chosen~="Small (13 pallets)"
    if ctx.needsPlot then
        for _,other in ipairs(FunControllers)do
            if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All"or other.title=="Centipede")then other:stop();other:sync(false)end
        end
        ctx:ensurePlot(gen)
    end
    MechParts=models[chosen]
    MechBuildLayout()
    local total=countParts(MechParts)
    local elapsed=0
    local character=LocalPlayer.Character
    ctx:connect(function(dt)
        local root=characterRoot()
        if not root or LocalPlayer.Character~=character then error("Character changed.",0)end
        local frames=bodyFrames(character,root)
        elapsed+=dt
        for _,target in ipairs(MechTargets)do
            local part=target.part
            if not part.Parent or not target.toy.Parent then error("A mech pallet was removed.",0)end
            local frame=frames[target.limb]
            if not frame then error("The character limb is unavailable: "..target.limb,0)end
            local goal=frame*target.offset
            if goal.Y<Workspace.FallenPartsDestroyHeight+25 then error("Mech reached the map destruction boundary.",0)end
            local previous=target.last
            local centerOffset=part.CFrame:PointToObjectSpace(part.AssemblyCenterOfMass)
            part.CFrame=goal
            if previous and dt>0 then
                part.AssemblyLinearVelocity=(goal*centerOffset-previous*centerOffset)/dt
                local axis,angle=(goal.Rotation*previous.Rotation:Inverse()):ToAxisAngle()
                part.AssemblyAngularVelocity=axis*(angle/dt)
            else
                part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
            end
            target.last=goal
            if elapsed>=1 and not isOwner(part)then askOwner(part)end
        end
        if elapsed>=1 then elapsed=0 end
    end)
    local built=0
    for _,limb in ipairs(MechPartsOrdem)do
        for i,spec in ipairs(MechParts[limb] or {})do
            ctx:check(gen)
            ctx:statusText("building "..(built+1).."/"..total)
            local toy,part=ctx:takeToy(spec.ToyName,gen)
            ctx:noCollision(toy)
            ctx:property(part,"Massless",true)
            ctx:property(part,"CanQuery",false)
            table.insert(MechTargets,{toy=toy,part=part,limb=limb,offset=MechOffsets[limb][i]})
            built+=1
        end
    end
end)
options:AddDropdown({Name="Model",Values={"Small (13 pallets)","R6","Big (92 pallets)"},Default=chosen,Multi=false,Callback=function(value)
    if not models[value]then return end
    if chosen~=value and ctx.enabled then ctx:stop();ctx:sync(false);notify("Mech Suit","Enable Mech Suit to build the selected model.")end
    chosen=value
    counts:Edit("Required pallets: "..countParts(models[value]))
end})
sectionSlider(options,"Distance behind character",0,80,20,function(value)MechBackOffset=value end)
main:AddParagraph({Name="Building",Content="R6 and Big automatically claim an empty house and enter it before spawning pallets. An already owned house is reused. The original pallet layouts follow your character animation. Missing toys are spawned through the game service."})
do
local section=mechTab:AddSection({Name="Animations",Position="right"})
local animationIds={
["Struggle"]="rbxassetid://7047322890",
["Faint"]="rbxassetid://181526230",
["Floor Faint"]="rbxassetid://181525546",
["Levitate"]="rbxassetid://313762630",
["Spinner"]="rbxassetid://188632011",
["Spin Dance"]="rbxassetid://429730430",
["Spin Dance 2"]="rbxassetid://186934910",
["Float Sit"]="rbxassetid://179224234",
["Scared"]="rbxassetid://180612465",
["Floating Head"]="rbxassetid://121572214",
["Crouch"]="rbxassetid://182724289",
["Moving Dance"]="rbxassetid://429703734",
["Bow Down"]="rbxassetid://204292303",
["Sword Slam"]="rbxassetid://204295235",
["Insane"]="rbxassetid://33796059",
["Mega Insane"]="rbxassetid://184574340",
["Sword Slice"]="rbxassetid://35978879",
["Loop Head"]="rbxassetid://35154961",
["Floor Crawl"]="rbxassetid://282574440",
["Dino Walk"]="rbxassetid://204328711",
["Weird Back"]="rbxassetid://215384594",
["Moon Dance"]="rbxassetid://45834924",
["Full Punch"]="rbxassetid://204062532",
["Full Swing"]="rbxassetid://218504594",
["Arm Turbine"]="rbxassetid://259438880",
["Barrel Roll"]="rbxassetid://136801964",
["Arm Detach"]="rbxassetid://33169583",
["Insane Arms"]="rbxassetid://27432691"
}
local names={}
for name in pairs(animationIds)do table.insert(names,name)end
table.sort(names)
local animationCtx=Rig.new("Animation",section)
local selected="Struggle"
local speed=1
local track
local function play(gen)
    animationCtx:check(gen)
    local character=LocalPlayer.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    assert(humanoid and humanoid.Health>0,"Character is not ready.")
    local animator=humanoid:FindFirstChildOfClass("Animator")
    assert(animator,"The character Animator is unavailable.")
    local animation=animationCtx:resource(Instance.new("Animation"))
    animation.AnimationId=animationIds[selected]
    track=animationCtx:resource(animator:LoadAnimation(animation))
    track.Priority=Enum.AnimationPriority.Action
    track.Looped=true;track:Play(.15);track:AdjustSpeed(speed)
end
animationCtx.onStop=function()
    if track then track:Stop(.15);track=nil end
end
animationCtx:bindToggle(section,play)
section:AddDropdown({Name="Animation to play",Values=names,Default=selected,Multi=false,Callback=function(value)
    if not animationIds[value]then return end
    selected=value
    if animationCtx.enabled then
        animationCtx:stop();animationCtx:start(play);animationCtx:sync(true)
    end
end})
sectionSlider(section,"Animation speed",0,100,1,function(value)
    speed=value
    if track then track:AdjustSpeed(value)end
end,1)
section:AddParagraph({Name="Character animation",Content="Plays on your character. Mech Suit copies the resulting limb poses automatically. Switching animations stops the previous track. Stop, respawn and Unload remove only this feature's animation."})
end
do
local section=mechTab:AddSection({Name="House Barrier",Position="left"})
local barrierCtx=Rig.new("House Barrier",section)
local home,originalCharacter
local result=section:AddLabel("Barrier: not checked")
barrierCtx.onStop=function()
    local root=characterRoot()
    if home and root and LocalPlayer.Character==originalCharacter then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
    end
    home=nil;originalCharacter=nil
end
barrierCtx:bindToggle(section,function(gen)
    if SharedState.BarrierDisabled then result:Edit("Barrier: disabled (verified for this character)");return end
    local root=characterRoot()
    assert(root,"Character is not ready.")
    originalCharacter=LocalPlayer.Character;home=root.CFrame
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"then other:stop();other:sync(false)end
    end
    barrierCtx:leavePlot(gen)
    local outside=root.CFrame
    barrierCtx.inventoryMode="outside"
    local waypoints=Workspace:FindFirstChild("Waypoints")
    local blue=waypoints and waypoints:FindFirstChild("BlueHouse")
    assert(blue and blue:IsA("BasePart"),"Waypoints.BlueHouse is unavailable.")
    result:Edit("Barrier: preparing hamburger")
    local food=barrierCtx:takeToy("FoodHamburger",gen,true,nil,true)
    local hold=food:WaitForChild("HoldPart",2)
    local remote=hold and hold:WaitForChild("HoldItemRemoteFunction",2)
    local rigid=hold and hold:WaitForChild("RigidConstraint",2)
    assert(remote and rigid,"Hamburger hold service is unavailable.")
    barrierCtx:check(gen)
    root.CFrame=blue.CFrame;root.AssemblyLinearVelocity=Vector3.zero
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    local deadline=os.clock()+3
    while inPlot and not inPlot.Value and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    barrierCtx:check(gen)
    assert(inPlot and inPlot.Value,"The server did not register entry into BlueHouse.")
    local failed
    task.spawn(function()
        if not barrierCtx:active(gen)then return end
        local ok,err=pcall(function()remote:InvokeServer(food,originalCharacter)end)
        if not ok then failed=tostring(err)end
    end)
    deadline=os.clock()+2
    while rigid.Parent and not rigid.Attachment1 and not failed and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    barrierCtx:check(gen)
    assert(not failed,failed)
    assert(rigid.Parent and rigid.Attachment1,"The server did not attach the hamburger.")
    deleteToy(food)
    task.wait(.5);barrierCtx:check(gen)
    root.CFrame=outside;root.AssemblyLinearVelocity=Vector3.zero
    deadline=os.clock()+3
    while inPlot.Value and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    assert(not inPlot.Value,"Could not leave the house for the barrier check.")
    result:Edit("Barrier: verifying with Boombox")
    local probe=barrierCtx:takeToy("Boombox",gen,true,blue.CFrame,true)
    task.wait(2);barrierCtx:check(gen)
    assert(probe.Parent,"The barrier check failed: the house removed the test toy.")
    SharedState.BarrierDisabled=true
    deleteToy(probe)
    result:Edit("Barrier: disabled (test toy survived)")
    if home and LocalPlayer.Character==originalCharacter then root.CFrame=home end
    home=nil;originalCharacter=nil
end)
section:AddParagraph({Name="Operation",Content="Uses the attached script's FoodHamburger hold/delete sequence, then checks that a Boombox survives crossing into BlueHouse. Run before building a mech. Turning off or unloading cleans up the temporary toys and restores position; it cannot re-enable a barrier already disabled on the server."})
end

end
