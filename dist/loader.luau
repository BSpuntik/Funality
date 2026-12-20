-- Native startup diagnostics are independent of Airflow and the main payload.
warn("[funality] Starting UI bootstrap")
local FunalityBoot={current="bootstrap",finished=false,failed=false}
local function startPanel()
    local players=game:GetService("Players")
    local deadline=os.clock()+10
    while not players.LocalPlayer and os.clock()<deadline do task.wait(.1)end
    local player=players.LocalPlayer
    assert(player,"LocalPlayer is unavailable. Run on a loaded client.")
    local playerGui=player:FindFirstChildOfClass("PlayerGui")or player:WaitForChild("PlayerGui",10)
    assert(playerGui,"PlayerGui is unavailable. Wait for the game to finish loading.")
    local previous=playerGui:FindFirstChild("FunalityStartup")
    if previous then previous:Destroy()end
    local gui=Instance.new("ScreenGui")
    gui.Name="FunalityStartup";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=20000
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Global;gui.Parent=playerGui
    FunalityBoot.gui=gui
    local panel=Instance.new("Frame",gui)
    panel.AnchorPoint=Vector2.new(.5,0);panel.Position=UDim2.fromScale(.5,.08)
    panel.Size=UDim2.new(.85,0,0,110);panel.BackgroundColor3=Color3.fromRGB(25,27,34);panel.BorderSizePixel=0
    local limit=Instance.new("UISizeConstraint",panel);limit.MaxSize=Vector2.new(700,360)
    local corner=Instance.new("UICorner",panel);corner.CornerRadius=UDim.new(0,8)
    local title=Instance.new("TextLabel",panel)
    title.Position=UDim2.fromOffset(14,8);title.Size=UDim2.new(1,-100,0,28)
    title.BackgroundTransparency=1;title.Text="funality - starting";title.TextColor3=Color3.fromRGB(210,190,255)
    title.TextSize=19;title.Font=Enum.Font.GothamBold;title.TextXAlignment=Enum.TextXAlignment.Left
    local message=Instance.new("TextBox",panel)
    message.Position=UDim2.fromOffset(14,42);message.Size=UDim2.new(1,-28,1,-52)
    message.BackgroundTransparency=1;message.TextColor3=Color3.fromRGB(240,240,245)
    message.TextSize=14;message.Font=Enum.Font.Code;message.TextWrapped=true;message.MultiLine=true
    message.ClearTextOnFocus=false;message.TextEditable=false
    message.TextXAlignment=Enum.TextXAlignment.Left;message.TextYAlignment=Enum.TextYAlignment.Top
    message.Text="Loading..."
    local close=Instance.new("TextButton",panel)
    close.Position=UDim2.new(1,-42,0,8);close.Size=UDim2.fromOffset(32,28)
    close.Text="X";close.TextColor3=Color3.fromRGB(245,245,245);close.BackgroundColor3=Color3.fromRGB(65,65,75)
    local closeConnection
    closeConnection=close.MouseButton1Click:Connect(function()closeConnection:Disconnect();gui:Destroy()end)
    gui.Destroying:Once(function()if closeConnection then closeConnection:Disconnect()end end)
    FunalityBoot.panel=panel;FunalityBoot.title=title;FunalityBoot.message=message
end
function FunalityBoot:stage(name)
    self.current=name
    warn("[funality] "..name)
    if self.message and self.message.Parent then self.message.Text="Loading: "..name end
end
function FunalityBoot:fail(message)
    if self.failed then return end
    self.failed=true;self.finished=true
    local text="Stage: "..self.current.."\n"..tostring(message)
    warn("[funality] STARTUP FAILED\n"..text)
    if self.cleanup then pcall(self.cleanup)end
    if self.panel and self.panel.Parent then
        self.panel.Size=UDim2.new(.85,0,0,300)
        self.title.Text="funality - startup failed"
        self.title.TextColor3=Color3.fromRGB(255,140,130)
        self.message.Text=text
        local copy=Instance.new("TextButton",self.panel)
        copy.Position=UDim2.new(1,-120,0,8);copy.Size=UDim2.fromOffset(70,28)
        copy.Text="Copy";copy.BackgroundColor3=Color3.fromRGB(65,65,75);copy.TextColor3=Color3.fromRGB(245,245,245)
        local connection
        connection=copy.MouseButton1Click:Connect(function()
            if type(setclipboard)=="function"then
                local ok=pcall(setclipboard,text);copy.Text=ok and"Copied"or"Select text"
            else copy.Text="Select text"end
        end)
        self.gui.Destroying:Once(function()connection:Disconnect()end)
    end
end
function FunalityBoot:complete()
    self.finished=true;self.cleanup=nil
    warn("[funality] Ready. Menu key: M")
    if self.title and self.title.Parent then self.title.Text="funality - ready";self.message.Text="Menu key: M"end
    local gui=self.gui
    task.delay(2,function()if gui and gui.Parent then gui:Destroy()end end)
end
local ok,err=pcall(startPanel)
if not ok then FunalityBoot:fail(err);return end

task.delay(20,function()if not FunalityBoot.finished then FunalityBoot:fail("Loading timed out at: "..FunalityBoot.current..". Check the executor HTTP connection and retry.")end end)
local loaderOK,loaderError=xpcall(function()
-- funality loader: resolve a branch once, then download an immutable commit.
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local http=game:GetService("HttpService")
local revision="main"
local fallbackQuery=""
FunalityBoot:stage("resolving GitHub revision")
local nonce=http:GenerateGUID(false)
local resolved,metadata=pcall(function()
    return http:JSONDecode(game:HttpGet("https://api.github.com/repos/BSpuntik/Funality/commits/main?funality="..nonce,true))
end)
if resolved and type(metadata)=="table"and type(metadata.sha)=="string"and #metadata.sha==40 and metadata.sha:match("^%x+$")then
    if FunalityBoot.failed then return end
revision=metadata.sha
else
    local reason=type(metadata)=="table"and tostring(metadata.message or "Missing commit SHA")or tostring(metadata)
    warn("[funality] GitHub API unavailable: "..reason..". Downloading the branch directly.")
    FunalityBoot:stage("downloading branch directly (GitHub API unavailable)")
    fallbackQuery="?funality="..nonce
end
local url="https://raw.githubusercontent.com/BSpuntik/Funality/"..revision.."/dist/funality.luau"..fallbackQuery
FunalityBoot:stage("downloading script")
local ok,source=pcall(function()return game:HttpGet(url,true)end)
if not ok or type(source)~="string"or #source<100 then error("funality download failed: "..tostring(source),0)end
if FunalityBoot.failed then return end
warn("[funality] GitHub revision: "..revision)
FunalityBoot:stage("compiling downloaded script")
local run,err=loadstring(source,"funality.github."..revision:sub(1,8))
assert(run,"funality compilation failed: "..tostring(err))
FunalityBoot:stage("starting downloaded script")
return run()

end,function(err)return tostring(err)end)
if not loaderOK then FunalityBoot:fail(loaderError)elseif not FunalityBoot.failed then FunalityBoot:complete()end
