-- Original single-line vector alphabet. Coordinates are normalized to cap height.
local Font={}
local paths={
    A="0,0 .35,1 .7,0|.14,.4 .56,.4",
    B="0,0 0,1 .5,1 .7,.85 .7,.65 .5,.5 0,.5|.5,.5 .7,.35 .7,.15 .5,0 0,0",
    C=".7,.85 .55,1 .15,1 0,.8 0,.2 .15,0 .55,0 .7,.15",
    D="0,0 0,1 .45,1 .7,.75 .7,.25 .45,0 0,0",
    E=".7,1 0,1 0,0 .7,0|0,.5 .55,.5",
    F="0,0 0,1 .7,1|0,.5 .55,.5",
    G=".7,.85 .55,1 .15,1 0,.8 0,.2 .15,0 .55,0 .7,.15 .7,.45 .4,.45",
    H="0,1 0,0|.7,1 .7,0|0,.5 .7,.5",
    I=".1,1 .6,1|.35,1 .35,0|.1,0 .6,0",
    J="0,.2 .15,0 .45,0 .6,.2 .6,1|.3,1 .7,1",
    K="0,1 0,0|.7,1 0,.45 .7,0",
    L="0,1 0,0 .7,0",
    M="0,0 0,1 .35,.45 .7,1 .7,0",
    N="0,0 0,1 .7,0 .7,1",
    O=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0",
    P="0,0 0,1 .5,1 .7,.8 .7,.65 .5,.5 0,.5",
    Q=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0|.4,.25 .8,-.1",
    R="0,0 0,1 .5,1 .7,.8 .7,.65 .5,.5 0,.5|.35,.5 .7,0",
    S="0,.15 .15,0 .55,0 .7,.15 .7,.35 .55,.5 .15,.5 0,.65 0,.85 .15,1 .55,1 .7,.85",
    T="0,1 .7,1|.35,1 .35,0",
    U="0,1 0,.2 .15,0 .55,0 .7,.2 .7,1",
    V="0,1 .35,0 .7,1",
    W="0,1 .15,0 .35,.55 .55,0 .7,1",
    X="0,1 .7,0|0,0 .7,1",
    Y="0,1 .35,.5 .7,1|.35,.5 .35,0",
    Z="0,1 .7,1 0,0 .7,0",
    ["0"]=".15,0 0,.2 0,.8 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0|.1,.15 .6,.85",
    ["1"]=".1,.75 .35,1 .35,0|.1,0 .6,0",
    ["2"]="0,.8 .15,1 .55,1 .7,.8 .7,.65 0,0 .7,0",
    ["3"]="0,.85 .15,1 .55,1 .7,.8 .55,.5 .3,.5|.55,.5 .7,.2 .55,0 .15,0 0,.15",
    ["4"]=".55,0 .55,1 0,.3 .7,.3",
    ["5"]=".7,1 0,1 0,.55 .5,.55 .7,.35 .7,.2 .55,0 .15,0 0,.15",
    ["6"]=".65,.85 .5,1 .2,1 0,.7 0,.2 .15,0 .55,0 .7,.2 .7,.4 .55,.55 .15,.55 0,.4",
    ["7"]="0,1 .7,1 .15,0",
    ["8"]=".15,.5 0,.7 0,.85 .15,1 .55,1 .7,.85 .7,.7 .55,.5 .15,.5 0,.3 0,.15 .15,0 .55,0 .7,.15 .7,.3 .55,.5",
    ["9"]=".05,.15 .2,0 .5,0 .7,.3 .7,.8 .55,1 .15,1 0,.8 0,.6 .15,.45 .55,.45 .7,.6",
    ["."]=".32,0 .38,0",[","]=".38,.05 .28,-.15",["!"]=".35,1 .35,.3|.32,0 .38,0",
    ["?"]="0,.8 .15,1 .55,1 .7,.8 .7,.65 .35,.4 .35,.25|.32,0 .38,0",
    ["-"]=".1,.45 .6,.45",["_"]="0,-.05 .7,-.05",["+"]="0,.5 .7,.5|.35,.85 .35,.15",
    ["="]="0,.35 .7,.35|0,.65 .7,.65",["/"]="0,0 .7,1",["\\"]="0,1 .7,0",
    [":"]=".32,.7 .38,.7|.32,.1 .38,.1",[";"]=".32,.7 .38,.7|.38,.1 .28,-.1",
    ["("]=".55,1 .25,.75 .25,.25 .55,0",[")"]=".15,1 .45,.75 .45,.25 .15,0",
    ["["]=".55,1 .2,1 .2,0 .55,0",["]"]=".15,1 .5,1 .5,0 .15,0",
    ["<"]=".6,.9 .1,.5 .6,.1",[">"]=".1,.9 .6,.5 .1,.1",
    ["'"]=".35,1 .3,.8",['"']=".2,1 .15,.8|.55,1 .5,.8",
    ["#"]=".25,1 .1,0|.6,1 .45,0|0,.35 .7,.35|.05,.7 .75,.7",
    ["*"]=".35,.9 .35,.1|.05,.7 .65,.3|.05,.3 .65,.7",
    ["%"]="0,0 .7,1|0,.85 .1,1 .25,1 .3,.85 .25,.7 .1,.7 0,.85|.4,.15 .45,.3 .6,.3 .7,.15 .6,0 .45,0 .4,.15",
    ["&"]=".7,0 .1,.75 .1,.9 .25,1 .4,.9 .4,.75 0,.3 0,.15 .15,0 .4,0 .7,.4",
    ["@"]=".7,.2 .25,.2 .15,.35 .15,.65 .25,.8 .5,.8 .5,.2 .7,.4 .7,.8 .55,1 .1,1 -.1,.8 -.1,.2 .1,0 .6,0",
    ["$"]=".7,.85 .55,1 .15,1 0,.85 0,.65 .15,.5 .55,.5 .7,.35 .7,.15 .55,0 .15,0 0,.15|.35,1.15 .35,-.15",
}
for key,value in pairs({
    ["А"]="A",["В"]="B",["Е"]="E",["К"]="K",["М"]="M",["Н"]="H",["О"]="O",["Р"]="P",["С"]="C",["Т"]="T",["Х"]="X",
})do paths[key]=paths[value]end
for key,value in pairs({
    ["Б"]=".7,1 0,1 0,0 .5,0 .7,.2 .7,.35 .5,.55 0,.55",
    ["Г"]="0,0 0,1 .7,1",["Д"]="-.1,-.15 -.1,0 .8,0 .8,-.15|0,0 .2,1 .6,1 .7,0",
    ["Ё"]=paths.E.."|.15,1.18 .2,1.18|.5,1.18 .55,1.18",
    ["Ж"]="0,1 .35,.5 .7,1|0,0 .35,.5 .7,0|.35,1 .35,0",
    ["З"]=paths["3"],["И"]="0,1 0,0 .7,1 .7,0",
    ["Й"]="0,1 0,0 .7,1 .7,0|.15,1.2 .3,1.1 .5,1.2",
    ["Л"]="0,0 .15,1 .7,1 .7,0",["П"]="0,0 0,1 .7,1 .7,0",
    ["У"]="0,1 .35,.45|.7,1 .2,0 0,0",
    ["Ф"]=".35,1.1 .35,-.1|.15,.2 0,.35 0,.7 .15,.85 .55,.85 .7,.7 .7,.35 .55,.2 .15,.2",
    ["Ц"]="0,1 0,0 .7,0 .7,1|.7,0 .8,0 .8,-.2",
    ["Ч"]="0,1 0,.55 .2,.4 .7,.4|.7,1 .7,0",
    ["Ш"]="0,1 0,0 .7,0 .7,1|.35,1 .35,0",
    ["Щ"]="0,1 0,0 .7,0 .7,1|.35,1 .35,0|.7,0 .8,0 .8,-.2",
    ["Ъ"]="0,1 .2,1 .2,0 .5,0 .7,.15 .7,.4 .5,.55 .2,.55",
    ["Ы"]="0,1 0,0 .3,0 .45,.15 .45,.4 .3,.55 0,.55|.7,1 .7,0",
    ["Ь"]="0,1 0,0 .5,0 .7,.15 .7,.4 .5,.55 0,.55",
    ["Э"]="0,.85 .15,1 .55,1 .7,.8 .7,.2 .55,0 .15,0 0,.15|.2,.5 .7,.5",
    ["Ю"]="0,1 0,0|0,.5 .2,.5|.35,0 .2,.2 .2,.8 .35,1 .55,1 .7,.8 .7,.2 .55,0 .35,0",
    ["Я"]="0,0 .4,.5|.7,0 .7,1 .2,1 0,.8 0,.65 .2,.5 .7,.5",
})do paths[key]=value end
local parsed={}
for letter,path in pairs(paths)do
    local strokes={}
    for stroke in path:gmatch("[^|]+")do
        local points={}
        for token in stroke:gmatch("%S+")do
            local x,y=token:match("^([^,]+),([^,]+)$")
            table.insert(points,{tonumber(x),tonumber(y),0})
        end
        table.insert(strokes,points)
    end
    parsed[letter]=strokes
