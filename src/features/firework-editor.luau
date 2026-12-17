do
local tab=Window:DrawTab({Name="Firework Editor",Icon="move-3d"})
local main=tab:AddSection({Name="Parts",Position="left"})
local edit=tab:AddSection({Name="Edit selected",Position="right"})
local precision=tab:AddSection({Name="Fine adjustment",Position="right"})
local presets=tab:AddSection({Name="Editor presets",Position="left"})
local ctx=Rig.new("Firework Editor",main)
ctx.followOwnedSlots=true;ctx.inventoryMode="outside"
local entries,slots={},{}
local nextId,selected=1,nil
local rotation
local adding
local selecting=false
local controls={}
local list
local gizmo
local rotationToggle
local status=main:AddLabel("0 parts")
local presetName="my_layout"
local presetSelected=""
local function number(value,min,max)
    assert(type(value)=="number"and value==value and value>=min and value<=max,"Invalid editor coordinate.")
    return value
end
local function validate(data)
    assert(type(data)=="table"and data.schema==1 and type(data.parts)=="table"and #data.parts<=100,"Invalid Firework Editor preset.")
    assert(data.rotation==nil or type(data.rotation)=="boolean","Invalid rotation mode in editor preset.")
    local seen={}
    for _,entry in ipairs(data.parts)do
        number(entry.id,1,1000000);assert(entry.id%1==0 and not seen[entry.id],"Duplicate or invalid part ID.");seen[entry.id]=true
        for _,axis in ipairs({"x","y","z"})do number(entry[axis],-100,100)end
        for _,axis in ipairs({"rx","ry","rz"})do number(entry[axis],-180,180)end
    end
end
local function getSelected()
    for _,entry in ipairs(entries)do if entry.id==selected then return entry end end
end
local function refresh()
    local names={}
    for _,entry in ipairs(entries)do table.insert(names,"Part "..entry.id)end
    if #names==0 then names={"None"};selected=nil end
    list:SetValues(names)
    local entry=getSelected()
    if not entry and #entries>0 then entry=entries[1];selected=entry.id end
    list:SetDefault(entry and("Part "..entry.id)or"None")
    local free=inventoryCapacity()
    status:Edit(string.format("%d parts | %s free points",#entries,free and tostring(free)or"unknown"))
end
local function showEntry()
    local entry=getSelected()
    if not entry then return end
    selecting=true
    for key,control in pairs(controls)do control:SetValue(entry[key])end
    selecting=false
    if gizmo then gizmo:refresh()end
end
local function update(dt)
    local root=characterRoot()
    if not root then return end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-14*dt))or root.CFrame.Rotation
    local basis=CFrame.new(root.Position)*rotation
    for _,slot in ipairs(slots)do
        local e=slot.entry
        slot.part.CFrame=basis*CFrame.new(e.x,e.y,e.z)*CFrame.Angles(math.rad(e.rx),math.rad(e.ry),math.rad(e.rz))
        if slot.controlled then slot.part.Size=slot.controlled.Size+Vector3.new(.6,.6,.6)end
    end
    ctx:followSlots(slots,dt)
    if gizmo then gizmo:refresh()end
end
local function findSlot(id)
    for _,slot in ipairs(slots)do if slot.entry.id==id then return slot end end
end
local function makeSlot(entry,gen)
    ctx:check(gen)
    local target=ctx:resource(Instance.new("Part"))
    target.Name="FunalityEditorTarget";target.Anchored=true;target.Transparency=1
    target.CanCollide=false;target.CanQuery=false;target.CanTouch=false;target.Parent=Workspace
    local att=Instance.new("Attachment",target);att.Name="Attachment"
    local slot={entry=entry,part=target,building=true};table.insert(slots,slot)
    update(0)
    ctx:attach(slot,"FireworkSparkler",gen)
    slot.building=false
end
local function fillMissing(gen)
    local i=1
    while i<=#entries do
        ctx:check(gen)
        local entry=entries[i]
        if not findSlot(entry.id)then ctx:statusText("adding part "..entry.id);makeSlot(entry,gen)end
        i+=1
    end
end
local function addLive()
    if adding or ctx.working or not ctx.enabled then return end
    local gen=ctx.generation
    local token={};adding=token
    task.spawn(function()
        local ok,err=pcall(fillMissing,gen)
        if adding==token then adding=nil end
        if not ok then ctx:fail(err,gen)elseif ctx:active(gen)then ctx:statusText("active")end
    end)
end
ctx.onStop=function()if gizmo then gizmo:setEditing(false)end;adding=nil;rotation=nil;table.clear(slots)end
ctx:bindToggle(main,function(gen)
    ctx:leavePlot(gen)
    ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    fillMissing(gen)
    ctx:watchSlots(slots)
end)
list=main:AddDropdown({Name="Selected firework",Values={"None"},Default="None",Multi=false,Persist=false,Callback=function(v)
    selected=tonumber(tostring(v):match("^Part (%d+)$"));showEntry()
end})
main:AddButton({Name="Add FireworkSparkler",Callback=function()
    local ok,err=pcall(function()
        local free=inventoryCapacity()
        assert(free,"Inventory capacity is unavailable.")
        local reusable=0
        for _,folder in ipairs(ctx:inventoryFolders())do for _,toy in ipairs(folder:GetChildren())do
            if toy.Name=="FireworkSparkler"and not ToyUse[toy]and not toy:GetAttribute("AirflowPendingDelete")then reusable+=1 end
        end end
        assert(#entries+1<=#ctx.toys+reusable+math.floor(free/20),"Not enough inventory points for another layout part.")
    end)
    if not ok then notify("Firework Editor",err);return end
    if #entries>=100 then notify("Firework Editor","The layout limit is 100 parts.");return end
    local e={id=nextId,x=0,y=2,z=3,rx=0,ry=0,rz=0};nextId+=1
    table.insert(entries,e);selected=e.id;refresh();showEntry()
    if not ctx.enabled then ctx:start(ctx.builder);ctx:sync(true)else addLive()end
end})
main:AddButton({Name="Remove selected firework",Callback=function()
    if ctx.working or adding then notify("Firework Editor","Wait for the current add operation or press Stop first.");return end
    local entry=getSelected();if not entry then return end
    local slot=findSlot(entry.id)
    if slot then
        ctx:retireSlot(slot)
        local i=table.find(slots,slot);if i then table.remove(slots,i)end
        slot.part:Destroy()
        i=table.find(ctx.resources,slot.part);if i then table.remove(ctx.resources,i)end
    end
    table.remove(entries,table.find(entries,entry));selected=nil;refresh();showEntry()
end})
main:AddButton({Name="Clear firework layout",Callback=function()
    ctx:stop();ctx:sync(false);table.clear(entries);selected=nil;refresh()
end})
gizmo=createEditorGizmo({
    active=function()return ctx.enabled end,
    ensureReady=function()
        if #entries==0 then notify("Firework Editor","Add a FireworkSparkler first.");return false end
        if not ctx.enabled then ctx:start(ctx.builder);ctx:sync(true)end
        return true
    end,
    selection=function()
        local slot=selected and findSlot(selected)
        return selected,slot and not slot.building and slot.part or nil
    end,
    targets=function()
        local targets={}
        for _,slot in ipairs(slots)do if not slot.building and slot.part.Parent then table.insert(targets,{id=slot.entry.id,part=slot.part})end end
        return targets
    end,
    select=function(id)selected=id;refresh();showEntry()end,
    apply=function(id,frame)
        local root=characterRoot()
        if not root then return end
        for _,entry in ipairs(entries)do if entry.id==id then
            local basis=CFrame.new(root.Position)*(rotation or root.CFrame.Rotation)
            local relative=basis:ToObjectSpace(frame)
            local rx,ry,rz=relative:ToEulerAnglesXYZ()
            local function degrees(value)return(math.deg(value)+180)%360-180 end
            entry.x=math.clamp(relative.Position.X,-100,100);entry.y=math.clamp(relative.Position.Y,-100,100);entry.z=math.clamp(relative.Position.Z,-100,100)
            entry.rx=degrees(rx);entry.ry=degrees(ry);entry.rz=degrees(rz)
            showEntry();update(0);break
        end end
    end,
    toggleRotation=function(value)if rotationToggle then rotationToggle:SetValue(value)end end,
})
edit:AddButton({Name="Edit",Callback=function()gizmo:setEditing(not gizmo:isEditing())end})
rotationToggle=edit:AddToggle({Name="Rotation",Default=false,Callback=function(value)gizmo:setRotation(value)end})
for _,axis in ipairs({"x","y","z","rx","ry","rz"})do
    local angle=axis:sub(1,1)=="r"
    controls[axis]=precision:AddSlider({Name=(angle and"Rotation "or"Position ")..axis:sub(-1):upper(),
        Min=angle and -180 or -100,Max=angle and 180 or 100,Default=0,Round=angle and 0 or 1,Persist=false,
        Callback=function(v)local entry=getSelected();if entry and not selecting then entry[axis]=v end end})
end
precision:AddButton({Name="Place selected at mouse",Callback=function()
    local root,entry=characterRoot(),getSelected()
    if not(root and entry)then return end
    local hit=LocalPlayer:GetMouse().Hit
    if hit then
        local p=root.CFrame:PointToObjectSpace(hit.Position)
        entry.x=math.clamp(p.X,-100,100);entry.y=math.clamp(p.Y,-100,100);entry.z=math.clamp(p.Z,-100,100)
        showEntry()
    end
end})
local function snapshot()
    local parts={};for _,entry in ipairs(entries)do table.insert(parts,table.clone(entry))end
    return {schema=1,parts=parts,selected=selected,rotation=gizmo and gizmo:isRotation()or false}
end
local function apply(data)
    validate(data);ctx:stop();ctx:sync(false);table.clear(entries)
    nextId=1
    for _,entry in ipairs(data.parts)do table.insert(entries,table.clone(entry));nextId=math.max(nextId,entry.id+1)end
    selected=data.selected;if rotationToggle then rotationToggle:SetValue(data.rotation==true)end;refresh();showEntry()
end
Config:registerExtra("firework-editor",{get=snapshot,set=apply,validate=validate})
local presetValues=Config:listDocuments("editor");if #presetValues==0 then presetValues={"None"}end
presetSelected=presetValues[1]~="None"and presetValues[1]or""
local presetList=presets:AddDropdown({Name="Firework preset",Values=presetValues,Default=presetValues[1],Multi=false,Persist=false,Callback=function(v)presetSelected=v=="None"and""or v end})
presets:AddTextbox({Name="Firework preset name",Default=presetName,Finished=true,Persist=false,Callback=function(v)presetName=v end})
local function presetAction(fn)
    local ok,result=pcall(fn);notify("Firework Editor",ok and(result or"Done")or result)
end
presets:AddButton({Name="Save firework preset",Callback=function()presetAction(function()
    local name,where=Config:saveDocument("editor",presetName,snapshot())
    local values=Config:listDocuments("editor");presetList:SetValues(values);presetList:SetDefault(name)
    return"Saved "..name.." ("..where..")"
end)end})
presets:AddButton({Name="Load firework preset",Callback=function()presetAction(function()
    apply(Config:readDocument("editor",presetSelected~=""and presetSelected or presetName))
    return"Layout loaded. Enable Firework Editor to spawn it."
end)end})
presets:AddButton({Name="Delete firework preset",Callback=function()presetAction(function()
    Config:deleteDocument("editor",presetSelected~=""and presetSelected or presetName)
    local values=Config:listDocuments("editor");if #values==0 then values={"None"}end
    presetList:SetValues(values);presetList:SetDefault(values[1]);return"Preset deleted."
end)end})
edit:AddParagraph({Name="Placement",Content="Press Edit, then drag a firework directly with the cursor or use its movement arrows. Turn Rotation on to rotate with the rings. Use the floating Rotation/Done toolbar or Escape to finish. Numeric fine adjustment is optional; presets save all mouse edits."})
end
