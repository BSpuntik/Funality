do
local tab=Window:DrawTab({Name="Player Animate",Icon="person-standing"})
local main=tab:AddSection({Name="Physical figure",Position="left"})
local ctx=Rig.new("Player Animate",main)
local editor,gizmo
local targetName=LocalPlayer.Name
local bodyName="Right Arm"
local figureOffset=Vector3.new(0,0,-8)
local target,root,parts,bases,originals,sources
local captureRoot
local selfFrame
local figureWalkSpeed=16
local input=game:GetService("UserInputService")
local proxies={}
local savedOwnerTimer=0
local ownershipWait={}
local autoPrepare=true
local startedSelfRagdoll=false
local ragdollTimer=0
local preparationHome,preparationCharacter
local rotationToggle,copyToggle
local allowed={Head=true,Torso=true,["Right Arm"]=true,["Left Arm"]=true,["Right Leg"]=true,["Left Leg"]=true}
local targetBindings,sourceBindings,poseDriver
local figureMotion=0
local function playerByName(name)for _,p in ipairs(Players:GetPlayers())do if p.Name==name then return p end end end
local function ragdolled(character)
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    local value=hum and hum:FindFirstChild("Ragdolled")or(character and character:FindFirstChild("Ragdolled"))
    return value and value.Value==true
end
local function ragdollRemote()
    local events=ReplicatedStorage:FindFirstChild("CharacterEvents")
    return events and events:FindFirstChild("RagdollRemote")
end
local function prepareFigure(gen)
    if ragdolled(target.Character)and(target~=LocalPlayer or not autoPrepare)then return end
    assert(autoPrepare,"Figure is standing. Enable Auto prepare figure or ragdoll it in-game first.")
    local char=target.Character
    local torso=char:FindFirstChild("Torso")or char:FindFirstChild("UpperTorso")or root
    ctx:statusText("preparing ragdoll and ownership")
    if target==LocalPlayer then
        local remote=ragdollRemote();assert(remote,"CharacterEvents.RagdollRemote is unavailable in this place.")
        remote:FireServer(root,3);startedSelfRagdoll=true
        local deadline=os.clock()+3
        repeat task.wait(.1);ctx:check(gen)until ragdolled(char)or os.clock()>deadline
        assert(ragdolled(char),"The server did not accept self ragdoll. Check anti-ragdoll settings and Retry.")
        return
    end
    local ownRoot=characterRoot();assert(ownRoot,"Your character is missing.")
    preparationHome=ownRoot.CFrame;preparationCharacter=LocalPlayer.Character
    if (torso.Position-ownRoot.Position).Magnitude>25 then
        ownRoot.CFrame=torso.CFrame*CFrame.new(0,5,8);ownRoot.AssemblyLinearVelocity=Vector3.zero
        task.wait(.15);ctx:check(gen)
    end
    ctx:claim(torso,gen)
    -- Bounded version of the supplied script's ColissionPallet/RagdollRSC.
    local toy,part=ctx:takeToy("PalletLightBrown",gen,true,torso.CFrame*CFrame.new(0,1,0))
    for _,piece in ipairs(toy:GetDescendants())do if piece:IsA("BasePart")then ctx:property(piece,"CanCollide",false)end end
    local main=toy:FindFirstChild("Main",true)
    if main and main~=part then
        local hold=ctx:resource(Instance.new("BodyPosition",main));hold.Name="FunalityFigurePrepare"
        hold.MaxForce=Vector3.new(1e7,1e7,1e7);hold.D=1500;hold.Position=main.Position+Vector3.new(0,100,0)
    end
    local deadline=os.clock()+3
    repeat
        ctx:check(gen);assert(torso.Parent,"Figure disappeared during preparation.")
        part.CFrame=torso.CFrame*CFrame.new(0,.5,0)
        part.AssemblyLinearVelocity=Vector3.new(0,-10,0)
        task.wait(.1)
    until ragdolled(char)or os.clock()>deadline
    deleteToy(toy)
    assert(ragdolled(char),"The server did not ragdoll the selected figure after the pallet preparation. Move closer, check safe-zone protection, then Retry.")
