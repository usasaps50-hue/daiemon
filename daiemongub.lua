--[[
    だいえもんHUB
    Kick + アンチ全部 + 反撃 + キック対策
    スマホ用タブUI。起動時は全部OFF。
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
local plr = LocalPlayer
local RS = ReplicatedStorage

local function Notify(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title or "だいえもんHUB",
            Text = text or "",
            Duration = duration or 3,
        })
    end)
end

local warned = {}
local function warnOnce(key, text)
    if warned[key] then return end
    warned[key] = true
    Notify("だいえもんHUB", text, 4)
end
plr.CharacterAdded:Connect(function()
    warned = {}
end)

local char, hrp, hum
local IsHeld, InPlot, InOwnedPlot, CanSpawnToy

local function sync()
    char = plr.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    hum = char and char:FindFirstChildOfClass("Humanoid")
    IsHeld = plr:FindFirstChild("IsHeld")
    InPlot = plr:FindFirstChild("InPlot")
    InOwnedPlot = plr:FindFirstChild("InOwnedPlot")
    CanSpawnToy = plr:FindFirstChild("CanSpawnToy")
end

sync()
Notify("だいえもんHUB", "起動した", 3)
plr.CharacterAdded:Connect(function()
    task.wait(0.25)
    sync()
end)

local function findNamed(name)
    local function scan(root)
        if not root then return nil end
        local ok, inst = pcall(function()
            return root:FindFirstChild(name, true)
        end)
        if ok then return inst end
        return nil
    end
    return scan(RS) or scan(plr)
end

local GrabEvents = RS:FindFirstChild("GrabEvents")
local SetNetOwner = GrabEvents and GrabEvents:FindFirstChild("SetNetworkOwner")
local SetNetworkOwner = SetNetOwner
local DestroyGrabLine = GrabEvents and GrabEvents:FindFirstChild("DestroyGrabLine")
local CreateGrabLine = GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")
local MenuToys = RS:FindFirstChild("MenuToys")
local SpawnToyRemote = MenuToys and MenuToys:FindFirstChild("SpawnToyRemoteFunction")
local DestroyToy = MenuToys and MenuToys:FindFirstChild("DestroyToy")
local CharacterEvents = RS:FindFirstChild("CharacterEvents")
local RagdollRemote = CharacterEvents and CharacterEvents:FindFirstChild("RagdollRemote")
local Struggle = findNamed("Struggle")
local StickyEvent = findNamed("StickyEvent")
local GameCorrectionsNotify = findNamed("GameCorrectionsNotify")

local RemoteCache = {}
local function refreshRemotes()
    if not RemoteCache.GrabEvents then RemoteCache.GrabEvents = RS:FindFirstChild("GrabEvents") end
    GrabEvents = RemoteCache.GrabEvents or GrabEvents
    if not RemoteCache.SetNetworkOwner and GrabEvents then RemoteCache.SetNetworkOwner = GrabEvents:FindFirstChild("SetNetworkOwner") end
    SetNetworkOwner = RemoteCache.SetNetworkOwner or SetNetworkOwner
    SetNetOwner = SetNetworkOwner
    if not RemoteCache.DestroyGrabLine and GrabEvents then RemoteCache.DestroyGrabLine = GrabEvents:FindFirstChild("DestroyGrabLine") end
    DestroyGrabLine = RemoteCache.DestroyGrabLine or DestroyGrabLine
    if not RemoteCache.CreateGrabLine then RemoteCache.CreateGrabLine = (GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")) or findNamed("CreateGrabLine") end
    CreateGrabLine = RemoteCache.CreateGrabLine or CreateGrabLine
    if not RemoteCache.MenuToys then RemoteCache.MenuToys = RS:FindFirstChild("MenuToys") end
    MenuToys = RemoteCache.MenuToys or MenuToys
    if not RemoteCache.SpawnToyRemote and MenuToys then RemoteCache.SpawnToyRemote = MenuToys:FindFirstChild("SpawnToyRemoteFunction") end
    SpawnToyRemote = RemoteCache.SpawnToyRemote or SpawnToyRemote
    if not RemoteCache.DestroyToy and MenuToys then RemoteCache.DestroyToy = MenuToys:FindFirstChild("DestroyToy") end
    DestroyToy = RemoteCache.DestroyToy or DestroyToy
    if not RemoteCache.CharacterEvents then RemoteCache.CharacterEvents = RS:FindFirstChild("CharacterEvents") end
    CharacterEvents = RemoteCache.CharacterEvents or CharacterEvents
    if not RemoteCache.RagdollRemote and CharacterEvents then RemoteCache.RagdollRemote = CharacterEvents:FindFirstChild("RagdollRemote") end
    RagdollRemote = RemoteCache.RagdollRemote or RagdollRemote
    if not RemoteCache.Struggle then RemoteCache.Struggle = findNamed("Struggle") end
    Struggle = RemoteCache.Struggle or Struggle
    if not RemoteCache.StickyEvent or (RemoteCache.StickyEvent and RemoteCache.StickyEvent.Name ~= "StickyPartEvent") then
        local pe = RS:FindFirstChild("PlayerEvents")
        RemoteCache.StickyEvent = (pe and pe:FindFirstChild("StickyPartEvent")) or findNamed("StickyPartEvent") or RemoteCache.StickyEvent
    end
    StickyEvent = RemoteCache.StickyEvent or StickyEvent
    if not RemoteCache.GameCorrectionsNotify then RemoteCache.GameCorrectionsNotify = findNamed("GameCorrectionsNotify") end
    GameCorrectionsNotify = RemoteCache.GameCorrectionsNotify or GameCorrectionsNotify
end

local function lagScripts()
    local ps = plr:FindFirstChild("PlayerScripts")
    if not ps then return nil, nil end
    return ps:FindFirstChild("CharacterAndBeamMove"), ps:FindFirstChild("StickyPartsTouchDetection")
end

local function FWD(parent, name, t)
    if not parent then return nil end
    local inst = parent:FindFirstChild(name)
    if inst then return inst end
    local ok, res = pcall(function()
        return parent:WaitForChild(name, t or 5)
    end)
    if ok then return res end
    return nil
end

local lastNetOwner = 0
local function sno(part, cf)
    if tick() - lastNetOwner < 0.01 then return end
    lastNetOwner = tick()
    refreshRemotes()
    if SetNetworkOwner and part then
        pcall(function()
            SetNetworkOwner:FireServer(part, cf or part.CFrame)
        end)
    end
end

local function fireStruggle(...)
    refreshRemotes()
    if not Struggle then
        warnOnce("Struggle", "Struggle が見つからない")
        return
    end
    local args = { ... }
    pcall(function()
        if #args > 0 then
            Struggle:FireServer(table.unpack(args))
        else
            Struggle:FireServer()
        end
    end)
end

local function fireRagdoll(root, n)
    refreshRemotes()
    if RagdollRemote and root then
        pcall(function()
            RagdollRemote:FireServer(root, n)
        end)
    end
end

local function fireSticky(sticky, target, cf)
    refreshRemotes()
    if not StickyEvent or StickyEvent.Name ~= "StickyPartEvent" then
        local pe = RS:FindFirstChild("PlayerEvents")
        StickyEvent = (pe and pe:FindFirstChild("StickyPartEvent")) or findNamed("StickyPartEvent") or findNamed("StickyEvent")
    end
    if not StickyEvent then
        warnOnce("Sticky", "StickyPartEvent が見つからない")
        return
    end
    if sticky and target then
        pcall(function()
            StickyEvent:FireServer(sticky, target, cf)
        end)
    end
end

local cons = {}
function cons:disc(name)
    local c = self[name]
    if typeof(c) == "RBXScriptConnection" then
        pcall(function() c:Disconnect() end)
    end
    self[name] = nil
end
function cons:add(name, c)
    self:disc(name)
    self[name] = c
    return c
end
function cons:discAll()
    local names = {}
    for name, c in pairs(self) do
        if typeof(c) == "RBXScriptConnection" then
            table.insert(names, name)
        end
    end
    for _, name in ipairs(names) do
        self:disc(name)
    end
end

local etc = {
    originalVoidHeight = nil,
    Bananans = {},
    AntiBananaCon = {},
    paintPartsBackup = {},
    paintConnections = {},
}
local bools = {
    AntigrabRGProc = false,
    Antbananadest = false,
    AntiInputT = false,
}

local S = {}

local function ZeroVelocity(p)
    if p then
        pcall(function()
            p.AssemblyLinearVelocity = Vector3.zero
            p.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end

local selectedPlayer = nil
local isKicking = false
local kickConn = nil
local currentBlobman = nil
local kickVisual = nil
local kickClean = {}
local Ex = { blob = false, kill1 = false, kill2 = false, spam = false, apis = {}, killMoveLock = false }

local centerY = 75
local radius = 16
local spinSpeed = 2.5

local antiLagEnabled = false
local counterKillEnabled = false
local thirdPersonEnabled = false
local counterConn = nil

local function StopKick()
    isKicking = false
    if kickConn then
        kickConn:Disconnect()
        kickConn = nil
    end
    local clean = kickClean
    kickClean = {}
    if clean.charConn then
        pcall(function()
            clean.charConn:Disconnect()
        end)
    end
    if clean.respawnConn then
        pcall(function()
            clean.respawnConn:Disconnect()
        end)
    end
    pcall(function()
        if clean.bp then clean.bp:Destroy() end
    end)
    pcall(function()
        if clean.pcldBP then clean.pcldBP:Destroy() end
    end)
    pcall(function()
        if clean.pallet then
            refreshRemotes()
            if DestroyToy then DestroyToy:FireServer(clean.pallet) end
            clean.pallet:Destroy()
        end
    end)
    local c = plr.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if h then
        pcall(function()
            h.BreakJointsOnDeath = true
            h.PlatformStand = false
            h.Sit = false
            h.AutoRotate = true
            local weld = r and r:FindFirstChild("SeatWeld")
            if weld then weld:Destroy() end
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
    end
    if r then ZeroVelocity(r) end
    local tgt = clean.target
    if tgt and tgt.Character then
        local tr = tgt.Character:FindFirstChild("HumanoidRootPart")
        if tr then
            for _, v in ipairs(tr:GetChildren()) do
                if v.Name == "DHUB_Lock" then v:Destroy() end
            end
            ZeroVelocity(tr)
        end
        local th = tgt.Character:FindFirstChildOfClass("Humanoid")
        if th then
            pcall(function()
                th.PlatformStand = false
            end)
        end
    end
    if kickVisual then kickVisual(false) end
end
S.Kick = StopKick

local function SpawnToyReliable(ToyName)
    refreshRemotes()
    if not SpawnToyRemote then return nil end
    local myChar = plr.Character
    if not myChar then return nil end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    local folder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if not folder then
        folder = Workspace:WaitForChild(plr.Name .. "SpawnedInToys", 3)
        if not folder then return nil end
    end

    local spawned = nil
    local conn = folder.ChildAdded:Connect(function(child)
        if child.Name == ToyName then spawned = child end
    end)

    local SpawnCF = myRoot.CFrame * CFrame.new(0, 4, -6)
    pcall(function()
        SpawnToyRemote:InvokeServer(ToyName, SpawnCF, Vector3.zero)
    end)

    local start = tick()
    repeat task.wait(0.1) until spawned or (tick() - start) > 3.5
    if conn then conn:Disconnect() end
    return spawned
end

local function RemoveAntiKick(target)
    if not target then return end
    refreshRemotes()
    local folder = Workspace:FindFirstChild(target.Name .. "SpawnedInToys")
    if not folder then return end
    for _, name in ipairs({ "AntiKick", "NinjaShuriken", "NinjaKunai", "PalletLightBrown", "ragdoll", "StickyPart", "ragdoll_kick" }) do
        local toy = folder:FindFirstChild(name)
        if toy then
            local part = toy:FindFirstChild("SoundPart") or toy:FindFirstChildWhichIsA("BasePart")
            if part and SetNetOwner then
                pcall(function() SetNetOwner:FireServer(part, part.CFrame) end)
            end
            if DestroyToy then
                pcall(function() DestroyToy:FireServer(toy) end)
            end
        end
    end
end

local function GetBlobman()
    local folder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    return folder and folder:FindFirstChild("CreatureBlobman")
end

local function ForceSit(blob)
    local myChar = plr.Character
    if not myChar or not blob then return false end
    local myHum = myChar:FindFirstChildOfClass("Humanoid")
    if not myHum then return false end
    local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildOfClass("VehicleSeat")
    if not seat then return false end
    if myHum.SeatPart == seat then return true end
    pcall(function()
        local root = myChar:FindFirstChild("HumanoidRootPart")
        if root then root.CFrame = seat.CFrame * CFrame.new(0, 2.5, 0) end
        seat:Sit(myHum)
    end)
    return myHum.SeatPart == seat
end

local function SpawnBlobman()
    local exist = GetBlobman()
    if exist then
        currentBlobman = exist
        ForceSit(exist)
        return exist
    end
    local blob = SpawnToyReliable("CreatureBlobman")
    if not blob then return nil end
    currentBlobman = blob
    ForceSit(blob)
    return blob
end

local function GrabStrong(blob, targetRoot, hold)
    if not blob or not targetRoot or not blob.Parent then return false end
    local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
    if not scriptObj then return false end
    local CG = scriptObj:FindFirstChild("CreatureGrab")
    local CD = scriptObj:FindFirstChild("CreatureDrop")
    if not CG then return false end

    local ok = false
    for _, side in ipairs({ "Right", "Left" }) do
        local det = blob:FindFirstChild(side .. "Detector")
        if det then
            local weld = det:FindFirstChild(side .. "Weld") or det:FindFirstChildWhichIsA("Weld") or det:FindFirstChild("RigidConstraint")
            if weld then
                pcall(function()
                    for _ = 1, 12 do CG:FireServer(det, targetRoot, weld) end
                    if CD and not hold then CD:FireServer(weld) end
                end)
                ok = true
            end
        end
    end
    return ok
end

local function NetOwnerSpam(part, times)
    if not SetNetOwner or not part then return end
    for _ = 1, (times or 8) do
        pcall(function() SetNetOwner:FireServer(part, part.CFrame) end)
    end
end

function Ex.claimMove(part, cf)
    if not part or not cf then return end
    local char = plr.Character
    if char and (part == char or part:IsDescendantOf(char)) then return end
    local anc = part:FindFirstAncestorOfClass("Model")
    local isBlob = anc and anc.Name == "CreatureBlobman"
    pcall(function()
        part.CFrame = cf
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
        if SetNetOwner and not isBlob then
            SetNetOwner:FireServer(part, cf)
        end
    end)
end

function Ex.claimBlob(blob, rootPart, cf)
    Ex.claimMove(rootPart, cf)
end

local function ForceBreakBones(target)
    if not target or target == plr or not target.Character then return end
    local tChar = target.Character
    local tHum = tChar:FindFirstChildOfClass("Humanoid")
    local root = tChar:FindFirstChild("HumanoidRootPart")
    if not tHum or not root then return end

    pcall(function()
        tHum.BreakJointsOnDeath = false
        for _ = 1, 15 do tHum:ChangeState(Enum.HumanoidStateType.Dead) end
    end)
    if RagdollRemote then
        pcall(function()
            for _ = 1, 6 do RagdollRemote:FireServer(root, 9999) end
        end)
    end
    NetOwnerSpam(root, 8)
end

local function FindAndLockPCLD(target, center)
    if not target then return nil end
    local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not tRoot then return nil end
    local closest, closestDist = nil, 45
    for _, v in ipairs(Workspace:GetChildren()) do
        if v.Name == "PlayerCharacterLocationDetector" then
            local dist = (v.Position - tRoot.Position).Magnitude
            if dist < closestDist then closest = v closestDist = dist end
        end
    end
    if closest then
        pcall(function()
            for _ = 1, 8 do
                if SetNetOwner then SetNetOwner:FireServer(closest, CFrame.new(center)) end
            end
            closest.CFrame = CFrame.new(center)
            closest.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    return closest
end

local function SpawnPallet(pos)
    local pallet = SpawnToyReliable("PalletLightBrown")
    if not pallet then return nil, nil end
    pallet.Name = "ragdoll_kick"
    local part = pallet:FindFirstChild("SoundPart") or pallet:FindFirstChildWhichIsA("BasePart")
    if part then
        for _, v in ipairs(pallet:GetDescendants()) do
            if v:IsA("BasePart") then
                v.CanCollide = false
                v.Transparency = 0.25
            end
        end
    end
    return pallet, part
end

local function ToggleAntiLag(state)
    antiLagEnabled = state
    local line, shuri = lagScripts()
    if line then line.Enabled = not state end
    if shuri then shuri.Enabled = not state end
    Notify("Anti-Lag", state and "有効" or "無効")
end

local function getAttacker()
    local c = plr.Character
    if not c or not c:FindFirstChild("Head") then return nil end
    local owner = c.Head:FindFirstChild("PartOwner")
    if not owner or not owner:IsA("StringValue") then return nil end
    return Players:FindFirstChild(owner.Value)
end

local function pKill(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    pcall(function()
        if SetNetOwner then SetNetOwner:FireServer(r, r.CFrame) end
        if DestroyGrabLine then DestroyGrabLine:FireServer(r) end
        local mr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if not mr then return end
        local delta = r.Position - mr.Position
        if delta.Magnitude < 0.05 then return end
        local aw = delta.Unit
        aw = Vector3.new(aw.X, 0, aw.Z) * 99999999999999
        local bv = Instance.new("BodyVelocity")
        bv.Name = "CounterKill"
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = aw
        bv.P = 12500
        bv.Parent = r
        Debris:AddItem(bv, 0.01)
    end)
end

local function ToggleCounterKill(state)
    counterKillEnabled = state
    if counterConn then counterConn:Disconnect() counterConn = nil end
    if state then
        counterConn = RunService.Heartbeat:Connect(function()
            if not counterKillEnabled then return end
            local attacker = getAttacker()
            if attacker then pKill(attacker) end
        end)
        Notify("Counter Kill", "有効")
    else
        Notify("Counter Kill", "無効")
    end
end
S.Counter = function()
    if counterKillEnabled or counterConn then ToggleCounterKill(false) end
end

local function ToggleThirdPerson(state)
    thirdPersonEnabled = state
    local Camera = Workspace.CurrentCamera
    if state then
        plr.CameraMode = Enum.CameraMode.Classic
        if Camera then Camera.CameraType = Enum.CameraType.Custom end
        if plr.Character and Camera then
            Camera.CameraSubject = plr.Character:FindFirstChildOfClass("Humanoid") or plr.Character:FindFirstChild("Humanoid")
        end
        plr.CameraMaxZoomDistance = 16456456546
        plr.CameraMinZoomDistance = 0.5
        Notify("Third Person", "有効")
    else
        plr.CameraMode = Enum.CameraMode.LockFirstPerson
        if Camera then Camera.CameraType = Enum.CameraType.Custom end
        if plr.Character and Camera then
            Camera.CameraSubject = plr.Character:FindFirstChildOfClass("Humanoid") or plr.Character:FindFirstChild("Humanoid")
        end
        plr.CameraMaxZoomDistance = 0
        plr.CameraMinZoomDistance = 0
        Notify("Third Person", "無効")
    end
end


-- ==================== 追加キック / キル ====================

function Ex.silenceLoops(except)
    local PROTECTED = {
    antiLag=true, thirdPerson=true, antiKill=true, antiKick=true, antiKickStrong=true,
    antiGrab=true, antiRagdoll=true, antiVoid=true, headFix=true,
    antiBK=true, antiNetOwner=true, stealNetOwnerItem=true, counter=true, god=true, kickGrab=true,
    antiRagdollFull=true, antiGrabIndep=true, antiKickFull=true, antiKillEnhanced=true, antiNetwork=true
}
    if except ~= "blob" then Ex.blob = false end
    if except ~= "kill1" then Ex.kill1 = false end
    if except ~= "kill2" then Ex.kill2 = false end
    if except ~= "spam" then Ex.spam = false end
    if except ~= "killKick" then Ex.killKick = false end
    for name, api in pairs(Ex.apis) do
        if name ~= except and not PROTECTED[name] then
            pcall(function()
                if api.Get and api.Get() then api.Set(false) end
            end)
        end
    end
end

function Ex.needTarget()
    if selectedPlayer and selectedPlayer.Parent then return selectedPlayer end
    Notify("Error", "プレイヤーを選んでください", 3)
    return nil
end

function Ex.zeroPart(p)
    if not p then return end
    pcall(function()
        p.Velocity = Vector3.zero
        p.RotVelocity = Vector3.zero
        p.AssemblyLinearVelocity = Vector3.zero
        p.AssemblyAngularVelocity = Vector3.zero
    end)
end

function Ex.blobSeat()
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local seat = hum and hum.SeatPart
    if seat and seat.Parent and seat.Parent.Name == "CreatureBlobman" then
        return seat
    end
    return nil
end

function Ex.ensureBlobSeat()
    local seat = Ex.blobSeat()
    if seat then return seat end
    local blob = SpawnBlobman()
    if not blob then return nil end
    for _ = 1, 10 do
        ForceSit(blob)
        RunService.Heartbeat:Wait()
        seat = Ex.blobSeat()
        if seat then return seat end
    end
    return nil
end

function Ex.stopBlobKick()
    Ex.blob = false
end
S.BlobKick = Ex.stopBlobKick

function Ex.startBlobKick()
    Ex.silenceLoops("blob")
    if Ex.blob then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.blob then Ex.apis.blob.Set(false) end
        end)
        return
    end
    Ex.blob = true
    Notify("Blob Kick", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        local seat = Ex.ensureBlobSeat()
        if not Ex.blob then return end
        if not seat then
            Notify("Error", "Blobmanに座れない", 4)
            Ex.blob = false
            task.defer(function()
                if Ex.apis.blob then Ex.apis.blob.Set(false) end
            end)
            return
        end
        refreshRemotes()
        local blob = seat.Parent
        local blobRoot = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart
        local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
        local CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
        local CD = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
        local RDet = blob:FindFirstChild("RightDetector")
        local savedPos = blobRoot and blobRoot.CFrame
        local dragging = false
        local grabStartTime = 0
        local lastRemote = 0
        while Ex.blob and target.Parent do
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            seat = hum and hum.SeatPart
            if not seat or not seat.Parent or seat.Parent.Name ~= "CreatureBlobman" then
                seat = Ex.ensureBlobSeat()
                if not seat then break end
                blob = seat.Parent
                blobRoot = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart
                scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
                CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
                CD = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
                RDet = blob:FindFirstChild("RightDetector")
                if blobRoot and not savedPos then savedPos = blobRoot.CFrame end
            end
            blobRoot = seat.Parent:FindFirstChild("HumanoidRootPart") or seat.Parent.PrimaryPart
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 and blobRoot and savedPos then
                Ex.zeroPart(tRoot)
                if not dragging then
                    Ex.claimMove(blobRoot, tRoot.CFrame)
                    if tick() - lastRemote >= 0.002 then
                        lastRemote = tick()
                        pcall(function()
                            tHum.PlatformStand = true
                            tHum.Sit = true
                            if SetNetOwner then SetNetOwner:FireServer(tRoot, blobRoot.CFrame) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                        end)
                    end
                    if grabStartTime == 0 then grabStartTime = tick() end
                    if tick() - grabStartTime > 0.35 then
                        dragging = true
                        grabStartTime = 0
                        Ex.claimMove(blobRoot, savedPos)
                    end
                else
                    Ex.claimMove(blobRoot, savedPos)
                    local lockPos = savedPos * CFrame.new(0, 23, 0)
                    Ex.claimMove(tRoot, lockPos)
                    tHum.PlatformStand = true
                    tHum.Sit = true
                    if tick() - lastRemote >= 0.002 then
                        lastRemote = tick()
                        pcall(function()
                            if SetNetOwner then SetNetOwner:FireServer(tRoot, lockPos) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                            local weld = RDet and (RDet:FindFirstChild("RightWeld") or RDet:FindFirstChildWhichIsA("Weld"))
                            if weld and CD then CD:FireServer(weld) end
                            if weld and CG and RDet then CG:FireServer(RDet, tRoot, weld) end
                        end)
                    end
                end
            else
                dragging = false
                grabStartTime = 0
            end
            RunService.Heartbeat:Wait()
        end
        if blobRoot and blobRoot.Parent and savedPos then
            Ex.claimMove(blobRoot, savedPos)
        end
        Ex.blob = false
    end)
end

function Ex.stopKill1()
    Ex.kill1 = false
end
S.Kill1 = Ex.stopKill1

function Ex.startKill1()
    Ex.silenceLoops("kill1")
    Ex.killMoveLock = true
    refreshRemotes()
    if Ex.kill1 then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.kill1 then Ex.apis.kill1.Set(false) end
        end)
        return
    end
    Ex.kill1 = true
    Notify("Loop Kill 1", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        while Ex.kill1 and target.Parent do
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 then
                local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if myRoot then
                    local currentPos = myRoot.CFrame
                    local attackStart = tick()
                    refreshRemotes()
                    while tick() - attackStart < 0.35 and Ex.kill1 do
                        if not tRoot.Parent then break end
                        myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 2)
                        Ex.zeroPart(myRoot)
                        pcall(function()
                            if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
                            tHum.BreakJointsOnDeath = false
                            tHum:ChangeState(Enum.HumanoidStateType.Dead)
                            if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                            if RagdollRemote then RagdollRemote:FireServer(tRoot, 999) end
                        end)
                        RunService.Heartbeat:Wait()
                    end
                    if myRoot.Parent then
                        myRoot.CFrame = currentPos
                        Ex.zeroPart(myRoot)
                    end
                end
            end
            task.wait(0.05)
        end
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then Ex.antiKillSafe = r.CFrame end
        Ex.killMoveLock = false
        Ex.kill1 = false
    end)
end

function Ex.stopKill2()
    Ex.kill2 = false
end
S.Kill2 = Ex.stopKill2

function Ex.startKill2()
    Ex.silenceLoops("kill2")
    Ex.killMoveLock = true
    if Ex.kill2 then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.kill2 then Ex.apis.kill2.Set(false) end
        end)
        return
    end
    Ex.kill2 = true
    Notify("Loop Kill 2", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        local offset = CFrame.new(0, 0, 2.5)
        while Ex.kill2 and target.Parent do
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 then
                local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if myRoot then
                    local originalPos = myRoot.CFrame
                    local frameCount = 0
                    refreshRemotes()
                    while frameCount < 18 and tHum and tHum.Parent and tHum.Health > 0 and Ex.kill2 do
                        frameCount = frameCount + 1
                        if not tRoot.Parent then break end
                        myRoot.CFrame = tRoot.CFrame * offset
                        Ex.zeroPart(myRoot)
                        pcall(function()
                            if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
                            tHum.BreakJointsOnDeath = false
                            tHum:ChangeState(Enum.HumanoidStateType.Dead)
                            if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.new(0, -200, 0), tRoot.Position, true) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                            if RagdollRemote then RagdollRemote:FireServer(tRoot, 999) end
                        end)
                        RunService.Heartbeat:Wait()
                    end
                    if myRoot.Parent then
                        myRoot.CFrame = originalPos
                        Ex.zeroPart(myRoot)
                    end
                end
            end
            task.wait(0.05)
        end
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then Ex.antiKillSafe = r.CFrame end
        Ex.killMoveLock = false
        Ex.kill2 = false
    end)
