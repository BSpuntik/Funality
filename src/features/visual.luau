do
local function initializeVisual()
local tab=Window:DrawTab({Name="Visual",Icon="sun"})
local Lighting=game:GetService("Lighting")
local shaderSection=tab:AddSection({Name="Shader",Position="left"})
local lightSection=tab:AddSection({Name="Lighting",Position="right"})
local colorSection=tab:AddSection({Name="Color and bloom",Position="left"})
local airSection=tab:AddSection({Name="Atmosphere and camera",Position="right"})
local skySection=tab:AddSection({Name="Sky",Position="left"})
local worldSection=tab:AddSection({Name="Reflected World",Position="right"})
local palletSection=tab:AddSection({Name="Pallet Custom",Position="left"})
local shader=Rig.new("Shader",shaderSection)
local reflected=Rig.new("Reflected World",worldSection)
local pallet=Rig.new("Pallet Custom",palletSection)
local controls,defaults={},{}
local values={}
local shaderEffects={}
local detached={}
local sky
local skyChoice
local skyTextures={
    Anime={"6778646360","6778658683","6778648039","6778649136","6778650519","6778658364"},
    Galaxy={"15983968922","15983966825","15983965025","15983967420","15983966246","15983964246"},
    Chaos={"171560994","171561019","171560968","171561065","171561026","171561009"},
}
local faces={"Bk","Dn","Ft","Lf","Rt","Up"}
local updateShader,refreshAppearance
local function number(section,name,key,min,max,default,round,changed)
    values[key]=default;defaults[key]=default
    controls[key]=sectionSlider(section,name,min,max,default,function(v)values[key]=v;if changed then changed()end end,round)
end
local function color(section,name,key,default,changed)
    values[key]=default;defaults[key]=default
    controls[key]=section:AddColorPicker({Name=name,Default=default,Callback=function(v)values[key]=v;if changed then changed()end end})
end
local function toggle(section,name,key,default,changed)
    values[key]=default;defaults[key]=default
    controls[key]=section:AddToggle({Name=name,Default=default,Callback=function(v)values[key]=v;if changed then changed()end end})
end
local function dropdown(section,name,key,choices,default,changed)
    values[key]=default;defaults[key]=default
    controls[key]=section:AddDropdown({Name=name,Values=choices,Default=default,Multi=false,Callback=function(v)values[key]=v;if changed then changed()end end})
end
local function read(object,key,fallback)local ok,v=pcall(function()return object[key]end);return ok and v~=nil and v or fallback end
local function detachOriginal(object)
    if detached[object]then return end
    detached[object]=object.Parent;object.Parent=nil
end
local function restoreOriginals(class)
    for object,parent in pairs(detached)do
        if not class or object:IsA(class)then
            pcall(function()if not object.Parent then object.Parent=parent end end)
            detached[object]=nil
        end
    end
end
local function updateSky()
    local choice=values.sky
    if choice==skyChoice then return end
    skyChoice=choice
    if sky then sky:Destroy();local i=table.find(shader.resources,sky);if i then table.remove(shader.resources,i)end;sky=nil end
    restoreOriginals("Sky")
    if choice=="Default"then return end
    for _,object in ipairs(Lighting:GetChildren())do if object:IsA("Sky")then detachOriginal(object)end end
    sky=shader:resource(Instance.new("Sky"));sky.Name="FunalityVisualSky"
    sky.StarCount=values.stars;sky.SunAngularSize=values.sunSize;sky.MoonAngularSize=values.moonSize
    sky.CelestialBodiesShown=values.celestial
    local textures=skyTextures[choice]
    for i,face in ipairs(faces)do
        local value=textures and("rbxassetid://"..textures[i])or values["sky"..face]
        if value and value~=""then sky["Skybox"..face]=value end
    end
    sky.Parent=Lighting