end
local function stop()ctx:stop();ctx:sync(false)end
editor=newTimeline("Player Animate",tab,{
    play=function()if not ctx.enabled then ctx.playRequested=true;ctx:start(ctx.builder);ctx:sync(true)end end,
    stop=stop,
    selected=function(t)if copyToggle and t then copyToggle:SetValue(t.copy==true)end end,
    validate=function(t)assert(allowed[t.part],"Unknown player body part.")end,
})
local function basis()
    local ownRoot=characterRoot()
    if target==LocalPlayer then return root.CFrame end
    assert(ownRoot,"Your character is missing.")
    return ownRoot.CFrame*CFrame.new(figureOffset)
end
local function basePose(name)
    local source=sources[name]
    local ownRoot=characterRoot()
    if poseDriver and ragdolled(LocalPlayer.Character)then return poseDriver:pose(name)end
    if sourceBindings then
        local transforms={}
        for part,binding in pairs(sourceBindings)do if binding.joint and binding.joint.Parent then transforms[part]=binding.joint.Transform end end
        return R6Figure.pose(sourceBindings,name,transforms)
    end
    return bases[name]
end
local function stabilizeSelf(dt)
    if target~=LocalPlayer then return end
    selfFrame=selfFrame or root.CFrame
    local previousPosition=selfFrame.Position
    local desired=selfFrame.Position
    if not PointerState.editing and Window.Toggle==false and not input:GetFocusedTextBox()then
        local camera=Workspace.CurrentCamera
        local move=Vector3.zero
        if camera then
            local look=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
            if look.Magnitude<.01 then look=Vector3.new(0,0,-1)else look=look.Unit end
            local right=look:Cross(Vector3.yAxis)
            if input:IsKeyDown(Enum.KeyCode.W)then move+=look end
            if input:IsKeyDown(Enum.KeyCode.S)then move-=look end
            if input:IsKeyDown(Enum.KeyCode.D)then move+=right end
            if input:IsKeyDown(Enum.KeyCode.A)then move-=right end
        end
        local hum=target.Character:FindFirstChildOfClass("Humanoid")
        if input.TouchEnabled and hum then move=hum.MoveDirection end
        if move.Magnitude>1 then move=move.Unit end
        desired+=move*figureWalkSpeed*dt
    end
    local ignore={target.Character}
    for _,controller in ipairs(FunControllers)do
        for _,entry in ipairs(controller.toys)do table.insert(ignore,entry.toy)end
        for _,object in ipairs(controller.resources)do if typeof(object)=="Instance"then table.insert(ignore,object)end end
    end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=ignore
    params.IgnoreWater=true;params.RespectCanCollide=true
    local floor=Workspace:Raycast(desired+Vector3.new(0,6,0),Vector3.new(0,-40,0),params)
    if floor and floor.Normal.Y>.55 then
        local hum=target.Character:FindFirstChildOfClass("Humanoid")
        local r6=target.Character:FindFirstChild("Torso")~=nil
        local clearance=(hum and hum.HipHeight or 0)+root.Size.Y*.5+(r6 and 2 or 0)
        local height=floor.Position.Y+math.max(2,clearance)
        if math.abs(height-selfFrame.Y)<=6 then
            local direction=desired-selfFrame.Position
            local wall=direction.Magnitude>.01 and Workspace:Raycast(selfFrame.Position,direction+direction.Unit*2,params)
            if not wall or wall.Normal.Y>.55 then
                local flat=Vector3.new(desired.X-selfFrame.X,0,desired.Z-selfFrame.Z)
                local orientation=selfFrame.Rotation
                if flat.Magnitude>.01 then orientation=orientation:Lerp(CFrame.lookAt(Vector3.zero,flat.Unit).Rotation,1-math.exp(-14*dt))end
                selfFrame=CFrame.new(desired.X,height,desired.Z)*orientation
            end
        end
    end
    -- Keep the physical root at the last supported pose even when no floor is found.
    figureMotion=dt>.0001 and(selfFrame.Position-previousPosition).Magnitude/dt or 0
    root.CFrame=selfFrame;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
