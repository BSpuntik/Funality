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
controls["Hand mode"]:SetDefault("Big");pump(30)
hand=enable("Hand")
assert(hand.ready and #hand.toys==16 and hand.plot==plot,"Big hand did not build in house")
controls["Relax Hand"]:Click()
for i=1,20 do fireFrame(.05)end
referencePose();connected(3)
controls["Hand fist"]:Click()
for i=1,20 do fireFrame(.05);connected(3)end
animations(3)
disable("Hand")
assert(not PointerState.editing and grabbingScript.Enabled,"Hand leaked input ownership after Stop")
controls["Hand mode"]:SetDefault("Mini");controls["Relax Hand"]:Click()
print("PASS: single-pallet Mini/Big hand, attached compact bases, default relaxed hooked fingers, five finger bindings, connected 2/3-segment curls, slightly bent middle-finger pose, wider spacing, Wave/Like in both modes and input cleanup.")
end
