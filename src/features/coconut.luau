do
local tab=Window:DrawTab({Name="Coconut Forms",Icon="circle"})
local main=tab:AddSection({Name="Coconut Forms",Position="left"})
local options=tab:AddSection({Name="Appearance",Position="right"})
local ctx=Rig.new("Coconut Forms",main)
ctx.forceFresh=true
local selected={Cape=true}
local order={"Cape"}
local names={"Boobs","Ass","Penis","Wings","Cape","67"}
local shaftLength,shaftSpacing=5,.9
local layout={}
local capeMode="4x3"
local spacing=1.1
local transparency=.5
local numberSpacing=.4
local display="Show to Back"
local slots={}
local wingPhase,capePhase,capeSpeed=0,0,0
local wind=Vector3.zero
local points={
    {-1.75,1.65},{-.65,1.65},{-1.75,.55},{-1.75,-.55},{-.65,-.55},{-1.75,-1.65},{-.65,-1.65},
    {.5,1.65},{1.6,1.65},{2.7,1.65},{2.15,.55},{1.6,-.55},{1.05,-1.65},
}
local function countParts()
    table.clear(layout)
    local costs={Boobs=2,Ass=2,Penis=shaftLength+2,Wings=12,Cape=capeMode=="2x3"and 6 or 12,["67"]=13}
    for _,name in ipairs(order)do
        if selected[name]and costs[name]and #layout+costs[name]<=13 then
            for i=1,costs[name]do table.insert(layout,{form=name,index=i})end
        end
    end
    return #layout
end
local count=main:AddLabel("12/13 coconuts used")
local function update(dt)
    local root=characterRoot()
    if not root then return end
    local character=LocalPlayer.Character
    local torso=character:FindFirstChild("Torso")or character:FindFirstChild("UpperTorso")or root
    local humanoid=character:FindFirstChildOfClass("Humanoid")
    local origin=torso.CFrame
    local velocity=root.AssemblyLinearVelocity
    local flying=math.abs(velocity.Y)>10
    wingPhase+=dt*(flying and 7.5 or 1.4)
    local flap=flying and(-.08+math.sin(wingPhase)*.52+math.sin(wingPhase*2-.6)*.07)or(-.3+math.sin(wingPhase)*.06)
    local now=os.clock()
    local hasCape=false
    for _,spec in ipairs(layout)do if spec.form=="Cape"then hasCape=true;break end end
    if hasCape then
        if not flying and humanoid and humanoid.MoveDirection.Magnitude>.01 then
            local moving=humanoid.MoveDirection*humanoid.WalkSpeed
            velocity=velocity:Lerp(Vector3.new(moving.X,velocity.Y,moving.Z),.45)
        end
        local v=origin:VectorToObjectSpace(velocity)
        local horizontal=Vector3.new(v.X,0,v.Z).Magnitude
        local gust=math.sin(now*.72)+math.sin(now*1.31+.8)*.45
        local desired=Vector3.new(gust*.18,.08+math.sin(now*.58+1.4)*.06,.38+gust*.14)
            +Vector3.new(math.clamp(-v.X*.05,-2.25,2.25),
                math.clamp(horizontal*(flying and .045 or .018)-v.Y*.025+(flying and .55 or 0),-.9,flying and 2.8 or 1.3),
                math.clamp(-v.Z*.06+horizontal*.015+(flying and .8 or 0),-.15,flying and 5 or 3.5))
        capeSpeed+=(v.Magnitude-capeSpeed)*math.min(dt*8,1)
        capePhase+=dt*(2.2+math.min(capeSpeed*.055,5))
        wind=wind:Lerp(desired,math.min(dt*(flying and 12 or 10),1))
    end
    for _,slot in ipairs(slots)do
        local form,i=slot.form,slot.index
        local goal
        if form=="Boobs"then
            goal=origin*CFrame.new(i==1 and -.6 or .6,.5,-.9)
        elseif form=="Ass"then
            goal=origin*CFrame.new(i==1 and -.55 or .55,-1,.75)
        elseif form=="Penis"then
            if i<=2 then goal=origin*CFrame.new(i==1 and -.55 or .55,-1.2,-.8)
            else goal=origin*CFrame.new(0,-1.2,-.8-(i-2)*shaftSpacing)end
        elseif form=="Wings"then
            local side=i<=6 and -1 or 1
            local feather=(i-1)%6
            local distance=feather*spacing
            local ripple=math.sin(wingPhase-feather*(flying and .22 or .35))*(flying and .18 or .035)
            goal=origin*CFrame.new(0,.5,.55)*CFrame.Angles(flying and -.12 or 0,0,side*flap)
                *CFrame.new(side*(.55+distance),.05-distance/1.1*(flying and .1 or .16)+ripple,distance/1.1*.06+ripple*.35)
                *CFrame.Angles(ripple*.6,side*(flying and -.1 or -.18),side*(ripple*.8-.1))
        elseif form=="Cape"then
            local columns=capeMode=="2x3"and 2 or 4
            local column=(i-1)%columns-(columns-1)/2
            local row=math.floor((i-1)/columns)
            if row==0 then goal=origin*CFrame.new(column*1.3,.55,.55)*CFrame.Angles(.1,0,0)
            else
                local fraction=row/2
                local bend=wind*fraction
                local amplitude=.09+math.min(capeSpeed*.004,.28)+(flying and .1 or 0)
                local wave=(math.sin(capePhase-row*.9+column*.48)+math.sin(now*1.17+row*.55-column*.75)*.45)*amplitude*fraction
                goal=origin*CFrame.new(column*(1.3+row*.12)+bend.X,.55-row*1.65+bend.Y+wave*.28,
                    .55+fraction*.65+bend.Z+wave+math.abs(column)*.08*fraction)
                    *CFrame.Angles(.1+fraction*.18+math.clamp(-bend.Y*.16+wave*.3,-.65,.65),
                        math.clamp(column*wave*.08,-.18,.18),math.clamp(-bend.X*.14+column*wave*.06,-.5,.5))
            end
        else
            local sign=display=="Show to Front"and -1 or 1
            local xside=i<=7 and -1 or 1
            goal=origin*CFrame.new((points[i][1]+xside*numberSpacing*.5)*sign,points[i][2],.75)
        end
        slot.part.CFrame=goal
    end