end
local function hasOwnership(part,dt)
    if not part or not part.Parent then return false end
    if isOwner(part)then ownershipWait[part]=nil;return true end
    local waiting=ownershipWait[part]or{age=0,request=.3}
    ownershipWait[part]=waiting;waiting.age+=dt;waiting.request+=dt
    if waiting.age<=5 and waiting.request>=.3 then
        waiting.request=0;pcall(askOwner,part,true)
        if isOwner(part)then ownershipWait[part]=nil;return true end
    end
    return false
end
local function update(dt)
    assert(target and target.Character and root and root.Parent,"Figure character was removed.")
    if startedSelfRagdoll then
        ragdollTimer+=dt
        if ragdollTimer>=1 then
            ragdollTimer=0;local remote=ragdollRemote();if remote then remote:FireServer(root,3)end
        end
    end
    assert(ragdolled(target.Character),"Figure left ragdoll; use Retry to prepare it again.")
    stabilizeSelf(dt)
    if poseDriver then
        local speed=figureMotion
        if target~=LocalPlayer then local ownRoot=characterRoot();local hum=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid");speed=math.max(ownRoot and ownRoot.AssemblyLinearVelocity.Magnitude or 0,hum and hum.MoveDirection.Magnitude*hum.WalkSpeed or 0)end
        poseDriver:update(speed)
    end
    editor:tick(dt);savedOwnerTimer+=dt
    local reference=basis()
    if target~=LocalPlayer then
        if not hasOwnership(root,dt)then
            ctx:statusText("paused: waiting for root ownership; Retry figure ownership to request again")
            return
        end
        root.CFrame=reference;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    local poses={}
    for name in pairs(parts)do poses[name]=basePose(name)end
    local tracks={};for _,t in ipairs(editor.tracks)do tracks[t.part]=t end
    local unavailable={}
    for name,part in pairs(parts)do
        if not hasOwnership(part,dt)then
            table.insert(unavailable,name)
            if proxies[name]and part.Parent then proxies[name].CFrame=part.CFrame end
            continue
        end
        local t=tracks[name]
        local pose=poses[name]
        if t then
            pose=(t.copy and pose or bases[name])*editor:transform(editor:sample(t,editor.frame))
        end
        part.CFrame=reference*pose
        part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
        if proxies[name]then proxies[name].CFrame=part.CFrame;proxies[name].Size=part.Size+Vector3.new(.2,.2,.2)end
    end
    if #unavailable>0 then
        ctx:statusText("paused parts: "..table.concat(unavailable,", ").."; ownership requests limited to 5s")
    elseif not ctx.working then ctx:statusText("active")end
    if gizmo then gizmo:refresh()end
end
ctx.onStop=function()
    editor.playing=false
    if gizmo then gizmo:setEditing(false)end
    if originals then for part,entry in pairs(originals)do
        if part.Parent and isOwner(part)then
            local name=part.Name
            local reference=target==LocalPlayer and selfFrame or captureRoot
            part.CFrame=allowed[name]and targetBindings and reference and(reference*R6Figure.pose(targetBindings,name))or entry.frame
            part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
        end
    end end
    if preparationHome and preparationCharacter==LocalPlayer.Character then
        local ownRoot=characterRoot();if ownRoot then ownRoot.CFrame=preparationHome;ownRoot.AssemblyLinearVelocity=Vector3.zero end
    end
    preparationHome=nil;preparationCharacter=nil
    if poseDriver then poseDriver:stop();poseDriver=nil end
    if startedSelfRagdoll and root and root.Parent then
        local remote=ragdollRemote();if remote then pcall(function()remote:FireServer(root,0)end)end
    end
    if selfFrame and root and root.Parent and target==LocalPlayer then
        root.CFrame=selfFrame;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    selfFrame=nil;captureRoot=nil;targetBindings=nil;sourceBindings=nil;figureMotion=0;table.clear(ownershipWait)
    startedSelfRagdoll=false;ragdollTimer=0
    table.clear(proxies);parts=nil;bases=nil;originals=nil;sources=nil;target=nil;root=nil
