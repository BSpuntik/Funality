do
assert(tabs.Hand,"Hand tab missing")
local hand=enable("Hand")
assert(hand.ready and #hand.toys==19,"Mini hand did not create nine pallets and ten ladders")
Window:SetVisible(false)
local function connected(count)
    for _,name in ipairs({"Thumb","Index","Middle","Ring","Little"})do
        for j=2,count do
            local a=world:FindFirstChild("FunalityHand "..name.." "..(j-1))
            local b=world:FindFirstChild("FunalityHand "..name.." "..j)
            assert(((a.Position+a.CFrame.LookVector*11)-(b.Position-b.CFrame.LookVector*11)).Magnitude<.001,"Finger joint disconnected")
        end
    end
end
controls["Middle finger"]:Click()
for i=1,20 do fireFrame(.05);connected(2)end
assert(controls["Middle curl"].Value==0 and controls["Index curl"].Value==100,"Middle-finger pose is wrong")
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
assert(controls["Index curl"].Value==0,"Finger key did not open a curled finger")
services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
assert(controls["Index curl"].Value==100,"Finger key did not close the finger")
controls["Control Hand"]:SetValue(true)
assert(PointerState.editing and not grabbingScript.Enabled,"Hand editor did not own cursor/grab input")
local fingerToy=hand.toys[12].toy
mouseState.Target=toyRoot(fingerToy)
services.UserInputService.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1},false)
local oldMouse=services.UserInputService.GetMouseLocation
services.UserInputService.GetMouseLocation=function()return Vector2.new(120,0)end
services.UserInputService.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement})
services.UserInputService.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton1})
services.UserInputService.GetMouseLocation=oldMouse
controls["Done controlling Hand"]:Click()
assert(not PointerState.editing and grabbingScript.Enabled,"Hand editor left grab/cursor locked")
controls["Hand mode"]:SetDefault("Big");pump(30)
hand=enable("Hand")
assert(hand.ready and #hand.toys==24 and hand.plot==plot,"Big hand did not build in house")
controls["Hand fist"]:Click()
for i=1,20 do fireFrame(.05);connected(3)end
controls["Control Hand"]:SetValue(true)
disable("Hand")
assert(not PointerState.editing and grabbingScript.Enabled,"Stopping Hand leaked control mode")
controls["Hand mode"]:SetDefault("Mini");controls["Open Hand"]:Click()
print("PASS: Mini/Big hand, five finger bindings, connected 2/3-segment curls, poses and editor lifecycle.")
end
