do
local function initializeRealisticCat()
local tab=Window:DrawTab({Name="Realistic Cat",Icon="cat"})
local main=tab:AddSection({Name="Realistic Cat",Position="left"})
local options=tab:AddSection({Name="Materials",Position="right"})
local ctx=Rig.new("Realistic Cat",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
local slots={}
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
    -- Rounded horizontal rib cage: seven overlapping rings, not a hollow box.
    for _,z in ipairs({-27,-18,-9,0,9,18,27})do
        local factor=math.sqrt(1-(z/35)^2)
        for i=0,9 do
            local a=i*math.pi/5
            local position=Vector3.new(20*factor*math.cos(a),36+16*factor*math.sin(a),z)
            local normal=Vector3.new(position.X/400,(position.Y-36)/256,z/1225)
            panel("ribcage","tv",position,normal,Vector3.new(-20*math.sin(a),16*math.cos(a),0))
        end
    end
    -- Visible wooden belly, shoulder blades and rounded, muscular haunches.
    for _,z in ipairs({-20,-10,0,10,20})do
        panel("belly","pallet",Vector3.new(0,21,z),-Vector3.yAxis)
        panel("spine","pallet",Vector3.new(0,51,z),Vector3.yAxis)
    end
    for _,side in ipairs({-1,1})do
        ellipsoid("haunch","tv",Vector3.new(side*13,29,21),Vector3.new(10,14,13),{-.45,.45},8)
        ellipsoid("shoulder","tv",Vector3.new(side*13,32,-21),Vector3.new(8,13,10),{0},8)
    end
    ellipsoid("neck","pallet",Vector3.new(0,42,-29),Vector3.new(13,13,12),{-.3,.35},8)
    ellipsoid("head","tv",Vector3.new(0,53,-43),Vector3.new(14,12,13),{-.6,0,.6},10)
    panel("crown","tv",Vector3.new(0,65,-43),Vector3.yAxis)
    panel("jaw","pallet",Vector3.new(0,43,-49),-Vector3.yAxis)
    -- Four independent limbs, with forward wrists and bent rear hocks.
    for _,side in ipairs({-1,1})do
        for _,front in ipairs({true,false})do
            local x,z=side*14,front and -22 or 21
            for _,level in ipairs({{y=22,z=z},{y=11,z=front and z-1 or z+4}})do
                for i=0,3 do
                    local a=i*math.pi*.5
                    panel(front and "foreleg"or"hindleg","tv",Vector3.new(x+4*math.cos(a),level.y,level.z+4*math.sin(a)),Vector3.new(math.cos(a),0,math.sin(a)),Vector3.yAxis)
                end
            end
            local pawZ=front and -27 or 19
            panel("paw","pallet",Vector3.new(x,3,pawZ),Vector3.yAxis)
            panel("paw","tv",Vector3.new(x,4.5,pawZ),Vector3.yAxis)
            for toe=-1,1 do panel("toe","tv",Vector3.new(x+toe*3,3,pawZ-5),Vector3.new(0,.9,-.35),Vector3.xAxis)end
        end
        -- Paired cheek pads, brow ridges and narrow, recessed dark eyes.
        ellipsoid("muzzle","pallet",Vector3.new(side*5,48,-55),Vector3.new(6,5,7),{0},6)
        panel("eye surround","pallet",Vector3.new(side*7,56,-56.6),Vector3.new(side*.25,.08,-1),Vector3.xAxis)
        local pupil=face(Vector3.new(side*7,56,-57.4),Vector3.new(side*.25,.08,-1),Vector3.xAxis)*CFrame.Angles(0,0,math.rad(side*78))
        table.insert(parts,{role="eye",material="tv",frame=pupil})
        panel("brow","tv",Vector3.new(side*8,61,-51),Vector3.new(side*.3,.5,-1),Vector3.xAxis)
        -- Overlapping diamonds expose pointed upper corners for feline ears.
        for _,edge in ipairs({-1,1})do
            local ear=face(Vector3.new(side*12+edge*2,66,-42),Vector3.new(0,0,-1),Vector3.xAxis)*CFrame.Angles(0,math.rad(edge*36),0)
            table.insert(parts,{role="ear",material="tv",frame=ear})
            table.insert(parts,{role="ear inner",material="pallet",frame=ear*CFrame.new(0,.8,-1)})
        end
        for whisker=-1,1 do
            local a=Vector3.new(side*8,48,-59)
            local b=Vector3.new(side*29,48+whisker*4,-61)
            table.insert(parts,{role="whisker",material="ladder",frame=segmentFrame(a,b,Vector3.yAxis)})
        end
    end
    panel("nose","tv",Vector3.new(0,50,-61),Vector3.new(0,-.3,-1),Vector3.xAxis)
    -- A thick raised tail curves away from the hips and tapers at its tip.
    local tail={Vector3.new(0,37,29),Vector3.new(2,38,40),Vector3.new(6,42,51),Vector3.new(10,49,60),Vector3.new(12,58,66),Vector3.new(11,67,65)}
    for i=1,#tail-1 do
        local a,b=tail[i],tail[i+1]
        local axis=(b-a).Unit
        local right=axis:Cross(Vector3.yAxis)
        if right.Magnitude<.01 then right=Vector3.xAxis end;right=right.Unit
        local up=right:Cross(axis).Unit
        local radius=4.5-(i-1)*.7
        if i==1 or i==3 then table.insert(parts,{role="tail core",material="ladder",frame=segmentFrame(a,tail[i+2],up)})end
        for j=0,3 do
            local angle=j*math.pi*.5
            local normal=right*math.cos(angle)+up*math.sin(angle)
            panel("tail coat","tv",(a+b)*.5+normal*radius,normal,axis)
        end
    end
    return parts
end
local layout=shape()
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
main:AddParagraph({Name="Static sculpture",Content=string.format("Large standing cat: %d televisions, %d pallets, %d ladders. Rounded torso, shoulders/haunches, four paws with toes, cheek pads, eyes, pointed ears, whiskers and curved tail. Builds in a house and stays where built. No walking, player animation or tail animation.",counts.tv,counts.pallet,counts.ladder)})
options:AddTextbox({Name="Cat television toy name",Default="",Placeholder="Auto-detect Flatscreen Television",Finished=true,Callback=function(v)televisionOverride=tostring(v):match("^%s*(.-)%s*$")end})
options:AddButton({Name="Detect cat television",Callback=function()
    local ok,result=pcall(televisionName);notify("Realistic Cat",ok and("Television toy: "..result)or tostring(result))
end})
ctx.prepareToy=function(toy)
    for _,object in ipairs(toy:GetDescendants())do
        if object:IsA("BasePart")then ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false);ctx:property(object,"Massless",true)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("BodyVelocity")or object:IsA("BodyPosition")then ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then ctx:property(object,"Enabled",false)end
    end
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
ctx.onStop=function()table.clear(slots);base=nil;ctx.ready=false end
ctx:bindToggle(main,function(gen)
    local tv=televisionName() -- Resolve the actual place identifier before spawning anything.
    for _,other in ipairs(FunControllers)do
        if other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Cat Mech"or other.title=="Control All"or other.title=="UFO"or other.title=="Mech Suit"then other:stop();other:sync(false)end
    end
    ctx:ensurePlot(gen)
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
    ctx:step(RunService.PreSimulation,function(dt)ctx:followSlots(slots,dt)end)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.name=="LadderLightBrown"and alignToyLength or alignToyPanel);slot.building=false
    end
    ctx.ready=true;ctx:watchSlots(slots)
end)
end
initializeRealisticCat()
end
