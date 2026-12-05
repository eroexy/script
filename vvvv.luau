
local UI = {}
local F = {}
local S = {
    users = game:GetService("Players"),
    rep = game:GetService("ReplicatedStorage"),
    rs = game:GetService("RunService"),
    mp = game:GetService("MarketplaceService"),
    context = game:GetService("ContextActionService"),
    tw = game:GetService("TweenService"),
}
local R = {
    sno = S.rep.GrabEvents.SetNetworkOwner,
    cgl = S.rep.GrabEvents.CreateGrabLine,
    egl = S.rep.GrabEvents.ExtendGrabLine,
    dgl = S.rep.GrabEvents.DestroyGrabLine,
    ege = S.rep.GrabEvents.EndGrabEarly,

    SpawnToy = S.rep.MenuToys.SpawnToyRemoteFunction,
    DestroyToy = S.rep.MenuToys.DestroyToy,
    Look = S.rep.CharacterEvents.Look,

    Struggle = S.rep.CharacterEvents.Struggle,
    Ragdoll = S.rep.CharacterEvents.RagdollRemote,
    Stick = S.rep.PlayerEvents.StickyPartEvent,
}
local U1 = {}
local U2 = {}

U1.Player = S.users.LocalPlayer
U1.LocalID = U1.Player.UserId
U1.Camera = workspace.CurrentCamera
U1.PFP = S.users:GetUserThumbnailAsync(U1.LocalID, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size420x420)
U1.inv = workspace:FindFirstChild(U1.Player.Name.."SpawnedInToys")
U1.CanSpawn = U1.Player:WaitForChild("CanSpawnToy")
U1.Held = U1.Player:WaitForChild("IsHeld")
U1.InPlot = U1.Player:WaitForChild("InPlot")
U1.InOwnedPlot = U1.Player:WaitForChild("InOwnedPlot")

U1.OldCollisions = {}
U1.NoclipConn = nil

U1.LimbOffsets = {
    Head = CFrame.new(0, 1.5, 0),
    ["Left Arm"] = CFrame.new(-1.5, 0, 0),
    ["Right Arm"] = CFrame.new(1.5, 0, 0),
    ["Left Leg"] = CFrame.new(-0.5, -2, 0),
    ["Right Leg"] = CFrame.new(0.5, -2, 0),
    Torso = CFrame.new(),
}

U2.Train = workspace:WaitForChild("Map"):WaitForChild("AlwaysHereTweenedObjects"):WaitForChild("Train")

UI.Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/eroexy/script/refs/heads/main/Kortonic.luau"))()
UI.Window = UI.Lib:CreateWindow({
    Title = "Fling Things And People",
    HubIcon = 82795327169782,
    WindowSize = UDim2.fromOffset(700, 575),
    WindowTransparency = 0,
    UserMembership = getgenv().FluffyKittens and "Premium" or "Free",
    Compact = true,
    ToggleKey = Enum.KeyCode.M
})

-- UI Functions --

UI.Notif = function(Title, Desc, Time)
    UI.Window:Notify({
        Title = Title,
        Description = Desc,
        Icon = 82795327169782,
        BigIcon = false,
        Time = Time,
        SoundId = 131390520971848,
    })
end

-- Functions --

