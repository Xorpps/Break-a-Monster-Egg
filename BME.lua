-- SC FALL | Break a Monster Egg v2
repeat task.wait() until game:IsLoaded()
local Players, Run = game:GetService("Players"), game:GetService("RunService")
local player = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.EGG_CLOSE then pcall(env.EGG_CLOSE) end

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")
local connections, marks, skip = {}, {}, {}
local state, base, train, alive = {}, nil, nil, true
local function on(signal, fn) table.insert(connections, signal:Connect(fn)) end

local rgb = Color3.fromRGB
local OFF, ON, BG = rgb(39, 48, 115), rgb(60, 170, 90), rgb(20, 24, 50)
local function make(class, parent, y, h, text, color)
    local o = Instance.new(class, parent)
    o.Position, o.Size = UDim2.fromOffset(6, y), UDim2.new(1, -12, 0, h)
    o.BackgroundColor3, o.BorderSizePixel = color, 0
    o.Text, o.TextColor3, o.Font, o.TextSize = text, Color3.new(1, 1, 1), Enum.Font.Arcade, 13
    o.TextWrapped = true
    Instance.new("UICorner", o).CornerRadius = UDim.new(0, 8)
    return o
end
local main = Instance.new("Frame", gui)
main.Position, main.Size = UDim2.new(1, -230, 0, 30), UDim2.fromOffset(200, 280)
main.BackgroundColor3, main.Active, main.Draggable = BG, true, true
Instance.new("UICorner", main)
local title = make("TextLabel", main, 4, 24, "SC FALL | EGG v2", BG)
local mini = make("TextButton", main, 30, 22, "SEMBUNYIKAN", OFF)
local status = make("TextLabel", main, 244, 32, "Siap", BG)
local list = Instance.new("ScrollingFrame", main)
list.Position, list.Size = UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 186)
list.BackgroundTransparency, list.ScrollBarThickness, list.BorderSizePixel = 1, 3, 0
local count = 0
local function button(text, fn)
    local b = make("TextButton", list, count * 32, 28, text, OFF)
    count += 1
    list.CanvasSize = UDim2.fromOffset(0, count * 32)
    on(b.MouseButton1Click, function() fn(b) end)
    return b
end
local function toggle(key, text, fn)
    button(text .. ": OFF", function(b)
        state[key] = not state[key]
        b.Text = text .. (state[key] and ": ON" or ": OFF")
        b.BackgroundColor3 = state[key] and ON or OFF
        if fn then fn(state[key]) end
    end)
end
local function character()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root then return char, hum, root end
end

---------------- DETEKSI TELUR ----------------
-- telur dikenali dari tulisan di atasnya: "Sun Egg" + rarity
local wanted, rarities = {}, {}
local function eggs()
    local found = {}
    for _, root in ipairs({workspace, player.PlayerGui}) do
        for _, o in ipairs(root:GetDescendants()) do
            local g = o:IsA("TextLabel") and o:FindFirstAncestorWhichIsA("BillboardGui")
            local text = g and o.Text:gsub("<[^>]->", "")
            if g and g.Enabled and text:lower():find("egg%s*$") then
                local part = g.Adornee or g.Parent
                local pos
                if part and part:IsA("Attachment") then pos = part.WorldPosition
                elseif part and part:IsA("BasePart") then pos = part.Position
                elseif part and part:IsA("Model") then pos = part:GetPivot().Position end
                local rarity = "Lain"
                for _, other in ipairs(g:GetDescendants()) do
                    if other ~= o and other:IsA("TextLabel") then
                        local t = other.Text:gsub("<[^>]->", "")
                        if t:match("^%a+$") then rarity = t end
                    end
                end
                if pos and (skip[g] or 0) < os.clock()
                    and not (base and (pos - base.Position).Magnitude < 60) then
                    rarities[rarity] = true
                    if not next(wanted) or wanted[rarity] then
                        table.insert(found, {gui = g, part = part, pos = pos, name = text, rarity = rarity})
                    end
                end
            end
        end
    end
    return found
end
local function nearest()
    local _, _, root = character()
    local best, dist = nil, math.huge
    for _, e in ipairs(root and eggs() or {}) do
        local d = (e.pos - root.Position).Magnitude
        if d < dist then best, dist = e, d end
    end
    return best
end
local function pickaxe(char)
    for _, box in ipairs({char, player.Backpack}) do
        for _, t in ipairs(box:GetChildren()) do
            local n = t.Name:lower()
            if t:IsA("Tool") and (n:find("pick") or n:find("axe") or n:find("hammer")) then return t end
        end
    end
    return player.Backpack:FindFirstChildOfClass("Tool") or char:FindFirstChildOfClass("Tool")
end
-- ambil monster yang menetas di dekat telur
local function collect(position)
    local char = character()
    task.wait(0.4)
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("ProximityPrompt") and char then
            local part = o.Parent
            local p = part:IsA("Attachment") and part.WorldPosition or part:IsA("BasePart") and part.Position
            local owner = o:FindFirstAncestorWhichIsA("Model")
            if p and (p - position).Magnitude < 25 and not (owner and owner:FindFirstChildOfClass("Humanoid")
                and Players:GetPlayerFromCharacter(owner)) then
                char:PivotTo(CFrame.new(p + Vector3.new(0, 2, 0)))
                task.wait(0.2)
                if fireproximityprompt then fireproximityprompt(o) end
                task.wait(0.2)
            end
        end
    end
end