end

function Ex.stopSpamKick()
    Ex.spam = false
end
S.SpamKick = Ex.stopSpamKick

function Ex.startSpamKick()
    Ex.silenceLoops("spam")
    Ex.killMoveLock = true
    if Ex.spam then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.spam then Ex.apis.spam.Set(false) end
        end)
        return
    end
    local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then
        Notify("Error", "自分のキャラがない", 3)
        task.defer(function()
            if Ex.apis.spam then Ex.apis.spam.Set(false) end
        end)
        return
    end
    Ex.spam = true
    Notify("Kick Spam", "開始 → " .. target.DisplayName, 2)
    local savedPos = myRoot.CFrame
    task.spawn(function()
        local dragging = false
        local grabStartTime = 0
        while Ex.spam and target.Parent do
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            local char = plr.Character
            myRoot = char and char:FindFirstChild("HumanoidRootPart")
            if tRoot and tHum and tHum.Health > 0 and myRoot then
                Ex.zeroPart(tRoot)
                if not dragging then
                    myRoot.CFrame = tRoot.CFrame
                    Ex.zeroPart(myRoot)
                    pcall(function()
                        tHum.PlatformStand = true
                        tHum.Sit = true
                        if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
                        if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false) end
                    end)
                    if grabStartTime == 0 then grabStartTime = tick() end
                    if tick() - grabStartTime > 0.35 then
                        dragging = true
                        grabStartTime = 0
                    end
                else
                    myRoot.CFrame = savedPos
                    Ex.zeroPart(myRoot)
                    local lockPos = savedPos * CFrame.new(0, 17, 0)
                    tRoot.CFrame = lockPos
                    tHum.PlatformStand = true
                    tHum.Sit = false
                    pcall(function()
                        if SetNetOwner then SetNetOwner:FireServer(tRoot, lockPos) end
                        if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false) end
                        if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                        if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false) end
                    end)
                end
            else
                dragging = false
                grabStartTime = 0
                if myRoot and myRoot.Parent then
                    myRoot.CFrame = savedPos
                    Ex.zeroPart(myRoot)
                end
            end
            RunService.Heartbeat:Wait()
        end
        if myRoot and myRoot.Parent then
            myRoot.CFrame = savedPos
            Ex.zeroPart(myRoot)
        end
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then Ex.antiKillSafe = r.CFrame end
        Ex.killMoveLock = false
        Ex.spam = false
    end)
end

function Ex.stopGod()
    Ex.god = false
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if root and Ex.godHome then
        pcall(function()
            root.CFrame = Ex.godHome
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    if hum then
        hum.BreakJointsOnDeath = true
        hum.RequiresNeck = true
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
    end
    if Ex.godFallen ~= nil then
        pcall(function()
            Workspace.FallenPartsDestroyHeight = Ex.godFallen
        end)
    end
    if Ex.godHook then
        pcall(function() Ex.godHook:Disconnect() end)
        Ex.godHook = nil
    end
end
S.God = Ex.stopGod

function Ex.startGod()
    if Ex.god then return end
    Ex.god = true
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then Ex.godHome = root.CFrame end
    Ex.godFallen = Workspace.FallenPartsDestroyHeight
    pcall(function()
        Workspace.FallenPartsDestroyHeight = -1e9
    end)
    if not Ex.godHook then
        Ex.godHook = plr.CharacterAdded:Connect(function(character)
            if not Ex.god then return end
            task.wait(0.15)
            local r = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 3)
            local h = character:FindFirstChildOfClass("Humanoid")
            if h then
                h.BreakJointsOnDeath = false
                h.RequiresNeck = false
                pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
            end
            if r and Ex.god and Ex.godHome then
                r.CFrame = Ex.godHome
                r.AssemblyLinearVelocity = Vector3.zero
            end
        end)
    end
    Notify("God Mode", "有効", 2)
    task.spawn(function()
        while Ex.god do
            local c = plr.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if not r or not h or not Ex.godHome then
                task.wait(0.2)
            else
                h.BreakJointsOnDeath = false
                h.RequiresNeck = false
                pcall(function()
                    h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                    Workspace.FallenPartsDestroyHeight = -1e9
                end)
                if h.Health < h.MaxHealth then h.Health = h.MaxHealth end
                local away = (r.Position - Ex.godHome.Position).Magnitude
                if away > 18 or r.Position.Y < Ex.godHome.Position.Y - 12 or h:GetState() == Enum.HumanoidStateType.Dead then
                    r.CFrame = Ex.godHome
                    r.AssemblyLinearVelocity = Vector3.zero
                    r.AssemblyAngularVelocity = Vector3.zero
                    h:ChangeState(Enum.HumanoidStateType.GettingUp)
                else
                    Ex.godHome = r.CFrame
                end
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

function Ex.blobGrab(blob, targetRoot, releaseToo)
    if not blob or not targetRoot then return end
    local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
    if not scriptObj then return end
    local CG = scriptObj:FindFirstChild("CreatureGrab")
    local CR = scriptObj:FindFirstChild("CreatureRelease") or scriptObj:FindFirstChild("CreatureDrop")
    local function side(detName, weldName)
        local det = blob:FindFirstChild(detName)
        if not det then return end
        local weld = det:FindFirstChild(weldName) or det:FindFirstChildWhichIsA("Weld")
        if not weld then return end
        if CG then pcall(function() CG:FireServer(det, targetRoot, weld) end) end
        if releaseToo and CR then pcall(function() CR:FireServer(weld) end) end
    end
    side("LeftDetector", "LeftWeld")
    side("RightDetector", "RightWeld")
end

function Ex.stopArk()
    Ex.ark = false
end
S.Ark = Ex.stopArk

function Ex.startArk()
    if Ex.ark then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.ark then Ex.apis.ark.Set(false) end
        end)
        return
    end
    if isKicking then StopKick() end
    Ex.silenceLoops("none")
    Ex.ark = true
    Notify("Arkadia", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        local initialPos = nil
        local captured = false
        local grabToggle = false
        local angle = 0
        while Ex.ark and target.Parent do
            local blob = GetBlobman()
            local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            if not blob then
                SpawnBlobman()
                captured = false
                task.wait(0.5)
            else
                local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildOfClass("Seat")
                if seat and hum and hum.SeatPart ~= seat then
                    pcall(function() seat:Sit(hum) end)
                end
                local tChar = target.Character
                local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                local blobRoot = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart
                if tRoot and tHum and tHum.Health > 0 and blobRoot then
                    if not initialPos then initialPos = tRoot.Position end
                    local centerPoint = initialPos + Vector3.new(0, 23, 0)
                    if not captured then
                        Ex.claimMove(tRoot, CFrame.new(centerPoint))
                        tHum.PlatformStand = true
                        task.wait(0.1)
                        captured = true
                    end
                    angle = angle + 0.15
                    local myNewPos = centerPoint + Vector3.new(math.cos(angle) * 18, 0, math.sin(angle) * 18)
                    blobRoot.CFrame = CFrame.lookAt(myNewPos, centerPoint)
                    blobRoot.AssemblyLinearVelocity = Vector3.zero
                    Ex.claimMove(tRoot, CFrame.new(centerPoint))
                    pcall(function()
                        local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
                        local CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
                        local CD = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
                        local RDet = blob:FindFirstChild("RightDetector")
                        local weld = RDet and (RDet:FindFirstChild("RightWeld") or RDet:FindFirstChildWhichIsA("Weld"))
                        if weld and CD then CD:FireServer(weld) end
                        grabToggle = not grabToggle
                        local targetToGrab = grabToggle and tRoot or blobRoot
                        if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                        if CG and RDet and weld then CG:FireServer(RDet, targetToGrab, weld) end
                    end)
                else
                    initialPos = nil
                    captured = false
                end
                RunService.Heartbeat:Wait()
            end
        end
        local blob = GetBlobman()
        if blob and DestroyToy then
            pcall(function() DestroyToy:FireServer(blob) end)
        end
        Ex.ark = false
    end)
end

