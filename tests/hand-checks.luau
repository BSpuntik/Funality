do
assert(tabs.Hand,"Hand tab missing")
local hand=enable("Hand")
assert(hand.ready and #hand.toys==11,"Mini hand did not create one pallet and ten ladders")
Window:SetVisible(false)
local function connected(count)
    for _,name in ipairs({"Thumb","Index","Middle","Ring","Little"})do
        for j=2,count do
            local a=world:FindFirstChild("FunalityHand "..name.." "..(j-1))
            local b=world:FindFirstChild("FunalityHand "..name.." "..j)
            assert(((a.Position+a.CFrame.LookVector*11)-(b.Position-b.CFrame.LookVector*11)).Magnitude<.001,"Finger joint disconnected")
        end
    end
end
local function referencePose()
    local palm=world:FindFirstChild("FunalityHand Palm")
    local palletCount=0
    for _,entry in ipairs(hand.toys)do if entry.toy.Name=="PalletLightBrown"then palletCount+=1 end end
    assert(palletCount==1,"Hand palm is a wall of pallets instead of exactly one")
    local thumb=world:FindFirstChild("FunalityHand Thumb 1")
    local thumbRoot=thumb.Position-thumb.CFrame.LookVector*11
    assert(palm.CFrame:PointToObjectSpace(thumbRoot).X>5,"Reference thumb is mirrored onto the wrong side")
    local middle=world:FindFirstChild("FunalityHand Middle 1")
    local little=world:FindFirstChild("FunalityHand Little 1")
    local middleEnd=palm.CFrame:PointToObjectSpace(middle.Position+middle.CFrame.LookVector*11)
    local littleEnd=palm.CFrame:PointToObjectSpace(little.Position+little.CFrame.LookVector*11)
    assert(middleEnd.Z>littleEnd.Z+6,"Resting fingers still make a uniform-height grille: middle="..tostring(-middleEnd.Z).." little="..tostring(-littleEnd.Z).." curls="..tostring(controls["Middle curl"].Value)..","..tostring(controls["Little curl"].Value))
    for i,name in ipairs({"Thumb","Index","Middle","Ring","Little"})do
        local first=world:FindFirstChild("FunalityHand "..name.." 1")
        local base=first.Position-first.CFrame.LookVector*11
        local p=palm.CFrame:PointToObjectSpace(base)
        assert(math.abs(p.X)<=5.675 and math.abs(p.Z)<=5.675 and math.abs(p.Y)<.001,"Finger base does not attach inside the single pallet")
        if i>1 then
            assert(math.abs(first.CFrame.UpVector:Dot(palm.CFrame.UpVector))<.4,"Proximal ladder face is flat to the viewer instead of edge-on")
            local second=world:FindFirstChild("FunalityHand "..name.." 2")
            assert(first.CFrame.LookVector:Dot(second.CFrame.LookVector)<.6,"Default finger is straight rather than hooked like the reference")
            assert(math.abs(second.CFrame.LookVector:Dot(palm.CFrame.LookVector))<.55,"Default fingertip is vertical instead of curling across the palm")
        end
    end
end
fireFrame(.05);referencePose();connected(2)
controls["Middle finger"]:Click()
for i=1,20 do fireFrame(.05);connected(2)end
assert(controls["Middle curl"].Value==15 and controls["Index curl"].Value==100,"Middle-finger pose is wrong")
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
assert(controls["Index curl"].Value==0,"Finger key did not open a curled finger")
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
assert(controls["Index curl"].Value==100,"Finger key did not close the finger")
assert(not controls["Control Hand"]and not controls["Hand palm rotation"]and not controls["Done controlling Hand"],"Removed hand editor/rotation controls remain")
local index=world:FindFirstChild("FunalityHand Index 1")
local middle=world:FindFirstChild("FunalityHand Middle 1")
local indexBase=index.Position-index.CFrame.LookVector*11
local middleBase=middle.Position-middle.CFrame.LookVector*11
assert((indexBase-middleBase).Magnitude>3.2,"Finger roots were not spread farther apart")
local middle2=world:FindFirstChild("FunalityHand Middle 2")
local slight=middle.CFrame.LookVector:Dot(middle2.CFrame.LookVector)
assert(slight>.9 and slight<.995,"Middle-finger gesture must retain a slight bend")
local function animations(count)
    controls["Wave Hand"]:Click()
    for i=1,20 do fireFrame(.05);connected(count)end
    local palm=world:FindFirstChild("FunalityHand Palm")
    local firstWave=palm.CFrame.RightVector
    local oldGrab=grabbingScript.Enabled
    local moved=false
    for i=1,30 do fireFrame(.05);connected(count);moved=moved or firstWave:Dot(palm.CFrame.RightVector)<.97 end
    assert(moved,"Wave Hand does not wave the wrist")
    assert(controls["Index curl"].Value<20 and controls["Little curl"].Value<20,"Wave fingers are not almost straight")
    assert(not PointerState.editing and grabbingScript.Enabled==oldGrab,"Wave Hand grabbed the cursor or disabled grabbing")
    controls["Wave Hand"]:Click()
    assert(controls["Index curl"].Value==50,"Clicking Wave again did not restore relaxed fingers")
    controls["Like Hand"]:Click()
    for i=1,40 do fireFrame(.05);connected(count)end
    assert(controls["Thumb curl"].Value==0 and controls["Index curl"].Value==100 and controls["Middle curl"].Value==100,"Like Hand did not open only the thumb")
    local thumb=world:FindFirstChild("FunalityHand Thumb 1")
    assert(thumb.CFrame.LookVector:Dot(root.CFrame.UpVector)>.995,"Like Hand thumb does not point upward")
    controls["Stop hand animation"]:Click()
    for i=1,30 do fireFrame(.05)end
    referencePose();connected(count)
end
animations(2)
local function carryChecks(count)
    local original={frame=root.CFrame,hip=hum.HipHeight,speed=hum.WalkSpeed,power=hum.JumpPower,
        platform=hum.PlatformStand,rotate=hum.AutoRotate,anchored=root.Anchored,health=hum.Health,
        floor=hum.FloorMaterial,getState=hum.GetState,velocity=root.AssemblyLinearVelocity}
    local state=Enum.HumanoidStateType.Running
    hum.GetState=function()return state end;hum.FloorMaterial=Enum.Material.Concrete
    local palm=world:FindFirstChild("FunalityHand Palm")
    local before=palm.CFrame
    local leg=char:FindFirstChild("Left Leg")
    local footOffset=root.Size.Y*.5+(leg and leg.Size.Y or 2)
    controls.Control:SetValue(true)
    assert(SharedState.HandCarry==hand and controls.Control.Value,"Control did not acquire the existing hand")
    assert((palm.Position-before.Position).Magnitude<.001,"Pickup teleported the hand before its transition")
    for i=1,8 do fireFrame(.025);connected(count)end
    assert((root.Position-original.frame.Position).Magnitude<.001,"Pickup lifted the avatar before reaching underneath it")
    for i=1,32 do fireFrame(.025);connected(count)end
    assert(math.abs(hum.HipHeight-original.hip-8)<.03,"Control did not lift the native character")
    assert(math.abs(root.Position.Y-original.frame.Position.Y-8)<.03,"Pickup did not place the avatar above the ground")
    assert(palm.CFrame.UpVector:Dot(Vector3.yAxis)>.999,"Carry palm is not horizontal")
    assert(math.abs(root.Position.Y-footOffset-(palm.Position.Y+.5+.08))<.04,"Player's feet are not on the palm")
    assert(hum.WalkSpeed==original.speed and hum.JumpPower==original.power and hum.PlatformStand==original.platform and hum.AutoRotate==original.rotate and root.Anchored==original.anchored,"Control replaced native movement, jump settings or anchoring")
    local countBefore=#hand.toys
    for i=1,30 do
        root.CFrame=CFrame.new(root.Position+Vector3.new(.6,0,-.8))*CFrame.Angles(0,i*.05,0)
        fireFrame(.025);connected(count)
        local delta=palm.Position-root.Position
        assert(Vector3.new(delta.X,0,delta.Z).Magnitude<.001,"Walking hand trails behind the player horizontally")
    end
    assert(#hand.toys==countBefore and not PointerState.editing and grabbingScript.Enabled,"Control spawned extra toys or stole game input")
    for _,entry in ipairs(hand.toys)do for _,part in ipairs(entry.toy:GetDescendants())do if part:IsA("BasePart")then assert(not part.CanCollide,"Carried toy can collide with the avatar")end end end
    local curlBefore=world:FindFirstChild("FunalityHand Middle 1").CFrame.LookVector
    local groundedPalmY=palm.Position.Y
    local takeoff=root.CFrame
    state=Enum.HumanoidStateType.Jumping;hum.FloorMaterial=Enum.Material.Air
    root.AssemblyLinearVelocity=Vector3.new(12,48,-4)
    local jumpVelocity=root.AssemblyLinearVelocity
    for i=1,8 do root.CFrame=takeoff*CFrame.new(0,i*.65,0);fireFrame(.025);connected(count)end
    assert(palm.Position.Y>groundedPalmY+.7,"Jump does not produce an upward palm stroke")
    assert(root.Position.Y-footOffset-palm.Position.Y>1,"Player never separates from the throwing palm")
    assert(curlBefore:Dot(world:FindFirstChild("FunalityHand Middle 1").CFrame.LookVector)<.995,"Throwing hand did not open its fingers")
    assert((root.AssemblyLinearVelocity-jumpVelocity).Magnitude<.001,"Control rewrites native jump velocity every frame")
    for i=1,16 do root.CFrame=takeoff*CFrame.new(0,5.2*(1-i/16),0);state=Enum.HumanoidStateType.Freefall;fireFrame(.025);connected(count)end
    state=Enum.HumanoidStateType.Running;hum.FloorMaterial=Enum.Material.Concrete
    for i=1,30 do fireFrame(.025);connected(count)end
    assert(math.abs(root.Position.Y-footOffset-palm.Position.Y-.58)<.04,"Hand did not catch the avatar after landing")
    controls["Control height"]:SetValue(12)
    for i=1,50 do fireFrame(.025)end
    assert(math.abs(hum.HipHeight-original.hip-12)<.02,"Control height cannot be edited while riding")
    local lifted=root.Position
    controls.Control:SetValue(false)
    assert(hum.HipHeight==original.hip and not SharedState.HandCarry and not controls.Control.Value,"Control Off leaked the character height lease")
    assert(math.abs(root.Position.Y-lifted.Y+12)<.02,"Control Off left the character suspended")
    for i=1,25 do fireFrame(.025)end
    referencePose();connected(count)
    controls.Control:SetValue(true);for i=1,40 do fireFrame(.025)end
    local inAir=root.Position
    state=Enum.HumanoidStateType.Freefall;hum.FloorMaterial=Enum.Material.Air
    controls.Control:SetValue(false)
    assert((root.Position-inAir).Magnitude<.001 and hum.HipHeight==original.hip,"Control Off teleported a falling character downward")
    state=Enum.HumanoidStateType.Running;hum.FloorMaterial=Enum.Material.Concrete
    controls.Control:SetValue(true);for i=1,30 do fireFrame(.025)end
    hum.HipHeight=3;local externallyMoved=root.Position
    fireFrame(.025)
    assert(not controls.Control.Value and hum.HipHeight==3 and(root.Position-externallyMoved).Magnitude<.001,"Control overwrote another controller's height or moved its character")
    hum.HipHeight=original.hip
    controls.Control:SetValue(true);for i=1,30 do fireFrame(.025)end
    hum.Health=0;fireFrame(.025)
    assert(not controls.Control.Value and not SharedState.HandCarry and hum.HipHeight==original.hip,"Death left Hand Control active")
    hum.Health=original.health
    controls["Control height"]:SetValue(8)
    hum.FloorMaterial=original.floor;hum.GetState=original.getState
    root.CFrame=original.frame;root.AssemblyLinearVelocity=original.velocity
    for i=1,30 do fireFrame(.025)end
    referencePose()
end
carryChecks(2)
controls["Hand mode"]:SetDefault("Big");pump(30)
hand=enable("Hand")
assert(hand.ready and #hand.toys==16 and hand.plot==plot,"Big hand did not build in house")
controls["Relax Hand"]:Click()
for i=1,20 do fireFrame(.05)end
referencePose();connected(3)
controls["Hand fist"]:Click()
for i=1,20 do fireFrame(.05);connected(3)end
animations(3)
carryChecks(3)
-- Starting another movement controller must release the carry lease before
-- its builder can change root position, seating or Humanoid settings.
controls.Control:SetValue(true);for i=1,30 do fireFrame(.025)end
local beforeHandoff=hum.HipHeight
local handoff=Rig.new("Centipede",{AddLabel=function()return{Edit=function()end}end})
local handoffHeight
handoff:start(function()handoffHeight=hum.HipHeight end);pump(10)
assert(handoffHeight and handoffHeight<beforeHandoff-7 and not controls.Control.Value and hand.enabled,"Movement handoff did not release Control before the next build")
handoff:stop();table.remove(FunControllers,table.find(FunControllers,handoff))
local stopHeight=hum.HipHeight
controls.Control:SetValue(true);for i=1,30 do fireFrame(.025)end
disable("Hand")
assert(not PointerState.editing and grabbingScript.Enabled and not SharedState.HandCarry and not controls.Control.Value,"Hand leaked input or carry ownership after Stop")
assert(hum.HipHeight==stopHeight,"Hand Stop did not restore the original HipHeight")
controls.Control:SetValue(true)
assert(not controls.Control.Value and not SharedState.HandCarry,"Control accepted a missing hand")
controls["Hand mode"]:SetDefault("Mini");controls["Relax Hand"]:Click()
hand=enable("Hand")
local respawnHeight=hum.HipHeight
controls.Control:SetValue(true);for i=1,40 do fireFrame(.025)end
player.CharacterRemoving:Fire();pump(20)
assert(not SharedState.BarrierDisabled,"Character removal kept a stale House Barrier verification")
assert(not hand.enabled and #hand.toys==0 and not SharedState.HandCarry and not controls.Control.Value and hum.HipHeight==respawnHeight,"Character removal leaked Hand Control or its toys/height")
player.CharacterAdded:Fire(char);pump(10)
print("PASS: single-pallet Mini/Big Hand, connected fingers, reference/Middle/Wave/Like poses, Control pickup/walking/throw/catch, native movement and velocity preservation, live height, repeated Off/On, air/death/height-lease/handoff/Stop restoration and input cleanup.")
end
