
settings:AddButton({Name="Stop all features",Callback=function()
    for _,controller in ipairs(FunControllers)do controller:stop();controller:sync(false)end
end})
unloadScript=function()
    if Unloaded then return end
    Unloaded=true
    for _,controller in ipairs(FunControllers)do controller:stop()end
    for i=#FunCleanup,1,-1 do
        local ok,err=pcall(FunCleanup[i])
        if not ok then warn("funality cleanup: "..tostring(err))end
    end
    table.clear(FunCleanup)
    for _,connection in ipairs(lifecycle)do connection:Disconnect()end
    table.clear(lifecycle)
    table.clear(SharedState)
    if RuntimeEnvironment.__FUNALITY_RUNTIME==RuntimeIdentity then RuntimeEnvironment.__FUNALITY_RUNTIME=nil end
    local ok,err=pcall(function()Airflow:Unload()end)
    if not ok then warn("funality unload: "..tostring(err))end
end
RuntimeIdentity.Unload=unloadScript
RuntimeEnvironment.__FUNALITY_RUNTIME=RuntimeIdentity
if typeof(Airflow.ScreenGui)=="Instance"then
    table.insert(lifecycle,Airflow.ScreenGui.Destroying:Connect(unloadScript))
end
notify("funality","Car Suit, Cat Mech, Tail, UFO, Editor, Saturn and Configs are ready. Menu: M.")
