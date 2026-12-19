do
assert(tabs.Visual,"Visual tab is missing")
local function flush()for _=1,20 do fireFrame(.05);pump(1)end end
local shader=controller("Shader")
local reflection=controller("Reflected World")
local pallets=controller("Pallet Custom")
local light=services.Lighting
local originalBrightness=light.Brightness
local originalSky=Instance.new("Sky",light);originalSky.Name="UnrelatedOriginalSky"
local originalAtmosphere=Instance.new("Atmosphere",light);originalAtmosphere.Density=.42
local originalBloom=Instance.new("BloomEffect",light);originalBloom.Enabled=true
local function fx(name)return light:FindFirstChild("FunalityVisual_"..name)end
controls["Enable Shader"]:SetValue(true);pump(20)
assert(shader.enabled and fx("cc")and not originalBloom.Enabled and not originalAtmosphere.Parent,"Shader did not isolate its own effects")
controls["Pallet transparency"]:SetValue(.29)
controls["Shader preset"]:SetDefault("Anime");controls["Apply shader preset"]:Click()
assert(controls["Pallet transparency"].Value==.29,"Shader preset reset independent pallet settings")
controls["Pallet transparency"]:SetValue(0)
assert(fx("cc").Saturation==.34 and fx("atmos").Density==.3,"Reference Anime preset was not applied")
assert(not originalSky.Parent and light:FindFirstChild("FunalityVisualSky").SkyboxFt=="rbxassetid://6778648039","Anime sky was not installed reversibly")
controls["Shader preset"]:SetDefault("Galaxy");controls["Apply shader preset"]:Click()
assert(fx("atmos").Offset==.2 and not fx("sun").Enabled,"Galaxy preset did not update effects")
controls["Shader contrast"]:SetValue(.37);controls["Shader bloom size"]:SetValue(40)
controls["Shader blur"]:SetValue(true);controls["Shader depth of field"]:SetValue(true)
assert(fx("cc").Contrast==.37 and fx("bloom").Size==40 and fx("blur").Enabled and fx("dof").Enabled,"Live shader controls did not reach actual effects")
controls["Shader sky"]:SetDefault("Default")
assert(originalSky.Parent==light and not light:FindFirstChild("FunalityVisualSky"),"Default sky did not restore the original")
controls["Enable Shader"]:SetValue(false);pump(5)
assert(light.Brightness==originalBrightness and originalBloom.Enabled and originalAtmosphere.Parent==light and originalSky.Parent==light and not fx("cc"),"Shader Stop damaged original lighting")

local map=Instance.new("Model",world);map.Name="VisualTestMap"
local mapPart=Instance.new("Part",map);mapPart.Material=Enum.Material.Wood;mapPart.MaterialVariant="OriginalVariant";mapPart.Reflectance=.2;mapPart.Transparency=.05;mapPart.Color=Color3.fromRGB(90,80,70);mapPart.Anchored=true
local hidden=Instance.new("Part",map);hidden.Transparency=1
local function makePallet(folder)
    local model=Instance.new("Model",folder);model.Name="PalletLightBrown"
    local part=Instance.new("Part",model);part.Material=Enum.Material.Wood;part.Reflectance=.1;part.Color=Color3.fromRGB(140,110,80)
    return model,part
