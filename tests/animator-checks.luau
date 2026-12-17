-- Timeline editing and physics adapters for the two animators.
for _,fixtureCharacter in ipairs({char,targetCharacter})do
    local fixtureRoot=fixtureCharacter:FindFirstChild("HumanoidRootPart")
    for name,offset in pairs({Head=Vector3.new(0,1.5,0),["Left Leg"]=Vector3.new(-.5,-2,0),["Right Leg"]=Vector3.new(.5,-2,0)})do
        if not fixtureCharacter:FindFirstChild(name)then local p=Instance.new("Part",fixtureCharacter);p.Name=name;p.CFrame=fixtureRoot.CFrame*CFrame.new(offset)end
    end
end

assert(tabs["Item Animate"]and not tabs["Player Animate"],"Animator tabs are missing")
local rightArm=char:FindFirstChild("Right Arm")or Instance.new("Part",char);rightArm.Name="Right Arm"
rightArm.CFrame=root.CFrame*CFrame.new(1.5,0,0)
torso.CFrame=root.CFrame
leftArm.CFrame=root.CFrame*CFrame.new(-1.5,0,0)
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
local invalidItem=Config.extras["Item Animate timeline"].get()
invalidItem.tracks={{label="bad",toy="NinjaKunai",anchor="Right Arm",copy=false,keys={{frame=0,ease="Linear",pose={x=0,y=0,z=0,rx=0,ry=0,rz=0/0}}}}}
assert(not pcall(function()Config.extras["Item Animate timeline"].set(invalidItem)end),"Malformed keyframe data was accepted")
print("PASS: Item Animate selection, hand anchoring, keyframes, editor freeze, noclip, presets, stop and unload; Player Animate removed.")