function Ex.kickAll()
    if Ex.kickingAll then return end
    if isKicking then StopKick() end
    Ex.silenceLoops("none")
    Ex.kickingAll = true
    Notify("Kick All", "開始", 2)
    task.spawn(function()
        local ok, err = pcall(function()
            local char = plr.Character
            local myRoot = char and char:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end
            local saved = myRoot.CFrame
            local blob = SpawnBlobman()
            if not blob then
                Notify("Kick All", "Blobman失敗", 3)
                return
            end
            ForceSit(blob)
            task.wait(0.3)
            local targets = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= plr and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    table.insert(targets, p)
                end
            end
            for _, targetPlayer in ipairs(targets) do
                local targetRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot and myRoot.Parent then
                    myRoot.CFrame = targetRoot.CFrame
                    task.wait(0.02)
                    for _ = 1, 3 do
                        Ex.blobGrab(blob, targetRoot, true)
                        task.wait(0.08)
                    end
                end
            end
            myRoot.CFrame = CFrame.new(0, 100, 0)
            task.wait(0.1)
            local radius = 15
            for i, targetPlayer in ipairs(targets) do
                local targetRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local ang = math.rad((i - 1) * (360 / math.max(#targets, 1)))
                    Ex.claimMove(targetRoot, CFrame.new(radius * math.cos(ang), 110, radius * math.sin(ang)))
                end
            end
            task.wait(0.15)
            for _, targetPlayer in ipairs(targets) do
                local targetRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    if SetNetOwner then pcall(function() SetNetOwner:FireServer(targetRoot, CFrame.new(targetRoot.Position)) end) end
                    if DestroyGrabLine then pcall(function() DestroyGrabLine:FireServer(targetRoot) end) end
                    Ex.blobGrab(blob, targetRoot, false)
                end
            end
            task.wait(0.2)
            if myRoot.Parent then
                myRoot.CFrame = saved
                myRoot.AssemblyLinearVelocity = Vector3.zero
            end
            Notify("Kick All", "完了", 2)
        end)
        Ex.kickingAll = false
        if not ok then Notify("Kick All", tostring(err), 4) end
    end)
end

function Ex.killPlayer(targetPlayer)
    if not targetPlayer or targetPlayer == plr or not targetPlayer.Character then return false end
    local humanoid = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    for _ = 1, 5 do
        local success = pcall(function()
            humanoid.BreakJointsOnDeath = false
            humanoid:ChangeState(Enum.HumanoidStateType.Dead)
        end)
        if success and humanoid.Health <= 0 then return true end
        task.wait(0.01)
    end
    return humanoid.Health <= 0
end

function Ex.auraHit(target, blob)
    if not target or target == plr or not target.Character then return end
    local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
    local hum = target.Character:FindFirstChildOfClass("Humanoid")
    if not tRoot or not hum or hum.Health <= 0 then return end
    Ex.killPlayer(target)
    if blob then Ex.blobGrab(blob, tRoot, true) end
end

function Ex.sureKill(target, blob)
    if not target or target == plr or not target.Character then return end
    local hum = target.Character:FindFirstChildOfClass("Humanoid")
    local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
    if not hum or not tRoot or hum.Health <= 0 then return end
    refreshRemotes()
    pcall(function()
        hum.BreakJointsOnDeath = false
        for _ = 1, 12 do
            hum:ChangeState(Enum.HumanoidStateType.Dead)
        end
    end)
    if RagdollRemote then
        pcall(function() RagdollRemote:FireServer(tRoot, 9999) end)
    end
    if SetNetOwner then
        pcall(function() SetNetOwner:FireServer(tRoot, tRoot.CFrame) end)
    end
    if blob then
        GrabStrong(blob, tRoot, false)
        Ex.blobGrab(blob, tRoot, true)
    end
end

function Ex.stopKillAll()
    Ex.killAll = false
end
S.KillAll = Ex.stopKillAll

function Ex.startKillAll()
    if Ex.killAll then return end
    Ex.killAll = true
    Notify("Kill All", "開始", 2)
    task.spawn(function()
        while Ex.killAll do
            local char = plr.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then
                local saved = root.CFrame
                local blob = SpawnBlobman()
                if blob then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if not Ex.killAll then break end
                        local tChar = p.Character
                        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                        local hum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                        if p ~= plr and tRoot and hum and hum.Health > 0 and root.Parent then
                            root.CFrame = tRoot.CFrame
                            task.wait(0.02)
                            Ex.auraHit(p, blob)
                        end
                    end
                    if root.Parent then
                        root.CFrame = saved
                        root.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end
            task.wait()
        end
    end)
end

function Ex.stopKillAura()
    Ex.killAura = false
    cons:disc("KillAura")
end
S.KillAura = Ex.stopKillAura

function Ex.startKillAura()
    if Ex.killAura then return end
    Ex.killAura = true
    SpawnBlobman()
    Notify("Kill Aura", "有効", 2)
    cons:add("KillAura", RunService.Heartbeat:Connect(function()
        if not Ex.killAura then return end
        local char = plr.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local blob = GetBlobman() or currentBlobman
        if not blob or not blob.Parent then
            blob = SpawnBlobman()
        end
        if not blob then return end
        ForceSit(blob)
        for _, p in ipairs(Players:GetPlayers()) do
            local tRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if p ~= plr and tRoot and (root.Position - tRoot.Position).Magnitude <= 60 then
                Ex.sureKill(p, blob)
            end
        end
    end))
end

function Ex.stopGodAura()
    Ex.godAura = false
end
S.GodAura = Ex.stopGodAura

function Ex.spawnPoint()
    local spot = Workspace:FindFirstChild("SpawnLocation") or Workspace:FindFirstChild("Spawn")
    if spot and spot:IsA("BasePart") then return spot.Position end
    if spot then
        local p = spot:FindFirstChildWhichIsA("BasePart", true)
        if p then return p.Position end
    end
    return Vector3.new(0, 6, 0)
end

function Ex.startGodAura()
    if Ex.godAura then return end
    Ex.godAura = true
    Notify("God Kill Aura", "開始", 2)
    task.spawn(function()
        while Ex.godAura do
            local blob = SpawnBlobman()
            if blob then ForceSit(blob) end
            local root = blob and (blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart or blob:FindFirstChildWhichIsA("BasePart"))
            if root then
                local home = Ex.spawnPoint()
                local best, bestDist = nil, 420
                for _, p in ipairs(Players:GetPlayers()) do
                    local tChar = p.Character
                    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                    local hum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                    if p ~= plr and tRoot and hum and hum.Health > 0 and (tRoot.Position - home).Magnitude <= 280 then
                        local dist = (tRoot.Position - root.Position).Magnitude
                        if dist < bestDist then
                            best, bestDist = p, dist
                        end
                    end
                end
                local dest
                if best and best.Character and best.Character:FindFirstChild("HumanoidRootPart") then
                    local tPos = best.Character.HumanoidRootPart.Position
                    Ex.godOrbit = (Ex.godOrbit or 0) + 0.045
                    dest = tPos + Vector3.new(math.cos(Ex.godOrbit) * 8, 2, math.sin(Ex.godOrbit) * 8)
                    if tick() >= (Ex.godAuraNext or 0) then
                        Ex.godAuraNext = tick() + 0.03
                        for _, p in ipairs(Players:GetPlayers()) do
                            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                            local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                            if p ~= plr and tr and hum and hum.Health > 0 and (tr.Position - root.Position).Magnitude <= 70 then
                                Ex.sureKill(p, blob)
                            end
                        end
                    end
                else
                    if not Ex.godWander or tick() >= (Ex.godWanderAt or 0) or (root.Position - Ex.godWander).Magnitude < 10 then
                        local ang = math.random() * math.pi * 2
                        local rad = 30 + math.random() * 80
                        Ex.godWander = home + Vector3.new(math.cos(ang) * rad, 4 + math.random() * 6, math.sin(ang) * rad)
                        Ex.godWanderAt = tick() + 2.2
                    end
                    dest = Ex.godWander
                end
                local pos = root.Position:Lerp(dest, 0.18)
                local look = dest - pos
                if look.Magnitude < 0.4 then look = Vector3.new(0, 0, -1) end
                Ex.claimMove(root, CFrame.lookAt(pos, pos + look))
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

function Ex.stopSelKill()
    Ex.selKill = false
end
S.SelKill = Ex.stopSelKill

function Ex.startSelKill()
    Ex.killMoveLock = true
    if Ex.selKill then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.selKill then Ex.apis.selKill.Set(false) end
        end)
        return
    end
    Ex.selKill = true
    Notify("選択キル", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        while Ex.selKill and target.Parent do
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local hum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            local blob = SpawnBlobman()
            if blob then ForceSit(blob) end
            local bRoot = blob and (blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart)
            if tRoot and hum and hum.Health > 0 and bRoot then
                Ex.claimMove(bRoot, tRoot.CFrame * CFrame.new(0, 2, 0))
                Ex.sureKill(target, blob)
                task.wait(0.03)
            else
                task.wait(0.15)
            end
        end
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then Ex.antiKillSafe = r.CFrame end
        Ex.killMoveLock = false
        Ex.selKill = false
    end)
end

function Ex.stopKillKick()
    Ex.killKick = false
end
S.KillKick = Ex.stopKillKick

function Ex.startKillKick()
    if Ex.killKick then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.killKick then Ex.apis.killKick.Set(false) end
        end)
        return
    end
    Ex.silenceLoops("killKick")
    Ex.killMoveLock = true
    Ex.killKick = true
    Notify("キルキック", "開始 → " .. target.DisplayName, 2)
    task.spawn(function()
        local angle = 0
        while Ex.killKick and target.Parent do
            local blob = SpawnBlobman()
            if blob then ForceSit(blob) end
            local bRoot = blob and (blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart)
            local tChar = target.Character
            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if bRoot and tRoot and tHum and tHum.Health > 0 then
                angle += 0.45
                local center = tRoot.Position
                local lift = Vector3.new(center.X + math.cos(angle) * 16, center.Y + 26, center.Z + math.sin(angle) * 16)
                Ex.claimMove(bRoot, CFrame.lookAt(lift, center))
                Ex.claimMove(tRoot, CFrame.new(center.X, lift.Y, center.Z))
                tHum.PlatformStand = true
                tHum.Sit = true
                refreshRemotes()
                local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
                local CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
                local det = blob:FindFirstChild("RightDetector")
                local weld = det and (det:FindFirstChild("RightWeld") or det:FindFirstChildWhichIsA("Weld"))
                pcall(function()
                    if SetNetOwner then SetNetOwner:FireServer(tRoot, tRoot.CFrame) end
                    if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                    if weld and CG and det then CG:FireServer(det, tRoot, weld) end
                end)
                Ex.sureKill(target, blob)
            else
                task.wait(0.12)
            end
            RunService.Heartbeat:Wait()
        end
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if r then Ex.antiKillSafe = r.CFrame end
        Ex.killMoveLock = false
        Ex.killKick = false
    end)
end

function Ex.stopKillGrab()
    cons:disc("KillGrab")
end
S.KillGrab = Ex.stopKillGrab

function Ex.startKillGrab()
    cons:add("KillGrab", Workspace.ChildAdded:Connect(function(c)
        if c.Name ~= "GrabParts" then return end
        local part = c:FindFirstChild("GrabPart") or c:WaitForChild("GrabPart", 1)
        if not part then return end
        local weld = part:FindFirstChild("WeldConstraint") or part:WaitForChild("WeldConstraint", 1)
        if not weld or not weld.Part1 or not weld.Part1.Parent then return end
        local hum = weld.Part1.Parent:FindFirstChildOfClass("Humanoid")
        if hum and hum.Parent ~= plr.Character then
            hum.BreakJointsOnDeath = false
            hum:ChangeState(Enum.HumanoidStateType.Dead)
            task.wait(0.1)
            if DestroyGrabLine then pcall(function() DestroyGrabLine:FireServer(weld.Part1) end) end
        end
    end))
    Notify("Kill Grab", "有効", 2)
end

function Ex.stopKickGrab()
    cons:disc("KickGrab")
end
S.KickGrab = Ex.stopKickGrab

function Ex.startKickGrab()
    cons:add("KickGrab", Workspace.ChildAdded:Connect(function(c)
        if c.Name ~= "GrabParts" then return end
        local grabPart = c:WaitForChild("GrabPart", 0.1)
        if not grabPart then return end
        task.wait(0.1)
        local weld = grabPart:FindFirstChild("WeldConstraint")
        if not weld or not weld.Part1 then return end
        local part = weld.Part1
        if not part.Parent or part.Parent == plr.Character then return end
        if not Players:FindFirstChild(part.Parent.Name) then return end
        task.spawn(function()
            while grabPart.Parent and part.Parent do
                if DestroyGrabLine then pcall(function() DestroyGrabLine:FireServer(part) end) end
                RunService.RenderStepped:Wait()
                if SetNetOwner then pcall(function() SetNetOwner:FireServer(part, part.CFrame) end) end
                RunService.RenderStepped:Wait()
            end
        end)
    end))
    Notify("Kick Grab", "有効", 2)
end

function Ex.stopAntiBK()
    Ex.antiBK = false
end
S.AntiBK = Ex.stopAntiBK

function Ex.applyAntiKill(char)
    if not Ex.antiKill or not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    hum.BreakJointsOnDeath = false
    hum.RequiresNeck = false
    -- Health監視強化
    cons:disc("AntiKillHealth")
    cons:add("AntiKillHealth", hum:GetPropertyChangedSignal("Health"):Connect(function()
        if not Ex.antiKill then return end
        if hum.Health < hum.MaxHealth then
            pcall(function() hum.Health = hum.MaxHealth end)
        end
        if hum.Health <= 0 then
            pcall(function()
                hum.Health = hum.MaxHealth
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
    end))
    -- 既存StateChangedは残す
    cons:disc("AntiKillState")
    cons:add("AntiKillState", hum.StateChanged:Connect(function(_, new)
        if not Ex.antiKill then return end
        if new == Enum.HumanoidStateType.Dead or new == Enum.HumanoidStateType.Physics then
            pcall(function()
                hum.Health = hum.MaxHealth
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            if Ex.antiKillSafe then
                hrp.CFrame = Ex.antiKillSafe
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
            fireStruggle()
        end
    end))
end

function Ex.stopAntiKill()
    Ex.antiKill = false
    cons:disc("AntiKill")
    cons:disc("AntiKillState")
    cons:disc("AntiKillChar")
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.BreakJointsOnDeath = true
        hum.RequiresNeck = true
    end
end
S.AntiKill = Ex.stopAntiKill

function Ex.startAntiKill()
    if Ex.antiKill then return end
    Ex.antiKill = true
    Notify("Anti-Kill", "有効", 2)
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then Ex.antiKillSafe = hrp.CFrame end
    if char then Ex.applyAntiKill(char) end
    cons:add("AntiKillChar", plr.CharacterAdded:Connect(function(c)
        task.wait(0.15)
        if Ex.antiKill then Ex.applyAntiKill(c) end
    end))
    local nextRag = 0
    cons:add("AntiKill", RunService.Heartbeat:Connect(function()
        if not Ex.antiKill then return end
        local c = plr.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if not hum or not root then return end
        -- 毎フレーム Dead/Physics 無効化
        pcall(function()
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
            hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
        end)
        hum.BreakJointsOnDeath = false
        hum.RequiresNeck = false
        if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
        if hum.Health <= 0 then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
        -- キル中は移動系の復帰・速度ゼロ・IsHeld防御をスキップ
        if Ex.killMoveLock then return end
        -- IsHeld 検知
        local isHeld = plr:FindFirstChild("IsHeld")
        if isHeld and isHeld.Value then
            fireStruggle()
            fireRagdoll(root, 0.11)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
        -- Health <= 0 即復帰
        if hum.Health <= 0 then
            pcall(function()
                hum.Health = hum.MaxHealth
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
        local head = c:FindFirstChild("Head")
        local owner = head and head:FindFirstChild("PartOwner")
        local held = owner and owner:IsA("StringValue") and owner.Value ~= "" and owner.Value ~= plr.Name
        local rag = c:FindFirstChild("Ragdolled")
        local vel = root.AssemblyLinearVelocity
        local pulled = Ex.antiKillSafe and (root.Position - Ex.antiKillSafe.Position).Magnitude > 40
        -- 速度150以上 or Y<-120
        local danger = vel.Magnitude > 150 or root.Position.Y < -120 or (held and pulled) or (rag and rag.Value)
        if danger and Ex.antiKillSafe then
            root.CFrame = Ex.antiKillSafe
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            if tick() >= nextRag then
                nextRag = tick() + 0.25
                fireStruggle()
                fireRagdoll(root, 0.11)
            end
            Notify("Anti Kill", "危険検知→復帰", 1)
        elseif vel.Magnitude < 70 and root.Position.Y > -40 and not held then
            Ex.antiKillSafe = root.CFrame
        end
    end))
end

function Ex.startAntiBK()
    if Ex.antiBK then return end
    Ex.antiBK = true
    Notify("Anti Blobman Kill", "有効", 2)
    task.spawn(function()
        while Ex.antiBK do
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then
                local seat = hum.SeatPart
                if seat and seat.Parent and seat.Parent.Name == "CreatureBlobman" then
                    hum.Sit = true
                end
                hum:ChangeState(Enum.HumanoidStateType.Running)
                local cam = Workspace.CurrentCamera
                if cam then
                    local look = cam.CFrame.LookVector
                    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z))
                end
            end
            task.wait()
        end
    end)
end

function Ex.grabLine()
    refreshRemotes()
    return CreateGrabLine, DestroyGrabLine
end

function Ex.stopLineLag()
    Ex.lineLag = false
end
S.LineLag = Ex.stopLineLag

function Ex.startLineLag()
    if Ex.lineLag then return end
    Ex.lineLag = true
    Notify("Line Lag", "開始", 2)
    task.spawn(function()
        while Ex.lineLag do
            local createLine = Ex.grabLine()
            local spot = Workspace:FindFirstChild("SpawnLocation") or Workspace:FindFirstChild("Spawn")
            if createLine and spot then
                for _ = 1, 100 do
                    if not Ex.lineLag then break end
                    pcall(function()
                        createLine:FireServer(spot, CFrame.new(0, 9e9, 0))
                    end)
                end
            end
            task.wait(1)
        end
    end)
end

function Ex.stopLineSpam()
    Ex.lineSpam = false
end
S.LineSpam = Ex.stopLineSpam

function Ex.startLineSpam()
    if Ex.lineSpam then return end
    Ex.lineSpam = true
    Notify("Line Lag Spam", "開始", 2)
    task.spawn(function()
        while Ex.lineSpam do
            local createLine = Ex.grabLine()
            local spot = Workspace:FindFirstChild("SpawnLocation") or Workspace:FindFirstChild("Spawn") or (plr.Character and plr.Character:FindFirstChild("HumanoidRootPart"))
            if createLine and spot then
                local randomX = math.random(-100000000, 100000000)
                local randomZ = math.random(-100000000, 100000000)
                local dirs = {
                    CFrame.new(randomX, 0, randomZ),
                    CFrame.new(-randomX, 0, -randomZ),
                    CFrame.new(randomX, 0, -randomZ),
                    CFrame.new(-randomX, 0, randomZ),
                }
                for _, pos in ipairs(dirs) do
                    pcall(function()
                        createLine:FireServer(spot, pos)
                    end)
                end
            end
            task.wait()
        end
    end)
end

function Ex.stopPacket()
    Ex.packetLag = false
end
S.Packet = Ex.stopPacket

function Ex.startPacket()
    if Ex.packetLag then return end
    Ex.packetLag = true
    local strength = Ex.packetPower or 200
    Notify("Packet Lag", "開始", 2)
    task.spawn(function()
        while Ex.packetLag do
            task.wait(1)
            if not Ex.packetLag then break end
            local ge = RS:FindFirstChild("GrabEvents")
            local extend = ge and ge:FindFirstChild("ExtendGrabLine")
            if extend then
                pcall(function()
                    extend:FireServer(string.rep("lag", 100 * strength))
                end)
            else
                Notify("Packet Lag", "ExtendGrabLineがない", 3)
                Ex.packetLag = false
                if Ex.apis.packet then Ex.apis.packet.Set(false) end
                break
            end
        end
    end)
end

function Ex.destroyServer()
    if Ex.destroying then return end
    Ex.destroying = true
    Notify("Destroy", "開始", 2)
    task.spawn(function()
        local ok, err = pcall(function()
            Ex.startLineSpam()
            task.wait(1)
            local char = plr.Character
            local myRoot = char and char:FindFirstChild("HumanoidRootPart")
            if not myRoot then
                Ex.stopLineSpam()
                Notify("Destroy", "キャラがない", 3)
                return
            end
            local saved = myRoot.CFrame
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= plr and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    table.insert(list, p.Character.HumanoidRootPart)
                end
            end
            if #list == 0 then
                Ex.stopLineSpam()
                Notify("Destroy", "相手がいない", 3)
                return
            end
            for _, hrp in ipairs(list) do
                if myRoot.Parent and hrp.Parent then
                    myRoot.CFrame = hrp.CFrame * CFrame.new(0, 5, 5)
                    myRoot.AssemblyLinearVelocity = Vector3.zero
                end
                task.wait(0.2)
                if SetNetOwner and hrp.Parent then
                    pcall(function()
                        SetNetOwner:FireServer(hrp, hrp.CFrame)
                    end)
                end
                task.wait()
            end
            local step = (math.pi * 2) / #list
            for i, hrp in ipairs(list) do
                if hrp.Parent then
                    local ang = (i - 1) * step
                    local pos = Vector3.new(math.cos(ang) * 40, 35, math.sin(ang) * 40)
                    Ex.claimMove(hrp, CFrame.new(pos))
                    local bp = Instance.new("BodyPosition")
                    bp.Name = "DHUB_Lock"
                    bp.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                    bp.P = 5e7
                    bp.Position = pos
                    bp.Parent = hrp
                    task.delay(2, function()
                        pcall(function()
                            bp:Destroy()
                        end)
                    end)
                end
                task.wait()
            end
            local createLine, destroyLine = Ex.grabLine()
            for _ = 1, 8 do
                for _, hrp in ipairs(list) do
                    if hrp.Parent and createLine and destroyLine then
                        pcall(function()
                            createLine:FireServer(hrp, CFrame.new(0, 1e9, 0))
                        end)
                        task.wait()
                        pcall(function()
                            destroyLine:FireServer(hrp)
                        end)
                    end
                end
                task.wait(0.3)
            end
            if myRoot.Parent then
                myRoot.CFrame = saved
                myRoot.AssemblyLinearVelocity = Vector3.zero
            end
            Ex.stopLineSpam()
            if Ex.apis.lineSpam and Ex.apis.lineSpam.Get() then
                Ex.apis.lineSpam.Set(false)
            end
            Notify("Destroy", "完了", 3)
        end)
        Ex.destroying = false
        if not ok then
            Ex.stopLineSpam()
            Notify("Destroy", tostring(err), 4)
        end
    end)
end

-- ==================== アンチ ====================

local function startAntiGrab()
    sync()
    cons:add("AntiGrab", RunService.Heartbeat:Connect(function()
        sync()
        if hrp and hum and hrp.ReceiveAge ~= 0 then
            hrp.Anchored = true
            if IsHeld then IsHeld.Value = false end
            task.spawn(function()
                fireStruggle()
                fireRagdoll(hrp, 0)
            end)
            hum.AutoRotate = true
            local joint = hrp:FindFirstChild("RootJoint")
            if joint then joint.Enabled = true end
            hrp.Anchored = false
        end
    end))
end
local function stopAntiGrab()
    cons:disc("AntiGrab")
end
S.AntiGrab = stopAntiGrab

local function startAntiRagdoll()
    cons:add("AntiRagdoll", RunService.Heartbeat:Connect(function()
        sync()
        if hrp and hum then
            if hum.PlatformStand then hum.PlatformStand = false end
            if hum.Sit and not hum.SeatPart then hum.Sit = false end
            local rd = hum:FindFirstChild("Ragdolled")
            if rd and rd.Value then fireRagdoll(hrp, 0) end
        end
    end))
end
local function stopAntiRagdoll()
    cons:disc("AntiRagdoll")
end
S.AntiRagdoll = stopAntiRagdoll

function Ex.stopArkill()
    Ex.arkill = false
    if Ex.arkConns then
        for _, conn in ipairs(Ex.arkConns) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(Ex.arkConns)
    end
    Ex.arkParts = nil
end
S.Arkill = Ex.stopArkill

function Ex.arkTrack(conn)
    Ex.arkConns = Ex.arkConns or {}
    table.insert(Ex.arkConns, conn)
    return conn
end

function Ex.arkRefresh(char)
    Ex.arkParts = {}
    if not char then return end
    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("BasePart") then Ex.arkParts[desc] = true end
    end
    Ex.arkTrack(char.DescendantAdded:Connect(function(desc)
        if Ex.arkill and desc:IsA("BasePart") then Ex.arkParts[desc] = true end
    end))
    Ex.arkTrack(char.DescendantRemoving:Connect(function(desc)
        if Ex.arkParts then Ex.arkParts[desc] = nil end
    end))
end

function Ex.arkCheck(joint)
    if not Ex.arkill or not joint or not joint.Parent then return end
    if not (joint:IsA("WeldConstraint") or joint:IsA("JointInstance")) then return end
    local p0, p1 = joint.Part0, joint.Part1
    if not p0 or not p1 or not Ex.arkParts then return end
    local mine0 = Ex.arkParts[p0] == true
    local mine1 = Ex.arkParts[p1] == true
    if mine0 == mine1 then return end
    local otherPart = mine0 and p1 or p0
    local myFolder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if myFolder and (otherPart:IsDescendantOf(myFolder) or joint:IsDescendantOf(myFolder)) then return end
    local waypoints = Workspace:FindFirstChild("Waypoints")
    if waypoints and (otherPart:IsDescendantOf(waypoints) or joint:IsDescendantOf(waypoints)) then return end
    pcall(function() joint:Destroy() end)
    local otherModel = otherPart:FindFirstAncestorOfClass("Model")
    local otherPlayer = otherModel and Players:GetPlayerFromCharacter(otherModel)
    if not otherPlayer then
        pcall(function() otherPart:Destroy() end)
    end
end

function Ex.arkWatch(joint)
    if not (joint:IsA("WeldConstraint") or joint:IsA("JointInstance")) then return end
    Ex.arkCheck(joint)
    if not joint.Parent then return end
    local c0, c1
    c0 = joint:GetPropertyChangedSignal("Part0"):Connect(function()
        Ex.arkCheck(joint)
        if not joint.Parent and c0 then c0:Disconnect() end
    end)
    c1 = joint:GetPropertyChangedSignal("Part1"):Connect(function()
        Ex.arkCheck(joint)
        if not joint.Parent and c1 then c1:Disconnect() end
    end)
    Ex.arkTrack(c0)
    Ex.arkTrack(c1)
end

function Ex.startArkill()
    if Ex.arkill then return end
    Ex.arkill = true
    Ex.arkConns = {}
    Notify("Anti Ragdoll Kill", "有効", 2)
    if plr.Character then Ex.arkRefresh(plr.Character) end
    Ex.arkTrack(plr.CharacterAdded:Connect(function(char)
        Ex.arkRefresh(char)
        task.defer(function()
            if not Ex.arkill then return end
            for _, desc in ipairs(Workspace:GetDescendants()) do
                if desc:IsA("WeldConstraint") or desc:IsA("JointInstance") then
                    Ex.arkCheck(desc)
                end
            end
        end)
    end))
    Ex.arkTrack(Workspace.DescendantAdded:Connect(function(desc)
        if Ex.arkill and (desc:IsA("WeldConstraint") or desc:IsA("JointInstance")) then
            Ex.arkWatch(desc)
        end
    end))
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("WeldConstraint") or desc:IsA("JointInstance") then
            Ex.arkCheck(desc)
        end
    end
end

function Ex.stopInfToy()
    Ex.infToy = false
    cons:disc("InfToy")
end
S.InfToy = Ex.stopInfToy

function Ex.startInfToy()
    if Ex.infToy then return end
    Ex.infToy = true
    Notify("無限トイ", "1000", 2)
    local cap = plr:FindFirstChild("ToysLimitCap") or plr:WaitForChild("ToysLimitCap", 5)
    local function apply()
        if not Ex.infToy or not cap or not cap.Parent then return end
        if cap.Value ~= 1000 then cap.Value = 1000 end
    end
    apply()
    if cap then cons:add("InfToy", cap.Changed:Connect(apply)) end
    task.spawn(function()
        while Ex.infToy do
            if not cap or not cap.Parent then
                cap = plr:FindFirstChild("ToysLimitCap")
            end
            apply()
            task.wait(1)
        end
    end)
end

local function startAntiGrabRagdoll()
    local function setup(c)
        if not c then return end
        local h = c:WaitForChild("HumanoidRootPart", 5)
        local hu = c:WaitForChild("Humanoid", 5)
        local hd = c:WaitForChild("Head", 5)
        if not (h and hu and hd) then return end
        cons:add("AGHead", hd.ChildAdded:Connect(function(PO)
            sync()
            if PO.Name == "PartOwner" and not bools.AntigrabRGProc then
                bools.AntigrabRGProc = true
                hu.Sit = false
                fireStruggle(plr)
                task.spawn(function()
                    while (hd and hd.Parent and hd:FindFirstChild("PartOwner")) or (IsHeld and IsHeld.Value) do
                        sync()
                        fireStruggle(plr)
                        fireRagdoll(h, 0)
                        task.wait()
                    end
                end)
                h.Anchored = true
                task.wait(0.5)
                if h and h.Parent then h.Anchored = false end
                bools.AntigrabRGProc = false
            end
        end))
    end
    if plr.Character then setup(plr.Character) end
    cons:add("AGChar", plr.CharacterAdded:Connect(setup))
end
local function stopAntiGrabRagdoll()
    cons:disc("AGHead")
    cons:disc("AGChar")
end
S.AntiGrabRagdoll = stopAntiGrabRagdoll

local function startAntiVoid()
    if not etc.originalVoidHeight then
        etc.originalVoidHeight = Workspace.FallenPartsDestroyHeight
    end
    Workspace.FallenPartsDestroyHeight = -1e95
end
local function stopAntiVoid()
    Workspace.FallenPartsDestroyHeight = etc.originalVoidHeight or -100
end
S.AntiVoid = stopAntiVoid

local function startAntiSit()
    cons:add("AntiSit", RunService.Heartbeat:Connect(function()
        sync()
        if hum and hrp and hum.Health > 0 then
            hum.Sit = false
            hum:ChangeState(Enum.HumanoidStateType.Running)
            local cam = Workspace.CurrentCamera
            if cam then
                local v = cam.CFrame.LookVector
                hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(v.X, 0, v.Z))
            end
        end
    end))
end
local function stopAntiSit()
    cons:disc("AntiSit")
end
S.AntiSit = stopAntiSit

local function setAntiSticky(state)
    local _, shuri = lagScripts()
    if shuri then shuri.Enabled = not state end
end
S.AntiSticky = function()
    setAntiSticky(false)
end

local function startAntiBurn()
    cons:add("AntiBurn", RunService.Heartbeat:Connect(function()
        sync()
        if hrp then
            for _, v in pairs(hrp:GetChildren()) do
                if v.Name == "FireLight" or v.Name == "FireParticleEmitter" or v.Name == "Fire" then
                    v:Destroy()
                end
            end
        end
    end))
end
local function stopAntiBurn()
    cons:disc("AntiBurn")
end
S.AntiBurn = stopAntiBurn

local function startAntiExplosion()
    cons:add("AntiExplosion", Workspace.ChildAdded:Connect(function(model)
        sync()
        pcall(function()
            if model.Name == "Part" and hrp and (model.Position - hrp.Position).Magnitude <= 20 then
                hrp.Anchored = true
                task.wait(0.01)
                if hrp then hrp.Anchored = false end
            end
        end)
    end))
end
local function stopAntiExplosion()
    cons:disc("AntiExplosion")
end
S.AntiExplosion = stopAntiExplosion

local function stopAntiBanana()
    bools.Antbananadest = false
    for name, c in pairs(etc.AntiBananaCon) do
        pcall(function() c:Disconnect() end)
        etc.AntiBananaCon[name] = nil
    end
end
local function startAntiBanana()
    stopAntiBanana()
    bools.Antbananadest = true
    local function handle(banana)
        if not banana then return end
        local hp = banana:FindFirstChild("HoldPart")
        if not hp then return end
        local hRF = hp:FindFirstChild("HoldItemRemoteFunction")
        local dRF = hp:FindFirstChild("DropItemRemoteFunction")
        local rc = hp:FindFirstChild("RigidConstraint")
        if rc and rc:FindFirstChild("Attachment1") then
            repeat task.wait() until not rc:FindFirstChild("Attachment1") or not banana.Parent
        end
        if dRF and hRF then
            repeat
                task.wait()
                task.spawn(function()
                    pcall(function()
                        hRF:InvokeServer(banana, plr.Character)
                    end)
                end)
                pcall(function()
                    dRF:InvokeServer(banana, CFrame.new(0, -51000, 0), Vector3.zero)
                end)
            until not banana.Parent or not bools.Antbananadest
            if banana.Parent then table.insert(etc.Bananans, banana) end
        end
    end
    for _, p in pairs(Players:GetPlayers()) do
        local ct = Workspace:FindFirstChild(p.Name .. "SpawnedInToys")
        if ct then
            for _, c in pairs(ct:GetChildren()) do
                if c.Name == "FoodBanana" then task.spawn(handle, c) end
            end
            etc.AntiBananaCon[ct.Name .. "BC"] = ct.ChildAdded:Connect(function(nc)
                if nc.Name == "FoodBanana" then
                    task.wait(0.1)
                    task.spawn(handle, nc)
                end
            end)
        end
    end
end
S.AntiBanana = stopAntiBanana

local function stopAntiPaint()
    for _, conn in ipairs(etc.paintConnections) do
        if conn.Connected then conn:Disconnect() end
    end
    etc.paintConnections = {}
    for _, data in pairs(etc.paintPartsBackup) do
        pcall(function()
            if data.clone and data.parent then data.clone.Parent = data.parent end
        end)
    end
    etc.paintPartsBackup = {}
end
local function startAntiPaint()
    stopAntiPaint()
    local function eat(obj)
        if not (obj and obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" and obj.Parent) then return end
        pcall(function()
            obj.Archivable = true
            local clone = obj:Clone()
            clone.Archivable = true
            local id
            pcall(function() id = obj:GetDebugId() end)
            etc.paintPartsBackup[id or tostring(obj)] = { clone = clone, parent = obj.Parent }
            obj:Destroy()
        end)
    end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then eat(obj) end
    end
    table.insert(etc.paintConnections, Workspace.DescendantAdded:Connect(function(obj)
        if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then
            task.defer(function() eat(obj) end)
        end
    end))
end
S.AntiPaint = stopAntiPaint

local ADLActive = false
local ADLConn = nil
local function PerformDeleteLegs(c)
    task.wait(0.5)
    if not ADLActive or not c then return end
    local r = c:FindFirstChild("HumanoidRootPart")
    local h = c:FindFirstChild("Humanoid")
    local t = c:FindFirstChild("Torso")
    local ll = c:FindFirstChild("Left Leg")
    local rl = c:FindFirstChild("Right Leg")
    if r and h and t and ll and rl then
        local void = Workspace.FallenPartsDestroyHeight
        local pos = t.CFrame
        Workspace.FallenPartsDestroyHeight = -100
        fireRagdoll(r, 2)
        task.wait(0.5)
        if ll and rl and ll.Parent and rl.Parent then
            rl.CFrame = CFrame.new(0, -10000, 0)
            ll.CFrame = CFrame.new(0, -10000, 0)
        end
        task.wait(0.3)
        if t and t.Parent then t.CFrame = CFrame.new(0, -9970, 0) end
        task.wait(0.5)
        if t and t.Parent then t.CFrame = pos end
        task.wait(0.5)
        Workspace.FallenPartsDestroyHeight = void
        task.spawn(function()
            while ADLActive and c.Parent and h.Health > 0 and not c:FindFirstChild("Left Leg") and not c:FindFirstChild("Right Leg") do
                pcall(function()
                    local cg = plr.PlayerGui:FindFirstChild("ControlsGui")
                    if cg and cg:FindFirstChild("PCFrame") and cg.PCFrame:FindFirstChild("Stand") then
                        if cg.PCFrame.Stand.Visible == false then
                            h.HipHeight = 2
                        else
                            h.HipHeight = 0
                        end
                    end
                end)
                task.wait()
            end
        end)
    end
end
local function startADL()
    ADLActive = true
    task.spawn(function()
        if plr.Character then PerformDeleteLegs(plr.Character) end
    end)
    if ADLConn then ADLConn:Disconnect() end
    ADLConn = plr.CharacterAdded:Connect(function(nc)
        if ADLActive then task.spawn(function() PerformDeleteLegs(nc) end) end
    end)
end
local function stopADL()
    ADLActive = false
    if ADLConn then ADLConn:Disconnect() ADLConn = nil end
end
S.ADL = stopADL

local function deleteLegsOnce()
    if isKicking then StopKick() end
    local c = plr.Character
    if not c then return end
    local ll = c:FindFirstChild("Left Leg")
    local rl = c:FindFirstChild("Right Leg")
    local r = c:FindFirstChild("HumanoidRootPart")
    local t = c:FindFirstChild("Torso")
    if not (ll and rl and r and t) then
        Notify("Delete Legs", "両足がない")
        return
    end
    local void = Workspace.FallenPartsDestroyHeight
    local pos = t.CFrame
    Workspace.FallenPartsDestroyHeight = -100
    fireRagdoll(r, 2)
    task.wait(0.5)
    rl.CFrame = CFrame.new(0, -10000, 0)
    ll.CFrame = CFrame.new(0, -10000, 0)
    task.wait(0.3)
    t.CFrame = CFrame.new(0, -9970, 0)
    task.wait(0.5)
    t.CFrame = pos
    task.wait(0.5)
    Workspace.FallenPartsDestroyHeight = void
    Notify("Delete Legs", "実行した")
end

local ANList = { "CupMugBrown", "PoopPile", "FoodDippyEgg", "FoodCoconut", "FoodBroccoli", "FoodMayonnaise", "InstrumentGuitarViolin", "InstrumentGuitarBanjo" }
local ANSelected = "CupMugBrown"
local ANLooping = false
local ANConn = nil
local function destroyAN()
    refreshRemotes()
    local f = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    local o = f and f:FindFirstChild(ANSelected)
    if o and DestroyToy then pcall(function() DestroyToy:FireServer(o) end) end
end
local function snatchAN(o)
    local c = plr.Character
    if not (o and c) then return end
    local h = c:FindFirstChild("Head")
    if not h then return end
    local hp = o:FindFirstChild("HoldPart")
    if hp then
        local hR = hp:FindFirstChild("HoldItemRemoteFunction")
        local dR = hp:FindFirstChild("DropItemRemoteFunction")
        if hR and dR then
            local dp = h.CFrame * CFrame.new(0, 3, 0)
            task.spawn(function()
                pcall(function()
                    hR:InvokeServer(o, c)
                    dR:InvokeServer(o, dp, dp)
                end)
            end)
        end
    end
end
local function startAN()
    if ANConn then return end
    refreshRemotes()
    ANLooping = true
    ANConn = RunService.Heartbeat:Connect(function()
        if not ANLooping then return end
        local f = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
        if not f then return end
        local o = f:FindFirstChild(ANSelected)
        if not o then
            destroyAN()
            local sp = (plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")) and plr.Character.HumanoidRootPart.CFrame or CFrame.new(0, 5, 0)
            if SpawnToyRemote then
                pcall(function()
                    SpawnToyRemote:InvokeServer(ANSelected, sp, Vector3.new(0, 90, 0))
                end)
            end
            for _ = 1, 15 do
                o = f:FindFirstChild(ANSelected)
                if o then break end
                task.wait()
            end
        end
        if o then snatchAN(o) end
    end)
end
local function stopAN()
    ANLooping = false
    if ANConn then ANConn:Disconnect() ANConn = nil end
    destroyAN()
end
S.AntiNetwork = stopAN

local inputGen = 0
local function startAntiInput()
    bools.AntiInputT = true
    inputGen += 1
    local gen = inputGen
    task.spawn(function()
        while bools.AntiInputT and gen == inputGen do
            refreshRemotes()
            local tf = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
            if not tf then
                task.wait(0.1)
            else
                local TT = "InstrumentGuitarBanjo"
                local toy = tf:FindFirstChild(TT)
                if not toy then
                    local sp = (plr.Character and plr.Character.PrimaryPart) and plr.Character.PrimaryPart.CFrame or CFrame.new(0, 5, 0)
                    if SpawnToyRemote then
                        pcall(function()
                            SpawnToyRemote:InvokeServer(TT, sp, Vector3.new(0, 90, 0))
                        end)
                    end
                    for _ = 1, 15 do
                        toy = tf:FindFirstChild(TT)
                        if toy then break end
                        task.wait()
                    end
                end
                if toy then
                    local c = plr.Character
                    if c then
                        local h = c:FindFirstChild("Head")
                        local hp = toy:FindFirstChild("HoldPart")
                        if h and hp then
                            local hR = hp:FindFirstChild("HoldItemRemoteFunction")
                            local dR = hp:FindFirstChild("DropItemRemoteFunction")
                            if hR and dR then
                                local dp = h.CFrame * CFrame.new(0, 3, 0)
                                task.spawn(function()
                                    pcall(function()
                                        hR:InvokeServer(toy, c)
                                        dR:InvokeServer(toy, dp, dp)
                                    end)
                                end)
                            end
                        end
                    end
                end
                task.wait()
            end
        end
    end)
end
local function stopAntiInput()
    bools.AntiInputT = false
    inputGen += 1
end
S.AntiInput = stopAntiInput

-- ==================== 触るとキル ====================

local defenseEnabled = false
local defenseConnection = nil
local defenseMode = "Fling"
local crazyline = false
local crazylineTask = nil

local function pushVel(a, name, vel, maxForce, life)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    refreshRemotes()
    pcall(function()
        if SetNetworkOwner then SetNetworkOwner:FireServer(r, r.CFrame) end
        if DestroyGrabLine then DestroyGrabLine:FireServer(r) end
        local bv = Instance.new("BodyVelocity")
        bv.Name = name
        bv.MaxForce = maxForce or Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = vel
        bv.P = 12500
        bv.Parent = r
        Debris:AddItem(bv, life or 0.01)
    end)
end

local function pFling(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    local mr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    local delta = r.Position - mr.Position
    if delta.Magnitude < 0.05 then return end
    local aw = delta.Unit
    aw = Vector3.new(aw.X, 0, aw.Z) * 90000
    pushVel(a, "RinneganFling", aw)
end

local function pKillMode(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    local mr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    local delta = r.Position - mr.Position
    if delta.Magnitude < 0.05 then return end
    local aw = delta.Unit
    aw = Vector3.new(aw.X, 0, aw.Z) * 99999999999999
    pushVel(a, "RinneganFling", aw)
end

local function pHeaven(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    pcall(function() r.CFrame = CFrame.new(0, 200, 0) end)
    pushVel(a, "RinneganHeaven", Vector3.new(0, 200, 0), Vector3.new(0, math.huge, 0))
end

local function pKickMode(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    pcall(function() r.CFrame = CFrame.new(0, 999999999999, 0) end)
    pushVel(a, "RinneganHeaven", Vector3.new(0, 99999999999999, 0), Vector3.new(0, math.huge, 0))
end

local function pRagdollMode(a)
    pushVel(a, "RinneganSpy", Vector3.new(0, -20, 0))
end

local function pHell(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    pcall(function()
        for _, p in ipairs(a.Character:GetDescendants()) do
            if p:IsA("BasePart") and not p.Anchored then p.CanCollide = false end
        end
    end)
    pushVel(a, "RinneganSpy", Vector3.new(0, -100000000, 0))
    local nc
    nc = RunService.Heartbeat:Connect(function()
        if not a.Character or not a.Character.Parent then
            nc:Disconnect()
            return
        end
        for _, p in ipairs(a.Character:GetDescendants()) do
            if p:IsA("BasePart") and not p.Anchored then p.CanCollide = false end
        end
    end)
    task.delay(0.01, function()
        if nc then nc:Disconnect() end
    end)
end

local function pChina(a)
    if not a or not a.Character then return end
    local r = a.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    refreshRemotes()
    pcall(function()
        if SetNetworkOwner then SetNetworkOwner:FireServer(r, r.CFrame) end
        if DestroyGrabLine then DestroyGrabLine:FireServer(r) end
        r.CFrame = CFrame.new(591, 153, -101)
    end)
end

local function pSpam()
    while crazyline do
        pcall(function()
            refreshRemotes()
            local c = plr.Character
            if not c then return end
            local h = c:FindFirstChild("Head")
            if not h then return end
            local owner = h:FindFirstChild("PartOwner")
            if not (owner and owner:IsA("StringValue")) then return end
            local a2 = Players:FindFirstChild(owner.Value)
            if not (a2 and a2.Character and CreateGrabLine) then return end
            local ah = a2.Character:FindFirstChild("Head")
            local ar = a2.Character:FindFirstChild("HumanoidRootPart")
            if ah then
                for _ = 1, 10 do pcall(function() CreateGrabLine:FireServer(ah, ah.CFrame) end) end
            end
            if ar then
                for _ = 1, 10 do pcall(function() CreateGrabLine:FireServer(ar, ar.CFrame) end) end
            end
        end)
        task.wait(0.01)
    end
end

local function stopCrazy()
    crazyline = false
    if crazylineTask then
        pcall(function() task.cancel(crazylineTask) end)
        crazylineTask = nil
    end
end

local function startDefense()
    if defenseConnection then return end
    defenseEnabled = true
    defenseConnection = RunService.Heartbeat:Connect(function()
        if not defenseEnabled then return end
        local a = getAttacker()
        if not a then return end
        if defenseMode == "Fling" then pFling(a)
        elseif defenseMode == "Kill" then pKillMode(a)
        elseif defenseMode == "Send to Heaven" then pHeaven(a)
        elseif defenseMode == "Kick" then pKickMode(a)
        elseif defenseMode == "Ragdoll" then pRagdollMode(a)
        elseif defenseMode == "Hell" then pHell(a)
        elseif defenseMode == "China" then pChina(a)
        elseif defenseMode == "GrabLine" then
            if not crazylineTask then
                crazyline = true
                crazylineTask = task.spawn(pSpam)
            end
        end
    end)
end
local function stopDefense()
    defenseEnabled = false
    if defenseConnection then defenseConnection:Disconnect() defenseConnection = nil end
    stopCrazy()
end
S.Defense = stopDefense

local function setDefenseMode(mode)
    defenseMode = mode
    if mode ~= "GrabLine" then stopCrazy() end
end
-- ==================== GUCCI ====================

local GucciCfg = { GucciType = "CreatureBlobman", Enabled = false }
local gucciRunId = 0
local gucciCleanup = nil

local function gucciFindNicePart(model)
    if not model then return nil end
    for _, name in ipairs({ "HumanoidRootPart", "SoundPart", "Handle", "Part", "PrimaryPart" }) do
        local p = model:FindFirstChild(name, true)
        if p and p:IsA("BasePart") then return p end
    end
    return model:FindFirstChildWhichIsA("BasePart", true)
end

local function gucciDestroyToy(model)
    if not model then return end
    pcall(function()
        refreshRemotes()
        if DestroyToy then DestroyToy:FireServer(model) end
        model:Destroy()
    end)
end

local function gucciSpawnToy(toyName, cframe)
    refreshRemotes()
    if not SpawnToyRemote then return nil end
    local folder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if not folder then folder = Workspace:WaitForChild(plr.Name .. "SpawnedInToys", 5) end
    if not folder then return nil end
    local result = nil
    local conn
    conn = folder.ChildAdded:Connect(function(child)
        if child.Name == toyName or string.find(child.Name, toyName, 1, true) then
            result = child
            if conn then conn:Disconnect() end
        end
    end)
    pcall(function()
        SpawnToyRemote:InvokeServer(toyName, cframe or CFrame.new(0, 1e15, 0), Vector3.zero)
    end)
    local t0 = tick()
    while not result and tick() - t0 < 3 do task.wait(0.05) end
    if conn then pcall(function() conn:Disconnect() end) end
    return result
end

local function gucciSno(part, cf)
    if not part then return false end
    sno(part, cf or part.CFrame)
    return true
end

local function gucciResetVelocity(part)
    if not part then return end
    pcall(function()
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
        part.Velocity = Vector3.zero
        part.RotVelocity = Vector3.zero
    end)
end

local function gucciTeleport(part, cf)
    if not part then return end
    pcall(function()
        part.CFrame = cf
        gucciResetVelocity(part)
    end)
end

local function stopGucciAntiGrab()
    GucciCfg.Enabled = false
    gucciRunId += 1
    if gucciCleanup then
        local fn = gucciCleanup
        gucciCleanup = nil
        pcall(fn)
    end
end
S.Gucci = stopGucciAntiGrab

local function runGucciAntiGrab()
    gucciRunId += 1
    local myId = gucciRunId
    local vehicle, seat, nicePart, usedType = nil, nil, nil, nil
    local hideConn = nil
    local respawnFlag = false
    local isHeldVal = plr:FindFirstChild("IsHeld") or IsHeld

    local function cleanup()
        if hideConn then hideConn:Disconnect() hideConn = nil end
        if vehicle then gucciDestroyToy(vehicle) vehicle = nil end
        seat, nicePart, usedType = nil, nil, nil
    end
    gucciCleanup = cleanup

    local function waitTypeChange(currentType)
        while GucciCfg.GucciType == currentType and GucciCfg.Enabled and myId == gucciRunId do
            task.wait()
        end
    end

    local function hideDescendant(desc)
        if desc:IsA("BasePart") then
            desc.Transparency = 1
            desc.CanCollide = false
        elseif desc:IsA("Decal") or desc:IsA("Texture") then
            desc.Transparency = 1
        elseif desc.Name == "ItemSpawnSound" then
            desc:Destroy()
        end
    end

    while GucciCfg.Enabled and myId == gucciRunId do
        task.wait()
        isHeldVal = plr:FindFirstChild("IsHeld") or IsHeld
        local myChar = plr.Character
        local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar:FindFirstChild("Torso") or myChar:FindFirstChild("UpperTorso"))
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not myHum or myHum.Health == 0 then
            plr.CharacterAdded:Wait()
            respawnFlag = true
            task.delay(1, function() respawnFlag = false end)
            task.wait(0.16)
        else
            local ragdolled = myHum:FindFirstChild("Ragdolled")
            local blocked = (not myRoot) or (not ragdolled) or (isHeldVal and isHeldVal.Value) or ragdolled.Value or myHum.Health <= 0
            if not blocked then
                if myHum.Sit then myHum.Sit = false end
                local gucciType = GucciCfg.GucciType
                local stillValid = vehicle and vehicle.Parent and seat and seat.Parent and usedType == gucciType
                local canReuse = false
                if stillValid then
                    local occupant = seat.Occupant
                    if occupant == nil or occupant == myHum then canReuse = true end
                end
                if not canReuse then
                    cleanup()
                    if gucciType == "Train" then
                        local map = Workspace:FindFirstChild("Map")
                        map = map and map:FindFirstChild("AlwaysHereTweenedObjects")
                        map = map and map:FindFirstChild("Train")
                        local object = map and map:FindFirstChild("Object")
                        object = object and object:FindFirstChild("ObjectModel")
                        if not object then
                            Notify("Gucci", "Train doesn't exist!", 3)
                            waitTypeChange(gucciType)
                        else
                            vehicle = object
                            seat = vehicle:FindFirstChildWhichIsA("Seat")
                            nicePart = nil
                            usedType = gucciType
                            if not seat then
                                Notify("Gucci", "Train doesn't have seats!", 3)
                                waitTypeChange(gucciType)
                                cleanup()
                            end
                        end
                    else
                        vehicle = gucciSpawnToy(gucciType, CFrame.new(100000, 500000, 0))
                        seat = vehicle and vehicle:WaitForChild("VehicleSeat", 1.25)
                        nicePart = seat and gucciFindNicePart(vehicle) or nil
                        usedType = gucciType
                        if vehicle then
                            for _, descendant in pairs(vehicle:GetDescendants()) do hideDescendant(descendant) end
                            hideConn = vehicle.DescendantAdded:Connect(hideDescendant)
                        end
                        if not seat then cleanup() end
                    end
                end

                if seat and vehicle and vehicle.Parent and GucciCfg.Enabled and myId == gucciRunId then
                    local vModel, vSeat, vPart = vehicle, seat, nicePart
                    local activeSit = true
                    if vPart then
                        local gucciBP = vPart:FindFirstChild("GucciBP")
                        if gucciBP then gucciBP:Destroy() end
                    end
                    vSeat.Transparency = 1
                    vSeat.CanCollide = false
                    local seatWeldDestroyed = false
                    local savedCF = myRoot.CFrame
                    local sitStart = tick()
                    vSeat.ChildAdded:Once(function(child)
                        if child.Name == "SeatWeld" then
                            child.Enabled = false
                            child:Destroy()
                            seatWeldDestroyed = true
                        end
                    end)
                    local ragdollReady = false
                    task.defer(function()
                        while myHum and myHum.Health > 0 and activeSit and task.wait() do
                            ragdollReady = true
                            fireRagdoll(myRoot, 0)
                        end
                        ragdollReady = true
                    end)
                    while not ragdollReady and myId == gucciRunId do task.wait() end
                    if myId ~= gucciRunId then
                        activeSit = false
                        cleanup()
                        break
                    end
                    vSeat:Sit(myHum)
                    while true do
                        task.wait()
                        local dead = myHum.Health <= 0 or not myRoot.Parent or not vModel.Parent or not vSeat.Parent
                        if dead then break end
                        local done = (isHeldVal and isHeldVal.Value) or (ragdolled and ragdolled.Value) or seatWeldDestroyed or tick() - sitStart > 0.75
                        if done then break end
                    end
                    if seatWeldDestroyed then
                        myHum.Sit = false
                        task.delay(0.15, function()
                            activeSit = false
                            task.wait()
                            if myRoot.Parent then fireRagdoll(myRoot, 0.15) end
                        end)
                        if respawnFlag then gucciTeleport(myRoot, savedCF) end
                        if GucciCfg.GucciType ~= "Train" and vPart then
                            local plotItems = Workspace:FindFirstChild("PlotItems")
                            local isOwned = plotItems and vPart:IsDescendantOf(plotItems)
                            local gotOwner = isOwned or gucciSno(vPart)
                            if gotOwner then
                                local vector = Vector3.new(math.random(-100000, 100000), 100000, math.random(-100000, 100000))
                                local bodyPosition = Instance.new("BodyPosition")
                                bodyPosition.Name = "GucciBP"
                                bodyPosition.D = 200
                                bodyPosition.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                                bodyPosition.Position = vector
                                vModel.Name = "GucciRSC"
                                bodyPosition.Parent = vPart
                            end
                        end
                        task.delay(0.75, function()
                            if not vSeat or not vSeat.Parent or not vModel or not vModel.Parent then return end
                            vSeat.Parent = RS
                            task.wait()
                            if myHum and myHum.Parent then
                                myHum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                            end
                            if vModel and vModel.Parent and vSeat then vSeat.Parent = vModel end
                        end)
                        while vModel.Parent and vSeat.Parent and myHum.Parent and myHum.Health > 0
                            and not (isHeldVal and isHeldVal.Value)
                            and not (ragdolled and ragdolled.Value)
                            and (vSeat.Occupant == nil or vSeat.Occupant == myHum)
                            and GucciCfg.Enabled and GucciCfg.GucciType == gucciType and myId == gucciRunId do
                            task.wait()
                        end
                        local occupant = vSeat.Occupant
                        if occupant and occupant ~= myHum and occupant.Parent then
                            local other = Players:FindFirstChild(occupant.Parent.Name)
                            if other then Notify("Gucci", other.DisplayName .. " sat on your gucci!", 3) end
                        end
                        if myHum and myHum.Parent and myHum.Health > 0 then
                            if myHum.SeatPart and myHum.SeatPart ~= vSeat then
                                Notify("Gucci", "You can't sit on other Vehicles while in Gucci!", 3)
                            end
                            myHum.Sit = true
                            task.wait(0.05)
                            myHum.Sit = false
                            task.wait(0.05)
                        end
                    end
                    if hideConn then hideConn:Disconnect() hideConn = nil end
                    if vModel and vModel.Parent then gucciDestroyToy(vModel) end
                    vehicle, seat, nicePart, usedType = nil, nil, nil, nil
                    activeSit = false
                    task.wait(0.05)
                end
            end
        end
    end
    cleanup()
    if gucciCleanup == cleanup then gucciCleanup = nil end
end

local function startGucci()
    GucciCfg.Enabled = true
    task.spawn(runGucciAntiGrab)
end

local function gucciBinder()
    if isKicking then StopKick() end
    local c = plr.Character or plr.CharacterAdded:Wait()
    local h = FWD(c, "Humanoid")
    if not h then return end
    h.Sit = true
    task.wait(0.02)
    h.Sit = false
    task.wait(0.02)
    task.spawn(function()
        local t = tick()
        while tick() - t < 0.8 do
            for _, v in pairs(c:GetChildren()) do
                if v:IsA("BasePart") then v.Velocity = Vector3.new() end
            end
            task.wait(0.01)
        end
    end)
    local Blob = nil
    local r = FWD(c, "HumanoidRootPart")
    if not r then return end
    refreshRemotes()
    task.spawn(function()
        if SpawnToyRemote then
            SpawnToyRemote:InvokeServer("CreatureBlobman", r.CFrame * CFrame.new(0, 0, -5), Vector3.new(0, -15.716, 0))
        end
        local bp = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
        for _ = 1, 50 do
            Blob = bp and bp:FindFirstChild("CreatureBlobman")
            if Blob then break end
            task.wait(0.05)
        end
    end)
    for _ = 1, 100 do
        if Blob then break end
        task.wait(0.02)
    end
    if not Blob then
        Notify("Gucci", "Blobmanが出ない", 3)
        return
    end
    local Seat = FWD(Blob, "VehicleSeat")
    if Seat then Seat:Sit(h) end
    task.wait(0.4)
    h.Sit = false
    Blob.Name = "Gucci"
    for _, v in pairs(Blob:GetChildren()) do
        if v:IsA("BasePart") then
            v.CanCollide = false
            v.CanTouch = false
            v.CanQuery = false
        end
    end
    Notify("Gucci", "Binder 実行", 2)
end

local GucciLabels = { "Blobman", "Tractor [Invisible]", "Train [Invisible]", "Sleigh [Invisible]" }
local GucciMap = {
    ["Blobman"] = "CreatureBlobman",
    ["Tractor [Invisible]"] = "TractorGreen",
    ["Train [Invisible]"] = "Train",
    ["Sleigh [Invisible]"] = "SantaSleigh",
}
local function setGucciType(label)
    GucciCfg.GucciType = GucciMap[label] or "CreatureBlobman"
end

-- ==================== Anti-Kick ====================

local KickCfg = {
    Tinko = false,
    kickitemToggle = false,
    kickitemPCLD = nil,
    kickitemPCLDcon = nil,
    AntikickT = false,
    AntikickResetToggle = false,
    AntikickLeaveToggle = false,
    AutoTurnOnAntiKick = false,
    Contuuti = {},
}
local SelectedToy = "SpookyCandle1"
local ItemMap = {
    ["Japanese Lantern"] = "JapaneseLantern",
    ["Spray Can"] = "SprayCanWD",
    ["Spooky Candle"] = "SpookyCandle1",
}
local ItemLabels = { "Spooky Candle", "Japanese Lantern", "Spray Can" }

local hkConn = nil
local hkExpectDeath = false
local hkOn = false
local function stopBreakPcld()
    hkOn = false
    hkExpectDeath = false
    if hkConn then hkConn:Disconnect() hkConn = nil end
end
local function startBreakPcld()
    stopBreakPcld()
    hkOn = true
    hkConn = plr.CharacterAdded:Connect(function(c)
        if not hkOn or not c then return end
        local newHum = c:WaitForChild("Humanoid", 5)
        if not newHum then return end
        if not hkExpectDeath then
            hkExpectDeath = true
            newHum:ChangeState(Enum.HumanoidStateType.Dead)
        else
            hkExpectDeath = false
        end
    end)
    hkExpectDeath = false
    local c = plr.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then h.Health = 0 end
end
S.BreakPcld = stopBreakPcld

local function stopKickItem()
    KickCfg.kickitemToggle = false
    if KickCfg.kickitemPCLDcon then
        KickCfg.kickitemPCLDcon:Disconnect()
        KickCfg.kickitemPCLDcon = nil
    end
    KickCfg.kickitemPCLD = nil
    task.spawn(function()
        refreshRemotes()
        local invF = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
        if invF and DestroyToy then
            for _, v in pairs(invF:GetChildren()) do
                if v.Name == "AntiKickItem" then pcall(function() DestroyToy:FireServer(v) end) end
            end
        end
    end)
end

local function startKickItem()
    KickCfg.kickitemToggle = true
    task.spawn(function()
        local Item, SoundPart
        while KickCfg.kickitemToggle do
            task.wait()
            refreshRemotes()
            sync()
            local c = plr.Character
            local hrp2 = c and c:FindFirstChild("HumanoidRootPart")
            local hum2 = c and c:FindFirstChild("Humanoid")
            local invF = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
            if hrp2 and hum2 and hum2.Health > 0 and invF and not (InPlot and InPlot.Value) then
                if not KickCfg.kickitemPCLD and not KickCfg.kickitemPCLDcon then
                    KickCfg.kickitemPCLDcon = RunService.Heartbeat:Connect(function()
                        if KickCfg.kickitemPCLD or not hrp2 or not hrp2.Parent then
                            if KickCfg.kickitemPCLDcon then
                                KickCfg.kickitemPCLDcon:Disconnect()
                                KickCfg.kickitemPCLDcon = nil
                            end
                            return
                        end
                        for _, v in pairs(Workspace:GetChildren()) do
                            if v.Name == "PlayerCharacterLocationDetector" and v:IsA("BasePart") then
                                if (v.Position - hrp2.Position).Magnitude <= 2 then
                                    KickCfg.kickitemPCLD = v
                                    break
                                end
                            end
                        end
                    end)
                end
                Item = invF:FindFirstChild("AntiKickItem")
                SoundPart = Item and Item:FindFirstChild("Hitbox")
                if not Item or not SoundPart then
                    for _, v in pairs(invF:GetChildren()) do
                        if v.Name == "AntiKickItem" and DestroyToy then
                            pcall(function() DestroyToy:FireServer(v) end)
                        end
                    end
                    if InPlot and InPlot.Value and InOwnedPlot and not InOwnedPlot.Value then
                        local t0 = tick()
                        while KickCfg.kickitemToggle and InPlot.Value and tick() - t0 < 8 do
                            task.wait(0.2)
                        end
                    end
                    if CanSpawnToy and not CanSpawnToy.Value then
                        local t0 = tick()
                        while KickCfg.kickitemToggle and not CanSpawnToy.Value and tick() - t0 < 5 do
                            task.wait(0.1)
                        end
                    end
                    if not KickCfg.kickitemToggle then break end
                    local curHrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if curHrp and SpawnToyRemote then
                        local SpawnCF = (KickCfg.kickitemPCLD or curHrp).CFrame * CFrame.new(0, 14, 20)
                        local homeContainer = nil
                        local plotItems = Workspace:FindFirstChild("PlotItems")
                        local plots = Workspace:FindFirstChild("Plots")
                        if plots and plotItems then
                            for i = 1, 5 do
                                local Plot = plots:FindFirstChild("Plot" .. i)
                                if Plot then
                                    local sign = Plot:FindFirstChild("PlotSign")
                                    local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
                                    if owners then
                                        for _, v in pairs(owners:GetChildren()) do
                                            if v.Value == plr.Name then
                                                homeContainer = plotItems:FindFirstChild("Plot" .. i)
                                                break
                                            end
                                        end
                                    end
                                end
                                if homeContainer then break end
                            end
                        end
                        local Container = (InOwnedPlot and InOwnedPlot.Value and homeContainer) or invF
                        if Container then
                            local spawned = nil
                            local conn = Container.ChildAdded:Connect(function(child)
                                if child.Name == SelectedToy then spawned = child end
                            end)
                            task.spawn(function()
                                pcall(function()
                                    SpawnToyRemote:InvokeServer(SelectedToy, SpawnCF, Vector3.zero)
                                end)
                            end)
                            local st = tick()
                            repeat task.wait() until spawned or (tick() - st) > 2.5 or not KickCfg.kickitemToggle
                            if conn then conn:Disconnect() end
                            Item = spawned
                        end
                    end
                    if Item then
                        SoundPart = FWD(Item, "Hitbox", 0.5)
                        if SoundPart then sno(SoundPart) end
                        for _, v in pairs(Item:GetChildren()) do
                            if v:IsA("BasePart") then
                                v.CanCollide = false
                                v.Transparency = 0.8
                                v.Color = Color3.fromRGB(0, 255, 255)
                            end
                        end
                        Item.Name = "AntiKickItem"
                    end
                end
                if SoundPart then
                    local po = SoundPart:FindFirstChild("PartOwner")
                    if not (po and po.Value == plr.Name) then sno(SoundPart) end
                    local targetPart = KickCfg.kickitemPCLD or hrp2:FindFirstChild("FirePlayerPart") or hrp2
                    if targetPart then
                        SoundPart.CFrame = targetPart.CFrame
                        SoundPart.AssemblyLinearVelocity = Vector3.zero
                        SoundPart.AssemblyAngularVelocity = Vector3.zero
                    end
                end
            end
        end
    end)
end
S.KickItem = stopKickItem

local shurikenRunning = false
local function destroyShuriken()
    refreshRemotes()
    local targetInv = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if targetInv and DestroyToy then
        for _, v in pairs(targetInv:GetChildren()) do
            if v.Name == "AntiKick" or v.Name == "NinjaShuriken" then
                pcall(function() DestroyToy:FireServer(v) end)
            end
        end
    end
end

local function stickKunai(kunai)
    if not (kunai and kunai:FindFirstChild("StickyPart")) then return end
    local curHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not curHRP then return end
    if kunai:FindFirstChild("SoundPart") then
        local po = kunai.SoundPart:FindFirstChild("PartOwner")
        if not po or po.Value ~= plr.Name then sno(kunai.SoundPart) end
    end
    local firePart = curHRP:FindFirstChild("FirePlayerPart") or curHRP:WaitForChild("FirePlayerPart", 5)
    if firePart then
        fireSticky(kunai.StickyPart, firePart, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)))
    end
    for _, obj in pairs(kunai:GetChildren()) do
        if obj:IsA("BasePart") then
            obj.CanTouch = false
            obj.CanCollide = false
            obj.CanQuery = false
            obj.Transparency = 1
        end
    end
    kunai.Name = "AntiKick"
end

local function waitCanSpawn()
    sync()
    if not CanSpawnToy then return true end
    local t = tick()
    while KickCfg.AntikickT and not CanSpawnToy.Value do
        if tick() - t > 5 then return false end
        task.wait(0.1)
    end
    return KickCfg.AntikickT and (not CanSpawnToy or CanSpawnToy.Value)
end

local function getHomeInfo()
    local plotItems = Workspace:FindFirstChild("PlotItems")
    local plots = Workspace:FindFirstChild("Plots")
    local pip = plotItems and plotItems:FindFirstChild("PlayersInPlots")
    local inPlots = pip and pip:FindFirstChild(plr.Name) ~= nil
    local isHome, homeFolder = false, nil
    if inPlots and plots and plotItems then
        for _, v in pairs(plots:GetChildren()) do
            local sign = v:FindFirstChild("PlotSign")
            local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
            if owners then
                for _, b in pairs(owners:GetChildren()) do
                    if b.Value == plr.Name then
                        local folder = plotItems:FindFirstChild(v.Name)
                        if folder then
                            isHome = true
                            homeFolder = folder
                            break
                        end
                    end
                end
            end
            if isHome then break end
        end
    end
    return inPlots, isHome, homeFolder, plots
end

local function homeTimeOk(plots, homeFolder)
    local ok, res = pcall(function()
        local plot = plots and plots:FindFirstChild(homeFolder.Name)
        local sign = plot and plot:FindFirstChild("PlotSign")
        local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
        return owners.Value.TimeRemainingNum.Value > 89
    end)
    return ok and res == true
end

local function spawnShurikenAt(cf, homeFolder, inPlots, isHome, invF)
    refreshRemotes()
    if not SpawnToyRemote then return nil end
    task.spawn(function()
        pcall(function()
            SpawnToyRemote:InvokeServer("NinjaShuriken", cf, Vector3.zero)
        end)
    end)
    if isHome and homeFolder then
        return homeFolder:WaitForChild("NinjaShuriken", 2)
    end
    if (not inPlots) and invF then
        return invF:WaitForChild("NinjaShuriken", 2)
    end
    return nil
end

local shurikenGen = 0
local function startShuriken()
    shurikenGen += 1
    local gen = shurikenGen
    shurikenRunning = true
    KickCfg.AntikickT = true
    task.spawn(function()
        while KickCfg.AntikickT and gen == shurikenGen do
            task.wait(0.005)
            local c = plr.Character
            local myHum = c and c:FindFirstChild("Humanoid")
            if c and myHum and myHum.Health > 0 then
                local okLoop, errLoop = pcall(function()
                    local inPlots, isHome, homeFolder, plots = getHomeInfo()
                    local invF = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
                    local kunai = invF and (invF:FindFirstChild("NinjaShuriken") or invF:FindFirstChild("AntiKick"))
                    if inPlots and isHome and homeFolder and homeTimeOk(plots, homeFolder) then
                        if waitCanSpawn() then
                            local curHRP = c:FindFirstChild("HumanoidRootPart")
                            if curHRP then
                                local spawned = spawnShurikenAt(curHRP.CFrame * CFrame.new(0, 12, 20), homeFolder, inPlots, isHome, invF)
                                if spawned then
                                    kunai = spawned
                                    stickKunai(kunai)
                                end
                            end
                        end
                    end
                    if not kunai then
                        if not inPlots and waitCanSpawn() then
                            local curHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                            if curHRP then
                                kunai = spawnShurikenAt(curHRP.CFrame * CFrame.new(0, 12, 20), homeFolder, inPlots, isHome, invF)
                                if kunai then stickKunai(kunai) end
                            end
                        end
                    end
                    if kunai and kunai.Parent and kunai:FindFirstChild("StickyPart") and kunai.StickyPart.CanTouch == true then
                        local curHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                        if curHRP and (curHRP.Position - kunai.StickyPart.Position).Magnitude < 20 then
                            stickKunai(kunai)
                        else
                            destroyShuriken()
                            kunai = nil
                        end
                    end
                    if kunai and kunai:FindFirstChild("StickyPart") then
                        local weld = kunai.StickyPart:FindFirstChild("StickyWeld")
                        local curHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                        local far = curHRP and (curHRP.Position - kunai.StickyPart.Position).Magnitude >= 20
                        if far or not weld or not weld.Part1 then
                            destroyShuriken()
                        end
                    end
                end)
                if not okLoop then warnOnce("shuriken", tostring(errLoop)) end
            end
        end
        if gen == shurikenGen then shurikenRunning = false end
    end)
end

local function stopShuriken()
    KickCfg.AntikickT = false
    shurikenGen += 1
    shurikenRunning = false
    destroyShuriken()
end
S.Shuriken = stopShuriken

local function stopPencil()
    KickCfg.Tinko = false
    refreshRemotes()
    local spawnedFolder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if spawnedFolder and DestroyToy then
        local ddd = spawnedFolder:FindFirstChild("PencilDDD")
        if ddd then pcall(function() DestroyToy:FireServer(ddd) end) end
    end
end

local function startPencil()
    KickCfg.Tinko = true
    task.spawn(function()
        while KickCfg.Tinko do
            refreshRemotes()
            local spawnedFolder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
            while KickCfg.Tinko and spawnedFolder and not spawnedFolder:FindFirstChild("PencilDDD") do
                if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") and SpawnToyRemote then
                    local existing = {}
                    for _, child in pairs(spawnedFolder:GetChildren()) do existing[child] = true end
                    pcall(function()
                        SpawnToyRemote:InvokeServer("ToolPencil", CFrame.new(plr.Character.HumanoidRootPart.Position) + Vector3.new(0, 0, 15), Vector3.zero)
                    end)
                    local newPencil = nil
                    local startTime = tick()
                    repeat
                        for _, child in pairs(spawnedFolder:GetChildren()) do
                            if not existing[child] and child.Name == "ToolPencil" then
                                newPencil = child
                                break
                            end
                        end
                        task.wait()
                    until newPencil or (tick() - startTime > 2) or not KickCfg.Tinko
                    if newPencil then newPencil.Name = "PencilDDD" end
                end
                task.wait()
                spawnedFolder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
            end
            local char = plr.Character
            local torso = char and (char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if torso and hrp and spawnedFolder and spawnedFolder:FindFirstChild("PencilDDD") then
                local pencil = spawnedFolder.PencilDDD
                if pencil:FindFirstChild("StickyPart") and pencil.StickyPart:FindFirstChild("StickyWeld") then
                    if pencil.StickyPart.StickyWeld.Part1 ~= torso then
                        local a = pencil:FindFirstChild("SoundPart") and pencil.SoundPart.Position
                        local dist = a and (a - hrp.Position).Magnitude
                        if dist and dist > 20 then
                            if DestroyToy then pcall(function() DestroyToy:FireServer(pencil) end) end
                        else
                            fireSticky(pencil.StickyPart, torso, CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0))
                            for _, prt in pairs(pencil:GetChildren()) do
                                if prt:IsA("BasePart") then prt.CanQuery = false end
                            end
                            task.wait(0.2)
                        end
                    end
                end
            end
            task.wait()
        end
    end)
end
S.Pencil = stopPencil

local function discNotify(key)
    local c = KickCfg.Contuuti[key]
    if typeof(c) == "RBXScriptConnection" then
        pcall(function() c:Disconnect() end)
    end
    KickCfg.Contuuti[key] = nil
end

local function needGameNotify()
    refreshRemotes()
    if not GameCorrectionsNotify then
        warnOnce("gcn", "GameCorrectionsNotify が見つからない")
        return false
    end
    return true
end

local antiKickApi = nil

local function startAutoReset()
    if not needGameNotify() then return end
    discNotify("GameNotify")
    KickCfg.AntikickResetToggle = true
    KickCfg.Contuuti.GameNotify = GameCorrectionsNotify.OnClientEvent:Connect(function(actionType)
        if actionType == "Flying" and KickCfg.AntikickResetToggle then
            fireStruggle(plr)
            local c = plr.Character
            local h = c and c:FindFirstChild("Humanoid")
            if h then h.Health = 0 end
        end
    end)
end
local function stopAutoReset()
    KickCfg.AntikickResetToggle = false
    discNotify("GameNotify")
end
S.AutoReset = stopAutoReset

local function startAutoLeave()
    if not needGameNotify() then return end
    discNotify("GameLeaveNotify")
    KickCfg.AntikickLeaveToggle = true
    KickCfg.Contuuti.GameLeaveNotify = GameCorrectionsNotify.OnClientEvent:Connect(function(actionType)
        if actionType == "Flying" and KickCfg.AntikickLeaveToggle then
            plr:Kick("Disconnected to prevent ban.")
        end
    end)
end
local function stopAutoLeave()
    KickCfg.AntikickLeaveToggle = false
    discNotify("GameLeaveNotify")
end
S.AutoLeave = stopAutoLeave

local function startAutoEnable()
    if not needGameNotify() then return end
    discNotify("AntiKickAutoOn")
    KickCfg.AutoTurnOnAntiKick = true
    KickCfg.Contuuti.AntiKickAutoOn = GameCorrectionsNotify.OnClientEvent:Connect(function(actionType)
        if actionType == "Flying" and KickCfg.AutoTurnOnAntiKick then
            if antiKickApi then
                antiKickApi.Set(true)
            else
                startShuriken()
            end
        end
    end)
end
local function stopAutoEnable()
    KickCfg.AutoTurnOnAntiKick = false
    discNotify("AntiKickAutoOn")
end
S.AutoEnable = stopAutoEnable

S.Third = function()
    if thirdPersonEnabled then ToggleThirdPerson(false) end
end
S.Lag = function()
    if antiLagEnabled then ToggleAntiLag(false) end
end

local function stopAll()
    for _, fn in pairs(S) do
        pcall(fn)
    end
    cons:discAll()
end

Ex.poses = {
    ["肩車"] = {
        Body = { 0, 2.3, 1 },
        ["Right Arm"] = { 30, 0, -40 },
        ["Left Arm"] = { 30, 0, 40 },
        ["Right Leg"] = { 76, 7, 29 },
        ["Left Leg"] = { 76, 7, -29 },
        Head = { -20, 0, 0 },
        Torso = { 8, 0, 0 },
    },
    ["ジョジョ立ち"] = {
        Body = { -2.8, 1.3, 2.75 },
        ["Right Arm"] = { -16, 0.3, -6.7 },
        ["Left Arm"] = { -2, 0, 0 },
        ["Right Leg"] = { -16, 22.5, -1 },
        ["Left Leg"] = { -18.4, 40, -2 },
        Head = { -21.9, 17.8, 0 },
        Torso = { 9.6, 27.1, 0 },
    },
}
Ex.poseName = "肩車"
Ex.limbNames = {
    ["Right Arm"] = { "Right Arm", "RightUpperArm" },
    ["Left Arm"] = { "Left Arm", "LeftUpperArm" },
    ["Right Leg"] = { "Right Leg", "RightUpperLeg" },
    ["Left Leg"] = { "Left Leg", "LeftUpperLeg" },
    Head = { "Head" },
    Torso = { "Torso", "UpperTorso" },
}

function Ex.posePart(char, names)
    if not char then return nil end
    for _, name in ipairs(names) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then return p end
    end
    return nil
end

function Ex.cleanPose(char)
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d.Name == "DHUB_PoseBP" or d.Name == "DHUB_PoseBG" then
            pcall(function() d:Destroy() end)
        end
    end
end

function Ex.stopPose()
    Ex.posing = false
    cons:disc("Pose")
    if Ex.poseTarget then Ex.cleanPose(Ex.poseTarget.Character) end
end
S.Pose = Ex.stopPose

function Ex.startPose()
    if Ex.posing then return end
    local target = Ex.needTarget()
    if not target then
        task.defer(function()
            if Ex.apis.pose then Ex.apis.pose.Set(false) end
        end)
        return
    end
    Ex.posing = true
    Ex.poseTarget = target
    Notify("Pose", Ex.poseName or "肩車", 2)
    local char0 = target.Character
    local root0 = char0 and char0:FindFirstChild("HumanoidRootPart")
    if root0 then fireRagdoll(root0, 2) end
    cons:add("Pose", RunService.Heartbeat:Connect(function()
        if not Ex.posing or not target.Parent then return end
        local pose = Ex.poses[Ex.poseName or "肩車"]
        local me = plr.Character
        local myRoot = me and me:FindFirstChild("HumanoidRootPart")
        local char = target.Character
        if not pose or not myRoot or not char then return end
        local torso = Ex.posePart(char, Ex.limbNames.Torso) or char:FindFirstChild("HumanoidRootPart")
        if not torso then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = true end
        local bp = torso:FindFirstChild("DHUB_PoseBP")
        if not bp then
            bp = Instance.new("BodyPosition")
            bp.Name = "DHUB_PoseBP"
            bp.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            bp.P = 25000
            bp.D = 450
            bp.Parent = torso
        end
        local off = pose.Body
        bp.Position = (myRoot.CFrame * CFrame.new(off[1], off[2], off[3])).Position
        local face = CFrame.lookAt(torso.Position, Vector3.new(myRoot.Position.X, torso.Position.Y, myRoot.Position.Z))
        for limb, names in pairs(Ex.limbNames) do
            local ang = pose[limb]
            local part = Ex.posePart(char, names)
            if part and ang then
                local socket = part:FindFirstChild("BallSocketConstraint")
                if socket then
                    socket.LimitsEnabled = false
                    socket.TwistLimitsEnabled = false
                end
                local bg = part:FindFirstChild("DHUB_PoseBG")
                if not bg then
                    bg = Instance.new("BodyGyro")
                    bg.Name = "DHUB_PoseBG"
                    bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
                    bg.P = 7500
                    bg.D = 500
                    bg.Parent = part
                end
                local rot = CFrame.Angles(math.rad(ang[1]), math.rad(ang[2]), math.rad(ang[3]))
                bg.CFrame = (limb == "Torso") and (face * rot) or (torso.CFrame * rot)
            end
        end
    end))
end

function Ex.espGui()
    local pg = plr:FindFirstChild("PlayerGui") or plr:WaitForChild("PlayerGui")
    local g = pg:FindFirstChild("DHUB_ESP")
    if not g then
        g = Instance.new("ScreenGui")
        g.Name = "DHUB_ESP"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.Parent = pg
    end
    return g
end

function Ex.clearMarks(bucket)
    for _, objs in pairs(bucket) do
        for _, o in ipairs(objs) do
            if typeof(o) == "Instance" then pcall(function() o:Destroy() end) end
        end
    end
    table.clear(bucket)
end

function Ex.mark(gui, part, text, fill)
    local bb = Instance.new("BillboardGui")
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(160, 32)
    bb.StudsOffset = Vector3.new(0, 2.2, 0)
    bb.Adornee = part
    bb.Parent = gui
    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.fromScale(1, 1)
    tl.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    tl.BackgroundTransparency = 0.25
    tl.TextColor3 = Color3.fromRGB(255, 240, 120)
    tl.Font = Enum.Font.GothamBold
    tl.TextSize = 14
    tl.Text = text
    tl.Parent = bb
    local hl = Instance.new("Highlight")
    hl.Adornee = part
    hl.FillColor = fill
    hl.OutlineColor = Color3.new(1, 1, 1)
    hl.FillTransparency = 0.45
    hl.Parent = gui
    return { bb, hl, tl }
end

Ex.pcldMarks = {}
function Ex.stopPCLD()
    Ex.pcldEsp = false
    cons:disc("PCLDEsp")
    Ex.clearMarks(Ex.pcldMarks)
end
S.PCLD = Ex.stopPCLD

function Ex.startPCLD()
    if Ex.pcldEsp then return end
    Ex.pcldEsp = true
    local gui = Ex.espGui()
    local acc = 0
    cons:add("PCLDEsp", RunService.Heartbeat:Connect(function(dt)
        if not Ex.pcldEsp then return end
        acc += dt
        if acc < 0.45 then return end
        acc = 0
        local seen = {}
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "PlayerCharacterLocationDetector" then
                seen[d] = true
                local owner = "PCLD"
                local model = d.Parent
                if model and Players:FindFirstChild(model.Name) then
                    owner = Players:FindFirstChild(model.Name).DisplayName
                elseif model and model.Name ~= "Workspace" then
                    owner = model.Name
                end
                local mark = Ex.pcldMarks[d]
                if not mark then
                    mark = Ex.mark(gui, d, owner, Color3.fromRGB(255, 220, 40))
                    Ex.pcldMarks[d] = mark
                end
                mark[1].Adornee = d
                mark[2].Adornee = d
                mark[3].Text = owner
            end
        end
        for part, objs in pairs(Ex.pcldMarks) do
            if not seen[part] or not part.Parent then
                for _, o in ipairs(objs) do
                    if typeof(o) == "Instance" then pcall(function() o:Destroy() end) end
                end
                Ex.pcldMarks[part] = nil
            end
        end
    end))
    Notify("PCLD", "表示", 2)
end

Ex.stickyMarks = {}
function Ex.stopStickyEsp()
    Ex.stickyEsp = false
    cons:disc("StickyEsp")
    Ex.clearMarks(Ex.stickyMarks)
end
S.StickyEsp = Ex.stopStickyEsp

function Ex.startStickyEsp()
    if Ex.stickyEsp then return end
    Ex.stickyEsp = true
    local gui = Ex.espGui()
    local acc = 0
    cons:add("StickyEsp", RunService.Heartbeat:Connect(function(dt)
        if not Ex.stickyEsp then return end
        acc += dt
        if acc < 0.45 then return end
        acc = 0
        local seen = {}
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d.Name == "StickyPart" and d:IsA("BasePart") then
                local weld = d:FindFirstChild("StickyWeld")
                local stuck = weld and weld:IsA("Weld") and weld.Part1
                if stuck then
                    local host = d.Parent or d
                    seen[host] = true
                    local who = weld.Part1.Parent and weld.Part1.Parent.Name or "?"
                    local pl = Players:FindFirstChild(who)
                    local text = "張り付き → " .. (pl and pl.DisplayName or who)
                    local mark = Ex.stickyMarks[host]
                    if not mark then
                        mark = Ex.mark(gui, host:IsA("Model") and (host.PrimaryPart or d) or d, text, Color3.fromRGB(255, 70, 90))
                        Ex.stickyMarks[host] = mark
                    end
                    local adornee = host:IsA("Model") and (host.PrimaryPart or d) or d
                    mark[1].Adornee = adornee
                    mark[2].Adornee = host:IsA("Model") and host or d
                    mark[3].Text = text
                end
            end
        end
        for host, objs in pairs(Ex.stickyMarks) do
            if not seen[host] or (typeof(host) == "Instance" and not host.Parent) then
                for _, o in ipairs(objs) do
                    if typeof(o) == "Instance" then pcall(function() o:Destroy() end) end
                end
                Ex.stickyMarks[host] = nil
            end
        end
    end))
    Notify("張り付き", "表示", 2)
end

Ex.guarded = {}
Ex.guardCF = {}
Ex.guardShurikens = {}

function Ex.guardAdd()
    local target = Ex.needTarget()
    if not target then return end
    Ex.guarded[target] = true
    Notify("保護", target.DisplayName .. " を追加", 2)
end

function Ex.guardRemove()
    local target = selectedPlayer
    if not target then
        Notify("Error", "未選択", 2)
        return
    end
    Ex.guarded[target] = nil
    Ex.guardCF[target] = nil
    local toy = Ex.guardShurikens[target]
    Ex.guardShurikens[target] = nil
    if toy and DestroyToy then
        pcall(function() DestroyToy:FireServer(toy) end)
    end
    Notify("保護", target.DisplayName .. " を解除", 2)
end

function Ex.stopGuardKick()
    Ex.guardKick = false
    for p, toy in pairs(Ex.guardShurikens) do
        if toy and DestroyToy then
            pcall(function() DestroyToy:FireServer(toy) end)
        end
        Ex.guardShurikens[p] = nil
    end
end
S.GuardKick = Ex.stopGuardKick

function Ex.startGuardKick()
    if Ex.guardKick then return end
    Ex.guardKick = true
    Notify("保護", "アンチキック付与", 2)
    task.spawn(function()
        while Ex.guardKick do
            for p in pairs(Ex.guarded) do
                if not p.Parent then
                    Ex.guarded[p] = nil
                else
                    local char = p.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local box = hrp and hrp:FindFirstChild("RagdollTouchedHitbox")
                    local toy = Ex.guardShurikens[p]
                    local weld = toy and toy.Parent and toy:FindFirstChild("StickyPart") and toy.StickyPart:FindFirstChild("StickyWeld")
                    if box and not (weld and weld.Part1 == box) then
                        if toy and DestroyToy then
                            pcall(function() DestroyToy:FireServer(toy) end)
                        end
                        local spawned = SpawnToyReliable("NinjaShuriken")
                        if spawned then
                            local sticky = spawned:WaitForChild("StickyPart", 1.5)
                            local sw = sticky and sticky:WaitForChild("StickyWeld", 1.5)
                            if sticky and sw then
                                sno(sticky)
                                local touch = sticky:FindFirstChild("TouchInterest")
                                if touch then touch:Destroy() end
                                fireSticky(sticky, box, CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(90), 0, 0))
                                Ex.guardShurikens[p] = spawned
                            elseif DestroyToy then
                                pcall(function() DestroyToy:FireServer(spawned) end)
                            end
                        end
                    end
                end
            end
            task.wait(0.4)
        end
    end)
end

function Ex.rememberGuard()
    for p in pairs(Ex.guarded) do
        local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local rec = Ex.guardCF[p]
            if not rec then
                rec = {}
                Ex.guardCF[p] = rec
            end
            local head = p.Character:FindFirstChild("Head")
            local owner = head and head:FindFirstChild("PartOwner")
            local val = owner and owner:IsA("StringValue") and owner.Value or ""
            local grabbed = val ~= "" and val ~= plr.Name
            if not grabbed then
                rec.cf = hrp.CFrame
            end
            rec.grabbed = grabbed
            rec.hrp = hrp
        end
    end
end

function Ex.restoreGuard(p)
    local rec = Ex.guardCF[p]
    local hrp = rec and rec.hrp
    if not hrp or not hrp.Parent or not rec.cf then return end
    sno(hrp)
    hrp.CFrame = rec.cf
    hrp.AssemblyLinearVelocity = Vector3.zero
end

function Ex.stopGuardGrab()
    Ex.guardGrab = false
end
S.GuardGrab = Ex.stopGuardGrab

function Ex.startGuardGrab()
    if Ex.guardGrab then return end
    Ex.guardGrab = true
    Notify("保護", "アンチグラブ付与", 2)
    if not Ex.guardLoop then
        Ex.guardLoop = true
        task.spawn(function()
            while Ex.guardGrab or Ex.guardBoom do
                Ex.rememberGuard()
                if Ex.guardGrab then
                    for p, rec in pairs(Ex.guardCF) do
                        if Ex.guarded[p] and rec.grabbed then
                            Ex.restoreGuard(p)
                        end
                    end
                end
                task.wait(0.1)
            end
            Ex.guardLoop = false
        end)
    end
end

function Ex.stopGuardBoom()
    Ex.guardBoom = false
    cons:disc("GuardBoom")
end
S.GuardBoom = Ex.stopGuardBoom

function Ex.startGuardBoom()
    if Ex.guardBoom then return end
    Ex.guardBoom = true
    Notify("保護", "アンチ爆発付与", 2)
    if not Ex.guardLoop then
        Ex.guardLoop = true
        task.spawn(function()
            while Ex.guardGrab or Ex.guardBoom do
                Ex.rememberGuard()
                if Ex.guardGrab then
                    for p, rec in pairs(Ex.guardCF) do
                        if Ex.guarded[p] and rec.grabbed then
                            Ex.restoreGuard(p)
                        end
                    end
                end
                task.wait(0.1)
            end
            Ex.guardLoop = false
        end)
    end
    cons:add("GuardBoom", Workspace.ChildAdded:Connect(function(child)
        if not Ex.guardBoom or not child:IsA("BasePart") or child.Name ~= "Part" then return end
        for p in pairs(Ex.guarded) do
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (child.Position - hrp.Position).Magnitude <= 20 then
                Ex.restoreGuard(p)
            end
        end
    end))
end

-- ==================== UI ====================

local C = {
    bg = Color3.fromRGB(16, 20, 30),
    header = Color3.fromRGB(14, 52, 98),
    off = Color3.fromRGB(40, 46, 62),
    on = Color3.fromRGB(28, 145, 82),
    danger = Color3.fromRGB(168, 48, 48),
    dangerOn = Color3.fromRGB(36, 140, 64),
    text = Color3.fromRGB(245, 247, 255),
    sub = Color3.fromRGB(170, 196, 230),
    yellow = Color3.fromRGB(255, 214, 80),
    btn = Color3.fromRGB(48, 72, 118),
    tab = Color3.fromRGB(28, 34, 48),
    tabOn = Color3.fromRGB(22, 96, 168),
    list = Color3.fromRGB(26, 30, 42),
}

local function corner(inst, r)
    local u = Instance.new("UICorner")
    u.CornerRadius = UDim.new(0, r or 8)
    u.Parent = inst
end


-- ==================== 追加機能（MakeUIより前に移動） ====================
-- ==================== 追加機能パッチ (2026-12-27) ====================
-- AntiRagdoll独立 / AntiGrab独立 / AntiRagdollBreak / BlobmanBreak
-- 既存コードは削除せず追加のみ

Ex.antiRagdoll = false
Ex.antiRagdollCon = nil
Ex.ragdollSafe = nil
Ex.antiGrab = false
Ex.antiGrabCon = nil
Ex.antiRagdollBreak = false
Ex.blobBreak = false
Ex.blobBreakCon = nil
Ex.blobBreakInterval = 0.5
Ex.blobBreakLast = 0

-- Anti Ragdoll (独立)
function Ex.startAntiRagdoll()
    if Ex.antiRagdoll then return end
    Ex.antiRagdoll = true
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then Ex.ragdollSafe = root.CFrame end
    Notify("Anti Ragdoll", "有効", 2)
    local lastNotify = 0
    local function applyAntiRag(c)
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        local rag = c:FindFirstChild("Ragdolled")
        local isRag = (rag and rag.Value) or h:GetState() == Enum.HumanoidStateType.Physics or h.PlatformStand
        if isRag then
            pcall(function()
                h.PlatformStand = false
                h.Sit = false
                h.AutoRotate = true
                h:ChangeState(Enum.HumanoidStateType.GettingUp)
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end)
            fireRagdoll(r, 0)
            fireStruggle()
            if Ex.ragdollSafe then r.CFrame = Ex.ragdollSafe end
            if tick() - lastNotify > 2 then
                Notify("Anti Ragdoll", "ラグドール解除", 1)
                lastNotify = tick()
            end
        else
            if h.Health >= h.MaxHealth then Ex.ragdollSafe = r.CFrame end
        end
    end
    Ex.antiRagdollCon = RunService.Heartbeat:Connect(function()
        if not Ex.antiRagdoll then return end
        applyAntiRag(plr.Character)
    end)
    -- CharacterAdded でも適用
    if not Ex.antiRagdollCharCon then
        Ex.antiRagdollCharCon = plr.CharacterAdded:Connect(function(c)
            task.wait(0.2)
            if Ex.antiRagdoll then applyAntiRag(c) end
        end)
    end
end
function Ex.stopAntiRagdoll()
    Ex.antiRagdoll = false
    if Ex.antiRagdollCon then pcall(function() Ex.antiRagdollCon:Disconnect() end) Ex.antiRagdollCon = nil end
    Notify("Anti Ragdoll", "無効", 2)
end
S.AntiRagdoll = Ex.stopAntiRagdoll

-- Anti Grab (独立)
function Ex.startAntiGrab()
    if Ex.antiGrab then return end
    Ex.antiGrab = true
    Notify("Anti Grab", "有効", 2)
    Ex.antiGrabCon = RunService.Heartbeat:Connect(function()
        if not Ex.antiGrab then return end
        local isHeld = plr:FindFirstChild("IsHeld")
        if isHeld and isHeld.Value then
            local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            if r then
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end
            fireStruggle()
        end
    end)
end
function Ex.stopAntiGrab()
    Ex.antiGrab = false
    if Ex.antiGrabCon then pcall(function() Ex.antiGrabCon:Disconnect() end) Ex.antiGrabCon = nil end
    Notify("Anti Grab", "無効", 2)
end
S.AntiGrab = Ex.stopAntiGrab

-- Anti Ragdoll Break (子機能)
function Ex.startAntiRagdollBreak()
    if Ex.antiRagdollBreak then return end
    Ex.antiRagdollBreak = true
    Notify("Anti Ragdoll Break", "有効", 2)
    cons:add("AntiRagdollBreak", Workspace.ChildAdded:Connect(function(c)
        if not Ex.antiRagdollBreak then return end
        if not c or not c:IsA("BasePart") then return end
        local name = c.Name
        if not (name == "Snowball" or name == "Banana" or name == "Pallet" or name == "StickyPart" or name == "Shuriken" or name == "Kunai") then return end
        local head = plr.Character and plr.Character:FindFirstChild("Head")
        if not head then return end
        if (c.Position - head.Position).Magnitude > 60 then return end
        -- 自分のSpawnedInToys除外
        local parent = c.Parent
        if parent and parent.Name == plr.Name .. "SpawnedInToys" then return end
        pcall(function()
            refreshRemotes()
            if DestroyToy then DestroyToy:FireServer(c) end
            c:Destroy()
        end)
        Notify("Anti Ragdoll Break", name .. " を破壊", 1)
    end))
end
function Ex.stopAntiRagdollBreak()
    Ex.antiRagdollBreak = false
    cons:disc("AntiRagdollBreak")
    Notify("Anti Ragdoll Break", "無効", 2)
end
S.AntiRagdollBreak = Ex.stopAntiRagdollBreak

-- Blobman Break
function Ex.isBlobmanModel(inst)
    if not inst or not inst:IsA("Model") then return false end
    if inst.Name == "CreatureBlobman" or (inst.Name and inst.Name:find("Blobman")) then return true end
    return false
end
function Ex.getBlobmanOwnerFolder(blob)
    local parent = blob.Parent
    if not parent then return nil end
    local ownerName = parent.Name:match("^(.+)SpawnedInToys$")
    if not ownerName then return nil end
    return Players:FindFirstChild(ownerName)
end
function Ex.destroyBlobman(blob)
    if not blob or not blob.Parent then return false end
    local owner = Ex.getBlobmanOwnerFolder(blob)
    if owner == plr then return false end
    pcall(function()
        local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildOfClass("Seat")
        if seat and seat.Occupant then
            local hum = seat.Occupant.Parent and seat.Occupant.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end
    end)
    pcall(function()
        refreshRemotes()
        if SetNetOwner then
            for _, part in ipairs(blob:GetDescendants()) do
                if part:IsA("BasePart") then
                    SetNetOwner:FireServer(part, part.CFrame)
                end
            end
        end
    end)
    pcall(function()
        refreshRemotes()
        if DestroyToy then DestroyToy:FireServer(blob) end
    end)
    pcall(function() blob:Destroy() end)
    return true
end
function Ex.scanAndDestroyBlobmans()
    local count = 0
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Folder") and obj.Name:find("SpawnedInToys$") then
            for _, child in ipairs(obj:GetChildren()) do
                if Ex.isBlobmanModel(child) and Ex.destroyBlobman(child) then
                    count = count + 1
                end
            end
        end
    end
    for _, obj in ipairs(Workspace:GetChildren()) do
        if Ex.isBlobmanModel(obj) and Ex.destroyBlobman(obj) then
            count = count + 1
        end
    end
    return count
end
function Ex.startBlobBreak()
    if Ex.blobBreak then return end
    Ex.blobBreak = true
    Notify("Blobman Break", "有効", 2)
    local n = Ex.scanAndDestroyBlobmans()
    if n > 0 then Notify("Blobman Break", n .. "体を破壊", 2) end
    Ex.blobBreakCon = RunService.Heartbeat:Connect(function()
        if not Ex.blobBreak then return end
        local now = tick()
        if now - Ex.blobBreakLast < Ex.blobBreakInterval then return end
        Ex.blobBreakLast = now
        local c = Ex.scanAndDestroyBlobmans()
        if c > 0 then Notify("Blobman Break", c .. "体を破壊", 1) end
    end)
end
function Ex.stopBlobBreak()
    Ex.blobBreak = false
    if Ex.blobBreakCon then
        pcall(function() Ex.blobBreakCon:Disconnect() end)
        Ex.blobBreakCon = nil
    end
    Notify("Blobman Break", "無効", 2)
end
S.BlobBreak = Ex.stopBlobBreak

-- API登録
Ex.apis.antiRagdoll = {
    Get = function() return Ex.antiRagdoll end,
    Set = function(v) if v then Ex.startAntiRagdoll() else Ex.stopAntiRagdoll() end end,
}
Ex.apis.antiGrab = {
    Get = function() return Ex.antiGrab end,
    Set = function(v) if v then Ex.startAntiGrab() else Ex.stopAntiGrab() end end,
}
Ex.apis.antiRagdollBreak = {
    Get = function() return Ex.antiRagdollBreak end,
    Set = function(v) if v then Ex.startAntiRagdollBreak() else Ex.stopAntiRagdollBreak() end end,
}
Ex.apis.blobBreak = {
    Get = function() return Ex.blobBreak end,
    Set = function(v) if v then Ex.startBlobBreak() else Ex.stopBlobBreak() end end,
}

-- ==================== HeadFix / LoopKill / BananaKill / HvH パッチ ====================
-- 既存AntiRagdollBreakは上書きせず、新機能として追加


-- カウント表示用ラベル (モバイル対応)
local function ensureCountLabel(name, posY)
    local pg = plr:WaitForChild("PlayerGui")
    local gui = pg:FindFirstChild("DaiemonCountGui") or Instance.new("ScreenGui", pg)
    gui.Name = "DaiemonCountGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    local lbl = gui:FindFirstChild(name)
    if not lbl then
        lbl = Instance.new("TextLabel", gui)
        lbl.Name = name
        lbl.Size = UDim2.new(0, 180, 0, 28)
        lbl.Position = UDim2.new(0.02, 0, posY, 0)
        lbl.BackgroundColor3 = Color3.fromRGB(20,20,20)
        lbl.BackgroundTransparency = 0.3
        lbl.TextColor3 = Color3.fromRGB(255,255,255)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 14
        lbl.Text = name .. ": 0"
        local corner = Instance.new("UICorner", lbl)
        corner.CornerRadius = UDim.new(0,6)
    end
    return lbl
end
Ex.headFixCountLabel = nil
Ex.blobCountLabel = nil

Ex.headFix = false
Ex.headFixItems = {}
Ex.headFixCon = nil
Ex.loopKill1 = false
Ex.updateLoopKill = false
Ex.bananaKill = false
Ex.hvhGrab = false
Ex.autoCounter = false
Ex.netOwnerLock = false

-- 頭上完全固定
local HEADFIX_NAMES = {
  "Snowball", "Banana",
  "ToolPickaxe", "ToolPencil", "NinjaShuriken", "NinjaKunai",
  "AntiKick", "AntiNetOwner", "NetOwnerLock", "AntiNet",
  "Pallet", "StickyPart", "ragdoll", "Sticky",
  "PalletLightBrown", "ragdoll_kick",
}
function Ex.isOwnItem(inst)
    if not inst then return true end
    local char = plr.Character
    if char and inst:IsDescendantOf(char) then return true end
    local toys = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if toys and inst:IsDescendantOf(toys) then return true end
    local po = inst:FindFirstChild("PartOwner", true)
    if po and po:IsA("StringValue") and po.Value == plr.Name then return true end
    return false
end
function Ex.isHeadFixItem(inst)
    if not inst or Ex.isOwnItem(inst) then return false end
    local name = inst.Name:lower()
    for _, n in ipairs(HEADFIX_NAMES) do
        if name:find(n:lower()) then return true end
    end
    -- 掴めるものも対象 (ProximityPrompt or ClickDetector など)
    if inst:FindFirstChildWhichIsA("ProximityPrompt", true) or inst:FindFirstChildWhichIsA("ClickDetector", true) then return true end
    return false
end
function Ex.getHeadFixOffset(index)
    local spacing = 2.5
    local cols = 4
    local row = math.floor((index-1) / cols)
    local col = (index-1) % cols
    local x = (col - (cols-1)/2) * spacing
    local y = 3 + row * 1.5
    return CFrame.new(x, y, 0)
end
function Ex.attachHeadFix(item)
    local head = plr.Character and plr.Character:FindFirstChild("Head")
    if not head then return end
    local part = item:IsA("BasePart") and item or item:FindFirstChildWhichIsA("BasePart", true)
    if not part then return end
    if (part.Position - head.Position).Magnitude > 60 then return end
    if Ex.isOwnItem(part) or Ex.isOwnItem(item) then return end
    if Ex.headFixItems[part] then return end
    Ex.headFixItems[part] = true
    local idx = 0
    for p in pairs(Ex.headFixItems) do idx = idx + 1 end
    task.spawn(function()
        while Ex.headFix and part and part.Parent do
            local h = plr.Character and plr.Character:FindFirstChild("Head")
            if not h then break end
            pcall(function()
                local offset = Ex.getHeadFixOffset(idx)
                part.CFrame = h.CFrame * offset
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
                refreshRemotes()
                if SetNetOwner then
                    SetNetOwner:FireServer(part, part.CFrame)
                    if part:GetNetworkOwner() ~= plr then
                        SetNetOwner:FireServer(part, part.CFrame)
                    end
                end
                local po = part:FindFirstChild("PartOwner")
                if po and po:IsA("StringValue") then po.Value = plr.Name end
            end)
            RunService.Heartbeat:Wait()
        end
        Ex.headFixItems[part] = nil
    end)
end
function Ex.startHeadFix()
    if Ex.headFix then return end
    Ex.headFix = true
    Ex.headFixCountLabel = ensureCountLabel("頭上固定", 0.15)
    Notify("頭上固定", "有効", 2)
    -- 起動時フルスキャン
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if Ex.isHeadFixItem(obj) then Ex.attachHeadFix(obj) end
    end
    -- ChildAdded + DescendantAdded
    Ex.headFixCon = Workspace.ChildAdded:Connect(function(c)
        if Ex.headFix and Ex.isHeadFixItem(c) then Ex.attachHeadFix(c) end
    end)
    Workspace.DescendantAdded:Connect(function(c)
        if Ex.headFix and Ex.isHeadFixItem(c) then Ex.attachHeadFix(c) end
    end)
    local countLabel = Ex.headFixCountLabel
    task.spawn(function()
        while Ex.headFix do
            local cnt = 0
            for _ in pairs(Ex.headFixItems) do cnt = cnt + 1 end
            if countLabel then countLabel.Text = "固定中: " .. cnt end
            task.wait(0.5)
        end
    end)
end
function Ex.stopHeadFix()
    Ex.headFix = false
    if Ex.headFixCon then pcall(function() Ex.headFixCon:Disconnect() end) Ex.headFixCon = nil end
    Ex.headFixItems = {}
    if Ex.headFixCountLabel then Ex.headFixCountLabel.Text = "固定中: 0" end
    Notify("頭上固定", "無効", 2)
end

-- Loop Kill 1 (旧LoopKill、処理変更なし)
function Ex.startLoopKill1()
    if Ex.loopKill1 then return end
    Ex.loopKill1 = true
    if Ex.silenceLoops then Ex.silenceLoops("loopKill1") end
    local target = Ex.needTarget and Ex.needTarget()
    if not target then Notify("ループキル1", "対象なし", 2) Ex.loopKill1 = false return end
    Notify("ループキル1", "開始", 2)
    task.spawn(function()
        while Ex.loopKill1 and target and target.Parent do
            local tRoot = target:FindFirstChild("HumanoidRootPart")
            local tHum = target:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 then
                pcall(function()
                    tHum.BreakJointsOnDeath = false
                    tHum:ChangeState(Enum.HumanoidStateType.Dead)
                    refreshRemotes()
                    if RagdollRemote then RagdollRemote:FireServer(tRoot, 9999) end
                    if SetNetOwner then SetNetOwner:FireServer(tRoot, tRoot.CFrame) end
                    if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                end)
            end
            task.wait(0.05)
        end
    end)
end
function Ex.stopLoopKill1()
    Ex.loopKill1 = false
    Notify("ループキル1", "停止", 2)
end
S.LoopKill1 = Ex.stopLoopKill1

-- Banana Kill
function Ex.startBananaKill()
    if Ex.bananaKill then return end
    Ex.bananaKill = true
    if Ex.silenceLoops then Ex.silenceLoops("bananaKill") end
    local target = Ex.needTarget and Ex.needTarget()
    if not target then Notify("Banana Kill", "対象なし", 2) Ex.bananaKill = false return end
    Notify("Banana Kill", "開始", 2)
    task.spawn(function()
        local banana = nil
        while Ex.bananaKill and target and target.Parent do
            local tRoot = target:FindFirstChild("HumanoidRootPart")
            local tHum = target:FindFirstChildOfClass("Humanoid")
            if not banana or not banana.Parent then
                pcall(function()
                    refreshRemotes()
                    if SpawnToyReliable then SpawnToyReliable:FireServer("Banana") end
                end)
                task.wait(0.2)
                -- 簡易取得（実際の生成後に探す）
                for _, v in ipairs(Workspace:GetChildren()) do
                    if v.Name == "Banana" and v:IsA("BasePart") then banana = v break end
                end
            end
            if banana and tRoot and tHum then
                pcall(function()
                    banana.CFrame = tRoot.CFrame
                    refreshRemotes()
                    if SetNetOwner then SetNetOwner:FireServer(banana, tRoot.CFrame) end
                    tHum.PlatformStand = true
                    tHum.Sit = true
                    tHum:ChangeState(Enum.HumanoidStateType.Dead)
                end)
            end
            task.wait(0.1)
        end
        if banana then
            pcall(function()
                refreshRemotes()
                if DestroyToy then DestroyToy:FireServer(banana) end
                banana:Destroy()
            end)
        end
    end)
end
function Ex.stopBananaKill()
    Ex.bananaKill = false
    Notify("Banana Kill", "停止", 2)
end
S.BananaKill = Ex.stopBananaKill

-- HvH helpers
function Ex.getNearestTarget(maxDist)
    maxDist = maxDist or 60
    local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local nearest, nearestDist = nil, maxDist
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr and p.Character then
            local r = p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if d < nearestDist then
                    nearest = p.Character
                    nearestDist = d
                end
            end
        end
    end
    return nearest
end

function Ex.startHvhGrab()
    if Ex.hvhGrab then return end
    Ex.hvhGrab = true
    Notify("HvH Grab", "有効", 2)
    cons:add("HvhGrab", RunService.Heartbeat:Connect(function()
        if not Ex.hvhGrab then return end
        local target = Ex.getNearestTarget(60)
        if not target then return end
        local tRoot = target:FindFirstChild("HumanoidRootPart")
        local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if not tRoot or not myRoot then return end
        pcall(function()
            refreshRemotes()
            -- 掴み連射 + NetOwner + DestroyGrabLine
            if CreateGrabLine then CreateGrabLine:FireServer(tRoot) end
            if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
            if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
        end)
    end))
end
function Ex.stopHvhGrab()
    Ex.hvhGrab = false
    cons:disc("HvhGrab")
    Notify("HvH Grab", "無効", 2)
end

function Ex.startAutoCounter()
    if Ex.autoCounter then return end
    Ex.autoCounter = true
    Notify("Auto Counter", "有効", 2)
    cons:add("AutoCounter", RunService.Heartbeat:Connect(function()
        if not Ex.autoCounter then return end
        local isHeld = plr:FindFirstChild("IsHeld")
        if isHeld and isHeld.Value then
            local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            if root and hum then
                pcall(function()
                    hum.Sit = false
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    fireStruggle()
                    fireRagdoll(root, 0)
                end)
            end
        end
    end))
end
function Ex.stopAutoCounter()
    Ex.autoCounter = false
    cons:disc("AutoCounter")
    Notify("Auto Counter", "無効", 2)
end

function Ex.startNetOwnerLock()
    if Ex.netOwnerLock then return end
    Ex.netOwnerLock = true
    Notify("NetOwner Lock", "有効", 2)
    cons:add("NetOwnerLock", RunService.Heartbeat:Connect(function()
        if not Ex.netOwnerLock then return end
        local target = Ex.getNearestTarget(40)
        if not target then return end
        local tRoot = target:FindFirstChild("HumanoidRootPart")
        local myRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if tRoot and myRoot then
            pcall(function()
                refreshRemotes()
                if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
            end)
        end
    end))
end
function Ex.stopNetOwnerLock()
    Ex.netOwnerLock = false
    cons:disc("NetOwnerLock")
    Notify("NetOwner Lock", "無効", 2)
end

-- API登録
Ex.apis.headFix = {
    Get = function() return Ex.headFix end,
    Set = function(v) if v then Ex.startHeadFix() else Ex.stopHeadFix() end end,
}
Ex.apis.loopKill1 = {
    Get = function() return Ex.loopKill1 end,
    Set = function(v) if v then Ex.startLoopKill1() else Ex.stopLoopKill1() end end,
}
Ex.apis.updateLoopKill = {
    Get = function() return Ex.updateLoopKill end,
    Set = function(v) if v then Ex.startUpdateLoopKill() else Ex.stopUpdateLoopKill() end end,
}
Ex.apis.bananaKill = {
    Get = function() return Ex.bananaKill end,
    Set = function(v) if v then Ex.startBananaKill() else Ex.stopBananaKill() end end,
}
Ex.apis.hvhGrab = {
    Get = function() return Ex.hvhGrab end,
    Set = function(v) if v then Ex.startHvhGrab() else Ex.stopHvhGrab() end end,
}
Ex.apis.autoCounter = {
    Get = function() return Ex.autoCounter end,
    Set = function(v) if v then Ex.startAutoCounter() else Ex.stopAutoCounter() end end,
}
Ex.apis.netOwnerLock = {
    Get = function() return Ex.netOwnerLock end,
    Set = function(v) if v then Ex.startNetOwnerLock() else Ex.stopNetOwnerLock() end end,
}

-- 公開
getgenv().DaemonHvH = Ex

-- アップデートループキル (テレポート最小限)
function Ex.startUpdateLoopKill()
    if Ex.updateLoopKill then return end
    Ex.updateLoopKill = true
    if Ex.silenceLoops then Ex.silenceLoops("updateLoopKill") end
    local target = Ex.needTarget and Ex.needTarget()
    if not target then Notify("アップデートループキル", "対象なし", 2) Ex.updateLoopKill = false return end
    local myChar = plr.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local savedCFrame = myRoot and myRoot.CFrame
    Notify("アップデートループキル", "開始", 2)
    task.spawn(function()
        while Ex.updateLoopKill and target and target.Parent do
            local tRoot = target:FindFirstChild("HumanoidRootPart")
            local tHum = target:FindFirstChildOfClass("Humanoid")
            if not tRoot or not tHum then task.wait(0.1) continue end
            if tHum.Health <= 0 then task.wait(0.1) continue end
            local dist = myRoot and (myRoot.Position - tRoot.Position).Magnitude or 999
            local needTeleport = dist > 80
            if needTeleport and myRoot then
                pcall(function() myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 3, 0) end)
                task.wait(0.01)
            end
            pcall(function()
                tHum.BreakJointsOnDeath = false
                tHum:ChangeState(Enum.HumanoidStateType.Dead)
                refreshRemotes()
                if RagdollRemote then RagdollRemote:FireServer(tRoot, 9999) end
                if SetNetOwner then SetNetOwner:FireServer(tRoot, tRoot.CFrame) end
                if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.new(0, -200, 0), tRoot.Position, true) end
            end)
            if needTeleport and myRoot and savedCFrame then
                pcall(function()
                    myRoot.CFrame = savedCFrame
                    myRoot.AssemblyLinearVelocity = Vector3.zero
                    myRoot.AssemblyAngularVelocity = Vector3.zero
                end)
            end
            task.wait(0.03)
        end
        -- 終了時復帰
        if myRoot and savedCFrame then
            pcall(function()
                myRoot.CFrame = savedCFrame
                myRoot.AssemblyLinearVelocity = Vector3.zero
                myRoot.AssemblyAngularVelocity = Vector3.zero
            end)
        end
    end)
end
function Ex.stopUpdateLoopKill()
    Ex.updateLoopKill = false
    Notify("アップデートループキル", "停止", 2)
end
S.UpdateLoopKill = Ex.stopUpdateLoopKill

-- ==================== LimbKill / AntiLimbKill / EdgeLock ====================
Ex.limbKill = false
Ex.antiLimbKill = false
Ex.antiLimbKillCon = nil
Ex.edgeLock = false

function Ex.startLimbKill()
    if Ex.limbKill then return end
    Ex.limbKill = true
    if Ex.silenceLoops then Ex.silenceLoops("limbKill") end
    local target = Ex.needTarget and Ex.needTarget()
    if not target then Notify("モギ取りキル", "対象なし", 2) Ex.limbKill = false return end
    Notify("モギ取りキル", "開始", 2)
    task.spawn(function()
        while Ex.limbKill and target and target.Parent do
            local tChar = target
            local tHum = tChar:FindFirstChildOfClass("Humanoid")
            local tRoot = tChar:FindFirstChild("HumanoidRootPart")
            if tHum and tRoot and tHum.Health > 0 then
                pcall(function()
                    tHum.BreakJointsOnDeath = false
                    tHum.RequiresNeck = false
                    for _, part in ipairs(tChar:GetDescendants()) do
                        if part:IsA("BasePart") and part ~= tRoot then
                            pcall(function() part:BreakJoints() end)
                            part.AssemblyLinearVelocity = Vector3.zero
                            part.AssemblyAngularVelocity = Vector3.zero
                            local offset = (part.Position - tRoot.Position).Unit * 2
                            part.CFrame = part.CFrame + offset
                            refreshRemotes()
                            if SetNetOwner then SetNetOwner:FireServer(part, part.CFrame) end
                        end
                    end
                    for _, joint in ipairs(tChar:GetDescendants()) do
                        if (joint:IsA("Motor6D") or joint:IsA("Weld") or joint:IsA("JointInstance")) and joint.Part0 ~= tRoot and joint.Part1 ~= tRoot then
                            pcall(function() joint:Destroy() end)
                        end
                    end
                    refreshRemotes()
                    if RagdollRemote then RagdollRemote:FireServer(tRoot, 9999) end
                    tHum:ChangeState(Enum.HumanoidStateType.Dead)
                end)
            end
            task.wait(0.05)
        end
    end)
end
function Ex.stopLimbKill()
    Ex.limbKill = false
    Notify("モギ取りキル", "停止", 2)
end
S.LimbKill = Ex.stopLimbKill

function Ex.startAntiLimbKill()
    return -- 削除済み
    if Ex.antiLimbKill then return end
    Ex.antiLimbKill = true
    Notify("モギ取り対策", "有効", 2)
    Ex.antiLimbKillCon = RunService.Heartbeat:Connect(function()
        if not Ex.antiLimbKill then return end
        local char = plr.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local needFix = false
        for _, joint in ipairs(char:GetDescendants()) do
            if joint:IsA("Motor6D") or joint:IsA("Weld") or joint:IsA("JointInstance") then
                if not joint.Parent or not joint.Part0 or not joint.Part1 then
                    needFix = true
                    break
                end
            end
        end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part ~= root and (part.Position - root.Position).Magnitude > 10 then
                needFix = true
                break
            end
        end
        if needFix then
            pcall(function()
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part ~= root then
                        part.AssemblyLinearVelocity = Vector3.zero
                        part.AssemblyAngularVelocity = Vector3.zero
                        part.CFrame = root.CFrame * CFrame.new(part.Position - root.Position)
                        local weld = Instance.new("WeldConstraint")
                        weld.Part0 = root
                        weld.Part1 = part
                        weld.Parent = root
                    end
                end
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                fireStruggle()
            end)
        end
    end)
end
function Ex.stopAntiLimbKill()
    Ex.antiLimbKill = false
    if Ex.antiLimbKillCon then pcall(function() Ex.antiLimbKillCon:Disconnect() end) Ex.antiLimbKillCon = nil end
    Notify("モギ取り対策", "無効", 2)
end

function Ex.startEdgeLock()
    if Ex.edgeLock then return end
    Ex.edgeLock = true
    if Ex.silenceLoops then Ex.silenceLoops("edgeLock") end
    local target = Ex.needTarget and Ex.needTarget()
    if not target then Notify("端固定", "対象なし", 2) Ex.edgeLock = false return end
    local edgePos = Vector3.new(5000, 500, 5000)
    local savedCFrame = nil
    Notify("端固定", "開始", 2)
    task.spawn(function()
        while Ex.edgeLock and target and target.Parent do
            local tRoot = target:FindFirstChild("HumanoidRootPart")
            local tHum = target:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum then
                if not savedCFrame then savedCFrame = tRoot.CFrame end
                pcall(function()
                    tRoot.CFrame = CFrame.new(edgePos)
                    tRoot.AssemblyLinearVelocity = Vector3.zero
                    tRoot.AssemblyAngularVelocity = Vector3.zero
                    refreshRemotes()
                    if SetNetOwner then SetNetOwner:FireServer(tRoot, CFrame.new(edgePos)) end
                    if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                    tHum.PlatformStand = true
                    tHum.Sit = true
                    tHum:ChangeState(Enum.HumanoidStateType.Physics)
                end)
            end
            task.wait(0.02)
        end
        if savedCFrame and target and target:FindFirstChild("HumanoidRootPart") then
            pcall(function() target.HumanoidRootPart.CFrame = savedCFrame end)
        end
    end)
end
function Ex.stopEdgeLock()
    Ex.edgeLock = false
    Notify("端固定", "停止", 2)
end
S.EdgeLock = Ex.stopEdgeLock

Ex.apis.limbKill = {
    Get = function() return Ex.limbKill end,
    Set = function(v) if v then Ex.startLimbKill() else Ex.stopLimbKill() end end,
}
-- Ex.apis.antiLimbKill 削除
Ex.apis.edgeLock = {
    Get = function() return Ex.edgeLock end,
    Set = function(v) if v then Ex.startEdgeLock() else Ex.stopEdgeLock() end end,
}


-- Kill APIs registration
Ex.apis.kill1 = Ex.apis.kill1 or { Get = function() return Ex.kill1 end, Set = function(v) if v then Ex.startKill1() else Ex.stopKill1() end end }
Ex.apis.kill2 = Ex.apis.kill2 or { Get = function() return Ex.kill2 end, Set = function(v) if v then Ex.startKill2() else Ex.stopKill2() end end }
Ex.apis.spam = Ex.apis.spam or { Get = function() return Ex.spam end, Set = function(v) if v then Ex.startSpamKick() else Ex.stopSpamKick() end end }
Ex.apis.selKill = Ex.apis.selKill or { Get = function() return Ex.selKill end, Set = function(v) if v then Ex.startSelKill() else Ex.stopSelKill() end end }
Ex.apis.killKick = Ex.apis.killKick or { Get = function() return Ex.killKick end, Set = function(v) if v then Ex.startKillKick() else Ex.stopKillKick() end end }
Ex.apis.blob = Ex.apis.blob or { Get = function() return Ex.blob end, Set = function(v) if v then Ex.startBlobKick() else Ex.stopBlobKick() end end }

local function MakeUI()
    local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
    local okLib, Library = pcall(function() return loadstring(game:HttpGet(repo .. "Library.lua"))() end)
    if not okLib or not Library then
        Notify("UI Error", "Library load failed: " .. tostring(Library), 8)
        return
    end
    local okT, ThemeManager = pcall(function() return loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))() end)
    local okS, SaveManager = pcall(function() return loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))() end)
    if not okT then ThemeManager = {} end
    if not okS then SaveManager = {} end

    Library.ForceCheckbox = false

    local Window = Library:CreateWindow({
        Title = "だいえもんHUB",
        Footer = "FTAP / HvH",
        NotifySide = "Right",
        ShowCustomCursor = true,
    })

    local Tabs = {
        People = Window:AddTab("人選", "user"),
        Kick = Window:AddTab("キック", "sword"),
        Kill = Window:AddTab("キル", "skull"),
        Defense = Window:AddTab("防御", "shield"),
        Fight = Window:AddTab("反撃", "zap"),
        Guard = Window:AddTab("対策", "lock"),
        HvH = Window:AddTab("HvH", "crosshair"),
        -- カテゴリ分けタブ
        KillCat = Window:AddTab("キル", "skull"),
        AttackCat = Window:AddTab("攻撃", "sword"),
        AntiCat = Window:AddTab("アンチ", "shield"),
    }

    -- ===== カテゴリ分け UI =====
    local ANTI_KEYS = {
        "antiKill", "antiGrab", "antiRagdoll", "antiVoid",
        "antiLimbKill", "antiKick", "antiBK", "antiNetOwner",
        "headFix", "stealNetOwnerItem", "antiLag",
        "thirdPerson", "counter", "god", "kickGrab",
    }

    local function getAntiActiveCount()
        local n = 0
        for _, k in ipairs(ANTI_KEYS) do
            local api = Ex.apis[k]
            if api and api.Get and api.Get() then n = n + 1 end
        end
        return n
    end

    -- キルカテゴリ
    local KillCatGroup = Tabs.KillCat:AddLeftGroupbox("キル (単体)")
    local killStatus = KillCatGroup:AddLabel("キル: 0/10 有効")
    KillCatGroup:AddToggle("Kill1", { Text = "ループキル1", Default = false, Callback = function(v)
        if Ex.apis.kill1 then Ex.apis.kill1.Set(v) elseif v then Ex.startKill1() else Ex.stopKill1() end
    end })
    KillCatGroup:AddToggle("Kill2", { Text = "ループキル2", Default = false, Callback = function(v)
        if Ex.apis.kill2 then Ex.apis.kill2.Set(v) elseif v then Ex.startKill2() else Ex.stopKill2() end
    end })
    KillCatGroup:AddToggle("KillKick", { Text = "キルキック", Default = false, Callback = function(v)
        if v then Ex.startKillKick() else Ex.stopKillKick() end
    end })
    KillCatGroup:AddToggle("SelKill", { Text = "選択キル", Default = false, Callback = function(v)
        if Ex.apis.selKill then Ex.apis.selKill.Set(v) elseif v then Ex.startSelKill() else Ex.stopSelKill() end
    end })
    KillCatGroup:AddToggle("KillGrab", { Text = "掴みキル", Default = false, Callback = function(v)
        if v then Ex.startKillGrab() else Ex.stopKillGrab() end
    end })
    KillCatGroup:AddToggle("LimbKill", { Text = "モギ取りキル", Default = false, Callback = function(v)
        if Ex.apis.limbKill then Ex.apis.limbKill.Set(v) end
    end })
    KillCatGroup:AddToggle("BananaKill", { Text = "バナナキル", Default = false, Callback = function(v)
        if Ex.apis.bananaKill then Ex.apis.bananaKill.Set(v) end
    end })
    KillCatGroup:AddToggle("RagdollKill", { Text = "ラグドールキル", Default = false, Callback = function(v)
        if Ex.apis.antiRagdollBreak then Ex.apis.antiRagdollBreak.Set(v) end
    end })
    KillCatGroup:AddToggle("LegDelete", { Text = "足削除", Default = false, Callback = function(v)
        -- 既存があれば呼ぶ
    end })
    KillCatGroup:AddToggle("EdgeLock", { Text = "端固定", Default = false, Callback = function(v)
        if Ex.apis.edgeLock then Ex.apis.edgeLock.Set(v) end
    end })

    -- 攻撃カテゴリ
    local AttackCatGroup = Tabs.AttackCat:AddLeftGroupbox("攻撃 (範囲・全体)")
    local attackStatus = AttackCatGroup:AddLabel("攻撃: 0/9 有効")
    AttackCatGroup:AddToggle("KickAll", { Text = "キックオール", Default = false, Callback = function(v)
        if v then Ex.startKickAll() else Ex.stopKickAll() end
    end })
    AttackCatGroup:AddToggle("KillAll", { Text = "キルオール", Default = false, Callback = function(v)
        if v then Ex.startKillAll() else Ex.stopKillAll() end
    end })
    AttackCatGroup:AddToggle("KillAura", { Text = "キルオーラ", Default = false, Callback = function(v)
        if v then Ex.startKillAura() else Ex.stopKillAura() end
    end })
    AttackCatGroup:AddToggle("GodAura", { Text = "ゴッドオーラ", Default = false, Callback = function(v)
        if v then Ex.startGodAura() else Ex.stopGodAura() end
    end })
    AttackCatGroup:AddToggle("Ark", { Text = "アルカディア", Default = false, Callback = function(v)
        if Ex.apis.ark then Ex.apis.ark.Set(v) elseif v then Ex.startArk() else Ex.stopArk() end
    end })
    AttackCatGroup:AddToggle("SpamKick", { Text = "スパムキック", Default = false, Callback = function(v)
        if Ex.apis.spam then Ex.apis.spam.Set(v) elseif v then Ex.startSpamKick() else Ex.stopSpamKick() end
    end })
    AttackCatGroup:AddToggle("BlobKick", { Text = "ブロブキック", Default = false, Callback = function(v)
        if Ex.apis.blob then Ex.apis.blob.Set(v) elseif v then Ex.startBlobKick() else Ex.stopBlobKick() end
    end })
    AttackCatGroup:AddToggle("BlobmanDisable", { Text = "ブロブマン無効化", Default = false, Callback = function(v)
        if Ex.apis.blobDisable then Ex.apis.blobDisable.Set(v) elseif v then Ex.startBlobDisable() else Ex.stopBlobDisable() end
    end })
    AttackCatGroup:AddToggle("FastGrab", { Text = "高速掴み", Default = false, Callback = function(v)
        if v then Ex.startFastGrab() else Ex.stopFastGrab() end
    end })

    -- アンチカテゴリ
    local AntiCatGroup = Tabs.AntiCat:AddLeftGroupbox("アンチ (防御)")
    local antiStatus = AntiCatGroup:AddLabel("アンチ: 0/15 有効")
    local function updateAntiStatus()
        local n = getAntiActiveCount()
        if antiStatus and antiStatus.SetText then
            pcall(function() antiStatus:SetText("アンチ: " .. n .. "/15 有効") end)
        end
    end
    AntiCatGroup:AddButton({ Text = "アンチ 全ON", Func = function()
        for _, k in ipairs(ANTI_KEYS) do
            local api = Ex.apis[k]
            if api and api.Set then pcall(function() api.Set(true) end) end
        end
        Notify("アンチ", "全ON", 2)
        updateAntiStatus()
    end })
    AntiCatGroup:AddButton({ Text = "アンチ 全OFF", Func = function()
        for _, k in ipairs(ANTI_KEYS) do
            local api = Ex.apis[k]
            if api and api.Set then pcall(function() api.Set(false) end) end
        end
        Notify("アンチ", "全OFF", 2)
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiKill", { Text = "アンチキル", Default = false, Callback = function(v)
        if Ex.apis.antiKill then Ex.apis.antiKill.Set(v) elseif v then Ex.startAntiKill() else Ex.stopAntiKill() end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiGrab", { Text = "アンチグラブ", Default = false, Callback = function(v)
        if Ex.apis.antiGrab then Ex.apis.antiGrab.Set(v) elseif Ex.apis.antiGrabIndep then Ex.apis.antiGrabIndep.Set(v) end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiRagdoll", { Text = "アンチラグドール", Default = false, Callback = function(v)
        if Ex.apis.antiRagdoll then Ex.apis.antiRagdoll.Set(v) elseif Ex.apis.antiRagdollFull then Ex.apis.antiRagdollFull.Set(v) end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiVoid", { Text = "アンチボイド", Default = false, Callback = function(v)
        if Ex.apis.antiVoid then Ex.apis.antiVoid.Set(v) end
        updateAntiStatus()
    end })
    -- アンチモギ取り削除
    AntiCatGroup:AddToggle("AntiKick", { Text = "アンチキック", Default = false, Callback = function(v)
        if Ex.apis.antiKick then Ex.apis.antiKick.Set(v) elseif Ex.apis.antiKickFull then Ex.apis.antiKickFull.Set(v) end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiBK", { Text = "アンチブロブマンキル", Default = false, Callback = function(v)
        if v then Ex.startAntiBK() else Ex.stopAntiBK() end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("HeadFix", { Text = "頭上固定", Default = false, Callback = function(v)
        if Ex.apis.headFix then Ex.apis.headFix.Set(v) elseif v then Ex.startHeadFix() else Ex.stopHeadFix() end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("AntiLag", { Text = "アンチラグ", Default = false, Callback = function(v)
        ToggleAntiLag(v)
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("ThirdPerson", { Text = "3人称", Default = false, Callback = function(v)
        ToggleThirdPerson(v)
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("God", { Text = "ゴッド", Default = false, Callback = function(v)
        if v then Ex.startGod() else Ex.stopGod() end
        updateAntiStatus()
    end })
    AntiCatGroup:AddToggle("KickGrab", { Text = "キックグラブ", Default = false, Callback = function(v)
        if v then Ex.startKickGrab() else Ex.stopKickGrab() end
        updateAntiStatus()
    end })

    -- ===== Anti Network Owner =====
    local ANList = {
        "CupMugBrown","PoopPile","FoodDippyEgg","FoodCoconut",
        "FoodBroccoli","FoodMayonnaise",
        "InstrumentGuitarViolin","InstrumentGuitarBanjo",
    }
    local ANSelected = "CupMugBrown"
    local ANLooping = false
    local ANConn = nil
    local STR = RS:FindFirstChild("MenuToys") and RS.MenuToys:FindFirstChild("SpawnToyRemoteFunction")
    local DTR = RS:FindFirstChild("MenuToys") and RS.MenuToys:FindFirstChild("DestroyToy")

    local function destroyAN()
        local f = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
        local o = f and f:FindFirstChild(ANSelected)
        if o and DTR then pcall(function() DTR:FireServer(o) end) end
    end

    local function snatchAN(o)
        local c = plr.Character
        if not (o and c) then return end
        local h = c:FindFirstChild("Head")
        if not h then return end
        local hp = o:FindFirstChild("HoldPart")
        if hp then
            local hR = hp:FindFirstChild("HoldItemRemoteFunction")
            local dR = hp:FindFirstChild("DropItemRemoteFunction")
            if hR and dR then
                local dp = h.CFrame * CFrame.new(0, 3, 0)
                task.spawn(function()
                    pcall(function()
                        hR:InvokeServer(o, c)
                        dR:InvokeServer(o, dp, dp)
                    end)
                end)
            end
        end
    end

    local function startAN()
        if ANConn then return end
        ANLooping = true
        ANConn = RunService.Heartbeat:Connect(function()
            if not ANLooping then return end
            local f = workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
            if f then
                local o = f:FindFirstChild(ANSelected)
                if not o then
                    destroyAN()
                    local sp = (plr.Character and plr.Character:FindFirstChild("HumanoidRootPart"))
                        and plr.Character.HumanoidRootPart.CFrame or CFrame.new(0, 5, 0)
                    if STR then
                        pcall(function()
                            STR:InvokeServer(ANSelected, sp, Vector3.new(0, 90, 0))
                        end)
                    end
                    for i = 1, 15 do
                        o = f:FindFirstChild(ANSelected)
                        if o then break end
                        task.wait()
                    end
                end
                if o then snatchAN(o) end
            end
        end)
        Notify("Anti Network", "有効", 2)
    end

    local function stopAN()
        ANLooping = false
        if ANConn then ANConn:Disconnect() ANConn = nil end
        destroyAN()
        Notify("Anti Network", "無効", 2)
    end

    Ex.apis.antiNetwork = {
        Get = function() return ANLooping end,
        Set = function(v) if v then startAN() else stopAN() end end,
    }

    AntiCatGroup:AddDropdown("AntiNetworkItem", {
        Text = "Anti Network - アイテム選択",
        Values = ANList,
        Default = "CupMugBrown",
        Callback = function(v)
            ANSelected = v
            if ANLooping then stopAN() task.wait(0.1) startAN() end
        end,
    })
    AntiCatGroup:AddToggle("AntiNetwork", { Text = "Anti Network", Default = false, Callback = function(v)
        if v then startAN() else stopAN() end
        updateAntiStatus()
    end })

    -- 状態更新ループ
    task.spawn(function()
        while true do
            updateAntiStatus()
            task.wait(1)
        end
    end)


    -- 人選
    local PeopleGroup = Tabs.People:AddLeftGroupbox("表示")
    local playerNames = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr then table.insert(playerNames, p.Name) end
    end
    PeopleGroup:AddDropdown("TargetSelect", {
        Text = "対象選択",
        Values = playerNames,
        Callback = function(v)
            selectedPlayer = Players:FindFirstChild(v)
            Notify("対象", v or "なし", 2)
        end,
    })
    PeopleGroup:AddLabel("状態: 待機中")
    local logLabels = {}
    for i = 1, 5 do
        logLabels[i] = PeopleGroup:AddLabel("-")
    end
    Ex.updateVictimLog = function()
        for i = 1, 5 do
            local entry = Ex.victimLog[i]
            if entry and logLabels[i] and logLabels[i].SetText then
                pcall(function() logLabels[i]:SetText(entry) end)
            end
        end
    end
    PeopleGroup:AddToggle("ThirdPerson", { Text = "Third Person", Default = false, Callback = function(v) ToggleThirdPerson(v) end })
    PeopleGroup:AddToggle("PCLD", { Text = "PCLD表示", Default = false, Callback = function(v) if v then Ex.startPCLD() else Ex.stopPCLD() end end })
    PeopleGroup:AddToggle("StickyEsp", { Text = "張り付き表示", Default = false, Callback = function(v) if v then Ex.startStickyEsp() else Ex.stopStickyEsp() end end })
    PeopleGroup:AddToggle("Pose", { Text = "ポーズ", Default = false, Callback = function(v) if v then Ex.startPose() else Ex.stopPose() end end })

    -- キック
    local KickGroup = Tabs.Kick:AddLeftGroupbox("キック")
    KickGroup:AddToggle("BlobKick", { Text = "Blob Kick Spam", Default = false, Callback = function(v) if v then Ex.startBlobKick() else Ex.stopBlobKick() end end })
    KickGroup:AddToggle("KickSpam", { Text = "Kick Spam", Default = false, Callback = function(v) if v then Ex.startSpamKick() else Ex.stopSpamKick() end end })
    KickGroup:AddToggle("Ark", { Text = "Arkadia Blob Kick", Default = false, Callback = function(v) if v then Ex.startArk() else Ex.stopArk() end end })
    KickGroup:AddToggle("KillKick", { Text = "キルキック", Default = false, Callback = function(v) if v then Ex.startKillKick() else Ex.stopKillKick() end end })
    KickGroup:AddToggle("BlobDisable", { Text = "ブロブマン無効化", Default = false, Callback = function(v) if v then Ex.startBlobDisable() else Ex.stopBlobDisable() end end })
    KickGroup:AddToggle("PcldLock", { Text = "PCLDロック", Default = false, Callback = function(v) if v then Ex.startPcldLock() else Ex.stopPcldLock() end end })
    KickGroup:AddToggle("KickGrab", { Text = "Kick Grab", Default = false, Callback = function(v) if v then Ex.startKickGrab() else Ex.stopKickGrab() end end })

    -- キル
    local KillGroup = Tabs.Kill:AddLeftGroupbox("キル")
    KillGroup:AddToggle("LoopKill1", { Text = "ループキル1", Default = false, Callback = function(v) if v then Ex.startLoopKill1() else Ex.stopLoopKill1() end end })
    KillGroup:AddToggle("UpdateLoopKill", { Text = "アップデートループキル", Default = false, Callback = function(v) if v then Ex.startUpdateLoopKill() else Ex.stopUpdateLoopKill() end end })
    KillGroup:AddToggle("BananaKill", { Text = "Banana Kill", Default = false, Callback = function(v) if v then Ex.startBananaKill() else Ex.stopBananaKill() end end })
    KillGroup:AddToggle("LimbKill", { Text = "モギ取りキル", Default = false, Callback = function(v) if v then Ex.startLimbKill() else Ex.stopLimbKill() end end })
    KillGroup:AddToggle("EdgeLock", { Text = "端固定", Default = false, Callback = function(v) if v then Ex.startEdgeLock() else Ex.stopEdgeLock() end end })
    KillGroup:AddToggle("BlobBreak", { Text = "Blobman Break", Default = false, Callback = function(v) if v then Ex.startBlobBreak() else Ex.stopBlobBreak() end end })

    -- 防御
    local DefGroup = Tabs.Defense:AddLeftGroupbox("防御")
    DefGroup:AddToggle("AntiAll", { Text = "Anti All (統合)", Default = false, Callback = function(v) if v then Ex.startAntiAllFull() else Ex.stopAntiAllFull() end end })
    DefGroup:AddToggle("HeadFix", { Text = "頭上固定", Default = false, Callback = function(v) if v then Ex.startHeadFix() else Ex.stopHeadFix() end end })
    DefGroup:AddToggle("AntiKickStrong", { Text = "アンチキック強化", Default = false, Callback = function(v) if v then Ex.startAntiKickStrong() else Ex.stopAntiKickStrong() end end })
    DefGroup:AddToggle("AntiLag", { Text = "Anti-Lag", Default = false, Callback = function(v) ToggleAntiLag(v) end })
    DefGroup:AddLabel("キル数: 0")

    -- 反撃
    local FightGroup = Tabs.Fight:AddLeftGroupbox("反撃")
    FightGroup:AddToggle("KillGrab", { Text = "Kill Grab", Default = false, Callback = function(v) if v then Ex.startKillGrab() else Ex.stopKillGrab() end end })
    FightGroup:AddToggle("LineLag", { Text = "Line Lag", Default = false, Callback = function(v) if v then Ex.startLineLag() else Ex.stopLineLag() end end })

    -- 対策
    local GuardGroup = Tabs.Guard:AddLeftGroupbox("対策")
    GuardGroup:AddToggle("God", { Text = "God Mode", Default = false, Callback = function(v) if v then Ex.startGod() else Ex.stopGod() end end })
    GuardGroup:AddToggle("AntiKill", { Text = "Anti-Kill", Default = false, Callback = function(v) if v then Ex.startAntiKill() else Ex.stopAntiKill() end end })
    GuardGroup:AddToggle("AntiKickStrong", { Text = "アンチキック強化", Default = false, Callback = function(v) if v then Ex.startAntiKickStrong() else Ex.stopAntiKickStrong() end end })
    GuardGroup:AddDropdown("AntiKickToy", {
        Text = "アンチキック強化 トイ",
        Default = "つるはし",
        Values = {"つるはし", "鉛筆", "手裏剣"},
        Callback = function(v)
            local map = {["つるはし"]="ToolPickaxe", ["鉛筆"]="ToolPencil", ["手裏剣"]="NinjaShuriken"}
            local name = map[v]
            if name then
                local wasOn = Ex.antiKickStrong
                if wasOn then Ex.stopAntiKickStrong() end
                Ex.antiKickToyName = name
                if wasOn then Ex.startAntiKickStrong() end
            end
        end,
    })

    -- HvH
    local HvHGroup = Tabs.HvH:AddLeftGroupbox("HvH")
    HvHGroup:AddToggle("HvhGrab", { Text = "HvH Grab", Default = false, Callback = function(v) if v then Ex.startHvhGrab() else Ex.stopHvhGrab() end end })
    HvHGroup:AddToggle("FastGrab", { Text = "Fast Grab", Default = false, Callback = function(v) if v then Ex.startFastGrab() else Ex.stopFastGrab() end end })
    HvHGroup:AddToggle("AutoCounter", { Text = "Auto Counter", Default = false, Callback = function(v) if v then Ex.startAutoCounter() else Ex.stopAutoCounter() end end })
    HvHGroup:AddToggle("NetOwnerLock", { Text = "NetOwner Lock", Default = false, Callback = function(v) if v then Ex.startNetOwnerLock() else Ex.stopNetOwnerLock() end end })

    local HvHDefGroup = Tabs.HvH:AddRightGroupbox("HvH防御")
    HvHDefGroup:AddToggle("AntiRagdoll", { Text = "アンチラグドール", Default = false, Callback = function(v) if Ex.apis.antiRagdollFull then Ex.apis.antiRagdollFull.Set(v) end end })
    HvHDefGroup:AddToggle("AntiGrab", { Text = "アンチグラブ", Default = false, Callback = function(v) if Ex.apis.antiGrabIndep then Ex.apis.antiGrabIndep.Set(v) end end })
    HvHDefGroup:AddToggle("AntiVoid", { Text = "アンチボイド", Default = false, Callback = function(v) if Ex.apis.antiVoid then Ex.apis.antiVoid.Set(v) end end })
    HvHDefGroup:AddToggle("AntiLimbKill", { Text = "アンチモギ取り", Default = false, Callback = function(v) if Ex.apis.antiLimbKillFull then Ex.apis.antiLimbKillFull.Set(v) end end })
    HvHDefGroup:AddToggle("AntiKick", { Text = "アンチキック", Default = false, Callback = function(v) if Ex.apis.antiKickFull then Ex.apis.antiKickFull.Set(v) end end })

    if ThemeManager and ThemeManager.SetLibrary then pcall(function() ThemeManager:SetLibrary(Library) end) end
    if SaveManager and SaveManager.SetLibrary then pcall(function() SaveManager:SetLibrary(Library) end) end
    if SaveManager and SaveManager.IgnoreThemeSettings then pcall(function() SaveManager:IgnoreThemeSettings() end) end
    if ThemeManager and ThemeManager.SetFolder then pcall(function() ThemeManager:SetFolder("DaiemonHub") end) end
    if SaveManager and SaveManager.SetFolder then pcall(function() SaveManager:SetFolder("DaiemonHub/configs") end) end

    Library:Notify({ Title = "だいえもんHUB", Description = "表示OK", Time = 3 })
end


-- === Fallback UI (always show something) ===
task.spawn(function()
    task.wait(2)
    local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    if pg:FindFirstChild("DaiemonFallback") then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "DaiemonFallback"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1000
    gui.Parent = pg
    local frame = Instance.new("Frame", gui)
    frame.Size = UDim2.new(0, 280, 0, 120)
    frame.Position = UDim2.new(0.5, -140, 0.3, 0)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    frame.BackgroundTransparency = 0.2
    local corner = Instance.new("UICorner", frame)
    corner.CornerRadius = UDim.new(0, 8)
    local title = Instance.new("TextLabel", frame)
    title.Size = UDim2.new(1, 0, 0, 30)
    title.BackgroundTransparency = 1
    title.Text = "だいえもんHUB (Fallback)"
    title.TextColor3 = Color3.new(1,1,1)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    local msg = Instance.new("TextLabel", frame)
    msg.Size = UDim2.new(1, -10, 1, -40)
    msg.Position = UDim2.new(0, 5, 0, 35)
    msg.BackgroundTransparency = 1
    msg.Text = "メインUIが読み込めませんでした。\nエラーが出ない場合はライブラリ問題の可能性。"
    msg.TextColor3 = Color3.fromRGB(255, 200, 100)
    msg.Font = Enum.Font.Gotham
    msg.TextSize = 13
    msg.TextWrapped = true
    Notify("Fallback", "メインUI失敗時の代替表示", 5)
end)

local ok, err = pcall(MakeUI)
if not ok then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "だいえもんHUB Error",
            Text = tostring(err):sub(1, 200),
            Duration = 10,
        })
    end)
    warn("MakeUI Error: " .. tostring(err))
    -- 強制的に画面にエラー表示
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer.PlayerGui
        local gui = Instance.new("ScreenGui", pg)
        gui.Name = "DaiemonErrorGui"
        gui.ResetOnSpawn = false
        local lbl = Instance.new("TextLabel", gui)
        lbl.Size = UDim2.new(0.6, 0, 0.2, 0)
        lbl.Position = UDim2.new(0.2, 0, 0.4, 0)
        lbl.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        lbl.TextColor3 = Color3.new(1,1,1)
        lbl.Text = "UI Error:\n" .. tostring(err):sub(1, 300)
        lbl.TextWrapped = true
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 14
    end)
end

-- ==================== Anti Kick Strong ====================
Ex.antiKickStrong = false
Ex.antiKickStrongCon = nil
Ex.antiKickToy = nil
Ex.antiKickToyName = "ToolPickaxe"
Ex.antiKickConfig = {
    ToolPickaxe = {
        Display = "つるはし",
        AttachTo = "Torso",
        Offset = CFrame.new(-0.02, 0.97, 0.67) * CFrame.Angles(math.rad(-88.5), math.rad(-0.4), math.rad(-0.4)),
        Rename = nil,
    },
    ToolPencil = {
        Display = "鉛筆",
        AttachTo = "Torso",
        Offset = CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0),
        Rename = nil,
    },
    NinjaShuriken = {
        Display = "手裏剣",
        AttachTo = "FirePlayerPart",
        Offset = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)),
        Rename = "AntiKick",
    },
}

function Ex.getAttachPart(char)
    local cfg = Ex.antiKickConfig[Ex.antiKickToyName]
    if not cfg then return nil end
    if cfg.AttachTo == "FirePlayerPart" then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        return hrp:FindFirstChild("FirePlayerPart") or hrp:FindFirstChild("FirePlayerPart")
    end
    return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
end

function Ex.spawnAntiToy()
    local toyName = Ex.antiKickToyName
    local cfg = Ex.antiKickConfig[toyName]
    if not cfg then return nil end
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local canSpawn = plr:FindFirstChild("CanSpawnToy")
    local w = 0
    while canSpawn and not canSpawn.Value and w < 30 do
        task.wait(0.1)
        w = w + 1
    end
    local folder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if not folder then return nil end
    local spawned = nil
    local conn = folder.ChildAdded:Connect(function(c)
        if c.Name == toyName then spawned = c end
    end)
    pcall(function()
        refreshRemotes()
        if SpawnToyReliable then SpawnToyReliable(toyName) end
    end)
    local t0 = tick()
    repeat task.wait(0.05) until spawned or (tick() - t0) > 1.5
    if conn then pcall(function() conn:Disconnect() end) end
    if not spawned then spawned = folder:FindFirstChild(toyName) end
    return spawned
end

function Ex.stickAntiToy(toy)
    if not toy then return false end
    local cfg = Ex.antiKickConfig[Ex.antiKickToyName]
    if not cfg then return false end
    local char = plr.Character
    if not char then return false end
    local attachPart = Ex.getAttachPart(char)
    if not attachPart then return false end
    local sticky = toy:FindFirstChild("StickyPart")
    local soundPart = toy:FindFirstChild("SoundPart")
    if soundPart then
        local owner = soundPart:FindFirstChild("PartOwner")
        if not owner or owner.Value ~= plr.Name then
            pcall(function()
                refreshRemotes()
                if SetNetOwner then SetNetOwner:FireServer(soundPart, soundPart.CFrame) end
            end)
        end
    end
    if sticky then
        pcall(function()
            refreshRemotes()
            if StickyEvent then StickyEvent:FireServer(sticky, attachPart, cfg.Offset) end
        end)
    end
    for _, obj in ipairs(toy:GetChildren()) do
        if obj:IsA("BasePart") then
            obj.CanTouch = false
            obj.CanCollide = false
            obj.CanQuery = false
        end
    end
    if cfg.Rename then toy.Name = cfg.Rename end
    return true
end

function Ex.isAntiToyWelded(toy)
    if not toy then return false end
    local sticky = toy:FindFirstChild("StickyPart")
    if not sticky then return false end
    local weld = sticky:FindFirstChild("StickyWeld")
    return weld and weld.Part1 ~= nil
end

function Ex.findAntiToy()
    local folder = Workspace:FindFirstChild(plr.Name .. "SpawnedInToys")
    if not folder then return nil end
    local cfg = Ex.antiKickConfig[Ex.antiKickToyName]
    local toy = folder:FindFirstChild(Ex.antiKickToyName)
    if not toy and cfg and cfg.Rename then toy = folder:FindFirstChild(cfg.Rename) end
    if not toy then toy = folder:FindFirstChild("AntiKick") end
    return toy
end

function Ex.startAntiKickStrong()
    if Ex.antiKickStrong then return end
    Ex.antiKickStrong = true
    if Ex.silenceLoops then Ex.silenceLoops("antiKickStrong") end
    Notify("アンチキック強化", "有効", 2)
    task.spawn(function()
        while Ex.antiKickStrong do
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local toy = Ex.findAntiToy()
                if not toy then
                    toy = Ex.spawnAntiToy()
                    if toy then
                        task.wait(0.05)
                        Ex.stickAntiToy(toy)
                        Ex.antiKickToy = toy
                    end
                else
                    if not Ex.isAntiToyWelded(toy) then
                        Ex.stickAntiToy(toy)
                    end
                end
            end
            task.wait(0.08)
        end
    end)
end

function Ex.stopAntiKickStrong()
    Ex.antiKickStrong = false
    if Ex.antiKickStrongCon then
        pcall(function() Ex.antiKickStrongCon:Disconnect() end)
        Ex.antiKickStrongCon = nil
    end
    if Ex.antiKickToy then
        pcall(function()
            refreshRemotes()
            if DestroyToy then DestroyToy:FireServer(Ex.antiKickToy) end
        end)
        Ex.antiKickToy = nil
    end
    Notify("アンチキック強化", "無効", 2)
end

Ex.apis.antiKickStrong = {
    Get = function() return Ex.antiKickStrong end,
    Set = function(v) if v then Ex.startAntiKickStrong() else Ex.stopAntiKickStrong() end end,
}

-- ==================== Anti Features Enhancement ====================

-- 修正1: アンチキル強化
function Ex.startAntiKillEnhanced()
    if Ex.antiKillEnhanced then return end
    Ex.antiKillEnhanced = true
    if Ex.silenceLoops then Ex.silenceLoops("antiKill") end
    Notify("Anti-Kill強化", "有効", 2)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum then
        Ex.antiKillCon = hum:GetPropertyChangedSignal("Health"):Connect(function()
            if hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
        end)
    end
    Ex.antiKillHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiKillEnhanced then return end
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
        local held = c:FindFirstChild("IsHeld")
        if held and held.Value == true then
            pcall(function() if Struggle then Struggle:FireServer() end end)
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0.11) end end)
            r.AssemblyLinearVelocity = Vector3.zero
        end
        if r.AssemblyLinearVelocity.Magnitude > 150 then
            r.AssemblyLinearVelocity = Vector3.zero
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
        if r.Position.Y < -120 then
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
        if h.Health <= 0 then
            h.Health = h.MaxHealth
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        if not Ex.antiKillSafe or (r.Position - Ex.antiKillSafe.Position).Magnitude < 50 then
            Ex.antiKillSafe = r.CFrame
        end
    end)
