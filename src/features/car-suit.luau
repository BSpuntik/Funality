do
local function initializeCarSuit()
local tab=Window:DrawTab({Name="Car Suit",Icon="car"})
local main=tab:AddSection({Name="Car Suit",Position="left"})
local options=tab:AddSection({Name="Tractor and body",Position="right"})
local ctx=Rig.new("Car Suit",main);ctx.needsPlot=true;ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true
ctx.followMaxLinearVelocity=70;ctx.followMaxAngularVelocity=5
local slots,holds={},{}
local tractor,seat,drivePart,driveRay
local driveEnabled=true
local driveSteer=0
local driving=false
local driveOwnerClock=0
local input=game:GetService("UserInputService")
local playerControls
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts")
    local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then playerControls=require(module):GetControls()end
end)
local buildPose,buildHome,buildCharacter
local tractorOffsets={}
local toyPoses=setmetatable({},{__mode="k"})
local unit=2
local wheelDrop=.55
local autoBoard=true
local nativeSpeed=30
local wheelPhase=0
local wheelRadius=math.sqrt(4.25)*2
local groundY=-5.5
local lastPosition,lastLook
local steering=0
local tokens,cursor=0,0
local function hum()return LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")end
local function piloting()local h=hum();return h and seat and h.SeatPart==seat and seat.Occupant==h end
local function bodyFrame()return seat.CFrame end
local function shellFrame(frame)return CFrame.new((frame.Position+Vector3.new(0,wheelDrop,0))*unit)*frame.Rotation end
local function layout()
    local result={}
    local function rod(role,center,direction,normal)
        table.insert(result,{role=role,frame=segmentFrame(center-direction.Unit*2,center+direction.Unit*2,normal or Vector3.yAxis)})
    end
    -- Landmarks read from the reference: narrow body, short roof/deck,
    -- long convex nose, and inset wheels under the windscreen/rear quarters.
    for _,side in ipairs({-1,1})do
        for _,y in ipairs({-1.1,-.1,.9,1.5})do rod("side",Vector3.new(side*3.3,y,-.2),Vector3.zAxis,Vector3.xAxis*side)end
        rod("window sill",Vector3.new(side*3.3,2,0),Vector3.zAxis,Vector3.xAxis*side)
        for _,z in ipairs({-4.2,3.8})do rod("fender",Vector3.new(side*3.3,1.2,z),Vector3.zAxis,Vector3.xAxis*side)end
        rod("quarter panel",Vector3.new(side*3.3,.5,6),Vector3.yAxis,Vector3.xAxis*side)
        for _,y in ipairs({-1.1,0})do rod("nose skirt",Vector3.new(side*3.2,y,-7.7),Vector3.zAxis,Vector3.xAxis*side)end
        -- Two tangent panels per layer close the curved shoulders, not upright posts.
        for _,t in ipairs({.3,.95})do for layer=0,1 do
            local center=Vector3.new(side*3.2,-1.1+3.1*math.cos(t)-layer,-5.6-4.6*math.sin(t))
            local tangent=Vector3.new(0,-3.1*math.sin(t),-4.6*math.cos(t))
            rod("nose shoulder",center,tangent,Vector3.xAxis*side)
        end end
    end
    -- Successive outward normals form a convex quarter-ellipse in side view.
    -- This replaces the old constant-slope slab and stacked bumper steps.
    for band=0,7 do
        local t=band*.2
        local normal=Vector3.new(0,math.cos(t)/3.1,-math.sin(t)/4.6).Unit
        rod("rounded nose",Vector3.new(0,-1.1+3.1*math.cos(t),-5.6-4.6*math.sin(t)),Vector3.xAxis,normal)
    end
    for _,side in ipairs({-1,1})do for _,t in ipairs({.3,.95})do
        local tangent=Vector3.new(0,-3.1*math.sin(t),-4.6*math.cos(t))
        local outward=Vector3.new(side*.55,math.cos(t)*.83/3.1,-math.sin(t)*.83/4.6)
        rod("nose crown",Vector3.new(side*2.4,-1.5+3.1*math.cos(t),-5.6-4.6*math.sin(t)),tangent,outward)
    end end
    for x=-2.5,2.5,1 do rod("hood",Vector3.new(x,1.85,-3.7),Vector3.zAxis,Vector3.yAxis)end
    for _,side in ipairs({-1,1})do
        rod("chin",Vector3.new(side*1.2,-1.7,-10.05),Vector3.xAxis,Vector3.new(0,-.45,-1))
        for _,z in ipairs({4,5,6})do rod("trunk",Vector3.new(side*1.2,1.8,z),Vector3.xAxis)end
        for _,y in ipairs({-.7,.3})do rod("rear",Vector3.new(side*1.2,y,6.6),Vector3.xAxis,Vector3.zAxis)end
        for z=-.3,2.7,1 do rod("roof",Vector3.new(side*1.2,4.4,z),Vector3.xAxis,Vector3.yAxis)end
        for _,front in ipairs({true,false})do
            local top=Vector3.new(side*2.8,4.4,front and -.8 or 3.2)
            local down=Vector3.new(side*.12,front and -.77 or -.94,front and -.627 or .32).Unit
            rod(front and "A pillar"or"C pillar",top+down*2,down,Vector3.new(side*.65,.35,front and -.6 or .6))
        end
        for _,front in ipairs({true,false})do for spoke=0,5 do
            local angle=spoke*math.pi/6
            local center=Vector3.new(side*3.1,-.69,front and -4.2 or 3.8)
            local direction=Vector3.new(0,math.cos(angle),math.sin(angle))
            table.insert(result,{role="wheel",side=side,front=front,spoke=angle,
                frame=segmentFrame(center-direction*2,center+direction*2,Vector3.xAxis*side)})
        end end
    end
    return result