end
function Font.compile(text,spacing,lineGap,letterWidth)
    letterWidth=letterWidth or 1
    assert(type(text)=="string"and #text<=1024,"Use at most 120 characters of English/Russian text.")
    local length=utf8.len(text);assert(length and length<=120,"Use valid UTF-8 text, up to 120 characters.")
    text=text:gsub("\r",""):gsub("\t"," ")
    local lines={{}};local count=0
    for _,code in utf8.codes(text)do
        if code==10 then
            assert(#lines<6,"Use at most six text lines.");table.insert(lines,{})
        elseif code==32 then table.insert(lines[#lines],false)
        elseif(code==0x308 or code==0x306)and #lines[#lines]>0 then
            local row=lines[#lines];local previous=row[#row]
            if code==0x308 and previous=="Е"then row[#row]="Ё"
            elseif code==0x306 and previous=="И"then row[#row]="Й"
            else error("Unsupported combining mark in text.",0)end
        else
            if code>=97 and code<=122 or code>=0x430 and code<=0x44f then code-=32 elseif code==0x451 then code=0x401 end
            local char=utf8.char(code)
            if char=="—"or char=="–"then char="-"elseif char=="«"or char=="»"then char='"'end
            assert(parsed[char],"Unsupported character: "..char..". Use English/Russian letters, digits and punctuation.")
            table.insert(lines[#lines],char);count+=1
        end
    end
    assert(count>0,"Enter text containing at least one letter, digit or punctuation mark.")
    local glyphs={};local width=0
    for line,row in ipairs(lines)do
        local rowWidth=math.max(0,#row*(.7*letterWidth+spacing)-spacing);width=math.max(width,rowWidth)
        for column,letter in ipairs(row)do if letter then
            local x=(column-1)*(.7*letterWidth+spacing)-rowWidth*.5
            local y=(#lines-line)*(1+lineGap)-(#lines-1)*(1+lineGap)*.5-.5
            local strokes={}
            for _,stroke in ipairs(parsed[letter])do
                local points={};for _,p in ipairs(stroke)do table.insert(points,{p[1]*letterWidth+x,p[2]+y,0})end
                table.insert(strokes,points)
            end
            table.insert(glyphs,{letter=letter,strokes=strokes})
        end end
    end
    return{glyphs=glyphs,width=width,height=1+(#lines-1)*(1+lineGap),characters=count,lines=#lines}
end
local function distance(a,b)return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)end
function Font.routes(layout,count,lift)
    local routes={};for i=1,count do routes[i]={segments={},length=0}end
    local function segment(route,a,b,draw)
        local length=distance(a,b)/(draw and 1 or 2.5)
        if length<.000001 then return end
        table.insert(route.segments,{a=a,b=b,draw=draw,start=route.length,length=length})
        route.length+=length
    end
    local function move(route,nextPoint)
        if not route.last then route.first=nextPoint;return end
        local a,b=route.last,nextPoint
        if distance(a,b)<.000001 then return end
        local backA={a[1],a[2],-lift};local backB={b[1],b[2],-lift}
        segment(route,a,backA,false);segment(route,backA,backB,false);segment(route,backB,b,false)
    end
    for _,glyph in ipairs(layout.glyphs)do
        local route=routes[1]
        for i=2,count do if routes[i].length<route.length then route=routes[i]end end
        for _,stroke in ipairs(glyph.strokes)do
            move(route,stroke[1])
            for i=2,#stroke do segment(route,stroke[i-1],stroke[i],true)end
            route.last=stroke[#stroke]
        end
    end
    local longest=0
    for _,route in ipairs(routes)do
        if route.last then
            local back={route.last[1],route.last[2],-lift};segment(route,route.last,back,false)
            local backStart={route.first[1],route.first[2],-lift};segment(route,back,backStart,false)
            segment(route,backStart,route.first,false);route.last=route.first
        end
        longest=math.max(longest,route.length)
    end
    -- Extra writers reinforce existing glyph routes at staggered phases.
    -- They must not sit idle when there are fewer glyphs than sparklers.
    local groups={}
    for i,route in ipairs(routes)do if route.length>0 then table.insert(groups,{route=route,indices={i}})end end
    for i,route in ipairs(routes)do if route.length==0 and #groups>0 then
        local group=groups[1]
        for j=2,#groups do if #groups[j].indices<#group.indices then group=groups[j]end end
        routes[i]=table.clone(group.route);table.insert(group.indices,i)
    end end
    for _,group in ipairs(groups)do
        for ordinal,index in ipairs(group.indices)do routes[index].phase=(ordinal-1)/#group.indices end
    end
    return routes,longest
end
function Font.sample(route,travel)
    if #route.segments==0 then return{0,0,-1},false end
    if travel>=route.length then return route.last,false end
    local low,high=1,#route.segments
    while low<high do local mid=math.floor((low+high)/2);local s=route.segments[mid];if travel>=s.start+s.length then low=mid+1 else high=mid end end
    local s=route.segments[low];local t=math.clamp((travel-s.start)/s.length,0,1)
    return{s.a[1]+(s.b[1]-s.a[1])*t,s.a[2]+(s.b[2]-s.a[2])*t,s.a[3]+(s.b[3]-s.a[3])*t},s.draw
end
return Font
