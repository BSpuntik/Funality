local movement=tab:AddSection({Name="Movement",Position="left"})
local input=game:GetService("UserInputService")
motion.speed=12;motion.jumpPower=70;motion.prepareTime=.28
motion.turnSpeed=3;motion.jumpDash=20;motion.gaitTempo=1;motion.faceAmount=1;motion.blink=true
motion.tailSway=26;motion.tailSpeed=.8;motion.sitKey="C"
local sitControl
local function scaled(frame,scale)return CFrame.new(frame.Position*scale)*frame.Rotation end
local function around(point,rotation)return CFrame.new(point)*rotation*CFrame.new(-point)end
local function ease(t)t=math.clamp(t,0,1);return t*t*t*(t*(t*6-15)+10)end
local function airState(hum)
    local ok,state=pcall(function()return hum:GetState()end)
    return hum.FloorMaterial==Enum.Material.Air or(ok and(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
end
function motion:requestJump(button)
    if not self.ready or self.phase=="Preparing"or self.phase=="Airborne"or self.phase=="Landing"then return end
    if not button and(Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox())then return end
    if airState(self.hum)then return end
    self.phase="Preparing";self.elapsed=0;self.sitting=false
    if sitControl then sitControl:SetValue(false)end
    self.hum.Jump=false
end
function motion:toggleSit()
    if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return end
    sitControl:SetValue(not self.sitting)
end
function motion:bindInput()
    local ok,actions=pcall(function()return game:GetService("ContextActionService")end)
    self.actions=ok and actions or nil;self.bound=false
    if not self.actions then return end
    self.actions:UnbindAction("FunalityCatJump");self.actions:UnbindAction("FunalityCatSit")
    self.actions:BindActionAtPriority("FunalityCatJump",function(_,state)
        if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then self:requestJump(false)end
        return Enum.ContextActionResult.Sink
    end,false,3000,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
    self.actions:BindActionAtPriority("FunalityCatSit",function(_,state)
        if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then self:toggleSit()end
        return Enum.ContextActionResult.Sink
    end,false,3000,Enum.KeyCode[self.sitKey],Enum.KeyCode.ButtonB)
    self.bound=true
end
function motion:enter(gen)
    if not self.enabled or self.ready then return end
    ctx:check(gen)
    self.root=characterRoot();self.character=LocalPlayer.Character
    self.hum=self.character and self.character:FindFirstChildOfClass("Humanoid")
    assert(self.root and self.hum,"Character is unavailable for Cat movement.")
    local hum=self.hum
    self.original={}
    for _,key in ipairs({"HipHeight","WalkSpeed","JumpPower","UseJumpPower","AutoRotate"})do self.original[key]={value=hum[key]}end
    local ok,jump=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end)
    self.originalJump=not ok or jump
    local leg=self.character:FindFirstChild("Left Leg")
    self.nativeHeight=self.root.Size.Y*.5+(leg and leg.Size.Y or 2)+(hum.HipHeight or 0)
    self.scale=palletScale or 1
    self.phase="Ground";self.elapsed=0;self.time=0;self.cycle=0;self.sit=0;self.charge=0;self.gait=0;self.sitting=false
    self.rotation=base.Rotation;self.lastBasis=base;self.tailDirections={};self.tailRights={};self.feet={};self.airBlend=0;self.reach=0;self.launch=0
    self.debug=ctx:resource(Instance.new("Folder"));self.debug.Name="FunalityCatMotionState";self.debug.Parent=Workspace
    self.ready=true
    ctx:property(hum,"AutoRotate",true);ctx:property(hum,"UseJumpPower",true)
    ctx:property(hum,"WalkSpeed",self.speed);ctx:property(hum,"JumpPower",self.jumpPower)
    ctx:property(hum,"HipHeight",self.original.HipHeight.value+44*self.scale-self.nativeHeight)
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false);hum.Jump=false
    self.root.CFrame=CFrame.new(base:PointToWorldSpace(Vector3.new(0,44,-31)*self.scale))*self.rotation
    self.root.AssemblyLinearVelocity=Vector3.zero;self.root.AssemblyAngularVelocity=Vector3.zero
    self:bindInput()
    self.inputConnections={}
    table.insert(self.inputConnections,ctx:listen(input.InputBegan,function(key,processed)
        if processed or self.bound or not self.ready then return end
        if key.KeyCode==Enum.KeyCode.Space or key.KeyCode==Enum.KeyCode.ButtonA then self:requestJump(false)
        elseif key.KeyCode==Enum.KeyCode[self.sitKey]or key.KeyCode==Enum.KeyCode.ButtonB then self:toggleSit()end
    end))
    if input.JumpRequest then table.insert(self.inputConnections,ctx:listen(input.JumpRequest,function()self:requestJump(false)end))end
end
function motion:leave()
    if self.actions then self.actions:UnbindAction("FunalityCatJump");self.actions:UnbindAction("FunalityCatSit")end
    for _,connection in ipairs(self.inputConnections or{})do
        connection:Disconnect()
        local index=table.find(ctx.connections,connection);if index then table.remove(ctx.connections,index)end
    end
    self.inputConnections={}
    self.bound=false
    if not self.ready then return end
    self.ready=false
    local hum,root=self.hum,self.root
    if root and root.Parent and self.character==LocalPlayer.Character then
        local delta=(hum.HipHeight or 0)-(self.original.HipHeight.value or 0)
        root.CFrame=CFrame.new(root.Position-Vector3.new(0,delta,0))*root.CFrame.Rotation
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    if hum and hum.Parent then
        for key,entry in pairs(self.original)do hum[key]=entry.value end
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,self.originalJump);hum.Jump=false
    end
    base=self.lastBasis or base
    self.sitting=false;self.suspended=false
    if sitControl then sitControl:SetValue(false)end
    if self.debug then
        self.debug:Destroy()
        local index=table.find(ctx.resources,self.debug);if index then table.remove(ctx.resources,index)end
        self.debug=nil
    end
