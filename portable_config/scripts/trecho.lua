local utils = require "mp.utils"
local root = mp.command_native({"expand-path", "~~exe_dir/"})
local start, busy, crop, editor
local function say(s)
    mp.msg.info(s)
    mp.osd_message(s, 3)
end

mp.register_script_message("preciso", function(step)
    local v = mp.get_property_number("volume", 0) + tonumber(step)
    v = math.max(0, math.min(mp.get_property_number("volume-max", 130), v))
    mp.commandv("osd-bar", "set", "volume", ("%.1f"):format(v))

    mp.osd_message(("Volume %.1f%%"):format(mp.get_property_number("volume")):gsub("%.", ","), 1)
end)

local assdraw = require "mp.assdraw"
local overlay = mp.create_osd_overlay("ass-events")
local presets = {"Livre","16:9","9:16","1:1","4:5","Inteira"}
local ratios = {0,16/9,9/16,1,4/5,0}
local rates={5,8,10,12,15,20,24,25,30,50}
local widths={160,240,320,480,640,800,960,1280,1600,1920,2560,3840}
local function dimensions(e)
    local c=e.box
    local w=math.max(1,math.floor(e.iw*(c[3]-c[1])+.5))
    local h=math.max(1,math.floor(e.ih*(c[4]-c[2])+.5))
    local out=math.min(w,e.width)
    return out,math.max(1,math.floor(out*h/w*e.iw/e.ih/e.aspect+.5)),w
end
local function size_label(bytes)
    local value=bytes>=1000000 and ("%.2f MB"):format(bytes/1000000) or ("%.1f kB"):format(bytes/1000)
    return (value:gsub("%.",","))
end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end

local draw
local exe=utils.join_path(root,"ffmpeg.exe")
if not utils.file_info(exe) then exe="ffmpeg.exe" end
local function stamp(t)
    local n=math.floor(t*1000+.5)
    return ("%02d:%02d:%02d.%03d"):format(math.floor(n/3600000),math.floor(n/60000)%60,math.floor(n/1000)%60,n%1000)
end
local function bitmap(id,file,x,y,w,h,dw,dh,offset)
    local function round(n) return math.floor(n+.5) end
    mp.command_native({"overlay-add",id,round(x),round(y),file,offset or 0,"bgra",w,h,w*4,round(dw),round(dh)})
end
local function hide_preview(e)
    if e.timer then e.timer:kill(); e.timer=nil end
    if e.preview then mp.commandv("overlay-remove",42); e.preview=nil end
end
local function reset_preview(e)
    hide_preview(e)
    e.ready,e.frames,e.bytes,e.actual=nil,nil,nil,nil
    os.remove(e.gif)
    os.remove(e.raw)
end
local function focus(e,t)
    e.from=clamp(t-e.span/2,0,e.duration-e.span)
end
local function clear_strip(e)
    if e.sheet then
        for id=41,47 do
            if id~=42 then mp.commandv("overlay-remove",id) end
        end
        os.remove(e.sheet)
        e.sheet=nil
    end
end
local function thumbs(e)
    clear_strip(e)
    if e.thumb_job then mp.abort_async_command(e.thumb_job) end
    e.rev=(e.rev or 0)+1
    if e.span>60 then return end
    local rev=e.rev
    local path=e.tmp..rev..".bgra"
    local filter=("fps=%.9f:start_time=0,scale=96:54:force_original_aspect_ratio=increase,crop=96:54,tile=12x1"):format(12/e.span)
    e.thumb_job=mp.command_native_async({name="subprocess",playback_only=false,capture_stderr=true,
        args={exe,"-nostdin","-v","error","-n","-ss",tostring(e.from),"-t",tostring(e.span),"-i",e.path,
        "-map",e.map,"-vf",filter,"-frames:v","1","-pix_fmt","bgra","-f","rawvideo",path}},
        function(ok,r)
            if editor==e and rev==e.rev then
                e.thumb_job=nil
                local info=utils.file_info(path)
                if ok and r.status==0 and info and info.size==1152*54*4 then
                    e.sheet=path
                    return draw()
                end
            end
            os.remove(path)
        end)
end
local render

