do
-- SPARKER_FONT_TEST
local ru=Font.compile("привет",.25,.5)
assert(ru.characters==6 and ru.lines==1 and ru.glyphs[1].letter=="П"and ru.glyphs[6].letter=="Т","UTF-8 lowercase Russian text was split into bytes or mapped incorrectly")
local alphabet=Font.compile("abcdefghijklmnopqrstuvwxyz\nабвгдеёжзийклмнопрстуфхцчшщъыьэюя\n0123456789",.25,.5)
assert(alphabet.characters==69 and alphabet.lines==3,"The complete English/Russian alphabet or digits are missing")
assert(Font.compile("Е\u{308} И\u{306}",.25,.5).glyphs[1].letter=="Ё","Decomposed Yo is not supported")
assert(Font.compile("Е\u{308} И\u{306}",.25,.5).glyphs[2].letter=="Й","Decomposed Short I is not supported")
for _,bad in ipairs({""," \n ","\255","hello 😀",string.rep("a",121),"a\na\na\na\na\na\na"})do
    assert(not pcall(Font.compile,bad,.25,.5),"Invalid/unsupported/oversized text was accepted")
end
local routes,longest=Font.routes(alphabet,4,.5)
local expected,actual=0,0
for _,glyph in ipairs(alphabet.glyphs)do for _,stroke in ipairs(glyph.strokes)do expected+=#stroke-1 end end
local function length(a,b)return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)end
for _,route in ipairs(routes)do
    local last
    for _,segment in ipairs(route.segments)do
        assert(segment.length>0 and segment.length==segment.length,"Invalid route length")
        if last then assert(length(last,segment.a)<1e-8,"Pen lifts contain a disconnected teleport")end
        if segment.draw then actual+=1;assert(segment.a[3]==0 and segment.b[3]==0,"Letter stroke is outside its writing plane")end
        last=segment.b
    end
    for i=0,100 do local point=Font.sample(route,longest*i/100);assert(point[1]==point[1]and point[2]==point[2]and point[3]<=0,"Invalid stroke sampling")end
