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
local narrow=Font.compile("ПП",.25,.5,1)
local wide=Font.compile("ПП",.25,.5,2)
assert(wide.height==narrow.height and math.abs(wide.width-narrow.width-1.4)<.00001,"Letter width does not stretch glyphs independently of height")
local function glyphBounds(glyph)
    local min,max=math.huge,-math.huge
    for _,stroke in ipairs(glyph.strokes)do for _,p in ipairs(stroke)do min=math.min(min,p[1]);max=math.max(max,p[1])end end
    return min,max
end
local leftA,rightA=glyphBounds(narrow.glyphs[1]);local leftB,rightB=glyphBounds(wide.glyphs[1])
local nextA=glyphBounds(narrow.glyphs[2]);local nextB=glyphBounds(wide.glyphs[2])
assert(math.abs((rightB-leftB)-2*(rightA-leftA))<.00001 and math.abs((nextA-rightA)-(nextB-rightB))<.00001,"Letter width changed the selected inter-letter spacing")
for i,stroke in ipairs(narrow.glyphs[1].strokes)do for j,p in ipairs(stroke)do assert(p[2]==wide.glyphs[1].strokes[i][j][2],"Letter width changed vertical stroke coordinates")end end
assert(tabs["Sparker Text"],"Sparker Text tab is missing")
local initialFrame=root.CFrame
mockSparkerHouseRules={outsideAttempts=0,fullAttempts=0,accepted=0}
local nativeHip,nativeSpeed,nativeAnchored=hum.HipHeight,hum.WalkSpeed,root.Anchored
local ctx=enable("Sparker Text")
assert(ctx.ready and #ctx.toys==4 and inPlot.Value and ctx.needsPlot,"Sparker Text did not build four house writers")
for _,entry in ipairs(ctx.toys)do
    assert(entry.toy.Name=="FireworkSparkler"and entry.toy.SpawnedInPlot and entry.toy.Parent==plotItems:FindFirstChild(plot.Name),"Sparker Text spawned or reused an outside writer")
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
local speedRecord=Config.controls["Sparker Text/Writing/AddSlider/Sparker writing speed"]
assert(speedRecord and speedRecord.spec.Min==20 and speedRecord.spec.Max==1000,"Writing speed slider is not 20 to 1000")
controls["Sparker writing speed"]:SetValue(20);a=replay();fireFrame(.05)
assert(math.abs((point()-a).Magnitude-1)<.001,"Minimum writing speed is incorrect")
controls["Sparker writing speed"]:SetValue(1000);a=replay();fireFrame(.005)
assert(math.abs((point()-a).Magnitude-5)<.001,"Maximum writing speed is incorrectly capped")
assert(ctx.followMaxLinearVelocity>=1000,"Physical follower still has the old low speed cap")
for _,entry in ipairs(ctx.toys)do assert(toyRoot(entry.toy):FindFirstChild("AirflowFunPosition").MaxVelocity>=1000,"Writer constraint still has the old low speed cap")end
controls["Sparker letter width"]:SetValue(1);a=replay()
controls["Sparker letter width"]:SetValue(2);b=replay()
assert(math.abs((b.X-root.Position.X)-2*(a.X-root.Position.X))<.001 and math.abs(b.Y-a.Y)<.001,"Live width does not stretch letters horizontally while preserving height")
local widthRecord=Config.controls["Sparker Text/Writing/AddSlider/Sparker letter width"]
assert(widthRecord and widthRecord.value==2,"Letter width is not saved in configurations")
assert(spawnCalls==spawnBefore,"Changing speed/letter width respawned the writers")
controls["Sparker letter width"]:SetValue(1);controls["Sparker writing speed"]:SetValue(120)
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
assert(not controls["Repeat Sparker Text"]and not controls["Sparker repeat pause"],"Legacy pause/one-pass controls remain")
controls["Sparker text"]:SetValue("I WA");controls["Sparker letter size"]:SetValue(12)
controls["Sparker writing speed"]:SetValue(90);controls["Freeze Sparker Text here"]:Click();replay()
local previous,idle={},{}
for i=1,#ctx.toys do previous[i]=world:FindFirstChild("FunalitySparkerText "..i).Position;idle[i]=0 end
for frame=1,700 do
    fireFrame(.013)
    for i=1,#ctx.toys do
        local current=world:FindFirstChild("FunalitySparkerText "..i).Position
        idle[i]=(current-previous[i]).Magnitude<.00001 and idle[i]+1 or 0
        assert(idle[i]<3,"A short route, extra writer or completed cycle waits instead of writing continuously")
        previous[i]=current
    end
end
-- Closed cycles meet exactly; spare pens run staggered copies of glyph paths.
local loops=Font.routes(Font.compile("Г",.25,.5),4,.5)
for i,route in ipairs(loops)do
    assert(route.length>0 and route.phase==(i-1)/4,"Spare writer is parked or shares the same phase")
    assert(length(route.segments[1].a,route.segments[#route.segments].b)<1e-8,"Cycle return jumps instead of closing continuously")
end
controls["Sparker Text follow me"]:Click()
-- Repair a removed writer while standing in the house; other writers survive.
root.CFrame=plotArea.CFrame*CFrame.new(5,-5,5);updatePlotLocation()
ctx.toys[1].toy:Destroy();fireFrame(.05);pump(350);fireFrame(.05)
assert(ctx.enabled and not ctx.repairing and #ctx.toys==4 and inPlot.Value,"Removed writer repair did not recover and return to the house")
anchoredPoint()
-- Repairs must visit the house even when the caller has walked outside.
root.CFrame=world.SpawnLocation.CFrame*CFrame.new(0,5,0);updatePlotLocation()
local repairFrame=root.CFrame
ctx.toys[1].toy:Destroy();fireFrame(.05);pump(350);fireFrame(.05)
assert(ctx.enabled and not ctx.repairing and #ctx.toys==4 and not inPlot.Value and(root.Position-repairFrame.Position).Magnitude<.001 and root.Anchored==nativeAnchored,"House-only repair did not restore the outside character")
for _,entry in ipairs(ctx.toys)do assert(entry.toy.SpawnedInPlot,"Repair created an outside replacement")end
local snapshot=Config:decode(Config:encode(Config:snapshot()))
local target=snapshot.extras["sparker-text-target"]
assert(target and target.player==targetPlayer.Name,"Text player selection is missing from configs")
local textSaved=false
for id,value in pairs(snapshot.settings)do if id:find("Sparker Text/",1,true)==1 and id:find("Sparker text",1,true)then textSaved=value=="I WA"end end
assert(textSaved,"Sparker Text settings are not persisted")
disable("Sparker Text")
-- Borrowed sparklers retain their original pose and native effect settings.
root.CFrame=plotArea.CFrame*CFrame.new(5,-5,5);updatePlotLocation()
local borrowed=spawn:InvokeServer("FireworkSparkler",root.CFrame*CFrame.new(0,3,-7))
local borrowedFrame=borrowed:GetPivot()
local borrowedTrail=borrowed:FindFirstChild("NativeSparkTrail",true)
enable("Sparker Text");for i=1,20 do fireFrame(.05)end
controls["Enable Sparker Text"]:SetValue(false);pump(20)
assert(borrowed.Parent and(borrowed:GetPivot().Position-borrowedFrame.Position).Magnitude<.001 and borrowedTrail.Enabled and borrowedTrail.Lifetime==.8,"Borrowed sparkler was deleted or its native effect/pose was not restored")
borrowed:Destroy();assert(toyCount()==0,"Borrowed sparkler test leaked toys")
-- Regression: the normal 100-point inventory has only 40 free points. The
-- separate 600-point house still has enough room for all twelve writers.
capacity.Value=100;usedPoints.Value=60
controls["Sparker writers"]:SetValue(12);controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and #ctx.toys==12 and usedPoints.Value==300 and inPlot.Value,"House build still stopped at two writers due to the normal 100-point inventory")
assert(mockSparkerHouseRules.outsideAttempts==0,"A text writer was requested outside its house")
disable("Sparker Text")
usedPoints.Value=0
-- House accounting must work without the normal inventory counters.
capacity.Parent=nil;usedPoints.Parent=nil
controls["Sparker writers"]:SetValue(29);controls["Retry Sparker Text"]:Click();pump(800)
assert(ctx.enabled and #ctx.toys==29 and inPlot.Value,"Empty house could not fit 29 writers without normal inventory counters")
assert(15+#ctx.toys*20==595 and mockSparkerHouseRules.fullAttempts==0,"House capacity exceeded 600 points")
-- Large house-built text must survive crossing the plot boundary, including
-- stale PartOwner labels and independently simulated native pieces.
local assemblies={}
local function checkHolds()
    for _,entry in ipairs(ctx.toys)do for _,piece in ipairs(entry.toy:GetDescendants())do if piece:IsA("BasePart")then
        local ap=piece:FindFirstChildWhichIsA("AlignPosition")
        local ao=piece:FindFirstChildWhichIsA("AlignOrientation")
        local gravity=piece:FindFirstChild("FunalitySparkerHoldVectorForce")
        assert(ap and ap.Enabled and ap.RigidityEnabled and ao and ao.Enabled and gravity and gravity.Enabled,"A sparkler assembly lost its active hold")
        assert(math.abs(gravity.Force.Y-piece.AssemblyMass*world.Gravity)<.001 and not piece.Anchored and not piece.CanCollide,"Assembly holding lost gravity compensation or used anchoring/collisions")
        if ctx:ownsPhysics(piece)then
            local goal=ap.Attachment1.Parent.CFrame*ap.Attachment1.CFrame
            assert((piece.CFrame*ap.Attachment0.CFrame).Position and((piece.CFrame*ap.Attachment0.CFrame).Position-goal.Position).Magnitude<.001,"An owned sparkler assembly fell apart from its target")
        end
    end end end
end
fireFrame(.05)
for _,entry in ipairs(ctx.toys)do for _,piece in ipairs(entry.toy:GetDescendants())do if piece:IsA("BasePart")then table.insert(assemblies,piece)end end end
assert(#assemblies==58,"Independent native sparkler assemblies were not included")
checkHolds()
local nativeOwnership=RuntimeEnvironment.isnetworkowner
RuntimeEnvironment.isnetworkowner=function(piece)return not piece.OwnerDenied and piece.ReceiveAge==0 end
local beforeBoundarySpawns=spawnCalls
root.CFrame=world.SpawnLocation.CFrame*CFrame.new(0,5,0);updatePlotLocation()
local outsideFrame=root.CFrame
local requests={}
for _,piece in ipairs(assemblies)do
    local stale=Instance.new("StringValue",piece);stale.Name="PartOwner";stale.Value=player.Name
    piece.ReceiveAge=.4;piece.OwnerDenied=true;requests[piece]=piece.OwnerRequests or 0
end
for frame=1,150 do fireFrame(.05);pump(1);checkHolds()end
local requested=0
for piece,before in pairs(requests)do
    assert((piece.OwnerRequests or 0)>before,"Ownership recovery starved an assembly in the large text")
    requested+=(piece.OwnerRequests or 0)-before
    piece.OwnerDenied=false
end
assert(requested<=184 and requested>58,"Ownership renewal floods requests or does not maintain a fair recovery queue")
assert(ctx.enabled and #ctx.toys==29 and spawnCalls==beforeBoundarySpawns and(root.Position-outsideFrame.Position).Magnitude<.001,"Boundary ownership loss stopped/rebuilt text or teleported the player")
for frame=1,100 do fireFrame(.05);pump(1);checkHolds()end
for _,piece in ipairs(assemblies)do assert(piece.ReceiveAge==0,"A boundary assembly did not regain real physics ownership")end
-- A surviving toy with a missing hold is repaired in place without a house trip.
local first=ctx.toys[1].toy
first:FindFirstChild("AirflowFunPosition",true):Destroy()
fireFrame(.05);pump(30);fireFrame(.05);checkHolds()
assert(first.Parent and #ctx.toys==29 and spawnCalls==beforeBoundarySpawns and(root.Position-outsideFrame.Position).Magnitude<.001,"Repair of a surviving sparkler respawned it or moved the player")
local late=Instance.new("Part");late.Name="LateSparklerCap";late.AssemblyMass=3
local physical=toyRoot(first);local offset=CFrame.new(0,2,1)
late.CFrame=physical.CFrame*offset;late.Parent=first
for i=1,10 do fireFrame(.05)end
checkHolds()
assert((late.Position-(physical.CFrame*offset).Position).Magnitude<.001,"Late sparkler piece lost its captured relative pose")
RuntimeEnvironment.isnetworkowner=nativeOwnership
disable("Sparker Text")
capacity.Parent=player;usedPoints.Parent=player;capacity.Value=1000
local occupied={}
local houseFolder=plotItems:FindFirstChild(plot.Name)
local function occupy(name,count)
    for i=1,count do
        local toy=Instance.new("Model",houseFolder);toy.Name=name
        local part=Instance.new("Part",toy);part.Name="SoundPart";part.CFrame=plotArea.CFrame;part.Anchored=true
        table.insert(occupied,toy)
    end
end
occupy("CreatureBlobman",21) -- 525 catalog points; 60 remain after reserve.
controls["Sparker writers"]:SetValue(12);controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and #ctx.toys==3,"Existing 25-point house toys were counted as ordinary five-point toys")
controls["Enable Sparker Text"]:SetValue(false);pump(20)
for _,toy in ipairs(occupied)do assert(toy.Parent==houseFolder,"House preflight deleted an unrelated toy");toy:Destroy()end
table.clear(occupied)
occupy("Campfire",29) -- 580 + 15 reserved; no room for a new writer.
local beforeFull=spawnCalls
controls["Retry Sparker Text"]:Click();pump(350)
assert(not ctx.enabled and #ctx.toys==0 and #ctx.resources==0 and inPlot.Value and root.Anchored==nativeAnchored and spawnCalls==beforeFull,"Full-house failure spawned a partial build or left the character frozen")
for _,toy in ipairs(occupied)do toy:Destroy()end
controls["Sparker writers"]:SetValue(4)
-- A server refusal after two successful writers must clean state for Retry.
mockSparkerHouseRules.accepted=0;mockSparkerHouseRules.refuseAfter=2
controls["Retry Sparker Text"]:Click();pump(500)
assert(not ctx.enabled and not ctx.working and #ctx.toys==0 and #ctx.resources==0 and next(ctx.requests)==nil and root.Anchored==nativeAnchored,"Server refusal after two writers left stale/frozen build state")
mockSparkerHouseRules.refuseAfter=nil
controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and #ctx.toys==4,"Retry after a two-writer server rejection failed")
disable("Sparker Text")
spawnFault="throw";controls["Enable Sparker Text"]:SetValue(true);pump(350)
assert(not ctx.enabled and #ctx.toys==0 and inPlot.Value,"Rejected spawn leaked writers or failed to restore the house")
spawnFault=nil;controls["Retry Sparker Text"]:Click();pump(350)
assert(ctx.enabled and ctx.ready,"Retry after a rejected spawn did not build")
disable("Sparker Text")
controls["Enable Sparker Text"]:SetValue(true);pump(1);controls["Enable Sparker Text"]:SetValue(false);pump(40)
assert(not ctx.enabled and #ctx.resources==0 and #ctx.toys==0,"Cancelled text build leaked writers")
assert(root.Anchored==nativeAnchored and mockSparkerHouseRules.outsideAttempts==0 and mockSparkerHouseRules.fullAttempts==0,"House-only spawn, budget or freeze cleanup failed")
mockSparkerHouseRules=nil
root.CFrame=initialFrame;updatePlotLocation()
controls["Sparker text"]:SetValue("привет");controls["Sparker writing speed"]:SetValue(90);controls["Sparker letter size"]:SetValue(12);controls["Sparker height"]:SetValue(28)
print("PASS: Sparker Text English/Russian strokes, independent continuous closed loops, staggered spare writers, no pause/one-pass controls, strict house-only build/repair, 600-point budget, twelve writers with 40 free outside points, 29 without normal counters, full-house preflight, server refusal/Retry, freeze cleanup, 20-1000 speed, independent width, 29-writer boundary recovery across 58 native assemblies, stale ownership labels, bounded fair renewal, in-place/late-part holding, live targets, trails and configs.")
end
