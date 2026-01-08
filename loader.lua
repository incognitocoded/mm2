-- Lost Hub MM2 | Official Loader
-- Ссылка на твой файл на GitHub (Raw версия)
local loaderUrl = "https://raw.githubusercontent.com/incognitocoded/mm2/main/main.lua"

-- Загрузка и выполнение
local success, result = pcall(function()
    return loadstring(game:HttpGet(loaderUrl))()
end)

if not success then
    warn("Ошибка при запуске Lost Hub: " .. tostring(result))
end
