do
local function initializeHand()
local tab=Window:DrawTab({Name="Hand",Icon="hand"})
local main=tab:AddSection({Name="Hand",Position="left"})
local pose=tab:AddSection({Name="Fingers",Position="right"})
local settings=tab:AddSection({Name="Position and control",Position="left"})
local ctx=Rig.new("Hand",main);ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true
local input=game:GetService("UserInputService")
local mouse=LocalPlayer:GetMouse()
local mode="Mini"
local distance,height,yaw=22,8,0
local ladderLength,palletSize=22,11.35
local slots,fingers={},{}
local names={"Thumb","Index","Middle","Ring","Little"}
local binds={"One","Two","Three","Four","Five"}
local sliders={}
local rest={50,50,50,50,50}
local relaxed={{12,65,35},{18,85,35},{6,92,42},{26,84,38},{52,62,35}}
local splay={-42,-4,0,3,11}
local curls=table.clone(rest)
local rotation
local editing=false
local editToggle,yawControl
local drag,blocked,oldEnabled
local tokens,cursor=0,0
local editor={}
local function keyName(v)return typeof(v)=="EnumItem"and v.Name or tostring(v):gsub("^Enum%.KeyCode%.","")end
function editor:setEditing(value)
    value=value==true and ctx.enabled and ctx.ready==true
    if value==editing then return end
    if value then
        if PointerState.editor and PointerState.editor~=self then PointerState.editor:setEditing(false)end
        PointerState.editor=self
        local char=LocalPlayer.Character
        blocked=char and char:FindFirstChild("GrabbingScript")
        if blocked then oldEnabled=blocked.Enabled;blocked.Enabled=false end
    else
        if blocked and blocked.Parent and blocked.Enabled==false then blocked.Enabled=oldEnabled end
        blocked=nil;drag=nil
        if PointerState.editor==self then PointerState.editor=nil end
    end
    editing=value;PointerState.editing=value;PointerState.camera=false;PointerState.changed:Fire()
    if editToggle then editToggle:SetValue(value)end
    if value then Window:SetVisible(false)end
end
local function update(dt)
    local root=characterRoot();if not root then return end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-9*dt))or root.CFrame.Rotation
    local basis=CFrame.new(root.Position)*rotation*CFrame.new(0,height,distance)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(math.rad(25),0,0)
    local width=palletSize
    local palmHeight=palletSize
    for i,finger in ipairs(fingers)do
        finger.current+=(finger.target-finger.current)*(1-math.exp(-12*dt))
        local base
        if i==1 then base=CFrame.new(width*.48,-palmHeight*.2,0)*CFrame.Angles(0,0,math.rad(splay[i]))*CFrame.Angles(0,math.rad(25),0)
        else base=CFrame.new((3.5-i)*width*.23,palmHeight*.46,0)*CFrame.Angles(0,0,math.rad(splay[i]))end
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
    editor:setEditing(false)
    table.clear(slots);table.clear(fingers);rotation=nil;ctx.ready=false;tokens=0;cursor=0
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
        if key.KeyCode==Enum.KeyCode.Escape and editing then editor:setEditing(false);return end
        if key.UserInputType==Enum.UserInputType.MouseButton2 and editing then drag=nil;PointerState.camera=true;PointerState.changed:Fire();return end
        if processed or input:GetFocusedTextBox()or Window.Toggle~=false then return end
        if key.UserInputType==Enum.UserInputType.MouseButton1 and editing and not PointerState.camera then
            local hit=mouse.Target
            if hit then for _,slot in ipairs(slots)do if slot.toy and(hit==slot.toy or hit:IsDescendantOf(slot.toy))then
                drag={finger=slot.finger,start=input:GetMouseLocation(),value=slot.finger and curls[slot.finger] or yaw};break
            end end end
            return
        end
        for i,name in ipairs(binds)do if key.KeyCode==Enum.KeyCode[name]then sliders[i]:SetValue(curls[i]>=90 and 0 or 100)end end
    end)
    ctx:listen(input.InputChanged,function(key)
        if not drag or not editing or PointerState.camera or key.UserInputType~=Enum.UserInputType.MouseMovement then return end
        local p=input:GetMouseLocation()
        if drag.finger then sliders[drag.finger]:SetValue(math.clamp(drag.value+(p.Y-drag.start.Y)*.45,0,100))
        else yaw=math.clamp(drag.value+(p.X-drag.start.X)*.4,-180,180);yawControl:SetValue(yaw)end
    end)
    ctx:listen(input.InputEnded,function(key)
        if key.UserInputType==Enum.UserInputType.MouseButton1 then drag=nil end
        if key.UserInputType==Enum.UserInputType.MouseButton2 and editing then PointerState.camera=false;PointerState.changed:Fire()end
    end)
    ctx:listen(input.WindowFocusReleased,function()drag=nil;if editing then PointerState.camera=false;PointerState.changed:Fire()end end)
end)
settings:AddDropdown({Name="Hand mode",Values={"Mini","Big"},Default="Mini",Multi=false,Callback=function(v)
    if mode~=v then mode=v;if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Hand","Enable or Retry Hand to rebuild the selected mode.")end end
end})
sectionSlider(settings,"Hand distance",5,120,22,function(v)distance=v end,1)
sectionSlider(settings,"Hand height",-30,100,8,function(v)height=v end,1)
yawControl=sectionSlider(settings,"Hand palm rotation",-180,180,0,function(v)yaw=v end,1)
editToggle=settings:AddToggle({Name="Control Hand",Default=false,Persist=false,Callback=function(v)editor:setEditing(v)end})
settings:AddButton({Name="Done controlling Hand",Callback=function()editor:setEditing(false);Window:SetVisible(true)end})
for i,name in ipairs(names)do
    sliders[i]=sectionSlider(pose,name.." curl",0,100,rest[i],function(v)curls[i]=v;if fingers[i]then fingers[i].target=v/100 end end,1)
    pose:AddKeybind({Name=name.." key",Default=binds[i],Callback=function(v)binds[i]=keyName(v)end})
end
for _,preset in ipairs({{"Relax Hand",rest},{"Open Hand",{0,0,0,0,0}},{"Hand fist",{100,100,100,100,100}},{"Middle finger",{100,100,0,100,100}}})do
    pose:AddButton({Name=preset[1],Callback=function()for i,v in ipairs(preset[2])do sliders[i]:SetValue(v)end end})
end
main:AddParagraph({Name="Hand controls",Content="One native pallet forms the palm. Mini: two ladders per finger, built outside (55 points). Big: three ladders per finger, built in a house (80 points). Fingers start in the relaxed, hooked reference pose; Relax Hand restores it. Finger keys toggle open/closed; sliders set partial curls. Control Hand: click a real finger and drag vertically, or drag the palm sideways to rotate it. RMB temporarily controls the camera. Escape finishes. Native ladder lengths are preserved and each joint stays connected."})
end
initializeHand()
end
