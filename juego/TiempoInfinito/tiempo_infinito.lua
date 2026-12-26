-- TIEMPO INFINITO para The Walking Dead: The Telltale Definitive Series.
-- Cuando sale una decision con tiempo, el contador no se agota hasta que eliges.
-- Se carga al empezar cada escena (ver fuente/_preSystem.lua). No guarda nada en las partidas.
-- Forma de parar el tiempo basada en TWD Access (Kongster90, licencia MIT).
local G = _G
if rawget(G, "TI_cargado") then return end
rawset(G, "TI_cargado", true)

local MARGEN = 0.6 -- segundos que quedan cuando se para (asi acaba la frase del personaje)

local function log(...)
  local f = io.open("TiempoInfinito/registro.txt", "ab")
  if not f then return end
  local t = { ... }
  for i = 1, #t do t[i] = tostring(t[i]) end
  f:write(os.date("%H:%M:%S "), table.concat(t, " "), "\r\n")
  f:close()
end

-- ajustes.txt: "activado = si" o "activado = no". Se mira en cada decision.
local function activado()
  local f = io.open("TiempoInfinito/ajustes.txt", "rb")
  if not f then return true end
  local valor = true
  for linea in f:lines() do
    local v = linea:lower():match("^%s*activado%s*=%s*(%a+)")
    if v then valor = v ~= "no" end
  end
  f:close()
  return valor
end

local function upvalor(fn, nombre)
  if type(fn) ~= "function" then return nil end
  for i = 1, 90 do
    local n, v = debug.getupvalue(fn, i)
    if not n then return nil end
    if n == nombre then return v, i end
  end
end

local envueltas = setmetatable({}, { __mode = "k" })
-- Cambia la funcion local `nombre` que usa `fn` para que avise antes de ejecutarse.
local function avisar(fn, nombre, antes)
  local v, i = upvalor(fn, nombre)
  if type(v) ~= "function" then return false end
  if envueltas[v] then return true end
  local w = function(...)
    pcall(antes)
    return v(...)
  end
  envueltas[w] = true
  debug.setupvalue(fn, i, w)
  return true
end

local function llama(nombre, ...)
  local f = rawget(G, nombre)
  if type(f) ~= "function" then return nil end
  local ok, r = pcall(f, ...)
  if ok then return r end
  log("error en", nombre, r)
end

local DlgGetChoicesReal = rawget(G, "DlgGetChoices")
local vigilando, elegido, pausado, barraLlena = false, false, false, false
local vigilada -- dialogos de la decision que se esta vigilando (temporada 1)
local latido = 0 -- ultima vez que el vigilante dio senales de vida

local function reanudar()
  if not pausado then return end
  pausado = false
  if llama("Game_AllDialogsPaused") then llama("Game_ResumeAllDialogs") end
end
local function alElegir()
  elegido = true
  reanudar()
end

local function restante(instancia)
  local ok, t = pcall(DlgGetChoicesReal, instancia, true)
  local c = ok and type(t) == "table" and t[1]
  if type(c) ~= "table" then return nil end
  return tonumber(c.Remaining), tonumber(c.Total)
end

local function enMenuPausa()
  local ok, m = pcall(G.Mode_GetCurrent)
  return ok and type(m) == "table" and m == rawget(G, "mode_PauseMenu")
end

-- Tecla de congelar (red de seguridad, en todas las temporadas): una pulsacion para la escena
-- entera sin tapar la pantalla y otra la deja seguir. En ajustes.txt: "tecla = T" (una letra o
-- un numero) o "tecla = no".
local function teclaCongelar()
  local f = io.open("TiempoInfinito/ajustes.txt", "rb")
  local tecla = "T"
  if f then
    for linea in f:lines() do
      local v = linea:upper():match("^%s*TECLA%s*=%s*(%w+)")
      if v then tecla = v end
    end
    f:close()
  end
  return #tecla == 1 and tecla:byte() or nil
end
local congelado, escalaAntes, dialogosMios = false, 1, false
local function descongelar()
  if not congelado then return end
  congelado = false
  pcall(SetTimeScale, escalaAntes)
  if dialogosMios then dialogosMios = false; llama("Game_ResumeAllDialogs") end
  log("tecla: sigue")
