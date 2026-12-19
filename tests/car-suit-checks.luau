do
local before=root.CFrame
local car=controller("Car Suit")
local folder=plotItems:FindFirstChild(plot.Name)
local occupied={}
for i=1,51 do local toy=Instance.new("Model",folder);toy.Name="OccupiedCarHouse"..i;Instance.new("Part",toy);table.insert(occupied,toy)end
local startSpawns=spawnCalls
controls["Enable Car Suit"]:SetValue(true);pump(80)
assert(not car.enabled and spawnCalls==startSpawns,"Car Suit did not check the 600-point house budget before spawning")
for _,toy in ipairs(occupied)do toy:Destroy()end
controls["Retry Car Suit"]:Click();pump(1000)
assert(car.enabled and car.ready and #car.toys==95,"Car Suit did not build 94 TetracubeI rods and a tractor")
local tractor,seat,count
count=0
for _,entry in ipairs(car.toys)do
    assert(entry.toy.SpawnedInPlot,"Car Suit toy was built outside the house")
    if entry.toy.Name=="TractorGreen"then tractor=entry.toy;seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)else
        assert(entry.toy.Name=="TetracubeI","Car Suit used an unrequested hull material")
        count+=1
        for _,part in ipairs(entry.toy:GetDescendants())do if part:IsA("BasePart")then assert(not part.CanCollide and not part.CanTouch and not part.Anchored,"Car hull can collide with or fling the tractor")end end
    end
end
assert(count==94 and count*5+10==480,"Wrong reference Car Suit material budget")
assert(seat and hum.SeatPart==seat and seat.Occupant==hum,"Auto board did not seat the player inside the native tractor")
local groundStart=tractor:GetPivot()
local integrationOffsets={}
for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")then integrationOffsets[part]=groundStart:ToObjectSpace(part.CFrame)end end
Window:SetVisible(false)
local wheel=tractor:FindFirstChild("NativeWheel1")
assert(wheel and math.abs(wheel.Position.Y-wheel.Size.Y*.5-.15)<.001,"Car Suit did not place the tractor wheels on supporting ground")
assert(seat.MaxSpeed==30 and not seat.Anchored,"Native tractor drive was replaced or frozen")
for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")then assert(part.CanCollide and not part.Anchored,"Car Suit disabled the tractor's native ground contact")end end
assert(not tractor:FindFirstChildWhichIsA("AlignPosition",true)and not tractor:FindFirstChildWhichIsA("AlignOrientation",true),"Car Suit installed hover/flight constraints on the tractor")
local function targets(role)
    local list={};for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCar "..role then table.insert(list,part)end end
    return list
