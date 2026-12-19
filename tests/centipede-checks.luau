assert(tabs.Centipede,"Centipede tab is missing")
local originalRoot=root.CFrame
assert(controls["Centipede mode"].Value=="Mini"and controls["Centipede segments"].Value==24 and controls["Centipede segment spacing"].Value==3.5 and controls["Centipede rear antennae"].Value==true,"Video reference is not the default Centipede")
local defaultCentipede=enable("Centipede")
assert(defaultCentipede.needsPlot and #defaultCentipede.toys==54,"Default Enable did not build the video-reference layout")
fireFrame(.05)
local defaultHead,defaultAntennae
defaultAntennae={}
for _,part in ipairs(world:GetChildren())do
    if part.Name=="FunalityCentipedebody"and not defaultHead then defaultHead=part end
    if part.Name=="FunalityCentipedeantenna"then table.insert(defaultAntennae,part)end
end
assert(not controls["Build video reference"],"Removed reference button is still present")
assert(#defaultAntennae==6,"Default front/rear antennae are missing")
local oldAntennaFrames={}
for i=1,2 do
    local antenna=defaultAntennae[i]
    local base=antenna.Position-antenna.CFrame.LookVector*11
    local tip=antenna.Position+antenna.CFrame.LookVector*11
    local localBase=defaultHead.CFrame:PointToObjectSpace(base)
    local localTip=defaultHead.CFrame:PointToObjectSpace(tip)
    assert(math.abs(localBase.X)>=4.5 and math.abs(localBase.X)<=5.676 and localBase.Y>=0 and localBase.Y<=.5 and localBase.Z>=-5 and localBase.Z<=-4,string.format("Upper antenna bases do not touch the pallet body: %.4f %.4f %.4f",localBase.X,localBase.Y,localBase.Z))
    assert(localTip.Y>8 and localTip.Z<-20,"Front antennae do not extend upward and ahead of the head")
    oldAntennaFrames[i]=antenna.CFrame
end
for i=3,4 do
    local antenna=defaultAntennae[i]
    local base=defaultHead.CFrame:PointToObjectSpace(antenna.Position-antenna.CFrame.LookVector*11)
    local tip=defaultHead.CFrame:PointToObjectSpace(antenna.Position+antenna.CFrame.LookVector*11)
    assert(math.abs(base.X)<2 and base.Y>=0 and base.Y<=.5 and base.Z>=-5 and base.Z<=-4,"Lower antennae are not close together and connected to the head")
    assert(tip.Y<2 and tip.Z<-20,"Lower antennae are not below the raised pair")
end
for i=1,8 do fireFrame(.05)end
for i=1,2 do assert((defaultAntennae[i].Position-oldAntennaFrames[i].Position).Magnitude>.05,"Front antennae do not move while standing")end
do
    controls["Centipede upper antenna speed"]:SetValue(0)
    controls["Centipede lower antenna speed"]:SetValue(0)
    fireFrame(.05)
    local frames={};for i=1,4 do frames[i]=defaultAntennae[i].CFrame end
    for i=1,8 do fireFrame(.05)end
    for i=1,4 do assert((defaultAntennae[i].Position-frames[i].Position).Magnitude<.001,"Zero antenna speed did not freeze its phase")end
    controls["Centipede upper antenna speed"]:SetValue(3)
    for i=1,8 do fireFrame(.05)end
    assert((defaultAntennae[1].Position-frames[1].Position).Magnitude>.05,"Upper antenna speed has no effect")
    for i=3,4 do assert((defaultAntennae[i].Position-frames[i].Position).Magnitude<.001,"Upper antenna speed changed lower antennae")end
    controls["Centipede upper antenna speed"]:SetValue(0)
    controls["Centipede upper antenna angle"]:SetValue(55)
    controls["Centipede front antenna spread"]:SetValue(3)
    controls["Centipede lower antenna angle"]:SetValue(-20)
    controls["Centipede lower antenna spread"]:SetValue(.8)
    fireFrame(.05)
    for i=1,4 do
        local part=defaultAntennae[i]
        local base=defaultHead.CFrame:PointToObjectSpace(part.Position-part.CFrame.LookVector*11)
        local look=defaultHead.CFrame:VectorToObjectSpace(part.CFrame.LookVector)
        if i<=2 then assert(math.abs(math.abs(base.X)-3)<.001 and look.Y>.7,"Upper antenna angle/spread has no effect")
        else assert(math.abs(math.abs(base.X)-.8)<.001 and look.Y<-.25,"Lower antenna angle/spread has no effect")end
    end
    controls["Centipede upper antenna angle"]:SetValue(29)
    controls["Centipede front antenna spread"]:SetValue(5)
    controls["Centipede upper antenna speed"]:SetValue(1.7)
    controls["Centipede lower antenna angle"]:SetValue(1)
    controls["Centipede lower antenna spread"]:SetValue(1.7)
    controls["Centipede lower antenna speed"]:SetValue(1.35)
end
disable("Centipede")
do
    controls["Centipede upper FireworkSparkler"]:SetValue(true)
    local effects=enable("Centipede")
    assert(#effects.toys==56,"Upper sparkle toggle did not add two sparklers")
    controls["Centipede rear FireworkSparkler"]:SetValue(true);pump(600);fireFrame(.05)
    assert(effects.enabled and not effects.working and #effects.toys==58,"Live rear sparkle toggle did not rebuild safely")
    local sparks,antennas={},{ }
    for _,part in ipairs(world:GetChildren())do
        if part.Name=="FunalityCentipedesparkler"then table.insert(sparks,part)
        elseif part.Name=="FunalityCentipedeantenna"then table.insert(antennas,part)end
    end
    assert(#sparks==4,"Wrong sparkle target count")
    for _,spark in ipairs(sparks)do
        local connected=false
        for _,i in ipairs({1,2,5,6})do
            local antenna=antennas[i]
            if(spark.Position-(antenna.Position+antenna.CFrame.LookVector*11)).Magnitude<.001 then connected=true end
        end
        assert(connected,"Sparkler is not at an upper/rear antenna tip")
    end
    local sparkToy
    for _,entry in ipairs(effects.toys)do if entry.toy.Name=="FireworkSparkler"then
        assert(not entry.toy.SpawnedInPlot,"Sparkler spawned in a house")
        sparkToy=entry.toy
    end end
    local beforeRepair=root.CFrame
    sparkToy:Destroy();fireFrame(.1);pump(250);fireFrame(.05)
    assert(effects.enabled and #effects.toys==58 and(root.Position-beforeRepair.Position).Magnitude<.001,"Sparkler repair moved or broke the Centipede")
    controls["Centipede upper FireworkSparkler"]:SetValue(false);pump(600)
    assert(effects.enabled and #effects.toys==56,"Upper effect could not be disabled independently")
    disable("Centipede")
    controls["Centipede upper FireworkSparkler"]:SetValue(true)
    capacity.Value=80;usedPoints.Value=0
    controls["Enable Centipede"]:SetValue(true);pump(500)
    assert(not effects.enabled and not effects.working and toyCount()==0 and not hum.PlatformStand,"Capacity rejection left effects or movement locked")
    capacity.Value=1000
    controls["Retry Centipede"]:Click();pump(600)
    assert(effects.enabled and #effects.toys==58,"Sparkler build could not retry after capacity rejection")
    controls["Centipede upper FireworkSparkler"]:SetValue(false)
    controls["Centipede rear FireworkSparkler"]:SetValue(false)
    pump(600)
    assert(effects.enabled and not effects.working and #effects.toys==54,"Rapid effect toggles left a stale build or outside inventory mode")
    disable("Centipede")
    controls["Centipede upper FireworkSparkler"]:SetValue(false)
    controls["Centipede rear FireworkSparkler"]:SetValue(false)
end
-- Exercise the original Big and small Mini layouts independently of defaults.
for _,setting in ipairs({{"Centipede segments",6},{"Centipede segment spacing",10},{"Centipede leg interval",1},{"Centipede height",14},{"Centipede gait sweep",0},{"Centipede antenna lift",7},{"Centipede turn response",8},{"Centipede body response",10},{"Centipede step time",.24},{"Centipede step lift",5}})do controls[setting[1]]:SetValue(setting[2])end
controls["Centipede rear antennae"]:SetValue(false)
controls["Centipede mode"]:SetValue("Big")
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
assert(#centipede.toys==34 and hum.PlatformStand and not hum.AutoRotate,"Centipede did not initialize its body and movement")
for _,entry in ipairs(centipede.toys)do assert(entry.toy.SpawnedInPlot,"Big must build in a house")end
local function connectedBody(count,spacing)
    local frames={}
    for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedebody"then table.insert(frames,part.CFrame)end end
    assert(#frames==count,"Missing connected body frames")
    for i=2,#frames do
        local a,b=frames[i-1],frames[i]
        assert(((a.Position-a.LookVector*spacing*.5)-(b.Position+b.LookVector*spacing*.5)).Magnitude<.001,"Centipede body disconnected during a turn")
        assert(a.LookVector:Dot(b.LookVector)>-.1,"Centipede joint folded over")
    end
end
local function straightLegs()
    local frames,uppers,lowers={},{},{}
    for _,part in ipairs(world:GetChildren())do
        if part.Name=="FunalityCentipedebody"then table.insert(frames,part.CFrame)
        elseif part.Name=="FunalityCentipedeupper"then table.insert(uppers,part)
        elseif part.Name=="FunalityCentipedelower"then table.insert(lowers,part)end
    end
    for _,parts in ipairs({uppers,lowers})do
        for i,part in ipairs(parts)do
            local forward=frames[math.ceil(i/2)].LookVector
            assert(math.abs(part.CFrame.LookVector:Dot(forward))<.001,"Ladder twisted out of its segment's leg plane")
            assert(math.abs(part.CFrame.UpVector:Dot(forward))<.001,"Ladder roll flipped into a world axis")
        end
    end
end
local bodyParts,legParts=0,0
local bodies={}
for _,entry in ipairs(centipede.toys)do
    local part=toyRoot(entry.toy)
    assert(not part.CanCollide and not part.CanTouch,"Centipede toys collide with the player")
    if entry.toy.Name=="PalletLightBrown"then bodyParts+=1;table.insert(bodies,part)else assert(entry.toy.Name=="LadderLightBrown");legParts+=1 end
end
assert(bodyParts==6 and legParts==28,"Wrong centipede body/ladder counts")
fireFrame(.05)
assert(math.abs(root.Position.Y-14)<.001,"Centipede body height is not supported on the floor")
local firstKnee
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedeupper"then firstKnee=part;break end end
local oldKnee=firstKnee.CFrame
controls["Centipede knee angle"]:SetValue(65);fireFrame(.05)
assert((firstKnee.Position-oldKnee.Position).Magnitude>.5,"Big knee angle has no effect")
controls["Centipede knee angle"]:SetValue(22);fireFrame(.05)
assert(hum.JumpPower==0 and hum.JumpHeight==0,"Centipede permits jumping")
hum.Jump=true;fireFrame(.05);assert(hum.Jump==false,"Jump input was not cleared")
local resting=root.CFrame
controls["Centipede speed"]:SetValue(40)
Window:SetVisible(false)
pressedKeys[Enum.KeyCode.W]=true
local planted={}
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedelower"then table.insert(planted,{part=part,frame=part.CFrame,toe=part.Position+part.CFrame.LookVector*11})end end
for i=1,10 do fireFrame(.05)end
straightLegs()
assert(root.Position.Z<resting.Z-2,"Centipede does not move with WASD")
local changed=0
for _,entry in ipairs(planted)do if(entry.part.Position-entry.frame.Position).Magnitude>.1 then changed+=1 end end
assert(changed>0,"Centipede ladder legs do not step")
local steppedFeet=0
for _,entry in ipairs(planted)do
    local toe=entry.part.Position+entry.part.CFrame.LookVector*11
    if entry.part.CFrame.LookVector:Dot(entry.frame.LookVector)<.99999 then steppedFeet+=1 end
end
assert(steppedFeet>0 and steppedFeet<#planted,"Legs do not alternate their lift while keeping a straight local stance")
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
local slow=travelAt(40)
local fast=travelAt(500)
assert(fast>slow*8,"Centipede speed setting does not reach the 40-500 range")
assert(fast>180,"High speed still loses most travel distance to smoothing")
controls["Centipede speed"]:SetValue(40)
local rivalFolder=Instance.new("Folder",world);rivalFolder.Name="OtherPlayerSpawnedInToys"
local rivalToy=Instance.new("Part",rivalFolder);rivalToy.Anchored=true;rivalToy.Size=Vector3.new(20,30,20)
local homeToy=Instance.new("Part",plotItems);homeToy.Anchored=true;homeToy.Size=Vector3.new(20,30,20)
local looseToy=Instance.new("Part",world);looseToy.Anchored=false
centipedeObstacles={rivalToy,homeToy,looseToy};centipedeBumps=true
local beforeBumps=root.Position
for i=1,15 do
    fireFrame(.05);straightLegs()
    assert(math.abs(root.Position.Y-14)<.001 and root.CFrame.UpVector.Y>.999,"Toys or small bumps changed Centipede's surface")
end
assert(root.Position.X>beforeBumps.X+20,"Ignoring toys prevented movement")
centipedeBumps=false;centipedeObstacles={}
rivalFolder:Destroy();homeToy:Destroy();looseToy:Destroy()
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
local touchedWall,reachedRoof,tailWaited=false,false,false
local wallArrival={}
for i=1,240 do
    local beforeStep=root.Position
    fireFrame(.05)
    assert((root.Position-beforeStep).Magnitude<=2.001,"Wall transition teleported the head")
    connectedBody(6,10)
    straightLegs()
    local frames={}
    for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedebody"then table.insert(frames,part.CFrame)end end
    for j,frame in ipairs(frames)do if frame.UpVector.Z>.6 and not wallArrival[j]then wallArrival[j]=i end end
    if frames[1].UpVector.Z>.7 and frames[6].UpVector.Y>.95 and math.abs(frames[6].Position.Y-14)<.5 then tailWaited=true end
    if root.CFrame.UpVector.Z>.7 then touchedWall=true end
    if root.Position.Y>40 and root.Position.Z<-30 and root.CFrame.UpVector.Y>.8 then reachedRoof=true end
    if reachedRoof and wallArrival[6]then break end
end
assert(climbing.enabled and touchedWall,"Centipede did not attach and climb the wall")
assert(reachedRoof,"Centipede did not cross the wall's top ledge")
assert(tailWaited,"Rear segments left the floor as soon as the head climbed")
for i=2,6 do assert(wallArrival[i] and wallArrival[i]>wallArrival[i-1],"Segments did not climb the wall in order: "..i.." at "..tostring(wallArrival[i]).." after "..tostring(wallArrival[i-1]))end
pressedKeys[Enum.KeyCode.W]=nil
disable("Centipede")
do
    local camera=world.CurrentCamera.CFrame
    world.CurrentCamera.CFrame=CFrame.lookAt(camera.Position,camera.Position+Vector3.new(.0001,.02,-1))
    centipedeWallSeam=true
    controls["Fix wall"]:SetValue(true)
    climbing=enable("Centipede")
    Window:SetVisible(false);pressedKeys[Enum.KeyCode.W]=true
    local crossed=false
    for i=1,200 do
        fireFrame(.05);connectedBody(6,10)
        if root.Position.Y>40 and root.Position.Z<-90 then crossed=true;break end
    end
    assert(climbing.enabled and crossed,"Fix wall failed with a near-parallel camera and missing center wall rays")
    pressedKeys[Enum.KeyCode.W]=nil
    disable("Centipede")
    world.CurrentCamera.CFrame=camera;centipedeWallSeam=false
end
controls["Fix wall"]:SetValue(false)
controls["Centipede speed"]:SetValue(500)
root.CFrame=CFrame.new(0,3,0)
climbing=enable("Centipede")
Window:SetVisible(false);pressedKeys[Enum.KeyCode.W]=true
local fastRoof=false
for i=1,50 do
    local beforeStep=root.Position
    fireFrame(.02)
    assert((root.Position-beforeStep).Magnitude<=10.001,"Fast climbing skipped its bounded travel")
    connectedBody(6,10)
    if root.Position.Y>40 and root.Position.Z<-90 then fastRoof=true;break end
end
assert(climbing.enabled and fastRoof,"500-speed movement skipped the wall/roof transition")
pressedKeys[Enum.KeyCode.W]=nil
disable("Centipede")
controls["Centipede speed"]:SetValue(40)
controls["Fix wall"]:SetValue(true)
centipedeTestSurface=false
root.CFrame=originalRoot
controls["Centipede segments"]:SetValue(4)
local smallCentipede=enable("Centipede")
assert(#smallCentipede.toys==24,"Centipede segment count did not rebuild the correct layout")
Window:SetVisible(false);pressedKeys[Enum.KeyCode.D]=true
for i=1,80 do fireFrame(.1)end
pressedKeys[Enum.KeyCode.D]=nil
local beforeRepair=root.CFrame
local removed=smallCentipede.toys[1].toy
removed:Destroy();fireFrame(.1);pump(200)
assert(smallCentipede.enabled and #smallCentipede.toys==24,"Centipede did not repair a removed body toy")
assert((root.Position-beforeRepair.Position).Magnitude<.01,"House repair moved the walking Centipede away from its body")
connectedBody(4,10)
disable("Centipede")
controls["Centipede segments"]:SetValue(6)
spawnFault="throw";controls["Enable Centipede"]:SetValue(true);pump(100)
assert(not centipede.enabled and not centipede.working and toyCount()==0 and not hum.PlatformStand,"Failed centipede build leaked toys or movement state")
spawnFault=nil;controls["Retry Centipede"]:Click();pump(350)
assert(centipede.enabled and #centipede.toys==34,"Centipede could not retry a rejected spawn")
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
assert(not mini.needsPlot and #mini.toys==22,"Small Mini should use one ladder per leg without a house")
for _,entry in ipairs(mini.toys)do assert(not entry.toy.SpawnedInPlot,"Small Mini unexpectedly built in a house")end
for _,part in ipairs(world:GetChildren())do assert(part.Name~="FunalityCentipedelower","Mini still has two-piece legs")end
connectedBody(6,10)
local firstLeg
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedeupper"then firstLeg=part;break end end
local oldLeg=firstLeg.CFrame
straightLegs()
controls["Centipede leg height"]:SetValue(4);fireFrame(.05)
assert((firstLeg.Position-oldLeg.Position).Magnitude>.5,"Leg height control has no effect")
oldLeg=firstLeg.CFrame
controls["Centipede leg angle"]:SetValue(60);fireFrame(.05)
assert(firstLeg.CFrame.LookVector:Dot(oldLeg.LookVector)<.99,"Leg angle cannot be changed while standing")
controls["Centipede body height (studs)"]:SetValue("20")
fireFrame(.05)
assert(root.Position.Y>14 and root.Position.Y<19,"Body height changed abruptly instead of smoothing")
for i=1,10 do fireFrame(.05)end
assert(math.abs(root.Position.Y-20)<.001,"Body height control has no effect")
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedebody"then assert(math.abs(part.Position.Y-20)<.001,"Body height did not update rear segments while standing")end end
assert(controls["Centipede height"].Value==20,"Numeric body-height input did not update the saved slider")
controls["Centipede body height (studs)"]:SetValue("invalid")
assert(controls["Centipede height"].Value==20,"Invalid numeric height corrupted the setting")
controls["Centipede height"]:SetValue(14)
controls["Centipede leg height"]:SetValue(-.5)
controls["Centipede leg angle"]:SetValue(0)
fireFrame(.05)
disable("Centipede")
controls["Centipede segments"]:SetValue(7)
root.CFrame=CFrame.new(0,3,0);pump(2)
mini=enable("Centipede")
assert(mini.needsPlot and #mini.toys==25,"Enlarged Mini did not switch to a house")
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
Window:SetVisible(true)
for _,setting in ipairs({{"Centipede segments",24},{"Centipede segment spacing",3.5},{"Centipede leg interval",2},{"Centipede height",8},{"Centipede speed",80},{"Centipede gait sweep",12},{"Centipede antenna lift",2},{"Centipede turn response",6},{"Centipede body response",18},{"Centipede step time",.4},{"Centipede step lift",3}})do controls[setting[1]]:SetValue(setting[2])end
controls["Centipede rear antennae"]:SetValue(true)
controls["Centipede mode"]:SetValue("Mini")
controls["Enable Centipede"]:SetValue(true);pump(500)
local reference=controller("Centipede")
assert(reference.enabled and not reference.working and reference.needsPlot and #reference.toys==54,"Video reference did not build its dense Mini layout in a house")
assert(controls["Centipede mode"].Value=="Mini"and controls["Centipede segments"].Value==24 and controls["Centipede leg interval"].Value==2,"Reference preset did not update configuration controls")
local referenceBodies,referenceLadders,referenceAnts=0,0,0
for _,entry in ipairs(reference.toys)do
    assert(entry.toy.SpawnedInPlot,"Reference toy was spawned outside the house")
    if entry.toy.Name=="PalletLightBrown"then referenceBodies+=1 else referenceLadders+=1 end
end
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCentipedeantenna"then referenceAnts+=1 end end
assert(referenceBodies==24 and referenceLadders==30 and referenceAnts==6,"Wrong reference body/leg/antenna count")
connectedBody(24,3.5)
centipedeTestSurface=true
Window:SetVisible(false);pressedKeys[Enum.KeyCode.W]=true
local referenceClimbed,referenceWave=false,false
for i=1,130 do
    fireFrame(.05);connectedBody(24,3.5)
    local frames,uppers={},{ }
    for _,part in ipairs(world:GetChildren())do
        if part.Name=="FunalityCentipedebody"then table.insert(frames,part.CFrame)
        elseif part.Name=="FunalityCentipedeupper"then table.insert(uppers,part)end
    end
    local positive,negative=false,false
    for j,part in ipairs(uppers)do
        local index=1+math.floor((j-1)/2)*2
        local sweep=part.CFrame.LookVector:Dot(frames[index].LookVector)
        assert(math.abs(sweep)<.22,"Reference leg swing exceeded its small controlled sweep")
        if sweep>.03 then positive=true elseif sweep<-.03 then negative=true end
    end
    referenceWave=referenceWave or(positive and negative)
    if root.Position.Y>35 and root.Position.Z<-100 then referenceClimbed=true;break end
end
assert(reference.enabled and referenceClimbed,"Dense reference body could not traverse the wall and roof")
assert(referenceWave,"Reference legs did not produce a phase-shifted forward/back walking wave")
pressedKeys[Enum.KeyCode.W]=nil
centipedeTestSurface=false
local referenceConfig=Config:snapshot()
disable("Centipede")
Config:apply(referenceConfig,true);pump(500)
assert(reference.enabled and #reference.toys==54,"Video reference settings did not survive config reload")
disable("Centipede")
controls["Centipede segments"]:SetValue(6)
controls["Centipede segment spacing"]:SetValue(10)
controls["Centipede leg interval"]:SetValue(1)
controls["Centipede rear antennae"]:SetValue(false)
controls["Centipede gait sweep"]:SetValue(0)
controls["Centipede antenna lift"]:SetValue(7)
controls["Centipede height"]:SetValue(14)
controls["Centipede mode"]:SetValue("Big")
root.CFrame=originalRoot
print("PASS: Centipede Mini/Big, automatic house selection, connected body, 40-500 speed, live body/hip/leg/knee controls, sequential smooth wall climb with tail on floor, roof traversal, repair, retry and movement restoration.")
