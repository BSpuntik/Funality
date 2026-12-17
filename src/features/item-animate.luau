do
local tab=Window:DrawTab({Name="Item Animate",Icon="key"})
local main=tab:AddSection({Name="Item selection",Position="left"})
local ctx=Rig.new("Item Animate",main);ctx.followOwnedSlots=true
local editor,gizmo
local slots={}
local parsing=false
local parseScript,parseScriptEnabled
local function setParsing(value)
    if value then
        if PointerState.editor then PointerState.editor:setEditing(false)end
        local char=LocalPlayer.Character;parseScript=char and char:FindFirstChild("GrabbingScript")
        if parseScript then parseScriptEnabled=parseScript.Enabled;parseScript.Enabled=false end
    elseif parseScript then
        if parseScript.Parent then parseScript.Enabled=parseScriptEnabled end
        parseScript=nil
    end
    if parsing or value then PointerState.editing=value;PointerState.camera=false;PointerState.changed:Fire()end
    parsing=value
end
local anchorName="Right Arm"
local anchorList
local input=game:GetService("UserInputService")
local function anchor(name)
    local char=LocalPlayer.Character
    return char and(char:FindFirstChild(name)or(name=="Right Arm"and char:FindFirstChild("RightHand"))or(name=="Left Arm"and char:FindFirstChild("LeftHand")))
end
local function active()return ctx.enabled and not ctx.working end
local function rebuild()
    ctx:stop();ctx:start(ctx.builder);ctx:sync(true)
end
editor=newTimeline("Item Animate",tab,{
    play=function()if not ctx.enabled then ctx.playRequested=true;ctx:start(ctx.builder);ctx:sync(true)end end,
    stop=function()ctx:stop();ctx:sync(false)end,
    selected=function(t)if anchorList and t then anchorList:SetDefault(t.anchor or"HumanoidRootPart")end end,
    validate=function(t)assert(type(t.toy)=="string"and t.toy:match("^[%w_]+$")and type(t.anchor)=="string","Invalid item track.")end,
})
local collisionPairs={}
local function preparePart(part)
    if not part:IsA("BasePart")then return end
    ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false);ctx:property(part,"Massless",true)
    local char=LocalPlayer.Character;if not char then return end
    collisionPairs[part]=collisionPairs[part]or{}
    for _,limb in ipairs(char:GetDescendants())do
        if limb:IsA("BasePart")and not collisionPairs[part][limb]then
            local constraint=ctx:resource(Instance.new("NoCollisionConstraint",part))
            constraint.Name="FunalityAnimatorNoCollision";constraint.Part0=part;constraint.Part1=limb
            collisionPairs[part][limb]=true
        end
    end
end
ctx.prepareToy=function(toy)
    local function prepare(object)
        preparePart(object)
        if object:IsA("BodyPosition")or object:IsA("BodyVelocity")then ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("BodyGyro")then ctx:property(object,"MaxTorque",Vector3.zero)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then ctx:property(object,"Enabled",false)end
        if object:IsA("WeldConstraint")and object.Name=="StickyWeld"then ctx:property(object,"Enabled",false)end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local function detachAvatarLinks(toy)
    local char=LocalPlayer.Character;if not char then return end
    local function examine(joint)
        local a,b
        if joint:IsA("WeldConstraint")or joint:IsA("Weld")or joint:IsA("Motor6D")then a=joint.Part0;b=joint.Part1
        elseif joint:IsA("RigidConstraint")then a=joint.Attachment0 and joint.Attachment0.Parent;b=joint.Attachment1 and joint.Attachment1.Parent end
        if a and b and((a:IsDescendantOf(toy)and b:IsDescendantOf(char))or(b:IsDescendantOf(toy)and a:IsDescendantOf(char)))then
            ctx:property(joint,"Enabled",false)
        end
    end
    for _,joint in ipairs(toy:GetDescendants())do examine(joint)end
    for _,joint in ipairs(char:GetDescendants())do examine(joint)end