end
ctx.prepareToy=function(toy,gen)
    ctx:detachHoldable(toy,gen)
    for _,part in ipairs(toy:GetDescendants())do
        if part:IsA("BasePart")then
            ctx:property(part,"CanQuery",false);ctx:property(part,"CanTouch",false)
            ctx:property(part,"LocalTransparencyModifier",transparency)
        end
    end
end
ctx.invalidSlot=function(slot)
    local hold=slot.toy and slot.toy:FindFirstChild("HoldPart",true)
    local rigid=hold and(hold:FindFirstChild("RigidConstraint",true)or hold:FindFirstChildWhichIsA("RigidConstraint",true))
        or(slot.toy and slot.toy:FindFirstChild("RigidConstraint",true))
    return rigid and rigid:IsA("RigidConstraint")and rigid.Attachment1~=nil
end
ctx.onStop=function()table.clear(slots);wind=Vector3.zero;capeSpeed=0 end
ctx:bindToggle(main,function(gen)
    assert(characterRoot(),"Character is not ready.")
    local total=countParts()
    assert(total>0,"Select at least one form that fits the 13-coconut limit.")
    for i=1,total do
        local part=ctx:resource(Instance.new("Part"))
        part.Name="FunalityCoconutTarget";part.Anchored=true;part.Transparency=1
        part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Parent=Workspace
        local att=Instance.new("Attachment",part);att.Name="Attachment"
        table.insert(slots,{part=part,form=layout[i].form,index=layout[i].index})
    end
    update(0)
    ctx:connect(update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,"FoodCoconut",gen)
    end
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working or ctx.queuedBuilder then ctx:stop();ctx:sync(false);notify("Coconut Forms","Enable Coconut Forms or use Retry Coconut Forms to rebuild.")end
    count:Edit(countParts().."/13 coconuts used")
end
main:AddDropdown({Name="Coconut form",Values=names,Default={"Cape"},Multi=true,Callback=function(value)
    local nextSelected,nextOrder={},{}
    if type(value)=="string"then nextSelected[value]=true;table.insert(nextOrder,value)
    elseif type(value)=="table"then
        for _,name in ipairs(value)do if type(name)=="string"and not nextSelected[name]then nextSelected[name]=true;table.insert(nextOrder,name)end end
        if #nextOrder==0 then
            for _,name in ipairs(names)do if value[name]then nextSelected[name]=true;table.insert(nextOrder,name)end end
        end
    end
    selected=nextSelected;order=nextOrder;rebuild()
end})
options:AddDropdown({Name="Cape layout",Values={"4x3","2x3"},Default="4x3",Multi=false,Callback=function(v)
    if v~=capeMode then capeMode=v;rebuild()end
end})
options:AddDropdown({Name="67 display",Values={"Show to Back","Show to Front"},Default="Show to Back",Multi=false,Callback=function(v)display=v end})
sectionSlider(options,"Coconut transparency",0,1,.5,function(v)
    transparency=v
    for _,entry in ipairs(ctx.toys)do
        for _,part in ipairs(entry.toy:GetDescendants())do
            if part:IsA("BasePart")then ctx:property(part,"LocalTransparencyModifier",v)end
        end
    end
end,2)
sectionSlider(options,"Coconut wing spacing",.5,3,1.1,function(v)spacing=v end,1)
sectionSlider(options,"67 spacing",0,3,.4,function(v)numberSpacing=v end,1)
sectionSlider(options,"Shaft length",1,11,5,function(v)shaftLength=math.floor(v);rebuild()end)
sectionSlider(options,"Shaft spacing",.2,2,.9,function(v)shaftSpacing=v end,1)
main:AddParagraph({Name="Forms",Content="Includes the six original coconut presets. Multiple forms can be combined within the original 13-coconut limit, in selection order. Free owned coconuts are attached directly; the hold/drop handshake is only used when necessary. Retry starts a fresh attempt after an error."})
end
