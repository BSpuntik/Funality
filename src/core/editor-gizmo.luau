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