end
local shape=layout()
assert(#shape==94,"Unexpected Car Suit hull budget.")
local function owned(part)
    local fn=RuntimeEnvironment.isnetworkowner
    if type(fn)=="function"then local ok,v=pcall(fn,part);if ok then return v end end
    return part and part.Parent and not part.Anchored and part.ReceiveAge==0
end
function ctx:ownsPhysics(part)return owned(part)end
ctx.prepareToy=function(toy)
    if toy.Name~="TetracubeI"then return end
    local pivot=toyRoot(toy)
    local pose={origin=pivot.CFrame,offsets={}};toyPoses[toy]=pose
    local function prepare(object)
        if object.Name:sub(1,15)=="FunalityCarHold"then return end
        if object:IsA("BasePart")then
            pose.offsets[object]=pose.origin:ToObjectSpace(object.CFrame)
            ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false);ctx:property(object,"Massless",true)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("BodyVelocity")or object:IsA("BodyPosition")then ctx:property(object,"MaxForce",Vector3.zero)end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local function clearHolds(slot)
    for i=#holds,1,-1 do if holds[i].slot==slot then table.remove(holds,i)end end
    for _,object in ipairs(slot.holdResources or{})do
        object:Destroy();local i=table.find(ctx.resources,object);if i then table.remove(ctx.resources,i)end
    end
    slot.holdResources={}
end
local function resource(slot,class,parent)
    local object=ctx:resource(Instance.new(class));object.Name="FunalityCarHold"..class
    table.insert(slot.holdResources,object);object.Parent=parent;return object
