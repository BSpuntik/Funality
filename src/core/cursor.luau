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
