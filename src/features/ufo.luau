do
local tab=Window:DrawTab({Name="UFO",Icon="orbit"})
local main=tab:AddSection({Name="UFO",Position="left"})
local options=tab:AddSection({Name="Flight and hull",Position="right"})
local ctx=Rig.new("UFO",main);ctx.followOwnedSlots=true
local input=game:GetService("UserInputService")
local speed,radius=45,12
local autoBoard,prepareBarrier=false,true
local flightEnabled=false
local trailEnabled,trailCount,trailSpacing=true,4,1
local slots={}
local seat,drivePart,drivePosition,driveOrientation,desired,yaw
local driveToSeat=CFrame.new()
local history={}
local clock=0
local buildHome,buildCharacter
local ownerTimer=0
local controlsModule
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts")
    local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then controlsModule=require(module):GetControls()end
end)
local function humanoid()
    return LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
end
local function piloting()
    local hum=humanoid()
    return hum and seat and hum.SeatPart==seat and seat.Occupant==hum
end
-- Streamed hull parts must not collide with the tractor during assembly.
ctx.prepareToy=function(toy)
    local function prepare(part)
        if part:IsA("BasePart")then
            ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false)
        end
    end
    for _,part in ipairs(toy:GetDescendants())do prepare(part)end
    ctx:listen(toy.DescendantAdded,prepare)
end
-- Each toy uses its proper inventory. Repairs temporarily park the ship and
-- restore the pilot after the server has spawned and granted the replacement.
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    local character=LocalPlayer.Character
    local seated=self.ready and piloting()
    if seated then local hum=humanoid();hum.Sit=false;task.wait(.1);self:check(gen)end
    local args=table.pack(...)
    local ok,toy,part=pcall(function()
        self.inventoryMode=name=="FireworkSparkler"and"outside"or nil
        if self.inventoryMode=="outside"then self:leavePlot(gen)else self:ensurePlot(gen)end
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if home and self:active(gen)and character==LocalPlayer.Character and root and root.Parent then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
        if seated and seat and seat.Parent then seat:Sit(humanoid())end
    end
    if not ok then error(toy,0)end
    return toy,part
end
local function board(gen)
    ctx:check(gen)
    assert(seat and seat.Parent,"Build the UFO first.")
    local hum,root=humanoid(),characterRoot()
    assert(hum and root,"Character is unavailable.")
    assert(not seat.Occupant or seat.Occupant==hum,"The pilot seat is occupied.")
    root.CFrame=seat.CFrame*CFrame.new(0,2,0)
    root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat
        ctx:check(gen)
        if piloting()then return end
        seat:Sit(hum);task.wait(.15)
    until os.clock()>deadline
    assert(piloting(),"The server did not seat the pilot. Use Board UFO to retry; the UFO remains built.")
end
local function alignGlass(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local candidates={
        {axis=-Vector3.zAxis,right=Vector3.xAxis,up=Vector3.yAxis,depth=size.Z,width=size.X,height=size.Y},
        {axis=Vector3.zAxis,right=Vector3.xAxis,up=Vector3.yAxis,depth=size.Z,width=size.X,height=size.Y},
        {axis=Vector3.yAxis,right=Vector3.xAxis,up=Vector3.zAxis,depth=size.Y,width=size.X,height=size.Z},
        {axis=-Vector3.yAxis,right=Vector3.xAxis,up=Vector3.zAxis,depth=size.Y,width=size.X,height=size.Z},
        {axis=Vector3.xAxis,right=Vector3.zAxis,up=Vector3.yAxis,depth=size.X,width=size.Z,height=size.Y},
        {axis=-Vector3.xAxis,right=Vector3.zAxis,up=Vector3.yAxis,depth=size.X,width=size.Z,height=size.Y},
    }
    local pieces={}
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and piece.Transparency<.99 then
            ctx:property(piece,"CanQuery",true);table.insert(pieces,piece)
        end
    end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances=pieces;params.IgnoreWater=true
    local opening,best=nil,-1
    for _,candidate in ipairs(candidates)do
        local empty=0
        for _,x in ipairs({-.24,0,.24})do for _,y in ipairs({-.24,0,.24})do
            local origin=bounds:PointToWorldSpace(candidate.right*(candidate.width*x)+candidate.up*(candidate.height*y))
            local direction=bounds:VectorToWorldSpace(candidate.axis)*(candidate.depth*.5+.2)
            if not Workspace:Raycast(origin,direction,params)then empty+=1 end
        end end
        if empty>best then best=empty;opening=candidate.axis end
    end
    local direction=bounds:VectorToWorldSpace(opening or -Vector3.zAxis)
    local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+direction,up))
