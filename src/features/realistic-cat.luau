do
local function initializeRealisticCat()
local tab=Window:DrawTab({Name="Realistic Cat",Icon="cat"})
local main=tab:AddSection({Name="Realistic Cat",Position="left"})
local options=tab:AddSection({Name="Materials",Position="right"})
local ctx=Rig.new("Realistic Cat",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
ctx.keepPositionConstraints=true
ctx.followMaxLinearVelocity=60;ctx.followMaxAngularVelocity=4
local slots={}
local holding={slots={},tokens=0,cursor=1,poses=setmetatable({},{__mode="k"}),byToy=setmetatable({},{__mode="k"})}
local televisionOverride=""
local base
local motion={enabled=true,ready=false,ladderLength=22}
local palletScale
local function face(position,normal,tangent)
    normal=normal.Unit
    tangent=tangent-normal*tangent:Dot(normal)
    if tangent.Magnitude<.001 then tangent=normal:Cross(Vector3.xAxis)end
    tangent=tangent.Unit
    return CFrame.fromMatrix(position,tangent,normal,tangent:Cross(normal))
end
local function shape()
    local parts={}
    local function panel(role,material,position,normal,tangent)
        table.insert(parts,{role=role,material=material,frame=face(position,normal,tangent or Vector3.xAxis)})
    end
    local function ellipsoid(role,material,center,radii,levels,sides)
        for _,latitude in ipairs(levels)do
            local c=math.cos(latitude)
            for i=0,sides-1 do
                local a=i*math.pi*2/sides
                local direction=Vector3.new(c*math.cos(a),math.sin(latitude),c*math.sin(a))
                local position=center+Vector3.new(direction.X*radii.X,direction.Y*radii.Y,direction.Z*radii.Z)
                local normal=Vector3.new(direction.X/radii.X,direction.Y/radii.Y,direction.Z/radii.Z)
                panel(role,material,position,normal,Vector3.new(-math.sin(a),0,math.cos(a)))
            end
        end
    end
    -- Dense pallet shell with overlapping longitudinal rows and closed end caps.
    for row,z in ipairs({-16,-8,0,8,16})do
        local factor=math.sqrt(1-(z/25)^2)
        for i=0,7 do
            local angle=i*math.pi/4
            local position=Vector3.new(13*factor*math.cos(angle),27+9.5*factor*math.sin(angle),z)
            local normal=Vector3.new(position.X/169,(position.Y-27)/90.25,z/625)
            panel("ribcage","pallet",position,normal,Vector3.zAxis)
            if row%2==0 then parts[#parts].frame*=CFrame.Angles(0,math.pi*.5,0)end
        end
    end
    for _,side in ipairs({-1,1})do
        for _,x in ipairs({-4.5,4.5})do
            for _,y in ipairs({-3.5,3.5})do panel("body end","pallet",Vector3.new(x,27+y,side*19.5),Vector3.new(0,0,side),Vector3.xAxis)end
        end
    end
    panel("body core","pallet",Vector3.new(0,27,0),Vector3.yAxis)
    for _,side in ipairs({-1,1})do
        for _,z in ipairs({11,18})do panel("haunch","pallet",Vector3.new(side*12.5,25,z),Vector3.new(side,.12,.1),Vector3.yAxis)end
        panel("neck","pallet",Vector3.new(side*6.5,35,-22),Vector3.new(side,.25,-.1),Vector3.yAxis)
    end
    ellipsoid("head","pallet",Vector3.new(0,44,-31),Vector3.new(10,6,9),{0},8)
    for _,side in ipairs({-1,1})do
        for _,x in ipairs({-4.5,4.5})do
            for _,z in ipairs({-4,4})do panel("head cap","pallet",Vector3.new(x,44+side*5.2,-31+z),Vector3.new(0,side,0),Vector3.xAxis)end
        end
    end
    for _,side in ipairs({-1,1})do
        for _,front in ipairs({true,false})do
            local x,z=side*10,front and -16 or 15
            local pawZ=front and -20 or 13
            local foot=Vector3.new(x,3,pawZ)
            local up=(Vector3.new(x,25,z)-foot).Unit
            local bone=segmentFrame(foot,foot+up*22,Vector3.xAxis)
            -- Three close-fitting panels share the ladder's frame, not a separate hip transform.
            for i=0,2 do
                local angle=i*math.pi*2/3
                local normal=bone.RightVector*math.cos(angle)+bone.UpVector*math.sin(angle)
                local position=bone.Position+normal*2.4+up*(i==2 and -3 or 3)
                panel(front and "foreleg"or"hindleg","tv",position,normal,up)
                parts[#parts].skinFrame=bone:ToObjectSpace(parts[#parts].frame)
            end
            panel("paw","pallet",Vector3.new(x,3,pawZ),Vector3.yAxis)
            panel("toe","tv",Vector3.new(x,4.2,pawZ-3),Vector3.new(0,.95,-.2),Vector3.xAxis)
            table.insert(parts,{role="leg bone",material="ladder",frame=segmentFrame(foot,foot+up*22,Vector3.xAxis)})
        end
        panel("muzzle","pallet",Vector3.new(side*4.5,42,-40.8),Vector3.new(side*.2,.2,-1),Vector3.xAxis)
        panel("cheek","pallet",Vector3.new(side*8,42.5,-38.5),Vector3.new(side*.65,.1,-1),Vector3.yAxis)
        local eye=face(Vector3.new(side*6,47,-41.3),Vector3.new(side*.2,.1,-1),Vector3.xAxis)*CFrame.Angles(0,0,math.rad(side*78))
        table.insert(parts,{role="eye",material="tv",frame=eye})
        panel("brow","tv",Vector3.new(side*6.5,49,-38),Vector3.new(side*.2,.6,-1),Vector3.xAxis)
        for _,edge in ipairs({-1,1})do
            local ear=face(Vector3.new(side*12+edge*.6,53.8,-30),Vector3.new(0,0,-1),Vector3.xAxis)*CFrame.Angles(0,math.rad(edge*36),0)
            table.insert(parts,{role="ear",material="pallet",frame=ear})
        end
        for _,whisker in ipairs({-1,1})do
            local from=Vector3.new(side*7,42,-41.7)
            local tip=Vector3.new(side*28,42+whisker*3,-43)
            table.insert(parts,{role="whisker",material="ladder",frame=segmentFrame(from,tip,Vector3.yAxis)})
        end
    end
    panel("nose","tv",Vector3.new(0,43,-42.5),Vector3.new(0,-.3,-1),Vector3.xAxis)
    local tail=Vector3.new(0,28,20)
    for i=1,3 do
        local direction=Vector3.new(0,.65+(i-1)*.14,.75-(i-1)*.48).Unit
        local tip=tail+direction*22
        table.insert(parts,{role="tail",tailIndex=i,material="ladder",frame=segmentFrame(tail,tip,Vector3.xAxis)})
        tail=tip
    end
    return parts
end
local layout=shape()
local HOUSE_POINTS,RESERVED_POINTS,TOY_POINTS,MAX_TOYS=600,15,5,115
local function checkBudget(tv,plot)
    assert(#layout<=MAX_TOYS and #layout*TOY_POINTS<=HOUSE_POINTS-RESERVED_POINTS,"Cat layout exceeds the 585-point house budget.")
    local wanted={[tv]=0,PalletLightBrown=0,LadderLightBrown=0}
    for _,item in ipairs(layout)do
        local name=item.material=="tv"and tv or(item.material=="pallet"and"PalletLightBrown"or"LadderLightBrown")
        wanted[name]+=1
    end
    local items=Workspace:FindFirstChild("PlotItems")
    local folder=plot and items and items:FindFirstChild(plot.Name)
    local occupied,reusable=0,{}
    for _,toy in ipairs(folder and folder:GetChildren()or{})do
        if toy:IsA("Model")or toy:IsA("BasePart")then
            occupied+=TOY_POINTS
            local part=ctx:toyPart(toy)
            if wanted[toy.Name]and not ToyUse[toy]and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete")and part and not part.Anchored then reusable[toy.Name]=(reusable[toy.Name]or 0)+1 end
        end
    end
    local fresh=0
    for name,count in pairs(wanted)do fresh+=math.max(0,count-(reusable[name]or 0))end
    local used=math.max(RESERVED_POINTS,occupied)
    assert(used+fresh*TOY_POINTS<=HOUSE_POINTS,string.format("House has %d free points; Cat needs %d for new toys. Clear house toys, then Retry.",HOUSE_POINTS-used,fresh*TOY_POINTS))
end
local function televisionName()
    -- Verified game catalog entry: FakeName="Flatscreen Television", SpacePoints=5.
    return televisionOverride~=""and televisionOverride or"TelevisionFlatscreen"
end
function ctx:resolveToyRoot(toy)
    if toy.Name~=televisionName()then return toyRoot(toy)end
    local best,score,bestVisible
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and not piece.Anchored then
            local value=piece.Size.X*piece.Size.Y*piece.Size.Z
            local visible=piece.Transparency<.99
            if not best or(visible and not bestVisible)or(visible==bestVisible and value>score)then best=piece;score=value;bestVisible=visible end
        end
    end
    return bestVisible and best or nil
end
function ctx:ownsPhysics(part)
    if not part or not part.Parent or part.Anchored then return false end
    local native=RuntimeEnvironment.isnetworkowner
    if type(native)=="function"then
        local ok,result=pcall(native,part)
        if ok and type(result)=="boolean"then return result end
    end
    local ok,age=pcall(function()return part.ReceiveAge end)
    return ok and age==0
end
function ctx:claim(part,gen)
    local deadline=os.clock()+3
    repeat
        self:check(gen);askOwner(part,true)
        if self:ownsPhysics(part)then return end
        task.wait(.15)
    until os.clock()>deadline or not part.Parent
    error("Cat could not control "..part.Name.." (anchored="..tostring(part.Anchored)..", ReceiveAge="..tostring(part.ReceiveAge).."). Retry after taking the toy.",0)
end
local counts={pallet=0,ladder=0,tv=0}
for _,item in ipairs(layout)do counts[item.material]+=1 end
main:AddParagraph({Name="Cat build",Content=string.format("%d pallets form the body and rounded head; %d televisions detail the legs and face; %d ladders form the long tail, leg supports and whiskers. Total %d toys, %d house points; 15 reserved, 10 spare. Movement starts with the player inside the head. Space prepares a jump; C sits and wraps the tail.",counts.pallet,counts.tv,counts.ladder,#layout,#layout*TOY_POINTS)})
options:AddTextbox({Name="Cat television toy name",Default="",Placeholder="TelevisionFlatscreen (default)",Finished=true,Callback=function(v)televisionOverride=tostring(v):match("^%s*(.-)%s*$")end})
-- CAT_MOTION
ctx.prepareToy=function(toy)
    local pivot=ctx:resolveToyRoot(toy)
    assert(pivot,"Cat toy has no physical root.")
    local pose={origin=pivot.CFrame,offsets={}}
    holding.poses[toy]=pose
    local function prepare(object)
        if object.Name:find("FunalityCatHold",1,true)==1 then return end
        if object:IsA("BasePart")then
            pose.offsets[object]=pose.origin:ToObjectSpace(object.CFrame)
            pose.dirty=true
            ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false);ctx:property(object,"Massless",true)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("BodyVelocity")or object:IsA("BodyPosition")then ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then ctx:property(object,"Enabled",false)end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local function releaseHolds(slot)
    if slot.toy then holding.byToy[slot.toy]=nil end
    for i=#holding.slots,1,-1 do if holding.slots[i].ownerSlot==slot then table.remove(holding.slots,i)end end
    for _,object in ipairs(slot.holdResources or{})do
        object:Destroy()
        local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    slot.holdResources={}
end
local function holdResource(slot,class,parent)
    local object=ctx:resource(Instance.new(class))
    object.Name="FunalityCatHold"..class
    table.insert(slot.holdResources,object)
    object.Parent=parent
    return object
end
local function bindHolds(slot,gen,recovering)
    local pose=holding.poses[slot.toy]
    assert(pose,"Cat toy pose was not captured.")
    pose.dirty=false;pose.binding=true
    holding.byToy[slot.toy]=slot
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local seen={}
    for _,hold in ipairs(holding.slots)do if hold.ownerSlot==slot then seen[hold.assembly]=true end end
    local assemblies={primary}
    for piece in pairs(pose.offsets)do if piece~=primary then table.insert(assemblies,piece.AssemblyRootPart or piece)end end
    for _,assembly in ipairs(assemblies)do
        if not assembly.Parent or seen[assembly]then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            if not recovering then ctx:claim(assembly,gen)end
            local att=holdResource(slot,"Attachment",assembly)
            local target=holdResource(slot,"Attachment",slot.part)
            target.CFrame=slot.target.CFrame*slot.attachment.CFrame:Inverse()*(pose.offsets[assembly]or pose.origin:ToObjectSpace(assembly.CFrame))
            local ap=holdResource(slot,"AlignPosition",assembly)
            ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
            ap.MaxForce=4000000;ap.MaxVelocity=120;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
            local ao=holdResource(slot,"AlignOrientation",assembly)
            ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target
            ao.MaxTorque=4000000;ao.Responsiveness=200
            hold={part=slot.part,controlled=assembly,attachment=att,target=target,position=ap,orientation=ao}
        end
        hold.position.RigidityEnabled=true;hold.position.Enabled=true
        hold.orientation.RigidityEnabled=true;hold.orientation.Enabled=true
        local gravityAttachment=holdResource(slot,"Attachment",assembly)
        local gravity=holdResource(slot,"VectorForce",assembly)
        gravity.Attachment0=gravityAttachment;gravity.RelativeTo=Enum.ActuatorRelativeTo.World
        gravity.ApplyAtCenterOfMass=true;gravity.Enabled=true;gravity.Force=Vector3.new(0,assembly.AssemblyMass*Workspace.Gravity,0)
        hold.gravity=gravity;hold.assembly=assembly;hold.ownerSlot=slot;hold.ownerTime=0
        table.insert(holding.slots,hold)
    end
    pose.binding=false
end
local attach=ctx.attach
local function alignCatPanel(slot,toy,part,attachment)
    alignToyPanel(slot,toy,part,attachment)
    if slot.material=="pallet"and not palletScale then
        local _,size=toy:GetBoundingBox()
        local axes={size.X,size.Y,size.Z};table.sort(axes)
        assert(axes[2]>.1,"Pallet dimensions are unavailable.")
        palletScale=axes[2]/11.35
        for _,piece in ipairs(slots)do piece.part.CFrame=base*CFrame.new(piece.localFrame.Position*palletScale)*piece.localFrame.Rotation end
    end
end
ctx.attach=function(self,slot,name,gen,...)
    releaseHolds(slot)
    attach(self,slot,name,gen,...)
    slot.alignmentFrame=slot.attachment.CFrame
    slot.position.Enabled=true;slot.position.RigidityEnabled=true;slot.orientation.Enabled=true
    local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
    slot.controlled.CFrame=goal;slot.controlled.AssemblyLinearVelocity=Vector3.zero;slot.controlled.AssemblyAngularVelocity=Vector3.zero
    bindHolds(slot,gen)
    self:followSlots(holding.slots,0)
end
-- Recover surviving toys in place. Losing physics control must never delete a panel.
function ctx:repairSlot(slot)
    if self.repairing or slot.building or os.clock()<(slot.nextRepair or 0)then return end
    local gen=self.generation
    self.repairing=true
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            if slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent then
                releaseHolds(slot)
                for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
                    object:Destroy()
                    local index=table.find(self.resources,object);if index then table.remove(self.resources,index)end
                end
                local target=slot.part:FindFirstChild("Attachment")
                if not target then target=self:resource(Instance.new("Attachment",slot.part));target.Name="Attachment"end
                local att=self:resource(Instance.new("Attachment",slot.controlled));att.Name="AirflowFunToyAttachment";att.CFrame=slot.alignmentFrame
                local ap=self:resource(Instance.new("AlignPosition",slot.controlled));ap.Name="AirflowFunPosition"
                ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
                ap.MaxForce=4000000;ap.MaxVelocity=60;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
                local ao=self:resource(Instance.new("AlignOrientation",slot.controlled));ao.Name="AirflowFunOrientation"
                ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000;ao.Responsiveness=200
                slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
                bindHolds(slot,gen,true)
            else
                -- A server-deleted toy is the only case that needs a replacement spawn.
                releaseHolds(slot)
                local name,align=slot.name,slot.align
                self:retireSlot(slot)
                self:attach(slot,name,gen,align,true)
            end
        end)
        if self.generation~=gen then return end
        self.repairing=false
        slot.nextRepair=ok and 0 or os.clock()+15
        if ok then self:statusText("active")else self:statusText("replacement unavailable; retrying in 15s")end
    end)
end
local function keepFrozen(dt)
    motion:update(dt)
    for toy,slot in pairs(holding.byToy)do
        local pose=holding.poses[toy]
        if pose and pose.dirty and not pose.binding and os.clock()>=(pose.retryAt or 0)then
            pose.binding=true
            local gen=ctx.generation
            task.spawn(function()
                local ok,err=pcall(function()ctx:check(gen);bindHolds(slot,gen,true)end)
                if not ok and ctx:active(gen)then pose.binding=false;pose.dirty=true;pose.retryAt=os.clock()+2;ctx:statusText("recovering a late toy assembly")end
            end)
        end
    end
    local repairs={}
    for _,slot in ipairs(slots)do
        if not slot.building and(not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent)then repairs[slot]=true end
    end
    for _,hold in ipairs(holding.slots)do
        if not hold.assembly.Parent or not hold.controlled.Parent or not hold.part.Parent or not hold.attachment.Parent or not hold.target.Parent or not hold.gravity.Parent or not hold.position.Parent or not hold.orientation.Parent then
            repairs[hold.ownerSlot]=true
        else
            hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)
            if not ctx:ownsPhysics(hold.controlled)then hold.lostTime=(hold.lostTime or 0)+dt else hold.lostTime=0 end
            -- Ownership can be temporarily held by the server or another player.
            -- Keep the toy and continue bounded, fair recovery instead of respawning it.
        end
    end
    -- Refresh real physics control, including stale PartOwner labels, at a bounded rate.
    holding.tokens=math.min(3,holding.tokens+dt*12)
    while holding.tokens>=1 and #holding.slots>0 do
        local selected
        for _,hold in ipairs(holding.slots)do
            if hold.controlled.Parent and not ctx:ownsPhysics(hold.controlled)and os.clock()-(hold.lastRequest or -10)>=.3 and(not selected or(hold.lastRequest or -10)<(selected.lastRequest or -10))then selected=hold end
        end
        if not selected then
            holding.cursor=(holding.cursor-1)%#holding.slots+1
            selected=holding.slots[holding.cursor];holding.cursor+=1
        end
        if selected.controlled.Parent then askOwner(selected.controlled,true);selected.lastRequest=os.clock()end
        holding.tokens-=1
    end
    ctx:followSlots(holding.slots,dt)
    for slot in pairs(repairs)do ctx:repairSlot(slot)end
end
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    if home and motion.ready then motion.suspended=true end
    local character=LocalPlayer.Character
    local args=table.pack(...)
    local ok,toy,part=pcall(function()return takeToy(self,name,gen,table.unpack(args,1,args.n))end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero end
    if self.generation==gen then motion.suspended=false end
    if not ok then error(toy,0)end
    return toy,part
end
ctx.onStop=function()motion:leave();table.clear(slots);table.clear(holding.slots);table.clear(holding.poses);table.clear(holding.byToy);holding.tokens=0;holding.cursor=1;base=nil;palletScale=nil;ctx.ready=false end
ctx:bindToggle(main,function(gen)
    assert(#layout<=MAX_TOYS and #layout*TOY_POINTS<=HOUSE_POINTS-RESERVED_POINTS,"Cat layout exceeds the 585-point house budget.")
    local tv=televisionName() -- Resolve the actual place identifier before spawning anything.
    for _,other in ipairs(FunControllers)do
        if other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Cat Mech"or other.title=="Control All"or other.title=="UFO"or other.title=="Mech Suit"then other:stop();other:sync(false)end
    end
    if motion.enabled then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    checkBudget(tv,ctx.plot)
    local root=characterRoot();assert(root,"Character is unavailable.")
    local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude;p.RespectCanCollide=true
    local exclude={LocalPlayer.Character}
    for _,folder in ipairs(Workspace:GetChildren())do if folder.Name=="PlotItems"or folder.Name:match("SpawnedInToys$")then table.insert(exclude,folder)end end
    p.FilterDescendantsInstances=exclude
    local hit=Workspace:Raycast(root.Position+Vector3.new(0,8,0),Vector3.new(0,-256,0),p)
    local ground=hit and hit.Normal.Y>.6 and hit.Position.Y or(root.Position.Y-3)
    local _,yaw=root.CFrame:ToEulerAnglesYXZ()
    base=CFrame.new(root.Position.X,ground,root.Position.Z)*CFrame.Angles(0,yaw,0)
    for _,item in ipairs(layout)do
        local slot={role=item.role,tailIndex=item.tailIndex,skinFrame=item.skinFrame,material=item.material,localFrame=item.frame,name=item.material=="tv"and tv or(item.material=="pallet"and"PalletLightBrown"or"LadderLightBrown"),part=newRigTarget(ctx,"FunalityRealisticCat "..item.role),building=true}
        slot.part.CFrame=base*item.frame;slot.part:SetAttribute("CatMaterial",item.material);table.insert(slots,slot)
    end
    ctx:step(RunService.PreSimulation,keepFrozen)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.name=="LadderLightBrown"and function(_,toy,part,attachment)alignToyLength(nil,toy,part,attachment);local _,size=toy:GetBoundingBox();slot.ladderLength=math.max(size.X,size.Y,size.Z)end or alignCatPanel);slot.building=false
    end
    ctx.ready=true;motion:enter(gen)
end)
end
initializeRealisticCat()
end
