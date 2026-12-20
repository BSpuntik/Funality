-- Keep every native assembly together when house ownership/range changes.
local holding={parts={},poses=setmetatable({},{__mode="k"}),tokens=0,cursor=1,clock=0}
function ctx:ownsPhysics(part)
    if not part or not part.Parent or part.Anchored then return false end
    local native=RuntimeEnvironment.isnetworkowner
    if type(native)=="function"then local ok,value=pcall(native,part);if ok and type(value)=="boolean"then return value end end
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
    error("Cannot control sparkler part "..part.Name..". Take the toy and Retry Sparker Text.",0)
end
local function preparePiece(pose,piece,reference)
    if piece:IsA("BasePart")then
        if not pose.offsets[piece]then pose.offsets[piece]=reference:ToObjectSpace(piece.CFrame)end
        ctx:property(piece,"CanCollide",false);ctx:property(piece,"CanTouch",false);ctx:property(piece,"Massless",true)
    end
end
function ctx.prepareToy(toy)
    local root=ctx:toyPart(toy);assert(root,"Sparkler has no physical root.")
    local pose={origin=root.CFrame,offsets={}};holding.poses[toy]=pose
    for _,piece in ipairs(toy:GetDescendants())do preparePiece(pose,piece,pose.origin)end
    pose.connection=ctx:listen(toy.DescendantAdded,function(piece)
        if piece:IsA("BasePart")and not pose.offsets[piece]then preparePiece(pose,piece,root.Parent and root.CFrame or pose.origin)end
    end)
end
function holding:release(slot,forget)
    local pose=slot.toy and self.poses[slot.toy]
    if forget and pose then
        if pose.connection then pose.connection:Disconnect();local index=table.find(ctx.connections,pose.connection);if index then table.remove(ctx.connections,index)end end
        self.poses[slot.toy]=nil
    end
    for i=#self.parts,1,-1 do if self.parts[i].ownerSlot==slot then table.remove(self.parts,i)end end
    for _,object in ipairs(slot.holdResources or{})do
        object:Destroy();local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    slot.holdResources={}
end
local function resource(slot,class,parent)
    local object=ctx:resource(Instance.new(class));object.Name="FunalitySparkerHold"..class
    table.insert(slot.holdResources,object);object.Parent=parent;return object
end
function holding:bind(slot)
    local pose=self.poses[slot.toy];assert(pose,"Sparkler assembly pose is unavailable.")
    slot.holdResources=slot.holdResources or{}
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local seen={}
    for _,hold in ipairs(self.parts)do if hold.ownerSlot==slot then seen[hold.assembly]=true end end
    local assemblies={primary}
    for piece in pairs(pose.offsets)do if piece.Parent then table.insert(assemblies,piece.AssemblyRootPart or piece)end end
    for _,assembly in ipairs(assemblies)do
        if not assembly.Parent or assembly.Anchored or seen[assembly]then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            local att=resource(slot,"Attachment",assembly)
            local target=resource(slot,"Attachment",slot.part)
            target.CFrame=slot.target.CFrame*slot.attachment.CFrame:Inverse()*(pose.offsets[assembly]or pose.origin:ToObjectSpace(assembly.CFrame))
            local ap=resource(slot,"AlignPosition",assembly)
            ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
            ap.MaxForce=4000000;ap.MaxVelocity=1000;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
            local ao=resource(slot,"AlignOrientation",assembly)
            ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target
            ao.MaxTorque=4000000;ao.Responsiveness=200
            hold={part=slot.part,controlled=assembly,attachment=att,target=target,position=ap,orientation=ao}
        end
        hold.position.MaxVelocity=1000;hold.position.RigidityEnabled=true;hold.position.Enabled=true
        hold.orientation.RigidityEnabled=true;hold.orientation.Enabled=true
        local att=resource(slot,"Attachment",assembly)
        local force=resource(slot,"VectorForce",assembly)
        force.Attachment0=att;force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true
        force.Enabled=true;force.Force=Vector3.new(0,assembly.AssemblyMass*Workspace.Gravity,0)
        hold.gravity=force;hold.assembly=assembly;hold.ownerSlot=slot;hold.lastRequest=-10
        table.insert(self.parts,hold)
    end
