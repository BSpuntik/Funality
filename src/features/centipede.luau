do
local function initializeCentipede()
local tab=Window:DrawTab({Name="Centipede",Icon="bug"})
local main=tab:AddSection({Name="Centipede",Position="left"})
local options=tab:AddSection({Name="Body and gait",Position="right"})
local upperOptions=tab:AddSection({Name="Upper antennae",Position="right"})
local lowerOptions=tab:AddSection({Name="Lower antennae",Position="right"})
local rearOptions=tab:AddSection({Name="Rear antennae",Position="left"})
local ctx=Rig.new("Centipede",main);ctx.followOwnedSlots=true;ctx.followMaxLinearVelocity=600
local input=game:GetService("UserInputService")
local segments,spacing,speed,height=24,3.5,80,8
local targetHeight=8
local turnResponse,stepTime,stepHeight,stride=6,.4,3,8
local bodyResponse=18
local legInterval,gaitSweep,waveSpacing,antennaLift=2,12,6,2
local rearAntennae=true
local frontAntennaHeight,frontAntennaSpread=4,5
local antennaSettings={upperTime=0,lowerTime=0,upperAngle=29,upperSpeed=1.7,lowerAngle=1,lowerSpread=1.7,lowerSpeed=1.35,upperFireworks=false,rearFireworks=false,sparklerRemaining=0}
local wallSettings={enabled=true}
local bodyHalfWidth,bodyHalfDepth,bodyHalfThickness=5,5,.5
local legHeight,legAngle,kneeAngle=-.5,0,22
local gaitMotion=0
local climb=true
local mode="Mini"
local buildingAtHome=false
local function needsHouse()return mode=="Big"or segments>6 or spacing>10 end
local slots,legs,path={},{},{}
local previousBody={}
local root,hum,character
local contact,normal,supportNormal,forward,headFrame
local transition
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
    for _,object in ipairs(Workspace:GetChildren())do
        if object.Name=="PlotItems"or object.Name:match("SpawnedInToys$")then table.insert(exclude,object)end
    end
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
    if part and part:IsA("BasePart")and not part.Anchored then return false end
    if part and part:IsA("BasePart")and not part.CanCollide and part.Transparency>=.99 then return false end
    return hit.Normal.Magnitude>.01
end
local function probe(origin,direction,p)
    local function cast()
        for _=1,12 do
            local hit=Workspace:Raycast(origin,direction,p)
            if not hit or validHit(hit)then return hit end
            if not hit.Instance then return end
            local exclude=p.FilterDescendantsInstances
            table.insert(exclude,hit.Instance);p.FilterDescendantsInstances=exclude
        end
    end
    local hit=cast()
    if validHit(hit)then return hit end
    -- Spider-style query fallback for map parts excluded by collision rules.
    local respect,group=p.RespectCanCollide,p.CollisionGroup
    p.RespectCanCollide=false
    pcall(function()p.CollisionGroup="Default"end)
    hit=cast()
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
    local look=wallSettings.enabled and math.abs(supportNormal.Y)<.65 and projected(Vector3.yAxis,supportNormal)or nil
    look=look or(camera and projected(camera.CFrame.LookVector,supportNormal)or nil)
    look=look or projected(forward,supportNormal)or projected(Vector3.yAxis,supportNormal)or Vector3.zAxis
    local right=look:Cross(supportNormal).Unit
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
local function surfaceAllowed(hit)
    if not hit then return false end
    if not wallSettings.enabled then return true end
    if hit.Normal:Dot(supportNormal)<-.3 then return false end
    if wallSettings.previous and distance-(wallSettings.changedAt or 0)<math.max(3,height*.65)
        and hit.Normal:Dot(wallSettings.previous)>.95 and hit.Normal:Dot(supportNormal)<.65 then return false end
    return true
end
local function surfaceProbe(origin,direction,p,side)
    local hit=probe(origin,direction,p)
    if surfaceAllowed(hit)then return hit end
    if not wallSettings.enabled then return end
    for _,sign in ipairs({-1,1})do
        local offset=side*sign*1.5
        hit=probe(origin+offset,direction,p)
        if surfaceAllowed(hit)then return{Position=hit.Position-offset,Normal=hit.Normal,Instance=hit.Instance}end
    end
