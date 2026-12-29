-- SC FALL | Break a Monster Egg v4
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
local title = make("TextLabel", main, 4, 24, "SC FALL | EGG v4", BG)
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

---------------- DETEKSI ----------------
local Http = game:GetService("HttpService")
local ORDER = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Ancient", "Secret",
    "Divine", "Celestial"}
local COLOR = {Common = rgb(220, 220, 220), Uncommon = rgb(70, 220, 90), Rare = rgb(50, 140, 255),
    Epic = rgb(175, 80, 255), Legendary = rgb(255, 160, 20), Mythic = rgb(255, 50, 60),
    Ancient = rgb(150, 95, 45), Secret = rgb(20, 20, 20), Divine = rgb(255, 225, 40),
    Celestial = rgb(90, 240, 255)}
local eggPick, petPick, minIncome = {}, {}, 0
local zones = {}
pcall(function() zones = Http:JSONDecode(readfile("scfall_zona.json")) end)
local UNIT = {k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qd = 1e15, qn = 1e18, sx = 1e21, sp = 1e24}
local function number(text)
    local n, u = text:gsub(",", ""):lower():match("([%d%.]+)%s*(%a*)")
    return n and tonumber(n) and tonumber(n) * (UNIT[u] or 1) or 0
end
local function positionOf(part)
    if not part then return nil end
    if part:IsA("Attachment") then return part.WorldPosition end
    if part:IsA("BasePart") then return part.Position end
    if part:IsA("Model") then return part:GetPivot().Position end
end
-- baca semua papan nama di atas telur dan hewan
local function scan()
    local eggList, pets = {}, {}
    for _, root in ipairs({workspace, player.PlayerGui}) do
        for _, g in ipairs(root:GetDescendants()) do
            if g:IsA("BillboardGui") and g.Enabled then
                local rarity, name, income, isEgg
                for _, o in ipairs(g:GetDescendants()) do
                    if o:IsA("TextLabel") and o.Visible then
                        local t = o.Text:gsub("<[^>]->", ""):gsub("^%s+", ""):gsub("%s+$", "")
                        if COLOR[t] then rarity = t
                        elseif t:find("/s") then income = number(t)
                        elseif t:lower():find("egg$") then name, isEgg = t, true
                        elseif t:match("^%a") then name = name or t end
                    end
                end
                local part = g.Adornee or g.Parent
                local pos = rarity and positionOf(part)
                if pos then
                    local item = {gui = g, part = part, pos = pos, rarity = rarity,
                        name = name or "?", income = income or 0}
                    table.insert(isEgg and eggList or pets, item)
                end
            end
        end
    end
    return eggList, pets
end
local function ofPlayer(o)
    local m = o:FindFirstAncestorWhichIsA("Model")
    while m do
        if Players:GetPlayerFromCharacter(m) then return true end
        m = m:FindFirstAncestorWhichIsA("Model")
    end
    return false
end
local function nearBase(pos, radius)
    return base and (pos - base.Position).Magnitude < radius
end
local function remember(eggList)
    local new = false
    for _, e in ipairs(eggList) do
        if not zones[e.rarity] and not nearBase(e.pos, 130) then
            zones[e.rarity], new = {e.pos.X, e.pos.Y, e.pos.Z}, true
        end
    end
    if new then pcall(function() writefile("scfall_zona.json", Http:JSONEncode(zones)) end) end
end
-- target: telur, atau hewan di zona telur (bukan di base pemain)
local function target(kind)
    local _, _, root = character()
    if not root then return nil end
    local eggList, pets = scan()
    remember(eggList)
    local picked = kind == "egg" and eggPick or petPick
    local best, dist = nil, math.huge
    for _, e in ipairs(kind == "egg" and eggList or pets) do
        local ok = (not next(picked) or picked[e.rarity]) and (skip[e.gui] or 0) < os.clock()
            and not nearBase(e.pos, 130) and not ofPlayer(e.part)
        if ok and kind == "pet" then
            ok = e.income >= minIncome
            local inZone = false
            for _, egg in ipairs(eggList) do
                if not nearBase(egg.pos, 130) and (egg.pos - e.pos).Magnitude < 100 then inZone = true break end
            end
            ok = ok and inZone
        end
        local d = (e.pos - root.Position).Magnitude
        if ok and d < dist then best, dist = e, d end
    end
    return best
