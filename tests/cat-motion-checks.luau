do
local ctx=controller("Realistic Cat")
local saved={hip=hum.HipHeight,speed=hum.WalkSpeed,power=hum.JumpPower,usePower=hum.UseJumpPower,floor=hum.FloorMaterial,getState=hum.GetState,changeState=hum.ChangeState,getEnabled=hum.GetStateEnabled,setEnabled=hum.SetStateEnabled}
local state=Enum.HumanoidStateType.Running
local jumpEnabled=true
hum.GetState=function()return state end
hum.ChangeState=function(_,value)state=value end
hum.GetStateEnabled=function()return jumpEnabled end
hum.SetStateEnabled=function(_,_,value)jumpEnabled=value end
hum.FloorMaterial=Enum.Material.Concrete;hum.JumpPower=50;hum.UseJumpPower=true
controls["Cat movement enabled"]:SetValue(true)
local nativeHeight=root.Size.Y*.5+2
local cat=enable("Realistic Cat")
fireFrame(.05)
local debug=world:FindFirstChild("FunalityCatMotionState")
assert(debug and hum.HipHeight>30 and not hum.PlatformStand and not root.Anchored,"Cat controller did not use normal player movement at head height")
assert(#cat.toys==115,"Animation changes exceeded the house toy budget")
local function headAtPlayer()
    local sum,count=Vector3.zero,0
    for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityRealisticCat head"or part.Name=="FunalityRealisticCat head cap"then sum+=part.Position;count+=1 end end
    assert(count==16 and(sum/count-root.Position).Magnitude<.001,"Player is outside the center of the Cat head")
end
local function parts(role)
    local result={}
    for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityRealisticCat "..role then table.insert(result,part)end end
    return result
end
local bones,tails,ears=parts("leg bone"),parts("tail"),parts("ear")
assert(#bones==4 and #tails==3 and #parts("cheek")==2,"Missing ladder leg supports, long tail or round cheeks")
local function connectedAppendages()
    for i=2,3 do
        local a=tails[i-1].Position+tails[i-1].CFrame.LookVector*11
        local b=tails[i].Position-tails[i].CFrame.LookVector*11
        assert((a-b).Magnitude<.001,"Animated ladder tail disconnected between segments")
    end
    local paws=parts("paw")
    for _,bone in ipairs(bones)do
        local foot=bone.Position-bone.CFrame.LookVector*11
        local connected=false
        for _,paw in ipairs(paws)do if(foot-paw.Position).Magnitude<.001 then connected=true end end
        assert(connected,"Ladder leg detached from its paw")
    end
    local skins=parts("foreleg")
    for _,skin in ipairs(parts("hindleg"))do table.insert(skins,skin)end
    assert(#skins==12,"Cat legs lost their television volume")
    for _,skin in ipairs(skins)do
        local found=false
        for _,bone in ipairs(bones)do
            local delta=skin.Position-bone.Position
            local along=delta:Dot(bone.CFrame.LookVector)
            local radial=(delta-bone.CFrame.LookVector*along).Magnitude
            if math.abs(radial-2.4)<.001 and math.abs(math.abs(along)-3)<.001 then
                assert(math.abs(skin.CFrame.RightVector:Dot(bone.CFrame.LookVector))>.999,"Leg screen is not aligned lengthwise with its ladder")
                found=true;break
            end
        end
        assert(found,"Leg monitor separated from the ladder during a pose")
    end
    for _,entry in ipairs(cat.toys)do
        local ap=entry.toy:FindFirstChild("AirflowFunPosition",true)
        local a=ap.Attachment0.Parent.CFrame*ap.Attachment0.CFrame
        local b=ap.Attachment1.Parent.CFrame*ap.Attachment1.CFrame
        assert((a.Position-b.Position).Magnitude<.001,"A physical toy did not follow its animated target")
    end
end
local leftMax,rightMin=-1e6,1e6
for _,ear in ipairs(ears)do
    local extent=math.abs(ear.CFrame.RightVector.X)*5.675+math.abs(ear.CFrame.UpVector.X)*.5+math.abs(ear.CFrame.LookVector.X)*5.675
    if ear.Position.X<root.Position.X then leftMax=math.max(leftMax,ear.Position.X+extent)else rightMin=math.min(rightMin,ear.Position.X-extent)end
end
assert(rightMin-leftMax>2,"Cat ears touch or overlap")
headAtPlayer()
local faceRoles={"whisker","muzzle","eye","ear","brow"}
local faceRest,faceMoves={},{}
for _,role in ipairs(faceRoles)do faceRest[role]=parts(role)[1].CFrame;faceMoves[role]=0 end
for i=1,220 do
    fireFrame(.025)
    for _,role in ipairs(faceRoles)do
        local frame=parts(role)[1].CFrame
        local difference=(frame.Position-faceRest[role].Position).Magnitude+(frame.RightVector-faceRest[role].RightVector).Magnitude
        faceMoves[role]=math.max(faceMoves[role],difference)
    end
end
for _,role in ipairs(faceRoles)do assert(faceMoves[role]>.025,"Cat facial animation is missing for "..role)end
assert(faceMoves.brow>2,"Cat blink did not close the brow over its eye")
controls["Cat facial animation"]:SetValue(0);fireFrame(.05)
local still={};for _,role in ipairs(faceRoles)do still[role]=parts(role)[1].CFrame end
for i=1,20 do fireFrame(.05)end
for _,role in ipairs(faceRoles)do assert((parts(role)[1].Position-still[role].Position).Magnitude<.001,"Disabled facial motion still moves "..role)end
controls["Cat facial animation"]:SetValue(1)
Window:SetVisible(false)
hum.MoveDirection=Vector3.new(0,0,-1);root.AssemblyLinearVelocity=Vector3.new(0,0,-12)
local raised,planted,rolled=false,false,false
local previousPaw=parts("paw")[1].CFrame
for i=1,24 do
    root.CFrame=root.CFrame*CFrame.new(0,0,-.6)
    fireFrame(.05);headAtPlayer()
    local pawFrame=parts("paw")[1].CFrame
    assert((pawFrame.Position-previousPaw.Position).Magnitude<2.1,"Walking paw snapped between gait phases")
    rolled=rolled or(pawFrame.UpVector-previousPaw.UpVector).Magnitude>.005
    previousPaw=pawFrame
    local up,down=false,false
    for _,paw in ipairs(parts("paw"))do if paw.Position.Y>3.5 then up=true elseif math.abs(paw.Position.Y-3)<.1 then down=true end end
    raised=raised or up;planted=planted or(up and down)
end
assert(debug:GetAttribute("State")=="Walking"and raised and planted and rolled,"Calm four-beat walking does not alternate lifting feet")
connectedAppendages()
hum.MoveDirection=Vector3.zero;root.AssemblyLinearVelocity=Vector3.zero
for i=1,20 do fireFrame(.05)end
local oldTail=tails[3].Position
for i=1,8 do fireFrame(.05)end
assert((tails[3].Position-oldTail).Magnitude>1,"Raised tail does not sway")
local standingTip=tails[3].Position+tails[3].CFrame.LookVector*11
assert(standingTip.Y>50,"Standing ladder tail is not raised or is too short")
local function nativeStep()
    fireFrame(.05)
    root.CFrame=CFrame.new(root.Position.X,nativeHeight+hum.HipHeight,root.Position.Z)*root.CFrame.Rotation
end
assert(carActions.FunalityCatSit.callback("FunalityCatSit",Enum.UserInputState.Begin)==Enum.ContextActionResult.Sink)
for i=1,28 do nativeStep()end
fireFrame(.05);headAtPlayer()
assert(debug:GetAttribute("State")=="Sitting"and hum.WalkSpeed<.1,"C did not sit the Cat on its haunches: "..tostring(debug:GetAttribute("State")).." speed="..tostring(hum.WalkSpeed).." sit="..tostring(controls["Cat sit"].Value))
local sittingTip=tails[3].Position+tails[3].CFrame.LookVector*11
assert(sittingTip.Y<5 and sittingTip.Y<standingTip.Y-25,"Sitting did not tuck and wrap the tail")
connectedAppendages()
-- Repeated pose reversals must not flip the ladder width axis or tear apart the chain.
for attempt=1,6 do
    controls["Cat sit"]:SetValue(attempt%2==0)
    for frame=1,8 do
        local previous={}
        for i,tail in ipairs(tails)do previous[i]=tail.CFrame end
        nativeStep()
        for i,tail in ipairs(tails)do
            assert(tail.CFrame.RightVector:Dot(previous[i].RightVector)>.85,"Tail rolled abruptly during a pose change")
            assert(tail.CFrame.LookVector:Dot(previous[i].LookVector)>.8,"Tail bend snapped during a pose change")
            assert(math.abs(tail.CFrame.RightVector:Dot(tail.CFrame.LookVector))<.001,"Tail produced a degenerate frame")
        end
        connectedAppendages()
    end
end
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.C,UserInputType=Enum.UserInputType.Keyboard},false)
for i=1,28 do nativeStep()end
assert(carActions.FunalityCatJump.callback("FunalityCatJump",Enum.UserInputState.Begin)==Enum.ContextActionResult.Sink)
for i=1,3 do nativeStep()end
assert(debug:GetAttribute("State")=="Preparing"and not hum.Jump and not jumpEnabled,"Jump skipped its crouched preparation")
for i=1,4 do nativeStep()end
assert(debug:GetAttribute("State")=="Airborne"and state==Enum.HumanoidStateType.Jumping,"Prepared jump did not trigger a real Humanoid jump")
assert(Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude>=19.9,"Cat jump did not produce its forward pounce")
hum.FloorMaterial=Enum.Material.Air;root.AssemblyLinearVelocity=Vector3.new(0,35,0)
root.CFrame=CFrame.new(root.Position.X,50,root.Position.Z)*root.CFrame.Rotation
for i=1,3 do fireFrame(.05);headAtPlayer()end
connectedAppendages()
local beforeLanding=parts("paw")[1].Position.Y
root.AssemblyLinearVelocity=Vector3.new(0,-20,0);fireFrame(.05)
assert(math.abs(parts("paw")[1].Position.Y-beforeLanding)<1.5,"Descending Cat snapped its paws instead of blending the reach")
for i=1,8 do fireFrame(.05);connectedAppendages()end
assert(parts("paw")[1].Position.Y<beforeLanding-1,"Descending Cat did not gradually extend its front paws for landing")
hum.FloorMaterial=Enum.Material.Concrete;state=Enum.HumanoidStateType.Running;root.AssemblyLinearVelocity=Vector3.zero
for i=1,24 do nativeStep()end
fireFrame(.05);headAtPlayer()
assert(debug:GetAttribute("State")=="Idle"and hum.WalkSpeed>11,"Landing did not restore calm standing movement")
-- Server ownership loss is recoverable and must not trigger house trips or replacement spawns.
local originalOwns=cat.ownsPhysics
local lost,requests={},{}
for i=1,40 do local part=toyRoot(cat.toys[i].toy);lost[part]=true;requests[part]=part.OwnerRequests or 0 end
cat.ownsPhysics=function(self,part)if lost[part]then return false end;return originalOwns(self,part)end
local beforeRecovery=root.CFrame
local beforeSpawns=spawnCalls
for i=1,130 do fireFrame(.05);pump(1)end
assert(cat.enabled and spawnCalls==beforeSpawns and #cat.toys==115,"Sustained ownership loss destroyed and respawned Cat panels")
assert((root.Position-beforeRecovery.Position).Magnitude<.001,"Ownership recovery teleported the player into the house")
for part,count in pairs(requests)do assert(part.Parent and(part.OwnerRequests or 0)>count,"Recovery starved a lost assembly")end
cat.ownsPhysics=originalOwns
fireFrame(.05)
local capToy,capPosition
for _,entry in ipairs(cat.toys)do
    local ap=entry.toy:FindFirstChild("AirflowFunPosition",true)
    if ap and ap.Attachment1.Parent.Name=="FunalityRealisticCat head cap"then capToy=entry.toy;capPosition=ap;break end
end
assert(capToy,"Head cap fixture missing")
capPosition:Destroy();fireFrame(.05);pump(60);fireFrame(.05)
assert(cat.enabled and capToy.Parent and capToy:FindFirstChild("AirflowFunPosition",true) and spawnCalls==beforeSpawns,"Broken head constraint replaced the surviving pallet")
assert((root.Position-beforeRecovery.Position).Magnitude<.001,"Repairing a head constraint moved the avatar")
-- A sudden avatar turn is limited and smoothed while the player remains inside the head.
local heading=parts("head")[1].CFrame.UpVector
local rootBeforeTurn=root.CFrame
root.CFrame=root.CFrame*CFrame.Angles(0,math.pi,0)
fireFrame(.05);headAtPlayer()
local turned=parts("head")[1].CFrame.UpVector
local angle=math.acos(math.clamp(heading:Dot(turned),-1,1))
assert(angle>.01 and angle<=math.rad(135)*.05+.001,"Cat snapped through a sudden 180 degree turn")
for i=1,40 do fireFrame(.05);headAtPlayer()end
root.CFrame=rootBeforeTurn
for i=1,40 do fireFrame(.05)end
local removed=cat.toys[1].toy
local beforeRepair=root.CFrame
spawnFault="throw"
removed:Destroy();fireFrame(.1);pump(30);fireFrame(.05)
assert(cat.enabled and not cat.repairing and(root.Position-beforeRepair.Position).Magnitude<.01,"Replacement failure stopped or teleported the entire Cat")
local rejectedCount=spawnCalls
spawnFault=nil
for i=1,200 do fireFrame(.05);pump(1)end
assert(spawnCalls==rejectedCount,"Rejected replacement ignored the retry cooldown")
pump(120);fireFrame(.05);pump(500);fireFrame(.05)
assert(#cat.toys==115,"Cat did not retry its missing panel after a spawn rejection")
assert(cat.enabled and(root.Position-beforeRepair.Position).Magnitude<.01,"Moving Cat repair teleported the player away from its head")
headAtPlayer()
disable("Realistic Cat")
assert(hum.HipHeight==saved.hip and hum.WalkSpeed==saved.speed and jumpEnabled and not hum.PlatformStand,"Cat stop did not restore native movement")
assert(not carActions.FunalityCatJump and not carActions.FunalityCatSit,"Cat action bindings survived Stop")
do
    local service=services.ContextActionService
    services.ContextActionService=nil
    controls["Enable Realistic Cat"]:SetValue(true);pump(1500)
    Window:SetVisible(false)
    services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.C},false)
    for i=1,28 do nativeStep()end
    local fallback=world:FindFirstChild("FunalityCatMotionState")
    assert(fallback and fallback:GetAttribute("State")=="Sitting","Fallback keyboard controls did not sit the Cat")
    controls["Cat movement enabled"]:SetValue(false)
    controls["Cat movement enabled"]:SetValue(true)
    services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.C},false)
    for i=1,28 do nativeStep()end
    fallback=world:FindFirstChild("FunalityCatMotionState")
    assert(fallback and fallback:GetAttribute("State")=="Sitting","Movement toggle leaked duplicate input listeners")
    disable("Realistic Cat")
    services.ContextActionService=service
end
hum.GetState=saved.getState;hum.ChangeState=saved.changeState;hum.GetStateEnabled=saved.getEnabled;hum.SetStateEnabled=saved.setEnabled
hum.JumpPower=saved.power;hum.UseJumpPower=saved.usePower;hum.FloorMaterial=saved.floor
controls["Cat movement enabled"]:SetValue(false)
print("PASS: Cat player-in-head controller, separated ears, four ladder legs, long raised/sitting tail, calm walk, prepared native jump, landing, in-place head repair, sustained ownership recovery, rejected-spawn retry, smooth turning and movement restoration.")
end
