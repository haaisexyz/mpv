local assdraw=require "mp.assdraw"
local utils=require "mp.utils"
local file=mp.command_native({"expand-path","~~/script-opts/imagem.json"})
local panel=mp.create_osd_overlay("ass-events")
local names={"Leve","Padrão","Alta"}
local profiles={
    {"bilinear","bilinear",0,false},
    {"lanczos","hermite",0,true},
    {"ewa_lanczossharp","hermite",0.6,true}
}
local filters={"scale","dscale","scale-antiring","correct-downscaling"}
local controls={"brightness","contrast","saturation","gamma","deband"}
local labels={"Brilho","Contraste","Saturação","Gama","Suavizar faixas de cor"}
local function defaults() return {2,0,0,0,0,false} end
local menu
local function apply(v)
    for i,k in ipairs(filters) do mp.set_property_native(k,profiles[v[1]][i]) end
    for i,k in ipairs(controls) do mp.set_property_native(k,v[i+1]) end
end
local function load_saved()
    local f=io.open(file,"rb")
    if not f then return end
    local v=utils.parse_json(f:read("*a"))
    f:close()
    if type(v)~="table" or not profiles[v[1]] or type(v[6])~="boolean" then return end
    for i=2,5 do if type(v[i])~="number" or math.abs(v[i])>100 then return end end
    apply(v)
end
load_saved()

local function draw()
    if not menu then return end
    local w,h=mp.get_osd_size()
    if w<1 or h<1 then return end
    local s=math.min(w/378,h/482,1.65)
    local x,y=w-356*s,(h-440*s)/2
    menu.x,menu.y,menu.s=x,y,s
    local a=assdraw.ass_new()
    local bg,fg,sub,gold="1D1C1B","F5F5F4","B5B3B1","6AC8FF"
    local function box(l,t,r,b,c,radius,alpha)
        if r<=l then return end
        a:new_event()
        a:append(("{\\an7\\pos(0,0)\\bord0\\shad0\\1c&H%s&\\1a&H%s&}"):format(c,alpha or "00"))
        a:draw_start()
        a:round_rect_cw(x+l*s,y+t*s,x+r*s,y+b*s,math.min(radius or 0,(r-l)/2,(b-t)/2)*s)
        a:draw_stop()
    end
    local function label(l,t,str,size,c,align,bold)
        a:new_event()
        a:append(("{\\an%d\\pos(%.2f,%.2f)\\fn%s\\fs%.2f\\bord0\\shad0\\b0\\1c&H%s&}"):format(align or 5,x+l*s,y+t*s,bold and "Segoe UI Semibold" or "Segoe UI",size*s,c or fg)..str)
    end
    local mx,my=mp.get_mouse_pos()
    mx,my=(mx-x)/s,(my-y)/s
    local function over(l,t,r,b) return mx>=l and mx<=r and my>=t and my<=b end
    local v=menu.v
    box(-3,2,339,446,"000000",17,"AD")
    box(-1,-1,337,441,"474543",15)
    box(0,0,336,440,bg,14)
    label(22,31,"Imagem",24,fg,4,true)
    if over(288,14,321,47) then box(288,14,321,47,"373534",16) end
    label(305,29,"×",23,sub)
    box(20,60,316,98,"121211",8)
    for i,title in ipairs(names) do
        local center=168+(i-2)*97
        local on=i==v[1]
        if on or over(center-48,62,center+48,96) then
            box(center-47,63,center+47,95,on and "403E3B" or "292827",6)
        end
        label(center,79,title,16,on and fg or sub,5,on)
        if on and menu.sel==1 then box(center-8,92,center+8,94,gold,1) end
    end
    for i=1,4 do
        local t=128+(i-1)*50
        local selected=menu.sel==i+1
        label(23,t,labels[i],16,selected and gold or fg,4,true)
        local val=math.floor(v[i+1]+.5)
        label(312,t,val>0 and "+"..val or tostring(val),15,selected and gold or sub,6)
        local cy=t+20
        label(29,cy-1,"−",20,over(16,cy-12,42,cy+12) and gold or sub)
        label(307,cy-1,"+",19,over(294,cy-12,320,cy+12) and gold or sub)
        local px=168+val*1.16
        box(52,cy-1.5,284,cy+1.5,"51504E",1.5)
        box(math.min(px,168),cy-1.5,math.max(px,168),cy+1.5,gold,1.5)
        box(167.5,cy-4,168.5,cy+4,sub)
        local radius=(selected or over(45,cy-12,291,cy+12)) and 6.5 or 5
        box(px-radius,cy-radius,px+radius,cy+radius,selected and gold or fg,radius)
    end
    box(22,324,314,325,"383635")
    label(23,349,labels[5],16,menu.sel==6 and gold or fg,4,true)
    box(275,339,314,360,v[6] and gold or "52504D",11)
    local knob=v[6] and 303.5 or 285.5
    box(knob-7.5,342,knob+7.5,357,v[6] and bg or fg,8)
    box(22,374,314,375,"383635")
    label(23,407,"Restaurar padrão",16,over(16,388,170,426) and fg or sub,4)
    box(204,389,315,425,over(204,389,315,425) and "90D8FF" or gold,7)
    label(259,407,"Salvar",17,bg,5,true)
    panel.res_x,panel.res_y,panel.data=w,h,a.text
    panel:update()
