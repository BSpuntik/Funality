-- funality GitHub loader. Source: https://raw.githubusercontent.com/BSpuntik/Funality/main/dist/funality.luau
local ok,source=pcall(function()return game:HttpGet("https://raw.githubusercontent.com/BSpuntik/Funality/main/dist/funality.luau")end)
if not ok or type(source)~="string" or #source<100 then
    error("funality download failed: "..tostring(source),0)
end
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local run,err=loadstring(source,"funality.github")
assert(run,"funality compilation failed: "..tostring(err))
return run()