end
local function bodyFrames(dt)
    -- Walk backward along the head's route, intersecting each link's sphere.
    -- Historical surface normals keep the tail on its own floor/wall surface.
    local frames={headFrame}
    local anchor=headFrame.Position-headFrame.LookVector*spacing*.5
    local cursor=1
    for i=2,segments do
        local previous=frames[i-1]
        local endpoint,up
        for j=cursor,#path-1 do
            local a,b=path[j],path[j+1]
            if(b.position-anchor).Magnitude>=spacing then
                local delta=b.position-a.position
                local relative=a.position-anchor
                local aa=delta:Dot(delta)
                local bb=2*relative:Dot(delta)
                local cc=relative:Dot(relative)-spacing*spacing
                if aa>.000001 then
                    local t=math.clamp((-bb+math.sqrt(math.max(0,bb*bb-4*aa*cc)))/(2*aa),0,1)
                    endpoint=a.position+delta*t
                    up=a.up:Lerp(b.up,t)
                    cursor=j
                    break
                end
            end
        end
        endpoint=endpoint or(anchor-previous.LookVector*spacing)
        local look=(anchor-endpoint).Unit
        -- Tight corners at high speed must not turn a link back into its parent.
        local dot=math.clamp(previous.LookVector:Dot(look),-1,1)
        local limit=math.rad(80)
        if dot<math.cos(limit)then
            local bend=look-previous.LookVector*dot
            if bend.Magnitude<.001 then bend=previous.RightVector end
            look=previous.LookVector*math.cos(limit)+bend.Unit*math.sin(limit)
        end
        endpoint=anchor-look*spacing
        up=projected(up or previous.UpVector,look)or projected(previous.UpVector,look)or Vector3.yAxis
        local candidate=surfaceFrame((anchor+endpoint)*.5,look,up)
        if previousBody[i]and dt>0 then
            local blended=previousBody[i]:Lerp(candidate,1-math.exp(-bodyResponse*dt))
            look=blended.LookVector;up=blended.UpVector
            endpoint=anchor-look*spacing
        end
        frames[i]=surfaceFrame((anchor+endpoint)*.5,look,up)
        anchor=endpoint
    end
    previousBody=frames
    return frames
end
local function recordPath()
    local position=headFrame.Position
    local first=path[1]
    if not first or(position-first.position).Magnitude>.05 then
        table.insert(path,1,{position=position,up=headFrame.UpVector})
    else first.up=headFrame.UpVector end
    local length=0
    for i=2,#path do
        length+=(path[i].position-path[i-1].position).Magnitude
        if length>segments*spacing*3 then
            for j=#path,i+1,-1 do path[j]=nil end
            break
        end
    end
end
local function legDirection(frame,side,sweep)
    local angle=math.rad(legAngle+(sweep or 0))
    return frame.RightVector*side*math.cos(angle)+frame.LookVector*math.sin(angle)
end
local function legFrame(a,b,up,outward)
    local axis=(b-a).Unit
    local planeNormal=outward:Cross(up).Unit
    -- Keep ladder roll in the segment's own plane, including near-vertical legs.
    return CFrame.lookAt((a+b)*.5,b,planeNormal:Cross(axis).Unit)
end
local function solveLeg(hip,foot,outward,up)
    local delta=foot-hip
    local reach=math.clamp(delta.Magnitude,.01,ladderLength*1.98)
    local axis=delta.Magnitude>.001 and delta.Unit or -up
    local tip=hip+axis*reach
    local bend=projected(outward,axis)or projected(up,axis)or Vector3.xAxis
    local knee=(hip+tip)*.5+bend*math.sqrt(math.max(0,ladderLength^2-(reach*.5)^2))
    return knee,tip