end

local function close(save)
    if not menu then return end
    if save then
        local f=io.open(file,"wb")
        local ok=f and f:write(utils.format_json(menu.v))
        if f then ok=f:close() and ok end
        if not ok then return mp.osd_message("Não foi possível salvar a configuração") end
        mp.osd_message("Configuração de vídeo salva",2)
    else
        for k,v in pairs(menu.old) do mp.set_property_native(k,v) end
    end
    mp.unobserve_property(draw)
    panel:remove()
    for _,key in ipairs(menu.keys) do mp.remove_key_binding(key) end
    mp.set_property_native("window-dragging",menu.drag)
    mp.set_property_native("osc",menu.osc)
    menu=nil
    mp.set_property_native("user-data/menu-imagem",false)
end

local function adjust(delta)
    local n,v=menu.sel,menu.v
    if n==1 then v[1]=(v[1]-1+delta)%3+1
    elseif n==6 then v[n]=not v[n]
    else v[n]=math.max(-100,math.min(100,v[n]+delta)) end
    apply(v)
    draw()
end
local function click(event)
    if not menu or not menu.s then return end
    local x,y=mp.get_mouse_pos()
    x,y=(x-menu.x)/menu.s,(y-menu.y)/menu.s
    if event=="up" then menu.slider=nil; return end
    if menu.slider then
        local val=math.max(-100,math.min(100,math.floor((x-168)/1.16+.5)))
        return adjust(val-menu.v[menu.sel])
    end
    if event=="move" then return draw() end
    if x<0 or x>336 or y<0 or y>440 then return end
    if x>=288 and y<50 then return close(false) end
    if y>=60 and y<=98 and x>=23 and x<=313 then
        menu.sel=1
        return adjust(math.floor((x-22.5)/97)+1-menu.v[1])
    end
    if y>=114 and y<=312 then
        menu.sel=2+math.floor((y-114)/50)
        if y>=136+(menu.sel-2)*50 then
            if x<43 then return adjust(-1) end
            if x>293 then return adjust(1) end
            menu.slider=event=="down"
            local val=math.max(-100,math.min(100,math.floor((x-168)/1.16+.5)))
            return adjust(val-menu.v[menu.sel])
        end
        return draw()
    end
    if y>=326 and y<=373 then menu.sel=6;return adjust(1) end
    if y>=388 and y<=426 then
        if x>=204 and x<=315 then return close(true) end
        if x>=16 and x<=170 then menu.v=defaults(); apply(menu.v); draw() end
    end
end
mp.register_script_message("menu-imagem",function()
    if menu then return close(false) end
    if mp.get_property_native("user-data/gif-editor") then return mp.osd_message("Feche o editor de GIF com Esc") end
    menu={keys={},old={},v=defaults(),sel=1,osc=mp.get_property_native("osc"),drag=mp.get_property_native("window-dragging")}
    mp.set_property_native("user-data/menu-imagem",true)
    mp.set_property_native("osc",false)
    mp.set_property_native("window-dragging",false)
    for _,k in ipairs(filters) do menu.old[k]=mp.get_property_native(k) end
    for i,k in ipairs(controls) do
        menu.old[k]=mp.get_property_native(k)
        menu.v[i+1]=menu.old[k]
    end
    for i,p in ipairs(profiles) do if menu.old.scale==p[1] then menu.v[1]=i end end
    local function bind(key,fn,repeatable)
        local name="imagem-"..key
        table.insert(menu.keys,name)
        mp.add_forced_key_binding(key,name,fn,{repeatable=repeatable or false})
    end
    bind("ESC",function() close(false) end)
    bind("ENTER",function() close(true) end)
    bind("UP",function() menu.sel=(menu.sel+4)%6+1;draw() end,true)
    bind("DOWN",function() menu.sel=menu.sel%6+1;draw() end,true)
    bind("LEFT",function() adjust(-1) end,true)
    bind("RIGHT",function() adjust(1) end,true)
    table.insert(menu.keys,"imagem-mouse")
    mp.add_forced_key_binding("MBTN_LEFT","imagem-mouse",function(ev) click(ev.event) end,{complex=true})
    bind("MOUSE_MOVE",function() click("move") end)
    bind("MBTN_LEFT_DBL",function() end)
    mp.observe_property("osd-dimensions","native",draw)
    draw()
end)
mp.register_event("end-file",function() close(false) end)
