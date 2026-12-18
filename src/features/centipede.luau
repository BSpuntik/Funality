do
local tab=Window:DrawTab({Name="Centipede",Icon="bug"})
local main=tab:AddSection({Name="Centipede",Position="left"})
local options=tab:AddSection({Name="Body and gait",Position="right"})
local ctx=Rig.new("Centipede",main);ctx.followOwnedSlots=true
local input=game:GetService("UserInputService")
local segments,spacing,speed,height=6,10,18,14
local turnResponse,stepTime,stepHeight,stride=8,.24,5,8
local climb=true
local mode="Big"
local buildingAtHome=false
local function needsHouse()return mode=="Big"or segments>6 or spacing>10 end
local slots,legs,joints={},{},{}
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
local function bodyFrames()
    -- Shared endpoints make one articulated body instead of delayed copies.
    joints[1]=headFrame.Position+headFrame.LookVector*spacing*.5
    joints[2]=headFrame.Position-headFrame.LookVector*spacing*.5
    local frames={headFrame}
    for i=2,segments do
        local anchor=joints[i]
        local previous=frames[i-1]
        local delta=anchor-(joints[i+1]or(anchor-previous.LookVector*spacing))
        local look=delta.Magnitude>.001 and delta.Unit or previous.LookVector
        local angle=math.acos(math.clamp(previous.LookVector:Dot(look),-1,1))
        local limit=math.rad(35)
        if angle>limit then
            local bend=look-previous.LookVector*previous.LookVector:Dot(look)
            if bend.Magnitude<.001 then bend=previous.RightVector end
            look=previous.LookVector*math.cos(limit)+bend.Unit*math.sin(limit)
        end
        local up=projected(previous.UpVector,look)or projected(normal,look)or Vector3.yAxis
        joints[i+1]=anchor-look*spacing
        frames[i]=surfaceFrame((anchor+joints[i+1])*.5,look,up)
    end
    return frames
end
local function footGoal(frame,side,p)
    local outward=frame.RightVector*side
    local width=mode=="Mini"and(4+math.sqrt(math.max(1,ladderLength^2-(height-.5)^2)))or 24
    local point=frame.Position+outward*width-frame.UpVector*height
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
    if buildingAtHome then return end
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
    local body=bodyFrames()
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
        if mode=="Mini"then
            local direction=leg.foot-hip
            local tip=hip+(direction.Magnitude>.001 and direction.Unit or -frame.UpVector)*ladderLength
            leg.upper.part.CFrame=segmentFrame(hip,tip,frame.UpVector)
        else
            local knee,tip=solveLeg(hip,leg.foot,frame.RightVector*leg.side+frame.UpVector*.4)
            leg.upper.part.CFrame=segmentFrame(hip,knee,frame.UpVector)
            leg.lower.part.CFrame=segmentFrame(knee,tip,frame.UpVector)
        end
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
-- Repairs use the same house inventory without moving the walking body there.
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local home=self.ready and root and root.CFrame
    local args=table.pack(...)
    if home and self.needsPlot then buildingAtHome=true end
    local ok,toy,part=pcall(function()return takeToy(self,name,gen,table.unpack(args,1,args.n))end)
    if home and self:active(gen)and root and root.Parent and LocalPlayer.Character==character then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    buildingAtHome=false
    if not ok then error(toy,0)end
    return toy,part
end
ctx.onStop=function()
    if hum and hum.Parent then pcall(function()hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,jumpWasEnabled)end);hum.Jump=false end
    if root and root.Parent and character==LocalPlayer.Character and contact then
        local p=params();local floor=probe(root.Position+Vector3.new(0,3,0),Vector3.new(0,-100,0),p)
        if floor and floor.Normal.Y>.55 then root.CFrame=CFrame.new(floor.Position+Vector3.new(0,3,0))*CFrame.Angles(0,select(2,root.CFrame:ToEulerAnglesYXZ()),0)end
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    table.clear(slots);table.clear(legs);table.clear(joints)
    root=nil;hum=nil;character=nil;contact=nil;headFrame=nil;distance=0
    ctx.ready=false;buildingAtHome=false
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"or other.title=="UFO"or other.title=="Cat Mech"then other:stop();other:sync(false)end
    end
    root=characterRoot();character=LocalPlayer.Character;hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum,"Character is not ready.")
    local ok,enabled=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end);jumpWasEnabled=not ok or enabled
    ctx.needsPlot=needsHouse()
    if ctx.needsPlot then ctx:ensurePlot(gen)end
    local hit=startingSurface(gen)
    ctx:property(hum,"PlatformStand",true);ctx:property(hum,"AutoRotate",false)
    ctx:property(hum,"JumpPower",0);ctx:property(hum,"JumpHeight",0);hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    for _,part in ipairs(character:GetDescendants())do if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end end
    contact=hit.Position;normal=hit.Normal;forward=projected(root.CFrame.LookVector,normal)or Vector3.new(0,0,-1)
    headFrame=surfaceFrame(contact+normal*height,forward,normal)
    for i=1,segments+1 do joints[i]=headFrame.Position-headFrame.LookVector*((i-1)*spacing-spacing*.5)end
    for i=1,segments do
        add("body","PalletLightBrown",{index=i})
        for _,side in ipairs({-1,1})do
            local leg={index=i,side=side}
            leg.upper=add("upper","LadderLightBrown")
            if mode=="Big"then leg.lower=add("lower","LadderLightBrown")end
            table.insert(legs,leg)
        end
    end
    add("antenna","LadderLightBrown",{side=-1});add("antenna","LadderLightBrown",{side=1})
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.kind=="body"and alignToyPanel or alignLadder);slot.building=false
    end
    ctx.ready=true
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Centipede","Enable or Retry to rebuild the body.")end
end
main:AddDropdown({Name="Centipede mode",Values={"Mini","Big"},Default="Big",Multi=false,Callback=function(v)
    if(v=="Mini"or v=="Big")and v~=mode then mode=v;rebuild()end
end})
sectionSlider(options,"Centipede segments",3,12,6,function(v)v=math.floor(v);if v~=segments then segments=v;rebuild()end end)
sectionSlider(options,"Centipede segment spacing",7,14,10,function(v)spacing=v;rebuild()end,1)
sectionSlider(options,"Centipede speed",4,40,18,function(v)speed=v end)
sectionSlider(options,"Centipede height",8,24,14,function(v)height=v end,1)
sectionSlider(options,"Centipede turn response",3,20,8,function(v)turnResponse=v end,1)
sectionSlider(options,"Centipede step time",.1,.6,.24,function(v)stepTime=v end,2)
sectionSlider(options,"Centipede step lift",1,10,5,function(v)stepHeight=v end,1)
options:AddToggle({Name="Centipede wall climbing",Default=true,Callback=function(v)climb=v end})
main:AddParagraph({Name="Movement",Content="Mini: one ladder per leg; up to 6 segments with spacing up to 10 builds on the spot (default: 6 pallets and 14 ladders). Larger Mini builds automatically claim/enter a house. Big: two ladders per leg, always builds in a house (default: 6 pallets and 26 ladders). Mode, segment count and spacing changes require rebuild. Close the menu: WASD or mobile stick. Legs alternate; the body bends along the head's path and climbs walls. Missing support holds the last surface. Jump is disabled; Stop restores movement and collisions."})
end
