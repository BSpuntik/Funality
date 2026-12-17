const fs=require('fs');
const source=fs.readFileSync('outputs/funality.luau','utf8');
const payload=source.includes('local FUNALITY_MAIN=[======[')?source.slice(source.indexOf('local FUNALITY_MAIN=[======[')+26,source.lastIndexOf('\n]======]')):source;
let body=payload.slice(payload.indexOf('-- funality:'));
body=body.replace(/local compiled,compileError=loadstring\(BUNDLED_AIRFLOW,"funality.Airflow"\)[\s\S]*?local Unloaded=/, 'local Airflow=FakeAirflow\nlocal Unloaded=');
const tests=`
assert(tabs.Menu and not tabs.Classic and tabs.Wings and tabs["Spider Legs"] and tabs["Mech Suit"] and tabs["Control All"],"Missing feature tab")
assert(windowName=="funality" and not controls["Enable Spider"],"Old Spider or old branding remains")
assert(windowKey=="M"and controls["Menu key"].Value=="M","Menu key is not M")
assert(not controls["Ladder toy name"],"Ladder toy name is still editable")
assert(tabs["Coconut Forms"],"Coconut Forms tab is missing")
render()
assert(not services.UserInputService.MouseIconEnabled and services.UserInputService.MouseBehavior==Enum.MouseBehavior.Default,"Custom cursor did not unlock the mouse")
Window:SetVisible(false);render()
assert(services.UserInputService.MouseIconEnabled and services.UserInputService.MouseBehavior==Enum.MouseBehavior.LockCenter,"Closing the menu did not restore the mouse")
assert(next(renderBindings)==nil and windowUnlock==false,"Closed menu still controls the mouse")
services.UserInputService.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition
render();pump(2)
assert(services.UserInputService.MouseBehavior==Enum.MouseBehavior.LockCurrentPosition,"Closed menu overwrote a game mouse setting")
Window:SetVisible(true);render()
local function toyCount()
    local count=#inventory:GetChildren()
    for _,folder in ipairs(plotItems:GetChildren())do count+=#folder:GetChildren()end
    return count
end
local function controller(name)
    for _,ctx in ipairs(FunControllers)do if ctx.title==name then return ctx end end
    error("Missing controller: "..name)
end
local function enable(name)
    controls["Enable "..name]:SetValue(true)
    pump(350)
    local ctx=controller(name)
    assert(ctx.enabled and not ctx.working,name.." did not build: "..tostring(ctx.status.text))
    return ctx
end
local function disable(name)
    controls["Enable "..name]:SetValue(false)
    pump(20)
    local ctx=controller(name)
    assert(not ctx.enabled and #ctx.resources==0 and #ctx.connections==0 and #ctx.toys==0,"Incomplete cleanup: "..name)
    assert(toyCount()==0,"Toy leak: "..name)
end
-- A stop before the queued builder starts must create no parts or toys.
controls["Enable Wings"]:SetValue(true)
controls["Enable Wings"]:SetValue(false)
pump(20)
assert(#inventory:GetChildren()==0 and #controller("Wings").resources==0,"Early cancellation leaked resources")
controls["Enable Wings"]:SetValue(true)
pump(1)
controls["Enable Wings"]:SetValue(false)
pump(30)
assert(#inventory:GetChildren()==0,"A late server spawn leaked after cancellation")
local wings=enable("Wings")
assert(#wings.toys==12,"Wings must create twelve toys by default")
services.RunService.Heartbeat:Fire(.05)
assert(wings.enabled,"Wings animation failed")
local wingRoot=world:FindFirstChild("FunalityWingRootLeft")
assert(wingRoot and wingRoot.Anchored and not wingRoot:FindFirstChildOfClass("BodyVelocity"),"Wing targets still depend on simulated body movers")
local originalRoot=root.CFrame
local initialLook=wingRoot.CFrame.LookVector
local samplePart=toyRoot(wings.toys[1].toy)
local normalRequests=samplePart.OwnerRequests
root.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,math.pi/2,0)
fireFrame(1/60)
assert(initialLook:Dot(wingRoot.CFrame.LookVector)>.9,"Wing rotation jumped instead of smoothing")
assert(root.CFrame.LookVector:Dot(wingRoot.CFrame.LookVector)<.99,"Wing turn smoothing was bypassed")
for _=1,40 do fireFrame(1/60)end
assert(root.CFrame.LookVector:Dot(wingRoot.CFrame.LookVector)>.999,"Smoothed wings did not converge to the character heading")
for _,angle in ipairs({math.pi,-math.pi+.01,math.pi/2,-math.pi/2,0})do
    root.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,angle,0)
    fireFrame(1/60)
    for _,entry in ipairs(wings.toys)do
        local part=toyRoot(entry.toy)
        local align=part:FindFirstChild("AirflowFunPosition")
        local goal=align.Attachment1.Parent.CFrame*align.Attachment1.CFrame*align.Attachment0.CFrame:Inverse()
        assert((part.Position-goal.Position).Magnitude<.001,"Wing pieces used different simulation frames")
        assert(part.Position.X==part.Position.X and part.AssemblyLinearVelocity.Magnitude<=200.001,"Wing spin produced invalid or unbounded motion")
    end
end
assert(samplePart.OwnerRequests==normalRequests,"Normal turns incorrectly triggered grab-recovery requests")
root.CFrame=originalRoot
for _=1,40 do fireFrame(1/60)end
local wingPart=toyRoot(wings.toys[1].toy)
wingPart.ReceiveAge=.3
wingPart.CFrame=CFrame.new(100,50,100)
wingPart.Touched:Fire(targetRoot)
for _=1,4 do services.RunService.Heartbeat:Fire(.05)end
local wingAlign=wingPart:FindFirstChild("AirflowFunPosition")
local wingGoal=wingAlign.Attachment1.Parent.CFrame*wingAlign.Attachment1.CFrame*wingAlign.Attachment0.CFrame:Inverse()
assert(isOwner(wingPart)and(wingPart.Position-wingGoal.Position).Magnitude<2,"Wing grab recovery failed")
local removedWing=wings.toys[1].toy
removedWing:Destroy()
for _=1,4 do services.RunService.Heartbeat:Fire(.05)end
pump(100)
assert(wings.enabled and #wings.toys==12 and toyCount()==12,"A destroyed wing toy was not rebuilt")
local deniedToy=wings.toys[1].toy
local deniedPart=toyRoot(deniedToy)
deniedPart.ReceiveAge=.3;deniedPart.OwnerDenied=true;deniedPart.CFrame=CFrame.new(500,50,500)
for _=1,25 do services.RunService.Heartbeat:Fire(.1);pump(3)end
pump(100)
assert(wings.enabled and #wings.toys==12 and not deniedToy.Parent,"A stolen wing toy was not replaced")
disable("Wings")
local reusable=Instance.new("Model");reusable.Name="PalletLightBrown"
local reusablePart=addPart(reusable,"SoundPart");reusablePart.CFrame=CFrame.new(5,20,5)
reusable.Parent=inventory
local reused=enable("Wings")
assert(reused.toys[1].toy==reusable and not reused.toys[1].created,"Existing toy was not reused")
assert(not reusablePart.CanCollide,"Reused toy collisions were not disabled")
controls["Enable Wings"]:SetValue(false);pump(20)
assert(#inventory:GetChildren()==1 and reusable.Parent==inventory and reusablePart.CanCollide,"Reused toy was deleted or not restored")
assert((reusablePart.Position-Vector3.new(5,20,5)).Magnitude<.0001,"Reused toy position was not restored")
reusable:Destroy()
local spider=enable("Spider Legs")
assert(#spider.toys==12,"Spider must create twelve ladders by default")
for _=1,5 do services.RunService.Heartbeat:Fire(.05)end
assert(spider.enabled,"Spider gait failed: "..tostring(spider.status.text))
local legPart=toyRoot(spider.toys[1].toy)
legPart.ReceiveAge=.3;legPart.CFrame=CFrame.new(100,50,100);legPart.Touched:Fire(targetRoot)
for _=1,4 do services.RunService.Heartbeat:Fire(.05)end
local legAlign=legPart:FindFirstChild("AirflowFunPosition")
local legGoal=legAlign.Attachment1.Parent.CFrame*legAlign.Attachment1.CFrame*legAlign.Attachment0.CFrame:Inverse()
assert(isOwner(legPart)and(legPart.Position-legGoal.Position).Magnitude<2,"Leg grab recovery failed")
disable("Spider Legs")
controls.Toy:SetValue("FireworkSparkler")
capacity.Value=100;usedPoints.Value=10
local firework=enable("Wings")
assert(not inPlot.Value and #owners:GetChildren()==0,"Firework claimed or entered a house")
assert(#firework.toys==4 and usedPoints.Value==90,"90 free points must fit four Firework toys")
for _,entry in ipairs(firework.toys)do
    assert(entry.toy.Parent==inventory,"Firework was not spawned in the outside inventory")
    assert(entry.toy.Stick:FindFirstChild("AirflowFunPosition"),"Firework did not attach to Stick")
    assert(not entry.toy.SoundPart:FindFirstChild("AirflowFunPosition"),"Firework attached to the wrong part")
end
disable("Wings")
capacity.Value=1000;usedPoints.Value=0
for _,owner in ipairs(owners:GetChildren())do owner:Destroy()end
root.CFrame=CFrame.new(0,20,0);pump(1)
local claimRequestsBeforeMech=plusPart.OwnerRequests or 0
for _,name in ipairs({"Small (13 pallets)","R6","Big (92 pallets)"})do
    controls.Model:SetValue(name)
    local mech=enable("Mech Suit")
    if name=="Small (13 pallets)"then assert(#mech.toys==13,"Small mech count mismatch")end
    if name=="Big (92 pallets)"then assert(#mech.toys==92,"Big mech count mismatch")end
    print("MODEL",name,#mech.toys)
    if name~="Small (13 pallets)"then
        assert(mech.plot==plot and insidePlot(plot,root),"Large mech was not built inside an owned house")
        for _,entry in ipairs(mech.toys)do assert(entry.toy.Parent==plotItems:FindFirstChild(plot.Name),"Large mech spawned outside the house")end
    end
    if name=="R6"then assert((plusPart.OwnerRequests or 0)>claimRequestsBeforeMech,"R6 did not automatically claim a free house")end
    services.RunService.Heartbeat:Fire(.05)
    assert(mech.enabled,"Mech animation failed")
    disable("Mech Suit")
end
controls.Model:SetValue("Small (13 pallets)")
local animatedMech=enable("Mech Suit")
local animation=enable("Animation")
local firstTrack=loadedTracks[#loadedTracks]
assert(firstTrack.IsPlaying and firstTrack.Looped and firstTrack.Animation.AnimationId=="rbxassetid://7047322890","Source animation was not played")
controls["Animation speed"]:SetValue(2.5)
assert(firstTrack.Speed==2.5,"Animation speed was not applied")
controls["Animation to play"]:SetValue("Levitate");pump(20)
assert(not firstTrack.IsPlaying and loadedTracks[#loadedTracks].Animation.AnimationId=="rbxassetid://313762630","Animation switching failed")
local mechArm=toyRoot(animatedMech.toys[8].toy)
services.RunService.Heartbeat:Fire(.05)
local before=mechArm.CFrame.RightVector
leftArm.CFrame=leftArm.CFrame*CFrame.Angles(0,0,.4)
services.RunService.Heartbeat:Fire(.05)
assert(before:Dot(mechArm.CFrame.RightVector)<.999,"Mech did not follow the animated limb pose")
controls["Enable Animation"]:SetValue(false);pump(10)
assert(not loadedTracks[#loadedTracks].IsPlaying and #animation.resources==0,"Animation stop leaked a track")
disable("Mech Suit")
local barrier=enable("House Barrier")
assert(mockBarrierDisabled and SharedState.BarrierDisabled,"House barrier sequence or verification failed")
disable("House Barrier")
controls["Cape layout"]:SetValue("2x3")
for _,shape in ipairs({"Boobs","Ass","Penis","Cape","Wings","67"})do
    controls["Coconut form"]:SetValue(shape)
    local coconut=enable("Coconut Forms")
    local expected=({Boobs=2,Ass=2,Penis=7,Cape=6,Wings=12,["67"]=13})[shape]
    assert(#coconut.toys==expected,"Coconut count mismatch for "..shape)
    for _,entry in ipairs(coconut.toys)do
        assert(not entry.toy.HoldPart.RigidConstraint.Attachment1,"Coconut was not detached")
        assert(entry.toy.SoundPart.LocalTransparencyModifier==.5,"Coconut transparency was not applied")
    end
    services.RunService.Heartbeat:Fire(.05)
    assert(coconut.enabled,"Coconut form animation failed")
    disable("Coconut Forms")
end
controls["Coconut form"]:SetValue({"Boobs","Ass","Penis"})
local combined=enable("Coconut Forms")
assert(#combined.toys==11,"Combined source presets did not build within the 13-coconut limit")
disable("Coconut Forms")
controls["Coconut form"]:SetValue("67")
for _,fault in ipairs({"missing-hold","missing-rigid","late-rigid","nested"})do
    coconutFault=fault
    local sparse=enable("Coconut Forms")
    assert(#sparse.toys==13,"Coconut build stopped early with "..fault)
    pump(30)
    for _=1,4 do fireFrame(.05)end
    assert(sparse.enabled and not sparse.working and PendingSpawn==nil,"Sparse coconut components blocked the controller: "..fault)
    for _,entry in ipairs(sparse.toys)do
        assert(entry.toy.SoundPart:FindFirstChild("AirflowFunPosition"),"A sparse coconut was not attached")
    end
    disable("Coconut Forms")
end
coconutFault=nil
-- Reproduce the reported change-setting / immediate-retry sequence.
controls.Toy:SetValue("FireworkSparkler")
capacity.Value=100;usedPoints.Value=10
controls["Feathers per wing"]:SetValue(1)
controls["Enable Wings"]:SetValue(true);pump(1)
controls["Feathers per wing"]:SetValue(6)
controls["Enable Wings"]:SetValue(true);pump(200)
assert(controller("Wings").enabled and #controller("Wings").toys==4,"Immediate retry after changing wing size was lost")
disable("Wings")
usedPoints.Value=70
controls["Enable Wings"]:SetValue(true);pump(20)
assert(not controller("Wings").enabled and not controller("Wings").working and PendingSpawn==nil,"Capacity failure left spawning locked")
usedPoints.Value=10
controls["Retry Wings"]:Click();pump(200)
assert(controller("Wings").enabled and #controller("Wings").toys==4,"Wings could not retry after capacity failure")
disable("Wings")
capacity.Value=1000;usedPoints.Value=0
controls.Toy:SetValue("PalletLightBrown")
spawnFault="spawn-then-hang"
local noReply=enable("Wings")
assert(#noReply.toys==12 and PendingSpawn==nil,"A spawned toy with a missing RPC response held the global lock")
disable("Wings")
spawnFault="hang"
controls["Enable Wings"]:SetValue(true);pump(190)
assert(not controller("Wings").enabled and not controller("Wings").working and PendingSpawn==nil,"A hung spawn request did not time out and unlock")
spawnFault=nil
controls["Coconut form"]:SetValue("Cape")
enable("Coconut Forms");disable("Coconut Forms")
spawnFault="late"
controls["Enable Wings"]:SetValue(true);pump(175)
assert(not controller("Wings").enabled and PendingSpawn==nil,"Late-spawn test did not time out")
spawnFault=nil
controls["Retry Wings"]:Click();pump(200)
assert(controller("Wings").enabled and #controller("Wings").toys==12 and toyCount()==12,"A late old result consumed or deleted a retry's toys")
disable("Wings")
for _,fault in ipairs({"denied","drop-hang"})do
    coconutFault=fault
    controls["Enable Coconut Forms"]:SetValue(true);pump(200)
    local failed=controller("Coconut Forms")
    assert(not failed.enabled and not failed.working and PendingSpawn==nil and toyCount()==0,"Coconut failure leaked a lock or toy: "..fault)
    enable("Wings");disable("Wings")
    coconutFault=nil
    controls["Retry Coconut Forms"]:Click();pump(200)
    assert(failed.enabled and #failed.toys==6,"Coconut Forms could not retry after "..fault)
    disable("Coconut Forms")
end
controls["Target walkspeed"]:SetValue(9)
local control=enable("Control All")
assert(#control.toys==1,"Control All must acquire a Blobman")
assert(targetHum.WalkSpeed==9,"Control All did not apply target speed")
controls.Action:SetValue("Dance")
services.RunService.Heartbeat:Fire(.05)
assert(control.enabled,"Control All setup failed")
local dance=targetRoot:FindFirstChild("AirflowDanceAlign")
assert(dance and dance.Enabled and not targetRoot.CanCollide,"Dance was not applied")
controls.Action:SetValue("Speed")
assert(not dance.Enabled and targetRoot.CanCollide,"Leaving Dance did not restore collisions")
disable("Control All")
assert(targetHum.WalkSpeed==23 and not targetRoot:FindFirstChild("AirflowDanceAlign"),"Target state was not restored")
assert(tabs["Firework Editor"]and tabs.Tail and tabs.UFO and not tabs.Ghoul and tabs.Saturn and tabs.Configs,"New feature tabs are missing")
controls["Add FireworkSparkler"]:Click();pump(150)
local editor=controller("Firework Editor")
assert(editor.enabled and #editor.toys==1,"Editor Add did not spawn a real FireworkSparkler")
controls["Position X"]:SetValue(4);controls["Rotation Y"]:SetValue(90)
controls["Add FireworkSparkler"]:Click();pump(150)
controls["Position X"]:SetValue(-4);controls["Position Y"]:SetValue(3)
fireFrame(.05)
local layout=Config.extras["firework-editor"].get()
assert(#layout.parts==2 and layout.parts[1].x==4 and layout.parts[1].ry==90 and layout.parts[2].x==-4,"Editor transforms were not stored per part")
controls.Edit:Click()
assert(PointerState.editing and Window.Toggle==false and not grabbingScript.Enabled,"Edit did not activate free-cursor world editing")
local editorGui=playerGui:FindFirstChild("FunalityMouseEditor")
assert(editorGui and editorGui.Move.Visible and not editorGui.Rotate.Visible,"Movement handles are missing")
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton2},false)
services.UserInputService.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition
render()
assert(PointerState.camera and services.UserInputService.MouseBehavior==Enum.MouseBehavior.LockCurrentPosition,"Editor cursor overwrites the game camera during RMB")
services.UserInputService.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton2})
render()
assert(not PointerState.camera and services.UserInputService.MouseBehavior==Enum.MouseBehavior.Default,"RMB release did not restore editing")
local firstTarget=toyRoot(editor.toys[1].toy):FindFirstChild("AirflowFunPosition").Attachment1.Parent
mouseState.UnitRay={Origin=firstTarget.Position+Vector3.new(0,0,30),Direction=Vector3.new(0,0,-1)}
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1},false)
mouseState.UnitRay={Origin=mouseState.UnitRay.Origin+Vector3.new(5,0,0),Direction=Vector3.new(0,0,-1)}
services.UserInputService.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement})
services.UserInputService.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton1})
layout=Config.extras["firework-editor"].get()
assert(layout.selected==1 and math.abs(layout.parts[1].x-9)<.001,"Dragging the actual part with the cursor did not update its position")
editorGui.Move.MouseButton1Down:Fire(Enum.NormalId.Top)
editorGui.Move.MouseDrag:Fire(Enum.NormalId.Top,2)
editorGui.Move.MouseButton1Up:Fire(Enum.NormalId.Top)
assert(math.abs(Config.extras["firework-editor"].get().parts[1].y-4)<.001,"Movement arrows did not move the selected part")
controls["Selected firework"]:SetDefault("Part 2")
controls.Rotation:SetValue(true)
assert(editorGui.Rotate.Visible and not editorGui.Move.Visible,"Rotation toggle did not switch to rings")
editorGui.Rotate.MouseButton1Down:Fire(Enum.Axis.Y)
editorGui.Rotate.MouseDrag:Fire(Enum.Axis.Y,math.pi/4,0)
editorGui.Rotate.MouseButton1Up:Fire(Enum.Axis.Y)
assert(math.abs(Config.extras["firework-editor"].get().parts[2].ry-45)<.001,"Rotation rings did not rotate the selected part")
editorGui.Toolbar.Done.MouseButton1Click:Fire()
assert(not PointerState.editing and grabbingScript.Enabled and not editorGui.Move.Visible and not editorGui.Rotate.Visible,"Done did not release editor controls")
Window:SetVisible(false)
assert(next(renderBindings)==nil,"Mouse editor kept the cursor captured after finishing")
Window:SetVisible(true)
controls["Firework preset name"]:SetValue("two stars")
controls["Save firework preset"]:Click()
assert(mockFiles["funality/editor/cfg_two stars.json"],"Editor preset was not written to a file")
controls["Clear firework layout"]:Click();pump(30)
assert(#Config.extras["firework-editor"].get().parts==0 and toyCount()==0,"Editor clear leaked toys or layout data")
controls["Load firework preset"]:Click()
assert(#Config.extras["firework-editor"].get().parts==2,"Editor preset did not load")
enable("Firework Editor")
assert(#editor.toys==2,"Loaded editor preset did not rebuild")
controls["Remove selected firework"]:Click();pump(20)
assert(#editor.toys==1 and #Config.extras["firework-editor"].get().parts==1,"Selected editor part was not removed")
disable("Firework Editor")
controls["Load firework preset"]:Click()
controls["Flap speed"]:SetValue(2.3)
controls["Tail length"]:SetValue(35)
controls["Planet radius"]:SetValue(10)
controls["Config name"]:SetValue("roundtrip")
controls["Save config"]:Click()
assert(mockFiles["funality/configs/cfg_roundtrip.json"],"Configuration was not saved to a file")
controls["Flap speed"]:SetValue(1.1);controls["Tail length"]:SetValue(20)
controls["Clear firework layout"]:Click()
controls["Load config"]:Click();pump(30)
assert(controls["Flap speed"].Value==2.3 and controls["Tail length"].Value==35,"Config did not restore live controls")
assert(#Config.extras["firework-editor"].get().parts==2 and toyCount()==0,"Config did not restore the layout while leaving effects off")
controls["Export config JSON"]:Click()
assert(type(clipboardText)=="string"and #clipboardText>100,"Config JSON export was not copied")
controls["Flap speed"]:SetValue(1.2)
controls["Import config JSON"]:Click();pump(20)
assert(controls["Flap speed"].Value==2.3,"Config JSON did not import")
local bad=Config:snapshot();bad.settings["Wings/Animation/AddSlider/Flap speed"]=999
assert(not pcall(function()Config:apply(bad,false)end)and controls["Flap speed"].Value==2.3,"Invalid config changed live settings")
local writer=writefile;writefile=nil
local _,where=Config:saveDocument("configs","session_only",Config:snapshot())
assert(where=="session"and Config:readDocument("configs","session_only").schema==1,"Session fallback failed")
writefile=writer
local tail=enable("Tail")
assert(#tail.toys==8,"Tail count is wrong")
local tailTarget=toyRoot(tail.toys[8].toy):FindFirstChild("AirflowFunPosition").Attachment1.Parent
local startTail=tailTarget.Position
fireFrame(.1)
assert((tailTarget.Position-startTail).Magnitude>.01,"Tail did not animate while idle")
local beforeRoot=root.CFrame
local beforeShift=tailTarget.Position
root.CFrame=root.CFrame*CFrame.new(12,4,-8)
fireFrame(0)
assert((tailTarget.Position-beforeShift-(root.Position-beforeRoot.Position)).Magnitude<.001,"Tail position still lags behind the character")
local unshifted=tailTarget.Position
controls["Tail position X"]:SetValue(3);controls["Tail position Y"]:SetValue(5);controls["Tail position Z"]:SetValue(-2)
fireFrame(0)
assert((tailTarget.Position-unshifted-root.CFrame:VectorToWorldSpace(Vector3.new(3,5,-2))).Magnitude<.001,"Tail XYZ does not update live in character space")
controls["Tail position X"]:SetValue(0);controls["Tail position Y"]:SetValue(0);controls["Tail position Z"]:SetValue(0)
controls["Tail pitch (up / down)"]:SetValue(60);fireFrame(0)
assert(root.CFrame:PointToObjectSpace(tailTarget.Position).Y>10,"Positive tail pitch did not lift the tail")
controls["Tail pitch (up / down)"]:SetValue(0);fireFrame(0)
local activeConfig=Config:snapshot()
controls["Stop all features"]:Click();pump(20)
Config:apply(activeConfig,true);pump(200)
assert(tail.enabled and #tail.toys==8,"Restore enabled features did not restart Tail")
disable("Tail")
controls["Tail toy"]:SetDefault("NinjaKunai")
capacity.Value=25;usedPoints.Value=0
local kunaiTail=enable("Tail")
assert(#kunaiTail.toys==5 and usedPoints.Value==25,"Kunai tail did not fit capacity using five points per toy")
for _,entry in ipairs(kunaiTail.toys)do assert(entry.toy.Name=="NinjaKunai"and toyRoot(entry.toy).CanTouch==false,"Kunai tail uses wrong toy or touch behavior")end
disable("Tail")
capacity.Value=1000;usedPoints.Value=0
controls["Tail toy"]:SetDefault("FireworkSparkler")
SharedState.BarrierDisabled=nil;mockBarrierDisabled=false
spawnFault="throw"
controls["Enable UFO"]:SetValue(true);pump(150)
assert(not controller("UFO").enabled and not controller("UFO").working and toyCount()==0,"Failed barrier prerequisite left UFO or its spawn lock running")
spawnFault=nil
controls["Retry UFO"]:Click()
pressedKeys[Enum.KeyCode.W]=true
for i=1,350 do
    pump(1);fireFrame(.05)
    if controller("UFO").working then
        for _,entry in ipairs(controller("UFO").toys)do
            local hold=entry.toy:FindFirstChild("FunalityUFOHover",true)
            if hold then assert(not hold.Enabled,"UFO started flying before construction finished")end
        end
    end
end
pressedKeys[Enum.KeyCode.W]=nil
local ufo=controller("UFO")
assert(ufo.enabled and not ufo.working and SharedState.BarrierDisabled and mockBarrierDisabled,"UFO retry did not automatically prepare and verify House Barrier")
assert(#ufo.toys==28 and insidePlot(plot,root),"UFO did not build its hull and four sparklers")
local tractor,pilot,lamp,glass
local palletCount=0
for _,entry in ipairs(ufo.toys)do
    local toy=entry.toy
    if toy.Name=="TractorGreen"then tractor=toy;pilot=toy:FindFirstChildWhichIsA("VehicleSeat",true)end
    if toy.Name=="SpotlightGreen"then lamp=toy end
    if toy.Name=="GlassBoxGray"then glass=toy end
    if toy.Name=="PalletLightBrown"then palletCount+=1 end
    if toy.Name=="FireworkSparkler"then assert(not toy.SpawnedInPlot,"UFO sparkler was spawned inside the house")end
end
assert(palletCount==21 and glass and lamp and pilot and hum.SeatPart~=pilot,"UFO hull is missing or it auto-boarded with the default off")
fireFrame(.05)
local hover=pilot:FindFirstChild("FunalityUFOHover")
assert(hover and lamp.SoundPart:FindFirstChild("AirflowFunPosition"),"Flight or green lamp is unattached")
local lateWall=Instance.new("Part",glass)
assert(lateWall.CanCollide==false and lateWall.CanTouch==false,"Late glass parts can collide with the tractor")
assert(glass.SoundPart.CFrame.UpVector.Y<-.99,"Detected glass opening is not facing down")
local direction=lamp.SoundPart.CFrame:VectorToWorldSpace(Vector3.yAxis)
assert(direction.Y<-.99,"Green spotlight is not facing down")
Window:SetVisible(false)
local parked=hover.Position
pressedKeys[Enum.KeyCode.W]=true
pilot.AssemblyLinearVelocity=Vector3.new(30,40,50)
fireFrame(.1)
assert(not hover.Enabled and (hover.Position-parked).Magnitude<.001 and pilot.AssemblyLinearVelocity.Magnitude==0,"Parked UFO drifts or responds to movement without flight")
controls["Board UFO"]:Click();pump(20)
assert(hum.SeatPart==pilot,"Board UFO did not seat the pilot")
fireFrame(.1)
assert((hover.Position-parked).Magnitude<.001,"UFO flies automatically while flight is off")
controls["UFO flight enabled"]:SetValue(true)
fireFrame(.1)
assert((hover.Position-parked).Magnitude>1,"Seated UFO flight does not respond to W")
local sparklers={}
for _,entry in ipairs(ufo.toys)do if entry.toy.Name=="FireworkSparkler"then table.insert(sparklers,entry.toy)end end
for i=1,10 do pilot.CFrame=pilot.CFrame*CFrame.new(0,0,-3);fireFrame(.05)end
local oldTrail=toyRoot(sparklers[4]).Position
pilot.CFrame=pilot.CFrame*CFrame.new(0,0,-20);fireFrame(.05)
assert((toyRoot(sparklers[4]).Position-oldTrail).Magnitude<10,"Sparkler trail did not retain the ship's previous path")
pressedKeys[Enum.KeyCode.W]=nil
hum.SeatPart=nil;pilot.Occupant=nil;hum.Sit=false
fireFrame(.05)
local parkedFrame=hover.Position
pressedKeys[Enum.KeyCode.W]=true;fireFrame(.1);pressedKeys[Enum.KeyCode.W]=nil
assert(ufo.enabled and #ufo.toys==28 and (hover.Position-parkedFrame).Magnitude<.001,"Leaving the tractor destroyed the UFO or allowed unseated flight")
controls["Board UFO"]:Click();pump(20)
assert(hum.SeatPart==pilot,"UFO could not be boarded again")
disable("UFO")
hum.SeatPart=nil;pilot.Occupant=nil;hum.Sit=false
Window:SetVisible(true)
assert(tabs["Cat Mech"],"Cat Mech tab is missing")
hum.Jump=false;hum.FloorMaterial=Enum.Material.Grass
local cat=enable("Cat Mech")
assert(cat.ready and #cat.toys==40 and insidePlot(plot,root),"Cat Mech did not build its forty real toys in a house")
local catCounts={}
local bodyMarker,pawMarker,tailMarker,eyeMarker
for _,entry in ipairs(cat.toys)do
    local toy=entry.toy
    catCounts[toy.Name]=(catCounts[toy.Name]or 0)+1
    assert(toy.SpawnedInPlot,"A cat toy was not spawned in the house")
    local part=toyRoot(toy)
    assert(not part.CanCollide and not part.CanTouch,"Cat parts can collide with or stick to the avatar")
    local marker=part:FindFirstChild("AirflowFunPosition").Attachment1.Parent
    if marker.Name=="FunalityCatbody"then bodyMarker=marker end
    if marker.Name=="FunalityCatpaw"then pawMarker=marker end
    if marker.Name=="FunalityCattail"then tailMarker=marker end
    if marker.Name=="FunalityCateye"then
        eyeMarker=marker
        assert(toy:FindFirstChildWhichIsA("PointLight",true).Enabled,"Cat lantern eye is not lit")
        assert(toy:FindFirstChildWhichIsA("BodyForce",true).Force.Magnitude==0,"Paper Lantern float force fights the cat rig")
    end
end
assert(catCounts.PalletLightBrown==28 and catCounts.LadderLightBrown==4 and catCounts.NinjaKunai==6 and catCounts.JapaneseLantern==2,"Cat material counts are wrong")
fireFrame(.05)
local catStart=bodyMarker.Position
local catRootStart=root.CFrame
root.CFrame=root.CFrame*CFrame.new(5,8,2);fireFrame(0)
assert((bodyMarker.Position-catStart-(root.Position-catRootStart.Position)).Magnitude<.001,"Cat does not follow avatar jumps or position immediately")
local tailBefore=tailMarker.Position
fireFrame(.1)
assert((tailMarker.Position-tailBefore).Magnitude>.01,"Cat ladder tail does not wag while idle")
hum.MoveDirection=Vector3.new(1,0,0)
local pawBefore=pawMarker.Position
for i=1,5 do fireFrame(.05)end
assert((pawMarker.Position-pawBefore).Magnitude>.1,"Walking does not animate the cat paws")
hum.MoveDirection=Vector3.zero
Window:SetVisible(false)
local standingY=bodyMarker.Position.Y-root.Position.Y
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.C},false)
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y<standingY-1.5,"Holding C did not lower the cat into its lying pose")
services.UserInputService.InputEnded:Fire({KeyCode=Enum.KeyCode.C})
for i=1,12 do fireFrame(.05)end
assert(math.abs(bodyMarker.Position.Y-root.Position.Y-standingY)<.1,"Releasing crouch did not stand the cat up")
controls["Cat lie down"]:SetValue(true)
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y<standingY-1.5,"Cat lie toggle did not work")
hum.FloorMaterial=Enum.Material.Air;hum.Jump=true
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y>standingY-.1,"Jumping does not release the cat lying pose")
hum.Jump=false;hum.FloorMaterial=Enum.Material.Grass
controls["Cat lie down"]:SetValue(false)
controls["Cat crouch key"]:SetValue("LeftControl")
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.LeftControl},false)
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y<standingY-1.5,"Custom cat crouch key failed")
services.UserInputService.WindowFocusReleased:Fire()
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y>standingY-.1,"Lost window focus left the cat crouching")
controls["Cat crouch key"]:SetValue("C")
local savedHip=hum.HipHeight;hum.HipHeight=savedHip-1
for i=1,12 do fireFrame(.05)end
assert(bodyMarker.Position.Y-root.Position.Y<standingY-1.5,"Native crouch HipHeight was not detected")
hum.HipHeight=savedHip
local eyeToy
for _,entry in ipairs(cat.toys)do if entry.toy.Name=="JapaneseLantern"then eyeToy=entry.toy;break end end
root.CFrame=spawnLocation.CFrame*CFrame.new(0,5,0);pump(3)
local repairHome=root.CFrame
eyeToy:Destroy();fireFrame(.1);pump(200);fireFrame(.05)
assert(cat.enabled and not cat.repairing and #cat.toys==40,"Missing cat eye was not repaired")
assert((root.Position-repairHome.Position).Magnitude<.001,"Cat repair left the player teleported into the house")
controls["Cat position X"]:SetValue(3);controls["Cat tail speed"]:SetValue(1.7)
local catConfig=Config:snapshot()
controls["Cat position X"]:SetValue(0)
Config:apply(catConfig,true);pump(350)
assert(cat.enabled and #cat.toys==40 and controls["Cat position X"].Value==3 and controls["Cat tail speed"].Value==1.7,"Cat config did not restore settings and rebuild")
disable("Cat Mech")
controls["Cat position X"]:SetValue(0);controls["Cat tail speed"]:SetValue(.9)
spawnFault="throw";controls["Enable Cat Mech"]:SetValue(true);pump(100)
assert(not cat.enabled and not cat.working and toyCount()==0,"Failed Cat Mech build leaked toys or locked retry")
spawnFault=nil;controls["Retry Cat Mech"]:Click();pump(350)
assert(cat.enabled and not cat.working and #cat.toys==40,"Cat Mech did not recover after a spawn rejection")
disable("Cat Mech")
Window:SetVisible(true)
assert(tabs["Car Suit"],"Car Suit tab is missing")
hum.Jump=false
local car=enable("Car Suit")
assert(car.ready and #car.toys==23 and insidePlot(plot,root),"Car Suit did not build its twenty-three toys in the house")
local carTractor,carSeat,carWheel,carHood
local carCounts={}
for _,entry in ipairs(car.toys)do
    local toy=entry.toy;carCounts[toy.Name]=(carCounts[toy.Name]or 0)+1
    assert(toy.SpawnedInPlot,"A car part was not spawned in the house")
    if toy.Name=="TractorGreen"then
        carTractor=toy;carSeat=toy:FindFirstChildWhichIsA("VehicleSeat",true)
        for _,part in ipairs(toy:GetDescendants())do
            if part:IsA("BasePart")then assert(not part.Anchored and not part.CanCollide,"Tractor was left frozen or its native impulses can fight the road controller")end
        end
    else
        local part=toyRoot(toy)
        assert(not part.CanCollide and not part.CanTouch,"Car shell collides with the tractor")
        local marker=part:FindFirstChild("AirflowFunPosition").Attachment1.Parent
        if marker.Name=="FunalityCarwheel"and carSeat.CFrame:PointToObjectSpace(marker.Position).Z<0 then carWheel=marker end
        if marker.Name=="FunalityCarroof"then carHood=marker end
    end
end
assert(carCounts.PalletLightBrown==18 and carCounts.GlassBoxGray==nil and carCounts.LadderLightBrown==nil and carCounts.RollerGrayPurple==4,"Wrong car body, spoiler or round wheel counts")
assert(hum.SeatPart==carSeat and carSeat.MaxSpeed==65,"Car did not seat the driver in the tractor")
assert(not carSeat:FindFirstChildWhichIsA("AlignPosition")and not carSeat:FindFirstChildWhichIsA("BodyVelocity"),"Car introduces a flight actuator instead of native driving")
fireFrame(.05)
local parkedCar=carSeat.CFrame
assert(math.abs(parkedCar.Y-7)<.001,"Car does not use road height and round wheel radius for clearance")
for _,entry in ipairs(car.toys)do
    if entry.toy.Name=="RollerGrayPurple"then
        local main=toyRoot(entry.toy)
        local goal=main:FindFirstChild("AirflowFunPosition").Attachment1.Parent
        local small=entry.toy:FindFirstChild("AuxiliaryWheel")
        -- The part's local X is its round axle; the caster offset must face the center.
                local inward=main.CFrame:VectorToWorldSpace(Vector3.new(-3,-2,0))
        local center=carSeat.CFrame:PointToObjectSpace(main.Position)
        local casterLocal=carSeat.CFrame:VectorToObjectSpace(inward)
        assert(center.X*casterLocal.X<0,"Roller auxiliary wheels point out of the car")
        local y=goal.Position.Y-4
        assert(math.abs(y)<.001,"Visible car wheel is below the road")
    end
end
Window:SetVisible(false)
pressedKeys[Enum.KeyCode.W]=true
for i=1,10 do fireFrame(.05)end
assert((carSeat.Position-parkedCar.Position).Magnitude>1,"W does not drive the real tractor")
local straight=carSeat.CFrame.LookVector
pressedKeys[Enum.KeyCode.D]=true
for i=1,10 do fireFrame(.05)end
assert(straight:Dot(carSeat.CFrame.LookVector)<.999,"D does not steer the real tractor")
controls["Car drift mode"]:SetValue(true)
controls["Car drift grip"]:SetValue(.6)
for i=1,20 do fireFrame(.05)end
local driftStart=carSeat.Position
fireFrame(.1)
local lateralSlip=math.abs((carSeat.Position-driftStart):Dot(carSeat.CFrame.RightVector))
assert(lateralSlip>.4,"Drift mode does not produce actual sideways motion")
local brakeBinding
for name,binding in pairs(carActions)do if name:find("funality.car.brake.",1,true)then brakeBinding=binding;break end end
assert(brakeBinding and brakeBinding.priority>=3000,"Handbrake did not bind above Roblox jump")
assert(brakeBinding.callback("brake",Enum.UserInputState.Begin)==Enum.ContextActionResult.Sink,"Space handbrake does not block seat ejection")
for i=1,5 do fireFrame(.05)end
assert(hum.SeatPart==carSeat,"Handbrake ejected the driver")
brakeBinding.callback("brake",Enum.UserInputState.End)
pressedKeys[Enum.KeyCode.D]=nil
controls["Car drift mode"]:SetValue(false)
controls["Car speed"]:SetValue(130)
for i=1,60 do fireFrame(.05)end
local highStart=carSeat.Position;fireFrame(.1)
local highDistance=(carSeat.Position-highStart).Magnitude
controls["Car speed"]:SetValue(20)
for i=1,60 do fireFrame(.05)end
local lowStart=carSeat.Position;fireFrame(.1)
assert(highDistance>8 and highDistance>(carSeat.Position-lowStart).Magnitude*3,"Speed slider does not change actual road speed")
controls["Car speed"]:SetValue(65)
pressedKeys[Enum.KeyCode.D]=true
for i=1,6 do fireFrame(.05)end
local stillWheel=carWheel.CFrame
fireFrame(.1)
assert(stillWheel.LookVector:Dot(carWheel.CFrame.LookVector)<.999,"Car wheel spin did not update")
pressedKeys[Enum.KeyCode.W]=nil;pressedKeys[Enum.KeyCode.D]=nil
mockRoadVoid=true
local safeCar=carSeat.CFrame
pressedKeys[Enum.KeyCode.W]=true
for i=1,10 do fireFrame(.05)end
assert((carSeat.Position-safeCar.Position).Magnitude<.001,"Missing ground lets the car fall or drive into the void")
mockRoadVoid=false;mockRoadWall=true
for i=1,10 do fireFrame(.05)end
assert((carSeat.Position-safeCar.Position).Magnitude<.001,"Car drives through a forward obstruction")
mockRoadWall=false;pressedKeys[Enum.KeyCode.W]=nil
Window:SetVisible(true)
fireFrame(.05)
assert((carSeat.Position-safeCar.Position).Magnitude<.001,"Opening the menu did not park the car")
local counts={};local sections={}
for _,part in ipairs(world:GetChildren())do
    local kind=part.Name:match("^FunalityCar(.+)$")
    if kind and part:IsA("BasePart")then
        counts[kind]=(counts[kind]or 0)+1
        local f=carSeat.CFrame:ToObjectSpace(part.CFrame)
        if kind=="side"then
            assert(math.abs(math.abs(f.X)-5.675)<.001 and math.abs(f.Y-3.975)<.001 and math.abs(f.UpVector.Y)<.001,"Box sides are not one pallet wide/high")
        elseif kind=="roof"or kind=="floor"then
            assert(math.abs(f.X)<.001,"Box has multiple pallet rows across its width")
            assert(math.abs(f.Y-(kind=="roof"and 9.65 or -1.7))<.001,"Box roof height is inconsistent")
            sections[string.format("%.3f",f.Z)]=true
        elseif kind=="end"then
            assert(math.abs(math.abs(f.Z)-22.7)<.001,"Box length is not four pallet edges")
        end
    end
end
assert(counts.floor==4 and counts.roof==4 and counts.side==8 and counts["end"]==2 and counts.wheel==4,"Box shell is not closed along all four sections")
assert(not counts.glass and not counts.spoiler and not counts.hood,"Old sedan decorations remain in the base box")
local sectionCount=0;for _ in pairs(sections)do sectionCount+=1 end
assert(sectionCount==4,"Floor and roof do not span four pallet lengths")
controls["Car drift mode"]:SetValue(true)
controls["Car drift grip"]:SetValue(.9)
controls["Car speed"]:SetValue(50);assert(carSeat.MaxSpeed==50,"Car speed setting did not reach the native seat")
local beforeHeight=carHood.Position
controls["Car body height"]:SetValue(2);fireFrame(0)
assert((carHood.Position-beforeHeight-carSeat.CFrame.UpVector*2).Magnitude<.001,"Car body height did not update live")
controls["Car body height"]:SetValue(0)
controls["Exit Car"]:Click();hum.SeatPart=nil;carSeat.Occupant=nil;pump(20);fireFrame(.05)
assert(car.enabled and #car.toys==23,"Exiting the car destroyed the construction")
controls["Enter Car"]:Click();pump(20)
assert(hum.SeatPart==carSeat,"Enter Car did not return to the tractor")
local carBumper
for _,entry in ipairs(car.toys)do if entry.toy.Name=="PalletLightBrown"then carBumper=entry.toy;break end end
local carRepairHome=root.CFrame
carBumper:Destroy();fireFrame(.1);pump(200);fireFrame(.05)
assert(car.enabled and #car.toys==23 and not car.repairing and hum.SeatPart==carSeat,"Car repair failed or did not restore the driver")
assert((root.Position-carRepairHome.Position).Magnitude<.001,"Car repair did not restore the player's position")
local carConfiguration=Config:snapshot()
controls["Car speed"]:SetValue(20)
Config:apply(carConfiguration,true);pump(350)
assert(car.enabled and car.ready and #car.toys==23 and controls["Car speed"].Value==50 and controls["Car drift mode"].Value==true and controls["Car drift grip"].Value==.9,"Car config did not restore and rebuild")
disable("Car Suit")
hum.SeatPart=nil;hum.Jump=false
spawnFault="throw";controls["Enable Car Suit"]:SetValue(true);pump(100)
assert(not car.enabled and not car.working and toyCount()==0,"Failed car build left a spawn lock or toys")
spawnFault=nil;controls["Retry Car Suit"]:Click();pump(350)
assert(car.enabled and not car.working and #car.toys==23,"Car Retry did not recover from spawn rejection")
disable("Car Suit")
hum.SeatPart=nil;hum.Jump=false
controls["Car speed"]:SetValue(65)
controls["Enable Car Suit"]:SetValue(true);pump(12)
controls["Stop Car Suit"]:Click();pump(40)
assert(not car.enabled and not car.working and #car.resources==0 and toyCount()==0,"Stopping a partly assembled car left a frozen tractor or toys")
local saturn=enable("Saturn")
assert(#saturn.toys==42 and saturn.plot==plot and insidePlot(plot,root),"Saturn did not build 42 pallets in a house")
fireFrame(.05)
local totalY=0
for _,entry in ipairs(saturn.toys)do totalY+=toyRoot(entry.toy).Position.Y end
assert(math.abs(totalY/42-root.Position.Y-28)<.001,"Saturn was not positioned above the player")
local ringCount=0
for _,part in ipairs(world:GetChildren())do if part.Name=="FunalitySaturnRing"then ringCount+=1 end end
assert(ringCount==16,"Saturn ring segments are missing")
controls["Freeze Saturn here"]:Click()
local fixedSaturn=toyRoot(saturn.toys[1].toy).CFrame
root.CFrame=root.CFrame*CFrame.new(12,0,0)
fireFrame(.1)
assert((toyRoot(saturn.toys[1].toy).Position-fixedSaturn.Position).Magnitude<.001 and toyRoot(saturn.toys[1].toy).CFrame.LookVector:Dot(fixedSaturn.LookVector)>.999,"Frozen Saturn moved or rotated")
controls["Saturn player"]:SetDefault("Target")
controls["Give Saturn to player"]:Click()
targetRoot.CFrame=root.CFrame*CFrame.new(0,0,100)
fireFrame(.1)
local targetY=0
for _,entry in ipairs(saturn.toys)do targetY+=toyRoot(entry.toy).Position.Y end
assert(math.abs(targetY/42-targetRoot.Position.Y-28)<.001,"Saturn did not follow the selected player")
local firstPlanet=toyRoot(saturn.toys[1].toy).Position
controls["Saturn follow me"]:Click();fireFrame(.1)
assert((toyRoot(saturn.toys[1].toy).Position-firstPlanet).Magnitude>20,"Saturn did not return to self follow")
disable("Saturn")
for _,material in ipairs({"FireworkSparkler","Pallet + Firework"})do
    controls["Saturn ring material"]:SetValue(material)
    local sparkling=enable("Saturn")
    local pallets,sparklers=0,0
    for _,entry in ipairs(sparkling.toys)do
        if entry.toy.Name=="FireworkSparkler"then
            sparklers+=1
            assert(entry.toy.Stick:FindFirstChild("AirflowFunPosition"),"Saturn sparkler is not attached to Stick")
        else pallets+=1 end
    end
    assert(sparklers==16 and pallets==(material=="FireworkSparkler"and 26 or 42),"Saturn ring material counts are wrong")
    fireFrame(.05)
    assert(sparkling.enabled,"Sparkler ring animation failed")
    disable("Saturn")
end
capacity.Value=100;usedPoints.Value=5
local limitedRing=enable("Saturn")
local limitedCount=0
for _,entry in ipairs(limitedRing.toys)do if entry.toy.Name=="FireworkSparkler"then limitedCount+=1 end end
assert(limitedCount==2 and usedPoints.Value<=100,"Sparkler ring did not respect remaining capacity")
disable("Saturn")
capacity.Value=1000;usedPoints.Value=0
controls["Saturn ring material"]:SetValue("PalletLightBrown")
Window:SetVisible(true)
enable("Wings")
enable("Spider Legs")
enable("Animation")
enable("Coconut Forms")
enable("Firework Editor")
controls.Edit:Click()
enable("Tail")
enable("Saturn")
enable("UFO")
enable("Cat Mech")
enable("Car Suit")
controls["Unload Script"]:Click()
pump(30)
assert(Unloaded and FakeAirflow.Unloaded and not FakeAirflow.ScreenGui.Parent,"Unload did not remove the menu")
for _,ctx in ipairs(FunControllers)do
    assert(not ctx.enabled and #ctx.connections==0 and #ctx.resources==0 and #ctx.toys==0,"Unload leaked a feature")
end
assert(toyCount()==0 and #lifecycle==0 and next(carActions)==nil,"Unload left toys, handbrake actions or global handlers")
assert(RuntimeEnvironment.__FUNALITY_RUNTIME==nil,"Unload left the active-runtime registration")
assert(next(renderBindings)==nil and #FunCleanup==0 and services.UserInputService.MouseIconEnabled,"Unload did not restore the cursor")
assert(not PointerState.editing and grabbingScript.Enabled and not playerGui:FindFirstChild("FunalityMouseEditor"),"Unload leaked the mouse editor or left grabbing disabled")
controls["Enable Wings"]:SetValue(true);pump(10)
assert(not controller("Wings").enabled and toyCount()==0,"A feature restarted after unload")
print("PASS: closed 4x1x1 pallet Car Suit foundation, drift lateral inertia, Space handbrake, actual variable speed, road movement, steering, inward rollers, wheel clearance, void/obstacle stop, repair and config; Cat Mech construction, walking, crouch, jump, tail, lanterns, repair, config and retry; Tail and Kunai capacity; UFO hull, lamp, flight and parking; direct cursor drag and selection; movement arrows; Rotation rings; Done restores grabbing and pointer; Saturn pallet/sparkler/mixed rings and capacity; presets/configs; all existing feature and unload regression checks.")
`;
const mock=fs.readFileSync('work/mock-json.luau','utf8')+'\n'+fs.readFileSync('work/mock-roblox.luau','utf8');
const reboot=`
-- Start a fresh application instance with files present and no session cache.
RuntimeEnvironment.__FUNALITY_DATA=nil
FakeAirflow.ScreenGui=Instance.new("ScreenGui",world);FakeAirflow.Unloaded=false
local function restartApplication()
${body}
controls["Load config"]:Click();pump(30)
assert(controls["Flap speed"].Value==2.3 and controls["Tail length"].Value==35,"Restart did not load the selected JSON config from files")
assert(#Config.extras["firework-editor"].get().parts==2,"Restart did not restore the editor layout")
controls["Clear firework layout"]:Click()
controls["Load firework preset"]:Click()
assert(#Config.extras["firework-editor"].get().parts==2,"Restart did not select and load an existing editor preset")
controls["Unload Script"]:Click();pump(10)
end
restartApplication()
print("PASS: restart reads config and editor preset files without the previous session cache.")
`;
fs.writeFileSync('work/check-fun.luau',mock+'\n'+body+'\n'+tests.replaceAll('services.RunService.Heartbeat:Fire(', 'fireFrame(')+reboot);
const lib=fs.readFileSync('work/funality-Airflow.luau','utf8');
const prelude=lib.slice(0,lib.indexOf('--[['));
const unload=lib.slice(lib.lastIndexOf('function Airflow:Unload()'),lib.lastIndexOf('return Airflow;'));
const lifeTests=`
local Airflow={}
${unload}
local unrelated=RealInstance.new("ScreenGui",world)
local owned=Instance.new("ScreenGui",world)
local s=signal()
local fired=0
FunalityConnect(s,function()fired+=1 end)
s:Fire();assert(fired==1)
local resumed=false
task.spawn(function()task.wait();resumed=true end)
pump(1)
assert(next(FunalityLife.threads),"UI task was not tracked")
Airflow:Unload()
s:Fire();pump(5)
assert(fired==1 and not resumed,"UI handler or task survived unload")
assert(not owned.Parent and unrelated.Parent==world,"UI cleanup affected an unrelated instance")
assert(#FunalityLife.connections==0 and #FunalityLife.instances==0 and next(FunalityLife.threads)==nil,"UI lifetime registries were not cleared")
print("PASS: scoped Airflow UI handlers, task cancellation, instance cleanup, unrelated UI preservation.")
`;
fs.writeFileSync('work/check-lifetime.luau',mock+'\n'+prelude+'\n'+lifeTests);