end
updateShader=function()
    if not shader.enabled or not shaderEffects.cc then return end
    for _,key in ipairs({"Brightness","ClockTime","ExposureCompensation","Ambient","OutdoorAmbient","GlobalShadows","ShadowSoftness","EnvironmentDiffuseScale","EnvironmentSpecularScale","FogStart","FogEnd","FogColor"})do
        shader:property(Lighting,key,values[key])
    end
    local cc,bloom,sun,blur,dof,atmos=shaderEffects.cc,shaderEffects.bloom,shaderEffects.sun,shaderEffects.blur,shaderEffects.dof,shaderEffects.atmos
    cc.Enabled=values.cc;cc.Brightness=values.ccBrightness;cc.Contrast=values.contrast;cc.Saturation=values.saturation;cc.TintColor=values.tint
    bloom.Enabled=values.bloom;bloom.Intensity=values.bloomIntensity;bloom.Size=values.bloomSize;bloom.Threshold=values.bloomThreshold
    sun.Enabled=values.sun;sun.Intensity=values.sunIntensity;sun.Spread=values.sunSpread
    blur.Enabled=values.blur;blur.Size=values.blurSize
    dof.Enabled=values.dof;dof.FarIntensity=values.far;dof.NearIntensity=values.near;dof.FocusDistance=values.focus;dof.InFocusRadius=values.radius
    atmos.Density=values.atmos and values.density or 0;atmos.Offset=values.offset;atmos.Haze=values.atmos and values.haze or 0
    atmos.Glare=values.atmos and values.glare or 0;atmos.Color=values.airColor;atmos.Decay=values.decay
    updateSky()
    if sky then
        sky.StarCount=values.stars;sky.SunAngularSize=values.sunSize;sky.MoonAngularSize=values.moonSize;sky.CelestialBodiesShown=values.celestial
        if values.sky=="Custom"then for _,face in ipairs(faces)do sky["Skybox"..face]=values["sky"..face]end end
    end
end
shader.onStop=function()table.clear(shaderEffects);sky=nil;skyChoice=nil;restoreOriginals()end
shader:bindToggle(shaderSection,function(gen)
    for _,object in ipairs(Lighting:GetChildren())do
        if object:IsA("Atmosphere")then detachOriginal(object)
        elseif object:IsA("PostEffect")or object:IsA("BloomEffect")or object:IsA("ColorCorrectionEffect")or object:IsA("SunRaysEffect")or object:IsA("BlurEffect")or object:IsA("DepthOfFieldEffect")then
            if object.Name:sub(1,8)~="Funality"then shader:property(object,"Enabled",false)end
        end
    end
    for key,class in pairs({cc="ColorCorrectionEffect",bloom="BloomEffect",sun="SunRaysEffect",blur="BlurEffect",dof="DepthOfFieldEffect",atmos="Atmosphere"})do
        local effect=shader:resource(Instance.new(class));effect.Name="FunalityVisual_"..key;effect.Parent=Lighting;shaderEffects[key]=effect
    end
    updateShader()
end)
number(lightSection,"Shader brightness","Brightness",0,10,read(Lighting,"Brightness",2),2,updateShader)
number(lightSection,"Shader time","ClockTime",0,24,read(Lighting,"ClockTime",14),2,updateShader)
number(lightSection,"Shader exposure","ExposureCompensation",-5,5,read(Lighting,"ExposureCompensation",0),2,updateShader)
color(lightSection,"Shader ambient","Ambient",read(Lighting,"Ambient",Color3.fromRGB(90,90,90)),updateShader)
color(lightSection,"Shader outdoor ambient","OutdoorAmbient",read(Lighting,"OutdoorAmbient",Color3.fromRGB(128,128,128)),updateShader)
toggle(lightSection,"Shader shadows","GlobalShadows",true,updateShader)
number(lightSection,"Shader shadow softness","ShadowSoftness",0,1,.4,2,updateShader)
number(lightSection,"Shader diffuse","EnvironmentDiffuseScale",0,1,1,2,updateShader)
number(lightSection,"Shader specular","EnvironmentSpecularScale",0,1,1,2,updateShader)
number(lightSection,"Shader fog start","FogStart",0,10000,0,0,updateShader)
number(lightSection,"Shader fog end","FogEnd",1,100000,100000,0,updateShader)
color(lightSection,"Shader fog color","FogColor",read(Lighting,"FogColor",Color3.fromRGB(192,192,192)),updateShader)
toggle(colorSection,"Color correction","cc",true,updateShader)
number(colorSection,"Shader color brightness","ccBrightness",-1,1,0,2,updateShader)
number(colorSection,"Shader contrast","contrast",-1,1,.12,2,updateShader)
number(colorSection,"Shader saturation","saturation",-1,1,.15,2,updateShader)
color(colorSection,"Shader tint","tint",Color3.new(1,1,1),updateShader)
toggle(colorSection,"Shader bloom","bloom",true,updateShader)
number(colorSection,"Shader bloom intensity","bloomIntensity",0,5,.3,2,updateShader)
number(colorSection,"Shader bloom size","bloomSize",0,56,24,0,updateShader)
number(colorSection,"Shader bloom threshold","bloomThreshold",0,5,1.1,2,updateShader)
toggle(airSection,"Shader atmosphere","atmos",true,updateShader)
number(airSection,"Shader density","density",0,1,.25,2,updateShader)
number(airSection,"Shader atmosphere offset","offset",-1,1,0,2,updateShader)
number(airSection,"Shader haze","haze",0,10,1,2,updateShader)
number(airSection,"Shader glare","glare",0,10,.2,2,updateShader)
color(airSection,"Shader air color","airColor",Color3.fromRGB(180,210,255),updateShader)
color(airSection,"Shader decay","decay",Color3.fromRGB(132,173,169),updateShader)
toggle(airSection,"Shader sun rays","sun",true,updateShader)
number(airSection,"Shader sun intensity","sunIntensity",0,1,.08,2,updateShader)
number(airSection,"Shader sun spread","sunSpread",0,1,.8,2,updateShader)
toggle(airSection,"Shader blur","blur",false,updateShader)
number(airSection,"Shader blur size","blurSize",0,56,4,0,updateShader)
toggle(airSection,"Shader depth of field","dof",false,updateShader)
number(airSection,"Shader focus distance","focus",0,500,40,1,updateShader)
number(airSection,"Shader focus radius","radius",0,500,25,1,updateShader)
number(airSection,"Shader near blur","near",0,1,.05,2,updateShader)
number(airSection,"Shader far blur","far",0,1,.15,2,updateShader)
dropdown(skySection,"Shader sky","sky",{"Default","Anime","Galaxy","Chaos","Custom"},"Default",updateShader)
number(skySection,"Shader stars","stars",0,10000,3000,0,updateShader)
number(skySection,"Shader sun size","sunSize",0,60,20,1,updateShader)
number(skySection,"Shader moon size","moonSize",0,60,11,1,updateShader)
toggle(skySection,"Shader celestial bodies","celestial",true,updateShader)
for _,face in ipairs(faces)do
    local key="sky"..face;values[key]=""
    skySection:AddTextbox({Name="Skybox "..face,Default="",Placeholder="rbxassetid:// image ID",Finished=true,Callback=function(v)
        local text=tostring(v):match("^%s*(.-)%s*$");values[key]=text:match("^%d+$")and("rbxassetid://"..text)or text;updateShader()
    end})
