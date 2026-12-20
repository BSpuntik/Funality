const fs=require('fs'),path=require('path');
const {instrument}=require('./library-lifetime.cjs');
const root=path.resolve(__dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
const plan=JSON.parse(read('modules.json'));
const library=instrument(read('vendor/airflow.luau'));
const bundle='--[[\n'+read('vendor/Airflow-LICENSE.txt')+'\n]]\nlocal BUNDLED_AIRFLOW=[====[\n'+library+'\n]====]\n';
const header=read('src/core/fun-header.luau').replace('-- CONFIG_CORE',read('src/core/config-core.luau')).replace('-- LOGO_CORE',read('src/core/logo.luau'));
let payload='local FunalityBoot=...\n'+bundle+header+'\n';
for(const name of plan.core){let code=read('src/core/'+name+'.luau');if(name==='fun-runtime')code=code.replace('local FunControllers = {}\n','');payload+=code;}
for(const name of plan.features){
 const core=['editor-gizmo','timeline','config-ui'].includes(name);
 const label=({'wings':'Wings','spider':'Spider Legs','centipede':'Centipede','mech':'Mech Suit','coconut':'Coconut Forms','control-all':'Control All','item-animate':'Item Animate','firework-editor':'Firework Editor','tail':'Tail','hand':'Hand','realistic-cat':'Realistic Cat','ufo':'UFO','saturn':'Saturn','visual':'Visual','config-ui':'Configs'})[name];
 if(label||name==='sparker-text')payload+='\nif FunalityBoot then FunalityBoot:stage('+JSON.stringify(label||'Sparker Text')+')end\n';
 let feature=read('src/'+(core?'core':'features')+'/'+name+'.luau');
 if(name==='realistic-cat')feature=feature.replace('-- CAT_MOTION',read('src/features/realistic-cat-motion.luau'));
 if(name==='sparker-text')feature=feature.replace('-- SPARKER_FONT','local Font=(function()\n'+read('src/features/sparker-text-font.luau')+'\nend)()').replace('-- SPARKER_HOLD',read('src/features/sparker-text-hold.luau'));
 payload+=feature;
}
payload+=read('src/core/finish.luau');
if(payload.includes(']======]'))throw Error('Payload delimiter conflict');
const output=read('src/startup.luau').replace('-- MAIN_PAYLOAD','local FUNALITY_MAIN=[======[\n'+payload+'\n]======]');
fs.mkdirSync(path.join(root,'dist'),{recursive:true});fs.mkdirSync(path.join(root,'work'),{recursive:true});
fs.writeFileSync(path.join(root,'dist/funality.luau'),output);
fs.writeFileSync(path.join(root,'work/funality-main.luau'),payload);
fs.writeFileSync(path.join(root,'work/funality-Airflow.luau'),library);
console.log('Built dist/funality.luau ('+Buffer.byteLength(output)+' bytes)');
