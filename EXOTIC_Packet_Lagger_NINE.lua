-- EXØTIC  /  PACKET LAGGER  •  Interfaz EXØTIC + motor NINE
-- Para Roblox Studio. Pon este texto en un LocalScript de
-- StarterPlayer > StarterPlayerScripts y pulsa Jugar.
--
-- La interfaz es la misma de siempre: aquí solo se enlazan las funciones reales.
-- ENABLE / DISABLE (botón inferior, interruptor superior, mini y tecla V) arrancan
-- y paran el envío de paquetes al evento índice 807 de ReplicatedStorage.Packages.Net.
-- Power fija el tamaño del payload. V1 dispara una vez por ciclo y V2 tres veces.
-- CFrame mueve el rombo y activa el avance del personaje con Studs e Intervalo.
-- Tema, Ocultar, ojo, candado, arrastre y campos siguen siendo solo de interfaz.
-- El ojo oculta las cifras y detiene la lectura de estadísticas.
-- Los ajustes se conservan en PlayerGui durante la partida.

if _G.__PacketLagger and _G.__PacketLagger.Destroy then
    pcall(_G.__PacketLagger.Destroy)
end

local player=game:GetService("Players").LocalPlayer
if not player then return end
local root=player:WaitForChild("PlayerGui")
local runService=game:GetService("RunService")
local replicatedStorage=game:GetService("ReplicatedStorage")
local screenName="ExoticPacketPanel"
-- Mantiene los ajustes de la versión anterior en la misma partida.
local preferenceKey="ExoticNinePanelPrefs1"
for _,name in ipairs({screenName,"ExoticNinePanel","ExoticNineMonitor"}) do
    local old=root:FindFirstChild(name)
    if old then
        if old:IsA("ScreenGui") and old:GetAttribute("ExoticNineLocal")==true then
            old:Destroy()
        elseif name==screenName then
            return
        end
    end
end
local function clamp(n,lo,hi)
    return math.max(lo,math.min(hi,n))
end
local function round(n)
    return math.floor(n+.5)
end
local stopped,enabled,folded,locked,compact,streamer=false,true,false,false,false,false
local mode,theme,reading,bind=2,1,1,"V"
local marker=false
local numbers={power=15000,studs=8,interval=.1}
local px,py=1,0
if root:FindFirstChild("AlertaTradeLocal_V3") then px=0 end

-- Solo se admiten nombres de teclas, opciones y cifras del panel.
local aliases={Zero="0",One="1",Two="2",Three="3",Four="4",Five="5",Six="6",
    Seven="7",Eight="8",Nine="9",LeftShift="L Shift",RightShift="R Shift",
    LeftControl="L Ctrl",RightControl="R Ctrl",LeftAlt="L Alt",RightAlt="R Alt",
    Space="Espacio",Up="Arriba",Down="Abajo",Left="Izq.",Right="Der.",
    DPadUp="D ↑",DPadDown="D ↓",DPadLeft="D ←",DPadRight="D →"}
local function validBind(s)
    if type(s)~="string" then return false end
    return aliases[s]~=nil or s:match("^[A-Z]$")~=nil or s:match("^F[1-9]$")~=nil
        or s:match("^F1[012]$")~=nil or s:match("^Button[ABXY]$")~=nil
        or s:match("^Button[LR][123]$")~=nil
end
local function bindTitle()
    return aliases[bind] or (bind:gsub("^Button","Pad "))
end
local function readPrefs()
    local s=root:GetAttribute(preferenceKey)
    if type(s)~="string" or #s>100 then return end
    local a,b,c,d,e,f,m,t,r,p,u,i,k,x,y=s:match(
        "^([01])([01])([01])([01])([01])([01])([12])([1-8])([123])/(%d+)/(%d+)/(%d+)/(%w+)/(%d+)/(%d+)$")
    if not y or not validBind(k) then return end
    p,u,i,x,y=tonumber(p),tonumber(u),tonumber(i),tonumber(x),tonumber(y)
    if p<1 or p>1000000 or u<100 or u>50000 or i<1 or i>500 or x>10000 or y>10000 then return end
    enabled,folded,locked,compact,streamer,marker=a=="1",b=="1",c=="1",d=="1",e=="1",f=="1"
    mode,theme,reading,bind=tonumber(m),tonumber(t),tonumber(r),k
    numbers.power,numbers.studs,numbers.interval=p,u/100,i/100
    px,py=x/10000,y/10000
end
readPrefs()

local ui = Instance.new("ScreenGui")
ui.Name = screenName
ui:SetAttribute("ExoticNineLocal",true)
ui.DisplayOrder = 1500
ui.ResetOnSpawn = false
ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local function create(className, parent, props, radius)
    local obj = Instance.new(className)
    for name,value in pairs(props) do obj[name]=value end
    if radius then
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,radius)
        c.Parent=obj
    end
    obj.Parent=parent
    return obj
end
local function mounted()
    return not stopped and ui.Parent == root
end

