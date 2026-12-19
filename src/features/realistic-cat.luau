do
local function initializeRealisticCat()
local tab=Window:DrawTab({Name="Realistic Cat",Icon="cat"})
local main=tab:AddSection({Name="Realistic Cat",Position="left"})
local options=tab:AddSection({Name="Materials",Position="right"})
local ctx=Rig.new("Realistic Cat",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
ctx.keepPositionConstraints=true
local slots={}
local holding={slots={},poses=setmetatable({},{__mode="k"}),byToy=setmetatable({},{__mode="k"})}
local televisionOverride=""
local base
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
    -- Reuse broad panels for the silhouette; hard budget: 115 toys at five points.
    for _,z in ipairs({-18,-6,6,18})do
        local factor=math.sqrt(1-(z/28)^2)
        for i=0,7 do
            local angle=i*math.pi/4
            local position=Vector3.new(14*factor*math.cos(angle),27+11*factor*math.sin(angle),z)
            local normal=Vector3.new(position.X/196,(position.Y-27)/121,z/784)
            panel("ribcage","tv",position,normal,Vector3.zAxis)
        end
    end
    for _,z in ipairs({-9,9})do
        panel("belly","pallet",Vector3.new(0,16,z),-Vector3.yAxis)
        panel("spine","pallet",Vector3.new(0,38,z),Vector3.yAxis)
    end
    for _,side in ipairs({-1,1})do
        for _,z in ipairs({12,21})do panel("haunch","tv",Vector3.new(side*14,25,z),Vector3.new(side,.12,.1),Vector3.yAxis)end
        for _,z in ipairs({-21,-12})do panel("shoulder","tv",Vector3.new(side*12,27,z),Vector3.new(side,.1,-.12),Vector3.yAxis)end
    end
    ellipsoid("neck","pallet",Vector3.new(0,35,-22),Vector3.new(10,9,9),{0},4)
    ellipsoid("head","tv",Vector3.new(0,44,-34),Vector3.new(11,10,10),{-.45,.45},6)
    panel("crown","tv",Vector3.new(0,54,-34),Vector3.yAxis)
    panel("jaw","pallet",Vector3.new(0,36,-40),-Vector3.yAxis)
    for _,side in ipairs({-1,1})do
        for _,front in ipairs({true,false})do
            local x,z=side*10,front and -18 or 17
            for i=0,2 do
                local angle=i*math.pi*2/3
                panel(front and "foreleg"or"hindleg","tv",Vector3.new(x+3.5*math.cos(angle),13,z+3.5*math.sin(angle)),Vector3.new(math.cos(angle),0,math.sin(angle)),Vector3.new(0,1,.25))
            end
            local pawZ=front and -22 or 15
            panel("paw","pallet",Vector3.new(x,3,pawZ),Vector3.yAxis)
            panel("toe","tv",Vector3.new(x,4.2,pawZ-3),Vector3.new(0,.95,-.2),Vector3.xAxis)
        end
        panel("muzzle","pallet",Vector3.new(side*4.5,40,-45),Vector3.new(side*.2,.2,-1),Vector3.xAxis)
        panel("eye surround","pallet",Vector3.new(side*6,48,-43.5),Vector3.new(side*.2,.1,-1),Vector3.xAxis)
        local eye=face(Vector3.new(side*6,48,-44.5),Vector3.new(side*.2,.1,-1),Vector3.xAxis)*CFrame.Angles(0,0,math.rad(side*78))
        table.insert(parts,{role="eye",material="tv",frame=eye})
        panel("brow","tv",Vector3.new(side*6.5,52,-40),Vector3.new(side*.2,.6,-1),Vector3.xAxis)
        for _,edge in ipairs({-1,1})do
            local ear=face(Vector3.new(side*9+edge*1.5,58,-33),Vector3.new(0,0,-1),Vector3.xAxis)*CFrame.Angles(0,math.rad(edge*36),0)
            table.insert(parts,{role="ear",material="tv",frame=ear})
            if edge==1 then table.insert(parts,{role="ear inner",material="pallet",frame=ear*CFrame.new(0,.8,-1)})end
        end
        for _,whisker in ipairs({-1,1})do
            local from=Vector3.new(side*7,41,-48)
            local tip=Vector3.new(side*28,41+whisker*3,-50)
            table.insert(parts,{role="whisker",material="ladder",frame=segmentFrame(from,tip,Vector3.yAxis)})
        end
    end
    panel("nose","tv",Vector3.new(0,42,-51),Vector3.new(0,-.3,-1),Vector3.xAxis)
    local tail={Vector3.new(0,28,24),Vector3.new(2,31,35),Vector3.new(6,39,44),Vector3.new(8,50,48)}
    for i=1,3 do
        local from,to=tail[i],tail[i+1]
        local axis=(to-from).Unit
        local right=axis:Cross(Vector3.yAxis).Unit
        local up=right:Cross(axis).Unit
        if i<=2 then table.insert(parts,{role="tail core",material="ladder",frame=segmentFrame(from,tail[i+2],up)})end
        for j=0,3 do
            local angle=j*math.pi*.5
            local normal=right*math.cos(angle)+up*math.sin(angle)
            panel("tail coat","tv",(from+to)*.5+normal*(4-(i-1)),normal,axis)
        end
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
            local part=toyRoot(toy)
            if wanted[toy.Name]and not ToyUse[toy]and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete")and part and not part.Anchored then reusable[toy.Name]=(reusable[toy.Name]or 0)+1 end
        end
    end
    local fresh=0
    for name,count in pairs(wanted)do fresh+=math.max(0,count-(reusable[name]or 0))end
    local used=math.max(RESERVED_POINTS,occupied)
    assert(used+fresh*TOY_POINTS<=HOUSE_POINTS,string.format("House has %d free points; Cat needs %d for new toys. Clear house toys, then Retry.",HOUSE_POINTS-used,fresh*TOY_POINTS))
end
local function televisionName()
    if televisionOverride~=""then return televisionOverride end
    local function television(text)
        text=string.lower(tostring(text)):gsub("[%s_%-]","")
        return text:find("television",1,true)or text:find("flatscreen",1,true)or text=="tv"
    end
    for _,container in ipairs({ReplicatedStorage,Workspace})do
        for _,item in ipairs(container:GetDescendants())do
            if item:IsA("Model")or item:IsA("Tool")then
                if television(item.Name)or television(item:GetAttribute("DisplayName")or"")then return item.Name end
            elseif item:IsA("StringValue")and television(item.Value)and(item.Name=="ToyName"or item.Name=="ToyId")then return item.Value end
        end
    end
    error("Flatscreen Television was not found in the visible toy catalog. Spawn one television, then Retry; or enter its exact toy name in Materials.",0)
end
local counts={pallet=0,ladder=0,tv=0}
for _,item in ipairs(layout)do counts[item.material]+=1 end
main:AddParagraph({Name="Static sculpture",Content=string.format("Large static cat: %d televisions, %d pallets, %d ladders. Total %d toys x 5 = %d house points; 15 reserved, 10 spare in a 600-point house. Existing house toys are checked before spawning. Rounded torso, four paws, muzzle, eyes, pointed ears, whiskers and curved tail. No animations; stays at its build location.",counts.tv,counts.pallet,counts.ladder,#layout,#layout*TOY_POINTS)})
options:AddTextbox({Name="Cat television toy name",Default="",Placeholder="Auto-detect Flatscreen Television",Finished=true,Callback=function(v)televisionOverride=tostring(v):match("^%s*(.-)%s*$")end})
options:AddButton({Name="Detect cat television",Callback=function()
    local ok,result=pcall(televisionName);notify("Realistic Cat",ok and("Television toy: "..result)or tostring(result))
end})
ctx.prepareToy=function(toy)
    local pivot=toyRoot(toy)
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
local function bindHolds(slot,gen)
    local pose=holding.poses[slot.toy]
    assert(pose,"Cat toy pose was not captured.")
    pose.dirty=false;pose.binding=true
    holding.byToy[slot.toy]=slot
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local seen={}
    for _,hold in ipairs(holding.slots)do if hold.ownerSlot==slot then seen[hold.assembly]=true end end
    for piece in pairs(pose.offsets)do
        local assembly=piece.AssemblyRootPart or piece
        if not assembly.Parent or seen[assembly]then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            local deadline=os.clock()+3
            repeat
                ctx:check(gen);askOwner(assembly,true)
                if isOwner(assembly)then break end
                task.wait(.1)
            until os.clock()>deadline
            assert(isOwner(assembly),"The server did not grant ownership of a Cat toy assembly.")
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
ctx.attach=function(self,slot,name,gen,...)
    releaseHolds(slot)
    attach(self,slot,name,gen,...)
    bindHolds(slot,gen)
    self:followSlots(holding.slots,0)
end
local function keepFrozen(dt)
    for toy,slot in pairs(holding.byToy)do
        local pose=holding.poses[toy]
        if pose and pose.dirty and not pose.binding then
            pose.binding=true
            local gen=ctx.generation
            task.spawn(function()
                local ok,err=pcall(function()ctx:check(gen);bindHolds(slot,gen)end)
                if not ok and ctx:active(gen)then ctx:fail(err,gen)end
            end)
        end
    end
    for _,hold in ipairs(holding.slots)do
        if not hold.assembly.Parent or not hold.gravity.Parent or not hold.position.Parent or not hold.orientation.Parent then
            ctx:repairSlot(hold.ownerSlot)
        else
            hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)
            hold.ownerTime+=dt
            if hold.ownerTime>=.15 then
                hold.ownerTime=0
                if not isOwner(hold.controlled)then askOwner(hold.controlled,true);hold.lostTime=(hold.lostTime or 0)+.15 else hold.lostTime=0 end
                if(hold.lostTime or 0)>=2 then ctx:repairSlot(hold.ownerSlot)end
            end
        end
    end
    ctx:followSlots(holding.slots,dt)
end
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    local character=LocalPlayer.Character
    local args=table.pack(...)
    local ok,toy,part=pcall(function()return takeToy(self,name,gen,table.unpack(args,1,args.n))end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero end
    if not ok then error(toy,0)end
    return toy,part
end
ctx.onStop=function()table.clear(slots);table.clear(holding.slots);table.clear(holding.poses);table.clear(holding.byToy);base=nil;ctx.ready=false end
ctx:bindToggle(main,function(gen)
    assert(#layout<=MAX_TOYS and #layout*TOY_POINTS<=HOUSE_POINTS-RESERVED_POINTS,"Cat layout exceeds the 585-point house budget.")
    local tv=televisionName() -- Resolve the actual place identifier before spawning anything.
    for _,other in ipairs(FunControllers)do
        if other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Cat Mech"or other.title=="Control All"or other.title=="UFO"or other.title=="Mech Suit"then other:stop();other:sync(false)end
    end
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
        local slot={role=item.role,name=item.material=="tv"and tv or(item.material=="pallet"and"PalletLightBrown"or"LadderLightBrown"),part=newRigTarget(ctx,"FunalityRealisticCat "..item.role),building=true}
        slot.part.CFrame=base*item.frame;slot.part:SetAttribute("CatMaterial",item.material);table.insert(slots,slot)
    end
    ctx:step(RunService.PreSimulation,keepFrozen)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.name=="LadderLightBrown"and alignToyLength or alignToyPanel);slot.building=false
    end
    ctx.ready=true;ctx:watchSlots(slots)
end)
end
initializeRealisticCat()
end
