do
local function initializeSparkerText()
-- SPARKER_FONT
local tab=Window:DrawTab({Name="Sparker Text",Icon="type"})
local main=tab:AddSection({Name="Sparker Text",Position="left"})
local placement=tab:AddSection({Name="Target and placement",Position="left"})
local settings=tab:AddSection({Name="Writing",Position="right"})
local appearance=tab:AddSection({Name="Extra local trail",Position="right"})
local ctx=Rig.new("Sparker Text",main);ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true;ctx.needsPlot=true
local text="привет"
local size,speed,height=12,90,28
local spacing,lineGap,penLift=.25,.5,.5
local wanted=4
local repeatText,pause=true,1
local offsetX,offsetZ,yaw,tilt=0,0,0,0
local mode,selected="Follow me","None"
local enhanced=false
local trailWidth,trailLifetime,trailColor=.2,4,Color3.fromRGB(100,255,220)
local styleVersion=0
local layout=Font.compile(text,spacing,lineGap)
local slots,routes={},{}
local longest,travel,waiting=0,0,0
local finished=false
local anchor,frozenAnchor,homeState
local tokens,cursor,labelTime=0,0,0
local textBox,modeControl,playerControl
local progress=main:AddLabel("Ready to write")
local capacityLabel=main:AddLabel("House: 600 points, 15 reserved; sparkler: 20 points")
local frozenRoot,lastSpawnAt
-- Costs from the user-provided game catalog; all other listed toys cost five.
-- Explicit native SpacePoints metadata takes precedence when present.
local houseCosts={}
for cost,names in pairs({
    [10]="BallBasketball BallMagicLight BombBalloon BombDarkMatter BombMissile CounterSink FactoryLight FanElectricLittle FireExtinguisher FireworkMissile FlagUnitedStatesOfAmerica FlyingToyHelicopter FlyingToyPlane FlyingToyUfo FridgeBlack FutureAngularDesk JapaneseLantern LightLampDeskLampBent LightLampGray MineralCrystalPink NpcRobloxianMascot PlantPottedTreeChristmas PoopPile PoopPileSparkle PresentBig PresentSmall RollerGrayPurple Snowflake SpookyCandle1 SpookyCandle3 SpookyCandle5 SpotlightBlue SpotlightCyan SpotlightCyanBlue SpotlightCyanGreen SpotlightGreen SpotlightMagenta SpotlightMagentaBlue SpotlightMagentaRed SpotlightRed SpotlightWhite SpotlightYellow SpotlightYellowGreen SpotlightYellowRed SprayCanWD TeapotUtah ToyAnimalBear ToyAnimalDuck ToyAnimalFrog ToyAnimalTiger ToyAnimalUnicorn TractorGreen TractorOrange TractorRed YouDecoy YouFigurine",
    [15]="BubbleBlower MidiMaker PetSnowman PetTurkeyLeg PlayhouseGingerbread YouLittle",
    [20]="Campfire FireworkSparkler FloatingIsland",
    [25]="CreatureBlobman CreatureRobot DiscoColorBall FireworkSmokeBomb JukeboxBlue JukeboxOrange",
})do for name in names:gmatch("%S+")do houseCosts[name]=cost end end
local function houseFolder()
    local items=Workspace:FindFirstChild("PlotItems")
    return ctx.plot and items and items:FindFirstChild(ctx.plot.Name)
end
function ctx:inventoryFolders()
    local folder=houseFolder();return folder and{folder}or{}
end
local function houseBudget()
    local folder=houseFolder();assert(folder,"Your house toy inventory is unavailable.")
    local used,reusable=15,0
    for _,toy in ipairs(folder:GetChildren())do if toy:IsA("Model")or toy:IsA("BasePart")then
        local value=tonumber(toy:GetAttribute("SpacePoints"))
        local counter=toy:FindFirstChild("SpacePoints")
        if not value and counter and(counter:IsA("IntValue")or counter:IsA("NumberValue"))then value=tonumber(counter.Value)end
        if not value or value~=value or value<0 or value>600 then value=houseCosts[toy.Name]or 5 end
        used+=value
        if toy.Name=="FireworkSparkler"and not ToyUse[toy]and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete")then
            local part=ctx:toyPart(toy);if part and not part.Anchored then reusable+=1 end
        end
    end end
    local free=math.max(0,600-used)
    capacityLabel:Edit(string.format("House: %d / 600 points | %d free | %d reusable writers",used,free,reusable))
    return free,reusable
