local currentGear, maxGears = 1, 6
local cruiseActive, cruiseSpeed = false, 0.0

-- Изменен синтаксис таблицы на классический массив для стабильного парсинга
local gearSpeedRanges = {
    { min = 0.0, max = 45.0 },   -- Передача 1
    { min = 20.0, max = 80.0 },  -- Передача 2
    { min = 50.0, max = 120.0 }, -- Передача 3
    { min = 80.0, max = 170.0 }, -- Передача 4
    { min = 120.0, max = 230.0 },-- Передача 5
    { min = 160.0, max = 350.0 },-- Передача 6
}

local function resetVehicleState(vehicle)
    currentGear, cruiseActive, cruiseSpeed = 1, false, 0.0
    if vehicle and DoesEntityExist(vehicle) then
        SetControlNormal(0, 71, 0.0)
    end
end

local function IsManualTransmissionVehicle(vehicle)
    if not vehicle or vehicle == 0 then
        return false
    end

    local class = GetVehicleClass(vehicle)

    return (
        (class >= 0 and class <= 12)
        or class == 17
        or class == 18
        or class == 20
    )
end

CreateThread(function()
    while true do
        local vehicle = cache.vehicle
        
        if vehicle and vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == cache.ped and (function()
            local model=GetEntityModel(vehicle)
            return IsThisModelACar(model) or IsThisModelABike(model)
        end)() then
            local currentSpeedKmH = GetEntitySpeed(vehicle) * 3.6
            SetVehicleCheatPowerIncrease(vehicle, 1.0)
            
            local localVelocity = GetEntitySpeedVector(vehicle, true)
            local isReversing = (localVelocity.y < -0.2) or (currentSpeedKmH < 2.0 and IsControlPressed(0, 72))

            if isReversing then
                SetVehicleCurrentGear(vehicle, 0)
                SetVehicleClutch(vehicle, 1.0)
                SetVehicleEngineTorqueMultiplier(vehicle, 1.0)
                if cruiseActive then 
                    cruiseActive = false 
                    lib.notify({ title = 'МКПП', description = 'Круиз-контроль отключен', type = 'inform' })
                end
            else
                local range = gearSpeedRanges[currentGear]
                if range then
                    if currentSpeedKmH > range.max then 
                        SetVehicleClutch(vehicle, 0.0)
                    elseif currentSpeedKmH < range.min and currentGear > 1 then 
                        SetVehicleClutch(vehicle, 0.15)
                    else 
                        SetVehicleClutch(vehicle, 1.0) 
                    end

                    local torque = 1.0

                    if currentGear <= 4 then
                        local speedFactor = (currentSpeedKmH - range.min) / (range.max - range.min)
                        if speedFactor < 0.4 then speedFactor = 0.4 end
                        torque = 0.6 + (speedFactor * 0.4)
                    end

                    local rpm = GetVehicleCurrentRpm(vehicle)
                    if rpm > 0.97 then
                        torque = torque * 0.75
                    end

                    SetVehicleEngineTorqueMultiplier(vehicle, torque)
                end
                
                SetVehicleHighGear(vehicle, maxGears)
                SetVehicleCurrentGear(vehicle, currentGear)
                SetVehicleNextGear(vehicle, currentGear)
            end
            
            if cruiseActive and not isReversing then
                local currentSpeed = GetEntitySpeed(vehicle)
                if currentSpeed < 2.0 or IsControlPressed(0, 72) then 
                    cruiseActive = false
                    SetControlNormal(0, 71, 0.0)
                    lib.notify({ title = 'МКПП', description = 'Круиз-контроль отключен', type = 'inform' })
                else
                    if currentSpeed < cruiseSpeed then 
                        SetControlNormal(0, 71, 1.0) 
                    elseif currentSpeed > cruiseSpeed + 0.5 then 
                        SetControlNormal(0, 71, 0.0) 
                    end
                end
            end
            Wait(0) 
        else
            if cruiseActive or currentGear ~= 1 then 
                resetVehicleState(vehicle) 
            end
            Wait(500) 
        end
    end
end)

-- Переключение передач ВВЕРХ
RegisterCommand('+gear_up', function()
    local vehicle = cache.vehicle
    if vehicle and GetPedInVehicleSeat(vehicle, -1) == cache.ped and IsManualTransmissionVehicle(vehicle) then
        if currentGear < maxGears then
            currentGear += 1
            PlaySoundFrontend(-1, "GEAR_SUB", "HUD_AMMO_SHOP_SOUNDSET", 1)
            lib.notify({ title = 'МКПП', description = 'Передача: ' .. currentGear, type = 'info' })
        end
    end
end, false)
RegisterKeyMapping('+gear_up', 'Передача МКПП Вверх', 'keyboard', 'UP')

-- Переключение передач ВНИЗ
RegisterCommand('+gear_down', function()
    local vehicle = cache.vehicle
    if vehicle and GetPedInVehicleSeat(vehicle, -1) == cache.ped and IsManualTransmissionVehicle(vehicle) then
        if currentGear > 1 then
            currentGear -= 1
            PlaySoundFrontend(-1, "GEAR_SUB", "HUD_AMMO_SHOP_SOUNDSET", 1)
            lib.notify({ title = 'МКПП', description = 'Передача: ' .. currentGear, type = 'info' })
        end
    end
end, false)
RegisterKeyMapping('+gear_down', 'Передача МКПП Вниз', 'keyboard', 'DOWN')

-- Активация/деактивация круиз-контроля
RegisterCommand('+toggle_cruise', function()
    local vehicle = cache.vehicle
    if vehicle and GetPedInVehicleSeat(vehicle, -1) == cache.ped and IsManualTransmissionVehicle(vehicle) then
        local localVelocity = GetEntitySpeedVector(vehicle, true)
        if localVelocity.y < -0.1 then return end 

        if not cruiseActive then
            cruiseSpeed = GetEntitySpeed(vehicle)
            if cruiseSpeed > 5.0 then 
                cruiseActive = true
                lib.notify({ title = 'МКПП', description = 'Круиз-контроль активирован', type = 'success' })
            else
                lib.notify({ title = 'МКПП', description = 'Слишком низкая скорость для круиза', type = 'error' })
            end
        else
            cruiseActive = false
            SetControlNormal(0, 71, 0.0)
            lib.notify({ title = 'МКПП', description = 'Круиз-контроль отключен', type = 'inform' })
        end
    end
end, false)
RegisterKeyMapping('+toggle_cruise', 'Включить/Выключить Круиз-контроль', 'keyboard', 'Y')