end
local function alignLamp(_,toy,part,attachment)
    local light=toy:FindFirstChildWhichIsA("SpotLight",true)
    local emitter=light and light.Parent and light.Parent:IsA("BasePart")and light.Parent or part
    local directions={
        [Enum.NormalId.Top]=Vector3.yAxis,[Enum.NormalId.Bottom]=-Vector3.yAxis,
        [Enum.NormalId.Front]=-Vector3.zAxis,[Enum.NormalId.Back]=Vector3.zAxis,
        [Enum.NormalId.Left]=-Vector3.xAxis,[Enum.NormalId.Right]=Vector3.xAxis,
    }
    local axis=light and directions[light.Face]or Vector3.yAxis
    local direction=emitter.CFrame:VectorToWorldSpace(axis)
    local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(emitter.Position,emitter.Position+direction,up))
    if light then
        ctx:property(light,"Enabled",true)
    else
        local fallback=ctx:resource(Instance.new("SpotLight",part))
        fallback.Name="FunalityUFOLight";fallback.Face=Enum.NormalId.Top
        fallback.Color=Color3.fromRGB(40,255,40);fallback.Angle=80;fallback.Range=55;fallback.Brightness=3
    end
end
local function update(dt)
    assert(seat and seat.Parent and drivePart and drivePart.Parent,"The UFO tractor was removed. Use Retry UFO.")
    ownerTimer+=dt
    if ownerTimer>=.4 then ownerTimer=0;if not isOwner(drivePart)then askOwner(drivePart,true)end end
    local owned=isOwner(drivePart)
    local flying=ctx.ready and flightEnabled and piloting()and not ctx.repairing
    if ctx.wasFlying and not flying then
        desired=drivePart.Position;yaw=drivePart.CFrame.Rotation
    end
    if flying then
        local camera=Workspace.CurrentCamera
        if camera and Window.Toggle==false and not PointerState.editing and not input:GetFocusedTextBox()then
            local direction=Vector3.zero
            local function down(key)return input:IsKeyDown(key)end
            if down(Enum.KeyCode.W)then direction+=camera.CFrame.LookVector end
            if down(Enum.KeyCode.S)then direction-=camera.CFrame.LookVector end
            if down(Enum.KeyCode.D)then direction+=camera.CFrame.RightVector end
            if down(Enum.KeyCode.A)then direction-=camera.CFrame.RightVector end
            if down(Enum.KeyCode.Space)then direction+=Vector3.yAxis end
            if down(Enum.KeyCode.LeftControl)or down(Enum.KeyCode.LeftShift)then direction-=Vector3.yAxis end
            if input.TouchEnabled and controlsModule then
                local move=controlsModule:GetMoveVector()
                direction+=camera.CFrame.RightVector*move.X-camera.CFrame.LookVector*move.Z
                local hum=humanoid();if hum and hum.Jump then direction+=Vector3.yAxis end
            end
            if direction.Magnitude>1 then direction=direction.Unit end
            if owned then desired+=direction*speed*dt end
            local forward=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
            if forward.Magnitude>.01 then yaw=CFrame.lookAt(Vector3.zero,forward.Unit)*driveToSeat.Rotation:Inverse()end
        end
    end
    ctx.wasFlying=flying
    if not owned then desired=drivePart.Position end
    drivePosition.Position=desired
    driveOrientation.CFrame=driveOrientation.CFrame:Lerp(yaw,1-math.exp(-9*dt))
    drivePosition.Enabled=owned and flying
    driveOrientation.Enabled=owned and flying
    if owned and not flying then
        -- No actuator drift while building, parked, unseated or flight is off.
        drivePart.CFrame=CFrame.new(desired)*yaw
        drivePart.AssemblyLinearVelocity=Vector3.zero;drivePart.AssemblyAngularVelocity=Vector3.zero
    end
    local forward=Vector3.new(seat.CFrame.LookVector.X,0,seat.CFrame.LookVector.Z)
    local base=CFrame.new(seat.Position)*(forward.Magnitude>.01 and CFrame.lookAt(Vector3.zero,forward.Unit)or yaw)
    clock+=dt
    if #history==0 or clock-history[#history].time>=.04 then
        table.insert(history,{time=clock,frame=base})
        while #history>2 and clock-history[2].time>5 do table.remove(history,1)end
    end
    local function trailFrame(index)
        local time=clock-index*.12*trailSpacing
        local sample=history[1].frame
        for i=2,#history do
            local a,b=history[i-1],history[i]
            if b.time>=time then
                sample=a.frame:Lerp(b.frame,math.clamp((time-a.time)/math.max(.0001,b.time-a.time),0,1));break
            end
            sample=b.frame
        end
        return sample*CFrame.new(0,-2.8,4+index*.8*trailSpacing)*CFrame.Angles(math.pi/2,0,0)
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="rim"then
            local radial=Vector3.new(math.cos(slot.angle),0,math.sin(slot.angle))
            local right=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            local normal=(Vector3.yAxis+radial*.3).Unit
            slot.part.CFrame=base*CFrame.fromMatrix(radial*radius+Vector3.new(0,-3.5,0),right,normal,right:Cross(normal))
        elseif slot.kind=="upper"then
            local radial=Vector3.new(math.cos(slot.angle),0,math.sin(slot.angle))
            local right=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            local normal=(Vector3.yAxis+radial*.6).Unit
            slot.part.CFrame=base*CFrame.fromMatrix(radial*(radius*.48)+Vector3.new(0,-1.7,0),right,normal,right:Cross(normal))
        elseif slot.kind=="glass"then slot.part.CFrame=base*CFrame.new(0,1.5,0)*CFrame.Angles(-math.pi/2,0,0)
        elseif slot.kind=="lamp"then slot.part.CFrame=base*CFrame.new(0,-5.7,0)*CFrame.Angles(-math.pi/2,0,0)
        elseif slot.kind=="spark"then slot.part.CFrame=trailFrame(slot.index)
        else slot.part.CFrame=base*CFrame.new(0,-3.5,0)end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()
    local hum=humanoid()
    if hum and seat and hum.SeatPart==seat then hum.Sit=false;hum.Jump=true end
    if buildHome and buildCharacter==LocalPlayer.Character then
        local root=characterRoot();if root then root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero end
    end
    table.clear(slots);table.clear(history);clock=0
    buildHome=nil;buildCharacter=nil;seat=nil;drivePart=nil;ctx.wasFlying=false;ctx.ready=false
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Car Suit"or other.title=="Control All"or other.title=="Spider Legs"or other.title=="Centipede"then other:stop();other:sync(false)end
    end
    if prepareBarrier then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    local root=characterRoot();assert(root,"Character is unavailable.")
    buildHome=root.CFrame;buildCharacter=LocalPlayer.Character
    local tractor=ctx:takeToy("TractorGreen",gen,true,root.CFrame*CFrame.new(0,6,-8))
    seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)or tractor:FindFirstChildWhichIsA("Seat",true)
    assert(seat,"TractorGreen has no pilot seat.")
    drivePart=seat.AssemblyRootPart or seat
    ctx:claim(drivePart,gen)
    for _,part in ipairs(tractor:GetDescendants())do
        if part:IsA("BasePart")then ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false)end
    end
    local attachment=ctx:resource(Instance.new("Attachment",drivePart));attachment.Name="FunalityUFOFlight"
    drivePosition=ctx:resource(Instance.new("AlignPosition",drivePart))
    drivePosition.Name="FunalityUFOHover";drivePosition.Mode=Enum.PositionAlignmentMode.OneAttachment
    drivePosition.Attachment0=attachment;drivePosition.MaxForce=1e9;drivePosition.MaxVelocity=150
    drivePosition.Responsiveness=35;drivePosition.ApplyAtCenterOfMass=true
    driveOrientation=ctx:resource(Instance.new("AlignOrientation",drivePart))
    driveOrientation.Name="FunalityUFOUpright";driveOrientation.Mode=Enum.OrientationAlignmentMode.OneAttachment
    driveOrientation.Attachment0=attachment;driveOrientation.MaxTorque=1e9;driveOrientation.MaxAngularVelocity=15;driveOrientation.Responsiveness=25
    driveToSeat=drivePart.CFrame:ToObjectSpace(seat.CFrame)
    desired=drivePart.Position;yaw=drivePart.CFrame.Rotation;driveOrientation.CFrame=yaw
    for i=1,12 do table.insert(slots,{kind="rim",angle=(i-1)/12*math.pi*2,part=newRigTarget(ctx,"FunalityUFORim"),building=true})end
    for i=1,8 do table.insert(slots,{kind="upper",angle=(i-1)/8*math.pi*2,part=newRigTarget(ctx,"FunalityUFOUpper"),building=true})end
    for _,kind in ipairs({"floor","glass","lamp"})do table.insert(slots,{kind=kind,part=newRigTarget(ctx,"FunalityUFO"..kind),building=true})end
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building hull "..i.."/"..#slots)
        local toy=slot.kind=="glass"and"GlassBoxGray"or(slot.kind=="lamp"and"SpotlightGreen"or"PalletLightBrown")
        ctx:attach(slot,toy,gen,slot.kind=="glass"and alignGlass or(slot.kind=="lamp"and alignLamp or alignToyPanel))
        slot.building=false
    end
    if trailEnabled then
        ctx.inventoryMode="outside"
        local ok,total=pcall(function()return ctx:fitToyCount("FireworkSparkler",trailCount,1)end)
        if ok then
            for i=1,total do
                local slot={kind="spark",index=i,part=newRigTarget(ctx,"FunalityUFOSparkler"),building=true}
                table.insert(slots,slot);update(0)
                ctx:statusText("adding trail sparkler "..i.."/"..total)
                ctx:attach(slot,"FireworkSparkler",gen,alignPartLength)
                slot.building=false
            end
        else notify("UFO","Hull is ready; sparkler trail skipped: "..tostring(total))end
    end
    ctx:check(gen)
    if buildCharacter==LocalPlayer.Character and root.Parent then root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero end
    buildHome=nil;buildCharacter=nil
    ctx.ready=true
    ctx:watchSlots(slots)
    if autoBoard then
        local ok,err=pcall(board,gen)
        if not ok and ctx:active(gen)then notify("UFO",tostring(err))end
    end
