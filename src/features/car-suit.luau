do
local tab=Window:DrawTab({Name="Car Suit",Icon="car"})
local main=tab:AddSection({Name="Car Suit",Position="left"})
local options=tab:AddSection({Name="Body and wheels",Position="right"})
local ctx=Rig.new("Car Suit",main);ctx.followOwnedSlots=true
local slots={}
local tractor,seat,drivePart
local wheelSpin,ownerTimer=0,0
local bodyY,wheelRadius,wheelWidth,wheelbase=0,4,12,18
local measuredRadius=4
local roadFrame,roadY,driveSpeed,steer= nil,nil,0,0
local roadVelocity=Vector3.zero
local yawRate=0
local driftMode=false
local grip,driftGrip,turnResponse,acceleration=10,1.3,1.6,4
local handbrake=false
local brakeHeld=false
local actions=game:GetService("ContextActionService")
local brakeAction="funality.car.brake."..tostring({}):gsub("[^%w]","")
local input=game:GetService("UserInputService")
local controlsModule
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts")
    local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then controlsModule=require(module):GetControls()end
end)
local maxSpeed=65
local autoBoard,prepareBarrier=true,true
local frozen={}
local function humanoid()
    local character=LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end
local function piloting()
    local hum=humanoid()
    return hum and seat and hum.SeatPart==seat and seat.Occupant==hum
end
local function releaseTractor()
    for part,anchored in pairs(frozen)do
        if part.Parent then
            ctx:property(part,"Anchored",anchored)
            part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
        end
    end
    table.clear(frozen)
