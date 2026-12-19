do
assert(tabs["Realistic Cat"],"Realistic Cat tab is missing")
local ctx=controller("Realistic Cat")
controls["Enable Realistic Cat"]:SetValue(true);pump(100)
assert(not ctx.enabled and not ctx.working and toyCount()==0,"Missing TV catalog should fail before creating partial geometry")
local template=Instance.new("Model",storage:FindFirstChild("MenuToys"));template.Name="TelevisionBlack"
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
assert(ctx.plot==plot and hum.PlatformStand==originalPlatform,"Static cat changed character physics or did not use a house")
local counts={}
for _,entry in ipairs(ctx.toys)do
    counts[entry.toy.Name]=(counts[entry.toy.Name]or 0)+1
    assert(entry.toy.SpawnedInPlot,"Realistic Cat spawned outside the house")
    assert(not toyRoot(entry.toy).CanCollide,"Realistic Cat can fling the player")
end
assert(counts.TelevisionBlack==90 and counts.PalletLightBrown==19 and counts.LadderLightBrown==6,"Wrong detailed cat materials")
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
assert((max-min).Y>50 and(max-min).Z>90 and(max-min).X>30,"Cat is too small to show its details")
assert(roles.ribcage==32 and roles.head==12 and roles.whisker==4 and roles.ear==4 and roles.eye==2,"Missing feline anatomy")
root.CFrame=root.CFrame*CFrame.new(12,3,12)
for i=1,20 do fireFrame(.05)end
for part,frame in pairs(frames)do assert((part.Position-frame.Position).Magnitude<.001 and part.CFrame.LookVector:Dot(frame.LookVector)>.999,"Static cat animated or followed the player")end
local removed=ctx.toys[1].toy
removed:Destroy();fireFrame(.1);pump(500)
assert(ctx.enabled and #ctx.toys==115,"Static cat could not repair a removed panel")
disable("Realistic Cat")
template.Name="TestFlatPanel";template:SetAttribute("DisplayName","Flatscreen Television")
controls["Enable Realistic Cat"]:SetValue(true);pump(1500)
assert(ctx.enabled and not ctx.working,"TV display-name detection failed")
local exact=0
for _,entry in ipairs(ctx.toys)do if entry.toy.Name=="TestFlatPanel"then exact+=1 end end
assert(exact==90,"TV resolver used a guessed identifier instead of the catalog name")
disable("Realistic Cat")
spawnFault="throw";controls["Enable Realistic Cat"]:SetValue(true);pump(100)
assert(not ctx.enabled and not ctx.working and toyCount()==0,"Rejected cat build leaked resources")
spawnFault=nil;controls["Retry Realistic Cat"]:Click();pump(1500)
assert(ctx.enabled and #ctx.toys==115,"Cat build could not retry")
disable("Realistic Cat")
template:Destroy();root.CFrame=originalRoot
print("PASS: large static Realistic Cat anatomy, exact TV catalog detection, house construction, fixed pose, repair, failed-build cleanup and retry.")
end
