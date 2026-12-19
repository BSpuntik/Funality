do
local function initializeCarSuit()
local tab=Window:DrawTab({Name="Car Suit",Icon="car"})
local main=tab:AddSection({Name="Car Suit",Position="left"})
local options=tab:AddSection({Name="Tractor and body",Position="right"})
local ctx=Rig.new("Car Suit",main);ctx.needsPlot=true;ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true
ctx.followMaxLinearVelocity=70;ctx.followMaxAngularVelocity=5
local slots,holds={},{}
local tractor,seat
local buildPose,buildHome,buildCharacter
local tractorOffsets={}
local toyPoses=setmetatable({},{__mode="k"})
local unit=2
local autoBoard=true
local nativeSpeed=30
local tokens,cursor=0,0
local function hum()return LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")end
local function piloting()local h=hum();return h and seat and h.SeatPart==seat and seat.Occupant==h end
local function bodyFrame()return seat.CFrame end
local function layout()
    local result={}
    local function rod(role,center,direction)
        table.insert(result,{role=role,frame=segmentFrame(center-direction.Unit*2,center+direction.Unit*2,Vector3.yAxis)})
    end
    -- Solid floor, full-height lower doors, short sloped hood and a raised open cabin.
    for x=-2.5,2.5,1 do for _,z in ipairs({-4,0,4})do rod("floor",Vector3.new(x,-1.7,z),Vector3.zAxis)end end
    for _,side in ipairs({-1,1})do
        for _,y in ipairs({-.6,.4})do for _,z in ipairs({-4,0,4})do rod("side",Vector3.new(side*3,y,z),Vector3.zAxis)end end
        rod("window sill",Vector3.new(side*3,.75,1),Vector3.zAxis)
    end
    for _,x in ipairs({-1,1})do
        for _,z in ipairs({-6,-5,-4,-3})do rod("hood",Vector3.new(x,.3+(z+6)*.22,z),Vector3.xAxis)end
        for _,z in ipairs({4.5,5.5})do rod("trunk",Vector3.new(x,1.15,z),Vector3.xAxis)end
        for _,y in ipairs({-.8,.2,.9})do
            rod("nose",Vector3.new(x,y,-6.25),Vector3.xAxis)
            rod("rear",Vector3.new(x,y,6),Vector3.xAxis)
        end
    end
    for x=-2.5,2.5,1 do rod("roof",Vector3.new(x,3.2,1.2),Vector3.zAxis)end
    for _,side in ipairs({-1,1})do
        for _,front in ipairs({true,false})do
            local top=Vector3.new(side*2.7,3.2,front and -.8 or 3.2)
            local down=Vector3.new(side*.06,front and -.78 or -.92,front and -.626 or .392).Unit
            rod(front and "A pillar"or"C pillar",top+down*2,down)
        end
    end
    return result
end
local shape=layout()
assert(#shape==66,"Unexpected Car Suit hull budget.")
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
    alignToyLength(nil,toy,part,attachment)
    local _,size=toy:GetBoundingBox();local axes={size.X,size.Y,size.Z};table.sort(axes)
    assert(axes[1]>.05 and axes[3]>axes[2]*2,"TetracubeI dimensions are unavailable or not rod-shaped.")
    if not ctx.measured then
        -- The native toy is a four-cube rod: keep its real size rather than resizing it.
        unit=axes[3]/4;ctx.measured=true
        for _,s in ipairs(slots)do s.part.CFrame=bodyFrame()*CFrame.new(s.localFrame.Position*unit)*s.localFrame.Rotation end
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
local function update(dt)
    assert(tractor and tractor.Parent and seat and seat.Parent,"The Car Suit tractor was removed. Use Retry Car Suit.")
    if not ctx.ready then
        for part,offset in pairs(tractorOffsets)do if part.Parent then part.CFrame=buildPose*offset;part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero end end
    end
    local basis=bodyFrame()
    for _,slot in ipairs(slots)do slot.part.CFrame=basis*CFrame.new(slot.localFrame.Position*unit)*slot.localFrame.Rotation end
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
    tractor=nil;seat=nil;ctx.ready=false;ctx.measured=false;buildHome=nil;buildPose=nil;buildCharacter=nil;tokens=0;cursor=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="UFO"or other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Realistic Cat"or other.title=="Mech Suit"or other.title=="Control All"then other:stop();other:sync(false)end
    end
    ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
    local folder=Workspace.PlotItems:FindFirstChild(ctx.plot.Name)
    local used=15
    for _,toy in ipairs(folder:GetChildren())do if toy:IsA("Model")or toy:IsA("BasePart")then used+=toy.Name=="TractorGreen"and 10 or 5 end end
    assert(used+10+#shape*5<=600,"Car Suit needs 340 house points plus existing toys/reserve. Clear house toys, then Retry.")
    local root=characterRoot();assert(root,"Character is unavailable.")
    buildHome=root.CFrame;buildCharacter=LocalPlayer.Character
    tractor=ctx:takeToy("TractorGreen",gen,true,root.CFrame*CFrame.new(0,3,-8))
    seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)
    assert(seat,"TractorGreen has no VehicleSeat.")
    ctx:claim(seat.AssemblyRootPart or seat,gen)
    ctx:property(seat,"MaxSpeed",nativeSpeed)
    local filter={tractor}
    for _,p in ipairs(Players:GetPlayers())do if p.Character then table.insert(filter,p.Character)end end
    for _,folder in ipairs(Workspace:GetChildren())do if folder.Name=="PlotItems"or folder.Name:match("SpawnedInToys$")then table.insert(filter,folder)end end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=filter;params.RespectCanCollide=true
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
    buildPose=tractor:GetPivot()
    for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")then tractorOffsets[part]=buildPose:ToObjectSpace(part.CFrame)end end
    ctx:step(RunService.PreSimulation,update)
    for _,item in ipairs(shape)do
        local slot={role=item.role,localFrame=item.frame,part=newRigTarget(ctx,"FunalityCar "..item.role),building=true}
        slot.part.CFrame=bodyFrame()*CFrame.new(item.frame.Position*unit)*item.frame.Rotation;table.insert(slots,slot)
    end
    for i,slot in ipairs(slots)do
        ctx:statusText("building Tetracube body "..i.."/"..#slots)
        ctx:attach(slot,"TetracubeI",gen,alignCube,true);slot.building=false
    end
    ctx:check(gen)
    root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero;buildHome=nil;buildCharacter=nil
    ctx.ready=true;ctx:followSlots(holds,0)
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
sectionSlider(options,"Car tractor speed",5,70,30,function(v)nativeSpeed=v;if ctx.ready and seat then ctx:property(seat,"MaxSpeed",v)end end)
main:AddParagraph({Name="Car body",Content="Reference-inspired compact TetracubeI body: 66 real four-cube rods (330 points) and a native TractorGreen (10 points). Builds in a house; measured toy size sets the body spacing. Open windscreen/side windows, raised roof, sloped hood and complete lower body. The tractor keeps its wheels, suspension, collisions and normal driving. Close the menu to drive. Exit leaves the body on the tractor; Stop removes this build."})
end
initializeCarSuit()
end