end
ctx.prepareToy=function(toy)
    -- Road sampling supports the car; native tractor impulses must not fight it.
    local function prepare(object)
        if object:IsA("BasePart")then
            ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false)
        end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    local character=LocalPlayer.Character
    local wasSeated=self.ready and piloting()
    if wasSeated then local hum=humanoid();hum.Sit=false;task.wait(.1);self:check(gen)end
    local args=table.pack(...)
    local ok,toy,part=pcall(function()
        self:ensurePlot(gen)
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
        if wasSeated and seat and seat.Parent then seat:Sit(humanoid())end
    end
    if not ok then error(toy,0)end
    return toy,part
end
local function board(gen)
    ctx:check(gen)
    assert(ctx.ready and seat and seat.Parent,"Wait until Car Suit is built.")
    local hum,root=humanoid(),characterRoot()
    assert(hum and root,"Character is unavailable.")
    assert(not seat.Occupant or seat.Occupant==hum,"The driver's seat is occupied.")
    root.CFrame=seat.CFrame*CFrame.new(0,2,0);root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat
        ctx:check(gen)
        if piloting()then return end
        seat:Sit(hum);task.wait(.15)
    until os.clock()>deadline
    assert(piloting(),"The server did not seat the driver. Use Enter Car to retry; the car remains built.")
end
local function add(kind,name,frame,extra)
    local slot=extra or{}
    slot.kind=kind;slot.name=name;slot.localFrame=frame or CFrame.new()
    slot.part=newRigTarget(ctx,"FunalityCar"..kind);slot.building=true
    table.insert(slots,slot)
end
local function alignRoller(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local largest,volume=nil,0
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and piece.Transparency<.99 then
            local v=piece.Size.X*piece.Size.Y*piece.Size.Z
            if v>volume then volume=v;largest=piece end
        end
    end
    if largest then bounds=largest.CFrame;size=largest.Size end
    local values={size.X,size.Y,size.Z}
    local axes={bounds.RightVector,bounds.UpVector,-bounds.LookVector}
    local index,best=1,math.huge
    -- The two equal dimensions describe the circular face; the other is its axle.
    for i=1,3 do
        local a,b=values[i%3+1],values[(i+1)%3+1]
        local error=math.abs(a-b)/math.max(.001,a,b)
        if error<best then best=error;index=i end
    end
    local normal=axes[index]
    -- Put protruding auxiliary rollers on the inward face, on BOTH car sides.
    local sum,count=0,0
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and piece~=largest and piece.Transparency<.99 then
            sum+=(piece.Position-bounds.Position):Dot(normal);count+=1
        end
    end
    if count>0 and sum<0 then normal=-normal end
    local right=axes[index%3+1]
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.fromMatrix(bounds.Position,right,normal,right:Cross(normal)))
    measuredRadius=math.max(values[index%3+1],values[(index+1)%3+1])*.5
end
local glassSize=Vector3.new(6,6,6)
local function alignGlass(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    glassSize=size
    attachment.CFrame=part.CFrame:ToObjectSpace(bounds)
end
local function roadParams()
    local exclude={tractor}
    for _,player in ipairs(Players:GetPlayers())do if player.Character then table.insert(exclude,player.Character)end end
    for _,controller in ipairs(FunControllers)do
        for _,entry in ipairs(controller.toys)do table.insert(exclude,entry.toy)end
        for _,object in ipairs(controller.resources)do if typeof(object)=="Instance"then table.insert(exclude,object)end end
    end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=exclude;params.IgnoreWater=true;params.RespectCanCollide=true
    return params
end
local function groundAt(position,params)
    local hit=Workspace:Raycast(position+Vector3.new(0,12,0),Vector3.new(0,-65,0),params)
    if hit and hit.Normal.Y>.55 and hit.Position.Y>Workspace.FallenPartsDestroyHeight+25 then return hit end
end
local function drive(dt)
    if not ctx.ready or not isOwner(drivePart)then return end
    local throttle,wheel=0,0
    handbrake=false
    if piloting()and not ctx.repairing and Window.Toggle==false and not PointerState.editing and not input:GetFocusedTextBox()then
        if input:IsKeyDown(Enum.KeyCode.W)or input:IsKeyDown(Enum.KeyCode.Up)then throttle+=1 end
        if input:IsKeyDown(Enum.KeyCode.S)or input:IsKeyDown(Enum.KeyCode.Down)then throttle-=1 end
        if input:IsKeyDown(Enum.KeyCode.D)or input:IsKeyDown(Enum.KeyCode.Right)then wheel+=1 end
        if input:IsKeyDown(Enum.KeyCode.A)or input:IsKeyDown(Enum.KeyCode.Left)then wheel-=1 end
        handbrake=brakeHeld or input:IsKeyDown(Enum.KeyCode.Space)
        if input.TouchEnabled then
            throttle=tonumber(seat.ThrottleFloat)or 0;wheel=tonumber(seat.SteerFloat)or 0
            if controlsModule then local movement=controlsModule:GetMoveVector();throttle=-movement.Z;wheel=movement.X end
        end
    end
    steer+=(wheel-steer)*(1-math.exp(-12*dt))
    local parked=not piloting()or ctx.repairing or Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox()~=nil
    local goalSpeed=throttle*maxSpeed*(throttle<0 and .5 or 1)
    if handbrake then goalSpeed*=.35 end
    driveSpeed+=(goalSpeed-driveSpeed)*(1-math.exp(-(handbrake and 3 or(throttle==0 and 1.8 or acceleration))*dt))
    if parked then driveSpeed=0;roadVelocity=Vector3.zero;yawRate=0 end
    local current=roadFrame or seat.CFrame
    local flat=Vector3.new(current.LookVector.X,0,current.LookVector.Z)
    if flat.Magnitude<.01 then flat=Vector3.new(0,0,-1)end
    local sliding=driftMode or handbrake
    local turn=-steer*driveSpeed/math.max(12,wheelbase*2)*turnResponse*(sliding and 1.2 or 1)
    yawRate+=(turn-yawRate)*(1-math.exp(-(sliding and 5 or 12)*dt))
    yawRate=math.clamp(yawRate,-2.8,2.8)
    local rotation=CFrame.lookAt(Vector3.zero,flat.Unit)*CFrame.Angles(0,yawRate*dt,0)
    local forward,right=rotation.LookVector,rotation.RightVector
    local lateral=roadVelocity:Dot(right)*math.exp(-(sliding and(handbrake and .5 or driftGrip)or grip)*dt)
    local longitudinal=roadVelocity:Dot(forward)
    longitudinal+=(driveSpeed-longitudinal)*(1-math.exp(-acceleration*dt))
    roadVelocity=forward*longitudinal+right*lateral
    if parked then roadVelocity=Vector3.zero end
    local position=current.Position+roadVelocity*dt
    local params=roadParams()
    local floor=groundAt(position,params)
    if floor and roadY and(math.abs(floor.Position.Y-roadY)>4)then floor=nil end
    if floor and roadVelocity.Magnitude>.01 then
        -- Sweep from the current body, including lateral travel while drifting.
        local delta=roadVelocity*dt
        for _,side in ipairs({-1,0,1})do
            local origin=current.Position+rotation.RightVector*(side*8)
            local wall=Workspace:Raycast(origin,delta+roadVelocity.Unit*30,params)
            if wall and wall.Normal.Y<.55 then floor=nil;break end
        end
    end
    if floor then
        roadY=floor.Position.Y
        local normal=floor.Normal
        local forward=rotation.LookVector-normal*rotation.LookVector:Dot(normal)
        if forward.Magnitude>.01 then
            local right=forward.Unit:Cross(normal).Unit
            roadFrame=CFrame.fromMatrix(Vector3.new(position.X,roadY+3+measuredRadius,position.Z),right,normal,-forward.Unit)
        end
    else driveSpeed=0;roadVelocity=Vector3.zero;yawRate=0 end
    -- No support below: hold the last road pose instead of falling into the map.
    if roadFrame then
        tractor:PivotTo(roadFrame*seat.CFrame:Inverse()*tractor:GetPivot())
        -- Reassert the seat reference to prevent accumulated pivot rounding.
        seat.CFrame=roadFrame
    end
    for _,part in ipairs(tractor:GetDescendants())do
        if part:IsA("BasePart")then part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero end
    end
end
local function update(dt)
    assert(tractor and tractor.Parent and seat and seat.Parent and drivePart and drivePart.Parent,
        "The car tractor was removed. Use Retry Car Suit.")
    ownerTimer+=dt
    if ctx.ready and ownerTimer>=.4 then
        ownerTimer=0
        if not isOwner(drivePart)then askOwner(drivePart,true)end
    end
    drive(dt)
    local base=seat.CFrame*CFrame.new(0,bodyY,0)
    wheelSpin=(wheelSpin-driveSpeed*dt/math.max(.5,wheelRadius))%(math.pi*2)
    local lateral=roadVelocity:Dot(seat.CFrame.RightVector)
    local counter=driftMode and math.clamp(lateral/math.max(8,math.abs(driveSpeed)),-.5,.5)or 0
    local steering=(steer-counter)*math.rad(30)
    for _,slot in ipairs(slots)do
        if slot.kind=="wheel"then
            slot.part.CFrame=seat.CFrame*CFrame.new(slot.side*wheelWidth,-3,slot.front and -wheelbase or wheelbase)
                *CFrame.Angles(0,slot.front and -steering or 0,0)
                *CFrame.Angles(wheelSpin,0,0)*CFrame.Angles(0,0,slot.side*math.pi/2)
        elseif slot.kind=="glass"then
            local stepX=math.min(glassSize.X-.1,5.675)
            local stepZ=math.min(glassSize.Z-.1,6)
            slot.part.CFrame=base*CFrame.new((slot.column-2.5)*stepX,9.65-glassSize.Y*.5,(slot.row-2)*stepZ+3)
        else slot.part.CFrame=base*slot.localFrame end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()
    actions:UnbindAction(brakeAction);brakeHeld=false
    local hum=humanoid()
    if hum and seat and hum.SeatPart==seat then hum.Sit=false;hum.Jump=true end
    releaseTractor()
    table.clear(slots);tractor=nil;seat=nil;drivePart=nil
    ctx.ready=false;wheelSpin=0;ownerTimer=0
    roadFrame=nil;roadY=nil;driveSpeed=0;steer=0;measuredRadius=4
    roadVelocity=Vector3.zero;yawRate=0;handbrake=false;glassSize=Vector3.new(6,6,6)
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All"or other.title=="Mech Suit"
            or other.title=="Cat Mech"or other.title=="UFO")then other:stop();other:sync(false)end
    end
    if prepareBarrier then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    local root=characterRoot();assert(root,"Character is unavailable.")
    tractor=ctx:takeToy("TractorGreen",gen,true,root.CFrame*CFrame.new(0,3,-10))
    local deadline=os.clock()+5
    repeat
        ctx:check(gen)
        seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)
        if not seat then task.wait(.1)end
    until seat or os.clock()>deadline
    assert(seat,"TractorGreen has no VehicleSeat for driving.")
    drivePart=seat.AssemblyRootPart or seat
    ctx:claim(drivePart,gen)
    for _,part in ipairs(tractor:GetDescendants())do
        if part:IsA("BasePart")then
            frozen[part]=part.Anchored
            ctx:property(part,"Anchored",true)
            part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
        end
    end
    ctx:property(seat,"MaxSpeed",maxSpeed)
    -- Five full pallet spans long; roof-to-floor height is one pallet edge.
    local unit=11.35
    local bottom=-1.7
    local roof=bottom+unit
    for _,x in ipairs({-unit*.5,unit*.5})do
        for i=-2,2 do add("floor","PalletLightBrown",CFrame.new(x,bottom,i*unit))end
        for _,z in ipairs({-unit*2,-unit})do add("hood","PalletLightBrown",CFrame.new(x,2,z))end
        add("trunk","PalletLightBrown",CFrame.new(x,2,unit*2))
        for _,z in ipairs({0,unit})do add("roof","PalletLightBrown",CFrame.new(x,roof,z))end
        for _,z in ipairs({-unit*2.5,unit*2.5})do
            add("bumper","PalletLightBrown",CFrame.new(x,1.3,z)*CFrame.Angles(math.pi/2,0,0))
        end
    end
    for _,side in ipairs({-1,1})do
        for i=-2,2 do
            add("side","PalletLightBrown",CFrame.new(side*unit,1.3,i*unit)*CFrame.Angles(0,0,side*math.rad(75)))
        end
        for _,front in ipairs({true,false})do add("wheel","RollerGrayPurple",nil,{side=side,front=front})end
    end
    -- Tile real glass boxes; the source models keep their original dimensions.
    for column=1,4 do for row=1,3 do
        add("glass","GlassBoxGray",nil,{column=column,row=row})
    end end
    add("spoiler","LadderLightBrown",segmentFrame(Vector3.new(-9,6.5,unit*2.2),Vector3.new(9,6.5,unit*2.2),Vector3.yAxis))
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.kind=="spoiler"and alignToyLength or(slot.kind=="wheel"and alignRoller or(slot.kind=="glass"and alignGlass or alignToyPanel)))
        slot.building=false
    end
    local support=groundAt(seat.Position,roadParams())
    assert(support,"No solid road or house floor below the car. Move to a flat floor and Retry Car Suit.")
    roadY=support.Position.Y
    local forward=Vector3.new(seat.CFrame.LookVector.X,0,seat.CFrame.LookVector.Z)
    if forward.Magnitude<.01 then forward=Vector3.new(0,0,-1)end
    roadFrame=CFrame.lookAt(Vector3.new(seat.Position.X,roadY+3+measuredRadius,seat.Position.Z),
        Vector3.new(seat.Position.X,roadY+3+measuredRadius,seat.Position.Z)+forward.Unit)
    releaseTractor();ctx.ready=true;update(0);ctx:watchSlots(slots)
    actions:BindActionAtPriority(brakeAction,function(_,state)
        if not ctx.ready or not piloting()or Window.Toggle~=false or PointerState.editing then brakeHeld=false;return Enum.ContextActionResult.Pass end
        brakeHeld=state==Enum.UserInputState.Begin or state==Enum.UserInputState.Change
        return Enum.ContextActionResult.Sink
    end,true,3000,Enum.KeyCode.Space)
    actions:SetTitle(brakeAction,"Brake")
    if autoBoard then
        local ok,err=pcall(board,gen)
        if not ok and ctx:active(gen)then notify("Car Suit",tostring(err))end
    end
