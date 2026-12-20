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
local FUNALITY_MAIN=[======[
local FunalityBoot=...
--[[
MIT License

Copyright (c) 2025 4lpaca

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

]]
local BUNDLED_AIRFLOW=[====[

local FunalityLife={dead=false,connections={},instances={},threads={},tweens={}}
local RealTask=task
local RealInstance=Instance
local function FunalityConnect(signal,callback)
    local connection=signal:Connect(function(...)
        if FunalityLife.dead then return end
        local thread=coroutine.running()
        FunalityLife.threads[thread]=true
        local results=table.pack(pcall(callback,...))
        FunalityLife.threads[thread]=nil
        if not results[1] then
            if not FunalityLife.dead then warn("funality UI: "..tostring(results[2]))end
            return
        end
        return table.unpack(results,2,results.n)
    end)
    if FunalityLife.dead then connection:Disconnect()else table.insert(FunalityLife.connections,connection)end
    return connection
end
local Instance={new=function(...)
    local object=RealInstance.new(...)
    if FunalityLife.dead then object:Destroy()else table.insert(FunalityLife.instances,object)end
    return object
end}
local function scopedTask(method,...)
    if FunalityLife.dead then return end
    local thread=RealTask[method](...)
    if thread and coroutine.status(thread)~="dead"then FunalityLife.threads[thread]=true end
    return thread
end
local task=setmetatable({
    spawn=function(...)return scopedTask("spawn",...)end,
    defer=function(...)return scopedTask("defer",...)end,
    delay=function(...)return scopedTask("delay",...)end,
},{__index=RealTask})
--[[
    		Airflow Interface

    Author: 4lpaca
    License: MIT
    Github: https://github.com/4lpaca-pin/Airflow
--]]

-- Type --
export type GlobalConfig = {
	Name: string,
	Callback: (... any) -> any,
	Default : boolean & string & number & {string&any} & Enum.KeyCode,
	Min : number,
	Max : number,
	Round : number,
	Type : string,
	Content : string,
	Values : {string},
	Multi : boolean,
	Position : string,
	Numeric : boolean,
	Finished : boolean,
	Placeholder : string,
	ValueTexts : {
		[number]:string
	}
};

export type Elements = {
	AddLabel : (self, name) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self, Value: boolean) -> nil,
		Destroy : (self) -> nil,
	},
	AddButton : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self, Value: boolean) -> nil,
		Destroy : (self) -> nil,
		Fire : (... any) -> any,
	},
	AddToggle : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self, Value: boolean) -> nil,
		Destroy : (self) -> nil,
		SetValue : (self,Value : boolean) -> any,
		AutomaticVisible : (self , config : {
			Target : boolean ,
			Elements : {Elements}
		}) -> RBXScriptSignal,
	},
	AddSlider : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self, Value: boolean) -> nil,
		Destroy : (self) -> nil,
		SetValue : (self,Value : number) -> any,
	},
	AddKeybind : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self , Value: boolean) -> nil,
		Destroy : (self) -> nil,
		SetValue : (self ,Value : string & Enum.KeyCode) -> any,
	},
	AddTextbox : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		Visible : (self , Value: boolean) -> nil,
		Destroy : (self) -> nil,
		SetValue : (self ,Value : string) -> any,
	},
	AddColorPicker : (self,config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		SetValue : (self, Value: Color3) -> nil,
		Visible : (self , Value: boolean) -> nil,
		Destroy : (self) -> nil,
	},
	AddParagraph : (self,config : GlobalConfig) -> {
		EditName : (self, Value: string) -> nil,
		EditContent : (self, Value: string) -> nil,
		Visible : (self , Value: boolean) -> nil,
		Destroy : (self) -> nil,
	},
	AddDropdown : (self, config : GlobalConfig) -> {
		Edit : (self, Value: string) -> nil,
		SetValues : (self , Value: {string}) -> nil,
		SetDefault : (self , Value: {string} & string) -> nil,
		Visible : (self , Value: boolean) -> nil,
		Destroy : (self) -> nil,
	},
};

export type Tab = {
	Left : Elements,
	Right : Elements,
	AddSection : (self , GlobalConfig) -> Elements,
	Disabled : boolean,
	Disable : (self, Value: boolean , Reason : string & nil) -> any,
};

export type KeyValue = {
	Visible : (self , Value: boolean) -> any,
	SetKey : (self , Value: string) -> any,
	SetValue : (self , Value: string) -> any,
}

export type LoaderVersion = {
	Name : string,
	Status : string,
	LastUpdate : number | string,
	LoadScript : string | (any) -> any,
};


export type Loader = {
	Name : string,
	Icon : string,
	Hightlight : Color3,
	DrawGame : (loader_game : LoaderGame) -> {
		DrawVersion : (loader_version : LoaderVersion) -> LoaderVersion,
	},
};

export type LoaderGame = {
	Name : string,
	Logo : string,
	Description : string,
	DrawVersion : (loader_version : LoaderVersion) -> nil,
};

-- Exploit Environment --
cloneref = cloneref or function(i) return i; end;
cloenfunction = cloenfunction or function(...) return ...; end;
hookfunction = hookfunction or function(a,b) return a; end;
getgenv = getgenv or getfenv;
protect_gui = protect_gui or protectgui or (syn and syn.protect_gui) or function() end;

-- Services --
local TextService = game:GetService('TextService');
local RealTweenService=game:GetService('TweenService')
local TweenService={Create=function(_, ...)
    local tween=RealTweenService:Create(...)
    if FunalityLife.dead then tween:Cancel()else FunalityLife.tweens[tween]=true end
    FunalityConnect(tween.Completed,function()FunalityLife.tweens[tween]=nil end)
    return tween
end}
local RunService = game:GetService('RunService');
local Players = game:GetService('Players');
local UserInputService = game:GetService('UserInputService');
local Client = Players.LocalPlayer;
local Mouse = Client:GetMouse();
local CurrentCamera = workspace.CurrentCamera;
local AirflowUI = Instance.new("ScreenGui");
local CoreGui=Client:FindFirstChildOfClass("PlayerGui")or Client:WaitForChild("PlayerGui",10)
assert(CoreGui,"PlayerGui is unavailable; wait for the character to load and retry.");

do
	AirflowUI.Name = "AirflowUI";
	AirflowUI.Parent = CoreGui;
	AirflowUI.ResetOnSpawn = false;
	AirflowUI.ZIndexBehavior = Enum.ZIndexBehavior.Global;
	AirflowUI.IgnoreGuiInset = true;

	
end;

-- Airflow --
local Airflow = {
	Version = "1.2",
	ScreenGui = AirflowUI,
	Config = {
		Scale = UDim2.new(0.1, 515, 0.1, (UserInputService.TouchEnabled and 345) or 395),
		Hightlight = Color3.fromRGB(163, 128, 216),
		Logo = "http://www.roblox.com/asset/?id=118752982916680",
		Keybind = "Delete",
		Resizable = false,
		UnlockMouse = false,
		IconSize = 20,
	},
	FileManager = {},
	Features = {},
	Lucide = {
		["lucide-accessibility"] = "rbxassetid://10709751939",
		["lucide-activity"] = "rbxassetid://10709752035",
		["lucide-air-vent"] = "rbxassetid://10709752131",
		["lucide-airplay"] = "rbxassetid://10709752254",
		["lucide-alarm-check"] = "rbxassetid://10709752405",
		["lucide-alarm-clock"] = "rbxassetid://10709752630",
		["lucide-alarm-clock-off"] = "rbxassetid://10709752508",
		["lucide-alarm-minus"] = "rbxassetid://10709752732",
		["lucide-alarm-plus"] = "rbxassetid://10709752825",
		["lucide-album"] = "rbxassetid://10709752906",
		["lucide-alert-circle"] = "rbxassetid://10709752996",
		["lucide-alert-octagon"] = "rbxassetid://10709753064",
		["lucide-alert-triangle"] = "rbxassetid://10709753149",
		["lucide-align-center"] = "rbxassetid://10709753570",
		["lucide-align-center-horizontal"] = "rbxassetid://10709753272",
		["lucide-align-center-vertical"] = "rbxassetid://10709753421",
		["lucide-align-end-horizontal"] = "rbxassetid://10709753692",
		["lucide-align-end-vertical"] = "rbxassetid://10709753808",
		["lucide-align-horizontal-distribute-center"] = "rbxassetid://10747779791",
		["lucide-align-horizontal-distribute-end"] = "rbxassetid://10747784534",
		["lucide-align-horizontal-distribute-start"] = "rbxassetid://10709754118",
		["lucide-align-horizontal-justify-center"] = "rbxassetid://10709754204",
		["lucide-align-horizontal-justify-end"] = "rbxassetid://10709754317",
		["lucide-align-horizontal-justify-start"] = "rbxassetid://10709754436",
		["lucide-align-horizontal-space-around"] = "rbxassetid://10709754590",
		["lucide-align-horizontal-space-between"] = "rbxassetid://10709754749",
		["lucide-align-justify"] = "rbxassetid://10709759610",
		["lucide-align-left"] = "rbxassetid://10709759764",
		["lucide-align-right"] = "rbxassetid://10709759895",
		["lucide-align-start-horizontal"] = "rbxassetid://10709760051",
		["lucide-align-start-vertical"] = "rbxassetid://10709760244",
		["lucide-align-vertical-distribute-center"] = "rbxassetid://10709760351",
		["lucide-align-vertical-distribute-end"] = "rbxassetid://10709760434",
		["lucide-align-vertical-distribute-start"] = "rbxassetid://10709760612",
		["lucide-align-vertical-justify-center"] = "rbxassetid://10709760814",
		["lucide-align-vertical-justify-end"] = "rbxassetid://10709761003",
		["lucide-align-vertical-justify-start"] = "rbxassetid://10709761176",
		["lucide-align-vertical-space-around"] = "rbxassetid://10709761324",
		["lucide-align-vertical-space-between"] = "rbxassetid://10709761434",
		["lucide-anchor"] = "rbxassetid://10709761530",
		["lucide-angry"] = "rbxassetid://10709761629",
		["lucide-annoyed"] = "rbxassetid://10709761722",
		["lucide-aperture"] = "rbxassetid://10709761813",
		["lucide-apple"] = "rbxassetid://10709761889",
		["lucide-archive"] = "rbxassetid://10709762233",
		["lucide-archive-restore"] = "rbxassetid://10709762058",
		["lucide-armchair"] = "rbxassetid://10709762327",
		["lucide-arrow-big-down"] = "rbxassetid://10747796644",
		["lucide-arrow-big-left"] = "rbxassetid://10709762574",
		["lucide-arrow-big-right"] = "rbxassetid://10709762727",
		["lucide-arrow-big-up"] = "rbxassetid://10709762879",
		["lucide-arrow-down"] = "rbxassetid://10709767827",
		["lucide-arrow-down-circle"] = "rbxassetid://10709763034",
		["lucide-arrow-down-left"] = "rbxassetid://10709767656",
		["lucide-arrow-down-right"] = "rbxassetid://10709767750",
		["lucide-arrow-left"] = "rbxassetid://10709768114",
		["lucide-arrow-left-circle"] = "rbxassetid://10709767936",
		["lucide-arrow-left-right"] = "rbxassetid://10709768019",
		["lucide-arrow-right"] = "rbxassetid://10709768347",
		["lucide-arrow-right-circle"] = "rbxassetid://10709768226",
		["lucide-arrow-up"] = "rbxassetid://10709768939",
		["lucide-arrow-up-circle"] = "rbxassetid://10709768432",
		["lucide-arrow-up-down"] = "rbxassetid://10709768538",
		["lucide-arrow-up-left"] = "rbxassetid://10709768661",
		["lucide-arrow-up-right"] = "rbxassetid://10709768787",
		["lucide-asterisk"] = "rbxassetid://10709769095",
		["lucide-at-sign"] = "rbxassetid://10709769286",
		["lucide-award"] = "rbxassetid://10709769406",
		["lucide-axe"] = "rbxassetid://10709769508",
		["lucide-axis-3d"] = "rbxassetid://10709769598",
		["lucide-baby"] = "rbxassetid://10709769732",
		["lucide-backpack"] = "rbxassetid://10709769841",
		["lucide-baggage-claim"] = "rbxassetid://10709769935",
		["lucide-banana"] = "rbxassetid://10709770005",
		["lucide-banknote"] = "rbxassetid://10709770178",
		["lucide-bar-chart"] = "rbxassetid://10709773755",
		["lucide-bar-chart-2"] = "rbxassetid://10709770317",
		["lucide-bar-chart-3"] = "rbxassetid://10709770431",
		["lucide-bar-chart-4"] = "rbxassetid://10709770560",
		["lucide-bar-chart-horizontal"] = "rbxassetid://10709773669",
		["lucide-barcode"] = "rbxassetid://10747360675",
		["lucide-baseline"] = "rbxassetid://10709773863",
		["lucide-bath"] = "rbxassetid://10709773963",
		["lucide-battery"] = "rbxassetid://10709774640",
		["lucide-battery-charging"] = "rbxassetid://10709774068",
		["lucide-battery-full"] = "rbxassetid://10709774206",
		["lucide-battery-low"] = "rbxassetid://10709774370",
		["lucide-battery-medium"] = "rbxassetid://10709774513",
		["lucide-beaker"] = "rbxassetid://10709774756",
		["lucide-bed"] = "rbxassetid://10709775036",
		["lucide-bed-double"] = "rbxassetid://10709774864",
		["lucide-bed-single"] = "rbxassetid://10709774968",
		["lucide-beer"] = "rbxassetid://10709775167",
		["lucide-bell"] = "rbxassetid://10709775704",
		["lucide-bell-minus"] = "rbxassetid://10709775241",
		["lucide-bell-off"] = "rbxassetid://10709775320",
		["lucide-bell-plus"] = "rbxassetid://10709775448",
		["lucide-bell-ring"] = "rbxassetid://10709775560",
		["lucide-bike"] = "rbxassetid://10709775894",
		["lucide-binary"] = "rbxassetid://10709776050",
		["lucide-bitcoin"] = "rbxassetid://10709776126",
		["lucide-bluetooth"] = "rbxassetid://10709776655",
		["lucide-bluetooth-connected"] = "rbxassetid://10709776240",
		["lucide-bluetooth-off"] = "rbxassetid://10709776344",
		["lucide-bluetooth-searching"] = "rbxassetid://10709776501",
		["lucide-bold"] = "rbxassetid://10747813908",
		["lucide-bomb"] = "rbxassetid://10709781460",
		["lucide-bone"] = "rbxassetid://10709781605",
		["lucide-book"] = "rbxassetid://10709781824",
		["lucide-book-open"] = "rbxassetid://10709781717",
		["lucide-bookmark"] = "rbxassetid://10709782154",
		["lucide-bookmark-minus"] = "rbxassetid://10709781919",
		["lucide-bookmark-plus"] = "rbxassetid://10709782044",
		["lucide-bot"] = "rbxassetid://10709782230",
		["lucide-box"] = "rbxassetid://10709782497",
		["lucide-box-select"] = "rbxassetid://10709782342",
		["lucide-boxes"] = "rbxassetid://10709782582",
		["lucide-briefcase"] = "rbxassetid://10709782662",
		["lucide-brush"] = "rbxassetid://10709782758",
		["lucide-bug"] = "rbxassetid://10709782845",
		["lucide-building"] = "rbxassetid://10709783051",
		["lucide-building-2"] = "rbxassetid://10709782939",
		["lucide-bus"] = "rbxassetid://10709783137",
		["lucide-cake"] = "rbxassetid://10709783217",
		["lucide-calculator"] = "rbxassetid://10709783311",
		["lucide-calendar"] = "rbxassetid://10709789505",
		["lucide-calendar-check"] = "rbxassetid://10709783474",
		["lucide-calendar-check-2"] = "rbxassetid://10709783392",
		["lucide-calendar-clock"] = "rbxassetid://10709783577",
		["lucide-calendar-days"] = "rbxassetid://10709783673",
		["lucide-calendar-heart"] = "rbxassetid://10709783835",
		["lucide-calendar-minus"] = "rbxassetid://10709783959",
		["lucide-calendar-off"] = "rbxassetid://10709788784",
		["lucide-calendar-plus"] = "rbxassetid://10709788937",
		["lucide-calendar-range"] = "rbxassetid://10709789053",
		["lucide-calendar-search"] = "rbxassetid://10709789200",
		["lucide-calendar-x"] = "rbxassetid://10709789407",
		["lucide-calendar-x-2"] = "rbxassetid://10709789329",
		["lucide-camera"] = "rbxassetid://10709789686",
		["lucide-camera-off"] = "rbxassetid://10747822677",
		["lucide-car"] = "rbxassetid://10709789810",
		["lucide-carrot"] = "rbxassetid://10709789960",
		["lucide-cast"] = "rbxassetid://10709790097",
		["lucide-charge"] = "rbxassetid://10709790202",
		["lucide-check"] = "rbxassetid://10709790644",
		["lucide-check-circle"] = "rbxassetid://10709790387",
		["lucide-check-circle-2"] = "rbxassetid://10709790298",
		["lucide-check-square"] = "rbxassetid://10709790537",
		["lucide-chef-hat"] = "rbxassetid://10709790757",
		["lucide-cherry"] = "rbxassetid://10709790875",
		["lucide-chevron-down"] = "rbxassetid://10709790948",
		["lucide-chevron-first"] = "rbxassetid://10709791015",
		["lucide-chevron-last"] = "rbxassetid://10709791130",
		["lucide-chevron-left"] = "rbxassetid://10709791281",
		["lucide-chevron-right"] = "rbxassetid://10709791437",
		["lucide-chevron-up"] = "rbxassetid://10709791523",
		["lucide-chevrons-down"] = "rbxassetid://10709796864",
		["lucide-chevrons-down-up"] = "rbxassetid://10709791632",
		["lucide-chevrons-left"] = "rbxassetid://10709797151",
		["lucide-chevrons-left-right"] = "rbxassetid://10709797006",
		["lucide-chevrons-right"] = "rbxassetid://10709797382",
		["lucide-chevrons-right-left"] = "rbxassetid://10709797274",
		["lucide-chevrons-up"] = "rbxassetid://10709797622",
		["lucide-chevrons-up-down"] = "rbxassetid://10709797508",
		["lucide-chrome"] = "rbxassetid://10709797725",
		["lucide-circle"] = "rbxassetid://10709798174",
		["lucide-circle-dot"] = "rbxassetid://10709797837",
		["lucide-circle-ellipsis"] = "rbxassetid://10709797985",
		["lucide-circle-slashed"] = "rbxassetid://10709798100",
		["lucide-citrus"] = "rbxassetid://10709798276",
		["lucide-clapperboard"] = "rbxassetid://10709798350",
		["lucide-clipboard"] = "rbxassetid://10709799288",
		["lucide-clipboard-check"] = "rbxassetid://10709798443",
		["lucide-clipboard-copy"] = "rbxassetid://10709798574",
		["lucide-clipboard-edit"] = "rbxassetid://10709798682",
		["lucide-clipboard-list"] = "rbxassetid://10709798792",
		["lucide-clipboard-signature"] = "rbxassetid://10709798890",
		["lucide-clipboard-type"] = "rbxassetid://10709798999",
		["lucide-clipboard-x"] = "rbxassetid://10709799124",
		["lucide-clock"] = "rbxassetid://10709805144",
		["lucide-clock-1"] = "rbxassetid://10709799535",
		["lucide-clock-10"] = "rbxassetid://10709799718",
		["lucide-clock-11"] = "rbxassetid://10709799818",
		["lucide-clock-12"] = "rbxassetid://10709799962",
		["lucide-clock-2"] = "rbxassetid://10709803876",
		["lucide-clock-3"] = "rbxassetid://10709803989",
		["lucide-clock-4"] = "rbxassetid://10709804164",
		["lucide-clock-5"] = "rbxassetid://10709804291",
		["lucide-clock-6"] = "rbxassetid://10709804435",
		["lucide-clock-7"] = "rbxassetid://10709804599",
		["lucide-clock-8"] = "rbxassetid://10709804784",
		["lucide-clock-9"] = "rbxassetid://10709804996",
		["lucide-cloud"] = "rbxassetid://10709806740",
		["lucide-cloud-cog"] = "rbxassetid://10709805262",
		["lucide-cloud-drizzle"] = "rbxassetid://10709805371",
		["lucide-cloud-fog"] = "rbxassetid://10709805477",
		["lucide-cloud-hail"] = "rbxassetid://10709805596",
		["lucide-cloud-lightning"] = "rbxassetid://10709805727",
		["lucide-cloud-moon"] = "rbxassetid://10709805942",
		["lucide-cloud-moon-rain"] = "rbxassetid://10709805838",
		["lucide-cloud-off"] = "rbxassetid://10709806060",
		["lucide-cloud-rain"] = "rbxassetid://10709806277",
		["lucide-cloud-rain-wind"] = "rbxassetid://10709806166",
		["lucide-cloud-snow"] = "rbxassetid://10709806374",
		["lucide-cloud-sun"] = "rbxassetid://10709806631",
		["lucide-cloud-sun-rain"] = "rbxassetid://10709806475",
		["lucide-cloudy"] = "rbxassetid://10709806859",
		["lucide-clover"] = "rbxassetid://10709806995",
		["lucide-code"] = "rbxassetid://10709810463",
		["lucide-code-2"] = "rbxassetid://10709807111",
		["lucide-codepen"] = "rbxassetid://10709810534",
		["lucide-codesandbox"] = "rbxassetid://10709810676",
		["lucide-coffee"] = "rbxassetid://10709810814",
		["lucide-cog"] = "rbxassetid://10709810948",
		["lucide-coins"] = "rbxassetid://10709811110",
		["lucide-columns"] = "rbxassetid://10709811261",
		["lucide-command"] = "rbxassetid://10709811365",
		["lucide-compass"] = "rbxassetid://10709811445",
		["lucide-component"] = "rbxassetid://10709811595",
		["lucide-concierge-bell"] = "rbxassetid://10709811706",
		["lucide-connection"] = "rbxassetid://10747361219",
		["lucide-contact"] = "rbxassetid://10709811834",
		["lucide-contrast"] = "rbxassetid://10709811939",
		["lucide-cookie"] = "rbxassetid://10709812067",
		["lucide-copy"] = "rbxassetid://10709812159",
		["lucide-copyleft"] = "rbxassetid://10709812251",
		["lucide-copyright"] = "rbxassetid://10709812311",
		["lucide-corner-down-left"] = "rbxassetid://10709812396",
		["lucide-corner-down-right"] = "rbxassetid://10709812485",
		["lucide-corner-left-down"] = "rbxassetid://10709812632",
		["lucide-corner-left-up"] = "rbxassetid://10709812784",
		["lucide-corner-right-down"] = "rbxassetid://10709812939",
		["lucide-corner-right-up"] = "rbxassetid://10709813094",
		["lucide-corner-up-left"] = "rbxassetid://10709813185",
		["lucide-corner-up-right"] = "rbxassetid://10709813281",
		["lucide-cpu"] = "rbxassetid://10709813383",
		["lucide-croissant"] = "rbxassetid://10709818125",
		["lucide-crop"] = "rbxassetid://10709818245",
		["lucide-cross"] = "rbxassetid://10709818399",
		["lucide-crosshair"] = "rbxassetid://10709818534",
		["lucide-crown"] = "rbxassetid://10709818626",
		["lucide-cup-soda"] = "rbxassetid://10709818763",
		["lucide-curly-braces"] = "rbxassetid://10709818847",
		["lucide-currency"] = "rbxassetid://10709818931",
		["lucide-database"] = "rbxassetid://10709818996",
		["lucide-delete"] = "rbxassetid://10709819059",
		["lucide-diamond"] = "rbxassetid://10709819149",
		["lucide-dice-1"] = "rbxassetid://10709819266",
		["lucide-dice-2"] = "rbxassetid://10709819361",
		["lucide-dice-3"] = "rbxassetid://10709819508",
		["lucide-dice-4"] = "rbxassetid://10709819670",
		["lucide-dice-5"] = "rbxassetid://10709819801",
		["lucide-dice-6"] = "rbxassetid://10709819896",
		["lucide-dices"] = "rbxassetid://10723343321",
		["lucide-diff"] = "rbxassetid://10723343416",
		["lucide-disc"] = "rbxassetid://10723343537",
		["lucide-divide"] = "rbxassetid://10723343805",
		["lucide-divide-circle"] = "rbxassetid://10723343636",
		["lucide-divide-square"] = "rbxassetid://10723343737",
		["lucide-dollar-sign"] = "rbxassetid://10723343958",
		["lucide-download"] = "rbxassetid://10723344270",
		["lucide-download-cloud"] = "rbxassetid://10723344088",
		["lucide-droplet"] = "rbxassetid://10723344432",
		["lucide-droplets"] = "rbxassetid://10734883356",
		["lucide-drumstick"] = "rbxassetid://10723344737",
		["lucide-edit"] = "rbxassetid://10734883598",
		["lucide-edit-2"] = "rbxassetid://10723344885",
		["lucide-edit-3"] = "rbxassetid://10723345088",
		["lucide-egg"] = "rbxassetid://10723345518",
		["lucide-egg-fried"] = "rbxassetid://10723345347",
		["lucide-electricity"] = "rbxassetid://10723345749",
		["lucide-electricity-off"] = "rbxassetid://10723345643",
		["lucide-equal"] = "rbxassetid://10723345990",
		["lucide-equal-not"] = "rbxassetid://10723345866",
		["lucide-eraser"] = "rbxassetid://10723346158",
		["lucide-euro"] = "rbxassetid://10723346372",
		["lucide-expand"] = "rbxassetid://10723346553",
		["lucide-external-link"] = "rbxassetid://10723346684",
		["lucide-eye"] = "rbxassetid://10723346959",
		["lucide-eye-off"] = "rbxassetid://10723346871",
		["lucide-factory"] = "rbxassetid://10723347051",
		["lucide-fan"] = "rbxassetid://10723354359",
		["lucide-fast-forward"] = "rbxassetid://10723354521",
		["lucide-feather"] = "rbxassetid://10723354671",
		["lucide-figma"] = "rbxassetid://10723354801",
		["lucide-file"] = "rbxassetid://10723374641",
		["lucide-file-archive"] = "rbxassetid://10723354921",
		["lucide-file-audio"] = "rbxassetid://10723355148",
		["lucide-file-audio-2"] = "rbxassetid://10723355026",
		["lucide-file-axis-3d"] = "rbxassetid://10723355272",
		["lucide-file-badge"] = "rbxassetid://10723355622",
		["lucide-file-badge-2"] = "rbxassetid://10723355451",
		["lucide-file-bar-chart"] = "rbxassetid://10723355887",
		["lucide-file-bar-chart-2"] = "rbxassetid://10723355746",
		["lucide-file-box"] = "rbxassetid://10723355989",
		["lucide-file-check"] = "rbxassetid://10723356210",
		["lucide-file-check-2"] = "rbxassetid://10723356100",
		["lucide-file-clock"] = "rbxassetid://10723356329",
		["lucide-file-code"] = "rbxassetid://10723356507",
		["lucide-file-cog"] = "rbxassetid://10723356830",
		["lucide-file-cog-2"] = "rbxassetid://10723356676",
		["lucide-file-diff"] = "rbxassetid://10723357039",
		["lucide-file-digit"] = "rbxassetid://10723357151",
		["lucide-file-down"] = "rbxassetid://10723357322",
		["lucide-file-edit"] = "rbxassetid://10723357495",
		["lucide-file-heart"] = "rbxassetid://10723357637",
		["lucide-file-image"] = "rbxassetid://10723357790",
		["lucide-file-input"] = "rbxassetid://10723357933",
		["lucide-file-json"] = "rbxassetid://10723364435",
		["lucide-file-json-2"] = "rbxassetid://10723364361",
		["lucide-file-key"] = "rbxassetid://10723364605",
		["lucide-file-key-2"] = "rbxassetid://10723364515",
		["lucide-file-line-chart"] = "rbxassetid://10723364725",
		["lucide-file-lock"] = "rbxassetid://10723364957",
		["lucide-file-lock-2"] = "rbxassetid://10723364861",
		["lucide-file-minus"] = "rbxassetid://10723365254",
		["lucide-file-minus-2"] = "rbxassetid://10723365086",
		["lucide-file-output"] = "rbxassetid://10723365457",
		["lucide-file-pie-chart"] = "rbxassetid://10723365598",
		["lucide-file-plus"] = "rbxassetid://10723365877",
		["lucide-file-plus-2"] = "rbxassetid://10723365766",
		["lucide-file-question"] = "rbxassetid://10723365987",
		["lucide-file-scan"] = "rbxassetid://10723366167",
		["lucide-file-search"] = "rbxassetid://10723366550",
		["lucide-file-search-2"] = "rbxassetid://10723366340",
		["lucide-file-signature"] = "rbxassetid://10723366741",
		["lucide-file-spreadsheet"] = "rbxassetid://10723366962",
		["lucide-file-symlink"] = "rbxassetid://10723367098",
		["lucide-file-terminal"] = "rbxassetid://10723367244",
		["lucide-file-text"] = "rbxassetid://10723367380",
		["lucide-file-type"] = "rbxassetid://10723367606",
		["lucide-file-type-2"] = "rbxassetid://10723367509",
		["lucide-file-up"] = "rbxassetid://10723367734",
		["lucide-file-video"] = "rbxassetid://10723373884",
		["lucide-file-video-2"] = "rbxassetid://10723367834",
		["lucide-file-volume"] = "rbxassetid://10723374172",
		["lucide-file-volume-2"] = "rbxassetid://10723374030",
		["lucide-file-warning"] = "rbxassetid://10723374276",
		["lucide-file-x"] = "rbxassetid://10723374544",
		["lucide-file-x-2"] = "rbxassetid://10723374378",
		["lucide-files"] = "rbxassetid://10723374759",
		["lucide-film"] = "rbxassetid://10723374981",
		["lucide-filter"] = "rbxassetid://10723375128",
		["lucide-fingerprint"] = "rbxassetid://10723375250",
		["lucide-flag"] = "rbxassetid://10723375890",
		["lucide-flag-off"] = "rbxassetid://10723375443",
		["lucide-flag-triangle-left"] = "rbxassetid://10723375608",
		["lucide-flag-triangle-right"] = "rbxassetid://10723375727",
		["lucide-flame"] = "rbxassetid://10723376114",
		["lucide-flashlight"] = "rbxassetid://10723376471",
		["lucide-flashlight-off"] = "rbxassetid://10723376365",
		["lucide-flask-conical"] = "rbxassetid://10734883986",
		["lucide-flask-round"] = "rbxassetid://10723376614",
		["lucide-flip-horizontal"] = "rbxassetid://10723376884",
		["lucide-flip-horizontal-2"] = "rbxassetid://10723376745",
		["lucide-flip-vertical"] = "rbxassetid://10723377138",
		["lucide-flip-vertical-2"] = "rbxassetid://10723377026",
		["lucide-flower"] = "rbxassetid://10747830374",
		["lucide-flower-2"] = "rbxassetid://10723377305",
		["lucide-focus"] = "rbxassetid://10723377537",
		["lucide-folder"] = "rbxassetid://10723387563",
		["lucide-folder-archive"] = "rbxassetid://10723384478",
		["lucide-folder-check"] = "rbxassetid://10723384605",
		["lucide-folder-clock"] = "rbxassetid://10723384731",
		["lucide-folder-closed"] = "rbxassetid://10723384893",
		["lucide-folder-cog"] = "rbxassetid://10723385213",
		["lucide-folder-cog-2"] = "rbxassetid://10723385036",
		["lucide-folder-down"] = "rbxassetid://10723385338",
		["lucide-folder-edit"] = "rbxassetid://10723385445",
		["lucide-folder-heart"] = "rbxassetid://10723385545",
		["lucide-folder-input"] = "rbxassetid://10723385721",
		["lucide-folder-key"] = "rbxassetid://10723385848",
		["lucide-folder-lock"] = "rbxassetid://10723386005",
		["lucide-folder-minus"] = "rbxassetid://10723386127",
		["lucide-folder-open"] = "rbxassetid://10723386277",
		["lucide-folder-output"] = "rbxassetid://10723386386",
		["lucide-folder-plus"] = "rbxassetid://10723386531",
		["lucide-folder-search"] = "rbxassetid://10723386787",
		["lucide-folder-search-2"] = "rbxassetid://10723386674",
		["lucide-folder-symlink"] = "rbxassetid://10723386930",
		["lucide-folder-tree"] = "rbxassetid://10723387085",
		["lucide-folder-up"] = "rbxassetid://10723387265",
		["lucide-folder-x"] = "rbxassetid://10723387448",
		["lucide-folders"] = "rbxassetid://10723387721",
		["lucide-form-input"] = "rbxassetid://10723387841",
		["lucide-forward"] = "rbxassetid://10723388016",
		["lucide-frame"] = "rbxassetid://10723394389",
		["lucide-framer"] = "rbxassetid://10723394565",
		["lucide-frown"] = "rbxassetid://10723394681",
		["lucide-fuel"] = "rbxassetid://10723394846",
		["lucide-function-square"] = "rbxassetid://10723395041",
		["lucide-gamepad"] = "rbxassetid://10723395457",
		["lucide-gamepad-2"] = "rbxassetid://10723395215",
		["lucide-gauge"] = "rbxassetid://10723395708",
		["lucide-gavel"] = "rbxassetid://10723395896",
		["lucide-gem"] = "rbxassetid://10723396000",
		["lucide-ghost"] = "rbxassetid://10723396107",
		["lucide-gift"] = "rbxassetid://10723396402",
		["lucide-gift-card"] = "rbxassetid://10723396225",
		["lucide-git-branch"] = "rbxassetid://10723396676",
		["lucide-git-branch-plus"] = "rbxassetid://10723396542",
		["lucide-git-commit"] = "rbxassetid://10723396812",
		["lucide-git-compare"] = "rbxassetid://10723396954",
		["lucide-git-fork"] = "rbxassetid://10723397049",
		["lucide-git-merge"] = "rbxassetid://10723397165",
		["lucide-git-pull-request"] = "rbxassetid://10723397431",
		["lucide-git-pull-request-closed"] = "rbxassetid://10723397268",
		["lucide-git-pull-request-draft"] = "rbxassetid://10734884302",
		["lucide-glass"] = "rbxassetid://10723397788",
		["lucide-glass-2"] = "rbxassetid://10723397529",
		["lucide-glass-water"] = "rbxassetid://10723397678",
		["lucide-glasses"] = "rbxassetid://10723397895",
		["lucide-globe"] = "rbxassetid://10723404337",
		["lucide-globe-2"] = "rbxassetid://10723398002",
		["lucide-grab"] = "rbxassetid://10723404472",
		["lucide-graduation-cap"] = "rbxassetid://10723404691",
		["lucide-grape"] = "rbxassetid://10723404822",
		["lucide-grid"] = "rbxassetid://10723404936",
		["lucide-grip-horizontal"] = "rbxassetid://10723405089",
		["lucide-grip-vertical"] = "rbxassetid://10723405236",
		["lucide-hammer"] = "rbxassetid://10723405360",
		["lucide-hand"] = "rbxassetid://10723405649",
		["lucide-hand-metal"] = "rbxassetid://10723405508",
		["lucide-hard-drive"] = "rbxassetid://10723405749",
		["lucide-hard-hat"] = "rbxassetid://10723405859",
		["lucide-hash"] = "rbxassetid://10723405975",
		["lucide-haze"] = "rbxassetid://10723406078",
		["lucide-headphones"] = "rbxassetid://10723406165",
		["lucide-heart"] = "rbxassetid://10723406885",
		["lucide-heart-crack"] = "rbxassetid://10723406299",
		["lucide-heart-handshake"] = "rbxassetid://10723406480",
		["lucide-heart-off"] = "rbxassetid://10723406662",
		["lucide-heart-pulse"] = "rbxassetid://10723406795",
		["lucide-help-circle"] = "rbxassetid://10723406988",
		["lucide-hexagon"] = "rbxassetid://10723407092",
		["lucide-highlighter"] = "rbxassetid://10723407192",
		["lucide-history"] = "rbxassetid://10723407335",
		["lucide-home"] = "rbxassetid://10723407389",
		["lucide-hourglass"] = "rbxassetid://10723407498",
		["lucide-ice-cream"] = "rbxassetid://10723414308",
		["lucide-image"] = "rbxassetid://10723415040",
		["lucide-image-minus"] = "rbxassetid://10723414487",
		["lucide-image-off"] = "rbxassetid://10723414677",
		["lucide-image-plus"] = "rbxassetid://10723414827",
		["lucide-import"] = "rbxassetid://10723415205",
		["lucide-inbox"] = "rbxassetid://10723415335",
		["lucide-indent"] = "rbxassetid://10723415494",
		["lucide-indian-rupee"] = "rbxassetid://10723415642",
		["lucide-infinity"] = "rbxassetid://10723415766",
		["lucide-info"] = "rbxassetid://10723415903",
		["lucide-inspect"] = "rbxassetid://10723416057",
		["lucide-italic"] = "rbxassetid://10723416195",
		["lucide-japanese-yen"] = "rbxassetid://10723416363",
		["lucide-joystick"] = "rbxassetid://10723416527",
		["lucide-key"] = "rbxassetid://10723416652",
		["lucide-keyboard"] = "rbxassetid://10723416765",
		["lucide-lamp"] = "rbxassetid://10723417513",
		["lucide-lamp-ceiling"] = "rbxassetid://10723416922",
		["lucide-lamp-desk"] = "rbxassetid://10723417016",
		["lucide-lamp-floor"] = "rbxassetid://10723417131",
		["lucide-lamp-wall-down"] = "rbxassetid://10723417240",
		["lucide-lamp-wall-up"] = "rbxassetid://10723417356",
		["lucide-landmark"] = "rbxassetid://10723417608",
		["lucide-languages"] = "rbxassetid://10723417703",
		["lucide-laptop"] = "rbxassetid://10723423881",
		["lucide-laptop-2"] = "rbxassetid://10723417797",
		["lucide-lasso"] = "rbxassetid://10723424235",
		["lucide-lasso-select"] = "rbxassetid://10723424058",
		["lucide-laugh"] = "rbxassetid://10723424372",
		["lucide-layers"] = "rbxassetid://10723424505",
		["lucide-layout"] = "rbxassetid://10723425376",
		["lucide-layout-dashboard"] = "rbxassetid://10723424646",
		["lucide-layout-grid"] = "rbxassetid://10723424838",
		["lucide-layout-list"] = "rbxassetid://10723424963",
		["lucide-layout-template"] = "rbxassetid://10723425187",
		["lucide-leaf"] = "rbxassetid://10723425539",
		["lucide-library"] = "rbxassetid://10723425615",
		["lucide-life-buoy"] = "rbxassetid://10723425685",
		["lucide-lightbulb"] = "rbxassetid://10723425852",
		["lucide-lightbulb-off"] = "rbxassetid://10723425762",
		["lucide-line-chart"] = "rbxassetid://10723426393",
		["lucide-link"] = "rbxassetid://10723426722",
		["lucide-link-2"] = "rbxassetid://10723426595",
		["lucide-link-2-off"] = "rbxassetid://10723426513",
		["lucide-list"] = "rbxassetid://10723433811",
		["lucide-list-checks"] = "rbxassetid://10734884548",
		["lucide-list-end"] = "rbxassetid://10723426886",
		["lucide-list-minus"] = "rbxassetid://10723426986",
		["lucide-list-music"] = "rbxassetid://10723427081",
		["lucide-list-ordered"] = "rbxassetid://10723427199",
		["lucide-list-plus"] = "rbxassetid://10723427334",
		["lucide-list-start"] = "rbxassetid://10723427494",
		["lucide-list-video"] = "rbxassetid://10723427619",
		["lucide-list-x"] = "rbxassetid://10723433655",
		["lucide-loader"] = "rbxassetid://10723434070",
		["lucide-loader-2"] = "rbxassetid://10723433935",
		["lucide-locate"] = "rbxassetid://10723434557",
		["lucide-locate-fixed"] = "rbxassetid://10723434236",
		["lucide-locate-off"] = "rbxassetid://10723434379",
		["lucide-lock"] = "rbxassetid://10723434711",
		["lucide-log-in"] = "rbxassetid://10723434830",
		["lucide-log-out"] = "rbxassetid://10723434906",
		["lucide-luggage"] = "rbxassetid://10723434993",
		["lucide-magnet"] = "rbxassetid://10723435069",
		["lucide-mail"] = "rbxassetid://10734885430",
		["lucide-mail-check"] = "rbxassetid://10723435182",
		["lucide-mail-minus"] = "rbxassetid://10723435261",
		["lucide-mail-open"] = "rbxassetid://10723435342",
		["lucide-mail-plus"] = "rbxassetid://10723435443",
		["lucide-mail-question"] = "rbxassetid://10723435515",
		["lucide-mail-search"] = "rbxassetid://10734884739",
		["lucide-mail-warning"] = "rbxassetid://10734885015",
		["lucide-mail-x"] = "rbxassetid://10734885247",
		["lucide-mails"] = "rbxassetid://10734885614",
		["lucide-map"] = "rbxassetid://10734886202",
		["lucide-map-pin"] = "rbxassetid://10734886004",
		["lucide-map-pin-off"] = "rbxassetid://10734885803",
		["lucide-maximize"] = "rbxassetid://10734886735",
		["lucide-maximize-2"] = "rbxassetid://10734886496",
		["lucide-medal"] = "rbxassetid://10734887072",
		["lucide-megaphone"] = "rbxassetid://10734887454",
		["lucide-megaphone-off"] = "rbxassetid://10734887311",
		["lucide-meh"] = "rbxassetid://10734887603",
		["lucide-menu"] = "rbxassetid://10734887784",
		["lucide-message-circle"] = "rbxassetid://10734888000",
		["lucide-message-square"] = "rbxassetid://10734888228",
		["lucide-mic"] = "rbxassetid://10734888864",
		["lucide-mic-2"] = "rbxassetid://10734888430",
		["lucide-mic-off"] = "rbxassetid://10734888646",
		["lucide-microscope"] = "rbxassetid://10734889106",
		["lucide-microwave"] = "rbxassetid://10734895076",
		["lucide-milestone"] = "rbxassetid://10734895310",
		["lucide-minimize"] = "rbxassetid://10734895698",
		["lucide-minimize-2"] = "rbxassetid://10734895530",
		["lucide-minus"] = "rbxassetid://10734896206",
		["lucide-minus-circle"] = "rbxassetid://10734895856",
		["lucide-minus-square"] = "rbxassetid://10734896029",
		["lucide-monitor"] = "rbxassetid://10734896881",
		["lucide-monitor-off"] = "rbxassetid://10734896360",
		["lucide-monitor-speaker"] = "rbxassetid://10734896512",
		["lucide-moon"] = "rbxassetid://10734897102",
		["lucide-more-horizontal"] = "rbxassetid://10734897250",
		["lucide-more-vertical"] = "rbxassetid://10734897387",
		["lucide-mountain"] = "rbxassetid://10734897956",
		["lucide-mountain-snow"] = "rbxassetid://10734897665",
		["lucide-mouse"] = "rbxassetid://10734898592",
		["lucide-mouse-pointer"] = "rbxassetid://10734898476",
		["lucide-mouse-pointer-2"] = "rbxassetid://10734898194",
		["lucide-mouse-pointer-click"] = "rbxassetid://10734898355",
		["lucide-move"] = "rbxassetid://10734900011",
		["lucide-move-3d"] = "rbxassetid://10734898756",
		["lucide-move-diagonal"] = "rbxassetid://10734899164",
		["lucide-move-diagonal-2"] = "rbxassetid://10734898934",
		["lucide-move-horizontal"] = "rbxassetid://10734899414",
		["lucide-move-vertical"] = "rbxassetid://10734899821",
		["lucide-music"] = "rbxassetid://10734905958",
		["lucide-music-2"] = "rbxassetid://10734900215",
		["lucide-music-3"] = "rbxassetid://10734905665",
		["lucide-music-4"] = "rbxassetid://10734905823",
		["lucide-navigation"] = "rbxassetid://10734906744",
		["lucide-navigation-2"] = "rbxassetid://10734906332",
		["lucide-navigation-2-off"] = "rbxassetid://10734906144",
		["lucide-navigation-off"] = "rbxassetid://10734906580",
		["lucide-network"] = "rbxassetid://10734906975",
		["lucide-newspaper"] = "rbxassetid://10734907168",
		["lucide-octagon"] = "rbxassetid://10734907361",
		["lucide-option"] = "rbxassetid://10734907649",
		["lucide-outdent"] = "rbxassetid://10734907933",
		["lucide-package"] = "rbxassetid://10734909540",
		["lucide-package-2"] = "rbxassetid://10734908151",
		["lucide-package-check"] = "rbxassetid://10734908384",
		["lucide-package-minus"] = "rbxassetid://10734908626",
		["lucide-package-open"] = "rbxassetid://10734908793",
		["lucide-package-plus"] = "rbxassetid://10734909016",
		["lucide-package-search"] = "rbxassetid://10734909196",
		["lucide-package-x"] = "rbxassetid://10734909375",
		["lucide-paint-bucket"] = "rbxassetid://10734909847",
		["lucide-paintbrush"] = "rbxassetid://10734910187",
		["lucide-paintbrush-2"] = "rbxassetid://10734910030",
		["lucide-palette"] = "rbxassetid://10734910430",
		["lucide-palmtree"] = "rbxassetid://10734910680",
		["lucide-paperclip"] = "rbxassetid://10734910927",
		["lucide-party-popper"] = "rbxassetid://10734918735",
		["lucide-pause"] = "rbxassetid://10734919336",
		["lucide-pause-circle"] = "rbxassetid://10735024209",
		["lucide-pause-octagon"] = "rbxassetid://10734919143",
		["lucide-pen-tool"] = "rbxassetid://10734919503",
		["lucide-pencil"] = "rbxassetid://10734919691",
		["lucide-percent"] = "rbxassetid://10734919919",
		["lucide-person-standing"] = "rbxassetid://10734920149",
		["lucide-phone"] = "rbxassetid://10734921524",
		["lucide-phone-call"] = "rbxassetid://10734920305",
		["lucide-phone-forwarded"] = "rbxassetid://10734920508",
		["lucide-phone-incoming"] = "rbxassetid://10734920694",
		["lucide-phone-missed"] = "rbxassetid://10734920845",
		["lucide-phone-off"] = "rbxassetid://10734921077",
		["lucide-phone-outgoing"] = "rbxassetid://10734921288",
		["lucide-pie-chart"] = "rbxassetid://10734921727",
		["lucide-piggy-bank"] = "rbxassetid://10734921935",
		["lucide-pin"] = "rbxassetid://10734922324",
		["lucide-pin-off"] = "rbxassetid://10734922180",
		["lucide-pipette"] = "rbxassetid://10734922497",
		["lucide-pizza"] = "rbxassetid://10734922774",
		["lucide-plane"] = "rbxassetid://10734922971",
		["lucide-play"] = "rbxassetid://10734923549",
		["lucide-play-circle"] = "rbxassetid://10734923214",
		["lucide-plus"] = "rbxassetid://10734924532",
		["lucide-plus-circle"] = "rbxassetid://10734923868",
		["lucide-plus-square"] = "rbxassetid://10734924219",
		["lucide-podcast"] = "rbxassetid://10734929553",
		["lucide-pointer"] = "rbxassetid://10734929723",
		["lucide-pound-sterling"] = "rbxassetid://10734929981",
		["lucide-power"] = "rbxassetid://10734930466",
		["lucide-power-off"] = "rbxassetid://10734930257",
		["lucide-printer"] = "rbxassetid://10734930632",
		["lucide-puzzle"] = "rbxassetid://10734930886",
		["lucide-quote"] = "rbxassetid://10734931234",
		["lucide-radio"] = "rbxassetid://10734931596",
		["lucide-radio-receiver"] = "rbxassetid://10734931402",
		["lucide-rectangle-horizontal"] = "rbxassetid://10734931777",
		["lucide-rectangle-vertical"] = "rbxassetid://10734932081",
		["lucide-recycle"] = "rbxassetid://10734932295",
		["lucide-redo"] = "rbxassetid://10734932822",
		["lucide-redo-2"] = "rbxassetid://10734932586",
		["lucide-refresh-ccw"] = "rbxassetid://10734933056",
		["lucide-refresh-cw"] = "rbxassetid://10734933222",
		["lucide-refrigerator"] = "rbxassetid://10734933465",
		["lucide-regex"] = "rbxassetid://10734933655",
		["lucide-repeat"] = "rbxassetid://10734933966",
		["lucide-repeat-1"] = "rbxassetid://10734933826",
		["lucide-reply"] = "rbxassetid://10734934252",
		["lucide-reply-all"] = "rbxassetid://10734934132",
		["lucide-rewind"] = "rbxassetid://10734934347",
		["lucide-rocket"] = "rbxassetid://10734934585",
		["lucide-rocking-chair"] = "rbxassetid://10734939942",
		["lucide-rotate-3d"] = "rbxassetid://10734940107",
		["lucide-rotate-ccw"] = "rbxassetid://10734940376",
		["lucide-rotate-cw"] = "rbxassetid://10734940654",
		["lucide-rss"] = "rbxassetid://10734940825",
		["lucide-ruler"] = "rbxassetid://10734941018",
		["lucide-russian-ruble"] = "rbxassetid://10734941199",
		["lucide-sailboat"] = "rbxassetid://10734941354",
		["lucide-save"] = "rbxassetid://10734941499",
		["lucide-scale"] = "rbxassetid://10734941912",
		["lucide-scale-3d"] = "rbxassetid://10734941739",
		["lucide-scaling"] = "rbxassetid://10734942072",
		["lucide-scan"] = "rbxassetid://10734942565",
		["lucide-scan-face"] = "rbxassetid://10734942198",
		["lucide-scan-line"] = "rbxassetid://10734942351",
		["lucide-scissors"] = "rbxassetid://10734942778",
		["lucide-screen-share"] = "rbxassetid://10734943193",
		["lucide-screen-share-off"] = "rbxassetid://10734942967",
		["lucide-scroll"] = "rbxassetid://10734943448",
		["lucide-search"] = "rbxassetid://10734943674",
		["lucide-send"] = "rbxassetid://10734943902",
		["lucide-separator-horizontal"] = "rbxassetid://10734944115",
		["lucide-separator-vertical"] = "rbxassetid://10734944326",
		["lucide-server"] = "rbxassetid://10734949856",
		["lucide-server-cog"] = "rbxassetid://10734944444",
		["lucide-server-crash"] = "rbxassetid://10734944554",
		["lucide-server-off"] = "rbxassetid://10734944668",
		["lucide-settings"] = "rbxassetid://10734950309",
		["lucide-settings-2"] = "rbxassetid://10734950020",
		["lucide-share"] = "rbxassetid://10734950813",
		["lucide-share-2"] = "rbxassetid://10734950553",
		["lucide-sheet"] = "rbxassetid://10734951038",
		["lucide-shield"] = "rbxassetid://10734951847",
		["lucide-shield-alert"] = "rbxassetid://10734951173",
		["lucide-shield-check"] = "rbxassetid://10734951367",
		["lucide-shield-close"] = "rbxassetid://10734951535",
		["lucide-shield-off"] = "rbxassetid://10734951684",
		["lucide-shirt"] = "rbxassetid://10734952036",
		["lucide-shopping-bag"] = "rbxassetid://10734952273",
		["lucide-shopping-cart"] = "rbxassetid://10734952479",
		["lucide-shovel"] = "rbxassetid://10734952773",
		["lucide-shower-head"] = "rbxassetid://10734952942",
		["lucide-shrink"] = "rbxassetid://10734953073",
		["lucide-shrub"] = "rbxassetid://10734953241",
		["lucide-shuffle"] = "rbxassetid://10734953451",
		["lucide-sidebar"] = "rbxassetid://10734954301",
		["lucide-sidebar-close"] = "rbxassetid://10734953715",
		["lucide-sidebar-open"] = "rbxassetid://10734954000",
		["lucide-sigma"] = "rbxassetid://10734954538",
		["lucide-signal"] = "rbxassetid://10734961133",
		["lucide-signal-high"] = "rbxassetid://10734954807",
		["lucide-signal-low"] = "rbxassetid://10734955080",
		["lucide-signal-medium"] = "rbxassetid://10734955336",
		["lucide-signal-zero"] = "rbxassetid://10734960878",
		["lucide-siren"] = "rbxassetid://10734961284",
		["lucide-skip-back"] = "rbxassetid://10734961526",
		["lucide-skip-forward"] = "rbxassetid://10734961809",
		["lucide-skull"] = "rbxassetid://10734962068",
		["lucide-slack"] = "rbxassetid://10734962339",
		["lucide-slash"] = "rbxassetid://10734962600",
		["lucide-slice"] = "rbxassetid://10734963024",
		["lucide-sliders"] = "rbxassetid://10734963400",
		["lucide-sliders-horizontal"] = "rbxassetid://10734963191",
		["lucide-smartphone"] = "rbxassetid://10734963940",
		["lucide-smartphone-charging"] = "rbxassetid://10734963671",
		["lucide-smile"] = "rbxassetid://10734964441",
		["lucide-smile-plus"] = "rbxassetid://10734964188",
		["lucide-snowflake"] = "rbxassetid://10734964600",
		["lucide-sofa"] = "rbxassetid://10734964852",
		["lucide-sort-asc"] = "rbxassetid://10734965115",
		["lucide-sort-desc"] = "rbxassetid://10734965287",
		["lucide-speaker"] = "rbxassetid://10734965419",
		["lucide-sprout"] = "rbxassetid://10734965572",
		["lucide-square"] = "rbxassetid://10734965702",
		["lucide-star"] = "rbxassetid://10734966248",
		["lucide-star-half"] = "rbxassetid://10734965897",
		["lucide-star-off"] = "rbxassetid://10734966097",
		["lucide-stethoscope"] = "rbxassetid://10734966384",
		["lucide-sticker"] = "rbxassetid://10734972234",
		["lucide-sticky-note"] = "rbxassetid://10734972463",
		["lucide-stop-circle"] = "rbxassetid://10734972621",
		["lucide-stretch-horizontal"] = "rbxassetid://10734972862",
		["lucide-stretch-vertical"] = "rbxassetid://10734973130",
		["lucide-strikethrough"] = "rbxassetid://10734973290",
		["lucide-subscript"] = "rbxassetid://10734973457",
		["lucide-sun"] = "rbxassetid://10734974297",
		["lucide-sun-dim"] = "rbxassetid://10734973645",
		["lucide-sun-medium"] = "rbxassetid://10734973778",
		["lucide-sun-moon"] = "rbxassetid://10734973999",
		["lucide-sun-snow"] = "rbxassetid://10734974130",
		["lucide-sunrise"] = "rbxassetid://10734974522",
		["lucide-sunset"] = "rbxassetid://10734974689",
		["lucide-superscript"] = "rbxassetid://10734974850",
		["lucide-swiss-franc"] = "rbxassetid://10734975024",
		["lucide-switch-camera"] = "rbxassetid://10734975214",
		["lucide-sword"] = "rbxassetid://10734975486",
		["lucide-swords"] = "rbxassetid://10734975692",
		["lucide-syringe"] = "rbxassetid://10734975932",
		["lucide-table"] = "rbxassetid://10734976230",
		["lucide-table-2"] = "rbxassetid://10734976097",
		["lucide-tablet"] = "rbxassetid://10734976394",
		["lucide-tag"] = "rbxassetid://10734976528",
		["lucide-tags"] = "rbxassetid://10734976739",
		["lucide-target"] = "rbxassetid://10734977012",
		["lucide-tent"] = "rbxassetid://10734981750",
		["lucide-terminal"] = "rbxassetid://10734982144",
		["lucide-terminal-square"] = "rbxassetid://10734981995",
		["lucide-text-cursor"] = "rbxassetid://10734982395",
		["lucide-text-cursor-input"] = "rbxassetid://10734982297",
		["lucide-thermometer"] = "rbxassetid://10734983134",
		["lucide-thermometer-snowflake"] = "rbxassetid://10734982571",
		["lucide-thermometer-sun"] = "rbxassetid://10734982771",
		["lucide-thumbs-down"] = "rbxassetid://10734983359",
		["lucide-thumbs-up"] = "rbxassetid://10734983629",
		["lucide-ticket"] = "rbxassetid://10734983868",
		["lucide-timer"] = "rbxassetid://10734984606",
		["lucide-timer-off"] = "rbxassetid://10734984138",
		["lucide-timer-reset"] = "rbxassetid://10734984355",
		["lucide-toggle-left"] = "rbxassetid://10734984834",
		["lucide-toggle-right"] = "rbxassetid://10734985040",
		["lucide-tornado"] = "rbxassetid://10734985247",
		["lucide-toy-brick"] = "rbxassetid://10747361919",
		["lucide-train"] = "rbxassetid://10747362105",
		["lucide-trash"] = "rbxassetid://10747362393",
		["lucide-trash-2"] = "rbxassetid://10747362241",
		["lucide-tree-deciduous"] = "rbxassetid://10747362534",
		["lucide-tree-pine"] = "rbxassetid://10747362748",
		["lucide-trees"] = "rbxassetid://10747363016",
		["lucide-trending-down"] = "rbxassetid://10747363205",
		["lucide-trending-up"] = "rbxassetid://10747363465",
		["lucide-triangle"] = "rbxassetid://10747363621",
		["lucide-trophy"] = "rbxassetid://10747363809",
		["lucide-truck"] = "rbxassetid://10747364031",
		["lucide-tv"] = "rbxassetid://10747364593",
		["lucide-tv-2"] = "rbxassetid://10747364302",
		["lucide-type"] = "rbxassetid://10747364761",
		["lucide-umbrella"] = "rbxassetid://10747364971",
		["lucide-underline"] = "rbxassetid://10747365191",
		["lucide-undo"] = "rbxassetid://10747365484",
		["lucide-undo-2"] = "rbxassetid://10747365359",
		["lucide-unlink"] = "rbxassetid://10747365771",
		["lucide-unlink-2"] = "rbxassetid://10747397871",
		["lucide-unlock"] = "rbxassetid://10747366027",
		["lucide-upload"] = "rbxassetid://10747366434",
		["lucide-upload-cloud"] = "rbxassetid://10747366266",
		["lucide-usb"] = "rbxassetid://10747366606",
		["lucide-user"] = "rbxassetid://10747373176",
		["lucide-user-check"] = "rbxassetid://10747371901",
		["lucide-user-cog"] = "rbxassetid://10747372167",
		["lucide-user-minus"] = "rbxassetid://10747372346",
		["lucide-user-plus"] = "rbxassetid://10747372702",
		["lucide-user-x"] = "rbxassetid://10747372992",
		["lucide-users"] = "rbxassetid://10747373426",
		["lucide-utensils"] = "rbxassetid://10747373821",
		["lucide-utensils-crossed"] = "rbxassetid://10747373629",
		["lucide-venetian-mask"] = "rbxassetid://10747374003",
		["lucide-verified"] = "rbxassetid://10747374131",
		["lucide-vibrate"] = "rbxassetid://10747374489",
		["lucide-vibrate-off"] = "rbxassetid://10747374269",
		["lucide-video"] = "rbxassetid://10747374938",
		["lucide-video-off"] = "rbxassetid://10747374721",
		["lucide-view"] = "rbxassetid://10747375132",
		["lucide-voicemail"] = "rbxassetid://10747375281",
		["lucide-volume"] = "rbxassetid://10747376008",
		["lucide-volume-1"] = "rbxassetid://10747375450",
		["lucide-volume-2"] = "rbxassetid://10747375679",
		["lucide-volume-x"] = "rbxassetid://10747375880",
		["lucide-wallet"] = "rbxassetid://10747376205",
		["lucide-wand"] = "rbxassetid://10747376565",
		["lucide-wand-2"] = "rbxassetid://10747376349",
		["lucide-watch"] = "rbxassetid://10747376722",
		["lucide-waves"] = "rbxassetid://10747376931",
		["lucide-webcam"] = "rbxassetid://10747381992",
		["lucide-wifi"] = "rbxassetid://10747382504",
		["lucide-wifi-off"] = "rbxassetid://10747382268",
		["lucide-wind"] = "rbxassetid://10747382750",
		["lucide-wrap-text"] = "rbxassetid://10747383065",
		["lucide-wrench"] = "rbxassetid://10747383470",
		["lucide-x"] = "rbxassetid://10747384394",
		["lucide-x-circle"] = "rbxassetid://10747383819",
		["lucide-x-octagon"] = "rbxassetid://10747384037",
		["lucide-x-square"] = "rbxassetid://10747384217",
		["lucide-zoom-in"] = "rbxassetid://10747384552",
		["lucide-zoom-out"] = "rbxassetid://10747384679",
	},
};



-- File Manager --
do

	local SetBlock = function(element , type , value)
		if type == "Keybind" then
			element:SetValue(value);
		elseif type == "Toggle" then
			element:SetValue(value);
		elseif type == "Dropdown" then
			element:SetDefault(value);
		elseif type == "Slider" then
			element:SetValue(value);
		elseif type == "TextBox" then
			element:SetValue(value);
		elseif type == "ColorPicker" then
			element:SetValue(Color3.fromRGB(value[1],value[2],value[3]));
		end;
	end;

	local ParserObject = function(model, cfg)
		for i,v in next , cfg do
			local element = model:GetElementFromKey(i);

			local Type = string.split(i,'_')[1];

			if element.Type == Type then
				SetBlock(element.API,element.Type,v.Value)
			else
				warn("Type mismatch:","["..element.Type.."]","["..Type.."]")
			end;
		end;
	end;

	local Parser = function(config , window,VERSION : string)
		local WinCFG = window:GetConfigs();

		if WinCFG.VERSION ~= VERSION then
			warn("VERSION mismatch [Window: "..tostring(WinCFG.VERSION)..", File: "..tostring(VERSION).."]");
			return false , "VERSION mismatch [Window: "..tostring(WinCFG.VERSION)..", File: "..tostring(VERSION).."]";
		end;

		for Tab,Value in next , config do
			local WindowTab : Tab = window:GetTabFromKey(tostring(Tab));

			if WindowTab then
				local Left = Value.Left;
				local Right = Value.Right;
				local Sections = Value.Sections;

				ParserObject(WindowTab.Left,Left);

				ParserObject(WindowTab.Right,Right);

				for i,v in next , Sections do
					local Section = WindowTab:GetSectionFromKey(i);

					if Section then
						ParserObject(Section,v);
					else
						warn('Section not found +1',i)
					end;
				end;
			else
				warn('Tab not found +1');
			end;
		end;

		return true;
	end;

	function Airflow.FileManager:WriteConfig(Window,path : string)
		local config = Window:GetConfigs();
		local mem = game:GetService('HttpService'):JSONEncode(config);

		if writefile then
			writefile(path,mem);
		end;

		return mem;
	end;

	function Airflow.FileManager:GetConfig(Window)
		local config = Window:GetConfigs();
		local mem = game:GetService('HttpService'):JSONEncode(config);

		return mem;
	end;

	function Airflow.FileManager:LoadConfig(Window,path : string,VERSION : string)
		local content = readfile(path);
		local Code = game:GetService('HttpService'):JSONDecode(content);

		return Parser(Code,Window,VERSION or "1.0");
	end;

	function Airflow.FileManager:LoadConfigFromString(Window,str : string,VERSION : string)
		local Code = game:GetService('HttpService'):JSONDecode(str);

		return Parser(Code,Window,VERSION or "1.0");
	end;

	function Airflow.FileManager:GetVersion(path : string)
		local Code = game:GetService('HttpService'):JSONDecode(readfile(path));

		if Code.VERSION then
			return Code.VERSION;
		end;
	end;
end;

function Airflow:LoadAssets() : nil
	for i,v in next , Airflow.Lucide do
		game:GetService('ContentProvider'):Preload(v);
	end;
end;

function Airflow:IsMobile() : boolean
	return UserInputService.TouchEnabled;	
end;

function Airflow:RandomString() : string
	return string.char(math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102),math.random(64,102));	
end;

function Airflow:IsMouseOverFrame(Frame) : boolean
	local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;

	if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then
		return true;
	end;
end;

function Airflow:GetCalculatePosition(planePos: number, planeNormal: number, rayOrigin: number, rayDirection: number) : number
	local n = planeNormal;
	local d = rayDirection;
	local v = rayOrigin - planePos;

	local num = (n.x * v.x) + (n.y * v.y) + (n.z * v.z);
	local den = (n.x * d.x) + (n.y * d.y) + (n.z * d.z);
	local a = -num / den;

	return rayOrigin + (a * rayDirection);
end;

function Airflow:Blur(element : Frame) : RBXScriptSignal
	local Part = Instance.new('Part',workspace.Camera);
	local DepthOfField = Instance.new('DepthOfFieldEffect',cloneref(game:GetService('Lighting')));
	local BlockMesh = Instance.new("BlockMesh");
	local userSettings = UserSettings():GetService("UserGameSettings");

	BlockMesh.Parent = Part;

	Part.Material = Enum.Material.Glass;
	Part.Transparency = 1;
	Part.Reflectance = 1;
	Part.CastShadow = false;
	Part.Anchored = true;
	Part.CanCollide = false;
	Part.CanQuery = false;
	Part.CollisionGroup = Airflow:RandomString();
	Part.Size = Vector3.new(1, 1, 1) * 0.01;
	Part.Color = Color3.fromRGB(0,0,0);

	DepthOfField.Enabled = true;
	DepthOfField.FarIntensity = 0;
	DepthOfField.FocusDistance = 0;
	DepthOfField.InFocusRadius = 1000;
	DepthOfField.NearIntensity = 1;
	DepthOfField.Name = Airflow:RandomString();

	Part.Name = Airflow:RandomString();
	
	local rbxsignal = FunalityConnect(RunService.RenderStepped,function()
		if element.BackgroundTransparency < 0.7 then
			Airflow:CreateAnimation(DepthOfField,0.1,nil,{
				NearIntensity = 1
			})

			Airflow:CreateAnimation(Part,0.1,nil,{
				Transparency = 0.97,
			})

			Airflow:CreateAnimation(Part,0.3,nil,{
				Size = Vector3.new(1, 1, 1) * 0.01;
			})
		else
			Airflow:CreateAnimation(DepthOfField,0.1,nil,{
				NearIntensity = 0
			})

			Airflow:CreateAnimation(Part,0.3,nil,{
				Size = Vector3.zero;
			})

			Airflow:CreateAnimation(Part,0.1,nil,{
				Transparency = 1.5,
			})
		end;

		if element.BackgroundTransparency <= 0.95 then
			local corner0 = element.AbsolutePosition;
			local corner1 = corner0 + element.AbsoluteSize;

			local ray0 = CurrentCamera.ScreenPointToRay(CurrentCamera,corner0.X, corner0.Y, 1);
			local ray1 = CurrentCamera.ScreenPointToRay(CurrentCamera,corner1.X, corner1.Y, 1);

			local planeOrigin = CurrentCamera.CFrame.Position + CurrentCamera.CFrame.LookVector * (0.05 - CurrentCamera.NearPlaneZ);

			local planeNormal = CurrentCamera.CFrame.LookVector;

			local pos0 = Airflow:GetCalculatePosition(planeOrigin, planeNormal, ray0.Origin, ray0.Direction);
			local pos1 = Airflow:GetCalculatePosition(planeOrigin, planeNormal, ray1.Origin, ray1.Direction);

			pos0 = CurrentCamera.CFrame:PointToObjectSpace(pos0);
			pos1 = CurrentCamera.CFrame:PointToObjectSpace(pos1);

			local size   = pos1 - pos0;
			local center = (pos0 + pos1) / 2;

			BlockMesh.Offset = center
			BlockMesh.Scale  = size / 0.0101;
			Part.CFrame = CurrentCamera.CFrame;
		end;
	end);
	
	FunalityConnect(element.Destroying,function()
		rbxsignal:Disconnect();
		Part:Destroy();
		DepthOfField:Destroy();
	end);
	
	return rbxsignal;
end;

function Airflow:GetIcon(name : string) : string
	return Airflow.Lucide['lucide-'..tostring(name)] or Airflow.Lucide[name] or Airflow.Lucide[tostring(name)] or "";
end;

function Airflow:SetIcon(name : string, value : string) : nil
	Airflow.Lucide[name] = value;
end;

function Airflow:Rounding(num, numDecimalPlaces) : number
	local mult = 10 ^ (numDecimalPlaces or 0);
	return math.floor(num * mult + 0.5) / mult;
end;

function Airflow:CreateAnimation(Instance: Instance , Time: number , Style : Enum.EasingStyle , Property : {[string] : any}) : Tween
	local Tween = TweenService:Create(Instance,TweenInfo.new(Time or 1 , Style or Enum.EasingStyle.Quint),Property);

	Tween:Play();

	return Tween;
end;

function Airflow:NewInput(frame : Frame , Callback : () -> ()) : TextButton
	local Button = Instance.new('TextButton',frame);

	Button.ZIndex = frame.ZIndex + 10;
	Button.Size = UDim2.fromScale(1,1);
	Button.BackgroundTransparency = 1;
	Button.TextTransparency = 1;

	if Callback then
		FunalityConnect(Button.MouseButton1Click,Callback);
	end;

	return Button;
end;

function Airflow:Hover(element : Frame)
	local Original = Color3.fromRGB(91, 91, 91);
	local Hover = Color3.fromRGB(144, 144, 144);

	FunalityConnect(element.MouseEnter,function()
		Airflow:CreateAnimation(element,0.35,nil,{
			BackgroundColor3 = Hover
		})
	end)

	FunalityConnect(element.MouseLeave,function()
		Airflow:CreateAnimation(element,0.35,nil,{
			BackgroundColor3 = Original
		})
	end)
end;

-- Color Picker --
do
	local ColorPicker = Instance.new("Frame")
	local UICorner = Instance.new("UICorner")
	local UIStroke = Instance.new("UIStroke")
	local ColorPick = Instance.new("ImageLabel")
	local UICorner_2 = Instance.new("UICorner")
	local mouse = Instance.new("ImageLabel")
	local ColorSelect = Instance.new("Frame")
	local UIGradient = Instance.new("UIGradient")
	local UICorner_3 = Instance.new("UICorner")
	local move = Instance.new("Frame")
	local left = Instance.new("Frame")
	local right = Instance.new("Frame")
	local Copy = Instance.new("Frame")
	local UICorner_4 = Instance.new("UICorner")
	local Text = Instance.new("TextLabel")
	local Paste = Instance.new("Frame")
	local UICorner_5 = Instance.new("UICorner")
	local Text_2 = Instance.new("TextLabel")

	ColorPicker.Name = Airflow:RandomString()
	ColorPicker.Parent = Airflow.ScreenGui;
	ColorPicker.AnchorPoint = Vector2.new(0.5, 0.5)
	ColorPicker.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	ColorPicker.BackgroundTransparency = 0.89
	ColorPicker.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ColorPicker.BorderSizePixel = 0
	ColorPicker.ClipsDescendants = true
	ColorPicker.Position = UDim2.new(0.845068753, 0, 0.606334031, 0)
	ColorPicker.Size = UDim2.new(0.100000001, 100, 0.100000001, 100)
	ColorPicker.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ColorPicker.ZIndex = 105;
	ColorPicker.Visible = false;
	ColorPicker.Active = true;

	FunalityConnect(ColorPicker:GetPropertyChangedSignal('BackgroundTransparency'),function()
		if ColorPicker.BackgroundTransparency <= 0.9 then
			ColorPicker.Visible = true;
		else
			ColorPicker.Visible = false;
		end;
	end)

	Airflow.Features.ColorPickerRoot = ColorPicker;

	UICorner.CornerRadius = UDim.new(0, 5)
	UICorner.Parent = ColorPicker

	UIStroke.Transparency = 1
	UIStroke.Color = Color3.fromRGB(83, 83, 83)
	UIStroke.Parent = ColorPicker

	ColorPick.Name = Airflow:RandomString()
	ColorPick.Parent = ColorPicker
	ColorPick.BackgroundColor3 = Color3.fromRGB(255, 0, 4)
	ColorPick.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ColorPick.BorderSizePixel = 0
	ColorPick.Position = UDim2.new(0, 10, 0, 10)
	ColorPick.Size = UDim2.new(0.75, 0, 0.75, 0)
	ColorPick.ZIndex = 107
	ColorPick.Image = "rbxassetid://4155801252"
	ColorPick.ImageTransparency = 1;
	ColorPick.BackgroundTransparency = 1;

	UICorner_2.CornerRadius = UDim.new(0, 3)
	UICorner_2.Parent = ColorPick

	mouse.Name = Airflow:RandomString()
	mouse.Parent = ColorPick
	mouse.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	mouse.BackgroundTransparency = 1.000
	mouse.BorderColor3 = Color3.fromRGB(0, 0, 0)
	mouse.BorderSizePixel = 0
	mouse.Position = UDim2.new(0, 15, 0, 15)
	mouse.Size = UDim2.new(0, 15, 0, 15)
	mouse.ZIndex = 107
	mouse.Image = "http://www.roblox.com/asset/?id=4805639000"
	mouse.ImageTransparency = 1;
	mouse.AnchorPoint = Vector2.new(0.5,0.5);

	ColorSelect.Name = Airflow:RandomString()
	ColorSelect.Parent = ColorPicker
	ColorSelect.AnchorPoint = Vector2.new(1, 0)
	ColorSelect.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ColorSelect.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ColorSelect.BorderSizePixel = 0
	ColorSelect.Position = UDim2.new(1, -10, 0, 10)
	ColorSelect.Size = UDim2.new(0.100000001, -3, 0.75, 0)
	ColorSelect.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ColorSelect.ZIndex = 107
	ColorSelect.BackgroundTransparency = 1;

	UIGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(0.10, Color3.fromRGB(255, 153, 0)), ColorSequenceKeypoint.new(0.20, Color3.fromRGB(203, 255, 0)), ColorSequenceKeypoint.new(0.30, Color3.fromRGB(50, 255, 0)), ColorSequenceKeypoint.new(0.40, Color3.fromRGB(0, 255, 102)), ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)), ColorSequenceKeypoint.new(0.60, Color3.fromRGB(0, 101, 255)), ColorSequenceKeypoint.new(0.70, Color3.fromRGB(50, 0, 255)), ColorSequenceKeypoint.new(0.80, Color3.fromRGB(204, 0, 255)), ColorSequenceKeypoint.new(0.90, Color3.fromRGB(255, 0, 153)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0))}
	UIGradient.Rotation = 90
	UIGradient.Parent = ColorSelect

	UICorner_3.CornerRadius = UDim.new(0, 3)
	UICorner_3.Parent = ColorSelect

	move.Name = Airflow:RandomString()
	move.Parent = ColorSelect
	move.AnchorPoint = Vector2.new(0.5, 0)
	move.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	move.BackgroundTransparency = 1.000
	move.BorderColor3 = Color3.fromRGB(0, 0, 0)
	move.BorderSizePixel = 0
	move.Position = UDim2.new(0.5, 0, 0, 15)
	move.Size = UDim2.new(1, 8, 0, 2)
	move.ZIndex = 108

	left.Name = Airflow:RandomString()
	left.Parent = move
	left.AnchorPoint = Vector2.new(0, 0.5)
	left.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	left.BorderColor3 = Color3.fromRGB(0, 0, 0)
	left.BorderSizePixel = 0
	left.Position = UDim2.new(0, 0, 0.5, 0)
	left.Size = UDim2.new(0, 7, 1, 0)
	left.ZIndex = 109
	left.BackgroundTransparency = 1;

	right.Name = Airflow:RandomString()
	right.Parent = move
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	right.BorderColor3 = Color3.fromRGB(0, 0, 0)
	right.BorderSizePixel = 0
	right.Position = UDim2.new(1, 0, 0.5, 0)
	right.Size = UDim2.new(0, 7, 1, 0)
	right.ZIndex = 109
	right.BackgroundTransparency = 1

	Copy.Name = Airflow:RandomString()
	Copy.Parent = ColorPicker
	Copy.AnchorPoint = Vector2.new(0, 1)
	Copy.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
	Copy.BackgroundTransparency = 0.800
	Copy.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Copy.BorderSizePixel = 0
	Copy.ClipsDescendants = true
	Copy.Position = UDim2.new(0, 10, 1, -5)
	Copy.Size = UDim2.new(0.5, -12, 0, 22)
	Copy.ZIndex = 300

	UICorner_4.CornerRadius = UDim.new(0, 4)
	UICorner_4.Parent = Copy

	Text.Name = Airflow:RandomString()
	Text.Parent = Copy
	Text.AnchorPoint = Vector2.new(0.5, 0.5)
	Text.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Text.BackgroundTransparency = 1.000
	Text.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Text.BorderSizePixel = 0
	Text.Position = UDim2.new(0.5, 0, 0.5, 0)
	Text.Size = UDim2.new(1, -20, 0, 20)
	Text.ZIndex = 300
	Text.Font = Enum.Font.GothamMedium
	Text.Text = "Copy"
	Text.TextColor3 = Color3.fromRGB(255, 255, 255)
	Text.TextSize = 14.000
	Text.TextWrapped = true
	Text.TextTransparency = 1;

	Paste.Name = Airflow:RandomString()
	Paste.Parent = ColorPicker
	Paste.AnchorPoint = Vector2.new(1, 1)
	Paste.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
	Paste.BackgroundTransparency = 0.800
	Paste.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Paste.BorderSizePixel = 0
	Paste.ClipsDescendants = true
	Paste.Position = UDim2.new(1, -10, 1, -5)
	Paste.Size = UDim2.new(0.5, -12, 0, 22)
	Paste.ZIndex = 300

	UICorner_5.CornerRadius = UDim.new(0, 4)
	UICorner_5.Parent = Paste

	Text_2.Name = Airflow:RandomString()
	Text_2.Parent = Paste
	Text_2.AnchorPoint = Vector2.new(0.5, 0.5)
	Text_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Text_2.BackgroundTransparency = 1.000
	Text_2.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Text_2.BorderSizePixel = 0
	Text_2.Position = UDim2.new(0.5, 0, 0.5, 0)
	Text_2.Size = UDim2.new(1, -20, 0, 20)
	Text_2.ZIndex = 300
	Text_2.Font = Enum.Font.GothamMedium
	Text_2.Text = "Paste"
	Text_2.TextColor3 = Color3.fromRGB(255, 255, 255)
	Text_2.TextSize = 14.000
	Text_2.TextWrapped = true
	Text_2.TextTransparency = 1;

	Airflow.Features.ColorPickerToggle = false;
	Airflow.Features.ColorDefault = Color3.fromRGB(255,255,255);
	Airflow.Features.CopyColor =Airflow.Features.ColorDefault;
	Airflow.Features.Callback = nil;

	Airflow:Hover(Copy);
	Airflow:Hover(Paste);

	Airflow:NewInput(Copy,function()
		Airflow.Features.CopyColor =Airflow.Features.ColorDefault;
	end);

	Airflow:NewInput(Paste,function()
		local H,S,V = Airflow.Features.CopyColor:ToHSV();

		Airflow.Features.ColorDefault = Airflow.Features.CopyColor;

		Airflow:CreateAnimation(ColorPick,0.5,nil,{
			BackgroundColor3 = Color3.fromHSV(H,1,1);
		})

		Airflow:CreateAnimation(mouse,0.5,nil,{
			Position = UDim2.new(S, 0,1 - V, 0)
		})

		Airflow:CreateAnimation(move,0.5,nil,{
			Position = UDim2.new(0.5,0,H,0)
		})

		if Airflow.Features.Callback then
			task.spawn(Airflow.Features.Callback,Airflow.Features.ColorDefault)	
		end;
	end);

	local OldCode = 0;
	local CodeH,CodeV = 1, 1;
	local IsPressM1 = false;

	do
		FunalityConnect(ColorPicker.InputBegan,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				IsPressM1 = true;
			end;
		end)

		FunalityConnect(ColorPicker.InputEnded,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				IsPressM1 = false;
			end;
		end)

		FunalityConnect(UserInputService.InputBegan,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				if not Airflow:IsMouseOverFrame(ColorPicker) then
					Airflow.Features:OnColorPicker(false)
				end;
			end;
		end)

		FunalityConnect(ColorSelect.InputBegan,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				IsPressM1 = true;

				while (UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or IsPressM1) do task.wait()
					local ColorY = ColorSelect.AbsolutePosition.Y
					local ColorYM = ColorY + ColorSelect.AbsoluteSize.Y;
					local Value = math.clamp(Mouse.Y, ColorY, ColorYM)
					local Code = ((Value - ColorY) / (ColorYM - ColorY));

					Airflow.Features.ColorDefault = Color3.fromHSV(Code, CodeH, CodeV);

					if Airflow.Features.Callback then
						task.spawn(Airflow.Features.Callback,Airflow.Features.ColorDefault)	
					end;

					Airflow:CreateAnimation(move,0.5,nil,{
						Position = UDim2.new(0.5,0,Code,0)
					})

					Airflow:CreateAnimation(ColorPick,0.5,nil,{
						BackgroundColor3 = Color3.fromHSV(Code, 1, 1)
					});

					if Code > OldCode then
						Airflow:CreateAnimation(left,0.2,nil,{
							Rotation = 45
						})

						Airflow:CreateAnimation(right,0.2,nil,{
							Rotation = -45
						})
					elseif Code < OldCode then
						Airflow:CreateAnimation(left,0.2,nil,{
							Rotation = -45
						})

						Airflow:CreateAnimation(right,0.2,nil,{
							Rotation = 45
						})
					else
						Airflow:CreateAnimation(left,0.2,nil,{
							Rotation = 0
						})

						Airflow:CreateAnimation(right,0.2,nil,{
							Rotation = 0
						})
					end;

					OldCode = Code;
				end;

				Airflow:CreateAnimation(left,0.5,nil,{
					Rotation = 0
				})

				Airflow:CreateAnimation(right,0.5,nil,{
					Rotation = 0
				})
			end;
		end);

		FunalityConnect(ColorPick.InputBegan,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				IsPressM1 = true;

				while (UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or IsPressM1) do task.wait();
					local PosX = ColorPick.AbsolutePosition.X
					local ScaleX = PosX + ColorPick.AbsoluteSize.X
					local Value, PosY = math.clamp(Mouse.X, PosX, ScaleX), ColorPick.AbsolutePosition.Y
					local ScaleY = PosY + ColorPick.AbsoluteSize.Y
					local Vals = math.clamp(Mouse.Y, PosY, ScaleY)

					CodeH = (Value - PosX) / (ScaleX - PosX);
					CodeV = (1 - ((Vals - PosY) / (ScaleY - PosY)));

					Airflow.Features.ColorDefault = Color3.fromHSV(OldCode, CodeH, CodeV);

					if Airflow.Features.Callback then
						task.spawn(Airflow.Features.Callback,Airflow.Features.ColorDefault)	
					end;

					Airflow:CreateAnimation(mouse,0.2,nil,{
						Position = UDim2.new(CodeH, 0, 1 - CodeV, 0)
					})
				end
			end
		end)
	end;

	function Airflow.Features:SetColor(Color : Color3)
		local H , S , V = Color:ToHSV();
		Airflow.Features.ColorDefault = Color;

		OldCode = H;
		CodeH = S;
		CodeV = V;
	end;

	function Airflow.Features:SetPosition(Position : UDim2)
		Airflow:CreateAnimation(ColorPicker,0.5,nil,{
			Position = Position
		})
	end;

	function Airflow.Features:OnColorPicker(Value : boolean)
		Airflow.Features.ColorPickerToggle = Value;

		if Value then
			local H , S , V = Airflow.Features.ColorDefault:ToHSV();

			Airflow:CreateAnimation(ColorPicker,0.5,nil,{
				BackgroundTransparency = 0.2,
				Size = UDim2.new(0.100000001, 100, 0.100000001, 100),
			})

			Airflow:CreateAnimation(UIStroke,0.5,nil,{
				Transparency = 0.570
			})

			Airflow:CreateAnimation(ColorPick,0.75,nil,{
				ImageTransparency = 0;
				BackgroundTransparency = 0;
				BackgroundColor3 = Color3.fromHSV(H,1,1);
			})

			Airflow:CreateAnimation(mouse,0.5,nil,{
				ImageTransparency = 0;
				Position = UDim2.new(S, 0,1 - V, 0)
			})

			Airflow:CreateAnimation(ColorSelect,0.5,nil,{
				BackgroundTransparency = 0;
			})

			Airflow:CreateAnimation(move,0.5,nil,{
				Position = UDim2.new(0.5,0,H,0)
			})

			Airflow:CreateAnimation(ColorSelect,0.5,nil,{
				BackgroundTransparency = 0;
			})

			Airflow:CreateAnimation(left,0.5,nil,{
				BackgroundTransparency = 0;
			})

			Airflow:CreateAnimation(right,0.5,nil,{
				BackgroundTransparency = 0;
			})

			Airflow:CreateAnimation(Copy,0.5,nil,{
				BackgroundTransparency = 0.8;
			})

			Airflow:CreateAnimation(Paste,0.5,nil,{
				BackgroundTransparency = 0.8;
			})

			Airflow:CreateAnimation(Paste,0.5,nil,{
				BackgroundTransparency = 0.8;
			})

			Airflow:CreateAnimation(Text,0.5,nil,{
				TextTransparency = 0;
			})

			Airflow:CreateAnimation(Text_2,0.5,nil,{
				TextTransparency = 0;
			})
		else
			Airflow.Features.Callback = nil;

			Airflow:CreateAnimation(move,0.5,nil,{
				Position = UDim2.new(0.5,0,0,0)
			})

			Airflow:CreateAnimation(ColorPicker,0.5,nil,{
				BackgroundTransparency = 1,
				Size = UDim2.new(0.100000001 , 85, 0.100000001, 85)
			})

			Airflow:CreateAnimation(UIStroke,0.5,nil,{
				Transparency = 1
			})

			Airflow:CreateAnimation(ColorPick,0.5,nil,{
				ImageTransparency = 1;
				BackgroundTransparency = 1;
				BackgroundColor3 = Color3.fromRGB(0,0,0)
			})

			Airflow:CreateAnimation(mouse,0.5,nil,{
				ImageTransparency = 1;
				Position = UDim2.new(0,0,0,0)
			})

			Airflow:CreateAnimation(ColorSelect,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(ColorSelect,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(left,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(right,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(Copy,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(Paste,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(Paste,0.5,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(Text,0.5,nil,{
				TextTransparency = 1;
			})

			Airflow:CreateAnimation(Text_2,0.5,nil,{
				TextTransparency = 1;
			})
		end;
	end;

	Airflow.Features:OnColorPicker(false)
end;

function Airflow:Elements(element : Frame,OnChange : BindableEvent , windowConfig: {[string]: any}) : Elements
	local elements = {};
	local delayTick = 0.05;
	local ElementConfigs = {};
	local ElementId = 1;
	local ElementIDs = {};

	function elements:AddLabel(name)
		local LabelFrame = Instance.new("TextLabel")
		local ID = ElementId;

		LabelFrame.Name = Airflow:RandomString()
		LabelFrame.Parent = element
		LabelFrame.AnchorPoint = Vector2.new(0, 0.5)
		LabelFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		LabelFrame.BackgroundTransparency = 1.000
		LabelFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		LabelFrame.BorderSizePixel = 0
		LabelFrame.Position = UDim2.new(0, 30, 0.5, 0)
		LabelFrame.Size = UDim2.new(1, -10, 0, 17)
		LabelFrame.ZIndex = 7
		LabelFrame.Font = Enum.Font.GothamMedium
		LabelFrame.Text = name
		LabelFrame.TextColor3 = Color3.fromRGB(255, 255, 255)
		LabelFrame.TextSize = 13.000
		LabelFrame.TextWrapped = true
		LabelFrame.TextXAlignment = Enum.TextXAlignment.Left
		LabelFrame.TextTransparency = 1;

		if OnChange:GetAttribute('Value') then
			task.delay(0.3,Airflow.CreateAnimation,Airflow,LabelFrame,0.5,nil,{
				TextTransparency = 0;
			})
		end;

		local VisibleAnimation = function(value)
			if value then
				task.wait(delayTick);

				Airflow:CreateAnimation(LabelFrame,1.2,nil,{
					TextTransparency = 0;
				})
			else
				Airflow:CreateAnimation(LabelFrame,0.5,nil,{
					TextTransparency = 1;
				})
			end
		end;

		FunalityConnect(LabelFrame:GetPropertyChangedSignal('TextTransparency'),function()
			if LabelFrame.TextTransparency >= 0.9 then
				LabelFrame.Visible = false;
			else
				LabelFrame.Visible = true;
			end;
		end);

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				LabelFrame.Text = Value				
			end,
			Visible = function(self , Value)
				LabelFrame.Visible = Value	
			end,
			Destroy = function(self)
				LabelFrame:Destroy();		
			end,
			ID = ID,
			Signal = FunalityConnect(OnChange.Event,VisibleAnimation)
		};

		ElementIDs[ID] = {
			Name = name,
			ID = ID,
			Type = "Label",
			API = tableback,
		};

		return tableback;
	end;

	function elements:AddButton(config)
		config = config or {};
		config.Name = config.Name or "Button";
		config.Callback = config.Callback or function() end;

		local ID = ElementId;
		local ButtonFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")

		ButtonFrame.Name = Airflow:RandomString()
		ButtonFrame.Parent = element
		ButtonFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		ButtonFrame.BackgroundTransparency = 1
		ButtonFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ButtonFrame.BorderSizePixel = 0
		ButtonFrame.ClipsDescendants = true
		ButtonFrame.Size = UDim2.new(1, -6, 0, 30)
		ButtonFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = ButtonFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = ButtonFrame
		PText.AnchorPoint = Vector2.new(0.5, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0.5, 0, 0.5, 0)
		PText.Size = UDim2.new(1, -20, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 14.000
		PText.TextWrapped = true
		PText.TextTransparency = 1

		Airflow:NewInput(ButtonFrame,config.Callback);
		Airflow:Hover(ButtonFrame);

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,ButtonFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
				Size = UDim2.new(1, -2, 0, 34)
			});
		end;

		local VisibleAnimation = function(value)
			if value then
				task.wait(delayTick);

				Airflow:CreateAnimation(ButtonFrame,0.7,nil,{
					BackgroundTransparency = 0.800,
					Size = UDim2.new(1, -2, 0, 34)
				})

				Airflow:CreateAnimation(PText,0.7,nil,{
					TextTransparency = 0
				})
			else
				Airflow:CreateAnimation(PText,0.6,nil,{
					TextTransparency = 1
				})

				Airflow:CreateAnimation(ButtonFrame,0.5,nil,{
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -6, 0, 34)
				})
			end
		end;

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value				
			end,
			Visible = function(self , Value)
				ButtonFrame.Visible = Value	
			end,
			Fire = config.Callback,
			Destroy = function(self)
				ButtonFrame:Destroy();		
			end,
			Signal = FunalityConnect(OnChange.Event,VisibleAnimation)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Button",
			API = tableback,
		};

		return tableback
	end;

	function elements:AddToggle(config)
		config = config or {};
		config.Name = config.Name or "Toggle";
		config.Callback = config.Callback or function() end;
		config.Default = config.Default or false;

		local ID = ElementId;
		local ToggleFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local block = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local circle = Instance.new("Frame")
		local UICorner_3 = Instance.new("UICorner")

		ToggleFrame.Name = Airflow:RandomString()
		ToggleFrame.Parent = element
		ToggleFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		ToggleFrame.BackgroundTransparency = 1
		ToggleFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ToggleFrame.BorderSizePixel = 0
		ToggleFrame.ClipsDescendants = true
		ToggleFrame.Size = UDim2.new(1, -6, 0, 30)
		ToggleFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = ToggleFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = ToggleFrame
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name;
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		block.Name = Airflow:RandomString()
		block.Parent = ToggleFrame
		block.AnchorPoint = Vector2.new(1, 0.5)
		block.BackgroundColor3 = Color3.fromRGB(36, 35, 35)
		block.BackgroundTransparency = 1
		block.BorderColor3 = Color3.fromRGB(0, 0, 0)
		block.BorderSizePixel = 0
		block.Position = UDim2.new(1, -10, 0.5, 0)
		block.Size = UDim2.new(0, 35, 0, 16)
		block.ZIndex = 7

		UICorner_2.CornerRadius = UDim.new(1, 0)
		UICorner_2.Parent = block

		circle.Name = Airflow:RandomString()
		circle.Parent = block
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.BackgroundColor3 = windowConfig.Hightlight or Color3.fromRGB(163, 128, 216)
		circle.BorderColor3 = Color3.fromRGB(0, 0, 0)
		circle.BorderSizePixel = 0
		circle.Position = UDim2.new(0.75, 0, 0.5, 0)
		circle.Size = UDim2.new(0.699999988, 0, 0.699999988, 0)
		circle.SizeConstraint = Enum.SizeConstraint.RelativeYY
		circle.ZIndex = 8
		circle.BackgroundTransparency = 1;

		UICorner_3.CornerRadius = UDim.new(1, 0)
		UICorner_3.Parent = circle

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,circle,0.5,nil,{
				BackgroundTransparency = 0
			})
			task.delay(0.5,Airflow.CreateAnimation,Airflow,block,0.5,nil,{
				BackgroundTransparency = 0.5
			})
			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.3
			})
			task.delay(0.4,Airflow.CreateAnimation,Airflow,ToggleFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
				Size = UDim2.new(1, -2, 0, 34)
			})
		end;

		local Change = function(value)
			if value then
				Airflow:CreateAnimation(circle,0.5,nil,{
					BackgroundColor3 = windowConfig.Hightlight or Color3.fromRGB(163, 128, 216),
					Position = UDim2.new(0.75, 0, 0.5, 0)
				});
			else
				Airflow:CreateAnimation(circle,0.5,nil,{
					BackgroundColor3 = Color3.fromRGB(216, 216, 216),
					Position = UDim2.new(0.25, 0, 0.5, 0)
				});
			end;
		end;

		Change(config.Default);

		ElementConfigs["Toggle_"..config.Name.."_"..tostring(ID)] = {
			Value = config.Default;
		};

		local BindableToggle = Instance.new("BindableEvent",ToggleFrame);
		Airflow:NewInput(ToggleFrame,function()
			config.Default = not config.Default;

			BindableToggle:Fire(config.Default);

			ElementConfigs["Toggle_"..config.Name.."_"..tostring(ID)] = {
				Value = config.Default;
			};

			Change(config.Default)
			config.Callback(config.Default)
		end);

		Airflow:Hover(ToggleFrame);

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value				
			end,

			SetValue = function(self , Value)
				config.Default = Value;
				Change(config.Default);

				ElementConfigs["Toggle_"..config.Name.."_"..tostring(ID)] = {
					Value = config.Default;
				};

				BindableToggle:Fire(config.Default);

				config.Callback(config.Default)
			end,

			Visible = function(self , Value)
				ToggleFrame.Visible = Value		
			end,

			AutomaticVisible = function(self , config) : RBXScriptSignal
				config = config or {};
				config.Target = config.Target;
				config.Elements = config.Elements or {};

				local callback = function(val)
					if val == config.Target then
						for i ,v in next , config.Elements do
							v:Visible(true);
						end;
					else
						for i ,v in next , config.Elements do
							v:Visible(false);
						end;
					end;
				end;

				callback(config.Default);

				return FunalityConnect(BindableToggle.Event,callback);
			end,

			Destroy = function(self)
				ToggleFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(ToggleFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
						Size = UDim2.new(1, -2, 0, 34)
					})

					Airflow:CreateAnimation(PText,0.7,nil,{
						TextTransparency = 0.3
					})

					Airflow:CreateAnimation(block,0.7,nil,{
						BackgroundTransparency = 0.5
					});

					Airflow:CreateAnimation(circle,0.7,nil,{
						BackgroundTransparency = 0
					})

					Change(config.Default);
				else
					Change(false);

					Airflow:CreateAnimation(block,0.5,nil,{
						BackgroundTransparency = 1
					});

					Airflow:CreateAnimation(circle,0.5,nil,{
						BackgroundTransparency = 1
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(ToggleFrame,0.5,nil,{
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -6, 0, 34)
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Toggle",
			API = tableback,
			IDCode = "Toggle_"..config.Name.."_"..tostring(ID),
		};

		return tableback
	end;

	function elements:AddSlider(config)
		config = config or {};
		config.Name = config.Name or "Slider";
		config.Callback = config.Callback or function() end;
		config.Min = config.Min or 0;
		config.Max = config.Max or 100;
		config.Round = config.Round or 0;
		config.Default = config.Default or config.Min;
		config.Type = config.Type or "";
		config.ValueTexts = config.ValueTexts or {};

		local ID = ElementId;
		local SliderFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local VText = Instance.new("TextLabel")
		local wheel = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local slide = Instance.new("Frame")
		local UICorner_3 = Instance.new("UICorner")
		local UIGradient = Instance.new("UIGradient")
		local bth = Instance.new("Frame")
		local UICorner_4 = Instance.new("UICorner")
		local UIStroke = Instance.new("UIStroke")

		SliderFrame.Name = Airflow:RandomString()
		SliderFrame.Parent = element
		SliderFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		SliderFrame.BackgroundTransparency = 1
		SliderFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		SliderFrame.BorderSizePixel = 0
		SliderFrame.Size = UDim2.new(1, -6, 0, 44)
		SliderFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = SliderFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = SliderFrame
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0, 7)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		VText.Name = Airflow:RandomString()
		VText.Parent = SliderFrame
		VText.AnchorPoint = Vector2.new(1, 0)
		VText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		VText.BackgroundTransparency = 1.000
		VText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		VText.BorderSizePixel = 0
		VText.Position = UDim2.new(1, -10, 0, 7)
		VText.Size = UDim2.new(1, -30, 0, 20)
		VText.ZIndex = 7
		VText.Font = Enum.Font.GothamMedium
		VText.Text = tostring(config.Default)..tostring(config.Type)
		VText.TextColor3 = Color3.fromRGB(255, 255, 255)
		VText.TextSize = 13.000
		VText.TextWrapped = true
		VText.TextXAlignment = Enum.TextXAlignment.Right
		VText.TextTransparency = 1;

		wheel.Name = Airflow:RandomString()
		wheel.Parent = SliderFrame
		wheel.AnchorPoint = Vector2.new(0.5, 1)
		wheel.BackgroundColor3 = Color3.fromRGB(43, 43, 43)
		wheel.BorderColor3 = Color3.fromRGB(0, 0, 0)
		wheel.BorderSizePixel = 0
		wheel.Position = UDim2.new(0.5, 0, 1, -11)
		wheel.Size = UDim2.new(1, -25, 0, 7)
		wheel.ZIndex = 7
		wheel.BackgroundTransparency = 1;

		UICorner_2.CornerRadius = UDim.new(0, 4)
		UICorner_2.Parent = wheel

		slide.Name = Airflow:RandomString()
		slide.Parent = wheel
		slide.BackgroundColor3 = windowConfig.Hightlight or Color3.fromRGB(163, 128, 216)
		slide.BorderColor3 = Color3.fromRGB(0, 0, 0)
		slide.BorderSizePixel = 0
		slide.Size = UDim2.new((config.Default - config.Min) / (config.Max - config.Min), 0, 1, 0)
		slide.ZIndex = 8
		slide.BackgroundTransparency = 1;

		UICorner_3.CornerRadius = UDim.new(0, 4)
		UICorner_3.Parent = slide

		UIGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(165, 165, 165)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 255))}
		UIGradient.Parent = slide

		bth.Name = Airflow:RandomString()
		bth.Parent = slide
		bth.AnchorPoint = Vector2.new(1, 0.5)
		bth.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bth.BorderColor3 = Color3.fromRGB(0, 0, 0)
		bth.BorderSizePixel = 0
		bth.Position = UDim2.new(1, 5, 0.5, 0)
		bth.Size = UDim2.new(0, 10, 0, 10)
		bth.ZIndex = 9
		bth.BackgroundTransparency = 1

		UICorner_4.CornerRadius = UDim.new(1, 0)
		UICorner_4.Parent = bth

		UIStroke.Thickness = 4.000
		UIStroke.Transparency = 1
		UIStroke.Color = Color3.fromRGB(255, 255, 255)
		UIStroke.Parent = bth	

		if OnChange:GetAttribute('Value') then
			task.delay(0.7,Airflow.CreateAnimation,Airflow,UIStroke,0.5,nil,{
				Transparency = 0.9,
			})

			task.delay(0.6,Airflow.CreateAnimation,Airflow,bth,0.5,nil,{
				BackgroundTransparency = 0,
			})

			task.delay(0.55,Airflow.CreateAnimation,Airflow,slide,0.5,nil,{
				BackgroundTransparency = 0,
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,wheel,0.5,nil,{
				BackgroundTransparency = 0,
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,VText,0.5,nil,{
				TextTransparency = 0,
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.3,
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,SliderFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
				Size = UDim2.new(1, -2, 0, 50)
			})
		end

		Airflow:Hover(SliderFrame)

		ElementConfigs["Slider_"..config.Name.."_"..tostring(ID)] = {
			Value = config.Default,
		};

		local IsHold = false;

		local function update(Input)
			local SizeScale = math.clamp((((Input.Position.X) - wheel.AbsolutePosition.X) / wheel.AbsoluteSize.X), 0, 1);
			local Main = ((config.Max - config.Min) * SizeScale) + config.Min;
			local Value = Airflow:Rounding(Main,config.Round);
			local PositionX = UDim2.fromScale(SizeScale, 1);
			local normalized = (Value - config.Min) / (config.Max - config.Min);

			TweenService:Create(slide , TweenInfo.new(0.2),{
				Size = UDim2.new(normalized, 0, 1, 0)
			}):Play();

			config.Default = Value;
			VText.Text = (config.ValueTexts[Value] and config.ValueTexts[Value]) or tostring(Value)..tostring(config.Type);

			ElementConfigs["Slider_"..config.Name.."_"..tostring(ID)] = {
				Value = config.Default,
			};

			config.Callback(Value)
		end;

		FunalityConnect(wheel.InputBegan,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				IsHold = true
				update(Input)
			end
		end)

		FunalityConnect(wheel.InputEnded,function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
				if UserInputService.TouchEnabled then
					if not Airflow:IsMouseOverFrame(SliderFrame) then
						IsHold = false
					end;
				else
					IsHold = false
				end;
			end
		end)

		FunalityConnect(UserInputService.InputChanged,function(Input)
			if IsHold then
				if (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch)  then
					if UserInputService.TouchEnabled then
						if not Airflow:IsMouseOverFrame(SliderFrame) then
							IsHold = false
						else
							update(Input)
						end;
					else
						update(Input)
					end;
				end;
			end;
		end);

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value				
			end,

			SetValue = function(self , Value)
				config.Default = Value;
				slide.Size = UDim2.new((config.Default - config.Min) / (config.Max - config.Min), 0, 1, 0);
				VText.Text = (config.ValueTexts[Value] and config.ValueTexts[Value]) or tostring(Value)..tostring(config.Type);

				ElementConfigs["Slider_"..config.Name.."_"..tostring(ID)] = {
					Value = config.Default,
				};

				config.Callback(Value)
			end,

			Visible = function(self , Value)
				SliderFrame.Visible = Value		
			end,

			Destroy = function(self)
				SliderFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(SliderFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
						Size = UDim2.new(1, -2, 0, 50)
					})

					Airflow:CreateAnimation(PText,0.7,nil,{
						TextTransparency = 0.3
					})

					Airflow:CreateAnimation(VText,0.6,nil,{
						TextTransparency = 0,
					})

					Airflow:CreateAnimation(wheel,0.7,nil,{
						BackgroundTransparency = 0,
					})

					Airflow:CreateAnimation(slide,0.7,nil,{
						BackgroundTransparency = 0,
						Size = UDim2.new((config.Default - config.Min) / (config.Max - config.Min), 0, 1, 0)
					})

					Airflow:CreateAnimation(bth,0.6,nil,{
						BackgroundTransparency = 0,
					})

					Airflow:CreateAnimation(UIStroke,0.7,nil,{
						Transparency = 0.9,
					})
				else
					Airflow:CreateAnimation(SliderFrame,0.5,nil,{
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -6, 0, 50)
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(VText,0.5,nil,{
						TextTransparency = 1,
					})

					Airflow:CreateAnimation(wheel,0.5,nil,{
						BackgroundTransparency = 1,
					})

					Airflow:CreateAnimation(slide,0.5,nil,{
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 0, 1, 0)
					})

					Airflow:CreateAnimation(bth,0.5,nil,{
						BackgroundTransparency = 1,
					})

					Airflow:CreateAnimation(UIStroke,0.5,nil,{
						Transparency = 1,
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Slider",
			API = tableback,
			IDCode = "Slider_"..config.Name.."_"..tostring(ID),
		};

		return tableback
	end;

	function elements:AddKeybind(config)
		config = config or {};
		config.Name = config.Name or "Keybind";
		config.Callback = config.Callback or function() end;
		config.Default = config.Default or "None";

		local Keys = {
			One = '1',
			Two = '2',
			Three = '3',
			Four = '4',
			Five = '5',
			Six = '6',
			Seven = '7',
			Eight = '8',
			Nine = '9',
			Zero = '0',
			['Minus'] = "-",
			['Plus'] = "+",
			BackSlash = "\\",
			Slash = "/",
			Period = '.',
			Semicolon = ';',
			Colon = ":",
			LeftControl = "LCtrl",
			RightControl = "RCtrl",
			LeftShift = "LShift",
			RightShift = "RShift",
			Return = "Enter",
			LeftBracket = "[",
			RightBracket = "]",
			Quote = "'",
			Comma = ",",
			Equals = "=",
			LeftSuper = "Windows"
		};

		local ID = ElementId;
		local GetItem = function(item)
			if item then
				if typeof(item) == 'EnumItem' then
					return Keys[item.Name] or item.Name;
				else
					return Keys[tostring(item)] or tostring(item);
				end;
			else
				return 'NONE';
			end;
		end;

		local KeybindFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local block = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local VText = Instance.new("TextLabel")

		KeybindFrame.Name = Airflow:RandomString()
		KeybindFrame.Parent = element
		KeybindFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		KeybindFrame.BackgroundTransparency = 1
		KeybindFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		KeybindFrame.BorderSizePixel = 0
		KeybindFrame.ClipsDescendants = true
		KeybindFrame.Size = UDim2.new(1, -6, 0, 30)
		KeybindFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = KeybindFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = KeybindFrame
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		block.Name = Airflow:RandomString()
		block.Parent = KeybindFrame
		block.AnchorPoint = Vector2.new(1, 0.5)
		block.BackgroundColor3 = Color3.fromRGB(50, 49, 48)
		block.BackgroundTransparency = 1
		block.BorderColor3 = Color3.fromRGB(0, 0, 0)
		block.BorderSizePixel = 0
		block.Position = UDim2.new(1, -10, 0.5, 0)
		block.Size = UDim2.new(0, 55, 0, 22)
		block.ZIndex = 7

		UICorner_2.CornerRadius = UDim.new(0, 5)
		UICorner_2.Parent = block

		VText.Name = Airflow:RandomString()
		VText.Parent = block
		VText.AnchorPoint = Vector2.new(0.5, 0.5)
		VText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		VText.BackgroundTransparency = 1.000
		VText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		VText.BorderSizePixel = 0
		VText.Position = UDim2.new(0.5, 0, 0.5, 0)
		VText.Size = UDim2.new(1, -10, 0, 20)
		VText.ZIndex = 7
		VText.Font = Enum.Font.GothamMedium
		VText.Text = GetItem(config.Default);
		VText.TextColor3 = Color3.fromRGB(255, 255, 255)
		VText.TextSize = 13.000
		VText.TextWrapped = true
		VText.TextTransparency = 1;

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,VText,0.5,nil,{
				TextTransparency = 0,
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,block,0.5,nil,{
				BackgroundTransparency = 0.5,
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.3,
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,KeybindFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
				Size = UDim2.new(1, -2, 0, 35)
			})
		end;

		Airflow:Hover(KeybindFrame);

		local UpdateScale = function()
			local BindLabelScale = TextService:GetTextSize(VText.Text,VText.TextSize,VText.Font,Vector2.new(math.huge,math.huge));

			TweenService:Create(block,TweenInfo.new(0.1),{
				Size = UDim2.new(0, BindLabelScale.X + 22, 0, 22)
			}):Play();
		end;

		UpdateScale();

		local IsBinding = false;
		Airflow:NewInput(block,function()
			if IsBinding then
				return;
			end;

			VText.Text = "...";

			UpdateScale();

			local Selected = nil;
			while not Selected do
				local Key = UserInputService.InputBegan:Wait();

				if Key.KeyCode ~= Enum.KeyCode.Unknown then
					Selected = Key.KeyCode;
				else
					if Key.UserInputType == Enum.UserInputType.MouseButton1 then
						Selected = "MouseLeft";
					elseif Key.UserInputType == Enum.UserInputType.MouseButton2 then
						Selected = "MouseRight";
					end;
				end;
			end;

			config.Default = Selected;

			VText.Text = GetItem(Selected);

			UpdateScale();

			IsBinding = false;

			ElementConfigs["Keybind_"..config.Name.."_"..tostring(ID)] = {
				Value = (typeof(Selected) == "string" and Selected or Selected.Name),
			};

			config.Callback(typeof(Selected) == "string" and Selected or Selected.Name);
		end);

		ElementConfigs["Keybind_"..config.Name.."_"..tostring(ID)] = {
			Value = (typeof(config.Default) == "string" and config.Default or config.Default.Name),
		};

		ElementId += 1;

		local tableback  ={
			Edit = function(self , Value)
				PText.Text = Value				
			end,

			SetValue = function(self , Value)
				config.Default = Value;
				VText.Text = GetItem(config.Default);

				UpdateScale();

				local Key = (typeof(config.Default) == "string" and config.Default or config.Default.Name);

				ElementConfigs["Keybind_"..config.Name.."_"..tostring(ID)] = {
					Value = Key,
				};

				config.Callback(Key);
			end,

			Visible = function(self , Value)
				KeybindFrame.Visible = Value		
			end,

			Destroy = function(self)
				KeybindFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(KeybindFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
						Size = UDim2.new(1, -2, 0, 35)
					})

					Airflow:CreateAnimation(block,0.6,nil,{
						BackgroundTransparency = 0.5,
					})

					Airflow:CreateAnimation(PText,0.7,nil,{
						TextTransparency = 0.3,
					})

					Airflow:CreateAnimation(VText,0.6,nil,{
						TextTransparency = 0,
					})
				else
					Airflow:CreateAnimation(KeybindFrame,0.5,nil,{
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -6, 0, 35)
					})

					Airflow:CreateAnimation(block,0.5,nil,{
						BackgroundTransparency = 1,
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1,
					})

					Airflow:CreateAnimation(VText,0.5,nil,{
						TextTransparency = 1,
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Keybind",
			API = tableback,
			IDCode = "Keybind_"..config.Name.."_"..tostring(ID),
		};

		return tableback
	end;

	function elements:AddTextbox(config)
		config = config or {};
		config.Name = config.Name or "TextBox";
		config.Default = config.Default or "";
		config.Placeholder = config.Placeholder or "	";
		config.Numeric = config.Numeric or false;
		config.Finished = config.Finished or false;
		config.Callback = config.Callback or function() end;

		local ID = ElementId;

		local TextboxFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local block = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local TextBox = Instance.new("TextBox")

		TextboxFrame.Name = Airflow:RandomString()
		TextboxFrame.Parent = element
		TextboxFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		TextboxFrame.BackgroundTransparency = 1
		TextboxFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		TextboxFrame.BorderSizePixel = 0
		TextboxFrame.ClipsDescendants = true
		TextboxFrame.Size = UDim2.new(1, -2, 0, 45)
		TextboxFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = TextboxFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = TextboxFrame
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		block.Name = Airflow:RandomString()
		block.Parent = TextboxFrame
		block.AnchorPoint = Vector2.new(1, 0.5)
		block.BackgroundColor3 = Color3.fromRGB(36, 35, 35)
		block.BackgroundTransparency = 1
		block.BorderColor3 = Color3.fromRGB(0, 0, 0)
		block.BorderSizePixel = 0
		block.ClipsDescendants = true
		block.Position = UDim2.new(1, -10, 0.5, 0)
		block.Size = UDim2.new(0, 65, 0, 25)
		block.ZIndex = 7

		UICorner_2.CornerRadius = UDim.new(0, 4)
		UICorner_2.Parent = block

		TextBox.Parent = block
		TextBox.AnchorPoint = Vector2.new(0.5, 0.5)
		TextBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		TextBox.BackgroundTransparency = 1.000
		TextBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
		TextBox.BorderSizePixel = 0
		TextBox.Position = UDim2.new(0.5, 0, 0.5, 0)
		TextBox.Size = UDim2.new(1, -10, 1, -5)
		TextBox.ZIndex = 8
		TextBox.ClearTextOnFocus = false
		TextBox.Font = Enum.Font.GothamMedium
		TextBox.PlaceholderText = config.Placeholder
		TextBox.Text = config.Default
		TextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
		TextBox.TextSize = 10.000
		TextBox.TextTransparency = 1;
		TextBox.TextXAlignment = Enum.TextXAlignment.Left

		local Update = function()
			local scale = TextService:GetTextSize(TextBox.Text,TextBox.TextSize,TextBox.Font,Vector2.new(math.huge,math.huge));
			local Base = TextService:GetTextSize(TextBox.PlaceholderText,TextBox.TextSize,TextBox.Font,Vector2.new(math.huge,math.huge));
			local Sty = TextService:GetTextSize(PText.Text,PText.TextSize,PText.Font,Vector2.new(math.huge,math.huge));

			local MainScale = ((scale.X > Base.X) and scale.X) or Base.X;

			if scale.X > (Base.X + 5) then
				TextBox.TextXAlignment = Enum.TextXAlignment.Left;
			else
				TextBox.TextXAlignment = Enum.TextXAlignment.Center;
			end;

			Airflow:CreateAnimation(block,0.3,nil,{
				Size = UDim2.new(0, math.min(MainScale + 10,TextboxFrame.AbsoluteSize.X - (Sty.X + 25)), 0, 25)
			})
		end;

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,block,0.5,nil,{
				BackgroundTransparency = 0.500
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.3
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,TextBox,0.5,nil,{
				TextTransparency = 0
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,TextboxFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
			})
		end;

		Update();

		FunalityConnect(TextBox:GetPropertyChangedSignal('Text'),Update);

		ElementConfigs["TextBox_"..config.Name.."_"..tostring(ID)] = {
			Value = config.Default,
		};

		local parse = function(text)
			if not text then
				return "";	
			end;

			if config.Numeric then
				local out = string.gsub(tostring(text), '[^0-9.]', '')

				if tonumber(out) then
					return tonumber(out);
				end;

				return nil;
			end;

			return text;
		end;

		Airflow:Hover(TextboxFrame);

		if config.Finished then

			FunalityConnect(TextBox:GetPropertyChangedSignal('Text'),function()
				TextBox.Text = parse(TextBox.Text);
			end);

			FunalityConnect(TextBox.FocusLost,function()
				local value = parse(TextBox.Text);

				if value then
					TextBox.Text = tostring(value);
					config.Callback(value);
				end;

				ElementConfigs["TextBox_"..config.Name.."_"..tostring(ID)] = {
					Value = value,
				};
			end)

		else
			FunalityConnect(TextBox:GetPropertyChangedSignal('Text'),function()
				local value = parse(TextBox.Text);

				if value then
					TextBox.Text = tostring(value);

					config.Callback(value);
				else
					TextBox.Text = string.gsub(TextBox.Text, '[^0-9.]', '');
				end;

				ElementConfigs["TextBox_"..config.Name.."_"..tostring(ID)] = {
					Value = value,
				};
			end);
		end;

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value;
			end,

			SetValue = function(self , value)
				TextBox.Text = parse(value);

				ElementConfigs["TextBox_"..config.Name.."_"..tostring(ID)] = {
					Value = parse(value),
				};

				config.Callback(value);
			end,

			Visible = function(self , Value)
				TextboxFrame.Visible = Value		
			end,

			Destroy = function(self)
				TextboxFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(block,0.7,nil,{
						BackgroundTransparency = 0.500
					})

					Airflow:CreateAnimation(PText,0.7,nil,{
						TextTransparency = 0.3
					})

					Airflow:CreateAnimation(TextBox,0.7,nil,{
						TextTransparency = 0
					})

					Airflow:CreateAnimation(TextboxFrame,0.6,nil,{
						BackgroundTransparency = 0.800,
					})

				else
					Airflow:CreateAnimation(block,0.5,nil,{
						BackgroundTransparency = 1
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(TextBox,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(TextboxFrame,0.5,nil,{
						BackgroundTransparency = 1,
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "TextBox",
			API = tableback,
			IDCode = "TextBox_"..config.Name.."_"..tostring(ID),
		};

		return tableback
	end;

	function elements:AddColorPicker(config)
		config = config or {};
		config.Name = config.Name or "ColorPicker";
		config.Default = config.Default or Color3.fromRGB(255,255,255);
		config.Callback = config.Callback or function() end;

		local ID = ElementId;
		local ColorPickerFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local block = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local UIStroke = Instance.new("UIStroke")
		local TextButton = Instance.new("TextButton")

		ColorPickerFrame.Name = Airflow:RandomString()
		ColorPickerFrame.Parent = element;
		ColorPickerFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		ColorPickerFrame.BackgroundTransparency = 1
		ColorPickerFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ColorPickerFrame.BorderSizePixel = 0
		ColorPickerFrame.Size = UDim2.new(1, -2, 0, 40)
		ColorPickerFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = ColorPickerFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = ColorPickerFrame
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true

		PText.TextXAlignment = Enum.TextXAlignment.Left

		block.Name = Airflow:RandomString()
		block.Parent = ColorPickerFrame
		block.AnchorPoint = Vector2.new(1, 0.5)
		block.BackgroundColor3 = config.Default;
		block.BorderColor3 = Color3.fromRGB(0, 0, 0)
		block.BorderSizePixel = 0
		block.Position = UDim2.new(1, -10, 0.5, 0)
		block.Size = UDim2.new(0, 45, 0, 20)
		block.ZIndex = 7
		block.BackgroundTransparency = 1;

		UICorner_2.CornerRadius = UDim.new(0, 4)
		UICorner_2.Parent = block

		UIStroke.Transparency = 0.380
		UIStroke.Color = Color3.fromRGB(88, 88, 88)
		UIStroke.Parent = block

		TextButton.Parent = ColorPickerFrame
		TextButton.BackgroundTransparency = 1.000
		TextButton.Size = UDim2.new(1, 0, 1, 0)
		TextButton.ZIndex = 16
		TextButton.TextTransparency = 1.000

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,block,0.5,nil,{
				BackgroundTransparency = 0
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.3
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,ColorPickerFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
			})
		end;

		local Detector = function(color)
			config.Default = color;

			local R,G,B = color.R * 255,color.G * 255,color.B * 255;

			Airflow:CreateAnimation(block,0.7,nil,{
				BackgroundColor3 = config.Default;
			});

			ElementConfigs["ColorPicker_"..config.Name.."_"..tostring(ID)] = {
				Value = {R,G,B},
			};

			config.Callback(color);
		end;


		do
			local R,G,B = config.Default.R * 255,config.Default.G * 255,config.Default.B * 255;

			ElementConfigs["ColorPicker_"..config.Name.."_"..tostring(ID)] = {
				Value = {R,G,B},
			};
		end;

		FunalityConnect(TextButton.MouseButton1Click,function()
			task.wait();
			Airflow.Features.ColorPickerToggle = not Airflow.Features.ColorPickerToggle;
			Airflow.Features:SetColor(config.Default);
			Airflow.Features:OnColorPicker(Airflow.Features.ColorPickerToggle);
			Airflow.Features:SetPosition(UDim2.fromOffset(block.AbsolutePosition.X,block.AbsolutePosition.Y));
			Airflow.Features.Callback = Detector;
		end)

		Airflow:Hover(ColorPickerFrame);

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value;
			end,

			SetValue = function(self , value)
				return Detector(value);
			end,

			Visible = function(self , Value)
				ColorPickerFrame.Visible = Value		
			end,

			Destroy = function(self)
				ColorPickerFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(ColorPickerFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
					})

					Airflow:CreateAnimation(PText,0.6,nil,{
						TextTransparency = 0.3
					})

					Airflow:CreateAnimation(block,0.7,nil,{
						BackgroundTransparency = 0,
						BackgroundColor3 = config.Default,
					})
				else
					Airflow:CreateAnimation(ColorPickerFrame,0.5,nil,{
						BackgroundTransparency = 1,
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(block,0.5,nil,{
						BackgroundTransparency = 1,
						BackgroundColor3 = Color3.fromRGB(0,0,0),
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "ColorPicker",
			API = tableback,
			IDCode = "ColorPicker_"..config.Name.."_"..tostring(ID),
		};

		return tableback
	end;

	function elements:AddParagraph(config)
		config = config or {};
		config.Name = config.Name or "Paragraph";
		config.Content = config.Content or nil;

		local ID = ElementId;
		local ParagraphFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local SText = Instance.new("TextLabel")

		ParagraphFrame.Name = Airflow:RandomString()
		ParagraphFrame.Parent = element
		ParagraphFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		ParagraphFrame.BackgroundTransparency = 1
		ParagraphFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ParagraphFrame.BorderSizePixel = 0
		ParagraphFrame.ClipsDescendants = true
		ParagraphFrame.Size = UDim2.new(1, -2, 0, 45)
		ParagraphFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = ParagraphFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = ParagraphFrame
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0, 4)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		SText.Name = Airflow:RandomString()
		SText.Parent = ParagraphFrame
		SText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		SText.BackgroundTransparency = 1.000
		SText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		SText.BorderSizePixel = 0
		SText.Position = UDim2.new(0, 10, 0, 25)
		SText.Size = UDim2.new(1, 50, 1, -25)
		SText.ZIndex = 7
		SText.Font = Enum.Font.GothamMedium
		SText.Text = config.Content or "";
		SText.TextColor3 = Color3.fromRGB(255, 255, 255)
		SText.TextSize = 11.000
		SText.TextTransparency = 1
		SText.TextWrapped = true
		SText.TextXAlignment = Enum.TextXAlignment.Left
		SText.TextYAlignment = Enum.TextYAlignment.Top

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,SText,0.5,nil,{
				TextTransparency = 0.300
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.200
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,ParagraphFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
			})
		end;

		Airflow:Hover(ParagraphFrame);

		local updateScale = function()

			if config.Content or SText.Text:Byte() then
				local SizeY = 27;

				local size = TextService:GetTextSize(SText.Text,SText.TextSize,SText.Font,Vector2.new(math.huge,math.huge));

				SizeY += size.Y;

				Airflow:CreateAnimation(ParagraphFrame,0.4,nil,{
					Size = UDim2.new(1, -2,0, SizeY + 10)
				});
			else
				Airflow:CreateAnimation(ParagraphFrame,0.4,nil,{
					Size = UDim2.new(1, -2,0, 27)
				});
			end;
		end;

		task.delay(0.4,updateScale)

		ElementId += 1;

		local tableback = {
			EditName = function(self , Value)
				PText.Text = Value;
				updateScale();
			end,

			EditContent = function(self , Value)
				SText.Text = Value;
				updateScale();
			end,

			Visible = function(self , Value)
				ParagraphFrame.Visible = Value		
			end,

			Destroy = function(self)
				ParagraphFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(ParagraphFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
					})

					Airflow:CreateAnimation(PText,0.6,nil,{
						TextTransparency = 0.200
					})

					Airflow:CreateAnimation(SText,0.7,nil,{
						TextTransparency = 0.300
					})
				else
					Airflow:CreateAnimation(ParagraphFrame,0.5,nil,{
						BackgroundTransparency = 1,
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(SText,0.5,nil,{
						TextTransparency = 1
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Paragraph",
			API = tableback,
			IDCode = "Paragraph_"..config.Name.."_"..tostring(ID),
		};

		return tableback;
	end;

	function elements:AddDropdown(config)
		config = config or {};
		config.Name = config.Name or "Dropdown";
		config.Values = config.Values or {};
		config.Default = config.Default or {};
		config.Multi = config.Multi or false;
		config.Callback = config.Callback or function() end;

		local parse = function(value)
			if not value then return 'NONE' end;

			local Out;

			if typeof(value) == 'table' then
				if #value > 0 then
					local x = {};

					for i,v in next , value do
						table.insert(x , tostring(v))
					end;

					Out = table.concat(x,' , ')
				else
					local x = {};

					for i,v in next , value do
						if v == true then

							table.insert(x , tostring(i))
						end			
					end;

					Out = table.concat(x,' , ')
				end;
			else
				Out = tostring(value);
			end;

			return Out;
		end;

		local ID = ElementId;
		local DropdownFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local block = Instance.new("Frame")
		local UICorner_2 = Instance.new("UICorner")
		local VText = Instance.new("TextLabel")
		local ImageLabel = Instance.new("ImageLabel")
		local DropdownInner = Instance.new("Frame")
		local UICorner_3 = Instance.new("UICorner")
		local LineV = Instance.new("Frame")
		local ScrollingFrame = Instance.new("ScrollingFrame")
		local UIListLayout = Instance.new("UIListLayout")

		DropdownFrame.Name = Airflow:RandomString()
		DropdownFrame.Parent = element
		DropdownFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		DropdownFrame.BackgroundTransparency = 1
		DropdownFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		DropdownFrame.BorderSizePixel = 0
		DropdownFrame.Size = UDim2.new(1, -6, 0, 25)
		DropdownFrame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = DropdownFrame

		PText.Name = Airflow:RandomString()
		PText.Parent = DropdownFrame
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 10, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextTransparency = 1
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left


		block.Name = Airflow:RandomString()
		block.Parent = DropdownFrame
		block.AnchorPoint = Vector2.new(1, 0.5)
		block.BackgroundColor3 = Color3.fromRGB(40,40,38)
		block.BackgroundTransparency = 1.000
		block.BorderColor3 = Color3.fromRGB(0, 0, 0)
		block.BorderSizePixel = 0
		block.Position = UDim2.new(1, -10, 0.5, 0)
		block.Size = UDim2.new(0, 65, 0, 30)
		block.ZIndex = 7

		UICorner_2.CornerRadius = UDim.new(0, 2)
		UICorner_2.Parent = block

		VText.Name = Airflow:RandomString()
		VText.Parent = block
		VText.AnchorPoint = Vector2.new(0, 0.5)
		VText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		VText.BackgroundTransparency = 1.000
		VText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		VText.BorderSizePixel = 0
		VText.Position = UDim2.new(0, 7, 0.5, 0)
		VText.Size = UDim2.new(1, -30, 0, 20)
		VText.ZIndex = 7
		VText.Font = Enum.Font.GothamMedium
		VText.Text = parse(config.Default)
		VText.TextColor3 = Color3.fromRGB(255, 255, 255)
		VText.TextSize = 14.000
		VText.TextWrapped = true
		VText.TextXAlignment = Enum.TextXAlignment.Left
		VText.TextTransparency = 1
		VText.TextTruncate = Enum.TextTruncate.SplitWord;

		ImageLabel.Parent = block
		ImageLabel.AnchorPoint = Vector2.new(1, 0.5)
		ImageLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ImageLabel.BackgroundTransparency = 1.000
		ImageLabel.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ImageLabel.BorderSizePixel = 0
		ImageLabel.Position = UDim2.new(1, -6, 0.5, 0)
		ImageLabel.Size = UDim2.new(0.5, 0, 0.5, 0)
		ImageLabel.SizeConstraint = Enum.SizeConstraint.RelativeYY
		ImageLabel.ZIndex = 8
		ImageLabel.Image = "rbxassetid://10709790948"
		ImageLabel.ImageTransparency = 1

		DropdownInner.Name = Airflow:RandomString()
		DropdownInner.AnchorPoint = Vector2.new(0.5,0)
		DropdownInner.Parent = block
		DropdownInner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		DropdownInner.BackgroundTransparency = 0.025
		DropdownInner.BorderColor3 = Color3.fromRGB(0, 0, 0)
		DropdownInner.BorderSizePixel = 0
		DropdownInner.ClipsDescendants = true
		DropdownInner.Position = UDim2.new(0.5, 0, 1, 0)
		DropdownInner.Size = UDim2.new(1, 0, 0, 0)
		DropdownInner.ZIndex = 100
		DropdownInner.Rotation = 0;
		DropdownInner.Active = true

		UICorner_3.CornerRadius = UDim.new(0, 2)
		UICorner_3.Parent = DropdownInner

		LineV.Name = Airflow:RandomString()
		LineV.Parent = DropdownInner
		LineV.BackgroundColor3 = Color3.fromRGB(63, 63, 63)
		LineV.BackgroundTransparency = 0.500
		LineV.BorderColor3 = Color3.fromRGB(0, 0, 0)
		LineV.BorderSizePixel = 0
		LineV.Size = UDim2.new(1, 0, 0, 1)
		LineV.ZIndex = 101

		ScrollingFrame.Parent = DropdownInner
		ScrollingFrame.Active = true
		ScrollingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		ScrollingFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ScrollingFrame.BackgroundTransparency = 1.000
		ScrollingFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ScrollingFrame.BorderSizePixel = 0
		ScrollingFrame.ClipsDescendants = true
		ScrollingFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
		ScrollingFrame.Size = UDim2.new(1, -5, 1, -4)
		ScrollingFrame.ZIndex = 104
		ScrollingFrame.ScrollBarThickness = 0

		UIListLayout.Parent = ScrollingFrame
		UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center;
		UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		UIListLayout.Padding = UDim.new(0, 6)

		if OnChange:GetAttribute('Value') then
			task.delay(0.5,Airflow.CreateAnimation,Airflow,ImageLabel,0.5,nil,{
				ImageTransparency = 0
			})


			task.delay(0.5,Airflow.CreateAnimation,Airflow,VText,0.5,nil,{
				TextTransparency = 0
			})

			task.delay(0.5,Airflow.CreateAnimation,Airflow,PText,0.5,nil,{
				TextTransparency = 0.300
			})

			task.delay(0.4,Airflow.CreateAnimation,Airflow,DropdownFrame,0.5,nil,{
				BackgroundTransparency = 0.800,
				Size = UDim2.new(1, -2, 0, 35)
			})
		end;

		FunalityConnect(UIListLayout:GetPropertyChangedSignal('AbsoluteContentSize'),function() 
			ScrollingFrame.CanvasSize = UDim2.fromOffset(0,UIListLayout.AbsoluteContentSize.Y + 2)
		end);

		local IsDefault = function(val)
			if typeof(config.Default) == 'table' then
				if table.find(config.Default,val) or config.Default[val] then
					return true;
				end;
			else
				if config.Default == val then
					return true
				end
			end;
		end;

		local scale = TextService:GetTextSize(VText.Text,VText.TextSize,VText.Font,Vector2.new(math.huge,math.huge));
		local LongestSize = scale.X;

		local refresh = function()
			for i,v in next,  ScrollingFrame:GetChildren() do
				if v:IsA('TextButton') then
					v:Destroy();
				end;
			end;

			if config.Multi then
				local SelectedItems = {};

				for i,v in next , config.Values do
					local InputButton = Instance.new("TextButton")

					InputButton.Name = Airflow:RandomString()
					InputButton.Parent = ScrollingFrame;
					InputButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					InputButton.BackgroundTransparency = 1.000
					InputButton.BorderColor3 = Color3.fromRGB(0, 0, 0)
					InputButton.BorderSizePixel = 0
					InputButton.Size = UDim2.new(1, -3, 0, 20)
					InputButton.ZIndex = 105
					InputButton.Font = Enum.Font.GothamMedium
					InputButton.Text = string.rep(" ",2)..tostring(v)
					InputButton.TextColor3 = Color3.fromRGB(255, 255, 255)
					InputButton.TextSize = 14.000
					InputButton.TextTransparency = 0.5
					InputButton.TextXAlignment = Enum.TextXAlignment.Left

					if IsDefault(v) then
						InputButton.TextTransparency = 0;
						SelectedItems[v] = true;
					end;

					local scale = TextService:GetTextSize(InputButton.Text,InputButton.TextSize,InputButton.Font,Vector2.new(math.huge,math.huge));

					if scale.X > LongestSize then
						LongestSize = scale.X;
					end;

					FunalityConnect(InputButton.MouseButton1Click,function()
						SelectedItems[v] = not SelectedItems[v];

						if SelectedItems[v] then
							InputButton.TextTransparency = 0;
						else
							InputButton.TextTransparency = 0.5;
						end;

						config.Default = SelectedItems;
						VText.Text = parse(SelectedItems)

						ElementConfigs["Dropdown_"..config.Name.."_"..tostring(ID)] = {
							Value = SelectedItems,
						};

						config.Callback(SelectedItems)
					end)
				end;
			else
				local SelectedItem;
				for i,v in next , config.Values do
					local InputButton = Instance.new("TextButton")

					InputButton.Name = Airflow:RandomString()
					InputButton.Parent = ScrollingFrame;
					InputButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					InputButton.BackgroundTransparency = 1.000
					InputButton.BorderColor3 = Color3.fromRGB(0, 0, 0)
					InputButton.BorderSizePixel = 0
					InputButton.Size = UDim2.new(1,-3, 0, 15)
					InputButton.ZIndex = 105
					InputButton.Font = Enum.Font.GothamMedium
					InputButton.Text = string.rep(" ",2)..tostring(v)
					InputButton.TextColor3 = Color3.fromRGB(255, 255, 255)
					InputButton.TextSize = 14.000
					InputButton.TextTransparency = 0.5
					InputButton.TextXAlignment = Enum.TextXAlignment.Left


					if v == config.Default then
						InputButton.TextTransparency = 0;
						SelectedItem = InputButton;
					end;

					local scale = TextService:GetTextSize(InputButton.Text,InputButton.TextSize,InputButton.Font,Vector2.new(math.huge,math.huge));

					if scale.X > LongestSize then
						LongestSize = scale.X;
					end;

					FunalityConnect(InputButton.MouseButton1Click,function()
						if SelectedItem then
							SelectedItem.TextTransparency = 0.5;
						end;

						InputButton.TextTransparency = 0;
						SelectedItem = InputButton;

						VText.Text = parse(v)
						config.Default = v;

						ElementConfigs["Dropdown_"..config.Name.."_"..tostring(ID)] = {
							Value = v,
						};

						config.Callback(v)
					end)
				end;
			end;
		end;

		local UpdateValueText = function()
			local scale = TextService:GetTextSize(VText.Text,VText.TextSize,VText.Font,Vector2.new(math.huge,math.huge));

			Airflow:CreateAnimation(VText,0.65,nil,{
				Position = UDim2.new(0, 23, 0.5, 0),
				Size = UDim2.new(1, -45,0, 20)
			})
		end;

		ElementConfigs["Dropdown_"..config.Name.."_"..tostring(ID)] = {
			Value = config.Default,
		};

		refresh();

		local ToggleValue = false;

		local Change = function(Value)
			ToggleValue = Value;
			local scale = TextService:GetTextSize(VText.Text,VText.TextSize,VText.Font,Vector2.new(math.huge,math.huge));

			local NameScale = TextService:GetTextSize(PText.Text,PText.TextSize,PText.Font,Vector2.new(math.huge,math.huge));

			local MaxSize = math.max(75, (200 - NameScale.X) + math.max(0, DropdownFrame.AbsoluteSize.X) / 10);

			if Value then
				local TargetScale = (scale.X > LongestSize and scale.X) or LongestSize;

				Airflow:CreateAnimation(block,0.35,nil,{
					BackgroundTransparency = 0.5,
					Size = UDim2.new(0, math.clamp((TargetScale + 15) + 37,75,MaxSize),0, 30)
				})

				Airflow:CreateAnimation(DropdownInner,0.5,nil,{
					Size = UDim2.new(0,math.clamp((TargetScale + 15) + 37,75,MaxSize),0,math.min(UIListLayout.AbsoluteContentSize.Y + 11,150))
				})

				Airflow:CreateAnimation(ScrollingFrame,0.5,nil,{
					Position = UDim2.new(0.5, 0, 0.5, 0)
				})

				Airflow:CreateAnimation(ImageLabel,0.4,nil,{
					Rotation = -180
				})

				Airflow:CreateAnimation(VText,0.65,nil,{
					Position = UDim2.new(0, 7, 0.5, 0),
					Size = UDim2.new(1, -30, 0, 20)
				})

				DropdownInner.Rotation = 0;
			else
				DropdownInner.Rotation = 0;

				Airflow:CreateAnimation(ScrollingFrame,0.5,nil,{
					Position = UDim2.new(0.65, 0, 0.5, 0)
				})

				Airflow:CreateAnimation(ImageLabel,0.4,nil,{
					Rotation = 0
				})

				Airflow:CreateAnimation(block,0.75,nil,{
					BackgroundTransparency = 1,
					Size = UDim2.new(0, math.clamp((scale.X + 15) + 37,75,MaxSize),0, 30)
				})

				Airflow:CreateAnimation(DropdownInner,0.4,nil,{
					Size = UDim2.new(0, math.clamp((scale.X + 15) + 37,75,MaxSize),0, 0)
				})

				UpdateValueText();
			end;
		end;

		FunalityConnect(UserInputService.InputBegan,function(sts)
			if sts.UserInputType == Enum.UserInputType.MouseButton1 or sts.UserInputType == Enum.UserInputType.Touch then
				if not Airflow:IsMouseOverFrame(DropdownFrame) and not Airflow:IsMouseOverFrame(DropdownInner) then
					Change(false)
				end;
			end
		end)

		Airflow:NewInput(DropdownFrame,function()
			refresh();

			ToggleValue = not ToggleValue;
			Change(ToggleValue)
		end);

		Airflow:Hover(DropdownFrame);

		Change(false);

		UpdateValueText();

		ElementId += 1;

		local tableback = {
			Edit = function(self , Value)
				PText.Text = Value;
			end,

			SetValues = function(self , Value)
				config.Values = Value;
			end,

			SetDefault = function(self , Value)
				config.Default = Value;
				VText.Text = parse(Value);

				ElementConfigs["Dropdown_"..config.Name.."_"..tostring(ID)] = {
					Value = Value,
				};

				Change(ToggleValue);

				config.Callback(Value)
			end,

			Visible = function(self , Value)
				DropdownFrame.Visible = Value		
			end,

			Destroy = function(self)
				DropdownFrame:Destroy();		
			end,

			Signal = FunalityConnect(OnChange.Event,function(value)
				if value then
					task.wait(delayTick);

					Airflow:CreateAnimation(DropdownFrame,0.7,nil,{
						BackgroundTransparency = 0.800,
						Size = UDim2.new(1, -2, 0, 35)
					})

					Airflow:CreateAnimation(PText,0.6,nil,{
						TextTransparency = 0.300
					})

					Airflow:CreateAnimation(VText,0.7,nil,{
						TextTransparency = 0
					})

					Airflow:CreateAnimation(ImageLabel,0.7,nil,{
						ImageTransparency = 0
					})
				else
					Airflow:CreateAnimation(DropdownFrame,0.5,nil,{
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -6, 0, 35)
					})

					Airflow:CreateAnimation(PText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(VText,0.5,nil,{
						TextTransparency = 1
					})

					Airflow:CreateAnimation(ImageLabel,0.5,nil,{
						ImageTransparency = 1
					})
				end
			end)
		};

		ElementIDs[ID] = {
			Name = config.Name,
			ID = ID,
			Type = "Dropdown",
			API = tableback,
			IDCode = "Dropdown_"..config.Name.."_"..tostring(ID),
		};

		return tableback;
	end;

	function elements:GetElementFromKey(key)
		local _V = string.split(key,'_');

		local ID = _V[#_V];

		return ElementIDs[ID] or ElementIDs[tostring(ID)] or (function()
			for i,v in next , ElementIDs do
				if v.IDCode == key then
					return v;
				end;
			end;
		end)();
	end;

	function elements:GetConfigs()
		return ElementConfigs;
	end;

	function elements:GetElementFromId(id)
		return ElementIDs[id];
	end;

	function elements:GetInfo()
		return ElementIDs;
	end;

	return elements;
end;

function Airflow:Init(config)
	config = config or {};
	config.Name = config.Name or "airflow";
	config.Logo = config.Logo or Airflow.Config.Logo;
	config.Scale = config.Scale or Airflow.Config.Scale;
	config.Hightlight = config.Highlight or config.Hightlight or Airflow.Config.Hightlight;
	config.Keybind = config.Keybind or Airflow.Config.Keybind;
	config.Resizable = config.Resizable or Airflow.Config.Resizable;
	config.UnlockMouse = config.UnlockMouse or Airflow.Config.UnlockMouse;
	config.IconSize = config.IconSize or Airflow.Config.IconSize;
	config.Version = config.Version or "1.0";

	local Response = {
		TabElements = {};
		OpenedTab = nil;
		Toggle = true,
		Hightlight = config.Hightlight,
		FirstToggle = true;
		UnlockMouse = config.UnlockMouse;
		TabConfig = {};
	};

	local AirflowWindow = Instance.new("ScreenGui")
	Response.Root=AirflowWindow
	Response.VisibilityChanged=Instance.new("BindableEvent",AirflowWindow)
	local WindowFrame = Instance.new("Frame")
	local UICorner = Instance.new("UICorner")
	local MainFrame = Instance.new("Frame")
	local TabElements = Instance.new("Frame")
	local TabInputs = Instance.new("Frame")
	local ListInputs = Instance.new("ScrollingFrame")
	local UIListLayout = Instance.new("UIListLayout")
	local LineH = Instance.new("Frame")
	local LineV = Instance.new("Frame")
	local UIStroke = Instance.new("UIStroke")
	local UIGradient = Instance.new("UIGradient")
	local Headers = Instance.new("Frame")
	local UIListLayout_2 = Instance.new("UIListLayout")
	local Icon = Instance.new("ImageLabel")
	local UICorner_2 = Instance.new("UICorner")
	local windowName = Instance.new("TextLabel")
	local static = Instance.new("ImageLabel")

	FunalityConnect(WindowFrame:GetPropertyChangedSignal('BackgroundTransparency'),function()
		if WindowFrame.BackgroundTransparency < 0.9 then
			WindowFrame.Visible = true
		else
			WindowFrame.Visible = false
		end;
	end)

	local ToggleWindow = function(value)
		Response.Toggle=value
		Response.VisibilityChanged:Fire(value)
		if value then
			if config.Resizable then
				Airflow:CreateAnimation(WindowFrame,0.5,nil,{
					Position = UDim2.new(0,WindowFrame.Position.X.Offset - 25,0,WindowFrame.Position.Y.Offset - 25)
				})
			end;

			Airflow:CreateAnimation(WindowFrame,0.5,nil,{
				Size = config.Scale;
				BackgroundTransparency = 0.600;
			})

			Airflow:CreateAnimation(MainFrame,0.45,nil,{
				BackgroundTransparency = 0.3;
			})

			Airflow:CreateAnimation(LineH,0.45,nil,{
				BackgroundTransparency = 0.5;
			})

			Airflow:CreateAnimation(LineV,0.45,nil,{
				BackgroundTransparency = 0.5;
			})

			Airflow:CreateAnimation(UIStroke,0.45,nil,{
				Transparency = 0.570;
			})

			Airflow:CreateAnimation(Icon,0.7,nil,{
				ImageTransparency = 0;
			})

			Airflow:CreateAnimation(static,0.45,nil,{
				ImageTransparency = 0.95;
			})

			Airflow:CreateAnimation(TabInputs,0.45,nil,{
				Position = UDim2.new(0,0,0,0)
			})

			Airflow:CreateAnimation(windowName,0.7,nil,{
				TextTransparency = 0.4;
			})

			if Response.OpenedTab then
				Response.OpenedTab(true)
			end;
		else
			for i,ChaValue in next,Response.TabElements do
				ChaValue(false);
			end;

			if config.Resizable then
				Airflow:CreateAnimation(WindowFrame,0.5,nil,{
					Position = UDim2.new(0,WindowFrame.Position.X.Offset + 25,0,WindowFrame.Position.Y.Offset + 25)
				})
			end;

			Airflow:CreateAnimation(WindowFrame,0.5,nil,{
				Size = UDim2.new(config.Scale.X.Scale,config.Scale.X.Offset - 50,config.Scale.Y.Scale,config.Scale.Y.Offset - 50);
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(MainFrame,0.45,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(LineH,0.45,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(LineV,0.45,nil,{
				BackgroundTransparency = 1;
			})

			Airflow:CreateAnimation(UIStroke,0.45,nil,{
				Transparency = 1;
			})

			Airflow:CreateAnimation(Icon,0.45,nil,{
				ImageTransparency = 1;
			})

			Airflow:CreateAnimation(static,0.45,nil,{
				ImageTransparency = 1;
			})

			Airflow:CreateAnimation(windowName,0.45,nil,{
				TextTransparency = 1;
			})

			Airflow:CreateAnimation(TabInputs,0.45,nil,{
				Position = UDim2.fromOffset(-155,0)
			})

			if Response.FirstToggle then
				Response.FirstToggle = false;
				Airflow:Notify({
					Title = "Keybind",
					Content = "press "..tostring(typeof(config.Keybind) == "string" and config.Keybind or config.Keybind.Name).." to open/close ui"
				})
			end
		end;
	end;

	function Response:SetVisible(value) ToggleWindow(value==true)end
	task.delay(0.5,function()
		if Airflow.Features.ColorPickerRoot then
			Airflow.Features.ColorPickerRoot.Parent = AirflowWindow;
		end;
	end)

	AirflowWindow.Name = ".Airflow="..Airflow:RandomString()
	AirflowWindow.Parent = CoreGui;
	AirflowWindow.ResetOnSpawn = false
	AirflowWindow.IgnoreGuiInset = true;
	AirflowWindow.ZIndexBehavior = Enum.ZIndexBehavior.Global;

	
	local blurReady,blurError=pcall(function()Airflow:Blur(WindowFrame)end)
	if not blurReady then warn("funality: optional menu blur disabled: "..tostring(blurError))end

	WindowFrame.Active = true;
	WindowFrame.Name = Airflow:RandomString()
	WindowFrame.Parent = AirflowWindow
	WindowFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	WindowFrame.BackgroundColor3 = Color3.fromRGB(166, 166, 166)
	WindowFrame.BackgroundTransparency = 1
	WindowFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	WindowFrame.BorderSizePixel = 0
	WindowFrame.ClipsDescendants = true
	WindowFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	WindowFrame.Size = UDim2.new(config.Scale.X.Scale,config.Scale.X.Offset - 50,config.Scale.Y.Scale,config.Scale.Y.Offset - 50);

	UICorner.CornerRadius = UDim.new(0, 2)
	UICorner.Parent = WindowFrame

	MainFrame.Name = Airflow:RandomString()
	MainFrame.Parent = WindowFrame
	MainFrame.AnchorPoint = Vector2.new(0, 1)
	MainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	MainFrame.BackgroundTransparency = 1
	MainFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	MainFrame.BorderSizePixel = 0
	MainFrame.ClipsDescendants = true
	MainFrame.Position = UDim2.new(0, 0, 1, 0)
	MainFrame.Size = UDim2.new(1, 0, 1, -40)
	MainFrame.ZIndex = 2

	TabElements.Name = Airflow:RandomString()
	TabElements.Parent = MainFrame
	TabElements.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	TabElements.BackgroundTransparency = 1.000
	TabElements.BorderColor3 = Color3.fromRGB(0, 0, 0)
	TabElements.BorderSizePixel = 0
	TabElements.Position = UDim2.new(0, 155, 0, 0)
	TabElements.Size = UDim2.new(1, -155, 1, 0)
	TabElements.ZIndex = 5

	TabInputs.Name = Airflow:RandomString()
	TabInputs.Parent = MainFrame
	TabInputs.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	TabInputs.BackgroundTransparency = 1.000
	TabInputs.BorderColor3 = Color3.fromRGB(0, 0, 0)
	TabInputs.BorderSizePixel = 0
	TabInputs.ClipsDescendants = true
	TabInputs.Position = UDim2.fromOffset(-155,0)
	TabInputs.Size = UDim2.new(0, 155, 1, 0)
	TabInputs.ZIndex = 5

	ListInputs.Name = Airflow:RandomString()
	ListInputs.Parent = TabInputs
	ListInputs.Active = true
	ListInputs.AnchorPoint = Vector2.new(0.5, 0.5)
	ListInputs.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ListInputs.BackgroundTransparency = 1.000
	ListInputs.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ListInputs.BorderSizePixel = 0
	ListInputs.ClipsDescendants = false
	ListInputs.Position = UDim2.new(0.5, 0, 0.5, 0)
	ListInputs.Size = UDim2.new(1, -5, 1, -10)
	ListInputs.ZIndex = 6
	ListInputs.ScrollBarThickness = 0

	UIListLayout.Parent = ListInputs
	UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout.Padding = UDim.new(0, 5)

	FunalityConnect(UIListLayout:GetPropertyChangedSignal('AbsoluteContentSize'),function()
		ListInputs.CanvasSize = UDim2.fromOffset(0,UIListLayout.AbsoluteContentSize.Y + 5)
	end)

	LineH.Name = Airflow:RandomString()
	LineH.Parent = MainFrame
	LineH.BackgroundColor3 = Color3.fromRGB(63, 63, 63)
	LineH.BackgroundTransparency = 1
	LineH.BorderColor3 = Color3.fromRGB(0, 0, 0)
	LineH.BorderSizePixel = 0
	LineH.Position = UDim2.new(0, 155, 0, 0)
	LineH.Size = UDim2.new(0, 1, 1, 0)
	LineH.ZIndex = 5

	LineV.Name = Airflow:RandomString()
	LineV.Parent = MainFrame
	LineV.BackgroundColor3 = Color3.fromRGB(63, 63, 63)
	LineV.BackgroundTransparency = 1
	LineV.BorderColor3 = Color3.fromRGB(0, 0, 0)
	LineV.BorderSizePixel = 0
	LineV.Size = UDim2.new(1, 0, 0, 1)
	LineV.ZIndex = 5

	UIStroke.Transparency = 1
	UIStroke.Color = Color3.fromRGB(255, 255, 255)
	UIStroke.Parent = WindowFrame

	UIGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(0, 0, 0)), ColorSequenceKeypoint.new(0.499, Color3.fromRGB(0, 0, 0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(177, 177, 177)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(177, 177, 177))}
	UIGradient.Rotation = -90;
	UIGradient.Parent = UIStroke;
	UIGradient.Offset = Vector2.new(0,-((MainFrame.AbsoluteSize.Y / WindowFrame.AbsoluteSize.Y) / 2.15));

	FunalityConnect(MainFrame:GetPropertyChangedSignal('Size'),function()
		UIGradient.Offset = Vector2.new(0,-((MainFrame.AbsoluteSize.Y / WindowFrame.AbsoluteSize.Y) / 2.15));
	end);

	Headers.Name = Airflow:RandomString()
	Headers.Parent = WindowFrame
	Headers.AnchorPoint = Vector2.new(0.5, 0)
	Headers.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Headers.BackgroundTransparency = 1.000
	Headers.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Headers.BorderSizePixel = 0
	Headers.Position = UDim2.new(0.5, 0, 0, 5)
	Headers.Size = UDim2.new(1, -15, 0, 30)
	Headers.ZIndex = 3

	UIListLayout_2.Parent = Headers
	UIListLayout_2.FillDirection = Enum.FillDirection.Horizontal
	UIListLayout_2.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UIListLayout_2.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout_2.VerticalAlignment = Enum.VerticalAlignment.Center
	UIListLayout_2.Padding = UDim.new(0, 3)

	Icon.Name = Airflow:RandomString()
	Icon.Parent = Headers
	Icon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Icon.BackgroundTransparency = 1.000
	Icon.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Icon.BorderSizePixel = 0
	Icon.Size = UDim2.new(0, config.IconSize, 0, config.IconSize)
	Icon.ZIndex = 5
	Icon.Image = config.Logo;
	Icon.ImageTransparency = 1

	UICorner_2.CornerRadius = UDim.new(1, 0)
	UICorner_2.Parent = Icon

	windowName.Name = Airflow:RandomString()
	windowName.Parent = Headers
	windowName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	windowName.BackgroundTransparency = 1.000
	windowName.BorderColor3 = Color3.fromRGB(0, 0, 0)
	windowName.BorderSizePixel = 0
	windowName.Size = UDim2.new(0, 50, 0, 20)
	windowName.Font = Enum.Font.GothamMedium
	windowName.Text = config.Name;
	windowName.TextColor3 = Color3.fromRGB(255, 255, 255)
	windowName.TextSize = 15.000
	windowName.TextTransparency = 1

	static.Name = Airflow:RandomString()
	static.Parent = WindowFrame
	static.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	static.BackgroundTransparency = 1.000
	static.BorderColor3 = Color3.fromRGB(0, 0, 0)
	static.BorderSizePixel = 0
	static.Size = UDim2.new(1, 0, 1, 0)
	static.ZIndex = -10
	static.Image = "rbxassetid://9579075682"
	static.ImageTransparency = 1
	static.ScaleType = Enum.ScaleType.Crop

	function Response:Update()
		local WindowNameSize = TextService:GetTextSize(windowName.Text,windowName.TextSize,windowName.Font,Vector2.new(math.huge,math.huge));

		windowName.Size = UDim2.new(0, WindowNameSize.X + 4, 0, 20)
	end;

	function Response:GetTabFromKey(key)
		for i,v in next , Response.TabConfig do
			if (v.Name.."_"..tostring(v.ID)) == key then
				return v;
			end;
		end;
	end;

	function Response:GetConfigs()
		local process = {};

		for i,v in next , Response.TabConfig do
			process[v.Name.."_"..tostring(v.ID)] = v:GetConfigs();
		end;

		process.VERSION = config.Version;

		return process;
	end;

	function Response:DrawTab(config) : Tab
		config = config or {};
		config.Name = config.Name or "Tab";
		config.Icon = config.Icon or "book";

		-- Button --
		local InputElement = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local Icon = Instance.new("ImageLabel")
		local UICorner_2 = Instance.new("UICorner")
		local PText = Instance.new("TextLabel")
		local hightlight = Instance.new("Frame")

		InputElement.Name = Airflow:RandomString()
		InputElement.Parent = ListInputs;
		InputElement.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		InputElement.BackgroundTransparency = 1
		InputElement.BorderColor3 = Color3.fromRGB(0, 0, 0)
		InputElement.BorderSizePixel = 0
		InputElement.ClipsDescendants = true
		InputElement.Size = UDim2.new(1, 0, 0, 40)
		InputElement.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = InputElement

		Icon.Name = Airflow:RandomString()
		Icon.Parent = InputElement
		Icon.AnchorPoint = Vector2.new(0, 0.5)
		Icon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Icon.BackgroundTransparency = 1.000
		Icon.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Icon.BorderSizePixel = 0
		Icon.Position = UDim2.new(0, 5, 0.5, 0)
		Icon.Size = UDim2.new(0, 19, 0, 19)
		Icon.ZIndex = 7
		Icon.Image = Airflow:GetIcon(config.Icon);

		UICorner_2.CornerRadius = UDim.new(1, 0)
		UICorner_2.Parent = Icon

		PText.Name = Airflow:RandomString()
		PText.Parent = InputElement
		PText.AnchorPoint = Vector2.new(0, 0.5)
		PText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		PText.BackgroundTransparency = 1.000
		PText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		PText.BorderSizePixel = 0
		PText.Position = UDim2.new(0, 30, 0.5, 0)
		PText.Size = UDim2.new(1, 50, 0, 20)
		PText.ZIndex = 7
		PText.Font = Enum.Font.GothamMedium
		PText.Text = config.Name;
		PText.TextColor3 = Color3.fromRGB(255, 255, 255)
		PText.TextSize = 13.000
		PText.TextWrapped = true
		PText.TextXAlignment = Enum.TextXAlignment.Left

		hightlight.Name = Airflow:RandomString()
		hightlight.Parent = InputElement
		hightlight.AnchorPoint = Vector2.new(1, 0.5)
		hightlight.BackgroundColor3 = Response.Hightlight
		hightlight.BorderColor3 = Color3.fromRGB(0, 0, 0)
		hightlight.BorderSizePixel = 0
		hightlight.Position = UDim2.new(1, 0, 0.5, 0)
		hightlight.Size = UDim2.new(0, 2, 1, 0)
		hightlight.ZIndex = 8

		-- Main Frame --
		local ListElemants = Instance.new("Frame")
		local ListLeft = Instance.new("ScrollingFrame")
		local UIListLayout = Instance.new("UIListLayout")
		local ListRight = Instance.new("ScrollingFrame")
		local UIListLayout_2 = Instance.new("UIListLayout")

		ListElemants.Name = Airflow:RandomString()
		ListElemants.Parent = TabElements;
		ListElemants.AnchorPoint = Vector2.new(0.5, 0.5)
		ListElemants.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ListElemants.BackgroundTransparency = 1.000
		ListElemants.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ListElemants.BorderSizePixel = 0
		ListElemants.Position = UDim2.new(0.5, 0, 0.5, 0)
		ListElemants.Size = UDim2.new(1, -5, 1, -8)
		ListElemants.ZIndex = 6

		ListLeft.Name = Airflow:RandomString()
		ListLeft.Parent = ListElemants
		ListLeft.Active = true
		ListLeft.AnchorPoint = Vector2.new(0.5, 0.5)
		ListLeft.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ListLeft.BackgroundTransparency = 1.000
		ListLeft.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ListLeft.BorderSizePixel = 0
		ListLeft.ClipsDescendants = false
		ListLeft.Position = UDim2.new(0.25, 0, 0.5, 0)
		ListLeft.Size = UDim2.new(0.5, -5, 1, -8)
		ListLeft.ZIndex = 6
		ListLeft.ScrollBarThickness = 0

		UIListLayout.Parent = ListLeft
		UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		UIListLayout.Padding = UDim.new(0, 5)
		FunalityConnect(UIListLayout:GetPropertyChangedSignal('AbsoluteContentSize'),function()
			ListLeft.CanvasSize = UDim2.fromOffset(0,UIListLayout.AbsoluteContentSize.Y + 5)
		end)

		ListRight.Name = Airflow:RandomString()
		ListRight.Parent = ListElemants
		ListRight.Active = true
		ListRight.AnchorPoint = Vector2.new(0.5, 0.5)
		ListRight.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ListRight.BackgroundTransparency = 1.000
		ListRight.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ListRight.BorderSizePixel = 0
		ListRight.ClipsDescendants = false
		ListRight.Position = UDim2.new(0.75, 0, 0.5, 0)
		ListRight.Size = UDim2.new(0.5, -5, 1, -8)
		ListRight.ZIndex = 6
		ListRight.ScrollBarThickness = 0

		UIListLayout_2.Parent = ListRight
		UIListLayout_2.HorizontalAlignment = Enum.HorizontalAlignment.Center
		UIListLayout_2.SortOrder = Enum.SortOrder.LayoutOrder
		UIListLayout_2.Padding = UDim.new(0, 5)
		FunalityConnect(UIListLayout_2:GetPropertyChangedSignal('AbsoluteContentSize'),function()
			ListRight.CanvasSize = UDim2.fromOffset(0,UIListLayout_2.AbsoluteContentSize.Y + 5)
		end)

		FunalityConnect(ListElemants:GetPropertyChangedSignal('Position'),function()
			if ListElemants.Position.Y.Scale >= 0.6 then
				ListElemants.Visible = false;
			else
				ListElemants.Visible = true;
			end;
		end)

		local DisabledText = Instance.new("TextLabel")

		DisabledText.Parent = ListElemants
		DisabledText.AnchorPoint = Vector2.new(0.5, 0.5)
		DisabledText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		DisabledText.BackgroundTransparency = 1.000
		DisabledText.BorderColor3 = Color3.fromRGB(0, 0, 0)
		DisabledText.BorderSizePixel = 0
		DisabledText.Position = UDim2.new(0.5, 0, 0.5, 0)
		DisabledText.Size = UDim2.new(1, 0, 1, 0)
		DisabledText.ZIndex = 5
		DisabledText.Font = Enum.Font.GothamMedium
		DisabledText.Text = ""
		DisabledText.TextColor3 = Color3.fromRGB(255, 255, 255)
		DisabledText.TextSize = 15.000
		DisabledText.TextTransparency = 1
		DisabledText.TextWrapped = true

		-- Interface --

		local Bindable = Instance.new('BindableEvent',InputElement);

		local LeftElements = Airflow:Elements(ListLeft,Bindable,Response,"Section_"..config.Name.."_"..config.Name.."_"..tostring(#Response.TabElements).."_LEFT");
		local RightElements = Airflow:Elements(ListLeft,Bindable,Response,"Section_"..config.Name.."_"..config.Name.."_"..tostring(#Response.TabElements).."_RIGHT");
		local TabTable = {
			Left = LeftElements,
			Right = RightElements,
			Disabled = false,
			Name = config.Name,
			Sections = {},
			ID = #Response.TabElements,
		};

		local ElementId = 1;

		local ChangeValue = function(value)
			if TabTable.Disabled then
				ListLeft.Visible = false;
				ListRight.Visible = false;
			else
				ListLeft.Visible = true;
				ListRight.Visible = true;
			end;

			if value then

				Airflow:CreateAnimation(hightlight,0.4,nil,{
					BackgroundTransparency = 0
				});

				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 0.8
				});

				Airflow:CreateAnimation(PText,0.4,nil,{
					TextTransparency = 0
				});

				Airflow:CreateAnimation(Icon,0.4,nil,{
					ImageTransparency = 0
				});

				Airflow:CreateAnimation(ListElemants,0.35,nil,{
					Position = UDim2.new(0.5, 0, 0.5, 0)
				})

				if Bindable:GetAttribute('Value') ~= value and not TabTable.Disabled then
					Bindable:Fire(true);
					Bindable:SetAttribute('Value',value);
				end;

				if TabTable.Disabled then
					Airflow:CreateAnimation(DisabledText,0.5,nil,{
						TextTransparency = 0.75
					})
				end;
			else
				if Bindable:GetAttribute('Value') ~= value and not TabTable.Disabled then
					Bindable:Fire(false);
					Bindable:SetAttribute('Value',value)
				end;

				if TabTable.Disabled then
					Airflow:CreateAnimation(DisabledText,0.35,nil,{
						TextTransparency = 1
					})
				end;

				Airflow:CreateAnimation(ListElemants,0.35,nil,{
					Position = UDim2.new(0.5, 0, 0.65, 0)
				})

				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 1
				});

				Airflow:CreateAnimation(hightlight,0.4,nil,{
					BackgroundTransparency = 1
				});

				Airflow:CreateAnimation(PText,0.4,nil,{
					TextTransparency = 0.3
				});

				Airflow:CreateAnimation(Icon,0.4,nil,{
					ImageTransparency = 0.3
				});
			end;
		end;

		if not Response.TabElements[1] then
			Response.OpenedTab = ChangeValue;
			ChangeValue(true);
		else
			ChangeValue(false);
			ListElemants.Visible = false;
			task.delay(0.5,Bindable.Fire,Bindable,false)
		end;

		FunalityConnect(InputElement.MouseEnter,function()
			if Response.OpenedTab ~= ChangeValue then
				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 0.85
				});
			else
				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 0.8
				});
			end;
		end);

		FunalityConnect(InputElement.MouseLeave,function()
			if Response.OpenedTab ~= ChangeValue then
				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 1
				});
			else
				Airflow:CreateAnimation(InputElement,0.4,nil,{
					BackgroundTransparency = 0.8
				});
			end;
		end);

		table.insert(Response.TabElements,ChangeValue);

		local Button = Airflow:NewInput(InputElement,function()
			for i,ChaValue in next,Response.TabElements do
				if ChaValue == ChangeValue then
					Response.OpenedTab = ChaValue;
					ChaValue(true);
				else
					ChaValue(false);
				end;
			end;
		end);

		Button.Modal = Response.UnlockMouse;

		function TabTable:Disable(value,reason)
			TabTable.Disabled = value;
			DisabledText.Text = tostring(reason or "");
		end;

		function TabTable:AddSection(config)
			config = config or {};
			config.Name = config.Name or "Section";
			config.Position = config.Position or "left";

			local Section = Instance.new("Frame")
			local LabelFrame = Instance.new("TextLabel")
			local UIListLayout = Instance.new("UIListLayout")

			Section.Name = Airflow:RandomString()
			Section.Parent = (string.lower(config.Position) == "left" and ListLeft) or ListRight;
			Section.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			Section.BackgroundTransparency = 1.000
			Section.BorderColor3 = Color3.fromRGB(0, 0, 0)
			Section.BorderSizePixel = 0
			Section.ClipsDescendants = true
			Section.Size = UDim2.new(1, 0, 0, 150)

			LabelFrame.Name = Airflow:RandomString()
			LabelFrame.Parent = Section
			LabelFrame.AnchorPoint = Vector2.new(0, 0.5)
			LabelFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			LabelFrame.BackgroundTransparency = 1.000
			LabelFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
			LabelFrame.BorderSizePixel = 0
			LabelFrame.Position = UDim2.new(0, 30, 0.5, 0)
			LabelFrame.Size = UDim2.new(1, -10, 0, 17)
			LabelFrame.ZIndex = 7
			LabelFrame.Font = Enum.Font.GothamMedium
			LabelFrame.Text = config.Name
			LabelFrame.TextColor3 = Color3.fromRGB(255, 255, 255)
			LabelFrame.TextSize = 13.000
			LabelFrame.TextWrapped = true
			LabelFrame.TextXAlignment = Enum.TextXAlignment.Left

			UIListLayout.Parent = Section
			UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
			UIListLayout.Padding = UDim.new(0, 5)

			FunalityConnect(Bindable.Event,function(value)
				if value then
					task.wait(0.1);

					Airflow:CreateAnimation(LabelFrame,1.2,nil,{
						TextTransparency = 0;
					})
				else
					Airflow:CreateAnimation(LabelFrame,0.5,nil,{
						TextTransparency = 1;
					})
				end
			end)

			FunalityConnect(UIListLayout:GetPropertyChangedSignal('AbsoluteContentSize'),function()
				Airflow:CreateAnimation(Section,0.4,Enum.EasingStyle.Quint,{
					Size = UDim2.new(1, 0, 0, UIListLayout.AbsoluteContentSize.Y + 4)
				});
			end);

			FunalityConnect(Section:GetPropertyChangedSignal("AbsoluteSize"),function()
				if Section.Size.Y.Offset >= UIListLayout.AbsoluteContentSize.Y then
					Section.ClipsDescendants = false;
				else
					Section.ClipsDescendants = true;
				end;
			end);

			local ID = "Section_"..config.Name.."_"..TabTable.Name.."_"..tostring(#Response.TabElements).."_"..tostring(ElementId);
			local SectionElements = Airflow:Elements(Section,Bindable,Response,ID);

			ElementId += 1;

			table.insert(TabTable.Sections,{
				Elements = SectionElements,
				ID = ID,
			})

			return SectionElements;
		end;

		function TabTable:GetSectionFromKey(idx)
			local codeX = string.split(idx,"_");
			local ID = codeX[#codeX];

			for i,v in next , TabTable.Sections do
				if v.ID == ID or tostring(v.ID) == tostring(ID) or v.ID == idx then
					return v.Elements;
				end;
			end;
		end;

		function TabTable:GetSectionFromId(idx)
			for i,v in next , TabTable.Sections do
				if v.ID == idx or tostring(v.ID) == tostring(idx) then
					return v.Elements;
				end;
			end;
		end;

		function TabTable:GetConfigs()
			local sections = {};

			for i,v in next , TabTable.Sections do
				sections[v.ID] = v.Elements:GetConfigs();
			end;

			return {
				Left = LeftElements:GetConfigs(),
				Right = RightElements:GetConfigs(),
				Sections = sections,
			};
		end;

		table.insert(Response.TabConfig,TabTable);

		return TabTable;
	end;

	local dragToggle = nil;
	local dragSpeed = 0.25;
	local dragStart = nil;
	local startPos = nil;

	local function updateInput(input)
		local delta = input.Position - dragStart;

		local position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y);

		Airflow:CreateAnimation(WindowFrame,dragSpeed,nil,{
			Position = position
		});
	end;

	FunalityConnect(Headers.InputBegan,function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then 
			dragToggle = true
			dragStart = input.Position
			startPos = WindowFrame.Position
			FunalityConnect(input.Changed,function()
				if input.UserInputState == Enum.UserInputState.End then
					dragToggle = false
				end
			end)
		end
	end)

	FunalityConnect(UserInputService.InputChanged,function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragToggle then
				updateInput(input)
			end
		end
	end);

	FunalityConnect(UserInputService.InputBegan,function(input,IsType)
		if (input.KeyCode.Name == config.Keybind or input.KeyCode == config.Keybind) and not IsType then
			Response.Toggle = not Response.Toggle;

			ToggleWindow(Response.Toggle);
		end;
	end);

	function Response:SetKeybind(new)
		config.Keybind = new;
	end;

	function Response:GetButton()
		local backpack = Instance.new("ImageButton")
		local UICorner = Instance.new("UICorner")
		local RowLabel = Instance.new("Frame")
		local UIListLayout = Instance.new("UIListLayout")
		local StyledTextLabel = Instance.new("TextLabel")
		local UITextSizeConstraint = Instance.new("UITextSizeConstraint")
		local UIPadding = Instance.new("UIPadding")
		local IconHost = Instance.new("Frame")
		local IntegrationIconFrame = Instance.new("Frame")
		local UIListLayout_2 = Instance.new("UIListLayout")
		local IntegrationIcon = Instance.new("ImageLabel")
		local SelectedHighlighter = Instance.new("Frame")
		local corner = Instance.new("UICorner")
		local Highlighter = Instance.new("Frame")
		local corner_2 = Instance.new("UICorner")
		local _5 = Instance.new("Frame")

		backpack.Name = "airflow";
		backpack.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		backpack.BackgroundTransparency = 1.000
		backpack.BorderSizePixel = 0
		backpack.LayoutOrder = 9
		backpack.Size = UDim2.new(1, 0, 0, 56)
		backpack.AutoButtonColor = false

		UICorner.CornerRadius = UDim.new(0, 10)
		UICorner.Parent = backpack

		RowLabel.Name = "RowLabel"
		RowLabel.Parent = backpack
		RowLabel.BackgroundTransparency = 1.000
		RowLabel.BorderSizePixel = 0
		RowLabel.LayoutOrder = 9
		RowLabel.Size = UDim2.new(1, 0, 1, 0)

		UIListLayout.Parent = RowLabel
		UIListLayout.FillDirection = Enum.FillDirection.Horizontal
		UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		UIListLayout.Padding = UDim.new(0, 8)

		StyledTextLabel.Name = "StyledTextLabel"
		StyledTextLabel.Parent = RowLabel
		StyledTextLabel.BackgroundTransparency = 1.000
		StyledTextLabel.Size = UDim2.new(1, -52, 1, 0)
		StyledTextLabel.Font = Enum.Font.BuilderSansBold
		StyledTextLabel.Text = config.Name
		StyledTextLabel.TextColor3 = Color3.fromRGB(247, 247, 248)
		StyledTextLabel.TextScaled = true
		StyledTextLabel.TextSize = 20.000
		StyledTextLabel.TextWrapped = true
		StyledTextLabel.TextXAlignment = Enum.TextXAlignment.Left

		UITextSizeConstraint.Parent = StyledTextLabel
		UITextSizeConstraint.MaxTextSize = 20
		UITextSizeConstraint.MinTextSize = 15

		UIPadding.Parent = RowLabel
		UIPadding.PaddingLeft = UDim.new(0, 8)
		UIPadding.PaddingRight = UDim.new(0, 8)

		IconHost.Name = "IconHost"
		IconHost.Parent = RowLabel
		IconHost.BackgroundTransparency = 1.000
		IconHost.BorderSizePixel = 0
		IconHost.LayoutOrder = 9
		IconHost.Size = UDim2.new(0, 44, 0, 44)
		IconHost.ZIndex = 9

		IntegrationIconFrame.Name = "IntegrationIconFrame"
		IntegrationIconFrame.Parent = IconHost
		IntegrationIconFrame.BackgroundTransparency = 1.000
		IntegrationIconFrame.BorderSizePixel = 0
		IntegrationIconFrame.Size = UDim2.new(1, 0, 1, 0)

		UIListLayout_2.Parent = IntegrationIconFrame
		UIListLayout_2.FillDirection = Enum.FillDirection.Horizontal
		UIListLayout_2.HorizontalAlignment = Enum.HorizontalAlignment.Center
		UIListLayout_2.VerticalAlignment = Enum.VerticalAlignment.Center

		IntegrationIcon.Name = "IntegrationIcon"
		IntegrationIcon.Parent = IntegrationIconFrame
		IntegrationIcon.BackgroundTransparency = 1.000
		IntegrationIcon.Size = UDim2.new(0, 36, 0, 36)
		IntegrationIcon.Image = config.Logo
		IntegrationIcon.ImageColor3 = Color3.fromRGB(247, 247, 248)

		SelectedHighlighter.Name = "SelectedHighlighter"
		SelectedHighlighter.Parent = IconHost
		SelectedHighlighter.AnchorPoint = Vector2.new(0.5, 0.5)
		SelectedHighlighter.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		SelectedHighlighter.BackgroundTransparency = 0.850
		SelectedHighlighter.BorderSizePixel = 0
		SelectedHighlighter.Position = UDim2.new(0.5, 0, 0.5, 0)
		SelectedHighlighter.Size = UDim2.new(0, 36, 0, 36)
		SelectedHighlighter.Visible = false

		corner.CornerRadius = UDim.new(1, 0)
		corner.Name = "corner"
		corner.Parent = SelectedHighlighter

		Highlighter.Name = "Highlighter"
		Highlighter.Parent = IconHost
		Highlighter.AnchorPoint = Vector2.new(0.5, 0.5)
		Highlighter.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Highlighter.BackgroundTransparency = 0.850
		Highlighter.BorderSizePixel = 0
		Highlighter.Position = UDim2.new(0.5, 0, 0.5, 0)
		Highlighter.Size = UDim2.new(0, 36, 0, 36)
		Highlighter.Visible = false

		corner_2.CornerRadius = UDim.new(1, 0)
		corner_2.Name = "corner"
		corner_2.Parent = Highlighter

		_5.Name = "5"
		_5.Parent = IconHost
		_5.BackgroundTransparency = 1.000
		_5.Size = UDim2.new(1, 0, 1, 0)
		_5.ZIndex = 2

		FunalityConnect(backpack.MouseButton1Click,function()
			Response.Toggle = not Response.Toggle;

			ToggleWindow(Response.Toggle)
		end);

		FunalityConnect(backpack.MouseEnter,function()
			Airflow:CreateAnimation(backpack,0.3,nil,{
				BackgroundColor3 = config.Hightlight,
				BackgroundTransparency = 0.85
			})
		end)

		FunalityConnect(backpack.MouseLeave,function()
			Airflow:CreateAnimation(backpack,0.3,nil,{
				BackgroundTransparency = 1
			})
		end)

		return backpack;
	end;

	local CreateResizable = function()
		Airflow:CreateAnimation(WindowFrame,0.5,nil,{
			AnchorPoint = Vector2.zero;
			Position = UDim2.new(0, (AirflowUI.AbsoluteSize.X / 2) - (WindowFrame.Size.X.Offset / 1.5), 0, (AirflowUI.AbsoluteSize.Y / 2) - (WindowFrame.Size.Y.Offset / 1.5))
		})

		local Resize = Instance.new("TextButton")
		local IsHold = false;

		Resize.Name = Airflow:RandomString();
		Resize.Parent = WindowFrame
		Resize.AnchorPoint = Vector2.new(0.5, 0.5)
		Resize.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Resize.BackgroundTransparency = 1.000
		Resize.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Resize.BorderSizePixel = 0
		Resize.Position = UDim2.new(1, 0, 1, 0)
		Resize.Rotation = 0.010
		Resize.Size = UDim2.new(0.075000003, 0, 0.075000003, 0)
		Resize.SizeConstraint = Enum.SizeConstraint.RelativeYY
		Resize.ZIndex = 100
		Resize.Font = Enum.Font.SourceSans
		Resize.Text = ""
		Resize.TextColor3 = Color3.fromRGB(0, 0, 0)
		Resize.TextSize = 14.000
		Resize.Active = true

		FunalityConnect(Resize.InputBegan,function(std)
			if std.UserInputType == Enum.UserInputType.MouseButton1 or std.UserInputType == Enum.UserInputType.Touch then
				IsHold = true
				if UserInputService.TouchEnabled then
					Resize.Size = UDim2.new(0.15, 85, 0.15, 85)
				end
			end
		end)

		FunalityConnect(Resize.InputEnded,function(std)
			if std.UserInputType == Enum.UserInputType.MouseButton1 or std.UserInputType == Enum.UserInputType.Touch then
				IsHold = false
				Resize.Size = UDim2.new(0.075, 0, 0.075, 0)
			end
		end)

		FunalityConnect(UserInputService.InputChanged,function(input)
			if IsHold and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) and Response.Toggle then
				local pios = input.Position;

				local x = (pios.X - WindowFrame.AbsolutePosition.X) 

				local y = (pios.Y - WindowFrame.AbsolutePosition.Y) 

				if x < 483 then x = 483 end
				if y < 297 then y = 297 end

				local Offset = UDim2.new(0,x,0,y)
				local plus = UDim2.fromOffset(-(WindowFrame.AbsoluteSize.X - x) / 2, -(WindowFrame.AbsoluteSize.Y - y) / 2);

				TweenService:Create(WindowFrame , TweenInfo.new(0.05),{
					Size = Offset,
				}):Play();

				config.Scale = Offset;
			end;
		end);

		function Response:SetResizable(value)
			if value then
				Resize.Visible = true
			else
				Resize.Visible = false
			end;
		end;
	end;

	if config.Resizable then
		CreateResizable();

	else
		function Response:SetResizable(value)
			if value then
				config.Resizable = true;
				CreateResizable();
			end;
		end;
	end;

	if Airflow:IsMobile() then
		Airflow:Notify({
			Title = "Mobile",
			Content = "Open roblox options to open/close menu"
		});
	end;

	-- Toggle Button --
	task.spawn(function()
		local IsExploit = pcall(function() 
			return game:GetService('CoreGui'):FindFirstChild('TopBarApp');
		end);

		local TopBar;
		if not IsExploit then
			TopBar = game:GetService('ReplicatedStorage'):FindFirstChild('Icon') or (game:GetService('ReplicatedStorage'):FindFirstChild('Elements',true) and game:GetService('ReplicatedStorage'):FindFirstChild('Elements',true).Parent);
			if TopBar then
				TopBar = require(TopBar);
				FunalityConnect(TopBar.new()
					:setImage(config.Logo)
					:setLabel(config.Name).toggled,function(val)
						Response.Toggle = not Response.Toggle;

						ToggleWindow(Response.Toggle)
					end)

				return;
			end;
		end;

		while true do task.wait(0.1)
			if IsExploit then
				local SubMenuHost = game:GetService('CoreGui'):FindFirstChild('TopBarApp'):FindFirstChild('TopBarApp'):FindFirstChild('UnibarLeftFrame'):FindFirstChild('UnibarMenu'):WaitForChild('SubMenuHost');

				if SubMenuHost:FindFirstChild('nine_dot') then
					local ScrollingFrame : ScrollingFrame = SubMenuHost:FindFirstChild('nine_dot'):FindFirstChild('ScrollingFrame'):FindFirstChild('MainCanvas');

					if not ScrollingFrame:FindFirstChild('airflow') then
						local airflow = Response:GetButton();

						airflow.Parent = ScrollingFrame;
					else
						local UISizeConstraint : UISizeConstraint = ScrollingFrame:FindFirstChild('UISizeConstraint');
						local UIListLayout : UIListLayout = ScrollingFrame:FindFirstChild('UIListLayout');
						local BottomPadding : Frame = ScrollingFrame:FindFirstChild('BottomPadding');

						if UserInputService.TouchEnabled then
							ScrollingFrame.CanvasSize = UDim2.fromOffset(0,UIListLayout.AbsoluteContentSize.Y);
						else
							UISizeConstraint.MinSize = Vector2.new(0,UIListLayout.AbsoluteContentSize.Y - BottomPadding.AbsoluteSize.Y);
						end;
					end;
				end;
			end;
		end;
	end)

	ToggleWindow(true);

	Response:Update();

	return Response;
end;

function Airflow:DrawList(config)
	config = config or {};
	config.Icon = config.Icon or "keyboard";
	config.Name = config.Name or "keybinds";

	local Response = {
		Toggle = true;
	};

	local AirflowUI = Instance.new("ScreenGui")
	local ListFrame = Instance.new("Frame")
	local UICorner = Instance.new("UICorner")
	local MainFrame = Instance.new("Frame")
	local LineV = Instance.new("Frame")
	local UIListLayout = Instance.new("UIListLayout")
	local UIStroke = Instance.new("UIStroke")
	local Headers = Instance.new("Frame")
	local UIListLayout_2 = Instance.new("UIListLayout")
	local Icon = Instance.new("ImageLabel")
	local UICorner_2 = Instance.new("UICorner")
	local WindowName = Instance.new("TextLabel")
	local static = Instance.new("ImageLabel")

	local ToggleFun = function(value)
		if value then
			Airflow:CreateAnimation(ListFrame,0.3,nil,{
				BackgroundTransparency = 0.600
			});

			Airflow:CreateAnimation(MainFrame,0.3,nil,{
				BackgroundTransparency = 0.3
			});

			Airflow:CreateAnimation(LineV,0.3,nil,{
				BackgroundTransparency = 0.500
			});

			Airflow:CreateAnimation(LineV,0.3,nil,{
				BackgroundTransparency = 0.500
			});

			Airflow:CreateAnimation(UIStroke,0.3,nil,{
				Transparency = 0.570
			});

			Airflow:CreateAnimation(Icon,0.3,nil,{
				ImageTransparency = 0
			});

			Airflow:CreateAnimation(WindowName,0.3,nil,{
				TextTransparency = 0.4
			});

			Airflow:CreateAnimation(static,0.3,nil,{
				ImageTransparency = 0.9
			});

			Airflow:CreateAnimation(ListFrame,0.3,nil,{
				Size = UDim2.new(0, 200, 0, UIListLayout.AbsoluteContentSize.Y + 40)
			});
		else
			Airflow:CreateAnimation(ListFrame,0.3,nil,{
				Size = UDim2.new(0, 200, 0, 0)
			});

			Airflow:CreateAnimation(ListFrame,0.3,nil,{
				BackgroundTransparency = 1
			});

			Airflow:CreateAnimation(MainFrame,0.3,nil,{
				BackgroundTransparency = 1
			});

			Airflow:CreateAnimation(LineV,0.3,nil,{
				BackgroundTransparency = 1
			});

			Airflow:CreateAnimation(LineV,0.3,nil,{
				BackgroundTransparency = 1
			});

			Airflow:CreateAnimation(UIStroke,0.3,nil,{
				Transparency = 1
			});

			Airflow:CreateAnimation(Icon,0.3,nil,{
				ImageTransparency = 1
			});

			Airflow:CreateAnimation(WindowName,0.3,nil,{
				TextTransparency = 1
			});

			Airflow:CreateAnimation(static,0.3,nil,{
				ImageTransparency = 1
			});
		end;
	end;

	AirflowUI.Name = Airflow:RandomString()
	AirflowUI.Parent = CoreGui
	AirflowUI.ResetOnSpawn = false
	AirflowUI.IgnoreGuiInset = true
	AirflowUI.ZIndexBehavior = Enum.ZIndexBehavior.Global;

	
	Airflow:Blur(ListFrame);

	ListFrame.Active = true
	ListFrame.Name = Airflow:RandomString()
	ListFrame.Parent = AirflowUI
	ListFrame.BackgroundColor3 = Color3.fromRGB(166, 166, 166)
	ListFrame.BackgroundTransparency = 1
	ListFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ListFrame.BorderSizePixel = 0
	ListFrame.ClipsDescendants = true
	ListFrame.Position = UDim2.new(0, 100, 0, 100)
	ListFrame.Size = UDim2.new(0, 200, 0, 71)
	ListFrame.ZIndex = 120

	FunalityConnect(ListFrame:GetPropertyChangedSignal('Size'),function()
		if ListFrame.BackgroundTransparency >= 0.95 then
			AirflowUI.Enabled = false;
		else
			AirflowUI.Enabled = true;
		end;
	end)

	UICorner.CornerRadius = UDim.new(0, 2)
	UICorner.Parent = ListFrame

	MainFrame.Name = Airflow:RandomString()
	MainFrame.Parent = ListFrame
	MainFrame.AnchorPoint = Vector2.new(0, 1)
	MainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	MainFrame.BackgroundTransparency = 1
	MainFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	MainFrame.BorderSizePixel = 0
	MainFrame.ClipsDescendants = true
	MainFrame.Position = UDim2.new(0, 0, 1, 0)
	MainFrame.Size = UDim2.new(1, 0, 1, -35)
	MainFrame.ZIndex = 123

	LineV.Name = Airflow:RandomString()
	LineV.Parent = MainFrame
	LineV.BackgroundColor3 = Color3.fromRGB(125, 125, 125)
	LineV.BackgroundTransparency = 1
	LineV.BorderColor3 = Color3.fromRGB(0, 0, 0)
	LineV.BorderSizePixel = 0
	LineV.Size = UDim2.new(1, 0, 0, 1)
	LineV.ZIndex = 124

	UIListLayout.Parent = MainFrame
	UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout.Padding = UDim.new(0, 5)

	FunalityConnect(UIListLayout:GetPropertyChangedSignal('AbsoluteContentSize'),function()
		if Response.Toggle then
			Airflow:CreateAnimation(ListFrame,0.3,nil,{
				Size = UDim2.new(0, 200, 0, UIListLayout.AbsoluteContentSize.Y + 40)
			});
		end;
	end)

	UIStroke.Transparency = 1
	UIStroke.Color = Color3.fromRGB(125, 125, 125)
	UIStroke.Parent = ListFrame

	Headers.Name = Airflow:RandomString()
	Headers.Parent = ListFrame
	Headers.AnchorPoint = Vector2.new(0.5, 0)
	Headers.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Headers.BackgroundTransparency = 1.000
	Headers.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Headers.BorderSizePixel = 0
	Headers.Position = UDim2.new(0.5, 0, 0, 5)
	Headers.Size = UDim2.new(1, -15, 0, 25)
	Headers.ZIndex = 120

	UIListLayout_2.Parent = Headers
	UIListLayout_2.FillDirection = Enum.FillDirection.Horizontal
	UIListLayout_2.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UIListLayout_2.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout_2.VerticalAlignment = Enum.VerticalAlignment.Center
	UIListLayout_2.Padding = UDim.new(0, 5)

	Icon.Name = Airflow:RandomString()
	Icon.Parent = Headers
	Icon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Icon.BackgroundTransparency = 1.000
	Icon.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Icon.BorderSizePixel = 0
	Icon.Size = UDim2.new(0, 20, 0, 20)
	Icon.ZIndex = 122
	Icon.Image = Airflow:GetIcon(config.Icon);
	Icon.ImageTransparency = 1

	UICorner_2.CornerRadius = UDim.new(1, 0)
	UICorner_2.Parent = Icon

	WindowName.Name = Airflow:RandomString()
	WindowName.Parent = Headers
	WindowName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	WindowName.BackgroundTransparency = 1.000
	WindowName.BorderColor3 = Color3.fromRGB(0, 0, 0)
	WindowName.BorderSizePixel = 0
	WindowName.Size = UDim2.new(0, 60, 0, 20)
	WindowName.ZIndex = 122
	WindowName.Font = Enum.Font.GothamMedium
	WindowName.Text = config.Name
	WindowName.TextColor3 = Color3.fromRGB(255, 255, 255)
	WindowName.TextSize = 15.000
	WindowName.TextTransparency = 1

	static.Name = Airflow:RandomString()
	static.Parent = ListFrame
	static.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	static.BackgroundTransparency = 1.000
	static.BorderColor3 = Color3.fromRGB(0, 0, 0)
	static.BorderSizePixel = 0
	static.Size = UDim2.new(1, 0, 1, 0)
	static.ZIndex = 120
	static.Image = "rbxassetid://9579075682"
	static.ImageTransparency = 0.9
	static.ScaleType = Enum.ScaleType.Crop
	static.ImageTransparency = 1

	function Response:AddFrame(config) : KeyValue
		config = config or {};
		config.Key = config.Key or "key";
		config.Value = config.Value or "Value";

		local Frame = Instance.new("Frame")
		local name = Instance.new("TextLabel")
		local value = Instance.new("TextLabel")

		Frame.Parent = MainFrame
		Frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Frame.BackgroundTransparency = 1.000
		Frame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Frame.BorderSizePixel = 0
		Frame.Size = UDim2.new(1, 0, 0, 25)
		Frame.ZIndex = 124

		name.Name = Airflow:RandomString()
		name.Parent = Frame
		name.AnchorPoint = Vector2.new(0, 0.5)
		name.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		name.BackgroundTransparency = 1.000
		name.BorderColor3 = Color3.fromRGB(0, 0, 0)
		name.BorderSizePixel = 0
		name.Position = UDim2.new(0, 10, 0.5, 0)
		name.Size = UDim2.new(1, 0, 1, 0)
		name.ZIndex = 125
		name.Font = Enum.Font.GothamMedium
		name.Text = config.Key
		name.TextColor3 = Color3.fromRGB(255, 255, 255)
		name.TextSize = 14.000
		name.TextXAlignment = Enum.TextXAlignment.Left

		value.Name = Airflow:RandomString()
		value.Parent = Frame
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		value.BackgroundTransparency = 1.000
		value.BorderColor3 = Color3.fromRGB(0, 0, 0)
		value.BorderSizePixel = 0
		value.Position = UDim2.new(1, -10, 0.5, 0)
		value.Size = UDim2.new(1, 0, 1, 0)
		value.ZIndex = 125
		value.Font = Enum.Font.GothamMedium
		value.Text = config.Value
		value.TextColor3 = Color3.fromRGB(255, 255, 255)
		value.TextSize = 13.000
		value.TextTransparency = 0.500
		value.TextXAlignment = Enum.TextXAlignment.Right

		return {
			SetKey = function(self , KEY)
				config.Key = KEY;
				name.Text = config.Key
			end,

			SetValue = function(self , VALUE)
				config.Value = VALUE;
				value.Text = config.Value
			end,

			Visible = function(self , VALUE)
				Frame.Visible = VALUE;
			end,
		}
	end;

	ToggleFun(true);

	function Response:Visible(value)
		if value then
			Response.Toggle = true
			ToggleFun(true);
		else
			Response.Toggle = false
			ToggleFun(false);
		end;
	end;

	local dragToggle = nil;
	local dragSpeed = 0.25;
	local dragStart = nil;
	local startPos = nil;

	local function updateInput(input)
		local delta = input.Position - dragStart
		local position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y);

		Airflow:CreateAnimation(ListFrame,dragSpeed,nil,{
			Position = position
		});
	end;

	FunalityConnect(ListFrame.InputBegan,function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then 
			dragToggle = true
			dragStart = input.Position
			startPos = ListFrame.Position
			FunalityConnect(input.Changed,function()
				if input.UserInputState == Enum.UserInputState.End then
					dragToggle = false
				end
			end)
		end
	end)

	FunalityConnect(UserInputService.InputChanged,function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragToggle then
				updateInput(input)
			end
		end
	end);

	return Response;
end;

do
	local Notifier = Instance.new("Frame")
	local UIListLayout = Instance.new("UIListLayout")

	Notifier.Name = Airflow:RandomString()
	Notifier.Parent = Airflow.ScreenGui
	Notifier.AnchorPoint = Vector2.new(1, 0)
	Notifier.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Notifier.BackgroundTransparency = 1.000
	Notifier.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Notifier.BorderSizePixel = 0
	Notifier.Position = UDim2.new(1, -5, 0, 5)
	Notifier.Size = UDim2.new(0, 150, 0, 10)

	UIListLayout.Parent = Notifier
	UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout.Padding = UDim.new(0, 0)

	function Airflow:Notify(config)
		config = config or {};
		config.Title = config.Title or "Notification";
		config.Content = config.Content or "";
		config.Duration = config.Duration or 5;

		local Frame = Instance.new("Frame")
		local MainFrame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local UIStroke = Instance.new("UIStroke")
		local static = Instance.new("ImageLabel")
		local Title = Instance.new("TextLabel")
		local Content = Instance.new("TextLabel")

		Frame.Parent = Notifier
		Frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Frame.BackgroundTransparency = 1.000
		Frame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Frame.BorderSizePixel = 0
		Frame.Size = UDim2.new(0, 200, 0, 40)

		MainFrame.Name = Airflow:RandomString()
		MainFrame.Parent = Frame
		MainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
		MainFrame.BackgroundTransparency = 0.200
		MainFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		MainFrame.BorderSizePixel = 0
		MainFrame.Size = UDim2.new(0, 200, 0, 40)
		MainFrame.ZIndex = 121
		MainFrame.Position = UDim2.fromScale(1,0)

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = MainFrame

		UIStroke.Transparency = 0.570
		UIStroke.Color = Color3.fromRGB(66, 66, 66)
		UIStroke.Parent = MainFrame

		static.Name = Airflow:RandomString()
		static.Parent = MainFrame
		static.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		static.BackgroundTransparency = 1.000
		static.BorderColor3 = Color3.fromRGB(0, 0, 0)
		static.BorderSizePixel = 0
		static.Size = UDim2.new(1, 0, 1, 0)
		static.ZIndex = 120
		static.Image = "rbxassetid://9579075682"
		static.ImageTransparency = 0.900
		static.ScaleType = Enum.ScaleType.Crop

		Title.Name = Airflow:RandomString()
		Title.Parent = MainFrame
		Title.AnchorPoint = Vector2.new(0.5, 0)
		Title.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Title.BackgroundTransparency = 1.000
		Title.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Title.BorderSizePixel = 0
		Title.Position = UDim2.new(0.5, 0, 0, 5)
		Title.Size = UDim2.new(1, -10, 0, 15)
		Title.ZIndex = 123
		Title.Font = Enum.Font.GothamMedium
		Title.Text = config.Title
		Title.TextColor3 = Color3.fromRGB(255, 255, 255)
		Title.TextSize = 14.000
		Title.TextXAlignment = Enum.TextXAlignment.Left
		Title.TextTransparency = 1;

		task.delay(0.275,Airflow.CreateAnimation,Airflow,Title,0.4,nil,{
			TextTransparency = 0
		})

		Content.Name = Airflow:RandomString()
		Content.Parent = MainFrame
		Content.AnchorPoint = Vector2.new(0.5, 0)
		Content.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Content.BackgroundTransparency = 1.000
		Content.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Content.BorderSizePixel = 0
		Content.Position = UDim2.new(0.5, 0, 0, 20)
		Content.Size = UDim2.new(1, -10, 1, -20)
		Content.ZIndex = 123
		Content.Font = Enum.Font.GothamMedium
		Content.Text = config.Content
		Content.TextColor3 = Color3.fromRGB(255, 255, 255)
		Content.TextSize = 12.000
		Content.TextTransparency = 1
		Content.TextXAlignment = Enum.TextXAlignment.Left
		Content.TextYAlignment = Enum.TextYAlignment.Top
		task.delay(0.325,Airflow.CreateAnimation,Airflow,Content,0.5,nil,{
			TextTransparency = 0.3
		})

		local UpdateScale = function()
			local TitleScale = TextService:GetTextSize(Title.Text,Title.TextSize,Title.Font,Vector2.new(math.huge,math.huge));

			if not Content.Text:byte() then

				Airflow:CreateAnimation(Frame,0.2,nil,{
					Size = UDim2.fromOffset(TitleScale.X + 5 , 45);
				});

				Airflow:CreateAnimation(MainFrame,0.2,nil,{
					Size = UDim2.fromOffset(TitleScale.X + 5 , 40);
				});
			else
				local ContentScale = TextService:GetTextSize(Content.Text,Content.TextSize,Content.Font,Vector2.new(math.huge,math.huge));

				local Long = ((ContentScale.X > TitleScale.X) and ContentScale.X) or TitleScale.X;

				Airflow:CreateAnimation(Frame,0.2,nil,{
					Size = UDim2.fromOffset(Long + 10 , ContentScale.Y + 30);
				});

				Airflow:CreateAnimation(MainFrame,0.2,nil,{
					Size = UDim2.fromOffset(Long + 10 , ContentScale.Y + 25);
				});
			end;
		end;

		UpdateScale();

		Airflow:CreateAnimation(MainFrame,0.4,nil,{
			Position = UDim2.fromScale(0,0)
		})

		if typeof(config.Duration) == 'boolean' then
			return {
				Close = function()
					FunalityConnect(Airflow:CreateAnimation(MainFrame,0.4,nil,{
						Position = UDim2.new(1.5,100,0,0)
					}).Completed,function()
						FunalityConnect(Airflow:CreateAnimation(Frame,0.4,nil,{
							Size = UDim2.fromScale(0,0)
						}).Completed,function()
							Frame:Destroy()
						end)
					end)
				end,
				SetText = function(self , i)
					Title.Text = i;
					UpdateScale();
				end,
				SetContent = function(self , i)
					Content.Text = i;
					UpdateScale();
				end,
			}
		else
			task.delay(config.Duration,function()
				FunalityConnect(Airflow:CreateAnimation(MainFrame,0.4,nil,{
					Position = UDim2.new(1.5,100,0,0)
				}).Completed,function()
					FunalityConnect(Airflow:CreateAnimation(Frame,0.4,nil,{
						Size = UDim2.fromScale(0,0)
					}).Completed,function()
						Frame:Destroy()
					end)
				end)
			end)
		end;
	end;
end;

function Airflow:DrawLoader(loader_config : Loader)
	loader_config = loader_config or {};
	loader_config.Name = loader_config.Name or "airflow";
	loader_config.Icon = loader_config.Icon or Airflow.Config.Logo;
	loader_config.Highlight = loader_config.Highlight or Airflow.Config.Hightlight;
	
	local enum = {
		StatusTypes = {
			["Online"] = "Online",
			["Updating"] = "Updating",
			["NotUpdate"] = "NotUpdate",
			["Outdate"] = "Outdate",
			["Unknow"] = "Unknow",

		},
		StatusColors = {
			["Online"] = Color3.fromRGB(59, 230, 116),
			["Updating"] = Color3.fromRGB(230, 225, 78),
			["NotUpdate"] = Color3.fromRGB(230, 71, 74),
			["Outdate"] = Color3.fromRGB(230, 109, 121),
			["Unknow"] = Color3.fromRGB(230, 67, 69),
		},
		StatusTexts = {
			["Online"] = "Online",
			["Updating"] = "Updating",
			["NotUpdate"] = "Not Update",
			["Outdate"] = "Outdate",
			["Unknow"] = "???",
		},
	};
	
	local promis = {
		Enum = enum,	
	};
	
	promis.games = {};
	promis.isfirst = true;
	
	local Loader = Instance.new("ScreenGui")
	local ExeLoader = Instance.new("Frame")
	local UIStroke = Instance.new("UIStroke")
	local UIGradient = Instance.new("UIGradient")
	local UICorner = Instance.new("UICorner")
	local Header = Instance.new("Frame")
	local UIListLayout = Instance.new("UIListLayout")
	local Logo = Instance.new("ImageLabel")
	local UICorner_2 = Instance.new("UICorner")
	local HeaderText = Instance.new("TextLabel")
	local Body = Instance.new("Frame")
	local TabBths = Instance.new("Frame")
	local UICorner_3 = Instance.new("UICorner")
	local UIStroke_2 = Instance.new("UIStroke")
	local ScrollingFrame = Instance.new("ScrollingFrame")
	local UIListLayout_2 = Instance.new("UIListLayout")
	local TabFrame = Instance.new("Frame")
	local UICorner_4 = Instance.new("UICorner")

	Loader.Name = ".Loader="..Airflow:RandomString();
	Loader.Parent = CoreGui;
	Loader.ResetOnSpawn = false;
	Loader.IgnoreGuiInset = true;
	Loader.ZIndexBehavior = Enum.ZIndexBehavior.Global;
	
	

	ExeLoader.Name = "ExeLoader"
	ExeLoader.Parent = Loader
	ExeLoader.AnchorPoint = Vector2.new(0.5, 0.5)
	ExeLoader.BackgroundColor3 = Color3.fromRGB(77, 77, 77)
	ExeLoader.BackgroundTransparency = 0.200
	ExeLoader.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ExeLoader.BorderSizePixel = 0
	ExeLoader.Position = UDim2.new(0.5, 0, 0.5, 0)
	ExeLoader.Size = UDim2.new(0, 0, 0, 0)
	
	ExeLoader.ClipsDescendants = true;
	
	Airflow:Blur(ExeLoader);
	Airflow:CreateAnimation(ExeLoader,1.25,Enum.EasingStyle.Quint,{
		Size = UDim2.new(0, 450, 0, 325)
	});
	
	UIStroke.Transparency = 0.680
	UIStroke.Color = Color3.fromRGB(255, 255, 255)
	UIStroke.Parent = ExeLoader

	UIGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(0, 0, 0)), ColorSequenceKeypoint.new(0.87, Color3.fromRGB(0, 0, 0)), ColorSequenceKeypoint.new(0.88, Color3.fromRGB(177, 177, 177)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(177, 177, 177))}
	UIGradient.Rotation = -90
	UIGradient.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0.00, 0.60), NumberSequenceKeypoint.new(1.00, 0.60)}
	UIGradient.Parent = UIStroke

	UICorner.CornerRadius = UDim.new(0, 2)
	UICorner.Parent = ExeLoader

	Header.Name = "Header"
	Header.Parent = ExeLoader
	Header.AnchorPoint = Vector2.new(0.5, 0)
	Header.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Header.BackgroundTransparency = 1.000
	Header.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Header.BorderSizePixel = 0
	Header.Position = UDim2.new(0.5, 0, 0, 5)
	Header.Size = UDim2.new(1, -15, 0, 30)
	Header.ZIndex = 3

	UIListLayout.Parent = Header
	UIListLayout.FillDirection = Enum.FillDirection.Horizontal
	UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	UIListLayout.Padding = UDim.new(0, 3)

	Logo.Name = "Logo"
	Logo.Parent = Header
	Logo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Logo.BackgroundTransparency = 1.000
	Logo.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Logo.BorderSizePixel = 0
	Logo.Size = UDim2.new(0, 30, 0, 30)
	Logo.ZIndex = 5
	Logo.Image = loader_config.Icon

	UICorner_2.CornerRadius = UDim.new(1, 0)
	UICorner_2.Parent = Logo

	HeaderText.Name = "HeaderText"
	HeaderText.Parent = Header
	HeaderText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	HeaderText.BackgroundTransparency = 1.000
	HeaderText.BorderColor3 = Color3.fromRGB(0, 0, 0)
	HeaderText.BorderSizePixel = 0
	HeaderText.Size = UDim2.new(0, 83, 0, 20)
	HeaderText.Font = Enum.Font.GothamMedium
	HeaderText.Text = loader_config.Name
	HeaderText.TextColor3 = Color3.fromRGB(255, 255, 255)
	HeaderText.TextSize = 15.000
	HeaderText.TextTransparency = 0.400

	Body.Name = "Body"
	Body.Parent = ExeLoader
	Body.AnchorPoint = Vector2.new(0, 1)
	Body.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	Body.BackgroundTransparency = 0.300
	Body.BorderColor3 = Color3.fromRGB(0, 0, 0)
	Body.BorderSizePixel = 0
	Body.ClipsDescendants = true
	Body.Position = UDim2.new(0, 0, 1, 0)
	Body.Size = UDim2.new(1, 0, 1, -40)
	Body.ZIndex = 2

	TabBths.Name = "TabBths"
	TabBths.Parent = Body
	TabBths.AnchorPoint = Vector2.new(0, 0.5)
	TabBths.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
	TabBths.BackgroundTransparency = 1.000
	TabBths.BorderColor3 = Color3.fromRGB(0, 0, 0)
	TabBths.BorderSizePixel = 0
	TabBths.Position = UDim2.new(0, 5, 0.5, 0)
	TabBths.Size = UDim2.new(0, 125, 1, -10)
	TabBths.ZIndex = 2

	UICorner_3.CornerRadius = UDim.new(0, 2)
	UICorner_3.Parent = TabBths

	UIStroke_2.Transparency = 0.550
	UIStroke_2.Color = Color3.fromRGB(61, 61, 61)
	UIStroke_2.Parent = TabBths

	ScrollingFrame.Parent = TabBths
	ScrollingFrame.Active = true
	ScrollingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	ScrollingFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ScrollingFrame.BackgroundTransparency = 1.000
	ScrollingFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	ScrollingFrame.BorderSizePixel = 0
	ScrollingFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	ScrollingFrame.Size = UDim2.new(1, -5, 1, -5)
	ScrollingFrame.ZIndex = 5
	ScrollingFrame.ScrollBarThickness = 0

	UIListLayout_2.Parent = ScrollingFrame
	UIListLayout_2.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout_2.Padding = UDim.new(0, 3)

	TabFrame.Name = "TabFrame"
	TabFrame.Parent = Body
	TabFrame.AnchorPoint = Vector2.new(0, 0.5)
	TabFrame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
	TabFrame.BackgroundTransparency = 1.000
	TabFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	TabFrame.BorderSizePixel = 0
	TabFrame.Position = UDim2.new(0, 135, 0.5, 0)
	TabFrame.Size = UDim2.new(1, -140, 1, -10)
	TabFrame.ZIndex = 2

	UICorner_4.CornerRadius = UDim.new(0, 2)
	UICorner_4.Parent = TabFrame
	
	function promis:Update()
		local WindowNameSize = TextService:GetTextSize(HeaderText.Text,HeaderText.TextSize,HeaderText.Font,Vector2.new(math.huge,math.huge));

		HeaderText.Size = UDim2.new(0, WindowNameSize.X + 4, 0, 20)
	end;
	
	promis:Update()
	
	function promis:DrawGame(loader_game : LoaderGame)
		
		loader_game = loader_game or {};
		loader_game.Name = loader_game.Name or "Counter Strike";
		loader_game.Logo = loader_game.Logo or "rbxassetid://75488333338873";
		loader_game.Description = loader_game.Description or string.format("Welcome, %s!", Client.DisplayName);
		
		local cl_promis = {
			Enum = enum,
			selectedLoader = "",
		};
		
		cl_promis.versions = {};
		cl_promis.isfirst = true;
		
		local LoaderGame = Instance.new("Frame")
		local UICorner = Instance.new("UICorner")
		local GameLogo = Instance.new("ImageLabel")
		local UICorner_2 = Instance.new("UICorner")
		local GameName = Instance.new("TextLabel")
		local Line = Instance.new("Frame")

		LoaderGame.Name = "LoaderGame"
		LoaderGame.Parent = ScrollingFrame
		LoaderGame.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		LoaderGame.BackgroundTransparency = 0.650
		LoaderGame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		LoaderGame.BorderSizePixel = 0
		LoaderGame.ClipsDescendants = true
		LoaderGame.Size = UDim2.new(1, 0, 0, 35)
		LoaderGame.ZIndex = 6

		UICorner.CornerRadius = UDim.new(0, 4)
		UICorner.Parent = LoaderGame

		GameLogo.Name = "GameLogo"
		GameLogo.Parent = LoaderGame
		GameLogo.AnchorPoint = Vector2.new(0, 0.5)
		GameLogo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		GameLogo.BackgroundTransparency = 1.000
		GameLogo.BorderColor3 = Color3.fromRGB(0, 0, 0)
		GameLogo.BorderSizePixel = 0
		GameLogo.Position = UDim2.new(0, 5, 0.5, 0)
		GameLogo.Size = UDim2.new(0, 19, 0, 19)
		GameLogo.ZIndex = 7
		GameLogo.Image = loader_game.Logo
		GameLogo.ImageTransparency = 0.300

		UICorner_2.CornerRadius = UDim.new(1, 0)
		UICorner_2.Parent = GameLogo

		GameName.Name = "GameName"
		GameName.Parent = LoaderGame
		GameName.AnchorPoint = Vector2.new(0, 0.5)
		GameName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		GameName.BackgroundTransparency = 1.000
		GameName.BorderColor3 = Color3.fromRGB(0, 0, 0)
		GameName.BorderSizePixel = 0
		GameName.Position = UDim2.new(0, 30, 0.5, 0)
		GameName.Size = UDim2.new(1, 50, 0, 20)
		GameName.ZIndex = 7
		GameName.Font = Enum.Font.GothamMedium
		GameName.Text = loader_game.Name
		GameName.TextColor3 = Color3.fromRGB(255, 255, 255)
		GameName.TextSize = 13.000
		GameName.TextTransparency = 0.300
		GameName.TextWrapped = true
		GameName.TextXAlignment = Enum.TextXAlignment.Left

		Line.Name = "Line"
		Line.Parent = LoaderGame
		Line.AnchorPoint = Vector2.new(1, 0.5)
		Line.BackgroundColor3 = loader_config.Highlight
		Line.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Line.BorderSizePixel = 0
		Line.Position = UDim2.new(1, 0, 0.5, 0)
		Line.Size = UDim2.new(0, 2, 1, 0)
		Line.ZIndex = 8;
		
		----------- Menu -----------
		
		local bthFrame = Instance.new("Frame")
		local versionLoaders = Instance.new("Frame")
		local UIStroke = Instance.new("UIStroke")
		local UICorner = Instance.new("UICorner")
		local ScrollingFrame = Instance.new("ScrollingFrame")
		local UIListLayout = Instance.new("UIListLayout")
		local Description = Instance.new("TextLabel")
		local Status = Instance.new("TextLabel")
		local Value = Instance.new("TextLabel")
		local LastUpdate = Instance.new("TextLabel")
		local Value_2 = Instance.new("TextLabel")
		local LoadButton = Instance.new("TextButton")
		local UIStroke_2 = Instance.new("UIStroke")
		local UICorner_2 = Instance.new("UICorner")


		bthFrame.Name = "bthFrame"
		bthFrame.Parent = TabFrame
		bthFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bthFrame.BackgroundTransparency = 1.000
		bthFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		bthFrame.BorderSizePixel = 0
		bthFrame.Size = UDim2.new(1, 0, 1, 0)
		bthFrame.ZIndex = 4

		versionLoaders.Name = "versionLoaders"
		versionLoaders.Parent = bthFrame
		versionLoaders.AnchorPoint = Vector2.new(0.5, 0)
		versionLoaders.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
		versionLoaders.BackgroundTransparency = 1.000
		versionLoaders.BorderColor3 = Color3.fromRGB(0, 0, 0)
		versionLoaders.BorderSizePixel = 0
		versionLoaders.Position = UDim2.new(0.5, 0, 0, 0)
		versionLoaders.Size = UDim2.new(1, -5, 0, 150)
		versionLoaders.ZIndex = 5

		UIStroke.Transparency = 0.550
		UIStroke.Color = Color3.fromRGB(61, 61, 61)
		UIStroke.Parent = versionLoaders

		UICorner.CornerRadius = UDim.new(0, 2)
		UICorner.Parent = versionLoaders

		ScrollingFrame.Parent = versionLoaders
		ScrollingFrame.Active = true
		ScrollingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		ScrollingFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ScrollingFrame.BackgroundTransparency = 1.000
		ScrollingFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
		ScrollingFrame.BorderSizePixel = 0
		ScrollingFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
		ScrollingFrame.Size = UDim2.new(1, -5, 1, -5)
		ScrollingFrame.ZIndex = 5
		ScrollingFrame.ScrollBarThickness = 0

		UIListLayout.Parent = ScrollingFrame
		UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		UIListLayout.Padding = UDim.new(0, 3)

		Description.Name = "Description"
		Description.Parent = bthFrame
		Description.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Description.BackgroundTransparency = 1.000
		Description.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Description.BorderSizePixel = 0
		Description.Position = UDim2.new(0, 2, 0, 155)
		Description.Size = UDim2.new(1, -5, 0, 35)
		Description.ZIndex = 2
		Description.Font = Enum.Font.GothamMedium
		Description.Text = loader_game.Description
		Description.TextColor3 = Color3.fromRGB(230, 230, 230)
		Description.TextSize = 14.000
		Description.TextXAlignment = Enum.TextXAlignment.Left
		Description.TextYAlignment = Enum.TextYAlignment.Top

		Status.Name = "Status"
		Status.Parent = bthFrame
		Status.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Status.BackgroundTransparency = 1.000
		Status.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Status.BorderSizePixel = 0
		Status.Position = UDim2.new(0, 2, 0, 190)
		Status.Size = UDim2.new(1, -5, 0, 15)
		Status.ZIndex = 2
		Status.Font = Enum.Font.GothamMedium
		Status.Text = "Status:"
		Status.TextColor3 = Color3.fromRGB(230, 230, 230)
		Status.TextSize = 14.000
		Status.TextXAlignment = Enum.TextXAlignment.Left

		Value.Name = "Value"
		Value.Parent = Status
		Value.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Value.BackgroundTransparency = 1.000
		Value.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Value.BorderSizePixel = 0
		Value.Size = UDim2.new(1, 0, 1, 0)
		Value.ZIndex = 2
		Value.Font = Enum.Font.GothamMedium
		Value.Text = "???"
		Value.TextColor3 = Color3.fromRGB(7, 230, 126)
		Value.TextSize = 14.000
		Value.TextXAlignment = Enum.TextXAlignment.Right

		LastUpdate.Name = "LastUpdate"
		LastUpdate.Parent = bthFrame
		LastUpdate.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		LastUpdate.BackgroundTransparency = 1.000
		LastUpdate.BorderColor3 = Color3.fromRGB(0, 0, 0)
		LastUpdate.BorderSizePixel = 0
		LastUpdate.Position = UDim2.new(0, 2, 0, 210)
		LastUpdate.Size = UDim2.new(1, -5, 0, 15)
		LastUpdate.ZIndex = 2
		LastUpdate.Font = Enum.Font.GothamMedium
		LastUpdate.Text = "Last Update:"
		LastUpdate.TextColor3 = Color3.fromRGB(230, 230, 230)
		LastUpdate.TextSize = 14.000
		LastUpdate.TextXAlignment = Enum.TextXAlignment.Left

		Value_2.Name = "Value"
		Value_2.Parent = LastUpdate
		Value_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Value_2.BackgroundTransparency = 1.000
		Value_2.BorderColor3 = Color3.fromRGB(0, 0, 0)
		Value_2.BorderSizePixel = 0
		Value_2.Size = UDim2.new(1, 0, 1, 0)
		Value_2.ZIndex = 2
		Value_2.Font = Enum.Font.GothamMedium
		Value_2.Text = "???"
		Value_2.TextColor3 = Color3.fromRGB(230, 230, 230)
		Value_2.TextSize = 14.000
		Value_2.TextXAlignment = Enum.TextXAlignment.Right

		LoadButton.Name = "LoadButton"
		LoadButton.Parent = bthFrame
		LoadButton.AnchorPoint = Vector2.new(0.5, 1)
		LoadButton.BackgroundColor3 = Color3.fromRGB(63, 63, 63)
		LoadButton.BackgroundTransparency = 0.400
		LoadButton.BorderColor3 = Color3.fromRGB(0, 0, 0)
		LoadButton.BorderSizePixel = 0
		LoadButton.Position = UDim2.new(0.5, 0, 1, -5)
		LoadButton.Size = UDim2.new(1, -5, 0, 30)
		LoadButton.ZIndex = 4
		LoadButton.Font = Enum.Font.GothamMedium
		LoadButton.Text = "Load"
		LoadButton.TextColor3 = Color3.fromRGB(255, 255, 255)
		LoadButton.TextSize = 14.000

		UIStroke_2.Transparency = 0.740
		UIStroke_2.Color = Color3.fromRGB(131, 131, 131)
		UIStroke_2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		UIStroke_2.Parent = LoadButton

		UICorner_2.CornerRadius = UDim.new(0, 2)
		UICorner_2.Parent = LoadButton;
		
		function cl_promis:Visible(value)
			if value then
				Line.Visible = true;
				bthFrame.Visible = true;
				
			else
				Line.Visible = false;
				bthFrame.Visible = false;
			end;
		end;
		
		function cl_promis:SetStatus(Type)
			Value.TextColor3 = cl_promis.Enum.StatusColors[Type];
			
			Value.Text = cl_promis.Enum.StatusTexts[Type];
		end;
		
		cl_promis:SetStatus(cl_promis.Enum.StatusTypes.Unknow);
		
		if promis.isfirst then
			promis.isfirst = false;
			
			cl_promis:Visible(true);
		else
			cl_promis:Visible(false);
		end;
		
		table.insert(promis.games,{
			Callback = cl_promis.Visible,
			_ev = cl_promis,
			f = bthFrame,
		});
		
		Airflow:NewInput(LoaderGame,function()
			for i,v in next , promis.games do
				if v.f == bthFrame then
					v.Callback(v._ev,true);
				else
					v.Callback(v._ev,false);
				end;
			end;
		end);
		
		local loaded = false;
		
		FunalityConnect(LoadButton.MouseButton1Click,function()
			if loaded then
				return;
			end;
			
			loaded = true;
			
			local l,m;
	
			if typeof(cl_promis.selectedLoader) == "function" then
				task.spawn(function()
					pcall(cl_promis.selectedLoader);
				end)
				l = true;
				
			else
				task.spawn(function()
					l , m = pcall(function()
						loadstring(cl_promis.selectedLoader)();
					end);
				end);
			end;
			
			task.wait(0.1);
			
			if l then
				Airflow:Notify({
					Content = "Loading",
					Title = "Loader",
					Duration = 5,
				});
				
				Airflow:CreateAnimation(ExeLoader,0.75,Enum.EasingStyle.Quint,{
					Size = UDim2.new(0, 0, 0, 0)
				});
				
				task.wait(1.25)
				
				Loader:Destroy();
			else
				loaded = false;
				Airflow:Notify({
					Content = "Failed to Load\n"..(m or "failed"),
					Title = "Error",
					Duration = 5,
				});
			end
		end);
		
		function cl_promis:DrawVersion(loader_version : LoaderVersion)
			loader_version = loader_version or {};
			loader_version.Name = loader_version.Name or "Live";
			loader_version.Status = loader_version.Status or cl_promis.StatusTypes.Unknow;
			loader_version.LastUpdate = loader_version.LastUpdate or tick();
			
			local LoaderVersion = Instance.new("Frame")
			local UICorner = Instance.new("UICorner")
			local GameName = Instance.new("TextLabel")
			local Line = Instance.new("Frame")

			LoaderVersion.Name = "LoaderVersion"
			LoaderVersion.Parent = ScrollingFrame
			LoaderVersion.BackgroundColor3 = Color3.fromRGB(91, 91, 91)
			LoaderVersion.BackgroundTransparency = 1.000
			LoaderVersion.BorderColor3 = Color3.fromRGB(255, 255, 255)
			LoaderVersion.BorderSizePixel = 0
			LoaderVersion.ClipsDescendants = true
			LoaderVersion.Size = UDim2.new(1, 0, 0, 35)
			LoaderVersion.ZIndex = 6

			UICorner.CornerRadius = UDim.new(0, 4)
			UICorner.Parent = LoaderVersion

			GameName.Name = "GameName"
			GameName.Parent = LoaderVersion
			GameName.AnchorPoint = Vector2.new(0, 0.5)
			GameName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			GameName.BackgroundTransparency = 1.000
			GameName.BorderColor3 = Color3.fromRGB(0, 0, 0)
			GameName.BorderSizePixel = 0
			GameName.Position = UDim2.new(0, 10, 0.5, 0)
			GameName.Size = UDim2.new(1, 50, 0, 20)
			GameName.ZIndex = 7
			GameName.Font = Enum.Font.GothamMedium
			GameName.Text = loader_version.Name
			GameName.TextColor3 = Color3.fromRGB(255, 255, 255)
			GameName.TextSize = 13.000
			GameName.TextTransparency = 0.300
			GameName.TextWrapped = true
			GameName.TextXAlignment = Enum.TextXAlignment.Left

			Line.Name = "Line"
			Line.Parent = LoaderVersion
			Line.AnchorPoint = Vector2.new(0, 0.5)
			Line.BackgroundColor3 = loader_config.Highlight
			Line.BorderColor3 = Color3.fromRGB(0, 0, 0)
			Line.BorderSizePixel = 0
			Line.Position = UDim2.new(0, 0, 0.5, 0)
			Line.Size = UDim2.new(0, 2, 1, 0)
			Line.ZIndex = 8;
			
			local calb = function(value)
				if value then
					Airflow:CreateAnimation(Line,0.25,Enum.EasingStyle.Quint,{
						Position = UDim2.new(0, 0, 0.5, 0)
					});
					
					Airflow:CreateAnimation(GameName,0.25,Enum.EasingStyle.Quint,{
						Position = UDim2.new(0, 10, 0.5, 0)
					});
					
					cl_promis.selectedLoader = loader_version.LoadScript;
					cl_promis:SetStatus(loader_version.Status);
					
					if typeof(loader_version.LastUpdate) == "string" then
						Value_2.Text = loader_version.LastUpdate
					else
						local data = os.date("*t", loader_version.LastUpdate);
						Value_2.Text = string.format("%s:%s:%s",tostring(data.day),tostring(data.month),tostring(data.year))
					end;
					
				else
					Airflow:CreateAnimation(Line,0.25,Enum.EasingStyle.Quint,{
						Position = UDim2.new(0, -10, 0.5, 0)
					});
					Airflow:CreateAnimation(GameName,0.25,Enum.EasingStyle.Quint,{
						Position = UDim2.new(0, 5, 0.5, 0)
					});
				end;
			end;
			
			if cl_promis.isfirst then
				cl_promis.isfirst = false;
				
				calb(true);
			else
				calb(false);
			end;
			
			table.insert(cl_promis.versions,{
				Callback = calb,
				_f = LoaderVersion
			})
			
			Airflow:NewInput(LoaderVersion,function()
				for i,v in next , cl_promis.versions do
					if v._f == LoaderVersion then
						v.Callback(true);
					else
						v.Callback(false);
					end;
				end;
			end)
		end;
		
		return cl_promis;
	end;
	
	
	return promis;
end;


function Airflow:Unload()
    if FunalityLife.dead then return end
    FunalityLife.dead=true
    self.Unloaded=true
    for _,connection in ipairs(FunalityLife.connections)do pcall(function()connection:Disconnect()end)end
    table.clear(FunalityLife.connections)
    local current=coroutine.running()
    for thread in pairs(FunalityLife.threads)do
        if thread~=current and coroutine.status(thread)~="dead"then pcall(RealTask.cancel,thread)end
    end
    table.clear(FunalityLife.threads)
    for tween in pairs(FunalityLife.tweens)do pcall(function()tween:Cancel()end)end
    table.clear(FunalityLife.tweens)
    for i=#FunalityLife.instances,1,-1 do pcall(function()FunalityLife.instances[i]:Destroy()end)end
    table.clear(FunalityLife.instances)
end
return Airflow;

]====]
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

-- JSON documents and a facade that records real Airflow control values.
local Config={controls={},order={},extras={},applying=false}
local HttpService=game:GetService("HttpService")
local savedData=RuntimeEnvironment.__FUNALITY_DATA
if type(savedData)~="table"then savedData={configs={},editor={}};RuntimeEnvironment.__FUNALITY_DATA=savedData end
savedData.configs=savedData.configs or {};savedData.editor=savedData.editor or {}
savedData.animations=savedData.animations or {}
local function filesystem(name)
    local value=RuntimeEnvironment[name]or getfenv()[name]
    return type(value)=="function"and value or nil
end
local function copyValue(value,depth)
    depth=depth or 0
    assert(depth<12,"Configuration is too deeply nested.")
    local kind=typeof(value)
    if kind=="Color3"then return {__type="Color3",r=value.R,g=value.G,b=value.B}end
    if kind=="EnumItem"then return value.Name end
    if type(value)=="table"then
        local result={}
        for key,item in pairs(value)do
            assert(type(key)=="string"or type(key)=="number","Invalid configuration key.")
            result[key]=copyValue(item,depth+1)
        end
        return result
    end
    if type(value)=="number"then assert(value==value and math.abs(value)<1e9,"Invalid number in configuration.")end
    assert(value==nil or type(value)=="string"or type(value)=="number"or type(value)=="boolean","Unsupported configuration value.")
    return value
end
local function safeName(value)
    local name=tostring(value or""):match("^%s*(.-)%s*$")
    assert(#name>0 and #name<=96,"Use a name between 1 and 96 characters.")
    name=name:gsub('[%c<>:"/\\|?*%.]',"_")
    return name
end
function Config:encode(value)return HttpService:JSONEncode(copyValue(value))end
function Config:decode(text)
    assert(type(text)=="string"and #text<=1000000,"Configuration JSON is missing or too large.")
    return copyValue(HttpService:JSONDecode(text))
end
function Config:saveDocument(category,name,value)
    assert(category=="configs"or category=="editor"or category=="animations","Unknown document category.")
    name=safeName(name)
    local text=self:encode(value)
    local writer=filesystem("writefile")
    if writer then
        local make=filesystem("makefolder")
        if make then pcall(make,"funality");pcall(make,"funality/"..category)end
        writer("funality/"..category.."/cfg_"..name..".json",text)
    end
    savedData[category][name]=text
    return name,writer and"file"or"session"
end
function Config:readDocument(category,name)
    name=safeName(name)
    local reader=filesystem("readfile")
    local exists=filesystem("isfile")
    local path="funality/"..category.."/cfg_"..name..".json"
    local text
    if reader and(not exists or exists(path))then
        local ok,result=pcall(reader,path)
        if ok then text=result end
    end
    text=text or savedData[category][name]
    assert(text,"Saved document was not found: "..name)
    return self:decode(text)
end
function Config:listDocuments(category)
    local names={}
    for name in pairs(savedData[category])do names[name]=true end
    local list=filesystem("listfiles")
    if list then
        local ok,paths=pcall(list,"funality/"..category)
        if ok and type(paths)=="table"then
            for _,path in ipairs(paths)do
                local name=tostring(path):match("[/\\]cfg_(.-)%.json$")
                if name then names[name]=true end
            end
        end
    end
    local result={};for name in pairs(names)do table.insert(result,name)end;table.sort(result)
    return result
end
function Config:deleteDocument(category,name)
    name=safeName(name)
    local exists,remove=filesystem("isfile"),filesystem("delfile")
    local path="funality/"..category.."/cfg_"..name..".json"
    local present=exists and exists(path)
    if not exists then
        local reader=filesystem("readfile")
        if reader then present=pcall(reader,path)end
    end
    if present then assert(remove,"This executor cannot delete saved files.");remove(path)end
    savedData[category][name]=nil
end
function Config:storageText()
    return filesystem("writefile")and"Files: funality/configs and funality/editor"or"Session storage. Export JSON to keep a config between game sessions."
end
local function forward(raw,key)
    local member=raw[key]
    if type(member)=="function"then return function(_,...)return member(raw,...)end end
    return member
end
local methods={AddToggle=true,AddSlider=true,AddTextbox=true,AddDropdown=true,AddKeybind=true,AddColorPicker=true}
function Config:wrapSection(raw,path)
    local manager=self
    return setmetatable({},{__index=function(_,key)
        if not methods[key]or path:sub(1,8)=="Configs/"then return forward(raw,key)end
        return function(_,options)
            if options.Persist==false then return raw[key](raw,options)end
            local spec=table.clone(options)
            local id=path.."/"..key.."/"..tostring(spec.Name)
            local record={kind=key,spec=spec,value=copyValue(spec.Default)}
            local callback=spec.Callback
            spec.Callback=function(value)
                record.value=copyValue(value)
                if callback then return callback(value)end
            end
            record.element=raw[key](raw,spec)
            manager.controls[id]=record;table.insert(manager.order,id)
            return record.element
        end
    end})
end
function Config:wrapWindow(raw)
    local manager=self
    return setmetatable({},{__index=function(_,key)
        if key~="DrawTab"then return forward(raw,key)end
        return function(_,options)
            local tab=raw:DrawTab(options)
            return setmetatable({},{__index=function(_,tabKey)
                if tabKey~="AddSection"then return forward(tab,tabKey)end
                return function(_,sectionOptions)
                    return manager:wrapSection(tab:AddSection(sectionOptions),options.Name.."/"..sectionOptions.Name)
                end
            end})
        end
    end,__newindex=function(_,key,value)raw[key]=value end})
end
function Config:registerExtra(name,accessor)self.extras[name]=accessor end
function Config:snapshot()
    local data={schema=1,settings={},extras={}}
    for id,record in pairs(self.controls)do data.settings[id]=copyValue(record.value)end
    for name,accessor in pairs(self.extras)do data.extras[name]=copyValue(accessor.get())end
    return data
end
function Config:validateControl(record,value)
    if record.kind=="AddSlider"then
        assert(type(value)=="number","Expected slider number.")
        assert(value>=(record.spec.Min or 0)and value<=(record.spec.Max or 100),"Slider value is outside its limits.")
    elseif record.kind=="AddColorPicker"then
        assert(type(value)=="table"and value.__type=="Color3","Expected an encoded color.")
        for _,channel in ipairs({"r","g","b"})do
            local number=value[channel]
            assert(type(number)=="number"and number==number and number>=0 and number<=1,"Invalid color channel.")
        end
    elseif record.kind=="AddToggle"then assert(type(value)=="boolean","Expected toggle boolean.")
    elseif record.kind=="AddDropdown"then
        local allowed={};for _,item in ipairs(record.spec.Values or{})do allowed[item]=true end
        if record.spec.Multi then
            assert(type(value)=="table","Expected a selection list.")
            for key,item in pairs(value)do assert(allowed[type(key)=="number"and item or key],"Unknown dropdown choice.")end
        else assert(allowed[value],"Unknown dropdown choice.")end
    elseif record.kind=="AddTextbox"or record.kind=="AddKeybind"then assert(type(value)=="string"and #value<100000,"Expected text.")end
end
function Config:apply(data,restoreEnabled)
    assert(type(data)=="table"and data.schema==1 and type(data.settings)=="table","Unsupported configuration format.")
    -- Validate every setting and extension before changing live state.
    for id,value in pairs(data.settings)do
        local record=self.controls[id]
        if record then self:validateControl(record,value)end
    end
    for name,value in pairs(data.extras or{})do
        local extra=self.extras[name]
        if extra and extra.validate then extra.validate(value)end
    end
    for _,controller in ipairs(FunControllers)do controller:stop();controller:sync(false)end
    self.applying=true
    local enable={}
    local ok,err=pcall(function()
        for _,id in ipairs(self.order)do
            local record,value=self.controls[id],data.settings[id]
            if value~=nil then
                if record.kind=="AddToggle"and tostring(record.spec.Name):sub(1,7)=="Enable "then
                    if restoreEnabled and value then table.insert(enable,record)end
                else
                    local setter=record.kind=="AddDropdown"and record.element.SetDefault or record.element.SetValue
                    if setter then
                        local restored=record.kind=="AddColorPicker"and Color3.new(value.r,value.g,value.b)or copyValue(value)
                        setter(record.element,restored)
                    end
                end
            end
        end
        for name,value in pairs(data.extras or{})do if self.extras[name]then self.extras[name].set(copyValue(value))end end
    end)
    self.applying=false
    assert(ok,"Configuration could not be applied: "..tostring(err))
    for _,record in ipairs(enable)do record.element:SetValue(true)end
end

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

local function geniter(f, s, c)
	if type(f) ~= "function" then
		local mt = getmetatable(f)

		if type(mt) == "table" and mt.__iter then
			f, s, c = mt.__iter(f)
		elseif type(f) == "table" then
			f, s, c = next, f, nil
		end
	end

	return function()
		local r = table.pack(f(s, c))

		if r[1] == nil then
			return false
		end

		c = r[1]

		return true, table.unpack(r, 1, r.n)
	end
end


-- Shared lifecycle and toy adapter for the extracted features.
local ToyUse = setmetatable({}, {__mode="k"})
local PendingSpawn
local SpawnClaims=setmetatable({},{__mode="k"})
local SharedState = {}
local function characterRoot()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end
local function ownedFolders()
    local folders = {}
    local normal = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if normal then table.insert(folders, normal) end
    local plots, items = Workspace:FindFirstChild("Plots"), Workspace:FindFirstChild("PlotItems")
    if plots and items then
        for _, plot in ipairs(plots:GetChildren()) do
            local sign = plot:FindFirstChild("PlotSign")
            local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
            if owners then
                for _, owner in ipairs(owners:GetChildren()) do
                    if owner:IsA("StringValue") and owner.Value == LocalPlayer.Name then
                        local folder = items:FindFirstChild(plot.Name)
                        if folder then table.insert(folders, folder) end
                        break
                    end
                end
            end
        end
    end
    return folders
end
local function toyRoot(toy)
    if toy:IsA("BasePart") then return toy end
    local preferred=({FireworkSparkler="Stick",PalletLightBrown="SoundPart",FoodCoconut="SoundPart"})[toy.Name]
    if preferred then
        local part=toy:FindFirstChild(preferred,true)
        return part and part:IsA("BasePart")and part or nil
    end
    return toy:FindFirstChild("SoundPart", true) or toy:FindFirstChild("Stick", true)
        or (toy:IsA("Model") and toy.PrimaryPart) or toy:FindFirstChildWhichIsA("BasePart", true)
end
local function deleteToy(toy)
    local folder = ReplicatedStorage:FindFirstChild("MenuToys")
    local remote = folder and folder:FindFirstChild("DestroyToy")
    if remote and toy and toy.Parent then
        toy:SetAttribute("AirflowPendingDelete",true)
        pcall(function() remote:FireServer(toy) end)
    end
end
local function isOwner(part)
    if not part or not part.Parent or part.Anchored then return false end
    local owner = part:FindFirstChild("PartOwner")
    if owner then
        return (owner:IsA("StringValue") and owner.Value == LocalPlayer.Name)
            or (owner:IsA("ObjectValue") and owner.Value == LocalPlayer)
    end
    local ok, age = pcall(function() return part.ReceiveAge end)
    return ok and age == 0
end
local function askOwner(part,allowDistant)
    local folder = ReplicatedStorage:FindFirstChild("GrabEvents")
    local remote = folder and folder:FindFirstChild("SetNetworkOwner")
    local root = characterRoot()
    if remote and root and part and part.Parent and (allowDistant or (root.Position-part.Position).Magnitude <= 30) then
        local delta=part.Position-root.Position
        local aim=part.CFrame
        if delta.Magnitude>.001 then
            local up=math.abs(delta.Unit:Dot(Vector3.yAxis))>.99 and Vector3.xAxis or Vector3.yAxis
            aim=CFrame.lookAt(root.Position,part.Position,up)
        end
        remote:FireServer(part,aim)
    end
end
local Rig = {}
Rig.__index = Rig
function Rig.new(title, section)
    local self = setmetatable({title=title, enabled=false, generation=0, working=false,
        resources={}, connections={}, toys={}, properties={}, requests={},cleanupToys={}, syncing=false}, Rig)
    self.status = section:AddLabel("Status: off")
    table.insert(FunControllers, self)
    return self
end
function Rig:statusText(message)
    pcall(function() self.status:Edit("Status: " .. message) end)
end
function Rig:active(gen) return not Unloaded and self.enabled and self.generation == gen end
function Rig:check(gen)
    if not self:active(gen) then error("Cancelled", 0) end
end
function Rig:resource(object)
    table.insert(self.resources, object)
    return object
end
function Rig:listen(signal,callback)
    local gen=self.generation
    local connection=signal:Connect(function(...)
        if self:active(gen)then callback(...)end
    end)
    table.insert(self.connections,connection)
    return connection
end
function Rig:property(object, key, value)
    local saved = self.properties[object]
    if not saved then saved={}; self.properties[object]=saved end
    if saved[key] == nil then saved[key]={old=object[key], value=value} end
    saved[key].value = value
    object[key] = value
end
function Rig:sync(value)
    self.syncing = true
    if self.toggle then pcall(function() self.toggle:SetValue(value) end) end
    self.syncing = false
end
function Rig:stop()
    self.enabled=false
    self.generation+=1
    self.repairing=false
    self.queuedBuilder=nil
    for request in pairs(self.requests)do request.cancel(true)end
    table.clear(self.requests)
    for _, connection in ipairs(self.connections) do connection:Disconnect() end
    table.clear(self.connections)
    if self.onStop then
        local ok, err=pcall(self.onStop)
        if not ok then warn(self.title .. " cleanup: " .. tostring(err)) end
    end
    for i=#self.resources,1,-1 do pcall(function() self.resources[i]:Destroy() end) end
    table.clear(self.resources)
    for object, values in pairs(self.properties) do
        for key, entry in pairs(values) do
            pcall(function()
                if object.Parent and object[key] == entry.value then object[key]=entry.old end
            end)
        end
    end
    table.clear(self.properties)
    for _, entry in ipairs(self.toys) do
        ToyUse[entry.toy]=nil
        if entry.created then
            if entry.toy.Parent then table.insert(self.cleanupToys,entry.toy)end
            deleteToy(entry.toy)
        elseif entry.toy.Parent and entry.frame then
            pcall(function()
                entry.toy:PivotTo(entry.frame)
                if entry.part and entry.part.Parent then
                    entry.part.AssemblyLinearVelocity=entry.linear
                    entry.part.AssemblyAngularVelocity=entry.angular
                end
            end)
        end
    end
    table.clear(self.toys)
    self:statusText("off")
end
function Rig:fail(message, gen)
    if not self:active(gen) then return end
    self:stop()
    self:sync(false)
    self:statusText("stopped; see notification")
    notify(self.title, tostring(message))
    warn(self.title .. ": " .. tostring(message))
end
function Rig:step(signal,callback)
    local gen = self.generation
    local connection = signal:Connect(function(dt)
        if not self:active(gen) then return end
        local ok, err = pcall(callback, math.min(dt,.1))
        if not ok then self:fail(err,gen) end
    end)
    table.insert(self.connections, connection)
    return connection
end
function Rig:connect(callback)return self:step(RunService.Heartbeat,callback)end
function Rig:start(builder)
    if Unloaded then return end
    if self.enabled then return end
    if self.working then
        self.queuedBuilder={builder=builder,generation=self.generation}
        self:statusText("retry queued; finishing previous cleanup")
        self:sync(true)
        return
    end
    local carry=SharedState.HandCarry
    if carry and carry~=self and(self.title=="Spider Legs"or self.title=="Centipede"or self.title=="Control All"or self.title=="UFO"or self.title=="Realistic Cat"or self.title=="Mech Suit")then
        carry:releaseCarry()
    end
    self:stop()
    self.enabled=true
    self.working=true
    local gen=self.generation
    local token={}
    self.buildToken=token
    self:statusText("building")
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            local deadline=os.clock()+3
            while #self.cleanupToys>0 and os.clock()<deadline do
                self:check(gen)
                for i=#self.cleanupToys,1,-1 do if not self.cleanupToys[i].Parent then table.remove(self.cleanupToys,i)end end
                if #self.cleanupToys>0 then task.wait(.05)end
            end
            self:check(gen)
            builder(gen)
        end)
        if self.buildToken~=token then return end
        self.working=false;self.buildToken=nil
        if not ok then self:fail(err,gen)
        elseif self:active(gen) then self:statusText("active") end
        local queued=self.queuedBuilder
        if queued and queued.generation==self.generation and not Unloaded then
            self.queuedBuilder=nil
            task.defer(function()
                if not Unloaded and queued.generation==self.generation then self:start(queued.builder);self:sync(self.enabled or self.queuedBuilder~=nil)end
            end)
        end
    end)
end
function Rig:bindToggle(section, builder)
    self.builder=builder
    self.toggle=section:AddToggle({Name="Enable "..self.title, Default=false, Callback=function(value)
        if self.syncing then return end
        if value then self:start(builder) else self:stop() end
    end})
    section:AddButton({Name="Stop "..self.title, Callback=function() self:stop(); self:sync(false) end})
    section:AddButton({Name="Retry "..self.title,Callback=function()
        self:stop();self:start(self.builder);self:sync(self.enabled or self.queuedBuilder~=nil)
    end})
end
function Rig:invoke(remote,gen,timeout,...)
    local args=table.pack(...)
    local done,success,result=false,false,nil
    task.spawn(function()
        if not self:active(gen)then return end
        success,result=pcall(function()return remote:InvokeServer(table.unpack(args,1,args.n))end)
        done=true
    end)
    local deadline=os.clock()+timeout
    while self:active(gen)and not done and os.clock()<deadline do task.wait(.05)end
    self:check(gen)
    if not done then return false,"Server request timed out"end
    return success,result
end
function Rig:claim(part,gen)
    local start=os.clock()
    repeat
        self:check(gen)
        askOwner(part)
        if isOwner(part) then return end
        task.wait(.1)
    until os.clock()-start>3 or not part.Parent
    error("The server did not grant ownership for " .. part:GetFullName(),0)
end
function Rig:inventoryFolders()
    if self.inventoryMode=="outside"then
        local folder=Workspace:FindFirstChild(LocalPlayer.Name.."SpawnedInToys")
        return folder and {folder}or{}
    end
    return ownedFolders()
end
function Rig:toyPart(toy)
    if self.resolveToyRoot then return self:resolveToyRoot(toy)end
    return toyRoot(toy)
end
function Rig:takeToy(name,gen,fresh,spawnFrame,skipClaim)
    self:check(gen)
    fresh=fresh or self.forceFresh
    if self.needsPlot then self:ensurePlot(gen)end
    for _, folder in ipairs(fresh and {}or self:inventoryFolders()) do
        for _, toy in ipairs(folder:GetChildren()) do
            if toy.Name==name and not ToyUse[toy] and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete") then
                local part=self:toyPart(toy)
                if part and not part.Anchored then
                    ToyUse[toy]=self
                    table.insert(self.toys,{toy=toy,created=false,frame=toy:GetPivot(),part=part,
                        linear=part.AssemblyLinearVelocity,angular=part.AssemblyAngularVelocity})
                    if self.prepareToy then self.prepareToy(toy,gen)end
                    if not skipClaim then self:claim(part,gen)end
                    return toy,part
                end
            end
        end
    end
    local deadline=os.clock()+10
    while PendingSpawn and os.clock()<deadline do
        self:check(gen)
        if os.clock()>=PendingSpawn.deadline then PendingSpawn.cancel(true)else task.wait(.05)end
    end
    if PendingSpawn then error("Another toy spawn request has not returned yet.",0) end
    if self:toyCost(name)then self:waitToyCapacity(name,gen)end
    local menu=ReplicatedStorage:FindFirstChild("MenuToys")
    local remote=menu and menu:FindFirstChild("SpawnToyRemoteFunction")
    if not remote then error("SpawnToyRemoteFunction is unavailable in this place.",0) end
    local can=LocalPlayer:FindFirstChild("CanSpawnToy")
    deadline=os.clock()+12
    while can and not can.Value and os.clock()<deadline do self:check(gen); task.wait(.12) end
    self:check(gen)
    if can and not can.Value then error("Toy limit or cooldown blocked "..name..". Free toy slots and try again.",0) end
    local folders=self:inventoryFolders()
    if #folders==0 then error("Your toy inventory was not found. Spawn a toy first.",0) end
    local found,failed,done
    local listeners={}
    local request={deadline=os.clock()+8,before={}}
    for _,folder in ipairs(folders)do for _,child in ipairs(folder:GetChildren())do request.before[child]=true end end
    local function observe(child)
        if PendingSpawn==request and not request.cancelled and self:active(gen)and not found
            and child.Name==name and not request.before[child]and not ToyUse[child]and not SpawnClaims[child]then
            found=child;request.found=child;SpawnClaims[child]=request
        end
    end
    local function release()
        for _,connection in ipairs(listeners)do connection:Disconnect()end
        table.clear(listeners)
        if PendingSpawn==request then PendingSpawn=nil end
        self.requests[request]=nil
    end
    request.cancel=function(discard)
        if request.cancelled then return end
        request.cancelled=true
        release()
        if found and SpawnClaims[found]==request then
            SpawnClaims[found]=nil
            if discard and not ToyUse[found]then deleteToy(found)end
        end
    end
    for _,folder in ipairs(folders) do table.insert(listeners,folder.ChildAdded:Connect(observe)) end
    local root=characterRoot()
    if not root then for _,c in ipairs(listeners)do c:Disconnect()end; error("Character is not ready.",0) end
    PendingSpawn=request
    self.requests[request]=true
    task.spawn(function()
        if not self:active(gen)then
            failed="Cancelled";done=true
            if PendingSpawn==request then PendingSpawn=nil end
            return
        end
        local ok,err=pcall(function()return remote:InvokeServer(name,spawnFrame or root.CFrame*CFrame.new(0,3,-7),Vector3.zero)end)
        if not ok then failed=tostring(err) end
        done=true
        if ok and typeof(err)=="Instance"then
            if PendingSpawn==request then observe(err)
            elseif request.cancelled and not request.before[err]and not ToyUse[err]and not SpawnClaims[err]then deleteToy(err)end
        end
    end)
    while self:active(gen)and not request.cancelled and not found and not failed and os.clock()<request.deadline do task.wait(.05)end
    if not found then
        request.cancel(true)
        self:check(gen)
        error(failed or (done and "The server did not spawn "..name..". Check toy ownership and limits." or "Toy spawn timed out: "..name),0)
    end
    if not self:active(gen)or request.cancelled then request.cancel(true);self:check(gen);error("Spawn cancelled",0)end
    release()
    ToyUse[found]=self
    SpawnClaims[found]=nil
    table.insert(self.toys,{toy=found,created=true})
    local part=self:toyPart(found)
    deadline=os.clock()+4
    while not part and found.Parent and os.clock()<deadline do self:check(gen);task.wait(.1);part=self:toyPart(found)end
    if not part then error("Spawned toy has no movable part: "..name,0) end
    if self.prepareToy then self.prepareToy(found,gen)end
    if not skipClaim then self:claim(part,gen)end
    return found,part
end
function Rig:noCollision(toy)
    local pieces=toy:GetDescendants()
    if toy:IsA("BasePart") then table.insert(pieces,toy) end
    for _,part in ipairs(pieces) do
        if part:IsA("BasePart") then self:property(part,"CanCollide",false) end
    end
end
function Rig:attach(slot,name,gen,align,fresh)
    local toy,part=self:takeToy(name,gen,fresh)
    self:check(gen)
    slot.toy=toy
    slot.controlled=part
    slot.name=name;slot.align=align;slot.lossTime=0;slot.requestTime=0;slot.recoverNow=false
    self:noCollision(toy)
    local target=slot.part:FindFirstChild("Attachment")
    assert(target,"Rig target attachment is missing.")
    local att=self:resource(Instance.new("Attachment"))
    att.Name="AirflowFunToyAttachment"; att.Parent=part
    if align then align(slot,toy,part,att) end
    local ap=self:resource(Instance.new("AlignPosition"))
    ap.Name="AirflowFunPosition";ap.Mode=Enum.PositionAlignmentMode.TwoAttachment
    ap.Attachment0=att;ap.Attachment1=target;ap.MaxForce=4000000
    ap.MaxVelocity=120;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true;ap.Parent=part
    local ao=self:resource(Instance.new("AlignOrientation"))
    ao.Name="AirflowFunOrientation";ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment
    ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000
    ao.Responsiveness=200;ao.RigidityEnabled=true;ao.Parent=part
    slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
    slot.touchConnections={}
    local function watchTouch(piece)
        if not piece:IsA("BasePart")then return end
        local connection=self:listen(piece.Touched,function(hit)
            if not hit then return end
            local current=hit.Parent
            while current and current~=Workspace do
                local player=current:IsA("Model")and Players:GetPlayerFromCharacter(current)
                if player then
                    if player~=LocalPlayer then slot.recoverNow=true end
                    break
                end
                current=current.Parent
            end
        end)
        table.insert(slot.touchConnections,connection)
    end
    if toy:IsA("BasePart")then watchTouch(toy)end
    for _,piece in ipairs(toy:GetDescendants())do watchTouch(piece)end
end
function Rig:retireSlot(slot)
    for _,connection in ipairs(slot.touchConnections or {})do
        connection:Disconnect()
        local i=table.find(self.connections,connection);if i then table.remove(self.connections,i)end
    end
    for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
        pcall(function()object:Destroy()end)
        local i=table.find(self.resources,object);if i then table.remove(self.resources,i)end
    end
    local toy=slot.toy
    for i,entry in ipairs(self.toys)do
        if entry.toy==toy then
            table.remove(self.toys,i);ToyUse[toy]=nil
            if entry.created then deleteToy(toy)
            elseif toy.Parent and entry.frame and entry.part and isOwner(entry.part)then
                pcall(function()
                    toy:PivotTo(entry.frame)
                    entry.part.AssemblyLinearVelocity=entry.linear;entry.part.AssemblyAngularVelocity=entry.angular
                end)
            end
            break
        end
    end
    if toy then
        local pieces=toy:GetDescendants()
        if toy:IsA("BasePart")then table.insert(pieces,toy)end
        for _,piece in ipairs(pieces)do
            local saved=self.properties[piece]
            if saved then
                for key,entry in pairs(saved)do
                    pcall(function()if piece.Parent and piece[key]==entry.value then piece[key]=entry.old end end)
                end
                self.properties[piece]=nil
            end
        end
    end
    slot.toy=nil;slot.controlled=nil
end
function Rig:repairSlot(slot)
    if self.repairing then return end
    local gen=self.generation
    self.repairing=true
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            self:statusText("repairing a displaced or removed toy")
            local name,align=slot.name,slot.align
            self:retireSlot(slot)
            self:attach(slot,name,gen,align,true)
        end)
        if self.generation~=gen then return end
        self.repairing=false
        if not ok then self:fail(err,gen)else self:statusText("active")end
    end)
end
function Rig:watchSlots(slots)
    local elapsed=0
    self:connect(function(dt)
        elapsed+=dt
        if elapsed<.1 then return end
        local step=elapsed
        elapsed=0
        for _,slot in ipairs(slots) do
            if slot.building then continue end
            if self.invalidSlot and self.invalidSlot(slot)then self:repairSlot(slot);continue end
            if not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent
                or not slot.attachment or not slot.attachment.Parent or not slot.position or not slot.position.Parent
                or not slot.orientation or not slot.orientation.Parent then
                self:repairSlot(slot)
                continue
            end
            local part=slot.controlled
            local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
            local displaced=not self.followOwnedSlots and(part.Position-goal.Position).Magnitude>2
            local owner=isOwner(part)
            slot.requestTime=(slot.requestTime or 0)+step
            if not owner or displaced or slot.recoverNow then
                if slot.requestTime>=.15 then
                    slot.requestTime=0
                    askOwner(part,true)
                end
                if isOwner(part)then
                    part.CFrame=goal
                    part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
                    slot.recoverNow=false;slot.lossTime=0
                else
                    slot.lossTime=(slot.lossTime or 0)+step
                    if slot.lossTime>=2 then self:repairSlot(slot)end
                end
            else slot.lossTime=0 end
        end
    end)
end
function Rig:followSlots(slots,dt)
    -- Move owned wing assemblies together before physics instead of correcting
    -- normal turning lag with independent 10 Hz recovery teleports.
    for _,slot in ipairs(slots)do
        local part,att,target=slot.controlled,slot.attachment,slot.target
        if not(part and part.Parent and att and att.Parent and target and target.Parent)then continue end
        local owned
        if self.ownsPhysics then owned=self:ownsPhysics(part)else owned=isOwner(part)end
        if slot.position and slot.position.Parent then slot.position.Enabled=not owned or self.keepPositionConstraints==true end
        if slot.orientation and slot.orientation.Parent then slot.orientation.Enabled=not owned or self.keepPositionConstraints==true end
        if not owned then slot.lastGoal=nil;continue end
        local goal=slot.part.CFrame*target.CFrame*att.CFrame:Inverse()
        local previous=slot.lastGoal
        local offset=part.CFrame:PointToObjectSpace(part.AssemblyCenterOfMass)
        part.CFrame=goal
        local linear,angular=Vector3.zero,Vector3.zero
        if previous and dt>.0001 then
            linear=(goal*offset-previous*offset)/dt
            local maxLinear=self.followMaxLinearVelocity or 200
            if linear.Magnitude>maxLinear then linear=linear.Unit*maxLinear end
            local axis,angle=(goal.Rotation*previous.Rotation:Inverse()):ToAxisAngle()
            angular=axis*math.min(angle/dt,self.followMaxAngularVelocity or 40)
        end
        part.AssemblyLinearVelocity=linear;part.AssemblyAngularVelocity=angular
        slot.lastGoal=goal
    end
end
local function sectionSlider(section,name,min,max,default,callback,round)
    return section:AddSlider({Name=name,Min=min,Max=max,Default=default,Round=round or 0,Callback=callback})
end
local function updateSharedCharacter()
    SharedState.UniversalPlayerRoot=characterRoot()
    SharedState.UniverChar=LocalPlayer.Character
    SharedState.UniversalPlayerHumanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    SharedState.Torso=LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("Torso") or LocalPlayer.Character:FindFirstChild("UpperTorso"))
end
updateSharedCharacter()
table.insert(lifecycle,LocalPlayer.CharacterAdded:Connect(function(character)
    character:WaitForChild("HumanoidRootPart",10)
    updateSharedCharacter()
end))
table.insert(lifecycle,LocalPlayer.CharacterRemoving:Connect(function()
    SharedState.BarrierDisabled=nil
    for _,controller in ipairs(FunControllers) do controller:stop();controller:sync(false)end
    SharedState.UniversalPlayerRoot=nil
end))
-- The original ClaimEmptyPlot handshake uses the house sign's PlusGrabPart.
local function plotOwners(plot)
    local sign=plot:FindFirstChild("PlotSign")
    return sign and sign:FindFirstChild("ThisPlotsOwners")
end
local function ownsPlot(plot)
    local owners=plotOwners(plot)
    if not owners then return false end
    for _,value in ipairs(owners:GetChildren())do
        if (value:IsA("StringValue") and value.Value==LocalPlayer.Name)
            or (value:IsA("ObjectValue") and value.Value==LocalPlayer)then return true end
    end
    return false
end
local function plotEmpty(plot)
    local owners=plotOwners(plot)
    if not owners then return false end
    for _,value in ipairs(owners:GetChildren())do
        if (value:IsA("StringValue") and value.Value~="")or(value:IsA("ObjectValue")and value.Value~=nil)then return false end
    end
    return true
end
local function findOwnedPlot()
    local plots=Workspace:FindFirstChild("Plots")
    if plots then
        for _,plot in ipairs(plots:GetChildren())do if ownsPlot(plot)then return plot end end
    end
end
local function insidePlot(plot,root)
    local area=plot and plot:FindFirstChild("PlotArea")
    if not area or not root then return false end
    local p=area.CFrame:PointToObjectSpace(root.Position)
    return math.abs(p.X)<=area.Size.X*.5 and math.abs(p.Y)<=area.Size.Y*.5 and math.abs(p.Z)<=area.Size.Z*.5
end
function Rig:enterPlot(plot,gen)
    self:check(gen)
    local root=characterRoot()
    local area=plot:FindFirstChild("PlotArea")
    assert(root and area,"The house or character is unavailable.")
    assert(ownsPlot(plot),"House ownership was lost.")
    if not insidePlot(plot,root)then
        self:statusText("entering "..plot.Name)
        local x=math.min(10,area.Size.X*.2)
        local z=math.min(10,area.Size.Z*.2)
        root.CFrame=area.CFrame*CFrame.new(x,-math.min(5,area.Size.Y*.2),z)
        root.AssemblyLinearVelocity=Vector3.zero
        task.wait(.2)
        self:check(gen)
    end
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    local deadline=os.clock()+5
    while inPlot and not inPlot.Value and os.clock()<deadline do
        self:check(gen)
        task.wait(.1)
    end
    self:check(gen)
    if inPlot and not inPlot.Value then error("The server did not register entry into your house.",0)end
    self.plot=plot
    SharedState.PlotPlayerIsOwner=plot.Name
    local items=Workspace:FindFirstChild("PlotItems")
    deadline=os.clock()+5
    while (not items or not items:FindFirstChild(plot.Name))and os.clock()<deadline do
        self:check(gen);task.wait(.1);items=Workspace:FindFirstChild("PlotItems")
    end
    self:check(gen)
    assert(items and items:FindFirstChild(plot.Name),"Your house toy inventory did not appear.")
end
function Rig:ensurePlot(gen)
    self:check(gen)
    local owned=findOwnedPlot()
    if owned then self:enterPlot(owned,gen);return owned end
    local plots=Workspace:FindFirstChild("Plots")
    assert(plots,"This place has no house service.")
    local foundFree=false
    for _,plot in ipairs(plots:GetChildren())do
        self:check(gen)
        if not plotEmpty(plot)then continue end
        local sign=plot:FindFirstChild("PlotSign")
        local plus=sign and sign:FindFirstChild("PlusGrabPart",true)
        if not plus or not plus:IsA("BasePart")then continue end
        foundFree=true
        self:statusText("claiming "..plot.Name)
        local root=characterRoot()
        assert(root,"Character is not ready.")
        root.CFrame=plus.CFrame*CFrame.new(-5,0,-5)
        root.AssemblyLinearVelocity=Vector3.zero
        for _=1,20 do
            self:check(gen)
            if ownsPlot(plot)then self:enterPlot(plot,gen);return plot end
            if not plotEmpty(plot)then break end
            askOwner(plus,true)
            task.wait(.1)
        end
        if ownsPlot(plot)then self:enterPlot(plot,gen);return plot end
    end
    error(foundFree and "The server did not grant ownership of a free house."or"No free house was found.",0)
end
function Rig:leavePlot(gen)
    self:check(gen)
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    if not inPlot or not inPlot.Value then return end
    local spawn=Workspace:FindFirstChild("SpawnLocation")
    assert(spawn and spawn:IsA("BasePart"),"SpawnLocation is unavailable; move outside the house before building.")
    local root=characterRoot()
    assert(root,"Character is not ready.")
    root.CFrame=spawn.CFrame*CFrame.new(0,5,0)
    root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat task.wait(.1);self:check(gen)until not inPlot.Value or os.clock()>deadline
    assert(not inPlot.Value,"The server did not register leaving the house.")
end
local function inventoryCapacity()
    local cap=LocalPlayer:FindFirstChild("ToysLimitCap")
    local used=LocalPlayer:FindFirstChild("UsedToyPoints")
    local total=cap and tonumber(cap.Value)
    local spent=used and tonumber(used.Value)
    if not total or not spent or total<0 or spent<0 then return nil end
    return math.max(0,total-spent),total,spent
end
function Rig:toyCost(name)
    return ({FireworkSparkler=20,NinjaKunai=5})[name]
end
function Rig:checkToyCapacity(name,count)
    local cost=self:toyCost(name);if not cost then return end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    assert(free>=cost*count,"Not enough inventory points: "..(cost*count).." required, "..free.." available.")
end
function Rig:waitToyCapacity(name,gen)
    local cost=self:toyCost(name);if not cost then return end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    local deadline=os.clock()+3
    -- Deleting a damaged toy refunds points asynchronously on the server.
    while free<cost and os.clock()<deadline do
        self:check(gen);task.wait(.1);free=inventoryCapacity()or 0
    end
    self:check(gen)
    self:checkToyCapacity(name,1)
end
function Rig:fitToyCount(name,wanted,multiple)
    local cost=self:toyCost(name);if not cost then return wanted end
    local free=inventoryCapacity()
    assert(free,"ToysLimitCap / UsedToyPoints are unavailable; capacity cannot be checked.")
    local reusable=0
    for _,folder in ipairs(self:inventoryFolders())do
        for _,toy in ipairs(folder:GetChildren())do
            if toy.Name==name and not ToyUse[toy] and not toy:GetAttribute("AirflowPendingDelete")and toy:GetAttribute("Connected1")~=true then reusable+=1 end
        end
    end
    local count=math.min(wanted,math.floor(free/cost)+reusable)
    count=math.floor(count/multiple)*multiple
    assert(count>=multiple,"Not enough inventory capacity for "..name.." toys ("..(multiple*cost).." points required).")
    if count<wanted then
        notify(self.title,self.title=="Wings"and string.format("%d free points: building %d parts (%d per wing).",free,count,count/2)
            or string.format("%d free points: using %d %s toys.",free,count,name))
    end
    return count
end
function Rig:detachHoldable(toy,gen)
    self:check(gen)
    local part=toyRoot(toy)
    assert(part,"The coconut movable part is unavailable.")
    local hold,rigid,grab,drop
    local function refresh()
        hold=toy:FindFirstChild("HoldPart",true)
        rigid=hold and(hold:FindFirstChild("RigidConstraint",true)or hold:FindFirstChildWhichIsA("RigidConstraint",true))
            or toy:FindFirstChild("RigidConstraint",true)
        if rigid and not rigid:IsA("RigidConstraint")then rigid=nil end
        grab=hold and hold:FindFirstChild("HoldItemRemoteFunction",true)
        drop=hold and hold:FindFirstChild("DropItemRemoteFunction",true)
    end
    local function freeOwned()
        refresh()
        if isOwner(part)and(not rigid or not rigid.Attachment1)then
            if rigid and rigid.Parent then self:property(rigid,"Enabled",false)end
            return true
        end
        return false
    end
    -- A free, already owned coconut needs no character attachment handshake.
    -- Requiring that handshake was rejecting otherwise usable spawned toys.
    self:listen(toy.DescendantAdded,function(descendant)
        if descendant.Name=="HoldPart"or descendant:IsA("RigidConstraint")then freeOwned()end
    end)
    if freeOwned()then return end
    askOwner(part)
    task.wait(.1);self:check(gen)
    if freeOwned()then return end
    local character=LocalPlayer.Character
    local arm=character and(character:FindFirstChild("Left Arm")or character:FindFirstChild("LeftHand"))
    local grip=arm and arm:FindFirstChild("LeftGripAttachment")
    local lastError="Coconut ownership was not granted"
    for attempt=1,2 do
        self:check(gen)
        if not toy.Parent then error("The coconut was removed; Retry can start a fresh build.",0)end
        if freeOwned()then return end
        if rigid and rigid.Attachment1 and drop then
            local ok,err=self:invoke(drop,gen,1.5,toy)
            if not ok then lastError=tostring(err)end
        elseif grip and grab then
            if isOwner(part)then part.CFrame=arm.CFrame*CFrame.new(0,-1,-1.5)end
            local ok,err=self:invoke(grab,gen,1.5,toy,character)
            if not ok then lastError=tostring(err)end
            local deadline=os.clock()+.4
            while(not rigid or not rigid.Attachment1)and os.clock()<deadline do
                self:check(gen);if freeOwned()then return end;task.wait(.05)
            end
            if rigid and rigid.Attachment1 and drop then
                ok,err=self:invoke(drop,gen,1.5,toy)
                if not ok then lastError=tostring(err)end
            end
        else lastError="Coconut hold/drop service or character grip is unavailable"end
        self:check(gen)
        askOwner(part,true)
        task.wait(.15*attempt);self:check(gen)
        if freeOwned()then return end
    end
    error(lastError..". This attempt was cleaned up; use Retry Coconut Forms to try again.",0)
end
local function newRigTarget(ctx,name)
    local part=ctx:resource(Instance.new("Part"))
    part.Name=name;part.Anchored=true;part.Transparency=1
    part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Parent=Workspace
    local attachment=Instance.new("Attachment",part);attachment.Name="Attachment"
    return part
end
local function alignToyLength(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local axes={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
    local longest=axes[1]
    for i=2,3 do if axes[i].Magnitude>longest.Magnitude then longest=axes[i]end end
    local direction=longest.Unit
    local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+direction,up))
end
local function alignToyPanel(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local normal,right
    if size.X<=size.Y and size.X<=size.Z then normal=bounds.RightVector;right=bounds.UpVector
    elseif size.Z<=size.X and size.Z<=size.Y then normal=bounds.LookVector;right=bounds.RightVector
    else normal=bounds.UpVector;right=bounds.RightVector end
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.fromMatrix(bounds.Position,right,normal,right:Cross(normal)))
end
local function alignPartLength(_,_,part,attachment)
    local size=part.Size
    local axis=size.Y>=size.X and size.Y>=size.Z and Vector3.yAxis
        or(size.X>=size.Z and Vector3.xAxis or Vector3.zAxis)
    local up=math.abs(axis.Y)>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=CFrame.lookAt(Vector3.zero,axis,up)
end
local function segmentFrame(a,b,up)
    local delta=b-a
    if delta.Magnitude<.001 then b=a+Vector3.zAxis;delta=Vector3.zAxis end
    if math.abs(delta.Unit:Dot(up))>.97 then up=Vector3.xAxis end
    return CFrame.lookAt((a+b)*.5,b,up)
end
-- Reuse the imported, verified house-barrier procedure before moving house toys outside.
function Rig:ensureHouseBarrier(gen)
    if SharedState.BarrierDisabled then return end
    local barrier
    for _,other in ipairs(FunControllers)do if other.title=="House Barrier"then barrier=other;break end end
    assert(barrier and barrier.builder,"House Barrier is unavailable.")
    self:statusText("preparing house barrier")
    if not barrier.enabled and not barrier.working then barrier:start(barrier.builder);barrier:sync(true)end
    local deadline=os.clock()+35
    repeat
        self:check(gen)
        if SharedState.BarrierDisabled then return end
        if not barrier.enabled and not barrier.working then break end
        task.wait(.1)
    until os.clock()>deadline
    self:check(gen)
    assert(SharedState.BarrierDisabled,"House Barrier could not be verified. Use Retry after fixing its notification.")
end
do
local input=game:GetService("UserInputService")
local custom=true
local size=11
local savedIcon,savedBehavior
local wasOpen=false
local bound=false
local binding="funality.cursor."..tostring({}):gsub("[^%w]","")
local gui=Instance.new("ScreenGui")
gui.Name="FunalityCursor";gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
gui.DisplayOrder=10000;gui.ZIndexBehavior=Enum.ZIndexBehavior.Global
gui.Enabled=false
gui.Parent=Airflow.ScreenGui.Parent
local cursor=Instance.new("Frame")
cursor.Name="Cursor";cursor.AnchorPoint=Vector2.new(.5,.5);cursor.Size=UDim2.fromOffset(size,size)
cursor.BackgroundTransparency=1;cursor.Visible=false;cursor.ZIndex=11000;cursor.Parent=gui
local modal=Instance.new("TextButton")
modal.Size=UDim2.fromOffset(1,1);modal.BackgroundTransparency=1;modal.Text=""
modal.Modal=false;modal.Visible=false;modal.Active=false;modal.Parent=gui
local cross=Instance.new("Frame")
cross.Size=UDim2.fromScale(1,1);cross.BackgroundTransparency=1;cross.Parent=cursor
local whiteParts={}
for _,vertical in ipairs({false,true})do
    local outline=Instance.new("Frame")
    outline.AnchorPoint=Vector2.new(.5,.5);outline.Position=UDim2.fromScale(.5,.5)
    outline.Size=vertical and UDim2.new(0,3,1,0)or UDim2.new(1,0,0,3)
    outline.BackgroundColor3=Color3.fromRGB(15,15,15);outline.BorderSizePixel=0;outline.ZIndex=11001;outline.Parent=cross
    local inner=Instance.new("Frame")
    inner.AnchorPoint=Vector2.new(.5,.5);inner.Position=UDim2.fromScale(.5,.5)
    inner.Size=vertical and UDim2.new(0,1,1,-2)or UDim2.new(1,-2,0,1)
    inner.BackgroundColor3=Color3.fromRGB(255,255,255);inner.BorderSizePixel=0;inner.ZIndex=11002;inner.Parent=cross
    table.insert(whiteParts,inner)
end
local image=Instance.new("ImageLabel")
image.Size=UDim2.fromScale(1,1);image.BackgroundTransparency=1;image.ZIndex=11003;image.Visible=false;image.Parent=cursor
local function restore()
    if bound then RunService:UnbindFromRenderStep(binding);bound=false end
    modal.Modal=false;modal.Visible=false;modal.Active=false;gui.Enabled=false
    if wasOpen then
        input.MouseIconEnabled=savedIcon
        input.MouseBehavior=savedBehavior
    end
    wasOpen=false;cursor.Visible=false;modal.Modal=false
end
local function draw()
    local open=not Unloaded and(Window.Toggle~=false or PointerState.editing)and Airflow.ScreenGui.Parent~=nil
    if not open then restore();return end
    if not wasOpen then savedIcon=input.MouseIconEnabled;savedBehavior=input.MouseBehavior;wasOpen=true end
    if PointerState.editing and PointerState.camera then
        modal.Modal=false;modal.Visible=false;modal.Active=false
        cursor.Visible=false;input.MouseIconEnabled=false
        return
    end
    modal.Visible=true;modal.Active=true;modal.Modal=true
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=not custom
    local point=input:GetMouseLocation()
    cursor.Position=UDim2.fromOffset(point.X,point.Y)
    cursor.Visible=custom and not input.TouchEnabled
end
local function setOpen(open)
    if not open or Unloaded then restore();return end
    if not wasOpen then savedIcon=input.MouseIconEnabled;savedBehavior=input.MouseBehavior;wasOpen=true end
    gui.Enabled=true;modal.Visible=true;modal.Active=true;modal.Modal=true
    if not bound then RunService:BindToRenderStep(binding,Enum.RenderPriority.Last.Value,draw);bound=true end
    draw()
end
table.insert(lifecycle,Window.VisibilityChanged.Event:Connect(function(open)setOpen(open or PointerState.editing)end))
table.insert(lifecycle,PointerState.changed.Event:Connect(function()setOpen(Window.Toggle~=false or PointerState.editing)end))
setOpen(Window.Toggle~=false or PointerState.editing)
table.insert(FunCleanup,function()
    restore();gui:Destroy()
end)
settings:AddToggle({Name="Custom cursor",Default=true,Callback=function(v)custom=v end})
settings:AddSlider({Name="Cursor size",Min=8,Max=40,Default=11,Round=0,Callback=function(v)
    size=v;cursor.Size=UDim2.fromOffset(size,size)
end})
settings:AddTextbox({Name="Cursor image (optional)",Default="",Placeholder="Asset ID; leave empty for cross",Finished=true,Callback=function(value)
    local id=tostring(value):match("%d+")
    image.Image=id and("rbxassetid://"..id)or""
    image.Visible=id~=nil;cross.Visible=id==nil
end})
end

if FunalityBoot then FunalityBoot:stage("Wings")end
do
local ctx
local featherCount=6
local activeFeatherCount=6
local wingRotation
local wingTurnResponse=14
local _G=SharedState
local leftWing,rightWing,wings_partsTable,wingsDistance,wingsFollowMovement,createWings,flapWings,destroyWings,flapWingsC,flapWingsC2
leftWing = nil
rightWing = nil
wings_partsTable = {}
wingsDistance = 10

local RunService2 = {Heartbeat={Connect=function(_,callback)return ctx:step(RunService.PreSimulation or RunService.Heartbeat,callback)end}}
local n28 = 0.5
local n29 = 0.07
local n30 = 25
local n31 = 25

wingsFollowMovement = false

local t66 = {
	phase = 0,
	freq = 0.5,
	amp = 10,
	center = 15,
	flapping = false,
	cFreq = 1,
	cAmp = 30,
	cCenter = 8,
	showParts = false,
	segSpacing = 8,
	toyRotation = CFrame.identity
}

do
	local function v1698(p458)
		local v1699 = p458 % 1
		local v1700

		if v1699 < n28 then
			v1700 = 0.5 * v1699 / n28
		else
			v1700 = 0.5 + 0.5 * (v1699 - n28) / (1 - n28)
		end

		return math.cos(v1700 * 2 * math.pi), math.sin(v1700 * 2 * math.pi)
	end
	local function v1701(p459, p460)
		local AssemblyLinearVelocity = p459.AssemblyLinearVelocity
		local Magnitude = Vector3.new(AssemblyLinearVelocity.X, 0, AssemblyLinearVelocity.Z).Magnitude
		local n32, n33, n34

		if not t66.flapping then
			n32 = 0.3
			n33 = 0
			n34 = 15
		elseif not wingsFollowMovement then
			n32 = t66.cFreq
			n33 = t66.cAmp
			n34 = t66.cCenter
		elseif AssemblyLinearVelocity.Y < -15 then
			n32 = 0.35
			n33 = 6
			n34 = 3
		elseif AssemblyLinearVelocity.Y > 6 then
			n32 = 2.4
			n33 = 60
			n34 = 8
		elseif Magnitude > 2 then
			local v1707 = math.clamp(Magnitude / 40, 0, 1)

			n32 = 0.9 + 1.2 * v1707
			n33 = 30 + 25 * v1707
			n34 = 10 - 6 * v1707
		else
			n32 = 0.45
			n33 = 8
			n34 = 18
		end

		local v1708 = 1 - math.exp(-3 * p460)

		t66.freq += (n32 - t66.freq) * v1708
		t66.amp += (n33 - t66.amp) * v1708
		t66.center += (n34 - t66.center) * v1708
		t66.phase = (t66.phase + t66.freq * p460) % 1
	end
	local function v1709(p461, p462, p463)
		local cFrame = p461 * CFrame.new(p463 * 2, 1.5, 0.5)

		p462.CFrame = cFrame
		p462.AssemblyLinearVelocity = Vector3.zero

		local t67 = {}

		for _, v in ipairs(wings_partsTable) do
			if v.dir == p463 then
				table.insert(t67, v)
			end
		end

		local v1714 = t66.amp / 60
		local n35 = 0
		local n36 = 0

		for i, v in ipairs(t67) do
			local part = v.part

			if part.Parent then
				local v1720, v1721 = v1698(t66.phase - (i - 1) * n29)
				local v1722 = (i - 1) / math.max(#t67 - 1, 1)
				local v1723 = t66.center + v1720 * t66.amp * (1 + 0.15 * v1722)
				local v1724 = math.max(0, -v1721) * n31 * (0.4 + 0.6 * v1722) * v1714
				local v1725 = -v1721 * n30 * (0.3 + 0.7 * v1722) * v1714
				local offset = v.offset

				if i == 1 then
					offset += wingsDistance - 2
				end

				cFrame = cFrame * CFrame.Angles(0, -p463 * math.rad(v1724 - n36), p463 * math.rad(v1723 - n35)) * CFrame.new(p463 * offset, 0, 0)
				n35 = v1723
				n36 = v1724
				part.CFrame = cFrame * CFrame.Angles(math.rad(v1725), 0, 0) * CFrame.Angles(math.pi, 0, 0)
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end

	createWings = function()
		if leftWing and rightWing then
			return
		end

		local function createPart()
			local Part_ = Instance.new("Part")

			Part_.Size = Vector3.new(1, 1, 1)
			Part_.Anchored = true
			Part_.CanQuery = false
			Part_.CanCollide = false
			Part_.CanTouch = false
			Part_.Massless = true
			Part_.Material = Enum.Material.Neon
			Part_.Color = Color3.fromRGB(0, 170, 255)
			Part_.Transparency = t66.showParts and 0.3 or 1

			local Attachment = Instance.new("Attachment", Part_)

			Attachment.Name = "Attachment"
			Attachment.CFrame = t66.toyRotation
			Part_.Parent = workspace

			return Part_
		end

		leftWing = createPart()
		leftWing.Name="FunalityWingRootLeft"
		rightWing = createPart()
		rightWing.Name="FunalityWingRootRight"

		for _, v in ipairs({
			1,
			-1
		}) do
			for i = 0, activeFeatherCount - 1 do
				table.insert(wings_partsTable, {
					part = createPart(),
					offset = i + t66.segSpacing,
					dir = v
				})
			end
		end

		flapWingsC2 = RunService2.Heartbeat:Connect(function(dt)
			if not leftWing or not rightWing then
				flapWingsC2:Disconnect()
				flapWingsC2 = nil

				return
			end

			if not _G.UniversalPlayerRoot then
				return
			end

			v1701(_G.UniversalPlayerRoot, dt)

			local rootFrame=_G.UniversalPlayerRoot.CFrame
            local desired=rootFrame.Rotation
            wingRotation=wingRotation and wingRotation:Lerp(desired,1-math.exp(-wingTurnResponse*dt))or desired
            local CFrame_=CFrame.new(rootFrame.Position)*wingRotation

			v1709(CFrame_, rightWing, 1)
			v1709(CFrame_, leftWing, -1)
			ctx:followSlots(wings_partsTable,dt)
		end)
	end
end

do
	flapWings = function()
		t66.flapping = t66.debugFlap ~= false
	end
end

do
	destroyWings = function()
		if flapWingsC then
			flapWingsC:Disconnect()
			flapWingsC = nil
		end

		if flapWingsC2 then
			flapWingsC2:Disconnect()
			flapWingsC2 = nil
		end

		t66.flapping = false

		if leftWing then
			leftWing:Destroy()
			leftWing = nil
		end

		if rightWing then
			rightWing:Destroy()
			rightWing = nil
		end

		for _, v in pairs(wings_partsTable) do
			if v.part then
				v.part:Destroy()
			end

			if v.gyro then
				v.gyro:Destroy()
			end
		end

		table.clear(wings_partsTable)
	end
end

local wingTab=Window:DrawTab({Name="Wings",Icon="feather"})
local wingMain=wingTab:AddSection({Name="Wings",Position="left"})
local wingSettings=wingTab:AddSection({Name="Animation",Position="right"})
ctx=Rig.new("Wings",wingMain)
ctx.followOwnedSlots=true
local wingToy="PalletLightBrown"
local function restartWings()
    if ctx.enabled or ctx.working or ctx.queuedBuilder then ctx:stop();ctx:sync(false);notify("Wings","Settings changed. Enable Wings or use Retry Wings to rebuild.")end
end
ctx.onStop=function() destroyWings();wingRotation=nil end
ctx:bindToggle(wingMain,function(gen)
    updateSharedCharacter()
    assert(characterRoot(),"Character is not ready.")
    ctx.needsPlot=false
    ctx.inventoryMode=wingToy=="FireworkSparkler"and"outside"or nil
    if wingToy=="FireworkSparkler"then
        local inPlot=LocalPlayer:FindFirstChild("InPlot")
        if inPlot and inPlot.Value then
        for _,other in ipairs(FunControllers)do
            if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All")then other:stop();other:sync(false)end
        end
        ctx:leavePlot(gen)
        end
    end
    activeFeatherCount=wingToy=="FireworkSparkler"and ctx:fitToyCount(wingToy,featherCount*2,2)/2 or featherCount
    createWings()
    flapWings()
    for i,slot in ipairs(wings_partsTable)do
        ctx:statusText("building "..i.."/"..#wings_partsTable)
        ctx:attach(slot,wingToy,gen)
    end
    ctx:watchSlots(wings_partsTable)
end)
wingMain:AddDropdown({Name="Toy",Values={"PalletLightBrown","FireworkSparkler"},Default="PalletLightBrown",Multi=false,Callback=function(value)
    if value~=wingToy then restartWings();wingToy=value end
end})
sectionSlider(wingMain,"Feathers per wing",1,6,6,function(value)
    value=math.floor(value)
    if value~=featherCount then restartWings();featherCount=value end
end)
local rotations={
    Default=CFrame.identity,Flat=CFrame.Angles(math.pi/2,0,0),Standing=CFrame.Angles(0,0,math.pi/2),
    Sideways=CFrame.Angles(0,math.pi/2,0),["Upside Down"]=CFrame.Angles(math.pi,0,0),
    ["Tilted Forward"]=CFrame.Angles(math.pi/4,0,0),["Tilted Back"]=CFrame.Angles(-math.pi/4,0,0),
    Diagonal=CFrame.Angles(0,0,math.pi/4),
}
wingMain:AddDropdown({Name="Toy rotation",Values={"Default","Flat","Standing","Sideways","Upside Down","Tilted Forward","Tilted Back","Diagonal"},Default="Default",Multi=false,Callback=function(value)
    t66.toyRotation=rotations[value] or CFrame.identity
    for _,slot in ipairs(wings_partsTable)do
        local att=slot.part:FindFirstChild("Attachment")
        if att then att.CFrame=t66.toyRotation end
    end
end})
wingSettings:AddToggle({Name="Flap wings",Default=true,Callback=function(value)t66.debugFlap=value;t66.flapping=value end})
sectionSlider(wingSettings,"Turn smoothing",0,100,60,function(value)wingTurnResponse=6+(100-value)*.2 end)
wingSettings:AddToggle({Name="React to movement",Default=false,Callback=function(value)wingsFollowMovement=value end})
sectionSlider(wingSettings,"Flap speed",.1,4,1,function(v)t66.cFreq=v end,1)
sectionSlider(wingSettings,"Flap height",0,90,30,function(v)t66.cAmp=v end)
sectionSlider(wingSettings,"Wing angle",-45,60,8,function(v)t66.cCenter=v end)
sectionSlider(wingSettings,"Flap snap",0,100,0,function(v)n28=.5-v/100*.2 end)
sectionSlider(wingSettings,"Flexibility",0,100,28,function(v)n29=v/100*.25 end)
sectionSlider(wingSettings,"Feather twist",0,60,25,function(v)n30=v end)
sectionSlider(wingSettings,"Wing fold",0,60,25,function(v)n31=v end)
sectionSlider(wingSettings,"Wing size",1,20,8,function(v)
    t66.segSpacing=v
    local counts={}
    for _,slot in ipairs(wings_partsTable)do
        counts[slot.dir]=(counts[slot.dir]or 0)+1
        slot.offset=v+counts[slot.dir]-1
    end
end)
sectionSlider(wingSettings,"Distance from body",0,30,10,function(v)wingsDistance=v end)
local capacityLabel=wingMain:AddLabel("Firework inventory: reading capacity")
local function showCapacity()
    local free=inventoryCapacity()
    capacityLabel:Edit(free and string.format("Free: %d points | Firework: 20 each | fits %d",free,math.floor(free/20))or"Inventory capacity is unavailable")
end
showCapacity()
for _,name in ipairs({"UsedToyPoints","ToysLimitCap"})do
    local value=LocalPlayer:FindFirstChild(name)
    if value then table.insert(lifecycle,value:GetPropertyChangedSignal("Value"):Connect(showCapacity))end
end
wingMain:AddParagraph({Name="Toys",Content="Grabbed parts are recovered and removed parts are rebuilt. FireworkSparkler is built outside houses and uses 20 inventory points per piece. The wing count is reduced to an equal number on each side when space is limited."})

end

if FunalityBoot then FunalityBoot:stage("Spider Legs")end
do
local ctx
local _G=SharedState
local W=Workspace
local R=RunService
local function spiderConnect(signal,callback)
 if signal==RunService.Heartbeat then return ctx:connect(callback)end
 return ctx:listen(signal,callback)
end
local SpiderLegs,SpiderLegsSolve,SpiderLegsFoothold,SpiderLegsMoveInput,SpiderLegsWallAbove,SpiderLegsFindWallTop,SpiderLegsJumpHeld,SpiderLegsJumpAim,SpiderLegsCreateJumpButton,SpiderLegsCreate,SpiderLegsAlignToy,SpiderLegsDestroy
SpiderLegs = {
	session = 0,
	parts = {},
	legs = {},
	folder = nil,
	conn = nil,
	lift = nil,
	toyType = "LadderLightBrown",
	rotation = CFrame.identity,
	autoFit = true,
	toyLength = 22,
	height = 18,
	segLength = 20.240000000000002,
	spread = 5,
	frontSpread = 6,
	legCount = 4,
	segCount = 3,
	activeSegCount = nil,
	stepDistance = 7,
	stepTime = 0.3,
	stepHeight = 4,
	climbEnabled = true,
	climbDistance = 0.5,
	climbSpeed = 20,
	uprightTime = 0,
	exitForward = nil,
	climbState = nil,
	ceilNormal = nil,
	ceilPoint = nil,
	ceilReflect = false,
	ceilAxis = nil,
	wallFlip = false,
	holdUntilRelease = false,
	arc = nil,
	climbTarget = nil,
	climbUp = nil,
	climbForward = nil,
	climbNormal = nil,
	climbWallPoint = nil,
	surfaceUp = nil,
	orient = nil,
	platformStandSet = false,
	jumpEnabled = true,
	jumpHeight = 60,
	jumpChargeTime = 1,
	jumpState = nil,
	jumpCharge = 0,
	jumpArmed = false,
	jump = nil,
	groundY = nil,
	landTime = 0,
	jumpGui = nil,
	jumpFill = nil,
	jumpTouch = false,
	jumpTouchInput = nil
}

do
	SpiderLegsSolve = function(p544, p545, p546, p547, p548)
		local v1994 = p547 * p548
		local v1995 = p545 - p544
		local Magnitude = v1995.Magnitude

		if Magnitude < 0.01 then
			p545 = p544 - Vector3.new(0, 0.01, 0)
			v1995 = p545 - p544
			Magnitude = 0.01
		end

		if v1994 * 0.999 < Magnitude then
			p545 = p544 + v1995.Unit * v1994 * 0.999
		end

		local t79 = {}

		for i = 1, p548 + 1 do
			local v1999 = (i - 1) / p548

			t79[i] = p544:Lerp(p545, v1999) + p546 * p547 * math.sin(math.pi * v1999) * (1.2 - 0.6 * v1999)
		end

		for i = 1, 10 do
			t79[p548 + 1] = p545

			for i2 = p548, 1, -1 do
				t79[i2] = t79[i2 + 1] + (t79[i2] - t79[i2 + 1]).Unit * p547
			end

			t79[1] = p544

			for i2 = 2, p548 + 1 do
				t79[i2] = t79[i2 - 1] + (t79[i2] - t79[i2 - 1]).Unit * p547
			end
		end

		return t79
	end
end

SpiderLegsFoothold = function(p549, p550, p551, p552, p553, p554, p555)
	local v2003 = p549 + p550
	local Magnitude = p550.Magnitude

	if p555 and Magnitude > 0.1 then
		local hit_ = W:Raycast(p549, p550.Unit * (Magnitude + 2), p554)

		if hit_ then
			return hit_.Position, hit_.Normal
		end
	end

	local hit_ = W:Raycast(v2003 + p551 * 5, -p551 * (5 + p552 + p553), p554)

	if hit_ then
		return hit_.Position, hit_.Normal
	end

	if p555 and Magnitude > 0.1 then
		for _, v in ipairs({
			0.5,
			2.5
		}) do
			local hit_2 = W:Raycast(v2003 - p551 * (p552 + v), -p550.Unit * (Magnitude + 2), p554)

			if hit_2 then
				return hit_2.Position, hit_2.Normal
			end
		end
	end

	return nil
end

do
	local u2010

	SpiderLegsMoveInput = function(p556)
		if u2010 == nil then
			local PlayerModule = LocalPlayer:FindFirstChild("PlayerScripts") and LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")

			if PlayerModule then
				local ok, result2 = pcall(function()
					return require(PlayerModule):GetControls()
				end)

				u2010 = ok and result2 or false
			end
		end

		if u2010 and W.CurrentCamera then
			local ok, result2 = pcall(u2010.GetMoveVector, u2010)

			if ok and typeof(result2) == "Vector3" then
				if result2.Magnitude < 0.01 then
					local MoveDirection = p556 and p556.MoveDirection or Vector3.zero

					return MoveDirection
				end

				local _, v2018 = W.CurrentCamera.CFrame:ToEulerAnglesYXZ()
				local v2019 = CFrame.Angles(0, v2018, 0):VectorToWorldSpace(Vector3.new(result2.X, 0, result2.Z))
				local Unit = v2019.Magnitude > 1 and v2019.Unit or v2019

				return Unit
			end
		end

		local MoveDirection = p556 and p556.MoveDirection or Vector3.zero

		return MoveDirection
	end
end

SpiderLegsWallAbove = function(p557, p558, p559, p560, p561)
	local v2022 = Vector3.yAxis - p558 * p558.Y
	local v2023 = (v2022.Magnitude > 0.01 and v2022.Unit or Vector3.yAxis) * (p561 or 1)

	for i = 2, 12, 2 do
		local hit_ = W:Raycast(p557 + v2023 * i, -p558 * p559, p560)

		if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
			return true
		end
	end

	return false
end
SpiderLegsFindWallTop = function(p562, p563, p564, p565)
	local Position

	for _, v in ipairs({
		0.25,
		0.75,
		1.5,
		3
	}) do
		local hit_ = W:Raycast(p562 - p563 * v + Vector3.yAxis * 4, Vector3.new(0, -8, 0), p565)

		if hit_ and hit_.Normal.Y > 0.6 then
			Position = hit_.Position

			break
		end
	end

	if not Position then
		return nil
	end

	local vector3 = Vector3.new(p562.X, Position.Y, p562.Z)
	local hit_ = W:Raycast(vector3 - p563 * p564 + Vector3.yAxis * 4, Vector3.new(0, -8, 0), p565)

	return vector3, hit_ and hit_.Normal.Y > 0.6 and hit_.Position.Y or nil
end

do
	SpiderLegsJumpHeld = function()
		local UserInputService2 = game:GetService("UserInputService")

		if UserInputService2:GetFocusedTextBox() then
			return false
		end

		if SpiderLegs.jumpTouchInput and (SpiderLegs.jumpTouchInput.UserInputState == Enum.UserInputState.End or SpiderLegs.jumpTouchInput.UserInputState == Enum.UserInputState.Cancel) then
			SpiderLegs.jumpTouch = false
			SpiderLegs.jumpTouchInput = nil
		end

		return SpiderLegs.jumpTouch or UserInputService2:IsKeyDown(Enum.KeyCode.Space) or UserInputService2:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
	end
end

SpiderLegsJumpAim = function(p566, p567, p568, p569, p570, p571)
	local vector3 = Vector3.new(p567.Normal.X, 0, p567.Normal.Z)

	if vector3.Magnitude < 0.01 then
		return nil
	end

	local Unit = vector3.Unit
	local Position = p567.Position
	local v2036 = p566.Y + p568 + 2

	if v2036 <= Position.Y then
		return nil
	end

	local Y
	local v2038, v2039, v2040 = ipairs({
		1,
		2.5
	})
	local v2041 = geniter(v2038, v2039, v2040)

	while true do
		local v2042 = table.pack(v2041())

		if not v2042[1] then
			break
		end

		local v2043 = Position - Unit * v2042[3]
		local hit_ = W:Raycast(Vector3.new(v2043.X, v2036, v2043.Z), Vector3.new(0, Position.Y - v2036, 0), p571)

		if hit_ and hit_.Normal.Y > 0.6 and Position.Y < hit_.Position.Y then
			Y = hit_.Position.Y

			break
		end
	end

	if not Y or p568 < Y + p569 + 2 - p566.Y then
		return nil
	end

	local vector32 = Vector3.new(Position.X - p566.X, 0, Position.Z - p566.Z)

	if vector32.Magnitude > 0.01 then
		if W:Raycast(Vector3.new(p566.X, Y + 1.5, p566.Z), vector32.Unit * (vector32.Magnitude + 3), p571) then
			return nil
		end
	end

	local v2046, v2047, v2048 = ipairs({
		p570,
		4,
		2
	})

	for _, v in v2046, v2047, v2048 do
		local v2051 = Position - Unit * v
		local hit_ = W:Raycast(Vector3.new(v2051.X, Y + 3, v2051.Z), Vector3.new(0, -6, 0), p571)

		if hit_ and hit_.Normal.Y > 0.6 and math.abs(hit_.Position.Y - Y) < 2 then
			return {
				face = Position,
				n = Unit,
				edgeY = Y + 4,
				landY = hit_.Position.Y + p569,
				land = hit_.Position
			}
		end
	end

	return nil
end
SpiderLegsCreateJumpButton = function()
	if not game:GetService("UserInputService").TouchEnabled or SpiderLegs.jumpGui and SpiderLegs.jumpGui.Parent then
		return
	end

	local ScreenGui = Instance.new("ScreenGui")

	ScreenGui.Name = "SpiderLegsJump"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 10

	local ViewportSize = W.CurrentCamera and W.CurrentCamera.ViewportSize or Vector2.new(1000, 1000)
	local v2055 = math.min(ViewportSize.X, ViewportSize.Y) <= 500
	local v2056 = v2055 and 70 or 120
	local TextButton = Instance.new("TextButton")

	TextButton.Name = "JumpButton"
	TextButton.Size = UDim2.fromOffset(v2056, v2056)
	TextButton.Position = v2055 and UDim2.new(1, -(v2056 * 1.5 - 10), 1, -v2056 - 20) or UDim2.new(1, -(v2056 * 1.5 - 10), 1, -v2056 * 1.75)
	TextButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	TextButton.BackgroundTransparency = 0.45
	TextButton.AutoButtonColor = false
	TextButton.Text = ""
	TextButton.Parent = ScreenGui
	Instance.new("UICorner", TextButton).CornerRadius = UDim.new(1, 0)

	local UIStroke = Instance.new("UIStroke")

	UIStroke.Color = Color3.fromRGB(255, 255, 255)
	UIStroke.Transparency = 0.3
	UIStroke.Thickness = 2
	UIStroke.Parent = TextButton

	local Frame = Instance.new("Frame")

	Frame.AnchorPoint = Vector2.new(0.5, 0.5)
	Frame.Position = UDim2.fromScale(0.5, 0.5)
	Frame.Size = UDim2.fromScale(0, 0)
	Frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Frame.BackgroundTransparency = 0.55
	Frame.BorderSizePixel = 0
	Frame.Parent = TextButton
	Instance.new("UICorner", Frame).CornerRadius = UDim.new(1, 0)

	local TextLabel = Instance.new("TextLabel")

	TextLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	TextLabel.Position = UDim2.fromScale(0.5, 0.5)
	TextLabel.Size = UDim2.fromScale(0.7, 0.35)
	TextLabel.BackgroundTransparency = 1
	TextLabel.Font = Enum.Font.GothamBold
	TextLabel.Text = "JUMP"
	TextLabel.TextScaled = true
	TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	TextLabel.Parent = TextButton
	spiderConnect(TextButton.InputBegan,function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end

		SpiderLegs.jumpTouch = true
		SpiderLegs.jumpTouchInput = input

		local connection

		connection = spiderConnect(input:GetPropertyChangedSignal("UserInputState"),function()
			local UserInputState = input.UserInputState

			if UserInputState == Enum.UserInputState.End or UserInputState == Enum.UserInputState.Cancel then
				connection:Disconnect()

				if SpiderLegs.jumpTouchInput == input then
					SpiderLegs.jumpTouch = false
					SpiderLegs.jumpTouchInput = nil
				end
			end
		end)
	end)
	ScreenGui.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	SpiderLegs.jumpGui = ScreenGui
	SpiderLegs.jumpFill = Frame
end
SpiderLegsCreate = function()
	if SpiderLegs.folder and SpiderLegs.folder.Parent then
		return
	end

	local Folder = Instance.new("Folder")

	Folder.Name = "SpiderLegsRig"
	Folder.Parent = W
	SpiderLegs.folder = Folder
	table.clear(SpiderLegs.parts)
	table.clear(SpiderLegs.legs)
	SpiderLegs.activeSegCount = SpiderLegs.segCount
	SpiderLegsCreateJumpButton()

	local v2064 = SpiderLegs.legCount == 4 and {
		{
			side = 1,
			front = 1,
			group = 1
		},
		{
			side = -1,
			front = 1,
			group = 2
		},
		{
			side = 1,
			front = -1,
			group = 2
		},
		{
			side = -1,
			front = -1,
			group = 1
		}
	} or {
		{
			side = 1,
			front = 0,
			group = 1
		},
		{
			side = -1,
			front = 0,
			group = 2
		}
	}

	for i, v in ipairs(v2064) do
		SpiderLegs.legs[i] = {
			side = v.side,
			front = v.front,
			group = v.group,
			planted = nil,
			foot = nil,
			stepping = false
		}

		for i2 = 1, SpiderLegs.segCount do
			local Part_ = Instance.new("Part")

			Part_.Size = Vector3.new(1, 1, 1)
			Part_.Anchored = false
			Part_.CanCollide = false
			Part_.CanQuery = false
			Part_.CanTouch = false
			Part_.Massless = true
			Part_.Transparency = 1

			local Attachment = Instance.new("Attachment", Part_)

			Attachment.Name = "Attachment"
			Attachment.CFrame = SpiderLegs.rotation

			local BodyVelocity = Instance.new("BodyVelocity", Part_)

			BodyVelocity.Velocity = Vector3.zero
			BodyVelocity.MaxForce = Vector3.new(100000, 100000, 100000)
			BodyVelocity.P = 1250
			Part_.Parent = Folder
			table.insert(SpiderLegs.parts, {
				part = Part_,
				leg = i,
				seg = i2
			})
		end
	end

	local raycastParams = RaycastParams.new()

	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.IgnoreWater = false
	SpiderLegs.conn = spiderConnect(R.Heartbeat,function(dt)
		if not _G.UniversalPlayerRoot or not _G.UniversalPlayerRoot.Parent then
			return
		end

		local CFrame_ = _G.UniversalPlayerRoot.CFrame
		local Humanoid = _G.UniversalPlayerRoot.Parent:FindFirstChildOfClass("Humanoid")
		local v2074 = SpiderLegsMoveInput(Humanoid)
		local filterDescendantsInstances = {
			Folder,
			_G.UniversalPlayerRoot.Parent
		}
		local v2076 = W:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")

		if v2076 then
			table.insert(filterDescendantsInstances, v2076)
		end

		local PlotPlayerIsOwner = _G.PlotPlayerIsOwner and W.PlotItems:FindFirstChild(tostring(_G.PlotPlayerIsOwner))

		if PlotPlayerIsOwner then
			table.insert(filterDescendantsInstances, PlotPlayerIsOwner)
		end

		raycastParams.FilterDescendantsInstances = filterDescendantsInstances

		local activeSegCount = SpiderLegs.activeSegCount or SpiderLegs.segCount
		local v2079 = SpiderLegs.segLength * activeSegCount
		local v2080 = math.min(SpiderLegs.height, v2079 * 0.85)
		local v2081 = v2080 * SpiderLegs.climbDistance
		local v2082 = #SpiderLegs.parts > 0
		local v2083, v2084, v2085 = ipairs(SpiderLegs.parts)
		local v2086 = geniter(v2083, v2084, v2085)

		while true do
			local v2087 = table.pack(v2086())

			if not v2087[1] then
				break
			end

			local v2088 = v2087[3]

			if not v2088.toy or not v2088.toy.Parent then
				v2082 = false

				break
			end
		end

		local v2089 = math.max(4, v2080 - v2081)
		local Unit = v2074.Magnitude > 0.1 and v2074.Unit or Vector3.zero

		local function v2091(p572, p573, p574)
			local hit_ = W:Raycast(p572, -p573 * p574, raycastParams)

			return hit_ and math.abs(hit_.Normal.Y) < 0.7 and hit_ or nil
		end
		local function v2093(p575)
			local n39 = 0

			for _, leg in ipairs(SpiderLegs.legs) do
				if leg.planted and not (leg.stepping or leg.noTarget) then
					local v2097 = leg.planted - _G.UniversalPlayerRoot.Position

					if v2097:Dot(p575) < 0 then
						n39 = math.max(n39, v2097.Magnitude / v2079)
					end
				end
			end

			local v2098 = math.clamp((0.8 - n39) / 0.2, 0.3, 1)

			if SpiderLegs.climbTarget and (_G.UniversalPlayerRoot.Position - SpiderLegs.climbTarget).Magnitude > 6 then
				v2098 = math.min(v2098, 0.3)
			end

			return SpiderLegs.climbSpeed * v2098 * dt
		end
		local function v2099()
			local v2100 = -(SpiderLegs.climbNormal or CFrame_.LookVector)
			local vector3 = Vector3.new(v2100.X, 0, v2100.Z)

			SpiderLegs.exitForward = vector3.Magnitude > 0.01 and vector3.Unit or Vector3.new(0, 0, -1)
			SpiderLegs.uprightTime = 0.6
			SpiderLegs.climbState = nil
			SpiderLegs.arc = nil
		end
		local function v2102(p576)
			SpiderLegs.exitForward = p576
			SpiderLegs.uprightTime = 0.1
			SpiderLegs.climbState = nil
			SpiderLegs.arc = nil
		end
		local function v2103(p577, p578, p579, p580)
			local Unit2 = Vector3.new(p579.X, 0, p579.Z).Unit
			local v2105 = Vector3.yAxis:Cross(Unit2)
			local climbTarget = SpiderLegs.climbTarget
			local v2107 = p577 + v2105 * (climbTarget - p577):Dot(v2105)
			local v2108 = climbTarget - v2107
			local v2109 = math.atan2(p580:Dot(Vector3.yAxis), p580:Dot(Unit2))
			local Magnitude = v2108.Magnitude
			local vector3 = Vector3.yAxis
			local v2112 = v2108 - (Unit2 * math.cos(v2109) + vector3 * math.sin(v2109)) * Magnitude

			SpiderLegs.climbState = "over"
			SpiderLegs.arc = {
				edge = v2107,
				nh = Unit2,
				right = v2105,
				a0 = v2109,
				rho0 = Magnitude,
				corr = v2112,
				len = math.max(1, (1.5707963267948966 - v2109) * (Magnitude + v2080) / 2 + v2112.Magnitude),
				q = 0,
				uEnd = p578 and SpiderLegs.frontSpread + 4 or 0,
				roofY = p578 or v2107.Y
			}
			SpiderLegs.climbUp = p580
			SpiderLegs.climbForward = Vector3.yAxis * math.cos(v2109) - Unit2 * math.sin(v2109)
		end

		local v2113 = math.max(2, v2081 * 0.4)

		if v2074.Magnitude < 0.1 then
			SpiderLegs.idleTime = (SpiderLegs.idleTime or 0) + dt

			if SpiderLegs.idleTime > 0.15 then
				SpiderLegs.wallFlip = false
				SpiderLegs.ceilReflect = false
			end
		else
			SpiderLegs.idleTime = 0
		end

		local function v2114(p581)
			local vector3 = Vector3.new(p581.X, 0, p581.Z)

			return vector3.Magnitude > 0.01 and vector3.Unit or nil
		end
		local function v2116(p582, p583, p584)
			local hit_ = W:Raycast(p582, -p583 * p584, raycastParams)

			return hit_ and hit_.Normal.Y < -0.7 and hit_ or nil
		end
		local function v2118(p585, p586, p587, p588, p589)
			if p585 ~= "wall" then
				local v2119 = v2074

				if p588 and p589 then
					v2119 -= p589 * (2 * v2119:Dot(p589))
				end

				return v2119 - p586 * v2119:Dot(p586)
			end

			local v2120 = Vector3.yAxis - p586 * Vector3.yAxis:Dot(p586)
			local Unit2 = v2120.Magnitude > 0.01 and v2120.Unit or Vector3.yAxis
			local v2122 = Unit2:Cross(p586)

			return Unit2 * (v2074:Dot(-p586) * (p587 and -1 or 1)) + v2122 * v2074:Dot(v2122)
		end
		local function v2123(p590, p591, p592)
			local v2124 = p592

			if p590 and p591 then
				v2124 = p592 - p591 * (2 * p592:Dot(p591))
			end

			return v2124:Dot(p592) > 0
		end
		local function v2125(p593, p594, p595, p596, p597)
			local v2126 = p596.Normal - p595 * p596.Normal:Dot(p595)

			if v2126.Magnitude < 0.3 then
				return false
			end

			local Unit2 = v2126.Unit
			local v2128 = p597 - p595 * (p597 - p594):Dot(p595)
			local v2129 = v2128 - Unit2 * (v2128 - p596.Position):Dot(Unit2)
			local v2130 = (p597 - v2129):Dot(Unit2)
			local v2131 = (p597 - v2128):Dot(p595)

			for _, v in ipairs({
				v2113,
				v2113 * 0.5,
				1
			}) do
				local v2134 = math.min(v, v2130 - v2081)

				if v2134 >= 0.99 then
					local v2135 = v2129 + Unit2 * v2081 + p595 * (v2131 + v2134)
					local v2136

					if p593 == "wall" then
						v2136 = v2116(v2135, Unit2, v2081 + 4)
					else
						v2136 = v2091(v2135, Unit2, v2081 + 4)
					end

					if not v2136 then
						continue
					end

					SpiderLegs.climbState = "corner"
					SpiderLegs.arc = {
						aKind = p593,
						base = v2129,
						nA = p595,
						nB = Unit2,
						right = p595:Cross(Unit2),
						h = v2131,
						r = v2134,
						s = -(v2130 - v2081 - v2134),
						lat = 0,
						flip = SpiderLegs.wallFlip,
						reflect = SpiderLegs.ceilReflect,
						axis = SpiderLegs.ceilAxis
					}
					SpiderLegs.climbTarget = p597
					SpiderLegs.climbUp = p595
					SpiderLegs.climbForward = -Unit2

					return true
				end
			end

			return false
		end
		local function v2137(p598, p599, p600, p601, p602, p603, p604)
			local v2138 = p600:Cross(p601)

			if v2138.Magnitude < 0.3 then
				return false
			end

			local Unit2 = v2138.Unit
			local v2140 = p599 + Unit2 * (p604 - p599):Dot(Unit2)
			local v2141 = p604 - v2140
			local v2142 = v2141 - Unit2 * v2141:Dot(Unit2)
			local Magnitude = v2142.Magnitude
			local v2144 = math.acos(math.clamp(p600:Dot(p601), -1, 1))
			local v2145 = v2142 - p600 * Magnitude

			SpiderLegs.climbState = "lip"
			SpiderLegs.arc = {
				aKind = p598,
				edge = v2140,
				u0 = p600,
				u1 = p601,
				phi = v2144,
				right = Unit2,
				pathA = p602,
				bNormal = p603,
				rho0 = Magnitude,
				corr = v2145,
				q = 0,
				len = math.max(1, v2144 * (Magnitude + v2081) / 2 + v2145.Magnitude),
				flip = SpiderLegs.wallFlip,
				reflect = SpiderLegs.ceilReflect,
				axis = SpiderLegs.ceilAxis
			}
			SpiderLegs.climbTarget = p604
			SpiderLegs.climbUp = p600
			SpiderLegs.climbForward = p602

			return true
		end
		local function v2146(p605, p606, p607, p608, p609)
			local hit_ = W:Raycast(p605.Position + p607 * (p609 + 2) - p606 * 0.5, -p607 * (p609 + 3), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
				if hit_.Normal:Dot(p607) > 0.7 then
					local v2148 = hit_.Normal - p606 * hit_.Normal:Dot(p606)

					if v2148.Magnitude < 0.3 then
						return false
					end

					local Unit2 = v2148.Unit

					return v2137("ceil", hit_.Position + p606 * (p605.Position - hit_.Position):Dot(p606), p606, Unit2, Unit2, hit_.Normal, p608)
				end
			end

			return false
		end
		local function v2150(p610, p611, p612, p613, p614)
			local hit_ = W:Raycast(p610 - p612 * (p614 + 2) - p611 * 0.5, p612 * (p614 + 2.5), raycastParams)

			if not hit_ or not (hit_.Normal.Y < -0.7) then
				return false
			end

			local v2152 = hit_.Normal - p611 * hit_.Normal:Dot(p611)
			local v2153 = p612:Dot(hit_.Normal)

			if v2152.Magnitude < 0.3 or math.abs(v2153) < 0.3 then
				return false
			end

			local Unit2 = v2152.Unit

			return v2137("wall", p610 + p612 * ((hit_.Position - p610):Dot(hit_.Normal) / v2153), p611, Unit2, -p612, hit_.Normal, p613)
		end

		local v2155 = SpiderLegsJumpHeld()
		local v2156 = not SpiderLegs.climbState and SpiderLegs.uprightTime <= 0 and v2082 and SpiderLegs.jumpState ~= "air" and SpiderLegs.groundY ~= nil and _G.UniversalPlayerRoot.Position.Y < SpiderLegs.groundY + v2080 + 3

		local function v2157()
			local v2158 = math.max(SpiderLegs.jumpCharge, 0.25)
			local Position = _G.UniversalPlayerRoot.Position
			local v2160 = SpiderLegs.jumpHeight * v2158
			local vector3 = Unit.Magnitude > 0 and Unit or v2114(CFrame_.LookVector) or Vector3.new(0, 0, -1)
			local WalkSpeed = Humanoid and Humanoid.WalkSpeed or 16
			local vector32 = Vector3.yAxis
			local assemblyLinearVelocity = Unit * math.max(WalkSpeed, 16) * (1 + v2158) + vector32 * math.sqrt(2 * W.Gravity * v2160)
			local v2165
			local hit_ = W:Raycast(Position, vector3 * (Unit.Magnitude > 0 and math.max(20, v2160 * 0.6) or 15), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.5 and vector3:Dot(-hit_.Normal) > 0.5 then
				v2165 = SpiderLegsJumpAim(Position, hit_, v2160, v2080, SpiderLegs.frontSpread + 4, raycastParams)
			end

			if v2165 then
				local v2167 = v2165.landY - Position.Y
				local v2168 = math.max(v2160, v2167 + 3, v2165.edgeY - Position.Y + 2)
				local v2169 = math.sqrt(2 * W.Gravity * v2168)
				local v2170 = v2169 / W.Gravity + math.sqrt(2 * (v2168 - v2167) / W.Gravity)
				local v2171 = Vector3.yAxis * v2169

				assemblyLinearVelocity = Vector3.new(v2165.land.X - Position.X, 0, v2165.land.Z - Position.Z) / v2170 + v2171
			end

			_G.UniversalPlayerRoot.AssemblyLinearVelocity = assemblyLinearVelocity
			_G.UniversalPlayerRoot.AssemblyAngularVelocity = Vector3.zero
			SpiderLegs.jumpState = "air"
			SpiderLegs.jumpCharge = 0
			SpiderLegs.jump = {
				time = 0,
				aim = v2165,
				forward = vector3
			}
		end

		if SpiderLegs.jumpState == "charge" then
			if SpiderLegs.jumpEnabled and v2156 then
				if v2155 then
					SpiderLegs.jumpCharge = math.min(1, SpiderLegs.jumpCharge + dt / SpiderLegs.jumpChargeTime)
				else
					v2157()
				end
			else
				SpiderLegs.jumpState = nil
				SpiderLegs.jumpCharge = 0
			end
		elseif SpiderLegs.jumpEnabled and v2156 and v2155 and SpiderLegs.jumpArmed then
			SpiderLegs.jumpState = "charge"
			SpiderLegs.jumpCharge = 0
		end

		SpiderLegs.jumpArmed = not v2155

		if not SpiderLegs.climbState and not SpiderLegs.jumpState and SpiderLegs.climbEnabled and v2082 and SpiderLegs.uprightTime <= 0 and v2074.Magnitude > 0.1 then
			local hit_ = W:Raycast(_G.UniversalPlayerRoot.Position, Unit * (v2081 + v2089 + 2), raycastParams)

			if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit:Dot(-hit_.Normal) > 0.5 then
				local Unit2 = Vector3.new(hit_.Normal.X, 0, hit_.Normal.Z).Unit
				local v2174 = v2091(_G.UniversalPlayerRoot.Position, Unit2, v2081 + v2089 + 6)
				local hit_2 = W:Raycast(_G.UniversalPlayerRoot.Position, -Vector3.yAxis * (v2080 + 10), raycastParams)
				local v2176 = v2174 and (_G.UniversalPlayerRoot.Position - v2174.Position):Dot(Unit2)
				local v2177 = v2176 and math.clamp(v2176 - v2081, 3, v2089)

				if v2174 then
					local hit_3 = W:Raycast(v2174.Position + Unit2 * v2081, Vector3.yAxis * (v2177 + v2081 + 1), raycastParams)

					if hit_3 then
						v2177 = math.min(v2177, hit_3.Position.Y - v2174.Position.Y - v2081 - 1.5)
					end
				end

				if v2174 and hit_2 and hit_2.Normal.Y > 0.6 and v2177 >= 3 then
					local v2179

					if v2081 + v2177 <= v2176 then
						v2179 = -(v2176 - v2081 - v2177)
					else
						v2179 = math.asin(math.clamp((v2081 + v2177 - v2176) / v2177, 0, 1)) * v2177
					end

					SpiderLegs.climbState = "enter"
					SpiderLegs.climbNormal = v2174.Normal
					SpiderLegs.climbWallPoint = v2174.Position
					SpiderLegs.climbTarget = _G.UniversalPlayerRoot.Position
					SpiderLegs.wallFlip = false
					SpiderLegs.ceilReflect = false
					SpiderLegs.arc = {
						base = Vector3.new(v2174.Position.X, hit_2.Position.Y, v2174.Position.Z),
						nh = Unit2,
						right = Vector3.yAxis:Cross(Unit2),
						h = _G.UniversalPlayerRoot.Position.Y - hit_2.Position.Y,
						r = v2177,
						s = v2179,
						lat = 0
					}
				end
			end
		end

		if SpiderLegs.climbState == "enter" then
			local arc = SpiderLegs.arc
			local nh = arc.nh
			local right = arc.right
			local v2183 = 1.5707963267948966 * arc.r

			local function v2184(p615, p616)
				local h, n40, v2187

				if p615 <= 0 then
					v2187 = v2081 + arc.r - p615
					h = arc.h
					n40 = 0
				elseif p615 < v2183 then
					n40 = p615 / arc.r
					v2187 = v2081 + arc.r - arc.r * math.sin(n40)
					h = arc.h + arc.r - arc.r * math.cos(n40)
				else
					h = arc.h + arc.r + (p615 - v2183)
					n40 = 1.5707963267948966
					v2187 = v2081
				end

				return arc.base + nh * v2187 + Vector3.yAxis * h + right * p616, n40, v2187
			end

			local _, v2189 = v2184(arc.s, arc.lat)
			local v2190 = Vector3.yAxis * math.cos(v2189) + nh * math.sin(v2189)
			local v2191 = Vector3.yAxis * math.sin(v2189) - nh * math.cos(v2189)
			local v2192 = SpiderLegs.wallFlip and -1 or 1
			local v2193 = v2074:Dot(-nh) * v2192
			local v2194 = v2074:Dot(right)
			local v2195 = v2093(v2191 * v2193 + right * v2194)
			local v2196 = v2193 * v2195

			if v2196 > 0 and arc.s + v2196 > 0 and arc.s < arc.r * 0.1 then
				local v2197 = true

				for i = 1, math.min(2, #SpiderLegs.legs) do
					local v2199 = SpiderLegs.legs[i]

					if not v2199.onWall or v2199.stepping then
						v2197 = false
					end
				end

				arc.wait = (arc.wait or 0) + dt

				if not v2197 and arc.wait < 1.2 then
					v2196 = math.max(0, -arc.s)
				end
			end

			local s = arc.s + v2196
			local lat = arc.lat + v2194 * v2195
			local v2202, v2203, v2204 = v2184(s, lat)
			local v2205 = v2091(v2202, nh, v2204 + 4)

			if not (v2205 or lat == arc.lat) then
				lat = arc.lat

				local v2206

				v2202, v2203, v2206 = v2184(s, lat)
				v2205 = v2091(v2202, nh, v2206 + 4)
			end

			if s <= 0 and v2074.Magnitude > 0.1 and Unit:Dot(-nh) * v2192 < 0.3 then
				v2102(nil)

				if v2192 < 0 then
					SpiderLegs.holdUntilRelease = true
					SpiderLegs.holdTime = 0
				end
			elseif v2205 then
				arc.s = s
				arc.lat = lat
				SpiderLegs.climbNormal = v2205.Normal
				SpiderLegs.climbWallPoint = v2205.Position
				SpiderLegs.climbTarget = v2202
				SpiderLegs.climbUp = Vector3.yAxis * math.cos(v2203) + nh * math.sin(v2203)
				SpiderLegs.climbForward = (Vector3.yAxis * math.sin(v2203) - nh * math.cos(v2203)) * (arc.flip and -1 or 1)

				if v2183 <= s then
					SpiderLegs.climbState = "wall"
					SpiderLegs.wallHeading = SpiderLegs.climbForward
					SpiderLegs.arc = nil
				end
			else
				local v2207, v2208 = SpiderLegsFindWallTop(SpiderLegs.climbWallPoint, nh, SpiderLegs.frontSpread + 4, raycastParams)

				if v2207 then
					v2103(v2207, v2208, SpiderLegs.climbNormal, v2190)
				elseif v2189 < math.rad(30) then
					v2102(nil)
				else
					v2099()
				end
			end
		elseif SpiderLegs.climbState == "wall" then
			local climbNormal = SpiderLegs.climbNormal
			local Position
			local v2211 = v2081 + math.max(4, v2081 * 0.5)
			local v2212 = v2091(SpiderLegs.climbTarget, climbNormal, v2211)

			if v2212 then
				climbNormal = v2212.Normal
				Position = v2212.Position
			elseif SpiderLegsWallAbove(SpiderLegs.climbTarget, climbNormal, v2211, raycastParams) then
				Position = SpiderLegs.climbTarget - climbNormal * (SpiderLegs.climbTarget - SpiderLegs.climbWallPoint):Dot(climbNormal)
			end

			if Position then
				SpiderLegs.climbNormal = climbNormal
				SpiderLegs.climbWallPoint = Position

				local v2213 = Vector3.yAxis - climbNormal * Vector3.yAxis:Dot(climbNormal)
				local Unit2 = v2213.Magnitude > 0.01 and v2213.Unit or Vector3.yAxis
				local v2215 = Unit2:Cross(climbNormal)
				local v2216 = v2074:Dot(-climbNormal) * (SpiderLegs.wallFlip and -1 or 1)
				local v2217 = v2074:Dot(v2215)
				local v2218 = Unit2 * v2216 + v2215 * v2217
				local v2219 = v2093(v2218)
				local v2220 = Position + climbNormal * v2081
				local climbTarget = v2220 + v2218 * v2219
				local v2222 = false

				if math.abs(v2217) > 0.01 and not (v2091(climbTarget, climbNormal, v2211) or SpiderLegsWallAbove(climbTarget, climbNormal, v2211, raycastParams)) then
					climbTarget = v2220 + Unit2 * v2216 * v2219
				end

				if v2216 > 0 then
					local hit_ = W:Raycast(v2220, Unit2 * (v2081 + v2113 + 2), raycastParams)

					if hit_ then
						if hit_.Normal.Y < -0.7 and v2125("wall", Position, climbNormal, hit_, v2220) then
							v2222 = true
						elseif (hit_.Position - v2220):Dot(Unit2) < v2081 + 0.5 then
							climbTarget = v2220 + v2215 * v2217 * v2219
						end
					end
				elseif v2216 < 0 then
					local v2224 = v2220 + Unit2 * v2216 * v2219

					if not (v2091(v2224, climbNormal, v2211) or SpiderLegsWallAbove(v2224, climbNormal, v2211, raycastParams, -1)) then
						if v2150(Position, climbNormal, Unit2, v2220, -v2216 * v2219) then
							v2222 = true
						else
							climbTarget = v2220 + v2215 * v2217 * v2219
						end
					end
				end

				local wallHeading = SpiderLegs.wallHeading or Unit2
				local v2226 = wallHeading - climbNormal * wallHeading:Dot(climbNormal)
				local Unit3 = v2226.Magnitude > 0.01 and v2226.Unit or Unit2

				if v2218.Magnitude > 0.1 then
					local Unit4 = v2218.Unit
					local v2229 = math.clamp(math.atan2(Unit3:Cross(Unit4):Dot(climbNormal), Unit3:Dot(Unit4)), -6 * dt, 6 * dt)

					Unit3 = Unit3 * math.cos(v2229) + climbNormal:Cross(Unit3) * math.sin(v2229)
				end

				if not v2222 then
					SpiderLegs.wallHeading = Unit3
					SpiderLegs.climbTarget = climbTarget
					SpiderLegs.climbUp = climbNormal
					SpiderLegs.climbForward = Unit3
				end

				if not v2222 and v2216 < 0 then
					local hit_ = W:Raycast(climbTarget, -Vector3.yAxis * (v2080 + v2089 + 2), raycastParams)

					if hit_ and hit_.Normal.Y > 0.6 and climbTarget.Y - hit_.Position.Y <= v2080 + v2089 then
						local Unit4 = Vector3.new(climbNormal.X, 0, climbNormal.Z).Unit

						SpiderLegs.climbState = "enter"
						SpiderLegs.arc = {
							base = Vector3.new(Position.X, hit_.Position.Y, Position.Z),
							nh = Unit4,
							right = Vector3.yAxis:Cross(Unit4),
							h = v2080,
							r = v2089,
							s = 1.5707963267948966 * v2089,
							lat = 0,
							flip = Unit3:Dot(Unit2) < 0
						}
					end
				end
			else
				local v2232, v2233 = SpiderLegsFindWallTop(SpiderLegs.climbWallPoint, Vector3.new(climbNormal.X, 0, climbNormal.Z).Unit, SpiderLegs.frontSpread + 4, raycastParams)

				if v2232 then
					v2103(v2232, v2233, climbNormal, climbNormal)
				else
					v2099()
				end
			end
		elseif SpiderLegs.climbState == "over" then
			local arc = SpiderLegs.arc
			local nh = arc.nh
			local right = arc.right
			local v2237 = math.min(1, arc.q / arc.len)
			local v2238 = arc.a0 + (1.5707963267948966 - arc.a0) * v2237
			local v2239 = v2237 < 1 and Vector3.yAxis * math.cos(v2238) - nh * math.sin(v2238) or -nh
			local v2240 = v2074:Dot(-nh) * (SpiderLegs.wallFlip and -1 or 1)
			local v2241 = v2074:Dot(right)
			local v2242 = v2093(v2239 * v2240 + right * v2241)

			arc.q = math.max(0, arc.q + v2240 * v2242)
			arc.edge += right * v2241 * v2242

			local v2243 = math.min(1, arc.q / arc.len)
			local v2244 = math.max(0, arc.q - arc.len)
			local v2245 = arc.a0 + (1.5707963267948966 - arc.a0) * v2243
			local climbUp = nh * math.cos(v2245) + Vector3.yAxis * math.sin(v2245)
			local climbTarget = arc.edge + climbUp * (arc.rho0 + (v2080 - arc.rho0) * v2243) + arc.corr * (1 - v2243)

			if v2244 > 0 then
				climbTarget = arc.edge + Vector3.yAxis * (v2080 + (arc.roofY - arc.edge.Y) * (arc.uEnd > 0 and math.min(1, v2244 / arc.uEnd) or 1)) - nh * v2244
			end

			SpiderLegs.climbTarget = climbTarget
			SpiderLegs.climbUp = climbUp
			SpiderLegs.climbForward = Vector3.yAxis * math.cos(v2245) - nh * math.sin(v2245)

			if arc.len + arc.uEnd <= arc.q then
				local wallFlip = SpiderLegs.wallFlip

				v2102(-nh)

				if wallFlip then
					SpiderLegs.holdUntilRelease = true
					SpiderLegs.holdTime = 0
				end
			elseif arc.q <= 0 and v2240 < 0 then
				local climbNormal = SpiderLegs.climbNormal
				local Unit2 = (Vector3.yAxis - climbNormal * Vector3.yAxis:Dot(climbNormal)).Unit

				SpiderLegs.climbState = "wall"
				SpiderLegs.arc = nil
				SpiderLegs.climbTarget = SpiderLegs.climbWallPoint + climbNormal * v2081
				SpiderLegs.climbUp = climbNormal
				SpiderLegs.climbForward = Unit2
				SpiderLegs.wallHeading = Unit2
			end
		elseif SpiderLegs.climbState == "corner" then
			local arc = SpiderLegs.arc
			local nA = arc.nA
			local nB = arc.nB
			local right = arc.right
			local v2255 = arc.aKind == "wall"
			local v2256 = 1.5707963267948966 * arc.r

			local function v2257(p617, p618)
				local h, n41, v2260

				if p617 <= 0 then
					v2260 = v2081 + arc.r - p617
					h = arc.h
					n41 = 0
				elseif p617 < v2256 then
					n41 = p617 / arc.r
					v2260 = v2081 + arc.r - arc.r * math.sin(n41)
					h = arc.h + arc.r - arc.r * math.cos(n41)
				else
					h = arc.h + arc.r + (p617 - v2256)
					n41 = 1.5707963267948966
					v2260 = v2081
				end

				return arc.base + nB * v2260 + nA * h + right * p618, n41, v2260
			end
			local function v2261(p619, p620)
				if v2255 then
					return v2116(p619, nB, p620 + 4)
				end

				return v2091(p619, nB, p620 + 4)
			end

			local v2262 = v2118(arc.aKind, nA, arc.flip, arc.reflect, arc.axis)
			local v2263 = v2262:Dot(-nB)
			local v2264 = v2262:Dot(right)
			local _, v2266 = v2257(arc.s, arc.lat)
			local v2267 = v2093((nA * math.sin(v2266) - nB * math.cos(v2266)) * v2263 + right * v2264)
			local s = arc.s + v2263 * v2267
			local lat = arc.lat + v2264 * v2267
			local v2270, v2271, v2272 = v2257(s, lat)
			local v2273 = v2261(v2270, v2272)

			if not (v2273 or lat == arc.lat) then
				lat = arc.lat

				local v2274

				v2270, v2271, v2274 = v2257(s, lat)
				v2273 = v2261(v2270, v2274)
			end

			if s <= 0 and v2263 < 0 then
				SpiderLegs.arc = nil

				if v2255 then
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = nA
					SpiderLegs.climbWallPoint = v2270 - nA * arc.h
					SpiderLegs.wallFlip = arc.flip
				else
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = nA
					SpiderLegs.ceilPoint = v2270 - nA * arc.h

					local axis = arc.axis

					SpiderLegs.ceilReflect = arc.reflect
					SpiderLegs.ceilAxis = axis
				end

				SpiderLegs.climbTarget = v2270
				SpiderLegs.climbUp = nA
				SpiderLegs.climbForward = nB
				SpiderLegs.wallHeading = nB
			elseif v2273 then
				arc.s = s
				arc.lat = lat
				SpiderLegs.climbTarget = v2270
				SpiderLegs.climbUp = nA * math.cos(v2271) + nB * math.sin(v2271)
				SpiderLegs.climbForward = nA * math.sin(v2271) - nB * math.cos(v2271)

				if v2256 <= s then
					SpiderLegs.arc = nil
					SpiderLegs.wallHeading = SpiderLegs.climbForward

					if v2255 then
						SpiderLegs.climbState = "ceil"
						SpiderLegs.ceilNormal = v2273.Normal
						SpiderLegs.ceilPoint = v2273.Position
						SpiderLegs.ceilReflect = not arc.flip
						SpiderLegs.ceilAxis = v2114(nA)
					else
						SpiderLegs.climbState = "wall"
						SpiderLegs.climbNormal = v2273.Normal
						SpiderLegs.climbWallPoint = v2273.Position
						SpiderLegs.wallFlip = v2123(arc.reflect, arc.axis, -nB)
					end
				end
			end
		elseif SpiderLegs.climbState == "ceil" then
			local ceilNormal = SpiderLegs.ceilNormal
			local v2277 = v2081 + math.max(4, v2081 * 0.5)
			local v2278 = v2116(SpiderLegs.climbTarget, ceilNormal, v2277)

			if v2278 then
				local Normal = v2278.Normal

				SpiderLegs.ceilNormal = Normal
				SpiderLegs.ceilPoint = v2278.Position

				local v2280 = v2118("ceil", Normal, false, SpiderLegs.ceilReflect, SpiderLegs.ceilAxis)
				local v2281 = v2093(v2280)
				local v2282 = v2278.Position + Normal * v2081
				local climbTarget = v2282 + v2280 * v2281
				local v2284 = false

				if v2280.Magnitude > 0.1 then
					local Unit2 = v2280.Unit
					local hit_ = W:Raycast(v2282, Unit2 * (v2081 + v2113 + 2), raycastParams)

					if hit_ and math.abs(hit_.Normal.Y) < 0.7 then
						if hit_.Normal:Dot(Unit2) < -0.3 then
							if v2125("ceil", v2278.Position, Normal, hit_, v2282) then
								v2284 = true
							else
								local v2287 = v2280:Dot(-hit_.Normal)

								if (v2282 - hit_.Position):Dot(hit_.Normal) - v2287 * v2281 < v2081 + 0.5 then
									climbTarget = v2282 + (v2280 + hit_.Normal * v2287) * v2281
								end
							end
						end
					end

					if not (v2284 or v2116(climbTarget, Normal, v2277)) then
						if v2146(v2278, Normal, Unit2, v2282, v2281) then
							v2284 = true
						else
							local v2288 = SpiderLegs.ceilAxis and SpiderLegs.ceilAxis - Normal * SpiderLegs.ceilAxis:Dot(Normal) or Unit2
							local Unit3 = v2288.Magnitude > 0.01 and v2288.Unit or Unit2
							local Unit4 = Unit3:Cross(Normal).Unit
							local v2291 = v2280:Dot(Unit3)
							local v2292 = v2280:Dot(Unit4)
							local v2293 = Unit3 * v2291
							local v2294 = Unit4 * v2292
							local v2295 = math.abs(v2292)

							if math.abs(v2291) < v2295 then
								local v2296 = v2293

								v2293 = v2294
								v2294 = v2296
							end

							climbTarget = v2282

							local v2297, v2298, v2299 = ipairs({
								v2293,
								v2294
							})

							for _, v in v2297, v2298, v2299 do
								if v.Magnitude > 0.05 and v2116(v2282 + v * v2281, Normal, v2277) then
									climbTarget = v2282 + v * v2281

									break
								end
							end
						end
					end

					if not v2284 then
						local v2302 = climbTarget - v2282

						if v2302.Magnitude > 0.001 then
							if W:Raycast(v2282, v2302.Unit * (v2302.Magnitude + v2081 * 0.6), raycastParams) then
								climbTarget = v2282
							end
						end
					end
				end

				if not v2284 then
					local wallHeading = SpiderLegs.wallHeading or v2280
					local v2304 = wallHeading - Normal * wallHeading:Dot(Normal)

					if v2304.Magnitude < 0.01 then
						v2304 = SpiderLegs.ceilAxis or Normal:Cross(Vector3.xAxis)
					end

					local v2305 = v2304 - Normal * v2304:Dot(Normal)
					local Unit2 = v2305.Magnitude > 0.01 and v2305.Unit or Normal:Cross(Vector3.zAxis).Unit

					if v2280.Magnitude > 0.1 then
						local Unit3 = v2280.Unit
						local v2308 = math.clamp(math.atan2(Unit2:Cross(Unit3):Dot(Normal), Unit2:Dot(Unit3)), -6 * dt, 6 * dt)

						Unit2 = Unit2 * math.cos(v2308) + Normal:Cross(Unit2) * math.sin(v2308)
					end

					SpiderLegs.wallHeading = Unit2
					SpiderLegs.climbTarget = climbTarget
					SpiderLegs.climbUp = Normal
					SpiderLegs.climbForward = Unit2
				end
			else
				v2099()
			end
		elseif SpiderLegs.climbState == "lip" then
			local arc = SpiderLegs.arc
			local v2310 = v2118(arc.aKind, arc.u0, arc.flip, arc.reflect, arc.axis)
			local v2311 = v2310:Dot(arc.pathA)
			local v2312 = v2310:Dot(arc.right)

			local function v2313(p621)
				local v2314 = (arc.u0 * math.sin((1 - p621) * arc.phi) + arc.u1 * math.sin(p621 * arc.phi)) / math.max(math.sin(arc.phi), 0.05)
				local Unit2 = v2314.Magnitude > 0.01 and v2314.Unit or arc.u1
				local v2316 = -arc.u0 * math.cos((1 - p621) * arc.phi) + arc.u1 * math.cos(p621 * arc.phi)
				local v2317 = v2316 - Unit2 * v2316:Dot(Unit2)

				return Unit2, v2317.Magnitude > 0.01 and v2317.Unit or -arc.u0
			end

			local _, v2319 = v2313(math.min(1, arc.q / arc.len))
			local v2320 = v2093(v2319 * v2311 + arc.right * v2312)

			arc.q = math.max(0, arc.q + v2311 * v2320)
			arc.edge += arc.right * v2312 * v2320

			local v2321 = math.min(1, arc.q / arc.len)
			local v2322, v2323 = v2313(v2321)
			local climbTarget = arc.edge + v2322 * (arc.rho0 + (v2081 - arc.rho0) * v2321) + arc.corr * (1 - v2321) - arc.u0 * (0.5 * v2321)

			SpiderLegs.climbTarget = climbTarget
			SpiderLegs.climbUp = v2322
			SpiderLegs.climbForward = v2323

			if v2321 >= 1 then
				SpiderLegs.arc = nil
				SpiderLegs.wallHeading = v2323

				if arc.aKind == "ceil" then
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = arc.bNormal
					SpiderLegs.climbWallPoint = climbTarget - arc.u1 * v2081
					SpiderLegs.wallFlip = v2123(arc.reflect, arc.axis, arc.pathA)
				else
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = arc.bNormal
					SpiderLegs.ceilPoint = climbTarget - arc.u1 * v2081
					SpiderLegs.ceilReflect = not arc.flip
					SpiderLegs.ceilAxis = v2114(arc.u0)
				end
			elseif arc.q <= 0 and v2311 < 0 then
				SpiderLegs.arc = nil

				if arc.aKind == "ceil" then
					SpiderLegs.climbState = "ceil"
					SpiderLegs.ceilNormal = arc.u0
					SpiderLegs.ceilPoint = climbTarget - arc.u0 * v2081

					local axis = arc.axis

					SpiderLegs.ceilReflect = arc.reflect
					SpiderLegs.ceilAxis = axis
				else
					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = arc.u0
					SpiderLegs.climbWallPoint = climbTarget - arc.u0 * v2081
					SpiderLegs.wallFlip = arc.flip
				end
			end
		end

		if SpiderLegs.climbState and (SpiderLegs.climbState ~= "enter" and v2155 or not v2082 or not SpiderLegs.climbEnabled or (_G.UniversalPlayerRoot.Position - SpiderLegs.climbTarget).Magnitude > 30) then
			v2099()
		end

		local v2326 = SpiderLegs.climbState ~= nil
		local climbUp = v2326 and SpiderLegs.climbUp or Vector3.yAxis
		local surfaceUp = SpiderLegs.surfaceUp or Vector3.yAxis

		if surfaceUp:Dot(climbUp) < -0.5 then
			surfaceUp = CFrame_.UpVector
		end

		local v2329 = surfaceUp:Lerp(climbUp, math.min(1, dt * 10))

		SpiderLegs.surfaceUp = v2329.Magnitude > 0.01 and v2329.Unit or climbUp

		local climbForward

		if v2326 then
			climbForward = SpiderLegs.climbForward
		elseif SpiderLegs.uprightTime > 0 and SpiderLegs.exitForward then
			climbForward = SpiderLegs.exitForward
		else
			local LookVector = CFrame_.LookVector

			climbForward = Vector3.new(LookVector.X, 0, LookVector.Z)
		end

		local v2332 = climbForward - SpiderLegs.surfaceUp * climbForward:Dot(SpiderLegs.surfaceUp)
		local Unit2 = v2332.Magnitude > 0.01 and v2332.Unit or SpiderLegs.surfaceUp:Cross(Vector3.xAxis).Magnitude > 0.01 and SpiderLegs.surfaceUp:Cross(Vector3.xAxis).Unit or Vector3.zAxis
		local v2334 = Unit2:Cross(SpiderLegs.surfaceUp)
		local AssemblyLinearVelocity = _G.UniversalPlayerRoot.AssemblyLinearVelocity
		local v2336 = AssemblyLinearVelocity - SpiderLegs.surfaceUp * AssemblyLinearVelocity:Dot(SpiderLegs.surfaceUp)
		local stepTime = SpiderLegs.stepTime

		if v2336.Magnitude > 0.1 then
			stepTime = math.max(0.08, math.min(SpiderLegs.stepTime, SpiderLegs.stepDistance * 1.5 / v2336.Magnitude))
		end

		local v2338 = v2336 * stepTime * 0.8

		if SpiderLegs.stepDistance < v2338.Magnitude then
			v2338 = v2338.Unit * SpiderLegs.stepDistance
		end

		local v2339 = v2081 + (v2080 - v2081) * math.max(0, SpiderLegs.surfaceUp.Y)
		local v2340 = v2326 and math.max(8, v2081) or v2079 + 10
		local nh

		if SpiderLegs.climbEnabled and v2082 and SpiderLegs.uprightTime <= 0 and not SpiderLegs.jumpState then
			if SpiderLegs.climbState == "enter" and SpiderLegs.arc.s < SpiderLegs.arc.r * 0.35 then
				nh = SpiderLegs.arc.nh
			elseif not SpiderLegs.climbState and v2074.Magnitude > 0.1 then
				local hit_ = W:Raycast(_G.UniversalPlayerRoot.Position, Unit * (v2081 + v2089 + 12), raycastParams)

				if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit:Dot(-hit_.Normal) > 0.5 then
					nh = Vector3.new(hit_.Normal.X, 0, hit_.Normal.Z).Unit
				end
			end
		end

		local n42 = 0
		local n43 = 0
		local v2345, v2346, v2347 = ipairs(SpiderLegs.legs)

		for k, v in v2345, v2346, v2347 do
			local v2350 = CFrame_.Position + v2334 * v.side * 1.2 + Unit2 * v.front - SpiderLegs.surfaceUp * 0.5
			local v2351 = v2334 * v.side * SpiderLegs.spread + Unit2 * v.front * SpiderLegs.frontSpread + v2338
			local Position, Normal = SpiderLegsFoothold(CFrame_.Position, v2351, SpiderLegs.surfaceUp, v2339, v2340, raycastParams, v2326)
			local v2354

			if Position and v2079 * 0.97 < (Position - v2350).Magnitude then
				v2354 = Position
				Position = nil
			end

			if not Position then
				local v2355, v2356, v2357 = ipairs({
					0.6,
					0.3
				})
				local v2358 = geniter(v2355, v2356, v2357)

				while true do
					local v2359 = table.pack(v2358())

					if not v2359[1] then
						break
					end

					local v2360, v2361 = SpiderLegsFoothold(CFrame_.Position, v2351 * v2359[3], SpiderLegs.surfaceUp, v2339, v2340, raycastParams, v2326)

					if v2360 and (v2360 - v2350).Magnitude <= v2079 * 0.97 then
						Position = v2360
						Normal = v2361

						break
					end
				end
			end

			local onWall = false

			if nh and k <= 2 and v.front >= 0 then
				local v2363 = SpiderLegs.legs[1]

				if k == 1 or v.onWall or v.reachStep or v2363.onWall and not v2363.stepping then
					local hit_ = W:Raycast(CFrame_.Position + v2334 * v.side * SpiderLegs.spread + Vector3.yAxis * 2, -nh * (v2081 + v2089 + 20), raycastParams)

					if hit_ and math.abs(hit_.Normal.Y) < 0.7 and (hit_.Position - v2350).Magnitude < v2079 * 0.9 then
						Position = hit_.Position
						Normal = hit_.Normal
						onWall = true
					end
				end
			end

			if not onWall then
				v.onWall = false
			end

			v.noTarget = Position == nil

			if Position and Normal.Y > 0.6 and SpiderLegs.surfaceUp:Dot(Vector3.yAxis) > 0.9 then
				n42 += Position.Y
				n43 += 1
			end

			if v.stepping then
				if Position then
					v.to = Position
					v.toNormal = Normal
				end

				v.t += dt / (v.reachStep and math.max(SpiderLegs.stepTime, 0.3) * 1.4 or stepTime)

				local v2365 = math.min(v.t, 1)

				v.foot = v.from:Lerp(v.to, v2365 * v2365 * (3 - 2 * v2365)) + SpiderLegs.surfaceUp * math.sin(math.pi * v2365) * SpiderLegs.stepHeight * (v.reachStep and 2.5 or 1)

				if v2365 >= 1 then
					v.stepping = false
					v.planted = v.to
					v.normal = v.toNormal
					v.foot = v.to
					v.onWall = onWall
					v.reachStep = false
				end
			elseif Position then
				if v.planted then
					local v2366 = (Position - v.planted).Magnitude > SpiderLegs.stepDistance
					local v2367 = (v.planted - v2350).Magnitude > v2079 * (v2326 and 0.85 or 0.98)
					local v2368 = false
					local v2369, v2370, v2371 = ipairs(SpiderLegs.legs)
					local v2372 = geniter(v2369, v2370, v2371)

					while true do
						local v2373 = table.pack(v2372())

						if not v2373[1] then
							break
						end

						local v2374 = v2373[3]

						if v2374.group ~= v.group and v2374.stepping then
							v2368 = true

							break
						end
					end

					local reachStep = onWall and not v.onWall

					if reachStep or v2366 and not v2368 or v2367 then
						v.stepping = true
						v.reachStep = reachStep
						v.from = v.planted
						v.to = Position
						v.toNormal = Normal
						v.t = 0
					end

					v.foot = v.planted
				else
					v.stepping = true
					v.reachStep = onWall
					v.from = v.foot or Position
					v.to = Position
					v.toNormal = Normal
					v.t = 0
					v.foot = v.from
				end
			elseif v2326 and v.planted and (v.planted - v2350).Magnitude < v2079 * 0.8 then
				v.foot = v.planted
			else
				local v2376

				if v2326 then
					v2376 = CFrame_.Position + v2351 - SpiderLegs.surfaceUp * v2339
				elseif SpiderLegs.jumpState == "air" and AssemblyLinearVelocity.Y > 0 then
					v2376 = v2350 + v2334 * v.side * SpiderLegs.spread * 0.8 + Unit2 * v.front * SpiderLegs.frontSpread * 0.8 - SpiderLegs.surfaceUp * v2079 * 0.4
				elseif v2354 then
					v2376 = v2350 + (v2354 - v2350).Unit * v2079 * 0.95
				else
					v2376 = v2350 + v2334 * v.side * SpiderLegs.spread + Unit2 * v.front * SpiderLegs.frontSpread - SpiderLegs.surfaceUp * v2079 * 0.85
				end

				v.foot = v.foot and v.foot:Lerp(v2376, math.min(1, dt * 8)) or v2376
				v.planted = nil
				v.normal = nil
			end

			local normal = v.normal or SpiderLegs.surfaceUp

			if v.stepping then
				normal = normal:Lerp(v.toNormal or SpiderLegs.surfaceUp, math.min(v.t, 1))
			end

			local Unit3 = normal.Magnitude > 0.01 and normal.Unit or SpiderLegs.surfaceUp
			local v2379 = v.front ~= 0 and v.front * 0.5 or 0.3
			local v2380 = SpiderLegs.surfaceUp * 0.4 + Unit3 * 0.4 + v2334 * v.side * 0.6 + (Unit2 - Unit3 * Unit2:Dot(Unit3)) * v2379

			v.joints = SpiderLegsSolve(v2350, v.foot, v2380.Magnitude > 0.01 and v2380.Unit or SpiderLegs.surfaceUp, SpiderLegs.segLength, activeSegCount)
		end

		SpiderLegs.groundY = n43 > 0 and n42 / n43 or nil

		if SpiderLegs.jumpFill then
			local jumpCharge = SpiderLegs.jumpState == "charge" and SpiderLegs.jumpCharge or 0

			SpiderLegs.jumpFill.Size = UDim2.fromScale(jumpCharge, jumpCharge)
		end

		if SpiderLegs.jumpGui then
			SpiderLegs.jumpGui.Enabled = SpiderLegs.jumpEnabled or v2326 or SpiderLegs.uprightTime > 0
		end

		local v2382, v2383, v2384 = ipairs(SpiderLegs.parts)

		for _, v in v2382, v2383, v2384 do
			local v2387 = SpiderLegs.legs[v.leg]
			local joints = v2387 and v2387.joints

			if joints and v.part.Parent then
				local v2389 = joints[v.seg + 1]

				v.part.CFrame = CFrame.lookAt((joints[v.seg] + v2389) / 2, v2389, Unit2)
				v.part.AssemblyLinearVelocity = Vector3.zero
				v.part.AssemblyAngularVelocity = Vector3.zero
			end
		end

		local lift = SpiderLegs.lift

		if not lift or not lift.Parent or lift.Attachment0 == nil or lift.Attachment0.Parent ~= _G.UniversalPlayerRoot then
			if lift then
				if lift.Attachment0 then
					lift.Attachment0:Destroy()
				end

				lift:Destroy()
			end

			if SpiderLegs.orient then
				SpiderLegs.orient:Destroy()
			end

			local Attachment = Instance.new("Attachment")

			Attachment.Name = "SpiderLegsLiftAttachment"
			Attachment.Parent = _G.UniversalPlayerRoot
			lift = Instance.new("AlignPosition")
			lift.Name = "SpiderLegsLift"
			lift.Mode = Enum.PositionAlignmentMode.OneAttachment
			lift.Attachment0 = Attachment
			lift.ForceLimitMode = Enum.ForceLimitMode.PerAxis
			lift.ForceRelativeTo = Enum.ActuatorRelativeTo.World
			lift.Responsiveness = 40
			lift.Parent = _G.UniversalPlayerRoot
			SpiderLegs.lift = lift

			local AlignOrientation = Instance.new("AlignOrientation")

			AlignOrientation.Name = "SpiderLegsOrientation"
			AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
			AlignOrientation.Attachment0 = Attachment
			AlignOrientation.MaxTorque = math.huge
			AlignOrientation.Responsiveness = 20
			AlignOrientation.Enabled = false
			AlignOrientation.Parent = _G.UniversalPlayerRoot
			SpiderLegs.orient = AlignOrientation
		end

		lift.MaxVelocity = math.max(60, SpiderLegs.climbSpeed * 2)

		local v2393 = SpiderLegs.jumpState == "air"

		if v2326 or SpiderLegs.uprightTime > 0 or SpiderLegs.jumpState or SpiderLegs.jumpEnabled and v2082 then
			if Humanoid and SpiderLegs.jumpBlocked ~= Humanoid then
				Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
				SpiderLegs.jumpBlocked = Humanoid
			end
		elseif SpiderLegs.jumpBlocked then
			local jumpBlocked = SpiderLegs.jumpBlocked

			SpiderLegs.jumpBlocked = nil
			task.spawn(function()
				local UserInputService2 = game:GetService("UserInputService")
				local now = os.clock()

				while true do
					task.wait(0.1)

					if UserInputService2:IsKeyDown(Enum.KeyCode.Space) then
						if os.clock() - now > 3 then
							break
						end
					else
						break
					end
				end

				if jumpBlocked.Parent and SpiderLegs.jumpBlocked ~= jumpBlocked then
					jumpBlocked:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end
			end)
		end

		local n44 = 0

		if SpiderLegs.jumpState == "charge" then
			local jumpCharge = SpiderLegs.jumpCharge

			n44 = v2080 * 0.55 * (1 - (1 - jumpCharge) * (1 - jumpCharge))
		end

		if SpiderLegs.landTime > 0 then
			SpiderLegs.landTime = math.max(0, SpiderLegs.landTime - dt)
			n44 = math.max(n44, v2080 * 0.3 * math.sin(math.pi * (1 - SpiderLegs.landTime / 0.35)))
		end

		local v2399 = math.clamp(n44, 0, math.max(0, v2080 - 4))

		if v2326 or SpiderLegs.uprightTime > 0 or v2393 then
			if Humanoid and not Humanoid.PlatformStand then
				Humanoid.PlatformStand = true
				SpiderLegs.platformStandSet = true
			end

			if v2326 then
				lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
				lift.Enabled = true
				lift.Position = SpiderLegs.climbTarget
				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, SpiderLegs.climbForward, SpiderLegs.climbUp)
				SpiderLegs.orient.Responsiveness = 20
				SpiderLegs.orient.Enabled = true
			elseif v2393 then
				local jump = SpiderLegs.jump
				local Position = _G.UniversalPlayerRoot.Position
				local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity
				local Gravity = W.Gravity
				local v2404 = n43 > 0 and n42 / n43 + v2080
				local u2405 = false

				jump.time += dt
				lift.Enabled = false
				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, jump.forward, Vector3.yAxis)
				SpiderLegs.orient.Responsiveness = 20
				SpiderLegs.orient.Enabled = true

				local function v2406(p622)
					local Normal = p622.Normal
					local v2408 = Vector3.yAxis - Normal * Vector3.yAxis:Dot(Normal)
					local Unit3 = v2408.Magnitude > 0.01 and v2408.Unit or Vector3.yAxis

					SpiderLegs.climbState = "wall"
					SpiderLegs.climbNormal = Normal
					SpiderLegs.climbWallPoint = p622.Position
					SpiderLegs.climbTarget = p622.Position + Normal * v2081
					SpiderLegs.climbUp = Normal
					SpiderLegs.climbForward = Unit3
					SpiderLegs.wallHeading = Unit3
					SpiderLegs.wallFlip = false
					SpiderLegs.ceilReflect = false
					SpiderLegs.jumpState = nil
					SpiderLegs.jump = nil
					_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.zero
					u2405 = true
				end

				if SpiderLegs.climbEnabled and v2082 then
					if AssemblyLinearVelocity2.Y > 0 then
						local hit_ = W:Raycast(Position, Vector3.yAxis * (v2081 + AssemblyLinearVelocity2.Y * dt + 1), raycastParams)

						if hit_ and hit_.Normal.Y < -0.7 then
							local vector3 = v2114(jump.forward) or Vector3.new(0, 0, -1)

							SpiderLegs.climbState = "ceil"
							SpiderLegs.ceilNormal = hit_.Normal
							SpiderLegs.ceilPoint = hit_.Position
							SpiderLegs.ceilReflect = false
							SpiderLegs.ceilAxis = nil
							SpiderLegs.wallFlip = false
							SpiderLegs.climbTarget = hit_.Position + hit_.Normal * v2081
							SpiderLegs.climbUp = hit_.Normal
							SpiderLegs.climbForward = vector3
							SpiderLegs.wallHeading = vector3
							SpiderLegs.jumpState = nil
							SpiderLegs.jump = nil
							_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.zero
							u2405 = true
						end
					end

					if not (u2405 or jump.aim) then
						local v2412

						if jump.wallN then
							v2412 = v2091(Position, jump.wallN, v2081 + 4)

							if not v2412 then
								jump.wallN = nil
							end
						else
							local vector3 = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)

							if vector3.Magnitude > 1 then
								local Unit3 = vector3.Unit
								local hit_ = W:Raycast(Position, Unit3 * (v2081 + vector3.Magnitude * dt + 1), raycastParams)

								if hit_ and math.abs(hit_.Normal.Y) < 0.5 and Unit3:Dot(-hit_.Normal) > 0.5 then
									v2412 = hit_
								end
							end
						end

						if v2412 then
							if AssemblyLinearVelocity2.Y < 15 then
								v2406(v2412)
							else
								jump.wallN = v2412.Normal

								local v2416 = AssemblyLinearVelocity2:Dot(v2412.Normal)

								if v2416 < 0 then
									AssemblyLinearVelocity2 -= v2412.Normal * v2416
									_G.UniversalPlayerRoot.AssemblyLinearVelocity = AssemblyLinearVelocity2
								end
							end
						end
					end
				end

				if u2405 or not jump.aim then
					if not u2405 and Unit.Magnitude > 0 then
						local vector3 = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)
						local v2418 = math.max(vector3.Magnitude, Humanoid and Humanoid.WalkSpeed or 16)
						local v2419 = vector3 + Unit * 30 * dt

						if v2418 < v2419.Magnitude then
							v2419 = v2419.Unit * v2418
						end

						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(v2419.X, _G.UniversalPlayerRoot.AssemblyLinearVelocity.Y, v2419.Z)
					end
				else
					local aim = jump.aim
					local v2421 = AssemblyLinearVelocity2.Y * AssemblyLinearVelocity2.Y + 2 * Gravity * (Position.Y - aim.landY)

					if v2421 < 0 then
						jump.aim = nil
					else
						local v2422 = math.max((AssemblyLinearVelocity2.Y + math.sqrt(v2421)) / Gravity, 0.05)
						local v2423 = Vector3.new(aim.land.X - Position.X, 0, aim.land.Z - Position.Z) / v2422

						if v2423.Magnitude > 120 then
							v2423 = v2423.Unit * 120
						end

						if Position.Y < aim.edgeY then
							local v2424 = (Position - aim.face):Dot(aim.n)
							local v2425 = -v2423:Dot(aim.n)
							local v2426 = math.max(0, (v2424 - 2.5) / dt)

							if v2426 < v2425 then
								v2423 += aim.n * (v2425 - v2426)
							end
						end

						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(v2423.X, AssemblyLinearVelocity2.Y, v2423.Z)
					end
				end

				if not u2405 then
					if v2404 and AssemblyLinearVelocity2.Y <= 0 and Position.Y <= v2404 + math.max(1, -AssemblyLinearVelocity2.Y * dt * 2) then
						lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
						lift.Enabled = true
						lift.Position = Vector3.new(Position.X, v2404, Position.Z)
						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X * 0.3, 0, AssemblyLinearVelocity2.Z * 0.3)
						SpiderLegs.exitForward = jump.forward
						SpiderLegs.uprightTime = 0.1
						SpiderLegs.landTime = 0.35
						SpiderLegs.jumpState = nil
						SpiderLegs.jump = nil
					elseif jump.time > 8 or not v2082 then
						SpiderLegs.exitForward = jump.forward
						SpiderLegs.uprightTime = 0.1
						SpiderLegs.jumpState = nil
						SpiderLegs.jump = nil
					end
				end
			else
				local Position = _G.UniversalPlayerRoot.Position
				local v2428 = n43 > 0 and n42 / n43 + v2080

				if v2428 and Position.Y < v2428 + 3 then
					lift.MaxAxesForce = Vector3.new(10000000, 10000000, 10000000)
					lift.Enabled = true
					lift.Position = Vector3.new(Position.X, v2428 - v2399, Position.Z)
				else
					lift.Enabled = false

					local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity

					if AssemblyLinearVelocity2.Y > 0 then
						_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X, 0, AssemblyLinearVelocity2.Z)
					end
				end

				SpiderLegs.orient.CFrame = CFrame.lookAt(Vector3.zero, SpiderLegs.exitForward or Unit2, Vector3.yAxis)
				SpiderLegs.orient.Responsiveness = 8
				SpiderLegs.orient.Enabled = true

				local v2430 = false

				if SpiderLegs.holdUntilRelease then
					SpiderLegs.holdTime = (SpiderLegs.holdTime or 0) + dt
					v2430 = v2074.Magnitude > 0.1 and SpiderLegs.holdTime < 2.5

					if not v2430 then
						SpiderLegs.holdUntilRelease = false
					end
				end

				if not v2430 then
					SpiderLegs.uprightTime -= dt * (_G.UniversalPlayerRoot.CFrame.UpVector:Dot(Vector3.yAxis) > 0.95 and 1 or 0.25)
				end
			end
		else
			SpiderLegs.orient.Enabled = false

			if SpiderLegs.platformStandSet and Humanoid then
				local AssemblyLinearVelocity2 = _G.UniversalPlayerRoot.AssemblyLinearVelocity

				_G.UniversalPlayerRoot.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity2.X, math.min(AssemblyLinearVelocity2.Y, 0), AssemblyLinearVelocity2.Z)
				_G.UniversalPlayerRoot.AssemblyAngularVelocity = Vector3.zero
				Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
				Humanoid.PlatformStand = false
				task.delay(1, function()
					if Humanoid.Parent then
						Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
					end
				end)
				SpiderLegs.platformStandSet = false
				SpiderLegs.exitForward = nil
			end

			if n43 > 0 and v2082 then
				lift.MaxAxesForce = Vector3.new(0, 10000000, 0)
				lift.Enabled = true

				local Position = _G.UniversalPlayerRoot.Position

				lift.Position = Vector3.new(Position.X, n42 / n43 + v2080 - v2399, Position.Z)
			else
				lift.Enabled = false
			end
		end
	end)
end

do
	SpiderLegsAlignToy = function(p623, p624, p625, p626)
		local ok, result2, result3 = pcall(function()
			return p624:GetBoundingBox()
		end)

		if not ok then
			return
		end

		local t80 = {
			result2.RightVector * result3.X,
			result2.UpVector * result3.Y,
			result2.LookVector * result3.Z
		}
		local v2437 = t80[1]

		for i = 2, 3 do
			if v2437.Magnitude < t80[i].Magnitude then
				v2437 = t80[i]
			end
		end

		local v2439 = p625.CFrame:VectorToObjectSpace(v2437.Unit)
		local v2440 = p625.CFrame:PointToObjectSpace(result2.Position)

		p626.CFrame = CFrame.lookAt(v2440, v2440 + v2439, math.abs(v2439.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis)
		SpiderLegs.toyLength = v2437.Magnitude

		if SpiderLegs.autoFit then
			SpiderLegs.segLength = v2437.Magnitude * 0.92
		end
	end
end

do
	SpiderLegsDestroy = function()
		if SpiderLegs.conn then
			SpiderLegs.conn:Disconnect()
			SpiderLegs.conn = nil
		end

		if SpiderLegs.lift then
			if SpiderLegs.lift.Attachment0 then
				SpiderLegs.lift.Attachment0:Destroy()
			end

			SpiderLegs.lift:Destroy()
			SpiderLegs.lift = nil
		end

		if SpiderLegs.orient then
			SpiderLegs.orient:Destroy()
			SpiderLegs.orient = nil
		end

		if SpiderLegs.jumpBlocked then
			if SpiderLegs.jumpBlocked.Parent then
				SpiderLegs.jumpBlocked:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			end

			SpiderLegs.jumpBlocked = nil
		end

		if SpiderLegs.platformStandSet then
			if _G.UniversalPlayerRoot and _G.UniversalPlayerRoot.Parent then
				local Humanoid = _G.UniversalPlayerRoot.Parent:FindFirstChildOfClass("Humanoid")

				if Humanoid then
					Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
					Humanoid.PlatformStand = false
					task.delay(1, function()
						if Humanoid.Parent then
							Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
						end
					end)
				end
			end

			SpiderLegs.platformStandSet = false
		end

		SpiderLegs.climbState = nil
		SpiderLegs.arc = nil
		SpiderLegs.climbTarget = nil
		SpiderLegs.wallFlip = false
		SpiderLegs.ceilReflect = false
		SpiderLegs.holdUntilRelease = false
		SpiderLegs.surfaceUp = nil
		SpiderLegs.uprightTime = 0
		SpiderLegs.exitForward = nil
		SpiderLegs.jumpState = nil
		SpiderLegs.jumpCharge = 0
		SpiderLegs.jump = nil
		SpiderLegs.groundY = nil
		SpiderLegs.landTime = 0
		SpiderLegs.jumpTouch = false
		SpiderLegs.jumpTouchInput = nil

		if SpiderLegs.jumpGui then
			SpiderLegs.jumpGui:Destroy()
			SpiderLegs.jumpGui = nil
		end

		SpiderLegs.jumpFill = nil

		if SpiderLegs.folder then
			SpiderLegs.folder:Destroy()
			SpiderLegs.folder = nil
		end

		table.clear(SpiderLegs.parts)
		table.clear(SpiderLegs.legs)
	end
end

local spiderTab=Window:DrawTab({Name="Spider Legs",Icon="bug"})
local main=spiderTab:AddSection({Name="Spider Legs",Position="left"})
local animation=spiderTab:AddSection({Name="Legs and movement",Position="right"})
ctx=Rig.new("Spider Legs",main)
ctx.onStop=function() SpiderLegsDestroy() end
ctx:bindToggle(main,function(gen)
    -- Spider movement and Blobman control both move the character.
    for _,other in ipairs(FunControllers)do
        if(other.title=="Control All"or other.title=="Centipede")and other.enabled then other:stop();other:sync(false)end
    end
    updateSharedCharacter()
    assert(characterRoot(),"Character is not ready.")
    SpiderLegsCreate()
    for i,slot in ipairs(SpiderLegs.parts)do
        ctx:statusText("building "..i.."/"..#SpiderLegs.parts)
        ctx:attach(slot,SpiderLegs.toyType,gen,SpiderLegsAlignToy)
    end
    ctx:watchSlots(SpiderLegs.parts)
end)
local function rebuild()
    if ctx.enabled then ctx:stop();ctx:sync(false);notify("Spider Legs","Settings changed. Enable Spider Legs to rebuild.")end
end
main:AddDropdown({Name="Leg count",Values={"2","4"},Default="4",Multi=false,Callback=function(value)
    local count=tonumber(value)
    if count and count~=SpiderLegs.legCount then rebuild();SpiderLegs.legCount=count end
end})
sectionSlider(main,"Segments per leg",1,6,3,function(value)
    value=math.floor(value)
    if value~=SpiderLegs.segCount then rebuild();SpiderLegs.segCount=value end
end)
main:AddLabel("Ladder toy: LadderLightBrown (fixed)")
main:AddToggle({Name="Auto fit to ladder",Default=true,Callback=function(value)
    SpiderLegs.autoFit=value
    if value and SpiderLegs.toyLength then SpiderLegs.segLength=SpiderLegs.toyLength*.92 end
end})
main:AddToggle({Name="Wall climbing",Default=true,Callback=function(v)SpiderLegs.climbEnabled=v end})
sectionSlider(main,"Climb speed",5,60,20,function(v)SpiderLegs.climbSpeed=v end)
main:AddToggle({Name="Charged jump",Default=true,Callback=function(v)
    SpiderLegs.jumpEnabled=v
    if not v and SpiderLegs.jumpState=="charge"then SpiderLegs.jumpState=nil;SpiderLegs.jumpCharge=0 end
end})
sectionSlider(main,"Jump height",5,150,60,function(v)SpiderLegs.jumpHeight=v end)
sectionSlider(main,"Jump charge time",.2,3,1,function(v)SpiderLegs.jumpChargeTime=v end,1)
main:AddParagraph({Name="Controls",Content="Normal movement keys; hold Space to charge a jump and release to jump. Touch devices get a Jump button. The default configuration uses 12 ladders. Change leg count or segment count while disabled."})
sectionSlider(animation,"Body height",5,150,18,function(v)SpiderLegs.height=v end)
sectionSlider(animation,"Segment length (auto fit off)",4,30,20.24,function(v)SpiderLegs.segLength=v end,2)
sectionSlider(animation,"Side spread",1,15,5,function(v)SpiderLegs.spread=v end,1)
sectionSlider(animation,"Front and back spread",1,15,6,function(v)SpiderLegs.frontSpread=v end,1)
sectionSlider(animation,"Step distance",2,15,7,function(v)SpiderLegs.stepDistance=v end,1)
sectionSlider(animation,"Step duration",.1,1,.3,function(v)SpiderLegs.stepTime=v end,2)
sectionSlider(animation,"Step height",0,10,4,function(v)SpiderLegs.stepHeight=v end,1)
sectionSlider(animation,"Ladder twist",-180,180,0,function(v)
    SpiderLegs.rotation=CFrame.Angles(0,0,math.rad(v))
    for _,slot in ipairs(SpiderLegs.parts)do
        local att=slot.part:FindFirstChild("Attachment")
        if att then att.CFrame=SpiderLegs.rotation end
    end
end)

end

if FunalityBoot then FunalityBoot:stage("Centipede")end
do
local function initializeCentipede()
local tab=Window:DrawTab({Name="Centipede",Icon="bug"})
local main=tab:AddSection({Name="Centipede",Position="left"})
local options=tab:AddSection({Name="Body and gait",Position="right"})
local upperOptions=tab:AddSection({Name="Upper antennae",Position="right"})
local lowerOptions=tab:AddSection({Name="Lower antennae",Position="right"})
local rearOptions=tab:AddSection({Name="Rear antennae",Position="left"})
local ctx=Rig.new("Centipede",main);ctx.followOwnedSlots=true;ctx.followMaxLinearVelocity=600
local input=game:GetService("UserInputService")
local segments,spacing,speed,height=24,3.5,80,8
local targetHeight=8
local turnResponse,stepTime,stepHeight,stride=6,.4,3,8
local bodyResponse=18
local legInterval,gaitSweep,waveSpacing,antennaLift=2,12,6,2
local rearAntennae=true
local frontAntennaHeight,frontAntennaSpread=4,5
local antennaSettings={upperTime=0,lowerTime=0,upperAngle=29,upperSpeed=1.7,lowerAngle=1,lowerSpread=1.7,lowerSpeed=1.35,upperFireworks=false,rearFireworks=false,sparklerRemaining=0}
local wallSettings={enabled=true}
local bodyHalfWidth,bodyHalfDepth,bodyHalfThickness=5,5,.5
local legHeight,legAngle,kneeAngle=-.5,0,22
local gaitMotion=0
local climb=true
local mode="Mini"
local buildingAtHome=false
local function needsHouse()return mode=="Big"or segments>6 or spacing>10 end
local slots,legs,path={},{},{}
local previousBody={}
local root,hum,character
local contact,normal,supportNormal,forward,headFrame
local transition
local distance,ladderLength=0,22
local jumpWasEnabled=true
local controlsModule
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts");local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then controlsModule=require(module):GetControls()end
end)
local function projected(vector,up)
    local flat=vector-up*vector:Dot(up)
    return flat.Magnitude>.001 and flat.Unit or nil
end
local function surfaceFrame(position,look,up)
    look=projected(look,up)or projected(Vector3.zAxis,up)or Vector3.xAxis
    local right=look:Cross(up).Unit
    return CFrame.fromMatrix(position,right,up,-look)
end
local function params()
    local exclude={character}
    for _,object in ipairs(Workspace:GetChildren())do
        if object.Name=="PlotItems"or object.Name:match("SpawnedInToys$")then table.insert(exclude,object)end
    end
    for _,player in ipairs(Players:GetPlayers())do if player.Character and player.Character~=character then table.insert(exclude,player.Character)end end
    for _,controller in ipairs(FunControllers)do
        for _,entry in ipairs(controller.toys)do table.insert(exclude,entry.toy)end
        for _,object in ipairs(controller.resources)do if typeof(object)=="Instance"then table.insert(exclude,object)end end
    end
    local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude;p.FilterDescendantsInstances=exclude
    p.IgnoreWater=true;p.RespectCanCollide=true
    if root then pcall(function()p.CollisionGroup=root.CollisionGroup end)end
    return p
end
local function validHit(hit)
    if not hit then return false end
    local position=hit.Position
    if position.X~=position.X or position.Y~=position.Y or position.Z~=position.Z or position.Magnitude>1e8 then return false end
    local boundary=Workspace.FallenPartsDestroyHeight
    -- Some place scripts disable the destruction boundary using NaN/infinity.
    if type(boundary)=="number"and boundary==boundary and math.abs(boundary)<1e8 and position.Y<=boundary then return false end
    local part=hit.Instance
    if part and part:IsA("BasePart")and not part.Anchored then return false end
    if part and part:IsA("BasePart")and not part.CanCollide and part.Transparency>=.99 then return false end
    return hit.Normal.Magnitude>.01
end
local function probe(origin,direction,p)
    local function cast()
        for _=1,12 do
            local hit=Workspace:Raycast(origin,direction,p)
            if not hit or validHit(hit)then return hit end
            if not hit.Instance then return end
            local exclude=p.FilterDescendantsInstances
            table.insert(exclude,hit.Instance);p.FilterDescendantsInstances=exclude
        end
    end
    local hit=cast()
    if validHit(hit)then return hit end
    -- Spider-style query fallback for map parts excluded by collision rules.
    local respect,group=p.RespectCanCollide,p.CollisionGroup
    p.RespectCanCollide=false
    pcall(function()p.CollisionGroup="Default"end)
    hit=cast()
    p.RespectCanCollide=respect
    if group then pcall(function()p.CollisionGroup=group end)end
    if validHit(hit)then return hit end
end
local function startingSurface(gen)
    local offsets={Vector3.zero,Vector3.new(3,0,0),Vector3.new(-3,0,0),Vector3.new(0,0,3),Vector3.new(0,0,-3)}
    local deadline=os.clock()+2
    repeat
        ctx:check(gen)
        local p=params()
        for _,offset in ipairs(offsets)do
            local hit=probe(root.Position+offset+Vector3.new(0,12,0),Vector3.new(0,-1024,0),p)
            if hit and hit.Normal.Y>.3 then return hit end
        end
        ctx:statusText("waiting for map surface")
        task.wait(.1)
    until os.clock()>deadline
    error(string.format("No map surface found below Y=%.1f (group %s, destruction boundary %s). Move onto the map and Retry.",root.Position.Y,tostring(root.CollisionGroup),tostring(Workspace.FallenPartsDestroyHeight)),0)
end
local function moveInput()
    if Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox()then return Vector3.zero end
    local camera=Workspace.CurrentCamera
    local look=wallSettings.enabled and math.abs(supportNormal.Y)<.65 and projected(Vector3.yAxis,supportNormal)or nil
    look=look or(camera and projected(camera.CFrame.LookVector,supportNormal)or nil)
    look=look or projected(forward,supportNormal)or projected(Vector3.yAxis,supportNormal)or Vector3.zAxis
    local right=look:Cross(supportNormal).Unit
    local v=Vector3.zero
    if input:IsKeyDown(Enum.KeyCode.W)or input:IsKeyDown(Enum.KeyCode.Up)then v+=look end
    if input:IsKeyDown(Enum.KeyCode.S)or input:IsKeyDown(Enum.KeyCode.Down)then v-=look end
    if input:IsKeyDown(Enum.KeyCode.D)or input:IsKeyDown(Enum.KeyCode.Right)then v+=right end
    if input:IsKeyDown(Enum.KeyCode.A)or input:IsKeyDown(Enum.KeyCode.Left)then v-=right end
    if input.TouchEnabled and controlsModule then
        local m=controlsModule:GetMoveVector();v=right*m.X-look*m.Z
    end
    return v.Magnitude>1 and v.Unit or v
end
local function surfaceAllowed(hit)
    if not hit then return false end
    if not wallSettings.enabled then return true end
    if hit.Normal:Dot(supportNormal)<-.3 then return false end
    if wallSettings.previous and distance-(wallSettings.changedAt or 0)<math.max(3,height*.65)
        and hit.Normal:Dot(wallSettings.previous)>.95 and hit.Normal:Dot(supportNormal)<.65 then return false end
    return true
end
local function surfaceProbe(origin,direction,p,side)
    local hit=probe(origin,direction,p)
    if surfaceAllowed(hit)then return hit end
    if not wallSettings.enabled then return end
    for _,sign in ipairs({-1,1})do
        local offset=side*sign*1.5
        hit=probe(origin+offset,direction,p)
        if surfaceAllowed(hit)then return{Position=hit.Position-offset,Normal=hit.Normal,Instance=hit.Instance}end
    end
end
local function bodyFrames(dt)
    -- Walk backward along the head's route, intersecting each link's sphere.
    -- Historical surface normals keep the tail on its own floor/wall surface.
    local frames={headFrame}
    local anchor=headFrame.Position-headFrame.LookVector*spacing*.5
    local cursor=1
    for i=2,segments do
        local previous=frames[i-1]
        local endpoint,up
        for j=cursor,#path-1 do
            local a,b=path[j],path[j+1]
            if(b.position-anchor).Magnitude>=spacing then
                local delta=b.position-a.position
                local relative=a.position-anchor
                local aa=delta:Dot(delta)
                local bb=2*relative:Dot(delta)
                local cc=relative:Dot(relative)-spacing*spacing
                if aa>.000001 then
                    local t=math.clamp((-bb+math.sqrt(math.max(0,bb*bb-4*aa*cc)))/(2*aa),0,1)
                    endpoint=a.position+delta*t
                    up=a.up:Lerp(b.up,t)
                    cursor=j
                    break
                end
            end
        end
        endpoint=endpoint or(anchor-previous.LookVector*spacing)
        local look=(anchor-endpoint).Unit
        -- Tight corners at high speed must not turn a link back into its parent.
        local dot=math.clamp(previous.LookVector:Dot(look),-1,1)
        local limit=math.rad(80)
        if dot<math.cos(limit)then
            local bend=look-previous.LookVector*dot
            if bend.Magnitude<.001 then bend=previous.RightVector end
            look=previous.LookVector*math.cos(limit)+bend.Unit*math.sin(limit)
        end
        endpoint=anchor-look*spacing
        up=projected(up or previous.UpVector,look)or projected(previous.UpVector,look)or Vector3.yAxis
        local candidate=surfaceFrame((anchor+endpoint)*.5,look,up)
        if previousBody[i]and dt>0 then
            local blended=previousBody[i]:Lerp(candidate,1-math.exp(-bodyResponse*dt))
            look=blended.LookVector;up=blended.UpVector
            endpoint=anchor-look*spacing
        end
        frames[i]=surfaceFrame((anchor+endpoint)*.5,look,up)
        anchor=endpoint
    end
    previousBody=frames
    return frames
end
local function recordPath()
    local position=headFrame.Position
    local first=path[1]
    if not first or(position-first.position).Magnitude>.05 then
        table.insert(path,1,{position=position,up=headFrame.UpVector})
    else first.up=headFrame.UpVector end
    local length=0
    for i=2,#path do
        length+=(path[i].position-path[i-1].position).Magnitude
        if length>segments*spacing*3 then
            for j=#path,i+1,-1 do path[j]=nil end
            break
        end
    end
end
local function legDirection(frame,side,sweep)
    local angle=math.rad(legAngle+(sweep or 0))
    return frame.RightVector*side*math.cos(angle)+frame.LookVector*math.sin(angle)
end
local function legFrame(a,b,up,outward)
    local axis=(b-a).Unit
    local planeNormal=outward:Cross(up).Unit
    -- Keep ladder roll in the segment's own plane, including near-vertical legs.
    return CFrame.lookAt((a+b)*.5,b,planeNormal:Cross(axis).Unit)
end
local function solveLeg(hip,foot,outward,up)
    local delta=foot-hip
    local reach=math.clamp(delta.Magnitude,.01,ladderLength*1.98)
    local axis=delta.Magnitude>.001 and delta.Unit or -up
    local tip=hip+axis*reach
    local bend=projected(outward,axis)or projected(up,axis)or Vector3.xAxis
    local knee=(hip+tip)*.5+bend*math.sqrt(math.max(0,ladderLength^2-(reach*.5)^2))
    return knee,tip
end
local function advance(dt,p)
    local move=moveInput()
    local nextContact=contact
    local nextNormal=supportNormal
    local look=forward
    if transition then
        nextContact=transition.contact;nextNormal=transition.normal;look=transition.look
    elseif move.Magnitude>.01 then
        local direction=move.Unit
        local side=direction:Cross(supportNormal).Unit
        local candidate=contact+direction*speed*dt
        local wall=climb and surfaceProbe(contact+supportNormal*height,direction*(height+speed*dt),p,side)
        local wallPart=wall and wall.Instance
        local tallWall=not wallPart or not wallPart:IsA("BasePart")or wallPart.Size.Y>=12
        if wall and tallWall and wall.Normal:Dot(supportNormal)<.65 then
            nextContact=wall.Position;nextNormal=wall.Normal
            look=projected(direction,nextNormal)or projected(supportNormal,nextNormal)or forward
        else
            local support=surfaceProbe(candidate+supportNormal*(height+4),-supportNormal*(height+12),p,side)
            if not support and climb then
                support=surfaceProbe(candidate+direction*2-supportNormal*.3,-direction*(height+14),p,side)
            end
            if support and(climb or support.Normal.Y>.55)then
                nextContact=support.Position;nextNormal=support.Normal
                if support.Normal:Dot(supportNormal)>.94 then
                    nextNormal=supportNormal
                    local bump=(support.Position-candidate):Dot(supportNormal)
                    if math.abs(bump)<=2.5 then nextContact=candidate end
                end
                look=projected(direction,nextNormal)or forward
            end
        end
    end
    if wallSettings.enabled and nextNormal:Dot(supportNormal)<.65 then wallSettings.previous=supportNormal;wallSettings.changedAt=distance end
    supportNormal=nextNormal
    -- Keep normal changes stable at floor/wall/ledge transitions.
    local response=math.max(turnResponse,speed/(spacing*2))
    normal=normal:Lerp(nextNormal,1-math.exp(-response*dt))
    if normal.Magnitude<.01 then normal=nextNormal end;normal=normal.Unit
    contact=nextContact
    local previous=headFrame.Position
    local position=contact+supportNormal*height
    local delta=position-previous
    local travel=speed*dt
    if delta.Magnitude>travel+.001 and travel>0 then
        transition={contact=contact,normal=supportNormal,look=look}
        position=previous+delta.Unit*travel
    else transition=nil end
    local desired=surfaceFrame(position,look,normal)
    headFrame=surfaceFrame(desired.Position,headFrame.LookVector:Lerp(desired.LookVector,1-math.exp(-response*dt)),normal)
    forward=headFrame.LookVector
    local advanced=(headFrame.Position-previous).Magnitude
    distance+=advanced
    recordPath()
    return advanced
end
local function update(dt)
    assert(root and root.Parent and LocalPlayer.Character==character,"Character changed. Retry Centipede.")
    if buildingAtHome then return end
    antennaSettings.upperTime+=dt*antennaSettings.upperSpeed;antennaSettings.lowerTime+=dt*antennaSettings.lowerSpeed
    if height~=targetHeight then
        local newHeight=height+(targetHeight-height)*(1-math.exp(-12*dt))
        if math.abs(targetHeight-newHeight)<.02 then newHeight=targetHeight end
        local delta=newHeight-height;height=newHeight
        headFrame=surfaceFrame(headFrame.Position+supportNormal*delta,headFrame.LookVector,headFrame.UpVector)
        for _,point in ipairs(path)do point.position+=point.up*delta end
        for i,frame in ipairs(previousBody)do previousBody[i]=surfaceFrame(frame.Position+frame.UpVector*delta,frame.LookVector,frame.UpVector)end
    end
    hum.Jump=false
    local p=params()
    -- Bounded travel steps keep a 500-stud/s controller from skipping walls.
    local steps=math.max(1,math.ceil(speed*dt/2))
    local advanced=0
    for _=1,steps do advanced+=advance(dt/steps,p)end
    root.CFrame=headFrame;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    local body=bodyFrames(dt)
    local cycle=distance/math.max(1,stride*3)
    local moving=advanced>.001 and dt>0
    gaitMotion+=( (moving and 1 or 0)-gaitMotion)*(1-math.exp(-16*dt))
    for _,leg in ipairs(legs)do
        local frame=body[leg.index]
        local hip=frame.Position+frame.RightVector*leg.side*4+frame.UpVector*legHeight
        local phase=(cycle-(leg.index-1)/waveSpacing+(leg.side>0 and .5 or 0))%1
        local swing=math.clamp(stepTime,.1,.6)
        local lift=phase<swing and math.sin(math.pi*phase/swing)*stepHeight*gaitMotion or 0
        local sweep=math.sin(phase*math.pi*2)*gaitSweep*gaitMotion
        local outward=legDirection(frame,leg.side,sweep)
        local drop=height+legHeight-lift
        if mode=="Mini"then
            drop=math.clamp(drop,-ladderLength*.85,ladderLength*.95)
            local reach=math.sqrt(math.max(.01,ladderLength^2-drop^2))
            local tip=hip+outward*reach-frame.UpVector*drop
            leg.upper.part.CFrame=legFrame(hip,tip,frame.UpVector,outward)
        else
            local reach=ladderLength*1.6*math.cos(math.rad(kneeAngle))
            local foot=hip+outward*reach-frame.UpVector*drop
            local knee,tip=solveLeg(hip,foot,outward+frame.UpVector*.4,frame.UpVector)
            leg.upper.part.CFrame=legFrame(hip,knee,frame.UpVector,outward)
            leg.lower.part.CFrame=legFrame(knee,tip,frame.UpVector,outward)
        end
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="body"then slot.part.CFrame=body[slot.index]
        elseif slot.kind=="antenna"then
            local frame=body[slot.rear and segments or 1]
            local base,tip
            if slot.rear then
                base=frame:PointToWorldSpace(Vector3.new(slot.side*3,1,5))
                tip=frame:PointToWorldSpace(Vector3.new(slot.side*(8+math.sin(distance*.1)*.7),antennaLift,5+ladderLength*.85))
            elseif slot.lower then
                local phase=antennaSettings.lowerTime+slot.side*.8
                local pitch=math.rad(antennaSettings.lowerAngle)+math.sin(phase*.9)*.02
                local direction=Vector3.new(slot.side*(.14+math.sin(phase)*.025),math.tan(math.clamp(pitch,math.rad(-70),math.rad(75))),-1).Unit
                base=frame:PointToWorldSpace(Vector3.new(slot.side*math.min(antennaSettings.lowerSpread,math.max(.5,bodyHalfWidth-.4)),bodyHalfThickness*.6,-bodyHalfDepth*.85))
                tip=base+frame:VectorToWorldSpace(direction)*ladderLength
            else
                local phase=antennaSettings.upperTime+slot.side*1.1
                local yaw=.40+math.sin(phase)*.07
                local pitch=math.rad(antennaSettings.upperAngle)+(frontAntennaHeight-4)*.025+math.sin(phase*.83+.9)*.07
                local vertical=math.tan(math.clamp(pitch,math.rad(-70),math.rad(75)))*math.sqrt(yaw*yaw+.9*.9)
                local direction=Vector3.new(slot.side*yaw,vertical,-.9).Unit
                local spread=math.min(frontAntennaSpread,math.max(.5,bodyHalfWidth-.4))
                base=frame:PointToWorldSpace(Vector3.new(slot.side*spread,bodyHalfThickness*.8,-bodyHalfDepth*.85))
                tip=base+frame:VectorToWorldSpace(direction)*ladderLength
            end
            slot.part.CFrame=segmentFrame(base,tip,frame.UpVector)
        end
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="sparkler"then slot.part.CFrame=slot.antenna.part.CFrame*CFrame.new(0,0,-ladderLength*.5)end
    end
    ctx:followSlots(slots,dt)
end
local function add(kind,name,extra)
    local slot=extra or{};slot.kind=kind;slot.name=name;slot.part=newRigTarget(ctx,"FunalityCentipede"..kind);slot.building=true
    table.insert(slots,slot);return slot
end
local function alignLadder(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local axes={{axis=bounds.RightVector,size=size.X},{axis=bounds.UpVector,size=size.Y},{axis=bounds.LookVector,size=size.Z}}
    table.sort(axes,function(a,b)return a.size<b.size end)
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+axes[3].axis,axes[1].axis))
    ladderLength=axes[3].size
end
local function alignBody(self,toy,part,attachment)
    alignToyPanel(self,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local panel=part.CFrame*attachment.CFrame
    local axes={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
    local function halfExtent(direction)
        local total=0
        for _,axis in ipairs(axes)do total+=math.abs(axis:Dot(direction))end
        return total*.5
    end
    bodyHalfWidth=halfExtent(panel.RightVector)
    bodyHalfDepth=halfExtent(panel.LookVector)
    bodyHalfThickness=halfExtent(panel.UpVector)
end
ctx.prepareToy=function(toy)
    local function prepare(part)if part:IsA("BasePart")then ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false);ctx:property(part,"Massless",true)end end
    for _,part in ipairs(toy:GetDescendants())do prepare(part)end
    ctx:listen(toy.DescendantAdded,prepare)
end
-- Repairs use the same house inventory without moving the walking body there.
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local sparkler=name=="FireworkSparkler"
    local home=(self.ready or sparkler)and root and root.CFrame
    local args=table.pack(...)
    local wasPlot,wasInventory=self.needsPlot,self.inventoryMode
    if home and(self.needsPlot or sparkler)then buildingAtHome=true end
    local ok,toy,part=pcall(function()
        if sparkler then
            self.needsPlot=false;self.inventoryMode="outside"
            local plot=findOwnedPlot()
            if plot and root and insidePlot(plot,root)then
                local spawn=Workspace:FindFirstChild("SpawnLocation")
                assert(spawn and spawn:IsA("BasePart"),"SpawnLocation is unavailable for outdoor sparkler spawning.")
                root.CFrame=spawn.CFrame*CFrame.new(0,5,0);root.AssemblyLinearVelocity=Vector3.zero
                task.wait(.2);self:check(gen)
            end
            self:leavePlot(gen)
            self:waitToyCapacity(name,gen)
            self:checkToyCapacity(name,math.max(1,antennaSettings.sparklerRemaining))
        end
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if self.generation==gen then self.needsPlot=wasPlot;self.inventoryMode=wasInventory end
    if sparkler and ok then antennaSettings.sparklerRemaining=math.max(0,antennaSettings.sparklerRemaining-1)end
    if home and self:active(gen)and root and root.Parent and LocalPlayer.Character==character then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    buildingAtHome=false
    if not ok then error(toy,0)end
    return toy,part
end
ctx.onStop=function()
    if hum and hum.Parent then pcall(function()hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,jumpWasEnabled)end);hum.Jump=false end
    if root and root.Parent and character==LocalPlayer.Character and contact then
        local p=params();local floor=probe(root.Position+Vector3.new(0,3,0),Vector3.new(0,-100,0),p)
        if floor and floor.Normal.Y>.55 then root.CFrame=CFrame.new(floor.Position+Vector3.new(0,3,0))*CFrame.Angles(0,select(2,root.CFrame:ToEulerAnglesYXZ()),0)end
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    table.clear(slots);table.clear(legs);table.clear(path)
    table.clear(previousBody)
    root=nil;hum=nil;character=nil;contact=nil;supportNormal=nil;headFrame=nil;transition=nil;distance=0
    ctx.ready=false;buildingAtHome=false
    gaitMotion=0;antennaSettings.upperTime=0;antennaSettings.lowerTime=0;ctx.inventoryMode=nil
    wallSettings.previous=nil;wallSettings.changedAt=nil;antennaSettings.sparklerRemaining=0
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"or other.title=="UFO"or other.title=="Realistic Cat"then other:stop();other:sync(false)end
    end
    root=characterRoot();character=LocalPlayer.Character;hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum,"Character is not ready.")
    local ok,enabled=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end);jumpWasEnabled=not ok or enabled
    ctx.inventoryMode=nil;ctx.needsPlot=needsHouse()
    if ctx.needsPlot then ctx:ensurePlot(gen)end
    height=targetHeight
    local hit=startingSurface(gen)
    ctx:property(hum,"PlatformStand",true);ctx:property(hum,"AutoRotate",false)
    ctx:property(hum,"JumpPower",0);ctx:property(hum,"JumpHeight",0);hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    for _,part in ipairs(character:GetDescendants())do if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end end
    contact=hit.Position;normal=hit.Normal;forward=projected(root.CFrame.LookVector,normal)or Vector3.new(0,0,-1)
    supportNormal=normal
    headFrame=surfaceFrame(contact+normal*height,forward,normal)
    for i=1,segments*2+2 do table.insert(path,{position=headFrame.Position-headFrame.LookVector*((i-1)*spacing),up=normal})end
    for i=1,segments do
        add("body","PalletLightBrown",{index=i})
        if(i-1)%legInterval==0 then
            for _,side in ipairs({-1,1})do
                local leg={index=i,side=side}
                leg.upper=add("upper","LadderLightBrown")
                if mode=="Big"then leg.lower=add("lower","LadderLightBrown")end
                table.insert(legs,leg)
            end
        end
    end
    add("antenna","LadderLightBrown",{side=-1});add("antenna","LadderLightBrown",{side=1})
    add("antenna","LadderLightBrown",{side=-1,lower=true});add("antenna","LadderLightBrown",{side=1,lower=true})
    if rearAntennae then add("antenna","LadderLightBrown",{side=-1,rear=true});add("antenna","LadderLightBrown",{side=1,rear=true})end
    local antennaSlots=table.clone(slots)
    for _,antenna in ipairs(antennaSlots)do
        if antenna.kind=="antenna"and((antenna.rear and antennaSettings.rearFireworks)or(not antenna.rear and not antenna.lower and antennaSettings.upperFireworks))then
            add("sparkler","FireworkSparkler",{antenna=antenna});antennaSettings.sparklerRemaining+=1
        end
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.kind=="body"and alignBody or(slot.name=="FireworkSparkler"and alignToyLength or alignLadder));slot.building=false
    end
    ctx.ready=true
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Centipede","Enable or Retry to rebuild the body.")end
end
local function restartEffects()
    if not(ctx.enabled or ctx.working)then return end
    ctx:stop();ctx:sync(false)
    local gen=ctx.generation
    task.defer(function()
        if not Unloaded and ctx.generation==gen then ctx:start(ctx.builder);ctx:sync(true)end
    end)
end
local function setBodyHeight(value)
    local v=tonumber(value)
    if not v or v~=v or math.abs(v)==math.huge then return end
    v=math.clamp(v,3,40)
    targetHeight=v
    if not headFrame then height=v end
end
main:AddDropdown({Name="Centipede mode",Values={"Mini","Big"},Default="Mini",Multi=false,Callback=function(v)
    if(v=="Mini"or v=="Big")and v~=mode then mode=v;rebuild()end
end})
local function slider(...)return sectionSlider(options,...)end
slider("Centipede segments",3,32,24,function(v)v=math.floor(v);if v~=segments then segments=v;rebuild()end end)
slider("Centipede segment spacing",3,14,3.5,function(v)if v~=spacing then spacing=v;rebuild()end end,1)
slider("Centipede leg interval",1,3,2,function(v)v=math.floor(v);if v~=legInterval then legInterval=v;rebuild()end end)
slider("Centipede speed",40,500,80,function(v)speed=math.clamp(v,40,500)end)
local bodyHeightControl=slider("Centipede height",3,40,8,setBodyHeight,1)
options:AddTextbox({Name="Centipede body height (studs)",Numeric=true,Placeholder="3-40 studs",Default="",Persist=false,Finished=true,Callback=function(v)
    local value=tonumber(v)
    if value and value==value and math.abs(value)<math.huge then bodyHeightControl:SetValue(math.clamp(value,3,40))end
end})
slider("Centipede leg height",-8,8,-.5,function(v)legHeight=v end,1)
slider("Centipede leg angle",-70,70,0,function(v)legAngle=v end)
slider("Centipede knee angle",-60,80,22,function(v)kneeAngle=v end)
slider("Centipede gait sweep",0,25,12,function(v)gaitSweep=v end,1)
slider("Centipede wave spacing",2,12,6,function(v)waveSpacing=v end,1)
sectionSlider(rearOptions,"Centipede antenna lift",0,12,2,function(v)antennaLift=v end,1)
sectionSlider(upperOptions,"Centipede front antenna height",0,12,4,function(v)frontAntennaHeight=v end,1)
sectionSlider(upperOptions,"Centipede upper antenna angle",-45,70,29,function(v)antennaSettings.upperAngle=v end,1)
sectionSlider(upperOptions,"Centipede front antenna spread",.5,12,5,function(v)frontAntennaSpread=v end,1)
sectionSlider(upperOptions,"Centipede upper antenna speed",0,6,1.7,function(v)antennaSettings.upperSpeed=v end,2)
upperOptions:AddToggle({Name="Centipede upper FireworkSparkler",Default=false,Callback=function(v)if v~=antennaSettings.upperFireworks then antennaSettings.upperFireworks=v;restartEffects()end end})
sectionSlider(lowerOptions,"Centipede lower antenna angle",-45,70,1,function(v)antennaSettings.lowerAngle=v end,1)
sectionSlider(lowerOptions,"Centipede lower antenna spread",.3,5,1.7,function(v)antennaSettings.lowerSpread=v end,1)
sectionSlider(lowerOptions,"Centipede lower antenna speed",0,6,1.35,function(v)antennaSettings.lowerSpeed=v end,2)
rearOptions:AddToggle({Name="Centipede rear FireworkSparkler",Default=false,Callback=function(v)if v~=antennaSettings.rearFireworks then antennaSettings.rearFireworks=v;restartEffects()end end})
rearOptions:AddToggle({Name="Centipede rear antennae",Default=true,Callback=function(v)if v~=rearAntennae then rearAntennae=v;rebuild()end end})
slider("Centipede turn response",3,20,6,function(v)turnResponse=v end,1)
slider("Centipede body response",3,25,18,function(v)bodyResponse=v end,1)
slider("Centipede step time",.1,.6,.4,function(v)stepTime=v end,2)
slider("Centipede step lift",0,20,3,function(v)stepHeight=v end,1)
options:AddToggle({Name="Centipede wall climbing",Default=true,Callback=function(v)climb=v end})
options:AddToggle({Name="Fix wall",Default=true,Callback=function(v)wallSettings.enabled=v;wallSettings.previous=nil;wallSettings.changedAt=nil end})
main:AddParagraph({Name="Movement",Content="Default: 24-section Mini, 12 leg pairs, two front antenna pairs and rear antennae; builds in a house. Upper/lower sections independently set antenna angle, spread and motion speed (0 freezes that pair). Upper/rear FireworkSparkler toggles mount two sparklers per pair and rebuild an active Centipede automatically. Each sparkler needs 20 inventory points and spawns outdoors. Fix wall stabilizes wall direction, ignores brief reverse surface hits and checks beside seams; on vertical walls W climbs and S descends. Close the menu for movement. Toys and small bumps are ignored. Jump is disabled; Stop restores normal movement."})
end
initializeCentipede()
end

if FunalityBoot then FunalityBoot:stage("Mech Suit")end
do
local MechPartsOrdem,MechPiece,MechPartsFull,MakeMechTestLimb,MechPartsTest,MechBox,MechPartsR6,MechTestMode,MechBigMode,MechParts,MakeMechLimb,MechWallPiece,MechHead,MakeMechR6,MechR6Idle,MechLayout,MechBuildLayout,MechScale,MechRootOffset,MechOffsets,MechLayouts,MechJoints
MechPartsOrdem = {
	"Torso",
	"Head",
	"Right Arm",
	"Left Arm",
	"Right Leg",
	"Left Leg"
}
MechPiece = function(p464, p465)
	local t68 = {
		ToyName = "PalletLightBrown",
		Attach0C = CFrame.new(0, 0, 0),
		Attach1C = p464,
		PartName = "SoundPart"
	}

	if p465 then
		for k, v in pairs(p465) do
			t68[k] = v
		end
	end

	return t68
end

do
	MakeMechLimb = function(p466, p467)
		local cFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))

		return {
			MechPiece(CFrame.new(11.35, 0, 0), {
				Main = true,
				AttachName = p466,
				AttachCFrame = cFrame,
				LimbOffset = p467
			}),
			MechPiece(CFrame.new(11.35, 0, 0)),
			MechPiece(CFrame.new(0, 10.5, 0)),
			MechPiece(CFrame.new(-11.35, 0, 0)),
			MechPiece(CFrame.new(-11.35, 0, 0)),
			MechPiece(CFrame.new(0, -5, -5) * cFrame),
			MechPiece(CFrame.new(0, 0, 11.35)),
			MechPiece(CFrame.new(0, 0, 11.35)),
			MechPiece(CFrame.new(0, -10.5, 0)),
			MechPiece(CFrame.new(0, 0, -11.35)),
			MechPiece(CFrame.new(0, 0, -11.35)),
			MechPiece(nil)
		}
	end
end

MechPartsFull = {
	Torso = {
		MechPiece(CFrame.new(0, 0, 11.35), {
			Main = true,
			AttachName = "NeckAttachment",
			AttachCFrame = CFrame.new(0, 36, 0) * CFrame.Angles(0, math.rad(90), math.rad(-90)),
			LimbOffset = Vector3.new(0, 36, 0),
			Scale = 17,
			SubAttachs = { {
				Name = "Beringela",
				CF = CFrame.new(2, 5, 0) * CFrame.Angles(math.rad(-90), 0, math.rad(90))
			} }
		}),
		MechPiece(CFrame.new(0, 0, -22.7), {
			Attach2C = {
				Name = "Right Leg",
				CF = CFrame.new(11.35, -10.5, 0)
			}
		}),
		MechPiece(CFrame.new(-11.35, 0, 0), {
			Attach2C = {
				Name = "Left Leg",
				CF = CFrame.new(11.35, -10.5, 0)
			}
		}),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, -11.35), {
			Attach2C = {
				Name = "Right Arm",
				CF = CFrame.new(0, -10.5, 11.35)
			}
		}),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, -10.5, 0), {
			Attach2C = {
				Name = "Left Arm",
				CF = CFrame.new(0, -10.5, -11.35)
			}
		}),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 5, 5) * CFrame.Angles(0, math.rad(90), math.rad(-90))),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 0, -11.35)),
		MechPiece(CFrame.new(0, 33.5, 0)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, 0, 11.35)),
		MechPiece(CFrame.new(0, -5, -29) * CFrame.Angles(0, math.rad(270), math.rad(-90))),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(11.35, 0, 0)),
		MechPiece(CFrame.new(0, 35, 0)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(CFrame.new(-11.35, 0, 0)),
		MechPiece(nil)
	},
	["Right Arm"] = MakeMechLimb("RightShoulderAttachment", Vector3.new(22, 59, 0)),
	["Left Arm"] = MakeMechLimb("LeftShoulderAttachment", Vector3.new(-22, 59, 0)),
	["Left Leg"] = MakeMechLimb("LeftFootAttachment", Vector3.new(-11, 27, 0)),
	["Right Leg"] = MakeMechLimb("RightFootAttachment", Vector3.new(11, 27, 0))
}
MakeMechTestLimb = function(p468)
	return {
		MechPiece(CFrame.new(11.35, 0, 0), {
			Main = true,
			AttachName = p468,
			AttachCFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))
		}),
		MechPiece(nil)
	}
end
MechPartsTest = {
	Torso = {
		MechPiece(CFrame.new(0, 0, 11.35), {
			Main = true,
			AttachName = "NeckAttachment",
			AttachCFrame = CFrame.Angles(0, math.rad(90), math.rad(-90)),
			LimbOffset = Vector3.new(-5.675, 25, 0),
			Scale = 11.35,
			Attach2C = {
				Name = "Left Leg",
				CF = CFrame.new(11.35, 0, 0)
			}
		}),
		MechPiece(CFrame.new(-11.35, 0, 0), {
			Attach2C = {
				Name = "Right Leg",
				CF = CFrame.new(11.35, 0, 0)
			}
		}),
		MechPiece(CFrame.new(0, 0, -11.35), {
			Attach2C = {
				Name = "Right Arm",
				CF = CFrame.new(0, 0, 11.35)
			}
		}),
		MechPiece(nil, {
			Attach2C = {
				Name = "Left Arm",
				CF = CFrame.new(0, 0, -11.35)
			}
		})
	},
	["Right Arm"] = MakeMechTestLimb("RightShoulderAttachment"),
	["Left Arm"] = MakeMechTestLimb("LeftShoulderAttachment"),
	["Left Leg"] = MakeMechTestLimb("LeftFootAttachment"),
	["Right Leg"] = MakeMechTestLimb("RightFootAttachment")
}

do
	MechWallPiece = function(p469)
		return {
			ToyName = "PalletLightBrown",
			Attach0C = CFrame.new(0, 0, 0),
			PartName = "SoundPart",
			CF = p469
		}
	end
end

MechBox = function(p470, p471, p472)
	local cFrame = CFrame.Angles(0, math.rad(90), math.rad(-90))
	local v1742 = cFrame * cFrame
	local v1743 = p471 * 11.35 / 2
	local t69 = {}

	for i = 1, p472 do
		local v1746 = p470.Y + (p472 / 2 - i + 0.5) * 11.35

		for i2 = 1, p471 do
			local v1748 = p470.X + (i2 - p471 / 2 - 0.5) * 11.35

			table.insert(t69, MechWallPiece(CFrame.new(v1748, v1746, p470.Z - 5.25) * cFrame))
			table.insert(t69, MechWallPiece(CFrame.new(v1748, v1746, p470.Z + 5.25) * cFrame))
		end

		table.insert(t69, MechWallPiece(CFrame.new(p470.X - v1743 + 0.6, v1746, p470.Z) * v1742))
		table.insert(t69, MechWallPiece(CFrame.new(p470.X + v1743 - 0.6, v1746, p470.Z) * v1742))
	end

	return t69
end

do
	MechHead = function(p473, p474)
		local v1749 = MechBox(p473, p474, p474)
		local v1750 = p473.Y + p474 * 11.35 / 2 + 0.6

		for i = 1, p474 do
			table.insert(v1749, MechWallPiece(CFrame.new(p473.X + (i - p474 / 2 - 0.5) * 11.35, v1750, p473.Z)))
		end

		return v1749
	end
end

do
	MakeMechR6 = function()
		local t70 = {
			Torso = MechBox(Vector3.new(0, 0, 0), 2, 2),
			Head = MechHead(Vector3.new(0, 17.025, 0), 1),
			["Right Arm"] = MechBox(Vector3.new(17.025, 0, 0), 1, 2),
			["Left Arm"] = MechBox(Vector3.new(-17.025, 0, 0), 1, 2),
			["Right Leg"] = MechBox(Vector3.new(5.675, -22.7, 0), 1, 2),
			["Left Leg"] = MechBox(Vector3.new(-5.675, -22.7, 0), 1, 2)
		}
		local v1753 = t70.Torso[1]

		v1753.Scale = 11.35
		v1753.RootOffset = Vector3.new(0, 31.049999999999997, 0)

		return t70
	end
end

MechPartsR6 = MakeMechR6()
MechPartsFull.Head = MechHead(Vector3.new(0, 77, 5.25), 2)
MechPartsTest.Head = { MechWallPiece(CFrame.new(0, 47.7, 0) * CFrame.Angles(0, math.rad(90), math.rad(-90))) }
MechTestMode = false
MechBigMode = false
MechParts = MechPartsR6
MechR6Idle = {
	Torso = CFrame.new(0, 0, 0),
	Head = CFrame.new(0, 1.5, 0),
	["Right Arm"] = CFrame.new(1.5, 0, 0),
	["Left Arm"] = CFrame.new(-1.5, 0, 0),
	["Right Leg"] = CFrame.new(0.5, -2, 0),
	["Left Leg"] = CFrame.new(-0.5, -2, 0)
}
do
	MechLayout = function(p486)
		local t71 = {}
		local cFrame = CFrame.new()

		for i in ipairs(p486) do
			if i > 1 then
				local v1765 = p486[i - 1]

				cFrame = cFrame * v1765.Attach0C:Inverse() * (v1765.Attach1C or CFrame.new())
			end

			t71[i] = cFrame
		end

		return t71
	end
end

MechBuildLayout = function()
	local v1766 = MechParts.Torso[1]

	if v1766.CF then
		MechScale = v1766.Scale
		MechRootOffset = v1766.RootOffset
		MechOffsets = {}

		for k, v in pairs(MechParts) do
			local v1769 = MechR6Idle[k]
			local v1770 = CFrame.new(v1769.Position * MechScale) * v1769.Rotation

			MechOffsets[k] = {}

			for i, v2 in ipairs(v) do
				MechOffsets[k][i] = v1770:Inverse() * v2.CF
			end
		end

		return
	end

	MechLayouts = {}
	MechJoints = {}

	for k, v in pairs(MechParts) do
		MechLayouts[k] = MechLayout(v)
	end

	for i, v in ipairs(MechParts.Torso) do
		local Attach2C = v.Attach2C

		if Attach2C then
			MechJoints[Attach2C.Name] = MechLayouts.Torso[i] * v.Attach0C:Inverse() * Attach2C.CF
		end
	end

	local v1778 = MechParts.Torso[1]
	local t72 = {
		Torso = CFrame.new(v1778.LimbOffset) * v1778.AttachCFrame.Rotation
	}

	for k, v in pairs(MechJoints) do
		t72[k] = CFrame.new((t72.Torso * v).Position) * MechParts[k][1].AttachCFrame.Rotation
	end

	local t73 = {}

	for k, v in pairs(MechParts) do
		t73[k] = {}

		for i, v2 in ipairs(v) do
			t73[k][i] = v2.CF or t72[k] * MechLayouts[k][i] * v2.Attach0C:Inverse()
		end
	end

	local vector3 = Vector3.zero

	for _, v in ipairs(t73.Torso) do
		vector3 += v.Position
	end

	MechScale = v1778.Scale or 17
	MechRootOffset = vector3 / #t73.Torso
	MechOffsets = {}

	for k, v in pairs(t73) do
		local v1792 = MechR6Idle[k]
		local v1793 = CFrame.new(MechRootOffset) * CFrame.new(v1792.Position * MechScale) * v1792.Rotation

		MechOffsets[k] = {}

		for i, v2 in ipairs(v) do
			MechOffsets[k][i] = v1793:Inverse() * v2
		end
	end
end
local mechTab=Window:DrawTab({Name="Mech Suit",Icon="bot"})
local main=mechTab:AddSection({Name="Mech Suit",Position="left"})
local options=mechTab:AddSection({Name="Model",Position="right"})
local ctx=Rig.new("Mech Suit",main)
local chosen="Small (13 pallets)"
local models={["Small (13 pallets)"]=MechPartsTest,["R6"]=MechPartsR6,["Big (92 pallets)"]=MechPartsFull}
local function countParts(spec)
    local count=0
    for _,pieces in pairs(spec)do count+=#pieces end
    return count
end
local counts=options:AddLabel("Required pallets: "..countParts(models[chosen]))
local MechBackOffset=20
local MechTargets={}
local function bodyFrames(character,root)
    local hum=character:FindFirstChildOfClass("Humanoid")
    local origin=root.CFrame*CFrame.new(0,(MechScale-1)*(hum and hum.HipHeight or 0),MechBackOffset)*CFrame.new(MechRootOffset)
    local frames={}
    local r15={Torso="UpperTorso",["Right Arm"]="RightUpperArm",["Left Arm"]="LeftUpperArm",["Right Leg"]="RightUpperLeg",["Left Leg"]="LeftUpperLeg"}
    for _,limb in ipairs(MechPartsOrdem)do
        local part=character:FindFirstChild(limb) or (r15[limb] and character:FindFirstChild(r15[limb]))
        if part then
            local relative=root.CFrame:ToObjectSpace(part.CFrame)
            frames[limb]=origin*CFrame.new(relative.Position*MechScale)*relative.Rotation
        elseif frames.Torso then
            local idle=MechR6Idle[limb]
            frames[limb]=frames.Torso*CFrame.new(idle.Position*MechScale)*idle.Rotation
        end
    end
    return frames
end
ctx.onStop=function()table.clear(MechTargets)end
ctx:bindToggle(main,function(gen)
    assert(characterRoot(),"Character is not ready.")
    ctx.needsPlot=chosen~="Small (13 pallets)"
    if ctx.needsPlot then
        for _,other in ipairs(FunControllers)do
            if other~=ctx and(other.title=="Spider Legs"or other.title=="Control All"or other.title=="Centipede")then other:stop();other:sync(false)end
        end
        ctx:ensurePlot(gen)
    end
    MechParts=models[chosen]
    MechBuildLayout()
    local total=countParts(MechParts)
    local elapsed=0
    local character=LocalPlayer.Character
    ctx:connect(function(dt)
        local root=characterRoot()
        if not root or LocalPlayer.Character~=character then error("Character changed.",0)end
        local frames=bodyFrames(character,root)
        elapsed+=dt
        for _,target in ipairs(MechTargets)do
            local part=target.part
            if not part.Parent or not target.toy.Parent then error("A mech pallet was removed.",0)end
            local frame=frames[target.limb]
            if not frame then error("The character limb is unavailable: "..target.limb,0)end
            local goal=frame*target.offset
            if goal.Y<Workspace.FallenPartsDestroyHeight+25 then error("Mech reached the map destruction boundary.",0)end
            local previous=target.last
            local centerOffset=part.CFrame:PointToObjectSpace(part.AssemblyCenterOfMass)
            part.CFrame=goal
            if previous and dt>0 then
                part.AssemblyLinearVelocity=(goal*centerOffset-previous*centerOffset)/dt
                local axis,angle=(goal.Rotation*previous.Rotation:Inverse()):ToAxisAngle()
                part.AssemblyAngularVelocity=axis*(angle/dt)
            else
                part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero
            end
            target.last=goal
            if elapsed>=1 and not isOwner(part)then askOwner(part)end
        end
        if elapsed>=1 then elapsed=0 end
    end)
    local built=0
    for _,limb in ipairs(MechPartsOrdem)do
        for i,spec in ipairs(MechParts[limb] or {})do
            ctx:check(gen)
            ctx:statusText("building "..(built+1).."/"..total)
            local toy,part=ctx:takeToy(spec.ToyName,gen)
            ctx:noCollision(toy)
            ctx:property(part,"Massless",true)
            ctx:property(part,"CanQuery",false)
            table.insert(MechTargets,{toy=toy,part=part,limb=limb,offset=MechOffsets[limb][i]})
            built+=1
        end
    end
end)
options:AddDropdown({Name="Model",Values={"Small (13 pallets)","R6","Big (92 pallets)"},Default=chosen,Multi=false,Callback=function(value)
    if not models[value]then return end
    if chosen~=value and ctx.enabled then ctx:stop();ctx:sync(false);notify("Mech Suit","Enable Mech Suit to build the selected model.")end
    chosen=value
    counts:Edit("Required pallets: "..countParts(models[value]))
end})
sectionSlider(options,"Distance behind character",0,80,20,function(value)MechBackOffset=value end)
main:AddParagraph({Name="Building",Content="R6 and Big automatically claim an empty house and enter it before spawning pallets. An already owned house is reused. The original pallet layouts follow your character animation. Missing toys are spawned through the game service."})
do
local section=mechTab:AddSection({Name="Animations",Position="right"})
local animationIds={
["Struggle"]="rbxassetid://7047322890",
["Faint"]="rbxassetid://181526230",
["Floor Faint"]="rbxassetid://181525546",
["Levitate"]="rbxassetid://313762630",
["Spinner"]="rbxassetid://188632011",
["Spin Dance"]="rbxassetid://429730430",
["Spin Dance 2"]="rbxassetid://186934910",
["Float Sit"]="rbxassetid://179224234",
["Scared"]="rbxassetid://180612465",
["Floating Head"]="rbxassetid://121572214",
["Crouch"]="rbxassetid://182724289",
["Moving Dance"]="rbxassetid://429703734",
["Bow Down"]="rbxassetid://204292303",
["Sword Slam"]="rbxassetid://204295235",
["Insane"]="rbxassetid://33796059",
["Mega Insane"]="rbxassetid://184574340",
["Sword Slice"]="rbxassetid://35978879",
["Loop Head"]="rbxassetid://35154961",
["Floor Crawl"]="rbxassetid://282574440",
["Dino Walk"]="rbxassetid://204328711",
["Weird Back"]="rbxassetid://215384594",
["Moon Dance"]="rbxassetid://45834924",
["Full Punch"]="rbxassetid://204062532",
["Full Swing"]="rbxassetid://218504594",
["Arm Turbine"]="rbxassetid://259438880",
["Barrel Roll"]="rbxassetid://136801964",
["Arm Detach"]="rbxassetid://33169583",
["Insane Arms"]="rbxassetid://27432691"
}
local names={}
for name in pairs(animationIds)do table.insert(names,name)end
table.sort(names)
local animationCtx=Rig.new("Animation",section)
local selected="Struggle"
local speed=1
local track
local function play(gen)
    animationCtx:check(gen)
    local character=LocalPlayer.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    assert(humanoid and humanoid.Health>0,"Character is not ready.")
    local animator=humanoid:FindFirstChildOfClass("Animator")
    assert(animator,"The character Animator is unavailable.")
    local animation=animationCtx:resource(Instance.new("Animation"))
    animation.AnimationId=animationIds[selected]
    track=animationCtx:resource(animator:LoadAnimation(animation))
    track.Priority=Enum.AnimationPriority.Action
    track.Looped=true;track:Play(.15);track:AdjustSpeed(speed)
end
animationCtx.onStop=function()
    if track then track:Stop(.15);track=nil end
end
animationCtx:bindToggle(section,play)
section:AddDropdown({Name="Animation to play",Values=names,Default=selected,Multi=false,Callback=function(value)
    if not animationIds[value]then return end
    selected=value
    if animationCtx.enabled then
        animationCtx:stop();animationCtx:start(play);animationCtx:sync(true)
    end
end})
sectionSlider(section,"Animation speed",0,100,1,function(value)
    speed=value
    if track then track:AdjustSpeed(value)end
end,1)
section:AddParagraph({Name="Character animation",Content="Plays on your character. Mech Suit copies the resulting limb poses automatically. Switching animations stops the previous track. Stop, respawn and Unload remove only this feature's animation."})
end
do
local section=mechTab:AddSection({Name="House Barrier",Position="left"})
local barrierCtx=Rig.new("House Barrier",section)
local home,originalCharacter
local result=section:AddLabel("Barrier: not checked")
barrierCtx.onStop=function()
    local root=characterRoot()
    if home and root and LocalPlayer.Character==originalCharacter then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
    end
    home=nil;originalCharacter=nil
end
barrierCtx:bindToggle(section,function(gen)
    if SharedState.BarrierDisabled then result:Edit("Barrier: disabled (verified for this character)");return end
    local root=characterRoot()
    assert(root,"Character is not ready.")
    originalCharacter=LocalPlayer.Character;home=root.CFrame
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"then other:stop();other:sync(false)end
    end
    barrierCtx:leavePlot(gen)
    local outside=root.CFrame
    barrierCtx.inventoryMode="outside"
    local waypoints=Workspace:FindFirstChild("Waypoints")
    local blue=waypoints and waypoints:FindFirstChild("BlueHouse")
    assert(blue and blue:IsA("BasePart"),"Waypoints.BlueHouse is unavailable.")
    result:Edit("Barrier: preparing hamburger")
    local food=barrierCtx:takeToy("FoodHamburger",gen,true,nil,true)
    local hold=food:WaitForChild("HoldPart",2)
    local remote=hold and hold:WaitForChild("HoldItemRemoteFunction",2)
    local rigid=hold and hold:WaitForChild("RigidConstraint",2)
    assert(remote and rigid,"Hamburger hold service is unavailable.")
    barrierCtx:check(gen)
    root.CFrame=blue.CFrame;root.AssemblyLinearVelocity=Vector3.zero
    local inPlot=LocalPlayer:FindFirstChild("InPlot")
    local deadline=os.clock()+3
    while inPlot and not inPlot.Value and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    barrierCtx:check(gen)
    assert(inPlot and inPlot.Value,"The server did not register entry into BlueHouse.")
    local failed
    task.spawn(function()
        if not barrierCtx:active(gen)then return end
        local ok,err=pcall(function()remote:InvokeServer(food,originalCharacter)end)
        if not ok then failed=tostring(err)end
    end)
    deadline=os.clock()+2
    while rigid.Parent and not rigid.Attachment1 and not failed and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    barrierCtx:check(gen)
    assert(not failed,failed)
    assert(rigid.Parent and rigid.Attachment1,"The server did not attach the hamburger.")
    deleteToy(food)
    task.wait(.5);barrierCtx:check(gen)
    root.CFrame=outside;root.AssemblyLinearVelocity=Vector3.zero
    deadline=os.clock()+3
    while inPlot.Value and os.clock()<deadline do barrierCtx:check(gen);task.wait(.05)end
    assert(not inPlot.Value,"Could not leave the house for the barrier check.")
    result:Edit("Barrier: verifying with Boombox")
    local probe=barrierCtx:takeToy("Boombox",gen,true,blue.CFrame,true)
    task.wait(2);barrierCtx:check(gen)
    assert(probe.Parent,"The barrier check failed: the house removed the test toy.")
    SharedState.BarrierDisabled=true
    deleteToy(probe)
    result:Edit("Barrier: disabled (test toy survived)")
    if home and LocalPlayer.Character==originalCharacter then root.CFrame=home end
    home=nil;originalCharacter=nil
end)
section:AddParagraph({Name="Operation",Content="Uses the attached script's FoodHamburger hold/delete sequence, then checks that a Boombox survives crossing into BlueHouse. Run before building a mech. Turning off or unloading cleans up the temporary toys and restores position; it cannot re-enable a barrier already disabled on the server."})
end

end

if FunalityBoot then FunalityBoot:stage("Coconut Forms")end
do
local tab=Window:DrawTab({Name="Coconut Forms",Icon="circle"})
local main=tab:AddSection({Name="Coconut Forms",Position="left"})
local options=tab:AddSection({Name="Appearance",Position="right"})
local ctx=Rig.new("Coconut Forms",main)
ctx.forceFresh=true
local selected={Cape=true}
local order={"Cape"}
local names={"Boobs","Ass","Penis","Wings","Cape","67"}
local shaftLength,shaftSpacing=5,.9
local layout={}
local capeMode="4x3"
local spacing=1.1
local transparency=.5
local numberSpacing=.4
local display="Show to Back"
local slots={}
local wingPhase,capePhase,capeSpeed=0,0,0
local wind=Vector3.zero
local points={
    {-1.75,1.65},{-.65,1.65},{-1.75,.55},{-1.75,-.55},{-.65,-.55},{-1.75,-1.65},{-.65,-1.65},
    {.5,1.65},{1.6,1.65},{2.7,1.65},{2.15,.55},{1.6,-.55},{1.05,-1.65},
}
local function countParts()
    table.clear(layout)
    local costs={Boobs=2,Ass=2,Penis=shaftLength+2,Wings=12,Cape=capeMode=="2x3"and 6 or 12,["67"]=13}
    for _,name in ipairs(order)do
        if selected[name]and costs[name]and #layout+costs[name]<=13 then
            for i=1,costs[name]do table.insert(layout,{form=name,index=i})end
        end
    end
    return #layout
end
local count=main:AddLabel("12/13 coconuts used")
local function update(dt)
    local root=characterRoot()
    if not root then return end
    local character=LocalPlayer.Character
    local torso=character:FindFirstChild("Torso")or character:FindFirstChild("UpperTorso")or root
    local humanoid=character:FindFirstChildOfClass("Humanoid")
    local origin=torso.CFrame
    local velocity=root.AssemblyLinearVelocity
    local flying=math.abs(velocity.Y)>10
    wingPhase+=dt*(flying and 7.5 or 1.4)
    local flap=flying and(-.08+math.sin(wingPhase)*.52+math.sin(wingPhase*2-.6)*.07)or(-.3+math.sin(wingPhase)*.06)
    local now=os.clock()
    local hasCape=false
    for _,spec in ipairs(layout)do if spec.form=="Cape"then hasCape=true;break end end
    if hasCape then
        if not flying and humanoid and humanoid.MoveDirection.Magnitude>.01 then
            local moving=humanoid.MoveDirection*humanoid.WalkSpeed
            velocity=velocity:Lerp(Vector3.new(moving.X,velocity.Y,moving.Z),.45)
        end
        local v=origin:VectorToObjectSpace(velocity)
        local horizontal=Vector3.new(v.X,0,v.Z).Magnitude
        local gust=math.sin(now*.72)+math.sin(now*1.31+.8)*.45
        local desired=Vector3.new(gust*.18,.08+math.sin(now*.58+1.4)*.06,.38+gust*.14)
            +Vector3.new(math.clamp(-v.X*.05,-2.25,2.25),
                math.clamp(horizontal*(flying and .045 or .018)-v.Y*.025+(flying and .55 or 0),-.9,flying and 2.8 or 1.3),
                math.clamp(-v.Z*.06+horizontal*.015+(flying and .8 or 0),-.15,flying and 5 or 3.5))
        capeSpeed+=(v.Magnitude-capeSpeed)*math.min(dt*8,1)
        capePhase+=dt*(2.2+math.min(capeSpeed*.055,5))
        wind=wind:Lerp(desired,math.min(dt*(flying and 12 or 10),1))
    end
    for _,slot in ipairs(slots)do
        local form,i=slot.form,slot.index
        local goal
        if form=="Boobs"then
            goal=origin*CFrame.new(i==1 and -.6 or .6,.5,-.9)
        elseif form=="Ass"then
            goal=origin*CFrame.new(i==1 and -.55 or .55,-1,.75)
        elseif form=="Penis"then
            if i<=2 then goal=origin*CFrame.new(i==1 and -.55 or .55,-1.2,-.8)
            else goal=origin*CFrame.new(0,-1.2,-.8-(i-2)*shaftSpacing)end
        elseif form=="Wings"then
            local side=i<=6 and -1 or 1
            local feather=(i-1)%6
            local distance=feather*spacing
            local ripple=math.sin(wingPhase-feather*(flying and .22 or .35))*(flying and .18 or .035)
            goal=origin*CFrame.new(0,.5,.55)*CFrame.Angles(flying and -.12 or 0,0,side*flap)
                *CFrame.new(side*(.55+distance),.05-distance/1.1*(flying and .1 or .16)+ripple,distance/1.1*.06+ripple*.35)
                *CFrame.Angles(ripple*.6,side*(flying and -.1 or -.18),side*(ripple*.8-.1))
        elseif form=="Cape"then
            local columns=capeMode=="2x3"and 2 or 4
            local column=(i-1)%columns-(columns-1)/2
            local row=math.floor((i-1)/columns)
            if row==0 then goal=origin*CFrame.new(column*1.3,.55,.55)*CFrame.Angles(.1,0,0)
            else
                local fraction=row/2
                local bend=wind*fraction
                local amplitude=.09+math.min(capeSpeed*.004,.28)+(flying and .1 or 0)
                local wave=(math.sin(capePhase-row*.9+column*.48)+math.sin(now*1.17+row*.55-column*.75)*.45)*amplitude*fraction
                goal=origin*CFrame.new(column*(1.3+row*.12)+bend.X,.55-row*1.65+bend.Y+wave*.28,
                    .55+fraction*.65+bend.Z+wave+math.abs(column)*.08*fraction)
                    *CFrame.Angles(.1+fraction*.18+math.clamp(-bend.Y*.16+wave*.3,-.65,.65),
                        math.clamp(column*wave*.08,-.18,.18),math.clamp(-bend.X*.14+column*wave*.06,-.5,.5))
            end
        else
            local sign=display=="Show to Front"and -1 or 1
            local xside=i<=7 and -1 or 1
            goal=origin*CFrame.new((points[i][1]+xside*numberSpacing*.5)*sign,points[i][2],.75)
        end
        slot.part.CFrame=goal
    end
end
ctx.prepareToy=function(toy,gen)
    ctx:detachHoldable(toy,gen)
    for _,part in ipairs(toy:GetDescendants())do
        if part:IsA("BasePart")then
            ctx:property(part,"CanQuery",false);ctx:property(part,"CanTouch",false)
            ctx:property(part,"LocalTransparencyModifier",transparency)
        end
    end
end
ctx.invalidSlot=function(slot)
    local hold=slot.toy and slot.toy:FindFirstChild("HoldPart",true)
    local rigid=hold and(hold:FindFirstChild("RigidConstraint",true)or hold:FindFirstChildWhichIsA("RigidConstraint",true))
        or(slot.toy and slot.toy:FindFirstChild("RigidConstraint",true))
    return rigid and rigid:IsA("RigidConstraint")and rigid.Attachment1~=nil
end
ctx.onStop=function()table.clear(slots);wind=Vector3.zero;capeSpeed=0 end
ctx:bindToggle(main,function(gen)
    assert(characterRoot(),"Character is not ready.")
    local total=countParts()
    assert(total>0,"Select at least one form that fits the 13-coconut limit.")
    for i=1,total do
        local part=ctx:resource(Instance.new("Part"))
        part.Name="FunalityCoconutTarget";part.Anchored=true;part.Transparency=1
        part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Parent=Workspace
        local att=Instance.new("Attachment",part);att.Name="Attachment"
        table.insert(slots,{part=part,form=layout[i].form,index=layout[i].index})
    end
    update(0)
    ctx:connect(update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,"FoodCoconut",gen)
    end
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working or ctx.queuedBuilder then ctx:stop();ctx:sync(false);notify("Coconut Forms","Enable Coconut Forms or use Retry Coconut Forms to rebuild.")end
    count:Edit(countParts().."/13 coconuts used")
end
main:AddDropdown({Name="Coconut form",Values=names,Default={"Cape"},Multi=true,Callback=function(value)
    local nextSelected,nextOrder={},{}
    if type(value)=="string"then nextSelected[value]=true;table.insert(nextOrder,value)
    elseif type(value)=="table"then
        for _,name in ipairs(value)do if type(name)=="string"and not nextSelected[name]then nextSelected[name]=true;table.insert(nextOrder,name)end end
        if #nextOrder==0 then
            for _,name in ipairs(names)do if value[name]then nextSelected[name]=true;table.insert(nextOrder,name)end end
        end
    end
    selected=nextSelected;order=nextOrder;rebuild()
end})
options:AddDropdown({Name="Cape layout",Values={"4x3","2x3"},Default="4x3",Multi=false,Callback=function(v)
    if v~=capeMode then capeMode=v;rebuild()end
end})
options:AddDropdown({Name="67 display",Values={"Show to Back","Show to Front"},Default="Show to Back",Multi=false,Callback=function(v)display=v end})
sectionSlider(options,"Coconut transparency",0,1,.5,function(v)
    transparency=v
    for _,entry in ipairs(ctx.toys)do
        for _,part in ipairs(entry.toy:GetDescendants())do
            if part:IsA("BasePart")then ctx:property(part,"LocalTransparencyModifier",v)end
        end
    end
end,2)
sectionSlider(options,"Coconut wing spacing",.5,3,1.1,function(v)spacing=v end,1)
sectionSlider(options,"67 spacing",0,3,.4,function(v)numberSpacing=v end,1)
sectionSlider(options,"Shaft length",1,11,5,function(v)shaftLength=math.floor(v);rebuild()end)
sectionSlider(options,"Shaft spacing",.2,2,.9,function(v)shaftSpacing=v end,1)
main:AddParagraph({Name="Forms",Content="Includes the six original coconut presets. Multiple forms can be combined within the original 13-coconut limit, in selection order. Free owned coconuts are attached directly; the hold/drop handshake is only used when necessary. Retry starts a fresh attempt after an error."})
end

if FunalityBoot then FunalityBoot:stage("Control All")end
do
local controlTab=Window:DrawTab({Name="Control All",Icon="users"})
local main=controlTab:AddSection({Name="Control All",Position="left"})
local options=controlTab:AddSection({Name="Actions",Position="right"})
local ctx=Rig.new("Control All",main)
local config={speed=16,mode="Speed",friends=false}
local friends={}
local home,blob,grab,release,detector,weld,humanoid,seat
local danceSlots={}
local cameraState
local function candidate(player)
    if player==LocalPlayer then return end
    if config.friends then
        if friends[player.UserId]==nil then
            local ok,value=pcall(function()return LocalPlayer:IsFriendsWith(player.UserId)end)
            friends[player.UserId]=ok and value or false
        end
        if friends[player.UserId]then return end
    end
    local character=player.Character
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health>0 then return character,hum,root end
end
local function teleport(frame)
    local root=characterRoot()
    if not root then return end
    if blob and blob.Parent and humanoid and humanoid.SeatPart==seat then
        blob:PivotTo(frame*root.CFrame:Inverse()*blob:GetPivot())
    else root.CFrame=frame end
end
local function acquire(player,gen)
    local character,hum,root=candidate(player)
    if not character then return false end
    if isOwner(root) then return true end
    local localRoot=characterRoot()
    if not localRoot or not blob or not blob.Parent then return false end
    local torso=character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso") or root
    if (torso.Position-localRoot.Position).Magnitude>=30 then
        local predicted=torso.Position+torso.AssemblyLinearVelocity*math.clamp(LocalPlayer:GetNetworkPing(),0,.5)
        teleport(CFrame.new(predicted)*CFrame.new(0,10,0))
        task.wait(.1)
        ctx:check(gen)
    end
    -- Same Blobman grab/release handshake used by BlobPOwner in the source.
    grab:FireServer(detector,root,weld)
    task.wait(.04)
    ctx:check(gen)
    release:FireServer(weld)
    task.wait(.04)
    return root.Parent and isOwner(root)
end
local function stopDance()
    for _,slot in pairs(danceSlots)do
        if slot.align and slot.align.Parent then slot.align.Enabled=false end
    end
    for object,values in pairs(ctx.properties)do
        local collision=values.CanCollide
        if collision then
            pcall(function()
                if object.Parent and object.CanCollide==collision.value then object.CanCollide=collision.old end
            end)
            values.CanCollide=nil
        end
    end
end
local function apply(player,character,hum,root,angle,index,count)
    ctx:property(hum,"WalkSpeed",config.speed)
    if root.AssemblyLinearVelocity.Magnitude>500 then root.AssemblyLinearVelocity=Vector3.zero end
    for _,part in ipairs(character:GetChildren())do
        if part:IsA("BasePart")then
            pcall(function()ctx:property(part,"CollisionGroup","a")end)
        end
    end
    if config.mode=="Loop Kill" then
        ctx:property(hum,"BreakJointsOnDeath",false)
        hum:ChangeState(Enum.HumanoidStateType.Dead)
    elseif config.mode=="House Prison" then
        root.CFrame=CFrame.new(265,-7,450)
        root.AssemblyLinearVelocity=Vector3.zero
    elseif config.mode=="Dance" then
        local slot=danceSlots[player]
        if not slot or slot.root~=root then
            if slot then
                if slot.align then slot.align:Destroy()end
                if slot.att then slot.att:Destroy()end
            end
            local att=ctx:resource(Instance.new("Attachment"));att.Parent=root
            local align=ctx:resource(Instance.new("AlignPosition"))
            align.Name="AirflowDanceAlign";align.Attachment0=att
            align.Mode=Enum.PositionAlignmentMode.OneAttachment
            align.ForceLimitMode=Enum.ForceLimitMode.PerAxis
            align.MaxAxesForce=Vector3.new(10000000,0,10000000)
            align.Responsiveness=50;align.Parent=root
            slot={root=root,att=att,align=align};danceSlots[player]=slot
        end
        for _,part in ipairs(character:GetDescendants())do
            if part:IsA("BasePart")then ctx:property(part,"CanCollide",false)end
        end
        local theta=index/math.max(count,1)*math.pi*2+angle
        slot.align.Position=home.Position+Vector3.new(math.cos(theta)*32,0,math.sin(theta)*32)
        slot.align.Enabled=true
    end
end
ctx.onStop=function()
    stopDance()
    table.clear(danceSlots)
    local camera=Workspace.CurrentCamera
    if camera and cameraState then
        camera.CameraType=cameraState.kind
        if cameraState.subject and cameraState.subject.Parent then camera.CameraSubject=cameraState.subject end
        camera.CFrame=cameraState.frame
    end
    cameraState=nil
    if humanoid and humanoid.Parent and humanoid.SeatPart==seat then humanoid.Sit=false end
    if home then teleport(home)end
    blob=nil;grab=nil;release=nil;detector=nil;weld=nil;home=nil;humanoid=nil;seat=nil
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if(other.title=="Spider Legs"or other.title=="Centipede")and other.enabled then other:stop();other:sync(false)end
    end
    local root=characterRoot()
    assert(root,"Character is not ready.")
    home=root.CFrame
    humanoid=LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    blob=ctx:takeToy("CreatureBlobman",gen)
    local finish=os.clock()+5
    repeat
        ctx:check(gen)
        seat=blob:FindFirstChildWhichIsA("VehicleSeat",true)or blob:FindFirstChildWhichIsA("Seat",true)
        detector=blob:FindFirstChild("RightDetector",true)
        weld=detector and detector:FindFirstChild("RightWeld")
        local service=blob:FindFirstChild("BlobmanSeatAndOwnerScript")
        grab=service and service:FindFirstChild("CreatureGrab")
        release=service and service:FindFirstChild("CreatureRelease")
        if not(seat and detector and weld and grab and release)then task.wait(.1)end
    until (seat and detector and weld and grab and release)or os.clock()>finish
    ctx:check(gen)
    assert(seat and detector and weld and grab and release,"Blobman grab/release service is unavailable.")
    assert(not seat.Occupant or seat.Occupant==humanoid,"Your Blobman seat is occupied.")
    finish=os.clock()+4
    while humanoid.SeatPart~=seat and os.clock()<finish do
        ctx:check(gen)
        root.CFrame=seat.CFrame*CFrame.new(0,2,0)
        seat:Sit(humanoid)
        local prompt=seat:FindFirstChildWhichIsA("ProximityPrompt")
        if prompt and type(fireproximityprompt)=="function"then pcall(fireproximityprompt,prompt)end
        task.wait(.15)
    end
    ctx:check(gen)
    assert(humanoid.SeatPart==seat,"The server did not seat you on Blobman.")
    local camera=Workspace.CurrentCamera
    if camera then cameraState={kind=camera.CameraType,subject=camera.CameraSubject,frame=camera.CFrame}end
    local angle=0
    ctx:connect(function(dt)
        angle+=dt
        if not blob or not blob.Parent then error("Blobman was removed.",0)end
        if humanoid.Health<=0 then error("Character died.",0)end
        if humanoid.SeatPart~=seat then error("You left the Blobman seat.",0)end
        if config.mode=="Dance"then
            local players=Players:GetPlayers()
            local i=0
            for _,player in ipairs(players)do
                local character,hum,target=candidate(player)
                if character and isOwner(target)then
                    i+=1;apply(player,character,hum,target,angle,i,#players-1)
                end
            end
        end
    end)
    task.spawn(function()
        local success,message=pcall(function()
            local deniedSince=os.clock()
            local warned=false
            while ctx:active(gen)do
                local affected=0
                local targets=Players:GetPlayers()
                for i,player in ipairs(targets)do
                    ctx:check(gen)
                    local character,hum,target=candidate(player)
                    if character then
                        local owned=acquire(player,gen)
                        ctx:check(gen)
                        if owned and target.Parent and hum.Health>0 then
                            affected+=1
                            apply(player,character,hum,target,angle,i,#targets-1)
                        end
                        task.wait(.08)
                    end
                end
                if home and ctx:active(gen)then teleport(home)end
                ctx:statusText("owned targets: "..affected)
                if affected>0 then deniedSince=os.clock()
                elseif not warned and os.clock()-deniedSince>20 then
                    warned=true
                    notify("Control All","No target ownership confirmed. The server may reject the Blobman handshake.")
                end
                task.wait(.1)
            end
        end)
        if not success then ctx:fail(message,gen)end
    end)
end)
options:AddDropdown({Name="Action",Values={"Speed","Dance","Loop Kill","House Prison"},Default="Speed",Multi=false,Callback=function(value)
    stopDance();config.mode=value
end})
sectionSlider(options,"Target walkspeed",0,700,16,function(v)config.speed=v end)
options:AddToggle({Name="Whitelist friends",Default=false,Callback=function(v)config.friends=v end})
main:AddParagraph({Name="Dependency",Content="Uses an owned CreatureBlobman and the source script's CreatureGrab / CreatureRelease ownership handshake. The server decides whether ownership is granted. Active target count is shown above. Stop restores recorded speed and collision settings and removes this feature's constraints."})
end
local function createEditorGizmo(api)
    local input=game:GetService("UserInputService")
    local mouse=LocalPlayer:GetMouse()
    local playerGui=LocalPlayer:WaitForChild("PlayerGui",5)
    assert(playerGui,"PlayerGui is unavailable for the mouse editor.")
    local gui=Instance.new("ScreenGui")
    gui.Name=api.name or"FunalityMouseEditor";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=10002
    gui.Parent=playerGui
    local move=Instance.new("Handles")
    move.Name="Move";move.Style=Enum.HandlesStyle.Movement
    move.Faces=Faces.new(Enum.NormalId.Top,Enum.NormalId.Bottom,Enum.NormalId.Left,Enum.NormalId.Right,Enum.NormalId.Front,Enum.NormalId.Back)
    move.Color3=Color3.fromRGB(90,200,255);move.Visible=false;move.Parent=gui
    local rotate=Instance.new("ArcHandles")
    rotate.Name="Rotate";rotate.Axes=Axes.new(Enum.Axis.X,Enum.Axis.Y,Enum.Axis.Z)
    rotate.Color3=Color3.fromRGB(255,195,95);rotate.Visible=false;rotate.Parent=gui
    local outline=Instance.new("SelectionBox")
    outline.Name="Selection";outline.Color3=Color3.fromRGB(90,220,255)
    outline.LineThickness=.035;outline.SurfaceTransparency=1;outline.Visible=false;outline.Parent=gui
    local hud=Instance.new("Frame")
    hud.Name="Toolbar";hud.Size=UDim2.fromOffset(420,38);hud.Position=UDim2.fromScale(.5,.06)
    hud.AnchorPoint=Vector2.new(.5,0);hud.BackgroundColor3=Color3.fromRGB(25,25,30);hud.BorderSizePixel=0;hud.Visible=false;hud.Parent=gui
    local label=Instance.new("TextLabel")
    label.Size=UDim2.new(1,-230,1,0);label.BackgroundTransparency=1;label.Text="Drag a part / arrows"
    label.TextColor3=Color3.fromRGB(240,240,245);label.TextSize=14;label.Parent=hud
    local mode=Instance.new("TextButton")
    mode.Name="Rotation"
    mode.Size=UDim2.fromOffset(125,30);mode.Position=UDim2.new(1,-225,0,4)
    mode.BackgroundColor3=Color3.fromRGB(55,55,65);mode.TextColor3=Color3.fromRGB(245,245,245);mode.TextSize=14;mode.Parent=hud
    local done=Instance.new("TextButton")
    done.Name="Done"
    done.Size=UDim2.fromOffset(90,30);done.Position=UDim2.new(1,-96,0,4)
    done.BackgroundColor3=Color3.fromRGB(70,95,120);done.Text="Done";done.TextColor3=Color3.fromRGB(255,255,255);done.TextSize=14;done.Parent=hud
    local timelineLabel
    if api.timeline then
        hud.Size=UDim2.fromOffset(420,76)
        local timeline=api.timeline
        timelineLabel=Instance.new("TextLabel",hud)
        timelineLabel.Name="Timeline";timelineLabel.Position=UDim2.fromOffset(8,40);timelineLabel.Size=UDim2.fromOffset(180,30)
        timelineLabel.BackgroundTransparency=1;timelineLabel.TextColor3=Color3.fromRGB(240,240,245);timelineLabel.TextSize=14
        for i,spec in ipairs({{"Previous",-1},{"Next",1},{"Play",0}})do
            local button=Instance.new("TextButton",hud);button.Name=spec[1];button.Text=spec[1]
            button.Position=UDim2.fromOffset(190+(i-1)*74,42);button.Size=UDim2.fromOffset(70,28)
            button.BackgroundColor3=Color3.fromRGB(55,55,65);button.TextColor3=Color3.fromRGB(245,245,245)
            local connection=button.MouseButton1Click:Connect(function()
                if spec[2]==0 then timeline.playing=not timeline.playing else
                    timeline.playing=false;timeline.frame=math.clamp(math.floor(timeline.frame)+spec[2],0,timeline.frames)
                end
                timeline:show()
            end)
            table.insert(FunCleanup,function()connection:Disconnect()end)
        end
    end
    local editing,rotationMode,hovering=false,false,false
    local drag
    local blockedScript,oldScriptEnabled
    local freezeRoot,freezeFrame,freezeAnchored
    local freezeConnection
    local function releaseFreeze()
        if freezeConnection then freezeConnection:Disconnect();freezeConnection=nil end
        if freezeRoot and freezeRoot.Parent then
            freezeRoot.Anchored=freezeAnchored
            freezeRoot.AssemblyLinearVelocity=Vector3.zero;freezeRoot.AssemblyAngularVelocity=Vector3.zero
        end
        freezeRoot=nil;freezeFrame=nil
    end
    local connections={}
    local result={}
    local function listen(signal,fn)
        local connection=signal:Connect(fn);table.insert(connections,connection)
    end
    local axes={[Enum.Axis.X]=Vector3.xAxis,[Enum.Axis.Y]=Vector3.yAxis,[Enum.Axis.Z]=Vector3.zAxis}
    local faces={
        [Enum.NormalId.Right]=Vector3.xAxis,[Enum.NormalId.Left]=-Vector3.xAxis,
        [Enum.NormalId.Top]=Vector3.yAxis,[Enum.NormalId.Bottom]=-Vector3.yAxis,
        [Enum.NormalId.Back]=Vector3.zAxis,[Enum.NormalId.Front]=-Vector3.zAxis,
    }
    function result:refresh()
        local id,part=api.selection()
        local ready=editing and not PointerState.camera and api.active()and part and part.Parent
        if drag and(drag.id~=id or not ready)then drag=nil end
        if move.Adornee~=part then move.Adornee=part;rotate.Adornee=part;outline.Adornee=part end
        move.Visible=not not(ready and not rotationMode)
        rotate.Visible=not not(ready and rotationMode)
        outline.Visible=not not ready
        hud.Visible=editing
        if timelineLabel then timelineLabel.Text=string.format("Frame %.1f / %d",api.timeline.frame,api.timeline.frames)end
        mode.Text=rotationMode and"Rotation: ON"or"Rotation: OFF"
        for _,target in ipairs(api.targets())do target.part.CanQuery=editing end
    end
    function result:setEditing(value)
        value=value==true
        if not value and not editing then self:refresh();return end
        if value and not api.ensureReady()then return end
        if value and PointerState.editor and PointerState.editor~=self then PointerState.editor:setEditing(false)end
        if value then PointerState.editor=self elseif PointerState.editor==self then PointerState.editor=nil end
        if not value then releaseFreeze()end
        if value and not editing then
            local character=LocalPlayer.Character
            if api.freezeCharacter then
                freezeRoot=character and character:FindFirstChild("HumanoidRootPart")
                if freezeRoot then
                    freezeFrame=freezeRoot.CFrame;freezeAnchored=freezeRoot.Anchored;freezeRoot.Anchored=true
                    freezeConnection=RunService.PreSimulation:Connect(function()
                        if not freezeRoot or not freezeRoot.Parent or LocalPlayer.Character~=character then releaseFreeze();return end
                        freezeRoot.Anchored=true;freezeRoot.CFrame=freezeFrame
                        freezeRoot.AssemblyLinearVelocity=Vector3.zero;freezeRoot.AssemblyAngularVelocity=Vector3.zero
                    end)
                end
            end
            local script=character and character:FindFirstChild("GrabbingScript")
            if script and script:IsA("LocalScript")then
                blockedScript=script;oldScriptEnabled=script.Enabled;script.Enabled=false
            end
        elseif not value and blockedScript then
            if blockedScript.Parent and blockedScript.Enabled==false then blockedScript.Enabled=oldScriptEnabled end
            blockedScript=nil;oldScriptEnabled=nil
        end
        editing=value;drag=nil;hovering=false
        PointerState.editing=value;PointerState.camera=false;PointerState.changed:Fire()
        self:refresh()
        if value then Window:SetVisible(false)end
    end
    function result:setRotation(value)rotationMode=value==true;drag=nil;self:refresh()end
    function result:isRotation()return rotationMode end
    function result:isEditing()return editing end
    local function begin(kind)
        local id,part=api.selection()
        if not(editing and api.active()and part and part.Parent)then return end
        drag={kind=kind,id=id,frame=part.CFrame}
        return drag
    end
    local function planePoint(ray,point,normal)
        local denominator=ray.Direction:Dot(normal)
        if math.abs(denominator)<.00001 then return end
        local distance=(point-ray.Origin):Dot(normal)/denominator
        if distance<0 then return end
        return ray.Origin+ray.Direction*distance
    end
    listen(move.MouseEnter,function()hovering=true end)
    listen(move.MouseLeave,function()hovering=false end)
    listen(rotate.MouseEnter,function()hovering=true end)
    listen(rotate.MouseLeave,function()hovering=false end)
    listen(move.MouseButton1Down,function(face)local state=begin("axis");if state then state.face=face end end)
    listen(move.MouseDrag,function(face,distance)
        if not drag or drag.kind~="axis"or drag.face~=face then return end
        local direction=faces[face]
        if direction then api.apply(drag.id,drag.frame*CFrame.new(direction*distance))end
    end)
    listen(rotate.MouseButton1Down,function(axis)local state=begin("rotation");if state then state.axis=axis end end)
    listen(rotate.MouseDrag,function(axis,angle)
        if not drag or drag.kind~="rotation"or drag.axis~=axis then return end
        local direction=axes[axis]
        if direction then api.apply(drag.id,drag.frame*CFrame.fromAxisAngle(direction,angle))end
    end)
    local function finishDrag()drag=nil end
    listen(move.MouseButton1Up,finishDrag);listen(rotate.MouseButton1Up,finishDrag)
    listen(input.InputBegan,function(key,processed)
        if not editing then return end
        if key.UserInputType==Enum.UserInputType.MouseButton2 then
            drag=nil;PointerState.camera=true;PointerState.changed:Fire();result:refresh();return
        end
        if key.KeyCode==Enum.KeyCode.Escape then result:setEditing(false);return end
        if PointerState.camera then return end
        if processed or key.UserInputType~=Enum.UserInputType.MouseButton1 or hovering or(drag and drag.kind~="plane")then return end
        local targets,parts=api.targets(),{}
        for _,target in ipairs(targets)do table.insert(parts,target.part)end
        local ray=mouse.UnitRay
        if not ray or #parts==0 then return end
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=parts;params.IgnoreWater=true
        local hit=Workspace:Raycast(ray.Origin,ray.Direction*1000,params)
        if not hit then return end
        for _,target in ipairs(targets)do
            if target.part==hit.Instance then api.select(target.id);break end
        end
        if rotationMode then return end
        local state=begin("plane")
        local camera=Workspace.CurrentCamera
        if not(state and camera)then return end
        state.normal=camera.CFrame.LookVector;state.point=hit.Position
        state.offset=state.frame.Position-hit.Position
    end)
    listen(input.InputChanged,function(key)
        if not drag or drag.kind~="plane"or key.UserInputType~=Enum.UserInputType.MouseMovement then return end
        local ray=mouse.UnitRay
        local point=ray and planePoint(ray,drag.point,drag.normal)
        if point then api.apply(drag.id,CFrame.new(point+drag.offset)*drag.frame.Rotation)end
    end)
    listen(input.InputEnded,function(key)
        if key.UserInputType==Enum.UserInputType.MouseButton1 then finishDrag()end
        if key.UserInputType==Enum.UserInputType.MouseButton2 and PointerState.camera then
            PointerState.camera=false;PointerState.changed:Fire();result:refresh()
        end
    end)
    listen(input.WindowFocusReleased,function()
        drag=nil
        if PointerState.camera then PointerState.camera=false;PointerState.changed:Fire();result:refresh()end
    end)
    listen(mode.MouseButton1Click,function()api.toggleRotation(not rotationMode)end)
    listen(done.MouseButton1Click,function()result:setEditing(false);Window:SetVisible(true)end)
    table.insert(FunCleanup,function()
        result:setEditing(false)
        for _,connection in ipairs(connections)do connection:Disconnect()end
        gui:Destroy()
    end)
    result:refresh()
    return result
end
-- Shared keyframe editing, playback and preset persistence.
local function newTimeline(title,tab,adapter)
    local e={tracks={},selected=1,frame=0,fps=30,frames=60,playing=false,loop=true,speed=1}
    local main=tab:AddSection({Name=title.." timeline",Position="left"})
    local pose=tab:AddSection({Name=title.." pose",Position="right"})
    local presets=tab:AddSection({Name=title.." presets",Position="right"})
    e.main=main;e.poseSection=pose
    local list,frameControl,lengthControl,fpsControl,speedControl,loopControl
    local sync=false
    local fields={"x","y","z","rx","ry","rz"}
    local values={x=0,y=0,z=0,rx=0,ry=0,rz=0}
    local controls={}
    local presetName="animation"
    local prefix=title.." "
    local status=main:AddLabel("Frame 0 | stopped")
    local function track()return e.tracks[e.selected]end
    function e:sample(t,f)
        local keys=t.keys or{}
        if #keys==0 then return{x=0,y=0,z=0,rx=0,ry=0,rz=0}end
        local a,b=keys[1],keys[#keys]
        if f<=a.frame then return table.clone(a.pose)end
        if f>=b.frame then return table.clone(b.pose)end
        for i=2,#keys do if f<=keys[i].frame then a=keys[i-1];b=keys[i];break end end
        local alpha=(f-a.frame)/math.max(1,b.frame-a.frame)
        if a.ease=="Step"then alpha=0 elseif a.ease=="Smooth"then alpha=alpha*alpha*(3-2*alpha)end
        local p={};for _,axis in ipairs(fields)do p[axis]=a.pose[axis]+(b.pose[axis]-a.pose[axis])*alpha end
        return p
    end
    function e:transform(p)return CFrame.new(p.x,p.y,p.z)*CFrame.Angles(math.rad(p.rx),math.rad(p.ry),math.rad(p.rz))end
    function e:current()return track()end
    function e:show()
        local t=track();sync=true
        if t then
            local p=self:sample(t,self.frame)
            for _,axis in ipairs(fields)do values[axis]=p[axis];if controls[axis]then controls[axis]:SetValue(p[axis])end end
        end
        if frameControl then frameControl:SetValue(self.frame)end
        sync=false
        if adapter.selected then adapter.selected(t)end
        status:Edit(string.format("Frame %.1f / %d | %s",self.frame,self.frames,self.playing and"playing"or"paused"))
    end
    function e:refresh()
        local names={};for i,t in ipairs(self.tracks)do table.insert(names,i..": "..t.label)end
        if #names==0 then names={"None"}end
        self.selected=math.clamp(self.selected,1,math.max(1,#self.tracks))
        list:SetValues(names);list:SetDefault(names[self.selected]or"None");self:show()
    end
    function e:add(t)
        assert(#self.tracks<32,"At most 32 animation tracks are allowed.")
        t.keys=t.keys or{{frame=0,pose=table.clone(values),ease="Linear"}}
        table.insert(self.tracks,t);self.selected=#self.tracks;self:refresh()
    end
    function e:capture(p)
        local t=track();if not t then return end
        self.playing=false
        local f=math.floor(self.frame+.5)
        local key
        for _,k in ipairs(t.keys)do if k.frame==f then key=k;break end end
        if not key then assert(#t.keys<601,"Too many keys.");key={frame=f,ease="Linear"};table.insert(t.keys,key)end
        key.pose=table.clone(p or values)
        table.sort(t.keys,function(a,b)return a.frame<b.frame end)
        self:show()
    end
    function e:tick(dt)
        if self.playing then
            self.frame+=dt*self.fps*self.speed
            if self.frame>self.frames then
                if self.loop then self.frame=self.frame%self.frames else self.frame=self.frames;self.playing=false end
            end
        end
        status:Edit(string.format("Frame %.1f / %d | %s",self.frame,self.frames,self.playing and"playing"or"paused"))
    end
    list=main:AddDropdown({Name=prefix.."track",Values={"None"},Default="None",Multi=false,Persist=false,Callback=function(v)
        local i=tonumber(tostring(v):match("^(%d+):"));if i then e.selected=i end
        if not sync then e:show()end
    end})
    frameControl=main:AddSlider({Name=prefix.."frame",Min=0,Max=600,Default=0,Round=0,Persist=false,Callback=function(v)
        if sync then return end;e.playing=false;e.frame=math.clamp(v,0,e.frames);e:show()
    end})
    lengthControl=sectionSlider(main,prefix.."last frame",1,600,60,function(v)
        e.frames=math.floor(v);e.frame=math.min(e.frame,e.frames)
    end)
    fpsControl=sectionSlider(main,prefix.."FPS",1,60,30,function(v)e.fps=v end)
    speedControl=sectionSlider(main,prefix.."play speed",.1,3,1,function(v)e.speed=v end,1)
    loopControl=main:AddToggle({Name=prefix.."loop",Default=true,Callback=function(v)e.loop=v end})
    main:AddButton({Name=prefix.."Play",Callback=function()
        if #e.tracks==0 then notify(title,"Add or parse a track first.");return end
        if adapter.play then adapter.play()end;e.playing=true
    end})
    main:AddButton({Name=prefix.."Pause",Callback=function()e.playing=false;e:show()end})
    main:AddButton({Name=prefix.."Rewind",Callback=function()e.playing=false;e.frame=0;e:show()end})
    main:AddButton({Name=prefix.."Add keyframe",Callback=function()e:capture()end})
    main:AddButton({Name=prefix.."Delete keyframe",Callback=function()
        local t=track();if not t then return end
        for i=#t.keys,1,-1 do if t.keys[i].frame==math.floor(e.frame+.5)then table.remove(t.keys,i)end end;e:show()
    end})
    for _,step in ipairs({-1,1})do
        main:AddButton({Name=prefix..(step<0 and"Previous frame"or"Next frame"),Callback=function()
            e.playing=false;e.frame=math.clamp(math.floor(e.frame)+step,0,e.frames);e:show()
        end})
    end
    main:AddDropdown({Name=prefix.."key easing",Values={"Linear","Smooth","Step"},Default="Linear",Multi=false,Persist=false,Callback=function(v)
        local t=track();if t then for _,key in ipairs(t.keys)do if key.frame==math.floor(e.frame+.5)then key.ease=v end end end
    end})
    for _,axis in ipairs(fields)do
        controls[axis]=pose:AddSlider({Name=prefix..axis:upper(),Min=axis:sub(1,1)=="r"and -3600 or -100,
            Max=axis:sub(1,1)=="r"and 3600 or 100,Default=0,Round=1,Persist=false,Callback=function(v)
                if sync then return end;values[axis]=v;e:capture(values)
            end})
    end
    main:AddButton({Name=prefix.."Remove track",Callback=function()
        if adapter.stop then adapter.stop()end
        if track()then table.remove(e.tracks,e.selected)end;e:refresh()
    end})
    local function snapshot()
        local tracks={}
        for _,t in ipairs(e.tracks)do
            local keys={};for _,key in ipairs(t.keys)do table.insert(keys,{frame=key.frame,ease=key.ease,pose=table.clone(key.pose)})end
            table.insert(tracks,{label=t.label,part=t.part,toy=t.toy,anchor=t.anchor,copy=t.copy==true,keys=keys})
        end
        return{schema=1,kind=title,frames=e.frames,fps=e.fps,speed=e.speed,loop=e.loop,tracks=tracks}
    end
    local function validNumber(v,lo,hi)assert(type(v)=="number"and v==v and v>=lo and v<=hi,"Invalid animation number.")end
    local function validate(data)
        assert(type(data)=="table"and data.schema==1 and data.kind==title and type(data.tracks)=="table"and #data.tracks<=32,"Invalid animation preset.")
        validNumber(data.frames,1,600);validNumber(data.fps,1,60);validNumber(data.speed,.1,3)
        assert(type(data.loop)=="boolean","Invalid loop.")
        for _,t in ipairs(data.tracks)do
            assert(type(t.label)=="string"and #t.label<=100 and type(t.keys)=="table"and #t.keys<=601,"Invalid track.")
            for _,field in ipairs({"part","toy","anchor"})do assert(t[field]==nil or(type(t[field])=="string"and #t[field]<=100),"Invalid track metadata.")end
            assert(type(t.copy)=="boolean","Invalid Copy Anim.")
            local last=-1
            for _,key in ipairs(t.keys)do
                validNumber(key.frame,0,600);assert(key.frame%1==0 and key.frame>last,"Keyframe order is invalid.");last=key.frame
                assert(key.ease=="Linear"or key.ease=="Smooth"or key.ease=="Step","Invalid easing.")
                assert(type(key.pose)=="table","Missing pose.")
                for _,axis in ipairs(fields)do validNumber(key.pose[axis],axis:sub(1,1)=="r"and -3600 or -100,axis:sub(1,1)=="r"and 3600 or 100)end
            end
            if adapter.validate then adapter.validate(t)end
        end
    end
    local function apply(data)
        validate(data);if adapter.stop then adapter.stop()end
        e.playing=false;e.frame=0;e.frames=data.frames;e.fps=data.fps;e.speed=data.speed;e.loop=data.loop
        lengthControl:SetValue(data.frames);fpsControl:SetValue(data.fps);speedControl:SetValue(data.speed);loopControl:SetValue(data.loop)
        e.tracks=data.tracks;e.selected=1;e:refresh()
    end
    e.snapshot=snapshot;e.apply=apply
    Config:registerExtra(title.." timeline",{get=snapshot,set=apply,validate=validate})
    local chosen=""
    local function names()
        local all={};for _,name in ipairs(Config:listDocuments("animations"))do if name:sub(1,#title+1)==title.."_"then table.insert(all,name)end end
        return #all>0 and all or{"None"}
    end
    local choices=names();chosen=choices[1]
    local presetList=presets:AddDropdown({Name=prefix.."preset",Values=choices,Default=choices[1],Multi=false,Persist=false,Callback=function(v)chosen=v end})
    presets:AddTextbox({Name=prefix.."preset name",Default="animation",Finished=true,Persist=false,Callback=function(v)presetName=v end})
    local function action(fn)local ok,err=pcall(fn);notify(title,ok and"Done"or tostring(err))end
    presets:AddButton({Name=prefix.."Save preset",Callback=function()action(function()
        local name=Config:saveDocument("animations",title.."_"..presetName,snapshot());presetList:SetValues(names());presetList:SetDefault(name)
    end)end})
    presets:AddButton({Name=prefix.."Load preset",Callback=function()action(function()apply(Config:readDocument("animations",chosen))end)end})
    presets:AddButton({Name=prefix.."Delete preset",Callback=function()action(function()
        Config:deleteDocument("animations",chosen);local n=names();presetList:SetValues(n);presetList:SetDefault(n[1])
    end)end})
    presets:AddButton({Name=prefix.."Export JSON",Callback=function()action(function()
        assert(type(setclipboard)=="function","Clipboard is unavailable.");setclipboard(Config:encode(snapshot()))
    end)end})
    e:refresh()
    return e
end

if FunalityBoot then FunalityBoot:stage("Item Animate")end
do
local tab=Window:DrawTab({Name="Item Animate",Icon="key"})
local main=tab:AddSection({Name="Item selection",Position="left"})
local ctx=Rig.new("Item Animate",main);ctx.followOwnedSlots=true
local editor,gizmo
local slots={}
local parsing=false
local parseScript,parseScriptEnabled
local function setParsing(value)
    if value then
        if PointerState.editor then PointerState.editor:setEditing(false)end
        local char=LocalPlayer.Character;parseScript=char and char:FindFirstChild("GrabbingScript")
        if parseScript then parseScriptEnabled=parseScript.Enabled;parseScript.Enabled=false end
    elseif parseScript then
        if parseScript.Parent then parseScript.Enabled=parseScriptEnabled end
        parseScript=nil
    end
    if parsing or value then PointerState.editing=value;PointerState.camera=false;PointerState.changed:Fire()end
    parsing=value
end
local anchorName="Right Arm"
local anchorList
local input=game:GetService("UserInputService")
local function anchor(name)
    local char=LocalPlayer.Character
    return char and(char:FindFirstChild(name)or(name=="Right Arm"and char:FindFirstChild("RightHand"))or(name=="Left Arm"and char:FindFirstChild("LeftHand")))
end
local function active()return ctx.enabled and not ctx.working end
local function rebuild()
    ctx:stop();ctx:start(ctx.builder);ctx:sync(true)
end
editor=newTimeline("Item Animate",tab,{
    play=function()if not ctx.enabled then ctx.playRequested=true;ctx:start(ctx.builder);ctx:sync(true)end end,
    stop=function()ctx:stop();ctx:sync(false)end,
    selected=function(t)if anchorList and t then anchorList:SetDefault(t.anchor or"HumanoidRootPart")end end,
    validate=function(t)assert(type(t.toy)=="string"and t.toy:match("^[%w_]+$")and type(t.anchor)=="string","Invalid item track.")end,
})
local collisionPairs={}
local function preparePart(part)
    if not part:IsA("BasePart")then return end
    ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false);ctx:property(part,"Massless",true)
    local char=LocalPlayer.Character;if not char then return end
    collisionPairs[part]=collisionPairs[part]or{}
    for _,limb in ipairs(char:GetDescendants())do
        if limb:IsA("BasePart")and not collisionPairs[part][limb]then
            local constraint=ctx:resource(Instance.new("NoCollisionConstraint",part))
            constraint.Name="FunalityAnimatorNoCollision";constraint.Part0=part;constraint.Part1=limb
            collisionPairs[part][limb]=true
        end
    end
end
ctx.prepareToy=function(toy)
    local function prepare(object)
        preparePart(object)
        if object:IsA("BodyPosition")or object:IsA("BodyVelocity")then ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("BodyGyro")then ctx:property(object,"MaxTorque",Vector3.zero)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then ctx:property(object,"Enabled",false)end
        if object:IsA("WeldConstraint")and object.Name=="StickyWeld"then ctx:property(object,"Enabled",false)end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local function detachAvatarLinks(toy)
    local char=LocalPlayer.Character;if not char then return end
    local function examine(joint)
        local a,b
        if joint:IsA("WeldConstraint")or joint:IsA("Weld")or joint:IsA("Motor6D")then a=joint.Part0;b=joint.Part1
        elseif joint:IsA("RigidConstraint")then a=joint.Attachment0 and joint.Attachment0.Parent;b=joint.Attachment1 and joint.Attachment1.Parent end
        if a and b and((a:IsDescendantOf(toy)and b:IsDescendantOf(char))or(b:IsDescendantOf(toy)and a:IsDescendantOf(char)))then
            ctx:property(joint,"Enabled",false)
        end
    end
    for _,joint in ipairs(toy:GetDescendants())do examine(joint)end
    for _,joint in ipairs(char:GetDescendants())do examine(joint)end
end
ctx.takeToy=function(self,name,gen)
    self:check(gen)
    local t=self.buildTrack
    local toy=t and t.instance
    assert(toy and toy.Parent,"Select an existing "..name.." with Parsing Item. Item Animate never spawns replacement toys.")
    assert(not ToyUse[toy]or ToyUse[toy]==self,"The selected item is used by another feature.")
    local part=toyRoot(toy);assert(part,"The selected item has no physical root.")
    ToyUse[toy]=self
    table.insert(self.toys,{toy=toy,created=false,frame=toy:GetPivot(),part=part,linear=part.AssemblyLinearVelocity,angular=part.AssemblyAngularVelocity})
    self.prepareToy(toy);self:claim(part,gen)
    return toy,part
end
ctx.repairSlot=function(self,slot)
    if not slot.toy or not slot.toy.Parent then slot.track.instance=nil end
    self:stop();self:sync(false)
    self:statusText("item unavailable; select it again or Retry with the same item")
    notify("Item Animate","The selected item or ownership became unavailable. No replacement was spawned.")
end
local function update(dt)
    editor:tick(dt)
    for _,slot in ipairs(slots)do
        local base=anchor(slot.track.anchor)
        assert(base,"Anchor is missing: "..slot.track.anchor)
        slot.part.CFrame=base.CFrame*editor:transform(editor:sample(slot.track,editor.frame))
        if slot.controlled then slot.part.Size=slot.controlled.Size+Vector3.new(.3,.3,.3)end
    end
    -- Item-only synchronization avoids angular/linear feed-forward flinging the avatar.
    for _,slot in ipairs(slots)do
        local part=slot.controlled
        if part and part.Parent and slot.attachment and slot.attachment.Parent then
            local owned=isOwner(part)
            if slot.position then slot.position.Enabled=not owned end
            if slot.orientation then slot.orientation.Enabled=not owned end
            if owned then
                detachAvatarLinks(slot.toy)
                local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
                for piece,offset in pairs(slot.pieceOffsets or{})do
                    if piece.Parent then
                        preparePart(piece)
                        piece.CFrame=goal*offset
                        piece.AssemblyLinearVelocity=Vector3.zero;piece.AssemblyAngularVelocity=Vector3.zero
                    end
                end
            end
        end
    end
    if gizmo then gizmo:refresh()end
end
ctx.onStop=function()
    setParsing(false);editor.playing=false;ctx.buildTrack=nil
    if gizmo then gizmo:setEditing(false)end
    table.clear(slots);table.clear(collisionPairs)
end
ctx:bindToggle(main,function(gen)
    assert(#editor.tracks>0,"Select an existing item with Parsing Item first.")
    for _,t in ipairs(editor.tracks)do
        assert(t.instance and t.instance.Parent,"Select an existing "..t.toy.." for track "..t.label..". Presets do not spawn toys.")
    end
    if ctx.pendingDrop then
        local drop=ctx.pendingDrop;ctx.pendingDrop=nil
        local ok,err=ctx:invoke(drop.remote,gen,2,drop.toy);assert(ok,"Held item drop failed: "..tostring(err))
    end
    for _,t in ipairs(editor.tracks)do
        assert(anchor(t.anchor),"Missing item anchor: "..t.anchor)
        local slot={track=t,part=newRigTarget(ctx,"FunalityAnimatedItem"),building=true}
        table.insert(slots,slot)
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx.buildTrack=slot.track
        ctx:statusText("attaching item "..i.."/"..#slots)
        ctx:attach(slot,slot.track.toy,gen)
        detachAvatarLinks(slot.toy)
        slot.pieceOffsets={}
        local function register(piece)
            if piece:IsA("BasePart")then slot.pieceOffsets[piece]=slot.controlled.CFrame:ToObjectSpace(piece.CFrame);preparePart(piece)end
        end
        for _,piece in ipairs(slot.toy:GetDescendants())do register(piece)end
        ctx:listen(slot.toy.DescendantAdded,register)
        slot.building=false
    end
    ctx.buildTrack=nil;editor.playing=ctx.playRequested==true;ctx.playRequested=nil;ctx:watchSlots(slots)
end)
local function ownToy(part)
    for _,folder in ipairs(ownedFolders())do
        for _,toy in ipairs(folder:GetChildren())do if part==toy or part:IsDescendantOf(toy)then return toy end end
    end
end
local function parse(part)
    local toy=part and ownToy(part)
    assert(toy,"Click a real item in your own toy inventory.")
    assert(not ToyUse[toy],"This item belongs to an active feature; stop that feature first.")
    for _,t in ipairs(editor.tracks)do assert(t.instance~=toy,"This item is already parsed.")end
    local base=anchor(anchorName);assert(base,"Selected body anchor is missing.")
    local root=toyRoot(toy);assert(root,"Selected item is still loading.")
    local relative=base.CFrame:ToObjectSpace(root.CFrame)
    local x,y,z=relative:ToEulerAnglesXYZ()
    local p={x=relative.X,y=relative.Y,z=relative.Z,rx=math.deg(x),ry=math.deg(y),rz=math.deg(z)}
    for _,v in pairs(p)do assert(math.abs(v)<=3600,"Item pose is invalid.")end
    assert(math.max(math.abs(p.x),math.abs(p.y),math.abs(p.z))<=100,"Move within 100 studs of the selected item.")
    local binding
    local current=editor:current()
    if current and current.toy==toy.Name and(not current.instance or not current.instance.Parent)then binding=current end
    if not binding then for _,t in ipairs(editor.tracks)do if t.toy==toy.Name and(not t.instance or not t.instance.Parent)then binding=t;break end end end
    if binding then binding.instance=toy;editor:refresh()else
        editor:add({label=toy.Name,toy=toy.Name,anchor=anchorName,copy=false,instance=toy,keys={{frame=0,pose=p,ease="Linear"}}})
    end
    local ready=true
    for _,t in ipairs(editor.tracks)do if not t.instance or not t.instance.Parent then ready=false end end
    if ready then rebuild()else notify("Item Animate","Item bound. Select the remaining preset items before Enable/Play.")end
end
local function heldItem()
    for _,container in ipairs({Workspace,LocalPlayer.Character})do
        if container then
            local grab=container:FindFirstChild("GrabParts")
            local grabPart=grab and grab:FindFirstChild("GrabPart")
            local weld=grabPart and grabPart:FindFirstChildWhichIsA("WeldConstraint")
            local part=weld and(weld.Part1 or weld.Part0)
            if part and ownToy(part)then return part,grab end
        end
    end
    local char=LocalPlayer.Character
    if char then
        local tool=char:FindFirstChildOfClass("Tool")
        local handle=tool and(tool:FindFirstChild("Handle")or tool:FindFirstChildWhichIsA("BasePart"))
        if handle and ownToy(handle)then return handle end
        for _,folder in ipairs(ownedFolders())do for _,toy in ipairs(folder:GetChildren())do
            local hold=toy:FindFirstChild("HoldPart",true)
            local rigid=hold and hold:FindFirstChildWhichIsA("RigidConstraint",true)
            if rigid and rigid.Attachment1 and rigid.Attachment1:IsDescendantOf(char)then return toyRoot(toy),nil,toy end
        end end
    end
end
main:AddButton({Name="Parsing Item",Callback=function()
    if ctx.working then notify("Item Animate","Wait for the current attachment operation.");return end
    local part,grab,held=heldItem()
    if not part then notify("Item Animate","Hold one of your toys first, then press Parsing Item. No item was found in the current grab.");return end
    local toy=ownToy(part)
    if not toy or ToyUse[toy]then notify("Item Animate","This item is already used by an active feature.");return end
    if grab then
        local events=ReplicatedStorage:FindFirstChild("GrabEvents")
        local release=events and events:FindFirstChild("DestroyGrabLine")
        if not release then notify("Item Animate","DestroyGrabLine is unavailable; release the toy and use Pick Item with mouse.");return end
        local ok,err=pcall(function()release:FireServer(part)end)
        if not ok then notify("Item Animate",tostring(err));return end
        local actions=game:GetService("ContextActionService")
        for _,name in ipairs({"Throw","ZoomIn","ZoomOut","ZoomPC","Rotate"})do actions:UnbindAction(name)end
        RunService:UnbindFromRenderStep("dragBinding");RunService:UnbindFromRenderStep("buttonDistanceMoving")
        grab:Destroy()
        local script=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("GrabbingScript")
        if script and script.Enabled then script.Enabled=false;script.Enabled=true end
    end
    if held then
        local hold=held:FindFirstChild("HoldPart",true)
        local drop=hold and hold:FindFirstChild("DropItemRemoteFunction",true)
        if not drop then notify("Item Animate","This held item has no drop service.");return end
        -- The rig's bounded invoke wrapper owns the drop and attach attempt.
        ctx.pendingDrop={toy=held,remote=drop}
    end
    local ok,err=pcall(parse,part)
    if not ok then ctx.pendingDrop=nil;notify("Item Animate",tostring(err))else notify("Item Animate","Held item parsed. Choose Edit Item Animation to create keys.")end
end})
main:AddButton({Name="Pick Item with mouse",Callback=function()
    if gizmo then gizmo:setEditing(false)end
    setParsing(true);Window:SetVisible(false);notify("Item Animate","Click your toy. Escape cancels.")
end})
table.insert(lifecycle,input.InputBegan:Connect(function(key,processed)
    if not parsing then return end
    if key.KeyCode==Enum.KeyCode.Escape then setParsing(false);Window:SetVisible(true);return end
    if processed or key.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    setParsing(false)
    local ok,err=pcall(parse,LocalPlayer:GetMouse().Target)
    Window:SetVisible(true);if not ok then notify("Item Animate",tostring(err))end
end))
anchorList=main:AddDropdown({Name="Item anchor",Values={"HumanoidRootPart","Torso","Right Arm","Left Arm","Head","RightHand","LeftHand","UpperTorso"},Default="Right Arm",Multi=false,Persist=false,Callback=function(v)
    anchorName=v;local t=editor:current();if t then t.anchor=v end
end})
local rotationToggle
gizmo=createEditorGizmo({freezeCharacter=true,timeline=editor,name="FunalityItemAnimator",
    active=active,ensureReady=function()if not active()then notify("Item Animate","Enable the animation and wait for its items.");return false end;editor.playing=false;return true end,
    selection=function()local slot=slots[editor.selected];return editor.selected,slot and not slot.building and slot.part or nil end,
    targets=function()local list={};for i,s in ipairs(slots)do if not s.building then table.insert(list,{id=i,part=s.part})end end;return list end,
    select=function(i)editor.selected=i;editor:refresh()end,
    apply=function(i,world)
        editor.selected=i;local t=editor:current();local base=t and anchor(t.anchor);if not base then return end
        local f=base.CFrame:ToObjectSpace(world);local x,y,z=f:ToEulerAnglesXYZ()
        editor:capture({x=math.clamp(f.X,-100,100),y=math.clamp(f.Y,-100,100),z=math.clamp(f.Z,-100,100),rx=math.deg(x),ry=math.deg(y),rz=math.deg(z)})
    end,
    toggleRotation=function(v)rotationToggle:SetValue(v)end,
})
main:AddButton({Name="Edit Item Animation",Callback=function()gizmo:setEditing(not gizmo:isEditing())end})
rotationToggle=main:AddToggle({Name="Item rotation gizmo",Default=false,Persist=false,Callback=function(v)gizmo:setRotation(v)end})
main:AddParagraph({Name="Item animation workflow",Content="Hold a toy first, then press Parsing Item: the active grab is released and the same toy is animated. Pick Item with mouse is an optional alternative. Only selected existing items are used; this editor never spawns toys. Edit freezes your character until Done/Stop; item parts cannot collide with your avatar. Select a frame, move/rotate the proxy or enter XYZ/RXYZ: edits create keys automatically. Play interpolates all tracks; 0 to 360 rotation creates a full spin. Anchor Right Arm/RightHand to twirl a Kunai with the hand. Save preset stores the timeline; after loading, bind each preset track to an existing matching toy with Parsing Item. Missing items are never respawned. Selected toys are returned on Stop. Server ownership remains required for shared physics."})
end

if FunalityBoot then FunalityBoot:stage("Firework Editor")end
do
local tab=Window:DrawTab({Name="Firework Editor",Icon="move-3d"})
local main=tab:AddSection({Name="Parts",Position="left"})
local edit=tab:AddSection({Name="Edit selected",Position="right"})
local precision=tab:AddSection({Name="Fine adjustment",Position="right"})
local presets=tab:AddSection({Name="Editor presets",Position="left"})
local ctx=Rig.new("Firework Editor",main)
ctx.followOwnedSlots=true;ctx.inventoryMode="outside"
local entries,slots={},{}
local nextId,selected=1,nil
local rotation
local adding
local selecting=false
local controls={}
local list
local gizmo
local rotationToggle
local status=main:AddLabel("0 parts")
local presetName="my_layout"
local presetSelected=""
local function number(value,min,max)
    assert(type(value)=="number"and value==value and value>=min and value<=max,"Invalid editor coordinate.")
    return value
end
local function validate(data)
    assert(type(data)=="table"and data.schema==1 and type(data.parts)=="table"and #data.parts<=100,"Invalid Firework Editor preset.")
    assert(data.rotation==nil or type(data.rotation)=="boolean","Invalid rotation mode in editor preset.")
    local seen={}
    for _,entry in ipairs(data.parts)do
        number(entry.id,1,1000000);assert(entry.id%1==0 and not seen[entry.id],"Duplicate or invalid part ID.");seen[entry.id]=true
        for _,axis in ipairs({"x","y","z"})do number(entry[axis],-100,100)end
        for _,axis in ipairs({"rx","ry","rz"})do number(entry[axis],-180,180)end
    end
end
local function getSelected()
    for _,entry in ipairs(entries)do if entry.id==selected then return entry end end
end
local function refresh()
    local names={}
    for _,entry in ipairs(entries)do table.insert(names,"Part "..entry.id)end
    if #names==0 then names={"None"};selected=nil end
    list:SetValues(names)
    local entry=getSelected()
    if not entry and #entries>0 then entry=entries[1];selected=entry.id end
    list:SetDefault(entry and("Part "..entry.id)or"None")
    local free=inventoryCapacity()
    status:Edit(string.format("%d parts | %s free points",#entries,free and tostring(free)or"unknown"))
end
local function showEntry()
    local entry=getSelected()
    if not entry then return end
    selecting=true
    for key,control in pairs(controls)do control:SetValue(entry[key])end
    selecting=false
    if gizmo then gizmo:refresh()end
end
local function update(dt)
    local root=characterRoot()
    if not root then return end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-14*dt))or root.CFrame.Rotation
    local basis=CFrame.new(root.Position)*rotation
    for _,slot in ipairs(slots)do
        local e=slot.entry
        slot.part.CFrame=basis*CFrame.new(e.x,e.y,e.z)*CFrame.Angles(math.rad(e.rx),math.rad(e.ry),math.rad(e.rz))
        if slot.controlled then slot.part.Size=slot.controlled.Size+Vector3.new(.6,.6,.6)end
    end
    ctx:followSlots(slots,dt)
    if gizmo then gizmo:refresh()end
end
local function findSlot(id)
    for _,slot in ipairs(slots)do if slot.entry.id==id then return slot end end
end
local function makeSlot(entry,gen)
    ctx:check(gen)
    local target=ctx:resource(Instance.new("Part"))
    target.Name="FunalityEditorTarget";target.Anchored=true;target.Transparency=1
    target.CanCollide=false;target.CanQuery=false;target.CanTouch=false;target.Parent=Workspace
    local att=Instance.new("Attachment",target);att.Name="Attachment"
    local slot={entry=entry,part=target,building=true};table.insert(slots,slot)
    update(0)
    ctx:attach(slot,"FireworkSparkler",gen)
    slot.building=false
end
local function fillMissing(gen)
    local i=1
    while i<=#entries do
        ctx:check(gen)
        local entry=entries[i]
        if not findSlot(entry.id)then ctx:statusText("adding part "..entry.id);makeSlot(entry,gen)end
        i+=1
    end
end
local function addLive()
    if adding or ctx.working or not ctx.enabled then return end
    local gen=ctx.generation
    local token={};adding=token
    task.spawn(function()
        local ok,err=pcall(fillMissing,gen)
        if adding==token then adding=nil end
        if not ok then ctx:fail(err,gen)elseif ctx:active(gen)then ctx:statusText("active")end
    end)
end
ctx.onStop=function()if gizmo then gizmo:setEditing(false)end;adding=nil;rotation=nil;table.clear(slots)end
ctx:bindToggle(main,function(gen)
    ctx:leavePlot(gen)
    ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    fillMissing(gen)
    ctx:watchSlots(slots)
end)
list=main:AddDropdown({Name="Selected firework",Values={"None"},Default="None",Multi=false,Persist=false,Callback=function(v)
    selected=tonumber(tostring(v):match("^Part (%d+)$"));showEntry()
end})
main:AddButton({Name="Add FireworkSparkler",Callback=function()
    local ok,err=pcall(function()
        local free=inventoryCapacity()
        assert(free,"Inventory capacity is unavailable.")
        local reusable=0
        for _,folder in ipairs(ctx:inventoryFolders())do for _,toy in ipairs(folder:GetChildren())do
            if toy.Name=="FireworkSparkler"and not ToyUse[toy]and not toy:GetAttribute("AirflowPendingDelete")then reusable+=1 end
        end end
        assert(#entries+1<=#ctx.toys+reusable+math.floor(free/20),"Not enough inventory points for another layout part.")
    end)
    if not ok then notify("Firework Editor",err);return end
    if #entries>=100 then notify("Firework Editor","The layout limit is 100 parts.");return end
    local e={id=nextId,x=0,y=2,z=3,rx=0,ry=0,rz=0};nextId+=1
    table.insert(entries,e);selected=e.id;refresh();showEntry()
    if not ctx.enabled then ctx:start(ctx.builder);ctx:sync(true)else addLive()end
end})
main:AddButton({Name="Remove selected firework",Callback=function()
    if ctx.working or adding then notify("Firework Editor","Wait for the current add operation or press Stop first.");return end
    local entry=getSelected();if not entry then return end
    local slot=findSlot(entry.id)
    if slot then
        ctx:retireSlot(slot)
        local i=table.find(slots,slot);if i then table.remove(slots,i)end
        slot.part:Destroy()
        i=table.find(ctx.resources,slot.part);if i then table.remove(ctx.resources,i)end
    end
    table.remove(entries,table.find(entries,entry));selected=nil;refresh();showEntry()
end})
main:AddButton({Name="Clear firework layout",Callback=function()
    ctx:stop();ctx:sync(false);table.clear(entries);selected=nil;refresh()
end})
gizmo=createEditorGizmo({
    active=function()return ctx.enabled end,
    ensureReady=function()
        if #entries==0 then notify("Firework Editor","Add a FireworkSparkler first.");return false end
        if not ctx.enabled then ctx:start(ctx.builder);ctx:sync(true)end
        return true
    end,
    selection=function()
        local slot=selected and findSlot(selected)
        return selected,slot and not slot.building and slot.part or nil
    end,
    targets=function()
        local targets={}
        for _,slot in ipairs(slots)do if not slot.building and slot.part.Parent then table.insert(targets,{id=slot.entry.id,part=slot.part})end end
        return targets
    end,
    select=function(id)selected=id;refresh();showEntry()end,
    apply=function(id,frame)
        local root=characterRoot()
        if not root then return end
        for _,entry in ipairs(entries)do if entry.id==id then
            local basis=CFrame.new(root.Position)*(rotation or root.CFrame.Rotation)
            local relative=basis:ToObjectSpace(frame)
            local rx,ry,rz=relative:ToEulerAnglesXYZ()
            local function degrees(value)return(math.deg(value)+180)%360-180 end
            entry.x=math.clamp(relative.Position.X,-100,100);entry.y=math.clamp(relative.Position.Y,-100,100);entry.z=math.clamp(relative.Position.Z,-100,100)
            entry.rx=degrees(rx);entry.ry=degrees(ry);entry.rz=degrees(rz)
            showEntry();update(0);break
        end end
    end,
    toggleRotation=function(value)if rotationToggle then rotationToggle:SetValue(value)end end,
})
edit:AddButton({Name="Edit",Callback=function()gizmo:setEditing(not gizmo:isEditing())end})
rotationToggle=edit:AddToggle({Name="Rotation",Default=false,Callback=function(value)gizmo:setRotation(value)end})
for _,axis in ipairs({"x","y","z","rx","ry","rz"})do
    local angle=axis:sub(1,1)=="r"
    controls[axis]=precision:AddSlider({Name=(angle and"Rotation "or"Position ")..axis:sub(-1):upper(),
        Min=angle and -180 or -100,Max=angle and 180 or 100,Default=0,Round=angle and 0 or 1,Persist=false,
        Callback=function(v)local entry=getSelected();if entry and not selecting then entry[axis]=v end end})
end
precision:AddButton({Name="Place selected at mouse",Callback=function()
    local root,entry=characterRoot(),getSelected()
    if not(root and entry)then return end
    local hit=LocalPlayer:GetMouse().Hit
    if hit then
        local p=root.CFrame:PointToObjectSpace(hit.Position)
        entry.x=math.clamp(p.X,-100,100);entry.y=math.clamp(p.Y,-100,100);entry.z=math.clamp(p.Z,-100,100)
        showEntry()
    end
end})
local function snapshot()
    local parts={};for _,entry in ipairs(entries)do table.insert(parts,table.clone(entry))end
    return {schema=1,parts=parts,selected=selected,rotation=gizmo and gizmo:isRotation()or false}
end
local function apply(data)
    validate(data);ctx:stop();ctx:sync(false);table.clear(entries)
    nextId=1
    for _,entry in ipairs(data.parts)do table.insert(entries,table.clone(entry));nextId=math.max(nextId,entry.id+1)end
    selected=data.selected;if rotationToggle then rotationToggle:SetValue(data.rotation==true)end;refresh();showEntry()
end
Config:registerExtra("firework-editor",{get=snapshot,set=apply,validate=validate})
local presetValues=Config:listDocuments("editor");if #presetValues==0 then presetValues={"None"}end
presetSelected=presetValues[1]~="None"and presetValues[1]or""
local presetList=presets:AddDropdown({Name="Firework preset",Values=presetValues,Default=presetValues[1],Multi=false,Persist=false,Callback=function(v)presetSelected=v=="None"and""or v end})
presets:AddTextbox({Name="Firework preset name",Default=presetName,Finished=true,Persist=false,Callback=function(v)presetName=v end})
local function presetAction(fn)
    local ok,result=pcall(fn);notify("Firework Editor",ok and(result or"Done")or result)
end
presets:AddButton({Name="Save firework preset",Callback=function()presetAction(function()
    local name,where=Config:saveDocument("editor",presetName,snapshot())
    local values=Config:listDocuments("editor");presetList:SetValues(values);presetList:SetDefault(name)
    return"Saved "..name.." ("..where..")"
end)end})
presets:AddButton({Name="Load firework preset",Callback=function()presetAction(function()
    apply(Config:readDocument("editor",presetSelected~=""and presetSelected or presetName))
    return"Layout loaded. Enable Firework Editor to spawn it."
end)end})
presets:AddButton({Name="Delete firework preset",Callback=function()presetAction(function()
    Config:deleteDocument("editor",presetSelected~=""and presetSelected or presetName)
    local values=Config:listDocuments("editor");if #values==0 then values={"None"}end
    presetList:SetValues(values);presetList:SetDefault(values[1]);return"Preset deleted."
end)end})
edit:AddParagraph({Name="Placement",Content="Press Edit, then drag a firework directly with the cursor or use its movement arrows. Turn Rotation on to rotate with the rings. Use the floating Rotation/Done toolbar or Escape to finish. Numeric fine adjustment is optional; presets save all mouse edits."})
end

if FunalityBoot then FunalityBoot:stage("Tail")end
do
local tab=Window:DrawTab({Name="Tail",Icon="wind"})
local main=tab:AddSection({Name="Tail",Position="left"})
local options=tab:AddSection({Name="Tail settings",Position="right"})
local ctx=Rig.new("Tail",main);ctx.followOwnedSlots=true
local material="FireworkSparkler"
local count,length,speed,amplitude=8,16,1.1,2.4
local react=true
local offsetX,offsetY,offsetZ,pitch,followSpeed=0,0,0,0,45
local slots={}
local frame,phase,motion=nil,0,0
ctx.prepareToy=function(toy)
    if toy.Name~="NinjaKunai"then return end
    for _,part in ipairs(toy:GetDescendants())do
        if part:IsA("BasePart")then ctx:property(part,"CanTouch",false)end
        if part:IsA("WeldConstraint")and part.Name=="StickyWeld"then ctx:property(part,"Enabled",false)end
    end
end
local function update(dt)
    local root=characterRoot();if not root then return end
    -- Keep translation attached to the avatar; only smooth its rotation.
    local rotation=frame and frame.Rotation:Lerp(root.CFrame.Rotation,1-math.exp(-followSpeed*dt))or root.CFrame.Rotation
    frame=CFrame.new(root.Position)*rotation
    local base=frame*CFrame.new(offsetX,offsetY,offsetZ)*CFrame.Angles(-math.rad(pitch),0,0)
    local humanoid=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local velocity=root.AssemblyLinearVelocity
    local moving=math.max(Vector3.new(velocity.X,0,velocity.Z).Magnitude,humanoid and humanoid.MoveDirection.Magnitude*humanoid.WalkSpeed or 0)
    local wanted=react and math.clamp(moving/16,0,1)or 0
    motion+=(wanted-motion)*(1-math.exp(-7*dt))
    phase+=dt*math.pi*2*speed*(.45+motion*1.55)
    local function point(t)
        return base:PointToWorldSpace(Vector3.new(math.sin(phase-t*math.pi*1.4)*amplitude*t^1.2,
            -.8+1.8*t+math.cos(phase*.7-t*3)*.35*t,1+length*t))
    end
    for i,slot in ipairs(slots)do slot.part.CFrame=segmentFrame(point((i-1)/#slots),point(i/#slots),base.UpVector)end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()table.clear(slots);frame=nil;motion=0 end
ctx:bindToggle(main,function(gen)
    ctx.inventoryMode=material=="FireworkSparkler"and"outside"or nil
    if ctx.inventoryMode=="outside"then ctx:leavePlot(gen)end
    local total=ctx:fitToyCount(material,count,1)
    for i=1,total do table.insert(slots,{part=newRigTarget(ctx,"FunalityTail"),building=true})end
    phase=0;update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..total)
        ctx:attach(slot,material,gen,material=="FireworkSparkler"and alignPartLength or alignToyLength)
        slot.building=false
    end
    ctx:watchSlots(slots)
end)
local function rebuild()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Tail","Enable or Retry Tail to rebuild.")end
end
options:AddDropdown({Name="Tail toy",Values={"FireworkSparkler","NinjaKunai"},Default=material,Multi=false,Callback=function(v)
    if material~=v then material=v;rebuild()end
end})
options:AddToggle({Name="React to move",Default=true,Callback=function(v)react=v end})
sectionSlider(options,"Tail items",1,32,8,function(v)v=math.floor(v);if v~=count then count=v;rebuild()end end)
sectionSlider(options,"Tail length",4,45,16,function(v)length=v end,1)
sectionSlider(options,"Tail speed",.1,4,1.1,function(v)speed=v end,2)
sectionSlider(options,"Tail swing",0,8,2.4,function(v)amplitude=v end,1)
sectionSlider(options,"Tail position X",-25,25,0,function(v)offsetX=v end,1)
sectionSlider(options,"Tail position Y",-25,25,0,function(v)offsetY=v end,1)
sectionSlider(options,"Tail position Z",-25,25,0,function(v)offsetZ=v end,1)
sectionSlider(options,"Tail pitch (up / down)",-90,90,0,function(v)pitch=v end)
sectionSlider(options,"Tail follow response",20,100,45,function(v)followSpeed=v end)
main:AddParagraph({Name="Movement",Content="Position follows your avatar immediately; rotation uses a fast adjustable response. XYZ offsets and pitch update live (positive pitch lifts the tail). React to move speeds up the wag while walking. Sparkler costs 20 points; Kunai costs 5. Toy/count changes require Retry."})
end

if FunalityBoot then FunalityBoot:stage("Hand")end
do
local function initializeHand()
local tab=Window:DrawTab({Name="Hand",Icon="hand"})
local main=tab:AddSection({Name="Hand",Position="left"})
local pose=tab:AddSection({Name="Fingers",Position="right"})
local settings=tab:AddSection({Name="Position and control",Position="left"})
local ctx=Rig.new("Hand",main);ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true
local input=game:GetService("UserInputService")
local mode="Mini"
local distance,height=22,8
local ladderLength,palletSize,palletThickness=22,11.35,1
local slots,fingers={},{}
local names={"Thumb","Index","Middle","Ring","Little"}
local binds={"One","Two","Three","Four","Five"}
local sliders={}
local rest={50,50,50,50,50}
local relaxed={{12,65,35},{18,85,35},{6,92,42},{26,84,38},{52,62,35}}
local splay={-42,-12,-3,6,20}
local curls=table.clone(rest)
local rotation
local tokens,cursor=0,0
local animation="Manual"
local animationTime=0
local animationFrame=CFrame.new()
local applyingPose=false
local carry,controlToggle
local controlSync=false
local carryHeight=8
local lastBasis,releaseBasis,releaseTime
local function airborne(hum)
    local ok,state=pcall(function()return hum:GetState()end)
    return hum.FloorMaterial==Enum.Material.Air or(ok and(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
end
local function ease(t)t=math.clamp(t,0,1);return t*t*(3-2*t)end
local function syncControl(value)
    controlSync=true
    if controlToggle then controlToggle:SetValue(value)end
    controlSync=false
end
function ctx:releaseCarry()
    local previous=carry;carry=nil
    if SharedState.HandCarry==self then SharedState.HandCarry=nil end
    syncControl(false)
    if not previous then return end
    local hum,root=previous.hum,previous.root
    -- Restore only our own height lease. Never lower a replacement character
    -- or overwrite a controller that has already changed HipHeight.
    if hum.Parent and hum.HipHeight==previous.appliedHeight then
        if root.Parent and LocalPlayer.Character==previous.character and hum.Health>0 and not airborne(hum)then
            root.CFrame=CFrame.new(root.Position-Vector3.new(0,previous.lift,0))*root.CFrame.Rotation
        end
        hum.HipHeight=previous.originalHeight
    end
    local saved=self.properties[hum]
    if saved then saved.HipHeight=nil end
    releaseBasis=lastBasis;releaseTime=0
end
local function enterCarry()
    assert(ctx.ready and ctx.enabled,"Enable Hand and wait for the build before turning on Control.")
    for _,other in ipairs(FunControllers)do
        if other~=ctx and(other.title=="Spider Legs"or other.title=="Centipede"or other.title=="Control All"or other.title=="UFO"or other.title=="Realistic Cat"or other.title=="Mech Suit")and(other.enabled or other.working)then other:stop();other:sync(false)end
    end
    local character=LocalPlayer.Character
    local root=characterRoot()
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    assert(root and hum and hum.Health>0,"Character is unavailable for Hand Control.")
    assert(not root.Anchored and not hum.PlatformStand and not hum.SeatPart,"Leave the seat or other movement editor before Hand Control.")
    local leg=character:FindFirstChild("Left Leg")
    carry={character=character,root=root,hum=hum,originalHeight=hum.HipHeight,appliedHeight=hum.HipHeight,lift=0,
        footOffset=root.Size.Y*.5+(leg and leg.Size.Y or 2),time=0,airTime=0,open=0,height=carryHeight,
        wasAir=airborne(hum),pickup=lastBasis}
    SharedState.HandCarry=ctx;releaseBasis=nil
end
local function carryFrame(dt)
    local c=carry
    local root,hum=c.root,c.hum
    if LocalPlayer.Character~=c.character or not root.Parent or not hum.Parent or hum.Health<=0 or root.Anchored or hum.PlatformStand or hum.SeatPart or hum.HipHeight~=c.appliedHeight then
        ctx:releaseCarry();return nil
    end
    c.time+=dt
    local air=airborne(hum)
    c.height+=(carryHeight-c.height)*(1-math.exp(-12*dt))
    -- Slide beneath the feet before raising the avatar, rather than lifting
    -- it while the palm is still behind its back.
    local lift=c.height*ease((c.time-.28)/.5)
    local delta=lift-c.lift;c.lift=lift
    c.appliedHeight=c.originalHeight+lift;ctx:property(hum,"HipHeight",c.appliedHeight)
    -- The avatar remains the native walking/jumping controller. Only pickup
    -- height changes translate it; the toy palm cannot collide or fling it.
    if math.abs(delta)>.00001 then root.CFrame=CFrame.new(root.Position+Vector3.new(0,delta,0))*root.CFrame.Rotation end
    local feetY=root.Position.Y-c.footOffset-palletThickness*.5-.08
    if not c.groundY then c.groundY=feetY end
    if air and not c.wasAir then c.airTime=0 end
    c.airTime=air and(c.airTime+dt)or 0
    local throw=air and math.sin(math.clamp(c.airTime/.4,0,1)*math.pi)or 0
    local wantedY=feetY
    if air then wantedY=math.clamp(c.groundY+throw*2.2,feetY-12,feetY)else c.groundY=feetY end
    c.palmY=c.palmY and(c.palmY+(wantedY-c.palmY)*(1-math.exp(-18*dt)))or wantedY
    c.open+=((air and .9 or 0)-c.open)*(1-math.exp(-14*dt))
    c.wasAir=air
    local heading=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if heading.Magnitude<.001 then heading=Vector3.new(0,0,-1)end
    local targetRotation=CFrame.lookAt(Vector3.zero,heading.Unit)
    c.rotation=c.rotation and c.rotation:Lerp(targetRotation,1-math.exp(-9*dt))or targetRotation
    local frame=CFrame.new(root.Position.X,c.palmY,root.Position.Z)*c.rotation*CFrame.Angles(math.rad(90-throw*10),0,0)
    return c.pickup and c.pickup:Lerp(frame,ease(c.time/.28))or frame
end
local function keyName(v)return typeof(v)=="EnumItem"and v.Name or tostring(v):gsub("^Enum%.KeyCode%.","")end
local function applyPose(name,values)
    animation=name;animationTime=0;applyingPose=true
    for i,value in ipairs(values)do sliders[i]:SetValue(value)end
    applyingPose=false
end
local function update(dt)
    local root=characterRoot();if not root then return end
    rotation=rotation and rotation:Lerp(root.CFrame.Rotation,1-math.exp(-9*dt))or root.CFrame.Rotation
    local width=palletSize
    local palmHeight=palletSize
    animationTime+=dt
    local wanted=CFrame.new()
    if animation=="Wave"then
        local angle=math.sin(animationTime*math.pi*2*.75)*math.rad(26)
        local wrist=Vector3.new(0,-palmHeight*.5,0)
        wanted=CFrame.new(wrist)*CFrame.Angles(0,0,angle)*CFrame.new(-wrist)
    elseif animation=="Like"then
        wanted=CFrame.Angles(math.rad(-25),0,0)*CFrame.Angles(0,0,math.rad(42))
    end
    animationFrame=animationFrame:Lerp(wanted,1-math.exp(-10*dt))
    local basis=carry and carryFrame(dt)
    if not basis then
        basis=CFrame.new(root.Position)*rotation*CFrame.new(0,height,distance)*CFrame.Angles(math.rad(25),0,0)*animationFrame
        if releaseBasis then
            releaseTime+=dt;basis=releaseBasis:Lerp(basis,ease(releaseTime/.45))
            if releaseTime>=.45 then releaseBasis=nil end
        end
    end
    lastBasis=basis
    for i,finger in ipairs(fingers)do
        local target=finger.target*(carry and(1-carry.open)or 1)
        finger.current+=(target-finger.current)*(1-math.exp(-12*dt))
        local base
        if i==1 then base=CFrame.new(width*.48,-palmHeight*.2,0)*CFrame.Angles(0,0,math.rad(splay[i]))*CFrame.Angles(0,math.rad(25),0)
        else base=CFrame.new((3.5-i)*width*.29,palmHeight*.46,0)*CFrame.Angles(0,0,math.rad(splay[i]))end
        local current=basis*base
        for j,slot in ipairs(finger.slots)do
            local curl=finger.current
            -- Distinct resting joints reproduce the reference's arched middle
            -- finger and lower little finger, with coordinated open/fist motion.
            local t=math.clamp(curl<=.5 and curl*2 or(curl-.5)*2,0,1)
            t=t*t*(3-2*t)
            local restAngle=relaxed[i][j]
            local angle=curl<=.5 and restAngle*t or restAngle+(({75,110,70})[j]-restAngle)*t
            current=current*CFrame.Angles(-math.rad(angle),0,0)
            local a=current.Position
            local b=current:PointToWorldSpace(Vector3.new(0,slot.length or ladderLength,0))
            -- Proximal ladders show their narrow edge; folded sections show rungs.
            local normal=j==1 and current.RightVector or current.LookVector
            slot.part.CFrame=segmentFrame(a,b,normal)
            current=current*CFrame.new(0,slot.length or ladderLength,0)
        end
    end
    for _,slot in ipairs(slots)do if slot.palm then
        local p=Vector3.zero
        slot.part.CFrame=basis*CFrame.fromMatrix(p,Vector3.xAxis,-Vector3.zAxis,Vector3.yAxis)
    end end
    tokens=math.min(2,tokens+dt*9)
    while tokens>=1 and #slots>0 do cursor=cursor%#slots+1;local s=slots[cursor];if s.controlled and s.controlled.Parent then askOwner(s.controlled,true)end;tokens-=1 end
    ctx:followSlots(slots,dt)
    for _,slot in ipairs(slots)do if not slot.building and(not slot.toy or not slot.toy.Parent)then ctx:repairSlot(slot);break end end
end
local function align(slot,toy,part,attachment)
    if slot.palm then
        alignToyPanel(slot,toy,part,attachment)
        local _,size=toy:GetBoundingBox();local dims={size.X,size.Y,size.Z};table.sort(dims);palletSize=dims[2];palletThickness=dims[1]
    else
        local bounds,size=toy:GetBoundingBox()
        local axes={bounds.RightVector*size.X,bounds.UpVector*size.Y,bounds.LookVector*size.Z}
        local length=axes[1]
        for k=2,3 do if axes[k].Magnitude>length.Magnitude then length=axes[k]end end
        local normal,smallest=nil,math.huge
        for k=1,3 do
            if math.abs(axes[k].Unit:Dot(length.Unit))<.1 and axes[k].Magnitude<=smallest+.001 then normal=axes[k].Unit;smallest=axes[k].Magnitude end
        end
        attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+length.Unit,normal))
        slot.length=length.Magnitude;ladderLength=slot.length
    end
    update(0)
end
function ctx:toyCost(name)return(name=="LadderLightBrown"or name=="PalletLightBrown")and 5 or nil end
ctx.onStop=function()
    ctx:releaseCarry();lastBasis=nil;releaseBasis=nil
    table.clear(slots);table.clear(fingers);rotation=nil;ctx.ready=false;tokens=0;cursor=0;animationFrame=CFrame.new();animationTime=0
end
ctx:bindToggle(main,function(gen)
    local count=mode=="Big"and 3 or 2
    ctx.needsPlot=mode=="Big";ctx.inventoryMode=mode=="Mini"and"outside"or nil
    if ctx.needsPlot then
        ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
        local folder=Workspace.PlotItems:FindFirstChild(ctx.plot.Name)
        assert(15+(#folder:GetChildren()+1+5*count)*5<=600,"Not enough free house points for the hand.")
    else
        ctx:leavePlot(gen)
        local free=inventoryCapacity();assert(free and free>=(1+5*count)*5,"Mini Hand needs 55 free inventory points.")
    end
    table.insert(slots,{palm=true,part=newRigTarget(ctx,"FunalityHand Palm"),building=true})
    for i=1,5 do
        local target=curls[i]/100
        local finger={target=target,current=target,slots={}};fingers[i]=finger
        for j=1,count do
            local slot={finger=i,joint=j,part=newRigTarget(ctx,"FunalityHand "..names[i].." "..j),building=true}
            table.insert(slots,slot);table.insert(finger.slots,slot)
        end
    end
    update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do ctx:statusText("building "..i.."/"..#slots);ctx:attach(slot,slot.palm and"PalletLightBrown"or"LadderLightBrown",gen,align);slot.building=false end
    ctx.ready=true;update(0)
    ctx:listen(input.InputBegan,function(key,processed)
        if processed or input:GetFocusedTextBox()or Window.Toggle~=false or PointerState.editing then return end
        for i,name in ipairs(binds)do if key.KeyCode==Enum.KeyCode[name]then sliders[i]:SetValue(curls[i]>=90 and 0 or 100)end end
    end)
end)
settings:AddDropdown({Name="Hand mode",Values={"Mini","Big"},Default="Mini",Multi=false,Callback=function(v)
    if mode~=v then mode=v;if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Hand","Enable or Retry Hand to rebuild the selected mode.")end end
end})
sectionSlider(settings,"Hand distance",5,120,22,function(v)distance=v end,1)
sectionSlider(settings,"Hand height",-30,100,8,function(v)height=v end,1)
controlToggle=settings:AddToggle({Name="Control",Default=false,Persist=false,Callback=function(v)
    if controlSync then return end
    if not v then ctx:releaseCarry();return end
    if carry then return end
    local ok,err=pcall(enterCarry)
    if not ok then ctx:releaseCarry();notify("Hand",tostring(err))end
end})
sectionSlider(settings,"Control height",2,40,8,function(v)carryHeight=v end,1)
settings:AddParagraph({Name="Control movement",Content="Build Hand, then turn on Control. The palm picks you up and stays under your feet while WASD/mobile movement and normal jumping remain active. Jumping gives the wrist an upward stroke and opens the fingers, then catches you on landing. Control height sets the lift above normal walking height; Hand distance/height position the hand when Control is off. Other movement rigs end Control. Off/Stop restores your original character height. Finger poses remain editable; automatic wrist gestures resume after leaving Control."})
for i,name in ipairs(names)do
    sliders[i]=sectionSlider(pose,name.." curl",0,100,rest[i],function(v)curls[i]=v;if fingers[i]then fingers[i].target=v/100 end;if not applyingPose then animation="Manual"end end,1)
    pose:AddKeybind({Name=name.." key",Default=binds[i],Callback=function(v)binds[i]=keyName(v)end})
end
for _,preset in ipairs({{"Relax Hand",rest},{"Open Hand",{0,0,0,0,0}},{"Hand fist",{100,100,100,100,100}},{"Middle finger",{100,100,15,100,100}}})do
    pose:AddButton({Name=preset[1],Callback=function()applyPose("Manual",preset[2])end})
end
pose:AddButton({Name="Wave Hand",Callback=function()
    if animation=="Wave"then applyPose("Manual",rest)else applyPose("Wave",{12,12,10,12,15})end
end})
pose:AddButton({Name="Like Hand",Callback=function()applyPose("Like",{0,100,100,100,100})end})
pose:AddButton({Name="Stop hand animation",Callback=function()applyPose("Manual",rest)end})
main:AddParagraph({Name="Hand controls",Content="One native pallet forms the palm. Mini: two ladders per finger, built outside (55 points). Big: three ladders per finger, built in a house (80 points). Fingers start in the relaxed, hooked reference pose; Relax Hand restores it. Finger keys toggle open/closed; sliders set partial curls. Wave Hand opens the fingers and waves from the wrist (click again to stop). Like Hand turns the straight thumb upward with the other fingers closed. A pose, key or slider returns to manual control; Stop hand animation restores the relaxed pose. Native ladder lengths are preserved and each joint stays connected."})
end
initializeHand()
end

if FunalityBoot then FunalityBoot:stage("Realistic Cat")end
do
local function initializeRealisticCat()
local tab=Window:DrawTab({Name="Realistic Cat",Icon="cat"})
local main=tab:AddSection({Name="Realistic Cat",Position="left"})
local options=tab:AddSection({Name="Materials",Position="right"})
local ctx=Rig.new("Realistic Cat",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
ctx.keepPositionConstraints=true
ctx.followMaxLinearVelocity=60;ctx.followMaxAngularVelocity=4
local slots={}
local holding={slots={},tokens=0,cursor=1,poses=setmetatable({},{__mode="k"}),byToy=setmetatable({},{__mode="k"})}
local televisionOverride=""
local base
local motion={enabled=true,ready=false,ladderLength=22}
local palletScale
local function face(position,normal,tangent)
    normal=normal.Unit
    tangent=tangent-normal*tangent:Dot(normal)
    if tangent.Magnitude<.001 then tangent=normal:Cross(Vector3.xAxis)end
    tangent=tangent.Unit
    return CFrame.fromMatrix(position,tangent,normal,tangent:Cross(normal))
end
local function shape()
    local parts={}
    local function panel(role,material,position,normal,tangent)
        table.insert(parts,{role=role,material=material,frame=face(position,normal,tangent or Vector3.xAxis)})
    end
    local function ellipsoid(role,material,center,radii,levels,sides)
        for _,latitude in ipairs(levels)do
            local c=math.cos(latitude)
            for i=0,sides-1 do
                local a=i*math.pi*2/sides
                local direction=Vector3.new(c*math.cos(a),math.sin(latitude),c*math.sin(a))
                local position=center+Vector3.new(direction.X*radii.X,direction.Y*radii.Y,direction.Z*radii.Z)
                local normal=Vector3.new(direction.X/radii.X,direction.Y/radii.Y,direction.Z/radii.Z)
                panel(role,material,position,normal,Vector3.new(-math.sin(a),0,math.cos(a)))
            end
        end
    end
    -- Dense pallet shell with overlapping longitudinal rows and closed end caps.
    for row,z in ipairs({-16,-8,0,8,16})do
        local factor=math.sqrt(1-(z/25)^2)
        for i=0,7 do
            local angle=i*math.pi/4
            local position=Vector3.new(13*factor*math.cos(angle),27+9.5*factor*math.sin(angle),z)
            local normal=Vector3.new(position.X/169,(position.Y-27)/90.25,z/625)
            panel("ribcage","pallet",position,normal,Vector3.zAxis)
            if row%2==0 then parts[#parts].frame*=CFrame.Angles(0,math.pi*.5,0)end
        end
    end
    for _,side in ipairs({-1,1})do
        for _,x in ipairs({-4.5,4.5})do
            for _,y in ipairs({-3.5,3.5})do panel("body end","pallet",Vector3.new(x,27+y,side*19.5),Vector3.new(0,0,side),Vector3.xAxis)end
        end
    end
    panel("body core","pallet",Vector3.new(0,27,0),Vector3.yAxis)
    for _,side in ipairs({-1,1})do
        for _,z in ipairs({11,18})do panel("haunch","pallet",Vector3.new(side*12.5,25,z),Vector3.new(side,.12,.1),Vector3.yAxis)end
        panel("neck","pallet",Vector3.new(side*6.5,35,-22),Vector3.new(side,.25,-.1),Vector3.yAxis)
    end
    ellipsoid("head","pallet",Vector3.new(0,44,-31),Vector3.new(10,6,9),{0},8)
    for _,side in ipairs({-1,1})do
        for _,x in ipairs({-4.5,4.5})do
            for _,z in ipairs({-4,4})do panel("head cap","pallet",Vector3.new(x,44+side*5.2,-31+z),Vector3.new(0,side,0),Vector3.xAxis)end
        end
    end
    for _,side in ipairs({-1,1})do
        for _,front in ipairs({true,false})do
            local x,z=side*10,front and -16 or 15
            local pawZ=front and -20 or 13
            local foot=Vector3.new(x,3,pawZ)
            local up=(Vector3.new(x,25,z)-foot).Unit
            local bone=segmentFrame(foot,foot+up*22,Vector3.xAxis)
            -- Three close-fitting panels share the ladder's frame, not a separate hip transform.
            for i=0,2 do
                local angle=i*math.pi*2/3
                local normal=bone.RightVector*math.cos(angle)+bone.UpVector*math.sin(angle)
                local position=bone.Position+normal*2.4+up*(i==2 and -3 or 3)
                panel(front and "foreleg"or"hindleg","tv",position,normal,up)
                parts[#parts].skinFrame=bone:ToObjectSpace(parts[#parts].frame)
            end
            panel("paw","pallet",Vector3.new(x,3,pawZ),Vector3.yAxis)
            panel("toe","tv",Vector3.new(x,4.2,pawZ-3),Vector3.new(0,.95,-.2),Vector3.xAxis)
            table.insert(parts,{role="leg bone",material="ladder",frame=segmentFrame(foot,foot+up*22,Vector3.xAxis)})
        end
        panel("muzzle","pallet",Vector3.new(side*4.5,42,-40.8),Vector3.new(side*.2,.2,-1),Vector3.xAxis)
        panel("cheek","pallet",Vector3.new(side*8,42.5,-38.5),Vector3.new(side*.65,.1,-1),Vector3.yAxis)
        local eye=face(Vector3.new(side*6,47,-41.3),Vector3.new(side*.2,.1,-1),Vector3.xAxis)*CFrame.Angles(0,0,math.rad(side*78))
        table.insert(parts,{role="eye",material="tv",frame=eye})
        panel("brow","tv",Vector3.new(side*6.5,49,-38),Vector3.new(side*.2,.6,-1),Vector3.xAxis)
        for _,edge in ipairs({-1,1})do
            local ear=face(Vector3.new(side*12+edge*.6,53.8,-30),Vector3.new(0,0,-1),Vector3.xAxis)*CFrame.Angles(0,math.rad(edge*36),0)
            table.insert(parts,{role="ear",material="pallet",frame=ear})
        end
        for _,whisker in ipairs({-1,1})do
            local from=Vector3.new(side*7,42,-41.7)
            local tip=Vector3.new(side*28,42+whisker*3,-43)
            table.insert(parts,{role="whisker",material="ladder",frame=segmentFrame(from,tip,Vector3.yAxis)})
        end
    end
    panel("nose","tv",Vector3.new(0,43,-42.5),Vector3.new(0,-.3,-1),Vector3.xAxis)
    local tail=Vector3.new(0,28,20)
    for i=1,3 do
        local direction=Vector3.new(0,.65+(i-1)*.14,.75-(i-1)*.48).Unit
        local tip=tail+direction*22
        table.insert(parts,{role="tail",tailIndex=i,material="ladder",frame=segmentFrame(tail,tip,Vector3.xAxis)})
        tail=tip
    end
    return parts
end
local layout=shape()
local HOUSE_POINTS,RESERVED_POINTS,TOY_POINTS,MAX_TOYS=600,15,5,115
local function checkBudget(tv,plot)
    assert(#layout<=MAX_TOYS and #layout*TOY_POINTS<=HOUSE_POINTS-RESERVED_POINTS,"Cat layout exceeds the 585-point house budget.")
    local wanted={[tv]=0,PalletLightBrown=0,LadderLightBrown=0}
    for _,item in ipairs(layout)do
        local name=item.material=="tv"and tv or(item.material=="pallet"and"PalletLightBrown"or"LadderLightBrown")
        wanted[name]+=1
    end
    local items=Workspace:FindFirstChild("PlotItems")
    local folder=plot and items and items:FindFirstChild(plot.Name)
    local occupied,reusable=0,{}
    for _,toy in ipairs(folder and folder:GetChildren()or{})do
        if toy:IsA("Model")or toy:IsA("BasePart")then
            occupied+=TOY_POINTS
            local part=ctx:toyPart(toy)
            if wanted[toy.Name]and not ToyUse[toy]and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete")and part and not part.Anchored then reusable[toy.Name]=(reusable[toy.Name]or 0)+1 end
        end
    end
    local fresh=0
    for name,count in pairs(wanted)do fresh+=math.max(0,count-(reusable[name]or 0))end
    local used=math.max(RESERVED_POINTS,occupied)
    assert(used+fresh*TOY_POINTS<=HOUSE_POINTS,string.format("House has %d free points; Cat needs %d for new toys. Clear house toys, then Retry.",HOUSE_POINTS-used,fresh*TOY_POINTS))
end
local function televisionName()
    -- Verified game catalog entry: FakeName="Flatscreen Television", SpacePoints=5.
    return televisionOverride~=""and televisionOverride or"TelevisionFlatscreen"
end
function ctx:resolveToyRoot(toy)
    if toy.Name~=televisionName()then return toyRoot(toy)end
    local best,score,bestVisible
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and not piece.Anchored then
            local value=piece.Size.X*piece.Size.Y*piece.Size.Z
            local visible=piece.Transparency<.99
            if not best or(visible and not bestVisible)or(visible==bestVisible and value>score)then best=piece;score=value;bestVisible=visible end
        end
    end
    return bestVisible and best or nil
end
function ctx:ownsPhysics(part)
    if not part or not part.Parent or part.Anchored then return false end
    local native=RuntimeEnvironment.isnetworkowner
    if type(native)=="function"then
        local ok,result=pcall(native,part)
        if ok and type(result)=="boolean"then return result end
    end
    local ok,age=pcall(function()return part.ReceiveAge end)
    return ok and age==0
end
function ctx:claim(part,gen)
    local deadline=os.clock()+3
    repeat
        self:check(gen);askOwner(part,true)
        if self:ownsPhysics(part)then return end
        task.wait(.15)
    until os.clock()>deadline or not part.Parent
    error("Cat could not control "..part.Name.." (anchored="..tostring(part.Anchored)..", ReceiveAge="..tostring(part.ReceiveAge).."). Retry after taking the toy.",0)
end
local counts={pallet=0,ladder=0,tv=0}
for _,item in ipairs(layout)do counts[item.material]+=1 end
main:AddParagraph({Name="Cat build",Content=string.format("%d pallets form the body and rounded head; %d televisions detail the legs and face; %d ladders form the long tail, leg supports and whiskers. Total %d toys, %d house points; 15 reserved, 10 spare. Movement starts with the player inside the head. Space prepares a jump; C sits and wraps the tail.",counts.pallet,counts.tv,counts.ladder,#layout,#layout*TOY_POINTS)})
options:AddTextbox({Name="Cat television toy name",Default="",Placeholder="TelevisionFlatscreen (default)",Finished=true,Callback=function(v)televisionOverride=tostring(v):match("^%s*(.-)%s*$")end})
local movement=tab:AddSection({Name="Movement",Position="left"})
local input=game:GetService("UserInputService")
motion.speed=12;motion.jumpPower=70;motion.prepareTime=.28
motion.turnSpeed=3;motion.jumpDash=20;motion.gaitTempo=1;motion.faceAmount=1;motion.blink=true
motion.tailSway=26;motion.tailSpeed=.8;motion.sitKey="C"
local sitControl
local function scaled(frame,scale)return CFrame.new(frame.Position*scale)*frame.Rotation end
local function around(point,rotation)return CFrame.new(point)*rotation*CFrame.new(-point)end
local function ease(t)t=math.clamp(t,0,1);return t*t*t*(t*(t*6-15)+10)end
local function airState(hum)
    local ok,state=pcall(function()return hum:GetState()end)
    return hum.FloorMaterial==Enum.Material.Air or(ok and(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall))
end
function motion:requestJump(button)
    if not self.ready or self.phase=="Preparing"or self.phase=="Airborne"or self.phase=="Landing"then return end
    if not button and(Window.Toggle~=false or PointerState.editing or input:GetFocusedTextBox())then return end
    if airState(self.hum)then return end
    self.phase="Preparing";self.elapsed=0;self.sitting=false
    if sitControl then sitControl:SetValue(false)end
    self.hum.Jump=false
end
function motion:toggleSit()
    if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return end
    sitControl:SetValue(not self.sitting)
end
function motion:bindInput()
    local ok,actions=pcall(function()return game:GetService("ContextActionService")end)
    self.actions=ok and actions or nil;self.bound=false
    if not self.actions then return end
    self.actions:UnbindAction("FunalityCatJump");self.actions:UnbindAction("FunalityCatSit")
    self.actions:BindActionAtPriority("FunalityCatJump",function(_,state)
        if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then self:requestJump(false)end
        return Enum.ContextActionResult.Sink
    end,false,3000,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
    self.actions:BindActionAtPriority("FunalityCatSit",function(_,state)
        if not self.ready or Window.Toggle~=false or input:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then self:toggleSit()end
        return Enum.ContextActionResult.Sink
    end,false,3000,Enum.KeyCode[self.sitKey],Enum.KeyCode.ButtonB)
    self.bound=true
end
function motion:enter(gen)
    if not self.enabled or self.ready then return end
    ctx:check(gen)
    self.root=characterRoot();self.character=LocalPlayer.Character
    self.hum=self.character and self.character:FindFirstChildOfClass("Humanoid")
    assert(self.root and self.hum,"Character is unavailable for Cat movement.")
    local hum=self.hum
    self.original={}
    for _,key in ipairs({"HipHeight","WalkSpeed","JumpPower","UseJumpPower","AutoRotate"})do self.original[key]={value=hum[key]}end
    local ok,jump=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end)
    self.originalJump=not ok or jump
    local leg=self.character:FindFirstChild("Left Leg")
    self.nativeHeight=self.root.Size.Y*.5+(leg and leg.Size.Y or 2)+(hum.HipHeight or 0)
    self.scale=palletScale or 1
    self.phase="Ground";self.elapsed=0;self.time=0;self.cycle=0;self.sit=0;self.charge=0;self.gait=0;self.sitting=false
    self.rotation=base.Rotation;self.lastBasis=base;self.tailDirections={};self.tailRights={};self.feet={};self.airBlend=0;self.reach=0;self.launch=0
    self.debug=ctx:resource(Instance.new("Folder"));self.debug.Name="FunalityCatMotionState";self.debug.Parent=Workspace
    self.ready=true
    ctx:property(hum,"AutoRotate",true);ctx:property(hum,"UseJumpPower",true)
    ctx:property(hum,"WalkSpeed",self.speed);ctx:property(hum,"JumpPower",self.jumpPower)
    ctx:property(hum,"HipHeight",self.original.HipHeight.value+44*self.scale-self.nativeHeight)
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false);hum.Jump=false
    self.root.CFrame=CFrame.new(base:PointToWorldSpace(Vector3.new(0,44,-31)*self.scale))*self.rotation
    self.root.AssemblyLinearVelocity=Vector3.zero;self.root.AssemblyAngularVelocity=Vector3.zero
    self:bindInput()
    self.inputConnections={}
    table.insert(self.inputConnections,ctx:listen(input.InputBegan,function(key,processed)
        if processed or self.bound or not self.ready then return end
        if key.KeyCode==Enum.KeyCode.Space or key.KeyCode==Enum.KeyCode.ButtonA then self:requestJump(false)
        elseif key.KeyCode==Enum.KeyCode[self.sitKey]or key.KeyCode==Enum.KeyCode.ButtonB then self:toggleSit()end
    end))
    if input.JumpRequest then table.insert(self.inputConnections,ctx:listen(input.JumpRequest,function()self:requestJump(false)end))end
end
function motion:leave()
    if self.actions then self.actions:UnbindAction("FunalityCatJump");self.actions:UnbindAction("FunalityCatSit")end
    for _,connection in ipairs(self.inputConnections or{})do
        connection:Disconnect()
        local index=table.find(ctx.connections,connection);if index then table.remove(ctx.connections,index)end
    end
    self.inputConnections={}
    self.bound=false
    if not self.ready then return end
    self.ready=false
    local hum,root=self.hum,self.root
    if root and root.Parent and self.character==LocalPlayer.Character then
        local delta=(hum.HipHeight or 0)-(self.original.HipHeight.value or 0)
        root.CFrame=CFrame.new(root.Position-Vector3.new(0,delta,0))*root.CFrame.Rotation
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
    if hum and hum.Parent then
        for key,entry in pairs(self.original)do hum[key]=entry.value end
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,self.originalJump);hum.Jump=false
    end
    base=self.lastBasis or base
    self.sitting=false;self.suspended=false
    if sitControl then sitControl:SetValue(false)end
    if self.debug then
        self.debug:Destroy()
        local index=table.find(ctx.resources,self.debug);if index then table.remove(ctx.resources,index)end
        self.debug=nil
    end
end
function motion:update(dt)
    if not self.ready or self.suspended then return end
    assert(self.root and self.root.Parent and self.character==LocalPlayer.Character,"Character changed; rebuild Realistic Cat.")
    local root,hum=self.root,self.hum
    self.time+=dt;self.elapsed+=dt
    local airborne=airState(hum)
    if self.phase=="Ground"and airborne and self.time>.25 then self.phase="Airborne";self.elapsed=0 end
    if self.phase=="Preparing"then
        hum.Jump=false
        if self.elapsed>=self.prepareTime then
            self.phase="Airborne";self.elapsed=0
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
            hum:ChangeState(Enum.HumanoidStateType.Jumping);hum.Jump=true
            local direction=Vector3.new(hum.MoveDirection.X,0,hum.MoveDirection.Z)
            if direction.Magnitude<.1 then direction=self.rotation.LookVector end
            local velocity=root.AssemblyLinearVelocity
            local horizontal=direction.Unit*math.max(self.jumpDash,Vector3.new(velocity.X,0,velocity.Z).Magnitude)
            root.AssemblyLinearVelocity=Vector3.new(horizontal.X,velocity.Y,horizontal.Z)
        end
    elseif self.phase=="Airborne"then
        if self.elapsed>.08 then hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false);hum.Jump=false end
        if self.elapsed>.18 and not airborne and math.abs(root.AssemblyLinearVelocity.Y)<3 then self.phase="Landing";self.elapsed=0 end
    elseif self.phase=="Landing"and self.elapsed>.38 then self.phase="Ground";self.elapsed=0 end
    local sitTarget=self.sitting and self.phase=="Ground"and 1 or 0
    self.sit+=(sitTarget-self.sit)*(1-math.exp(-9*dt))
    local chargeTarget=self.phase=="Preparing"and math.clamp(self.elapsed/self.prepareTime,0,1)or(self.phase=="Landing"and .3 or 0)
    self.charge+=(chargeTarget-self.charge)*(1-math.exp(-18*dt))
    local velocity=root.AssemblyLinearVelocity
    self.airBlend+=((self.phase=="Airborne"and 1 or 0)-self.airBlend)*(1-math.exp(-11*dt))
    self.reach+=(ease((-velocity.Y-2)/26)-self.reach)*(1-math.exp(-7*dt))
    self.launch+=((self.phase=="Airborne"and self.elapsed<.14 and 1 or 0)-self.launch)*(1-math.exp(-16*dt))
    local speed=math.max(Vector3.new(velocity.X,0,velocity.Z).Magnitude,hum.MoveDirection.Magnitude*self.speed)
    local gaitTarget=self.phase=="Ground"and math.clamp(speed/self.speed,0,1)*(1-self.sit)or 0
    self.gait+=(gaitTarget-self.gait)*(1-math.exp(-8*dt))
    self.cycle+=dt*math.min(speed/18,1.5)*self.gaitTempo*math.pi*2
    local look=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    local wanted=look.Magnitude>.001 and CFrame.lookAt(Vector3.zero,look.Unit,Vector3.yAxis)or self.rotation
    local angle=math.acos(math.clamp(self.rotation.LookVector:Dot(wanted.LookVector),-1,1))
    local alpha=1-math.exp(-self.turnSpeed*dt)
    if angle>.0001 then alpha=math.min(alpha,math.rad(45+self.turnSpeed*30)*dt/angle)end
    self.rotation=self.rotation:Lerp(wanted,alpha)
    local lower=8*self.sit+7*self.charge
    local headHeight=(44-lower)*self.scale
    ctx:property(hum,"HipHeight",self.original.HipHeight.value+headHeight-self.nativeHeight)
    ctx:property(hum,"WalkSpeed",self.speed*(1-self.sit)*(self.phase=="Preparing"and .3 or 1))
    ctx:property(hum,"JumpPower",self.jumpPower)
    local basis=CFrame.new(root.Position)*self.rotation*CFrame.new(0,-headHeight,31*self.scale)
    self.lastBasis=basis
    local head=Vector3.new(0,44,-31)
    local headPose=CFrame.new(0,-lower,0)
    local bodyPose=headPose*around(head,CFrame.Angles(self.sit*.25+self.charge*.12-self.airBlend*.08,0,math.sin(self.cycle)*self.gait*.012))
        *CFrame.new(math.sin(self.cycle)*self.gait*.25,math.sin(self.cycle*2)*self.gait*.32+math.sin(self.time*2)*.07,0)
    local neckPose=headPose:Lerp(bodyPose,.5)
    local limbs={}
    for _,side in ipairs({-1,1})do for _,front in ipairs({true,false})do
        local x,z=side*10,front and -16 or 15
        local pawZ=front and -20 or 13
        local phase=(self.cycle/(math.pi*2)+(side<0 and .5 or 0)+(front and .25 or 0))%1
        local stride,lift,swing=0,0,0
        if phase<.66 then stride=-4.5+9*ease(phase/.66)else
            local p=(phase-.66)/.34
            stride=4.5-9*ease(p);lift=math.sin(p*math.pi)^2*2.7;swing=math.sin(p*math.pi)^2
        end
        local foot=Vector3.new(x,3+lift*self.gait,pawZ+stride*self.gait)
        local seated=front and Vector3.new(x,3,pawZ)or Vector3.new(side*8.5,2,2)
        foot=foot:Lerp(seated,self.sit)
        local tucked=front and Vector3.new(x,10,pawZ-5)or Vector3.new(x,11,pawZ-6)
        local reaching=front and Vector3.new(x,3,pawZ-7)or Vector3.new(x,5,pawZ-1)
        local flight=tucked:Lerp(reaching,self.reach)
        if not front then flight=flight:Lerp(Vector3.new(x,1,pawZ+4),self.launch)end
        foot=foot:Lerp(flight,self.airBlend)
        local key=(front and "front"or"rear")..side
        local previous=self.feet[key]or{position=foot,pitch=0}
        local wantedPitch=swing*self.gait*.2+self.airBlend*((front and .45 or -.25)*(1-self.reach)-self.reach*.12)
        previous.position=previous.position:Lerp(foot,1-math.exp(-18*dt))
        previous.pitch+=(wantedPitch-previous.pitch)*(1-math.exp(-14*dt))
        self.feet[key]=previous;foot=previous.position
        local hip=bodyPose:PointToWorldSpace(Vector3.new(x,25,z))
        local up=(hip-foot).Unit
        local right=Vector3.xAxis-up*up:Dot(Vector3.xAxis);right=right.Unit
        local transform=CFrame.fromMatrix((hip+foot)*.5,right,up,right:Cross(up))*CFrame.new(-x,-13,-z)
        limbs[(front and "front"or"rear")..side]={transform=transform,foot=foot,hip=hip,paw=CFrame.new(foot)*CFrame.Angles(previous.pitch,0,0)*CFrame.new(-Vector3.new(x,3,pawZ))}
    end end
    local tailPoints={bodyPose:PointToWorldSpace(Vector3.new(0,28,20))}
    local tailLengths,legLengths={},{}
    for _,slot in ipairs(slots)do
        if slot.role=="tail"then tailLengths[slot.tailIndex]=(slot.ladderLength or 22)/self.scale
        elseif slot.role=="leg bone"then
            legLengths[(slot.localFrame.Z<0 and "front"or"rear")..(slot.localFrame.X<0 and -1 or 1)]=(slot.ladderLength or 22)/self.scale
        end
    end
    local tailFrames={}
    for i=1,3 do
        local t=self.time*math.pi*2*self.tailSpeed-(i-1)*.7
        local swing=math.sin(t)*math.rad(self.tailSway)*( .55+self.gait*.6)
        local pitch=math.rad(45+(i-1)*24)
        local standing=Vector3.new(math.sin(swing),math.sin(pitch),math.cos(pitch)*math.cos(swing)).Unit
        local resting=({Vector3.new(.78,-.2,-.6),Vector3.new(.12,0,-1),Vector3.new(-.95,0,-.3)})[i].Unit
        local wanted=standing:Lerp(resting,self.sit).Unit
        local previous=self.tailDirections[i]or wanted
        local direction=previous:Lerp(wanted,1-math.exp(-7*dt)).Unit
        local length=tailLengths[i]or 22
        local from=tailPoints[i]
        local dy=math.max(1.5,from.Y+direction.Y*length)-from.Y
        if math.abs(dy-direction.Y*length)>.001 then
            local flat=Vector3.new(direction.X,0,direction.Z).Unit
            direction=flat*math.sqrt(math.max(0,1-(dy/length)^2))+Vector3.yAxis*(dy/length)
        end
        tailPoints[i+1]=from+direction*length
        self.tailDirections[i]=direction
        -- Transport the width axis instead of switching lookAt up axes near a vertical curl.
        local right=self.tailRights[i]or Vector3.xAxis
        right-=direction*right:Dot(direction)
        if right.Magnitude<.01 then right=Vector3.yAxis-direction*direction.Y end
        right=right.Unit;self.tailRights[i]=right
        tailFrames[i]=CFrame.fromMatrix((from+tailPoints[i+1])*.5,right,right:Cross(direction),-direction)
    end
    local headRoles={head=true,["head cap"]=true,ear=true,muzzle=true,cheek=true,eye=true,brow=true,nose=true,whisker=true}
    for _,slot in ipairs(slots)do
        local role=slot.role
        if role=="tail"then
            slot.part.CFrame=basis*scaled(tailFrames[slot.tailIndex],self.scale)
        elseif role=="foreleg"or role=="hindleg"or role=="paw"or role=="toe"or role=="leg bone"then
            local side=slot.localFrame.X<0 and -1 or 1
            local front=(role=="foreleg")or(role~="hindleg"and slot.localFrame.Z<0)
            local limb=limbs[(front and "front"or"rear")..side]
            local up=(limb.hip-limb.foot).Unit
            local length=legLengths[(front and "front"or"rear")..side]or 22
            local bone=segmentFrame(limb.foot,limb.foot+up*length,Vector3.xAxis)
            if role=="leg bone"then
                slot.part.CFrame=basis*scaled(bone,self.scale)
            elseif slot.skinFrame then
                slot.part.CFrame=basis*scaled(bone*slot.skinFrame,self.scale)
            else slot.part.CFrame=basis*scaled((role=="paw"or role=="toe")and limb.paw*slot.localFrame or limb.transform*slot.localFrame,self.scale)end
        else
            local pose=headRoles[role]and headPose or(role=="neck"and neckPose or bodyPose)
            local expression=CFrame.new()
            local side=slot.localFrame.X<0 and -1 or 1
            local amount=self.faceAmount
            local blinkPhase=self.time%5.2
            local blink=self.blink and(blinkPhase>4.5 and blinkPhase<4.86)and math.sin((blinkPhase-4.5)/.36*math.pi)^2 or 0
            if role=="ear"then
                local twitch=math.sin(self.time*1.35+side*.8)*.055+math.sin(self.time*3.1+side)*.018
                expression=around(Vector3.new(side*12,49,-30),CFrame.Angles((twitch-self.airBlend*.05)*amount,side*(math.sin(self.time*.8)*.045+self.charge*.07)*amount,side*math.sin(self.time*1.1)*.025*amount))
            elseif role=="whisker"then
                expression=around(Vector3.new(side*7,42,-41.7),CFrame.Angles(math.sin(self.time*2.4+side)*.025*amount,side*(math.sin(self.time*1.7)*.035+self.gait*.035+self.charge*.06)*amount,0))
            elseif role=="eye"then
                expression=CFrame.new(math.sin(self.time*.75)*.22*amount,-blink*.18*amount,0)
                    *around(slot.localFrame.Position,CFrame.Angles(0,math.sin(self.time*.75)*.025*amount,0))
            elseif role=="brow"then
                expression=CFrame.new(0,(-blink*2.8+math.sin(self.time*1.1+side)*.12)*amount,-blink*.65*amount)
            elseif role=="muzzle"then
                local open=(.018+.016*(1+math.sin(self.time*2.2))+self.airBlend*.035)*amount
                expression=around(Vector3.new(0,43.7,-38),CFrame.Angles(-open,0,0))
            end
            slot.part.CFrame=basis*scaled(pose*expression*slot.localFrame,self.scale)
        end
    end
    local state=self.phase=="Ground"and(self.sit>.8 and"Sitting"or(self.gait>.1 and"Walking"or"Idle"))or self.phase
    self.debug:SetAttribute("State",state);self.debug:SetAttribute("HeadHeight",headHeight)
    self.debug:SetAttribute("SitBlend",self.sit);self.debug:SetAttribute("ChargeBlend",self.charge)
end
movement:AddToggle({Name="Cat movement enabled",Default=true,Callback=function(v)
    motion.enabled=v
    if ctx.ready then if v then motion:enter(ctx.generation)else motion:leave()end end
end})
sitControl=movement:AddToggle({Name="Cat sit",Default=false,Persist=false,Callback=function(v)motion.sitting=v end})
movement:AddButton({Name="Cat jump",Callback=function()motion:requestJump(true)end})
sectionSlider(movement,"Cat walk speed",8,25,12,function(v)motion.speed=v end,1)
sectionSlider(movement,"Cat turn smoothing",.5,8,3,function(v)motion.turnSpeed=v end,1)
sectionSlider(movement,"Cat gait tempo",.5,1.5,1,function(v)motion.gaitTempo=v end,2)
sectionSlider(movement,"Cat jump dash",0,35,20,function(v)motion.jumpDash=v end)
sectionSlider(movement,"Cat facial animation",0,2,1,function(v)motion.faceAmount=v end,1)
movement:AddToggle({Name="Cat blinking",Default=true,Callback=function(v)motion.blink=v end})
sectionSlider(movement,"Cat jump power",45,95,70,function(v)motion.jumpPower=v end)
sectionSlider(movement,"Cat jump preparation",.12,.6,.28,function(v)motion.prepareTime=v end,2)
sectionSlider(movement,"Cat tail sway",0,50,26,function(v)motion.tailSway=v end,1)
sectionSlider(movement,"Cat tail speed",.2,2,.8,function(v)motion.tailSpeed=v end,2)
movement:AddKeybind({Name="Cat sit key",Default="C",Callback=function(v)motion.sitKey=tostring(v);if motion.ready then motion:bindInput()end end})
movement:AddParagraph({Name="Cat controls",Content="Normal movement follows your character, seated in the cat head. Space/mobile Jump prepares then jumps; C toggles sitting and wraps the tail beside the paws. Three ladder segments form a raised, swaying tail. Movement disabled keeps the model as a fixed sculpture. Stop restores normal character height, speed and jumping."})

ctx.prepareToy=function(toy)
    local pivot=ctx:resolveToyRoot(toy)
    assert(pivot,"Cat toy has no physical root.")
    local pose={origin=pivot.CFrame,offsets={}}
    holding.poses[toy]=pose
    local function prepare(object)
        if object.Name:find("FunalityCatHold",1,true)==1 then return end
        if object:IsA("BasePart")then
            pose.offsets[object]=pose.origin:ToObjectSpace(object.CFrame)
            pose.dirty=true
            ctx:property(object,"CanCollide",false);ctx:property(object,"CanTouch",false);ctx:property(object,"Massless",true)
        elseif object:IsA("BodyForce")or object:IsA("BodyThrust")then ctx:property(object,"Force",Vector3.zero)
        elseif object:IsA("BodyVelocity")or object:IsA("BodyPosition")then ctx:property(object,"MaxForce",Vector3.zero)
        elseif object:IsA("VectorForce")or object:IsA("LinearVelocity")or object:IsA("AngularVelocity")then ctx:property(object,"Enabled",false)end
    end
    for _,object in ipairs(toy:GetDescendants())do prepare(object)end
    ctx:listen(toy.DescendantAdded,prepare)
end
local function releaseHolds(slot)
    if slot.toy then holding.byToy[slot.toy]=nil end
    for i=#holding.slots,1,-1 do if holding.slots[i].ownerSlot==slot then table.remove(holding.slots,i)end end
    for _,object in ipairs(slot.holdResources or{})do
        object:Destroy()
        local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    slot.holdResources={}
end
local function holdResource(slot,class,parent)
    local object=ctx:resource(Instance.new(class))
    object.Name="FunalityCatHold"..class
    table.insert(slot.holdResources,object)
    object.Parent=parent
    return object
end
local function bindHolds(slot,gen,recovering)
    local pose=holding.poses[slot.toy]
    assert(pose,"Cat toy pose was not captured.")
    pose.dirty=false;pose.binding=true
    holding.byToy[slot.toy]=slot
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local seen={}
    for _,hold in ipairs(holding.slots)do if hold.ownerSlot==slot then seen[hold.assembly]=true end end
    local assemblies={primary}
    for piece in pairs(pose.offsets)do if piece~=primary then table.insert(assemblies,piece.AssemblyRootPart or piece)end end
    for _,assembly in ipairs(assemblies)do
        if not assembly.Parent or seen[assembly]then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            if not recovering then ctx:claim(assembly,gen)end
            local att=holdResource(slot,"Attachment",assembly)
            local target=holdResource(slot,"Attachment",slot.part)
            target.CFrame=slot.target.CFrame*slot.attachment.CFrame:Inverse()*(pose.offsets[assembly]or pose.origin:ToObjectSpace(assembly.CFrame))
            local ap=holdResource(slot,"AlignPosition",assembly)
            ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
            ap.MaxForce=4000000;ap.MaxVelocity=120;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
            local ao=holdResource(slot,"AlignOrientation",assembly)
            ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target
            ao.MaxTorque=4000000;ao.Responsiveness=200
            hold={part=slot.part,controlled=assembly,attachment=att,target=target,position=ap,orientation=ao}
        end
        hold.position.RigidityEnabled=true;hold.position.Enabled=true
        hold.orientation.RigidityEnabled=true;hold.orientation.Enabled=true
        local gravityAttachment=holdResource(slot,"Attachment",assembly)
        local gravity=holdResource(slot,"VectorForce",assembly)
        gravity.Attachment0=gravityAttachment;gravity.RelativeTo=Enum.ActuatorRelativeTo.World
        gravity.ApplyAtCenterOfMass=true;gravity.Enabled=true;gravity.Force=Vector3.new(0,assembly.AssemblyMass*Workspace.Gravity,0)
        hold.gravity=gravity;hold.assembly=assembly;hold.ownerSlot=slot;hold.ownerTime=0
        table.insert(holding.slots,hold)
    end
    pose.binding=false
end
local attach=ctx.attach
local function alignCatPanel(slot,toy,part,attachment)
    alignToyPanel(slot,toy,part,attachment)
    if slot.material=="pallet"and not palletScale then
        local _,size=toy:GetBoundingBox()
        local axes={size.X,size.Y,size.Z};table.sort(axes)
        assert(axes[2]>.1,"Pallet dimensions are unavailable.")
        palletScale=axes[2]/11.35
        for _,piece in ipairs(slots)do piece.part.CFrame=base*CFrame.new(piece.localFrame.Position*palletScale)*piece.localFrame.Rotation end
    end
end
ctx.attach=function(self,slot,name,gen,...)
    releaseHolds(slot)
    attach(self,slot,name,gen,...)
    slot.alignmentFrame=slot.attachment.CFrame
    slot.position.Enabled=true;slot.position.RigidityEnabled=true;slot.orientation.Enabled=true
    local goal=slot.part.CFrame*slot.target.CFrame*slot.attachment.CFrame:Inverse()
    slot.controlled.CFrame=goal;slot.controlled.AssemblyLinearVelocity=Vector3.zero;slot.controlled.AssemblyAngularVelocity=Vector3.zero
    bindHolds(slot,gen)
    self:followSlots(holding.slots,0)
end
-- Recover surviving toys in place. Losing physics control must never delete a panel.
function ctx:repairSlot(slot)
    if self.repairing or slot.building or os.clock()<(slot.nextRepair or 0)then return end
    local gen=self.generation
    self.repairing=true
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            if slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent then
                releaseHolds(slot)
                for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
                    object:Destroy()
                    local index=table.find(self.resources,object);if index then table.remove(self.resources,index)end
                end
                local target=slot.part:FindFirstChild("Attachment")
                if not target then target=self:resource(Instance.new("Attachment",slot.part));target.Name="Attachment"end
                local att=self:resource(Instance.new("Attachment",slot.controlled));att.Name="AirflowFunToyAttachment";att.CFrame=slot.alignmentFrame
                local ap=self:resource(Instance.new("AlignPosition",slot.controlled));ap.Name="AirflowFunPosition"
                ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
                ap.MaxForce=4000000;ap.MaxVelocity=60;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
                local ao=self:resource(Instance.new("AlignOrientation",slot.controlled));ao.Name="AirflowFunOrientation"
                ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000;ao.Responsiveness=200
                slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
                bindHolds(slot,gen,true)
            else
                -- A server-deleted toy is the only case that needs a replacement spawn.
                releaseHolds(slot)
                local name,align=slot.name,slot.align
                self:retireSlot(slot)
                self:attach(slot,name,gen,align,true)
            end
        end)
        if self.generation~=gen then return end
        self.repairing=false
        slot.nextRepair=ok and 0 or os.clock()+15
        if ok then self:statusText("active")else self:statusText("replacement unavailable; retrying in 15s")end
    end)
end
local function keepFrozen(dt)
    motion:update(dt)
    for toy,slot in pairs(holding.byToy)do
        local pose=holding.poses[toy]
        if pose and pose.dirty and not pose.binding and os.clock()>=(pose.retryAt or 0)then
            pose.binding=true
            local gen=ctx.generation
            task.spawn(function()
                local ok,err=pcall(function()ctx:check(gen);bindHolds(slot,gen,true)end)
                if not ok and ctx:active(gen)then pose.binding=false;pose.dirty=true;pose.retryAt=os.clock()+2;ctx:statusText("recovering a late toy assembly")end
            end)
        end
    end
    local repairs={}
    for _,slot in ipairs(slots)do
        if not slot.building and(not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent)then repairs[slot]=true end
    end
    for _,hold in ipairs(holding.slots)do
        if not hold.assembly.Parent or not hold.controlled.Parent or not hold.part.Parent or not hold.attachment.Parent or not hold.target.Parent or not hold.gravity.Parent or not hold.position.Parent or not hold.orientation.Parent then
            repairs[hold.ownerSlot]=true
        else
            hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)
            if not ctx:ownsPhysics(hold.controlled)then hold.lostTime=(hold.lostTime or 0)+dt else hold.lostTime=0 end
            -- Ownership can be temporarily held by the server or another player.
            -- Keep the toy and continue bounded, fair recovery instead of respawning it.
        end
    end
    -- Refresh real physics control, including stale PartOwner labels, at a bounded rate.
    holding.tokens=math.min(3,holding.tokens+dt*12)
    while holding.tokens>=1 and #holding.slots>0 do
        local selected
        for _,hold in ipairs(holding.slots)do
            if hold.controlled.Parent and not ctx:ownsPhysics(hold.controlled)and os.clock()-(hold.lastRequest or -10)>=.3 and(not selected or(hold.lastRequest or -10)<(selected.lastRequest or -10))then selected=hold end
        end
        if not selected then
            holding.cursor=(holding.cursor-1)%#holding.slots+1
            selected=holding.slots[holding.cursor];holding.cursor+=1
        end
        if selected.controlled.Parent then askOwner(selected.controlled,true);selected.lastRequest=os.clock()end
        holding.tokens-=1
    end
    ctx:followSlots(holding.slots,dt)
    for slot in pairs(repairs)do ctx:repairSlot(slot)end
end
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    if home and motion.ready then motion.suspended=true end
    local character=LocalPlayer.Character
    local args=table.pack(...)
    local ok,toy,part=pcall(function()return takeToy(self,name,gen,table.unpack(args,1,args.n))end)
    if home and self:active(gen)and character==LocalPlayer.Character and root.Parent then root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero end
    if self.generation==gen then motion.suspended=false end
    if not ok then error(toy,0)end
    return toy,part
end
ctx.onStop=function()motion:leave();table.clear(slots);table.clear(holding.slots);table.clear(holding.poses);table.clear(holding.byToy);holding.tokens=0;holding.cursor=1;base=nil;palletScale=nil;ctx.ready=false end
ctx:bindToggle(main,function(gen)
    assert(#layout<=MAX_TOYS and #layout*TOY_POINTS<=HOUSE_POINTS-RESERVED_POINTS,"Cat layout exceeds the 585-point house budget.")
    local tv=televisionName() -- Resolve the actual place identifier before spawning anything.
    for _,other in ipairs(FunControllers)do
        if other.title=="Centipede"or other.title=="Spider Legs"or other.title=="Control All"or other.title=="UFO"or other.title=="Mech Suit"then other:stop();other:sync(false)end
    end
    if motion.enabled then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    checkBudget(tv,ctx.plot)
    local root=characterRoot();assert(root,"Character is unavailable.")
    local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude;p.RespectCanCollide=true
    local exclude={LocalPlayer.Character}
    for _,folder in ipairs(Workspace:GetChildren())do if folder.Name=="PlotItems"or folder.Name:match("SpawnedInToys$")then table.insert(exclude,folder)end end
    p.FilterDescendantsInstances=exclude
    local hit=Workspace:Raycast(root.Position+Vector3.new(0,8,0),Vector3.new(0,-256,0),p)
    local ground=hit and hit.Normal.Y>.6 and hit.Position.Y or(root.Position.Y-3)
    local _,yaw=root.CFrame:ToEulerAnglesYXZ()
    base=CFrame.new(root.Position.X,ground,root.Position.Z)*CFrame.Angles(0,yaw,0)
    for _,item in ipairs(layout)do
        local slot={role=item.role,tailIndex=item.tailIndex,skinFrame=item.skinFrame,material=item.material,localFrame=item.frame,name=item.material=="tv"and tv or(item.material=="pallet"and"PalletLightBrown"or"LadderLightBrown"),part=newRigTarget(ctx,"FunalityRealisticCat "..item.role),building=true}
        slot.part.CFrame=base*item.frame;slot.part:SetAttribute("CatMaterial",item.material);table.insert(slots,slot)
    end
    ctx:step(RunService.PreSimulation,keepFrozen)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,slot.name,gen,slot.name=="LadderLightBrown"and function(_,toy,part,attachment)alignToyLength(nil,toy,part,attachment);local _,size=toy:GetBoundingBox();slot.ladderLength=math.max(size.X,size.Y,size.Z)end or alignCatPanel);slot.building=false
    end
    ctx.ready=true;motion:enter(gen)
end)
end
initializeRealisticCat()
end

if FunalityBoot then FunalityBoot:stage("UFO")end
do
local tab=Window:DrawTab({Name="UFO",Icon="orbit"})
local main=tab:AddSection({Name="UFO",Position="left"})
local options=tab:AddSection({Name="Flight and hull",Position="right"})
local ctx=Rig.new("UFO",main);ctx.followOwnedSlots=true
local input=game:GetService("UserInputService")
local speed,radius=45,12
local autoBoard,prepareBarrier=false,true
local flightEnabled=false
local trailEnabled,trailCount,trailSpacing=true,4,1
local slots={}
local seat,drivePart,drivePosition,driveOrientation,desired,yaw
local driveToSeat=CFrame.new()
local history={}
local clock=0
local buildHome,buildCharacter
local ownerTimer=0
local controlsModule
pcall(function()
    local scripts=LocalPlayer:FindFirstChild("PlayerScripts")
    local module=scripts and scripts:FindFirstChild("PlayerModule")
    if module then controlsModule=require(module):GetControls()end
end)
local function humanoid()
    return LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
end
local function piloting()
    local hum=humanoid()
    return hum and seat and hum.SeatPart==seat and seat.Occupant==hum
end
-- Streamed hull parts must not collide with the tractor during assembly.
ctx.prepareToy=function(toy)
    local function prepare(part)
        if part:IsA("BasePart")then
            ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false)
        end
    end
    for _,part in ipairs(toy:GetDescendants())do prepare(part)end
    ctx:listen(toy.DescendantAdded,prepare)
end
-- Each toy uses its proper inventory. Repairs temporarily park the ship and
-- restore the pilot after the server has spawned and granted the replacement.
local takeToy=ctx.takeToy
ctx.takeToy=function(self,name,gen,...)
    local root=characterRoot()
    local home=self.ready and root and root.CFrame
    local character=LocalPlayer.Character
    local seated=self.ready and piloting()
    if seated then local hum=humanoid();hum.Sit=false;task.wait(.1);self:check(gen)end
    local args=table.pack(...)
    local ok,toy,part=pcall(function()
        self.inventoryMode=name=="FireworkSparkler"and"outside"or nil
        if self.inventoryMode=="outside"then self:leavePlot(gen)else self:ensurePlot(gen)end
        return takeToy(self,name,gen,table.unpack(args,1,args.n))
    end)
    if home and self:active(gen)and character==LocalPlayer.Character and root and root.Parent then
        root.CFrame=home;root.AssemblyLinearVelocity=Vector3.zero
        if seated and seat and seat.Parent then seat:Sit(humanoid())end
    end
    if not ok then error(toy,0)end
    return toy,part
end
local function board(gen)
    ctx:check(gen)
    assert(seat and seat.Parent,"Build the UFO first.")
    local hum,root=humanoid(),characterRoot()
    assert(hum and root,"Character is unavailable.")
    assert(not seat.Occupant or seat.Occupant==hum,"The pilot seat is occupied.")
    root.CFrame=seat.CFrame*CFrame.new(0,2,0)
    root.AssemblyLinearVelocity=Vector3.zero
    local deadline=os.clock()+4
    repeat
        ctx:check(gen)
        if piloting()then return end
        seat:Sit(hum);task.wait(.15)
    until os.clock()>deadline
    assert(piloting(),"The server did not seat the pilot. Use Board UFO to retry; the UFO remains built.")
end
local function alignGlass(_,toy,part,attachment)
    local bounds,size=toy:GetBoundingBox()
    local candidates={
        {axis=-Vector3.zAxis,right=Vector3.xAxis,up=Vector3.yAxis,depth=size.Z,width=size.X,height=size.Y},
        {axis=Vector3.zAxis,right=Vector3.xAxis,up=Vector3.yAxis,depth=size.Z,width=size.X,height=size.Y},
        {axis=Vector3.yAxis,right=Vector3.xAxis,up=Vector3.zAxis,depth=size.Y,width=size.X,height=size.Z},
        {axis=-Vector3.yAxis,right=Vector3.xAxis,up=Vector3.zAxis,depth=size.Y,width=size.X,height=size.Z},
        {axis=Vector3.xAxis,right=Vector3.zAxis,up=Vector3.yAxis,depth=size.X,width=size.Z,height=size.Y},
        {axis=-Vector3.xAxis,right=Vector3.zAxis,up=Vector3.yAxis,depth=size.X,width=size.Z,height=size.Y},
    }
    local pieces={}
    for _,piece in ipairs(toy:GetDescendants())do
        if piece:IsA("BasePart")and piece.Transparency<.99 then
            ctx:property(piece,"CanQuery",true);table.insert(pieces,piece)
        end
    end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances=pieces;params.IgnoreWater=true
    local opening,best=nil,-1
    for _,candidate in ipairs(candidates)do
        local empty=0
        for _,x in ipairs({-.24,0,.24})do for _,y in ipairs({-.24,0,.24})do
            local origin=bounds:PointToWorldSpace(candidate.right*(candidate.width*x)+candidate.up*(candidate.height*y))
            local direction=bounds:VectorToWorldSpace(candidate.axis)*(candidate.depth*.5+.2)
            if not Workspace:Raycast(origin,direction,params)then empty+=1 end
        end end
        if empty>best then best=empty;opening=candidate.axis end
    end
    local direction=bounds:VectorToWorldSpace(opening or -Vector3.zAxis)
    local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(bounds.Position,bounds.Position+direction,up))
end
local function alignLamp(_,toy,part,attachment)
    local light=toy:FindFirstChildWhichIsA("SpotLight",true)
    local emitter=light and light.Parent and light.Parent:IsA("BasePart")and light.Parent or part
    local directions={
        [Enum.NormalId.Top]=Vector3.yAxis,[Enum.NormalId.Bottom]=-Vector3.yAxis,
        [Enum.NormalId.Front]=-Vector3.zAxis,[Enum.NormalId.Back]=Vector3.zAxis,
        [Enum.NormalId.Left]=-Vector3.xAxis,[Enum.NormalId.Right]=Vector3.xAxis,
    }
    local axis=light and directions[light.Face]or Vector3.yAxis
    local direction=emitter.CFrame:VectorToWorldSpace(axis)
    local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.xAxis or Vector3.yAxis
    attachment.CFrame=part.CFrame:ToObjectSpace(CFrame.lookAt(emitter.Position,emitter.Position+direction,up))
    if light then
        ctx:property(light,"Enabled",true)
    else
        local fallback=ctx:resource(Instance.new("SpotLight",part))
        fallback.Name="FunalityUFOLight";fallback.Face=Enum.NormalId.Top
        fallback.Color=Color3.fromRGB(40,255,40);fallback.Angle=80;fallback.Range=55;fallback.Brightness=3
    end
end
local function update(dt)
    assert(seat and seat.Parent and drivePart and drivePart.Parent,"The UFO tractor was removed. Use Retry UFO.")
    ownerTimer+=dt
    if ownerTimer>=.4 then ownerTimer=0;if not isOwner(drivePart)then askOwner(drivePart,true)end end
    local owned=isOwner(drivePart)
    local flying=ctx.ready and flightEnabled and piloting()and not ctx.repairing
    if ctx.wasFlying and not flying then
        desired=drivePart.Position;yaw=drivePart.CFrame.Rotation
    end
    if flying then
        local camera=Workspace.CurrentCamera
        if camera and Window.Toggle==false and not PointerState.editing and not input:GetFocusedTextBox()then
            local direction=Vector3.zero
            local function down(key)return input:IsKeyDown(key)end
            if down(Enum.KeyCode.W)then direction+=camera.CFrame.LookVector end
            if down(Enum.KeyCode.S)then direction-=camera.CFrame.LookVector end
            if down(Enum.KeyCode.D)then direction+=camera.CFrame.RightVector end
            if down(Enum.KeyCode.A)then direction-=camera.CFrame.RightVector end
            if down(Enum.KeyCode.Space)then direction+=Vector3.yAxis end
            if down(Enum.KeyCode.LeftControl)or down(Enum.KeyCode.LeftShift)then direction-=Vector3.yAxis end
            if input.TouchEnabled and controlsModule then
                local move=controlsModule:GetMoveVector()
                direction+=camera.CFrame.RightVector*move.X-camera.CFrame.LookVector*move.Z
                local hum=humanoid();if hum and hum.Jump then direction+=Vector3.yAxis end
            end
            if direction.Magnitude>1 then direction=direction.Unit end
            if owned then desired+=direction*speed*dt end
            local forward=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
            if forward.Magnitude>.01 then yaw=CFrame.lookAt(Vector3.zero,forward.Unit)*driveToSeat.Rotation:Inverse()end
        end
    end
    ctx.wasFlying=flying
    if not owned then desired=drivePart.Position end
    drivePosition.Position=desired
    driveOrientation.CFrame=driveOrientation.CFrame:Lerp(yaw,1-math.exp(-9*dt))
    drivePosition.Enabled=owned and flying
    driveOrientation.Enabled=owned and flying
    if owned and not flying then
        -- No actuator drift while building, parked, unseated or flight is off.
        drivePart.CFrame=CFrame.new(desired)*yaw
        drivePart.AssemblyLinearVelocity=Vector3.zero;drivePart.AssemblyAngularVelocity=Vector3.zero
    end
    local forward=Vector3.new(seat.CFrame.LookVector.X,0,seat.CFrame.LookVector.Z)
    local base=CFrame.new(seat.Position)*(forward.Magnitude>.01 and CFrame.lookAt(Vector3.zero,forward.Unit)or yaw)
    clock+=dt
    if #history==0 or clock-history[#history].time>=.04 then
        table.insert(history,{time=clock,frame=base})
        while #history>2 and clock-history[2].time>5 do table.remove(history,1)end
    end
    local function trailFrame(index)
        local time=clock-index*.12*trailSpacing
        local sample=history[1].frame
        for i=2,#history do
            local a,b=history[i-1],history[i]
            if b.time>=time then
                sample=a.frame:Lerp(b.frame,math.clamp((time-a.time)/math.max(.0001,b.time-a.time),0,1));break
            end
            sample=b.frame
        end
        return sample*CFrame.new(0,-2.8,4+index*.8*trailSpacing)*CFrame.Angles(math.pi/2,0,0)
    end
    for _,slot in ipairs(slots)do
        if slot.kind=="rim"then
            local radial=Vector3.new(math.cos(slot.angle),0,math.sin(slot.angle))
            local right=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            local normal=(Vector3.yAxis+radial*.3).Unit
            slot.part.CFrame=base*CFrame.fromMatrix(radial*radius+Vector3.new(0,-3.5,0),right,normal,right:Cross(normal))
        elseif slot.kind=="upper"then
            local radial=Vector3.new(math.cos(slot.angle),0,math.sin(slot.angle))
            local right=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            local normal=(Vector3.yAxis+radial*.6).Unit
            slot.part.CFrame=base*CFrame.fromMatrix(radial*(radius*.48)+Vector3.new(0,-1.7,0),right,normal,right:Cross(normal))
        elseif slot.kind=="glass"then slot.part.CFrame=base*CFrame.new(0,1.5,0)*CFrame.Angles(-math.pi/2,0,0)
        elseif slot.kind=="lamp"then slot.part.CFrame=base*CFrame.new(0,-5.7,0)*CFrame.Angles(-math.pi/2,0,0)
        elseif slot.kind=="spark"then slot.part.CFrame=trailFrame(slot.index)
        else slot.part.CFrame=base*CFrame.new(0,-3.5,0)end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()
    local hum=humanoid()
    if hum and seat and hum.SeatPart==seat then hum.Sit=false;hum.Jump=true end
    if buildHome and buildCharacter==LocalPlayer.Character then
        local root=characterRoot();if root then root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero end
    end
    table.clear(slots);table.clear(history);clock=0
    buildHome=nil;buildCharacter=nil;seat=nil;drivePart=nil;ctx.wasFlying=false;ctx.ready=false
end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Control All"or other.title=="Spider Legs"or other.title=="Centipede"then other:stop();other:sync(false)end
    end
    if prepareBarrier then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    local root=characterRoot();assert(root,"Character is unavailable.")
    buildHome=root.CFrame;buildCharacter=LocalPlayer.Character
    local tractor=ctx:takeToy("TractorGreen",gen,true,root.CFrame*CFrame.new(0,6,-8))
    seat=tractor:FindFirstChildWhichIsA("VehicleSeat",true)or tractor:FindFirstChildWhichIsA("Seat",true)
    assert(seat,"TractorGreen has no pilot seat.")
    drivePart=seat.AssemblyRootPart or seat
    ctx:claim(drivePart,gen)
    for _,part in ipairs(tractor:GetDescendants())do
        if part:IsA("BasePart")then ctx:property(part,"CanCollide",false);ctx:property(part,"CanTouch",false)end
    end
    local attachment=ctx:resource(Instance.new("Attachment",drivePart));attachment.Name="FunalityUFOFlight"
    drivePosition=ctx:resource(Instance.new("AlignPosition",drivePart))
    drivePosition.Name="FunalityUFOHover";drivePosition.Mode=Enum.PositionAlignmentMode.OneAttachment
    drivePosition.Attachment0=attachment;drivePosition.MaxForce=1e9;drivePosition.MaxVelocity=150
    drivePosition.Responsiveness=35;drivePosition.ApplyAtCenterOfMass=true
    driveOrientation=ctx:resource(Instance.new("AlignOrientation",drivePart))
    driveOrientation.Name="FunalityUFOUpright";driveOrientation.Mode=Enum.OrientationAlignmentMode.OneAttachment
    driveOrientation.Attachment0=attachment;driveOrientation.MaxTorque=1e9;driveOrientation.MaxAngularVelocity=15;driveOrientation.Responsiveness=25
    driveToSeat=drivePart.CFrame:ToObjectSpace(seat.CFrame)
    desired=drivePart.Position;yaw=drivePart.CFrame.Rotation;driveOrientation.CFrame=yaw
    for i=1,12 do table.insert(slots,{kind="rim",angle=(i-1)/12*math.pi*2,part=newRigTarget(ctx,"FunalityUFORim"),building=true})end
    for i=1,8 do table.insert(slots,{kind="upper",angle=(i-1)/8*math.pi*2,part=newRigTarget(ctx,"FunalityUFOUpper"),building=true})end
    for _,kind in ipairs({"floor","glass","lamp"})do table.insert(slots,{kind=kind,part=newRigTarget(ctx,"FunalityUFO"..kind),building=true})end
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building hull "..i.."/"..#slots)
        local toy=slot.kind=="glass"and"GlassBoxGray"or(slot.kind=="lamp"and"SpotlightGreen"or"PalletLightBrown")
        ctx:attach(slot,toy,gen,slot.kind=="glass"and alignGlass or(slot.kind=="lamp"and alignLamp or alignToyPanel))
        slot.building=false
    end
    if trailEnabled then
        ctx.inventoryMode="outside"
        local ok,total=pcall(function()return ctx:fitToyCount("FireworkSparkler",trailCount,1)end)
        if ok then
            for i=1,total do
                local slot={kind="spark",index=i,part=newRigTarget(ctx,"FunalityUFOSparkler"),building=true}
                table.insert(slots,slot);update(0)
                ctx:statusText("adding trail sparkler "..i.."/"..total)
                ctx:attach(slot,"FireworkSparkler",gen,alignPartLength)
                slot.building=false
            end
        else notify("UFO","Hull is ready; sparkler trail skipped: "..tostring(total))end
    end
    ctx:check(gen)
    if buildCharacter==LocalPlayer.Character and root.Parent then root.CFrame=buildHome;root.AssemblyLinearVelocity=Vector3.zero end
    buildHome=nil;buildCharacter=nil
    ctx.ready=true
    ctx:watchSlots(slots)
    if autoBoard then
        local ok,err=pcall(board,gen)
        if not ok and ctx:active(gen)then notify("UFO",tostring(err))end
    end
end)
main:AddButton({Name="Board UFO",Callback=function()
    if not ctx.enabled or ctx.working then notify("UFO","Wait until the UFO is built.");return end
    local gen=ctx.generation
    task.spawn(function()local ok,err=pcall(board,gen);if not ok and ctx:active(gen)then notify("UFO",tostring(err))end end)
end})
main:AddButton({Name="Exit UFO",Callback=function()local hum=humanoid();if hum and piloting()then hum.Sit=false;hum.Jump=true end end})
options:AddToggle({Name="UFO flight enabled",Default=false,Callback=function(v)flightEnabled=v end})
options:AddToggle({Name="UFO auto board",Default=false,Callback=function(v)autoBoard=v end})
options:AddToggle({Name="Prepare house barrier for flight",Default=true,Callback=function(v)prepareBarrier=v end})
sectionSlider(options,"UFO flight speed",5,120,45,function(v)speed=v end)
sectionSlider(options,"UFO radius",9,18,12,function(v)radius=v end,1)
local function rebuildTrail()
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("UFO","Use Enable or Retry UFO to rebuild its sparkler trail.")end
end
options:AddToggle({Name="UFO sparkler trail",Default=true,Callback=function(v)if v~=trailEnabled then trailEnabled=v;rebuildTrail()end end})
sectionSlider(options,"UFO trail items",1,12,4,function(v)v=math.floor(v);if v~=trailCount then trailCount=v;rebuildTrail()end end)
sectionSlider(options,"UFO trail spacing",.3,3,1,function(v)trailSpacing=v end,1)
main:AddParagraph({Name="Pilot controls",Content="Builds parked in a house; auto board and flight are off by default. Use Board UFO, enable UFO flight enabled, then close the menu. WASD to fly, Space up, Ctrl/Shift down. Flight off or leaving the seat parks the UFO. The glass opening faces down. Real FireworkSparkler toys form a path behind the ship; their count fits remaining capacity. Trail/count changes require Retry."})
end

if FunalityBoot then FunalityBoot:stage("Saturn")end
do
local tab=Window:DrawTab({Name="Saturn",Icon="orbit"})
local main=tab:AddSection({Name="Saturn",Position="left"})
local options=tab:AddSection({Name="Planet and ring",Position="right"})
local ctx=Rig.new("Saturn",main);ctx.followOwnedSlots=true;ctx.needsPlot=true
local bodySegments,ringSegments=8,16
local ringMaterial="PalletLightBrown"
local radius,ringRadius,height,tilt,speed=9,17,28,25,.25
local slots={}
local center
local phase=0
local mode="Follow me"
local selected=""
local preparing,barrierFailed=false,false
local modeControl,playerControl
local parts=main:AddLabel("42 pallets")
local function targetRoot()
    if mode=="Follow me"then return characterRoot()end
    if mode=="Follow player"then
        for _,player in ipairs(Players:GetPlayers())do
            if player.Name==selected then
                return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            end
        end
    end
end
local function canFollow(root)
    if not root or mode=="Frozen"then return false end
    if not ctx.plot or insidePlot(ctx.plot,root)or SharedState.BarrierDisabled then return true end
    if not preparing and not barrierFailed then
        preparing=true
        local gen=ctx.generation
        task.spawn(function()
            local ok,err=pcall(function()ctx:ensureHouseBarrier(gen)end)
            if not ctx:active(gen)then return end
            preparing=false
            if not ok then
                barrierFailed=true
                modeControl:SetDefault("Frozen")
                notify("Saturn",tostring(err).." Planet is frozen. Select a follow mode to retry.")
            else ctx:statusText("active")end
        end)
    end
    return false
end
local function update(dt)
    local root=targetRoot()
    local follow=canFollow(root)
    if not center then
        local fallback=characterRoot();if not fallback then return end
        center=(root or fallback).Position+Vector3.new(0,height,0)
    end
    if follow then
        local desired=root.Position+Vector3.new(0,height,0)
        center=(center-desired).Magnitude<80 and center:Lerp(desired,1-math.exp(-10*dt))or desired
    end
    phase+=dt*speed
    local sphere=CFrame.new(center)*CFrame.Angles(0,phase,0)
    local ring=CFrame.new(center)*CFrame.Angles(0,phase*.3,math.rad(tilt))
    for _,slot in ipairs(slots)do
        if slot.kind=="body"then
            local lat,yaw=slot.latitude,slot.angle
            local normal=Vector3.new(math.cos(lat)*math.cos(yaw),math.sin(lat),math.cos(lat)*math.sin(yaw))
            local tangent=Vector3.new(-math.sin(yaw),0,math.cos(yaw))
            slot.part.CFrame=sphere*CFrame.fromMatrix(normal*radius,tangent,normal,tangent:Cross(normal))
        elseif slot.kind=="ring"then
            local position=Vector3.new(math.cos(slot.angle)*ringRadius,0,math.sin(slot.angle)*ringRadius)
            local tangent=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            slot.part.CFrame=ring*CFrame.fromMatrix(position,tangent,Vector3.yAxis,tangent:Cross(Vector3.yAxis))
        else
            local position=Vector3.new(math.cos(slot.angle)*(ringRadius+.6),.4,math.sin(slot.angle)*(ringRadius+.6))
            local tangent=Vector3.new(-math.sin(slot.angle),0,math.cos(slot.angle))
            slot.part.CFrame=ring*CFrame.lookAt(position,position+tangent,Vector3.yAxis)
        end
    end
    ctx:followSlots(slots,dt)
end
ctx.onStop=function()table.clear(slots);center=nil;preparing=false;barrierFailed=false end
ctx:bindToggle(main,function(gen)
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Control All"or other.title=="Centipede"then other:stop();other:sync(false)end
    end
    if mode=="Follow player"then ctx:ensureHouseBarrier(gen)end
    ctx:ensurePlot(gen)
    for _,lat in ipairs({-math.pi/4,0,math.pi/4})do
        for i=1,bodySegments do
            table.insert(slots,{kind="body",latitude=lat,angle=(i-1)/bodySegments*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnBody")})
        end
    end
    for _,lat in ipairs({-math.pi/2,math.pi/2})do
        table.insert(slots,{kind="body",latitude=lat,angle=0,part=newRigTarget(ctx,"FunalitySaturnPole")})
    end
    if ringMaterial~="FireworkSparkler"then
        for i=1,ringSegments do
            table.insert(slots,{kind="ring",angle=(i-1)/ringSegments*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnRing")})
        end
    end
    update(0);ctx:step(RunService.PreSimulation or RunService.Heartbeat,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building "..i.."/"..#slots)
        ctx:attach(slot,"PalletLightBrown",gen,alignToyPanel)
    end
    local pallets=#slots
    local sparkCount=0
    if ringMaterial~="PalletLightBrown"then
        sparkCount=ctx:fitToyCount("FireworkSparkler",ringSegments,1)
        for i=1,sparkCount do
            local slot={kind="spark",angle=(i-1)/sparkCount*math.pi*2,part=newRigTarget(ctx,"FunalitySaturnSparkler")}
            table.insert(slots,slot);update(0)
            ctx:statusText("adding ring sparkler "..i.."/"..sparkCount)
            ctx:attach(slot,"FireworkSparkler",gen,alignPartLength)
        end
    end
    parts:Edit(pallets.." pallets"..(sparkCount>0 and(" + "..sparkCount.." sparklers")or""))
    ctx:watchSlots(slots)
end)
local function rebuild()
    local pallets=bodySegments*3+2+(ringMaterial~="FireworkSparkler"and ringSegments or 0)
    parts:Edit(pallets.." pallets"..(ringMaterial~="PalletLightBrown"and(" + up to "..ringSegments.." sparklers")or""))
    if ctx.enabled or ctx.working then ctx:stop();ctx:sync(false);notify("Saturn","Enable or Retry Saturn to rebuild.")end
end
modeControl=main:AddDropdown({Name="Saturn follow mode",Values={"Follow me","Follow player","Frozen"},Default="Follow me",Multi=false,Callback=function(v)
    mode=v;barrierFailed=false
end})
local function playerNames()
    local names={}
    for _,player in ipairs(Players:GetPlayers())do if player~=LocalPlayer then table.insert(names,player.Name)end end
    table.sort(names)
    return names
end
local names=playerNames();selected=names[1]or""
playerControl=main:AddDropdown({Name="Saturn player",Values=names,Default=names[1],Multi=false,Persist=false,Callback=function(v)
    selected=tostring(v or"");barrierFailed=false
end})
local function refreshPlayers()
    local values=playerNames();playerControl:SetValues(values)
    if selected~=""then playerControl:SetDefault(selected)end
end
table.insert(lifecycle,Players.PlayerAdded:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))
table.insert(lifecycle,Players.PlayerRemoving:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))
main:AddButton({Name="Freeze Saturn here",Callback=function()modeControl:SetDefault("Frozen")end})
main:AddButton({Name="Saturn follow me",Callback=function()modeControl:SetDefault("Follow me")end})
main:AddButton({Name="Give Saturn to player",Callback=function()
    if selected==""then notify("Saturn","Select a player first.");return end
    modeControl:SetDefault("Follow player")
end})
Config:registerExtra("saturn-target",{
    get=function()return{player=selected}end,
    validate=function(value)assert(type(value)=="table"and type(value.player)=="string"and #value.player<=50,"Invalid Saturn target.")end,
    set=function(value)selected=value.player;playerControl:SetDefault(selected)end,
})
options:AddDropdown({Name="Saturn ring material",Values={"PalletLightBrown","FireworkSparkler","Pallet + Firework"},Default="PalletLightBrown",Multi=false,Callback=function(v)
    if v~=ringMaterial then ringMaterial=v;rebuild()end
end})
sectionSlider(options,"Planet segments per latitude",6,12,8,function(v)v=math.floor(v);if v~=bodySegments then bodySegments=v;rebuild()end end)
sectionSlider(options,"Saturn ring segments",10,32,16,function(v)v=math.floor(v);if v~=ringSegments then ringSegments=v;rebuild()end end)
sectionSlider(options,"Planet radius",5,18,9,function(v)radius=v end,1)
sectionSlider(options,"Ring radius",12,35,17,function(v)ringRadius=v end,1)
sectionSlider(options,"Height above player",15,65,28,function(v)height=v end)
sectionSlider(options,"Ring tilt",0,80,25,function(v)tilt=v end)
sectionSlider(options,"Saturn rotation speed",0,2,.25,function(v)speed=v end,2)
main:AddParagraph({Name="Building",Content="Builds in a free or owned house. Freeze locks position while rotation continues; Follow me returns it to you; Give Saturn to player makes your planet follow the selected player. A missing player pauses movement. Outdoor following prepares House Barrier automatically. Ring: pallets, sparklers, or both; sparkler count fits capacity."})
end

if FunalityBoot then FunalityBoot:stage("Sparker Text")end
do
local function initializeSparkerText()
local Font=(function()
-- Original single-line vector alphabet. Coordinates are normalized to cap height.
local Font={}
local paths={
    A="0,0 .35,1 .7,0|.14,.4 .56,.4",
    B="0,0 0,1 .5,1 .7,.85 .7,.65 .5,.5 0,.5|.5,.5 .7,.35 .7,.15 .5,0 0,0",
    C=".7,.85 .55,1 .15,1 0,.8 0,.2 .15,0 .55,0 .7,.15",
    D="0,0 0,1 .45,1 .7,.75 .7,.25 .45,0 0,0",
    E=".7,1 0,1 0,0 .7,0|0,.5 .55,.5",
    F="0,0 0,1 .7,1|0,.5 .55,.5",
    G=".7,.85 .55,1 .15,1 0,.8 0,.2 .15,0 .55,0 .7,.15 .7,.45 .4,.45",
    H="0,1 0,0|.7,1 .7,0|0,.5 .7,.5",
    I=".1,1 .6,1|.35,1 .35,0|.1,0 .6,0",
    J="0,.2 .15,0 .45,0 .6,.2 .6,1|.3,1 .7,1",
    K="0,1 0,0|.7,1 0,.45 .7,0",
    L="0,1 0,0 .7,0",
    M="0,0 0,1 .35,.45 .7,1 .7,0",
    N="0,0 0,1 .7,0 .7,1",
    O=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0",
    P="0,0 0,1 .5,1 .7,.8 .7,.65 .5,.5 0,.5",
    Q=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0|.4,.25 .8,-.1",
    R="0,0 0,1 .5,1 .7,.8 .7,.65 .5,.5 0,.5|.35,.5 .7,0",
    S="0,.15 .15,0 .55,0 .7,.15 .7,.35 .55,.5 .15,.5 0,.65 0,.85 .15,1 .55,1 .7,.85",
    T="0,1 .7,1|.35,1 .35,0",
    U="0,1 0,.2 .15,0 .55,0 .7,.2 .7,1",
    V="0,1 .35,0 .7,1",
    W="0,1 .15,0 .35,.55 .55,0 .7,1",
    X="0,1 .7,0|0,0 .7,1",
    Y="0,1 .35,.5 .7,1|.35,.5 .35,0",
    Z="0,1 .7,1 0,0 .7,0",
    ["0"]=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0|.1,.15 .6,.85",
    ["1"]=".1,.75 .35,1 .35,0|.1,0 .6,0",
    ["2"]="0,.8 .15,1 .55,1 .7,.8 .7,.65 0,0 .7,0",
    ["3"]="0,.85 .15,1 .55,1 .7,.8 .55,.5 .3,.5|.55,.5 .7,.2 .55,0 .15,0 0,.15",
    ["4"]=".55,0 .55,1 0,.3 .7,.3",
    ["5"]=".7,1 0,1 0,.55 .5,.55 .7,.35 .7,.2 .55,0 .15,0 0,.15",
    ["6"]=".65,.85 .5,1 .2,1 0,.7 0,.2 .15,0 .55,0 .7,.2 .7,.4 .55,.55 .15,.55 0,.4",
    ["7"]="0,1 .7,1 .15,0",
    ["8"]=".15,.5 0,.7 0,.85 .15,1 .55,1 .7,.85 .7,.7 .55,.5 .15,.5 0,.3 0,.15 .15,0 .55,0 .7,.15 .7,.3 .55,.5",
    ["9"]=".05,.15 .2,0 .5,0 .7,.3 .7,.8 .55,1 .15,1 0,.8 0,.6 .15,.45 .55,.45 .7,.6",
    ["."]=".32,0 .38,0",[","]=".38,.05 .28,-.15",["!"]=".35,1 .35,.3|.32,0 .38,0",
    ["?"]="0,.8 .15,1 .55,1 .7,.8 .7,.65 .35,.4 .35,.25|.32,0 .38,0",
    ["-"]=".1,.45 .6,.45",["_"]="0,-.05 .7,-.05",["+"]="0,.5 .7,.5|.35,.85 .35,.15",
    ["="]="0,.35 .7,.35|0,.65 .7,.65",["/"]="0,0 .7,1",["\\"]="0,1 .7,0",
    [":"]=".32,.7 .38,.7|.32,.1 .38,.1",[";"]=".32,.7 .38,.7|.38,.1 .28,-.1",
    ["("]=".55,1 .25,.75 .25,.25 .55,0",[")"]=".15,1 .45,.75 .45,.25 .15,0",
    ["["]=".55,1 .2,1 .2,0 .55,0",["]"]=".15,1 .5,1 .5,0 .15,0",
    ["<"]=".6,.9 .1,.5 .6,.1",[">"]=".1,.9 .6,.5 .1,.1",
    ["'"]=".35,1 .3,.8",['"']=".2,1 .15,.8|.55,1 .5,.8",
    ["#"]=".25,1 .1,0|.6,1 .45,0|0,.35 .7,.35|.05,.7 .75,.7",
    ["*"]=".35,.9 .35,.1|.05,.7 .65,.3|.05,.3 .65,.7",
    ["%"]="0,0 .7,1|0,.85 .1,1 .25,1 .3,.85 .25,.7 .1,.7 0,.85|.4,.15 .45,.3 .6,.3 .7,.15 .6,0 .45,0 .4,.15",
    ["&"]=".7,0 .1,.75 .1,.9 .25,1 .4,.9 .4,.75 0,.3 0,.15 .15,0 .4,0 .7,.4",
    ["@"]=".7,.2 .25,.2 .15,.35 .15,.65 .25,.8 .5,.8 .5,.2 .7,.4 .7,.8 .55,1 .1,1 -.1,.8 -.1,.2 .1,0 .6,0",
    ["$"]=".7,.85 .55,1 .15,1 0,.85 0,.65 .15,.5 .55,.5 .7,.35 .7,.15 .55,0 .15,0 0,.15|.35,1.15 .35,-.15",
}
for key,value in pairs({
    ["А"]="A",["В"]="B",["Е"]="E",["К"]="K",["М"]="M",["Н"]="H",["О"]="O",["Р"]="P",["С"]="C",["Т"]="T",["Х"]="X",
})do paths[key]=paths[value]end
for key,value in pairs({
    ["Б"]=".7,1 0,1 0,0 .5,0 .7,.2 .7,.35 .5,.55 0,.55",
    ["Г"]="0,0 0,1 .7,1",["Д"]="-.1,-.15 -.1,0 .8,0 .8,-.15|0,0 .2,1 .6,1 .7,0",
    ["Ё"]=paths.E.."|.15,1.18 .2,1.18|.5,1.18 .55,1.18",
    ["Ж"]="0,1 .35,.5 .7,1|0,0 .35,.5 .7,0|.35,1 .35,0",
    ["З"]=paths["3"],["И"]="0,1 0,0 .7,1 .7,0",
    ["Й"]="0,1 0,0 .7,1 .7,0|.15,1.2 .3,1.1 .5,1.2",
    ["Л"]="0,0 .15,1 .7,1 .7,0",["П"]="0,0 0,1 .7,1 .7,0",
    ["У"]="0,1 .35,.45|.7,1 .2,0 0,0",
    ["Ф"]=".35,1.1 .35,-.1|.15,.2 0,.35 0,.7 .15,.85 .55,.85 .7,.7 .7,.35 .55,.2 .15,.2",
    ["Ц"]="0,1 0,0 .7,0 .7,1|.7,0 .8,0 .8,-.2",
    ["Ч"]="0,1 0,.55 .2,.4 .7,.4|.7,1 .7,0",
    ["Ш"]="0,1 0,0 .7,0 .7,1|.35,1 .35,0",
    ["Щ"]="0,1 0,0 .7,0 .7,1|.35,1 .35,0|.7,0 .8,0 .8,-.2",
    ["Ъ"]="0,1 .2,1 .2,0 .5,0 .7,.15 .7,.4 .5,.55 .2,.55",
    ["Ы"]="0,1 0,0 .3,0 .45,.15 .45,.4 .3,.55 0,.55|.7,1 .7,0",
    ["Ь"]="0,1 0,0 .5,0 .7,.15 .7,.4 .5,.55 0,.55",
    ["Э"]="0,.85 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0 0,.15|.2,.5 .7,.5",
    ["Ю"]="0,1 0,0|0,.5 .2,.5|.35,0 .2,.2 .2,.8 .35,1 .55,1 .7,.8 .7,.2 .55,0 .35,0",
    ["Я"]="0,0 .4,.5|.7,0 .7,1 .2,1 0,.8 0,.65 .2,.5 .7,.5",
})do paths[key]=value end
local parsed={}
for letter,path in pairs(paths)do
    local strokes={}
    for stroke in path:gmatch("[^|]+")do
        local points={}
        for token in stroke:gmatch("%S+")do
            local x,y=token:match("^([^,]+),([^,]+)$")
            table.insert(points,{tonumber(x),tonumber(y),0})
        end
        table.insert(strokes,points)
    end
    parsed[letter]=strokes
end
function Font.compile(text,spacing,lineGap,letterWidth)
    letterWidth=letterWidth or 1
    assert(type(text)=="string"and #text<=1024,"Use at most 120 characters of English/Russian text.")
    local length=utf8.len(text);assert(length and length<=120,"Use valid UTF-8 text, up to 120 characters.")
    text=text:gsub("\r",""):gsub("\t"," ")
    local lines={{}};local count=0
    for _,code in utf8.codes(text)do
        if code==10 then
            assert(#lines<6,"Use at most six text lines.");table.insert(lines,{})
        elseif code==32 then table.insert(lines[#lines],false)
        elseif(code==0x308 or code==0x306)and #lines[#lines]>0 then
            local row=lines[#lines];local previous=row[#row]
            if code==0x308 and previous=="Е"then row[#row]="Ё"
            elseif code==0x306 and previous=="И"then row[#row]="Й"
            else error("Unsupported combining mark in text.",0)end
        else
            if code>=97 and code<=122 or code>=0x430 and code<=0x44f then code-=32 elseif code==0x451 then code=0x401 end
            local char=utf8.char(code)
            if char=="—"or char=="–"then char="-"elseif char=="«"or char=="»"then char='"'end
            assert(parsed[char],"Unsupported character: "..char..". Use English/Russian letters, digits and punctuation.")
            table.insert(lines[#lines],char);count+=1
        end
    end
    assert(count>0,"Enter text containing at least one letter, digit or punctuation mark.")
    local glyphs={};local width=0
    for line,row in ipairs(lines)do
        local rowWidth=math.max(0,#row*(.7*letterWidth+spacing)-spacing);width=math.max(width,rowWidth)
        for column,letter in ipairs(row)do if letter then
            local x=(column-1)*(.7*letterWidth+spacing)-rowWidth*.5
            local y=(#lines-line)*(1+lineGap)-(#lines-1)*(1+lineGap)*.5-.5
            local strokes={}
            for _,stroke in ipairs(parsed[letter])do
                local points={};for _,p in ipairs(stroke)do table.insert(points,{p[1]*letterWidth+x,p[2]+y,0})end
                table.insert(strokes,points)
            end
            table.insert(glyphs,{letter=letter,strokes=strokes})
        end end
    end
    return{glyphs=glyphs,width=width,height=1+(#lines-1)*(1+lineGap),characters=count,lines=#lines}
end
local function distance(a,b)return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)end
function Font.routes(layout,count,lift)
    local routes={};for i=1,count do routes[i]={segments={},length=0}end
    local function segment(route,a,b,draw)
        local length=distance(a,b)/(draw and 1 or 2.5)
        if length<.000001 then return end
        table.insert(route.segments,{a=a,b=b,draw=draw,start=route.length,length=length})
        route.length+=length
    end
    local function move(route,nextPoint)
        if not route.last then route.first=nextPoint;return end
        local a,b=route.last,nextPoint
        if distance(a,b)<.000001 then return end
        local backA={a[1],a[2],-lift};local backB={b[1],b[2],-lift}
        segment(route,a,backA,false);segment(route,backA,backB,false);segment(route,backB,b,false)
    end
    for _,glyph in ipairs(layout.glyphs)do
        local route=routes[1]
        for i=2,count do if routes[i].length<route.length then route=routes[i]end end
        for _,stroke in ipairs(glyph.strokes)do
            move(route,stroke[1])
            for i=2,#stroke do segment(route,stroke[i-1],stroke[i],true)end
            route.last=stroke[#stroke]
        end
    end
    local longest=0
    for _,route in ipairs(routes)do
        if route.last then
            local back={route.last[1],route.last[2],-lift};segment(route,route.last,back,false)
            local backStart={route.first[1],route.first[2],-lift};segment(route,back,backStart,false)
            segment(route,backStart,route.first,false);route.last=route.first
        end
        longest=math.max(longest,route.length)
    end
    -- Extra writers reinforce existing glyph routes at staggered phases.
    -- They must not sit idle when there are fewer glyphs than sparklers.
    local groups={}
    for i,route in ipairs(routes)do if route.length>0 then table.insert(groups,{route=route,indices={i}})end end
    for i,route in ipairs(routes)do if route.length==0 and #groups>0 then
        local group=groups[1]
        for j=2,#groups do if #groups[j].indices<#group.indices then group=groups[j]end end
        routes[i]=table.clone(group.route);table.insert(group.indices,i)
    end end
    for _,group in ipairs(groups)do
        for ordinal,index in ipairs(group.indices)do routes[index].phase=(ordinal-1)/#group.indices end
    end
    return routes,longest
end
function Font.sample(route,travel)
    if #route.segments==0 then return{0,0,-1},false end
    if travel>=route.length then return route.last,false end
    local low,high=1,#route.segments
    while low<high do local mid=math.floor((low+high)/2);local s=route.segments[mid];if travel>=s.start+s.length then low=mid+1 else high=mid end end
    local s=route.segments[low];local t=math.clamp((travel-s.start)/s.length,0,1)
    return{s.a[1]+(s.b[1]-s.a[1])*t,s.a[2]+(s.b[2]-s.a[2])*t,s.a[3]+(s.b[3]-s.a[3])*t},s.draw
end
return Font

end)()
local tab=Window:DrawTab({Name="Sparker Text",Icon="type"})
local main=tab:AddSection({Name="Sparker Text",Position="left"})
local placement=tab:AddSection({Name="Target and placement",Position="left"})
local settings=tab:AddSection({Name="Writing",Position="right"})
local appearance=tab:AddSection({Name="Extra local trail",Position="right"})
local ctx=Rig.new("Sparker Text",main);ctx.followOwnedSlots=true;ctx.keepPositionConstraints=true;ctx.needsPlot=true;ctx.followMaxLinearVelocity=1000
local text="привет"
local size,speed,height,letterWidth=12,90,28,1
local spacing,lineGap,penLift=.25,.5,.5
local wanted=4
local offsetX,offsetZ,yaw,tilt=0,0,0,0
local mode,selected="Follow me","None"
local enhanced=false
local trailWidth,trailLifetime,trailColor=.2,4,Color3.fromRGB(100,255,220)
local styleVersion=0
local layout=Font.compile(text,spacing,lineGap,letterWidth)
local slots,routes={},{}
local travel=0
local anchor,frozenAnchor,homeState
local labelTime=0
-- Keep every native assembly together when house ownership/range changes.
local holding={parts={},poses=setmetatable({},{__mode="k"}),tokens=0,cursor=1,clock=0}
function ctx:ownsPhysics(part)
    if not part or not part.Parent or part.Anchored then return false end
    local native=RuntimeEnvironment.isnetworkowner
    if type(native)=="function"then local ok,value=pcall(native,part);if ok and type(value)=="boolean"then return value end end
    local ok,age=pcall(function()return part.ReceiveAge end)
    return ok and age==0
end
function ctx:claim(part,gen)
    local deadline=os.clock()+3
    repeat
        self:check(gen);askOwner(part,true)
        if self:ownsPhysics(part)then return end
        task.wait(.15)
    until os.clock()>deadline or not part.Parent
    error("Cannot control sparkler part "..part.Name..". Take the toy and Retry Sparker Text.",0)
end
local function preparePiece(pose,piece,reference)
    if piece:IsA("BasePart")then
        if not pose.offsets[piece]then pose.offsets[piece]=reference:ToObjectSpace(piece.CFrame)end
        ctx:property(piece,"CanCollide",false);ctx:property(piece,"CanTouch",false);ctx:property(piece,"Massless",true)
    end
end
function ctx.prepareToy(toy)
    local root=ctx:toyPart(toy);assert(root,"Sparkler has no physical root.")
    local pose={origin=root.CFrame,offsets={}};holding.poses[toy]=pose
    for _,piece in ipairs(toy:GetDescendants())do preparePiece(pose,piece,pose.origin)end
    pose.connection=ctx:listen(toy.DescendantAdded,function(piece)
        if piece:IsA("BasePart")and not pose.offsets[piece]then preparePiece(pose,piece,root.Parent and root.CFrame or pose.origin)end
    end)
end
function holding:release(slot,forget)
    local pose=slot.toy and self.poses[slot.toy]
    if forget and pose then
        if pose.connection then pose.connection:Disconnect();local index=table.find(ctx.connections,pose.connection);if index then table.remove(ctx.connections,index)end end
        self.poses[slot.toy]=nil
    end
    for i=#self.parts,1,-1 do if self.parts[i].ownerSlot==slot then table.remove(self.parts,i)end end
    for _,object in ipairs(slot.holdResources or{})do
        object:Destroy();local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    slot.holdResources={}
end
local function resource(slot,class,parent)
    local object=ctx:resource(Instance.new(class));object.Name="FunalitySparkerHold"..class
    table.insert(slot.holdResources,object);object.Parent=parent;return object
end
function holding:bind(slot)
    local pose=self.poses[slot.toy];assert(pose,"Sparkler assembly pose is unavailable.")
    slot.holdResources=slot.holdResources or{}
    local primary=slot.controlled.AssemblyRootPart or slot.controlled
    local seen={}
    for _,hold in ipairs(self.parts)do if hold.ownerSlot==slot then seen[hold.assembly]=true end end
    local assemblies={primary}
    for piece in pairs(pose.offsets)do if piece.Parent then table.insert(assemblies,piece.AssemblyRootPart or piece)end end
    for _,assembly in ipairs(assemblies)do
        if not assembly.Parent or assembly.Anchored or seen[assembly]then continue end
        seen[assembly]=true
        local hold
        if assembly==primary then
            hold={part=slot.part,controlled=slot.controlled,attachment=slot.attachment,target=slot.target,position=slot.position,orientation=slot.orientation}
        else
            local att=resource(slot,"Attachment",assembly)
            local target=resource(slot,"Attachment",slot.part)
            target.CFrame=slot.target.CFrame*slot.attachment.CFrame:Inverse()*(pose.offsets[assembly]or pose.origin:ToObjectSpace(assembly.CFrame))
            local ap=resource(slot,"AlignPosition",assembly)
            ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
            ap.MaxForce=4000000;ap.MaxVelocity=1000;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
            local ao=resource(slot,"AlignOrientation",assembly)
            ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target
            ao.MaxTorque=4000000;ao.Responsiveness=200
            hold={part=slot.part,controlled=assembly,attachment=att,target=target,position=ap,orientation=ao}
        end
        hold.position.MaxVelocity=1000;hold.position.RigidityEnabled=true;hold.position.Enabled=true
        hold.orientation.RigidityEnabled=true;hold.orientation.Enabled=true
        local att=resource(slot,"Attachment",assembly)
        local force=resource(slot,"VectorForce",assembly)
        force.Attachment0=att;force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true
        force.Enabled=true;force.Force=Vector3.new(0,assembly.AssemblyMass*Workspace.Gravity,0)
        hold.gravity=force;hold.assembly=assembly;hold.ownerSlot=slot;hold.lastRequest=-10
        table.insert(self.parts,hold)
    end
end
function holding:update(dt)
    self.clock+=dt
    local repairs={};local lost=0
    for _,hold in ipairs(self.parts)do
        if not hold.controlled.Parent or not hold.part.Parent or not hold.attachment.Parent or not hold.target.Parent or not hold.position.Parent or not hold.orientation.Parent or not hold.gravity.Parent
            or(hold.controlled.AssemblyRootPart or hold.controlled)~=hold.assembly then
            repairs[hold.ownerSlot]=true
        else
            hold.position.Enabled=true;hold.orientation.Enabled=true;hold.gravity.Enabled=true
            hold.gravity.Force=Vector3.new(0,hold.assembly.AssemblyMass*Workspace.Gravity,0)
            if not ctx:ownsPhysics(hold.controlled)then lost+=1 end
        end
    end
    -- Lost assemblies take priority, but the queue stays fair during sustained
    -- denial. Avoid one remote per part per render frame for large texts.
    self.tokens=math.min(4,self.tokens+dt*(lost>0 and 24 or 12))
    while self.tokens>=1 and #self.parts>0 do
        local selected
        for _,hold in ipairs(self.parts)do
            if hold.controlled.Parent and not ctx:ownsPhysics(hold.controlled)and self.clock-hold.lastRequest>=.15 and(not selected or hold.lastRequest<selected.lastRequest)then selected=hold end
        end
        if not selected then
            self.cursor=(self.cursor-1)%#self.parts+1;selected=self.parts[self.cursor];self.cursor+=1
        end
        if selected.controlled.Parent then askOwner(selected.controlled,true);selected.lastRequest=self.clock end
        self.tokens-=1
    end
    ctx:followSlots(self.parts,dt)
    for _,slot in ipairs(slots)do
        if not slot.building and slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent and self.clock>=(slot.nextAssemblyScan or 0)then
            slot.nextAssemblyScan=self.clock+.3
            local pose=self.poses[slot.toy]
            if pose then
                for _,piece in ipairs(slot.toy:GetDescendants())do if piece:IsA("BasePart")and not pose.offsets[piece]then preparePiece(pose,piece,slot.controlled.CFrame)end end
                self:bind(slot)
            end
        end
    end
    return repairs
end
function ctx:repairSlot(slot)
    if self.repairing or slot.building or holding.clock<(slot.nextRepair or 0)then return end
    self.repairing=true;local gen=self.generation
    task.spawn(function()
        local ok,err=pcall(function()
            self:check(gen)
            local survives=slot.toy and slot.toy.Parent and slot.controlled and slot.controlled.Parent
            holding:release(slot,not survives)
            if survives then
                for _,object in ipairs({slot.position,slot.orientation,slot.attachment})do
                    object:Destroy();local index=table.find(self.resources,object);if index then table.remove(self.resources,index)end
                end
                if not slot.part.Parent then
                    local frame=slot.part.CFrame;slot.part=newRigTarget(self,"FunalitySparkerText "..slot.index);slot.part.CFrame=frame
                end
                local target=slot.part:FindFirstChild("Attachment")
                if not target then target=self:resource(Instance.new("Attachment",slot.part));target.Name="Attachment"end
                local att=self:resource(Instance.new("Attachment",slot.controlled));att.Name="AirflowFunToyAttachment";att.CFrame=slot.nativeAlignment
                local ap=self:resource(Instance.new("AlignPosition",slot.controlled));ap.Name="AirflowFunPosition"
                ap.Mode=Enum.PositionAlignmentMode.TwoAttachment;ap.Attachment0=att;ap.Attachment1=target
                ap.MaxForce=4000000;ap.MaxVelocity=1000;ap.Responsiveness=200;ap.ApplyAtCenterOfMass=true
                local ao=self:resource(Instance.new("AlignOrientation",slot.controlled));ao.Name="AirflowFunOrientation"
                ao.Mode=Enum.OrientationAlignmentMode.TwoAttachment;ao.Attachment0=att;ao.Attachment1=target;ao.MaxTorque=4000000;ao.Responsiveness=200
                slot.target=target;slot.attachment=att;slot.position=ap;slot.orientation=ao
                holding:bind(slot)
            else
                local name,align=slot.name,slot.align
                self:retireSlot(slot);self:attach(slot,name,gen,align,true)
            end
        end)
        if self.generation~=gen then return end
        self.repairing=false;slot.nextRepair=ok and 0 or holding.clock+10
        if ok then self:statusText("active")else self:statusText("writer repair unavailable; retry in 10s");warn("Sparker Text writer repair: "..tostring(err))end
    end)
end

local textBox,modeControl,playerControl
local progress=main:AddLabel("Ready to write")
local capacityLabel=main:AddLabel("House: 600 points, 15 reserved; sparkler: 20 points")
local frozenRoot,lastSpawnAt
-- Costs from the user-provided game catalog; all other listed toys cost five.
-- Explicit native SpacePoints metadata takes precedence when present.
local houseCosts={}
for cost,names in pairs({
    [10]="BallBasketball BallMagicLight BombBalloon BombDarkMatter BombMissile CounterSink FactoryLight FanElectricLittle FireExtinguisher FireworkMissile FlagUnitedStatesOfAmerica FlyingToyHelicopter FlyingToyPlane FlyingToyUfo FridgeBlack FutureAngularDesk JapaneseLantern LightLampDeskLampBent LightLampGray MineralCrystalPink NpcRobloxianMascot PlantPottedTreeChristmas PoopPile PoopPileSparkle PresentBig PresentSmall RollerGrayPurple Snowflake SpookyCandle1 SpookyCandle3 SpookyCandle5 SpotlightBlue SpotlightCyan SpotlightCyanBlue SpotlightCyanGreen SpotlightGreen SpotlightMagenta SpotlightMagentaBlue SpotlightMagentaRed SpotlightRed SpotlightWhite SpotlightYellow SpotlightYellowGreen SpotlightYellowRed SprayCanWD TeapotUtah ToyAnimalBear ToyAnimalDuck ToyAnimalFrog ToyAnimalTiger ToyAnimalUnicorn TractorGreen TractorOrange TractorRed YouDecoy YouFigurine",
    [15]="BubbleBlower MidiMaker PetSnowman PetTurkeyLeg PlayhouseGingerbread YouLittle",
    [20]="Campfire FireworkSparkler FloatingIsland",
    [25]="CreatureBlobman CreatureRobot DiscoColorBall FireworkSmokeBomb JukeboxBlue JukeboxOrange",
})do for name in names:gmatch("%S+")do houseCosts[name]=cost end end
local function houseFolder()
    local items=Workspace:FindFirstChild("PlotItems")
    return ctx.plot and items and items:FindFirstChild(ctx.plot.Name)
end
function ctx:inventoryFolders()
    local folder=houseFolder();return folder and{folder}or{}
end
local function houseBudget()
    local folder=houseFolder();assert(folder,"Your house toy inventory is unavailable.")
    local used,reusable=15,0
    for _,toy in ipairs(folder:GetChildren())do if toy:IsA("Model")or toy:IsA("BasePart")then
        local value=tonumber(toy:GetAttribute("SpacePoints"))
        local counter=toy:FindFirstChild("SpacePoints")
        if not value and counter and(counter:IsA("IntValue")or counter:IsA("NumberValue"))then value=tonumber(counter.Value)end
        if not value or value~=value or value<0 or value>600 then value=houseCosts[toy.Name]or 5 end
        used+=value
        if toy.Name=="FireworkSparkler"and not ToyUse[toy]and toy:GetAttribute("Connected1")~=true and not toy:GetAttribute("AirflowPendingDelete")then
            local part=ctx:toyPart(toy);if part and not part.Anchored then reusable+=1 end
        end
    end end
    local free=math.max(0,600-used)
    capacityLabel:Edit(string.format("House: %d / 600 points | %d free | %d reusable writers",used,free,reusable))
    return free,reusable
end
-- The normal player's 100-point counter is unrelated to house inventory.
function ctx:waitToyCapacity(_,gen)
    local deadline=os.clock()+3
    local free=houseBudget()
    while free<20 and os.clock()<deadline do self:check(gen);task.wait(.1);free=houseBudget()end
    self:check(gen);assert(free>=20,"House is full: one new sparkler needs 20 free house points (600 total, 15 reserved).")
end
local function fitHouseWriters()
    local free,reusable=houseBudget()
    local count=math.min(wanted,math.floor(free/20)+reusable)
    assert(count>=1,"House is full: one new sparkler needs 20 free house points (600 total, 15 reserved).")
    if count<wanted then notify("Sparker Text",string.format("House has %d free points: using %d of %d writers.",free,count,wanted))end
    return count
end
local function freezeSpawnRoot()
    if frozenRoot then return end
    frozenRoot=characterRoot();assert(frozenRoot,"Character is unavailable.")
    ctx:property(frozenRoot,"Anchored",true)
end
local function unfreezeSpawnRoot()
    local root=frozenRoot;frozenRoot=nil
    local saved=root and ctx.properties[root]
    local entry=saved and saved.Anchored
    if entry then
        if root.Parent and root.Anchored==entry.value then root.Anchored=entry.old end
        saved.Anchored=nil;if not next(saved)then ctx.properties[root]=nil end
    end
end
local function describe()
    progress:Edit(string.format("%d characters | %d lines | %.1f x %.1f studs | %d writers",layout.characters,layout.lines,layout.width*size,layout.height*size,#slots))
end
local function restart()
    travel=0
    for _,slot in ipairs(slots)do
        for _,trail in ipairs(slot.trails or{})do if trail.Parent then pcall(function()trail:Clear()end)end end
        if slot.extra then pcall(function()slot.extra:Clear()end)end
    end
end
local function replan(nextLayout)
    layout=nextLayout or Font.compile(text,spacing,lineGap,letterWidth)
    routes=Font.routes(layout,math.max(1,#slots),penLift)
    restart();describe()
end
local function rootForMode()
    if mode=="Follow me"then return characterRoot()end
    if mode=="Follow player"then
        for _,player in ipairs(Players:GetPlayers())do if player.Name==selected then return player.Character and player.Character:FindFirstChild("HumanoidRootPart")end end
    end
end
local function capture(root)
    if not root then return end
    local direction=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
    if direction.Magnitude<.001 then direction=Vector3.new(0,0,-1)end
    return CFrame.new(root.Position)*CFrame.lookAt(Vector3.zero,direction.Unit)
end
local function restoreHome(gen)
    local state=homeState
    if state and state.character==LocalPlayer.Character and state.root.Parent then
        state.root.CFrame=state.frame;state.root.AssemblyLinearVelocity=Vector3.zero
    end
    homeState=nil;ctx.suspended=false
    if gen then task.wait(.2);ctx:check(gen)end
end
-- Every initial/replacement toy comes from the owned house. Repairs suspend
-- following, visit that house, and restore the caller's position afterward.
local takeToy=ctx.takeToy
function ctx:takeToy(name,gen,fresh,_,skipClaim)
    local root=characterRoot();assert(root,"Character is unavailable.")
    local repair=not self.working
    if repair then homeState={root=root,character=LocalPlayer.Character,frame=root.CFrame};self.suspended=true end
    local ok,toy,part=pcall(function()
        self:ensurePlot(gen);freezeSpawnRoot()
        if lastSpawnAt then local waitFor=.5-(os.clock()-lastSpawnAt);if waitFor>0 then task.wait(waitFor);self:check(gen)end end
        local inPlot=LocalPlayer:FindFirstChild("InPlot")
        assert(insidePlot(self.plot,root)and(not inPlot or inPlot.Value),"House entry was lost before spawning a writer. Retry Sparker Text.")
        local spawnFrame=self.plot.PlotArea.CFrame*CFrame.new(0,-5,0)
        local result,physical=takeToy(self,name,gen,fresh,spawnFrame,skipClaim)
        lastSpawnAt=os.clock();return result,physical
    end)
    if repair and self:active(gen)then unfreezeSpawnRoot();restoreHome(gen)end
    if not ok then error(toy,0)end
    return toy,part
end
local function scanTrails(slot)
    slot.trails={}
    if slot.toy and slot.toy.Parent then
        for _,object in ipairs(slot.toy:GetDescendants())do
            if object:IsA("Trail")and object.Name~="FunalitySparkerTextTrail"then table.insert(slot.trails,object)end
        end
    end
    slot.scanTime=0
end
local attach=ctx.attach
function ctx:attach(slot,...)
    holding:release(slot,true)
    attach(self,slot,...)
    slot.nativeAlignment=slot.attachment.CFrame
    holding:bind(slot)
    self:followSlots(holding.parts,0)
end
local function style(slot)
    if slot.extra then
        slot.extra.Lifetime=trailLifetime;slot.extra.Color=ColorSequence.new(trailColor)
        slot.extraAttachment0.Position=slot.tip+slot.ribbonAxis*trailWidth*.5
        slot.extraAttachment1.Position=slot.tip-slot.ribbonAxis*trailWidth*.5
    end
    slot.styleVersion=styleVersion
end
local function ensureRibbon(slot)
    local part=slot.controlled
    if not part or not part.Parent or not slot.tip or(slot.extra and slot.extra.Parent)then return end
    local a=ctx:resource(Instance.new("Attachment"));a.Name="FunalityTextRibbon0";a.Parent=part
    local b=ctx:resource(Instance.new("Attachment"));b.Name="FunalityTextRibbon1";b.Parent=part
    local trail=ctx:resource(Instance.new("Trail"));trail.Name="FunalitySparkerTextTrail"
    trail.Attachment0=a;trail.Attachment1=b;trail.FaceCamera=true;trail.LightEmission=1;trail.LightInfluence=0;trail.MinLength=.01;trail.Enabled=false;trail.Parent=part
    slot.extra=trail;slot.extraAttachment0=a;slot.extraAttachment1=b;slot.extras={trail,a,b}
    style(slot)
end
local function align(slot,toy,part,attachment)
    for _,object in ipairs(slot.extras or{})do
        object:Destroy();local index=table.find(ctx.resources,object);if index then table.remove(ctx.resources,index)end
    end
    local bounds=part.Size
    local axis=bounds.Y>=bounds.X and bounds.Y>=bounds.Z and Vector3.yAxis or(bounds.X>=bounds.Z and Vector3.xAxis or Vector3.zAxis)
    local length=math.max(bounds.X,bounds.Y,bounds.Z)
    local up=math.abs(axis.Y)>.95 and Vector3.xAxis or Vector3.yAxis
    slot.tip=axis*length*.5;slot.ribbonAxis=up
    attachment.CFrame=CFrame.lookAt(slot.tip,slot.tip+axis,up)
    scanTrails(slot);slot.extras={};slot.extra=nil
    -- This optional ribbon is client decoration. Native sparkler effects and
    -- their server-visible settings are never replaced with a fake text model.
    if enhanced then ensureRibbon(slot)end
    style(slot)
end
local function update(dt)
    local target=not ctx.suspended and rootForMode()
    if not anchor then anchor=mode=="Frozen"and frozenAnchor or capture(target or characterRoot());if not anchor then return end end
    if target then
        local desired=capture(target)
        anchor=CFrame.new(desired.Position)*anchor.Rotation:Lerp(desired.Rotation,1-math.exp(-9*dt))
    end
    if ctx.ready then travel+=dt*speed/size end
    local base=anchor*CFrame.new(offsetX,height+layout.height*size*.5,offsetZ)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(math.rad(tilt),0,0)
    for i,slot in ipairs(slots)do
        local route=routes[i]
        local distance=route.length>0 and(travel+route.length*(route.phase or 0))%route.length or 0
        local point,draw=Font.sample(route,distance)
        slot.part.CFrame=base*CFrame.new(point[1]*size,point[2]*size,point[3]*size)
        draw=draw and ctx.ready and not slot.building
        slot.scanTime=(slot.scanTime or 0)+dt;if slot.scanTime>1 then scanTrails(slot)end
        for _,trail in ipairs(slot.trails or{})do if trail.Parent then ctx:property(trail,"Enabled",draw)end end
        if slot.extra then
            if slot.styleVersion~=styleVersion then style(slot)end
            slot.extra.Enabled=enhanced and draw
        end
    end
    local repairs=holding:update(dt)
    if ctx.ready then
        for _,slot in ipairs(slots)do
            if not slot.building and(not slot.toy or not slot.toy.Parent or not slot.controlled or not slot.controlled.Parent or not slot.attachment or not slot.attachment.Parent or not slot.position or not slot.position.Parent or not slot.orientation or not slot.orientation.Parent)then ctx:repairSlot(slot);break end
        end
        for slot in pairs(repairs)do ctx:repairSlot(slot)end
    end
    labelTime+=dt
    if ctx.ready and labelTime>=.25 then
        labelTime=0
        local state="writing continuously"
        if mode=="Follow player"and not target then state="waiting for "..selected.." | "..state end
        progress:Edit(string.format("%s | %d writers | %.1f x %.1f studs",state,#slots,layout.width*size,layout.height*size))
    end
end
ctx.onStop=function()
    unfreezeSpawnRoot();restoreHome();ctx.ready=false;ctx.suspended=false;lastSpawnAt=nil
    table.clear(holding.parts);table.clear(holding.poses);holding.tokens=0;holding.cursor=1;holding.clock=0
    table.clear(slots);table.clear(routes);anchor=nil;travel=0
end
ctx:bindToggle(main,function(gen)
    if mode=="Follow player"then assert(rootForMode(),"Choose a player with a spawned character before building.")end
    if SharedState.HandCarry then SharedState.HandCarry:releaseCarry()end
    for _,other in ipairs(FunControllers)do
        if other.title=="Spider Legs"or other.title=="Centipede"or other.title=="Control All"or other.title=="Realistic Cat"or other.title=="UFO"then other:stop();other:sync(false)end
    end
    ctx:ensureHouseBarrier(gen);ctx:ensurePlot(gen)
    local root=characterRoot();assert(root,"Character is unavailable.")
    ctx.suspended=true;freezeSpawnRoot()
    local count=fitHouseWriters()
    for i=1,count do table.insert(slots,{index=i,part=newRigTarget(ctx,"FunalitySparkerText "..i),building=true})end
    replan();update(0);ctx:step(RunService.PreSimulation,update)
    for i,slot in ipairs(slots)do
        ctx:statusText("building writer "..i.."/"..count);ctx:attach(slot,"FireworkSparkler",gen,align);slot.building=false
    end
    unfreezeSpawnRoot();ctx.suspended=false;houseBudget()
    anchor=mode=="Frozen"and frozenAnchor or capture(rootForMode()or characterRoot());ctx.ready=true;update(0)
end)
textBox=main:AddTextbox({Name="Sparker text",Default=text,Placeholder="English / Russian text",Finished=true,Callback=function(v)
    if v==text then return end
    local ok,result=pcall(Font.compile,tostring(v),spacing,lineGap,letterWidth)
    if not ok then notify("Sparker Text",tostring(result));if textBox then textBox:SetValue(text)end;return end
    text=tostring(v);replan(result)
end})
main:AddButton({Name="Replay Sparker Text",Callback=restart})
modeControl=placement:AddDropdown({Name="Sparker follow mode",Values={"Follow me","Follow player","Frozen"},Default=mode,Multi=false,Callback=function(v)
    if v=="Frozen"then frozenAnchor=anchor or capture(rootForMode()or characterRoot());anchor=frozenAnchor end
    mode=v
end})
local function playerNames()
    local names={};for _,player in ipairs(Players:GetPlayers())do if player~=LocalPlayer then table.insert(names,player.Name)end end
    table.sort(names);if #names==0 then table.insert(names,"None")end;return names
end
local names=playerNames();selected=names[1]
playerControl=placement:AddDropdown({Name="Sparker player",Values=names,Default=selected,Multi=false,Persist=false,Callback=function(v)selected=tostring(v or"None")end})
placement:AddButton({Name="Freeze Sparker Text here",Callback=function()modeControl:SetDefault("Frozen")end})
placement:AddButton({Name="Sparker Text follow me",Callback=function()modeControl:SetDefault("Follow me")end})
placement:AddButton({Name="Give Sparker Text to player",Callback=function()
    if selected=="None"then notify("Sparker Text","Choose a player first.");return end
    modeControl:SetDefault("Follow player")
end})
local function refreshPlayers()
    local values=playerNames();if not table.find(values,selected)then table.insert(values,selected)end
    playerControl:SetValues(values);playerControl:SetDefault(selected)
end
for _,signal in ipairs({Players.PlayerAdded,Players.PlayerRemoving})do table.insert(lifecycle,signal:Connect(function()task.defer(function()if not Unloaded then refreshPlayers()end end)end))end
Config:registerExtra("sparker-text-target",{
    get=function()return{player=selected}end,
    validate=function(v)assert(type(v)=="table"and type(v.player)=="string"and #v.player<=50,"Invalid Sparker Text target.")end,
    set=function(v)selected=v.player;refreshPlayers()end,
})
sectionSlider(settings,"Sparker letter size",2,40,12,function(v)size=v;describe()end,1)
sectionSlider(settings,"Sparker letter width",.25,4,1,function(v)letterWidth=v;replan()end,2)
sectionSlider(settings,"Sparker writing speed",20,1000,90,function(v)speed=v end)
sectionSlider(settings,"Sparker writers",1,29,4,function(v)
    v=math.floor(v);if v~=wanted then wanted=v;if ctx.enabled then notify("Sparker Text","Use Retry Sparker Text to change the writer count.")end end
end)
sectionSlider(settings,"Sparker letter spacing",.1,1,.25,function(v)spacing=v;replan()end,2)
sectionSlider(settings,"Sparker line spacing",.25,2,.5,function(v)lineGap=v;replan()end,2)
sectionSlider(settings,"Sparker pen lift",.1,2,.5,function(v)penLift=v;replan()end,2)
sectionSlider(placement,"Sparker height",5,120,28,function(v)height=v end,1)
sectionSlider(placement,"Sparker offset X",-80,80,0,function(v)offsetX=v end,1)
sectionSlider(placement,"Sparker offset Z",-80,80,0,function(v)offsetZ=v end,1)
sectionSlider(placement,"Sparker yaw",-180,180,0,function(v)yaw=v end)
sectionSlider(placement,"Sparker tilt",-70,70,0,function(v)tilt=v end)
appearance:AddToggle({Name="Extra local Sparker trail",Default=false,Callback=function(v)
    enhanced=v;styleVersion+=1
    if ctx.enabled then
        for _,slot in ipairs(slots)do
            if v then ensureRibbon(slot)elseif slot.extra then slot.extra.Enabled=false end
        end
    end
end})
sectionSlider(appearance,"Sparker local trail width",.05,1,.2,function(v)trailWidth=v;styleVersion+=1 end,2)
sectionSlider(appearance,"Sparker local trail lifetime",.2,15,4,function(v)trailLifetime=v;styleVersion+=1 end,1)
appearance:AddColorPicker({Name="Sparker local trail color",Default=trailColor,Callback=function(v)trailColor=v;styleVersion+=1 end})
main:AddParagraph({Name="Sparker instructions",Content="English/Russian letters (block capitals, including Yo and Short I), digits, punctuation, spaces and newlines; maximum 120 characters and six lines. Real sparklers follow vector letter strokes. Build claims/enters a house and creates all writers there, including replacements. House capacity is 600 points with 15 reserved; each sparkler costs 20, so an otherwise empty house fits 29. Existing house toys reduce the available count. Normal outside inventory counters are not used. The character stays still during building; movement is restored afterward. Text, speed (20-1000), size, horizontal letter width and placement update live. Width keeps letter height and inter-letter spacing unchanged. Every writer follows its own continuous closed loop without waiting for other writers. Spare writers repeat glyph routes at staggered phases. Replay resets the drawing phases. Frozen locks the origin while writing continues. Missing players hold the last origin and resume following when their character returns. Other movement rigs stop for the build."})
appearance:AddParagraph({Name="Trail visibility",Content="The physical sparklers and their native game effects are used by default. Other clients use the game's own trail lifetime/color and physics replication; this script cannot extend their trails. The optional ribbon and its width/color/lifetime settings are visible only to you. Pen lifts move behind the letter plane; native trails are also locally paused during travel to avoid connecting strokes."})
describe()
end
initializeSparkerText()
end

if FunalityBoot then FunalityBoot:stage("Visual")end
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

if FunalityBoot then FunalityBoot:stage("Configs")end
do
local tab=Window:DrawTab({Name="Configs",Icon="save"})
local main=tab:AddSection({Name="Configurations",Position="left"})
local transfer=tab:AddSection({Name="Import and export",Position="right"})
local name="default"
local restore=false
local draft=""
local choices=Config:listDocuments("configs")
local selected=choices[1]or""
local list=main:AddDropdown({Name="Saved config",Values=choices,Multi=false,Default=choices[1],Callback=function(v)selected=v or""end})
local json
local function action(fn)
    local ok,result=pcall(fn)
    notify("Configs",ok and(result or"Done")or tostring(result))
end
local function refresh()
    local values=Config:listDocuments("configs");list:SetValues(values)
    if #values>0 then list:SetDefault(values[1])end
end
main:AddTextbox({Name="Config name",Default="default",Finished=true,Callback=function(v)name=v end})
main:AddToggle({Name="Restore enabled features",Default=false,Callback=function(v)restore=v end})
main:AddButton({Name="Save config",Callback=function()action(function()
    local saved,where=Config:saveDocument("configs",name,Config:snapshot());refresh()
    return "Saved "..saved.." ("..where..")"
end)end})
main:AddButton({Name="Load config",Callback=function()action(function()
    Config:apply(Config:readDocument("configs",selected~=""and selected or name),restore)
    return "Configuration loaded."
end)end})
main:AddButton({Name="Delete config",Callback=function()action(function()
    Config:deleteDocument("configs",selected~=""and selected or name);selected="";refresh();return"Configuration deleted."
end)end})
main:AddLabel(Config:storageText())
json=transfer:AddTextbox({Name="Config JSON",Default="",Placeholder="Export or paste configuration JSON",Finished=true,Callback=function(v)draft=v end})
transfer:AddButton({Name="Export config JSON",Callback=function()action(function()
    draft=Config:encode(Config:snapshot());json:SetValue(draft)
    local clipboard=filesystem("setclipboard")or filesystem("toclipboard")
    if clipboard then clipboard(draft)end
    return clipboard and"JSON exported and copied."or"JSON is in the Config JSON field."
end)end})
transfer:AddButton({Name="Import config JSON",Callback=function()action(function()
    Config:apply(Config:decode(draft),restore);return"JSON configuration applied."
end)end})
transfer:AddParagraph({Name="What is saved",Content="All feature settings, menu key, selected forms and the complete Firework Editor layout. Effects stay off when loading unless Restore enabled features is enabled. Editor presets can also be saved separately in the editor tab."})
end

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
notify("funality","Centipede, Item Animate and other features are ready. Menu: M.")

]======]
local compiled,compileError=compiler(FUNALITY_MAIN,"funality.main")
if not compiled then FunalityBoot:fail(compileError);return end
local function trace(errorMessage)
    return debug and debug.traceback and debug.traceback(tostring(errorMessage),2)or tostring(errorMessage)
end
local started,startError=xpcall(function()return compiled(FunalityBoot)end,trace)
if not started then FunalityBoot:fail(startError);return end
FunalityBoot:complete()