end
-- The normal player's 100-point counter is unrelated to house inventory.
function ctx:waitToyCapacity(_,gen)
    local deadline=os.clock()+3
    local free=houseBudget()
    while free<20 and os.clock()<deadline do self:check(gen);task.wait(.1);free=houseBudget()end
    self:check(gen);assert(free>=20,"House is full: one new sparkler needs 20 free house points (600 total, 15 reserved).")
end
local function fitHouseWriters()
    local free,reusable=houseBudget()
    local count=math.min(wanted,math.floor(free/20)+reusable)
    assert(count>=1,"House is full: one new sparkler needs 20 free house points (600 total, 15 reserved).")
    if count<wanted then notify("Sparker Text",string.format("House has %d free points: using %d of %d writers.",free,count,wanted))end
    return count
end
local function freezeSpawnRoot()
    if frozenRoot then return end
    frozenRoot=characterRoot();assert(frozenRoot,"Character is unavailable.")
    ctx:property(frozenRoot,"Anchored",true)
end
local function unfreezeSpawnRoot()
    local root=frozenRoot;frozenRoot=nil
    local saved=root and ctx.properties[root]
    local entry=saved and saved.Anchored
    if entry then
        if root.Parent and root.Anchored==entry.value then root.Anchored=entry.old end
        saved.Anchored=nil;if not next(saved)then ctx.properties[root]=nil end
    end
