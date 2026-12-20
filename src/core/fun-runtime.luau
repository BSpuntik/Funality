
-- Shared lifecycle and toy adapter for the extracted features.
local FunControllers = {}
local ToyUse = setmetatable({}, {__mode="k"})
local PendingSpawn
local SpawnClaims=setmetatable({},{__mode="k"})
local SharedState = {}
local function characterRoot()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end
local function ownedFolders()
    local folders = {}
    local normal = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if normal then table.insert(folders, normal) end
    local plots, items = Workspace:FindFirstChild("Plots"), Workspace:FindFirstChild("PlotItems")
    if plots and items then
        for _, plot in ipairs(plots:GetChildren()) do
            local sign = plot:FindFirstChild("PlotSign")
            local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
            if owners then
                for _, owner in ipairs(owners:GetChildren()) do
                    if owner:IsA("StringValue") and owner.Value == LocalPlayer.Name then
                        local folder = items:FindFirstChild(plot.Name)
                        if folder then table.insert(folders, folder) end
                        break
                    end
                end
            end
        end
    end
    return folders
end
local function toyRoot(toy)
    if toy:IsA("BasePart") then return toy end
    local preferred=({FireworkSparkler="Stick",PalletLightBrown="SoundPart",FoodCoconut="SoundPart"})[toy.Name]
    if preferred then
        local part=toy:FindFirstChild(preferred,true)
        return part and part:IsA("BasePart")and part or nil
    end
    return toy:FindFirstChild("SoundPart", true) or toy:FindFirstChild("Stick", true)
        or (toy:IsA("Model") and toy.PrimaryPart) or toy:FindFirstChildWhichIsA("BasePart", true)
end
local function deleteToy(toy)
    local folder = ReplicatedStorage:FindFirstChild("MenuToys")
    local remote = folder and folder:FindFirstChild("DestroyToy")
    if remote and toy and toy.Parent then
        toy:SetAttribute("AirflowPendingDelete",true)
        pcall(function() remote:FireServer(toy) end)
    end
end
local function isOwner(part)
    if not part or not part.Parent or part.Anchored then return false end
    local owner = part:FindFirstChild("PartOwner")
    if owner then
        return (owner:IsA("StringValue") and owner.Value == LocalPlayer.Name)
            or (owner:IsA("ObjectValue") and owner.Value == LocalPlayer)
    end
    local ok, age = pcall(function() return part.ReceiveAge end)
    return ok and age == 0
end
local function askOwner(part,allowDistant)
    local folder = ReplicatedStorage:FindFirstChild("GrabEvents")
    local remote = folder and folder:FindFirstChild("SetNetworkOwner")
    local root = characterRoot()
    if remote and root and part and part.Parent and (allowDistant or (root.Position-part.Position).Magnitude <= 30) then
        local delta=part.Position-root.Position
        local aim=part.CFrame
        if delta.Magnitude>.001 then
            local up=math.abs(delta.Unit:Dot(Vector3.yAxis))>.99 and Vector3.xAxis or Vector3.yAxis
            aim=CFrame.lookAt(root.Position,part.Position,up)
        end
        remote:FireServer(part,aim)
    end
end
local Rig = {}
Rig.__index = Rig
function Rig.new(title, section)
    local self = setmetatable({title=title, enabled=false, generation=0, working=false,
        resources={}, connections={}, toys={}, properties={}, requests={},cleanupToys={}, syncing=false}, Rig)
    self.status = section:AddLabel("Status: off")
    table.insert(FunControllers, self)
    return self
end
function Rig:statusText(message)
    pcall(function() self.status:Edit("Status: " .. message) end)
end
function Rig:active(gen) return not Unloaded and self.enabled and self.generation == gen end
function Rig:check(gen)
    if not self:active(gen) then error("Cancelled", 0) end
end
function Rig:resource(object)
    table.insert(self.resources, object)
    return object
end
function Rig:listen(signal,callback)
    local gen=self.generation
    local connection=signal:Connect(function(...)
        if self:active(gen)then callback(...)end
    end)
    table.insert(self.connections,connection)
    return connection
end
function Rig:property(object, key, value)
    local saved = self.properties[object]
    if not saved then saved={}; self.properties[object]=saved end
    if saved[key] == nil then saved[key]={old=object[key], value=value} end
    saved[key].value = value
    object[key] = value
end
function Rig:sync(value)
    self.syncing = true
    if self.toggle then pcall(function() self.toggle:SetValue(value) end) end
    self.syncing = false
