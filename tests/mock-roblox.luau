-- Offline integration harness. This models lifecycle behavior, not replication.
local simulatedTime=0
local os={clock=function()return simulatedTime end}
local usedPoints
local V={};V.__index=function(self,key)
    if key=="Magnitude"then return math.sqrt(self.X^2+self.Y^2+self.Z^2)end
    if key=="Unit"then return self/self.Magnitude end
    return V[key]
end
Vector3={new=function(x,y,z)return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,_kind="Vector3"},V)end}
function V.__add(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function V.__sub(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
function V.__unm(a)return Vector3.new(-a.X,-a.Y,-a.Z)end
function V.__mul(a,b)if type(a)=="number"then a,b=b,a end;return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
function V.__div(a,b)return Vector3.new(a.X/b,a.Y/b,a.Z/b)end
function V:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V:Cross(b)return Vector3.new(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
function V:Lerp(b,t)return self+(b-self)*t end
Vector3.zero=Vector3.new();Vector3.xAxis=Vector3.new(1,0,0);Vector3.yAxis=Vector3.new(0,1,0);Vector3.zAxis=Vector3.new(0,0,1)
local C={}
local function frame(p,r,u,b)return setmetatable({p=p,r=r or Vector3.xAxis,u=u or Vector3.yAxis,b=b or Vector3.zAxis,_kind="CFrame"},C)end
C.__index=function(self,key)
    if key=="Position"then return self.p end
    if key=="Rotation"then return frame(Vector3.zero,self.r,self.u,self.b)end
    if key=="RightVector"then return self.r end
    if key=="UpVector"then return self.u end
    if key=="LookVector"then return -self.b end
    if key=="X"or key=="Y"or key=="Z"then return self.p[key]end
    return C[key]
end
function C:VectorToWorldSpace(v)return self.r*v.X+self.u*v.Y+self.b*v.Z end
function C:VectorToObjectSpace(v)return Vector3.new(self.r:Dot(v),self.u:Dot(v),self.b:Dot(v))end
function C:PointToObjectSpace(v)return self:VectorToObjectSpace(v-self.p)end
function C:PointToWorldSpace(v)return self.p+self:VectorToWorldSpace(v)end
function C:Inverse()
    local r=Vector3.new(self.r.X,self.u.X,self.b.X)
    local u=Vector3.new(self.r.Y,self.u.Y,self.b.Y)
    local b=Vector3.new(self.r.Z,self.u.Z,self.b.Z)
    local result=frame(Vector3.zero,r,u,b)
    result.p=result:VectorToWorldSpace(-self.p)
    return result
end
function C:ToObjectSpace(other)return self:Inverse()*other end
function C:ToEulerAnglesYXZ()return 0,0,0 end
function C:ToEulerAnglesXYZ()
    local y=math.asin(math.clamp(self.b.X,-1,1))
    if math.abs(math.cos(y))<.00001 then return math.atan2(self.u.Z,self.u.Y),y,0 end
    return math.atan2(-self.b.Y,self.b.Z),y,math.atan2(-self.u.X,self.r.X)
end
function C:ToAxisAngle()return Vector3.yAxis,0 end
local function quaternion(f)
    local a,b,c=f.r.X,f.u.X,f.b.X
    local d,e,g=f.r.Y,f.u.Y,f.b.Y
    local h,i,j=f.r.Z,f.u.Z,f.b.Z
    local trace=a+e+j
    if trace>0 then local s=math.sqrt(trace+1)*2;return {(i-g)/s,(c-h)/s,(d-b)/s,s/4}end
    if a>e and a>j then local s=math.sqrt(1+a-e-j)*2;return {s/4,(b+d)/s,(c+h)/s,(i-g)/s}end
    if e>j then local s=math.sqrt(1+e-a-j)*2;return {(b+d)/s,s/4,(g+i)/s,(c-h)/s}end
    local s=math.sqrt(1+j-a-e)*2;return {(c+h)/s,(g+i)/s,s/4,(d-b)/s}
end
function C:Lerp(other,t)
    local a,b=quaternion(self),quaternion(other)
    local dot=0
    for k=1,4 do dot+=a[k]*b[k]end
    if dot<0 then dot=-dot;for k=1,4 do b[k]=-b[k]end end
    local x,y=1-t,t
    if dot<.9995 then
        local theta=math.acos(math.clamp(dot,-1,1))
        x=math.sin((1-t)*theta)/math.sin(theta);y=math.sin(t*theta)/math.sin(theta)
    end
    local q,total={},0
    for k=1,4 do q[k]=a[k]*x+b[k]*y;total+=q[k]^2 end
    for k=1,4 do q[k]/=math.sqrt(total)end
    local u,v,w,s=q[1],q[2],q[3],q[4]
    return frame(self.p:Lerp(other.p,t),
        Vector3.new(1-2*(v*v+w*w),2*(u*v+w*s),2*(u*w-v*s)),
        Vector3.new(2*(u*v-w*s),1-2*(u*u+w*w),2*(v*w+u*s)),
        Vector3.new(2*(u*w+v*s),2*(v*w-u*s),1-2*(u*u+v*v)))
end
function C.__mul(a,b)
    if b._kind=="Vector3"then return a.p+a:VectorToWorldSpace(b)end
    return frame(a*b.p,a:VectorToWorldSpace(b.r),a:VectorToWorldSpace(b.u),a:VectorToWorldSpace(b.b))
end
CFrame={new=function(x,y,z)
    if type(x)=="table"then return frame(x)end
    return frame(Vector3.new(x,y,z))
end}
function CFrame.Angles(x,y,z)
    local a=frame(Vector3.zero,Vector3.xAxis,Vector3.new(0,math.cos(x),math.sin(x)),Vector3.new(0,-math.sin(x),math.cos(x)))
    local b=frame(Vector3.zero,Vector3.new(math.cos(y),0,-math.sin(y)),Vector3.yAxis,Vector3.new(math.sin(y),0,math.cos(y)))
    local c=frame(Vector3.zero,Vector3.new(math.cos(z),math.sin(z),0),Vector3.new(-math.sin(z),math.cos(z),0),Vector3.zAxis)
    return a*b*c
end
function CFrame.fromAxisAngle(axis,angle)
    local v=axis.Unit;local x,y,z=v.X,v.Y,v.Z
    local c,s=math.cos(angle),math.sin(angle);local t=1-c
    return frame(Vector3.zero,Vector3.new(t*x*x+c,t*x*y+s*z,t*x*z-s*y),
        Vector3.new(t*x*y-s*z,t*y*y+c,t*y*z+s*x),Vector3.new(t*x*z+s*y,t*y*z-s*x,t*z*z+c))
end
function CFrame.lookAt(p,q,up)
    local b=(p-q).Unit
    local r=(up or Vector3.yAxis):Cross(b).Unit
    return frame(p,r,b:Cross(r),b)
end
function CFrame.fromMatrix(p,r,u,b)return frame(p,r,u,b or r:Cross(u))end
CFrame.identity=CFrame.new()
local Colors={};Colors.__index=Colors
function Colors.__eq(a,b)return a.R==b.R and a.G==b.G and a.B==b.B end
Color3={new=function(r,g,b)return setmetatable({R=r or 0,G=g or 0,B=b or 0,_kind="Color3"},Colors)end}
Color3.fromRGB=function(r,g,b)return Color3.new(r/255,g/255,b/255)end
ColorSequence={new=function(value)return{Color=value}end}
function Colors:ToHSV()
    local hi,lo=math.max(self.R,self.G,self.B),math.min(self.R,self.G,self.B);local d=hi-lo
    local h=0
    if d>0 then if hi==self.R then h=((self.G-self.B)/d)%6 elseif hi==self.G then h=(self.B-self.R)/d+2 else h=(self.R-self.G)/d+4 end end
    return h/6,hi==0 and 0 or d/hi,hi
end
Color3.fromHSV=function(h,s,v)
    local i=math.floor(h*6);local f=h*6-i;local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s)
    local rgb=({{v,t,p},{q,v,p},{p,v,t},{p,q,v},{t,p,v},{v,p,q}})[i%6+1]
    return Color3.new(table.unpack(rgb))
end
local function anyEnum()return setmetatable({}, {__index=function(self,key)local t=anyEnum();rawset(self,key,t);return t end})end
Enum=anyEnum()
UDim2={new=function(...)return {...}end,fromScale=function(...)return {...}end,fromOffset=function(...)return {...}end}
UDim={new=function(...)return {...}end};Vector2={new=function(x,y)return {X=x or 0,Y=y or 0}end}
Faces={new=function(...)return {...}end};Axes={new=function(...)return {...}end}
RaycastParams={new=function()return {}end}
local oldTypeof=typeof
typeof=function(value)if type(value)=="table"and value._kind then return value._kind end;return oldTypeof(value)end
local function signal()
    local s={handlers={}}
    function s:Connect(fn)
        local c={connected=true,callback=fn}
        function c:Disconnect()self.connected=false end
        table.insert(self.handlers,c);return c
    end
    function s:Once(fn)
        local connection
        connection=self:Connect(function(...)connection:Disconnect();fn(...)end)
        return connection
    end
    function s:Fire(...)
        for _,c in ipairs(table.clone(self.handlers))do if c.connected then c.callback(...)end end
    end
    return s
end
local I={}
I.__index=function(self,key)
    if key=="Parent"then return rawget(self,"_parent")end
    if key=="Position"then return self.CFrame.Position end
    if key=="AssemblyRootPart"then return self end
    if key=="AssemblyMass"then return 1 end
    if key=="AssemblyCenterOfMass"then return self.Position end
    return I[key]or self:FindFirstChild(key)
end
I.__newindex=function(self,key,value)
    if key=="Parent"then
        local prev=rawget(self,"_parent")
        if prev then local i=table.find(prev.children,self);if i then table.remove(prev.children,i)end end
        rawset(self,"_parent",value)
        if value then
            table.insert(value.children,self);value.ChildAdded:Fire(self)
            local ancestor=value
            while ancestor do ancestor.DescendantAdded:Fire(self);ancestor=ancestor.Parent end
        end
    else rawset(self,key,value)end
end
Instance={new=function(class,parent)
    local obj=setmetatable({_kind="Instance",ClassName=class,Name=class,children={},attributes={},
        ChildAdded=signal(),Destroying=signal(),Touched=signal(),DescendantAdded=signal(),
        MouseEnter=signal(),MouseLeave=signal(),MouseButton1Down=signal(),MouseButton1Up=signal(),MouseDrag=signal(),
        MouseButton1Click=signal(),InputBegan=signal(),Event=signal(),
        CFrame=CFrame.new(),Size=Vector3.new(1,1,1),AssemblyLinearVelocity=Vector3.zero,AssemblyAngularVelocity=Vector3.zero,
        CanCollide=true,CanQuery=true,Massless=false,Anchored=false,ReceiveAge=0,Transparency=0,Reflectance=0,Material=Enum.Material.Plastic,MaterialVariant="",Color=Color3.new(1,1,1),
        Health=100,WalkSpeed=16,HipHeight=0,MoveDirection=Vector3.zero,PlatformStand=false,AutoRotate=true,BreakJointsOnDeath=true},I)
    if parent then obj.Parent=parent end
    return obj
end}
function I:IsA(class)return self.ClassName==class or class=="Instance"or (class=="BasePart"and (self.ClassName=="Part"or self.ClassName=="VehicleSeat"or self.ClassName=="Seat"))end
function I:GetChildren()return table.clone(self.children)end
function I:GetDescendants()
    local children={}
    for _,v in ipairs(self.children)do table.insert(children,v);for _,d in ipairs(v:GetDescendants())do table.insert(children,d)end end
    return children
end
function I:FindFirstChild(name,recursive)
    for _,v in ipairs(self.children)do if v.Name==name then return v end end
    if recursive then for _,v in ipairs(self.children)do local found=v:FindFirstChild(name,true);if found then return found end end end
end
function I:WaitForChild(name)return self:FindFirstChild(name)end
function I:FindFirstChildWhichIsA(class,recursive)
    for _,v in ipairs(self.children)do if v:IsA(class)then return v end end
    if recursive then for _,v in ipairs(self.children)do local found=v:FindFirstChildWhichIsA(class,true);if found then return found end end end
end
function I:FindFirstChildOfClass(class)return self:FindFirstChildWhichIsA(class)end
function I:GetAttribute(key)return self.attributes[key]end
function I:GetAttributes()return table.clone(self.attributes)end
function I:SetAttribute(key,value)self.attributes[key]=value end
function I:GetFullName()return self.Name end
function I:GetPivot()local part=self:FindFirstChildWhichIsA("BasePart",true);return part and part.CFrame or self.CFrame end
function I:PivotTo(cf)
    local delta=cf*self:GetPivot():Inverse()
    if self:IsA("BasePart")then self.CFrame=cf else
        for _,v in ipairs(self:GetDescendants())do if v:IsA("BasePart")then v.CFrame=delta*v.CFrame end end
    end
end
function I:GetBoundingBox()local part=self:FindFirstChildWhichIsA("BasePart",true);return self.BoundsFrame or part.CFrame,self.BoundsSize or part.Size end
function I:Destroy()
    if self.SpaceCost and usedPoints then usedPoints.Value=usedPoints.Value-self.SpaceCost;self.SpaceCost=nil end
    self.Destroying:Fire();for _,v in ipairs(self:GetChildren())do v:Destroy()end;self.Parent=nil
end
function I:GetPropertyChangedSignal()return signal()end
function I:Clear()assert(self:IsA("Trail"),"Only Trail:Clear is modeled");self.ClearCalls=(self.ClearCalls or 0)+1 end
function I:Fire(...)self.Event:Fire(...)end
function I:SetStateEnabled()end
function I:ChangeState()end
function I:Sit(hum)self.Occupant=hum;hum.SeatPart=self;hum.Sit=true end
function I:IsGrounded()return false end
function I:IsDescendantOf(ancestor)local v=self.Parent;while v do if v==ancestor then return true end;v=v.Parent end;return false end
local loadedTracks={}
function I:LoadAnimation(animation)
    local track=Instance.new("AnimationTrack")
    track.Animation=animation
    function track:Play()self.IsPlaying=true end
    function track:Stop()self.IsPlaying=false end
    function track:AdjustSpeed(value)self.Speed=value end
    table.insert(loadedTracks,track)
    return track
end
local queue={}
local cancelledThreads={}
task={spawn=function(fn,...)
    local thread=coroutine.create(fn)
    table.insert(queue,{thread=thread,args=table.pack(...)})
    return thread
end,wait=function(seconds)return coroutine.yield(seconds or .05)end}
task.defer=task.spawn
task.delay=function(seconds,fn,...)
    local args=table.pack(...)
    return task.spawn(function()task.wait(seconds);fn(table.unpack(args,1,args.n))end)
end
task.cancel=function(thread)cancelledThreads[thread]=true end
local updatePlotLocation=function()end
local updateFigurePreparation=function()end
local mockFigurePrepareDenied=false
local function pump(steps)
    for _=1,steps do
        simulatedTime+=.05
        updatePlotLocation();updateFigurePreparation()
        local pending=queue;queue={}
        for _,entry in ipairs(pending)do
            if cancelledThreads[entry.thread]then continue end
            if entry.wake and simulatedTime<entry.wake then table.insert(queue,entry);continue end
            local ok,err=coroutine.resume(entry.thread,table.unpack(entry.args,1,entry.args.n))
            assert(ok,err)
            if coroutine.status(entry.thread)~="dead"then table.insert(queue,{thread=entry.thread,args=table.pack(),wake=simulatedTime+(tonumber(err)or .05)})end
        end
    end
end
local world=Instance.new("Folder");world.Name="Workspace";world.FallenPartsDestroyHeight=-500;world.Gravity=196.2
local spawnLocation=Instance.new("Part",world);spawnLocation.Name="SpawnLocation";spawnLocation.CFrame=CFrame.new(0,15,0)
world.CurrentCamera={CFrame=CFrame.new(0,10,20),CameraType=Enum.CameraType.Custom}
local mockRoadVoid,mockRoadWall=false,false
local centipedeTestSurface=false
local centipedeVoid=false
local centipedeCollisionMiss=false
local centipedeObstacles={}
local centipedeBumps=false
local centipedeWallSeam=false
function world:Raycast(origin,direction,params)
    if centipedeTestSurface and params and params.FilterType~=Enum.RaycastFilterType.Include then
        if centipedeCollisionMiss and params.RespectCanCollide then return end
        if centipedeVoid then return end
        for _,obstacle in ipairs(centipedeObstacles)do
            local excluded=false
            for _,ancestor in ipairs(params.FilterDescendantsInstances or{})do
                if obstacle==ancestor or obstacle:IsDescendantOf(ancestor)then excluded=true;break end
            end
            if not excluded then return{Instance=obstacle,Position=origin+direction*.2,Normal=-direction.Unit}end
        end
        local nearest,result=2,nil
        local function candidate(t,normal)
            if t>=0 and t<=1 and t<nearest then nearest=t;result={Position=origin+direction*t,Normal=normal}end
        end
        if direction.Y<-.00001 then
            local floorY=centipedeBumps and(math.sin(origin.X*4)>0 and 1.2 or -1.2)or 0
            local floor=(floorY-origin.Y)/direction.Y;local point=origin+direction*floor
            if point.Z>=-30 then candidate(floor,centipedeBumps and Vector3.new(.05,1,0).Unit or Vector3.yAxis)end
            local roof=(30-origin.Y)/direction.Y;point=origin+direction*roof
            if point.Z<=-30 then candidate(roof,Vector3.yAxis)end
        end
        if direction.Z<-.00001 then
            local wall=(-30-origin.Z)/direction.Z;local point=origin+direction*wall
            if point.Y>=0 and point.Y<=30 and not(centipedeWallSeam and math.abs(point.X-1010)<.5)then candidate(wall,Vector3.zAxis)end
        end
        return result
    end
    if params and params.RespectCanCollide then
        if mockRoadVoid then return nil end
        if mockRoadWall and math.abs(direction.Y)<.1 then
            return {Position=origin+direction*.2,Normal=-direction.Unit}
        end
    end
    if params and params.FilterType==Enum.RaycastFilterType.Include then
        local nearest,result=2,nil
        for _,part in ipairs(params.FilterDescendantsInstances or{})do
            if not part.CanQuery then continue end
            local o=part.CFrame:PointToObjectSpace(origin);local d=part.CFrame:VectorToObjectSpace(direction)
            local lo,hi,valid=0,1,true
            for _,axis in ipairs({"X","Y","Z"})do
                local extent=part.Size[axis]/2
                if math.abs(d[axis])<.000001 then
                    if math.abs(o[axis])>extent then valid=false;break end
                else
                    local a,b=(-extent-o[axis])/d[axis],(extent-o[axis])/d[axis]
                    if a>b then a,b=b,a end
                    lo=math.max(lo,a);hi=math.min(hi,b)
                    if lo>hi then valid=false;break end
                end
            end
            if valid and lo<nearest then nearest=lo;result={Instance=part,Position=origin+direction*lo,Normal=Vector3.zAxis}end
        end
        return result
    end
    if direction.Y<0 then
        local t=-origin.Y/direction.Y
        if t>=0 and t<=1 then return {Position=origin+direction*t,Normal=Vector3.yAxis}end
    end
end
workspace=world
local storage=Instance.new("Folder")
local player=Instance.new("Player");player.Name="TestPlayer";player.UserId=1;player.CharacterAdded=signal();player.CharacterRemoving=signal()
local playerGui=Instance.new("PlayerGui",player)
function player:GetNetworkPing()return .05 end
function player:IsFriendsWith()return false end
local char=Instance.new("Model",world);char.Name="Character";player.Character=char
local root=Instance.new("Part",char);root.Name="HumanoidRootPart";root.CFrame=CFrame.new(0,20,0)
local hum=Instance.new("Humanoid",char)
local grabbingScript=Instance.new("LocalScript",char);grabbingScript.Name="GrabbingScript";grabbingScript.Enabled=true
local animator=Instance.new("Animator",hum)
local torso=Instance.new("Part",char);torso.Name="Torso";torso.CFrame=root.CFrame
local leftArm=Instance.new("Part",char);leftArm.Name="Left Arm";leftArm.CFrame=root.CFrame*CFrame.new(-1.5,0,0)
local leftGrip=Instance.new("Attachment",leftArm);leftGrip.Name="LeftGripAttachment"
local targetPlayer=Instance.new("Player");targetPlayer.Name="Target";targetPlayer.UserId=2
local targetCharacter=Instance.new("Model",world);targetPlayer.Character=targetCharacter
local targetRoot=Instance.new("Part",targetCharacter);targetRoot.Name="HumanoidRootPart";targetRoot.CFrame=root.CFrame;targetRoot.ReceiveAge=.3
local targetHum=Instance.new("Humanoid",targetCharacter);targetHum.WalkSpeed=23
local targetTorso=Instance.new("Part",targetCharacter);targetTorso.Name="Torso";targetTorso.CFrame=root.CFrame
local inventory=Instance.new("Folder",world);inventory.Name=player.Name.."SpawnedInToys"
local plots=Instance.new("Folder",world);plots.Name="Plots"
local plotItems=Instance.new("Folder",world);plotItems.Name="PlotItems"
local plot=Instance.new("Model",plots);plot.Name="Plot1"
local plotArea=Instance.new("Part",plot);plotArea.Name="PlotArea";plotArea.CFrame=CFrame.new(1000,20,0);plotArea.Size=Vector3.new(100,60,100)
local sign=Instance.new("Model",plot);sign.Name="PlotSign"
local owners=Instance.new("Folder",sign);owners.Name="ThisPlotsOwners"
local signPart=Instance.new("Model",sign);signPart.Name="Sign"
local plus=Instance.new("Model",signPart);plus.Name="Plus"
local plusPart=Instance.new("Part",plus);plusPart.Name="PlusGrabPart";plusPart.CFrame=CFrame.new(1000,20,45)
local inPlot=Instance.new("BoolValue",player);inPlot.Name="InPlot";inPlot.Value=false
local waypoints=Instance.new("Folder",world);waypoints.Name="Waypoints"
local blueHouse=Instance.new("Part",waypoints);blueHouse.Name="BlueHouse";blueHouse.CFrame=plotArea.CFrame
updatePlotLocation=function()
    local p=plotArea.CFrame:PointToObjectSpace(root.Position)
    inPlot.Value=math.abs(p.X)<50 and math.abs(p.Y)<30 and math.abs(p.Z)<50
end
local can=Instance.new("BoolValue",player);can.Name="CanSpawnToy";can.Value=true
local capacity=Instance.new("IntValue",player);capacity.Name="ToysLimitCap";capacity.Value=1000
usedPoints=Instance.new("IntValue",player);usedPoints.Name="UsedToyPoints";usedPoints.Value=0
local services={Players={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal()},ReplicatedStorage=storage,Workspace=world,RunService={Heartbeat=signal()},UserInputService={TouchEnabled=false}}
local lighting=Instance.new("Lighting",storage)
lighting.Name="Lighting";lighting.Brightness=2;lighting.ClockTime=14;lighting.ExposureCompensation=0
lighting.Ambient=Color3.fromRGB(90,90,90);lighting.OutdoorAmbient=Color3.fromRGB(128,128,128)
lighting.GlobalShadows=true;lighting.ShadowSoftness=.3;lighting.EnvironmentDiffuseScale=.8;lighting.EnvironmentSpecularScale=.6
lighting.FogStart=0;lighting.FogEnd=100000;lighting.FogColor=Color3.fromRGB(192,192,192)
services.Lighting=lighting
services.HttpService=JsonService
local carActions={}
services.ContextActionService={}
function services.ContextActionService:BindActionAtPriority(name,callback,touch,priority,...)
    carActions[name]={callback=callback,priority=priority}
end
function services.ContextActionService:UnbindAction(name)carActions[name]=nil end
function services.ContextActionService:SetTitle(name,title)if carActions[name]then carActions[name].title=title end end
services.UserInputService.InputBegan=signal()
services.UserInputService.WindowFocusReleased=signal()
services.UserInputService.InputChanged=signal();services.UserInputService.InputEnded=signal()
services.RunService.PreSimulation=signal()
local function fireFrame(dt)services.RunService.PreSimulation:Fire(dt);services.RunService.Heartbeat:Fire(dt)end
local renderBindings={}
function services.RunService:BindToRenderStep(name,priority,callback)renderBindings[name]=callback end
function services.RunService:UnbindFromRenderStep(name)renderBindings[name]=nil end
local function render()for _,fn in pairs(renderBindings)do fn()end end
function services.Players:GetPlayers()return {player,targetPlayer}end
function services.Players:GetPlayerFromCharacter(character)if character==char then return player elseif character==targetCharacter then return targetPlayer end end
function services.UserInputService:GetFocusedTextBox()return nil end
local pressedKeys={}
function services.UserInputService:IsKeyDown(key)return pressedKeys[key]==true end
function services.UserInputService:IsGamepadButtonDown()return false end
function services.UserInputService:GetMouseLocation()return Vector2.new(120,80)end
services.UserInputService.MouseIconEnabled=true
services.UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter
game={GetService=function(_,name)return assert(services[name],name)end}
local mouseState={Hit=CFrame.new(5,22,5),UnitRay={Origin=Vector3.new(0,20,30),Direction=Vector3.new(0,0,-1)}}
function player:GetMouse()return mouseState end
local mockFiles,mockFolders={},{}
makefolder=function(path)mockFolders[path]=true end
writefile=function(path,text)
    local folder=path:match("^(.*)/[^/]+$");assert(mockFolders[folder],"Directory was not created")
    mockFiles[path]=text
end
readfile=function(path)return assert(mockFiles[path],"File was not found")end
isfile=function(path)return mockFiles[path]~=nil end
listfiles=function(folder)
    local paths={};for path in pairs(mockFiles)do if path:sub(1,#folder+1)==folder.."/"then table.insert(paths,path)end end
    return paths
end
delfile=function(path)mockFiles[path]=nil end
local clipboardText
setclipboard=function(text)clipboardText=text end
local menu=Instance.new("Folder",storage);menu.Name="MenuToys"
local grabEvents=Instance.new("Folder",storage);grabEvents.Name="GrabEvents"
local ownerRemote=Instance.new("RemoteEvent",grabEvents);ownerRemote.Name="SetNetworkOwner"
function ownerRemote:FireServer(part)
    part.OwnerRequests=(part.OwnerRequests or 0)+1
    if part==plusPart and #owners:GetChildren()==0 then
        local owner=Instance.new("StringValue",owners);owner.Name="Value";owner.Value=player.Name
        if not plotItems:FindFirstChild(plot.Name)then
            local items=Instance.new("Folder",plotItems);items.Name=plot.Name
        end
    end
    if not part.OwnerDenied then part.ReceiveAge=0 end
end
local releaseGrab=Instance.new("RemoteEvent",grabEvents);releaseGrab.Name="DestroyGrabLine"
local releasedGrabPart
function releaseGrab:FireServer(part)releasedGrabPart=part end
local characterEvents=Instance.new("Folder",storage);characterEvents.Name="CharacterEvents"
local ragdollRemote=Instance.new("RemoteEvent",characterEvents);ragdollRemote.Name="RagdollRemote"
local selfRagdollCalls=0
function ragdollRemote:FireServer(part,duration)
    selfRagdollCalls+=1
    if mockFigurePrepareDenied then return end
    local character=part.Parent;local humanoid=character:FindFirstChildOfClass("Humanoid")
    local value=humanoid:FindFirstChild("Ragdolled")or Instance.new("BoolValue",humanoid);value.Name="Ragdolled";value.Value=duration>0
end
updateFigurePreparation=function()
    if mockFigurePrepareDenied then return end
    for _,folder in ipairs({inventory,plotItems:FindFirstChild(plot.Name)})do
        if folder then for _,toy in ipairs(folder:GetChildren())do
            local p=toy:FindFirstChild("SoundPart")
            if toy.Name=="PalletLightBrown"and p and p.AssemblyLinearVelocity.Y==-10 then
                if(p.Position-targetTorso.Position).Magnitude<3 then
                    local value=targetHum:FindFirstChild("Ragdolled");if value then value.Value=true end
                end
            end
        end end
    end
end
local spawn=Instance.new("RemoteFunction",menu);spawn.Name="SpawnToyRemoteFunction"
local destroy=Instance.new("RemoteEvent",menu);destroy.Name="DestroyToy"
function destroy:FireServer(toy)toy:Destroy()end
local function addPart(model,name,class)local p=Instance.new(class or "Part",model);p.Name=name;p.CFrame=root.CFrame;return p end
local mockBarrierDisabled=false
local spawnFault
local mockSparkerHouseRules
local coconutFault
local holdCalls=0
local spawnCalls=0
local originalDestroy=destroy.FireServer
function destroy:FireServer(toy)
    local hold=toy:FindFirstChild("HoldPart")
    local rigid=hold and hold:FindFirstChild("RigidConstraint")
    if toy.Name=="FoodHamburger"and inPlot.Value and rigid and rigid.Attachment1 then mockBarrierDisabled=true end
    originalDestroy(self,toy)
end
local mockPalletScale=1
function spawn:InvokeServer(name,cf)
    spawnCalls+=1
    local fault=spawnFault
    if fault=="throw"then error("Injected spawn rejection",0)end
    if fault=="hang"then task.wait(60);return nil end
    if fault=="late"then task.wait(12)end
    if name=="FireworkSparkler"and mockSparkerHouseRules then
        local rules=mockSparkerHouseRules;updatePlotLocation()
        if not inPlot.Value then rules.outsideAttempts+=1;return nil end
        local spent=15
        for _,toy in ipairs(plotItems:FindFirstChild(plot.Name):GetChildren())do if toy:IsA("Model")or toy:IsA("BasePart")then
            spent+=toy:GetAttribute("SpacePoints")or({FireworkSparkler=20,Campfire=20,CreatureBlobman=25})[toy.Name]or 5
        end end
        if spent+20>600 then rules.fullAttempts+=1;return nil end
        if rules.refuseAfter and rules.accepted>=rules.refuseAfter then return nil end
        rules.accepted+=1
    end
    local toy=Instance.new("Model");toy.Name=name;toy.FixtureSpawnFrame=cf
    local part=addPart(toy,"SoundPart");part.CFrame=cf
    part.Size=name=="LadderLightBrown"and Vector3.new(2,22,1)or Vector3.new(11.35,1,11.35)
    if name=="PalletLightBrown"then part.Size=part.Size*mockPalletScale end
    if name=="TelevisionFlatscreen"or name=="TestFlatPanel"then
        part.Size=Vector3.new(1,1,1);part.Transparency=1;part.AssemblyMass=.2
        toy.BoundsFrame=cf;toy.BoundsSize=Vector3.new(12,12,4)
        task.delay(.15,function()
            if not toy.Parent then return end
            local screen=addPart(toy,"DisplayPanel");screen.Size=Vector3.new(12,8,2);screen.CFrame=cf;screen.AssemblyMass=4;screen.ReceiveAge=.3
            local stand=addPart(toy,"UnweldedStand");stand.Size=Vector3.new(6,2,3);stand.CFrame=cf*CFrame.new(0,-5,2);stand.AssemblyMass=2
        end)
    end
    if name=="FireworkSparkler"then
        local stick=addPart(toy,"Stick");stick.Size=Vector3.new(1,10,1);stick.CFrame=cf
        local a=Instance.new("Attachment",stick);a.Name="NativeSpark0";a.Position=Vector3.new(-.1,5,0)
        local b=Instance.new("Attachment",stick);b.Name="NativeSpark1";b.Position=Vector3.new(.1,5,0)
        local trail=Instance.new("Trail",stick);trail.Name="NativeSparkTrail";trail.Attachment0=a;trail.Attachment1=b;trail.Enabled=true;trail.Lifetime=.8
    end
    if name=="JapaneseLantern"then
        part.Size=Vector3.new(2.5,4,2.5)
        local glow=Instance.new("PointLight",part);glow.Enabled=true
        local float=Instance.new("BodyForce",part);float.Force=Vector3.new(0,200,0)
    end
    if name=="TractorGreen"then
        local pilot=addPart(toy,"VehicleSeat","VehicleSeat");pilot.CFrame=cf;pilot.MaxSpeed=25
        for i=1,4 do local tire=addPart(toy,"NativeWheel"..i);tire.Size=Vector3.new(2,5,5);tire.CFrame=cf*CFrame.new(i%2==0 and 4 or -4,-3,i<=2 and -5 or 5)end
    end
    if name=="RollerGrayPurple"then
        part.Size=Vector3.new(3,8,8)
        for _,z in ipairs({-2,2})do
            local caster=addPart(toy,"AuxiliaryWheel");caster.Size=Vector3.new(1,1,1);caster.CFrame=cf*CFrame.new(-3,-2,z)
        end
    end
    if name=="GlassBoxGray"then
        toy.BoundsFrame=cf;toy.BoundsSize=Vector3.new(6,6,6);part.Size=Vector3.new(.1,.1,.1);part.Transparency=1
        for _,wall in ipairs({
            {Vector3.new(-3,0,0),Vector3.new(.2,6,6)},
            {Vector3.new(3,0,0),Vector3.new(.2,6,6)},
            {Vector3.new(0,0,-3),Vector3.new(6,6,.2)},
            {Vector3.new(0,0,3),Vector3.new(6,6,.2)},
            {Vector3.new(0,-3,0),Vector3.new(6,.2,6)},
        })do
            local panel=addPart(toy,"GlassWall");panel.Size=wall[2];panel.CFrame=cf*CFrame.new(wall[1]);panel.Transparency=.5
        end
    end
    if name=="SpotlightGreen"then
        local light=Instance.new("SpotLight",part);light.Face=Enum.NormalId.Top;light.Enabled=true
    end
    if (name=="FoodCoconut"or name=="FoodHamburger")and not(name=="FoodCoconut"and coconutFault=="missing-hold")then
        local fault=coconutFault
        local container=toy
        if name=="FoodCoconut"and fault=="nested"then container=Instance.new("Model",toy);container.Name="FoodComponents"end
        local hold=addPart(container,"HoldPart")
        local rigid
        if not(name=="FoodCoconut"and(fault=="missing-rigid"or fault=="late-rigid"))then
            rigid=Instance.new("RigidConstraint",hold)
        elseif fault=="late-rigid"then
            task.delay(.5,function()
                if toy.Parent then rigid=Instance.new("RigidConstraint",hold);rigid.Enabled=true end
            end)
        end
        local grab=Instance.new("RemoteFunction",hold);grab.Name="HoldItemRemoteFunction"
        local drop=Instance.new("RemoteFunction",hold);drop.Name="DropItemRemoteFunction"
        if name=="FoodCoconut"and fault=="denied"then
            part.ReceiveAge=.3;part.OwnerDenied=true
            rigid.Attachment1=Instance.new("Attachment",targetRoot)
        elseif name=="FoodCoconut"and fault=="drop-hang"then rigid.Attachment1=leftGrip end
        function grab:InvokeServer()
            holdCalls+=1
            if name=="FoodCoconut"and fault then return false end
            if rigid then rigid.Attachment1=leftGrip end
        end
        function drop:InvokeServer()
            if name=="FoodCoconut"and fault=="denied"then return false end
            if name=="FoodCoconut"and fault=="drop-hang"then task.wait(60);return end
            if rigid then rigid.Attachment1=nil end
        end
    end
    if name=="CreatureBlobman"then
        addPart(toy,"VehicleSeat","VehicleSeat")
        local detector=addPart(toy,"RightDetector");local weld=Instance.new("Attachment",detector);weld.Name="RightWeld"
        local service=Instance.new("Folder",toy);service.Name="BlobmanSeatAndOwnerScript"
        for _,key in ipairs({"CreatureGrab","CreatureRelease"})do
            local remote=Instance.new("RemoteEvent",service);remote.Name=key
            function remote:FireServer(...)
                local args={...}
                if key=="CreatureGrab" and args[2]then args[2].ReceiveAge=0 end
            end
        end
    end
    updatePlotLocation()
    toy.SpawnedInPlot=inPlot.Value
    toy.Parent=inPlot.Value and plotItems:FindFirstChild(plot.Name)or inventory
    toy.SpaceCost=({FireworkSparkler=20,NinjaKunai=5})[name]or 1
    usedPoints.Value+=toy.SpaceCost
    if name=="Boombox"and not inPlot.Value and not mockBarrierDisabled then
        local location=plotArea.CFrame:PointToObjectSpace(cf.Position)
        if math.abs(location.X)<50 and math.abs(location.Z)<50 then task.defer(function()toy:Destroy()end)end
    end
    if fault=="spawn-then-hang"then task.wait(60)end
    return toy
end
local controls={}
local tabs={}
local notifications={}
local function element(config)
    local e={Value=config and config.Default}
    function e:SetValue(value)
        if config.Multi and type(value)=="string"then value={value}end
        self.Value=value;if config.Callback then config.Callback(value)end
    end
    function e:SetDefault(value)self:SetValue(value)end
    function e:SetValues(value)if config then config.Values=value end end
    function e:Edit(text)self.text=text end
    function e:EditContent(text)self.text=text end
    if config then controls[config.Name]=e end
    return e
end
local UI={}
function UI:AddLabel(text)local e=element();e.text=text;return e end
function UI:AddParagraph(config)return element(config)end
function UI:AddToggle(config)return element(config)end
function UI:AddSlider(config)return element(config)end
function UI:AddTextbox(config)return element(config)end
function UI:AddKeybind(config)return element(config)end
function UI:AddColorPicker(config)return element(config)end
function UI:AddDropdown(config)return element(config)end
function UI:AddButton(config)local e=element(config);function e:Click()config.Callback()end;return e end
function UI:AddSection()return setmetatable({}, {__index=UI})end
function UI:DrawTab(config)tabs[config.Name]=true;return setmetatable({}, {__index=UI})end
function UI:SetResizable()end
function UI:SetKeybind()end
local FakeAirflow={ScreenGui=Instance.new("ScreenGui",world)}
local windowName,windowKey,windowUnlock
function FakeAirflow:Init(config)
    windowName=config.Name;windowKey=config.Keybind;windowUnlock=config.UnlockMouse
    local visibility={Event=signal()}
    function visibility:Fire(value)self.Event:Fire(value)end
    local window=setmetatable({Toggle=true,VisibilityChanged=visibility},{__index=UI})
    function window:SetVisible(value)self.Toggle=value;self.VisibilityChanged:Fire(value)end
    return window
end
function FakeAirflow:Notify(config)table.insert(notifications,config.Content)end
function FakeAirflow:Unload()self.Unloaded=true;self.ScreenGui:Destroy()end
warn=function(...)print("WARN",...)end
