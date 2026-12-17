const fs=require('fs'),path=require('path');
const repo=process.argv[2],ref=process.argv[3]||'main';
if(!repo||!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repo)||repo.includes('..'))throw Error('Usage: node scripts/loader.cjs OWNER/REPO [COMMIT_SHA_OR_BRANCH]');
if(!/^[A-Za-z0-9_./-]+$/.test(ref)||ref.includes('..'))throw Error('Invalid Git ref');
const url='https://raw.githubusercontent.com/'+repo+'/'+ref.split('/').map(encodeURIComponent).join('/')+'/dist/funality.luau';
const code=`-- funality GitHub loader. Source: ${url}
local ok,source=pcall(function()return game:HttpGet(${JSON.stringify(url)})end)
if not ok or type(source)~="string" or #source<100 then
    error("funality download failed: "..tostring(source),0)
end
assert(type(loadstring)=="function","funality requires client-side loadstring.")
local run,err=loadstring(source,"funality.github")
assert(run,"funality compilation failed: "..tostring(err))
return run()
`;
const target=path.resolve(__dirname,'../dist/loader.luau');fs.writeFileSync(target,code);console.log(target);