end
function Rig:stop()
    self.enabled=false
    self.generation+=1
    self.repairing=false
    self.queuedBuilder=nil
    for request in pairs(self.requests)do request.cancel(true)end
    table.clear(self.requests)
    for _, connection in ipairs(self.connections) do connection:Disconnect() end
    table.clear(self.connections)
    if self.onStop then
        local ok, err=pcall(self.onStop)
        if not ok then warn(self.title .. " cleanup: " .. tostring(err)) end
    end
    for i=#self.resources,1,-1 do pcall(function() self.resources[i]:Destroy() end) end
    table.clear(self.resources)
    for object, values in pairs(self.properties) do
        for key, entry in pairs(values) do
            pcall(function()
                if object.Parent and object[key] == entry.value then object[key]=entry.old end
            end)
        end
    end
    table.clear(self.properties)
    for _, entry in ipairs(self.toys) do
        ToyUse[entry.toy]=nil
        if entry.created then
            if entry.toy.Parent then table.insert(self.cleanupToys,entry.toy)end
            deleteToy(entry.toy)
        elseif entry.toy.Parent and entry.frame then
            pcall(function()
                entry.toy:PivotTo(entry.frame)
                if entry.part and entry.part.Parent then
                    entry.part.AssemblyLinearVelocity=entry.linear
                    entry.part.AssemblyAngularVelocity=entry.angular
                end
            end)
        end
    end
    table.clear(self.toys)
    self:statusText("off")
end
function Rig:fail(message, gen)
    if not self:active(gen) then return end
    self:stop()
    self:sync(false)
    self:statusText("stopped; see notification")
    notify(self.title, tostring(message))
    warn(self.title .. ": " .. tostring(message))
end
function Rig:step(signal,callback)
    local gen = self.generation
    local connection = signal:Connect(function(dt)
        if not self:active(gen) then return end
        local ok, err = pcall(callback, math.min(dt,.1))
        if not ok then self:fail(err,gen) end
    end)
    table.insert(self.connections, connection)
    return connection
end
function Rig:connect(callback)return self:step(RunService.Heartbeat,callback)end
function Rig:start(builder)
    if Unloaded then return end
    if self.enabled then return end
    if self.working then
        self.queuedBuilder={builder=builder,generation=self.generation}
        self:statusText("retry queued; finishing previous cleanup")
        self:sync(true)
        return
    end
    local carry=SharedState.HandCarry
    if carry and carry~=self and(self.title=="Spider Legs"or self.title=="Centipede"or self.title=="Control All"or self.title=="UFO"or self.title=="Realistic Cat"or self.title=="Mech Suit")then
        carry:releaseCarry()
    end
    self:stop()
    self.enabled=true
    self.working=true
    local gen=self.generation
    local token={}
    self.buildToken=token
    self:statusText("building")
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            local deadline=os.clock()+3
            while #self.cleanupToys>0 and os.clock()<deadline do
                self:check(gen)
                for i=#self.cleanupToys,1,-1 do if not self.cleanupToys[i].Parent then table.remove(self.cleanupToys,i)end end
                if #self.cleanupToys>0 then task.wait(.05)end
            end
            self:check(gen)
            builder(gen)
        end)
        if self.buildToken~=token then return end
        self.working=false;self.buildToken=nil
        if not ok then self:fail(err,gen)
        elseif self:active(gen) then self:statusText("active") end
        local queued=self.queuedBuilder
        if queued and queued.generation==self.generation and not Unloaded then
            self.queuedBuilder=nil
            task.defer(function()
                if not Unloaded and queued.generation==self.generation then self:start(queued.builder);self:sync(self.enabled or self.queuedBuilder~=nil)end
            end)
        end
    end)
end
function Rig:bindToggle(section, builder)
    self.builder=builder
    self.toggle=section:AddToggle({Name="Enable "..self.title, Default=false, Callback=function(value)
        if self.syncing then return end
        if value then self:start(builder) else self:stop() end
    end})
    section:AddButton({Name="Stop "..self.title, Callback=function() self:stop(); self:sync(false) end})
    section:AddButton({Name="Retry "..self.title,Callback=function()
        self:stop();self:start(self.builder);self:sync(self.enabled or self.queuedBuilder~=nil)
    end})
end
function Rig:invoke(remote,gen,timeout,...)
    local args=table.pack(...)
    local done,success,result=false,false,nil
    task.spawn(function()
        if not self:active(gen)then return end
        success,result=pcall(function()return remote:InvokeServer(table.unpack(args,1,args.n))end)
        done=true
    end)
    local deadline=os.clock()+timeout
    while self:active(gen)and not done and os.clock()<deadline do task.wait(.05)end
    self:check(gen)
    if not done then return false,"Server request timed out"end
    return success,result
