// Add scoped lifetime tracking to the bundled Airflow source.
function masked(code) {
  const out=code.split('');
  for(let i=0;i<code.length;){
    let end=i;
    if(code.startsWith('--',i)){
      const m=code.slice(i+2).match(/^\[(=*)\[/);
      if(m){const close=']'+m[1]+']';const j=code.indexOf(close,i+2+m[0].length);end=j<0?code.length:j+close.length;}
      else {const j=code.indexOf('\n',i);end=j<0?code.length:j;}
    }else if(code[i]==='"'||code[i]==="'"||code[i]==='`'){
      const q=code[i];end=i+1;while(end<code.length){if(code[end]==='\\'){end+=2;continue;}if(code[end++]===q)break;}
    }else{
      const m=code.slice(i).match(/^\[(=*)\[/);
      if(m){const close=']'+m[1]+']';const j=code.indexOf(close,i+m[0].length);end=j<0?code.length:j+close.length;}
    }
    if(end>i){for(let j=i;j<end;j++)if(out[j]!=='\n')out[j]=' ';i=end;}else i++;
  }
  return out.join('');
}
function wrapConnections(code, name) {
  const mask=masked(code),pairs=new Map(),stack=[];
  for(let i=0;i<mask.length;i++){
    if(mask[i]==='('||mask[i]==='[')stack.push(i);
    else if(mask[i]===')'||mask[i]===']'){const open=stack.pop();pairs.set(i,open);}
  }
  const skip=i=>{while(i>=0&&/\s/.test(mask[i]))i--;return i;};
  function expressionStart(end){
    let i=skip(end);
    if(mask[i]===')'||mask[i]===']'){
      const open=pairs.get(i);if(open===undefined)throw Error('Unmatched receiver');
      const before=skip(open-1);
      if(before>=0&&/[\w\])]/.test(mask[before]))return expressionStart(before);
      return open;
    }
    if(!/[\w]/.test(mask[i]||''))throw Error('Unsupported Connect receiver at '+i);
    while(i>=0&&/[\w]/.test(mask[i]))i--;
    const start=i+1; i=skip(i);
    if(mask[i]==='.'||mask[i]===':')return expressionStart(i-1);
    return start;
  }
  const edits=[];
  for(const match of mask.matchAll(/:Connect\s*\(/g)){
    const start=expressionStart(match.index-1);
    edits.push({start,end:match.index+match[0].length,value:name+'('+code.slice(start,match.index)+','});
  }
  for(const e of edits.reverse())code=code.slice(0,e.start)+e.value+code.slice(e.end);
  return {code,count:edits.length};
}
function instrument(source){
  const parentBlock=/local _,CoreGui = xpcall\(function\(\)[\s\S]*?return Client\.PlayerGui;\s*end\);/;
  if(!parentBlock.test(source))throw Error('Missing Airflow GUI parent block');
  source=source.replace(parentBlock,`local CoreGui=Client:FindFirstChildOfClass("PlayerGui")or Client:WaitForChild("PlayerGui",10)
assert(CoreGui,"PlayerGui is unavailable; wait for the character to load and retry.");`);
  // Standard PlayerGui requires no executor-specific GUI protection operation.
  source=source.replace(/\bprotect_gui\((\w+)\);/g,'');
  const wrapped=wrapConnections(source,'FunalityConnect');
  if(wrapped.count!==66)throw Error('Unexpected Airflow connection count: '+wrapped.count);
  let code=wrapped.code;
  const prelude=`
local FunalityLife={dead=false,connections={},instances={},threads={},tweens={}}
local RealTask=task
local RealInstance=Instance
local function FunalityConnect(signal,callback)
    local connection=signal:Connect(function(...)
        if FunalityLife.dead then return end
        local thread=coroutine.running()
        FunalityLife.threads[thread]=true
        local results=table.pack(pcall(callback,...))
        FunalityLife.threads[thread]=nil
        if not results[1] then
            if not FunalityLife.dead then warn("funality UI: "..tostring(results[2]))end
            return
        end
        return table.unpack(results,2,results.n)
    end)
    if FunalityLife.dead then connection:Disconnect()else table.insert(FunalityLife.connections,connection)end
    return connection
end
local Instance={new=function(...)
    local object=RealInstance.new(...)
    if FunalityLife.dead then object:Destroy()else table.insert(FunalityLife.instances,object)end
    return object
end}
local function scopedTask(method,...)
    if FunalityLife.dead then return end
    local thread=RealTask[method](...)
    if thread and coroutine.status(thread)~="dead"then FunalityLife.threads[thread]=true end
    return thread
end
local task=setmetatable({
    spawn=function(...)return scopedTask("spawn",...)end,
    defer=function(...)return scopedTask("defer",...)end,
    delay=function(...)return scopedTask("delay",...)end,
},{__index=RealTask})
`;
  code=prelude+code;
  const dropdownWidth='local MaxSize = (200 - NameScale.X) + DropdownFrame.AbsoluteSize.X / 10;';
  if(!code.includes(dropdownWidth))throw Error('Missing Airflow dropdown width calculation');
  code=code.replace(dropdownWidth,'local MaxSize = math.max(75, (200 - NameScale.X) + math.max(0, DropdownFrame.AbsoluteSize.X) / 10);');

  code=code.replace('Airflow:Blur(WindowFrame);','local blurReady,blurError=pcall(function()Airflow:Blur(WindowFrame)end)\n\tif not blurReady then warn("funality: optional menu blur disabled: "..tostring(blurError))end');
  code=code.replace('local AirflowWindow = Instance.new("ScreenGui")','local AirflowWindow = Instance.new("ScreenGui")\n\tResponse.Root=AirflowWindow\n\tResponse.VisibilityChanged=Instance.new("BindableEvent",AirflowWindow)');
  code=code.replace('local ToggleWindow = function(value)','local ToggleWindow = function(value)\n\t\tResponse.Toggle=value\n\t\tResponse.VisibilityChanged:Fire(value)');
  code=code.replace('\n\ttask.delay(0.5,function()','\n\tfunction Response:SetVisible(value) ToggleWindow(value==true)end\n\ttask.delay(0.5,function()');
  code=code.replace("local TweenService = game:GetService('TweenService');",`local RealTweenService=game:GetService('TweenService')
local TweenService={Create=function(_, ...)
    local tween=RealTweenService:Create(...)
    if FunalityLife.dead then tween:Cancel()else FunalityLife.tweens[tween]=true end
    FunalityConnect(tween.Completed,function()FunalityLife.tweens[tween]=nil end)
    return tween
end}`);
  const unload=`
function Airflow:Unload()
    if FunalityLife.dead then return end
    FunalityLife.dead=true
    self.Unloaded=true
    for _,connection in ipairs(FunalityLife.connections)do pcall(function()connection:Disconnect()end)end
    table.clear(FunalityLife.connections)
    local current=coroutine.running()
    for thread in pairs(FunalityLife.threads)do
        if thread~=current and coroutine.status(thread)~="dead"then pcall(RealTask.cancel,thread)end
    end
    table.clear(FunalityLife.threads)
    for tween in pairs(FunalityLife.tweens)do pcall(function()tween:Cancel()end)end
    table.clear(FunalityLife.tweens)
    for i=#FunalityLife.instances,1,-1 do pcall(function()FunalityLife.instances[i]:Destroy()end)end
    table.clear(FunalityLife.instances)
end
`;
  const index=code.lastIndexOf('return Airflow;');
  if(index<0)throw Error('Missing Airflow return');
  return code.slice(0,index)+unload+code.slice(index);
}
module.exports={instrument,wrapConnections};
