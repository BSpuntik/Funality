do
assert(tabs["Realistic Cat"],"Realistic Cat tab is missing")
local ctx=controller("Realistic Cat")
assert(controls["Cat movement enabled"].Value==true,"Cat movement is not enabled by default")
controls["Cat movement enabled"]:SetValue(false)
local originalRoot=root.CFrame
local originalPlatform=hum.PlatformStand
local houseFolder=plotItems:FindFirstChild(plot.Name)
local occupied={}
for i=1,6 do
    local toy=Instance.new("Model",houseFolder);toy.Name="OccupiedHouseToy"..i
    local part=Instance.new("Part",toy);part.Anchored=true;part.Name="SoundPart"
    table.insert(occupied,toy)
end
local beforeBudgetCheck=spawnCalls
controls["Enable Realistic Cat"]:SetValue(true);pump(100)
assert(not ctx.enabled and not ctx.working and #ctx.toys==0 and spawnCalls==beforeBudgetCheck,"Full-house budget did not block before spawning")
for _,toy in ipairs(occupied)do assert(toy.Parent==houseFolder,"Budget failure deleted an existing house toy");toy:Destroy()end
controls["Retry Realistic Cat"]:Click();pump(1500)
assert(ctx.enabled and not ctx.working and #ctx.toys==115,"Large detailed cat did not build all its panels")
assert(#ctx.toys*5==575 and #ctx.toys*5+15==590 and #ctx.toys<=117,"Cat exceeds the real 600-point house budget")
for _,entry in ipairs(ctx.toys)do if entry.toy.Name=="TelevisionFlatscreen"then
    local primary=entry.toy:FindFirstChild("AirflowFunPosition",true)
    assert(primary and primary.Parent.Name=="DisplayPanel","Cat selected the invisible sound marker as its physical root")
end end
assert(ctx.plot==plot and hum.PlatformStand==originalPlatform,"Static cat changed character physics or did not use a house")
local counts={}
for _,entry in ipairs(ctx.toys)do
    counts[entry.toy.Name]=(counts[entry.toy.Name]or 0)+1
    assert(entry.toy.SpawnedInPlot,"Realistic Cat spawned outside the house")
    assert(not toyRoot(entry.toy).CanCollide,"Realistic Cat can fling the player")
end
assert(counts.TelevisionFlatscreen==21 and counts.PalletLightBrown==83 and counts.LadderLightBrown==11,"Wrong detailed cat materials")
fireFrame(.05)
local physicalFrames={}
local assemblyCount=0
for _,entry in ipairs(ctx.toys)do
    for _,part in ipairs(entry.toy:GetDescendants())do
        if part:IsA("BasePart")then
            assemblyCount+=1;physicalFrames[part]=part.CFrame
            local position=part:FindFirstChildWhichIsA("AlignPosition")
            local orientation=part:FindFirstChildWhichIsA("AlignOrientation")
            local gravity=part:FindFirstChild("FunalityCatHoldVectorForce")
            assert(position and position.Enabled and position.RigidityEnabled and orientation and orientation.Enabled,"An owned Cat assembly has no active static constraints")
            assert(gravity and gravity.Enabled and math.abs(gravity.Force.Y-part.AssemblyMass*world.Gravity)<.001,"An assembly has no gravity compensation")
            assert(not part.Anchored,"Cat stabilization used local-only anchoring")
        end
    end
end
assert(assemblyCount==157,"Unwelded television stands were not included in static holding")
do
    local toy
    for _,entry in ipairs(ctx.toys)do if entry.toy.Name=="TelevisionFlatscreen"then toy=entry.toy;break end end
    local late=Instance.new("Part");late.Name="LateTelevisionPiece";late.CFrame=toy.FixtureSpawnFrame*CFrame.new(4,-2,1);late.AssemblyMass=3;late.Parent=toy
    fireFrame(.05);pump(80);fireFrame(.05)
    local latePosition=late.CFrame
    assert(late:FindFirstChildWhichIsA("AlignPosition")and late:FindFirstChild("FunalityCatHoldVectorForce"),"Late television assembly was left unheld")
    late.ReceiveAge=.3
    local staleLabel=Instance.new("StringValue",late);staleLabel.Name="PartOwner";staleLabel.Value=player.Name
    local requests=late.OwnerRequests or 0
    for i=1,5 do fireFrame(.05)end
    assert((late.OwnerRequests or 0)>requests and late.ReceiveAge==0,"Static subassembly ownership was not recovered")
    assert((late.Position-latePosition.Position).Magnitude<.001,"Late assembly moved during ownership recovery")
    physicalFrames[late]=late.CFrame
end
do
    local function requests()
        local count=0
        for part in pairs(physicalFrames)do count+=(part.OwnerRequests or 0)end
        return count
    end
    local before=requests()
    for i=1,100 do fireFrame(.05)end
    assert(requests()>before and requests()-before<=63,"Ownership renewals are missing or exceed the bounded 12-per-second schedule")
end
for part in pairs(physicalFrames)do
    part.CFrame=part.CFrame*CFrame.new(0,-6,0)
    part.AssemblyLinearVelocity=Vector3.new(0,-70,0);part.AssemblyAngularVelocity=Vector3.new(5,3,7)
end
fireFrame(.05)
for part,frame in pairs(physicalFrames)do
    assert((part.Position-frame.Position).Magnitude<.001 and part.AssemblyLinearVelocity.Magnitude<.001 and part.AssemblyAngularVelocity.Magnitude<.001,"A real toy assembly fell or rotated out of its static pose")
end
local frames,roles={},{ }
local min,max=Vector3.new(1e6,1e6,1e6),Vector3.new(-1e6,-1e6,-1e6)
for _,part in ipairs(world:GetChildren())do
    if part.Name:find("FunalityRealisticCat ",1,true)==1 then
        local role=part.Name:sub(#"FunalityRealisticCat "+1)
        frames[part]=part.CFrame;roles[role]=(roles[role]or 0)+1
        local p=part.Position
        min=Vector3.new(math.min(min.X,p.X),math.min(min.Y,p.Y),math.min(min.Z,p.Z))
        max=Vector3.new(math.max(max.X,p.X),math.max(max.Y,p.Y),math.max(max.Z,p.Z))
    end
end
assert((max-min).Y>50 and(max-min).Z>80 and(max-min).X>30,"Cat is too small to show its details")
assert(roles.ribcage==40 and roles.head==8 and roles.whisker==4 and roles.ear==4 and roles.eye==2,"Missing feline anatomy")
do
    local body={}
    for part in pairs(frames)do
        if part.Name=="FunalityRealisticCat ribcage"or part.Name=="FunalityRealisticCat body end"then
            assert(part:GetAttribute("CatMaterial")=="pallet","A TV remains in the wooden torso")
            table.insert(body,part)
        end
    end
    assert(#body==48 and roles["head cap"]==8,"Torso or head end caps are missing")
    local function covered(origin,direction)
        for _,part in ipairs(body)do
            local divisor=direction:Dot(part.CFrame.UpVector)
            if math.abs(divisor)>.0001 then
                local distance=(part.Position-origin):Dot(part.CFrame.UpVector)/divisor
                if distance>.01 and distance<100 then
                    local hit=part.CFrame:PointToObjectSpace(origin+direction*distance)
                    if math.abs(hit.X)<=5.676 and math.abs(hit.Z)<=5.676 then return true end
                end
            end
        end
        return false
    end
    for _,z in ipairs({-18,-12,-4,4,12,18})do
        local origin=Vector3.new(root.Position.X,27,root.Position.Z+z)
        for i=0,31 do
            local angle=i*math.pi/16
            assert(covered(origin,Vector3.new(math.cos(angle),math.sin(angle),0)),"Gap between pallet torso panels")
        end
    end
    for _,x in ipairs({-6,0,6})do for _,y in ipairs({22,27,32})do
        local origin=Vector3.new(root.Position.X+x,y,root.Position.Z)
        assert(covered(origin,Vector3.zAxis)and covered(origin,-Vector3.zAxis),"Open end in the pallet torso")
    end end
end
root.CFrame=root.CFrame*CFrame.new(12,3,12)
for i=1,20 do fireFrame(.05)end
for part,frame in pairs(frames)do assert((part.Position-frame.Position).Magnitude<.001 and part.CFrame.LookVector:Dot(frame.LookVector)>.999,"Static cat animated or followed the player")end
for part,frame in pairs(physicalFrames)do assert((part.Position-frame.Position).Magnitude<.001,"A physical assembly followed the moving player")end
local removed=ctx.toys[1].toy
removed:Destroy();fireFrame(.1);pump(500)
assert(ctx.enabled and #ctx.toys==115,"Static cat could not repair a removed panel")
local stand
for _,entry in ipairs(ctx.toys)do stand=entry.toy:FindFirstChild("UnweldedStand");if stand then break end end
assert(stand,"No standalone television assembly fixture")
stand:Destroy();fireFrame(.1);pump(500)
assert(ctx.enabled and #ctx.toys==115,"Missing TV subassembly did not repair its toy")
disable("Realistic Cat")
mockPalletScale=.8
controls["Enable Realistic Cat"]:SetValue(true);pump(1500)
assert(ctx.enabled and #ctx.toys==115,"Pallet-size adaptation broke the house budget")
local firstBody
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityRealisticCat ribcage"then firstBody=part;break end end
assert(firstBody and math.abs(firstBody.Position.Y-27*.8)<.001,"Torso spacing did not adapt to the actual pallet dimensions")
disable("Realistic Cat");mockPalletScale=1
controls["Cat television toy name"]:SetValue("TestFlatPanel")
controls["Enable Realistic Cat"]:SetValue(true);pump(1500)
assert(ctx.enabled and not ctx.working,"Explicit TV identifier override failed")
local exact=0
for _,entry in ipairs(ctx.toys)do if entry.toy.Name=="TestFlatPanel"then exact+=1 end end
assert(exact==21,"Explicit TV identifier override was ignored")
disable("Realistic Cat")
spawnFault="throw";controls["Enable Realistic Cat"]:SetValue(true);pump(100)
assert(not ctx.enabled and not ctx.working and toyCount()==0,"Rejected cat build leaked resources")
spawnFault=nil;controls["Retry Realistic Cat"]:Click();pump(1500)
assert(ctx.enabled and #ctx.toys==115,"Cat build could not retry")
disable("Realistic Cat")
controls["Cat television toy name"]:SetValue("");root.CFrame=originalRoot
print("PASS: large static Realistic Cat anatomy, automatic TelevisionFlatscreen spawning, physical-panel selection and bounded ownership renewal, house construction, fixed pose, repair, failed-build cleanup and retry.")
end
