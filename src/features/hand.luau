do
local function initializeHand()
local tab=Window:DrawTab({Name="Hand",Icon="hand"})
local main=tab:AddSection({Name="Hand",Position="left"})
local pose=tab:AddSection({Name="Fingers",Position="right"})
local settings=tab:AddSection({Name="Position and control",Position="left"})
local ctx=Rig.new("Hand",main);ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true
local input=game:GetService("UserInputService")
local mode="Mini"
local distance,height=22,8
local ladderLength,palletSize,palletThickness=22,11.35,1
local slots,fingers={},{}
local names={"Thumb","Index","Middle","Ring","Little"}
local binds={"One","Two","Three","Four","Five"}
local sliders={}
local rest={50,50,50,50,50}
local relaxed={{12,65,35},{18,85,35},{6,92,42},{26,84,38},{52,62,35}}
local splay={-42,-12,-3,6,20}
local curls=table.clone(rest)
local rotation
local tokens,cursor=0,0
local animation="Manual"
local animationTime=0
local animationFrame=CFrame.new()
local applyingPose=false
local carry,controlToggle
local controlSync=false
local carryHeight=8
local lastBasis,releaseBasis,releaseTime
local function airborne(hum)
    local ok,state=pcall(function()return hum:GetState()end)
    return hum.FloorMaterial==Enum.Material.Air or(ok and(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
end
local function ease(t)t=math.clamp(t,0,1);return t*t*(3-2*t)end
local function syncControl(value)
    controlSync=true
    if controlToggle then controlToggle:SetValue(value)end
    controlSync=false
end
function ctx:releaseCarry()
    local previous=carry;carry=nil
    if SharedState.HandCarry==self then SharedState.HandCarry=nil end
    syncControl(false)
    if not previous then return end
    local hum,root=previous.hum,previous.root
    -- Restore only our own height lease. Never lower a replacement character
    -- or overwrite a controller that has already changed HipHeight.
    if hum.Parent and hum.HipHeight==previous.appliedHeight then
        if root.Parent and LocalPlayer.Character==previous.character and hum.Health>0 and not airborne(hum)then
            root.CFrame=CFrame.new(root.Position-Vector3.new(0,previous.lift,0))*root.CFrame.Rotation
        end
        hum.HipHeight=previous.originalHeight
    end
    local saved=self.properties[hum]
    if saved then saved.HipHeight=nil end
    releaseBasis=lastBasis;releaseTime=0
end
local function enterCarry()
    assert(ctx.ready and ctx.enabled,"Enable Hand and wait for the build before turning on Control.")
    for _,other in ipairs(FunControllers)do
        if other~=ctx and(other.title=="Spider Legs"or other.title=="Centipede"or other.title=="Control All"or other.title=="UFO"or other.title=="Realistic Cat"or other.title=="Mech Suit")and(other.enabled or other.working)then other:stop();other:sync(false)end
    end
    local character=LocalPlayer.Character
    local root=characterRoot()
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum and hum.Health>0,"Character is unavailable for Hand Control.")
    assert(not root.Anchored and not hum.PlatformStand and not hum.SeatPart,"Leave the seat or other movement editor before Hand Control.")
    local leg=character:FindFirstChild("Left Leg")
    carry={character=character,root=root,hum=hum,originalHeight=hum.HipHeight,appliedHeight=hum.HipHeight,lift=0,
        footOffset=root.Size.Y*.5+(leg and leg.Size.Y or 2),time=0,airTime=0,open=0,height=carryHeight,
        wasAir=airborne(hum),pickup=lastBasis}
    SharedState.HandCarry=ctx;releaseBasis=nil
end
local function carryFrame(dt)
    local c=carry
    local root,hum=c.root,c.hum
    if LocalPlayer.Character~=c.character or not root.Parent or not hum.Parent or hum.Health<=0 or root.Anchored or hum.PlatformStand or hum.SeatPart or hum.HipHeight~=c.appliedHeight then
        ctx:releaseCarry();return nil
    end
    c.time+=dt
    local air=airborne(hum)
    c.height+=(carryHeight-c.height)*(1-math.exp(-12*dt))
    -- Slide beneath the feet before raising the avatar, rather than lifting
    -- it while the palm is still behind its back.
    local lift=c.height*ease((c.time-.28)/.5)
    local delta=lift-c.lift;c.lift=lift
    c.appliedHeight=c.originalHeight+lift;ctx:property(hum,"HipHeight",c.appliedHeight)
    -- The avatar remains the native walking/jumping controller. Only pickup
    -- height changes translate it; the toy palm cannot collide or fling it.
    if math.abs(delta)>.00001 then root.CFrame=CFrame.new(root.Position+Vector3.new(0,delta,0))*root.CFrame.Rotation end
    local feetY=root.Position.Y-c.footOffset-palletThickness*.5-.08
    if not c.groundY then c.groundY=feetY end
    if air and not c.wasAir then c.airTime=0 end
    c.airTime=air and(c.airTime+dt)or 0
    local throw=air and math.sin(math.clamp(c.airTime/.4,0,1)*math.pi)or 0
    local wantedY=feetY
    if air then wantedY=math.clamp(c.groundY+throw*2.2,feetY-12,feetY)else c.groundY=feetY end
    c.palmY=c.palmY and(c.palmY+(wantedY-c.palmY)*(1-math.exp(-18*dt)))or wantedY
    c.open+=((air and .9 or 0)-c.open)*(1-math.exp(-14*dt))
    c.wasAir=air
    local heading=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if heading.Magnitude<.001 then heading=Vector3.new(0,0,-1)end
    local targetRotation=CFrame.lookAt(Vector3.zero,heading.Unit)
    c.rotation=c.rotation and c.rotation:Lerp(targetRotation,1-math.exp(-9*dt))or targetRotation
    local frame=CFrame.new(root.Position.X,c.palmY,root.Position.Z)*c.rotation*CFrame.Angles(math.rad(90-throw*10),0,0)
    return c.pickup and c.pickup:Lerp(frame,ease(c.time/.28))or frame
end
local function keyName(v)return typeof(v)=="EnumItem"and v.Name or tostring(v):gsub("^Enum%.KeyCode%.","")end
local function applyPose(name,values)
    animation=name;animationTime=0;applyingPose=true
    for i,value in ipairs(values)do sliders[i]:SetValue(value)end
    applyingPose=false
end
local function update(dt)
    local root=characterRoot();if not root then return end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-9*dt))or root.CFrame.Rotation
    local width=palletSize
    local palmHeight=palletSize
    animationTime+=dt
    local wanted=CFrame.new()
    if animation=="Wave"then
        local angle=math.sin(animationTime*math.pi*2*.75)*math.rad(26)
        local wrist=Vector3.new(0,-palmHeight*.5,0)
        wanted=CFrame.new(wrist)*CFrame.Angles(0,0,angle)*CFrame.new(-wrist)
    elseif animation=="Like"then
        wanted=CFrame.Angles(math.rad(-25),0,0)*CFrame.Angles(0,0,math.rad(42))
    end
    animationFrame=animationFrame:Lerp(wanted,1-math.exp(-10*dt))
    local basis=carry and carryFrame(dt)
    if not basis then
        basis=CFrame.new(root.Position)*rotation*CFrame.new(0,height,distance)*CFrame.Angles(math.rad(25),0,0)*animationFrame
        if releaseBasis then
            releaseTime+=dt;basis=releaseBasis:Lerp(basis,ease(releaseTime/.45))
            if releaseTime>=.45 then releaseBasis=nil end
        end
    end
    lastBasis=basis
    for i,finger in ipairs(fingers)do
        local target=finger.target*(carry and(1-carry.open)or 1)
        finger.current+=(target-finger.current)*(1-math.exp(-12*dt))
        local base
        if i==1 then base=CFrame.new(width*.48,-palmHeight*.2,0)*CFrame.Angles(0,0,math.rad(splay[i]))*CFrame.Angles(0,math.rad(25),0)
        else base=CFrame.new((3.5-i)*width*.29,palmHeight*.46,0)*CFrame.Angles(0,0,math.rad(splay[i]))end
        local current=basis*base
        for j,slot in ipairs(finger.slots)do
            local curl=finger.current
            -- Distinct resting joints reproduce the reference's arched middle
            -- finger and lower little finger, with coordinated open/fist motion.
            local t=math.clamp(curl<=.5 and curl*2 or(curl-.5)*2,0,1)
            t=t*t*(3-2*t)
            local restAngle=relaxed[i][j]
            local angle=curl<=.5 and restAngle*t or restAngle+(({75,110,70})[j]-restAngle)*t
            current=current*CFrame.Angles(-math.rad(angle),0,0)
            local a=current.Position
            local b=current:PointToWorldSpace(Vector3.new(0,slot.length or ladderLength,0))
            -- Proximal ladders show their narrow edge; folded sections show rungs.
            local normal=j==1 and current.RightVector or current.LookVector
            slot.part.CFrame=segmentFrame(a,b,normal)
            current=current*CFrame.new(0,slot.length or ladderLength,0)
        end
    end
    for _,slot in ipairs(slots)do if slot.palm then
        local p=Vector3.zero
        slot.part.CFrame=basis*CFrame.fromMatrix(p,Vector3.xAxis,-Vector3.zAxis,Vector3.yAxis)
    end end
    tokens=math.min(2,tokens+dt*9)
    while tokens>=1 and #slots>0 do cursor=cursor%#slots+1;local s=slots[cursor];if s.controlled and s.controlled.Parent then askOwner(s.controlled,true)end;tokens-=1 end
    ctx:followSlots(slots,dt)
    for _,slot in ipairs(slots)do if not slot.building and(not slot.toy or not slot.toy.Parent)then ctx:repairSlot(slot);break end end
