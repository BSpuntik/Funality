do
local tab=Window:DrawTab({Name="Centipede",Icon="bug"})
local main=tab:AddSection({Name="Centipede",Position="left"})
local options=tab:AddSection({Name="Body and gait",Position="right"})
local ctx=Rig.new("Centipede",main);ctx.followOwnedSlots=true
local input=game:GetService("UserInputService")
local segments,spacing,speed,height=6,10,18,14
local turnResponse,stepTime,stepHeight,stride=8,.24,5,8
local climb=true
local slots,legs,history={},{},{}
local root,hum,character
local contact,normal,forward,headFrame
local distance,ladderLength=0,22
local jumpWasEnabled=true
local controlsModule
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts");local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then controlsModule=require(module):GetControls()end
end)
local function projected(vector,up)
    local flat=vector-up*vector:Dot(up)
    return flat.Magnitude>.001 and flat.Unit or nil
end
local function surfaceFrame(position,look,up)
    look=projected(look,up)or projected(Vector3.zAxis,up)or Vector3.xAxis
    local right=look:Cross(up).Unit
    return CFrame.fromMatrix(position,right,up,-look)
end
local function params()
    local exclude={character}
    for _,player in ipairs(Players:GetPlayers())do if player.Character and player.Character~=character then table.insert(exclude,player.Character)end end
    for _,controller in ipairs(FunControllers)do
        for _,entry in ipairs(controller.toys)do table.insert(exclude,entry.toy)end
        for _,object in ipairs(controller.resources)do if typeof(object)=="Instance"then table.insert(exclude,object)end end
    end
    local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude;p.FilterDescendantsInstances=exclude
    p.IgnoreWater=true;p.RespectCanCollide=true
    if root then pcall(function()p.CollisionGroup=root.CollisionGroup end)end
    return p
end
local function validHit(hit)
    if not hit then return false end
    local position=hit.Position
    if position.X~=position.X or position.Y~=position.Y or position.Z~=position.Z or position.Magnitude>1e8 then return false end
    local boundary=Workspace.FallenPartsDestroyHeight
    -- Some place scripts disable the destruction boundary using NaN/infinity.
    if type(boundary)=="number"and boundary==boundary and math.abs(boundary)<1e8 and position.Y<=boundary then return false end
    local part=hit.Instance
    if part and part:IsA("BasePart")and not part.CanCollide and part.Transparency>=.99 then return false end
    return hit.Normal.Magnitude>.01
end
local function probe(origin,direction,p)
    local hit=Workspace:Raycast(origin,direction,p)
    if validHit(hit)then return hit end
    -- Spider-style query fallback for map parts excluded by collision rules.
    local respect,group=p.RespectCanCollide,p.CollisionGroup
    p.RespectCanCollide=false
    pcall(function()p.CollisionGroup="Default"end)
    hit=Workspace:Raycast(origin,direction,p)
    p.RespectCanCollide=respect
    if group then pcall(function()p.CollisionGroup=group end)end
    if validHit(hit)then return hit end
end
local function startingSurface(gen)
    local offsets={Vector3.zero,Vector3.new(3,0,0),Vector3.new(-3,0,0),Vector3.new(0,0,3),Vector3.new(0,0,-3)}
    local deadline=os.clock()+2
    repeat
        ctx:check(gen)
        local p=params()
        for _,offset in ipairs(offsets)do
            local hit=probe(root.Position+offset+Vector3.new(0,12,0),Vector3.new(0,-1024,0),p)
            if hit and hit.Normal.Y>.3 then return hit end
        end
        ctx:statusText("waiting for map surface")
        task.wait(.1)
    until os.clock()>deadline
    error(string.format("No map surface found below Y=%.1f (group %s, destruction boundary %s). Move onto the map and Retry.",root.Position.Y,tostring(root.CollisionGroup),tostring(Workspace.FallenPartsDestroyHeight)),0)
end
local function moveInput()
    if Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox()then return Vector3.zero end
    local camera=Workspace.CurrentCamera
    local look=camera and projected(camera.CFrame.LookVector,normal)or nil
    look=look or forward
    local right=look:Cross(normal).Unit
    local v=Vector3.zero
    if input:IsKeyDown(Enum.KeyCode.W)or input:IsKeyDown(Enum.KeyCode.Up)then v+=look end
    if input:IsKeyDown(Enum.KeyCode.S)or input:IsKeyDown(Enum.KeyCode.Down)then v-=look end
    if input:IsKeyDown(Enum.KeyCode.D)or input:IsKeyDown(Enum.KeyCode.Right)then v+=right end
    if input:IsKeyDown(Enum.KeyCode.A)or input:IsKeyDown(Enum.KeyCode.Left)then v-=right end
    if input.TouchEnabled and controlsModule then
        local m=controlsModule:GetMoveVector();v=right*m.X-look*m.Z
    end
    return v.Magnitude>1 and v.Unit or v
