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
