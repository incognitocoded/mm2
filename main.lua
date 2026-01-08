-- Lost Hub MM2 | TG/@LostHubScript
-- Версия: 7.0 (Stable Combat Edition)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Player = Players.LocalPlayer

-- ===== Вспомогательные функции =====
local function getChar()
    local char = Player.Character or Player.CharacterAdded:Wait()
    local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 10)
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
    return char, hrp, hum
end

local function safeNotify(Rayfield, title, content, dur)
    if Rayfield and Rayfield.Notify then
        pcall(function()
            Rayfield:Notify({Title = title, Content = content, Duration = dur or 2})
        end)
    end
end

-- ===== Менеджер функций (Anti-duplicate) =====
local Feature = {}
Feature.__index = Feature

function Feature.new(name)
    return setmetatable({
        name = name,
        enabled = false,
        _task = nil,
        _stop = false,
    }, Feature)
end

function Feature:start(loopFn)
    if self.enabled then return end
    self.enabled = true
    self._stop = false
    self._task = task.spawn(function()
        while self.enabled and not self._stop do
            local ok, err = pcall(loopFn)
            if not ok then
                warn(("[LostHub] %s error: %s"):format(self.name, tostring(err)))
                task.wait(0.5)
            end
            task.wait()
        end
    end)
end

function Feature:stop()
    self.enabled = false
    self._stop = true
end

-- ===== Загрузка UI (Red Style) =====
local okLib, Rayfield = pcall(function()
    return loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
end)

if not okLib or not Rayfield then
    warn("[LostHub] Rayfield failed to load")
    return
end

local Window = Rayfield:CreateWindow({
    Name = "Lost Hub MM2 | TG/@LostHubScript",
    LoadingTitle = "Lost Hub v7.0",
    LoadingSubtitle = "Combat Edition",
    Theme = "DarkRed", -- Красный боевой стиль
    ConfigurationSaving = { Enabled = false }
})

local VisualsTab = Window:CreateTab("Визуалы")
local CombatTab = Window:CreateTab("Бой")
local FarmTab = Window:CreateTab("Фарм")

-- ===== Visuals: Role ESP =====
local roleESP = Feature.new("RoleESP")
local function clearESPForChar(char)
    if not char then return end
    local h = char:FindFirstChild("Highlight")
    if h then h:Destroy() end
    local head = char:FindFirstChild("Head")
    if head and head:FindFirstChild("RoleTag") then head.RoleTag:Destroy() end
end

VisualsTab:CreateToggle({
    Name = "ESP (Роли) — стабильно",
    CurrentValue = false,
    Callback = function(v)
        if v then
            roleESP:start(function()
                task.wait(0.35)
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= Player and plr.Character and plr.Character:FindFirstChild("Head") then
                        local char = plr.Character
                        local backpack = plr:FindFirstChildOfClass("Backpack")
                        local isM = (backpack and backpack:FindFirstChild("Knife")) or char:FindFirstChild("Knife")
                        local isS = (backpack and backpack:FindFirstChild("Gun")) or char:FindFirstChild("Gun")

                        if isM or isS then
                            local h = char:FindFirstChild("Highlight") or Instance.new("Highlight")
                            h.Name = "Highlight"
                            h.Parent = char
                            h.FillTransparency = 0.5
                            h.FillColor = isM and Color3.new(1,0,0) or Color3.new(0,0,1)

                            local head = char:FindFirstChild("Head")
                            if head then
                                local tag = head:FindFirstChild("RoleTag") or Instance.new("BillboardGui")
                                tag.Name = "RoleTag"; tag.Parent = head; tag.Size = UDim2.new(0, 120, 0, 38)
                                tag.AlwaysOnTop = true; tag.ExtentsOffset = Vector3.new(0, 3, 0)

                                local lbl = tag:FindFirstChildOfClass("TextLabel") or Instance.new("TextLabel")
                                lbl.Parent = tag; lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1
                                lbl.Text = isM and "МАРДЕР" or "ШЕРИФ"
                                lbl.TextColor3 = h.FillColor; lbl.Font = Enum.Font.GothamBold; lbl.TextScaled = true
                            end
                        else
                            clearESPForChar(char)
                        end
                    end
                end
            end)
        else
            roleESP:stop()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then clearESPForChar(plr.Character) end
            end
        end
    end
})

