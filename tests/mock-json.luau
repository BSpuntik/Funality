-- Minimal JSON transport used only by the offline service fixture.
local function jsonEncode(value)
    local kind=type(value)
    if kind=="nil"then return"null"end
    if kind=="boolean"or kind=="number"then return tostring(value)end
    if kind=="string"then
        local escaped=value:gsub('[%z\1-\31\\"]',function(c)
            local map={['"']='\\"',['\\']='\\\\',['\n']='\\n',['\r']='\\r',['\t']='\\t'}
            return map[c]or string.format("\\u%04x",string.byte(c))
        end)
        return'"'..escaped..'"'
    end
    assert(kind=="table","Fixture cannot encode this value")
    local count=0;local array=true
    for key in pairs(value)do count+=1;if type(key)~="number"or key%1~=0 or key<1 then array=false end end
    if count~=#value then array=false end
    local result={}
    if array then for i=1,#value do table.insert(result,jsonEncode(value[i]))end;return"["..table.concat(result,",").."]"end
    local keys={};for key in pairs(value)do table.insert(keys,key)end;table.sort(keys)
    for _,key in ipairs(keys)do table.insert(result,jsonEncode(key)..":"..jsonEncode(value[key]))end
    return"{"..table.concat(result,",").."}"
end
local function jsonDecode(text)
    local pos=1
    local parse
    local function skip()local _,last=text:find("^%s*",pos);pos=(last or pos-1)+1 end
    local function stringValue()
        assert(text:sub(pos,pos)=='"');pos+=1
        local chars={}
        while pos<=#text do
            local c=text:sub(pos,pos);pos+=1
            if c=='"'then return table.concat(chars)end
            if c=="\\"then
                local escape=text:sub(pos,pos);pos+=1
                local map={['"']='"',['\\']='\\',['/']='/',n='\n',r='\r',t='\t',b='\b',f='\f'}
                if escape=="u"then local n=assert(tonumber(text:sub(pos,pos+3),16));pos+=4;c=utf8.char(n)
                else c=assert(map[escape],"Bad JSON escape")end
            end
            table.insert(chars,c)
        end
        error("Unterminated JSON string")
    end
    parse=function()
        skip();local c=text:sub(pos,pos)
        if c=='"'then return stringValue()end
        if c=="{"or c=="["then
            pos+=1;local result={};local closing=c=="{"and"}"or"]"
            skip();if text:sub(pos,pos)==closing then pos+=1;return result end
            while true do
                local key
                if c=="{"then skip();key=stringValue();skip();assert(text:sub(pos,pos)==":");pos+=1 end
                local value=parse()
                if key then result[key]=value else table.insert(result,value)end
                skip();local token=text:sub(pos,pos);pos+=1
                if token==closing then break end
                assert(token==",","Bad JSON separator")
            end
            return result
        end
        for token,value in pairs({['true']=true,['false']=false})do
            if text:sub(pos,pos+#token-1)==token then pos+=#token;return value end
        end
        if text:sub(pos,pos+3)=="null"then pos+=4;return nil end
        local number=text:match("^[-%d%.eE+]+",pos)
        assert(number and tonumber(number),"Invalid JSON value")
        pos+=#number;return tonumber(number)
    end
    local result=parse();skip();assert(pos>#text,"Extra JSON input");return result
end
local JsonService={JSONEncode=function(_,value)return jsonEncode(value)end,JSONDecode=function(_,text)return jsonDecode(text)end}
