assert(tabs.Centipede,"Centipede tab is missing")
local originalRoot=root.CFrame
local originalPlatform=hum.PlatformStand
local originalAutoRotate=hum.AutoRotate
local originalJumpPower=hum.JumpPower
hum.JumpHeight=7.2
local originalJumpHeight=hum.JumpHeight
root.CFrame=CFrame.new(0,3,0);hum.Jump=false
centipedeTestSurface=true
Window:SetVisible(true)
local originalBoundary=world.FallenPartsDestroyHeight
world.FallenPartsDestroyHeight=0/0
centipedeCollisionMiss=true
local centipede=enable("Centipede")
assert(centipede.enabled,"Query-only floor or NaN destruction boundary prevented startup")
centipedeCollisionMiss=false
world.FallenPartsDestroyHeight=originalBoundary
assert(#centipede.toys==32 and hum.PlatformStand and not hum.AutoRotate,"Centipede did not initialize its body and movement")
for _,entry in ipairs(centipede.toys)do assert(entry.toy.SpawnedInPlot,"Big must build in a house")end
local function connectedBody(count,spacing)
    local frames={}
    for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedebody"then table.insert(frames,part.CFrame)end end
    assert(#frames==count,"Missing connected body frames")
    for i=2,#frames do
        local a,b=frames[i-1],frames[i]
        assert(((a.Position-a.LookVector*spacing*.5)-(b.Position+b.LookVector*spacing*.5)).Magnitude<.001,"Centipede body disconnected during a turn")
        assert(a.LookVector:Dot(b.LookVector)>=math.cos(math.rad(35))-.001,"Centipede joint folded over")
    end
end
local bodyParts,legParts=0,0
local bodies={}
for _,entry in ipairs(centipede.toys)do
    local part=toyRoot(entry.toy)
    assert(not part.CanCollide and not part.CanTouch,"Centipede toys collide with the player")
    if entry.toy.Name=="PalletLightBrown"then bodyParts+=1;table.insert(bodies,part)else assert(entry.toy.Name=="LadderLightBrown");legParts+=1 end
end
assert(bodyParts==6 and legParts==26,"Wrong centipede body/ladder counts")
fireFrame(.05)
assert(math.abs(root.Position.Y-14)<.001,"Centipede body height is not supported on the floor")
assert(hum.JumpPower==0 and hum.JumpHeight==0,"Centipede permits jumping")
hum.Jump=true;fireFrame(.05);assert(hum.Jump==false,"Jump input was not cleared")
local resting=root.CFrame
Window:SetVisible(false)
pressedKeys[Enum.KeyCode.W]=true
local planted={}
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedelower"then table.insert(planted,{part=part,frame=part.CFrame,toe=part.Position+part.CFrame.LookVector*11})end end
for i=1,10 do fireFrame(.05)end
assert(root.Position.Z<resting.Z-2,"Centipede does not move with WASD")
local changed=0
for _,entry in ipairs(planted)do if(entry.part.Position-entry.frame.Position).Magnitude>.1 then changed+=1 end end
assert(changed>0,"Centipede ladder legs do not step")
local steppedFeet=0
for _,entry in ipairs(planted)do
    local toe=entry.part.Position+entry.part.CFrame.LookVector*11
    if(toe-entry.toe).Magnitude>.2 then steppedFeet+=1 end
end
assert(steppedFeet>0 and steppedFeet<#planted,"All centipede feet move together instead of alternating planted and stepping legs")
local oldLook=root.CFrame.LookVector
pressedKeys[Enum.KeyCode.W]=nil;pressedKeys[Enum.KeyCode.D]=true
fireFrame(1/60)
assert(root.CFrame.LookVector:Dot(oldLook)>.9,"Centipede turning snaps instead of smoothing")
for i=1,15 do fireFrame(.05)end
connectedBody(6,10)
assert(bodies[1].CFrame.LookVector:Dot(bodies[#bodies].CFrame.LookVector)<.99,"Body segments do not bend through a turn")
local function travelAt(value)
    controls["Centipede speed"]:SetValue(value)
    local before=root.Position
    for i=1,8 do fireFrame(.05);connectedBody(6,10)end
    return(root.Position-before).Magnitude
end
local slow=travelAt(4)
local fast=travelAt(40)
assert(fast>slow*4,"Centipede speed setting does not affect walking speed")
controls["Centipede speed"]:SetValue(18)
pressedKeys[Enum.KeyCode.D]=nil
local safeFrame=root.CFrame
centipedeVoid=true;pressedKeys[Enum.KeyCode.W]=true
for i=1,10 do fireFrame(.05)end
assert((root.Position-safeFrame.Position).Magnitude<.01,"Centipede falls or jumps across missing support")
centipedeVoid=false
pressedKeys[Enum.KeyCode.W]=nil
disable("Centipede")
assert(hum.PlatformStand==originalPlatform and hum.AutoRotate==originalAutoRotate and hum.JumpPower==originalJumpPower and hum.JumpHeight==originalJumpHeight,"Centipede did not restore humanoid movement")
root.CFrame=CFrame.new(0,3,0)
local climbing=enable("Centipede")
Window:SetVisible(false);pressedKeys[Enum.KeyCode.W]=true
local touchedWall,reachedRoof=false,false
for i=1,240 do
    fireFrame(.05)
    if root.CFrame.UpVector.Z>.7 then touchedWall=true end
    if root.Position.Y>40 and root.Position.Z<-30 and root.CFrame.UpVector.Y>.8 then reachedRoof=true;break end
end
assert(climbing.enabled and touchedWall,"Centipede did not attach and climb the wall")
assert(reachedRoof,"Centipede did not cross the wall's top ledge")
pressedKeys[Enum.KeyCode.W]=nil
disable("Centipede")
centipedeTestSurface=false
root.CFrame=originalRoot
controls["Centipede segments"]:SetValue(4)
local smallCentipede=enable("Centipede")
assert(#smallCentipede.toys==22,"Centipede segment count did not rebuild the correct layout")
Window:SetVisible(false);pressedKeys[Enum.KeyCode.D]=true
for i=1,80 do fireFrame(.1)end
pressedKeys[Enum.KeyCode.D]=nil
local beforeRepair=root.CFrame
local removed=smallCentipede.toys[1].toy
removed:Destroy();fireFrame(.1);pump(200)
assert(smallCentipede.enabled and #smallCentipede.toys==22,"Centipede did not repair a removed body toy")
assert((root.Position-beforeRepair.Position).Magnitude<.01,"House repair moved the walking Centipede away from its body")
connectedBody(4,10)
disable("Centipede")
controls["Centipede segments"]:SetValue(6)
spawnFault="throw";controls["Enable Centipede"]:SetValue(true);pump(100)
assert(not centipede.enabled and not centipede.working and toyCount()==0 and not hum.PlatformStand,"Failed centipede build leaked toys or movement state")
spawnFault=nil;controls["Retry Centipede"]:Click();pump(350)
assert(centipede.enabled and #centipede.toys==32,"Centipede could not retry a rejected spawn")
disable("Centipede")
root.CFrame=originalRoot
local beforeNoGroundPlatform=hum.PlatformStand
centipedeTestSurface=true;centipedeVoid=true
controls["Enable Centipede"]:SetValue(true);pump(100)
assert(not centipede.enabled and not centipede.working and hum.PlatformStand==beforeNoGroundPlatform and toyCount()==0,"Missing ground left normal physics disabled or spawned toys")
centipedeVoid=false;centipedeTestSurface=false
root.CFrame=originalRoot
Window:SetVisible(true)
controls["Centipede mode"]:SetValue("Mini")
root.CFrame=CFrame.new(0,3,0);pump(2)
local mini=enable("Centipede")
assert(not mini.needsPlot and #mini.toys==20,"Small Mini should use one ladder per leg without a house")
for _,entry in ipairs(mini.toys)do assert(not entry.toy.SpawnedInPlot,"Small Mini unexpectedly built in a house")end
for _,part in ipairs(world:GetChildren())do assert(part.Name~="FunalityCentipedelower","Mini still has two-piece legs")end
connectedBody(6,10)
disable("Centipede")
controls["Centipede segments"]:SetValue(7)
root.CFrame=CFrame.new(0,3,0);pump(2)
mini=enable("Centipede")
assert(mini.needsPlot and #mini.toys==23,"Enlarged Mini did not switch to a house")
for _,entry in ipairs(mini.toys)do assert(entry.toy.SpawnedInPlot,"Enlarged Mini toy spawned outside its house")end
connectedBody(7,10)
disable("Centipede")
controls["Centipede segments"]:SetValue(6)
controls["Centipede segment spacing"]:SetValue(12)
mini=enable("Centipede")
assert(mini.needsPlot,"Wider Mini did not switch to a house")
connectedBody(6,12)
disable("Centipede")
controls["Centipede segment spacing"]:SetValue(10)
controls["Centipede mode"]:SetValue("Big")
root.CFrame=originalRoot
print("PASS: Centipede Mini/Big, automatic house selection, connected articulated body, speed control, alternating legs, wall/roof climbing, stationary house repair, retry and movement restoration.")
