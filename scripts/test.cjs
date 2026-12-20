const fs=require('fs'),path=require('path'),cp=require('child_process');
const root=path.resolve(__dirname,'..');process.chdir(root);
function run(cmd,args){const r=cp.spawnSync(cmd,args,{stdio:'inherit'});if(r.error)throw r.error;if(r.status!==0)process.exit(r.status||1);}
run(process.execPath,['scripts/build.cjs']);
run(process.execPath,['scripts/loader.cjs','BSpuntik/Funality','main']);
run(process.execPath,['tests/check-loader.cjs']);
fs.mkdirSync('outputs',{recursive:true});fs.copyFileSync('dist/funality.luau','outputs/funality.luau');
for(const f of ['check-fun.cjs','check-startup.cjs','mock-json.luau','mock-roblox.luau'])fs.copyFileSync('tests/'+f,'work/'+f);
fs.copyFileSync('src/startup.luau','work/startup.luau');
run(process.execPath,['work/check-fun.cjs']);run(process.execPath,['work/check-startup.cjs']);
const luau=process.env.LUAU_BIN||'luau',compiler=process.env.LUAU_COMPILE_BIN||'luau-compile';
for(const f of ['dist/funality.luau','work/funality-main.luau','work/funality-Airflow.luau'])run(compiler,['--null',f]);
for(const f of ['check-visible-loader','check-logo','check-startup','check-airflow-startup','check-real-menu','check-fun','check-lifetime'])run(luau,['work/'+f+'.luau']);