end
local function advance(dt,p)
    local move=moveInput()
    local nextContact=contact
    local nextNormal=supportNormal
    local look=forward
    if transition then
        nextContact=transition.contact;nextNormal=transition.normal;look=transition.look
    elseif move.Magnitude>.01 then
        local direction=move.Unit
        local side=direction:Cross(supportNormal).Unit
        local candidate=contact+direction*speed*dt
        local wall=climb and surfaceProbe(contact+supportNormal*height,direction*(height+speed*dt),p,side)
        local wallPart=wall and wall.Instance
        local tallWall=not wallPart or not wallPart:IsA("BasePart")or wallPart.Size.Y>=12
        if wall and tallWall and wall.Normal:Dot(supportNormal)<.65 then
            nextContact=wall.Position;nextNormal=wall.Normal
            look=projected(direction,nextNormal)or projected(supportNormal,nextNormal)or forward
        else
            local support=surfaceProbe(candidate+supportNormal*(height+4),-supportNormal*(height+12),p,side)
            if not support and climb then
                support=surfaceProbe(candidate+direction*2-supportNormal*.3,-direction*(height+14),p,side)
            end
            if support and(climb or support.Normal.Y>.55)then
                nextContact=support.Position;nextNormal=support.Normal
                if support.Normal:Dot(supportNormal)>.94 then
                    nextNormal=supportNormal
                    local bump=(support.Position-candidate):Dot(supportNormal)
                    if math.abs(bump)<=2.5 then nextContact=candidate end
                end
                look=projected(direction,nextNormal)or forward
            end
        end
    end
    if wallSettings.enabled and nextNormal:Dot(supportNormal)<.65 then wallSettings.previous=supportNormal;wallSettings.changedAt=distance end
    supportNormal=nextNormal
    -- Keep normal changes stable at floor/wall/ledge transitions.
    local response=math.max(turnResponse,speed/(spacing*2))
    normal=normal:Lerp(nextNormal,1-math.exp(-response*dt))
    if normal.Magnitude<.01 then normal=nextNormal end;normal=normal.Unit
    contact=nextContact
    local previous=headFrame.Position
    local position=contact+supportNormal*height
    local delta=position-previous
    local travel=speed*dt
    if delta.Magnitude>travel+.001 and travel>0 then
        transition={contact=contact,normal=supportNormal,look=look}
        position=previous+delta.Unit*travel
    else transition=nil end
    local desired=surfaceFrame(position,look,normal)
    headFrame=surfaceFrame(desired.Position,headFrame.LookVector:Lerp(desired.LookVector,1-math.exp(-response*dt)),normal)
    forward=headFrame.LookVector
    local advanced=(headFrame.Position-previous).Magnitude
    distance+=advanced
    recordPath()
    return advanced
end
local function update(dt)
    assert(root and root.Parent and LocalPlayer.Character==character,"Character changed. Retry Centipede.")
    if buildingAtHome then return end
    antennaSettings.upperTime+=dt*antennaSettings.upperSpeed;antennaSettings.lowerTime+=dt*antennaSettings.lowerSpeed
    if height~=targetHeight then
        local newHeight=height+(targetHeight-height)*(1-math.exp(-12*dt))
        if math.abs(targetHeight-newHeight)<.02 then newHeight=targetHeight end
        local delta=newHeight-height;height=newHeight
        headFrame=surfaceFrame(headFrame.Position+supportNormal*delta,headFrame.LookVector,headFrame.UpVector)
        for _,point in ipairs(path)do point.position+=point.up*delta end
        for i,frame in ipairs(previousBody)do previousBody[i]=surfaceFrame(frame.Position+frame.UpVector*delta,frame.LookVector,frame.UpVector)end
    end
    hum.Jump=false
    local p=params()
    -- Bounded travel steps keep a 500-stud/s controller from skipping walls.
    local steps=math.max(1,math.ceil(speed*dt/2))
    local advanced=0
    for _=1,steps do advanced+=advance(dt/steps,p)end
    root.CFrame=headFrame;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    local body=bodyFrames(dt)
    local cycle=distance/math.max(1,stride*3)
    local moving=advanced>.001 and dt>0
    gaitMotion+=( (moving and 1 or 0)-gaitMotion)*(1-math.exp(-16*dt))
    for _,leg in ipairs(legs)do
        local frame=body[leg.index]
        local hip=frame.Position+frame.RightVector*leg.side*4+frame.UpVector*legHeight
        local phase=(cycle-(leg.index-1)/waveSpacing+(leg.side>0 and .5 or 0))%1
        local swing=math.clamp(stepTime,.1,.6)
        local lift=phase<swing and math.sin(math.pi*phase/swing)*stepHeight*gaitMotion or 0
        local sweep=math.sin(phase*math.pi*2)*gaitSweep*gaitMotion
        local outward=legDirection(frame,leg.side,sweep)
        local drop=height+legHeight-lift
        if mode=="Mini"then
            drop=math.clamp(drop,-ladderLength*.85,ladderLength*.95)
            local reach=math.sqrt(math.max(.01,ladderLength^2-drop^2))
            local tip=hip+outward*reach-frame.UpVector*drop
            leg.upper.part.CFrame=legFrame(hip,tip,frame.UpVector,outward)
        else
            local reach=ladderLength*1.6*math.cos(math.rad(kneeAngle))
            local foot=hip+outward*reach-frame.UpVector*drop
            local knee,tip=solveLeg(hip,foot,outward+frame.UpVector*.4,frame.UpVector)
            leg.upper.part.CFrame=legFrame(hip,knee,frame.UpVector,outward)
            leg.lower.part.CFrame=legFrame(knee,tip,frame.UpVector,outward)
        end
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="body"then slot.part.CFrame=body[slot.index]
        elseif slot.kind=="antenna"then
            local frame=body[slot.rear and segments or 1]
            local base,tip
            if slot.rear then
                base=frame:PointToWorldSpace(Vector3.new(slot.side*3,1,5))
                tip=frame:PointToWorldSpace(Vector3.new(slot.side*(8+math.sin(distance*.1)*.7),antennaLift,5+ladderLength*.85))
            elseif slot.lower then
                local phase=antennaSettings.lowerTime+slot.side*.8
                local pitch=math.rad(antennaSettings.lowerAngle)+math.sin(phase*.9)*.02
                local direction=Vector3.new(slot.side*(.14+math.sin(phase)*.025),math.tan(math.clamp(pitch,math.rad(-70),math.rad(75))),-1).Unit
                base=frame:PointToWorldSpace(Vector3.new(slot.side*math.min(antennaSettings.lowerSpread,math.max(.5,bodyHalfWidth-.4)),bodyHalfThickness*.6,-bodyHalfDepth*.85))
                tip=base+frame:VectorToWorldSpace(direction)*ladderLength
            else
                local phase=antennaSettings.upperTime+slot.side*1.1
                local yaw=.40+math.sin(phase)*.07
                local pitch=math.rad(antennaSettings.upperAngle)+(frontAntennaHeight-4)*.025+math.sin(phase*.83+.9)*.07
                local vertical=math.tan(math.clamp(pitch,math.rad(-70),math.rad(75)))*math.sqrt(yaw*yaw+.9*.9)
                local direction=Vector3.new(slot.side*yaw,vertical,-.9).Unit
                local spread=math.min(frontAntennaSpread,math.max(.5,bodyHalfWidth-.4))
                base=frame:PointToWorldSpace(Vector3.new(slot.side*spread,bodyHalfThickness*.8,-bodyHalfDepth*.85))
                tip=base+frame:VectorToWorldSpace(direction)*ladderLength
            end
            slot.part.CFrame=segmentFrame(base,tip,frame.UpVector)
        end
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="sparkler"then slot.part.CFrame=slot.antenna.part.CFrame*CFrame.new(0,0,-ladderLength*.5)end
    end
    ctx:followSlots(slots,dt)
