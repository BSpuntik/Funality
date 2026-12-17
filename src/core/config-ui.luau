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