end
local function bindHolds(slot,gen)
    clearHolds(slot)
    local seen={}
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local pieces={slot.controlled}
    for _,piece in ipairs(slot.toy:GetDescendants())do if piece:IsA("BasePart")then table.insert(pieces,piece)end end
    for _,piece in ipairs(pieces)do
        local assembly=piece.AssemblyRootPart or piece
        if seen[assembly]or not assembly.Parent then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            ctx:claim(assembly,gen)
            local att=resource(slot,"Attachment",assembly)
            local target=resource(slot,"Attachment",slot.part)
            target.CFrame=slot.target.CFrame*slot.attachment.CFrame:Inverse()*(toyPoses[slot.toy].offsets[assembly]or CFrame.new())
            local ap=resource(slot,"AlignPosition",assembly);ap.Mode=Enum.PositionAlignmentMode.TwoAttachment
            ap.Attachment0=att;ap.Attachment1=target;ap.MaxForce=4000000;ap.MaxVelocity=70;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
            local ao=resource(slot,"AlignOrientation",assembly);ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment
            ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000;ao.Responsiveness=200
            hold={part=slot.part,controlled=assembly,attachment=att,target=target,position=ap,orientation=ao}
        end
        hold.position.Enabled=true;hold.position.RigidityEnabled=true;hold.orientation.Enabled=true;hold.orientation.RigidityEnabled=true
        local attachment=resource(slot,"Attachment",assembly)
        local gravity=resource(slot,"VectorForce",assembly);gravity.Attachment0=attachment;gravity.RelativeTo=Enum.ActuatorRelativeTo.World
        gravity.ApplyAtCenterOfMass=true;gravity.Force=Vector3.new(0,assembly.AssemblyMass*Workspace.Gravity,0);gravity.Enabled=true
        hold.gravity=gravity;hold.assembly=assembly;hold.slot=slot;table.insert(holds,hold)
    end
end
local function alignCube(slot,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local vectors={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
    local length=vectors[1]
    for i=2,3 do if vectors[i].Magnitude>length.Magnitude then length=vectors[i]end end
    -- The sculpted front face belongs on target.UpVector; the previous length-only
    -- alignment put a smooth side outward and erased the reference's cube pattern.
    local front=bounds.LookVector
    if math.abs(front:Dot(length.Unit))>.9 then front=bounds.RightVector end
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+length.Unit,front))
    local axes={size.X,size.Y,size.Z};table.sort(axes)
    assert(axes[1]>.05 and axes[3]>axes[2]*2,"TetracubeI dimensions are unavailable or not rod-shaped.")
    if not ctx.measured then
        -- The native toy is a four-cube rod: keep its real size rather than resizing it.
        unit=axes[3]/4;wheelRadius=math.sqrt((axes[3]*.5)^2+(axes[2]*.5)^2);ctx.measured=true
        for _,s in ipairs(slots)do s.part.CFrame=bodyFrame()*shellFrame(s.localFrame) end
    end
end
local attach=ctx.attach
ctx.attach=function(self,slot,name,gen,...)
    clearHolds(slot);attach(self,slot,name,gen,...)
    slot.controlled.CFrame=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
    slot.controlled.AssemblyLinearVelocity=Vector3.zero;slot.controlled.AssemblyAngularVelocity=Vector3.zero
    bindHolds(slot,gen)
end
local function board(gen)
    ctx:check(gen);assert(ctx.ready and seat and seat.Parent,"Build Car Suit first.")
    local h,root=hum(),characterRoot();assert(h and root,"Character is unavailable.")
    assert(not seat.Occupant or seat.Occupant==h,"The tractor is occupied.")
    root.CFrame=seat.CFrame*CFrame.new(0,2,0);root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat ctx:check(gen);if piloting()then return end;seat:Sit(h);task.wait(.15)until os.clock()>deadline
    assert(piloting(),"The server did not seat the driver. Use Board Car Suit; the body remains built.")
