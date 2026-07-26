setfpscap(10) -- Memaksa executor untuk nge-cap game di 10 FPS

-- ========================================================
-- [1] ANTI-KICK & AUTO-REJOIN (EARLY DETECTION)
-- ========================================================
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer

local function lariKeServerBaru()
    print("Memicu Rejoin otomatis...")
    pcall(function()
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end)
end

if GuiService:GetErrorMessage() ~= "" then
    task.wait(1)
    lariKeServerBaru()
end

GuiService.ErrorMessageChanged:Connect(function()
    task.wait(2)
    lariKeServerBaru()
end)

-- ========================================================
-- [2] GAMEPLAY LOADED & BLANK SCREEN (NO DISPLAY)
-- ========================================================
if not game:IsLoaded() then
    game.Loaded:Wait()
end

LocalPlayer.Idled:Connect(function()
    local VirtualUser = game:GetService("VirtualUser")
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new(0,0))
end)

local RunService = game:GetService("RunService")
local success, err = pcall(function()
    RunService:Set3dRenderingEnabled(false)
end)

if not success then
    if workspace.CurrentCamera then
        workspace.CurrentCamera:Destroy()
    end
    game:SetMessage("BOT MODE JALAN GAIB (NO DISPLAY ACTIVE)")
end

if setfpscap then
    setfpscap(10)
end

-- ========================================================
-- [3] CONFIG & UTILITIES
-- ========================================================
local WEBHOOK_URL = "https://discord.com/api/webhooks/1518684281009082410/lnR6K5liujJV10U0-mhxuhlZkpo-Qfmo-w-a_6jYLg2sTYU8Rg8I_wPpI1frVr-7Cu5Q"

-- PAYLOAD DIREVISI MENJADI CARROT (\000\006Carrot = 6 karakter)
local payload = buffer.fromstring("{\000\006Carrot")

-- Fungsi membuat flag file untuk trigger Shell Android
local function triggerAccountSwitch()
    print("🚀 Seed Carrot terbeli! Bikin file penanda untuk Shell Android...")
    pcall(function()
        if writefile then
            writefile("next_account.txt", "DONE")
        end
    end)
    
    task.wait(1)
    
    -- Shutdown Roblox agar proses swap profile di Android berjalan lancar
    pcall(function()
        game:Shutdown()
    end)
end

-- Fungsi kirim log ke Discord
local function sendDiscord(itemName, newAmount)
    local req = (syn and syn.request) or (http and http.request) or http_request or fluxus.request or request
    if not req then return end

    local payloadData = {
        ["embeds"] = {{
            ["title"] = "🥕 Carrot Seed Terbeli!",
            ["color"] = 16744192, -- Warna Oranye Carrot
            ["fields"] = {
                { ["name"] = "Akun", ["value"] = LocalPlayer.Name, ["inline"] = true },
                { ["name"] = "Item", ["value"] = tostring(itemName), ["inline"] = true },
                { ["name"] = "Jumlah Sekarang", ["value"] = tostring(newAmount), ["inline"] = true }
            },
            ["footer"] = { ["text"] = "Auto-Switching Account..." },
            ["timestamp"] = DateTime.now():ToIsoDate()
        }}
    }

    req({
        Url = WEBHOOK_URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = game:GetService("HttpService"):JSONEncode(payloadData)
    })
end

-- ========================================================
-- [4] THREAD SPAM AUTO-BUY
-- ========================================================
task.spawn(function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local sharedModules = ReplicatedStorage:WaitForChild("SharedModules")
    local packet = sharedModules:WaitForChild("Packet")
    local remote = packet:WaitForChild("RemoteEvent")
    
    while true do
        remote:FireServer(payload)
        remote:FireServer(payload)
        task.wait()
    end
end)

-- ========================================================
-- [5] UI INVENTORY MONITORING & DETECTOR
-- ========================================================
task.spawn(function()
    local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
    task.wait(2)

    local trackedLabels = {}

    local function getRealItemName(label)
        local parent = label.Parent
        if not parent then return "Unknown Item" end

        for _, child in pairs(parent:GetChildren()) do
            if child:IsA("TextLabel") and child ~= label then
                local txt = child.Text
                if #txt > 0 and not txt:find("Stock") and not txt:match("^x%d+$") and not txt:match("^%d+$") then
                    return txt
                end
            end
        end
        return parent.Name
    end

    local function attachListener(label)
        if label:IsA("TextLabel") and not trackedLabels[label] then
            local isShopUI = false
            local checkParent = label.Parent
            while checkParent do
                local pName = checkParent.Name:lower()
                if pName:find("shop") or pName:find("store") or pName:find("notice") then
                    isShopUI = true
                    break
                end
                checkParent = checkParent.Parent
            end

            if not isShopUI then
                if label.Text:match("x%d+") or label.Text:match("^%d+$") then
                    trackedLabels[label] = true
                    
                    local lastText = label.Text
                    label:GetPropertyChangedSignal("Text"):Connect(function()
                        local currentText = label.Text
                        if currentText ~= lastText then
                            local itemName = getRealItemName(label)
                            
                            print("🟢 Item Berhasil Terbeli:", itemName, "->", currentText)
                            
                            -- 1. Kirim Notif Discord
                            sendDiscord(itemName, currentText)
                            
                            -- 2. Tembak Sinyal Switcher & Matikan Roblox
                            task.wait(0.5)
                            triggerAccountSwitch()
                        end
                    end)
                end
            end
        end
    end

    for _, obj in pairs(playerGui:GetDescendants()) do
        attachListener(obj)
    end

    playerGui.DescendantAdded:Connect(function(obj)
        task.wait(0.1)
        attachListener(obj)
    end)
end)