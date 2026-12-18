do
local tab=Window:DrawTab({Name="Cat Mech",Icon="cat"})
local main=tab:AddSection({Name="Cat Mech",Position="left"})
local options=tab:AddSection({Name="Cat movement",Position="right"})
local ctx=Rig.new("Cat Mech",main);ctx.followOwnedSlots=true
local input=game:GetService("UserInputService")
local slots={}
local phase,wag,lie,movement=0,0,0,0
local tailLength,tailSpeed,tailSwing=48,.9,5
local tailCount=4
local crouchKey="C"
local forcedLie,autoLie,prepareBarrier=false,true,true
local offsetX,offsetY,offsetZ=0,0,0
local rotation,standingHip,trackedCharacter
local crouchHeld=false
local function humanoid()
    local character=LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end
ctx.prepareToy=function(toy)
    local function prepare(object)
        if object:IsA("BasePart")then
            ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then
            ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("BodyVelocity")or object:IsA("BodyPosition")then
            ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then
            ctx:property(object,"Enabled",false)
        elseif object:IsA("WeldConstraint")and object.Name=="StickyWeld"then
            ctx:property(object,"Enabled",false)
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
    local args=table.pack(...)
    local ok,toy,part=pcall(function()
        self:ensurePlot(gen)
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
    end
    if not ok then error(toy,0)end
    return toy,part
end
local function alignCenter(_,toy,part,attachment)
    local bounds=toy:GetBoundingBox()
    attachment.CFrame=part.CFrame:ToObjectSpace(bounds)
end
local function makeSlot(kind,name,frame,extra)
    local slot=extra or{}
    slot.kind=kind;slot.name=name;slot.localFrame=frame or CFrame.new()
    slot.part=newRigTarget(ctx,"FunalityCat"..kind);slot.building=true
    table.insert(slots,slot)
    return slot
end
local function airborne(hum)
    if hum.FloorMaterial==Enum.Material.Air or hum.Jump then return true end
    local ok,state=pcall(function()return hum:GetState()end)
    return ok and(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall)
end
local function update(dt)
    local root,hum=characterRoot(),humanoid()
    if not root or not hum then return end
    if LocalPlayer.Character~=trackedCharacter then error("Character changed; rebuild Cat Mech.",0)end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-45*dt))or root.CFrame.Rotation
    local velocity=root.AssemblyLinearVelocity
    local moving=math.max(Vector3.new(velocity.X,0,velocity.Z).Magnitude,hum.MoveDirection.Magnitude*hum.WalkSpeed)
    movement+=(math.clamp(moving/16,0,1.5)-movement)*(1-math.exp(-10*dt))
    local jumping=airborne(hum)
    local hipCrouch=standingHip and hum.HipHeight<standingHip-.35
    local wantsLie=not jumping and(forcedLie or(autoLie and(crouchHeld or hipCrouch)))
    lie+=((wantsLie and 1 or 0)-lie)*(1-math.exp(-12*dt))
    phase+=dt*(2+movement*7)
    wag+=dt*math.pi*2*tailSpeed*(.5+movement)
    local base=CFrame.new(root.Position)*rotation*CFrame.new(offsetX,offsetY,offsetZ)
    local body=base*CFrame.new(0,-lie*2.5,0)*CFrame.Angles(math.rad(-3)*lie,0,0)
    local head=body*CFrame.new(0,-lie*.5,-lie*1.5)*CFrame.Angles(math.rad(8)*lie,0,0)
    local function tailPoint(t)
        return body:PointToWorldSpace(Vector3.new(math.sin(wag-t*4)*tailSwing*t^1.2,
            4+(6+2*lie)*t+math.cos(wag*.6-t*2)*t,9+tailLength*t))
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="tail"then
            slot.part.CFrame=segmentFrame(tailPoint((slot.index-1)/tailCount),tailPoint(slot.index/tailCount),body.UpVector)
        elseif slot.kind=="leg"or slot.kind=="paw"then
            local cycle=phase+slot.diagonal
            local stride=math.sin(cycle)*movement*2*(1-lie)
            local lift=math.max(0,math.cos(cycle))*movement*1.4*(1-lie)
            local standing=slot.localFrame*CFrame.new(0,lift,stride)
            local resting=CFrame.new(slot.side*7,slot.kind=="paw"and -1.5 or .2,slot.front and -10 or 9)
                *CFrame.Angles(0,0,slot.kind=="leg"and slot.side*math.rad(75)or 0)
                *slot.localFrame.Rotation
            if jumping then
                standing=standing*CFrame.new(0,2,slot.front and 1.5 or -1.5)*CFrame.Angles(math.rad(slot.front and -20 or 20),0,0)
            end
            slot.part.CFrame=base*standing:Lerp(resting,lie)
        elseif slot.kind=="head"or slot.kind=="ear"or slot.kind=="eye"or slot.kind=="whisker"then
            slot.part.CFrame=head*slot.localFrame
        else slot.part.CFrame=body*slot.localFrame end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()
    table.clear(slots);rotation=nil;standingHip=nil;trackedCharacter=nil
    ctx.ready=false;crouchHeld=false;lie=0;movement=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All"or other.title=="Mech Suit"or other.title=="UFO"or other.title=="Centipede")then
            other:stop();other:sync(false)
        end
    end
    if prepareBarrier then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    local hum=humanoid();assert(hum,"Character is unavailable.")
    trackedCharacter=LocalPlayer.Character;standingHip=hum.HipHeight
    phase=0;wag=0
    -- Ten panels surround the player without a solid local substitute model.
    for _,z in ipairs({-5,5})do
        makeSlot("body","PalletLightBrown",CFrame.new(0,9,z))
        makeSlot("body","PalletLightBrown",CFrame.new(0,-1,z))
        for _,side in ipairs({-1,1})do makeSlot("body","PalletLightBrown",CFrame.new(side*6,4,z)*CFrame.Angles(0,0,math.pi/2))end
    end
    for _,z in ipairs({-10,10})do makeSlot("body","PalletLightBrown",CFrame.new(0,4,z)*CFrame.Angles(math.pi/2,0,0))end
    -- Box-shaped head, two pointed ears, and lanterns on its front face.
    for _,y in ipairs({2,13})do makeSlot("head","PalletLightBrown",CFrame.new(0,y,-15))end
    for _,x in ipairs({-5.5,5.5})do makeSlot("head","PalletLightBrown",CFrame.new(x,7.5,-15)*CFrame.Angles(0,0,math.pi/2))end
    for _,z in ipairs({-20.5,-9.5})do makeSlot("head","PalletLightBrown",CFrame.new(0,7.5,z)*CFrame.Angles(math.pi/2,0,0))end
    for _,side in ipairs({-1,1})do
        for _,slope in ipairs({-1,1})do
            makeSlot("ear","PalletLightBrown",CFrame.new(side*5+slope*1.8,15.5,-15)*CFrame.Angles(0,0,slope*math.rad(65)))
        end
        makeSlot("eye","JapaneseLantern",CFrame.new(side*3.1,8.2,-22))
        for i=-1,1 do
            local a=Vector3.new(side*3,4.5,-22)
            local b=Vector3.new(side*12,4.5+i*2,-23)
            makeSlot("whisker","NinjaKunai",segmentFrame(a,b,Vector3.yAxis))
        end
        for _,front in ipairs({true,false})do
            local z=front and -7 or 7
            local data={side=side,front=front,diagonal=(side==(front and -1 or 1))and 0 or math.pi}
            makeSlot("leg","PalletLightBrown",CFrame.new(side*6,2.5,z)*CFrame.Angles(0,0,math.pi/2),data)
            makeSlot("paw","PalletLightBrown",CFrame.new(side*6,-1.5,z-1),{
                side=side,front=front,diagonal=data.diagonal,
            })
        end
    end
    for i=1,tailCount do makeSlot("tail","LadderLightBrown",nil,{index=i})end
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    ctx:listen(input.InputBegan,function(key,processed)
        if processed or Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox()then return end
        if key.KeyCode==Enum.KeyCode[crouchKey]then crouchHeld=true end
    end)
    ctx:listen(input.InputEnded,function(key)if key.KeyCode==Enum.KeyCode[crouchKey]then crouchHeld=false end end)
    ctx:listen(input.WindowFocusReleased,function()crouchHeld=false end)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        local align=slot.kind=="eye"and alignCenter or((slot.kind=="tail"or slot.kind=="whisker")and alignToyLength or alignToyPanel)
        ctx:attach(slot,slot.name,gen,align);slot.building=false
    end
    ctx.ready=true;ctx:watchSlots(slots)
