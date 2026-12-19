const fs=require('fs');
const mock=fs.readFileSync('work/mock-json.luau','utf8')+'\n'+fs.readFileSync('work/mock-roblox.luau','utf8');
const boot=fs.readFileSync('work/startup.luau','utf8');
function fixture(name,source,checks){
  return 'do\nlocal function launch()\n'+boot.replace('-- MAIN_PAYLOAD','local FUNALITY_MAIN='+JSON.stringify(source))+'\nend\nlaunch()\n'+checks+'\nprint("PASS: '+name+'")\nend\n';
}
const panel='local gui=playerGui:FindFirstChild("FunalityStartup");assert(gui,"Startup status is missing")\nlocal message=gui:FindFirstChildWhichIsA("TextBox",true)\n';
let tests=fixture('native boot shows main errors and runs partial cleanup',
  'local boot=...;boot:stage("test initialization");boot.cleanup=function()boot.gui:SetAttribute("FixtureClean",true)end;error("INJECTED_START_FAILURE")',
  panel+'assert(message.Text:find("INJECTED_START_FAILURE",1,true)and message.Text:find("test initialization",1,true));assert(gui:GetAttribute("FixtureClean"));gui:Destroy()');
tests+='local savedCompiler=loadstring\nloadstring=function()return nil,"INJECTED_COMPILE_FAILURE"end\n';
tests+=fixture('native boot reports compile failure','',panel+'assert(message.Text:find("INJECTED_COMPILE_FAILURE",1,true));gui:Destroy()');
tests+='loadstring=false\n';
tests+=fixture('native boot reports missing compiler','',panel+'assert(message.Text:find("loadstring is unavailable",1,true));gui:Destroy()');
tests+='loadstring=savedCompiler\n';
tests+=fixture('native boot completes and cleans up its own status panel','local boot=...;boot:stage("test complete")',panel+'assert(message.Text=="Menu key: M");pump(60);assert(not gui.Parent)');
fs.writeFileSync('work/check-startup.luau',mock+'\n'+tests);
const library=fs.readFileSync('work/funality-Airflow.luau','utf8');
const setup=`
services.TextService={GetTextSize=function(_,text)return Vector2.new(#tostring(text)*7,18)end}
services.TweenService={Create=function(_,object,info,properties)
    local tween={Completed=signal()}
    function tween:Play()for key,value in pairs(properties)do object[key]=value end;self.Completed:Fire()end
    function tween:Cancel()end
    return tween
end}
services.RunService.RenderStepped=signal()
ColorSequence={new=function(...)return {...}end};ColorSequenceKeypoint={new=function(...)return {...}end}
NumberSequence={new=function(...)return {...}end};NumberSequenceKeypoint={new=function(...)return {...}end}
TweenInfo={new=function(...)return {...}end}
UDim2.new=function(xs,xo,ys,yo)return{X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}}end
UDim2.fromScale=function(x,y)return UDim2.new(x,0,y,0)end
UDim2.fromOffset=function(x,y)return UDim2.new(0,x,0,y)end
local createInstance=Instance.new
Instance.new=function(...)
    local object=createInstance(...)
    object.AbsoluteSize=Vector2.new(0,0);object.AbsolutePosition=Vector2.new(0,0)
    object.AbsoluteContentSize=Vector2.new(200,100)
    object.InputChanged=signal();object.InputEnded=signal();object.Changed=signal()
    object.Focused=signal();object.FocusLost=signal()
    return object
end
gethui=function()return nil end
protect_gui=function()error("GUI protection must not be required")end
`;
fs.writeFileSync('work/check-airflow-startup.luau',mock+'\n'+setup+'\nlocal function loadLibrary()\n'+library+'\nend\n'+`
local library=loadLibrary()
assert(library.ScreenGui.Parent==playerGui,"Real Airflow UI is unparented when gethui returns nil")
local window=library:Init({Name="startup-test",Keybind="M"})
assert(window.Root.Parent==playerGui and window.Toggle==true,"Real Airflow window is not attached or visible")
window:SetVisible(false);assert(window.Toggle==false)
window:SetVisible(true);assert(window.Toggle==true)
library:Unload()
assert(not window.Root.Parent and not library.ScreenGui.Parent,"Real Airflow left its GUI behind")
print("PASS: real Airflow initialization, PlayerGui parenting without gethui/protect_gui, optional blur failure, window toggling and unload.")
`);
const artifact=fs.readFileSync('outputs/funality.luau','utf8');
let main=artifact.slice(artifact.indexOf('-- funality:'),artifact.lastIndexOf('\n]======]'));
main=main.replace(/local compiled,compileError=loadstring\(BUNDLED_AIRFLOW,"funality.Airflow"\)[\s\S]*?local Unloaded=/,'local Airflow=actualLibrary\nlocal Unloaded=');
fs.writeFileSync('work/check-real-menu.luau',mock+'\n'+setup+'\nlocal function loadLibrary()\n'+library+'\nend\nlocal actualLibrary=loadLibrary()\nlocal function initializeMenu()\n'+main+'\nend\n'+`
initializeMenu()
local labels={}
for _,object in ipairs(playerGui:GetDescendants())do
    if object.Text then labels[object.Text]=true end
end
assert(labels.funality and labels.Menu and labels.Tail and labels.UFO and labels["Realistic Cat"]and not labels["Cat Mech"]and not labels["Player Animate"]and labels["Item Animate"]and labels.Centipede and not labels["Car Suit"],"Real Airflow did not create the feature menu")
local runtime=(getgenv or getfenv)().__FUNALITY_RUNTIME
assert(runtime and runtime.Unload,"Full menu initialization did not finish")
runtime.Unload()
print("PASS: full feature menu constructs using the real Airflow UI API, then unloads.")
`);

fs.writeFileSync('work/check-logo.luau',mock+'\nlocal RuntimeEnvironment=getfenv()\nlocal Unloaded=false\nlocal FunCleanup={}\nlocal Airflow={Config={}}\n'+fs.readFileSync('src/core/logo.luau','utf8')+'\n'+`
local downloads=0
function game:HttpGet(url,bypass)
    downloads+=1;assert(bypass and url:find("funality-logo-8175eb3b67a5.png",1,true))
    return string.char(137).."PNG"..string.char(13,10,26,10)..string.rep("x",551082)
end
getcustomasset=function(file)assert(mockFiles[file]and #mockFiles[file]==551090);return "rbxasset://"..file end
local gui=Instance.new("ScreenGui",world);local logo=Instance.new("ImageLabel",gui);logo.Image="rbxassetid://0"
local unrelated=Instance.new("ImageLabel",gui);unrelated.Image="rbxassetid://12345"
Airflow.ScreenGui=gui
local opts={Logo="rbxassetid://0"}
installFunalityLogo({Root=gui},opts);pump(5)
assert(downloads==1 and opts.Logo:find("rbxasset://",1,true)==1 and logo.Image==opts.Logo,"PNG logo did not register or update the UI")
assert(unrelated.Image=="rbxassetid://12345","Logo loader changed unrelated icons")
installFunalityLogo({Root=gui},opts);pump(5)
assert(downloads==1,"Valid PNG cache was downloaded again")
for _,cleanup in ipairs(FunCleanup)do cleanup()end
print("PASS: custom PNG logo download, cache, asset registration, header update and unrelated icons.")
`);