draw=function()
    local e = editor
    if not e then return end
    local d = mp.get_property_native("osd-dimensions")
    if not d or d.w < 1 or d.h < 1 then return end
    local w,h = d.w-d.ml-d.mr,d.h-d.mt-d.mb
    if w<=0 or h<=0 then return end
    e.w,e.h,e.x,e.y = w,h,d.ml,d.mt
    local s = math.min(d.w/860,d.h/540,2.25)
    local a = assdraw.ass_new()
    local function rect(x,y,r,b,color,alpha,radius)
        if r<=x or b<=y then return end
        a:new_event()
        a:append(("{\\an7\\pos(0,0)\\bord0\\shad0\\1c&H%s&\\1a&H%s&}"):format(color or "FFFFFF",alpha or "00"))
        a:draw_start()
        a:round_rect_cw(x,y,r,b,math.min((radius or 0)*s,(r-x)/2,(b-y)/2))
        a:draw_stop()
    end
    local function label(x,y,str,size,color,align,bold)
        a:new_event()
        a:append(("{\\an%d\\pos(%.2f,%.2f)\\fn%s\\fs%.2f\\b0\\bord0\\shad0\\1c&H%s&}"):format(align or 5,x,y,bold and "Segoe UI Semibold" or "Segoe UI",size*s,color or "FFFFFF")..str)
    end
    local c=e.box
    local l,t,r,b=d.ml+c[1]*w,d.mt+c[2]*h,d.ml+c[3]*w,d.mt+c[4]*h
    local dark,accent="1D1C1B","6AC8FF"
    rect(0,0,d.w,t,dark,"55")
    rect(0,b,d.w,d.h,dark,"55")
    rect(0,t,l,b,dark,"55")
    rect(r,t,d.w,b,dark,"55")
    for i=0,3 do
        local x,y=l+(r-l)*i/3,t+(b-t)*i/3
        local inner=i==1 or i==2
        local width=inner and 1 or 2*s
        rect(x-width/2,t,x+width/2,b,nil,inner and "99")
        rect(l,y-width/2,r,y+width/2,nil,inner and "99")
    end
    for _,x in ipairs({l,r}) do
        for _,y in ipairs({t,b}) do
            local dx,dy=x==l and 1 or -1,y==t and 1 or -1
            local ex,ey=x+dx*math.min(16*s,(r-l)/2),y+dy*math.min(16*s,(b-t)/2)
            rect(math.min(x,ex)-2*s,y-2*s,math.max(x,ex)+2*s,y+2*s,accent,nil,1)
            rect(x-2*s,math.min(y,ey)-2*s,x+2*s,math.max(y,ey)+2*s,accent,nil,1)
        end
    end
    local cx=d.w/2
    local function Y(n) return d.h-n*s end
    local left,right=26*s,d.w-26*s
    local function X(time) return left+(right-left)*(time-e.from)/e.span end
    local x1,x2=X(e.first),X(e.last)
    local sub,fg,bar="B5B3B1","F5F5F4","302E2C"
    local mx,my=mp.get_mouse_pos()
    e.line={left=left,right=right,y=Y(91),a=x1,b=x2,s=s,nav=Y(52)}
    rect(0,Y(193),d.w,d.h,dark)
    rect(0,Y(193),d.w,Y(192),"3B3937")
    e.buttons={}
    local function button(i,title,x,y,width,style)
        local half=width*s/2
        local hover=math.abs(mx-x)<=half and math.abs(my-y)<=15*s
        local bg=style=="main" and (hover and "90D8FF" or accent)
            or style=="selected" and "474441" or hover and "403E3B" or style=="solid" and bar
        if bg then rect(x-half,y-15*s,x+half,y+15*s,bg,nil,6) end
        label(x,y,title,style=="step" and 18 or 15,style=="main" and dark or (bg or style=="step") and fg or sub,5,style=="main" or style=="selected")
        e.buttons[i]={x,y,s,half}
    end
    local row=Y(166)
    label(left,row,"GIF",20,fg,4,true)
    local base=left+56*s
    rect(base-3*s,row-18*s,base+339*s,row+18*s,"131211",nil,8)
    for i,title in ipairs(presets) do
        button(i,title,base+(i-.5)*56*s,row,55,e.mode==i and "selected" or nil)
    end
    local ow,oh=dimensions(e)
    local function stepper(i,x,width,text)
        rect(x-width*s/2,row-16*s,x+width*s/2,row+16*s,bar,nil,6)
        button(i,"−",x-(width/2-15)*s,row,29,"step")
        button(i+1,"+",x+(width/2-15)*s,row,29,"step")
        label(x,row,text,15,fg,5,true)
    end
    stepper(13,right-229*s,170,e.actual or ("%d × %d"):format(ow,oh))
    stepper(15,right-65*s,130,e.fps.." fps")
    label(left,Y(131),"Início",14,sub,4)
    label(left+45*s,Y(131),stamp(e.first),15,fg,4,true)
    label(right-98*s,Y(131),"Fim",14,sub,6)
    label(right,Y(131),stamp(e.last),15,fg,6,true)
    label(cx,Y(131),("Duração   %.2f s"):format(e.last-e.first):gsub("%.",","),15,fg,5,true)
    rect(left,Y(115),right,Y(67),bar)
    if e.sheet then
        bitmap(41,e.sheet,left,Y(112),1152,54,right-left,42*s)
    else
        for i=0,80 do
            local x=left+(right-left)*i/80
            rect(x,Y(i%5==0 and 101 or 96),x+s,Y(86),"756962")
        end
    end
    rect(x1,Y(115),x2,Y(67),accent,"DB")
    for _,x in ipairs({x1,x2}) do
        rect(x-6*s,Y(115),x+6*s,Y(67),accent,nil,3)
        rect(x-s,Y(98),x+s,Y(84),dark)
    end
    rect(x1,Y(115),x2,Y(112),accent)
    rect(x1,Y(70),x2,Y(67),accent)
    local pos=e.preview and e.first+e.frame/e.fps or mp.get_property_number("time-pos",e.first)
    if pos>=e.from and pos<=e.from+e.span then
        local px=X(pos)
        rect(px-s,Y(119),px+s,Y(64))
    end
    if e.sheet and e.mask_ok then
        local function strip(id,x,width,index)
            if width<1 then return mp.commandv("overlay-remove",id) end
            bitmap(id,e.mask,x,Y(112),1,1,width,42*s,index*4)
        end
        strip(43,left,x1-left,0)
        strip(44,x2,right-x2,0)
        strip(45,x1-6*s,12*s,1)
        strip(46,x2-6*s,12*s,1)
        if pos>=e.from and pos<=e.from+e.span then strip(47,X(pos)-s,2*s,2)
        else mp.commandv("overlay-remove",47) end
    end
    local nav=Y(52)
    rect(left,nav-1.5*s,right,nav+1.5*s,"484644")
    local nx=left+(right-left)*e.from/e.duration
    rect(nx,nav-1.5*s,math.max(nx+4*s,nx+(right-left)*e.span/e.duration),nav+1.5*s,"8D8985")
    local dot=left+(right-left)*pos/e.duration
    rect(dot-3*s,nav-3*s,dot+3*s,nav+3*s,fg,nil,3)
    local bottom=Y(24)
    button(7,"Cancelar",left+32*s,bottom,80)
    button(8,"Só recorte",left+126*s,bottom,95,"solid")
    local mid=left+305*s
    button(11,"−",mid-108*s,bottom,28,"step")
    button(12,"+",mid+108*s,bottom,28,"step")
    label(mid,bottom,stamp(e.from).."  –  "..stamp(e.from+e.span),13,sub)
    local size=e.bytes and size_label(e.bytes) or e.working and "Gerando…" or "Tamanho  —"
    label(right-237*s,bottom,size,15,e.bytes and fg or sub,6,true)
    button(9,e.preview and "Voltar" or "▷  Prévia",right-163*s,bottom,94,"solid")
    button(10,e.ready and "Salvar GIF" or "Calcular",right-53*s,bottom,106,not e.working and "main" or "solid")
    if e.preview then
        rect(0,0,d.w,Y(193),dark)
        local factor=math.min(d.w/e.pw,Y(195)/e.ph)
        local pw,ph=e.pw*factor,e.ph*factor
        bitmap(42,e.raw,(d.w-pw)/2,(Y(195)-ph)/2,e.pw,e.ph,pw,ph,e.frame*e.pw*e.ph*4)
    end
    overlay.res_x,overlay.res_y,overlay.data=d.w,d.h,a.text
    overlay:update()