end
local presets={
    Natural={sky="Default",contrast=.12,saturation=.15,density=.25,offset=0,haze=1,glare=.2,sun=true},
    Anime={sky="Anime",contrast=0,saturation=.34,density=.3,offset=0,haze=1,glare=.5,sun=true,airColor=Color3.fromRGB(180,210,255),decay=Color3.fromRGB(132,173,169)},
    Galaxy={sky="Galaxy",contrast=.25,saturation=.25,density=.25,offset=.2,haze=0,glare=.25,sun=false,airColor=Color3.fromRGB(124,85,255),decay=Color3.fromRGB(39,6,47)},
    Chaos={sky="Chaos",contrast=.25,saturation=.25,density=.25,offset=.3,haze=0,glare=.25,sun=false,airColor=Color3.fromRGB(85,0,0),decay=Color3.fromRGB(170,0,0)},
    Cinematic={sky="Default",contrast=.2,saturation=-.12,ccBrightness=-.03,bloomIntensity=.35,ClockTime=17.6,tint=Color3.fromRGB(255,235,210),density=.2},
}
local shaderDefaults=table.clone(defaults)
local preset="Natural"
shaderSection:AddDropdown({Name="Shader preset",Values={"Natural","Anime","Galaxy","Chaos","Cinematic"},Default=preset,Persist=false,Callback=function(v)preset=v end})
shaderSection:AddButton({Name="Apply shader preset",Callback=function()
    for key,value in pairs(shaderDefaults)do local c=controls[key];if c then if key=="sky"then c:SetDefault(value)else c:SetValue(value)end end end
    for key,value in pairs(presets[preset]or{})do local c=controls[key];if c then if key=="sky"then c:SetDefault(value)else c:SetValue(value)end end end
    updateShader()
end})
shaderSection:AddParagraph({Name="Visual effects",Content="Local appearance only. All controls are saved in configs. Stop restores original lighting; custom skies never delete the original sky."})