end
assert(#targets("floor")==0 and #targets("roof")==8 and #targets("A pillar")==2 and #targets("C pillar")==2,"Car Suit retained the lower step or lost roof/pillars")
fireFrame(.05)
local minimum,maximum=Vector3.new(1e6,1e6,1e6),Vector3.new(-1e6,-1e6,-1e6)
for _,part in ipairs(world:GetChildren())do if part.Name:sub(1,12)=="FunalityCar "and part.Name~="FunalityCar wheel"then
    local frame=seat.CFrame:ToObjectSpace(part.CFrame)
    local p=frame.Position
    local function extent(axis)return math.abs(frame.RightVector[axis])+math.abs(frame.UpVector[axis])+math.abs(frame.LookVector[axis])*4 end
    minimum=Vector3.new(math.min(minimum.X,p.X-extent("X")),math.min(minimum.Y,p.Y-extent("Y")),math.min(minimum.Z,p.Z-extent("Z")))
    maximum=Vector3.new(math.max(maximum.X,p.X+extent("X")),math.max(maximum.Y,p.Y+extent("Y")),math.max(maximum.Z,p.Z+extent("Z")))
end end
local ratio=(maximum.Z-minimum.Z)/(maximum.X-minimum.X)
assert(ratio>2.2 and ratio<2.8,"Reference body must be long and narrow, not a wide short box: "..tostring(ratio))
assert(maximum.Y-minimum.Y>10,"Car lost its raised enclosed cabin")
assert(not world:FindFirstChild("FunalityCar nose"),"The old upright nose wall remains")
assert(#targets("rounded nose")==8 and #targets("nose crown")==4 and #targets("nose shoulder")==8 and #targets("nose skirt")==4 and #targets("nose floor")==0,"The front bulb is not a closed rounded shell")
local upNormal,frontNormal,lateral=false,false,false
for _,part in ipairs(targets("rounded nose"))do
    local normal=seat.CFrame:VectorToObjectSpace(part.CFrame.UpVector)
    upNormal=upNormal or normal.Y>.9
    frontNormal=frontNormal or normal.Z< -.85
end
for _,part in ipairs(targets("nose crown"))do lateral=lateral or math.abs(seat.CFrame:VectorToObjectSpace(part.CFrame.UpVector).X)>.15 end
assert(upNormal and frontNormal and lateral,"Nose normals do not wrap from hood top around the front and sides; a flat ramp remains")
assert(#targets("hood")==6,"The short flat deck was replaced by a long flat hood again")
local wheels=targets("wheel");assert(#wheels==24,"Four 6-rod inset wheels are missing")
local groups={}
local sideExtent=0
for _,part in ipairs(targets("side"))do sideExtent=math.max(sideExtent,math.abs(seat.CFrame:PointToObjectSpace(part.Position).X))end
assert(sideExtent>6.5 and sideExtent<6.7,"Car became too wide again")
for _,part in ipairs(wheels)do
    local p=seat.CFrame:PointToObjectSpace(part.Position)
    local key=(p.X<0 and "left"or"right")..(p.Z<0 and "front"or"rear")
    groups[key]=(groups[key]or 0)+1
    assert(math.abs(p.X)<sideExtent and math.abs(p.X)>6.1,"Tyres do not sit inside the side panels")
    assert(math.abs(part.CFrame.LookVector:Dot(seat.CFrame.RightVector))<.001,"Wheel rod points along the axle instead of across the tyre disc")
end
for _,n in pairs(groups)do assert(n==6,"Wheel rods are not distributed across four tyres")end
assert(#targets("fender")==4 and #targets("side")==8,"Lower side walls cover the wheel arches")
for _,entry in ipairs(car.toys)do if entry.toy.Name=="TetracubeI"then
    local marker=entry.toy:FindFirstChild("AirflowFunPosition",true).Attachment1.Parent
    local panel=entry.toy:FindFirstChild("TetracubeBar")
    assert(panel.CFrame.LookVector:Dot(marker.CFrame.UpVector)>.999,"A smooth block side points outward instead of the sculpted front face")
end end
for _,part in ipairs(targets("side"))do
    local p=seat.CFrame:PointToObjectSpace(part.Position)
    assert(part.CFrame.UpVector:Dot(seat.CFrame.RightVector)*(p.X<0 and -1 or 1)>.999,"Door block fronts do not face outward")
end
local roof=targets("roof")[1]
assert(seat.CFrame:PointToObjectSpace(roof.Position).Y>5,"Driver cabin roof is not above the tractor seat")
assert(not world:FindFirstChild("FunalityCar floor")and not world:FindFirstChild("FunalityCar nose floor"),"The unwanted lower step plates remain")
local wheelY=wheels[1].Position.Y
controls["Car wheel drop"]:SetValue(0);fireFrame(.05)
local baseBodyY=targets("side")[1].Position.Y
controls["Car wheel drop"]:SetValue(1);fireFrame(.05)
assert(math.abs(targets("side")[1].Position.Y-baseBodyY-2)<.001 and math.abs(wheels[1].Position.Y-wheelY)<.001,"Lower tyres were buried in the floor instead of changing body clearance")
controls["Car wheel drop"]:SetValue(.55);fireFrame(.05)
local offsets={}
for _,role in ipairs({"hood","roof","side","A pillar"})do for _,part in ipairs(targets(role))do offsets[part]=seat.CFrame:ToObjectSpace(part.CFrame)end end
tractor:PivotTo(tractor:GetPivot()*CFrame.new(12,2,-7)*CFrame.Angles(0,.8,.08))
fireFrame(.05)
for part,offset in pairs(offsets)do local goal=seat.CFrame*offset;assert((part.Position-goal.Position).Magnitude<.001 and part.CFrame.LookVector:Dot(goal.LookVector)>.999,"Body detached or lagged behind native tractor movement")end
for _,entry in ipairs(car.toys)do if entry.toy.Name=="TetracubeI"then
    for _,part in ipairs(entry.toy:GetDescendants())do if part:IsA("BasePart")then
        local ap=part:FindFirstChildWhichIsA("AlignPosition")
        local gravity=part:FindFirstChild("FunalityCarHoldVectorForce")
        assert(ap and ap.Enabled and gravity and gravity.Enabled,"A separate Tetracube assembly has no persistent hold")
        local from=ap.Attachment0.Parent.CFrame*ap.Attachment0.CFrame
        local to=ap.Attachment1.Parent.CFrame*ap.Attachment1.CFrame
        assert((from.Position-to.Position).Magnitude<.001,"An unwelded Tetracube cube fell away from its bar")
    end end
end end
-- Wheels rotate from measured travel: stationary throttle cannot fake rolling, reverse unwinds it.
local tyre=wheels[1]
local initial=seat.CFrame:ToObjectSpace(tyre.CFrame).LookVector
local tyreStart=tractor:GetPivot()
seat.ThrottleFloat=1
for i=1,5 do fireFrame(.05)end
assert(seat.CFrame:VectorToObjectSpace(tyre.CFrame.LookVector):Dot(initial)>.999,"Stationary wheel spun from throttle alone")
tractor:PivotTo(tractor:GetPivot()*CFrame.new(0,0,-1));fireFrame(.05)
local rolled=seat.CFrame:VectorToObjectSpace(tyre.CFrame.LookVector)
assert(rolled:Dot(initial)<.995,"Custom tyres do not roll when the car moves forward")
tractor:PivotTo(tyreStart);fireFrame(.05)
assert(seat.CFrame:VectorToObjectSpace(tyre.CFrame.LookVector):Dot(initial)>.999,"Reverse travel did not roll the wheel back")
local frontWheel,rearWheel
for _,part in ipairs(wheels)do if seat.CFrame:PointToObjectSpace(part.Position).Z<0 then frontWheel=part else rearWheel=part end end
local frontAxis=seat.CFrame:VectorToObjectSpace(frontWheel.CFrame.UpVector)
local rearAxis=seat.CFrame:VectorToObjectSpace(rearWheel.CFrame.UpVector)
seat.SteerFloat=1
for i=1,12 do fireFrame(.05)end
assert(seat.CFrame:VectorToObjectSpace(frontWheel.CFrame.UpVector):Dot(frontAxis)<.98,"Front tyre pair does not steer")
assert(seat.CFrame:VectorToObjectSpace(rearWheel.CFrame.UpVector):Dot(rearAxis)>.999,"Steering incorrectly turned the rear tyre pair")
seat.SteerFloat=0;seat.ThrottleFloat=0
for i=1,15 do fireFrame(.05)end
-- Exercise actual drive outputs and a separate rigid-body integration fixture.
for part,offset in pairs(integrationOffsets)do part.CFrame=groundStart*offset end
seat.AssemblyLinearVelocity=Vector3.zero;seat.AssemblyAngularVelocity=Vector3.zero
seat.ThrottleFloat=0;seat.SteerFloat=0
local simulatedPosition=groundStart.Position
local simulatedYaw=math.atan2(-groundStart.LookVector.X,-groundStart.LookVector.Z)
local function drivingStep()
    fireFrame(.05)
    local v,w=seat.AssemblyLinearVelocity,seat.AssemblyAngularVelocity
    simulatedPosition+=Vector3.new(v.X*.05,0,v.Z*.05);simulatedYaw+=w.Y*.05
    local pose=CFrame.new(simulatedPosition)*CFrame.Angles(0,simulatedYaw,0)
    for part,offset in pairs(integrationOffsets)do part.CFrame=pose*offset end
    pump(1)
end
local startDrive=seat.Position
local forward=seat.CFrame.LookVector
pressedKeys[Enum.KeyCode.W]=true
seat.AssemblyLinearVelocity=Vector3.new(0,3.25,0)
fireFrame(.05)
assert(seat.AssemblyLinearVelocity.Y==3.25,"Ground controller changed gravity/jump velocity")
seat.AssemblyLinearVelocity=Vector3.zero
for i=1,20 do drivingStep()end
assert((seat.Position-startDrive):Dot(forward)>10,"W did not move the physical tractor chassis")
assert(seat.AssemblyLinearVelocity:Dot(forward)>29,"W did not accelerate to the selected speed")
pressedKeys[Enum.KeyCode.A]=true
local beforeTurn=seat.CFrame.LookVector
for i=1,8 do drivingStep()end
assert(seat.AssemblyAngularVelocity.Y>.5 and seat.CFrame.LookVector:Dot(beforeTurn)<.98,"A did not physically steer the tractor left")
pressedKeys[Enum.KeyCode.A]=nil;pressedKeys[Enum.KeyCode.W]=nil
for i=1,14 do drivingStep()end
assert(Vector3.new(seat.AssemblyLinearVelocity.X,0,seat.AssemblyLinearVelocity.Z).Magnitude<.1,"Releasing controls did not brake the car: "..tostring(seat.AssemblyLinearVelocity.Magnitude).." gas="..tostring(seat.ThrottleFloat).." y="..tostring(seat.Position.Y))
pressedKeys[Enum.KeyCode.S]=true
for i=1,20 do drivingStep()end
assert(seat.AssemblyLinearVelocity:Dot(seat.CFrame.LookVector)< -15,"S did not drive the tractor in reverse")
pressedKeys[Enum.KeyCode.S]=nil
for i=1,14 do drivingStep()end
Window:SetVisible(true);pressedKeys[Enum.KeyCode.W]=true
for i=1,6 do drivingStep()end
assert(Vector3.new(seat.AssemblyLinearVelocity.X,0,seat.AssemblyLinearVelocity.Z).Magnitude<.1,"Open menu still drives the car")
Window:SetVisible(false)
local oldRaycast=world.Raycast
world.Raycast=function()return nil end
seat.AssemblyLinearVelocity=Vector3.new(5,-9,-8)
fireFrame(.05)
assert((seat.AssemblyLinearVelocity-Vector3.new(5,-9,-8)).Magnitude<.001,"Car ground drive accelerates in the air or removes falling velocity")
world.Raycast=oldRaycast
seat.AssemblyLinearVelocity=Vector3.zero
local oldOwns=RuntimeEnvironment.isnetworkowner
RuntimeEnvironment.isnetworkowner=function(part)return part~=seat end
local ownerRequests=seat.OwnerRequests or 0
for i=1,12 do fireFrame(.05);pump(1)end
assert(seat.AssemblyLinearVelocity.Magnitude==0 and(seat.OwnerRequests or 0)>ownerRequests,"Lost tractor control was ignored instead of requested again")
RuntimeEnvironment.isnetworkowner=oldOwns
fireFrame(.05)
assert(seat.AssemblyLinearVelocity.Magnitude>0,"Car did not resume after tractor ownership recovered")
pressedKeys[Enum.KeyCode.W]=nil
controls["Car driving enabled"]:SetValue(false)
seat.AssemblyLinearVelocity=Vector3.new(4,5,6)
fireFrame(.05)
assert((seat.AssemblyLinearVelocity-Vector3.new(4,5,6)).Magnitude<.001,"Disabling custom driving did not return native physics")
controls["Car driving enabled"]:SetValue(true)
seat.AssemblyLinearVelocity=Vector3.zero;seat.AssemblyAngularVelocity=Vector3.zero
controls["Car tractor speed"]:SetValue(45);assert(seat.MaxSpeed==45,"Native tractor speed setting did not update")
local stableSpawns=spawnCalls
controls["Exit Car Suit"]:Click();hum.SeatPart=nil;seat.Occupant=nil
fireFrame(.05)
assert(car.enabled and #car.toys==95,"Exiting tractor destroyed the car body")
pressedKeys[Enum.KeyCode.W]=true;seat.AssemblyLinearVelocity=Vector3.zero;fireFrame(.05)
assert(seat.AssemblyLinearVelocity.Magnitude==0,"Unseated player can still accelerate the car")
pressedKeys[Enum.KeyCode.W]=nil
controls["Board Car Suit"]:Click();pump(50)
assert(hum.SeatPart==seat,"Car Suit could not be reboarded")
for i=1,40 do fireFrame(.05);pump(1)end
assert(spawnCalls==stableSpawns,"Car Suit movement unnecessarily respawned body toys")
controls["Stop Car Suit"]:Click();pump(50)
hum.SeatPart=nil;seat.Occupant=nil;hum.Sit=false;hum.Jump=false
assert(not car.enabled and #car.resources==0 and #car.connections==0 and toyCount()==0,"Stopping Car Suit leaked toys or constraints")
spawnFault="throw";controls["Enable Car Suit"]:SetValue(true);pump(100)
assert(not car.enabled and not car.working and toyCount()==0,"Rejected Car Suit spawn leaked the build")
spawnFault=nil;controls["Retry Car Suit"]:Click();pump(1000)
assert(car.enabled and car.ready and #car.toys==95,"Car Suit could not retry after a rejected spawn")
controls["Stop Car Suit"]:Click();pump(50)
hum.SeatPart=nil;hum.Sit=false;hum.Jump=false
controls["Car tractor speed"]:SetValue(30)
root.CFrame=before
print("PASS: Reference Car Suit long/narrow silhouette, closed convex front bulb, short deck/roof, open arches, four inset 6-rod rolling/steering wheels and outward sculpted faces, measured sizing, 480-point budget, ground-drive acceleration/reverse/steering/braking, gravity/air/menu/seat/ownership gates, removed underside steps, native tractor collisions, auto boarding/reboarding, independent cube holds, exit persistence, Stop and failed-build retry.")
end