end

function Ex.stopAntiKillEnhanced()
    Ex.antiKillEnhanced = false
    if Ex.antiKillCon then pcall(function() Ex.antiKillCon:Disconnect() end) Ex.antiKillCon = nil end
    if Ex.antiKillHb then pcall(function() Ex.antiKillHb:Disconnect() end) Ex.antiKillHb = nil end
    Notify("Anti-Kill強化", "無効", 2)
end

-- 修正2: アンチラグドール完全版
function Ex.startAntiRagdollFull()
    if Ex.antiRagdollFull then return end
    Ex.antiRagdollFull = true
    Notify("Anti Ragdoll完全", "有効", 2)
    Ex.antiRagdollHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiRagdollFull then return end
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        local rag = c:FindFirstChild("Ragdolled")
        local isRag = (rag and rag.Value) or h:GetState() == Enum.HumanoidStateType.Physics or h.PlatformStand
        if isRag then
            h.PlatformStand = false
            h.Sit = false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
            pcall(function() if Struggle then Struggle:FireServer() end end)
        else
            Ex.ragdollSafe = r.CFrame
        end
    end)
end

function Ex.stopAntiRagdollFull()
    Ex.antiRagdollFull = false
    if Ex.antiRagdollHb then pcall(function() Ex.antiRagdollHb:Disconnect() end) Ex.antiRagdollHb = nil end
    Notify("Anti Ragdoll完全", "無効", 2)