end
ctx:bindToggle(main,function(gen)
    target=playerByName(targetName);assert(target and target.Character,"Select an available player.")
    root=target.Character:FindFirstChild("HumanoidRootPart")or target.Character:FindFirstChild("Torso")
    assert(root,"Figure root is unavailable.")
    targetBindings=R6Figure.capture(target.Character)
    sourceBindings=R6Figure.capture(LocalPlayer.Character)
    poseDriver=R6Figure.driver(ctx,LocalPlayer.Character,sourceBindings)
    if target==LocalPlayer then selfFrame=root.CFrame end
    prepareFigure(gen)
    if selfFrame then root.CFrame=selfFrame end
    parts={};bases={};originals={};sources={}
    local character=target.Character
    if target~=LocalPlayer then
        ctx:claim(root,gen)
        originals[root]={frame=root.CFrame,linear=root.AssemblyLinearVelocity,angular=root.AssemblyAngularVelocity}
        ctx:property(root,"CanCollide",false);ctx:property(root,"Massless",true)
    end
    local function prepareRagdollPart(piece)
        if piece:IsA("BasePart")and piece.Name=="RagdollLimbPart"then
            ctx:property(piece,"CanCollide",false);ctx:property(piece,"Massless",true)
        end
    end
    for _,piece in ipairs(character:GetDescendants())do prepareRagdollPart(piece)end
    ctx:listen(character.DescendantAdded,prepareRagdollPart)
    local reference=root.CFrame;captureRoot=reference
    local ownCharacter=LocalPlayer.Character
    for _,joint in ipairs(ownCharacter and ownCharacter:GetDescendants()or{})do
        if (joint:IsA("Motor6D")or joint:IsA("AnimationConstraint"))and joint.Part1 then sources[joint.Part1.Name]=joint end
    end
    for _,part in ipairs(character:GetChildren())do
        if part:IsA("BasePart")and allowed[part.Name]then
            ctx:claim(part,gen)
            parts[part.Name]=part;bases[part.Name]=R6Figure.pose(targetBindings,part.Name)
            originals[part]={frame=part.CFrame,linear=part.AssemblyLinearVelocity,angular=part.AssemblyAngularVelocity}
            ctx:property(part,"CanCollide",false);ctx:property(part,"Massless",true)
            proxies[part.Name]=newRigTarget(ctx,"FunalityFigureProxy")
        end
    end
    if preparationHome and preparationCharacter==LocalPlayer.Character then
        local ownRoot=characterRoot();if ownRoot then ownRoot.CFrame=preparationHome;ownRoot.AssemblyLinearVelocity=Vector3.zero end
    end
    preparationHome=nil;preparationCharacter=nil
    assert(next(parts),"No supported physical body parts were found.")
    for _,t in ipairs(editor.tracks)do assert(parts[t.part],"Selected figure has no "..t.part)end
    editor.playing=ctx.playRequested==true;ctx.playRequested=nil
    update(0);ctx:step(RunService.PreSimulation,update)
end)
local function names()local n={};for _,p in ipairs(Players:GetPlayers())do table.insert(n,p.Name)end;table.sort(n);return n end
local targets=main:AddDropdown({Name="Figure player",Values=names(),Default=LocalPlayer.Name,Multi=false,Persist=false,Callback=function(v)
    if v~=targetName then stop();targetName=v end
end})
sectionSlider(main,"Figure movement speed",1,40,16,function(v)figureWalkSpeed=v end)
main:AddToggle({Name="Auto prepare figure",Default=true,Callback=function(v)autoPrepare=v end})
main:AddButton({Name="Prepare and enable figure",Callback=function()ctx:stop();ctx:start(ctx.builder);ctx:sync(true)end})
main:AddButton({Name="Retry figure ownership",Callback=function()table.clear(ownershipWait);if ctx.enabled then ctx:statusText("retrying ownership")end end})
main:AddButton({Name="Refresh figure players",Callback=function()targets:SetValues(names())end})
local bodyNames={};for name in pairs(allowed)do table.insert(bodyNames,name)end;table.sort(bodyNames)
main:AddDropdown({Name="Figure body part",Values=bodyNames,Default="Right Arm",Multi=false,Persist=false,Callback=function(v)bodyName=v end})
main:AddButton({Name="Animate selected body part",Callback=function()
    for i,t in ipairs(editor.tracks)do if t.part==bodyName then editor.selected=i;editor:refresh();return end end
    editor:add({label=bodyName,part=bodyName,copy=true,keys={{frame=0,pose={x=0,y=0,z=0,rx=0,ry=0,rz=0},ease="Linear"}}})
end})
copyToggle=main:AddToggle({Name="Copy Anim",Default=true,Persist=false,Callback=function(v)local t=editor:current();if t then t.copy=v end end})
for _,axis in ipairs({"X","Y","Z"})do
    local defaults={X=0,Y=0,Z=-8}
    sectionSlider(main,"Figure offset "..axis,-50,50,defaults[axis],function(v)
        figureOffset=Vector3.new(axis=="X"and v or figureOffset.X,axis=="Y"and v or figureOffset.Y,axis=="Z"and v or figureOffset.Z)
    end,1)