end
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot();local home=self.ready and root and root.CFrame
    local character=LocalPlayer.Character;local wasSeated=self.ready and piloting()
    local args=table.pack(...)
    local ok,toy,part=pcall(function()return takeToy(self,name,gen,table.unpack(args,1,args.n))end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
        if wasSeated and seat and seat.Parent then seat:Sit(hum())end
    end
    if not ok then error(toy,0)end;return toy,part
end
local function driveInput()
    if not piloting()or Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox()then return 0,0 end
    local function down(key)return input:IsKeyDown(key)end
    local forward=down(Enum.KeyCode.W)or down(Enum.KeyCode.Up)
    local backward=down(Enum.KeyCode.S)or down(Enum.KeyCode.Down)
    local left=down(Enum.KeyCode.A)or down(Enum.KeyCode.Left)
    local right=down(Enum.KeyCode.D)or down(Enum.KeyCode.Right)
    if forward or backward or left or right then return(forward and 1 or 0)-(backward and 1 or 0),(right and 1 or 0)-(left and 1 or 0)end
    if playerControls then
        local ok,move=pcall(function()return playerControls:GetMoveVector()end)
        if ok and move.Magnitude>.01 then return math.clamp(-move.Z,-1,1),math.clamp(move.X,-1,1)end
    end
    return tonumber(seat.ThrottleFloat)or tonumber(seat.Throttle)or 0,tonumber(seat.SteerFloat)or tonumber(seat.Steer)or 0
end
local function updateDrive(dt)
    if not ctx.ready or not driveEnabled or not drivePart or not drivePart.Parent then driveSteer=0;return end
    local throttle,steer=driveInput()
    driveSteer=steer
    local seated=piloting()
    driveOwnerClock+=dt
    if seated and driveOwnerClock>=.4 then
        driveOwnerClock=0
        if not owned(drivePart)then askOwner(drivePart,true)end
    end
    if not owned(drivePart)then return end
    if not seated and not driving then return end
    local reach=math.abs(groundY)+2
    local hit=Workspace:Raycast(seat.Position+Vector3.new(0,.5,0),Vector3.new(0,-reach,0),driveRay)
    if not hit or hit.Normal.Y<.45 then return end
    local look=Vector3.new(seat.CFrame.LookVector.X,0,seat.CFrame.LookVector.Z)
    if look.Magnitude<.01 then return end
    look=look.Unit
    local velocity=drivePart.AssemblyLinearVelocity
    local planar=Vector3.new(velocity.X,0,velocity.Z)
    local speed=planar:Dot(look)
    local wanted=seated and throttle*nativeSpeed*(throttle<0 and .55 or 1)or 0
    local acceleration=(throttle==0 or speed*wanted<0)and 85 or 60
    local nextSpeed=speed+math.clamp(wanted-speed,-acceleration*dt,acceleration*dt)
    local lateral=(planar-look*speed)*math.exp(-10*dt)
    local nextVelocity=look*nextSpeed+lateral
    -- Preserve gravity/jumps and native contacts; no CFrame driving or vertical lift.
    drivePart.AssemblyLinearVelocity=Vector3.new(nextVelocity.X,velocity.Y,nextVelocity.Z)
    local angular=drivePart.AssemblyAngularVelocity
    local yaw=-steer*1.3*math.clamp(math.abs(nextSpeed)/8,0,1)*(nextSpeed<0 and -1 or 1)
    drivePart.AssemblyAngularVelocity=Vector3.new(angular.X,angular.Y+(yaw-angular.Y)*(1-math.exp(-9*dt)),angular.Z)
    driving=seated or nextVelocity.Magnitude>.1
end
local function update(dt)
    assert(tractor and tractor.Parent and seat and seat.Parent,"The Car Suit tractor was removed. Use Retry Car Suit.")
    if not ctx.ready then
        for part,offset in pairs(tractorOffsets)do if part.Parent then part.CFrame=buildPose*offset;part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero end end
    end
    updateDrive(dt)
    local basis=bodyFrame()
    if ctx.ready and lastPosition and dt>0 then
        local delta=basis.Position-lastPosition
        local direction=lastLook+basis.LookVector
        if direction.Magnitude<.01 then direction=basis.LookVector end
        -- Ignore long teleports; genuine forward/reverse displacement drives rolling.
        if delta.Magnitude<math.max(10,nativeSpeed*dt*3)then wheelPhase=(wheelPhase-delta:Dot(direction.Unit)/wheelRadius)%(math.pi*2)end
    end
    lastPosition=basis.Position;lastLook=basis.LookVector
    local steer=driveEnabled and driveSteer or(tonumber(seat.SteerFloat)or tonumber(seat.Steer)or 0)
    steering+=(math.clamp(steer,-1,1)*.35-steering)*(1-math.exp(-9*dt))
    for _,slot in ipairs(slots)do
        if slot.role=="wheel"then
            local center=Vector3.new(slot.side*3.1*unit,groundY+wheelRadius,slot.front and -4.2*unit or 3.8*unit)
            local rotation=CFrame.Angles(0,slot.front and steering or 0,0)*CFrame.Angles(wheelPhase,0,0)
            local direction=rotation:VectorToWorldSpace(Vector3.new(0,math.cos(slot.spoke),math.sin(slot.spoke)))
            local up=rotation:VectorToWorldSpace(Vector3.xAxis*slot.side)
            slot.part.CFrame=basis*segmentFrame(center-direction*unit*2,center+direction*unit*2,up)
        else slot.part.CFrame=basis*shellFrame(slot.localFrame) end
    end
    tokens=math.min(3,tokens+dt*12)
    while tokens>=1 and #holds>0 do
        cursor=cursor%#holds+1;local hold=holds[cursor]
        if hold.controlled.Parent then askOwner(hold.controlled,true)end;tokens-=1
    end
    for _,hold in ipairs(holds)do if hold.gravity.Parent and hold.assembly.Parent then hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)end end
    ctx:followSlots(holds,dt)