end

local function close_editor(apply)
    local e=editor
    if not e then return end
    editor=nil
    mp.set_property_native("user-data/gif-editor",false)
    if e.job then mp.abort_async_command(e.job) end
    if e.thumb_job then mp.abort_async_command(e.thumb_job) end
    clear_strip(e)
    os.remove(e.mask)
    reset_preview(e)
    if mp.get_property("path")==e.original and not mp.get_property_native("eof-reached") then
        mp.commandv("no-osd","seek",e.before,"absolute+exact")
    end
    for _,name in ipairs(e.keys) do mp.remove_key_binding(name) end
    mp.unobserve_property(draw)
    overlay:remove()
    for k,v in pairs(e.old) do mp.set_property_native(k,v) end
    if apply then
        crop=e.mode~=6 and {box=e.box,mode=e.mode,id=e.id} or nil
        say((crop and "Recorte aplicado" or "Imagem inteira") .. (start and "  •  F6 salvar GIF" or "  •  F5 marcar início"))
    end
end

local function save_name()
    local stem=os.date("GIF_%Y-%m-%d_%H-%M-%S")
    local name,n=stem..".gif",1
    while utils.file_info(utils.join_path(root,name)) do
        n=n+1
        name=stem.."_"..n..".gif"
    end
    return name,utils.join_path(root,name)