end)
options:AddToggle({Name="Cat lie when crouching",Default=true,Callback=function(v)autoLie=v end})
options:AddToggle({Name="Cat lie down",Default=false,Callback=function(v)forcedLie=v end})
options:AddKeybind({Name="Cat crouch key",Default="C",Callback=function(v)
    local name=typeof(v)=="EnumItem"and v.Name or tostring(v):gsub("Enum.KeyCode%.","")
    if Enum.KeyCode[name]then crouchKey=name;crouchHeld=false end
end})
options:AddToggle({Name="Cat prepare house barrier",Default=true,Callback=function(v)prepareBarrier=v end})
sectionSlider(options,"Cat tail length",20,80,48,function(v)tailLength=v end,1)
sectionSlider(options,"Cat tail speed",.1,3,.9,function(v)tailSpeed=v end,2)
sectionSlider(options,"Cat tail swing",0,12,5,function(v)tailSwing=v end,1)
sectionSlider(options,"Cat position X",-20,20,0,function(v)offsetX=v end,1)
sectionSlider(options,"Cat position Y",-15,20,0,function(v)offsetY=v end,1)
sectionSlider(options,"Cat position Z",-20,20,0,function(v)offsetZ=v end,1)
main:AddParagraph({Name="Cat controls",Content="Builds around your character in an owned or free house: 28 pallets, 4 ladders, 6 Kunai and 2 Paper Lanterns (JapaneseLantern). Move and jump normally. Close the menu and hold C to lie down; Cat crouch key is configurable. Also detects lowered Humanoid.HipHeight. Cat lie down is available as a toggle. Jumping tucks the paws and releases the resting pose. No seat or forced character animation is required. House Barrier prepares outdoor movement; removed toys are repaired."})
end
