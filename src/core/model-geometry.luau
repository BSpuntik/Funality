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