end)
main:AddButton({Name="Board UFO",Callback=function()
    if not ctx.enabled or ctx.working then notify("UFO","Wait until the UFO is built.");return end
    local gen=ctx.generation
    task.spawn(function()local ok,err=pcall(board,gen);if not ok and ctx:active(gen)then notify("UFO",tostring(err))end end)
end})
main:AddButton({Name="Exit UFO",Callback=function()local hum=humanoid();if hum and piloting()then hum.Sit=false;hum.Jump=true end end})
options:AddToggle({Name="UFO flight enabled",Default=false,Callback=function(v)flightEnabled=v end})
options:AddToggle({Name="UFO auto board",Default=false,Callback=function(v)autoBoard=v end})
options:AddToggle({Name="Prepare house barrier for flight",Default=true,Callback=function(v)prepareBarrier=v end})
sectionSlider(options,"UFO flight speed",5,120,45,function(v)speed=v end)
sectionSlider(options,"UFO radius",9,18,12,function(v)radius=v end,1)
local function rebuildTrail()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("UFO","Use Enable or Retry UFO to rebuild its sparkler trail.")end
end
options:AddToggle({Name="UFO sparkler trail",Default=true,Callback=function(v)if v~=trailEnabled then trailEnabled=v;rebuildTrail()end end})
sectionSlider(options,"UFO trail items",1,12,4,function(v)v=math.floor(v);if v~=trailCount then trailCount=v;rebuildTrail()end end)
sectionSlider(options,"UFO trail spacing",.3,3,1,function(v)trailSpacing=v end,1)
main:AddParagraph({Name="Pilot controls",Content="Builds parked in a house; auto board and flight are off by default. Use Board UFO, enable UFO flight enabled, then close the menu. WASD to fly, Space up, Ctrl/Shift down. Flight off or leaving the seat parks the UFO. The glass opening faces down. Real FireworkSparkler toys form a path behind the ship; their count fits remaining capacity. Trail/count changes require Retry."})
end
