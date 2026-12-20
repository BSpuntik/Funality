const fs=require('fs'),path=require('path');
const repo=process.argv[2],ref=process.argv[3]||'main';
if(!repo||!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repo)||repo.includes('..'))throw Error('Usage: node scripts/loader.cjs OWNER/REPO [COMMIT_SHA_OR_BRANCH]');
if(!/^[A-Za-z0-9_./-]+$/.test(ref)||ref.includes('..'))throw Error('Invalid Git ref');
const url='https://raw.githubusercontent.com/'+repo+'/'+ref.split('/').map(encodeURIComponent).join('/')+'/dist/funality.luau';
const api='https://api.github.com/repos/'+repo+'/commits/'+encodeURIComponent(ref);
const pinned=/^[0-9a-f]{40}$/i.test(ref);
let code=`-- funality loader: resolve a branch once, then download an immutable commit.
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local http=game:GetService("HttpService")
local revision=${JSON.stringify(ref)}
local fallbackQuery=""
${pinned?'':`local nonce=http:GenerateGUID(false)
local resolved,metadata=pcall(function()
    return http:JSONDecode(game:HttpGet(${JSON.stringify(api+'?funality=')}..nonce,true))
end)
if resolved and type(metadata)=="table"and type(metadata.sha)=="string"and #metadata.sha==40 and metadata.sha:match("^%x+$")then
    revision=metadata.sha
else
    local reason=type(metadata)=="table"and tostring(metadata.message or "Missing commit SHA")or tostring(metadata)
    warn("[funality] GitHub API unavailable: "..reason..". Downloading the branch directly.")
    FunalityBoot:stage("downloading branch directly (GitHub API unavailable)")
    fallbackQuery="?funality="..nonce
end`}
local url=${JSON.stringify('https://raw.githubusercontent.com/'+repo+'/')}..revision.."/dist/funality.luau"..fallbackQuery
local ok,source=pcall(function()return game:HttpGet(url,true)end)
if not ok or type(source)~="string"or #source<100 then error("funality download failed: "..tostring(source),0)end
warn("[funality] GitHub revision: "..revision)
local run,err=loadstring(source,"funality.github."..revision:sub(1,8))
assert(run,"funality compilation failed: "..tostring(err))
return run()
`;
const boot=fs.readFileSync(path.resolve(__dirname,'../src/startup.luau'),'utf8');
const panel=boot.slice(0,boot.indexOf('-- A stalled initializer'));
code=code.replace('local nonce=http:GenerateGUID(false)','FunalityBoot:stage("resolving GitHub revision")\nlocal nonce=http:GenerateGUID(false)').replace('local ok,source=pcall','FunalityBoot:stage("downloading script")\nlocal ok,source=pcall').replace('local run,err=loadstring','FunalityBoot:stage("compiling downloaded script")\nlocal run,err=loadstring').replace('return run()','FunalityBoot:stage("starting downloaded script")\nreturn run()');
code=code.replace('revision=metadata.sha','if FunalityBoot.failed then return end\nrevision=metadata.sha').replace('warn("[funality] GitHub revision: "','if FunalityBoot.failed then return end\nwarn("[funality] GitHub revision: "');
code=panel+'\ntask.delay(20,function()if not FunalityBoot.finished then FunalityBoot:fail("Loading timed out at: "..FunalityBoot.current..". Check the executor HTTP connection and retry.")end end)\nlocal loaderOK,loaderError=xpcall(function()\n'+code+'\nend,function(err)return tostring(err)end)\nif not loaderOK then FunalityBoot:fail(loaderError)elseif not FunalityBoot.failed then FunalityBoot:complete()end\n';
const target=path.resolve(__dirname,'../dist/loader.luau');fs.writeFileSync(target,code);console.log(target);