end
ctx.onStop=function()
    local h=hum();if h and piloting()then h.Sit=false;h.Jump=true end
    if buildHome and buildCharacter==LocalPlayer.Character then local root=characterRoot();if root then root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero end end
    table.clear(slots);table.clear(holds);table.clear(tractorOffsets);table.clear(toyPoses)
    tractor=nil;seat=nil;drivePart=nil;driveRay=nil;driveSteer=0;driving=false;driveOwnerClock=0;ctx.ready=false;ctx.measured=false;buildHome=nil;buildPose=nil;buildCharacter=nil;tokens=0;cursor=0;wheelPhase=0;lastPosition=nil;lastLook=nil;steering=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="UFO"or other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Realistic Cat"or other.title=="Mech Suit"or other.title=="Control All"then other:stop();other:sync(false)end
    end
    ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
    local folder=Workspace.PlotItems:FindFirstChild(ctx.plot.Name)
    local used=15
    for _,toy in ipairs(folder:GetChildren())do if toy:IsA("Model")or toy:IsA("BasePart")then used+=toy.Name=="TractorGreen"and 10 or 5 end end
    assert(used+10+#shape*5<=600,"Car Suit needs 480 house points plus existing toys/reserve. Clear house toys, then Retry.")
    local root=characterRoot();assert(root,"Character is unavailable.")
    buildHome=root.CFrame;buildCharacter=LocalPlayer.Character
    tractor=ctx:takeToy("TractorGreen",gen,true,root.CFrame*CFrame.new(0,3,-8))
    seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)
    assert(seat,"TractorGreen has no VehicleSeat.")
    drivePart=seat.AssemblyRootPart or seat
    ctx:claim(drivePart,gen)
    ctx:property(seat,"MaxSpeed",nativeSpeed)
    local filter={tractor}
    for _,p in ipairs(Players:GetPlayers())do if p.Character then table.insert(filter,p.Character)end end
    for _,folder in ipairs(Workspace:GetChildren())do if folder.Name=="PlotItems"or folder.Name:match("SpawnedInToys$")then table.insert(filter,folder)end end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=filter;params.RespectCanCollide=true
    driveRay=params
    local support=Workspace:Raycast(seat.Position+Vector3.new(0,8,0),Vector3.new(0,-256,0),params)
    assert(support and support.Normal.Y>.65,"No supporting ground for the tractor. Move onto the map and Retry Car Suit.")
    local bottom=math.huge
    for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")and part.CanCollide and part.Transparency<.99 then
        local frame,size=part.CFrame,part.Size
        local half=(math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y+math.abs(frame.LookVector.Y)*size.Z)*.5
        bottom=math.min(bottom,part.Position.Y-half)
    end end
    assert(bottom<math.huge,"The tractor has no physical ground-contact parts.")
    tractor:PivotTo(CFrame.new(0,support.Position.Y+.15-bottom,0)*tractor:GetPivot())
    groundY=seat.CFrame:PointToObjectSpace(Vector3.new(seat.Position.X,support.Position.Y+.15,seat.Position.Z)).Y
    buildPose=tractor:GetPivot()
    for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")then tractorOffsets[part]=buildPose:ToObjectSpace(part.CFrame)end end
    ctx:step(RunService.PreSimulation,update)
    for _,item in ipairs(shape)do
        local slot={role=item.role,side=item.side,front=item.front,spoke=item.spoke,localFrame=item.frame,part=newRigTarget(ctx,"FunalityCar "..item.role),building=true}
        slot.part.CFrame=bodyFrame()*shellFrame(item.frame);table.insert(slots,slot)
    end
    for i,slot in ipairs(slots)do
        ctx:statusText("building Tetracube body "..i.."/"..#slots)
        ctx:attach(slot,"TetracubeI",gen,alignCube,true);slot.building=false
    end
    ctx:check(gen)
    root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero;buildHome=nil;buildCharacter=nil
    ctx.ready=true;update(0)
    if autoBoard then local ok,err=pcall(board,gen);if not ok and ctx:active(gen)then notify("Car Suit",tostring(err))end end
end)
main:AddButton({Name="Board Car Suit",Callback=function()
    if not ctx.ready then notify("Car Suit","Build the body first.");return end
    local gen=ctx.generation;task.spawn(function()local ok,err=pcall(board,gen);if not ok and ctx:active(gen)then notify("Car Suit",tostring(err))end end)
end})
main:AddButton({Name="Exit Car Suit",Callback=function()
    local h,root=hum(),characterRoot()
    if h and piloting()then h.Sit=false;h.Jump=true;if root then root.CFrame=seat.CFrame*CFrame.new(4*unit,2,0)end end
end})
options:AddToggle({Name="Car auto board",Default=true,Callback=function(v)autoBoard=v end})
options:AddToggle({Name="Car driving enabled",Default=true,Callback=function(v)driveEnabled=v;driveSteer=0;driving=false end})
sectionSlider(options,"Car wheel drop",0,1.5,.55,function(v)wheelDrop=v end,2)
sectionSlider(options,"Car tractor speed",5,70,30,function(v)nativeSpeed=v;if ctx.ready and seat then ctx:property(seat,"MaxSpeed",v)end end)
main:AddParagraph({Name="Car body",Content="Reference-inspired TetracubeI car: 70 body rods, 24 wheel rods and a native tractor (480 points total). Builds in a house; measured toy size sets the body spacing. Narrow body, short roof and a convex rounded nose follow the supplied reference. Sculpted block faces point outward; the wheels sit inside the fenders. Four 6-rod wheels roll with actual forward/reverse travel; the front pair steer. The lower floor/step plates are removed. Car wheel drop lowers the tyres relative to the body while keeping their world ground contact unchanged. Ground driving uses W/S to accelerate/reverse and A/D to steer, with braking on release; gravity and native wheel collisions remain active. Close the menu to drive. Exit leaves the body on the tractor; Stop removes this build."})
end
initializeCarSuit()
end