-- Appearance layers preserve original properties across independent feature toggles.
local appearance={}
local pending,queued={},{}
local queueIndex=1
local palletParts={}
local originalImages={}
local image=""
local imageVersion=0
local appearanceClock=0
local palletBloom
local function palletModel(part)
    local node=part
    while node and node~=Workspace do if node.Name=="PalletLightBrown"then return node end;node=node.Parent end
end
local function mine(model)
    for _,folder in ipairs(ownedFolders())do if model:IsDescendantOf(folder)then return true end end
    return false
end
local function eligible(part)
    if not part:IsA("BasePart")or not part.Parent then return false end
    if part.Name:sub(1,8)=="Funality"or part:FindFirstChild("AirflowFunToyAttachment")and part.Transparency>=.99 then return false end
    local saved=appearance[part]
    if(saved and saved.Transparency.old or part.Transparency)>=.99 then return false end
    for _,player in ipairs(Players:GetPlayers())do if player.Character and part:IsDescendantOf(player.Character)then return false end end
    return true
end
local function isPalletPart(part)
    local model=palletModel(part)
    return model and(values.palletScope=="All pallets"or mine(model))
end
local function enqueue(part)
    if part:IsA("BasePart")and not queued[part]then queued[part]=true;table.insert(pending,part)end
end
local function clearDecor(part)
    local objects=palletParts[part]
    if objects then for _,object in ipairs(objects)do object:Destroy()end;palletParts[part]=nil end
    local originals=originalImages[part]
    if originals then
        for object,transparency in pairs(originals)do if object.Parent and object.Transparency==1 then object.Transparency=transparency end end
        originalImages[part]=nil
    end
end
local function drawImage(part)
    clearDecor(part)
    if image==""or not pallet.enabled or not isPalletPart(part)then return end
    local objects={};palletParts[part]=objects
    local originals={};originalImages[part]=originals
    for _,object in ipairs(part:GetChildren())do
        if(object:IsA("Decal")or object:IsA("Texture"))and object.Name~="FunalityPalletImage"then
            originals[object]=object.Transparency;object.Transparency=1
        end
    end
    local sides=values.imageFaces=="Top and bottom"and{"Top","Bottom"}or{"Top","Bottom","Front","Back","Left","Right"}
    for _,face in ipairs(sides)do
        local object=Instance.new(values.imageTiled and"Texture"or"Decal")
        object.Name="FunalityPalletImage";object.Face=Enum.NormalId[face];object.Texture=image;object.Transparency=values.imageTransparency
        object.Color3=values.imageColor
        if values.imageTiled then object.StudsPerTileU=values.tileSize;object.StudsPerTileV=values.tileSize end
        object.Parent=part;table.insert(objects,object)
    end
end
local function applyPart(part)
    if not part.Parent then appearance[part]=nil;clearDecor(part);return end
    local saved=appearance[part]
    if not saved and not eligible(part)then return end
    local toy=false;local ancestor=part
    while ancestor and ancestor~=Workspace do
        if ancestor.Name=="PlotItems"or ancestor.Name:match("SpawnedInToys$")then toy=true;break end
        ancestor=ancestor.Parent
    end
    local reflect=reflected.enabled and eligible(part)and(values.reflectToys or not toy)
    local customize=pallet.enabled and isPalletPart(part)and eligible(part)
    if not reflect and not customize then
        if saved then
            for key,entry in pairs(saved)do if part[key]==entry.value then part[key]=entry.old end end
            appearance[part]=nil
        end
        clearDecor(part);return
    end
    if not saved then
        saved={};appearance[part]=saved
        for _,key in ipairs({"Material","MaterialVariant","Reflectance","Transparency","Color"})do saved[key]={old=part[key],value=part[key]}end
    end
    local target={}
    for key,entry in pairs(saved)do target[key]=entry.old end
    if reflect then
        target.Material=Enum.Material[values.reflectMaterial];target.MaterialVariant="";target.Reflectance=values.reflection
        target.Transparency=math.max(saved.Transparency.old,values.glassTransparency)
        if values.reflectTintEnabled then target.Color=values.reflectColor end
    end
    if customize then
        target.Material=values.palletGlow and Enum.Material.Neon or Enum.Material[values.palletMaterial]
        target.MaterialVariant="";target.Reflectance=values.palletReflection;target.Transparency=values.palletTransparency;target.Color=values.palletColor
    end
    for key,entry in pairs(saved)do if target[key]~=nil then part[key]=target[key];entry.value=target[key]end end
    if customize then drawImage(part)else clearDecor(part)end