-- ===== Combat: Kill All & Silent Aim =====
local silentAim = Feature.new("SilentAim")

CombatTab:CreateKeybind({
   Name = "Kill All (Нужен нож)",
   CurrentKeybind = "K",
   HoldToInteract = false,
   Callback = function()
      local char = Player.Character
      local knife = char and char:FindFirstChild("Knife")
      if not knife then 
          safeNotify(Rayfield, "Ошибка", "Возьмите нож в руку!", 2)
          return 
      end
      
      for _, v in ipairs(Players:GetPlayers()) do
          if v ~= Player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
              local targetHRP = v.Character.HumanoidRootPart
              pcall(function()
                  firetouchinterest(targetHRP, knife.Handle, 0)
                  firetouchinterest(targetHRP, knife.Handle, 1)
              end)
          end
      end
      safeNotify(Rayfield, "Combat", "Запущен Kill All (ближний радиус)", 1)
   end,
})

CombatTab:CreateToggle({
    Name = "Visual Silent Aim (на врагов)",
    CurrentValue = false,
    Callback = function(v)
        if v then
            silentAim:start(function()
                local cam = workspace.CurrentCamera
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= Player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                        local backpack = plr:FindFirstChildOfClass("Backpack")
                        local isEnemy = (backpack and (backpack:FindFirstChild("Knife") or backpack:FindFirstChild("Gun"))) or 
                                       (plr.Character:FindFirstChild("Knife") or plr.Character:FindFirstChild("Gun"))
                        
                        if isEnemy then
                            cam.CFrame = CFrame.new(cam.CFrame.Position, plr.Character.HumanoidRootPart.Position)
                            break 
                        end
                    end
                end
                task.wait()
            end)
        else
            silentAim:stop()
        end
    end
})

-- ===== Farm: Auto Farm =====
local autoFarm = Feature.new("AutoFarm")
local farmSpeed = 30
local currentTween

FarmTab:CreateSlider({
    Name = "Скорость фарма",
    Range = {10, 120},
    Increment = 1,
    CurrentValue = farmSpeed,
    Callback = function(v) farmSpeed = v end
})

FarmTab:CreateToggle({
    Name = "Авто-Фарм (стабильно)",
    CurrentValue = false,
    Callback = function(v)
        if v then
            autoFarm:start(function()
                task.wait(0.12)
                local char, hrp = getChar()
                for _, p in ipairs(char:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end

                local coins = workspace:FindFirstChild("CoinContainer", true) or workspace:FindFirstChild("Collection", true)
                if not coins then return end

                local target, best = nil, math.huge
                for _, c in ipairs(coins:GetChildren()) do
                    local pos = c:IsA("Model") and c:GetPivot().Position or (c:IsA("BasePart") and c.Position)
                    if pos then
                        local d = (hrp.Position - pos).Magnitude
                        if d < best then best = d; target = pos end
                    end
                end

                if target then
                    if currentTween then pcall(function() currentTween:Cancel() end) end
                    local travelTime = math.clamp(best / farmSpeed, 0.05, 2.5)
                    currentTween = TweenService:Create(hrp, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {CFrame = CFrame.new(target)})
                    currentTween:Play()
                end
            end)
        else
            autoFarm:stop()
            if currentTween then pcall(function() currentTween:Cancel() end) end
        end
    end
})

-- ===== Auto Re-init =====
Player.CharacterAdded:Connect(function()
    task.wait(1)
    if roleESP.enabled then safeNotify(Rayfield, "Lost Hub", "ESP восстановлен", 1) end
    if autoFarm.enabled then safeNotify(Rayfield, "Lost Hub", "Фарм продолжен", 1) end
end)

safeNotify(Rayfield, "Успешно", "Скрипт загружен! TG/@LostHubScript", 3)