end

-- 修正3: アンチキック強化 (GrabParts)
function Ex.checkGrabParts(grabModel)
    local c = plr.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not r then return end
    for _, gp in ipairs(grabModel:GetDescendants()) do
        if gp:IsA("WeldConstraint") and gp.Part1 and gp.Part1:IsDescendantOf(c) then
            pcall(function()
                refreshRemotes()
                if EndGrabEarly then EndGrabEarly:FireServer(grabModel) end
                if DestroyGrabLine then DestroyGrabLine:FireServer(gp.Part0 or r) end
            end)
            pcall(function() if Struggle then Struggle:FireServer() end end)
            r.AssemblyLinearVelocity = Vector3.zero
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then h:ChangeState(Enum.HumanoidStateType.GettingUp) end
        end
    end
end

function Ex.startAntiKickFull()
    if Ex.antiKickFull then return end
    Ex.antiKickFull = true
    Notify("Anti Kick強化", "有効", 2)
    for _, v in ipairs(Workspace:GetChildren()) do
        if v.Name == "GrabParts" or v.Name == "GrabPart" or v.Name == "GrabLine" then
            Ex.checkGrabParts(v)
        end
    end
    Ex.antiKickHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiKickFull then return end
        for _, v in ipairs(Workspace:GetChildren()) do
            if v.Name == "GrabParts" or v.Name == "GrabPart" or v.Name == "GrabLine" then
                Ex.checkGrabParts(v)
            end
        end
    end)
