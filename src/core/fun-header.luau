-- funality: Airflow UI with Wings, Spider Legs, Mech Suit and Control All.
-- Airflow is bundled with scoped connection, task and UI cleanup.
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local RuntimeEnvironment=(type(getgenv)=="function"and getgenv())or getfenv()
local PreviousRuntime=RuntimeEnvironment.__FUNALITY_RUNTIME
if type(PreviousRuntime)=="table"and type(PreviousRuntime.Unload)=="function"then pcall(PreviousRuntime.Unload)end
local RuntimeIdentity={}
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local LocalPlayer=Players.LocalPlayer
assert(LocalPlayer,"Run funality on the client.")
if FunalityBoot then FunalityBoot:stage("loading Airflow")end
local compiled,compileError=loadstring(BUNDLED_AIRFLOW,"funality.Airflow")
assert(compiled,compileError)
local loaded,Airflow=pcall(compiled)
assert(loaded and type(Airflow)=="table","Airflow initialization failed: "..tostring(Airflow))
local Unloaded=false
local lifecycle={}
local FunControllers={}
local FunCleanup={}
local PointerState={editing=false,camera=false,changed=Instance.new("BindableEvent")}
table.insert(FunCleanup,function()PointerState.changed:Destroy()end)
local unloadScript
if FunalityBoot then
    FunalityBoot.cleanup=function()
        if unloadScript then unloadScript();return end
        Unloaded=true
        for _,controller in ipairs(FunControllers)do pcall(function()controller:stop()end)end
        for i=#FunCleanup,1,-1 do pcall(FunCleanup[i])end
        for _,connection in ipairs(lifecycle)do pcall(function()connection:Disconnect()end)end
        pcall(function()Airflow:Unload()end)
    end
    FunalityBoot:stage("creating menu")
end
-- LOGO_CORE
-- CONFIG_CORE
local windowOptions={Name="funality",Keybind="M",UnlockMouse=false,Logo="rbxassetid://0"}
Airflow.Config=Airflow.Config or{};Airflow.Config.Logo=windowOptions.Logo
local Window=Airflow:Init(windowOptions)
installFunalityLogo(Window,windowOptions)
if FunalityBoot then
    assert(Window and Window.Root and Window.Root.Parent,"Airflow returned an unparented window.")
    Window:SetVisible(true)
    FunalityBoot:stage("creating menu controls")
end
Window=Config:wrapWindow(Window)
local menu=Window:DrawTab({Name="Menu",Icon="settings"})
local settings=menu:AddSection({Name="Menu",Position="left"})
local info=menu:AddSection({Name="funality",Position="right"})
local function notify(title,message)
    if Unloaded then return end
    pcall(function()Airflow:Notify({Title=title,Content=tostring(message),Duration=7})end)
end
settings:AddToggle({Name="Resizable menu",Default=false,Callback=function(v)Window:SetResizable(v)end})
settings:AddKeybind({Name="Menu key",Default="M",Callback=function(v)Window:SetKeybind(v)end})
settings:AddButton({Name="Unload Script",Callback=function()if unloadScript then unloadScript()end end})
info:AddParagraph({Name="Features",Content="Menu key: M. Every feature has a Retry button. A failed or cancelled attempt releases its spawn lock and cleans up before retrying. Closing the menu fully releases the cursor. Unload stops all features and removes funality's UI and handlers."})
