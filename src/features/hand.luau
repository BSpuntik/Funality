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
local ladderLength,palletSize=22,11.35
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
    local basis=CFrame.new(root.Position)*rotation*CFrame.new(0,height,distance)*CFrame.Angles(math.rad(25),0,0)*animationFrame
    for i,finger in ipairs(fingers)do
        finger.current+=(finger.target-finger.current)*(1-math.exp(-12*dt))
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
        local _,size=toy:GetBoundingBox();local dims={size.X,size.Y,size.Z};table.sort(dims);palletSize=dims[2]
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