end
function Rig:claim(part,gen)
    local start=os.clock()
    repeat
        self:check(gen)
        askOwner(part)
        if isOwner(part) then return end
        task.wait(.1)
    until os.clock()-start>3 or not part.Parent
    error("The server did not grant ownership for " .. part:GetFullName(),0)
end
function Rig:inventoryFolders()
    if self.inventoryMode=="outside"then
        local folder=Workspace:FindFirstChild(LocalPlayer.Name.."SpawnedInToys")
        return folder and {folder}or{}
    end
    return ownedFolders()
end
function Rig:toyPart(toy)
    if self.resolveToyRoot then return self:resolveToyRoot(toy)end
    return toyRoot(toy)
end
function Rig:takeToy(name,gen,fresh,spawnFrame,skipClaim)
    self:check(gen)
    fresh=fresh or self.forceFresh
    if self.needsPlot then self:ensurePlot(gen)end
    for _, folder in ipairs(fresh and {}or self:inventoryFolders()) do
        for _, toy in ipairs(folder:GetChildren()) do
            if toy.Name==name and not ToyUse[toy] and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete") then
                local part=self:toyPart(toy)
                if part and not part.Anchored then
                    ToyUse[toy]=self
                    table.insert(self.toys,{toy=toy,created=false,frame=toy:GetPivot(),part=part,
                        linear=part.AssemblyLinearVelocity,angular=part.AssemblyAngularVelocity})
                    if self.prepareToy then self.prepareToy(toy,gen)end
                    if not skipClaim then self:claim(part,gen)end
                    return toy,part
                end
            end
        end
    end
    local deadline=os.clock()+10
    while PendingSpawn and os.clock()<deadline do
        self:check(gen)
        if os.clock()>=PendingSpawn.deadline then PendingSpawn.cancel(true)else task.wait(.05)end
    end
    if PendingSpawn then error("Another toy spawn request has not returned yet.",0) end
    if self:toyCost(name)then self:waitToyCapacity(name,gen)end
    local menu=ReplicatedStorage:FindFirstChild("MenuToys")
    local remote=menu and menu:FindFirstChild("SpawnToyRemoteFunction")
    if not remote then error("SpawnToyRemoteFunction is unavailable in this place.",0) end
    local can=LocalPlayer:FindFirstChild("CanSpawnToy")
    deadline=os.clock()+12
    while can and not can.Value and os.clock()<deadline do self:check(gen); task.wait(.12) end
    self:check(gen)
    if can and not can.Value then error("Toy limit or cooldown blocked "..name..". Free toy slots and try again.",0) end
    local folders=self:inventoryFolders()
    if #folders==0 then error("Your toy inventory was not found. Spawn a toy first.",0) end
    local found,failed,done
    local listeners={}
    local request={deadline=os.clock()+8,before={}}
    for _,folder in ipairs(folders)do for _,child in ipairs(folder:GetChildren())do request.before[child]=true end end
    local function observe(child)
        if PendingSpawn==request and not request.cancelled and self:active(gen)and not found
            and child.Name==name and not request.before[child]and not ToyUse[child]and not SpawnClaims[child]then
            found=child;request.found=child;SpawnClaims[child]=request
        end
    end
    local function release()
        for _,connection in ipairs(listeners)do connection:Disconnect()end
        table.clear(listeners)
        if PendingSpawn==request then PendingSpawn=nil end
        self.requests[request]=nil
    end
    request.cancel=function(discard)
        if request.cancelled then return end
        request.cancelled=true
        release()
        if found and SpawnClaims[found]==request then
            SpawnClaims[found]=nil
            if discard and not ToyUse[found]then deleteToy(found)end
        end
    end
    for _,folder in ipairs(folders) do table.insert(listeners,folder.ChildAdded:Connect(observe)) end
    local root=characterRoot()
    if not root then for _,c in ipairs(listeners)do c:Disconnect()end; error("Character is not ready.",0) end
    PendingSpawn=request
    self.requests[request]=true
    task.spawn(function()
        if not self:active(gen)then
            failed="Cancelled";done=true
            if PendingSpawn==request then PendingSpawn=nil end
            return
        end
        local ok,err=pcall(function()return remote:InvokeServer(name,spawnFrame or root.CFrame*CFrame.new(0,3,-7),Vector3.zero)end)
        if not ok then failed=tostring(err) end
        done=true
        if ok and typeof(err)=="Instance"then
            if PendingSpawn==request then observe(err)
            elseif request.cancelled and not request.before[err]and not ToyUse[err]and not SpawnClaims[err]then deleteToy(err)end
        end
    end)
    while self:active(gen)and not request.cancelled and not found and not failed and os.clock()<request.deadline do task.wait(.05)end
    if not found then
        request.cancel(true)
        self:check(gen)
        error(failed or (done and "The server did not spawn "..name..". Check toy ownership and limits." or "Toy spawn timed out: "..name),0)
    end
    if not self:active(gen)or request.cancelled then request.cancel(true);self:check(gen);error("Spawn cancelled",0)end
    release()
    ToyUse[found]=self
    SpawnClaims[found]=nil
    table.insert(self.toys,{toy=found,created=true})
    local part=self:toyPart(found)
    deadline=os.clock()+4
    while not part and found.Parent and os.clock()<deadline do self:check(gen);task.wait(.1);part=self:toyPart(found)end
    if not part then error("Spawned toy has no movable part: "..name,0) end
    if self.prepareToy then self.prepareToy(found,gen)end
    if not skipClaim then self:claim(part,gen)end
    return found,part