end

function Ex.stopAntiKickFull()
    Ex.antiKickFull = false
    if Ex.antiKickHb then pcall(function() Ex.antiKickHb:Disconnect() end) Ex.antiKickHb = nil end
    Notify("Anti Kick強化", "無効", 2)
end

-- 修正4: アンチグラブ独立
function Ex.startAntiGrabIndep()
    if Ex.antiGrabIndep then return end
    Ex.antiGrabIndep = true
    Notify("Anti Grab独立", "有効", 2)
    Ex.antiGrabHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiGrabIndep then return end
        local c = plr.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        local held = c and c:FindFirstChild("IsHeld")
        if held and held.Value == true and r then
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if Struggle then Struggle:FireServer() end end)
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
        end
    end)
end

function Ex.stopAntiGrabIndep()
    Ex.antiGrabIndep = false
    if Ex.antiGrabHb then pcall(function() Ex.antiGrabHb:Disconnect() end) Ex.antiGrabHb = nil end
    Notify("Anti Grab独立", "無効", 2)
end

-- 修正5: アンチボイド/フリング
function Ex.startAntiVoid()
    if Ex.antiVoid then return end
    Ex.antiVoid = true
    Notify("Anti Void/Fling", "有効", 2)
    Ex.antiVoidHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiVoid then return end
        local c = plr.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if not r then return end
        if r.AssemblyLinearVelocity.Magnitude > 150 or r.Position.Y < -120 then
            r.AssemblyLinearVelocity = Vector3.zero
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            if h then h:ChangeState(Enum.HumanoidStateType.GettingUp) end
        end
    end)
