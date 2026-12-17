-- Shared keyframe editing, playback and preset persistence.
local function newTimeline(title,tab,adapter)
    local e={tracks={},selected=1,frame=0,fps=30,frames=60,playing=false,loop=true,speed=1}
    local main=tab:AddSection({Name=title.." timeline",Position="left"})
    local pose=tab:AddSection({Name=title.." pose",Position="right"})
    local presets=tab:AddSection({Name=title.." presets",Position="right"})
    e.main=main;e.poseSection=pose
    local list,frameControl,lengthControl,fpsControl,speedControl,loopControl
    local sync=false
    local fields={"x","y","z","rx","ry","rz"}
    local values={x=0,y=0,z=0,rx=0,ry=0,rz=0}
    local controls={}
    local presetName="animation"
    local prefix=title.." "
    local status=main:AddLabel("Frame 0 | stopped")
    local function track()return e.tracks[e.selected]end
    function e:sample(t,f)
        local keys=t.keys or{}
        if #keys==0 then return{x=0,y=0,z=0,rx=0,ry=0,rz=0}end
        local a,b=keys[1],keys[#keys]
        if f<=a.frame then return table.clone(a.pose)end
        if f>=b.frame then return table.clone(b.pose)end
        for i=2,#keys do if f<=keys[i].frame then a=keys[i-1];b=keys[i];break end end
        local alpha=(f-a.frame)/math.max(1,b.frame-a.frame)
        if a.ease=="Step"then alpha=0 elseif a.ease=="Smooth"then alpha=alpha*alpha*(3-2*alpha)end
        local p={};for _,axis in ipairs(fields)do p[axis]=a.pose[axis]+(b.pose[axis]-a.pose[axis])*alpha end
        return p
    end
    function e:transform(p)return CFrame.new(p.x,p.y,p.z)*CFrame.Angles(math.rad(p.rx),math.rad(p.ry),math.rad(p.rz))end
    function e:current()return track()end
    function e:show()
        local t=track();sync=true
        if t then
            local p=self:sample(t,self.frame)
            for _,axis in ipairs(fields)do values[axis]=p[axis];if controls[axis]then controls[axis]:SetValue(p[axis])end end
        end
        if frameControl then frameControl:SetValue(self.frame)end
        sync=false
        if adapter.selected then adapter.selected(t)end
        status:Edit(string.format("Frame %.1f / %d | %s",self.frame,self.frames,self.playing and"playing"or"paused"))
    end
    function e:refresh()
        local names={};for i,t in ipairs(self.tracks)do table.insert(names,i..": "..t.label)end
        if #names==0 then names={"None"}end
        self.selected=math.clamp(self.selected,1,math.max(1,#self.tracks))
        list:SetValues(names);list:SetDefault(names[self.selected]or"None");self:show()
    end
    function e:add(t)
        assert(#self.tracks<32,"At most 32 animation tracks are allowed.")
        t.keys=t.keys or{{frame=0,pose=table.clone(values),ease="Linear"}}
        table.insert(self.tracks,t);self.selected=#self.tracks;self:refresh()
    end
    function e:capture(p)
        local t=track();if not t then return end
        self.playing=false
        local f=math.floor(self.frame+.5)
        local key
        for _,k in ipairs(t.keys)do if k.frame==f then key=k;break end end
        if not key then assert(#t.keys<601,"Too many keys.");key={frame=f,ease="Linear"};table.insert(t.keys,key)end
        key.pose=table.clone(p or values)
        table.sort(t.keys,function(a,b)return a.frame<b.frame end)
        self:show()
    end
    function e:tick(dt)
        if self.playing then
            self.frame+=dt*self.fps*self.speed
            if self.frame>self.frames then
                if self.loop then self.frame=self.frame%self.frames else self.frame=self.frames;self.playing=false end
            end
        end
        status:Edit(string.format("Frame %.1f / %d | %s",self.frame,self.frames,self.playing and"playing"or"paused"))
    end
    list=main:AddDropdown({Name=prefix.."track",Values={"None"},Default="None",Multi=false,Persist=false,Callback=function(v)
        local i=tonumber(tostring(v):match("^(%d+):"));if i then e.selected=i end
        if not sync then e:show()end
    end})
    frameControl=main:AddSlider({Name=prefix.."frame",Min=0,Max=600,Default=0,Round=0,Persist=false,Callback=function(v)
        if sync then return end;e.playing=false;e.frame=math.clamp(v,0,e.frames);e:show()
    end})
    lengthControl=sectionSlider(main,prefix.."last frame",1,600,60,function(v)
        e.frames=math.floor(v);e.frame=math.min(e.frame,e.frames)
    end)
    fpsControl=sectionSlider(main,prefix.."FPS",1,60,30,function(v)e.fps=v end)
    speedControl=sectionSlider(main,prefix.."play speed",.1,3,1,function(v)e.speed=v end,1)
    loopControl=main:AddToggle({Name=prefix.."loop",Default=true,Callback=function(v)e.loop=v end})
    main:AddButton({Name=prefix.."Play",Callback=function()
        if #e.tracks==0 then notify(title,"Add or parse a track first.");return end
        if adapter.play then adapter.play()end;e.playing=true
    end})
    main:AddButton({Name=prefix.."Pause",Callback=function()e.playing=false;e:show()end})
    main:AddButton({Name=prefix.."Rewind",Callback=function()e.playing=false;e.frame=0;e:show()end})
    main:AddButton({Name=prefix.."Add keyframe",Callback=function()e:capture()end})
    main:AddButton({Name=prefix.."Delete keyframe",Callback=function()
        local t=track();if not t then return end
        for i=#t.keys,1,-1 do if t.keys[i].frame==math.floor(e.frame+.5)then table.remove(t.keys,i)end end;e:show()
    end})
    for _,step in ipairs({-1,1})do
        main:AddButton({Name=prefix..(step<0 and"Previous frame"or"Next frame"),Callback=function()
            e.playing=false;e.frame=math.clamp(math.floor(e.frame)+step,0,e.frames);e:show()
        end})
    end
    main:AddDropdown({Name=prefix.."key easing",Values={"Linear","Smooth","Step"},Default="Linear",Multi=false,Persist=false,Callback=function(v)
        local t=track();if t then for _,key in ipairs(t.keys)do if key.frame==math.floor(e.frame+.5)then key.ease=v end end end
    end})
    for _,axis in ipairs(fields)do
        controls[axis]=pose:AddSlider({Name=prefix..axis:upper(),Min=axis:sub(1,1)=="r"and -3600 or -100,
            Max=axis:sub(1,1)=="r"and 3600 or 100,Default=0,Round=1,Persist=false,Callback=function(v)
                if sync then return end;values[axis]=v;e:capture(values)
            end})
    end
    main:AddButton({Name=prefix.."Remove track",Callback=function()
        if adapter.stop then adapter.stop()end
        if track()then table.remove(e.tracks,e.selected)end;e:refresh()
    end})
    local function snapshot()
        local tracks={}
        for _,t in ipairs(e.tracks)do
            local keys={};for _,key in ipairs(t.keys)do table.insert(keys,{frame=key.frame,ease=key.ease,pose=table.clone(key.pose)})end
            table.insert(tracks,{label=t.label,part=t.part,toy=t.toy,anchor=t.anchor,copy=t.copy==true,keys=keys})
        end
        return{schema=1,kind=title,frames=e.frames,fps=e.fps,speed=e.speed,loop=e.loop,tracks=tracks}
    end
    local function validNumber(v,lo,hi)assert(type(v)=="number"and v==v and v>=lo and v<=hi,"Invalid animation number.")end
    local function validate(data)
        assert(type(data)=="table"and data.schema==1 and data.kind==title and type(data.tracks)=="table"and #data.tracks<=32,"Invalid animation preset.")
        validNumber(data.frames,1,600);validNumber(data.fps,1,60);validNumber(data.speed,.1,3)
        assert(type(data.loop)=="boolean","Invalid loop.")
        for _,t in ipairs(data.tracks)do
            assert(type(t.label)=="string"and #t.label<=100 and type(t.keys)=="table"and #t.keys<=601,"Invalid track.")
            for _,field in ipairs({"part","toy","anchor"})do assert(t[field]==nil or(type(t[field])=="string"and #t[field]<=100),"Invalid track metadata.")end
            assert(type(t.copy)=="boolean","Invalid Copy Anim.")
            local last=-1
            for _,key in ipairs(t.keys)do
                validNumber(key.frame,0,600);assert(key.frame%1==0 and key.frame>last,"Keyframe order is invalid.");last=key.frame
                assert(key.ease=="Linear"or key.ease=="Smooth"or key.ease=="Step","Invalid easing.")
                assert(type(key.pose)=="table","Missing pose.")
                for _,axis in ipairs(fields)do validNumber(key.pose[axis],axis:sub(1,1)=="r"and -3600 or -100,axis:sub(1,1)=="r"and 3600 or 100)end
            end
            if adapter.validate then adapter.validate(t)end
        end
    end
    local function apply(data)
        validate(data);if adapter.stop then adapter.stop()end
        e.playing=false;e.frame=0;e.frames=data.frames;e.fps=data.fps;e.speed=data.speed;e.loop=data.loop
        lengthControl:SetValue(data.frames);fpsControl:SetValue(data.fps);speedControl:SetValue(data.speed);loopControl:SetValue(data.loop)
        e.tracks=data.tracks;e.selected=1;e:refresh()
    end
    e.snapshot=snapshot;e.apply=apply
    Config:registerExtra(title.." timeline",{get=snapshot,set=apply,validate=validate})
    local chosen=""
    local function names()
        local all={};for _,name in ipairs(Config:listDocuments("animations"))do if name:sub(1,#title+1)==title.."_"then table.insert(all,name)end end
        return #all>0 and all or{"None"}
    end
    local choices=names();chosen=choices[1]
    local presetList=presets:AddDropdown({Name=prefix.."preset",Values=choices,Default=choices[1],Multi=false,Persist=false,Callback=function(v)chosen=v end})
    presets:AddTextbox({Name=prefix.."preset name",Default="animation",Finished=true,Persist=false,Callback=function(v)presetName=v end})
    local function action(fn)local ok,err=pcall(fn);notify(title,ok and"Done"or tostring(err))end
    presets:AddButton({Name=prefix.."Save preset",Callback=function()action(function()
        local name=Config:saveDocument("animations",title.."_"..presetName,snapshot());presetList:SetValues(names());presetList:SetDefault(name)
    end)end})
    presets:AddButton({Name=prefix.."Load preset",Callback=function()action(function()apply(Config:readDocument("animations",chosen))end)end})
    presets:AddButton({Name=prefix.."Delete preset",Callback=function()action(function()
        Config:deleteDocument("animations",chosen);local n=names();presetList:SetValues(n);presetList:SetDefault(n[1])
    end)end})
    presets:AddButton({Name=prefix.."Export JSON",Callback=function()action(function()
        assert(type(setclipboard)=="function","Clipboard is unavailable.");setclipboard(Config:encode(snapshot()))
    end)end})
    e:refresh()
    return e
end
