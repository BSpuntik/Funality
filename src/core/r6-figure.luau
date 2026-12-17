-- R6 bind-pose and animation evaluation independent of the ragdolled figure.
local R6Figure={}
R6Figure.names={"Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"}
local offsets={Torso=CFrame.new(),Head=CFrame.new(0,1.5,0),["Right Arm"]=CFrame.new(1.5,0,0),["Left Arm"]=CFrame.new(-1.5,0,0),["Right Leg"]=CFrame.new(.5,-2,0),["Left Leg"]=CFrame.new(-.5,-2,0)}
local joints={Torso="RootJoint",Head="Neck",["Right Arm"]="Right Shoulder",["Left Arm"]="Left Shoulder",["Right Leg"]="Right Hip",["Left Leg"]="Left Hip"}
function R6Figure.capture(character)
    assert(character and character:FindFirstChild("Torso"),"Player Animate supports R6 characters only.")
    local result={}
    for _,name in ipairs(R6Figure.names)do
        local part=character:FindFirstChild(name)
        assert(part,"Incomplete R6 character: missing "..name)
        local joint
        for _,object in ipairs(character:GetDescendants())do
            if object:IsA("Motor6D")and object.Part1==part then joint=object;break end
        end
        result[name]={parent=joint and joint.Part0 and joint.Part0.Name or(name=="Torso"and"HumanoidRootPart"or"Torso"),
            c0=joint and joint.C0 or offsets[name],c1=joint and joint.C1 or CFrame.new(),joint=joint,
            enabled=joint and joint.Enabled,c0Original=joint and joint.C0,c1Original=joint and joint.C1}
    end
    return result
end
function R6Figure.pose(bindings,name,transforms)
    local binding=bindings[name]
    local parent=binding.parent=="HumanoidRootPart"and CFrame.new()or R6Figure.pose(bindings,binding.parent,transforms)
    return parent*binding.c0*(transforms and transforms[name]or CFrame.new())*binding.c1:Inverse()
end
function R6Figure.driver(ctx,character,bindings)
    local model=ctx:resource(Instance.new("Model"));model.Name="FunalityR6PoseDriver";model.Parent=Workspace
    local parts={}
    for _,name in ipairs({"HumanoidRootPart","Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"})do
        local part=Instance.new("Part",model);part.Name=name;part.Size=character:FindFirstChild(name).Size
        part.Transparency=1;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true
        part.Anchored=name=="HumanoidRootPart";part.CFrame=CFrame.new(0,10000,0)
        parts[name]=part
    end
    local motors={}
    for _,name in ipairs(R6Figure.names)do
        local binding=bindings[name]
        local motor=Instance.new("Motor6D",parts[binding.parent]);motor.Name=joints[name]
        motor.Part0=parts[binding.parent];motor.Part1=parts[name];motor.C0=binding.c0;motor.C1=binding.c1;motor.Transform=CFrame.new()
        motor.Enabled=true;motors[name]=motor
    end
    local controller=Instance.new("AnimationController",model)
    local animator=Instance.new("Animator",controller)
    local animate=character:FindFirstChild("Animate")
    local tracks={}
    local defaults={idle="rbxassetid://180435571",walk="rbxassetid://180426354"}
    for state,id in pairs(defaults)do
        local folder=animate and animate:FindFirstChild(state)
        local source=folder and folder:FindFirstChildWhichIsA("Animation",true)
        local animation=Instance.new("Animation",model);animation.AnimationId=source and source.AnimationId or id
        local ok,track=pcall(function()return animator:LoadAnimation(animation)end)
        if ok then
            tracks[state]=track;track.Looped=true;track.Priority=state=="walk"and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Idle
        else warn("funality R6 animation "..state..": "..tostring(track))end
    end
    local driver={motors=motors,state=nil,model=model}
    function driver:update(speed)
        local state=speed>.3 and"walk"or"idle"
        if state~=self.state then
            if tracks[self.state]then tracks[self.state]:Stop(.15)end
            if tracks[state]then tracks[state]:Play(.15)end
            self.state=state;model:SetAttribute("AnimationState",state)
        end
        if tracks[state]then tracks[state]:AdjustSpeed(state=="walk"and math.clamp(speed/14.5,.1,3)or 1)end
    end
    function driver:pose(name)
        local transforms={};for part,motor in pairs(motors)do transforms[part]=motor.Transform end
        return R6Figure.pose(bindings,name,transforms)
    end
    function driver:stop()for _,track in pairs(tracks)do pcall(function()track:Stop(0);track:Destroy()end)end end
    return driver
end