end
function Rig:noCollision(toy)
    local pieces=toy:GetDescendants()
    if toy:IsA("BasePart") then table.insert(pieces,toy) end
    for _,part in ipairs(pieces) do
        if part:IsA("BasePart") then self:property(part,"CanCollide",false) end
    end
end
function Rig:attach(slot,name,gen,align,fresh)
    local toy,part=self:takeToy(name,gen,fresh)
    self:check(gen)
    slot.toy=toy
    slot.controlled=part
    slot.name=name;slot.align=align;slot.lossTime=0;slot.requestTime=0;slot.recoverNow=false
    self:noCollision(toy)
    local target=slot.part:FindFirstChild("Attachment")
    assert(target,"Rig target attachment is missing.")
    local att=self:resource(Instance.new("Attachment"))
    att.Name="AirflowFunToyAttachment"; att.Parent=part
    if align then align(slot,toy,part,att) end
    local ap=self:resource(Instance.new("AlignPosition"))
    ap.Name="AirflowFunPosition";ap.Mode=Enum.PositionAlignmentMode.TwoAttachment
    ap.Attachment0=att;ap.Attachment1=target;ap.MaxForce=4000000
    ap.MaxVelocity=120;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true;ap.Parent=part
    local ao=self:resource(Instance.new("AlignOrientation"))
    ao.Name="AirflowFunOrientation";ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment
    ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000
    ao.Responsiveness=200;ao.RigidityEnabled=true;ao.Parent=part
    slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
    slot.touchConnections={}
    local function watchTouch(piece)
        if not piece:IsA("BasePart")then return end
        local connection=self:listen(piece.Touched,function(hit)
            if not hit then return end
            local current=hit.Parent
            while current and current~=Workspace do
                local player=current:IsA("Model")and Players:GetPlayerFromCharacter(current)
                if player then
                    if player~=LocalPlayer then slot.recoverNow=true end
                    break
                end
                current=current.Parent
            end
        end)
        table.insert(slot.touchConnections,connection)
    end
    if toy:IsA("BasePart")then watchTouch(toy)end
    for _,piece in ipairs(toy:GetDescendants())do watchTouch(piece)end
end
function Rig:retireSlot(slot)
    for _,connection in ipairs(slot.touchConnections or {})do
        connection:Disconnect()
        local i=table.find(self.connections,connection);if i then table.remove(self.connections,i)end
    end
    for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
        pcall(function()object:Destroy()end)
        local i=table.find(self.resources,object);if i then table.remove(self.resources,i)end
    end
    local toy=slot.toy
    for i,entry in ipairs(self.toys)do
        if entry.toy==toy then
            table.remove(self.toys,i);ToyUse[toy]=nil
            if entry.created then deleteToy(toy)
            elseif toy.Parent and entry.frame and entry.part and isOwner(entry.part)then
                pcall(function()
                    toy:PivotTo(entry.frame)
                    entry.part.AssemblyLinearVelocity=entry.linear;entry.part.AssemblyAngularVelocity=entry.angular
                end)
            end
            break
        end
    end
    if toy then
        local pieces=toy:GetDescendants()
        if toy:IsA("BasePart")then table.insert(pieces,toy)end
        for _,piece in ipairs(pieces)do
            local saved=self.properties[piece]
            if saved then
                for key,entry in pairs(saved)do
                    pcall(function()if piece.Parent and piece[key]==entry.value then piece[key]=entry.old end end)
                end
                self.properties[piece]=nil
            end
        end
    end
    slot.toy=nil;slot.controlled=nil