local tweenService = game:GetService("TweenService")
local inputs = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local links, tracks = {}, {}
local function listen(signal,fn)
    local c=signal:Connect(fn)
    links[#links+1]=c
    return c
end
local reduced = false
local function stopTween(obj)
    local t=tracks[obj]
    if t then
        tracks[obj]=nil
        t.connection:Disconnect()
        t.tween:Cancel()
        t.tween:Destroy()
    end
end
local function apply(obj,props)
    for k,v in pairs(props) do obj[k]=v end
end
local function smooth(obj,props,duration,done)
    if stopped then return end
    stopTween(obj)
    if reduced or duration <= 0 then
        apply(obj,props)
        if done then done() end
        return
    end
    local ok,tween = pcall(function()
        local info=TweenInfo.new(duration,Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
        return tweenService:Create(obj,info,props)
    end)
    if not ok then
        apply(obj,props)
        if done then done() end
        return
    end
    local slot={tween=tween,goals=props,done=done}
    tracks[obj]=slot
    slot.connection=tween.Completed:Connect(function()
        if tracks[obj] ~= slot then return end
        tracks[obj]=nil
        slot.connection:Disconnect()
        tween:Destroy()
        if done then done() end
    end)
    tween:Play()
end
local function motionSettings()
    reduced=guiService.ReducedMotionEnabled == true
    if reduced then
        for obj,slot in pairs(tracks) do
            stopTween(obj)
            apply(obj,slot.goals)
            if slot.done then slot.done() end
        end
    end
end
pcall(function()
    motionSettings()
    listen(guiService:GetPropertyChangedSignal("ReducedMotionEnabled"),motionSettings)
end)

-- Panel compacto. Todas las formas y la Ø se dibujan con elementos nativos.
local rgb,offset,vec=Color3.fromRGB,UDim2.fromOffset,Vector2.new
local white,dim=rgb(248,246,255),rgb(195,188,216)
local violet,purple=rgb(198,166,255),rgb(138,76,254)
local mint,amber,red=rgb(97,238,189),rgb(255,201,112),rgb(255,119,145)
local ink,slate=rgb(18,16,27),rgb(48,42,66)
local bold,heavy=Enum.Font.GothamBold,Enum.Font.GothamBlack
local function gradient(obj,first,center,last,rotation)
    return create("UIGradient",obj,{Rotation=rotation,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,first),ColorSequenceKeypoint.new(0.52,center),
        ColorSequenceKeypoint.new(1,last)})})
end
local function box(parent,name,x,y,w,h,fill,r)
    return create("Frame",parent,{Name=name,Position=offset(x,y),Size=offset(w,h),
        BackgroundColor3=fill,BorderSizePixel=0},r)