end
gizmo=createEditorGizmo({freezeCharacter=true,timeline=editor,name="FunalityPlayerAnimator",
    active=function()return ctx.enabled and not ctx.working end,
    ensureReady=function()if not ctx.enabled or ctx.working then notify("Player Animate","Enable an owned ragdolled figure first.");return false end;editor.playing=false;return true end,
    selection=function()local t=editor:current();return t and t.part,t and proxies[t.part]end,
    targets=function()local t={};for name,part in pairs(proxies)do table.insert(t,{id=name,part=part})end;return t end,
    select=function(name)
        bodyName=name
        for i,t in ipairs(editor.tracks)do if t.part==name then editor.selected=i;editor:refresh();return end end
        editor:add({label=name,part=name,copy=true,keys={{frame=0,pose={x=0,y=0,z=0,rx=0,ry=0,rz=0},ease="Linear"}}})
    end,
    apply=function(name,world)
        local t=editor:current();if not(t and bases and bases[name])then return end
        local base=t.copy and basePose(name)or bases[name]
        local frame=(basis()*base):ToObjectSpace(world);local x,y,z=frame:ToEulerAnglesXYZ()
        editor:capture({x=math.clamp(frame.X,-100,100),y=math.clamp(frame.Y,-100,100),z=math.clamp(frame.Z,-100,100),rx=math.deg(x),ry=math.deg(y),rz=math.deg(z)})
    end,
    toggleRotation=function(v)rotationToggle:SetValue(v)end,
})
main:AddButton({Name="Edit Player Animation",Callback=function()gizmo:setEditing(not gizmo:isEditing())end})
rotationToggle=main:AddToggle({Name="Player rotation gizmo",Default=false,Persist=false,Callback=function(v)gizmo:setRotation(v)end})
main:AddParagraph({Name="Figure Grab animation",Content="Physical Figure Grab mode, not a local joint override. Auto prepare figure requests self ragdoll through the game remote; for another player it runs a bounded ownership and pallet ragdoll preparation from the supplied source. The server must accept it. Stop releases self ragdoll started here. R6 only. Bind poses come from joints, never scattered ragdoll positions. The independent R6 animation evaluator keeps idle/walk running during self ragdoll. Add body-part tracks, scrub frames, edit poses and Play. Copy Anim layers a selected track over your current vanilla pose; parts without tracks follow your pose. Copy off uses the target's captured pose. Shared visibility relies on server physics ownership. Self figure uses ground-supported WASD movement while menu is closed; the editor freezes the character until Done. This is controlled physical movement while ragdolled. Stop restores part properties and the captured physical pose; recovery from ragdoll belongs to the game."})
end