end
function Rig:repairSlot(slot)
    if self.repairing then return end
    local gen=self.generation
    self.repairing=true
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            self:statusText("repairing a displaced or removed toy")
            local name,align=slot.name,slot.align
            self:retireSlot(slot)
            self:attach(slot,name,gen,align,true)
        end)
        if self.generation~=gen then return end
        self.repairing=false
        if not ok then self:fail(err,gen)else self:statusText("active")end
    end)
end
function Rig:watchSlots(slots)
    local elapsed=0
    self:connect(function(dt)
        elapsed+=dt
        if elapsed<.1 then return end
        local step=elapsed
        elapsed=0
        for _,slot in ipairs(slots) do
            if slot.building then continue end
            if self.invalidSlot and self.invalidSlot(slot)then self:repairSlot(slot);continue end
            if not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent
                or not slot.attachment or not slot.attachment.Parent or not slot.position or not slot.position.Parent
                or not slot.orientation or not slot.orientation.Parent then
                self:repairSlot(slot)
                continue
            end
            local part=slot.controlled
            local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
            local displaced=not self.followOwnedSlots and(part.Position-goal.Position).Magnitude>2
            local owner=isOwner(part)
            slot.requestTime=(slot.requestTime or 0)+step
            if not owner or displaced or slot.recoverNow then
                if slot.requestTime>=.15 then
                    slot.requestTime=0
                    askOwner(part,true)
                end
                if isOwner(part)then
                    part.CFrame=goal
                    part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
                    slot.recoverNow=false;slot.lossTime=0
                else
                    slot.lossTime=(slot.lossTime or 0)+step
                    if slot.lossTime>=2 then self:repairSlot(slot)end
                end
            else slot.lossTime=0 end
        end
    end)
end
function Rig:followSlots(slots,dt)
    -- Move owned wing assemblies together before physics instead of correcting
    -- normal turning lag with independent 10 Hz recovery teleports.
    for _,slot in ipairs(slots)do
        local part,att,target=slot.controlled,slot.attachment,slot.target
        if not(part and part.Parent and att and att.Parent and target and target.Parent)then continue end
        local owned
        if self.ownsPhysics then owned=self:ownsPhysics(part)else owned=isOwner(part)end
        if slot.position and slot.position.Parent then slot.position.Enabled=not owned or self.keepPositionConstraints==true end
        if slot.orientation and slot.orientation.Parent then slot.orientation.Enabled=not owned or self.keepPositionConstraints==true end
        if not owned then slot.lastGoal=nil;continue end
        local goal=slot.part.CFrame*target.CFrame*att.CFrame:Inverse()
        local previous=slot.lastGoal
        local offset=part.CFrame:PointToObjectSpace(part.AssemblyCenterOfMass)
        part.CFrame=goal
        local linear,angular=Vector3.zero,Vector3.zero
        if previous and dt>.0001 then
            linear=(goal*offset-previous*offset)/dt
            local maxLinear=self.followMaxLinearVelocity or 200
            if linear.Magnitude>maxLinear then linear=linear.Unit*maxLinear end
            local axis,angle=(goal.Rotation*previous.Rotation:Inverse()):ToAxisAngle()
            angular=axis*math.min(angle/dt,self.followMaxAngularVelocity or 40)
        end
        part.AssemblyLinearVelocity=linear;part.AssemblyAngularVelocity=angular
        slot.lastGoal=goal
    end
end
local function sectionSlider(section,name,min,max,default,callback,round)
    return section:AddSlider({Name=name,Min=min,Max=max,Default=default,Round=round or 0,Callback=callback})
end
local function updateSharedCharacter()
    SharedState.UniversalPlayerRoot=characterRoot()
    SharedState.UniverChar=LocalPlayer.Character
    SharedState.UniversalPlayerHumanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    SharedState.Torso=LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("Torso") or LocalPlayer.Character:FindFirstChild("UpperTorso"))
end
updateSharedCharacter()
table.insert(lifecycle,LocalPlayer.CharacterAdded:Connect(function(character)
    character:WaitForChild("HumanoidRootPart",10)
    updateSharedCharacter()
end))
table.insert(lifecycle,LocalPlayer.CharacterRemoving:Connect(function()
    SharedState.BarrierDisabled=nil
    for _,controller in ipairs(FunControllers) do controller:stop();controller:sync(false)end
    SharedState.UniversalPlayerRoot=nil
end))
