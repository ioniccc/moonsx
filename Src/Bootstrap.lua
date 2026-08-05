local bootstrapFrame = CreateFrame("Frame")

bootstrapFrame:RegisterEvent("ADDON_LOADED")

bootstrapFrame:SetScript("OnEvent", function(_, event, ...)
    if moonsx[event] then
        moonsx[event](moonsx, event, ...)
    end
end)

function moonsx:ADDON_LOADED(_, addonName)
    if addonName ~= "moonsx" then
        return
    end

    bootstrapFrame:UnregisterEvent("ADDON_LOADED")
    self:OnInitialize()
end