end
local function trailFrame(index)
    local desired=distance-(index-1)*spacing
    for i=1,#history-1 do
        local a,b=history[i],history[i+1]
        if a.at>=desired and b.at<=desired then
            return b.frame:Lerp(a.frame,math.clamp((desired-b.at)/math.max(.001,a.at-b.at),0,1))
        end
    end
    return history[#history].frame
end
local function footGoal(frame,side,p)
    local outward=frame.RightVector*side
    local point=frame.Position+outward*24-frame.UpVector*height
    local hit=probe(point+frame.UpVector*(height+6),-frame.UpVector*(height+24),p)
    return hit and hit.Position+hit.Normal*.3 or point
end
local function solveLeg(hip,foot,outward)
    local delta=foot-hip
    local reach=math.clamp(delta.Magnitude,.01,ladderLength*1.98)
    local axis=delta.Magnitude>.001 and delta.Unit or -normal
    local tip=hip+axis*reach
    local bend=projected(outward,axis)or projected(normal,axis)or Vector3.xAxis
    local knee=(hip+tip)*.5+bend*math.sqrt(math.max(0,ladderLength^2-(reach*.5)^2))
    return knee,tip
end
local function update(dt)
    assert(root and root.Parent and LocalPlayer.Character==character,"Character changed. Retry Centipede.")
    hum.Jump=false
    local p=params()
    local move=moveInput()
    local nextContact=contact
    local nextNormal=normal
    local look=forward
    if move.Magnitude>.01 then
        local direction=move.Unit
        local candidate=contact+direction*speed*dt
        local wall=climb and probe(contact+normal*2,direction*(6+speed*dt),p)
        if wall and wall.Normal:Dot(normal)<.65 then
            nextContact=wall.Position;nextNormal=wall.Normal
            look=projected(direction,nextNormal)or projected(normal,nextNormal)or forward
        else
            local support=probe(candidate+normal*(height+4),-normal*(height+12),p)
            if not support and climb then
                support=probe(candidate+direction*6-normal*3,-direction*(height+14),p)
            end
            if support and(climb or support.Normal.Y>.55)then
                nextContact=support.Position;nextNormal=support.Normal
                look=projected(direction,nextNormal)or forward
            end
        end
    end
    local traveled=(nextContact-contact).Magnitude
    -- Keep normal changes stable at floor/wall/ledge transitions.
    normal=normal:Lerp(nextNormal,1-math.exp(-turnResponse*dt))
    if normal.Magnitude<.01 then normal=nextNormal end;normal=normal.Unit
    contact=contact:Lerp(nextContact,1-math.exp(-20*dt))
    local desired=surfaceFrame(contact+normal*height,look,normal)
    local previous=headFrame.Position
    headFrame=surfaceFrame(desired.Position,headFrame.LookVector:Lerp(desired.LookVector,1-math.exp(-turnResponse*dt)),normal)
    forward=headFrame.LookVector
    local advanced=(headFrame.Position-previous).Magnitude
    distance+=advanced
    root.CFrame=headFrame;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    if #history==0 or advanced>.01 then table.insert(history,1,{at=distance,frame=headFrame})else history[1].frame=headFrame end
    while #history>2 and history[#history-1].at<distance-segments*spacing-30 do table.remove(history)end
    local body={};for i=1,segments do body[i]=i==1 and headFrame or trailFrame(i)end
    local cycle=distance/math.max(1,stride*3)
    for _,leg in ipairs(legs)do
        local frame=body[leg.index]
        local hip=frame.Position+frame.RightVector*leg.side*4-frame.UpVector*.5
        local goal=footGoal(frame,leg.side,p)
        local phase=(cycle-(leg.index-1)/segments+(leg.side>0 and .5 or 0))%1
        local previousPhase=leg.phase;leg.phase=phase
        local startStep=advanced>.001 and previousPhase and phase<previousPhase
        if not leg.foot then leg.foot=goal end
        if not leg.step and(startStep or(leg.foot-goal).Magnitude>spacing*3)then
            leg.step={from=leg.foot,to=goal,progress=0}
        end
        if leg.step then
            local step=leg.step;step.progress=math.min(1,step.progress+dt/stepTime)
            leg.foot=step.from:Lerp(step.to,step.progress)+frame.UpVector*math.sin(math.pi*step.progress)*stepHeight
            if step.progress>=1 then leg.foot=step.to;leg.step=nil end
        end
        local knee,tip=solveLeg(hip,leg.foot,frame.RightVector*leg.side+frame.UpVector*.4)
        leg.upper.part.CFrame=segmentFrame(hip,knee,frame.UpVector)
        leg.lower.part.CFrame=segmentFrame(knee,tip,frame.UpVector)
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="body"then slot.part.CFrame=body[slot.index]
        elseif slot.kind=="antenna"then
            local frame=body[1]
            local base=frame:PointToWorldSpace(Vector3.new(slot.side*3,1,-5))
            local tip=frame:PointToWorldSpace(Vector3.new(slot.side*(8+math.sin(distance*.1)*.7),7,-5-ladderLength*.85))
            slot.part.CFrame=segmentFrame(base,tip,frame.UpVector)
        end
    end
    ctx:followSlots(slots,dt)
end
local function add(kind,name,extra)
    local slot=extra or{};slot.kind=kind;slot.name=name;slot.part=newRigTarget(ctx,"FunalityCentipede"..kind);slot.building=true
    table.insert(slots,slot);return slot
end
local function alignLadder(_,toy,part,attachment)
    alignToyLength(nil,toy,part,attachment)
    local _,size=toy:GetBoundingBox();ladderLength=math.max(size.X,size.Y,size.Z)
end
ctx.prepareToy=function(toy)
    local function prepare(part)if part:IsA("BasePart")then ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false);ctx:property(part,"Massless",true)end end
    for _,part in ipairs(toy:GetDescendants())do prepare(part)end
    ctx:listen(toy.DescendantAdded,prepare)