end
local function align(slot,toy,part,attachment)
    if slot.palm then
        alignToyPanel(slot,toy,part,attachment)
        local _,size=toy:GetBoundingBox();local dims={size.X,size.Y,size.Z};table.sort(dims);palletSize=dims[2];palletThickness=dims[1]
    else
        local bounds,size=toy:GetBoundingBox()
        local axes={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
        local length=axes[1]
        for k=2,3 do if axes[k].Magnitude>length.Magnitude then length=axes[k]end end
        local normal,smallest=nil,math.huge
        for k=1,3 do
            if math.abs(axes[k].Unit:Dot(length.Unit))<.1 and axes[k].Magnitude<=smallest+.001 then normal=axes[k].Unit;smallest=axes[k].Magnitude end
        end
        attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+length.Unit,normal))
        slot.length=length.Magnitude;ladderLength=slot.length
    end
    update(0)
end
function ctx:toyCost(name)return(name=="LadderLightBrown"or name=="PalletLightBrown")and 5 or nil end
ctx.onStop=function()
    ctx:releaseCarry();lastBasis=nil;releaseBasis=nil
    table.clear(slots);table.clear(fingers);rotation=nil;ctx.ready=false;tokens=0;cursor=0;animationFrame=CFrame.new();animationTime=0
end
ctx:bindToggle(main,function(gen)
    local count=mode=="Big"and 3 or 2
    ctx.needsPlot=mode=="Big";ctx.inventoryMode=mode=="Mini"and"outside"or nil
    if ctx.needsPlot then
        ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
        local folder=Workspace.PlotItems:FindFirstChild(ctx.plot.Name)
        assert(15+(#folder:GetChildren()+1+5*count)*5<=600,"Not enough free house points for the hand.")
    else
        ctx:leavePlot(gen)
        local free=inventoryCapacity();assert(free and free>=(1+5*count)*5,"Mini Hand needs 55 free inventory points.")
    end
    table.insert(slots,{palm=true,part=newRigTarget(ctx,"FunalityHand Palm"),building=true})
    for i=1,5 do
        local target=curls[i]/100
        local finger={target=target,current=target,slots={}};fingers[i]=finger
        for j=1,count do
            local slot={finger=i,joint=j,part=newRigTarget(ctx,"FunalityHand "..names[i].." "..j),building=true}
            table.insert(slots,slot);table.insert(finger.slots,slot)
        end
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do ctx:statusText("building "..i.."/"..#slots);ctx:attach(slot,slot.palm and"PalletLightBrown"or"LadderLightBrown",gen,align);slot.building=false end
    ctx.ready=true;update(0)
    ctx:listen(input.InputBegan,function(key,processed)
        if processed or input:GetFocusedTextBox()or Window.Toggle~=false or PointerState.editing then return end
        for i,name in ipairs(binds)do if key.KeyCode==Enum.KeyCode[name]then sliders[i]:SetValue(curls[i]>=90 and 0 or 100)end end
    end)
end)
settings:AddDropdown({Name="Hand mode",Values={"Mini","Big"},Default="Mini",Multi=false,Callback=function(v)
    if mode~=v then mode=v;if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Hand","Enable or Retry Hand to rebuild the selected mode.")end end
end})
sectionSlider(settings,"Hand distance",5,120,22,function(v)distance=v end,1)
sectionSlider(settings,"Hand height",-30,100,8,function(v)height=v end,1)
controlToggle=settings:AddToggle({Name="Control",Default=false,Persist=false,Callback=function(v)
    if controlSync then return end
    if not v then ctx:releaseCarry();return end
    if carry then return end
    local ok,err=pcall(enterCarry)
    if not ok then ctx:releaseCarry();notify("Hand",tostring(err))end
end})
sectionSlider(settings,"Control height",2,40,8,function(v)carryHeight=v end,1)
settings:AddParagraph({Name="Control movement",Content="Build Hand, then turn on Control. The palm picks you up and stays under your feet while WASD/mobile movement and normal jumping remain active. Jumping gives the wrist an upward stroke and opens the fingers, then catches you on landing. Control height sets the lift above normal walking height; Hand distance/height position the hand when Control is off. Other movement rigs end Control. Off/Stop restores your original character height. Finger poses remain editable; automatic wrist gestures resume after leaving Control."})
for i,name in ipairs(names)do
    sliders[i]=sectionSlider(pose,name.." curl",0,100,rest[i],function(v)curls[i]=v;if fingers[i]then fingers[i].target=v/100 end;if not applyingPose then animation="Manual"end end,1)
    pose:AddKeybind({Name=name.." key",Default=binds[i],Callback=function(v)binds[i]=keyName(v)end})
end
for _,preset in ipairs({{"Relax Hand",rest},{"Open Hand",{0,0,0,0,0}},{"Hand fist",{100,100,100,100,100}},{"Middle finger",{100,100,15,100,100}}})do
    pose:AddButton({Name=preset[1],Callback=function()applyPose("Manual",preset[2])end})
end
pose:AddButton({Name="Wave Hand",Callback=function()
    if animation=="Wave"then applyPose("Manual",rest)else applyPose("Wave",{12,12,10,12,15})end
end})
pose:AddButton({Name="Like Hand",Callback=function()applyPose("Like",{0,100,100,100,100})end})
pose:AddButton({Name="Stop hand animation",Callback=function()applyPose("Manual",rest)end})
main:AddParagraph({Name="Hand controls",Content="One native pallet forms the palm. Mini: two ladders per finger, built outside (55 points). Big: three ladders per finger, built in a house (80 points). Fingers start in the relaxed, hooked reference pose; Relax Hand restores it. Finger keys toggle open/closed; sliders set partial curls. Wave Hand opens the fingers and waves from the wrist (click again to stop). Like Hand turns the straight thumb upward with the other fingers closed. A pose, key or slider returns to manual control; Stop hand animation restores the relaxed pose. Native ladder lengths are preserved and each joint stays connected."})
end
initializeHand()
end