end

local function encode(source,box,finish,output,callback)
    local filter = "fps=%d:start_time=0:round=up,scale='min(%d,iw)':h='max(1,round(ow/dar))':flags=lanczos,setsar=1,split[a][b];[a]palettegen=stats_mode=single[p];[b][p]paletteuse=new=1"
    filter=filter:format(source.fps or 15,source.width or 640)
    if box then
        filter=("crop=w=round(iw*%.10f):h=round(ih*%.10f):x=round(iw*%.10f):y=round(ih*%.10f):exact=1,"):format(
            box[3]-box[1],box[4]-box[2],box[1],box[2])..filter
    end
    local args={exe,"-nostdin","-v","error","-n","-ss",("%.6f"):format(source.time),
        "-t",("%.6f"):format(finish-source.time),"-i",source.path,"-map",source.map or "0:v:0",
        "-an","-sn","-vf",filter,"-loop","0","-f","gif",output}
    return mp.command_native_async({name="subprocess",args=args,playback_only=false,capture_stderr=true},
        function(ok,r,err)
            local info=utils.file_info(output)
            if ok and r.status==0 and info and info.size>0 then return callback(true) end
            mp.msg.error(err or (r and r.stderr) or "FFmpeg indisponível")
            callback(false)
        end)
end

render=function(e,save)
    if e.working then return end
    e.drag=nil
    if e.preview and not save then hide_preview(e); return draw() end
    local function fail(message)
        e.working=nil
        say(message)
        draw()
    end
    local function present()
        if save then
            hide_preview(e)
            local name,path=save_name()
            local ok,err=os.rename(e.gif,path)
            if not ok then return fail("Erro ao salvar GIF  •  "..tostring(err)) end
            e.working=nil
            close_editor(false)
            start,crop=nil,nil
            return say("GIF salvo na pasta do mpv\n"..name)
        end
        local function play()
            e.working=nil
            e.preview=true
            e.frame=0
            local then_time=mp.get_time()
            e.timer=mp.add_periodic_timer(1/e.fps,function()
                e.frame=math.floor((mp.get_time()-then_time)*e.fps+.5)%e.frames
                draw()
            end)
            draw()
        end
        if e.frames then return play() end
        local iw,ih=e.gifw,e.gifh
        e.working=true
        draw()
        -- Keep the decoded preview under roughly 96 MiB even for long clips.
        local scale=math.min(1,math.sqrt(96000000/(4*iw*ih*(e.fps*(e.last-e.first)+2))))
        e.pw,e.ph=math.max(1,math.floor(iw*scale)),math.max(1,math.floor(ih*scale))
        e.job=mp.command_native_async({name="subprocess",playback_only=false,capture_stderr=true,
            args={exe,"-nostdin","-v","error","-n","-ignore_loop","1","-i",e.gif,"-vf",
            ("scale=%d:%d"):format(e.pw,e.ph),"-fps_mode","passthrough","-pix_fmt","bgra","-f","rawvideo",e.raw}},
            function(ok,r)
                e.job=nil
                if e~=editor then os.remove(e.raw); os.remove(e.gif); return end
                local info=utils.file_info(e.raw)
                if not ok or r.status~=0 or not info or info.size==0 then
                    os.remove(e.raw)
                    return fail("Não foi possível exibir a prévia")
                end
                e.frames=math.floor(info.size/(4*e.pw*e.ph))
                play()
            end)
    end
    if e.ready then return present() end
    e.working=true
    draw()
    e.job=encode({time=e.first,path=e.path,map=e.map,width=e.width,fps=e.fps},e.box,e.last,e.gif,function(ok)
        e.job=nil
        if editor~=e then os.remove(e.gif); return end
        if not ok then os.remove(e.gif); return fail("Não foi possível gerar o GIF") end
        local file=io.open(e.gif,"rb")
        local header=file and file:read(10)
        if file then file:close() end
        local info=utils.file_info(e.gif)
        if not header or #header<10 or header:sub(1,3)~="GIF" or not info then
            reset_preview(e)
            return fail("Arquivo GIF inválido")
        end
        local a,b,c,d=header:byte(7,10)
        e.gifw,e.gifh=a+256*b,c+256*d
        e.actual=("%d × %d"):format(e.gifw,e.gifh)
        e.bytes=info.size
        e.ready=true
        e.working=nil
        if save then return draw() end
        present()
    end)