end
function motion:update(dt)
    if not self.ready or self.suspended then return end
    assert(self.root and self.root.Parent and self.character==LocalPlayer.Character,"Character changed; rebuild Realistic Cat.")
    local root,hum=self.root,self.hum
    self.time+=dt;self.elapsed+=dt
    local airborne=airState(hum)
    if self.phase=="Ground"and airborne and self.time>.25 then self.phase="Airborne";self.elapsed=0 end
    if self.phase=="Preparing"then
        hum.Jump=false
        if self.elapsed>=self.prepareTime then
            self.phase="Airborne";self.elapsed=0
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
            hum:ChangeState(Enum.HumanoidStateType.Jumping);hum.Jump=true
            local direction=Vector3.new(hum.MoveDirection.X,0,hum.MoveDirection.Z)
            if direction.Magnitude<.1 then direction=self.rotation.LookVector end
            local velocity=root.AssemblyLinearVelocity
            local horizontal=direction.Unit*math.max(self.jumpDash,Vector3.new(velocity.X,0,velocity.Z).Magnitude)
            root.AssemblyLinearVelocity=Vector3.new(horizontal.X,velocity.Y,horizontal.Z)
        end
    elseif self.phase=="Airborne"then
        if self.elapsed>.08 then hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false);hum.Jump=false end
        if self.elapsed>.18 and not airborne and math.abs(root.AssemblyLinearVelocity.Y)<3 then self.phase="Landing";self.elapsed=0 end
    elseif self.phase=="Landing"and self.elapsed>.38 then self.phase="Ground";self.elapsed=0 end
    local sitTarget=self.sitting and self.phase=="Ground"and 1 or 0
    self.sit+=(sitTarget-self.sit)*(1-math.exp(-9*dt))
    local chargeTarget=self.phase=="Preparing"and math.clamp(self.elapsed/self.prepareTime,0,1)or(self.phase=="Landing"and .3 or 0)
    self.charge+=(chargeTarget-self.charge)*(1-math.exp(-18*dt))
    local velocity=root.AssemblyLinearVelocity
    self.airBlend+=((self.phase=="Airborne"and 1 or 0)-self.airBlend)*(1-math.exp(-11*dt))
    self.reach+=(ease((-velocity.Y-2)/26)-self.reach)*(1-math.exp(-7*dt))
    self.launch+=((self.phase=="Airborne"and self.elapsed<.14 and 1 or 0)-self.launch)*(1-math.exp(-16*dt))
    local speed=math.max(Vector3.new(velocity.X,0,velocity.Z).Magnitude,hum.MoveDirection.Magnitude*self.speed)
    local gaitTarget=self.phase=="Ground"and math.clamp(speed/self.speed,0,1)*(1-self.sit)or 0
    self.gait+=(gaitTarget-self.gait)*(1-math.exp(-8*dt))
    self.cycle+=dt*math.min(speed/18,1.5)*self.gaitTempo*math.pi*2
    local look=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    local wanted=look.Magnitude>.001 and CFrame.lookAt(Vector3.zero,look.Unit,Vector3.yAxis)or self.rotation
    local angle=math.acos(math.clamp(self.rotation.LookVector:Dot(wanted.LookVector),-1,1))
    local alpha=1-math.exp(-self.turnSpeed*dt)
    if angle>.0001 then alpha=math.min(alpha,math.rad(45+self.turnSpeed*30)*dt/angle)end
    self.rotation=self.rotation:Lerp(wanted,alpha)
    local lower=8*self.sit+7*self.charge
    local headHeight=(44-lower)*self.scale
    ctx:property(hum,"HipHeight",self.original.HipHeight.value+headHeight-self.nativeHeight)
    ctx:property(hum,"WalkSpeed",self.speed*(1-self.sit)*(self.phase=="Preparing"and .3 or 1))
    ctx:property(hum,"JumpPower",self.jumpPower)
    local basis=CFrame.new(root.Position)*self.rotation*CFrame.new(0,-headHeight,31*self.scale)
    self.lastBasis=basis
    local head=Vector3.new(0,44,-31)
    local headPose=CFrame.new(0,-lower,0)
    local bodyPose=headPose*around(head,CFrame.Angles(self.sit*.25+self.charge*.12-self.airBlend*.08,0,math.sin(self.cycle)*self.gait*.012))
        *CFrame.new(math.sin(self.cycle)*self.gait*.25,math.sin(self.cycle*2)*self.gait*.32+math.sin(self.time*2)*.07,0)
    local neckPose=headPose:Lerp(bodyPose,.5)
    local limbs={}
    for _,side in ipairs({-1,1})do for _,front in ipairs({true,false})do
        local x,z=side*10,front and -16 or 15
        local pawZ=front and -20 or 13
        local phase=(self.cycle/(math.pi*2)+(side<0 and .5 or 0)+(front and .25 or 0))%1
        local stride,lift,swing=0,0,0
        if phase<.66 then stride=-4.5+9*ease(phase/.66)else
            local p=(phase-.66)/.34
            stride=4.5-9*ease(p);lift=math.sin(p*math.pi)^2*2.7;swing=math.sin(p*math.pi)^2
        end
        local foot=Vector3.new(x,3+lift*self.gait,pawZ+stride*self.gait)
        local seated=front and Vector3.new(x,3,pawZ)or Vector3.new(side*8.5,2,2)
        foot=foot:Lerp(seated,self.sit)
        local tucked=front and Vector3.new(x,10,pawZ-5)or Vector3.new(x,11,pawZ-6)
        local reaching=front and Vector3.new(x,3,pawZ-7)or Vector3.new(x,5,pawZ-1)
        local flight=tucked:Lerp(reaching,self.reach)
        if not front then flight=flight:Lerp(Vector3.new(x,1,pawZ+4),self.launch)end
        foot=foot:Lerp(flight,self.airBlend)
        local key=(front and "front"or"rear")..side
        local previous=self.feet[key]or{position=foot,pitch=0}
        local wantedPitch=swing*self.gait*.2+self.airBlend*((front and .45 or -.25)*(1-self.reach)-self.reach*.12)
        previous.position=previous.position:Lerp(foot,1-math.exp(-18*dt))
        previous.pitch+=(wantedPitch-previous.pitch)*(1-math.exp(-14*dt))
        self.feet[key]=previous;foot=previous.position
        local hip=bodyPose:PointToWorldSpace(Vector3.new(x,25,z))
        local up=(hip-foot).Unit
        local right=Vector3.xAxis-up*up:Dot(Vector3.xAxis);right=right.Unit
        local transform=CFrame.fromMatrix((hip+foot)*.5,right,up,right:Cross(up))*CFrame.new(-x,-13,-z)
        limbs[(front and "front"or"rear")..side]={transform=transform,foot=foot,hip=hip,paw=CFrame.new(foot)*CFrame.Angles(previous.pitch,0,0)*CFrame.new(-Vector3.new(x,3,pawZ))}
    end end
    local tailPoints={bodyPose:PointToWorldSpace(Vector3.new(0,28,20))}
    local tailLengths,legLengths={},{}
    for _,slot in ipairs(slots)do
        if slot.role=="tail"then tailLengths[slot.tailIndex]=(slot.ladderLength or 22)/self.scale
        elseif slot.role=="leg bone"then
            legLengths[(slot.localFrame.Z<0 and "front"or"rear")..(slot.localFrame.X<0 and -1 or 1)]=(slot.ladderLength or 22)/self.scale
        end
    end
    local tailFrames={}
    for i=1,3 do
        local t=self.time*math.pi*2*self.tailSpeed-(i-1)*.7
        local swing=math.sin(t)*math.rad(self.tailSway)*( .55+self.gait*.6)
        local pitch=math.rad(45+(i-1)*24)
        local standing=Vector3.new(math.sin(swing),math.sin(pitch),math.cos(pitch)*math.cos(swing)).Unit
        local resting=({Vector3.new(.78,-.2,-.6),Vector3.new(.12,0,-1),Vector3.new(-.95,0,-.3)})[i].Unit
        local wanted=standing:Lerp(resting,self.sit).Unit
        local previous=self.tailDirections[i]or wanted
        local direction=previous:Lerp(wanted,1-math.exp(-7*dt)).Unit
        local length=tailLengths[i]or 22
        local from=tailPoints[i]
        local dy=math.max(1.5,from.Y+direction.Y*length)-from.Y
        if math.abs(dy-direction.Y*length)>.001 then
            local flat=Vector3.new(direction.X,0,direction.Z).Unit
            direction=flat*math.sqrt(math.max(0,1-(dy/length)^2))+Vector3.yAxis*(dy/length)
        end
        tailPoints[i+1]=from+direction*length
        self.tailDirections[i]=direction
        -- Transport the width axis instead of switching lookAt up axes near a vertical curl.
        local right=self.tailRights[i]or Vector3.xAxis
        right-=direction*right:Dot(direction)
        if right.Magnitude<.01 then right=Vector3.yAxis-direction*direction.Y end
        right=right.Unit;self.tailRights[i]=right
        tailFrames[i]=CFrame.fromMatrix((from+tailPoints[i+1])*.5,right,right:Cross(direction),-direction)
    end
    local headRoles={head=true,["head cap"]=true,ear=true,muzzle=true,cheek=true,eye=true,brow=true,nose=true,whisker=true}
    for _,slot in ipairs(slots)do
        local role=slot.role
        if role=="tail"then
            slot.part.CFrame=basis*scaled(tailFrames[slot.tailIndex],self.scale)
        elseif role=="foreleg"or role=="hindleg"or role=="paw"or role=="toe"or role=="leg bone"then
            local side=slot.localFrame.X<0 and -1 or 1
            local front=(role=="foreleg")or(role~="hindleg"and slot.localFrame.Z<0)
            local limb=limbs[(front and "front"or"rear")..side]
            local up=(limb.hip-limb.foot).Unit
            local length=legLengths[(front and "front"or"rear")..side]or 22
            local bone=segmentFrame(limb.foot,limb.foot+up*length,Vector3.xAxis)
            if role=="leg bone"then
                slot.part.CFrame=basis*scaled(bone,self.scale)
            elseif slot.skinFrame then
                slot.part.CFrame=basis*scaled(bone*slot.skinFrame,self.scale)
            else slot.part.CFrame=basis*scaled((role=="paw"or role=="toe")and limb.paw*slot.localFrame or limb.transform*slot.localFrame,self.scale)end
        else
            local pose=headRoles[role]and headPose or(role=="neck"and neckPose or bodyPose)
            local expression=CFrame.new()
            local side=slot.localFrame.X<0 and -1 or 1
            local amount=self.faceAmount
            local blinkPhase=self.time%5.2
            local blink=self.blink and(blinkPhase>4.5 and blinkPhase<4.86)and math.sin((blinkPhase-4.5)/.36*math.pi)^2 or 0
            if role=="ear"then
                local twitch=math.sin(self.time*1.35+side*.8)*.055+math.sin(self.time*3.1+side)*.018
                expression=around(Vector3.new(side*12,49,-30),CFrame.Angles((twitch-self.airBlend*.05)*amount,side*(math.sin(self.time*.8)*.045+self.charge*.07)*amount,side*math.sin(self.time*1.1)*.025*amount))
            elseif role=="whisker"then
                expression=around(Vector3.new(side*7,42,-41.7),CFrame.Angles(math.sin(self.time*2.4+side)*.025*amount,side*(math.sin(self.time*1.7)*.035+self.gait*.035+self.charge*.06)*amount,0))
            elseif role=="eye"then
                expression=CFrame.new(math.sin(self.time*.75)*.22*amount,-blink*.18*amount,0)
                    *around(slot.localFrame.Position,CFrame.Angles(0,math.sin(self.time*.75)*.025*amount,0))
            elseif role=="brow"then
                expression=CFrame.new(0,(-blink*2.8+math.sin(self.time*1.1+side)*.12)*amount,-blink*.65*amount)
            elseif role=="muzzle"then
                local open=(.018+.016*(1+math.sin(self.time*2.2))+self.airBlend*.035)*amount
                expression=around(Vector3.new(0,43.7,-38),CFrame.Angles(-open,0,0))
            end
            slot.part.CFrame=basis*scaled(pose*expression*slot.localFrame,self.scale)
        end
    end
    local state=self.phase=="Ground"and(self.sit>.8 and"Sitting"or(self.gait>.1 and"Walking"or"Idle"))or self.phase
    self.debug:SetAttribute("State",state);self.debug:SetAttribute("HeadHeight",headHeight)
    self.debug:SetAttribute("SitBlend",self.sit);self.debug:SetAttribute("ChargeBlend",self.charge)
