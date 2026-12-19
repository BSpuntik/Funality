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
assert(car.enabled and car.ready and #car.toys==105,"Car Suit did not build 104 TetracubeI rods and a tractor")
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
assert(count==104 and count*5+10==530,"Wrong reference Car Suit material budget")
assert(seat and hum.SeatPart==seat and seat.Occupant==hum,"Auto board did not seat the player inside the native tractor")
local wheel=tractor:FindFirstChild("NativeWheel1")
assert(wheel and math.abs(wheel.Position.Y-wheel.Size.Y*.5-.15)<.001,"Car Suit did not place the tractor wheels on supporting ground")
assert(seat.MaxSpeed==30 and not seat.Anchored,"Native tractor drive was replaced or frozen")
for _,part in ipairs(tractor:GetDescendants())do if part:IsA("BasePart")then assert(part.CanCollide and not part.Anchored,"Car Suit disabled the tractor's native ground contact")end end
assert(not tractor:FindFirstChildWhichIsA("AlignPosition",true)and not tractor:FindFirstChildWhichIsA("AlignOrientation",true),"Car Suit installed hover/flight constraints on the tractor")
local function targets(role)
    local list={};for _,part in ipairs(world:GetChildren())do if part.Name=="FunalityCar "..role then table.insert(list,part)end end
    return list
end
assert(#targets("floor")==4 and #targets("roof")==8 and #targets("A pillar")==2 and #targets("C pillar")==2,"Car Suit is missing floor, short roof or window pillars")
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
assert(#targets("rounded nose")==8 and #targets("nose crown")==4 and #targets("nose shoulder")==8 and #targets("nose skirt")==4 and #targets("nose floor")==6,"The front bulb is not a closed rounded shell")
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
local floor=targets("floor")[1]
assert(seat.CFrame:PointToObjectSpace(floor.Position).Y< -3,"Driver seat is not inside the floor/roof envelope")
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
controls["Car tractor speed"]:SetValue(45);assert(seat.MaxSpeed==45,"Native tractor speed setting did not update")
local stableSpawns=spawnCalls
controls["Exit Car Suit"]:Click();hum.SeatPart=nil;seat.Occupant=nil
fireFrame(.05)
assert(car.enabled and #car.toys==105,"Exiting tractor destroyed the car body")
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
assert(car.enabled and car.ready and #car.toys==105,"Car Suit could not retry after a rejected spawn")
controls["Stop Car Suit"]:Click();pump(50)
hum.SeatPart=nil;hum.Sit=false;hum.Jump=false
controls["Car tractor speed"]:SetValue(30)
root.CFrame=before
print("PASS: Reference Car Suit long/narrow silhouette, closed convex front bulb, short deck/roof, open arches, four inset 6-rod rolling/steering wheels and outward sculpted faces, measured sizing, 530-point budget, native tractor collisions/drive, auto boarding/reboarding, independent cube holds, exit persistence, Stop and failed-build retry.")
end
