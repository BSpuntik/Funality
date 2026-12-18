do
local controlTab=Window:DrawTab({Name="Control All",Icon="users"})
local main=controlTab:AddSection({Name="Control All",Position="left"})
local options=controlTab:AddSection({Name="Actions",Position="right"})
local ctx=Rig.new("Control All",main)
local config={speed=16,mode="Speed",friends=false}
local friends={}
local home,blob,grab,release,detector,weld,humanoid,seat
local danceSlots={}
local cameraState
local function candidate(player)
    if player==LocalPlayer then return end
    if config.friends then
        if friends[player.UserId]==nil then
            local ok,value=pcall(function()return LocalPlayer:IsFriendsWith(player.UserId)end)
            friends[player.UserId]=ok and value or false
        end
        if friends[player.UserId]then return end
    end
    local character=player.Character
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health>0 then return character,hum,root end
end
local function teleport(frame)
    local root=characterRoot()
    if not root then return end
    if blob and blob.Parent and humanoid and humanoid.SeatPart==seat then
        blob:PivotTo(frame*root.CFrame:Inverse()*blob:GetPivot())
    else root.CFrame=frame end
end
local function acquire(player,gen)
    local character,hum,root=candidate(player)
    if not character then return false end
    if isOwner(root) then return true end
    local localRoot=characterRoot()
    if not localRoot or not blob or not blob.Parent then return false end
    local torso=character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso") or root
    if (torso.Position-localRoot.Position).Magnitude>=30 then
        local predicted=torso.Position+torso.AssemblyLinearVelocity*math.clamp(LocalPlayer:GetNetworkPing(),0,.5)
        teleport(CFrame.new(predicted)*CFrame.new(0,10,0))
        task.wait(.1)
        ctx:check(gen)
    end
    -- Same Blobman grab/release handshake used by BlobPOwner in the source.
    grab:FireServer(detector,root,weld)
    task.wait(.04)
    ctx:check(gen)
    release:FireServer(weld)
    task.wait(.04)
    return root.Parent and isOwner(root)
end
local function stopDance()
    for _,slot in pairs(danceSlots)do
        if slot.align and slot.align.Parent then slot.align.Enabled=false end
    end
    for object,values in pairs(ctx.properties)do
        local collision=values.CanCollide
        if collision then
            pcall(function()
                if object.Parent and object.CanCollide==collision.value then object.CanCollide=collision.old end
            end)
            values.CanCollide=nil
        end
    end
end
local function apply(player,character,hum,root,angle,index,count)
    ctx:property(hum,"WalkSpeed",config.speed)
    if root.AssemblyLinearVelocity.Magnitude>500 then root.AssemblyLinearVelocity=Vector3.zero end
    for _,part in ipairs(character:GetChildren())do
        if part:IsA("BasePart")then
            pcall(function()ctx:property(part,"CollisionGroup","a")end)
        end
    end
    if config.mode=="Loop Kill" then
        ctx:property(hum,"BreakJointsOnDeath",false)
        hum:ChangeState(Enum.HumanoidStateType.Dead)
    elseif config.mode=="House Prison" then
        root.CFrame=CFrame.new(265,-7,450)
        root.AssemblyLinearVelocity=Vector3.zero
    elseif config.mode=="Dance" then
        local slot=danceSlots[player]
        if not slot or slot.root~=root then
            if slot then
                if slot.align then slot.align:Destroy()end
                if slot.att then slot.att:Destroy()end
            end
            local att=ctx:resource(Instance.new("Attachment"));att.Parent=root
            local align=ctx:resource(Instance.new("AlignPosition"))
            align.Name="AirflowDanceAlign";align.Attachment0=att
            align.Mode=Enum.PositionAlignmentMode.OneAttachment
            align.ForceLimitMode=Enum.ForceLimitMode.PerAxis
            align.MaxAxesForce=Vector3.new(10000000,0,10000000)
            align.Responsiveness=50;align.Parent=root
            slot={root=root,att=att,align=align};danceSlots[player]=slot
        end
        for _,part in ipairs(character:GetDescendants())do
            if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end
        end
        local theta=index/math.max(count,1)*math.pi*2+angle
        slot.align.Position=home.Position+Vector3.new(math.cos(theta)*32,0,math.sin(theta)*32)
        slot.align.Enabled=true
    end
