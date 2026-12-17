function Rig:detachHoldable(toy,gen)
    self:check(gen)
    local part=toyRoot(toy)
    assert(part,"The coconut movable part is unavailable.")
    local hold,rigid,grab,drop
    local function refresh()
        hold=toy:FindFirstChild("HoldPart",true)
        rigid=hold and(hold:FindFirstChild("RigidConstraint",true)or hold:FindFirstChildWhichIsA("RigidConstraint",true))
            or toy:FindFirstChild("RigidConstraint",true)
        if rigid and not rigid:IsA("RigidConstraint")then rigid=nil end
        grab=hold and hold:FindFirstChild("HoldItemRemoteFunction",true)
        drop=hold and hold:FindFirstChild("DropItemRemoteFunction",true)
    end
    local function freeOwned()
        refresh()
        if isOwner(part)and(not rigid or not rigid.Attachment1)then
            if rigid and rigid.Parent then self:property(rigid,"Enabled",false)end
            return true
        end
        return false
    end
    -- A free, already owned coconut needs no character attachment handshake.
    -- Requiring that handshake was rejecting otherwise usable spawned toys.
    self:listen(toy.DescendantAdded,function(descendant)
        if descendant.Name=="HoldPart"or descendant:IsA("RigidConstraint")then freeOwned()end
    end)
    if freeOwned()then return end
    askOwner(part)
    task.wait(.1);self:check(gen)
    if freeOwned()then return end
    local character=LocalPlayer.Character
    local arm=character and(character:FindFirstChild("Left Arm")or character:FindFirstChild("LeftHand"))
    local grip=arm and arm:FindFirstChild("LeftGripAttachment")
    local lastError="Coconut ownership was not granted"
    for attempt=1,2 do
        self:check(gen)
        if not toy.Parent then error("The coconut was removed; Retry can start a fresh build.",0)end
        if freeOwned()then return end
        if rigid and rigid.Attachment1 and drop then
            local ok,err=self:invoke(drop,gen,1.5,toy)
            if not ok then lastError=tostring(err)end
        elseif grip and grab then
            if isOwner(part)then part.CFrame=arm.CFrame*CFrame.new(0,-1,-1.5)end
            local ok,err=self:invoke(grab,gen,1.5,toy,character)
            if not ok then lastError=tostring(err)end
            local deadline=os.clock()+.4
            while(not rigid or not rigid.Attachment1)and os.clock()<deadline do
                self:check(gen);if freeOwned()then return end;task.wait(.05)
            end
            if rigid and rigid.Attachment1 and drop then
                ok,err=self:invoke(drop,gen,1.5,toy)
                if not ok then lastError=tostring(err)end
            end
        else lastError="Coconut hold/drop service or character grip is unavailable"end
        self:check(gen)
        askOwner(part,true)
        task.wait(.15*attempt);self:check(gen)
        if freeOwned()then return end
    end
    error(lastError..". This attempt was cleaned up; use Retry Coconut Forms to try again.",0)
end