end

local function slide(e,mx)
    local line=e.line
    local t=e.from+clamp((mx-line.left)/(line.right-line.left),0,1)*e.span
    local kind=e.drag.kind
    local gap=math.min(.1,e.duration)
    if kind=="first" then
        e.first=clamp(t,0,e.last-gap)
        t=e.first
    elseif kind=="last" then
        e.last=clamp(t,e.first+gap,e.duration)
        t=e.last
    end
    mp.commandv("no-osd","seek",math.min(t,math.max(0,e.duration-0.04)),"absolute+exact")
    draw()
end

local function choose(i)
    local e=editor
    if not e then return end
    if i==7 then return close_editor(false) end
    if e.working then return end
    if i==8 then return close_editor(true) end
    if i==9 or i==10 then return render(e,i==10) end
    if i>=13 then
        local ow,_,maxw=dimensions(e)
        local limit,rate=e.width,e.fps
        if i==13 then
            for _,v in ipairs(widths) do if v<ow then limit=v end end
        elseif i==14 and ow<maxw then
            limit=maxw
            for _,v in ipairs(widths) do if v>ow then limit=math.min(v,maxw); break end end
        elseif i>=15 then
            for n,v in ipairs(rates) do
                if v==rate then rate=rates[n+(i==15 and -1 or 1)] or rate; break end
            end
        end
        if limit~=e.width or rate~=e.fps then
            reset_preview(e)
            e.width,e.fps=limit,rate
            draw()
        end
        return
    end
    if i>10 then
        e.span=clamp(e.span*(i==11 and 2 or .5),math.max(e.last-e.first,math.min(1,e.duration)),e.duration)
        focus(e,(e.first+e.last)/2)
        thumbs(e)
        return draw()
    end
    reset_preview(e)
    e.mode=i
    if i~=1 then
        local ratio=ratios[i]/e.aspect
        local w,h=1,1
        if ratio>1 then h=1/ratio elseif ratio>0 then w=ratio end
        e.box={(1-w)/2,(1-h)/2,(1+w)/2,(1+h)/2}
    end
    draw()
end