end
local function describe()
    progress:Edit(string.format("%d characters | %d lines | %.1f x %.1f studs | %d writers",layout.characters,layout.lines,layout.width*size,layout.height*size,#slots))
end
local function restart()
    travel=0;waiting=0;finished=false
    for _,slot in ipairs(slots)do
        for _,trail in ipairs(slot.trails or{})do if trail.Parent then pcall(function()trail:Clear()end)end end
        if slot.extra then pcall(function()slot.extra:Clear()end)end
    end
end
local function replan(nextLayout)
    layout=nextLayout or Font.compile(text,spacing,lineGap)
    routes,longest=Font.routes(layout,math.max(1,#slots),penLift)
    restart();describe()
end
local function rootForMode()
    if mode=="Follow me"then return characterRoot()end
    if mode=="Follow player"then
        for _,player in ipairs(Players:GetPlayers())do if player.Name==selected then return player.Character and player.Character:FindFirstChild("HumanoidRootPart")end end
    end
end
local function capture(root)
    if not root then return end
    local direction=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if direction.Magnitude<.001 then direction=Vector3.new(0,0,-1)end
    return CFrame.new(root.Position)*CFrame.lookAt(Vector3.zero,direction.Unit)
end
local function restoreHome(gen)
    local state=homeState
    if state and state.character==LocalPlayer.Character and state.root.Parent then
        state.root.CFrame=state.frame;state.root.AssemblyLinearVelocity=Vector3.zero
    end
    homeState=nil;ctx.suspended=false
    if gen then task.wait(.2);ctx:check(gen)end
end
-- Every initial/replacement toy comes from the owned house. Repairs suspend
-- following, visit that house, and restore the caller's position afterward.
local takeToy=ctx.takeToy
function ctx:takeToy(name,gen,fresh,_,skipClaim)
    local root=characterRoot();assert(root,"Character is unavailable.")
    local repair=not self.working
    if repair then homeState={root=root,character=LocalPlayer.Character,frame=root.CFrame};self.suspended=true end
    local ok,toy,part=pcall(function()
        self:ensurePlot(gen);freezeSpawnRoot()
        if lastSpawnAt then local waitFor=.5-(os.clock()-lastSpawnAt);if waitFor>0 then task.wait(waitFor);self:check(gen)end end
        local inPlot=LocalPlayer:FindFirstChild("InPlot")
        assert(insidePlot(self.plot,root)and(not inPlot or inPlot.Value),"House entry was lost before spawning a writer. Retry Sparker Text.")
        local spawnFrame=self.plot.PlotArea.CFrame*CFrame.new(0,-5,0)
        local result,physical=takeToy(self,name,gen,fresh,spawnFrame,skipClaim)
        lastSpawnAt=os.clock();return result,physical
    end)
    if repair and self:active(gen)then unfreezeSpawnRoot();restoreHome(gen)end
    if not ok then error(toy,0)end
    return toy,part
end
local function scanTrails(slot)
    slot.trails={}
    if slot.toy and slot.toy.Parent then
        for _,object in ipairs(slot.toy:GetDescendants())do
            if object:IsA("Trail")and object.Name~="FunalitySparkerTextTrail"then table.insert(slot.trails,object)end
        end
    end
    slot.scanTime=0
end
local function style(slot)
    if slot.extra then
        slot.extra.Lifetime=trailLifetime;slot.extra.Color=ColorSequence.new(trailColor)
        slot.extraAttachment0.Position=slot.tip+slot.ribbonAxis*trailWidth*.5
        slot.extraAttachment1.Position=slot.tip-slot.ribbonAxis*trailWidth*.5
    end
    slot.styleVersion=styleVersion
end
local function ensureRibbon(slot)
    local part=slot.controlled
    if not part or not part.Parent or not slot.tip or(slot.extra and slot.extra.Parent)then return end
    local a=ctx:resource(Instance.new("Attachment"));a.Name="FunalityTextRibbon0";a.Parent=part
    local b=ctx:resource(Instance.new("Attachment"));b.Name="FunalityTextRibbon1";b.Parent=part
    local trail=ctx:resource(Instance.new("Trail"));trail.Name="FunalitySparkerTextTrail"
    trail.Attachment0=a;trail.Attachment1=b;trail.FaceCamera=true;trail.LightEmission=1;trail.LightInfluence=0;trail.MinLength=.01;trail.Enabled=false;trail.Parent=part
    slot.extra=trail;slot.extraAttachment0=a;slot.extraAttachment1=b;slot.extras={trail,a,b}
    style(slot)
end
local function align(slot,toy,part,attachment)
    for _,object in ipairs(slot.extras or{})do
        object:Destroy();local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    local bounds=part.Size
    local axis=bounds.Y>=bounds.X and bounds.Y>=bounds.Z and Vector3.yAxis or(bounds.X>=bounds.Z and Vector3.xAxis or Vector3.zAxis)
    local length=math.max(bounds.X,bounds.Y,bounds.Z)
    local up=math.abs(axis.Y)>.95 and Vector3.xAxis or Vector3.yAxis
    slot.tip=axis*length*.5;slot.ribbonAxis=up
    attachment.CFrame=CFrame.lookAt(slot.tip,slot.tip+axis,up)
    scanTrails(slot);slot.extras={};slot.extra=nil
    -- This optional ribbon is client decoration. Native sparkler effects and
    -- their server-visible settings are never replaced with a fake text model.
    if enhanced then ensureRibbon(slot)end
    style(slot)
end
local function update(dt)
    local target=not ctx.suspended and rootForMode()
    if not anchor then anchor=mode=="Frozen"and frozenAnchor or capture(target or characterRoot());if not anchor then return end end
    if target then
        local desired=capture(target)
        anchor=CFrame.new(desired.Position)*anchor.Rotation:Lerp(desired.Rotation,1-math.exp(-9*dt))
    end
    if ctx.ready and not ctx.suspended and not finished then
        if waiting>0 then
            waiting=math.max(0,waiting-dt)
            if waiting==0 then travel=0 end
        else
            travel=math.min(longest,travel+dt*math.min(speed/size,longest/.2))
            if travel>=longest then if repeatText then waiting=math.max(.05,pause)else finished=true end end
        end
    end
    local base=anchor*CFrame.new(offsetX,height+layout.height*size*.5,offsetZ)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(math.rad(tilt),0,0)
    for i,slot in ipairs(slots)do
        local point,draw=Font.sample(routes[i],travel)
        slot.part.CFrame=base*CFrame.new(point[1]*size,point[2]*size,point[3]*size)
        draw=draw and ctx.ready and not ctx.suspended and not finished and waiting==0 and not slot.building
        slot.scanTime=(slot.scanTime or 0)+dt;if slot.scanTime>1 then scanTrails(slot)end
        for _,trail in ipairs(slot.trails or{})do if trail.Parent then ctx:property(trail,"Enabled",draw)end end
        if slot.extra then
            if slot.styleVersion~=styleVersion then style(slot)end
            slot.extra.Enabled=enhanced and draw
        end
    end
    ctx:followSlots(slots,dt)
    tokens=math.min(2,tokens+dt*9)
    while tokens>=1 and #slots>0 do cursor=cursor%#slots+1;local slot=slots[cursor];if slot.controlled and slot.controlled.Parent then askOwner(slot.controlled,true)end;tokens-=1 end
    if ctx.ready then
        for _,slot in ipairs(slots)do
            if not slot.building and(not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent or not slot.attachment or not slot.attachment.Parent or not slot.position or not slot.position.Parent or not slot.orientation or not slot.orientation.Parent)then ctx:repairSlot(slot);break end
        end
    end
    labelTime+=dt
    if ctx.ready and labelTime>=.25 then
        labelTime=0
        local state=finished and"done"or(waiting>0 and"pause"or string.format("writing %d%%",math.floor(travel/math.max(longest,.001)*100)))
        if mode=="Follow player"and not target then state="waiting for "..selected.." | "..state end
        progress:Edit(string.format("%s | %d writers | %.1f x %.1f studs",state,#slots,layout.width*size,layout.height*size))
    end
end
ctx.onStop=function()
    unfreezeSpawnRoot();restoreHome();ctx.ready=false;ctx.suspended=false;lastSpawnAt=nil
    table.clear(slots);table.clear(routes);anchor=nil;tokens=0;cursor=0;finished=false;travel=0;waiting=0
end
ctx:bindToggle(main,function(gen)
    if mode=="Follow player"then assert(rootForMode(),"Choose a player with a spawned character before building.")end
    if SharedState.HandCarry then SharedState.HandCarry:releaseCarry()end
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Centipede"or other.title=="Control All"or other.title=="Realistic Cat"or other.title=="UFO"then other:stop();other:sync(false)end
    end
    ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
    local root=characterRoot();assert(root,"Character is unavailable.")
    ctx.suspended=true;freezeSpawnRoot()
    local count=fitHouseWriters()
    for i=1,count do table.insert(slots,{part=newRigTarget(ctx,"FunalitySparkerText "..i),building=true})end
    replan();update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building writer "..i.."/"..count);ctx:attach(slot,"FireworkSparkler",gen,align);slot.building=false
    end
    unfreezeSpawnRoot();ctx.suspended=false;houseBudget()
    anchor=mode=="Frozen"and frozenAnchor or capture(rootForMode()or characterRoot());ctx.ready=true;update(0)
end)
textBox=main:AddTextbox({Name="Sparker text",Default=text,Placeholder="English / Russian text",Finished=true,Callback=function(v)
    if v==text then return end
    local ok,result=pcall(Font.compile,tostring(v),spacing,lineGap)
    if not ok then notify("Sparker Text",tostring(result));if textBox then textBox:SetValue(text)end;return end
    text=tostring(v);replan(result)
end})
main:AddButton({Name="Replay Sparker Text",Callback=restart})
modeControl=placement:AddDropdown({Name="Sparker follow mode",Values={"Follow me","Follow player","Frozen"},Default=mode,Multi=false,Callback=function(v)
    if v=="Frozen"then frozenAnchor=anchor or capture(rootForMode()or characterRoot());anchor=frozenAnchor end
    mode=v
end})
local function playerNames()
    local names={};for _,player in ipairs(Players:GetPlayers())do if player~=LocalPlayer then table.insert(names,player.Name)end end
    table.sort(names);if #names==0 then table.insert(names,"None")end;return names
end
local names=playerNames();selected=names[1]
playerControl=placement:AddDropdown({Name="Sparker player",Values=names,Default=selected,Multi=false,Persist=false,Callback=function(v)selected=tostring(v or"None")end})
placement:AddButton({Name="Freeze Sparker Text here",Callback=function()modeControl:SetDefault("Frozen")end})
placement:AddButton({Name="Sparker Text follow me",Callback=function()modeControl:SetDefault("Follow me")end})
placement:AddButton({Name="Give Sparker Text to player",Callback=function()
    if selected=="None"then notify("Sparker Text","Choose a player first.");return end
    modeControl:SetDefault("Follow player")
end})
local function refreshPlayers()
    local values=playerNames();if not table.find(values,selected)then table.insert(values,selected)end
    playerControl:SetValues(values);playerControl:SetDefault(selected)
end
for _,signal in ipairs({Players.PlayerAdded,Players.PlayerRemoving})do table.insert(lifecycle,signal:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))end
Config:registerExtra("sparker-text-target",{
    get=function()return{player=selected}end,
    validate=function(v)assert(type(v)=="table"and type(v.player)=="string"and #v.player<=50,"Invalid Sparker Text target.")end,
    set=function(v)selected=v.player;refreshPlayers()end,
})
sectionSlider(settings,"Sparker letter size",2,40,12,function(v)size=v;describe()end,1)
sectionSlider(settings,"Sparker writing speed",5,250,90,function(v)speed=v end)
sectionSlider(settings,"Sparker writers",1,29,4,function(v)
    v=math.floor(v);if v~=wanted then wanted=v;if ctx.enabled then notify("Sparker Text","Use Retry Sparker Text to change the writer count.")end end
end)
settings:AddToggle({Name="Repeat Sparker Text",Default=true,Callback=function(v)repeatText=v;if v and finished then restart()end end})
sectionSlider(settings,"Sparker repeat pause",0,5,1,function(v)pause=v end,1)
sectionSlider(settings,"Sparker letter spacing",.1,1,.25,function(v)spacing=v;replan()end,2)
sectionSlider(settings,"Sparker line spacing",.25,2,.5,function(v)lineGap=v;replan()end,2)
sectionSlider(settings,"Sparker pen lift",.1,2,.5,function(v)penLift=v;replan()end,2)
sectionSlider(placement,"Sparker height",5,120,28,function(v)height=v end,1)
sectionSlider(placement,"Sparker offset X",-80,80,0,function(v)offsetX=v end,1)
sectionSlider(placement,"Sparker offset Z",-80,80,0,function(v)offsetZ=v end,1)
sectionSlider(placement,"Sparker yaw",-180,180,0,function(v)yaw=v end)
sectionSlider(placement,"Sparker tilt",-70,70,0,function(v)tilt=v end)
appearance:AddToggle({Name="Extra local Sparker trail",Default=false,Callback=function(v)
    enhanced=v;styleVersion+=1
    if ctx.enabled then
        for _,slot in ipairs(slots)do
            if v then ensureRibbon(slot)elseif slot.extra then slot.extra.Enabled=false end
        end
    end
end})
sectionSlider(appearance,"Sparker local trail width",.05,1,.2,function(v)trailWidth=v;styleVersion+=1 end,2)
sectionSlider(appearance,"Sparker local trail lifetime",.2,15,4,function(v)trailLifetime=v;styleVersion+=1 end,1)
appearance:AddColorPicker({Name="Sparker local trail color",Default=trailColor,Callback=function(v)trailColor=v;styleVersion+=1 end})
main:AddParagraph({Name="Sparker instructions",Content="English/Russian letters (block capitals, including Yo and Short I), digits, punctuation, spaces and newlines; maximum 120 characters and six lines. Real sparklers follow vector letter strokes. Build claims/enters a house and creates all writers there, including replacements. House capacity is 600 points with 15 reserved; each sparkler costs 20, so an otherwise empty house fits 29. Existing house toys reduce the available count. Normal outside inventory counters are not used. The character stays still during building; movement is restored afterward. Text, speed, size and placement update live; Replay starts a new pass. Frozen locks the origin while writing continues. Missing players hold the last origin and resume following when their character returns. Other movement rigs stop for the build."})
appearance:AddParagraph({Name="Trail visibility",Content="The physical sparklers and their native game effects are used by default. Other clients use the game's own trail lifetime/color and physics replication; this script cannot extend their trails. The optional ribbon and its width/color/lifetime settings are visible only to you. Pen lifts move behind the letter plane; native trails are also locally paused during travel to avoid connecting strokes."})
describe()
end
initializeSparkerText()
end
