-- funality loader: resolve a branch once, then download an immutable commit.
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local http=game:GetService("HttpService")
local revision="main"
local nonce=http:GenerateGUID(false)
local resolved,metadata=pcall(function()
    return http:JSONDecode(game:HttpGet("https://api.github.com/repos/BSpuntik/Funality/commits/main?funality="..nonce,true))
end)
if not resolved or type(metadata)~="table"or type(metadata.sha)~="string"or #metadata.sha~=40 or not metadata.sha:match("^%x+$")then
    error("funality could not resolve the latest GitHub revision: "..tostring(metadata)..". GitHub may be unavailable or rate-limited; retry later.",0)
end
revision=metadata.sha
local url="https://raw.githubusercontent.com/BSpuntik/Funality/"..revision.."/dist/funality.luau"
local ok,source=pcall(function()return game:HttpGet(url,true)end)
if not ok or type(source)~="string"or #source<100 then error("funality download failed: "..tostring(source),0)end
warn("[funality] GitHub revision: "..revision)
local run,err=loadstring(source,"funality.github."..revision:sub(1,8))
assert(run,"funality compilation failed: "..tostring(err))
return run()