local function pointer(event)
    local e=editor
    if not e or not e.buttons then return end
    if event=="up" then e.drag=nil return end
    local mx,my=mp.get_mouse_pos()
    local x,y=clamp((mx-e.x)/e.w,0,1),clamp((my-e.y)/e.h,0,1)

    if event=="down" or event=="press" then
        for i,p in ipairs(e.buttons) do
            if math.abs(mx-p[1])<=p[4] and math.abs(my-p[2])<=15*p[3] then return choose(i) end
        end
        if e.working then return end
        local line=e.line
        if math.abs(my-line.nav)<=9*line.s then
            local t=clamp((mx-line.left)/(line.right-line.left),0,1)*e.duration
            reset_preview(e)
            local len=e.last-e.first
            e.first=clamp(t-len/2,0,e.duration-len)
            e.last=e.first+len
            focus(e,e.first+len/2)
            thumbs(e)
            mp.commandv("no-osd","seek",e.first,"absolute+exact")
            return draw()
        end
        if math.abs(my-line.y)<=29*line.s then
            local da,db=math.abs(mx-line.a),math.abs(mx-line.b)
            local kind="seek"
            if math.min(da,db)<=12*line.s or mx<line.a or mx>line.b then
                kind=da<db and "first" or "last"
                reset_preview(e)
            else hide_preview(e) end
            e.drag={kind=kind}
            slide(e,mx)
            if event=="press" then e.drag=nil end
            return
        end
        if event=="press" or e.preview then return end
        if mx<e.x or my<e.y or mx>e.x+e.w or my>e.y+e.h then return end
        local c=e.box
        local ax=math.abs(x-c[1])<math.abs(x-c[3]) and 3 or 1
        local ay=math.abs(y-c[2])<math.abs(y-c[4]) and 4 or 2
        local corner=math.abs(x-c[4-ax])*e.w<18 and math.abs(y-c[6-ay])*e.h<18
        if corner then e.drag={x=c[ax],y=c[ay]}
        elseif x>c[1] and x<c[3] and y>c[2] and y<c[4] then e.drag={x=x,y=y,move=c}
        else e.drag={x=x,y=y} end
        return
    end
    local g=e.drag
    if not g then
        local over=0
        for i,p in ipairs(e.buttons) do
            if math.abs(mx-p[1])<=p[4] and math.abs(my-p[2])<=15*p[3] then over=i; break end
        end
        if e.over~=over then e.over=over; draw() end
        return
    end
    if g.kind then return slide(e,mx) end
    if e.ready then reset_preview(e) end
    if g.move then
        local c=g.move
        local dx,dy=clamp(x-g.x,-c[1],1-c[3]),clamp(y-g.y,-c[2],1-c[4])
        e.box={c[1]+dx,c[2]+dy,c[3]+dx,c[4]+dy}
    else
        local ratio=ratios[e.mode]/e.aspect
        if ratio>0 then
            local width=math.min(math.max(math.abs(x-g.x),math.abs(y-g.y)*ratio),
                x<g.x and g.x or 1-g.x,(y<g.y and g.y or 1-g.y)*ratio)
            x=g.x+(x<g.x and -width or width)
            y=g.y+(y<g.y and -width or width)/ratio
        end
        if math.abs(x-g.x)*e.w<8 or math.abs(y-g.y)*e.h<8 then return end
        if e.mode==6 then e.mode=1 end
        e.box={math.min(x,g.x),math.min(y,g.y),math.max(x,g.x),math.max(y,g.y)}
    end
    draw()
end