end
function holding:update(dt)
    self.clock+=dt
    local repairs={};local lost=0
    for _,hold in ipairs(self.parts)do
        if not hold.controlled.Parent or not hold.part.Parent or not hold.attachment.Parent or not hold.target.Parent or not hold.position.Parent or not hold.orientation.Parent or not hold.gravity.Parent
            or(hold.controlled.AssemblyRootPart or hold.controlled)~=hold.assembly then
            repairs[hold.ownerSlot]=true
        else
            hold.position.Enabled=true;hold.orientation.Enabled=true;hold.gravity.Enabled=true
            hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)
            if not ctx:ownsPhysics(hold.controlled)then lost+=1 end
        end
    end
    -- Lost assemblies take priority, but the queue stays fair during sustained
    -- denial. Avoid one remote per part per render frame for large texts.
    self.tokens=math.min(4,self.tokens+dt*(lost>0 and 24 or 12))
    while self.tokens>=1 and #self.parts>0 do
        local selected
        for _,hold in ipairs(self.parts)do
            if hold.controlled.Parent and not ctx:ownsPhysics(hold.controlled)and self.clock-hold.lastRequest>=.15 and(not selected or hold.lastRequest<selected.lastRequest)then selected=hold end
        end
        if not selected then
            self.cursor=(self.cursor-1)%#self.parts+1;selected=self.parts[self.cursor];self.cursor+=1
        end
        if selected.controlled.Parent then askOwner(selected.controlled,true);selected.lastRequest=self.clock end
        self.tokens-=1
    end
    ctx:followSlots(self.parts,dt)
    for _,slot in ipairs(slots)do
        if not slot.building and slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent and self.clock>=(slot.nextAssemblyScan or 0)then
            slot.nextAssemblyScan=self.clock+.3
            local pose=self.poses[slot.toy]
            if pose then
                for _,piece in ipairs(slot.toy:GetDescendants())do if piece:IsA("BasePart")and not pose.offsets[piece]then preparePiece(pose,piece,slot.controlled.CFrame)end end
                self:bind(slot)
            end
        end
    end
    return repairs
end
function ctx:repairSlot(slot)
    if self.repairing or slot.building or holding.clock<(slot.nextRepair or 0)then return end
    self.repairing=true;local gen=self.generation
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            local survives=slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent
            holding:release(slot,not survives)
            if survives then
                for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
                    object:Destroy();local index=table.find(self.resources,object);if index then table.remove(self.resources,index)end
                end
                if not slot.part.Parent then
                    local frame=slot.part.CFrame;slot.part=newRigTarget(self,"FunalitySparkerText "..slot.index);slot.part.CFrame=frame
                end
                local target=slot.part:FindFirstChild("Attachment")
                if not target then target=self:resource(Instance.new("Attachment",slot.part));target.Name="Attachment"end
                local att=self:resource(Instance.new("Attachment",slot.controlled));att.Name="AirflowFunToyAttachment";att.CFrame=slot.nativeAlignment
                local ap=self:resource(Instance.new("AlignPosition",slot.controlled));ap.Name="AirflowFunPosition"
                ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
                ap.MaxForce=4000000;ap.MaxVelocity=1000;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
                local ao=self:resource(Instance.new("AlignOrientation",slot.controlled));ao.Name="AirflowFunOrientation"
                ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000;ao.Responsiveness=200
                slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
                holding:bind(slot)
            else
                local name,align=slot.name,slot.align
                self:retireSlot(slot);self:attach(slot,name,gen,align,true)
            end
        end)
        if self.generation~=gen then return end
        self.repairing=false;slot.nextRepair=ok and 0 or holding.clock+10
        if ok then self:statusText("active")else self:statusText("writer repair unavailable; retry in 10s");warn("Sparker Text writer repair: "..tostring(err))end
    end)
end