end
local flySpeed = 250
local function glide(goal)
    local char, hum, root = character()
    if not char then return end
    local limit = os.clock() + 25
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {char}
    params.RespectCanCollide = true
    while alive and root.Parent and os.clock() < limit and (state.farm or state.steal) do
        local delta = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
        if delta.Magnitude < 1.5 then break end
        local dt = Run.Heartbeat:Wait()
        local nextPos = root.Position + delta.Unit * math.min(delta.Magnitude, flySpeed * dt)
        local hit = workspace:Raycast(nextPos + Vector3.new(0, 8, 0), Vector3.new(0, -60, 0), params)
        local y = root.Position.Y
        if hit then
            local ground = hit.Position.Y + hum.HipHeight + root.Size.Y / 2 + 0.5
            y += math.clamp(ground - y, -4, 4)
        end
        local here = Vector3.new(nextPos.X, y, nextPos.Z)
        char:PivotTo(CFrame.lookAt(here, here + delta.Unit))
        for _, o in ipairs(char:GetDescendants()) do
            if o:IsA("BasePart") then o.CanCollide = false end
        end
        root.AssemblyLinearVelocity = Vector3.zero
    end
    root.AssemblyLinearVelocity = Vector3.zero
end
local function hold(position, offset)
    glide(position + Vector3.new(0, 0, offset or 5))
    local _, _, root = character()
    if root then
        root.CFrame = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
    end
end
-- ke zona rarity pilihan; maju terus kalau zonanya belum pernah dilihat
local advance = 0
local function travel(picked)
    local char = character()
    if not char then return end
    for _, name in ipairs(ORDER) do
        local z = picked[name] and zones[name]
        if z then
            status.Text = "Ke zona " .. name
            hold(Vector3.new(z[1], z[2], z[3]))
            task.wait(1)
            return
        end
    end
    local far
    for _, z in pairs(zones) do
        local v = Vector3.new(z[1], z[2], z[3])
        if base and (not far or (v - base.Position).Magnitude > (far - base.Position).Magnitude) then far = v end
    end
    if not (base and far) then status.Text = "Set Base, lalu jalan ke zona 1" task.wait(2) return end
    local direction = (Vector3.new(far.X, 0, far.Z) - Vector3.new(base.Position.X, 0, base.Position.Z)).Unit
    advance = advance % 25 + 1
    status.Text = "Mencari zona..."
    glide(base.Position + direction * (advance * 150))
    task.wait(0.5)