mp.register_script_message("gif-area",function()
    if mp.get_property_native("user-data/menu-imagem") then return say("Feche o menu de imagem com Enter ou Esc") end
    if editor then return close_editor(false) end
    if busy then return say("Aguarde o GIF atual") end
    local track=mp.get_property_native("current-tracks/video")
    local w,h=mp.get_property_number("dwidth"),mp.get_property_number("dheight")
    if not track or track.image or track.external or not w or not h or not utils.file_info(mp.get_property("path","")) then
        return say("Abra um vídeo local para recortar")
    end
    if crop and crop.id~=track.id then crop=nil end
    local e={box=crop and crop.box or {0,0,1,1},mode=crop and crop.mode or 6,
        id=track.id,aspect=w/h,keys={},old={}}
    e.width,e.fps=640,15
    e.iw,e.ih=mp.get_property_number("width",w),mp.get_property_number("height",h)
    if mp.get_property_number("video-params/rotate",0)%180==90 then e.iw,e.ih=e.ih,e.iw end
    e.duration=mp.get_property_number("duration",0)
    if e.duration<=0 then return say("Duração do vídeo indisponível") end
    e.original=mp.get_property("path")
    e.path=mp.command_native({"normalize-path",e.original})
    e.map=track["ff-index"] and "0:"..track["ff-index"] or "0:v:0"
    e.before=mp.get_property_number("time-pos",0)
    e.first=clamp(start and start.time or e.before,0,math.max(0,e.duration-.1))
    e.last=math.min(e.duration,math.max(e.first+5,e.before))
    e.span=math.min(e.duration,math.max(20,(e.last-e.first)*1.5))
    focus(e,(e.first+e.last)/2)
    e.tmp=utils.join_path(root,(".mpv-%s-%.0f-"):format(mp.get_property("pid"),mp.get_time()*1000000))
    e.gif,e.raw=e.tmp.."preview.part",e.tmp.."frames.bgra"
    e.mask=e.tmp.."colors.bgra"
    local mask=io.open(e.mask,"wb")
    if mask then
        mask:write(string.char(9,8,6,155,106,200,255,255,255,255,255,255))
        mask:close()
        e.mask_ok=true
    end
    editor=e
    mp.set_property_native("user-data/gif-editor",true)
    thumbs(e)
    for k,v in pairs({pause=true,osc=false,["window-dragging"]=false,["video-margin-ratio-top"]=0.025,["video-margin-ratio-bottom"]=0.38,["keep-open"]="yes"}) do
        e.old[k]=mp.get_property_native(k)
        mp.set_property_native(k,v)
    end
    local function bind(key,fn,options)
        local name="area-"..key
        table.insert(e.keys,name)
        mp.add_forced_key_binding(key,name,fn,options)
    end
    bind("MBTN_LEFT",function(ev) pointer(ev.event) end,{complex=true})
    bind("MBTN_LEFT_DBL",function() end)
    bind("MOUSE_MOVE",function() pointer("move") end)
    bind("ESC",function() choose(7) end)
    bind("ENTER",function() choose(8) end)
    for i=1,6 do bind(tostring(i),function() choose(i) end) end
    bind("SPACE",function() choose(9) end)
    bind("Ctrl+s",function() choose(10) end)
    mp.observe_property("time-pos","number",draw)
    mp.observe_property("osd-dimensions","native",draw)
    draw()
end)

mp.register_event("end-file",function() close_editor(false) end)
mp.register_event("start-file", function() start,crop = nil,nil end)
mp.register_script_message("gif-cancelar", function()
    close_editor(false)
    start,crop = nil,nil
    say(busy and "GIF em processamento" or "Seleção de GIF cancelada")
end)

mp.register_script_message("gif-inicio", function()
    if editor then close_editor(true) end
    if busy then return say("Aguarde o GIF atual") end
    local t = mp.get_property_number("time-pos")
    local track = mp.get_property_native("current-tracks/video")
    local path = mp.get_property("path")
    if not t or not track or track.image or track.external or not path or not utils.file_info(path) then
        return say("Abra um vídeo local para criar um GIF")
    end
    start = {time=t, path=mp.command_native({"normalize-path",path}), id=track.id, map=track["ff-index"] and "0:"..track["ff-index"]}
    say(("GIF iniciado em %s   •   F6 salvar   •   F7 cancelar"):format(mp.get_property_osd("time-pos/full")))
end)

mp.register_script_message("gif-fim", function()
    if editor then close_editor(true) end
    if busy then return say("Aguarde o GIF atual") end
    if not start then return say("GIF  •  Marque o início com F5") end
    local t = mp.get_property_number("time-pos")
    if not t or t <= start.time then return say("Avance além do início e pressione F6") end
    if mp.get_property_native("current-tracks/video/id") ~= start.id then
        return say("Faixa de vídeo alterada. Marque o início com F5")
    end
    if crop and crop.id~=start.id then return say("Faixa alterada. Refaça o recorte com F4") end
    local name,output=save_name()
    busy=true
    say("Criando GIF…")
    encode(start,crop and crop.box,t,output,function(ok)
        busy=false
        if ok then
            start,crop=nil,nil
            say("GIF salvo na pasta do mpv\n"..name)
        else say("Falha ao criar GIF. Confira o FFmpeg e o trecho.") end
    end)
end)