end
assert(actual==expected and longest>0,"Parallel writing omitted or duplicated letter edges")
assert(tabs["Sparker Text"],"Sparker Text tab is missing")
local initialFrame=root.CFrame
local nativeHip,nativeSpeed,nativeAnchored=hum.HipHeight,hum.WalkSpeed,root.Anchored
local ctx=enable("Sparker Text")
assert(ctx.ready and #ctx.toys==4 and inPlot.Value,"Sparker Text did not return to its house after building four writers")
for _,entry in ipairs(ctx.toys)do
    assert(entry.toy.Name=="FireworkSparkler"and not entry.toy.SpawnedInPlot,"Sparker Text did not use the working outside spawn route")
    assert(not entry.toy:FindFirstChild("FunalitySparkerTextTrail",true),"An unrequested local trail was enabled by default")
end
assert(hum.HipHeight==nativeHip and hum.WalkSpeed==nativeSpeed and root.Anchored==nativeAnchored,"Text writing changed native character movement")
local function point()return world:FindFirstChild("FunalitySparkerText 1").Position end
local function replay()controls["Replay Sparker Text"]:Click();fireFrame(0);return point()end
local function anchoredPoint()
    for _,entry in ipairs(ctx.toys)do
        local part=toyRoot(entry.toy);local att=part:FindFirstChild("AirflowFunToyAttachment")
        local align=part:FindFirstChild("AirflowFunPosition")
        local tip=part.CFrame*att.CFrame
        assert((tip.Position-align.Attachment1.Parent.Position).Magnitude<.001,"Sparkler tip is not on its letter path")
        assert(not part.CanCollide,"Text writer can collide with the avatar")
    end
end
local spawnBefore=spawnCalls
local a=replay();root.CFrame=CFrame.new(root.Position+Vector3.new(15,0,-8))*root.CFrame.Rotation
local b=replay();assert((b-a-Vector3.new(15,0,-8)).Magnitude<.001,"Text origin does not follow the player")
controls["Freeze Sparker Text here"]:Click();a=replay()
root.CFrame=CFrame.new(root.Position+Vector3.new(12,0,9))*root.CFrame.Rotation
b=replay();assert((b-a).Magnitude<.001,"Frozen text moved with the avatar")
local frozenChanged=false
for i=1,20 do fireFrame(.05);frozenChanged=frozenChanged or(point()-b).Magnitude>.1;anchoredPoint()end
assert(frozenChanged,"Frozen origin stopped the writing animation")
controls["Sparker player"]:SetDefault(targetPlayer.Name);controls["Give Sparker Text to player"]:Click()
a=replay();targetRoot.CFrame=CFrame.new(targetRoot.Position+Vector3.new(-17,5,3))*targetRoot.CFrame.Rotation
b=replay();assert((b-a-Vector3.new(-17,5,3)).Magnitude<.001,"Text does not follow the selected other player")
targetPlayer.Character=nil;a=replay();root.CFrame=CFrame.new(root.Position+Vector3.new(20,0,0))*root.CFrame.Rotation
b=replay();assert((b-a).Magnitude<.001 and ctx.enabled,"Missing player moved text to the local player or stopped the rig")
targetPlayer.Character=targetCharacter;targetRoot.CFrame=CFrame.new(targetRoot.Position+Vector3.new(5,0,0))*targetRoot.CFrame.Rotation
b=replay();assert((b-a-Vector3.new(5,0,0)).Magnitude<.001,"Following did not resume after target respawn")
controls["Sparker Text follow me"]:Click()
controls["Sparker text"]:SetValue("Г");controls["Sparker writing speed"]:SetValue(60)
a=replay();fireFrame(.05);local slow=(point()-a).Magnitude
controls["Sparker writing speed"]:SetValue(120)
a=replay();fireFrame(.05);local fast=(point()-a).Magnitude
assert(math.abs(slow-3)<.001 and math.abs(fast-6)<.001,"Writing speed does not control actual distance per second")
controls["Sparker letter size"]:SetValue(24);controls["Sparker height"]:SetValue(40)
a=replay();assert(math.abs(a.Y-root.Position.Y-40)<.001,"Multiline/size placement does not keep the bottom of text above the player")
controls["Sparker text"]:SetValue("Hello\nПривет, Ёж!")
assert(spawnCalls==spawnBefore,"Editing text/target/speed/size unnecessarily respawned sparklers")
controls["Sparker text"]:SetValue("😀")
assert(controls["Sparker text"].Value=="Hello\nПривет, Ёж!"and ctx.enabled,"Bad input destroyed the last valid text or stopped the rig")
controls["Extra local Sparker trail"]:SetValue(true)
controls["Sparker local trail lifetime"]:SetValue(8)
controls["Sparker local trail width"]:SetValue(.6)
controls["Sparker local trail color"]:SetValue(Color3.fromRGB(255,60,30))
fireFrame(.05)
for _,entry in ipairs(ctx.toys)do
    local trail=entry.toy:FindFirstChild("FunalitySparkerTextTrail",true)
    local native=entry.toy:FindFirstChild("NativeSparkTrail",true)
    assert(trail and trail.Lifetime==8 and math.abs((trail.Attachment0.Position-trail.Attachment1.Position).Magnitude-.6)<.001,"Optional local trail cannot be enabled/styled live")
    assert(native.Lifetime==.8,"Local styling rewrote the native trail lifetime")
end
assert(spawnCalls==spawnBefore,"Local ribbon styling respawned server toys")
controls["Extra local Sparker trail"]:SetValue(false);fireFrame(.05)
for _,entry in ipairs(ctx.toys)do assert(not entry.toy:FindFirstChild("FunalitySparkerTextTrail",true).Enabled,"Local trail toggle did not disable the ribbon")end
controls["Sparker text"]:SetValue("Г");controls["Sparker letter size"]:SetValue(12)
controls["Repeat Sparker Text"]:SetValue(false);replay()
for i=1,400 do fireFrame(.05)end
a=point();for i=1,20 do fireFrame(.05)end
assert((point()-a).Magnitude<.001,"One-pass text keeps moving after completion")
controls["Repeat Sparker Text"]:SetValue(true);local repeatMoved=false
for i=1,20 do fireFrame(.05);repeatMoved=repeatMoved or(point()-a).Magnitude>.1 end
assert(repeatMoved,"Enabling Repeat did not restart a finished pass")
-- Repair a removed writer while standing in the house; other writers survive.
root.CFrame=plotArea.CFrame*CFrame.new(5,-5,5);updatePlotLocation()
ctx.toys[1].toy:Destroy();fireFrame(.05);pump(350);fireFrame(.05)
assert(ctx.enabled and not ctx.repairing and #ctx.toys==4 and inPlot.Value,"Removed writer repair did not recover and return to the house")
anchoredPoint()
local snapshot=Config:decode(Config:encode(Config:snapshot()))
local target=snapshot.extras["sparker-text-target"]
assert(target and target.player==targetPlayer.Name,"Text player selection is missing from configs")
local textSaved=false
for id,value in pairs(snapshot.settings)do if id:find("Sparker Text/",1,true)==1 and id:find("Sparker text",1,true)then textSaved=value=="Г"end end
assert(textSaved,"Sparker Text settings are not persisted")
disable("Sparker Text")
-- Borrowed sparklers retain their original pose and native effect settings.
root.CFrame=world.SpawnLocation.CFrame*CFrame.new(0,5,0);updatePlotLocation()
local borrowed=spawn:InvokeServer("FireworkSparkler",root.CFrame*CFrame.new(0,3,-7))
local borrowedFrame=borrowed:GetPivot()
local borrowedTrail=borrowed:FindFirstChild("NativeSparkTrail",true)
enable("Sparker Text");for i=1,20 do fireFrame(.05)end
controls["Enable Sparker Text"]:SetValue(false);pump(20)
assert(borrowed.Parent and(borrowed:GetPivot().Position-borrowedFrame.Position).Magnitude<.001 and borrowedTrail.Enabled and borrowedTrail.Lifetime==.8,"Borrowed sparkler was deleted or its native effect/pose was not restored")
borrowed:Destroy();assert(toyCount()==0,"Borrowed sparkler test leaked toys")
capacity.Value=19
controls["Enable Sparker Text"]:SetValue(true);pump(350)
assert(not ctx.enabled and #ctx.toys==0 and #ctx.resources==0 and inPlot.Value,"Capacity failure leaked partial text writers or left the player outside")
capacity.Value=90
controls["Sparker writers"]:SetValue(12);controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and #ctx.toys==4 and usedPoints.Value==80,"Writer count did not fit the real 20-point inventory cost")
disable("Sparker Text")
capacity.Value=1000;controls["Sparker writers"]:SetValue(4)
spawnFault="throw";controls["Enable Sparker Text"]:SetValue(true);pump(350)
assert(not ctx.enabled and #ctx.toys==0 and inPlot.Value,"Rejected spawn leaked writers or failed to restore the house")
spawnFault=nil;controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and ctx.ready,"Retry after a rejected spawn did not build")
disable("Sparker Text")
controls["Enable Sparker Text"]:SetValue(true);pump(1);controls["Enable Sparker Text"]:SetValue(false);pump(40)
assert(not ctx.enabled and #ctx.resources==0 and #ctx.toys==0,"Cancelled text build leaked writers")
root.CFrame=initialFrame;updatePlotLocation()
controls["Sparker text"]:SetValue("привет");controls["Sparker writing speed"]:SetValue(90);controls["Sparker letter size"]:SetValue(12);controls["Sparker height"]:SetValue(28)
print("PASS: Sparker Text full English/Russian UTF-8 vector font, continuous parallel stroke routes, outside spawn/house return, real tip alignment, native movement preservation, live text/speed/size/targets, Frozen writing, target loss/respawn, optional local trail, one-pass/repeat, removed-writer repair, configs, capacity, failure/Retry/cancellation cleanup.")
end