end
local function pickaxe(char)
    for _, box in ipairs({char, player.Backpack}) do
        for _, t in ipairs(box:GetChildren()) do
            local n = t.Name:lower()
            if t:IsA("Tool") and (n:find("axe") or n:find("pick") or n:find("kapak")) then return t end
        end
    end
    -- jangan pakai pentungan di slot 2
    for _, t in ipairs(player.Backpack:GetChildren()) do
        local n = t.Name:lower()
        if t:IsA("Tool") and not (n:find("bat") or n:find("club") or n:find("mace") or n:find(" kg")) then return t end
    end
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
local picker = Instance.new("ScrollingFrame", main)
picker.Position, picker.Size = UDim2.fromOffset(-136, 56), UDim2.fromOffset(130, 186)
picker.BackgroundColor3, picker.Visible, picker.ScrollBarThickness = BG, false, 3
picker.CanvasSize = UDim2.fromOffset(0, #ORDER * 30 + 8)
local open
local function chooser(text, picked)
    button(text, function()
        picker.Visible = not (picker.Visible and open == picked)
        open = picked
        picker:ClearAllChildren()
        for i, name in ipairs(ORDER) do
            local b = make("TextButton", picker, 4 + (i - 1) * 30, 26, i .. ". " .. name, picked[name] and ON or OFF)
            b.TextColor3, b.TextStrokeTransparency = COLOR[name], 0
            b.MouseButton1Click:Connect(function()
                picked[name] = not picked[name] or nil
                b.BackgroundColor3 = picked[name] and ON or OFF
            end)
        end
    end)
end
local function goBase(char)
    if base then char:PivotTo(base) task.wait(0.6) else status.Text = "Set Base dulu" end
end

local speedInput = make("TextBox", list, count * 32, 28, "", OFF)
count += 1
speedInput.PlaceholderText, speedInput.ClearTextOnFocus = "Kecepatan luncur (250)", false
on(speedInput.FocusLost, function()
    flySpeed = math.clamp(tonumber(speedInput.Text) or flySpeed, 30, 1000)
    speedInput.Text = "Kecepatan: " .. flySpeed
end)
chooser("Zona / Rarity Telur", eggPick)
toggle("farm", "Auto Break Egg", function(v)
    if not v then return end
    task.spawn(function()
        while state.farm and alive do
            local char, hum = character()
            local egg = char and not state.steal and target("egg")
            if egg then
                status.Text = "Memecahkan: " .. egg.name .. " (" .. egg.rarity .. ")"
                local start = os.clock()
                while state.farm and alive and egg.gui:IsDescendantOf(game) and egg.gui.Enabled
                    and os.clock() - start < 12 do
                    hold(egg.pos)
                    local tool = pickaxe(char)
                    if tool then
                        if tool.Parent ~= char then hum:EquipTool(tool) end
                        tool:Activate()
                    end
                    task.wait(0.2)
                end
                skip[egg.gui] = os.clock() + 20
            elseif char and not state.steal then
                travel(eggPick)
            end
            task.wait(0.2)
        end
    end)
end)

chooser("Rarity Hewan (Steal)", petPick)
local income = make("TextBox", list, count * 32, 28, "", OFF)
count += 1
income.PlaceholderText, income.ClearTextOnFocus = "Min income, mis. 5M (opsional)", false
on(income.FocusLost, function() minIncome = number(income.Text) end)
toggle("steal", "Auto Steal Animal", function(v)
    if not v then return end
    task.spawn(function()
        while state.steal and alive do
            local char = character()
            local pet = char and target("pet")
            if pet then
                status.Text = "Ambil: " .. pet.name .. " (" .. pet.rarity .. ")"
                hold(pet.pos, 0)
                local untilTime = os.clock() + 2.5
                while state.steal and alive and pet.gui:IsDescendantOf(game) and os.clock() < untilTime do
                    local _, _, root = character()
                    local model = pet.part:FindFirstAncestorWhichIsA("Model")
                    -- cara 1: sentuh hewannya
                    if root and model and firetouchinterest then
                        for _, o in ipairs(model:GetDescendants()) do
                            if o:IsA("TouchTransmitter") and o.Parent:IsA("BasePart") then
                                firetouchinterest(root, o.Parent, 0)
                                firetouchinterest(root, o.Parent, 1)
                            end
                        end
                    end
                    -- cara 2: tombol di dekat hewan
                    for _, o in ipairs(workspace:GetDescendants()) do
                        if o:IsA("ProximityPrompt") and not ofPlayer(o) then
                            local pos = positionOf(o.Parent)
                            if pos and (pos - pet.pos).Magnitude < 14 and fireproximityprompt then
                                fireproximityprompt(o)
                            end
                        end
                    end
                    task.wait(0.3)
                end
                skip[pet.gui] = os.clock() + 30
                goBase(char)
            elseif char then
                travel(petPick)
            end
            task.wait(0.2)
        end
    end)
end)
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
local function drawEsp()
    for _, h in ipairs(marks) do h:Destroy() end
    marks = {}
    if not state.esp then return end
    local eggList = scan()
    for i, e in ipairs(eggList) do
        if i > 30 then break end
        if not next(eggPick) or eggPick[e.rarity] then
            local h = Instance.new("Highlight", gui)
            h.Adornee = e.part:FindFirstAncestorWhichIsA("Model") or e.part
            h.FillColor, h.OutlineColor = COLOR[e.rarity], COLOR[e.rarity]
            local tag = Instance.new("BillboardGui", gui)
            tag.Name, tag.Adornee, tag.AlwaysOnTop = "ScTag", e.part, true
            tag.Size, tag.StudsOffset = UDim2.fromOffset(170, 18), Vector3.new(0, 4, 0)
            local t = make("TextLabel", tag, 0, 18, e.name .. " | " .. e.rarity, BG)
            t.TextColor3, t.BackgroundTransparency, t.TextStrokeTransparency = COLOR[e.rarity], 1, 0
            table.insert(marks, h)
            table.insert(marks, tag)
        end
    end
end
toggle("esp", "ESP Telur", function()
    drawEsp()
end)
task.spawn(function()
    while alive do
        task.wait(3)
        if state.esp and alive then drawEsp() end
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
button("Salin data game", function()
    local _, _, root = character()
    if not (root and setclipboard) then status.Text = "Tidak bisa menyalin" return end
    local out = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if (o:IsA("Model") or o:IsA("ProximityPrompt")) and #out < 150 then
            local p = o:IsA("Model") and o:GetPivot().Position or (o.Parent:IsA("BasePart") and o.Parent.Position)
            if p and (p - root.Position).Magnitude < 30 then table.insert(out, o.ClassName .. " " .. o:GetFullName()) end
        end
    end
    local eggList, pets = scan()
    for _, e in ipairs(pets) do
        if #out < 220 then
            table.insert(out, "PET " .. e.name .. " | " .. e.rarity .. " | " .. e.income .. " | " .. e.part:GetFullName())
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