---------------- FITUR ----------------
toggle("farm", "Auto Break Egg", function(v)
    if not v then return end
    task.spawn(function()
        while state.farm and alive do
            local char, hum = character()
            local egg = char and nearest()
            if egg then
                status.Text = "Memecahkan: " .. egg.name .. " (" .. egg.rarity .. ")"
                local position, start = egg.pos, os.clock()
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {char}
                while state.farm and alive and egg.gui:IsDescendantOf(game) and egg.gui.Enabled
                    and os.clock() - start < 12 do
                    local front = position + Vector3.new(0, 0, 5)
                    local hit = workspace:Raycast(front + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), params)
                    local y = hit and hit.Position.Y + 3 or position.Y
                    front = Vector3.new(front.X, y, front.Z)
                    char:PivotTo(CFrame.lookAt(front, Vector3.new(position.X, y, position.Z)))
                    local tool = pickaxe(char)
                    if tool then
                        if tool.Parent ~= char then hum:EquipTool(tool) end
                        tool:Activate()
                    end
                    task.wait(0.2)
                end
                if state.collect then collect(position) end
                if state.back and base then char:PivotTo(base) task.wait(0.5) end
                skip[egg.gui] = os.clock() + 20
            else
                status.Text = "Telur tidak ditemukan"
                task.wait(2)
            end
            task.wait(0.1)
        end
    end)
end)
local picker = Instance.new("ScrollingFrame", main)
picker.Position, picker.Size = UDim2.fromOffset(-126, 56), UDim2.fromOffset(120, 186)
picker.BackgroundColor3, picker.Visible, picker.ScrollBarThickness = BG, false, 3
button("Pilih Rarity Telur", function()
    picker.Visible = not picker.Visible
    if not picker.Visible then return end
    eggs()
    picker:ClearAllChildren()
    local n = 0
    for name in pairs(rarities) do
        local b = make("TextButton", picker, 4 + n * 30, 26, name, wanted[name] and ON or OFF)
        n += 1
        b.MouseButton1Click:Connect(function()
            wanted[name] = not wanted[name] or nil
            b.BackgroundColor3 = wanted[name] and ON or OFF
        end)
    end
    picker.CanvasSize = UDim2.fromOffset(0, n * 30 + 8)
    status.Text = n == 0 and "Dekati area telur dulu" or "Kosong = semua rarity"
end)
toggle("collect", "Auto Ambil Monster")
toggle("back", "Auto Pulang ke Base")
button("Set Base di sini", function()
    local _, _, root = character()
    if root then base = root.CFrame status.Text = "Base disimpan" end
end)
button("Set Treadmill di sini", function()
    local _, _, root = character()
    if root then train = root.CFrame status.Text = "Treadmill disimpan" end
end)
toggle("train", "Auto Train Speed", function(v)
    if not v then return end
    if not train then status.Text = "Set Treadmill dulu" return end
    task.spawn(function()
        while state.train and alive do
            local char, hum = character()
            if char and not state.farm then
                if (char:GetPivot().Position - train.Position).Magnitude > 6 then char:PivotTo(train) end
                hum:Move(train.LookVector)
            end
            task.wait()
        end
    end)
end)
button("Teleport ke Base", function()
    local char = character()
    if char and base then char:PivotTo(base) end
end)
toggle("speed", "Speed 80")
toggle("noclip", "NoClip")
toggle("esp", "ESP Telur", function(v)
    for _, h in ipairs(marks) do h:Destroy() end
    marks = {}
    if not v then return end
    for i, egg in ipairs(eggs()) do
        if i > 30 then break end
        local h = Instance.new("Highlight", gui)
        h.Adornee = egg.part:FindFirstAncestorWhichIsA("Model") or egg.part
        h.FillColor = rgb(255, 220, 0)
        table.insert(marks, h)
    end
end)
toggle("afk", "Anti AFK")
on(player.Idled, function()
    if not state.afk then return end
    pcall(function()
        local v = game:GetService("VirtualUser")
        v:CaptureController()
        v:ClickButton2(Vector2.new())
    end)
end)
button("Salin data telur", function()
    local _, _, root = character()
    if not (root and setclipboard) then status.Text = "Tidak bisa menyalin" return end
    local out = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if (o:IsA("Model") or o:IsA("ProximityPrompt")) and #out < 150 then
            local p = o:IsA("Model") and o:GetPivot().Position or (o.Parent:IsA("BasePart") and o.Parent.Position)
            if p and (p - root.Position).Magnitude < 30 then table.insert(out, o.ClassName .. " " .. o:GetFullName()) end
        end
    end
    setclipboard(table.concat(out, "\n"))
    status.Text = "Tersalin " .. #out .. " baris"
end)
on(Run.Stepped, function()
    local char, hum = character()
    if not hum then return end
    if state.speed then hum.WalkSpeed = 80 end
    if state.noclip then
        for _, o in ipairs(char:GetDescendants()) do
            if o:IsA("BasePart") then o.CanCollide = false end
        end
    end
end)

---------------- TUTUP ----------------
local logo = make("TextButton", gui, 90, 40, "EGG", ON)
logo.Size, logo.Visible, logo.Draggable = UDim2.fromOffset(46, 40), false, true
on(mini.MouseButton1Click, function() main.Visible, logo.Visible = false, true end)
on(logo.MouseButton1Click, function() main.Visible, logo.Visible = true, false end)
local close = make("TextButton", list, count * 32, 28, "TUTUP SCRIPT", rgb(180, 50, 60))
list.CanvasSize = UDim2.fromOffset(0, (count + 1) * 32)
local function shutdown()
    alive, state = false, {}
    for _, c in ipairs(connections) do c:Disconnect() end
    gui:Destroy()
end
env.EGG_CLOSE = shutdown
local sure = false
on(close.MouseButton1Click, function()
    if sure then return shutdown() end
    sure, close.Text = true, "TEKAN LAGI UNTUK TUTUP"
    task.delay(3, function() sure, close.Text = false, "TUTUP SCRIPT" end)
end)