end
ctx.onStop=function()
    if hum and hum.Parent then pcall(function()hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,jumpWasEnabled)end);hum.Jump=false end
    if root and root.Parent and character==LocalPlayer.Character and contact then
        local p=params();local floor=probe(root.Position+Vector3.new(0,3,0),Vector3.new(0,-100,0),p)
        if floor and floor.Normal.Y>.55 then root.CFrame=CFrame.new(floor.Position+Vector3.new(0,3,0))*CFrame.Angles(0,select(2,root.CFrame:ToEulerAnglesYXZ()),0)end
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    table.clear(slots);table.clear(legs);table.clear(history)
    root=nil;hum=nil;character=nil;contact=nil;headFrame=nil;distance=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"or other.title=="UFO"or other.title=="Cat Mech"then other:stop();other:sync(false)end
    end
    root=characterRoot();character=LocalPlayer.Character;hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum,"Character is not ready.")
    local ok,enabled=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end);jumpWasEnabled=not ok or enabled
    local hit=startingSurface(gen)
    ctx:property(hum,"PlatformStand",true);ctx:property(hum,"AutoRotate",false)
    ctx:property(hum,"JumpPower",0);ctx:property(hum,"JumpHeight",0);hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    for _,part in ipairs(character:GetDescendants())do if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end end
    contact=hit.Position;normal=hit.Normal;forward=projected(root.CFrame.LookVector,normal)or Vector3.new(0,0,-1)
    headFrame=surfaceFrame(contact+normal*height,forward,normal)
    for i=segments+4,0,-1 do table.insert(history,1,{at=-i*spacing,frame=headFrame*CFrame.new(0,0,i*spacing)})end
    for i=1,segments do
        add("body","PalletLightBrown",{index=i})
        for _,side in ipairs({-1,1})do
            local leg={index=i,side=side}
            leg.upper=add("upper","LadderLightBrown");leg.lower=add("lower","LadderLightBrown")
            table.insert(legs,leg)
        end
    end
    add("antenna","LadderLightBrown",{side=-1});add("antenna","LadderLightBrown",{side=1})
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.kind=="body"and alignToyPanel or alignLadder);slot.building=false
    end
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Centipede","Enable or Retry to rebuild the body.")end
end
sectionSlider(options,"Centipede segments",3,12,6,function(v)v=math.floor(v);if v~=segments then segments=v;rebuild()end end)
sectionSlider(options,"Centipede segment spacing",7,14,10,function(v)spacing=v;rebuild()end,1)
sectionSlider(options,"Centipede speed",4,40,18,function(v)speed=v end)
sectionSlider(options,"Centipede height",8,24,14,function(v)height=v end,1)
sectionSlider(options,"Centipede turn response",3,20,8,function(v)turnResponse=v end,1)
sectionSlider(options,"Centipede step time",.1,.6,.24,function(v)stepTime=v end,2)
sectionSlider(options,"Centipede step lift",1,10,5,function(v)stepHeight=v end,1)
options:AddToggle({Name="Centipede wall climbing",Default=true,Callback=function(v)climb=v end})
main:AddParagraph({Name="Movement",Content="Pallet body; each segment has two two-piece ladder legs, plus two ladder antennae at the head. Default: 6 pallets and 26 ladders. Close the menu: WASD or mobile stick. Walking waves alternate the legs; body segments follow the head's traveled path and bend through turns. Supports floor/wall/ledge transitions using surface rays. Missing support holds the last surface. Jump is disabled. Stop restores normal character movement and collisions. Segment count/spacing changes require rebuild."})
end
