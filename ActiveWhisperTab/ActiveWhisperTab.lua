local chat = ChatFrameUtil
local selected
local selectedWasWhisper
local borrowedBox, previousAddress
local drafts = {}
local watched = {}

local function Readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function IsWhisper(frame)
    return frame and frame.isTemporary and frame.inUse and
        (frame.chatType == "WHISPER" or frame.chatType == "BN_WHISPER")
end

local function ReadAddress(box)
    local address = {
        kind = box:GetChatType(), target = box:GetTellTarget(),
        channel = box:GetAttribute("channelTarget"), sticky = box:GetStickyType(),
    }
    if Readable(address.kind) and Readable(address.target) and Readable(address.channel) and Readable(address.sticky) then
        return address
    end
end

local function RestoreAddress(box, address)
    box:SetStickyType(address.sticky)
    box:SetChannelTarget(address.channel)
    box:SetTellTarget(address.target)
    box:SetChatType(address.kind)
    box:UpdateHeader()
end

local function AddressToTab(box, composing)
    local target = selected.chatTarget
    if not Readable(target) or type(target) ~= "string" or target == "" or (box == borrowedBox and not previousAddress) then
        if composing then
            box.setText = 0
            box:SetText("")
            chat.DeactivateChat(box)
            DEFAULT_CHAT_FRAME:AddMessage("Whisper Tab Reply - This recipient is unavailable. Click a player name or use /w Name.")
        end
        return false
    end
    box:SetTellTarget(target)
    box:SetChatType(selected.chatType)
    box:UpdateHeader()
    return true
end

local function Conversation(preferredFrame)
    return IsWhisper(selected) and selected:IsShown() and not CHAT_FOCUS_OVERRIDE and
        (not preferredFrame or preferredFrame == selected)
end

-- Finish editing in the old tab before Blizzard switches or clears its editor.
-- Drafts live only for this session and retain even an explicitly typed /w or /g.
local function LeaveEditor(nextFrame)
    if selected == nextFrame or not selected or not (selectedWasWhisper or IsWhisper(nextFrame)) then return end
    local box = chat.GetActiveWindow()
    if not box or box.isGM or box.disableActivate then return end
    local text = box:GetText()
    if box.setText == 1 then text = box.text end
    if Readable(text) and text and text ~= "" then
        local draft = ReadAddress(box)
        if draft then
            draft.text = text
            drafts[selected] = draft
        end
    end
    box.setText = 0
    box:SetText("")
    chat.DeactivateChat(box)
end

local function SelectFrame(frame)
    if not frame or selected == frame then return end
    LeaveEditor(frame)
    if borrowedBox and previousAddress then
        RestoreAddress(borrowedBox, previousAddress)
    end
    borrowedBox, previousAddress = nil, nil
    local touchesWhisper = selectedWasWhisper or IsWhisper(frame)
    selected = frame
    selectedWasWhisper = IsWhisper(frame)
    if touchesWhisper and GetCVar("chatStyle") == "im" and chat.GetLastActiveWindow() ~= frame.editBox then
        chat.SetLastActiveWindow(frame.editBox)
    end
    if selectedWasWhisper then
        -- Classic chat uses General's editor even when a whisper tab is selected.
        local box = chat.ChooseBoxForSend(frame)
        if box ~= frame.editBox then
            borrowedBox, previousAddress = box, ReadAddress(box)
        end
        AddressToTab(box)
    end
end

local function WatchFrame(frame)
    if not frame or watched[frame] or not frame.editBox or not frame.editBox.ProcessChatType then return end
    watched[frame] = true
    local tab = _G[frame:GetName() .. "Tab"]
    if tab then
        tab:HookScript("PreClick", function(_, button)
            if button == "LeftButton" then LeaveEditor(frame) end
        end)
    end
    -- Slash commands resolve on the edit box, independently of the Reply binding.
    hooksecurefunc(frame.editBox, "ProcessChatType", function(box, message, kind)
        if kind ~= "REPLY" or not Conversation() or box ~= chat.ChooseBoxForSend(selected) then return end
        if not AddressToTab(box, true) then return end
        local last = chat.GetLastTellTarget()
        if Readable(last) and not last then
            -- The native parser leaves /r unconsumed on an outgoing-only conversation.
            box:SetText(message)
        end
    end)
end

hooksecurefunc("FCF_SetTemporaryWindowType", function(frame)
    -- Blizzard can reuse a closed customer's frame for a different player.
    drafts[frame] = nil
    WatchFrame(frame)
end)
hooksecurefunc("FCFDock_SelectWindow", function(dock, frame)
    if dock == GENERAL_CHAT_DOCK then SelectFrame(frame) end
end)
hooksecurefunc("FCF_Tab_OnClick", function(tab, button)
    if button == "LeftButton" then SelectFrame(FCF_GetChatFrameByID(tab:GetID())) end
end)

local function ReturnToDock()
    if selected and not selected:IsShown() then SelectFrame(FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)) end
end
hooksecurefunc("FCF_Close", function(frame, fallback)
    local closed = fallback or frame or FCF_GetCurrentChatFrame()
    ReturnToDock()
    if closed and closed ~= DEFAULT_CHAT_FRAME then drafts[closed] = nil end
end)
hooksecurefunc("FCF_MinimizeFrame", ReturnToDock)

hooksecurefunc(chat, "OpenChat", function(text, preferredFrame)
    -- Enter passes nil. Linked enchants/items can also open the editor directly.
    -- Name clicks pass a slash command or an empty string with an explicit recipient.
    if not selected or CHAT_FOCUS_OVERRIDE or (preferredFrame and preferredFrame ~= selected) or not Readable(text) then return end
    local link = type(text) == "string" and text:sub(1, 1) == "|" and text:find("|H", 1, true)
    if text ~= nil and not link then return end
    local box = chat.GetActiveWindow()
    if not box or box.isGM or box.disableActivate then return end
    if Conversation(preferredFrame) and not AddressToTab(box, true) then return end
    local draft = drafts[selected]
    if draft and not link then
        drafts[selected] = nil
        RestoreAddress(box, draft)
        box:SetText(draft.text)
    end
end)

local function Reply(preferredFrame)
    if not Conversation(preferredFrame) then return end
    local box = chat.ChooseBoxForSend(selected)
    if box ~= chat.GetActiveWindow() then chat.ActivateChat(box) end
    AddressToTab(box, true)
end
hooksecurefunc(chat, "ReplyTell", Reply)
hooksecurefunc(chat, "ReplyTell2", Reply)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    for _, name in ipairs(CHAT_FRAMES) do WatchFrame(_G[name]) end
    SelectFrame(FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK))
end)