end

function Ex.stopAntiVoid()
    Ex.antiVoid = false
    if Ex.antiVoidHb then pcall(function() Ex.antiVoidHb:Disconnect() end) Ex.antiVoidHb = nil end
    Notify("Anti Void/Fling", "無効", 2)
end

-- 修正6: アンチモギ取り
function Ex.startAntiLimbKillFull()
    if Ex.antiLimbKillFull then return end
    Ex.antiLimbKillFull = true
    Notify("Anti モギ取り", "有効", 2)
    Ex.antiLimbHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiLimbKillFull then return end
        local c = plr.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if not r or not h then return end
        for _, part in ipairs(c:GetChildren()) do
            if part:IsA("BasePart") and part ~= r then
                local dist = (part.Position - r.Position).Magnitude
                if dist > 10 then
                    part.CFrame = r.CFrame
                end
                local hasMotor = false
                for _, j in ipairs(part:GetChildren()) do
                    if j:IsA("Motor6D") or j:IsA("Weld") then hasMotor = true break end
                end
                if not hasMotor then
                    local m = Instance.new("Motor6D")
                    m.Part0 = r
                    m.Part1 = part
                    m.Parent = part
                end
            end
        end
        r.AssemblyLinearVelocity = Vector3.zero
        h:ChangeState(Enum.HumanoidStateType.GettingUp)
        pcall(function() if Struggle then Struggle:FireServer() end end)
    end)
