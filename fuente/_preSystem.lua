-- Tiempo Infinito: arranca el mod y despues el juego.
-- El juego ejecuta "_preSystem.lua" cada vez que carga una escena. Este archivo se pone delante
-- del suyo, carga el mod y luego ejecuta el original, que sigue intacto en la copia del jugador.
local MOD, PRIORIDAD = "TiempoInfinito", 9000

local function log(texto)
  local f = io.open("TiempoInfinito/registro.txt", "ab")
  if f then f:write(os.date("%H:%M:%S "), texto, "\r\n"); f:close() end
end

-- Si el original no aparece, loadfile devolveria otra vez este archivo: asi no se repite sin fin.
if rawget(_G, "TI_arrancando") then
  log("no encuentro el arranque original del juego: desinstala el mod")
  return
end
rawset(_G, "TI_arrancando", true)

local bien, fallo = pcall(function()
  local f = assert(io.open("TiempoInfinito/tiempo_infinito.lua", "rb"))
  local codigo = f:read("*a")
  f:close()
  assert(load(codigo, "@tiempo_infinito.lua", "t"))()
end)
if not bien then log("el mod no ha cargado: " .. tostring(fallo)) end

-- Con el paquete del mod apagado, "_preSystem.lua" vuelve a ser el del juego.
ResourceSetDisable(MOD)
local original, motivo = loadfile("_preSystem.lua")
ResourceSetEnable(MOD, PRIORIDAD)
if not original then
  log("no puedo leer el arranque original: " .. tostring(motivo))
  return
end
return original(...)