end
ctx.takeToy=function(self,name,gen)
    self:check(gen)
    local t=self.buildTrack
    local toy=t and t.instance
    assert(toy and toy.Parent,"Select an existing "..name.." with Parsing Item. Item Animate never spawns replacement toys.")
    assert(not ToyUse[toy]or ToyUse[toy]==self,"The selected item is used by another feature.")
    local part=toyRoot(toy);assert(part,"The selected item has no physical root.")
    ToyUse[toy]=self
    table.insert(self.toys,{toy=toy,created=false,frame=toy:GetPivot(),part=part,linear=part.AssemblyLinearVelocity,angular=part.AssemblyAngularVelocity})
    self.prepareToy(toy);self:claim(part,gen)
    return toy,part
end
ctx.repairSlot=function(self,slot)
    if not slot.toy or not slot.toy.Parent then slot.track.instance=nil end
    self:stop();self:sync(false)
    self:statusText("item unavailable; select it again or Retry with the same item")
    notify("Item Animate","The selected item or ownership became unavailable. No replacement was spawned.")
end
local function update(dt)
    editor:tick(dt)
    for _,slot in ipairs(slots)do
        local base=anchor(slot.track.anchor)
        assert(base,"Anchor is missing: "..slot.track.anchor)
        slot.part.CFrame=base.CFrame*editor:transform(editor:sample(slot.track,editor.frame))
        if slot.controlled then slot.part.Size=slot.controlled.Size+Vector3.new(.3,.3,.3)end
    end
    -- Item-only synchronization avoids angular/linear feed-forward flinging the avatar.
    for _,slot in ipairs(slots)do
        local part=slot.controlled
        if part and part.Parent and slot.attachment and slot.attachment.Parent then
            local owned=isOwner(part)
            if slot.position then slot.position.Enabled=not owned end
            if slot.orientation then slot.orientation.Enabled=not owned end
            if owned then
                detachAvatarLinks(slot.toy)
                local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
                for piece,offset in pairs(slot.pieceOffsets or{})do
                    if piece.Parent then
                        preparePart(piece)
                        piece.CFrame=goal*offset
                        piece.AssemblyLinearVelocity=Vector3.zero;piece.AssemblyAngularVelocity=Vector3.zero
                    end
                end
            end
        end
    end
    if gizmo then gizmo:refresh()end
end
ctx.onStop=function()
    setParsing(false);editor.playing=false;ctx.buildTrack=nil
    if gizmo then gizmo:setEditing(false)end
    table.clear(slots);table.clear(collisionPairs)
