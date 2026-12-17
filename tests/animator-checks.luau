-- Timeline editing and physics adapters for the two animators.
for _,fixtureCharacter in ipairs({char,targetCharacter})do
    local fixtureRoot=fixtureCharacter:FindFirstChild("HumanoidRootPart")
    for name,offset in pairs({Head=Vector3.new(0,1.5,0),["Left Leg"]=Vector3.new(-.5,-2,0),["Right Leg"]=Vector3.new(.5,-2,0)})do
        if not fixtureCharacter:FindFirstChild(name)then local p=Instance.new("Part",fixtureCharacter);p.Name=name;p.CFrame=fixtureRoot.CFrame*CFrame.new(offset)end
    end
end

assert(tabs["Item Animate"]and tabs["Player Animate"],"Animator tabs are missing")
local rightArm=char:FindFirstChild("Right Arm")or Instance.new("Part",char);rightArm.Name="Right Arm"
rightArm.CFrame=root.CFrame*CFrame.new(1.5,0,0)
torso.CFrame=root.CFrame
leftArm.CFrame=root.CFrame*CFrame.new(-1.5,0,0)
local rightMotor=Instance.new("Motor6D",torso);rightMotor.Part0=torso;rightMotor.Part1=rightArm
rightMotor.C0=CFrame.new(1.5,0,0);rightMotor.C1=CFrame.new();rightMotor.Transform=CFrame.new()
assert(not controls["Spawn and parse item"]and not controls["Animated toy name"],"Spawn controls remain in selection-only editor")
local firstItemFixture=spawn:InvokeServer("NinjaKunai",root.CFrame*CFrame.new(2,0,0))
local callsBeforeSelection=spawnCalls
controls["Pick Item with mouse"]:Click();mouseState.Target=toyRoot(firstItemFixture)
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1},false);pump(200)
assert(spawnCalls==callsBeforeSelection,"Parsing an existing item spawned another toy")
local itemAnimator=controller("Item Animate")
assert(itemAnimator.enabled and #itemAnimator.toys==1,"Spawn and parse did not attach a real item")
assert(itemAnimator.toys[1].toy.Name=="NinjaKunai","Default animated item is not Kunai")
controls["Item Animate frame"]:SetValue(30)
controls["Item Animate RZ"]:SetValue(360)
local itemDocument=Config.extras["Item Animate timeline"].get()
assert(#itemDocument.tracks==1 and #itemDocument.tracks[1].keys==2 and itemDocument.tracks[1].keys[2].pose.rz==360,"Item full-turn keys were not preserved")
controls["Item Animate frame"]:SetValue(15);fireFrame(0)
local animPart=toyRoot(itemAnimator.toys[1].toy)
assert(animPart.CFrame.UpVector:Dot(rightArm.CFrame.UpVector)<-.99,"Item keyframe interpolation did not pass through a half turn")
controls["Edit Item Animation"]:Click()
assert(PointerState.editing and playerGui:FindFirstChild("FunalityItemAnimator"),"Item gizmo did not open")
assert(root.Anchored,"Item Edit did not freeze the character")
local frozenPosition=root.CFrame
root.CFrame=root.CFrame*CFrame.new(8,-5,2);fireFrame(.05)
assert((root.Position-frozenPosition.Position).Magnitude<.001,"Frozen editor character can drift or fall")
local animatedToy=itemAnimator.toys[1].toy
local streamedPart=Instance.new("Part");streamedPart.CFrame=toyRoot(animatedToy).CFrame*CFrame.new(0,1,0);streamedPart.Parent=animatedToy
assert(not streamedPart.CanCollide and not streamedPart.CanTouch and streamedPart.Massless,"Late item parts can collide with the avatar")
local ncc=streamedPart:FindFirstChildWhichIsA("NoCollisionConstraint")
assert(ncc and ncc.Part1:IsDescendantOf(char),"Late item parts have no explicit avatar collision exclusion")
local externalJoint=Instance.new("WeldConstraint",rightArm);externalJoint.Part0=rightArm;externalJoint.Part1=toyRoot(animatedToy);externalJoint.Enabled=true
fireFrame(.05)
assert(externalJoint.Enabled==false,"An item-to-avatar weld can fling the player")
streamedPart.CanCollide=true;toyRoot(animatedToy).AssemblyLinearVelocity=Vector3.new(100,50,100)
fireFrame(.05)
assert(not streamedPart.CanCollide and toyRoot(animatedToy).AssemblyLinearVelocity.Magnitude==0 and toyRoot(animatedToy).AssemblyAngularVelocity.Magnitude==0,"Item collision/velocity corrections are not maintained")
local itemGizmo=playerGui:FindFirstChild("FunalityItemAnimator")
local beforeToolbar=Config.extras["Item Animate timeline"].get()
itemGizmo.Toolbar.Next.MouseButton1Click:Fire()
itemGizmo.Toolbar.Previous.MouseButton1Click:Fire()
assert(PointerState.editing,"Toolbar frame stepping lost its cursor lease")
itemGizmo.Move.MouseButton1Down:Fire(Enum.NormalId.Top)
itemGizmo.Move.MouseDrag:Fire(Enum.NormalId.Top,2)
itemGizmo.Move.MouseButton1Up:Fire()
assert(#Config.extras["Item Animate timeline"].get().tracks[1].keys==3,"Moving the item gizmo did not create a key at the scrubbed frame")
itemGizmo.Toolbar.Done.MouseButton1Click:Fire()
assert(not root.Anchored,"Done left the editor character frozen")
controls["Item Animate preset name"]:SetValue("kunai_spin")
controls["Item Animate Save preset"]:Click()
assert(mockFiles["funality/animations/cfg_Item Animate_kunai_spin.json"],"Animated item preset was not written")
controls["Item Animate Remove track"]:Click();pump(30)
assert(not itemAnimator.enabled and #itemAnimator.toys==0 and firstItemFixture.Parent,"Removing a selected item deleted the user toy")
firstItemFixture:Destroy()
controls["Item Animate Load preset"]:Click()
local beforeMissingPlay=spawnCalls
controls["Item Animate Play"]:Click();pump(200);fireFrame(.1)
assert(not itemAnimator.enabled and #itemAnimator.toys==0 and spawnCalls==beforeMissingPlay,"Loading/playing a preset spawned an unselected item")
local rebound=spawn:InvokeServer("NinjaKunai",root.CFrame*CFrame.new(2,0,0))
local reboundCalls=spawnCalls
controls["Pick Item with mouse"]:Click();mouseState.Target=toyRoot(rebound)
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1},false);pump(200)
assert(itemAnimator.enabled and itemAnimator.toys[1].toy==rebound and #Config.extras["Item Animate timeline"].get().tracks==1,"Preset did not rebind the selected existing item")
assert(#Config.extras["Item Animate timeline"].get().tracks[1].keys==3,"Rebinding discarded the saved animation")
rebound:Destroy();fireFrame(.1);pump(100)
assert(not itemAnimator.enabled and spawnCalls==reboundCalls,"Removed item was automatically respawned")
controls["Item Animate Remove track"]:Click();pump(20)
local parsedToy=spawn:InvokeServer("NinjaKunai",root.CFrame*CFrame.new(2,0,0))
local parsedFrame=toyRoot(parsedToy).CFrame
controls["Pick Item with mouse"]:Click()
assert(PointerState.editing and not grabbingScript.Enabled,"Parsing does not release the cursor or block game grabbing")
mouseState.Target=toyRoot(parsedToy)
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1},false);pump(200)
assert(itemAnimator.enabled and itemAnimator.toys[1].toy==parsedToy,"Parsing did not use the clicked real item")
assert(not PointerState.editing and grabbingScript.Enabled,"Parsing did not release its input lease")
controls["Item Animate X"]:SetValue(5);fireFrame(.05)
controls["Stop Item Animate"]:Click();pump(20)
assert(parsedToy.Parent and(toyRoot(parsedToy).Position-parsedFrame.Position).Magnitude<.001,"Stopping Item Animate did not return the parsed toy")
controls["Item Animate Remove track"]:Click()
local grabModel=Instance.new("Model",world);grabModel.Name="GrabParts"
local heldPart=Instance.new("Part",grabModel);heldPart.Name="GrabPart"
local heldWeld=Instance.new("WeldConstraint",heldPart);heldWeld.Part1=toyRoot(parsedToy)
controls["Parsing Item"]:Click();pump(200)
assert(itemAnimator.enabled and itemAnimator.toys[1].toy==parsedToy and not grabModel.Parent and releasedGrabPart==toyRoot(parsedToy),"Held-item parsing did not release and attach the current game grab")
assert(not PointerState.editing,"Held-item parsing unexpectedly asks for a mouse click")
controls["Item Animate Remove track"]:Click();parsedToy:Destroy()
controls["Parsing Item"]:Click()
assert(not PointerState.editing and not itemAnimator.enabled,"Empty grab started a broken parse operation")
controls["Animate selected body part"]:Click()
local targetRagdoll=Instance.new("BoolValue",targetHum);targetRagdoll.Name="Ragdolled";targetRagdoll.Value=true
local targetRightArm=Instance.new("Part",targetCharacter);targetRightArm.Name="Right Arm"
targetRoot.CFrame=root.CFrame*CFrame.new(5,0,0)
targetTorso.CFrame=targetRoot.CFrame
targetRightArm.CFrame=targetRoot.CFrame*CFrame.new(1.5,0,0);targetRightArm.ReceiveAge=.3
local targetLeftArm=Instance.new("Part",targetCharacter);targetLeftArm.Name="Left Arm";targetLeftArm.CFrame=targetRoot.CFrame*CFrame.new(-1.5,0,0)
controls["Figure player"]:SetDefault("Target")
local playerAnimator=enable("Player Animate")
fireFrame(.05)
local figureBase=root.CFrame*CFrame.new(0,0,-8)
targetLeftArm.OwnerDenied=true;targetLeftArm.ReceiveAge=.3
local lostLimbPosition=targetLeftArm.CFrame
fireFrame(.1)
assert(playerAnimator.enabled and targetLeftArm.OwnerRequests and (targetLeftArm.Position-lostLimbPosition.Position).Magnitude<.001,"One unowned limb stopped the figure or was moved without permission")
for i=1,60 do fireFrame(.1)end
local boundedRequests=targetLeftArm.OwnerRequests
for i=1,20 do fireFrame(.1)end
assert(targetLeftArm.OwnerRequests==boundedRequests and playerAnimator.enabled,"Ownership retries are unbounded or stop the whole figure")
controls["Retry figure ownership"]:Click();fireFrame(.1)
assert(targetLeftArm.OwnerRequests>boundedRequests,"Manual ownership retry did not issue another request")
targetLeftArm.OwnerDenied=false
for i=1,5 do fireFrame(.1)end
assert(playerAnimator.enabled and targetLeftArm.ReceiveAge==0,"Figure did not recover a lost limb")
assert((targetTorso.Position-figureBase.Position).Magnitude<.001,"Physical figure torso does not follow the requested anchor")
rightMotor.Transform=CFrame.Angles(0,0,.4)
controls["Copy Anim"]:SetValue(true)
fireFrame(.05)
assert(targetRightArm.CFrame.UpVector:Dot(rightArm.CFrame.UpVector)<.99,"Copy Anim did not read the vanilla motor pose")
controls["Copy Anim"]:SetValue(false)
controls["Player Animate frame"]:SetValue(30);controls["Player Animate RZ"]:SetValue(90)
controls["Player Animate frame"]:SetValue(15);fireFrame(.05)
local expected=figureBase*CFrame.new(1.5,0,0)*CFrame.Angles(0,0,math.pi/4)
assert(targetRightArm.CFrame.UpVector:Dot(expected.UpVector)>.999,"Figure keyframe interpolation did not move the selected physical arm")
assert((targetLeftArm.Position-(figureBase*CFrame.new(-1.5,0,0)).Position).Magnitude<.001,"An untracked figure limb lost its vanilla pose")
controls["Edit Player Animation"]:Click()
assert(PointerState.editing and playerGui:FindFirstChild("FunalityPlayerAnimator"),"Player figure gizmo did not open")
playerGui:FindFirstChild("FunalityPlayerAnimator").Toolbar.Done.MouseButton1Click:Fire()
controls["Player Animate preset name"]:SetValue("arm_wave")
controls["Player Animate Save preset"]:Click()
assert(mockFiles["funality/animations/cfg_Player Animate_arm_wave.json"],"Figure animation preset was not written")
targetRagdoll.Value=false;fireFrame(.05);pump(10)
assert(not playerAnimator.enabled and targetRightArm.CanCollide,"Leaving ragdoll did not stop and restore the physical figure")
controls["Auto prepare figure"]:SetValue(false)
controls["Enable Player Animate"]:SetValue(true);pump(100)
assert(not playerAnimator.enabled,"A standing player was accepted as a physical figure")
controls["Auto prepare figure"]:SetValue(true)
targetRagdoll.Value=true
controls["Retry Player Animate"]:Click();pump(200)
assert(playerAnimator.enabled,"Figure could not retry after restoring ragdoll")
controls["Stop Player Animate"]:Click();pump(10)
targetRagdoll.Value=false
controls["Prepare and enable figure"]:Click();pump(200)
assert(playerAnimator.enabled and targetRagdoll.Value,"Automatic pallet preparation did not start a standing target")
controls["Stop Player Animate"]:Click();pump(10)
root.CFrame=CFrame.new(0,3,0);torso.CFrame=root.CFrame;rightArm.CFrame=root.CFrame*CFrame.new(1.5,0,0);leftArm.CFrame=root.CFrame*CFrame.new(-1.5,0,0)
controls["Figure player"]:SetDefault("TestPlayer")
controls["Prepare and enable figure"]:Click();pump(200)
assert(playerAnimator.enabled and hum:FindFirstChild("Ragdolled").Value and selfRagdollCalls>0,"Self figure did not request server ragdoll")
local r6Driver=world:FindFirstChild("FunalityR6PoseDriver")
assert(r6Driver and r6Driver:GetAttribute("AnimationState")=="idle","Self ragdoll has no independent R6 idle animation")
local driverShoulder=r6Driver:FindFirstChild("Right Shoulder",true)
assert(driverShoulder,"R6 animation driver has no shoulder motor")
controls["Copy Anim"]:SetValue(true)
controls["Player Animate frame"]:SetValue(0)
driverShoulder.Transform=CFrame.Angles(0,0,.4)
fireFrame(.05)
assert(rightArm.CFrame.UpVector:Dot(root.CFrame.UpVector)<.99,"Self Copy Anim does not use evaluated R6 animation transforms")
controls["Copy Anim"]:SetValue(false)
fireFrame(.05)
assert(rightArm.CFrame.UpVector:Dot(root.CFrame.UpVector)>.999,"Copy Anim off does not isolate a static arm from vanilla motion")
controls["Copy Anim"]:SetValue(true)
local supported=root.CFrame
local floorHeight=math.max(2,hum.HipHeight+root.Size.Y*.5+2)
root.CFrame=CFrame.new(0,-100,0);root.AssemblyLinearVelocity=Vector3.new(0,-200,0);fireFrame(.05)
assert(math.abs(root.Position.Y-floorHeight)<.001 and root.AssemblyLinearVelocity.Magnitude==0,"Self figure falls through the floor")
Window:SetVisible(false);pressedKeys[Enum.KeyCode.W]=true
for i=1,10 do fireFrame(.05)end
pressedKeys[Enum.KeyCode.W]=nil
assert((root.Position-supported.Position).Magnitude>2 and math.abs(root.Position.Y-floorHeight)<.001,"Self figure WASD does not move along the ground")
assert(r6Driver:GetAttribute("AnimationState")=="walk","Self movement did not start the independent walk animation")
local oldLook=root.CFrame.LookVector
pressedKeys[Enum.KeyCode.D]=true
for i=1,10 do fireFrame(.05)end
pressedKeys[Enum.KeyCode.D]=nil
assert(root.CFrame.LookVector:Dot(oldLook)<.5,"Moving sideways does not turn the R6 figure")
fireFrame(.05)
assert(r6Driver:GetAttribute("AnimationState")=="idle","Stopping does not return the R6 evaluator to idle")
controls["Edit Player Animation"]:Click()
assert(root.Anchored,"Figure editor did not freeze the player")
local editPosition=root.CFrame
pressedKeys[Enum.KeyCode.W]=true
for i=1,5 do fireFrame(.05)end
pressedKeys[Enum.KeyCode.W]=nil
assert((root.Position-editPosition.Position).Magnitude<.001,"Figure movement continues during editing")
playerGui:FindFirstChild("FunalityPlayerAnimator").Toolbar.Done.MouseButton1Click:Fire()
assert(not root.Anchored,"Figure editor did not release its freeze")
local callsBefore=selfRagdollCalls
for i=1,15 do fireFrame(.1)end
assert(selfRagdollCalls>callsBefore,"Self ragdoll expires without refresh")
controls["Stop Player Animate"]:Click();pump(10)
assert(not hum:FindFirstChild("Ragdolled").Value,"Stopping a self figure did not release its own ragdoll")
assert(not world:FindFirstChild("FunalityR6PoseDriver"),"Stop leaked an R6 animation driver")
rightMotor.Transform=CFrame.new()
for _,name in ipairs({"Head","Right Arm","Left Arm","Right Leg","Left Leg"})do
    char:FindFirstChild(name).CFrame=root.CFrame*CFrame.new(80,-20,80)
end
controls["Prepare and enable figure"]:Click();pump(200);fireFrame(.05)
assert(playerAnimator.enabled,"A second self-figure enable failed")
assert((root.CFrame:ToObjectSpace(rightArm.CFrame).Position-Vector3.new(1.5,0,0)).Magnitude<.001,"Second enable captured scattered limb positions instead of R6 bind pose")
assert((root.CFrame:ToObjectSpace(char:FindFirstChild("Left Leg").CFrame).Position-Vector3.new(-.5,-2,0)).Magnitude<.001,"Second enable left the leg detached")
local driverCount=0;for _,model in ipairs(world:GetChildren())do if model.Name=="FunalityR6PoseDriver"then driverCount+=1 end end
assert(driverCount==1,"Repeated enable duplicated animation drivers")
controls["Stop Player Animate"]:Click();pump(20)
assert((root.CFrame:ToObjectSpace(rightArm.CFrame).Position-Vector3.new(1.5,0,0)).Magnitude<.001,"Stop restored a scattered ragdoll pose")
mockFigurePrepareDenied=true
controls["Prepare and enable figure"]:Click();pump(200)
assert(not playerAnimator.enabled and not playerAnimator.working,"Server-rejected preparation left a running or stuck figure")
mockFigurePrepareDenied=false
controls["Figure player"]:SetDefault("Target")
controls["Player Animate Remove track"]:Click()
rightMotor.Transform=CFrame.new()
local invalidItem=Config.extras["Item Animate timeline"].get()
invalidItem.tracks={{label="bad",toy="NinjaKunai",anchor="Right Arm",copy=false,keys={{frame=0,ease="Linear",pose={x=0,y=0,z=0,rx=0,ry=0,rz=0/0}}}}}
assert(not pcall(function()Config.extras["Item Animate timeline"].set(invalidItem)end),"Malformed keyframe data was accepted")
print("PASS: item parsing and hand anchoring, 360-degree timeline interpolation, mouse gizmos, selection-only presets and rebinding; bounded limb ownership recovery, parsed-toy restoration; physical Figure Grab ragdoll gating, ownership, per-arm Copy Anim, untouched limbs, keyframes, presets, stop and retry.")