end)
main:AddButton({Name="Enter Car",Callback=function()
    if not ctx.ready or ctx.working then notify("Car Suit","Build the car first.");return end
    local gen=ctx.generation
    task.spawn(function()local ok,err=pcall(board,gen);if not ok and ctx:active(gen)then notify("Car Suit",tostring(err))end end)
end})
main:AddButton({Name="Exit Car",Callback=function()
    if not piloting()then return end
    local hum,root=humanoid(),characterRoot()
    local exit=seat.CFrame*CFrame.new(21,3,0)
    hum.Sit=false;hum.Jump=true
    local gen=ctx.generation
    task.delay(.2,function()
        if ctx:active(gen)and root and root.Parent and not piloting()then root.CFrame=exit;root.AssemblyLinearVelocity=Vector3.zero end
    end)
end})
options:AddToggle({Name="Car auto board",Default=true,Callback=function(v)autoBoard=v end})
options:AddToggle({Name="Car prepare house barrier",Default=true,Callback=function(v)prepareBarrier=v end})
options:AddToggle({Name="Car drift mode",Default=false,Callback=function(v)driftMode=v end})
sectionSlider(options,"Car speed",10,180,65,function(v)
    maxSpeed=v;if seat and seat.Parent then ctx:property(seat,"MaxSpeed",v)end
end)
sectionSlider(options,"Car body height",-5,12,0,function(v)bodyY=v end,1)
sectionSlider(options,"Car wheel spacing",6,20,12,function(v)wheelWidth=v end,1)
sectionSlider(options,"Car wheelbase",6,24,18,function(v)wheelbase=v end,1)
sectionSlider(options,"Car wheel roll radius",1,8,4,function(v)wheelRadius=v end,1)
sectionSlider(options,"Car acceleration",1,10,4,function(v)acceleration=v end,1)
sectionSlider(options,"Car steering response",.5,2.5,1.6,function(v)turnResponse=v end,1)
sectionSlider(options,"Car drift grip",.3,5,1.3,function(v)driftGrip=v end,1)
main:AddParagraph({Name="Driving",Content="Five-pallet-long sedan with roughly one pallet of roof-to-floor height: 34 pallets, 12 GlassBoxGray window boxes, 1 ladder spoiler, 4 round Rollers and a real tractor seat. Glass windows replace the opaque pallet windscreens. WASD to drive; Space handbrake. Drift mode, speed, acceleration and grip remain adjustable. Road protection stays active. Wheel defaults: spacing 12, wheelbase 18. Rebuild the car after updating; old configs can retain previous wheel positions."})
end
