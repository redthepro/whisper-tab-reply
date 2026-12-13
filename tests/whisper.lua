local count = 0

local function Client(style)
    local e = setmetatable({}, { __index = _G })
    e._G = e
    local chat, frames, sent = {}, {}, {}
    local active, lastActive, lastTell, lastTellType, lastTold, lastToldType
    local login
    e.ChatFrameUtil, e.GENERAL_CHAT_DOCK, e.CHAT_FRAMES = chat, {}, {}
    e.GetCVar = function() return style end
    e.CreateFrame = function()
        return { RegisterEvent = function() end, SetScript = function(_, _, fn) login = fn end }
    end
    e.hooksecurefunc = function(object, key, hook)
        if type(object) == "string" then object, key, hook = e, object, key end
        local original = assert(object[key], key)
        object[key] = function(...)
            local result = original(...)
            hook(...)
            return result
        end
    end
    e.FCFDock_GetSelectedWindow = function(dock) return dock.selected end
    e.FCF_GetChatFrameByID = function(id) return frames[id] end
    chat.GetActiveWindow = function() return active end
    chat.GetLastActiveWindow = function() return lastActive end
    chat.GetLastTellTarget = function() return lastTell, lastTellType end
    chat.GetLastToldTarget = function() return lastTold, lastToldType end
    chat.SetLastActiveWindow = function(box)
        if style == "im" and active and active ~= box then chat.DeactivateChat(active) end
        lastActive = box
    end
    chat.ChooseBoxForSend = function(frame)
        if style == "classic" then return e.DEFAULT_CHAT_FRAME.editBox end
        return frame and frame.shown and frame.editBox or lastActive
    end
    chat.DeactivateChat = function(box)
        if active == box then active = nil end
        if style == "im" then box:SetText("") box:SetChatType(box:GetStickyType()) end
    end
    chat.ActivateChat = function(box)
        if active and active ~= box then chat.DeactivateChat(active) end
        active = box
        chat.SetLastActiveWindow(box)
    end
    chat.OpenChat = function(text, frame)
        local box = chat.ChooseBoxForSend(frame)
        chat.ActivateChat(box)
        if text then box.text, box.setText = text, 1 end
        box:UpdateHeader()
        return box
    end
    local function NativeReply(frame, target, kind)
        if target then
            local box = chat.ChooseBoxForSend(frame)
            box:SetChatType(kind)
            box:SetTellTarget(target)
            box:UpdateHeader()
            if active ~= box then chat.OpenChat("", frame) end
        end
    end
    chat.ReplyTell = function(frame) NativeReply(frame, lastTell, lastTellType) end
    chat.ReplyTell2 = function(frame) NativeReply(frame, lastTold, lastToldType) end

    local function Frame()
        local id = #frames + 1
        local name = "ChatFrame" .. id
        local frame = { shown = false, isDocked = true }
        local box = { kind = "SAY", sticky = "SAY", input = "", chatFrame = frame }
        local tab = { GetID = function() return id end, HookScript = function(t, key, fn) t[key] = fn end }
        frame.GetName = function() return name end
        frame.IsShown = function(self) return self.shown end
        frame.tab, frame.editBox = tab, box
        e[name], e[name .. "Tab"] = frame, tab
        frames[id], e.CHAT_FRAMES[id] = frame, name
        function box:GetChatType() return self.kind end
        function box:SetChatType(value) self.kind = value end
        function box:GetStickyType() return self.sticky end
        function box:SetStickyType(value) self.sticky = value end
        function box:GetTellTarget() return self.target end
        function box:SetTellTarget(value) self.target = value end
        function box:GetAttribute(key) return self[key] end
        function box:SetChannelTarget(value) self.channelTarget = value end
        function box:UpdateHeader() self.headerKind, self.headerTarget = self.kind, self.target end
        function box:GetText() return self.input end
        function box:SetText(value) self.input = value end
        function box:ClearChat()
            self.kind, self.input = self.sticky, ""
            chat.DeactivateChat(self)
        end
        function box:ProcessChatType(msg, kind, send)
            if kind == "REPLY" then
                if lastTell then
                    self:SetChatType(lastTellType)
                    self:SetTellTarget(lastTell)
                    self:SetText(msg)
                elseif send == 1 then self:ClearChat() end
            elseif kind == "WHISPER" then
                local target, body = msg:match("^(%S+) (.*)$")
                self:SetChatType(kind)
                self:SetTellTarget(target)
                self:SetText(body)
            else
                self:SetChatType(kind)
                self:SetText(msg)
            end
            self:UpdateHeader()
            return true
        end
        return frame
    end
    local general = Frame()
    general.shown = true
    general.AddMessage = function(self, message) self.notice = message end
    lastActive, e.DEFAULT_CHAT_FRAME, e.GENERAL_CHAT_DOCK.selected = general.editBox, general, general
    general.editBox:SetChatType("GUILD")
    general.editBox:SetStickyType("GUILD")
    e.FCF_SetTemporaryWindowType = function(frame, kind, target)
        frame.chatType, frame.chatTarget = kind, target
        frame.editBox:SetChatType(kind)
        frame.editBox:SetStickyType(kind)
        frame.editBox:SetTellTarget(target)
    end
    e.FCFDock_SelectWindow = function(dock, frame)
        dock.selected = frame
        for _, item in ipairs(frames) do
            if item.isDocked then item.shown = item == frame end
        end
    end
    e.FCF_Tab_OnClick = function(tab, button)
        if button ~= "LeftButton" then return end
        local frame = frames[tab:GetID()]
        if frame.isDocked and e.GENERAL_CHAT_DOCK.selected ~= frame then
            e.FCFDock_SelectWindow(e.GENERAL_CHAT_DOCK, frame)
        end
        if style == "im" then chat.SetLastActiveWindow(frame.editBox) end
    end
    e.FCF_Close = function(frame)
        frame.shown, frame.inUse = false, false
        if e.GENERAL_CHAT_DOCK.selected == frame then e.FCFDock_SelectWindow(e.GENERAL_CHAT_DOCK, general) end
    end
    e.FCF_MinimizeFrame = function(frame) frame.shown = false end
    local function Whisper(target, kind, reuse)
        local frame = reuse or Frame()
        frame.isTemporary, frame.inUse = true, true
        e.FCF_SetTemporaryWindowType(frame, kind or "WHISPER", target)
        return frame
    end
    local function Click(frame, button)
        button = button or "LeftButton"
        if frame.tab.PreClick then frame.tab:PreClick(button) end
        e.FCF_Tab_OnClick(frame.tab, button)
    end
    local function Flush()
        if active and active.setText == 1 then
            active:SetText(active.text)
            active.setText = 0
        end
        return active
    end
    local function Expect(kind, target)
        local box = assert(Flush(), "input closed")
        assert(box.kind == kind and box.target == target, "wrong recipient or channel")
        assert(box.headerKind == kind and box.headerTarget == target, "header differs from recipient")
        return box
    end
    local function Submit(box)
        if box.input ~= "" then
            sent[#sent + 1] = { kind = box.kind, target = box.target, text = box.input }
            if box.kind == "WHISPER" or box.kind == "BN_WHISPER" then lastTold, lastToldType = box.target, box.kind end
        end
        box:SetStickyType(box.kind)
        box:ClearChat()
        return sent[#sent]
    end
    local chunk = assert(loadstring(ADDON_SOURCE))
    setfenv(chunk, e)("ActiveWhisperTab")
    login()
    return { e = e, chat = chat, general = general, whisper = Whisper, click = Click, expect = Expect,
        submit = Submit, sent = sent, flush = Flush,
        incoming = function(target, kind) lastTell, lastTellType = target, kind or "WHISPER" end }
end

local function Scenario(name, run)
    for _, style in ipairs({ "classic", "im" }) do
        run(Client(style))
        count = count + 1
        print("PASS " .. style .. " - " .. name)
    end
end

Scenario("Enter, Reply, and /reply use the selected customer despite newer whispers", function(c)
    local alice = c.whisper("Alice-AeriePeak")
    local bob = c.whisper("Alice-MoonGuard")
    c.click(alice)
    c.incoming(bob.chatTarget)
    c.chat.OpenChat(nil)
    local box = c.expect("WHISPER", alice.chatTarget)
    box:SetText("bring dust")
    c.incoming("Third-Customer")
    assert(c.submit(box).target == alice.chatTarget)
    c.chat.ReplyTell()
    box = c.expect("WHISPER", alice.chatTarget)
    box:ProcessChatType("five gold", "REPLY", 0)
    assert(c.submit(c.expect("WHISPER", alice.chatTarget)).text == "five gold")
    c.click(bob)
    c.chat.ReplyTell2()
    box = c.expect("WHISPER", bob.chatTarget)
    box:SetText("your weapon is ready")
    assert(c.submit(box).target == bob.chatTarget)
    c.click(c.general)
    c.chat.OpenChat(nil)
    c.expect("GUILD", nil):ClearChat()
    c.chat.ReplyTell()
    c.expect("WHISPER", "Third-Customer")
end)

Scenario("outgoing-only Battle.net conversation works with empty reply history", function(c)
    local friend = c.whisper("|Kq12|k", "BN_WHISPER")
    c.click(friend)
    c.chat.ReplyTell()
    local box = c.expect("BN_WHISPER", friend.chatTarget)
    box:SetText("/r bringing mats")
    box:ProcessChatType("bringing mats", "REPLY", 0)
    assert(c.submit(c.expect("BN_WHISPER", friend.chatTarget)).text == "bringing mats")
    c.chat.OpenChat(nil)
    box = c.expect("BN_WHISPER", friend.chatTarget)
    box:ProcessChatType("pasted", "REPLY", 1)
    local sent = c.submit(box)
    assert(sent.target == friend.chatTarget and sent.kind == "BN_WHISPER" and sent.text == "pasted")
end)

Scenario("switching tabs parks drafts, and background or right clicks do not change recipients", function(c)
    local a, b = c.whisper("Aria"), c.whisper("Bela")
    c.click(a)
    c.chat.OpenChat(nil)
    local box = c.expect("WHISPER", "Aria")
    box:SetText("Aria's enchant")
    c.whisper("Cora")
    c.click(b, "RightButton")
    assert(c.expect("WHISPER", "Aria"):GetText() == "Aria's enchant")
    c.click(b)
    assert(not c.chat.GetActiveWindow() and #c.sent == 0)
    c.chat.OpenChat(nil)
    box = c.expect("WHISPER", "Bela")
    assert(box:GetText() == "")
    box:SetText("Bela's enchant")
    assert(c.submit(box).target == "Bela")
    c.click(a)
    c.chat.OpenChat(nil)
    local sent = c.submit(c.expect("WHISPER", "Aria"))
    assert(sent.text == "Aria's enchant" and sent.target == "Aria")
end)

Scenario("explicit /w, group chat and Battle.net name clicks retain their address", function(c)
    c.click(c.whisper("Aria"))
    c.chat.OpenChat("/w Cora thanks")
    local box = c.flush()
    box:ProcessChatType("Cora thanks", "WHISPER", 0)
    assert(c.submit(c.expect("WHISPER", "Cora")).target == "Cora")
    c.chat.OpenChat(nil)
    box = c.expect("WHISPER", "Aria")
    box:ProcessChatType("hello guild", "GUILD", 0)
    assert(c.submit(box).kind == "GUILD")
    box:SetTellTarget("|Kq20|k")
    box:SetChatType("BN_WHISPER")
    c.chat.OpenChat("")
    c.expect("BN_WHISPER", "|Kq20|k")
end)

Scenario("an enchant link opens on the selected tab after a deliberately different whisper", function(c)
    c.click(c.whisper("Aria"))
    c.chat.OpenChat("/w Bela thanks")
    local box = c.flush()
    box:ProcessChatType("Bela thanks", "WHISPER", 0)
    c.submit(box)
    local link = "|cffffd000|Henchant:20034|h[Crusader]|h|r"
    c.chat.OpenChat(link)
    local sent = c.submit(c.expect("WHISPER", "Aria"))
    assert(sent.target == "Aria" and sent.text == link)
end)

Scenario("an unavailable tab recipient never falls back to a different customer", function(c)
    c.e.issecretvalue = function(v) return v == "redacted" end
    c.incoming("OtherCustomer")
    c.click(c.whisper("redacted"))
    c.chat.OpenChat(nil)
    assert(not c.chat.GetActiveWindow() and c.general.notice)
    c.chat.ReplyTell()
    assert(not c.chat.GetActiveWindow())
    c.chat.OpenChat("/")
    local box = c.flush()
    box:ProcessChatType("private", "REPLY", 1)
    c.submit(box)
    assert(#c.sent == 0)
end)

Scenario("closed and recycled tabs never inherit the previous customer's draft", function(c)
    local frame = c.whisper("First")
    frame.isDocked, frame.shown = false, true
    c.click(frame)
    c.chat.OpenChat(nil)
    c.expect("WHISPER", "First"):SetText("private draft")
    c.e.FCF_Close(frame)
    assert(not c.chat.GetActiveWindow() and #c.sent == 0)
    c.whisper("Second", "WHISPER", frame)
    frame.shown = true
    c.click(frame)
    c.chat.OpenChat(nil)
    assert(c.expect("WHISPER", "Second"):GetText() == "")
    c.e.FCF_MinimizeFrame(frame)
    c.chat.OpenChat(nil)
    c.expect("GUILD", nil)
end)

print(count .. " whisper scenarios passed")
