setfpscap(10)

-- ========================================================
-- [1] INSTANT SPAM AUTOBUY (LANGSUNG TEMBAK DI LAYAR LOADING)
-- ========================================================
local args = {
    buffer.fromstring("\133\000\006Bamboo")
}

-- Thread nembak remote secara brutal dari detik ke-0 (tanpa nunggu game loaded)
task.spawn(function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local remote = nil
    
    print("🔥 MEMULAI DETEKSI & SPAM AUTOBUY SEJC DETIK 0...")
    
    while true do
        -- Jika remote belum ketemu, cari secara instan tanpa WaitForChild
        if not remote then
            pcall(function()
                remote = ReplicatedStorage.SharedModules.Packet.RemoteEvent
            end)
        end
        
        -- Begitu remote ketemu di memory, LANGSUNG TEMBAK!
        if remote then
            remote:FireServer(unpack(args))
            remote:FireServer(unpack(args))
        end
        
        task.wait()
    end
end)

-- ========================================================
-- [2] ANTI-KICK & REJOIN KICK DETECTOR
-- ========================================================
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer

local function lariKeServerBaru()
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
-- [3] SHUTDOWN & SWITCH ACCOUNT TRIGGER
-- ========================================================
local HttpService = game:GetService("HttpService")
local WEBHOOK_URL = "https://discord.com/api/webhooks/1518684281009082410/lnR6K5liujJV10U0-mhxuhlZkpo-Qfmo-w-a_6jYLg2sTYU8Rg8I_wPpI1frVr-7Cu5Q"

local function triggerAccountSwitch()
    print("🚀 Seed terbeli! Kirim sinyal ganti akun ke Termux...")
    
    -- Tulis penanda sinyal
    pcall(function()
        if writefile then
            writefile("next_account.txt", "DONE")
            writefile("../next_account.txt", "DONE")
        end
    end)
    
    task.wait(1)
    
    -- Paksa keluar/shutdown game
    pcall(function()
        game:Shutdown()
    end)
    pcall(function()
        os.exit()
    end)
end

local function sendDiscord(itemName, newAmount)
    local req = (syn and syn.request) or (http and http.request) or http_request or fluxus.request or request
    if not req then return end

    local payloadData = {
        ["embeds"] = {{
            ["title"] = "🌱 Item / Seed Bertambah!",
            ["color"] = 65280,
            ["fields"] = {
                { ["name"] = "Akun", ["value"] = LocalPlayer.Name, ["inline"] = true },
                { ["name"] = "Item", ["value"] = tostring(itemName), ["inline"] = true },
                { ["name"] = "Jumlah Sekarang", ["value"] = tostring(newAmount), ["inline"] = true }
            },
            ["timestamp"] = DateTime.now():ToIsoDate()
        }}
    }

    req({
        Url = WEBHOOK_URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode(payloadData)
    })
end

-- ========================================================
-- [4] MONITORING UI & BLANK SCREEN (BERJALAN SETELAH LOAD)
-- ========================================================
task.spawn(function()
    -- Matikan Render 3D biar HP tetep dingin
    local RunService = game:GetService("RunService")
    pcall(function()
        RunService:Set3dRenderingEnabled(false)
    end)

    local playerGui = LocalPlayer:WaitForChild("PlayerGui", 15)
    if not playerGui then return end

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
                            
                            print("🟢 Seed Terbeli! Item Berubah:", itemName, "->", currentText)
                            
                            sendDiscord(itemName, currentText)
                            task.wait(0.5)
                            triggerAccountSwitch()
                            
                            lastText = currentText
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