end
local function add(kind,name,extra)
    local slot=extra or{};slot.kind=kind;slot.name=name;slot.part=newRigTarget(ctx,"FunalityCentipede"..kind);slot.building=true
    table.insert(slots,slot);return slot
end
local function alignLadder(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local axes={{axis=bounds.RightVector,size=size.X},{axis=bounds.UpVector,size=size.Y},{axis=bounds.LookVector,size=size.Z}}
    table.sort(axes,function(a,b)return a.size<b.size end)
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+axes[3].axis,axes[1].axis))
    ladderLength=axes[3].size
end
local function alignBody(self,toy,part,attachment)
    alignToyPanel(self,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local panel=part.CFrame*attachment.CFrame
    local axes={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
    local function halfExtent(direction)
        local total=0
        for _,axis in ipairs(axes)do total+=math.abs(axis:Dot(direction))end
        return total*.5
    end
    bodyHalfWidth=halfExtent(panel.RightVector)
    bodyHalfDepth=halfExtent(panel.LookVector)
    bodyHalfThickness=halfExtent(panel.UpVector)
end
ctx.prepareToy=function(toy)
    local function prepare(part)if part:IsA("BasePart")then ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false);ctx:property(part,"Massless",true)end end
    for _,part in ipairs(toy:GetDescendants())do prepare(part)end
    ctx:listen(toy.DescendantAdded,prepare)
end
-- Repairs use the same house inventory without moving the walking body there.
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local sparkler=name=="FireworkSparkler"
    local home=(self.ready or sparkler)and root and root.CFrame
    local args=table.pack(...)
    local wasPlot,wasInventory=self.needsPlot,self.inventoryMode
    if home and(self.needsPlot or sparkler)then buildingAtHome=true end
    local ok,toy,part=pcall(function()
        if sparkler then
            self.needsPlot=false;self.inventoryMode="outside"
            local plot=findOwnedPlot()
            if plot and root and insidePlot(plot,root)then
                local spawn=Workspace:FindFirstChild("SpawnLocation")
                assert(spawn and spawn:IsA("BasePart"),"SpawnLocation is unavailable for outdoor sparkler spawning.")
                root.CFrame=spawn.CFrame*CFrame.new(0,5,0);root.AssemblyLinearVelocity=Vector3.zero
                task.wait(.2);self:check(gen)
            end
            self:leavePlot(gen)
            self:waitToyCapacity(name,gen)
            self:checkToyCapacity(name,math.max(1,antennaSettings.sparklerRemaining))
        end
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if self.generation==gen then self.needsPlot=wasPlot;self.inventoryMode=wasInventory end
    if sparkler and ok then antennaSettings.sparklerRemaining=math.max(0,antennaSettings.sparklerRemaining-1)end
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
    table.clear(slots);table.clear(legs);table.clear(path)
    table.clear(previousBody)
    root=nil;hum=nil;character=nil;contact=nil;supportNormal=nil;headFrame=nil;transition=nil;distance=0
    ctx.ready=false;buildingAtHome=false
    gaitMotion=0;antennaSettings.upperTime=0;antennaSettings.lowerTime=0;ctx.inventoryMode=nil
    wallSettings.previous=nil;wallSettings.changedAt=nil;antennaSettings.sparklerRemaining=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Car Suit"or other.title=="Spider Legs"or other.title=="Control All"or other.title=="UFO"or other.title=="Realistic Cat"then other:stop();other:sync(false)end
    end
    root=characterRoot();character=LocalPlayer.Character;hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum,"Character is not ready.")
    local ok,enabled=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end);jumpWasEnabled=not ok or enabled
    ctx.inventoryMode=nil;ctx.needsPlot=needsHouse()
    if ctx.needsPlot then ctx:ensurePlot(gen)end
    height=targetHeight
    local hit=startingSurface(gen)
    ctx:property(hum,"PlatformStand",true);ctx:property(hum,"AutoRotate",false)
    ctx:property(hum,"JumpPower",0);ctx:property(hum,"JumpHeight",0);hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    for _,part in ipairs(character:GetDescendants())do if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end end
    contact=hit.Position;normal=hit.Normal;forward=projected(root.CFrame.LookVector,normal)or Vector3.new(0,0,-1)
    supportNormal=normal
    headFrame=surfaceFrame(contact+normal*height,forward,normal)
    for i=1,segments*2+2 do table.insert(path,{position=headFrame.Position-headFrame.LookVector*((i-1)*spacing),up=normal})end
    for i=1,segments do
        add("body","PalletLightBrown",{index=i})
        if(i-1)%legInterval==0 then
            for _,side in ipairs({-1,1})do
                local leg={index=i,side=side}
                leg.upper=add("upper","LadderLightBrown")
                if mode=="Big"then leg.lower=add("lower","LadderLightBrown")end
                table.insert(legs,leg)
            end
        end
    end
    add("antenna","LadderLightBrown",{side=-1});add("antenna","LadderLightBrown",{side=1})
    add("antenna","LadderLightBrown",{side=-1,lower=true});add("antenna","LadderLightBrown",{side=1,lower=true})
    if rearAntennae then add("antenna","LadderLightBrown",{side=-1,rear=true});add("antenna","LadderLightBrown",{side=1,rear=true})end
    local antennaSlots=table.clone(slots)
    for _,antenna in ipairs(antennaSlots)do
        if antenna.kind=="antenna"and((antenna.rear and antennaSettings.rearFireworks)or(not antenna.rear and not antenna.lower and antennaSettings.upperFireworks))then
            add("sparkler","FireworkSparkler",{antenna=antenna});antennaSettings.sparklerRemaining+=1
        end
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.kind=="body"and alignBody or(slot.name=="FireworkSparkler"and alignToyLength or alignLadder));slot.building=false
    end
    ctx.ready=true
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Centipede","Enable or Retry to rebuild the body.")end
end
local function restartEffects()
    if not(ctx.enabled or ctx.working)then return end
    ctx:stop();ctx:sync(false)
    local gen=ctx.generation
    task.defer(function()
        if not Unloaded and ctx.generation==gen then ctx:start(ctx.builder);ctx:sync(true)end
    end)