end
movement:AddToggle({Name="Cat movement enabled",Default=true,Callback=function(v)
    motion.enabled=v
    if ctx.ready then if v then motion:enter(ctx.generation)else motion:leave()end end
end})
sitControl=movement:AddToggle({Name="Cat sit",Default=false,Persist=false,Callback=function(v)motion.sitting=v end})
movement:AddButton({Name="Cat jump",Callback=function()motion:requestJump(true)end})
sectionSlider(movement,"Cat walk speed",8,25,12,function(v)motion.speed=v end,1)
sectionSlider(movement,"Cat turn smoothing",.5,8,3,function(v)motion.turnSpeed=v end,1)
sectionSlider(movement,"Cat gait tempo",.5,1.5,1,function(v)motion.gaitTempo=v end,2)
sectionSlider(movement,"Cat jump dash",0,35,20,function(v)motion.jumpDash=v end)
sectionSlider(movement,"Cat facial animation",0,2,1,function(v)motion.faceAmount=v end,1)
movement:AddToggle({Name="Cat blinking",Default=true,Callback=function(v)motion.blink=v end})
sectionSlider(movement,"Cat jump power",45,95,70,function(v)motion.jumpPower=v end)
sectionSlider(movement,"Cat jump preparation",.12,.6,.28,function(v)motion.prepareTime=v end,2)
sectionSlider(movement,"Cat tail sway",0,50,26,function(v)motion.tailSway=v end,1)
sectionSlider(movement,"Cat tail speed",.2,2,.8,function(v)motion.tailSpeed=v end,2)
movement:AddKeybind({Name="Cat sit key",Default="C",Callback=function(v)motion.sitKey=tostring(v);if motion.ready then motion:bindInput()end end})
movement:AddParagraph({Name="Cat controls",Content="Normal movement follows your character, seated in the cat head. Space/mobile Jump prepares then jumps; C toggles sitting and wraps the tail beside the paws. Three ladder segments form a raised, swaying tail. Movement disabled keeps the model as a fixed sculpture. Stop restores normal character height, speed and jumping."})