end
refreshAppearance=function()
    for part in pairs(appearance)do enqueue(part)end
    if reflected.enabled or pallet.enabled then for _,part in ipairs(Workspace:GetDescendants())do enqueue(part)end end
    if palletBloom then palletBloom.Enabled=values.palletGlow;palletBloom.Intensity=values.palletBloomIntensity;palletBloom.Size=values.palletBloomSize;palletBloom.Threshold=values.palletBloomThreshold end
end
local function processQueue(dt)
    appearanceClock+=dt or 0
    if appearanceClock>=2 then
        appearanceClock=0
        for part in pairs(appearance)do if not part.Parent then appearance[part]=nil;clearDecor(part)end end
        if pallet.enabled then
            for _,folder in ipairs(ownedFolders())do for _,object in ipairs(folder:GetDescendants())do
                if object:IsA("BasePart")and not appearance[object]and palletModel(object)then enqueue(object)end
            end end
        end
    end
    local last=math.min(#pending,queueIndex+119)
    for i=queueIndex,last do local part=pending[i];queued[part]=nil;applyPart(part)end
    queueIndex=last+1
    if queueIndex>#pending then table.clear(pending);queueIndex=1 end
end
table.insert(lifecycle,RunService.Heartbeat:Connect(processQueue))
table.insert(lifecycle,Workspace.DescendantAdded:Connect(function(object)
    if reflected.enabled or pallet.enabled then
        enqueue(object)
        if(object:IsA("Decal")or object:IsA("Texture"))and object.Name~="FunalityPalletImage"and object.Parent then enqueue(object.Parent)end
        if object:IsA("Model")or object:IsA("Folder")then for _,piece in ipairs(object:GetDescendants())do enqueue(piece)end end
    end
end))
table.insert(FunCleanup,function()
    reflected.enabled=false;pallet.enabled=false;imageVersion+=1
    for part,saved in pairs(appearance)do
        if part.Parent then for key,entry in pairs(saved)do pcall(function()if part[key]==entry.value then part[key]=entry.old end end)end end
    end
    for part in pairs(palletParts)do clearDecor(part)end
    table.clear(appearance);table.clear(pending);table.clear(queued)
end)
reflected.onStop=refreshAppearance
reflected:bindToggle(worldSection,function()refreshAppearance()end)
dropdown(worldSection,"Reflected material","reflectMaterial",{"Glass","SmoothPlastic","Metal","Foil"},"Glass",refreshAppearance)
number(worldSection,"World reflectance","reflection",0,1,.8,2,refreshAppearance)
number(worldSection,"World glass transparency","glassTransparency",0,.9,.15,2,refreshAppearance)
toggle(worldSection,"Reflect toys too","reflectToys",true,refreshAppearance)
toggle(worldSection,"World tint enabled","reflectTintEnabled",false,refreshAppearance)
color(worldSection,"World glass tint","reflectColor",Color3.fromRGB(210,225,255),refreshAppearance)
worldSection:AddParagraph({Name="Reflections",Content="Glass / metallic sky reflections, not real-time mirrors of players or buildings. Terrain and invisible control parts are preserved. Quality depends on Roblox graphics settings."})
pallet.onStop=function()imageVersion+=1;palletBloom=nil;refreshAppearance()end
pallet:bindToggle(palletSection,function()
    palletBloom=pallet:resource(Instance.new("BloomEffect"));palletBloom.Name="FunalityPalletBloom";palletBloom.Parent=Lighting
    refreshAppearance()
end)
dropdown(palletSection,"Pallet scope","palletScope",{"My pallets","All pallets"},"My pallets",refreshAppearance)
dropdown(palletSection,"Pallet material","palletMaterial",{"Wood","WoodPlanks","SmoothPlastic","Glass","Metal","Neon"},"WoodPlanks",refreshAppearance)
color(palletSection,"Pallet color","palletColor",Color3.new(1,1,1),refreshAppearance)
number(palletSection,"Pallet transparency","palletTransparency",0,1,0,2,refreshAppearance)
number(palletSection,"Pallet reflectance","palletReflection",0,1,0,2,refreshAppearance)
toggle(palletSection,"Pallet glow","palletGlow",false,refreshAppearance)
number(palletSection,"Pallet bloom intensity","palletBloomIntensity",0,5,.6,2,refreshAppearance)
number(palletSection,"Pallet bloom size","palletBloomSize",0,56,24,0,refreshAppearance)
number(palletSection,"Pallet bloom threshold","palletBloomThreshold",0,5,1,2,refreshAppearance)
dropdown(palletSection,"Pallet image faces","imageFaces",{"Top and bottom","All faces"},"Top and bottom",refreshAppearance)
toggle(palletSection,"Pallet tile image","imageTiled",false,refreshAppearance)
number(palletSection,"Pallet image tile size","tileSize",.5,50,10,1,refreshAppearance)
number(palletSection,"Pallet image transparency","imageTransparency",0,1,0,2,refreshAppearance)
color(palletSection,"Pallet image tint","imageColor",Color3.new(1,1,1),refreshAppearance)
local imageSource=""
local imageCache={}
local function loadImage(source)
    local text=source:match("^%s*(.-)%s*$")
    if text==""then return""end
    local id=text:match("^%d+$")or text:match("^rbxassetid://(%d+)$")or text:match("^https?://www%.roblox%.com/asset/%?id=(%d+)$")
        or text:match("^https?://www%.roblox%.com/library/(%d+)")or text:match("^https?://create%.roblox%.com/store/asset/(%d+)")
    if id then return"rbxassetid://"..id end
    local custom=filesystem("getcustomasset")or filesystem("getsynasset")
    assert(custom,"Local files and web photos require getcustomasset / getsynasset; use a Roblox image ID instead.")
    if not text:match("^https?://")then
        local exists=filesystem("isfile");assert(not exists or exists(text),"Image file was not found.")
        return custom(text)
    end
    if imageCache[text]then return imageCache[text]end
    local writer=filesystem("writefile");assert(writer,"Web photos require writefile.")
    local body=game:HttpGet(text)
    assert(type(body)=="string"and #body>8 and #body<=10*1024*1024,"Image response is empty or larger than 10 MB.")
    local ext=body:sub(1,8)=="\137PNG\13\10\26\10"and"png"or(body:sub(1,3)=="\255\216\255"and"jpg"or nil)
    assert(ext,"The URL must return a PNG or JPEG image directly, not a webpage.")
    local make=filesystem("makefolder");if make then pcall(make,"funality");pcall(make,"funality/images")end
    local hash=5381;for i=1,#text do hash=(hash*33+text:byte(i))%2147483647 end
    local path="funality/images/pallet_"..tostring(hash).."."..ext
    writer(path,body);local asset=custom(path);imageCache[text]=asset;return asset
end
local function applyImage()
    imageVersion+=1;local version=imageVersion;local source=imageSource
    task.spawn(function()
        if Unloaded or version~=imageVersion then return end
        local ok,result=pcall(loadImage,source)
        if Unloaded or version~=imageVersion then return end
        if ok then image=result;refreshAppearance()else notify("Pallet Custom",tostring(result))end
    end)
end
palletSection:AddTextbox({Name="Pallet image",Default="",Placeholder="Roblox image ID, local file, or direct PNG/JPEG URL",Finished=true,Callback=function(v)imageSource=tostring(v);applyImage()end})
palletSection:AddButton({Name="Reload pallet image",Callback=applyImage})
palletSection:AddButton({Name="Refresh visual objects",Callback=refreshAppearance})
palletSection:AddParagraph({Name="Pallet appearance",Content="Images can use a Roblox image ID, a local file, or a direct PNG/JPEG link with custom-asset support. This changes appearance only. Neon plus bloom adds glow; bloom also affects other bright areas of the view. Original materials, colors and transparency return on Stop."})
end
initializeVisual()
end
