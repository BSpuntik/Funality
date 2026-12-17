do
local tab=Window:DrawTab({Name="Tail",Icon="wind"})
local main=tab:AddSection({Name="Tail",Position="left"})
local options=tab:AddSection({Name="Tail settings",Position="right"})
local ctx=Rig.new("Tail",main);ctx.followOwnedSlots=true
local material="FireworkSparkler"
local count,length,speed,amplitude=8,16,1.1,2.4
local react=true
local offsetX,offsetY,offsetZ,pitch,followSpeed=0,0,0,0,45
local slots={}
local frame,phase,motion=nil,0,0
ctx.prepareToy=function(toy)
    if toy.Name~="NinjaKunai"then return end
    for _,part in ipairs(toy:GetDescendants())do
        if part:IsA("BasePart")then ctx:property(part,"CanTouch",false)end
        if part:IsA("WeldConstraint")and part.Name=="StickyWeld"then ctx:property(part,"Enabled",false)end
    end
end
local function update(dt)
    local root=characterRoot();if not root then return end
    -- Keep translation attached to the avatar; only smooth its rotation.
    local rotation=frame and frame.Rotation:Lerp(root.CFrame.Rotation,1-math.exp(-followSpeed*dt))or root.CFrame.Rotation
    frame=CFrame.new(root.Position)*rotation
    local base=frame*CFrame.new(offsetX,offsetY,offsetZ)*CFrame.Angles(-math.rad(pitch),0,0)
    local humanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local velocity=root.AssemblyLinearVelocity
    local moving=math.max(Vector3.new(velocity.X,0,velocity.Z).Magnitude,humanoid and humanoid.MoveDirection.Magnitude*humanoid.WalkSpeed or 0)
    local wanted=react and math.clamp(moving/16,0,1)or 0
    motion+=(wanted-motion)*(1-math.exp(-7*dt))
    phase+=dt*math.pi*2*speed*(.45+motion*1.55)
    local function point(t)
        return base:PointToWorldSpace(Vector3.new(math.sin(phase-t*math.pi*1.4)*amplitude*t^1.2,
            -.8+1.8*t+math.cos(phase*.7-t*3)*.35*t,1+length*t))
    end
    for i,slot in ipairs(slots)do slot.part.CFrame=segmentFrame(point((i-1)/#slots),point(i/#slots),base.UpVector)end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()table.clear(slots);frame=nil;motion=0 end
ctx:bindToggle(main,function(gen)
    ctx.inventoryMode=material=="FireworkSparkler"and"outside"or nil
    if ctx.inventoryMode=="outside"then ctx:leavePlot(gen)end
    local total=ctx:fitToyCount(material,count,1)
    for i=1,total do table.insert(slots,{part=newRigTarget(ctx,"FunalityTail"),building=true})end
    phase=0;update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..total)
        ctx:attach(slot,material,gen,material=="FireworkSparkler"and alignPartLength or alignToyLength)
        slot.building=false
    end
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Tail","Enable or Retry Tail to rebuild.")end
end
options:AddDropdown({Name="Tail toy",Values={"FireworkSparkler","NinjaKunai"},Default=material,Multi=false,Callback=function(v)
    if material~=v then material=v;rebuild()end
end})
options:AddToggle({Name="React to move",Default=true,Callback=function(v)react=v end})
sectionSlider(options,"Tail items",1,32,8,function(v)v=math.floor(v);if v~=count then count=v;rebuild()end end)
sectionSlider(options,"Tail length",4,45,16,function(v)length=v end,1)
sectionSlider(options,"Tail speed",.1,4,1.1,function(v)speed=v end,2)
sectionSlider(options,"Tail swing",0,8,2.4,function(v)amplitude=v end,1)
sectionSlider(options,"Tail position X",-25,25,0,function(v)offsetX=v end,1)
sectionSlider(options,"Tail position Y",-25,25,0,function(v)offsetY=v end,1)
sectionSlider(options,"Tail position Z",-25,25,0,function(v)offsetZ=v end,1)
sectionSlider(options,"Tail pitch (up / down)",-90,90,0,function(v)pitch=v end)
sectionSlider(options,"Tail follow response",20,100,45,function(v)followSpeed=v end)
main:AddParagraph({Name="Movement",Content="Position follows your avatar immediately; rotation uses a fast adjustable response. XYZ offsets and pitch update live (positive pitch lifts the tail). React to move speeds up the wag while walking. Sparkler costs 20 points; Kunai costs 5. Toy/count changes require Retry."})
end
