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
-- A stalled initializer remains visible instead of looking like a successful run.
task.delay(12,function()
    if not FunalityBoot.finished and FunalityBoot.message and FunalityBoot.message.Parent then
        FunalityBoot.message.Text="Still waiting at: "..FunalityBoot.current.."\nThe main script has not finished starting."
    end
end)
FunalityBoot:stage("compiling main script")
local compiler=loadstring
if type(compiler)~="function"then FunalityBoot:fail("Client-side loadstring is unavailable in this environment.");return end
-- MAIN_PAYLOAD
local compiled,compileError=compiler(FUNALITY_MAIN,"funality.main")
if not compiled then FunalityBoot:fail(compileError);return end
local function trace(errorMessage)
    return debug and debug.traceback and debug.traceback(tostring(errorMessage),2)or tostring(errorMessage)
end
local started,startError=xpcall(function()return compiled(FunalityBoot)end,trace)
if not started then FunalityBoot:fail(startError);return end
FunalityBoot:complete()
