-- Custom PNG identity, loaded asynchronously so branding cannot block startup.
local function installFunalityLogo(window,options)
    local placeholder="rbxassetid://0"
    local file="funality/assets/funality-logo-8175eb3b67a5.png"
    local url="https://raw.githubusercontent.com/BSpuntik/Funality/main/assets/funality-logo-8175eb3b67a5.png"
    local function capability(name)
        local value=RuntimeEnvironment[name]or getfenv()[name]
        return type(value)=="function"and value or nil
    end
    local asset=capability("getcustomasset")or capability("getsynasset")
    local writer,reader,exists=capability("writefile"),capability("readfile"),capability("isfile")
    if not asset then warn("funality logo: this executor needs getcustomasset or getsynasset to display the supplied PNG.");return end
    local function valid(bytes)return type(bytes)=="string"and #bytes==551090 and bytes:sub(1,8)=="\137PNG\r\n\26\n"end
    local done=false
    local worker=task.spawn(function()
        local ok,result=pcall(function()
            local cached=false
            if reader and(not exists or exists(file))then local read,bytes=pcall(reader,file);cached=read and valid(bytes)end
            if not cached then
                assert(writer,"writefile is unavailable for custom PNG loading.")
                local bytes=game:HttpGet(url,true)
                assert(valid(bytes),"Logo response is not the expected PNG.")
                if Unloaded then return end
                local make=capability("makefolder")
                if make then pcall(make,"funality");pcall(make,"funality/assets")end
                writer(file,bytes)
            end
            if Unloaded then return end
            local image=asset(file)
            assert(type(image)=="string"and #image>0,"Custom asset registration returned no image.")
            options.Logo=image
            Airflow.Config=Airflow.Config or{};Airflow.Config.Logo=image
            for _,gui in ipairs({window.Root,Airflow.ScreenGui})do
                if gui and gui.Parent then for _,object in ipairs(gui:GetDescendants())do
                    if(object:IsA("ImageLabel")or object:IsA("ImageButton"))and object.Image==placeholder then object.Image=image;object.ScaleType=Enum.ScaleType.Fit end
                end end
            end
            return image
        end)
        done=true
        if not ok and not Unloaded then warn("funality logo: "..tostring(result))end
    end)
    local timeout=task.delay(10,function()
        if not done then pcall(task.cancel,worker);done=true;if not Unloaded then warn("funality logo: download timed out; menu remains usable.")end end
    end)
    table.insert(FunCleanup,function()
        done=true
        pcall(task.cancel,worker);pcall(task.cancel,timeout)
    end)
end