end
local function congelar()
  local ok, escala = pcall(GetTimeScale)
  escalaAntes = ok and tonumber(escala) and escala > 0.01 and escala or 1
  -- Casi cero y no cero: con cero tampoco avanzaria este hilo y no se podria descongelar.
  if not pcall(SetTimeScale, 0.00001) then return end
  congelado = true
  if type(rawget(G, "Game_PauseAllDialogs")) == "function" and not llama("Game_AllDialogsPaused") then
    llama("Game_PauseAllDialogs")
    dialogosMios = true
  end
  log("tecla: congelado")
end
pcall(ThreadStart, function()
  local codigo = teclaCongelar()
  if not codigo then return end
  local antes = true -- si la tecla ya estaba pulsada al cargar la escena, no cuenta
  while true do
    WaitForNextFrame()
    local pulsada = rawget(G, "InputPCIsVKeyPressed")
    if type(pulsada) == "function" then
      local ok, si = pcall(pulsada, codigo)
      si = ok and si and true or false
      if si and not antes then
        if congelado then descongelar() elseif activado() and not enMenuPausa() then congelar() end
      end
      antes = si
    end
  end
end)

-- Muchas elecciones de la temporada 1 no llevan contador: se cortan al acabar la frase del
-- personaje o por un temporizador de la escena. Aqui se mira que dialogos tienen opciones
-- en pantalla y cuanto les queda.
local ControllerGetTimeReal = rawget(G, "ControllerGetTime")
local fraseVigilada -- frase de la eleccion sin contador que se esta vigilando
local function enPantalla()
  local modo = rawget(G, "mode_DialogChoice")
  local ok, si = pcall(G.Mode_IsOnStack, modo)
  if not ok or not si then return nil end
  local lista = upvalor(rawget(modo, "OnChoice"), "mChoices")
  if type(lista) ~= "table" then return nil end
  local r = {}
  for _, c in ipairs(lista) do
    local nueva = type(c) == "table" and c.instance ~= nil
    for _, i in ipairs(r) do if nueva and i == c.instance then nueva = false end end
    if nueva then r[#r + 1] = c.instance end
  end
  return r[1] ~= nil and r or nil
end
local function restanteFrase(instancia)
  local ok, frase = pcall(G.DlgGetCurPlaybackController, instancia)
  if not ok or not frase then return nil end
  local bien, total = pcall(G.ControllerGetLength, frase)
  local bien2, t = pcall(ControllerGetTimeReal, frase)
  if not bien or not bien2 or not tonumber(total) or not tonumber(t) then return nil end
  return total - t, total, frase
end
-- Lo que queda para que el juego corte la eleccion: el contador si lo hay; si no, la frase.
local function queda(lista)
  local r, total, frase
  for _, i in ipairs(lista) do
    local r2, t2 = restante(i)
    if r2 and t2 and (not r or r2 < r) then r, total = r2, t2 end
  end
  if r then return r, total, nil, true end
  for _, i in ipairs(lista) do
    local r2, t2, f2 = restanteFrase(i)
    if r2 and (not r or r2 < r) then r, total, frase = r2, t2, f2 end
  end
  return r, total, frase, false
end
local function nodos(lista)
  local s = ""
  for _, i in ipairs(lista) do s = s .. tostring(llama("DlgGetCurrentNode", i)) .. ";" end
  return s
end

-- Temporada 1 y 400 Days: se paran los dialogos, como hace el menu de pausa.
local function vigilarT1(instancia)
  local modo = rawget(G, "mode_DialogChoice")
  if not avisar(rawget(modo, "OnChoice"), "selectChoice", alElegir) then
    log("T1: no encuentro selectChoice; esta decision va con su tiempo normal")
    return
  end
  local parada, sin, sinContador = false, 0, false
  barraLlena = true
  while not elegido do
    latido = GetTotalTime()
    local lista = enPantalla()
    vigilada = lista or { instancia }
    local r, total, frase, contador = queda(vigilada)
    if lista == nil and not contador then
      r, frase, sin = nil, nil, sin + 1
      if sin > (sinContador and 5 or 60) then break end
    else
      sin = 0
      if contador then sinContador = false
      elseif not sinContador then sinContador = true; log("T1: eleccion sin contador") end
    end
    fraseVigilada = frase
    if r and total > 0 and r <= MARGEN and not enMenuPausa() and not llama("Game_AllDialogsPaused") then
      llama("Game_PauseAllDialogs")
      pausado = true
      if not parada then parada = true; log("T1: tiempo parado, quedaban", r, "de", total) end
    end
    WaitForNextFrame()
  end
  local vistas = vigilada or { instancia }
  barraLlena, vigilada, fraseVigilada = false, nil, nil
  reanudar()
  if parada then log("T1: sigue", elegido and "(elegido)" or "(la decision desaparecio)") end
  if not elegido then return end
  -- Espera a que se vaya esta decision para no volver a pararla.
  if sinContador then
    local limite, nodo = GetTotalTime() + 30, nodos(vistas)
    while GetTotalTime() < limite and enPantalla() and nodos(vistas) == nodo do
      latido = GetTotalTime()
      WaitForNextFrame()
    end
    return
  end
  local antes, _, _, contador = queda(vistas)
  for _ = 1, 1200 do
    if antes == nil or not contador then break end
    latido = GetTotalTime()
    WaitForNextFrame()
    local r
    r, _, _, contador = queda(vistas)
    if r == nil or r > antes + 0.3 then break end
    antes = r
  end
end

-- Temporadas 2, 3, 4 y Michonne: se congela la barra de tiempo, que es la que decide.
-- Vigila toda la escena: el juego puede tardar varios segundos en ensenar las opciones.
local function vigilarT2(instancia)
  local fn = rawget(G, "Dialog_OnChoicesAvailable")
  if not avisar(fn, "ActivateChoice", alElegir) then
    log("T2+: no encuentro ActivateChoice; esta decision va con su tiempo normal")
    return
  end
  local parada, usada = nil, nil -- barra que esta parada, barra ya elegida
  while true do
    latido = GetTotalTime()
    local barra = upvalor(fn, "mTimerController")
    if barra == nil then usada = nil end
    if elegido then
      if parada then log("T2+: sigue (elegido)") end
      usada, parada, elegido = parada, nil, false
    end
    if upvalor(fn, "mDialogChoices") == nil then
      usada = nil
      if parada then log("T2+: sigue (la decision desaparecio)"); parada = nil end
    else
      if barra ~= nil and barra ~= usada and (barra == parada or activado()) then
        if pcall(ControllerSetTimeScale, barra, 0) and barra ~= parada then
          parada = barra
          log("T2+: tiempo parado")
        end
      end
    end
    WaitForNextFrame()
  end
end
if type(DlgGetChoicesReal) == "function" then
  rawset(G, "DlgGetChoices", function(...)
    local r = table.pack(DlgGetChoicesReal(...))
    if type(r[1]) == "table" and next(r[1]) ~= nil then
      local instancia = (...)
      local vigilar = type(rawget(G, "mode_DialogChoice")) == "table" and vigilarT1
        or type(rawget(G, "Dialog_OnChoicesAvailable")) == "function" and vigilarT2
      if vigilando and GetTotalTime() - latido > 2 then vigilando = false end
      if vigilar and not vigilando and activado() then
        vigilando, elegido, latido = true, false, GetTotalTime()
        local ok, e = pcall(ThreadStart, function()
          local bien, err = pcall(vigilar, instancia)
          if not bien then log("error:", err); pcall(reanudar) end
          vigilando, barraLlena = false, false
        end)
        if not ok then vigilando = false; log("no arranca el hilo:", e) end
      end
    end
    -- La barra de la temporada 1 se dibuja con estos datos: llena mientras decides.
    if barraLlena and select(2, ...) and type(r[1]) == "table" and type(r[1][1]) == "table" and r[1][1].Total then
      r[1][1].Remaining = r[1][1].Total
    end
    return table.unpack(r, 1, r.n)
  end)
  -- La barra de las elecciones sin contador se dibuja con el tiempo de la frase.
  if type(ControllerGetTimeReal) == "function" then
    rawset(G, "ControllerGetTime", function(c, ...)
      if barraLlena and fraseVigilada ~= nil and c == fraseVigilada then return 0 end
      return ControllerGetTimeReal(c, ...)
    end)
  end
  -- Temporizadores de escena de la temporada 1 (marco rojo): no avanzan mientras eliges.
  -- Hay decisiones sin frases que elegir: se toman actuando sobre alguien. Solo se paran estos
  -- relojes; los demas son reflejos y combates, y tienen que correr. Si pone un modo, el reloj
  -- se usa tambien en otro momento y solo se para mientras ese modo esta activo.
  -- Los relojes van por numero (ver clave) y no por nombre: los nombres destripan la historia.
  -- El juego usa numeros de 32 bits, exactos solo hasta 16777216: por eso el modulo es pequeno.
  local decisiones = {
    [20609] = "mode_choice",
    [15244] = true,
    [18332] = true,
    [7373] = true,
    [32091] = true,
    [5505] = true,
  }
  local function clave(texto)
    local v = 7
    for k = 1, #texto do v = (v * 131 + texto:byte(k)) % 65521 end
    return v
  end
  local mirado, encendido, avisado = -10, true, {}
  local function envolverReloj()
    local avanzar = rawget(G, "Timer_Increment")
    if type(avanzar) ~= "function" then return false end
    rawset(G, "Timer_Increment", function(agente, cantidad, ...)
      local bien, nombre = pcall(G.AgentGetName, agente)
      nombre = bien and tostring(nombre):match("[%w_]+$")
      nombre = nombre and clave(nombre)
      local parar = nombre and decisiones[nombre]
      if type(parar) == "string" then
        local ok, si = pcall(G.Mode_IsOnStack, rawget(G, parar))
        parar = ok and si
      end
      if parar then
        if GetTotalTime() - mirado > 1 then mirado, encendido = GetTotalTime(), activado() end
        if encendido then
          cantidad = 0
          if not avisado[nombre] then avisado[nombre] = true; log("T1: reloj de decision parado:", nombre) end
        end
      elseif barraLlena and vigilada ~= nil then
        local ok, si = pcall(G.Mode_IsOnStack, rawget(G, "mode_DialogChoice"))
        if ok and si then cantidad = 0 end
      end
      return avanzar(agente, cantidad, ...)
    end)
    return true
  end
  -- Otra de esas decisiones no lleva reloj: dura lo que una animacion. Se sujeta esa animacion.
  -- Va por codigo porque el nombre cambia segun como se llegue a ella.
  local animaciones = { ["16728985301276023028"] = true }
  local function sujetarAnimacion()
    if not activado() then return end
    local function eligiendo()
      local ok, si = pcall(G.Mode_IsOnStack, rawget(G, "mode_choice"))
      return ok and si
    end
    for _ = 1, 120 do
      if eligiendo() then break end
      WaitForNextFrame()
    end
    local sujeta
    while eligiendo() do
      local todos = llama("Dialog_GetAll")
      for _, d in ipairs(type(todos) == "table" and todos or {}) do
        local nodo = type(d) == "table" and d[1] and tostring(llama("DlgGetCurrentNode", d[1])):match("%d+")
        if nodo and animaciones[nodo] then
          local r, _, c = restanteFrase(d[1])
          if r and r <= MARGEN and c ~= sujeta and pcall(ControllerSetTimeScale, c, 0) then
            sujeta = c
            log("T1: animacion de decision parada")
          end
        end
      end
      WaitForNextFrame()
    end
    if sujeta then
      pcall(ControllerSetTimeScale, sujeta, 1)
      log("T1: sigue (elegido)")
    end
  end
  local function envolverEleccion()
    local empezar = rawget(G, "Choice_Start")
    if type(empezar) ~= "function" then return false end
    rawset(G, "Choice_Start", function(...)
      pcall(ThreadStart, function()
        local bien, err = pcall(sujetarAnimacion)
        if not bien then log("error:", err) end
      end)
      return empezar(...)
    end)
    return true
  end
  -- El juego crea esas funciones despues de cargar este archivo: se espera a que existan.
  local ok, e = pcall(ThreadStart, function()
    local reloj, eleccion = envolverReloj(), envolverEleccion()
    for _ = 1, 3600 do
      if reloj and eleccion then break end
      WaitForNextFrame()
      reloj = reloj or envolverReloj()
      eleccion = eleccion or envolverEleccion()
    end
  end)
  if not ok then log("no arranca el hilo del reloj:", e) end
  -- Elegir apuntando a un objeto no pasa por selectChoice, pero si por aqui.
  local elegir = rawget(G, "DlgSelectChoice")
  if type(elegir) == "function" then
    rawset(G, "DlgSelectChoice", function(instancia, ...)
      for _, i in ipairs(vigilada or {}) do
        if i == instancia then pcall(alElegir); break end
      end
      return elegir(instancia, ...)
    end)
  end
  log("cargado")
else
  log("cargado, pero no existe DlgGetChoices")
end