end
ctx:bindToggle(main,function(gen)
    assert(#editor.tracks>0,"Select an existing item with Parsing Item first.")
    for _,t in ipairs(editor.tracks)do
        assert(t.instance and t.instance.Parent,"Select an existing "..t.toy.." for track "..t.label..". Presets do not spawn toys.")
    end
    if ctx.pendingDrop then
        local drop=ctx.pendingDrop;ctx.pendingDrop=nil
        local ok,err=ctx:invoke(drop.remote,gen,2,drop.toy);assert(ok,"Held item drop failed: "..tostring(err))
    end
    for _,t in ipairs(editor.tracks)do
        assert(anchor(t.anchor),"Missing item anchor: "..t.anchor)
        local slot={track=t,part=newRigTarget(ctx,"FunalityAnimatedItem"),building=true}
        table.insert(slots,slot)
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx.buildTrack=slot.track
        ctx:statusText("attaching item "..i.."/"..#slots)
        ctx:attach(slot,slot.track.toy,gen)
        detachAvatarLinks(slot.toy)
        slot.pieceOffsets={}
        local function register(piece)
            if piece:IsA("BasePart")then slot.pieceOffsets[piece]=slot.controlled.CFrame:ToObjectSpace(piece.CFrame);preparePart(piece)end
        end
        for _,piece in ipairs(slot.toy:GetDescendants())do register(piece)end
        ctx:listen(slot.toy.DescendantAdded,register)
        slot.building=false
    end
    ctx.buildTrack=nil;editor.playing=ctx.playRequested==true;ctx.playRequested=nil;ctx:watchSlots(slots)
end)
local function ownToy(part)
    for _,folder in ipairs(ownedFolders())do
        for _,toy in ipairs(folder:GetChildren())do if part==toy or part:IsDescendantOf(toy)then return toy end end
    end
end
local function parse(part)
    local toy=part and ownToy(part)
    assert(toy,"Click a real item in your own toy inventory.")
    assert(not ToyUse[toy],"This item belongs to an active feature; stop that feature first.")
    for _,t in ipairs(editor.tracks)do assert(t.instance~=toy,"This item is already parsed.")end
    local base=anchor(anchorName);assert(base,"Selected body anchor is missing.")
    local root=toyRoot(toy);assert(root,"Selected item is still loading.")
    local relative=base.CFrame:ToObjectSpace(root.CFrame)
    local x,y,z=relative:ToEulerAnglesXYZ()
    local p={x=relative.X,y=relative.Y,z=relative.Z,rx=math.deg(x),ry=math.deg(y),rz=math.deg(z)}
    for _,v in pairs(p)do assert(math.abs(v)<=3600,"Item pose is invalid.")end
    assert(math.max(math.abs(p.x),math.abs(p.y),math.abs(p.z))<=100,"Move within 100 studs of the selected item.")
    local binding
    local current=editor:current()
    if current and current.toy==toy.Name and(not current.instance or not current.instance.Parent)then binding=current end
    if not binding then for _,t in ipairs(editor.tracks)do if t.toy==toy.Name and(not t.instance or not t.instance.Parent)then binding=t;break end end end
    if binding then binding.instance=toy;editor:refresh()else
        editor:add({label=toy.Name,toy=toy.Name,anchor=anchorName,copy=false,instance=toy,keys={{frame=0,pose=p,ease="Linear"}}})
    end
    local ready=true
    for _,t in ipairs(editor.tracks)do if not t.instance or not t.instance.Parent then ready=false end end
    if ready then rebuild()else notify("Item Animate","Item bound. Select the remaining preset items before Enable/Play.")end
end
local function heldItem()
    for _,container in ipairs({Workspace,LocalPlayer.Character})do
        if container then
            local grab=container:FindFirstChild("GrabParts")
            local grabPart=grab and grab:FindFirstChild("GrabPart")
            local weld=grabPart and grabPart:FindFirstChildWhichIsA("WeldConstraint")
            local part=weld and(weld.Part1 or weld.Part0)
            if part and ownToy(part)then return part,grab end
        end
    end
    local char=LocalPlayer.Character
    if char then
        local tool=char:FindFirstChildOfClass("Tool")
        local handle=tool and(tool:FindFirstChild("Handle")or tool:FindFirstChildWhichIsA("BasePart"))
        if handle and ownToy(handle)then return handle end
        for _,folder in ipairs(ownedFolders())do for _,toy in ipairs(folder:GetChildren())do
            local hold=toy:FindFirstChild("HoldPart",true)
            local rigid=hold and hold:FindFirstChildWhichIsA("RigidConstraint",true)
            if rigid and rigid.Attachment1 and rigid.Attachment1:IsDescendantOf(char)then return toyRoot(toy),nil,toy end
        end end
    end
end
main:AddButton({Name="Parsing Item",Callback=function()
    if ctx.working then notify("Item Animate","Wait for the current attachment operation.");return end
    local part,grab,held=heldItem()
    if not part then notify("Item Animate","Hold one of your toys first, then press Parsing Item. No item was found in the current grab.");return end
    local toy=ownToy(part)
    if not toy or ToyUse[toy]then notify("Item Animate","This item is already used by an active feature.");return end
    if grab then
        local events=ReplicatedStorage:FindFirstChild("GrabEvents")
        local release=events and events:FindFirstChild("DestroyGrabLine")
        if not release then notify("Item Animate","DestroyGrabLine is unavailable; release the toy and use Pick Item with mouse.");return end
        local ok,err=pcall(function()release:FireServer(part)end)
        if not ok then notify("Item Animate",tostring(err));return end
        local actions=game:GetService("ContextActionService")
        for _,name in ipairs({"Throw","ZoomIn","ZoomOut","ZoomPC","Rotate"})do actions:UnbindAction(name)end
        RunService:UnbindFromRenderStep("dragBinding");RunService:UnbindFromRenderStep("buttonDistanceMoving")
        grab:Destroy()
        local script=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("GrabbingScript")
        if script and script.Enabled then script.Enabled=false;script.Enabled=true end
    end
    if held then
        local hold=held:FindFirstChild("HoldPart",true)
        local drop=hold and hold:FindFirstChild("DropItemRemoteFunction",true)
        if not drop then notify("Item Animate","This held item has no drop service.");return end
        -- The rig's bounded invoke wrapper owns the drop and attach attempt.
        ctx.pendingDrop={toy=held,remote=drop}
    end
    local ok,err=pcall(parse,part)
    if not ok then ctx.pendingDrop=nil;notify("Item Animate",tostring(err))else notify("Item Animate","Held item parsed. Choose Edit Item Animation to create keys.")end
end})
main:AddButton({Name="Pick Item with mouse",Callback=function()
    if gizmo then gizmo:setEditing(false)end
    setParsing(true);Window:SetVisible(false);notify("Item Animate","Click your toy. Escape cancels.")
end})
table.insert(lifecycle,input.InputBegan:Connect(function(key,processed)
    if not parsing then return end
    if key.KeyCode==Enum.KeyCode.Escape then setParsing(false);Window:SetVisible(true);return end
    if processed or key.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    setParsing(false)
    local ok,err=pcall(parse,LocalPlayer:GetMouse().Target)
    Window:SetVisible(true);if not ok then notify("Item Animate",tostring(err))end
end))
anchorList=main:AddDropdown({Name="Item anchor",Values={"HumanoidRootPart","Torso","Right Arm","Left Arm","Head","RightHand","LeftHand","UpperTorso"},Default="Right Arm",Multi=false,Persist=false,Callback=function(v)
    anchorName=v;local t=editor:current();if t then t.anchor=v end
end})
local rotationToggle
gizmo=createEditorGizmo({freezeCharacter=true,timeline=editor,name="FunalityItemAnimator",
    active=active,ensureReady=function()if not active()then notify("Item Animate","Enable the animation and wait for its items.");return false end;editor.playing=false;return true end,
    selection=function()local slot=slots[editor.selected];return editor.selected,slot and not slot.building and slot.part or nil end,
    targets=function()local list={};for i,s in ipairs(slots)do if not s.building then table.insert(list,{id=i,part=s.part})end end;return list end,
    select=function(i)editor.selected=i;editor:refresh()end,
    apply=function(i,world)
        editor.selected=i;local t=editor:current();local base=t and anchor(t.anchor);if not base then return end
        local f=base.CFrame:ToObjectSpace(world);local x,y,z=f:ToEulerAnglesXYZ()
        editor:capture({x=math.clamp(f.X,-100,100),y=math.clamp(f.Y,-100,100),z=math.clamp(f.Z,-100,100),rx=math.deg(x),ry=math.deg(y),rz=math.deg(z)})
    end,
    toggleRotation=function(v)rotationToggle:SetValue(v)end,
})
main:AddButton({Name="Edit Item Animation",Callback=function()gizmo:setEditing(not gizmo:isEditing())end})
rotationToggle=main:AddToggle({Name="Item rotation gizmo",Default=false,Persist=false,Callback=function(v)gizmo:setRotation(v)end})
main:AddParagraph({Name="Item animation workflow",Content="Hold a toy first, then press Parsing Item: the active grab is released and the same toy is animated. Pick Item with mouse is an optional alternative. Only selected existing items are used; this editor never spawns toys. Edit freezes your character until Done/Stop; item parts cannot collide with your avatar. Select a frame, move/rotate the proxy or enter XYZ/RXYZ: edits create keys automatically. Play interpolates all tracks; 0 to 360 rotation creates a full spin. Anchor Right Arm/RightHand to twirl a Kunai with the hand. Save preset stores the timeline; after loading, bind each preset track to an existing matching toy with Parsing Item. Missing items are never respawned. Selected toys are returned on Stop. Server ownership remains required for shared physics."})
end