end
local own,ownPart=makePallet(inventory)
local foreignFolder=Instance.new("Folder",world);foreignFolder.Name="SomeoneElseSpawnedInToys"
local foreign,foreignPart=makePallet(foreignFolder)
local nativeDecal=Instance.new("Decal",ownPart);nativeDecal.Texture="rbxassetid://987";nativeDecal.Transparency=.2
local startSpawns=spawnCalls
local nativeColor=ownPart.Color
controls["Enable Reflected World"]:SetValue(true);pump(20);flush()
assert(reflection.enabled and mapPart.Material==Enum.Material.Glass and mapPart.Reflectance==.8,"Reflected World did not alter visible map parts")
assert(hidden.Transparency==1 and root.Material~=Enum.Material.Glass,"Reflection changed invisible helpers or player bodies")
assert(ownPart.Material==Enum.Material.Glass and foreignPart.Material==Enum.Material.Glass,"Reflection missed spawned toys")
controls["Reflect toys too"]:SetValue(false);flush()
assert(ownPart.Material==Enum.Material.Wood and foreignPart.Material==Enum.Material.Wood and mapPart.Material==Enum.Material.Glass,"Toy exclusion did not restore toy materials")
controls["Reflect toys too"]:SetValue(true);flush()
controls["Pallet color"]:SetValue(Color3.fromRGB(255,60,90))
controls["Pallet transparency"]:SetValue(.45)
controls["Pallet glow"]:SetValue(true)
controls["Pallet image"]:SetValue("123456");pump(5)
controls["Enable Pallet Custom"]:SetValue(true);pump(20);flush()
assert(ownPart.Material==Enum.Material.Neon and ownPart.Transparency==.45 and ownPart.Color==Color3.fromRGB(255,60,90),"Pallet customization did not override world reflection")
assert(foreignPart.Material==Enum.Material.Glass,"My pallets customized someone else's toy")
local decal=ownPart:FindFirstChild("FunalityPalletImage")
assert(decal and decal.Texture=="rbxassetid://123456"and #ownPart:GetChildren()==3 and nativeDecal.Transparency==1,"Pallet image was not applied to both faces")
assert(light:FindFirstChild("FunalityPalletBloom").Enabled,"Pallet glow has no bloom effect")
controls["Pallet transparency"]:SetValue(1);flush()
controls["Pallet transparency"]:SetValue(.45);flush()
assert(ownPart.Transparency==.45,"A fully transparent pallet could not be edited again")
local late,latePart=makePallet(inventory);flush()
assert(latePart.Material==Enum.Material.Neon and latePart:FindFirstChild("FunalityPalletImage"),"Streaming/newly spawned pallet was not styled")
controls["Pallet image faces"]:SetDefault("All faces");controls["Pallet tile image"]:SetValue(true);controls["Pallet image tile size"]:SetValue(7);flush()
assert(#ownPart:GetChildren()==7 and ownPart:FindFirstChild("FunalityPalletImage"):IsA("Texture")and ownPart:FindFirstChild("FunalityPalletImage").StudsPerTileU==7,"Tiled six-face image settings did not apply")
controls["Pallet scope"]:SetDefault("All pallets");flush()
assert(foreignPart.Material==Enum.Material.Neon,"All-pallet scope missed a foreign pallet")
controls["Enable Reflected World"]:SetValue(false);pump(5);flush()
assert(ownPart.Material==Enum.Material.Neon and mapPart.Material==Enum.Material.Wood and mapPart.MaterialVariant=="OriginalVariant"and mapPart.Transparency==.05,"Stopping reflection erased custom pallets or failed to restore map")
controls["Enable Reflected World"]:SetValue(true);pump(5);flush()
controls["Enable Pallet Custom"]:SetValue(false);pump(5);flush()
assert(ownPart.Material==Enum.Material.Glass and not ownPart:FindFirstChild("FunalityPalletImage"),"Stopping Pallet Custom did not reveal the active reflection layer")
controls["Enable Reflected World"]:SetValue(false);pump(5);flush()
assert(ownPart.Material==Enum.Material.Wood and ownPart.Color==nativeColor and ownPart.Reflectance==.1 and ownPart.Transparency==0 and nativeDecal.Transparency==.2,"Original pallet appearance was lost across mixed toggle order")

local oldHttp=game.HttpGet
local oldCustom=RuntimeEnvironment.getcustomasset
local httpCalls=0
RuntimeEnvironment.getcustomasset=function(path)assert(mockFiles[path],"Custom image cache file is missing");return"customasset://"..path end
local png="\137PNG\13\10\26\10test-image"
game.HttpGet=function(_,url)
    httpCalls+=1
    if url:find("slow",1,true)then task.wait(.5)end
    if url:find("bad",1,true)then return"<html>not an image</html>"end
    return png
end
controls["Pallet image"]:SetValue("https://example.test/photo.png");pump(20)
controls["Enable Pallet Custom"]:SetValue(true);pump(20);flush()
assert(ownPart:FindFirstChild("FunalityPalletImage").Texture:find("customasset://",1,true),"Direct photo URL did not load via cached custom asset")
local goodTexture=ownPart:FindFirstChild("FunalityPalletImage").Texture
controls["Pallet image"]:SetValue("https://example.test/bad");pump(20);flush()
assert(ownPart:FindFirstChild("FunalityPalletImage").Texture==goodTexture,"Invalid photo destroyed the previous valid image")
controls["Pallet image"]:SetValue("https://example.test/slow.png");pump(1)
controls["Pallet image"]:SetValue("654321");pump(30);flush()
assert(ownPart:FindFirstChild("FunalityPalletImage").Texture=="rbxassetid://654321","Late download overwrote a newer image selection")
controls["Enable Pallet Custom"]:SetValue(false);pump(5);flush()
RuntimeEnvironment.getcustomasset=oldCustom;game.HttpGet=oldHttp
assert(spawnCalls==startSpawns,"Visual features spawned gameplay toys")

-- Color controls must survive JSON save/load as Color3, not plain tagged tables.
local snapshot=Config:decode(Config:encode(Config:snapshot()))
controls["Pallet color"]:SetValue(Color3.new(0,0,0))
Config:apply(snapshot,false);pump(20);flush()
assert(typeof(controls["Pallet color"].Value)=="Color3"and controls["Pallet color"].Value==Color3.fromRGB(255,60,90),"Config did not reconstruct Color3 controls")
local invalid=Config:snapshot()
for key,value in pairs(invalid.settings)do if key:find("/AddColorPicker/",1,true)then value.r=0/0;break end end
assert(not pcall(function()Config:apply(invalid,false)end),"Malformed color channels were accepted")
assert(not shader.enabled and not reflection.enabled and not pallets.enabled,"Config restore unexpectedly enabled visual effects")
map:Destroy();own:Destroy();late:Destroy();foreignFolder:Destroy();originalSky:Destroy();originalAtmosphere:Destroy();originalBloom:Destroy()
controls["Pallet image"]:SetValue("");pump(5)
print("PASS: Visual lighting/sky presets and live controls, reversible layered reflections/pallet styling, images and streaming, rejection/stale-download handling, zero toy spawns and Color3 JSON round trips.")
end