end
local function label(parent,name,x,y,w,h,value,size,color,font,align)
    return create("TextLabel",parent,{Name=name,Position=offset(x,y),Size=offset(w,h),
        BackgroundTransparency=1,BorderSizePixel=0,AutoLocalize=false,Text=value,
        Font=font or bold,TextSize=size,TextColor3=color,TextXAlignment=align or Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
end
local function button(parent,name,x,y,w,h,color,r)
    return create("TextButton",parent,{Name=name,Text="",TextSize=12,Font=bold,TextColor3=white,
        Position=offset(x+w/2,y+h/2),AnchorPoint=vec(.5,.5),Size=offset(w,h),AutoLocalize=false,
        BackgroundColor3=color or ink,BackgroundTransparency=color and 0 or 1,
        BorderSizePixel=0,AutoButtonColor=false,Active=true},r)
end
local function edge(parent,color,alpha)
    return create("UIStroke",parent,{Color=color,Thickness=1,Transparency=alpha,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function emblem(parent,x,y,size)
    local f=box(parent,"Emblema",x,y,size,size,rgb(255,255,255),math.floor(size*.31))
    local fill=gradient(f,rgb(106,45,218),rgb(43,19,88),rgb(16,12,30),55)
    local rim=edge(f,rgb(183,125,255),.3)
    local letter=label(f,"Marca",0,0,size,size,"Ø",math.floor(size*.76),rgb(255,255,255),heavy,Enum.TextXAlignment.Center)
    letter.TextTruncate=Enum.TextTruncate.None
    gradient(letter,rgb(190,177,241),rgb(255,255,255),rgb(155,138,200),70)
    local r=box(f,"Destello",size*.5,size*.5,2,size*.94,rgb(207,163,255),1)
    r.AnchorPoint,r.Rotation=vec(.5,.5),38
    local beam=gradient(r,rgb(161,89,255),rgb(240,219,255),rgb(148,68,254),90)
    return {fill=fill,edge=rim,beam=beam}
end

local center=Enum.TextXAlignment.Center
local themes={
    -- Nombre, acento, interruptor, borde, fondo, tarjetas y emblema.
    {"EXØTIC",violet,purple,rgb(153,101,241),rgb(41,28,66),rgb(39,33,57),rgb(106,45,218)},
    {"Azul",rgb(124,225,255),rgb(16,144,210),rgb(64,183,231),rgb(18,50,73),rgb(24,41,57),rgb(17,136,208)},
    {"Rosa",rgb(255,168,218),rgb(224,66,156),rgb(229,105,182),rgb(70,27,56),rgb(53,30,50),rgb(206,46,137)},
    {"Verde",rgb(129,246,191),rgb(17,162,112),rgb(58,187,145),rgb(18,57,51),rgb(23,44,43),rgb(14,150,108)},
    {"Amarillo",rgb(255,218,101),rgb(177,123,12),rgb(225,172,49),rgb(69,49,22),rgb(51,42,31),rgb(192,127,11)},
    {"Morado",rgb(222,164,255),rgb(176,65,229),rgb(181,94,229),rgb(57,23,71),rgb(45,28,56),rgb(151,57,218)},
    {"Gris",rgb(215,220,236),rgb(110,119,145),rgb(153,161,182),rgb(48,50,62),rgb(38,40,52),rgb(118,127,155)},
    {"Neutro",rgb(221,224,233),rgb(92,100,124),rgb(92,96,112),rgb(24,24,32),rgb(31,31,40),rgb(65,67,86)}
}
local W,FULL,SHORT=322,344,206
local MINI_W,MINI_H=174,52
local H=compact and SHORT or FULL
local safe=create("Frame",ui,{Name="Zona",Size=UDim2.new(1,0,1,0),BorderSizePixel=0,
    BackgroundTransparency=1,Active=false})
local panel=box(safe,"Monitor",0,0,W,H,rgb(255,255,255),18)
panel.BackgroundTransparency=.04
panel.Active=true
local background=gradient(panel,rgb(41,28,66),rgb(21,18,33),rgb(12,11,20),37)
local border=edge(panel,rgb(153,101,241),.16)
local panelScale=create("UIScale",panel,{Scale=1})
local grip=button(panel,"Cabecera",0,0,145,50)
local panelLogo=emblem(grip,12,8,35)
label(grip,"Marca",55,6,89,23,"EXØTIC",17,white,heavy)
local sub=label(grip,"Subtitulo",56,26,96,16,"PACKET LAGGER",10,violet)

local lockBtn=button(panel,"Anclar",145,4,43,43)
local arch=box(lockBtn,"Arco",17,15,9,10,dim,4)
arch.BackgroundTransparency=1
local archLine=edge(arch,dim,0)
archLine.Thickness=1.6
local latch=box(lockBtn,"Cierre",14,20,15,11,dim,3)
box(latch,"Llave",6.5,2.5,2,6,ink,1)
local toggle=button(panel,"Interruptor",192,2,80,46)
local badge=label(toggle,"Estado",0,9,29,28,"ON",11,mint,bold,center)
local track=box(toggle,"Pista",31,11,46,24,purple,12)
local knob=box(track,"Punto",25,3,18,18,white,9)
local minimize=button(panel,"Minimizar",275,3,43,44)
box(minimize,"Menos",13,21,16,2,dim,1)

local cards,rims,accents,buttons={},{},{},{}
local function card(parent,name,x,y,w,h)
    local f=box(parent,name,x,y,w,h,rgb(39,33,57),12)
    cards[#cards+1]=f
    rims[#rims+1]=edge(f,rgb(143,118,190),.68)
    return f
end
local function accent(obj)
    accents[#accents+1]=obj
    return obj
end
local function key(parent,name,x,y,w,h,text,color,size)
    local b=button(parent,name,x,y,w,h,color,9)
    b.Text,b.TextSize=text,size or 12
    buttons[#buttons+1]=b
    return b
end
local function switch(parent,x,y)
    local rail=box(parent,"Pista",x,y,36,20,slate,10)
    local dot=box(rail,"Punto",3,3,14,14,white,7)
    return {rail,dot}
end

-- El ecualizador es una animación decorativa independiente de las cifras.
local statusBar=box(panel,"Actividad",10,52,302,50,rgb(18,16,28),12)
rims[#rims+1]=edge(statusBar,rgb(135,116,174),.78)
local meter=key(statusBar,"Medidas",0,0,110,50,"")
local halo=box(meter,"Halo",7,16,18,18,mint,9)
halo.BackgroundTransparency=.83
local lamp=box(halo,"Luz",5,5,8,8,mint,4)
local headline=label(meter,"Principal",31,6,79,20,"",14,mint,heavy)
local detail=label(meter,"Detalle",31,26,79,17,"",11,dim)
local graph=box(statusBar,"Onda",111,5,138,40,ink,0)
graph.BackgroundTransparency=1
local bars={}
local N=27
for i=1,N do
    local b=box(graph,"Barra"..i,4+(i-1)*5,20,3.5,5,violet,2)
    b.AnchorPoint=vec(.5,.5)
    bars[i]=b
end
local cursor=box(graph,"Rombo",69,20,9,9,white,2)
cursor.AnchorPoint,cursor.Rotation=vec(.5,.5),45
local cursorEdge=edge(cursor,ink,.05)
cursorEdge.Thickness=1.8
local pause=label(graph,"Pausa",0,0,138,40,"EN PAUSA",11,dim,bold,center)

-- El ojo solo controla la privacidad de las cifras.
box(statusBar,"Separador",254,14,1,22,rgb(68,59,86),1)
local privacyBtn=key(statusBar,"Privacidad",256,1,46,48,"")
local eye=box(privacyBtn,"Ojo",13,17.5,20,13,ink,7)
eye.BackgroundTransparency=1
local eyeRim=edge(eye,dim,0)
eyeRim.Thickness=1.7
local pupil=box(privacyBtn,"Pupila",20,21,6,6,dim,3)
local slash=box(privacyBtn,"Oculto",22,11,2,26,amber,1)
slash.Rotation=-45
edge(slash,ink,0).Thickness=1

local pickRow=card(panel,"Modos",10,108,302,42)
accent(label(pickRow,"Campo",12,0,52,42,"MODO",11,violet))
local v1=key(pickRow,"V1",64,4,60,34,"V1",ink,13)
local v2=key(pickRow,"V2",130,4,60,34,"V2",ink,13)
box(pickRow,"Separador",200,11,1,20,rgb(76,67,98),1)
local hideBtn=accent(key(pickRow,"PlegarAjustes",205,0,94,42,"Ocultar",nil,12))

local fields={}
local function field(parent,name,id,x,y,w,lo,hi,precision)
    local t=create("TextBox",parent,{Name=name,Position=offset(x,y),Size=offset(w,34),
        ClearTextOnFocus=false,MultiLine=false,AutoLocalize=false,Text="",TextColor3=white,
        TextSize=14,Font=bold,BackgroundColor3=ink,BorderSizePixel=0,TextXAlignment=center,
        ClipsDescendants=true},9)
    local cover=label(parent,name.."Privado",x,y,w,34,"•••",15,dim,heavy,center)
    local rim=edge(t,violet,.68)
    fields[id]={obj=t,cover=cover,rim=rim,lo=lo,hi=hi,precision=precision}
end
local powerRow=card(panel,"Potencia",10,156,302,44)
label(powerRow,"Campo",12,0,77,44,"Power",13,white)
local minus=accent(key(powerRow,"Menos",90,5,41,34,"−",ink,19))
field(powerRow,"Power","power",137,5,111,1,1000000,1)
local plus=accent(key(powerRow,"Mas",254,5,41,34,"+",ink,19))
local settings=card(panel,"Ajustes",10,206,302,82)
local moveBtn=key(settings,"CFrame",0,0,150,41,"")
label(moveBtn,"Titulo",12,0,83,41,"CFrame",12,white)
local moveSwitch=switch(moveBtn,102,10)
box(settings,"Centro",150,10,1,62,rgb(68,59,86),1)
local bindBtn=key(settings,"Atajo",153,0,149,41,"")
label(bindBtn,"Titulo",9,0,61,41,"Atajo",12,white)
local bindBox=box(bindBtn,"Fondo",68,5,74,31,ink,8)
local bindText=accent(label(bindBox,"Tecla",2,0,70,31,"V",12,violet,bold,center))
label(settings,"Distancia",12,41,62,35,"Studs",12,dim)
field(settings,"Studs","studs",74,41,64,1,500,100)
label(settings,"Tiempo",162,41,70,35,"Intervalo",12,dim)
field(settings,"Intervalo","interval",232,41,63,.01,5,100)

local footer=box(panel,"Pie",10,H-50,302,40,ink,0)
footer.BackgroundTransparency=1
local themeBar=card(footer,"Colores",0,0,164,40)
local prevBtn=accent(key(themeBar,"Anterior",0,0,40,40,"‹",nil,23))
local nextBtn=accent(key(themeBar,"Siguiente",124,0,40,40,"›",nil,23))
local themeBtn=key(themeBar,"Tema",40,0,84,40,"")
local themeText=accent(label(themeBtn,"Valor",0,0,84,40,"",12,violet,heavy,center))
local actionBar=card(footer,"Animacion",170,0,132,40)
local actionBtn=key(actionBar,"Activar",0,0,132,40,"")
local actionText=label(actionBtn,"Campo",4,0,80,40,"ENABLE",13,white,heavy,center)
local actionSwitch=switch(actionBtn,87,10)

-- Dos zonas táctiles independientes para que activar nunca despliegue el panel.
local mini=box(safe,"Minimizado",0,0,MINI_W,MINI_H,rgb(255,255,255),17)
mini.Active=true
local miniBackground=gradient(mini,rgb(41,28,66),rgb(21,18,33),rgb(12,11,20),37)
local miniBorder=edge(mini,violet,.16)
local miniScale=create("UIScale",mini,{Scale=1})
local restoreBtn=button(mini,"Restaurar",0,0,52,52)
local miniLogo=emblem(restoreBtn,6,6,40)
local miniDot=box(restoreBtn,"Indicador",36,4,12,12,mint,6)
edge(miniDot,ink,0).Thickness=2
local miniEnable=key(mini,"Enable",53,2,119,48,"")
local miniLabel=label(miniEnable,"Titulo",1,0,66,48,"ENABLE",13,white,heavy,center)
local miniSwitch=switch(miniEnable,73,14)
panel.Visible,mini.Visible=false,false
buttons[#buttons+1]=toggle
buttons[#buttons+1]=lockBtn
accents[#accents+1]=sub

local pressScales={}
for _,b in ipairs(buttons) do
    pressScales[b]=create("UIScale",b,{Scale=1})
end
local function tap(b)
    if reduced then return end
    local s=pressScales[b]
    stopTween(s)
    s.Scale=.94
    smooth(s,{Scale=1},.17)
end
local function swapText(t,value,x,y,animate)
    if t.Text==value then return end
    t.Text=value
    if animate and not reduced then
        stopTween(t)
        t.Position=offset(x,y+3)
        t.TextTransparency=.38
        smooth(t,{Position=offset(x,y),TextTransparency=0},.17)
    end
end

local function recolor(g,a,b,c)
    g.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.52,b),ColorSequenceKeypoint.new(1,c)
    })
end

local function flag(x) return x and 1 or 0 end
local function save()
    if not mounted() then return end
    local s=string.format("%d%d%d%d%d%d%d%d%d/%d/%d/%d/%s/%d/%d",
        flag(enabled),flag(folded),flag(locked),flag(compact),flag(streamer),flag(marker),
        mode,theme,reading,numbers.power,round(numbers.studs*100),round(numbers.interval*100),
        bind,round(px*10000),round(py*10000))
    pcall(function() root:SetAttribute(preferenceKey,s) end)
end
local waiting,serial=false,0
local function showBind(value)
    waiting=value
    serial=serial+1
    bindText.Text=waiting and "…" or bindTitle()
    bindBox.BackgroundColor3=waiting and themes[theme][3] or ink
    bindText.TextColor3=waiting and white or themes[theme][2]
    if waiting then
        local current=serial
        task.delay(8,function()
            if current==serial and mounted() and waiting then showBind(false) end
        end)
    end
end
local function displayField(id)
    local f=fields[id]
    f.obj.Visible=not streamer
    f.cover.Visible=streamer
    if not f.obj:IsFocused() then
        local n=numbers[id]
        local text=f.precision==1 and tostring(round(n)) or string.format("%.2f",n):gsub("0+$",""):gsub("%.$","")
        f.obj.Text=streamer and "" or text
    end
    f.rim.Color=themes[theme][2]
    f.rim.Transparency=f.obj:IsFocused() and .1 or .73
end
local function finishEditing()
    if waiting then showBind(false) end
    for _,f in pairs(fields) do
        if f.obj:IsFocused() then f.obj:ReleaseFocus() end
    end
end
local function paintTheme(animate)
    local t=themes[theme]
    local duration=animate and .2 or 0
    recolor(background,t[5],rgb(21,18,33),rgb(12,11,20))
    recolor(miniBackground,t[5],rgb(21,18,33),rgb(12,11,20))
    smooth(miniBorder,{Color=t[4]},duration)
    for _,logo in ipairs({panelLogo,miniLogo}) do
        recolor(logo.fill,t[7],t[5],rgb(16,12,30))
        recolor(logo.beam,t[3],rgb(240,232,255),t[3])
        smooth(logo.edge,{Color=t[2]},duration)
    end
    smooth(border,{Color=t[4]},duration)
    for _,r in ipairs(rims) do smooth(r,{Color=t[4]},duration) end
    for _,b in ipairs(cards) do smooth(b,{BackgroundColor3=t[6]},duration) end
    for _,l in ipairs(accents) do
        if l~=bindText and l~=themeText then smooth(l,{TextColor3=t[2]},duration) end
    end
    themeText.TextColor3=t[2]
    swapText(themeText,t[1],0,0,animate)
    if not waiting then bindText.TextColor3=t[2] end
    for id in pairs(fields) do displayField(id) end
    for i,b in ipairs(bars) do
        local target=(i%9==0) and white or (i%5==1 and t[3] or t[2])
        smooth(b,{BackgroundColor3=target},duration)
    end
end
local function paintControls(animate)
    local t=themes[theme]
    local duration=animate and .17 or 0
    badge.Text=enabled and "ON" or "OFF"
    smooth(badge,{TextColor3=enabled and mint or red},duration)
    smooth(track,{BackgroundColor3=enabled and t[3] or rgb(87,67,86)},duration)
    smooth(knob,{Position=offset(enabled and 25 or 3,3)},duration)
    local function flip(parts,value)
        smooth(parts[1],{BackgroundColor3=value and t[3] or rgb(75,68,95)},duration)
        smooth(parts[2],{Position=offset(value and 19 or 3,3)},duration)
    end
    flip(moveSwitch,marker)
    local caption=enabled and "ENABLE" or "DISABLE"
    actionText.Text,miniLabel.Text=caption,caption
    flip(actionSwitch,enabled)
    flip(miniSwitch,enabled)
    smooth(actionText,{TextColor3=enabled and white or dim},duration)
    smooth(miniLabel,{TextColor3=enabled and white or dim},duration)
    local color=locked and mint or dim
    smooth(arch,{Position=offset(locked and 17 or 21,locked and 15 or 11)},duration)
    smooth(archLine,{Color=color},duration)
    smooth(latch,{BackgroundColor3=color},duration)
    smooth(miniDot,{BackgroundColor3=enabled and mint or dim},duration)
    for i,b in ipairs({v1,v2}) do
        smooth(b,{BackgroundColor3=i==mode and t[3] or ink,TextColor3=i==mode and white or dim},duration)
    end
    hideBtn.Text=compact and "Mostrar" or "Ocultar"
    minus.Visible,plus.Visible=not streamer,not streamer
    local indicator=streamer and amber or mint
    slash.Visible=streamer
    pupil.Visible=not streamer
    smooth(eyeRim,{Color=streamer and amber or t[2]},duration)
    pupil.BackgroundColor3=t[2]
    headline.TextColor3=indicator
    lamp.BackgroundColor3,halo.BackgroundColor3=indicator,indicator
    pause.Visible=not enabled
    for _,b in ipairs(bars) do b.Visible=enabled end
    cursor.Visible=marker and enabled
end

-- Cálculo acotado a la tarjeta. El rombo solo usa coordenadas de interfaz.
local phase,advance=0,0
local function drawWave()
    if not enabled then return end
    local amplitude=.08+.92*(numbers.power/(numbers.power+7200))
    local wave=reduced and 0 or phase
    for j,b in ipairs(bars) do
        local x=j-1
        local y,h=20,5
        if mode==1 then
            local s=math.sin(x*.45-wave*2)
            y=20+amplitude*11*s
            h=4+amplitude*5*math.abs(math.cos(x*.45-wave*2))
        else
            local f=.5+.3*math.sin(x*.92-wave*2.7)+.2*math.cos(x*1.83+wave*3.1)
            h=3+amplitude*33*f
        end
        local target=round(y)
        if b.Position.Y.Offset~=target then b.Position=offset(4+x*5,target) end
        local height=round(h)
        if b.Size.Y.Offset~=height then b.Size=offset(3.5,height) end
        b.BackgroundTransparency=.11+.23*(1+math.sin(x*.48-wave))
    end
    if marker then
        local span=60*numbers.studs/(numbers.studs+5)
        local a=reduced and .7 or advance
        cursor.Position=offset(69+span*math.sin(a),20+11*math.cos(a*2))
        cursor.Rotation=45+18*math.sin(a)
    end
end
local function latency()
    local ok,s=pcall(function() return player:GetNetworkPing() end)
    if ok and type(s)=="number" and s>=0 and s<math.huge then return round(s*1000) end
end
local sampler=nil
local function disconnectSampler()
    if sampler then sampler:Disconnect() sampler=nil end
end
local function resetMonitor()
    disconnectSampler()
    if streamer then
        headline.Text,detail.Text="OCULTO","Privacidad"
    else
        headline.Text,detail.Text="…",({"FPS + ping","Solo FPS","Solo ping"})[reading]
    end
    if folded or not ui.Enabled or not mounted() then return end
    drawWave()
    if streamer and (not enabled or reduced) then return end
    local frames,seconds,elapsed=0,0,0
    sampler=runService.RenderStepped:Connect(function(dt)
        if not mounted() or not ui.Enabled or folded or dt<=0 then return end
        if enabled and not reduced then
            elapsed=elapsed+dt
            if elapsed>=1/30 then
                local step=math.min(.1,elapsed)
                phase=(phase+step)%(20*math.pi)
                advance=(advance+step/numbers.interval*.12)%(2*math.pi)
                elapsed=0
                drawWave()
            end
        end
        if streamer then return end
        seconds,frames=seconds+dt,frames+1
        if seconds<.5 then return end
        local fps=round(frames/seconds)
        seconds,frames=0,0
        local ms=nil
        if reading~=2 then ms=latency() end
        if reading==3 then
            headline.Text=ms and (ms.." ms") or "SIN DATO"
            detail.Text=ms and "Ping" or "Sin ping"
        else
            headline.Text=fps.." FPS"
            detail.Text=reading==2 and "Solo FPS" or (ms and ("Ping · "..ms.." ms") or "Sin ping")
        end
    end)
end

-- ===== MOTOR DE LAG (Nine) — evento índice 807 =====
local lagging=false
local lagThread=nil
local lagEvent=nil
local payload,payloadPower=nil,0
local walkConn=nil
local startWalk,stopWalk

local function resolveEvent()
    local pkgs=replicatedStorage:FindFirstChild("Packages")
    local net=pkgs and pkgs:FindFirstChild("Net")
    if not net then return nil end
    local kids=net:GetChildren()
    local candidate=kids[807]
    if candidate and candidate:IsA("RemoteEvent") then return candidate end
    local remotes={}
    for _,c in ipairs(kids) do
        if c:IsA("RemoteEvent") then remotes[#remotes+1]=c end
    end
    return remotes[807]
end
lagEvent=resolveEvent()
if not lagEvent then
    -- Reintento silencioso por si Net carga tarde o con streaming.
    task.spawn(function()
        for _=1,100 do
            if lagEvent then return end
            task.wait(.1)
            lagEvent=resolveEvent()
        end
    end)
end

local function buildPayload()
    local n=numbers.power
    payloadPower=n
    local ok,built=pcall(table.create,n,function() end)
    payload=ok and built or {}
end

stopWalk=function()
    if walkConn then walkConn:Disconnect() walkConn=nil end
end

startWalk=function()
    if walkConn then return end
    local elapsed=0
    walkConn=runService.Heartbeat:Connect(function(dt)
        if not lagging then return end
        elapsed=elapsed+dt
        if elapsed<numbers.interval then return end
        elapsed=0
        local char=player.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local rootPart=char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not rootPart or hum.Health<=0 then return end
        local direction=hum.MoveDirection
        if direction.Magnitude>0 then
            pcall(function() rootPart.CFrame=rootPart.CFrame+direction.Unit*numbers.studs end)
        end
    end)
end

local function stopLag()
    if not lagging then return end
    lagging=false
    if lagThread then pcall(task.cancel,lagThread) lagThread=nil end
    stopWalk()
    payload,payloadPower=nil,0
end

local function startLag()
    if lagging then return end
    if not lagEvent then lagEvent=resolveEvent() end
    if not lagEvent then
        enabled=false
        paintControls(true)
        headline.Text,detail.Text="SIN EVENTO","Packages.Net 807"
        task.delay(2.5,function()
            if mounted() and not lagging then resetMonitor() end
        end)
        return
    end
    lagging=true
    buildPayload()
    lagThread=task.spawn(function()
        while lagging do
            if payloadPower~=numbers.power then buildPayload() end
            if mode==2 then
                for _=1,3 do pcall(function() lagEvent:FireServer(payload) end) end
                task.wait(.01)
            else
                pcall(function() lagEvent:FireServer(payload) end)
                task.wait(.01)
            end
        end
    end)
    if marker then startWalk() end
end

-- Posición relativa al espacio disponible. El borde queda siempre al alcance.
local function bounds()
    local s=safe.AbsoluteSize
    local w,h=math.max(s.X,1),math.max(s.Y,1)
    local margin=math.min(8,w/4,h/4)
    local freeW,freeH=w-margin*2,h-margin*2
    return freeW,freeH,margin,math.min(1,freeW/W,freeH/H),math.min(1,freeW/MINI_W,freeH/MINI_H)
end
local function position(margin)
    local anchor=vec(px,py)
    local pos=UDim2.new(px,margin*(1-2*px),py,margin*(1-2*py))
    panel.AnchorPoint, mini.AnchorPoint=anchor,anchor
    panel.Position,mini.Position=pos,pos
end
local function reveal(view,scale,show,target,animate)
    stopTween(scale)
    if not animate or reduced then
        scale.Scale,view.Visible=target,show
    elseif show then
        if not view.Visible then scale.Scale=target*(view==mini and .6 or .82) end
        view.Visible=true
        smooth(scale,{Scale=target},.23)
    elseif view.Visible then
        smooth(scale,{Scale=target*.23},.135,function() view.Visible=false end)
    end
end
local function arrange(animate)
    local _,_,margin,big,small=bounds()
    position(margin)
    reveal(panel,panelScale,not folded,big,animate)
    reveal(mini,miniScale,folded,small,animate)
end
local drag, blockTap
local function beginMove(input,small)
    if not mounted() or not ui.Enabled or drag or folded~=small then return end
    local kind=input.UserInputType
    if kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseButton1 then return end
    blockTap=false
    if locked then return end
    local w,h,margin,big,icon=bounds()
    drag={input=input,touch=kind==Enum.UserInputType.Touch,oldX=px,oldY=py,
        x=input.Position.X,y=input.Position.Y,margin=margin,small=small,
        w=w-(small and MINI_W*icon or W*big),h=h-(small and MINI_H*icon or H*big)}
end
local function endMove()
    local last=drag
    drag=nil
    if last and last.moved then
        blockTap=last.small
        if last.oldX~=px or last.oldY~=py then save() end
    end
end
listen(grip.InputBegan,function(input) beginMove(input,false) end)
listen(restoreBtn.InputBegan,function(input) beginMove(input,true) end)
listen(inputs.InputChanged,function(input)
    local d=drag
    if not d or not mounted() then return end
    if d.touch then
        if input~=d.input then return end
    elseif input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local dx,dy=input.Position.X-d.x,input.Position.Y-d.y
    if not d.moved and dx*dx+dy*dy<36 then return end
    d.moved=true
    if d.w>1 then px=clamp(d.oldX+dx/d.w,0,1) end
    if d.h>1 then py=clamp(d.oldY+dy/d.h,0,1) end
    position(d.margin)
end)
listen(inputs.InputEnded,function(input)
    if drag and (input==drag.input or (not drag.touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then
        endMove()
    end
end)
listen(inputs.WindowFocusReleased,endMove)
listen(safe:GetPropertyChangedSignal("AbsoluteSize"),function()
    if not mounted() then return end
    endMove()
    arrange(false)
end)
local function setFold(value)
    if not mounted() or folded==value then return end
    endMove()
    finishEditing()
    folded=value
    resetMonitor()
    arrange(true)
    save()
end
listen(minimize.Activated,function() setFold(true) end)
listen(restoreBtn.Activated,function()
    if not ui.Enabled or blockTap or (drag and drag.moved) then return end
    setFold(false)
end)

local function resizeRows(animate)
    H=compact and SHORT or FULL
    local duration=animate and .2 or 0
    powerRow.Visible,settings.Visible=false,false
    smooth(footer,{Position=offset(10,H-50)},duration)
    smooth(panel,{Size=offset(W,H)},duration,function()
        powerRow.Visible,settings.Visible=not compact,not compact
    end)
end
local function onPress(b,fn)
    listen(b.Activated,function()
        if not mounted() or not ui.Enabled or folded~=(b==miniEnable) then return end
        if b==miniEnable and drag and drag.moved then return end
        if waiting and b~=bindBtn then showBind(false) end
        tap(b)
        fn()
        save()
    end)
end
local function flipMain()
    enabled=not enabled
    if enabled then startLag() else stopLag() end
    paintControls(true)
    -- Cambiar la animación mantiene la muestra de FPS y ping en curso.
    if not folded then
        if streamer or not sampler then
            resetMonitor()
        elseif enabled then
            drawWave()
        end
    end
end
onPress(toggle,flipMain)
onPress(actionBtn,flipMain)
onPress(miniEnable,flipMain)
onPress(lockBtn,function()
    endMove()
    locked=not locked
    paintControls(true)
end)
onPress(meter,function()
    if streamer then return end
    reading=reading%3+1
    resetMonitor()
end)
for i,b in ipairs({v1,v2}) do
    onPress(b,function()
        mode=i
        paintControls(true)
        drawWave()
    end)
end
onPress(hideBtn,function()
    finishEditing()
    endMove()
    compact=not compact
    resizeRows(true)
    arrange(true)
    paintControls(true)
end)
local function adjustPower(amount)
    if streamer or compact then return end
    finishEditing()
    numbers.power=clamp(numbers.power+amount,1,1000000)
    displayField("power")
    drawWave()
end
onPress(minus,function() adjustPower(-1000) end)
onPress(plus,function() adjustPower(1000) end)
onPress(moveBtn,function()
    if compact then return end
    marker=not marker
    paintControls(true)
    drawWave()
    if lagging then
        if marker then startWalk() else stopWalk() end
    end
end)
onPress(privacyBtn,function()
    finishEditing()
    streamer=not streamer
    for id in pairs(fields) do displayField(id) end
    paintControls(true)
    resetMonitor()
end)
local function cycle(direction)
    theme=(theme-1+direction)%#themes+1
    paintTheme(true)
    paintControls(true)
end
onPress(prevBtn,function() cycle(-1) end)
onPress(nextBtn,function() cycle(1) end)
onPress(themeBtn,function() cycle(1) end)

-- Admite punto o coma decimal. Un valor inválido recupera el último correcto.
for id,f in pairs(fields) do
    local t=f.obj
    listen(t.Focused,function()
        if not mounted() then return end
        if streamer or folded or compact then t:ReleaseFocus() return end
        if waiting then showBind(false) end
        f.rim.Transparency=.08
    end)
    listen(t.FocusLost,function()
        if not mounted() then return end
        if not streamer and #t.Text<=24 then
            local raw=t.Text:gsub("^%s+",""):gsub("%s+$",""):gsub(",",".")
            if raw:match("^%-?%d*%.?%d*$") then
                local n=tonumber(raw)
                if n then
                    numbers[id]=round(clamp(n,f.lo,f.hi)*f.precision)/f.precision
                    save()
                    drawWave()
                end
            end
        end
        displayField(id)
    end)
end
onPress(bindBtn,function()
    if compact then return end
    if waiting then showBind(false) else finishEditing() showBind(true) end
end)
listen(inputs.InputBegan,function(input,processed)
    if not mounted() or not ui.Enabled or inputs:GetFocusedTextBox() then return end
    local kind=input.UserInputType
    local keyboard=kind==Enum.UserInputType.Keyboard
    local pad=kind==Enum.UserInputType.Gamepad1 or kind==Enum.UserInputType.Gamepad2
        or kind==Enum.UserInputType.Gamepad3 or kind==Enum.UserInputType.Gamepad4
    if not keyboard and not pad then return end
    local name=input.KeyCode.Name
    if waiting then
        if name=="Escape" then showBind(false) return end
        if (keyboard and processed) or not validBind(name) then return end
        bind=name
        showBind(false)
        save()
        return
    end
    if processed or name~=bind then return end
    flipMain()
    save()
end)
listen(inputs.WindowFocusReleased,function()
    if mounted() and waiting then showBind(false) end
end)

local function shutdown()
    if stopped then return end
    stopped=true
    serial=serial+1
    stopLag()
    disconnectSampler()
    for _,link in ipairs(links) do link:Disconnect() end
    for obj in pairs(tracks) do stopTween(obj) end
    drag=nil
end
listen(ui.Destroying,shutdown)
listen(ui.AncestryChanged,function()
    if ui.Parent~=root then shutdown() end
end)
listen(ui:GetPropertyChangedSignal("Enabled"),function()
    if not mounted() then return end
    finishEditing()
    endMove()
    resizeRows(false)
    arrange(false)
    resetMonitor()
end)
pcall(function()
    listen(guiService:GetPropertyChangedSignal("ReducedMotionEnabled"),function()
        if mounted() then resetMonitor() end
    end)
end)
ui.Parent=root
showBind(false)
paintTheme(false)
paintControls(false)
resizeRows(false)
arrange(true)
resetMonitor()
if enabled then startLag() end

_G.__PacketLagger={
    Destroy=function()
        shutdown()
        pcall(function() ui:Destroy() end)
        _G.__PacketLagger=nil
    end
}