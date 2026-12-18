do
local tab=Window:DrawTab({Name="Saturn",Icon="orbit"})
local main=tab:AddSection({Name="Saturn",Position="left"})
local options=tab:AddSection({Name="Planet and ring",Position="right"})
local ctx=Rig.new("Saturn",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
local bodySegments,ringSegments=8,16
local ringMaterial="PalletLightBrown"
local radius,ringRadius,height,tilt,speed=9,17,28,25,.25
local slots={}
local center
local phase=0
local mode="Follow me"
local selected=""
local preparing,barrierFailed=false,false
local modeControl,playerControl
local parts=main:AddLabel("42 pallets")
local function targetRoot()
    if mode=="Follow me"then return characterRoot()end
    if mode=="Follow player"then
        for _,player in ipairs(Players:GetPlayers())do
            if player.Name==selected then
                return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            end
        end
    end
end
local function canFollow(root)
    if not root or mode=="Frozen"then return false end
    if not ctx.plot or insidePlot(ctx.plot,root)or SharedState.BarrierDisabled then return true end
    if not preparing and not barrierFailed then
        preparing=true
        local gen=ctx.generation
        task.spawn(function()
            local ok,err=pcall(function()ctx:ensureHouseBarrier(gen)end)
            if not ctx:active(gen)then return end
            preparing=false
            if not ok then
                barrierFailed=true
                modeControl:SetDefault("Frozen")
                notify("Saturn",tostring(err).." Planet is frozen. Select a follow mode to retry.")
            else ctx:statusText("active")end
        end)
    end
    return false
end
local function update(dt)
    local root=targetRoot()
    local follow=canFollow(root)
    if not center then
        local fallback=characterRoot();if not fallback then return end
        center=(root or fallback).Position+Vector3.new(0,height,0)
    end
    if follow then
        local desired=root.Position+Vector3.new(0,height,0)
        center=(center-desired).Magnitude<80 and center:Lerp(desired,1-math.exp(-10*dt))or desired
    end
    phase+=dt*speed
    local sphere=CFrame.new(center)*CFrame.Angles(0,phase,0)
    local ring=CFrame.new(center)*CFrame.Angles(0,phase*.3,math.rad(tilt))
    for _,slot in ipairs(slots)do
        if slot.kind=="body"then
            local lat,yaw=slot.latitude,slot.angle
            local normal=Vector3.new(math.cos(lat)*math.cos(yaw),math.sin(lat),math.cos(lat)*math.sin(yaw))
            local tangent=Vector3.new(-math.sin(yaw),0,math.cos(yaw))
            slot.part.CFrame=sphere*CFrame.fromMatrix(normal*radius,tangent,normal,tangent:Cross(normal))
        elseif slot.kind=="ring"then
            local position=Vector3.new(math.cos(slot.angle)*ringRadius,0,math.sin(slot.angle)*ringRadius)
            local tangent=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            slot.part.CFrame=ring*CFrame.fromMatrix(position,tangent,Vector3.yAxis,tangent:Cross(Vector3.yAxis))
        else
            local position=Vector3.new(math.cos(slot.angle)*(ringRadius+.6),.4,math.sin(slot.angle)*(ringRadius+.6))
            local tangent=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            slot.part.CFrame=ring*CFrame.lookAt(position,position+tangent,Vector3.yAxis)
        end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()table.clear(slots);center=nil;preparing=false;barrierFailed=false end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"or other.title=="Centipede"then other:stop();other:sync(false)end
    end
    if mode=="Follow player"then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    for _,lat in ipairs({-math.pi/4,0,math.pi/4})do
        for i=1,bodySegments do
            table.insert(slots,{kind="body",latitude=lat,angle=(i-1)/bodySegments*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnBody")})
        end
    end
    for _,lat in ipairs({-math.pi/2,math.pi/2})do
        table.insert(slots,{kind="body",latitude=lat,angle=0,part=newRigTarget(ctx,"FunalitySaturnPole")})
    end
    if ringMaterial~="FireworkSparkler"then
        for i=1,ringSegments do
            table.insert(slots,{kind="ring",angle=(i-1)/ringSegments*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnRing")})
        end
    end
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,"PalletLightBrown",gen,alignToyPanel)
    end
    local pallets=#slots
    local sparkCount=0
    if ringMaterial~="PalletLightBrown"then
        sparkCount=ctx:fitToyCount("FireworkSparkler",ringSegments,1)
        for i=1,sparkCount do
            local slot={kind="spark",angle=(i-1)/sparkCount*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnSparkler")}
            table.insert(slots,slot);update(0)
            ctx:statusText("adding ring sparkler "..i.."/"..sparkCount)
            ctx:attach(slot,"FireworkSparkler",gen,alignPartLength)
        end
    end
    parts:Edit(pallets.." pallets"..(sparkCount>0 and(" + "..sparkCount.." sparklers")or""))
    ctx:watchSlots(slots)
end)
local function rebuild()
    local pallets=bodySegments*3+2+(ringMaterial~="FireworkSparkler"and ringSegments or 0)
    parts:Edit(pallets.." pallets"..(ringMaterial~="PalletLightBrown"and(" + up to "..ringSegments.." sparklers")or""))
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Saturn","Enable or Retry Saturn to rebuild.")end
end
modeControl=main:AddDropdown({Name="Saturn follow mode",Values={"Follow me","Follow player","Frozen"},Default="Follow me",Multi=false,Callback=function(v)
    mode=v;barrierFailed=false
end})
local function playerNames()
    local names={}
    for _,player in ipairs(Players:GetPlayers())do if player~=LocalPlayer then table.insert(names,player.Name)end end
    table.sort(names)
    return names
end
local names=playerNames();selected=names[1]or""
playerControl=main:AddDropdown({Name="Saturn player",Values=names,Default=names[1],Multi=false,Persist=false,Callback=function(v)
    selected=tostring(v or"");barrierFailed=false
end})
local function refreshPlayers()
    local values=playerNames();playerControl:SetValues(values)
    if selected~=""then playerControl:SetDefault(selected)end
end
table.insert(lifecycle,Players.PlayerAdded:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))
table.insert(lifecycle,Players.PlayerRemoving:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))
main:AddButton({Name="Freeze Saturn here",Callback=function()modeControl:SetDefault("Frozen")end})
main:AddButton({Name="Saturn follow me",Callback=function()modeControl:SetDefault("Follow me")end})
main:AddButton({Name="Give Saturn to player",Callback=function()
    if selected==""then notify("Saturn","Select a player first.");return end
    modeControl:SetDefault("Follow player")
end})
Config:registerExtra("saturn-target",{
    get=function()return{player=selected}end,
    validate=function(value)assert(type(value)=="table"and type(value.player)=="string"and #value.player<=50,"Invalid Saturn target.")end,
    set=function(value)selected=value.player;playerControl:SetDefault(selected)end,
})
options:AddDropdown({Name="Saturn ring material",Values={"PalletLightBrown","FireworkSparkler","Pallet + Firework"},Default="PalletLightBrown",Multi=false,Callback=function(v)
    if v~=ringMaterial then ringMaterial=v;rebuild()end
end})
sectionSlider(options,"Planet segments per latitude",6,12,8,function(v)v=math.floor(v);if v~=bodySegments then bodySegments=v;rebuild()end end)
sectionSlider(options,"Saturn ring segments",10,32,16,function(v)v=math.floor(v);if v~=ringSegments then ringSegments=v;rebuild()end end)
sectionSlider(options,"Planet radius",5,18,9,function(v)radius=v end,1)
sectionSlider(options,"Ring radius",12,35,17,function(v)ringRadius=v end,1)
sectionSlider(options,"Height above player",15,65,28,function(v)height=v end)
sectionSlider(options,"Ring tilt",0,80,25,function(v)tilt=v end)
sectionSlider(options,"Saturn rotation speed",0,2,.25,function(v)speed=v end,2)
main:AddParagraph({Name="Building",Content="Builds in a free or owned house. Freeze locks position while rotation continues; Follow me returns it to you; Give Saturn to player makes your planet follow the selected player. A missing player pauses movement. Outdoor following prepares House Barrier automatically. Ring: pallets, sparklers, or both; sparkler count fits capacity."})
end