end

function Ex.stopAntiLimbKillFull()
    Ex.antiLimbKillFull = false
    if Ex.antiLimbHb then pcall(function() Ex.antiLimbHb:Disconnect() end) Ex.antiLimbHb = nil end
    Notify("Anti モギ取り", "無効", 2)
end

-- 修正7: Ex.apis登録
Ex.apis.antiRagdollFull = { Get = function() return Ex.antiRagdollFull end, Set = function(v) if v then Ex.startAntiRagdollFull() else Ex.stopAntiRagdollFull() end end }
Ex.apis.antiGrabIndep = { Get = function() return Ex.antiGrabIndep end, Set = function(v) if v then Ex.startAntiGrabIndep() else Ex.stopAntiGrabIndep() end end }
Ex.apis.antiVoid = { Get = function() return Ex.antiVoid end, Set = function(v) if v then Ex.startAntiVoid() else Ex.stopAntiVoid() end end }
Ex.apis.antiLimbKillFull = { Get = function() return Ex.antiLimbKillFull end, Set = function(v) if v then Ex.startAntiLimbKillFull() else Ex.stopAntiLimbKillFull() end end }
Ex.apis.antiKickFull = { Get = function() return Ex.antiKickFull end, Set = function(v) if v then Ex.startAntiKickFull() else Ex.stopAntiKickFull() end end }
Ex.apis.antiKillEnhanced = { Get = function() return Ex.antiKillEnhanced end, Set = function(v) if v then Ex.startAntiKillEnhanced() else Ex.stopAntiKillEnhanced() end end }

-- ==================== API Aliases ====================
Ex.apis.antiRagdoll = Ex.apis.antiRagdollFull
Ex.apis.antiGrab = Ex.apis.antiGrabIndep
Ex.apis.antiLimbKill = Ex.apis.antiLimbKillFull
Ex.apis.antiKick = Ex.apis.antiKickFull
S.AntiRagdoll = Ex.stopAntiRagdollFull
S.AntiGrab = Ex.stopAntiGrabIndep
S.AntiVoid = Ex.stopAntiVoid
S.AntiLimbKill = Ex.stopAntiLimbKillFull
S.AntiKick = Ex.stopAntiKickFull

-- ==================== Fast Grab ====================
Ex.fastGrab = false
Ex.fastGrabPower = 5
Ex.fastGrabCon = nil
Ex.whitelist = {}
Ex.whitelistNames = {}

function Ex.isWhitelisted(player)
    if not player then return false end
    if typeof(player) == "Instance" then
        if Ex.whitelist[player] then return true end
        if Ex.whitelistNames[player.Name] then return true end
    elseif type(player) == "string" then
        if Ex.whitelistNames[player] then return true end
    end
    return false
end

function Ex.getNearestTarget(maxDist)
    maxDist = maxDist or 60
    local myChar = plr.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local best, bestDist = nil, maxDist
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr and not Ex.isWhitelisted(p) and p.Character then
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local d = (root.Position - myRoot.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = p
                end
            end
        end
    end
    return best
end

function Ex.startFastGrab()
    if Ex.fastGrab then return end
    Ex.fastGrab = true
    Notify("Fast Grab", "有効", 2)
    Ex.fastGrabCon = RunService.RenderStepped:Connect(function()
        if not Ex.fastGrab then return end
        local myChar = plr.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local target = Ex.getNearestTarget(60)
        if not target or not target.Character then return end
        local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
        if not tRoot then return end
        for i = 1, Ex.fastGrabPower do
            pcall(function()
                refreshRemotes()
                if CreateGrabLine then CreateGrabLine:FireServer(tRoot, Vector3.new(0, 0, 0), tRoot.Position, true) end
            end)
            pcall(function()
                if SetNetOwner then SetNetOwner:FireServer(tRoot, myRoot.CFrame) end
            end)
            pcall(function()
                if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
            end)
        end
    end)
end

function Ex.stopFastGrab()
    Ex.fastGrab = false
    if Ex.fastGrabCon then
        pcall(function() Ex.fastGrabCon:Disconnect() end)
        Ex.fastGrabCon = nil
    end
    Notify("Fast Grab", "無効", 2)
end

Ex.apis.fastGrab = {
    Get = function() return Ex.fastGrab end,
    Set = function(v) if v then Ex.startFastGrab() else Ex.stopFastGrab() end end,
}
S.FastGrab = Ex.stopFastGrab

-- ==================== Recover Lock ====================
Ex.recoverLock = 0
function Ex.canRecover()
    if tick() - Ex.recoverLock < 0.05 then return false end
    Ex.recoverLock = tick()
    return true
end

-- Fix antiKillSafe update conditions
local _oldStartAntiKillEnhanced = Ex.startAntiKillEnhanced
function Ex.startAntiKillEnhanced()
    if Ex.antiKillEnhanced then return end
    Ex.antiKillEnhanced = true
    Notify("Anti-Kill強化", "有効", 2)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        Ex.antiKillCon = hum:GetPropertyChangedSignal("Health"):Connect(function()
            if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
        end)
    end
    Ex.antiKillHb = RunService.Heartbeat:Connect(function()
        if not Ex.antiKillEnhanced then return end
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
        local held = c:FindFirstChild("IsHeld")
        local vel = r.AssemblyLinearVelocity
        local danger = (held and held.Value) or vel.Magnitude > 150 or r.Position.Y < -120
        if danger and Ex.canRecover() then
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            r.AssemblyLinearVelocity = Vector3.zero
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
            Notify("Anti Kill", "危険検知→復帰", 1)
        end
        if h.Health <= 0 then
            h.Health = h.MaxHealth
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- 安全なときだけ antiKillSafe を更新
        if r.Position.Y > -40 and vel.Magnitude < 70 and vel.Y < 5 and h.Health >= h.MaxHealth then
            local seat = h.SeatPart
            if not seat or (seat.Parent and seat.Parent.Name ~= "CreatureBlobman") then
                Ex.antiKillSafe = r.CFrame
            end
        end
    end)
end

-- ==================== Blobman Disable ====================
-- 注意: クライアント側のDestroyは相手に同期されないため、継続監視で都度破壊する方式
Ex.blobDisable = false
Ex.blobDisableCon = nil
Ex.blobDisableInterval = 0.3
Ex.blobDisableLast = 0

function Ex.isBlobmanModel(inst)
    if not inst or not inst:IsA("Model") then return false end
    if inst.Name == "CreatureBlobman" then return true end
    if inst.Name:find("Blobman") then return true end
    return false
end

function Ex.getBlobmanOwner(blob)
    local parent = blob.Parent
    if not parent then return nil end
    local ownerName = parent.Name:match("^(.+)SpawnedInToys$")
    if ownerName then return Players:FindFirstChild(ownerName) end
    local pv = blob:FindFirstChild("PlayerValue")
    if pv and pv:IsA("StringValue") then return Players:FindFirstChild(pv.Value) end
    return nil
end

function Ex.dismountAndDestroyBlobman(blob)
    if not blob or not blob.Parent then return false end
    local owner = Ex.getBlobmanOwner(blob)
    local isOwn = (owner == plr)
    -- 自分のBlobmanも破壊対象。騎乗中なら先に降ろす
    pcall(function()
        local seat = blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildOfClass("Seat")
        if seat and seat.Occupant then
            local hum = seat.Occupant.Parent and seat.Occupant.Parent:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.Sit = false
                hum.PlatformStand = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                local hrp = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
    end)
    if isOwn then task.wait(0.15) end  -- 自分の場合少し待って降ろし完了
    pcall(function()
        local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
        if scriptObj then
            local CD = scriptObj:FindFirstChild("CreatureDrop")
            if CD then
                for _, side in ipairs({ "Left", "Right" }) do
                    local det = blob:FindFirstChild(side .. "Detector")
                    local weld = det and (det:FindFirstChild(side .. "Weld") or det:FindFirstChildWhichIsA("Weld"))
                    if weld then CD:FireServer(weld) end
                end
            end
        end
    end)
    pcall(function()
        refreshRemotes()
        if SetNetOwner then
            for _, part in ipairs(blob:GetDescendants()) do
                if part:IsA("BasePart") then
                    SetNetOwner:FireServer(part, part.CFrame)
                end
            end
        end
    end)
    pcall(function()
        refreshRemotes()
        if DestroyToy then DestroyToy:FireServer(blob) end
    end)
    pcall(function() blob:Destroy() end)
    return true
end

function Ex.scanAndDisableBlobmans()
    local count = 0
    -- Workspace配下全てを対象
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if Ex.isBlobmanModel(obj) and Ex.dismountAndDestroyBlobman(obj) then
            count = count + 1
        end
    end
    return count
end

function Ex.startBlobDisable()
    if Ex.blobDisable then return end
    Ex.blobDisable = true
    Ex.blobCountLabel = ensureCountLabel("ブロブマン無効化", 0.22)
    Notify("Blobman Disable", "有効", 2)
    local n = Ex.scanAndDisableBlobmans()
    if n > 0 then Notify("Blobman Disable", n .. "体を無効化", 2) end
    Ex.blobDisableCon = RunService.Heartbeat:Connect(function()
        if not Ex.blobDisable then return end
        local now = tick()
        if now - Ex.blobDisableLast < Ex.blobDisableInterval then return end
        Ex.blobDisableLast = now
        local c = Ex.scanAndDisableBlobmans()
        Ex.blobTotalCount = (Ex.blobTotalCount or 0) + c
        if c > 0 then Notify("Blobman Disable", c .. "体を無効化", 1) end
        if Ex.blobCountLabel then Ex.blobCountLabel.Text = "破壊数: " .. (Ex.blobTotalCount or 0) end
    end)
end

function Ex.stopBlobDisable()
    Ex.blobDisable = false
    if Ex.blobDisableCon then
        pcall(function() Ex.blobDisableCon:Disconnect() end)
        Ex.blobDisableCon = nil
    end
    Notify("Blobman Disable", "無効", 2)
end

Ex.apis.blobDisable = {
    Get = function() return Ex.blobDisable end,
    Set = function(v) if v then Ex.startBlobDisable() else Ex.stopBlobDisable() end end,
}
S.BlobDisable = Ex.stopBlobDisable

-- ==================== PCLD Lock (現行仕様対応) ====================
Ex.pcldLock = false
Ex.pcldLockCon = nil
Ex.pcldCache = {}

function Ex.findPCLD(target)
    local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not tRoot then return nil end
    local closest, closestDist = nil, 60
    for _, v in ipairs(Workspace:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name == "PlayerCharacterLocationDetector" or v.Name:find("PCLD")) then
            local dist = (v.Position - tRoot.Position).Magnitude
            if dist < closestDist then
                closest = v
                closestDist = dist
            end
        end
    end
    return closest
end

function Ex.lockPCLD(pcld, lockPos)
    if not pcld then return end
    pcall(function()
        pcld.CFrame = CFrame.new(lockPos or Vector3.new(0, 500, 0))
        pcld.AssemblyLinearVelocity = Vector3.zero
        pcld.AssemblyAngularVelocity = Vector3.zero
        refreshRemotes()
        if SetNetOwner then
            for _ = 1, 5 do
                SetNetOwner:FireServer(pcld, pcld.CFrame)
            end
        end
    end)
end

function Ex.startPcldLock()
    if Ex.pcldLock then return end
    Ex.pcldLock = true
    Notify("PCLD Lock", "有効", 2)
    Ex.pcldLockCon = RunService.Heartbeat:Connect(function()
        if not Ex.pcldLock then return end
        local target = selectedPlayer
        local pcld = Ex.findPCLD(target)
        if pcld then
            Ex.lockPCLD(pcld, Vector3.new(0, 500, 0))
        end
        -- 全PCLDもスキャン
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("BasePart") and (v.Name == "PlayerCharacterLocationDetector" or v.Name:find("PCLD")) then
                Ex.lockPCLD(v, Vector3.new(0, 500, 0))
            end
        end
    end)
end

function Ex.stopPcldLock()
    Ex.pcldLock = false
    if Ex.pcldLockCon then
        pcall(function() Ex.pcldLockCon:Disconnect() end)
        Ex.pcldLockCon = nil
    end
    Notify("PCLD Lock", "無効", 2)
end

Ex.apis.pcldLock = {
    Get = function() return Ex.pcldLock end,
    Set = function(v) if v then Ex.startPcldLock() else Ex.stopPcldLock() end end,
}
S.PcldLock = Ex.stopPcldLock

-- ==================== Anti All (統合) ====================
Ex.antiAll = false
Ex.antiAllCon = nil
Ex.killCount = 0

function Ex.notifyKill(targetName)
    Ex.killCount = Ex.killCount + 1
    Notify("キル完了", (targetName or "?") .. " を倒した (累計 " .. Ex.killCount .. ")", 2)
end

function Ex.startAntiAll()
    if Ex.antiAll then return end
    Ex.antiAll = true
    Notify("Anti All", "有効", 2)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        Ex.antiAllHealthCon = hum:GetPropertyChangedSignal("Health"):Connect(function()
            if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
        end)
    end
    Ex.antiAllCon = RunService.Heartbeat:Connect(function()
        if not Ex.antiAll then return end
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        -- Dead/Physics無効
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
        -- IsHeld検知
        local held = c:FindFirstChild("IsHeld")
        if held and held.Value then
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if Struggle then Struggle:FireServer() end end)
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- Ragdoll検知
        local rag = c:FindFirstChild("Ragdolled")
        if (rag and rag.Value) or h:GetState() == Enum.HumanoidStateType.Physics or h.PlatformStand then
            h.PlatformStand = false
            h.Sit = false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
        end
        -- 速度/Y座標
        if r.AssemblyLinearVelocity.Magnitude > 150 or r.Position.Y < -120 then
            r.AssemblyLinearVelocity = Vector3.zero
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- Health
        if h.Health <= 0 then
            h.Health = h.MaxHealth
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- 安全時のみantiKillSafe更新
        local vel = r.AssemblyLinearVelocity
        if r.Position.Y > -40 and vel.Magnitude < 70 and vel.Y < 5 and h.Health >= h.MaxHealth then
            Ex.antiKillSafe = r.CFrame
        end
        -- GrabParts監視
        for _, v in ipairs(Workspace:GetChildren()) do
            if v.Name == "GrabParts" or v.Name == "GrabPart" or v.Name == "GrabLine" then
                for _, gp in ipairs(v:GetDescendants()) do
                    if gp:IsA("WeldConstraint") and gp.Part1 and gp.Part1:IsDescendantOf(c) then
                        pcall(function()
                            refreshRemotes()
                            if EndGrabEarly then EndGrabEarly:FireServer(v) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(gp.Part0 or r) end
                        end)
                        r.AssemblyLinearVelocity = Vector3.zero
                        h:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end
                end
            end
        end
    end)
end

function Ex.stopAntiAll()
    Ex.antiAll = false
    if Ex.antiAllCon then pcall(function() Ex.antiAllCon:Disconnect() end) Ex.antiAllCon = nil end
    if Ex.antiAllHealthCon then pcall(function() Ex.antiAllHealthCon:Disconnect() end) Ex.antiAllHealthCon = nil end
    Notify("Anti All", "無効", 2)
end

Ex.apis.antiAll = {
    Get = function() return Ex.antiAll end,
    Set = function(v) if v then Ex.startAntiAll() else Ex.stopAntiAll() end end,
}
S.AntiAll = Ex.stopAntiAll

-- ==================== Anti All 強化 (pastes.dev統合) ====================
function Ex.startAntiAllFull()
    if Ex.antiAllFull then return end
    Ex.antiAllFull = true
    Notify("Anti All", "有効 (フル)", 2)
    -- AntiVoid
    if not Ex.originalVoidHeight then
        Ex.originalVoidHeight = Workspace.FallenPartsDestroyHeight
    end
    Workspace.FallenPartsDestroyHeight = -1e95
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        Ex.antiAllFullHealthCon = hum:GetPropertyChangedSignal("Health"):Connect(function()
            if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
        end)
    end
    Ex.antiAllFullCon = RunService.Heartbeat:Connect(function()
        if not Ex.antiAllFull then return end
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r then return end
        -- Dead/Physics無効
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
        -- IsHeld
        local held = c:FindFirstChild("IsHeld")
        if held and held.Value then
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if Struggle then Struggle:FireServer() end end)
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- Ragdoll
        local rag = c:FindFirstChild("Ragdolled")
        if (rag and rag.Value) or h:GetState() == Enum.HumanoidStateType.Physics or h.PlatformStand then
            h.PlatformStand = false
            h.Sit = false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() if RagdollRemote then RagdollRemote:FireServer(r, 0) end end)
        end
        -- Sit without seat
        if h.Sit and not h.SeatPart then h.Sit = false end
        -- 速度/Y
        if r.AssemblyLinearVelocity.Magnitude > 150 or r.Position.Y < -120 then
            r.AssemblyLinearVelocity = Vector3.zero
            if Ex.antiKillSafe then r.CFrame = Ex.antiKillSafe end
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- Health
        if h.Health <= 0 then
            h.Health = h.MaxHealth
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        -- 安全時のみ更新
        local vel = r.AssemblyLinearVelocity
        if r.Position.Y > -40 and vel.Magnitude < 70 and vel.Y < 5 and h.Health >= h.MaxHealth then
            Ex.antiKillSafe = r.CFrame
        end
        -- AntiBurn
        for _, v in ipairs(r:GetChildren()) do
            if v.Name == "FireLight" or v.Name == "FireParticleEmitter" or v.Name == "Fire" then
                v:Destroy()
            end
        end
        -- GrabParts
        for _, v in ipairs(Workspace:GetChildren()) do
            if v.Name == "GrabParts" or v.Name == "GrabPart" or v.Name == "GrabLine" then
                for _, gp in ipairs(v:GetDescendants()) do
                    if gp:IsA("WeldConstraint") and gp.Part1 and gp.Part1:IsDescendantOf(c) then
                        pcall(function()
                            refreshRemotes()
                            if EndGrabEarly then EndGrabEarly:FireServer(v) end
                            if DestroyGrabLine then DestroyGrabLine:FireServer(gp.Part0 or r) end
                        end)
                        r.AssemblyLinearVelocity = Vector3.zero
                        h:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end
                end
            end
        end
    end)
    -- AntiExplosion
    Ex.antiExplosionCon = Workspace.ChildAdded:Connect(function(model)
        if not Ex.antiAllFull then return end
        pcall(function()
            local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            if model.Name == "Part" and r and (model.Position - r.Position).Magnitude <= 20 then
                r.Anchored = true
                task.wait(0.01)
                if r then r.Anchored = false end
            end
        end)
    end)
end

function Ex.stopAntiAllFull()
    Ex.antiAllFull = false
    if Ex.antiAllFullCon then pcall(function() Ex.antiAllFullCon:Disconnect() end) Ex.antiAllFullCon = nil end
    if Ex.antiAllFullHealthCon then pcall(function() Ex.antiAllFullHealthCon:Disconnect() end) Ex.antiAllFullHealthCon = nil end
    if Ex.antiExplosionCon then pcall(function() Ex.antiExplosionCon:Disconnect() end) Ex.antiExplosionCon = nil end
    if Ex.originalVoidHeight then
        Workspace.FallenPartsDestroyHeight = Ex.originalVoidHeight
    end
    Notify("Anti All", "無効", 2)
end

Ex.apis.antiAllFull = {
    Get = function() return Ex.antiAllFull end,
    Set = function(v) if v then Ex.startAntiAllFull() else Ex.stopAntiAllFull() end end,
}
S.AntiAllFull = Ex.stopAntiAllFull

-- ==================== 被害検知 (掴まれた/キルされた) ====================
Ex.victimLog = {}
Ex.lastHeld = false
Ex.lastHealth = 100

task.spawn(function()
    while true do
        task.wait(0.1)
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local held = char and char:FindFirstChild("IsHeld")
        if hum then
            -- 掴まれた検知
            if held and held.Value and not Ex.lastHeld then
                local attacker = nil
                local owner = char:FindFirstChild("Head") and char.Head:FindFirstChild("PartOwner")
                if owner and owner.Value and owner.Value ~= plr.Name then
                    attacker = owner.Value
                end
                local msg = attacker and ("掴まれた: " .. attacker) or "掴まれた"
                table.insert(Ex.victimLog, 1, msg); if Ex.updateVictimLog then Ex.updateVictimLog() end
                if #Ex.victimLog > 10 then table.remove(Ex.victimLog) end
                Notify("被害", msg, 3)
            end
            Ex.lastHeld = held and held.Value or false
            -- キルされた検知
            if hum.Health <= 0 and Ex.lastHealth > 0 then
                local killer = nil
                local owner = char:FindFirstChild("Head") and char.Head:FindFirstChild("PartOwner")
                if owner and owner.Value and owner.Value ~= plr.Name then
                    killer = owner.Value
                end
                local msg = killer and ("キルされた: " .. killer) or "キルされた"
                table.insert(Ex.victimLog, 1, msg); if Ex.updateVictimLog then Ex.updateVictimLog() end
                if #Ex.victimLog > 10 then table.remove(Ex.victimLog) end
                Notify("被害", msg, 3)
            end
            Ex.lastHealth = hum.Health
        end
    end
end)