end
ctx.onStop=function()
    stopDance()
    table.clear(danceSlots)
    local camera=Workspace.CurrentCamera
    if camera and cameraState then
        camera.CameraType=cameraState.kind
        if cameraState.subject and cameraState.subject.Parent then camera.CameraSubject=cameraState.subject end
        camera.CFrame=cameraState.frame
    end
    cameraState=nil
    if humanoid and humanoid.Parent and humanoid.SeatPart==seat then humanoid.Sit=false end
    if home then teleport(home)end
    blob=nil;grab=nil;release=nil;detector=nil;weld=nil;home=nil;humanoid=nil;seat=nil
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if(other.title=="Spider Legs"or other.title=="Centipede")and other.enabled then other:stop();other:sync(false)end
    end
    local root=characterRoot()
    assert(root,"Character is not ready.")
    home=root.CFrame
    humanoid=LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    blob=ctx:takeToy("CreatureBlobman",gen)
    local finish=os.clock()+5
    repeat
        ctx:check(gen)
        seat=blob:FindFirstChildWhichIsA("VehicleSeat",true)or blob:FindFirstChildWhichIsA("Seat",true)
        detector=blob:FindFirstChild("RightDetector",true)
        weld=detector and detector:FindFirstChild("RightWeld")
        local service=blob:FindFirstChild("BlobmanSeatAndOwnerScript")
        grab=service and service:FindFirstChild("CreatureGrab")
        release=service and service:FindFirstChild("CreatureRelease")
        if not(seat and detector and weld and grab and release)then task.wait(.1)end
    until (seat and detector and weld and grab and release)or os.clock()>finish
    ctx:check(gen)
    assert(seat and detector and weld and grab and release,"Blobman grab/release service is unavailable.")
    assert(not seat.Occupant or seat.Occupant==humanoid,"Your Blobman seat is occupied.")
    finish=os.clock()+4
    while humanoid.SeatPart~=seat and os.clock()<finish do
        ctx:check(gen)
        root.CFrame=seat.CFrame*CFrame.new(0,2,0)
        seat:Sit(humanoid)
        local prompt=seat:FindFirstChildWhichIsA("ProximityPrompt")
        if prompt and type(fireproximityprompt)=="function"then pcall(fireproximityprompt,prompt)end
        task.wait(.15)
    end
    ctx:check(gen)
    assert(humanoid.SeatPart==seat,"The server did not seat you on Blobman.")
    local camera=Workspace.CurrentCamera
    if camera then cameraState={kind=camera.CameraType,subject=camera.CameraSubject,frame=camera.CFrame}end
    local angle=0
    ctx:connect(function(dt)
        angle+=dt
        if not blob or not blob.Parent then error("Blobman was removed.",0)end
        if humanoid.Health<=0 then error("Character died.",0)end
        if humanoid.SeatPart~=seat then error("You left the Blobman seat.",0)end
        if config.mode=="Dance"then
            local players=Players:GetPlayers()
            local i=0
            for _,player in ipairs(players)do
                local character,hum,target=candidate(player)
                if character and isOwner(target)then
                    i+=1;apply(player,character,hum,target,angle,i,#players-1)
                end
            end
        end
    end)
    task.spawn(function()
        local success,message=pcall(function()
            local deniedSince=os.clock()
            local warned=false
            while ctx:active(gen)do
                local affected=0
                local targets=Players:GetPlayers()
                for i,player in ipairs(targets)do
                    ctx:check(gen)
                    local character,hum,target=candidate(player)
                    if character then
                        local owned=acquire(player,gen)
                        ctx:check(gen)
                        if owned and target.Parent and hum.Health>0 then
                            affected+=1
                            apply(player,character,hum,target,angle,i,#targets-1)
                        end
                        task.wait(.08)
                    end
                end
                if home and ctx:active(gen)then teleport(home)end
                ctx:statusText("owned targets: "..affected)
                if affected>0 then deniedSince=os.clock()
                elseif not warned and os.clock()-deniedSince>20 then
                    warned=true
                    notify("Control All","No target ownership confirmed. The server may reject the Blobman handshake.")
                end
                task.wait(.1)
            end
        end)
        if not success then ctx:fail(message,gen)end
    end)
end)
options:AddDropdown({Name="Action",Values={"Speed","Dance","Loop Kill","House Prison"},Default="Speed",Multi=false,Callback=function(value)
    stopDance();config.mode=value
end})
sectionSlider(options,"Target walkspeed",0,700,16,function(v)config.speed=v end)
options:AddToggle({Name="Whitelist friends",Default=false,Callback=function(v)config.friends=v end})
main:AddParagraph({Name="Dependency",Content="Uses an owned CreatureBlobman and the source script's CreatureGrab / CreatureRelease ownership handshake. The server decides whether ownership is granted. Active target count is shown above. Stop restores recorded speed and collision settings and removes this feature's constraints."})
end