end
local function setBodyHeight(value)
    local v=tonumber(value)
    if not v or v~=v or math.abs(v)==math.huge then return end
    v=math.clamp(v,3,40)
    targetHeight=v
    if not headFrame then height=v end
end
main:AddDropdown({Name="Centipede mode",Values={"Mini","Big"},Default="Mini",Multi=false,Callback=function(v)
    if(v=="Mini"or v=="Big")and v~=mode then mode=v;rebuild()end
end})
local function slider(...)return sectionSlider(options,...)end
slider("Centipede segments",3,32,24,function(v)v=math.floor(v);if v~=segments then segments=v;rebuild()end end)
slider("Centipede segment spacing",3,14,3.5,function(v)if v~=spacing then spacing=v;rebuild()end end,1)
slider("Centipede leg interval",1,3,2,function(v)v=math.floor(v);if v~=legInterval then legInterval=v;rebuild()end end)
slider("Centipede speed",40,500,80,function(v)speed=math.clamp(v,40,500)end)
local bodyHeightControl=slider("Centipede height",3,40,8,setBodyHeight,1)
options:AddTextbox({Name="Centipede body height (studs)",Numeric=true,Placeholder="3-40 studs",Default="",Persist=false,Finished=true,Callback=function(v)
    local value=tonumber(v)
    if value and value==value and math.abs(value)<math.huge then bodyHeightControl:SetValue(math.clamp(value,3,40))end
end})
slider("Centipede leg height",-8,8,-.5,function(v)legHeight=v end,1)
slider("Centipede leg angle",-70,70,0,function(v)legAngle=v end)
slider("Centipede knee angle",-60,80,22,function(v)kneeAngle=v end)
slider("Centipede gait sweep",0,25,12,function(v)gaitSweep=v end,1)
slider("Centipede wave spacing",2,12,6,function(v)waveSpacing=v end,1)
sectionSlider(rearOptions,"Centipede antenna lift",0,12,2,function(v)antennaLift=v end,1)
sectionSlider(upperOptions,"Centipede front antenna height",0,12,4,function(v)frontAntennaHeight=v end,1)
sectionSlider(upperOptions,"Centipede upper antenna angle",-45,70,29,function(v)antennaSettings.upperAngle=v end,1)
sectionSlider(upperOptions,"Centipede front antenna spread",.5,12,5,function(v)frontAntennaSpread=v end,1)
sectionSlider(upperOptions,"Centipede upper antenna speed",0,6,1.7,function(v)antennaSettings.upperSpeed=v end,2)
upperOptions:AddToggle({Name="Centipede upper FireworkSparkler",Default=false,Callback=function(v)if v~=antennaSettings.upperFireworks then antennaSettings.upperFireworks=v;restartEffects()end end})
sectionSlider(lowerOptions,"Centipede lower antenna angle",-45,70,1,function(v)antennaSettings.lowerAngle=v end,1)
sectionSlider(lowerOptions,"Centipede lower antenna spread",.3,5,1.7,function(v)antennaSettings.lowerSpread=v end,1)
sectionSlider(lowerOptions,"Centipede lower antenna speed",0,6,1.35,function(v)antennaSettings.lowerSpeed=v end,2)
rearOptions:AddToggle({Name="Centipede rear FireworkSparkler",Default=false,Callback=function(v)if v~=antennaSettings.rearFireworks then antennaSettings.rearFireworks=v;restartEffects()end end})
rearOptions:AddToggle({Name="Centipede rear antennae",Default=true,Callback=function(v)if v~=rearAntennae then rearAntennae=v;rebuild()end end})
slider("Centipede turn response",3,20,6,function(v)turnResponse=v end,1)
slider("Centipede body response",3,25,18,function(v)bodyResponse=v end,1)
slider("Centipede step time",.1,.6,.4,function(v)stepTime=v end,2)
slider("Centipede step lift",0,20,3,function(v)stepHeight=v end,1)
options:AddToggle({Name="Centipede wall climbing",Default=true,Callback=function(v)climb=v end})
options:AddToggle({Name="Fix wall",Default=true,Callback=function(v)wallSettings.enabled=v;wallSettings.previous=nil;wallSettings.changedAt=nil end})
main:AddParagraph({Name="Movement",Content="Default: 24-section Mini, 12 leg pairs, two front antenna pairs and rear antennae; builds in a house. Upper/lower sections independently set antenna angle, spread and motion speed (0 freezes that pair). Upper/rear FireworkSparkler toggles mount two sparklers per pair and rebuild an active Centipede automatically. Each sparkler needs 20 inventory points and spawns outdoors. Fix wall stabilizes wall direction, ignores brief reverse surface hits and checks beside seams; on vertical walls W climbs and S descends. Close the menu for movement. Toys and small bumps are ignored. Jump is disabled; Stop restores normal movement."})
end
initializeCentipede()
end
