-- The original ClaimEmptyPlot handshake uses the house sign's PlusGrabPart.
local function plotOwners(plot)
    local sign=plot:FindFirstChild("PlotSign")
    return sign and sign:FindFirstChild("ThisPlotsOwners")
end
local function ownsPlot(plot)
    local owners=plotOwners(plot)
    if not owners then return false end
    for _,value in ipairs(owners:GetChildren())do
        if (value:IsA("StringValue") and value.Value==LocalPlayer.Name)
            or (value:IsA("ObjectValue") and value.Value==LocalPlayer)then return true end
    end
    return false
end
local function plotEmpty(plot)
    local owners=plotOwners(plot)
    if not owners then return false end
    for _,value in ipairs(owners:GetChildren())do
        if (value:IsA("StringValue") and value.Value~="")or(value:IsA("ObjectValue")and value.Value~=nil)then return false end
    end
    return true
end
local function findOwnedPlot()
    local plots=Workspace:FindFirstChild("Plots")
    if plots then
        for _,plot in ipairs(plots:GetChildren())do if ownsPlot(plot)then return plot end end
    end
end
local function insidePlot(plot,root)
    local area=plot and plot:FindFirstChild("PlotArea")
    if not area or not root then return false end
    local p=area.CFrame:PointToObjectSpace(root.Position)
    return math.abs(p.X)<=area.Size.X*.5 and math.abs(p.Y)<=area.Size.Y*.5 and math.abs(p.Z)<=area.Size.Z*.5
end
function Rig:enterPlot(plot,gen)
    self:check(gen)
    local root=characterRoot()
    local area=plot:FindFirstChild("PlotArea")
    assert(root and area,"The house or character is unavailable.")
    assert(ownsPlot(plot),"House ownership was lost.")
    if not insidePlot(plot,root)then
        self:statusText("entering "..plot.Name)
        local x=math.min(10,area.Size.X*.2)
        local z=math.min(10,area.Size.Z*.2)
        root.CFrame=area.CFrame*CFrame.new(x,-math.min(5,area.Size.Y*.2),z)
        root.AssemblyLinearVelocity=Vector3.zero
        task.wait(.2)
        self:check(gen)
    end
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    local deadline=os.clock()+5
    while inPlot and not inPlot.Value and os.clock()<deadline do
        self:check(gen)
        task.wait(.1)
    end
    self:check(gen)
    if inPlot and not inPlot.Value then error("The server did not register entry into your house.",0)end
    self.plot=plot
    SharedState.PlotPlayerIsOwner=plot.Name
    local items=Workspace:FindFirstChild("PlotItems")
    deadline=os.clock()+5
    while (not items or not items:FindFirstChild(plot.Name))and os.clock()<deadline do
        self:check(gen);task.wait(.1);items=Workspace:FindFirstChild("PlotItems")
    end
    self:check(gen)
    assert(items and items:FindFirstChild(plot.Name),"Your house toy inventory did not appear.")
end
function Rig:ensurePlot(gen)
    self:check(gen)
    local owned=findOwnedPlot()
    if owned then self:enterPlot(owned,gen);return owned end
    local plots=Workspace:FindFirstChild("Plots")
    assert(plots,"This place has no house service.")
    local foundFree=false
    for _,plot in ipairs(plots:GetChildren())do
        self:check(gen)
        if not plotEmpty(plot)then continue end
        local sign=plot:FindFirstChild("PlotSign")
        local plus=sign and sign:FindFirstChild("PlusGrabPart",true)
        if not plus or not plus:IsA("BasePart")then continue end
        foundFree=true
        self:statusText("claiming "..plot.Name)
        local root=characterRoot()
        assert(root,"Character is not ready.")
        root.CFrame=plus.CFrame*CFrame.new(-5,0,-5)
        root.AssemblyLinearVelocity=Vector3.zero
        for _=1,20 do
            self:check(gen)
            if ownsPlot(plot)then self:enterPlot(plot,gen);return plot end
            if not plotEmpty(plot)then break end
            askOwner(plus,true)
            task.wait(.1)
        end
        if ownsPlot(plot)then self:enterPlot(plot,gen);return plot end
    end
    error(foundFree and "The server did not grant ownership of a free house."or"No free house was found.",0)
end
function Rig:leavePlot(gen)
    self:check(gen)
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    if not inPlot or not inPlot.Value then return end
    local spawn=Workspace:FindFirstChild("SpawnLocation")
    assert(spawn and spawn:IsA("BasePart"),"SpawnLocation is unavailable; move outside the house before building.")
    local root=characterRoot()
    assert(root,"Character is not ready.")
    root.CFrame=spawn.CFrame*CFrame.new(0,5,0)
    root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat task.wait(.1);self:check(gen)until not inPlot.Value or os.clock()>deadline
    assert(not inPlot.Value,"The server did not register leaving the house.")
end