UI.Active = {}
F.Tween = function(instance, properties, duration)
    if UI.Active[instance] then
        UI.Active[instance]:Cancel()
    end

    local tween = S.tw:Create(
        instance,
        TweenInfo.new(duration or 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    )

    UI.Active[instance] = tween

    tween.Completed:Once(function()
        if UI.Active[instance] == tween then
            UI.Active[instance] = nil
        end
    end)

    tween:Play()
    return tween
end

function F.GetCharacter()
    local c = U1.Player.Character
    if not c then return end
    local root = c:FindFirstChild("realHrp") or c:FindFirstChild("HumanoidRootPart")
    return c, root, c:FindFirstChild("Humanoid")
end

U1.WeldLimb = {Head = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, Torso = true}
function F.LockChar(char)
    if not char then return end
    local hrp = char:WaitForChild("HumanoidRootPart", 3)
    if not hrp then return end
    if hrp:FindFirstChild("Left Leg") then return end
    for _, limb in ipairs(char:GetChildren()) do
        if U1.WeldLimb[limb.Name] then
            local Motor = Instance.new("Motor6D")
            Motor.Name = limb.Name
            Motor.Part0 = hrp
            Motor.Part1 = limb
            Motor.Parent = hrp
            if limb.Name == "Head" then
                Motor.C1 = CFrame.new(0, -1.5, 0)
            elseif limb.Name == "Left Arm" then
                Motor.C1 = CFrame.new(1.5, 0, 0)
            elseif limb.Name == "Right Arm" then
                Motor.C1 = CFrame.new(-1.5, 0, 0)
            elseif limb.Name == "Right Leg" then
                Motor.C1 = CFrame.new(-0.5, 2, 0)
            elseif limb.Name == "Left Leg" then
                Motor.C1 = CFrame.new(0.5, 2, 0)
            end
        end
    end
end

function F.UnlockChar(char)
    for _, weld in ipairs(char:GetDescendants()) do
        if weld:IsA("Motor6D") and U1.WeldLimb[weld.Name] then
            weld:Destroy()
        end
    end
end

function F.DoesOwn(Model)
    for _, Part in ipairs(Model:GetDescendants()) do
        if Part:IsA("BasePart") and isnetworkowner(Part) then
            return true
        end
    end

    return false
end

function F.HasPartOwner(Model)
    for _, Part in ipairs(Model:GetDescendants()) do
        if Part:IsA("BasePart") and Part:FindFirstChild("PartOwner") then
            return true
        end
    end

    return false
end

function F.GetTarget()
    -- if not lib.IsMobile and mouse then
    --     return mouse.Target
    -- end

    local camera = U1.Camera
    if not camera then return nil end

    local viewport = camera.ViewportSize
    local ray = camera:ViewportPointToRay(
        viewport.X / 2,
        viewport.Y / 2
    )

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude

    local character = U1.Player.Character
    if character then
        params.FilterDescendantsInstances = {character}
    end

    local result = workspace:Raycast(
        ray.Origin,
        ray.Direction * 1000,
        params
    )

    return result and result.Instance
end

function F.StartNoclip()
    if U1.NoclipConn then
        U1.NoclipConn:Disconnect()
        U1.NoclipConn = nil
        for part, collision in pairs(U1.OldCollisions or {}) do
            if part.Parent then
                part.CanCollide = collision
            end
        end
        table.clear(U1.OldCollisions)
        return
    end
    U1.OldCollisions = {}
    U1.NoclipConn = S.rs.RenderStepped:Connect(function()
        local char = U1.Player.Character
        if not char then return end
        for _, x in ipairs(char:GetDescendants()) do
            if x:IsA("BasePart") then
                x.CanCollide = false
            end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        local car = seat and seat.Parent
        if car then
            for _, x in ipairs(car:GetDescendants()) do
                if x:IsA("BasePart") then
                    if U1.OldCollisions[x] == nil then
                        U1.OldCollisions[x] = x.CanCollide
                    end
                    x.CanCollide = false
                end
            end
        end
    end)
end

function F.StopNoclip()
    if U1.NoclipConn then
        U1.NoclipConn:Disconnect()
        U1.NoclipConn = nil
    end
    for part, collision in pairs(U1.OldCollisions or {}) do
        if part.Parent then
            part.CanCollide = collision
        end
    end
    table.clear(U1.OldCollisions or {})
end

function F.IsRagdolled(char)
    return char.Humanoid.Ragdolled.Value
end

function F.FloatMe(hrp)
    if not hrp then return end
    if hrp:FindFirstChild("FloatGyro") then return end

    local gyro = Instance.new("BodyGyro")
    gyro.Name = "FloatGyro"
    gyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    gyro.P = 10000
    gyro.D = 1000
    gyro.CFrame = hrp.CFrame
    gyro.Parent = hrp

    local bv = Instance.new("BodyVelocity")
    bv.Name = "FloatVelocity"
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
end

function F.UnfloatMe(hrp)
    if not hrp then return end
    local gyro = hrp:FindFirstChild("FloatGyro")
    local bv = hrp:FindFirstChild("FloatVelocity")
    if gyro then gyro:Destroy() end
    if bv then bv:Destroy() end
end

function F.SnoPart(part, originCF)
    local char = U1.Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not part or not part:IsA("BasePart") then return end

    local origin = (originCF or hrp.CFrame) * CFrame.new(0, 1.593, 0)
    local dist = (origin.Position - part.Position).Magnitude

    R.egl:FireServer(math.clamp(dist, 0.5, 30))
    R.sno:FireServer(part, CFrame.lookAt(origin.Position, part.Position))
end

function F.IsPartOwner(part)
    if not (part and part:IsA("BasePart")) then return false end
    local po = part:FindFirstChild("PartOwner")
    if po and po.Value == U1.Player.Name then return true end
    local head = part.Name == "HumanoidRootPart" and part.Parent and part.Parent:FindFirstChild("Head") or nil
    po = head and head:FindFirstChild("PartOwner") or nil
    return po ~= nil and po.Value == U1.Player.Name
end

function F.FindNicePart(model)
    if not (model and model:IsA("Model")) then return end
    local fallback
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") and p.CanQuery and not p.Anchored and p.Name ~= "Button" then
            fallback = fallback or p
            if (p.AssemblyRootPart or p) == p then return p end
        end
    end
    return fallback
end

function F.SpawnToy(name, cf)
    local _, root = F.GetCharacter()
    if not root then return end
    local folder = workspace:FindFirstChild(U1.Player.Name .. "SpawnedInToys")
    local found, conn
    conn = folder and folder.ChildAdded:Connect(function(c)
        if c.Name == name then found = c end
    end)
    local pos = CFrame.new((cf or root.CFrame + Vector3.new(0, 15, 0)).Position) + Vector3.new(0, 0, 20)
    local rot = workspace:FindFirstChild("RotateOrientPart") and workspace.RotateOrientPart.Rotation or Vector3.zero
    task.spawn(function() R.SpawnToy:InvokeServer(name, pos, rot) end)
    local t = tick()
    while not found and tick() - t < 1.3 do S.rs.Heartbeat:Wait() end
    if conn then conn:Disconnect() end
    if found then U2.AntiGrabGucci.State.Reserved[found] = true end
    return found
end

function F.Sno(part, timeout)
    local char, root, hum = F.GetCharacter()
    if not (char and root and hum and hum.Health > 0 and part and part.Parent) then return false end
    if F.IsPartOwner(part) then return true end
    local far = (root.Position - part.Position).Magnitude >= 31
    local saved, hold, conn = root.CFrame, root.CFrame, nil
    if far then
        S.rs:BindToRenderStep("GucciClient", Enum.RenderPriority.Camera.Value - 1, function()
            root.CFrame = saved
        end)
        conn = S.rs.Heartbeat:Connect(function()
            saved = root.CFrame
            root.CFrame = hold
        end)
    end
    local t = tick()
    while U2.AntiGrabGucci.Config.Enabled and part.Parent and not F.IsPartOwner(part) and hum.Health > 0 and tick() - t < (timeout or 0.65) do
        if far then hold = CFrame.new(part.Position - Vector3.new(0, 22, 0)) end
        S.rs.Heartbeat:Wait()
        local _, r, h = F.GetCharacter()
        if r and h and h.Health > 0 and part.Parent then
            local origin = r.CFrame * CFrame.new(0, 1.593, 0)
            R.sno:FireServer(part, CFrame.new(origin.Position, part.Position))
        end
    end
    if far then
        S.rs:UnbindFromRenderStep("GucciClient")
        if conn then conn:Disconnect() end
        root.CFrame = saved
    end
    return F.IsPartOwner(part)
end

F.ResetVelocity = function(part)
    if not (part and part:IsA("BasePart")) then return end
    part.AssemblyAngularVelocity = Vector3.zero
    part.AssemblyLinearVelocity = Vector3.zero
end

F.ToggleCollisions = function(character, canCollide, light)
    local physics = light and PhysicalProperties.new(0.01, 0.01, 0.01, 0.01, 0.01) or nil
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("BasePart") then
            if canCollide and (child.Name == "Torso" or child.Name == "Head") then
                child.CanCollide = true
            elseif not canCollide then
                child.CanCollide = false
                local limb = child:FindFirstChild("RagdollLimbPart")
                if limb and limb.CanCollide then limb.CanCollide = false end
            end
            if child.Name ~= "HumanoidRootPart" and child.CustomPhysicalProperties ~= physics then
                child.CustomPhysicalProperties = physics
            end
        end
    end
end

F.RepositionLimbs = function(character, resetVel)
    local root = character:FindFirstChild("HumanoidRootPart")
    local torso = character:FindFirstChild("Torso")
    if not (root and torso) then return end
    local neck = torso:FindFirstChild("Neck")
    if neck and neck.Enabled then return end
    local look = root.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.001 then return end
    local base = CFrame.lookAt(root.Position, root.Position + flat.Unit)
    for name, offset in pairs(U1.LimbOffsets) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then
            part.CFrame = base * offset
            if resetVel then F.ResetVelocity(part) end
        end
    end
end

function F.MakeInvisible(d)
    if d:IsA("BasePart") then
        d.Transparency = 1
        d.CanCollide = false
    elseif d:IsA("Decal") or d:IsA("Texture") then
        d.Transparency = 1
    elseif d.Name == "ItemSpawnSound" then
        d:Destroy()
    end
end

U2.Ghost = {
    Root = nil,
    Head = nil,
    RealRoot = nil,
    RealHead = nil,
    Target = nil,
    Faked = false,
    Conn = nil,
    Bound = false,
    Count = 0,
    Bind = "KortonicGhost",
}

local function GhostRestore(G)
    if not G.Faked then return end

    local Root, Head = G.Root, G.Head

    if Root and Root.Parent and G.RealRoot then
        Root.CFrame = G.RealRoot
    end
    if Head and Head.Parent and G.RealHead then
        Head.CFrame = G.RealHead
    end

    G.Faked = false
end

function F.GhostStop(Force)
    local G = U2.Ghost

    if Force then
        G.Count = 0
    else
        G.Count = math.max(0, G.Count - 1)
    end

    if G.Count > 0 then return end

    if G.Conn then
        G.Conn:Disconnect()
        G.Conn = nil
    end

    GhostRestore(G)

    if G.Bound then
        S.rs:UnbindFromRenderStep(G.Bind)
        G.Bound = false
    end

    G.Root, G.Head = nil, nil
    G.RealRoot, G.RealHead = nil, nil
    G.Target = nil
    G.Faked = false
end

function F.GhostStart(Root)
    if not Root or not Root:IsA("BasePart") then return end

    local G = U2.Ghost

    if G.Count > 0 then
        G.Count += 1
        return
    end

    G.Count = 1
    G.Root = Root
    G.Head = Root.Parent and Root.Parent:FindFirstChild("Head")
    G.Faked = false
    G.Bound = true

    S.rs:BindToRenderStep(G.Bind, Enum.RenderPriority.Camera.Value - 1, function()
        GhostRestore(G)
    end)

    G.Conn = S.rs.Heartbeat:Connect(function()
        local R = G.Root

        if not R or not R.Parent then
            F.GhostStop(true)
            return
        end

        local Target = G.Target
        if typeof(Target) ~= "CFrame" then return end

        G.RealRoot = R.CFrame
        if G.Head and G.Head.Parent then
            G.RealHead = G.Head.CFrame
        end

        R.CFrame = Target
        if G.Head and G.Head.Parent then
            G.Head.CFrame = Target
        end

        G.Faked = true
    end)
end

-- Tabs --
UI.Tab = {}

UI.Tab.Home = UI.Window:AddTab({ Text = "Home", Icon = "house", })
UI.Tab.Player = UI.Window:AddTab({ Text = "User", Icon = "user", })
UI.Tab.Grab = UI.Window:AddTab({ Text = "Grab", Icon = "hand", })
UI.Tab.Def = UI.Window:AddTab({ Text = "Defense", Icon = "shield", })
UI.Tab.Vis = UI.Window:AddTab({ Text = "Visual", Icon = "eye", })
UI.Tab.Key = UI.Window:AddTab({ Text = "Keybinds", Icon = "keyboard", })

-- Home --
UI.Home = {}

UI.Home.LocalPlayer = UI.Tab.Home:AddGroupBox({Text = "Local Player", Icon = "user", Side = "Left"})
UI.Home.Game = UI.Tab.Home:AddGroupBox({Text = "Game", Icon = "gamepad-2", Side = "Right"})

-- Portraits --
UI.Home.Game:AddPortrait({BackgroundImage = "rbxassetid://" .. S.mp:GetProductInfo(game.PlaceId).IconImageAssetId})
UI.Home.LocalPlayer:AddPortrait({Image = U1.PFP, BackgroundImage = "rbxassetid://82121428726759"})

U1.KickedCounter = 0
UI.Home.Game:AddLabel({Text = "Current Players: <b>  " .. #S.users:GetPlayers() .. " / 25 </b>", Position = "Left"})
UI.Home.Game:AddLabel({Text = "Server Kicks: <b>  " .. U1.KickedCounter .. "</b>", Position = "Left"})

-- Player --
UI.Player = {}

UI.Player.LEF = UI.Tab.Player:AddGroupBox({Text = "Look Event Figures", Icon = "person", Side = "Right"})

U2.LEF = {
    Enabled = false,
    Preview = true,
    Figure = "Sideways",
    Clock = 0,
    Cycle = 0,
    Conn = nil,
    Character = nil,
    Root = nil,
    Saved = nil,
    ScriptStates = {},
}

function U2.LEF.SetScripts(disable)
    local scripts = U1.Player:FindFirstChild("PlayerScripts")
    if not scripts then return end

    for _, name in ipairs({ "CharacterAndBeamMove", "StickyPartsTouchDetection" }) do
        local item = scripts:FindFirstChild(name)
        if item then
            if disable then
                if U2.LEF.ScriptStates[name] == nil then
                    U2.LEF.ScriptStates[name] = item.Enabled
                end
                item.Enabled = false
            else
                local prev = U2.LEF.ScriptStates[name]
                if prev ~= nil then
                    item.Enabled = prev
                    U2.LEF.ScriptStates[name] = nil
                end
            end
        end
    end
end

function U2.LEF.ClearCharacter()
    local L = U2.LEF
    if L.Root and L.Root.Parent and L.Saved then
        L.Root.C0 = L.Saved[2]
    end
    L.Character = nil
    L.Root = nil
    L.Saved = nil
end

function U2.LEF.Update(dt)
    local L = U2.LEF
    if not L.Enabled then return end

    local char, root, hum = F.GetCharacter()
    local torso = char and char:FindFirstChild("Torso")
    local neck = torso and torso:FindFirstChild("Neck")
    local rootJoint = root and root:FindFirstChild("RootJoint")
    local shoulder = torso and torso:FindFirstChild("Right Shoulder")

    if not (hum and hum.Health > 0 and neck and rootJoint and shoulder) then
        U2.LEF.ClearCharacter()
        return
    end

    if L.Character ~= char or L.Root ~= rootJoint then
        U2.LEF.ClearCharacter()
        L.Character = char
        L.Root = rootJoint
        L.Saved = { neck.C0, rootJoint.C0, shoulder.C0 }
    end

    local angle = L.Figure == "Upside Down" and math.pi or math.pi / 2
    local rotated = CFrame.Angles(0, 0, angle) * L.Saved[2]
    local shown = L.Preview and rotated or L.Saved[2]

    if rootJoint.C0 ~= shown then
        rootJoint.C0 = shown
    end

    L.Clock += dt
    if L.Clock < 0.05 then return end
    L.Clock %= 0.05
    L.Cycle = L.Cycle % 20 + 1

    R.Look:FireServer(L.Saved[1], rotated, L.Saved[3], "high")

    if L.Cycle % 5 == 0 then
        R.Look:FireServer(L.Saved[1], rotated, L.Saved[3], "medium")
    end

    if L.Cycle % 10 == 0 then
        R.Look:FireServer(L.Saved[1], rotated, L.Saved[3], "low")
    end

    if L.Cycle == 20 then
        R.Look:FireServer(L.Saved[1], rotated, L.Saved[3], "lowest")
    end
end

function U2.LEF.Set(state)
    local L = U2.LEF
    if L.Enabled == state then return end
    L.Enabled = state

    if L.Conn then
        L.Conn:Disconnect()
        L.Conn = nil
    end

    if state then
        U2.LEF.SetScripts(true)
        U2.LEF.Update(0)
        L.Conn = S.rs.Heartbeat:Connect(U2.LEF.Update)
    else
        local saved = L.Character == U1.Player.Character and L.Saved
        U2.LEF.ClearCharacter()
        L.Clock = 0
        L.Cycle = 0

        if saved then
            for _, quality in ipairs({ "high", "medium", "low", "lowest" }) do
                R.Look:FireServer(saved[1], saved[2], saved[3], quality)
            end
        end

        U2.LEF.SetScripts(false)
    end
end

UI.Player.LEF:AddDropdown("LookFigure", {
    Text = "Figure",
    Values = { "Sideways", "Upside Down" },
    Default = "Sideways",
    Multi = false,
    Callback = function(v)
        U2.LEF.Figure = v
        if U2.LEF.Enabled then
            U2.LEF.Update(0)
        end
    end
})

UI.Player.LEF:AddToggle("LookFigures", {
    Text = "<b>Enabled</b>",
    Default = false,
    Callback = U2.LEF.Set
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

UI.Player.LEF:AddToggle("LookFiguresPreview", {
    Text = "<b>Show Locally</b>",
    Default = true,
    Callback = function(v)
        U2.LEF.Preview = v
        if U2.LEF.Enabled then
            U2.LEF.Update(0)
        end
    end
})

-- Defense --
UI.Defense = {}

UI.Defense.P = UI.Tab.Def:AddGroupBox({Text = "Protection", Icon = "shield", Side = "Left"})
UI.Defense.CA = UI.Tab.Def:AddGroupBox({Text = "Counter-Attack", Icon = "shield", Side = "Left"})
UI.Defense.C = UI.Tab.Def:AddGroupBox({Text = "Config", Icon = "settings", Side = "Right"})
UI.Defense.TP = UI.Tab.Def:AddGroupBox({Text = "Third Party Protection", Icon = "shield", Side = "Right"})

-- Anti-Grab --
UI.Defense.P:AddDivider("Anti-Grab")
U2.AntiGrabGucci = {
    Config = { Enabled = false, Type = "CreatureBlobman" },
    State = { Reserved = setmetatable({}, { __mode = "k" }), Current = nil, Running = false },
    func = {},
}

U2.AG = {
    Enabled = false,
    Type = "Normal",
    WalkSpeedEnabled = false,
    WalkSpeed = 16,
    Active = false,
    TeleportOverride = nil,
    Escaping = false,
    func = {}
}

U2.AG.func.ExtraEscape = function()
    local _, root, hum = F.GetCharacter()
    if not (root and hum) or hum.Health <= 0 or U2.AG.Escaping or U1.InPlot.Value then return end
    U2.AG.Escaping = true

    local canSpawn = U1.Player:FindFirstChild("CanSpawnToy")
    if canSpawn and canSpawn.Value == false then
        local t = os.clock()
        repeat task.wait() until canSpawn.Value or os.clock() - t > 2
    end

    local tractor = F.SpawnToy("TractorGreen", workspace.Waypoints.TudorHouse.CFrame)
    if not tractor then
        U2.AG.Escaping = false
        return
    end

    local seat = tractor:WaitForChild("VehicleSeat", 1)
    if not seat then
        U2.AG.Escaping = false
        R.DestroyToy:FireServer(tractor)
        return
    end

    local started = os.clock()
    local welded = false
    hum.Sit = false
    seat:Sit(hum)

    local conn = seat.ChildAdded:Connect(function(child)
        if child.Name == "SeatWeld" then
            child.Enabled = false
            welded = true
            child:Destroy()
        end
    end)

    repeat S.rs.Heartbeat:Wait() until welded or os.clock() - started > 0.7

    conn:Disconnect()
    hum.Sit = false
    U2.AG.Escaping = false
    R.DestroyToy:FireServer(tractor)
end

U2.AG.func.RunAntiGrab = function()
    if U2.AG.Active or not U2.AG.Enabled or not U1.Held.Value then return end

    R.Struggle:FireServer()
    local character, root, humanoid = F.GetCharacter()
    local torso = character and character:FindFirstChild("Torso")
    local neck = torso and torso:FindFirstChild("Neck")
    if not (humanoid and torso) then return end

    U2.AG.Active = true
    humanoid.RequiresNeck = false
    humanoid.AutoRotate = false
    F.ResetVelocity(root or torso)

    local position = torso.Position
    local look = torso.CFrame.LookVector
    local direction = Vector3.new(look.X, 0, look.Z).Unit

    local escapesAnything = U2.AG.Type == "Escapes Anything, but buggy"
    local antiKill = U2.AG.Type == "Anti-Kill"
    local noRagdoll = U2.AG.Type == "No Ragdoll"

    if escapesAnything then task.spawn(U2.AG.func.ExtraEscape) end

    local lastEscape = os.clock()
    local nextStruggle = os.clock() + 1 / 30
    local nextRagdoll = 0
    local connection

    connection = S.rs.RenderStepped:Connect(function(dt)
        local now = os.clock()

        if now >= nextStruggle then
            R.Struggle:FireServer()
            nextStruggle = now + 1 / 30
        end

        if root and not escapesAnything and not noRagdoll and now >= nextRagdoll then
            R.Ragdoll:FireServer(root, antiKill and 0.11 or 0)
            nextRagdoll = now + 1 / 30
        end

        if escapesAnything and now - lastEscape > 2 then
            task.spawn(U2.AG.func.ExtraEscape)
            lastEscape = now
        end

        local move = humanoid.MoveDirection
        local speed = (U2.AG.WalkSpeedEnabled and U2.AG.WalkSpeed > 16) and U2.AG.WalkSpeed or 16
        if move.Magnitude > 0 then
            position += move * speed * dt
        end

        local cam = U1.Camera
        if (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1 then
            move = cam.CFrame.LookVector
        end
        local flat = Vector3.new(move.X, 0, move.Z)
        if flat.Magnitude > 0 then
            direction = direction:Lerp(flat.Unit, math.min(dt * 12, 1)).Unit
        end

        F.ResetVelocity(root or torso)

        if U2.AG.TeleportOverride then
            position = U2.AG.TeleportOverride.Position
            torso.CFrame = U2.AG.TeleportOverride
            U2.AG.TeleportOverride = nil
        else
            torso.CFrame = CFrame.lookAt(position, position + direction)
        end

        humanoid.Sit = antiKill

        if not neck or not neck.Enabled then
           F.ToggleCollisions(character, false)
           F.RepositionLimbs(character, true)
        end

        for _, track in ipairs(humanoid:GetPlayingAnimationTracks()) do
            if track.Animation.AnimationId == "rbxassetid://7047322890" then
                track:Stop()
            end
        end

        if root and root:FindFirstChild("Scream") then
            root.Scream.Playing = false
        end

        if not U1.Held.Value or not U2.AG.Enabled then
            U2.AG.Active = false
            if antiKill then
                task.delay(0.1, function()
                    if not humanoid.SeatPart then
                        humanoid.Sit = false
                        humanoid:ChangeState(Enum.HumanoidStateType.Running)
                    end
                end)
            end
            humanoid.AutoRotate = true
            connection:Disconnect()
        end
    end)
end

U1.Held:GetPropertyChangedSignal("Value"):Connect(U2.AG.func.RunAntiGrab)

UI.Defense.P:AddToggle("AntiGrab",{
    Text = "<b>Anti-Grab</b>",
    Default = false,
    Disabled = false,
    Callback = function(v)
        U2.AG.Enabled = v
        if v then U2.AG.func.RunAntiGrab() end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

UI.Defense.C:AddDropdown({
    Text = "<b>Anti-Grab Type</b>",
    Values = { "Normal", "Anti-Kill", "No Ragdoll", "Escapes Anything, but buggy" },
    Searchable = false,
    Multi = false,
    Default = "Normal",
    Callback = function(v)
        U2.AG.Type = v
    end,
})

function U2.AntiGrabGucci.func.StopSession(full)
    local s = U2.AntiGrabGucci.State.Current
    if not s then return end
    for _, c in ipairs(s.Connections) do c:Disconnect() end
    table.clear(s.Connections)
    if s.BP then s.BP:Destroy(); s.BP = nil end
    if s.Hum and s.Hum.Parent then
        s.Hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, s.Jumping)
        if s.Hum.SeatPart == s.Seat or not s.Hum.SeatPart then s.Hum.Sit = false end
    end
    if s.Ragdoll and s.HRP and s.HRP.Parent then R.Ragdoll:FireServer(s.HRP, 0.15) end
    s.Hum, s.HRP, s.Ragdoll = nil, nil, nil
    if full then
        if s.InvConn then s.InvConn:Disconnect() end
        if s.Vehicle then
            U2.AntiGrabGucci.State.Reserved[s.Vehicle] = s.Reserved
            if s.Type == "Train" then
                if s.Seat and s.Seat.Parent then
                    s.Seat.Transparency = s.Transparency
                    s.Seat.CanCollide = s.CanCollide
                end
            else
                R.DestroyToy:FireServer(s.Vehicle)
            end
        end
        U2.AntiGrabGucci.State.Current = nil
    end
end

function U2.AntiGrabGucci.func.BumpSit(hum)
    if not (hum and hum.Parent and hum.Health > 0) then return end
    hum.Sit = true
    task.wait(0.05)
    if hum.Parent then hum.Sit = false end
    task.wait(0.05)
end

function U2.AntiGrabGucci.func.Acquire(char, gtype)
    local vehicle, seat, root
    if gtype == "Train" then
        local obj = U2.Train:FindFirstChild("Object")
        vehicle = obj and obj:FindFirstChild("ObjectModel")
        seat = vehicle and vehicle:FindFirstChildWhichIsA("Seat")
        if not seat then return nil, vehicle and "Train doesn't have seats!" or "Train doesn't exist!" end
    else
        vehicle = F.SpawnToy(gtype, CFrame.new(100000, 500000, 0))
        seat = vehicle and vehicle:WaitForChild("VehicleSeat", 1.25)
        root = seat and F.FindNicePart(vehicle) or nil
        if not seat then
            if vehicle then
                U2.AntiGrabGucci.State.Reserved[vehicle] = nil
                R.DestroyToy:FireServer(vehicle)
            end
            return
        end
    end
    if not U2.AntiGrabGucci.Config.Enabled or U2.AntiGrabGucci.Config.Type ~= gtype or U1.Player.Character ~= char then
        if gtype ~= "Train" then
            U2.AntiGrabGucci.State.Reserved[vehicle] = nil
            R.DestroyToy:FireServer(vehicle)
        end
        return
    end
    local s = {
        Vehicle = vehicle, Seat = seat, Root = root, Char = char, Type = gtype,
        Reserved = U2.AntiGrabGucci.State.Reserved[vehicle], Connections = {},
        Transparency = seat.Transparency, CanCollide = seat.CanCollide,
    }
    U2.AntiGrabGucci.State.Reserved[vehicle] = true
    if gtype ~= "Train" then
        for _, d in ipairs(vehicle:GetDescendants()) do F.MakeInvisible(d) end
        s.InvConn = vehicle.DescendantAdded:Connect(F.MakeInvisible)
    end
    return s
end

function U2.AntiGrabGucci.func.Run()
    local char = U1.Player.Character
    local graceUntil = 0
    local lastNotifiedMissing

    while U2.AntiGrabGucci.Config.Enabled do
        task.wait()
        local c, hrp, hum = F.GetCharacter()
        local gtype = U2.AntiGrabGucci.Config.Type
        if c ~= char then
            char = c
            graceUntil = os.clock() + 1
        end

        local cur = U2.AntiGrabGucci.State.Current
        if cur and (cur.Type ~= gtype or not cur.Vehicle.Parent or not cur.Seat.Parent or cur.Char ~= c) then
            U2.AntiGrabGucci.func.StopSession(true)
        end

        local ragdolled = hum and hum:FindFirstChild("Ragdolled")
        if not (hrp and hum and hum.Health > 0 and ragdolled) or U1.Held.Value or ragdolled.Value then continue end

        if not U2.AntiGrabGucci.State.Current then
            local new, err = U2.AntiGrabGucci.func.Acquire(c, gtype)
            if not new then
                if err and lastNotifiedMissing ~= gtype then
                    UI.Notif("Kortonic", err, 5)
                    lastNotifiedMissing = gtype
                end
                continue
            end
            U2.AntiGrabGucci.State.Current = new
        end

        local s = U2.AntiGrabGucci.State.Current
        local vehicle, seat, root = s.Vehicle, s.Seat, s.Root
        if seat.Occupant and seat.Occupant ~= hum then
            U2.AntiGrabGucci.func.StopSession(true)
            continue
        end

        local function alive()
            return U2.AntiGrabGucci.State.Current == s and U2.AntiGrabGucci.Config.Enabled and U2.AntiGrabGucci.Config.Type == gtype
                and U1.Player.Character == c and vehicle.Parent and seat.Parent
                and hrp.Parent and hum.Parent and hum.Health > 0
                and not U1.Held.Value and not ragdolled.Value
                and not (seat.Occupant and seat.Occupant ~= hum)
        end

        s.Hum, s.HRP = hum, hrp
        s.Jumping = hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)
        seat.Transparency = 1
        seat.CanCollide = false
        hum.Sit = false

        local welded = false
        table.insert(s.Connections, seat.ChildAdded:Connect(function(ch)
            if U2.AntiGrabGucci.State.Current == s and ch.Name == "SeatWeld" then
                ch.Enabled = false
                ch:Destroy()
                welded = true
            end
        end))
        table.insert(s.Connections, c.ChildAdded:Connect(function(ch)
            if U2.AntiGrabGucci.State.Current == s and ch:IsA("LocalScript") and ch.Name:lower():find("control") then
                ch.Enabled = false
                ch:Destroy()
            end
        end))

        local returnCFrame = hrp.CFrame
        local releaseAt
        s.Ragdoll = true
        local hb
        hb = S.rs.Heartbeat:Connect(function()
            if not alive() then
                hb:Disconnect()
            elseif releaseAt and os.clock() >= releaseAt then
                s.Ragdoll = false
                R.Ragdoll:FireServer(hrp, 0.15)
                hb:Disconnect()
            else
                R.Ragdoll:FireServer(hrp, 0)
            end
        end)
        table.insert(s.Connections, hb)
        R.Ragdoll:FireServer(hrp, 0)
        task.wait()
        if not alive() then
            if U2.AntiGrabGucci.State.Current == s then U2.AntiGrabGucci.func.StopSession(false) end
            U2.AntiGrabGucci.func.BumpSit(hum)
            continue
        end

        local t0 = os.clock()
        seat:Sit(hum)
        while alive() and not welded and os.clock() - t0 <= 0.75 do task.wait() end

        if not alive() or not welded then
            local stuck = not (hum.Sit and seat.Occupant == hum)
            if U2.AntiGrabGucci.State.Current == s then U2.AntiGrabGucci.func.StopSession(true) end
            if stuck then U2.AntiGrabGucci.func.BumpSit(hum) end
            continue
        end

        hum.Sit = false
        releaseAt = os.clock() + 0.15
        if os.clock() < graceUntil then
            hrp.CFrame = returnCFrame
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end

        if gtype ~= "Train" and root then
            local assemblyRoot = root.AssemblyRootPart or root
            local ok = root.Parent and (
                root:IsDescendantOf(workspace.PlotItems)
                or (not assemblyRoot.Anchored and assemblyRoot.ReceiveAge == 0)
                or F.Sno(root)
            )
            if not ok or not alive() then
                if U2.AntiGrabGucci.State.Current == s then U2.AntiGrabGucci.func.StopSession(true) end
                U2.AntiGrabGucci.func.BumpSit(hum)
                continue
            end
            local bp = Instance.new("BodyPosition")
            bp.Name = "GucciBP"
            bp.D = 200
            bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
            bp.Position = Vector3.new(math.random(-100000, 100000), 100000, math.random(-100000, 100000))
            bp.Parent = root
            s.BP = bp
            vehicle.Name = "GucciRSC"
        end
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)

        while alive() do task.wait() end

        local seatPart = hum.Parent and hum.Health > 0 and hum.SeatPart
        if seatPart and seatPart ~= seat then UI.Notif("Kortonic", "You can't sit on other vehicles while in Gucci!", 5) end

        if U2.AntiGrabGucci.State.Current == s then
            local occ = seat.Occupant
            local plr = occ and occ ~= hum and S.users:GetPlayerFromCharacter(occ.Parent)
            if plr then UI.Notif("Kortonic", plr.DisplayName .. " sat on your gucci!", 5) end
            U2.AntiGrabGucci.func.StopSession(plr ~= nil)
        end
        U2.AntiGrabGucci.func.BumpSit(hum)
    end
end

function U2.AntiGrabGucci.func.Set(on)
    U2.AntiGrabGucci.Config.Enabled = on
    if not on then
        U2.AntiGrabGucci.func.StopSession(true)
        return
    end
    if U2.AntiGrabGucci.State.Running then return end
    U2.AntiGrabGucci.State.Running = true
    task.spawn(function()
        local ok, err = pcall(U2.AntiGrabGucci.func.Run)
        U2.AntiGrabGucci.func.StopSession(true)
        U2.AntiGrabGucci.State.Running = false
        if not ok then warn("[GUCCI Anti Grab] " .. tostring(err)) end
    end)
end

AntiGrabGucci = UI.Defense.P:AddToggle("AntiGrabGucci", {
    Text = "<b>Anti-Grab Gucci</b>",
    Default = false,
    Disabled = false,
    Callback = function(v)
        U2.AntiGrabGucci.func.Set(v)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

U2.GucciToys = {Blobman = "Creature Blobman [Gucci]", TractorGreen = "Tractor Green [Invisible]", SantaSleigh = "Santa Sleigh [Invisible]", Train = "Train [Invisible]"}

U2.AntiGrabGucci.Config.ToyIds = {
    [U2.GucciToys.Blobman] = "CreatureBlobman",
    [U2.GucciToys.TractorGreen] = "TractorGreen",
    [U2.GucciToys.SantaSleigh] = "SantaSleigh",
    [U2.GucciToys.Train] = "Train",
}

UI.Defense.C:AddDropdown({
    Text = "<b>Anti-Grab Gucci Type</b>",
    Values = { U2.GucciToys.Blobman, U2.GucciToys.TractorGreen, U2.GucciToys.SantaSleigh, U2.GucciToys.Train },
    Searchable = false,
    Multi = false,
    Default = U2.GucciToys.Blobman,
    ValueImages = {
        [U2.GucciToys.Blobman] = {
            Image = "rbxassetid://71634501782424",
            Offset = Vector2.new(270, 360),
            Size = Vector2.new(90, 90),
        },
        [U2.GucciToys.TractorGreen] = {
            Image = "rbxassetid://104169552239223",
            Offset = Vector2.new(90, 720),
            Size = Vector2.new(90, 90),
        },
        [U2.GucciToys.SantaSleigh] = {
            Image = "rbxassetid://104169552239223",
            Offset = Vector2.new(450, 270),
            Size = Vector2.new(90, 90),
        },
        [U2.GucciToys.Train] = {
            Image = "rbxassetid://8989324783",
        },
    },
    Callback = function(v)
        U2.AntiGrabGucci.Config.Type = U2.AntiGrabGucci.Config.ToyIds[v] or "CreatureBlobman"
    end
})

-- Anti-Kick --
UI.Defense.P:AddDivider("Anti-Kick")
U2.AK = {
    AntiKick = false, AntiKickThread = nil, CurrentAntiKick = nil, 
    EnableAntiKick = false, AutoEnableAKConn = nil,
    AutoResetConn = nil,
    -- Config
    AntiKickHLFillColor = Color3.fromRGB(255, 255, 255), 
    AntiKickHLOlColor = Color3.fromRGB(255, 255, 255), 
    AntiKickHLTrans = 0.8,
}
U2.PCLD = {
    Enabled = false, Waiting = false,
    Processing = false, CharConn = nil,
}

function U2.PCLD.Kill(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Dead)
    end
end

function U2.PCLD.Disconnect()
    if U2.PCLD.CharConn then
        U2.PCLD.CharConn:Disconnect()
        U2.PCLD.CharConn = nil
    end
end

UI.Defense.P:AddToggle("BreakPCLD", {
    Text = "<b>Break PCLD</b>",
    Default = true,
    Callback = function(v)
        if not v and U2.PCLD.Waiting then
            UI.Notif("Kortonic", "Removing PCLD", 2.8)
            task.spawn(function()
                local char = U1.Player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health <= 0 then
                    char = U1.Player.CharacterAdded:Wait()
                    hum = char:WaitForChild("Humanoid")
                end
                hum:ChangeState(Enum.HumanoidStateType.Dead)
            end)
        end

        U2.PCLD.Enabled = v

        if not v then
            U2.PCLD.Waiting = false
            U2.PCLD.Processing = false
            U2.PCLD.Disconnect()
            return
        end

        U2.PCLD.Disconnect()
        U2.PCLD.Processing = true
        U2.PCLD.Waiting = false

        U2.PCLD.Kill(U1.Player.Character)

        U2.PCLD.CharConn = U1.Player.CharacterAdded:Connect(function(char)
            local hum = char:WaitForChild("Humanoid", 1)

            if not U2.PCLD.Enabled then
                U2.PCLD.Processing = false
                U2.PCLD.Disconnect()
                return
            end

            if hum then
                hum:ChangeState(Enum.HumanoidStateType.Dead)
            end

            U2.PCLD.Processing = false
            U2.PCLD.Waiting = true
            UI.Notif("Kortonic", "Done!", 2.8)
            U2.PCLD.Disconnect()
        end)

        UI.Notif("Kortonic", "Breaking PCLD", 2.8)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
UI.Defense.P:AddToggle("AutoReset", {
    Text = "<b>Auto Reset</b>",
    Default = true,
    Callback = function(v)
        if v then
            U2.AK.AutoResetConn = S.rep.GameCorrectionEvents.GameCorrectionsNotify.OnClientEvent:Connect(function(message)
                if message == "Flying" then
                    UI.Notif("Kortonic", "Reset you due to kick warning.", 5)
                    local human = U1.Player.Character:FindFirstChildOfClass("Humanoid")
                    if human then task.wait(); human:ChangeState(Enum.HumanoidStateType.Dead) end
                end
            end)
        else
            if U2.AK.AutoResetConn then
                U2.AK.AutoResetConn:Disconnect()
                U2.AK.AutoResetConn = nil
            end
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
UI.AntiKickToggle = UI.Defense.P:AddToggle("AntiKick", {
    Text = "<b>Anti-Kick</b>",
    Default = false,
    Callback = function(v)
        U2.AK.AntiKick = v
        if U2.AK.AntiKickThread then
            task.cancel(U2.AK.AntiKickThread)
            U2.AK.AntiKickThread = nil
        end
        local function clearKunai()
            if U2.AK.CurrentAntiKick then
                pcall(function()
                    R.DestroyToy:FireServer(U2.AK.CurrentAntiKick)
                end)
            else
                for _, k in pairs(U1.inv:GetChildren()) do
                    if k.Name == "AntiKick" then
                        pcall(function()
                            R.DestroyToy:FireServer(k)
                        end)
                    end
                end
            end
        end
        if not v then clearKunai(); return end
        U2.AK.AntiKickThread = task.spawn(function()
            while U2.AK.AntiKick do
                task.wait(0.05)
                local char = U1.Player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hum or hum.Health <= 0 or not hrp then continue end
                local kunai = U1.inv and (U1.inv:FindFirstChild("AntiKick"))
                if not kunai and U1.CanSpawn.Value then
                    local OldToys = {}
                    for _, t in ipairs(U1.inv:GetChildren()) do
                        OldToys[t] = true
                    end
                    task.spawn(function()
                        pcall(function()
                            R.SpawnToy:InvokeServer("NinjaShuriken", hrp.CFrame * CFrame.new(0, 24, 20), Vector3.zero)
                        end)
                    end)
                    task.wait()
                    repeat
                        for _, t in ipairs(U1.inv:GetChildren()) do
                            if not OldToys[t] and t.Name == "NinjaShuriken" then
                                kunai = t
                                break
                            end
                        end
                        task.wait(0.03)
                    until kunai or not U2.AK.AntiKick
                    U2.AK.CurrentAntiKick = kunai
                    if not kunai and game.Workspace.PlotItems.PlayersInPlots:FindFirstChild(U1.Player.Name) then
                        for _, plot in pairs(game.Workspace.Plots:GetChildren()) do
                            local owners = plot:FindFirstChild("PlotSign")
                                and plot.PlotSign:FindFirstChild("ThisPlotsOwners")
                            if owners then
                                for _, owner in pairs(owners:GetChildren()) do
                                    if owner.Value == U1.Player.Name then
                                        local house = game.Workspace.PlotItems:FindFirstChild(plot.Name)
                                        kunai = house and house:FindFirstChild("NinjaShuriken")
                                        break
                                    end
                                end
                            end
                            if kunai then break end
                        end
                    end
                end
                if kunai then
                    kunai.Name = "AntiKick"
                    repeat
                        char = U1.Player.Character
                        hrp = char and char:FindFirstChild("HumanoidRootPart")
                        if kunai and kunai:FindFirstChild("StickyPart") and hrp then
                            local sound = kunai:FindFirstChild("SoundPart", true)
                            local owner = sound and sound:FindFirstChild("PartOwner")

                            if sound and (not owner or owner.Value ~= U1.Player.Name) then
                                pcall(function()
                                    F.SnoPart(sound)
                                end)
                            end
                            local firePart = hrp:FindFirstChild("FirePlayerPart") or hrp:WaitForChild("FirePlayerPart", 5)
                            if firePart then
                                R.Stick:FireServer(kunai.StickyPart, firePart, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)))
                            end
                            if not kunai:FindFirstChild("Token") then
                                local hl = Instance.new("Highlight")
                                hl.Name = "Token"
                                hl.FillColor = U2.AK.AntiKickHLFillColor
                                hl.OutlineColor = U2.AK.AntiKickHLOlColor
                                hl.FillTransparency = U2.AK.AntiKickHLTrans
                                hl.Parent = kunai
                                U2.AK.AntiKickHL = hl
                            end
                            for _, obj in pairs(kunai:GetChildren()) do
                                if obj:IsA("BasePart") then
                                    obj.CanTouch = false
                                    obj.CanCollide = false
                                    obj.CanQuery = false
                                end
                            end
                        end
                        task.wait(0.05)
                    until not U2.AK.AntiKick
                        or not kunai
                        or not kunai:FindFirstChild("StickyPart")
                        or not hrp
                        or (hrp.Position - kunai.StickyPart.Position).Magnitude >= 30
                    if kunai and kunai:FindFirstChild("StickyPart") and hrp
                        and (hrp.Position - kunai.StickyPart.Position).Magnitude >= 30 then
                        U2.AK.CurrentAntiKick = nil
                        U2.AK.AntiKickHL = nil
                        clearKunai()
                    end
                end
            end
            clearKunai()
        end)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
UI.Defense.P:AddToggle("AutoEnabled",{
    Text = "<b>Auto Enable</b>",
    Default = false,
    Callback = function(v)
        U2.AK.EnableAntiKick = v
        if v then
            U2.AK.AutoEnableAKConn = S.rep.GameCorrectionEvents.GameCorrectionsNotify.OnClientEvent:Connect(function(message)
                if message == "Flying" then
                    UI.Notif("Kortonic", "Enabled Anti-Kick due to kick warning.", 4)
                    task.wait()
                    UI.AntiKickToggle:SetValue(true)
                end
            end)
        else
            if U2.AK.AutoEnableAKConn then
                U2.AK.AutoEnableAKConn:Disconnect()
                U2.AK.AutoEnableAKConn = nil
            end
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Network --
UI.Defense.P:AddDivider("Anti-Network")

U2.ANO = {Enabled = false, Type = "FoodHamburger", Token = 0, Toy = nil, Delay = 0.05, Transparency = 1, Visible = {}}

function U2.ANO.Clear()
    local toy = U2.ANO.Toy
    if toy then
        U2.AntiGrabGucci.State.Reserved[toy] = nil
        R.DestroyToy:FireServer(toy)
        U2.ANO.Toy = nil
    end
end

function U2.ANO.Run(token)
    while U2.ANO.Enabled and U2.ANO.Token == token do
        task.wait(U2.ANO.Delay)
        if not (U2.ANO.Enabled and U2.ANO.Token == token) then break end

        local char, _, hum = F.GetCharacter()

        local toy = U2.ANO.Toy
        if not toy or not toy.Parent then
            toy = F.SpawnToy(U2.ANO.Type, CFrame.new(0, 1e20, 0))
            U2.ANO.Toy = toy
            if not toy then continue end
        end

        local holdPart = toy:WaitForChild("HoldPart", 2)
        local hold = holdPart and holdPart:WaitForChild("HoldItemRemoteFunction", 2)
        local drop = hold and holdPart:WaitForChild("DropItemRemoteFunction", 2)

        if toy.Name ~= U2.ANO.Type then
            U2.ANO.Clear()
            continue
        end

        if not hold or not drop then
            U2.ANO.Clear()
            continue
        end

        local stolen = false
        pcall(function()
            local a1 = holdPart.RigidConstraint.Attachment1
            if a1 ~= nil
                and a1 ~= char["Left Arm"].LeftGripAttachment
                and a1 ~= char["Right Arm"].RightGripAttachment then
                stolen = true
            end
        end)
        if stolen then
            U2.ANO.Clear()
            continue
        end

        task.spawn(function()
            for _, p in ipairs(toy:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.CanCollide = false
                    if p:IsA("MeshPart") or p.Name == "Part" then
                        p.Transparency = U2.ANO.Transparency
                    end
                end
            end
        end)

        if char and hum and hum.Health ~= 0 then
            task.spawn(function()
                drop:InvokeServer(toy, CFrame.new(0, 1e20, 0), Vector3.zero)
            end)

            task.spawn(function()
                hold:InvokeServer(toy, char)
            end)
        end
    end

    if U2.ANO.Token == token then
        U2.ANO.Clear()
    end
end

UI.Defense.P:AddToggle("AntiNetworkOwnership", {
    Text = "<b>Anti-Network Ownership</b>",
    Default = false,
    Callback = function(v)
        U2.ANO.Enabled = v
        U2.ANO.Token += 1
        if v then
            task.spawn(U2.ANO.Run, U2.ANO.Token)
        else
            U2.ANO.Clear()
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

UI.Defense.C:AddDivider("Anti-Network")
UI.Defense.C:AddDropdown("AntiNetworkOwnershipType", {
    Text = "<b>Network Toy</b>",
    Values = {
        "FoodHamburger", "InstrumentVoiceMicrophone", "FoodCakePink",
        "FoodMayonnaise", "FoodSodaCan", "PoopPile", "PoopPileSparkle"
    },
    Default = "FoodHamburger",
    MaxVisibleDropdownItems = 4,
    Multi = false,
    Callback = function(v)
        U2.ANO.Type = v
    end
})
UI.Defense.C:AddSlider({
    Text = "<b>Delay</b>",
    Default = 0.05,
    Min = 0,
    Max = 0.3,
    Rounding = 2,
    Compact = true,
    Callback = function(v)
        U2.ANO.Delay = v
    end
})

-- Anti-Banana --
UI.Defense.P:AddDivider("Anti-Effects")
U2.AB = {
    Enabled = false,
    Token = 0,
    HipConnection = nil,
    HadGucci = false,
}

function U2.AB.ClearConnection()
    if U2.AB.HipConnection then
        U2.AB.HipConnection:Disconnect()
        U2.AB.HipConnection = nil
    end
end

function U2.AB.IsNetworkOwner(part)
    if not (part and part:IsA("BasePart")) then return false end
    local assembly = part.AssemblyRootPart or part
    return not assembly.Anchored and assembly.ReceiveAge == 0
end

function U2.AB.Grab(part)
    local _, root = F.GetCharacter()
    if not (root and part and part.Parent) then return end

    local origin = (root.CFrame * CFrame.new(0, 1.593, 0)).Position
    R.sno:FireServer(part, CFrame.new(origin, part.Position))
end

function U2.AB.BreakLegs()
    local character, root, humanoid = F.GetCharacter()
    local ragdolled = humanoid and humanoid:FindFirstChild("Ragdolled")

    if not (character and root and humanoid and ragdolled and humanoid.Health > 0) then return end

    local children = character:GetChildren()
    local hasLegs = false

    for _, child in ipairs(children) do
        if child:IsA("BasePart") and child.Name:find("Leg") then
            hasLegs = true
            break
        end
    end

    if not hasLegs then return end

    R.Ragdoll:FireServer(root, 0.35)

    local start = os.clock()

    while not ragdolled.Value and os.clock() - start < 0.5 do
        task.wait()
    end

    if not ragdolled.Value then return end

    for _, child in ipairs(children) do
        if child:IsA("BasePart") and child.Name:find("Leg") then
            child.CFrame = CFrame.new(0, -100000, 0)
            F.ResetVelocity(child)
        end
    end

    task.wait(0.15)

    if not root.Parent then return end

    U2.AB.Grab(root)

    task.wait()

    for _, child in ipairs(children) do
        if child.Parent then
            F.ResetVelocity(child)
        end
    end

    R.Ragdoll:FireServer(root, 0)
end

function U2.AB.Run(token)
    if U2.AntiGrabGucci.Config.Enabled then
        U2.AB.HadGucci = true
        AntiGrabGucci:SetValue(false)
        task.wait(0.5)
    end

    while U2.AB.Enabled and U2.AB.Token == token do
        task.wait(0.03)

        local character, root, humanoid = F.GetCharacter()
        local rightLeg = character and character:FindFirstChild("Right Leg")

        if rightLeg and root and humanoid
            and humanoid.Health > 0
            and U2.AB.IsNetworkOwner(root) then

            humanoid.Sit = false
            humanoid.HipHeight = 2

            U2.AB.BreakLegs()

            U2.AB.ClearConnection()

            U2.AB.HipConnection = humanoid:GetPropertyChangedSignal("HipHeight"):Connect(function()
                if U2.AB.Enabled and humanoid.Parent then
                    humanoid.HipHeight = 2
                end
            end)

            local start = os.clock()

            while rightLeg.Parent
                and humanoid.Health > 0
                and os.clock() - start <= 0.75 do
                task.wait()
            end

            if U2.AB.HadGucci then
                AntiGrabGucci:SetValue(true)
            end

        elseif humanoid and humanoid.Health <= 0 then
            U2.AB.ClearConnection()

            U1.Player.CharacterAdded:Wait()
            task.wait(0.5)
        end
    end
end

function U2.AB.SetEnabled(state)
    state = state == true

    if U2.AB.Enabled == state then return end

    U2.AB.Enabled = state
    U2.AB.Token += 1

    if state then
        task.spawn(U2.AB.Run, U2.AB.Token)
    else
        U2.AB.ClearConnection()
    end
end

UI.Defense.P:AddToggle("AntiBanana", {
    Text = "<b>Anti-Banana</b>",
    Default = false,
    Callback = U2.AB.SetEnabled
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Explode --
U2.AE = {AntiExplode = false, AntiExplodeBusy = false, ExplodeWatchConn = nil, HoldConn = nil, HoldTime = 0.6}
function U2.AE.StopHold(char)
    local AE = U2.AE
    if AE.HoldConn then
        AE.HoldConn:Disconnect()
        AE.HoldConn = nil
    end

    if char then
        local root = char:FindFirstChild("HumanoidRootPart")
        local human = char:FindFirstChildOfClass("Humanoid")
        if root then
            local a = root:FindFirstChild("AEAlign")
            if a then a:Destroy() end
            local at = root:FindFirstChild("AEAttach")
            if at then at:Destroy() end
        end
        if human then human.AutoRotate = true end
    end

    task.spawn(function()
        repeat task.wait(0.05) until not F.IsRagdolled(char)
        if char then F.UnlockChar(char) end
    end)

    AE.AntiExplodeBusy = false
end

UI.Defense.P:AddToggle("AntiExplode",{
    Text = "<b>Anti-Explosion</b>",
    Default = false,
    Callback = function(v)
        local AE = U2.AE
        AE.AntiExplode = v

        if AE.ExplodeWatchConn then
            AE.ExplodeWatchConn:Disconnect()
            AE.ExplodeWatchConn = nil
        end

        local char = F.GetCharacter()
        AE.StopHold(char)

        if not v then return end

        AE.ExplodeWatchConn = workspace.ChildAdded:Connect(function(child)
            if not AE.AntiExplode or AE.AntiExplodeBusy then return end
            if not child:IsA("BasePart") or child.Name ~= "Part" then return end

            local char, root, human = F.GetCharacter()
            if not (char and root and human) or human.Health <= 0 then return end
            if (child.Position - root.Position).Magnitude > 20 then return end

            AE.AntiExplodeBusy = true

            F.LockChar(char)

            human.AutoRotate = false

            local attach = Instance.new("Attachment")
            attach.Name = "AEAttach"
            attach.Parent = root

            local align = Instance.new("AlignOrientation")
            align.Name = "AEAlign"
            align.Mode = Enum.OrientationAlignmentMode.OneAttachment
            align.Attachment0 = attach
            align.RigidityEnabled = true
            align.Parent = root

            if not human.SeatPart then
                human.Sit = false
            end

            for _, part in ipairs(char:GetDescendants()) do
                if part.Name == "RagdollLimbPart" and part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end

            local untilTime = os.clock() + AE.HoldTime

            AE.HoldConn = S.rs.Heartbeat:Connect(function()
                if not AE.AntiExplode
                    or os.clock() >= untilTime
                    or not root.Parent
                    or human.Health <= 0 then
                    AE.StopHold(char)
                    return
                end

                local move = human.MoveDirection
                local speed = human.WalkSpeed
                local vel = root.AssemblyLinearVelocity

                root.AssemblyLinearVelocity = Vector3.new( move.X * speed, math.min(vel.Y, 0), move.Z * speed )
                root.AssemblyAngularVelocity = Vector3.zero

                local look = U1.Camera.CFrame.LookVector
                local flat = Vector3.new(look.X, 0, look.Z)
                if flat.Magnitude > 0.001 then
                    align.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
                end

                if not human.SeatPart and human.Sit then
                    human.Sit = false
                end
            end)
        end)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

-- Anti-Snowball --

U2.APS = {Enabled = false, Running = false}
U2.APS.SnowballStep = function()
    local character, root, humanoid = F.GetCharacter()
    local weldHRP = root and root:FindFirstChild("WeldHRP")
    if not (character and humanoid and weldHRP) or humanoid.Health <= 0 then return end
    R.Ragdoll:FireServer(root, 0.5)
    if not humanoid.SeatPart then
        humanoid.Sit = false
    end
    humanoid.AutoRotate = true
    if weldHRP.Enabled then
        S.context:UnbindAction("JumpRemover")
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
        F.RepositionLimbs(character)
        F.ToggleCollisions(character, false, true)
    end
end

U2.APS.StartAntiSnowball = function()
    if U2.APS.Running then return end
    U2.APS.Running = true
    task.spawn(function()
        task.wait(0.5)
        while U2.APS.Enabled do
            task.wait(0.03)
            if U2.AntiGrabGucci.Config.Enabled then
                repeat task.wait() until not U2.AntiGrabGucci.Config.Enabled or not U2.APS.Enabled
                if not U2.APS.Enabled then break end
                task.wait(1)
            end
            U2.APS.SnowballStep()
        end
        U2.APS.Running = false
    end)
end
UI.Defense.P:AddToggle("AntiSnowball",{
    Text = "<b>Anti Snowball</b>",
    Default = false,
    Disabled = false,
    Callback = function(v)
        U2.APS.Enabled = v
        if v then
            U2.APS.StartAntiSnowball()
        else
            local character = F.GetCharacter()
            if character then
                F.ToggleCollisions(character, true)
            end
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Sticky --

-- Anti-Fire --
U2.AF = {Conn = nil}
UI.Defense.P:AddToggle("AntiBurn",{
    Text = "<b>Anti-Burn</b>",
    Default = false,
    Callback = function(v)
        local Part = workspace.Map.FactoryIsland.PoisonContainer.ExtinguishPart
        local Home, Size = Part.CFrame, Part.Size

        if U2.AF.Conn then
            U2.AF.Conn:Disconnect()
            U2.AF.Conn = nil
        end

        function U2.AF.Update()
            local Char = U1.Player.Character
            local HRP = Char and Char:FindFirstChild("HumanoidRootPart")
            local Fire = HRP and HRP:FindFirstChild("FirePlayerPart")
            local CanBurn = Fire and Fire:FindFirstChild("CanBurn")

            if CanBurn and CanBurn.Value then
                Part.Size = Vector3.new(0.1, 0.1, 0.1)
                Part.CFrame = HRP.CFrame
            else
                Part.CFrame, Part.Size = Home, Size
            end
        end

        if v then
            local Char = U1.Player.Character
            local Fire = Char and Char:FindFirstChild("HumanoidRootPart") and Char.HumanoidRootPart:FindFirstChild("FirePlayerPart")
            local CanBurn = Fire and Fire:FindFirstChild("CanBurn")

            if CanBurn then
                U2.AF.Conn = CanBurn:GetPropertyChangedSignal("Value"):Connect(U2.AF.Update)
            end

            U2.AF.Update()
        else
            Part.CFrame, Part.Size = Home, Size
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Paint --
U2.APP = {AntiPaintConn = nil, Connections = {}}
UI.Defense.P:AddToggle("AntiPaint",{
    Text = "<b>Anti-Paint</b>",
    Default = false,
    Callback = function(v)
        if U2.APP.AntiPaintConn then
            U2.APP.AntiPaintConn:Disconnect()
            U2.APP.AntiPaintConn = nil
        end

        for _, Conn in ipairs(U2.APP.Connections) do
            Conn:Disconnect()
        end

        table.clear(U2.APP.Connections)

        function U2.APP.Protect(part)
            if part:IsA("BasePart") and part.Name == "PaintPlayerPart" then
                if part.Parent.Parent == U1.Player.Character then return end
                part.CanTouch = not v

                if v then
                    table.insert(U2.APP.Connections, part:GetPropertyChangedSignal("CanTouch"):Connect(function()
                        part.CanTouch = false
                    end))
                end
            end
        end

        if v then
            U2.APP.AntiPaintConn = workspace.DescendantAdded:Connect(U2.APP.Protect)
        end

        for _, part in ipairs(workspace:GetDescendants()) do
            U2.APP.Protect(part)
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Posion --
U2.AP = {Clones = {}, CFrames = {}}
UI.Defense.P:AddToggle("AntiPoison",{
    Text = "<b>Anti-Poison</b>",
    Default = false,
    Callback = function(v)
        if v then
            for _, P in ipairs(workspace.Map:GetDescendants()) do
                if P:IsA("BasePart") and (P.Name == "PoisonHurtPart" or P.Name == "PaintPlayerPart") then
                    local cf = P.CFrame
                    U2.AP.CFrames[P] = cf

                    local CloneP = P:Clone()
                    CloneP.Parent = P.Parent
                    CloneP.CFrame = cf
                    U2.AP.Clones[P] = CloneP

                    P.CFrame = CFrame.new(0, 1e9, 1e18)
                end
            end
        else
            for _, C in pairs(U2.AP.Clones) do
                C:Destroy()
            end
            table.clear(U2.AP.Clones)

            for P, cf in pairs(U2.AP.CFrames) do
                if P.Parent then
                    P.CFrame = cf
                end
            end
            table.clear(U2.AP.CFrames)
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

-- Anti-Invis --
UI.Defense.P:AddDivider("Misc")
U2.AntiInvis = {Enabled = false, Thread = nil}
UI.Defense.P:AddToggle("AntiInvis", {
    Text = "<b>Anti-Invis</b>",
    Default = false,
    Tooltip = "Makes invisible players visible.",
    Callback = function(Value)
        U2.AntiInvis.Enabled = Value

        if U2.AntiInvis.Thread then
            task.cancel(U2.AntiInvis.Thread)
            U2.AntiInvis.Thread = nil
        end

        if not Value then
            return
        end

        U2.AntiInvis.Thread = task.spawn(function()
            while U2.AntiInvis.Enabled do
                for _, Player in ipairs(S.users:GetPlayers()) do
                    if Player ~= U1.Player then
                        local Character = Player.Character
                        local Root = Character and Character:FindFirstChild("HumanoidRootPart")
                        local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

                        if Root then
                            Root.Massless = false
                        end

                        if Humanoid and Humanoid.Sit and Humanoid.SeatPart then
                            local SeatPart = Humanoid.SeatPart
                            local SeatWeld = SeatPart:FindFirstChild("SeatWeld")

                            if SeatPart.Parent and SeatWeld and not SeatWeld.Enabled then
                                SeatWeld.Enabled = true
                            end
                        end
                    end
                end

                task.wait(0.05)
            end
        end)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Position Desync --
local PositionDesync = {
    Supported = type(sethiddenproperty) == "function"
        and type(setfflag) == "function"
        and type(getfflag) == "function",
    Enabled = false,
    OnFailure = nil,

    Flag = "S2PhysicsSenderRate",
    Property = "PhysicsRepRootPart",
    FastRate = 1000,
    SyncWindow = 0.14,
    DesyncWindow = 0.1,
    FlagRecheck = 1,

    SavedRate = nil,
    NextFlagCheck = 0,
    Generation = 0,
    Root = nil,
    Cycling = false,
    SyncUntil = 0,
    Connection = nil,
}

function PositionDesync.StartDesync()
    local D = PositionDesync
    if D.Enabled or not D.Supported then
        return false
    end

    D.Enabled = true

    local function setRate(value)
        for _, v in ipairs({ tostring(value), value }) do
            pcall(setfflag, D.Flag, v)
            local ok, current = pcall(getfflag, D.Flag)
            if ok and tonumber(current) == value then
                return true
            end
        end
        return false
    end

    local function setRep(part, value)
        return (pcall(sethiddenproperty, part, D.Property, value))
    end

    local function reset()
        D.Generation += 1
        if D.Root and D.Root.Parent then
            setRep(D.Root, nil)
        end
        D.Root = nil
        D.Cycling = false
        D.SyncUntil = 0
    end

    local function fail()
        D.StopDesync()
        if D.OnFailure then
            D.OnFailure()
        end
        return false
    end

    local ok, current = pcall(getfflag, D.Flag)
    D.SavedRate = ok and tonumber(current) or D.SavedRate
    if D.SavedRate == nil then
        return fail()
    end

    D.NextFlagCheck = os.clock() + D.FlagRecheck
    if not setRate(D.FastRate) then
        return fail()
    end

    D.Connection = S.rs.Heartbeat:Connect(function()
        if not D.Enabled then return end

        local now = os.clock()
        if now >= D.NextFlagCheck then
            D.NextFlagCheck = now + D.FlagRecheck
            local flagOk, flagValue = pcall(getfflag, D.Flag)
            if (not flagOk or tonumber(flagValue) ~= D.FastRate) and not setRate(D.FastRate) then
                return fail()
            end
        end

        local char = S.users.LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (char and root and hum and hum.Health > 0 and char.Parent) then
            if D.Root then reset() end
            return
        end

        if root ~= D.Root then
            reset()
            D.Root = root
            D.SyncUntil = now + D.SyncWindow
        end

        if D.Cycling then return end

        if now < D.SyncUntil then
            if not setRep(D.Root, D.Root) then return fail() end
            return
        end

        D.Cycling = true
        local gen = D.Generation
        local myRoot = D.Root

        if not setRep(myRoot, nil) then return fail() end
        task.wait(D.DesyncWindow)

        if gen ~= D.Generation or not D.Enabled or myRoot ~= D.Root then
            return
        end
        if not myRoot.Parent or char ~= S.users.LocalPlayer.Character or hum.Health <= 0 then
            return reset()
        end

        if not setRep(myRoot, myRoot) then return fail() end
        D.Cycling = false
        D.SyncUntil = os.clock() + D.SyncWindow
        return
    end)

    return true
end

function PositionDesync.StopDesync()
    local D = PositionDesync
    if not D.Enabled then
        return
    end

    if D.Connection then
        D.Connection:Disconnect()
        D.Connection = nil
    end
    D.Enabled = false

    D.Generation += 1
    if D.Root and D.Root.Parent then
        pcall(sethiddenproperty, D.Root, D.Property, nil)
    end
    D.Root = nil
    D.Cycling = false
    D.SyncUntil = 0

    if D.SavedRate ~= nil then
        for _, v in ipairs({ tostring(D.SavedRate), D.SavedRate }) do
            pcall(setfflag, D.Flag, v)
            local ok, current = pcall(getfflag, D.Flag)
            if ok and tonumber(current) == D.SavedRate then
                break
            end
        end
    end
end

UI.Defense.P:AddToggle("PositionDesync",{
    Text = "<b>Position Desync</b>",
    Default = false,
    Disabled = false,
    Callback = function(v)
        if v then
            PositionDesync.StartDesync()
        else
            PositionDesync.StopDesync()
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- LoopTP -- 
U2.LoopTP = {Enabled = false, Thread = nil}
UI.Defense.P:AddToggle("LoopTP", {
    Text = "<b>Loop TP</b>",
    Default = false,
    Callback = function(Value)
        U2.LoopTP.Enabled = Value

        if not Value then
            return
        end

        U2.LoopTP.Thread = task.spawn(function()
            local _, Root = F.GetCharacter()
            local OriginalCFrame = Root and Root.CFrame

            while U2.LoopTP.Enabled do
                local Character, HRP = F.GetCharacter()

                if Character and HRP then
                    HRP.CFrame = CFrame.new(math.random(-1000, 1000), -7.35, math.random(-1000, 1000))
                end

                task.wait()
            end

            local _, CurrentRoot = F.GetCharacter()

            if CurrentRoot and OriginalCFrame then
                CurrentRoot.CFrame = OriginalCFrame
            end
        end)
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Void -- 
U2.AV = {Conn = nil}
AntiVoid = UI.Defense.P:AddToggle("AntiVoid", {
    Text = "<b>Anti-Void</b>",
    Default = true,
    Callback = function(v)
        if v then
			U2.AV.Conn = S.rs.Heartbeat:Connect(function()
                local char = U1.Player.Character or U1.Player.CharacterAdded:Wait()
                local hrp = char:FindFirstChild("HumanoidRootPart", true)
                if hrp and hrp.Position.Y < -40 then
                    hrp.CFrame = CFrame.new(0, 0, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end)
		else
            if U2.AV.Conn then
                U2.AV.Conn:Disconnect()
                U2.AV.Conn = nil
            end
		end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
UI.Defense.P:AddToggle("RemoveVoid", {
    Text = "<b>Remove Void</b>",
    Default = true,
    Callback = function(v)
        workspace.FallenPartsDestroyHeight = v and 0/0 or -100
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Anti-Fling -- 
U2.AFO = {
    Enabled = false,
    Saved = setmetatable({}, { __mode = "k" }),
    Groups = setmetatable({}, { __mode = "k" }),
    Conns = {},
    Hooked = {},
    Bound = false,
    Bind = "KortonicAntiFling",
    Group = "PlotPlayers",
    Limbs = { "Head", "Torso", "HumanoidRootPart", "Left Arm", "Right Arm", "Left Leg", "Right Leg" },
}

function U2.AFO.Protect(part)
    if not part:IsA("BasePart") then return end
    if U2.AFO.Saved[part] == nil then
        U2.AFO.Saved[part] = part.CanCollide
    end
    part.CanCollide = false
end

function U2.AFO.SetGroups(char)
    if not char then return end
    for _, name in ipairs(U2.AFO.Limbs) do
        local limb = char:FindFirstChild(name)
        if limb and limb:IsA("BasePart") then
            if U2.AFO.Groups[limb] == nil then
                U2.AFO.Groups[limb] = limb.CollisionGroup
            end
            if limb.CollisionGroup ~= U2.AFO.Group then
                limb.CollisionGroup = U2.AFO.Group
            end
        end
    end
end

function U2.AFO.Enforce()
    for part in pairs(U2.AFO.Saved) do
        if part.Parent and part.CanCollide then
            part.CanCollide = false
        end
    end
    U2.AFO.SetGroups(U1.Player.Character)
end

function U2.AFO.Hook(folder)
    if U2.AFO.Hooked[folder] then return end
    if folder.Name == U1.Player.Name .. "SpawnedInToys" then return end
    if not folder.Name:match("SpawnedInToys$") then return end

    U2.AFO.Hooked[folder] = true

    for _, d in ipairs(folder:GetDescendants()) do
        U2.AFO.Protect(d)
    end

    table.insert(U2.AFO.Conns, folder.DescendantAdded:Connect(function(d)
        if U2.AFO.Enabled then
            U2.AFO.Protect(d)
        end
    end))
end

function U2.AFO.Stop()
    for _, c in ipairs(U2.AFO.Conns) do
        c:Disconnect()
    end
    table.clear(U2.AFO.Conns)
    table.clear(U2.AFO.Hooked)

    if U2.AFO.Bound then
        S.rs:UnbindFromRenderStep(U2.AFO.Bind)
        U2.AFO.Bound = false
    end

    for part, collide in pairs(U2.AFO.Saved) do
        if part.Parent then
            part.CanCollide = collide
        end
    end
    table.clear(U2.AFO.Saved)

    for limb, group in pairs(U2.AFO.Groups) do
        if limb.Parent then
            limb.CollisionGroup = group
        end
    end
    table.clear(U2.AFO.Groups)
end

function U2.AFO.Start()
    for _, child in ipairs(workspace:GetChildren()) do
        U2.AFO.Hook(child)
    end

    table.insert(U2.AFO.Conns, workspace.ChildAdded:Connect(function(child)
        if U2.AFO.Enabled then
            U2.AFO.Hook(child)
        end
    end))

    table.insert(U2.AFO.Conns, U1.Player.CharacterAdded:Connect(function(char)
        if not U2.AFO.Enabled then return end
        char:WaitForChild("Torso", 5)
        U2.AFO.SetGroups(char)
    end))

    U2.AFO.SetGroups(U1.Player.Character)

    U2.AFO.Bound = true
    S.rs:BindToRenderStep(U2.AFO.Bind, Enum.RenderPriority.First.Value, U2.AFO.Enforce)
    table.insert(U2.AFO.Conns, S.rs.Stepped:Connect(U2.AFO.Enforce))
    table.insert(U2.AFO.Conns, S.rs.Heartbeat:Connect(U2.AFO.Enforce))
end

UI.Defense.P:AddToggle("AntiFlingObjects", {
    Text = "<b>Anti-Fling [Noclip Objects]</b>",
    Default = false,
    Callback = function(v)
        U2.AFO.Enabled = v
        U2.AFO.Stop()
        if v then
            U2.AFO.Start()
        end
    end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})
-- Counter-Attack -- 
U2.CA = {
    Enabled = false,
    Type = "Kill",
    Conn = nil,
    Busy = false,
    Methods = {},
}

function U2.CA.Held(phrp, duration, step)
    local t = tick()
    while phrp.Parent and F.IsPartOwner(phrp) and tick() - t < duration do
        step()
        S.rs.Heartbeat:Wait()
    end
end

function U2.CA.Methods.Grab(phrp)
    local _, hrp = F.GetCharacter()
    if not hrp then return end
    U2.CA.Held(phrp, 4, function()
        F.ResetVelocity(phrp)
        phrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -4)
    end)
end

function U2.CA.Methods.Kill(phrp)
    F.ResetVelocity(phrp)
    AntiVoid:SetValue(false)
    workspace.FallenPartsDestroyHeight = -10003
    phrp.CFrame = CFrame.new(phrp.Position.X, -10000, phrp.Position.Z)
        task.delay(0.05, function()
        AntiVoid:SetValue(true)
    end)
end

function U2.CA.Methods.Void(phrp)
    F.ResetVelocity(phrp)
    phrp.CFrame = CFrame.new(phrp.Position.X, 2e+38, phrp.Position.Z)
end

U2.CA.Methods["Delete Limbs"] = function(phrp)
    local pchar = phrp.Parent
    if not pchar then return end

    R.Ragdoll:FireServer(phrp, 0.35)
    local human = pchar:FindFirstChildOfClass("Humanoid")
    local ragdolled = human and human:FindFirstChild("Ragdolled")
    local t = tick()
    while ragdolled and not ragdolled.Value and tick() - t < 0.5 do
        task.wait()
    end

    U2.CA.Held(phrp, 0.4, function()
        for _, child in ipairs(pchar:GetChildren()) do
            if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" and child.Name ~= "Torso" then
                child.CFrame = CFrame.new(0, -100000, 0)
                F.ResetVelocity(child)
            end
        end
    end)
end

function U2.CA.Methods.Fling(phrp)
    U2.CA.Held(phrp, 0.6, function()
        phrp.AssemblyAngularVelocity = Vector3.new(0, 5000, 0)
        phrp.AssemblyLinearVelocity = Vector3.new(
            math.random(-1, 1) * 10000,
            10000,
            math.random(-1, 1) * 10000
        )
    end)
end

U2.CA.Methods["Teleport to Spawn"] = function(phrp)
    local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
    local cf = spawn and (spawn.CFrame + Vector3.new(0, 5, 0)) or workspace.Waypoints.TudorHouse.CFrame
    F.ResetVelocity(phrp)
    phrp.CFrame = cf
    task.wait(0.1)
end

function U2.CA.Methods.Anchor(phrp)
    local home = phrp.CFrame
    U2.CA.Held(phrp, 6, function()
        F.ResetVelocity(phrp)
        phrp.CFrame = home
    end)
end

function U2.CA.GetGrabber()
    local char = U1.Player.Character
    local head = char and char:FindFirstChild("Head")
    local po = head and head:FindFirstChild("PartOwner")
    if not po or po.Value == U1.Player.Name then return end
    return S.users:FindFirstChild(po.Value)
end

function U2.CA.Attack(plr)
    if U2.CA.Busy then return end
    U2.CA.Busy = true

    local _, hrp, hum = F.GetCharacter()
    local pchar = plr and plr.Character
    local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
    local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")

    if not (hrp and hum and phum and phrp) or hum.Health <= 0 or phum.Health <= 0 then
        U2.CA.Busy = false
        return
    end

    local far = (hrp.Position - phrp.Position).Magnitude >= 31
    if far then F.GhostStart(hrp) end

    local start = tick()
    repeat
        if hum.Health <= 0 or phum.Health <= 0 or not phrp.Parent then break end
        if far then
            U2.Ghost.Target = CFrame.new(phrp.Position - Vector3.new(0, 8, 0))
        end
        S.rs.Heartbeat:Wait()
        F.SnoPart(phrp, far and U2.Ghost.Target or nil)
    until F.IsPartOwner(phrp) or tick() - start > 1.5

    U2.Ghost.Target = nil
    if far then F.GhostStop() end
    R.dgl:FireServer(phrp)

    local method = U2.CA.Methods[U2.CA.Type]
    if method and F.IsPartOwner(phrp) then
        pcall(method, phrp)
    end

    U2.CA.Busy = false
end
UI.Defense.CA:AddDivider("Consequences")
UI.Defense.CA:AddDropdown("Consequences", {
    Text = "Consequences",
    Values = { "Grab", "Kill", "Void", "Delete Limbs", "Fling", "Teleport to Spawn", "Anchor" },
    Default = "Kill",
    Multi = false,
    Callback = function(v)
        U2.CA.Type = v
    end
})
UI.Defense.CA:AddToggle("CounterAttack", {
    Text = "<b>Counter-Attack</b>",
    Default = false,
    Callback = function(v)
        U2.CA.Enabled = v

        if U2.CA.Conn then
            U2.CA.Conn:Disconnect()
            U2.CA.Conn = nil
        end

        if not v then return end

        U2.CA.Conn = U1.Held:GetPropertyChangedSignal("Value"):Connect(function()
            if not (U2.CA.Enabled and U1.Held.Value) then return end

            task.spawn(function()
                local plr
                local t = tick()
                repeat
                    plr = U2.CA.GetGrabber()
                    if plr then break end
                    task.wait(0.03)
                until tick() - t > 0.5

                if plr and U2.CA.Enabled then
                    U2.CA.Attack(plr)
                end
            end)
        end)
    end
})
-- Third Party -- 
local ThirdParty = {
    Protected = {},
    Grabbed = {},
    Shurikens = {},
    Exploded = {},
    AntiGrab = false,
    AntiKick = false,
    AntiExplode = false,
    AntiGrabThread = nil,
    AntiKickThread = nil,
    AntiExplodeThread = nil,
    -- Config
    AntiKickHLFillColor = Color3.fromRGB(255, 255, 255),
    AntiKickHLOlColor = Color3.fromRGB(255, 255, 255),
    AntiKickHLTrans = 0.8,
}

ThirdParty.ClearKunai = function(plr)
    local kunai = ThirdParty.Shurikens[plr]
    if kunai then
        R.DestroyToy:FireServer(kunai)
        ThirdParty.Shurikens[plr] = nil
    end
end

ThirdParty.ClearAllKunai = function()
    for plr in pairs(ThirdParty.Shurikens) do
        ThirdParty.ClearKunai(plr)
    end
end
UI.Defense.TP:AddDivider("Select Players")
U2.OldTargets = {}
UI.Defense.TP:AddDropdown({
    Text = "<b>Select Players</b>",
    SpecialType = "Player",
    Multi = true,
    Searchable = true,
    ExcludeLocalPlayer = true,
    EnablePlayerImages = true,
    MaxVisibleDropdownItems = 4,
    AllowNull = true,
    Icon = "users",
    Callback = function(I)
        for plr in pairs(ThirdParty.Protected) do
            if not I[plr] then
                ThirdParty.ClearKunai(plr)
            end
        end

        ThirdParty.Protected = I

        for plr in pairs(I) do
            U2.OldTargets[plr.UserId] = U2.OldTargets[plr.UserId] or {}
            U2.OldTargets[plr.UserId].ThirdParty = true
        end
    end
})
UI.Defense.TP:AddDivider("Anti's")
UI.Defense.TP:AddToggle("TPAntiGrab",{
    Text = "<b>Anti-Grab</b>",
    Default = false,
    Callback = function(v)
        ThirdParty.AntiGrab = v
        if ThirdParty.AntiGrabThread then
            task.cancel(ThirdParty.AntiGrabThread)
            ThirdParty.AntiGrabThread = nil
        end

        table.clear(ThirdParty.Grabbed)
        F.GhostStop()

        local cancelChar = U1.Player.Character
        F.UnfloatMe(cancelChar and cancelChar:FindFirstChild("HumanoidRootPart"))
        F.StopNoclip()

        if not v then return end

        ThirdParty.AntiGrabThread = task.spawn(function()
            while ThirdParty.AntiGrab do
                local char = U1.Player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")

                if not hum or not hrp or hum.Health <= 0 then
                    task.wait()
                    continue
                end

                local grabbedAny = false

                for plr in pairs(ThirdParty.Protected) do
                    local pchar = plr.Character
                    local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                    local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")
                    local phead = pchar and pchar:FindFirstChild("Head")

                    if not phum or phum.Health <= 0 or not phrp or not phead then
                        task.wait()
                        continue
                    end

                    local PartOwner = phead:FindFirstChild("PartOwner")

                    if PartOwner and PartOwner.Value ~= U1.Player.Name
                        and not ThirdParty.Grabbed[plr] then

                        ThirdParty.Grabbed[plr] = {
                            TheirHome = phrp.CFrame
                        }

                        if not grabbedAny then
                            F.GhostStart(hrp)
                            F.FloatMe(hrp)
                            F.StartNoclip()
                        end

                        grabbedAny = true
                    end
                end

                if grabbedAny then
                    local visited = {}

                    for plr, data in pairs(ThirdParty.Grabbed) do
                        local pchar = plr.Character
                        local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                        local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")

                        if not phum or phum.Health <= 0 or not phrp then
                            ThirdParty.Grabbed[plr] = nil
                            continue
                        end

                        local far = (hrp.Position - phrp.Position).Magnitude >= 31
                        local start = tick()

                        repeat
                            if hum.Health <= 0 or phum.Health <= 0 then break end

                            local target = CFrame.new(phrp.Position - Vector3.new(0, 8, 0))
                            if far then
                                U2.Ghost.Target = target
                            end

                            S.rs.Heartbeat:Wait()
                            F.SnoPart(phrp, far and target or nil)
                        until F.IsPartOwner(phrp) or tick() - start > 1.5

                        U2.Ghost.Target = nil
                        R.dgl:FireServer(phrp)

                        table.insert(visited, {
                            Root = phrp,
                            Home = data.TheirHome
                        })
                    end

                    for _, info in ipairs(visited) do
                        local phrp = info.Root
                        local home = info.Home

                        task.spawn(function()
                            while phrp.Parent and isnetworkowner(phrp) do
                                phrp.AssemblyLinearVelocity = Vector3.zero
                                phrp.AssemblyAngularVelocity = Vector3.zero
                                phrp.CFrame = home
                                task.wait(0.005)
                            end
                        end)
                    end

                    table.clear(ThirdParty.Grabbed)

                    F.GhostStop()
                    F.UnfloatMe(hrp)
                    F.StopNoclip()
                end

                task.wait(0.05)
            end

            table.clear(ThirdParty.Grabbed)
        end)
    end
})
UI.Defense.TP:AddToggle("TPAntiKick",{
    Text = "<b>Anti-Kick</b>",
    Default = false,
    Callback = function(v)
        ThirdParty.AntiKick = v

        if ThirdParty.AntiKickThread then
            task.cancel(ThirdParty.AntiKickThread)
            ThirdParty.AntiKickThread = nil
        end

        if not v then
            ThirdParty.ClearAllKunai()
            return
        end

        ThirdParty.AntiKickThread = task.spawn(function()
            while ThirdParty.AntiKick do
                for plr in pairs(ThirdParty.Protected) do
                    local char = U1.Player.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")

                    local pchar = plr.Character
                    local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                    local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")

                    if not phum or phum.Health <= 0 or not phrp
                        or pchar.Parent == workspace.PlotItems.PlayersInPlots then
                        ThirdParty.ClearKunai(plr)
                        continue
                    end

                    local kunai = ThirdParty.Shurikens[plr] or U1.inv:FindFirstChild(plr.Name .. "_AntiKick")

                    if kunai then
                        ThirdParty.Shurikens[plr] = kunai
                    end

                    if not kunai and U1.CanSpawn.Value and hrp then
                        local oldToys = {}

                        for _, t in ipairs(U1.inv:GetChildren()) do
                            oldToys[t] = true
                        end

                        task.spawn(function()
                            pcall(function()
                                R.SpawnToy:InvokeServer("NinjaShuriken", hrp.CFrame * CFrame.new(0, 24, 20), Vector3.zero)
                            end)
                        end)

                        repeat
                            for _, t in ipairs(U1.inv:GetChildren()) do
                                if not oldToys[t] and t.Name == "NinjaShuriken" then
                                    kunai = t
                                    break
                                end
                            end

                            task.wait(0.015)
                        until kunai or not ThirdParty.AntiKick

                        if kunai then
                            ThirdParty.Shurikens[plr] = kunai
                        end
                    end

                    if kunai then
                        kunai.Name = plr.Name .. "_AntiKick"

                        local sticky = kunai:FindFirstChild("StickyPart", true)

                        if not kunai.Parent then
                            ThirdParty.Shurikens[plr] = nil
                            continue
                        end

                        local sound = kunai:FindFirstChild("SoundPart", true)
                        local owner = sound and sound:FindFirstChild("PartOwner")

                        if sound and (not owner or owner.Value ~= U1.Player.Name) then
                            pcall(function()
                                F.SnoPart(sound)
                            end)
                        end

                        local firePart = phrp:FindFirstChild("FirePlayerPart")


                        if firePart then
                            R.Stick:FireServer(sticky, firePart, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)))
                        end

                        if not kunai:FindFirstChild("Token") then
                            local hl = Instance.new("Highlight")
                            hl.Name = "Token"
                            hl.FillColor = ThirdParty.AntiKickHLFillColor
                            hl.OutlineColor = ThirdParty.AntiKickHLOlColor
                            hl.FillTransparency = ThirdParty.AntiKickHLTrans
                            hl.Parent = kunai
                        end

                        for _, obj in ipairs(kunai:GetChildren()) do
                            if obj:IsA("BasePart") then
                                obj.CanTouch = false
                                obj.CanCollide = false
                                obj.CanQuery = false
                            end
                        end

                        if hrp and sticky and (hrp.Position - sticky.Position).Magnitude >= 30 and not sticky.StickyWeld.Part1 then
                            ThirdParty.ClearKunai(plr)
                            ThirdParty.Shurikens[plr] = nil
                            continue
                        end
                    end
                end

                task.wait(0.05)
            end

            ThirdParty.ClearAllKunai()
        end)
    end
})
UI.Defense.TP:AddToggle("TPAntiExplode",{
    Text = "<b>Anti-Explode</b>",
    Default = false,
    Callback = function(v)
        ThirdParty.AntiExplode = v
        if ThirdParty.AntiExplodeThread then
            task.cancel(ThirdParty.AntiExplodeThread)
            ThirdParty.AntiExplodeThread = nil
        end

        table.clear(ThirdParty.Exploded)
        F.GhostStop()

        local cancelChar = U1.Player.Character
        F.UnfloatMe(cancelChar and cancelChar:FindFirstChild("HumanoidRootPart"))
        F.StopNoclip()

        if not v then return end

        ThirdParty.AntiExplodeThread = task.spawn(function()
            while ThirdParty.AntiExplode do
                local char = U1.Player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")

                if not hum or not hrp or hum.Health <= 0 then
                    task.wait()
                    continue
                end

                local ExplodedAny = false

                for plr in pairs(ThirdParty.Protected) do
                    local pchar = plr.Character
                    local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                    local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")
                    local phead = pchar and pchar:FindFirstChild("Head")

                    if not phum or phum.Health <= 0 or not phrp or not phead then
                        task.wait()
                        continue
                    end

                    local Part = workspace:FindFirstChild("Part")
                    local dist = Part and Part:IsA("BasePart") and (Part.Position - phrp.Position).Magnitude

                    if F.IsRagdolled(pchar) and dist and dist < 20 and not ThirdParty.Exploded[plr] then
                        ThirdParty.Exploded[plr] = {
                            TheirHome = phrp.CFrame
                        }

                        Part:Destroy()

                        if not ExplodedAny then
                            F.GhostStart(hrp)
                            F.FloatMe(hrp)
                            F.StartNoclip()
                        end

                        ExplodedAny = true
                    end
                end

                if ExplodedAny then
                    local visited = {}

                    for plr, data in pairs(ThirdParty.Exploded) do
                        local pchar = plr.Character
                        local phum = pchar and pchar:FindFirstChildOfClass("Humanoid")
                        local phrp = pchar and pchar:FindFirstChild("HumanoidRootPart")

                        if not phum or phum.Health <= 0 or not phrp then
                            ThirdParty.Exploded[plr] = nil
                            continue
                        end

                        local far = (hrp.Position - phrp.Position).Magnitude >= 31
                        local start = tick()

                        repeat
                            if hum.Health <= 0 or phum.Health <= 0 then break end

                            local target = CFrame.new(phrp.Position - Vector3.new(0, 8, 0))
                            if far then
                                U2.Ghost.Target = target
                            end

                            S.rs.Heartbeat:Wait()
                            F.SnoPart(phrp, far and target or nil)
                        until F.IsPartOwner(phrp) or tick() - start > 1.5

                        U2.Ghost.Target = nil
                        R.dgl:FireServer(phrp)

                        table.insert(visited, {
                            Root = phrp,
                            Home = data.TheirHome
                        })
                    end

                    for _, info in ipairs(visited) do
                        local phrp = info.Root
                        local home = info.Home

                        task.spawn(function()
                            while phrp.Parent and isnetworkowner(phrp) do
                                phrp.AssemblyLinearVelocity = Vector3.zero
                                phrp.AssemblyAngularVelocity = Vector3.zero
                                phrp.CFrame = home
                                task.wait(0.005)
                            end
                        end)
                    end

                    table.clear(ThirdParty.Exploded)

                    F.GhostStop()
                    F.UnfloatMe(hrp)
                    F.StopNoclip()
                end

                task.wait(0.05)
            end

            table.clear(ThirdParty.Exploded)
        end)
    end
})

UI.Visual = {}
-- Camera --
UI.Visual.CAM = UI.Tab.Vis:AddGroupBox({Text = "Camera", Icon = "camera", Side = "Right"})
U2.CAM = {FOV = U1.Camera.FieldOfView,
    Enabled = false,
    Conn = nil,
    Tween = nil,
    ZoomValue = nil,
    ZoomConn = nil,
    CameraMode = U1.Player.CameraMode,
    MinZoom = U1.Player.CameraMinZoomDistance,
    MaxZoom = U1.Player.CameraMaxZoomDistance,
}
UI.Visual.CAM:AddSlider({
    Text = "<b>Field Of View</b>",
    Default = U2.CAM.FOV,
    Min = 30,
    Max = 120,
    Rounding = 1,
    Compact = true,
    Callback = function(v)
        U2.CAM.FOV = v
        F.Tween(U1.Camera, {
            FieldOfView = v
        }, 0.3)
    end
})
-- Third-Person --
function F.ThirdPerson(Value)
    local T = U2.CAM
    local Player = U1.Player
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")

    T.Enabled = Value

    if T.Tween then
        T.Tween:Cancel()
        T.Tween = nil
    end

    if T.ZoomConn then
        T.ZoomConn:Disconnect()
        T.ZoomConn = nil
    end

    if T.ZoomValue then
        T.ZoomValue:Destroy()
        T.ZoomValue = nil
    end

    local function SetZoom(Target, Min, Max)
        local Start = Player.CameraMinZoomDistance
        local Zoom = Instance.new("NumberValue")
        Zoom.Value = Start
        T.ZoomValue = Zoom

        T.ZoomConn = Zoom:GetPropertyChangedSignal("Value"):Connect(function()
            Player.CameraMinZoomDistance = Zoom.Value
            Player.CameraMaxZoomDistance = Zoom.Value
        end)

        T.Tween = TweenService:Create(
            Zoom,
            TweenInfo.new(0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            {Value = Target}
        )

        T.Tween:Play()

        T.Tween.Completed:Once(function()
            if T.ZoomValue ~= Zoom then return end

            T.ZoomConn:Disconnect()
            T.ZoomConn = nil

            Player.CameraMinZoomDistance = Min
            Player.CameraMaxZoomDistance = Max

            Zoom:Destroy()
            T.ZoomValue = nil
        end)
    end

    if Value then
        local Character = Player.Character
        local Head = Character and Character:FindFirstChild("Head")
        if not Head then return end

        T.CameraMode = Player.CameraMode
        T.MinZoom = Player.CameraMinZoomDistance
        T.MaxZoom = Player.CameraMaxZoomDistance

        Player.CameraMode = Enum.CameraMode.Classic

        SetZoom(18, 0.5, 128)

        T.Conn = RunService.RenderStepped:Connect(function()
            local Char = Player.Character
            local H = Char and Char:FindFirstChild("Head")
            if not H then return end

            local Dist = (workspace.CurrentCamera.CFrame.Position - H.Position).Magnitude
            local Controls = Player.PlayerGui:FindFirstChild("ControlsGui")
            local PCFrame = Controls and Controls:FindFirstChild("PCFrame")
            local StopRotating = PCFrame and PCFrame:FindFirstChild("StopRotating")

            local Invis = Dist < 1.5 or (StopRotating and StopRotating.Visible)

            for _, Obj in ipairs(Char:GetDescendants()) do
                if Obj:IsA("BasePart")
                    and Obj.Name ~= "HumanoidRootPart"
                    and Obj.Name ~= "FirePlayerPart"
                    and Obj.Name ~= "RagdollTouchedHitbox"
                    and Obj.Name ~= "KeyboardPart"
                    and Obj.Name ~= "CamPart"
                    and Obj.Name ~= "RagdollLimbPart"
                    and not (Obj.Name == "Handle" and Obj.Parent and Obj.Parent.Name == "TypingKeyboardMyWorld") then

                    Obj.Transparency = Invis and 1 or 0
                    Obj.LocalTransparencyModifier = Invis and 1 or 0
                end
            end
        end)
    else
        if T.Conn then
            T.Conn:Disconnect()
            T.Conn = nil
        end

        Player.CameraMode = T.CameraMode
        
        if T.MinZoom < 0.5 then
            SetZoom(18, T.MinZoom, T.MaxZoom)
        else
            SetZoom(0.5, T.MinZoom, T.MaxZoom)
        end
    end
end

UI.Visual.CAM:AddToggle("ThirdPerson", {
    Text = "<b>Third Person</b>",
    Default = false,
    Callback = F.ThirdPerson
}):AddKeybind({
    Default = Enum.KeyCode.Three,
    Mode = "Toggle",
    SyncToggleState = true,
})
UI.Visual.CAM:AddToggle("CameraNoclip", {
	Text = "<b>Camera No-Clip</b>",
	Default = false,
	Callback = function(v)
		U1.Player.DevCameraOcclusionMode = v and Enum.DevCameraOcclusionMode.Invisicam or Enum.DevCameraOcclusionMode.Zoom
	end
}):AddKeybind({
    Default = nil,
    Mode = "Toggle",
    SyncToggleState = true,
})

-- Keybinds --
UI.Keybinds = {}

UI.Keybinds.Player = UI.Tab.Key:AddGroupBox({Text = "Player", Icon = "person", Side = "Left"})

-- Teleport --


-- Smooth Click TP --
UI.Keybinds.ClickTPCount = 0
UI.Keybinds.Player:AddLabel({
    Text = "<b>Click TP</b>",
    Position = "Left",
}):AddKeybind("ClickTP", {
    Default = Enum.KeyCode.Z,
    Mode = "Press",
    Callback = function()
        local Mouse = U1.Player:GetMouse()

        if not Mouse.Target then
            return
        end

        UI.Keybinds.ClickTPCount += 1
        local CurrentCount = UI.Keybinds.ClickTPCount

        local _, Root = F.GetCharacter()
        Root = Root and (Root.AssemblyRootPart or Root)

        local Hit = Mouse.Hit

        if not Root or not Hit then
            return
        end

        local StartPosition = Root.Position
        local TargetPosition = Hit.Position + Vector3.new(0, 3, 0)
        local Rotation = Root.CFrame - Root.Position

        local StartTime = tick()

        while true do
            if CurrentCount ~= UI.Keybinds.ClickTPCount then
                return
            end

            local Alpha = math.min((tick() - StartTime) / 0.3, 1)
            local EasedAlpha = Alpha * (2 - Alpha)

            Root.CFrame = CFrame.new(
                StartPosition:Lerp(TargetPosition, EasedAlpha)
            ) * Rotation

            task.wait()

            if EasedAlpha >= 1 then
                break
            end
        end
    end
})

UI.Keybinds.Player:AddLabel({
    Text = "<b>Reset</b>",
    Position = "Left",
}):AddKeybind("ClickReset", {
    Default = nil,
    Mode = "Press",
    Callback = function()
        local _, _, hum = F.GetCharacter()
        if hum and hum.Health > 0 then
            hum:ChangeState(Enum.HumanoidStateType.Dead)
        end
    end
})
U2.ZOOM = {
    Enabled = false,
    FOV = 20,
    MinFOV = 10,
    MaxFOV = 120,
    Step = 5,
    CameraSmoothness = 9,
    CFrame = nil,
}
function F.UpdateZoomCamera(dt)
    local T = U2.ZOOM
    local Camera = U1.Camera

    if not T.Enabled or Camera.CameraType == Enum.CameraType.Scriptable then
        T.CFrame = nil
        return
    end

    local Current = Camera.CFrame

    if not T.CFrame then
        T.CFrame = Current
        return
    end

    T.CFrame = T.CFrame:Lerp(
        Current,
        math.clamp(1 - math.exp(-T.CameraSmoothness * (dt or 1 / 60)), 0, 1)
    )

    Camera.CFrame = T.CFrame
end

UI.Keybinds.Player:AddLabel({
    Text = "<b>Zoom</b>",
    Position = "Left",
}):AddKeybind("HoldZoom", {
    Mode = "Hold",
    Callback = function(Value)
        local Z = U2.ZOOM
        local Camera = U1.Camera

        Z.Enabled = Value

        pcall(function()
            S.rs:UnbindFromRenderStep("RSCZoom")
        end)

        if Value then
            Z.CFrame = Camera.CFrame

            S.rs:BindToRenderStep(
                "RSCZoom",
                Enum.RenderPriority.Camera.Value + 1,
                F.UpdateZoomCamera
            )

            F.Tween(Camera, { FieldOfView = Z.FOV }, 0.55)
        else
            Z.CFrame = nil

            F.Tween(Camera, { FieldOfView = U2.CAM.FOV }, 0.55)
        end
    end
})


-- remove gucci plr --
U2.RemoveGucci = {
    Busy = {},
    Seated = setmetatable({}, { __mode = "k" }),
    Config = {Ragdoll = true}
}

function U2.RemoveGucci.ResetSeat(seat)
    U2.RemoveGucci.Seated[seat] = nil
end

function U2.RemoveGucci.Run(plr)
    local G = U2.RemoveGucci

    if not plr or plr == U1.Player or G.Busy[plr] then
        return false
    end

    G.Busy[plr] = true

    local success, err = pcall(function()
        local char, root, hum = F.GetCharacter()
        local targetChar = plr.Character
        local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
        local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

        if U2.AntiGrabGucci.Config.Enabled then
            return
        end

        if not (char and root and hum and hum.Health > 0) then
            return
        end

        local inventory = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
        local plotInventory

        local plots = workspace:FindFirstChild("Plots")
        local plotItems = workspace:FindFirstChild("PlotItems")

        if plots and plotItems then
            for _, plot in ipairs(plots:GetChildren()) do
                local sign = plot:FindFirstChild("PlotSign")
                local owners = sign and sign:FindFirstChild("ThisPlotsOwners")

                if owners then
                    for _, owner in ipairs(owners:GetChildren()) do
                        if owner:IsA("StringValue") and owner.Value == plr.Name then
                            plotInventory = plotItems:FindFirstChild(plot.Name)
                            break
                        end
                    end
                end

                if plotInventory then break end
            end
        end

        if not (inventory or plotInventory) then return end

        local handled = false

        local function removeSeat(seat)
            if not (seat and seat.Parent)
                or G.Busy[seat]
                or G.Seated[seat]
                or not (seat:IsA("Seat") or seat:IsA("VehicleSeat"))
                or seat.Occupant then
                return
            end

            handled = true
            G.Busy[seat] = true

            local welded = false
            local controlRemoved = false

            if G.Config.Ragdoll and targetRoot then
                pcall(F.Sno, targetRoot, 1.5)
            end

            if hum.Sit then
                hum.Sit = false
                task.wait(0.1)
            end

            local controlWatcher = char.ChildAdded:Connect(function(child)
                if child:IsA("LocalScript")
                    and child.Name:lower():find("control") then

                    child.Enabled = false
                    child:Destroy()
                    controlRemoved = true
                end
            end)

            local weldWatcher = seat.ChildAdded:Connect(function(child)
                if child.Name == "SeatWeld" then
                    child.Enabled = false
                    child:Destroy()
                    welded = true
                end
            end)

            local started = os.clock()

            repeat
                seat:Sit(hum)
                task.wait()
            until welded
                or os.clock() - started > 0.5
                or not seat.Parent
                or hum.Health <= 0

            hum.Sit = false

            if welded then
                local waitStarted = os.clock()

                while not controlRemoved
                    and char.Parent
                    and hum.Health > 0
                    and os.clock() - waitStarted < 0.5 do
                    task.wait()
                end
            end

            controlWatcher:Disconnect()
            weldWatcher:Disconnect()
            G.Busy[seat] = nil

            if not welded then
                hum.Sit = true
                task.wait(0.05)
                hum.Sit = false
                return
            end

            G.Seated[seat] = true

            local rearm
            rearm = seat.ChildAdded:Connect(function(child)
                local _, currentRoot = F.GetCharacter()

                if child.Name == "SeatWeld" and child.Part1 ~= currentRoot then
                    G.Seated[seat] = nil
                    rearm:Disconnect()
                end
            end)
        end

        local seatPart = targetHum and targetHum.SeatPart

        if seatPart and not targetHum.Sit then
            G.Seated[seatPart] = nil
            removeSeat(seatPart)
            return
        end

        local function scan(folder)
            if not folder then return end

            for _, toy in ipairs(folder:GetChildren()) do
                if toy:IsA("Model") then
                    local seat = toy:FindFirstChildWhichIsA("VehicleSeat")
                        or toy:FindFirstChildWhichIsA("Seat")

                    if seat then
                        removeSeat(seat)
                    end
                end
            end
        end

        scan(inventory)
        scan(plotInventory)

        if not handled then
            UI.Notif("Kortonic", plr.Name .. ": Does not have Gucci!", 5)
        end
    end)

    G.Busy[plr] = nil

    if not success then
        warn("[Remove Gucci] " .. tostring(err))
    end

    return success
end

UI.Keybinds.Player:AddLabel({
    Text = "<b>Remove Gucci Plr</b>",
    Position = "Left",
}):AddKeybind("RemoveGucciPlr", {
    Default = nil,
    Mode = "Press",
    Callback = function()
        local target = F.GetTarget()
        if not target then return end

        local character = target:FindFirstAncestorOfClass("Model")
        local plr = character and S.users:GetPlayerFromCharacter(character)

        if not plr or plr == U1.Player then return end

        U2.RemoveGucci.Run(plr)
    end
})
-- Sit on Blobman --
U2.SOB = {
    Enabled = false,
    Vehicle = nil,
    Seat = nil,
    Thread = nil,
}

function U2.SOB.StopSitOnBlobman()
    local T = U2.SOB
    local Vehicle = T.Vehicle
    local Humanoid = select(3, F.GetCharacter())

    if Humanoid and T.Seat and Humanoid.SeatPart == T.Seat then
        Humanoid.Sit = false
    end

    if Vehicle then
        U2.AntiGrabGucci.State.Reserved[Vehicle] = nil
        if Vehicle.Parent then
            R.DestroyToy:FireServer(Vehicle)
        end
    end

    T.Vehicle = nil
    T.Seat = nil
end

function U2.SOB.SitOnBlobman()
    local T = U2.SOB

    local _, _, Hum = F.GetCharacter()
    if not Hum or Hum.Sit then return end

    if U2.AntiGrabGucci.Config.Enabled then
        UI.Notif("Kortonic", "You have gucci!", 5)
        return
    end

    if T.Thread then return end
    U2.SOB.StopSitOnBlobman()

    T.Thread = task.spawn(function()
        local Success, Error = pcall(function()
            local Character, Root, Humanoid = F.GetCharacter()
            if not (Character and Root and Humanoid and Humanoid.Health > 0) then
                return
            end

            local Vehicle = F.SpawnToy("CreatureBlobman", Root.CFrame)
            if not Vehicle then return end

            T.Vehicle = Vehicle

            local Seat = Vehicle:WaitForChild("VehicleSeat", 3)
            if not Seat then return end

            T.Seat = Seat
            Seat:Sit(Humanoid)

            local Started = os.clock()
            repeat
                S.rs.Heartbeat:Wait()
            until Humanoid.SeatPart == Seat
                or os.clock() - Started > 1.5

            if Humanoid.SeatPart ~= Seat then
                UI.Notif("Kortonic", "Couldn't sit on Blobman.", 5)
                return
            end

            while Vehicle.Parent
                and Humanoid.Parent
                and Humanoid.Health > 0
                and Humanoid.SeatPart == Seat do
                task.wait(0.1)
            end
        end)

        U2.SOB.StopSitOnBlobman()
        T.Thread = nil

        if not Success then
            warn("[Sit On Blobman] " .. tostring(Error))
        end
    end)
end

UI.Keybinds.Player:AddLabel({
    Text = "<b>Seat Blobman</b>",
    Position = "Left",
}):AddKeybind("SeatBlobman",{
    Default = nil,
    Mode = "Press",
    Callback = U2.SOB.SitOnBlobman
})

UI.Lib:Initialize()
