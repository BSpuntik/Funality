local function inventoryCapacity()
    local cap=LocalPlayer:FindFirstChild("ToysLimitCap")
    local used=LocalPlayer:FindFirstChild("UsedToyPoints")
    local total=cap and tonumber(cap.Value)
    local spent=used and tonumber(used.Value)
    if not total or not spent or total<0 or spent<0 then return nil end
    return math.max(0,total-spent),total,spent
end
function Rig:toyCost(name)
    return ({FireworkSparkler=20,NinjaKunai=5})[name]
end
function Rig:checkToyCapacity(name,count)
    local cost=self:toyCost(name);if not cost then return end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    assert(free>=cost*count,"Not enough inventory points: "..(cost*count).." required, "..free.." available.")
end
function Rig:waitToyCapacity(name,gen)
    local cost=self:toyCost(name);if not cost then return end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    local deadline=os.clock()+3
    -- Deleting a damaged toy refunds points asynchronously on the server.
    while free<cost and os.clock()<deadline do
        self:check(gen);task.wait(.1);free=inventoryCapacity()or 0
    end
    self:check(gen)
    self:checkToyCapacity(name,1)
end
function Rig:fitToyCount(name,wanted,multiple)
    local cost=self:toyCost(name);if not cost then return wanted end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    local reusable=0
    for _,folder in ipairs(self:inventoryFolders())do
        for _,toy in ipairs(folder:GetChildren())do
            if toy.Name==name and not ToyUse[toy] and not toy:GetAttribute("AirflowPendingDelete")and toy:GetAttribute("Connected1")~=true then reusable+=1 end
        end
    end
    local count=math.min(wanted,math.floor(free/cost)+reusable)
    count=math.floor(count/multiple)*multiple
    assert(count>=multiple,"Not enough inventory capacity for "..name.." toys ("..(multiple*cost).." points required).")
    if count<wanted then
        notify(self.title,self.title=="Wings"and string.format("%d free points: building %d parts (%d per wing).",free,count,count/2)
            or string.format("%d free points: using %d %s toys.",free,count,name))
    end
    return count
end
