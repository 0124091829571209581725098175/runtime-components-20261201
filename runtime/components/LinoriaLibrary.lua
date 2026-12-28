local InputService = game:GetService('UserInputService')
local TextService = game:GetService('TextService')
local CoreGui = game:GetService('CoreGui')
local Teams = game:GetService('Teams')
local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService')
local RenderStepped = RunService.RenderStepped
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    assert(RunService:IsClient(), 'LinoriaLibrary requires a Roblox client')
    local playerChanged = Players:GetPropertyChangedSignal('LocalPlayer')
    while not Players.LocalPlayer do
        playerChanged:Wait()
    end
    LocalPlayer = Players.LocalPlayer
end
local Mouse = LocalPlayer:GetMouse()

local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end

local ScreenGui = Instance.new('ScreenGui')
ProtectGui(ScreenGui)

ScreenGui.Name = 'LinoriaLibrary'
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.DisplayOrder = 1

for _, Old in next, CoreGui:GetChildren() do
    if Old ~= ScreenGui and Old:IsA('ScreenGui') and (Old.Name == 'LinoriaLibrary' or Old.Name == 'LinoriaNotifications') then
        pcall(function()
            Old:Destroy()
        end)
    end
end

ScreenGui.Parent = CoreGui

local Toggles = {}
local Options = {}

getgenv().Toggles = Toggles
getgenv().Options = Options

local Library: { [string]: any } = {
    Registry = {},
    RegistryMap = {},
    HudRegistry = {},
    FontColor = Color3.fromRGB(238, 238, 241),
    MainColor = Color3.fromRGB(26, 26, 26),
    BackgroundColor = Color3.fromRGB(21, 21, 21),
    AccentColor = Color3.fromRGB(67, 133, 255),
    OutlineColor = Color3.fromRGB(45, 45, 45),
    RiskColor = Color3.fromRGB(255, 50, 50),
    Black = Color3.new(0, 0, 0),
    Font = Enum.Font.Ubuntu,
    OpenedFrames = {},
    DependencyBoxes = {},
    Signals = {},
    ScreenGui = ScreenGui,
    Toggles = Toggles,
    Options = Options,
}
Library.PhowgRevision = 123
Library.RuntimeRevision = 1
Library.TooltipsEnabled = false
Library.RiskDescriptions = {}
Library.UIFontSize = 12
Library.BaseTextSizes = setmetatable({}, { __mode = 'k' })
Library.WorkspaceEnabled = true
Library.ClassicEnabled = true
Library.ReferenceStyle = true
Library.KeybindShowInactive = false
Library.ChromaPickers = {}
Library.ChromaSet = {}
Library.ChromaConn = nil
Library.Groupboxes = {}
Library.PlayerTabCreated = false
Library.PlayerRows = {}
function Library:GetDropdownFallback(Dropdown)
    local Default = Dropdown.Fallback
    if Dropdown.Multi or Default == nil then
        return nil
    end
    return table.find(Dropdown.Values, Default) and Default or Dropdown.Values[1]
end

function Library:EnsureChromaConnection()
    if Library.ChromaConn then
        return
    end
    Library.ChromaConn = RenderStepped:Connect(function()
        if Library.ReducedMotion then
            return
        end
        local t = tick()
        for picker, _ in next, Library.ChromaSet do
            if picker.RgbEnabled then
                local s = picker.ChromaSpeed or 1
                picker.Hue = (t * (0.1166667 * s)) % 1
                picker.Sat = 1
                picker.Vib = 1
                picker:Display()
            end
        end
    end)
    table.insert(Library.Signals, Library.ChromaConn)
end
function Library:SetChromaEnabled(picker, enabled)
    if enabled and not picker.RgbEnabled then
        picker.OriginalHue = picker.Hue
        picker.OriginalSat = picker.Sat
        picker.OriginalVib = picker.Vib
        picker.OriginalValue = picker.Value
        picker.OriginalTransparency = picker.Transparency
    end
    picker.RgbEnabled = enabled
    if enabled then
        Library.ChromaSet[picker] = true
        Library:EnsureChromaConnection()
    else
        Library.ChromaSet[picker] = nil
        if picker.OriginalHue ~= nil then
            picker.Hue = picker.OriginalHue
            picker.Sat = picker.OriginalSat
            picker.Vib = picker.OriginalVib
            picker.Transparency = picker.OriginalTransparency or 0
            picker:Display()
            picker.OriginalHue = nil
            picker.OriginalSat = nil
            picker.OriginalVib = nil
            picker.OriginalValue = nil
        end
    end
    if picker.UpdateChromaBtn then
        picker.UpdateChromaBtn()
    end
    if picker.Groupbox then
        Library:RefreshGroupChroma(picker.Groupbox)
    end
end
function Library:SetGroupChroma(groupbox, enabled)
    if not groupbox or not groupbox.ColorPickers then
        return
    end
    for _, p in ipairs(groupbox.ColorPickers) do
        Library:SetChromaEnabled(p, enabled)
    end
    Library:UpdateGroupChromaDisplay(groupbox, enabled)
end
function Library:RefreshGroupChroma(groupbox)
    local enabled = groupbox.ColorPickers and #groupbox.ColorPickers > 0 or false
    for _, picker in ipairs(groupbox.ColorPickers or {}) do
        if not picker.RgbEnabled then
            enabled = false
            break
        end
    end
    Library:UpdateGroupChromaDisplay(groupbox, enabled)
end
function Library:UpdateGroupChromaDisplay(groupbox, enabled)
    if groupbox.ChromaBtn then
        groupbox.ChromaOn = enabled
        local inner = groupbox.ChromaBtnInner
        local label = groupbox.ChromaBtnLabel
        if enabled then
            inner.BackgroundColor3 = Library.AccentColor
            inner.BorderColor3 = Library.AccentColorDark
            Library.RegistryMap[inner].Properties.BackgroundColor3 = 'AccentColor'
            Library.RegistryMap[inner].Properties.BorderColor3 = 'AccentColorDark'
            label.TextColor3 = Color3.new(1, 1, 1)
            if Library.RegistryMap[label] then
                Library.RegistryMap[label].Properties.TextColor3 = Color3.new(1, 1, 1)
            end
        else
            inner.BackgroundColor3 = Library.MainColor
            inner.BorderColor3 = Library.OutlineColor
            Library.RegistryMap[inner].Properties.BackgroundColor3 = 'MainColor'
            Library.RegistryMap[inner].Properties.BorderColor3 = 'OutlineColor'
            label.TextColor3 = Library.FontColor
            if Library.RegistryMap[label] then
                Library.RegistryMap[label].Properties.TextColor3 = 'FontColor'
            end
        end
    end
end

do
    local started = os.clock()
    local meta = getmetatable(Library) or {}
    local previous = meta.__index
    meta.__index = function(object, key)
        if key == 'CurrentRainbowHue' then return ((os.clock() - started) * 0.15) % 1 end
        if key == 'CurrentRainbowColor' then return Color3.fromHSV(((os.clock() - started) * 0.15) % 1, 0.8, 1) end
        if type(previous) == 'function' then return previous(object, key) end
        return previous and previous[key]
    end
    setmetatable(Library, meta)
end

local function GetPlayersString()
    local PlayerList = Players:GetPlayers()

    for i = 1, #PlayerList do
        PlayerList[i] = PlayerList[i].Name
    end

    table.sort(PlayerList, function(str1, str2)
        return str1 < str2
    end)

    return PlayerList
end

local function player_dropdown_text(value)
    local player = Players:FindFirstChild(tostring(value))
    return player and (player.DisplayName .. ' @' .. player.Name) or tostring(value)
end

local function GetTeamsString()
    local TeamList = Teams:GetTeams()

    for i = 1, #TeamList do
        TeamList[i] = TeamList[i].Name
    end

    table.sort(TeamList, function(str1, str2)
        return str1 < str2
    end)

    return TeamList
end

function Library:QueueUIWork(key, callback, slot)
    if self.Unloaded then
        return
    end
    slot = slot or 'default'
    local queue = self.UIWork
    if not queue then
        queue = { Items = {}, Keys = {}, Head = 1, Tail = 0 }
        self.UIWork = queue
    end
    local slots = queue.Keys[key]
    if not slots then
        slots = {}
        queue.Keys[key] = slots
    end
    if slots[slot] then
        slots[slot].Callback = callback
        slots[slot].Revision += 1
        return
    end
    local item = { Key = key, Slot = slot, Callback = callback, Revision = 1 }
    slots[slot] = item
    queue.Tail += 1
    queue.Items[queue.Tail] = item
    if queue.Worker then
        return
    end
    queue.Worker = task.defer(function()
        while queue.Head <= queue.Tail and not self.Unloaded do
            task.wait()
            local started, count = os.clock(), 0
            while queue.Head <= queue.Tail and count < 4 and os.clock() - started < 0.002 and not self.Unloaded do
                local entry = queue.Items[queue.Head]
                queue.Items[queue.Head] = nil
                queue.Head += 1
                local fields = queue.Keys[entry.Key]
                count += 1
                local callback = entry.Callback
                local revision = entry.Revision
                entry.Running = true
                local ok, problem = pcall(callback)
                entry.Running = false
                if not ok and not self.Unloaded then
                    warn('[phowg] interface work: ' .. tostring(problem))
                end
                if self.Unloaded then
                    break
                end
                if entry.Revision ~= revision then
                    queue.Tail += 1
                    queue.Items[queue.Tail] = entry
                elseif fields then
                    fields[entry.Slot] = nil
                    if not next(fields) then
                        queue.Keys[entry.Key] = nil
                    end
                end
            end
        end
        table.clear(queue.Items)
        table.clear(queue.Keys)
        queue.Head, queue.Tail, queue.Worker = 1, 0, nil
    end)
end
function Library:RunCallback(callback, ...)
    if not callback then
        return true
    end
    local result = table.pack(pcall(callback, ...))
    if not result[1] then
        local problem = tostring(result[2])
        if self.CallbackErrorSink then
            self.CallbackErrorSink(problem)
        end
        return false, problem
    end
    return true, table.unpack(result, 2, result.n)
end
function Library:SortGroupboxControls()
    local rank = { toggle = 1, other = 2, slider = 3 }
    local groups, seen = {}, {}
    local function addGroup(group)
        if group and not seen[group] then
            seen[group] = true
            groups[#groups + 1] = group
        end
    end
    for _, group in ipairs(self.Groupboxes or {}) do addGroup(group) end
    for _, group in ipairs(self.DependencyBoxes or {}) do
        addGroup(group.ParentGroupbox)
        addGroup(group)
    end
    for _, groupbox in ipairs(groups) do
        local container = groupbox.Container
        if container and container.Parent then
            local items, order, lastClass = {}, 0, 'other'
            for index, child in ipairs(container:GetChildren()) do
                if child:IsA('GuiObject') then
                    local class = child:GetAttribute('SortClass')
                    if class then
                        lastClass = class
                    elseif child.Name == 'ControlSpacer' then
                        class = lastClass
                    else
                        class, lastClass = 'other', 'other'
                    end
                    order += 1
                    items[#items + 1] = { Object = child, Rank = rank[class] or 2, Order = order }
                end
            end
            local attached, dependent = {}, {}
            for _, item in ipairs(items) do
                local box = self.DependencyHolders and self.DependencyHolders[item.Object]
                local control = box and box.Dependencies and box.Dependencies[1] and box.Dependencies[1][1]
                local anchor = control and (control.WorkspaceRow or control.TextLabel or control.Outer)
                while anchor and anchor.Parent ~= container do anchor = anchor.Parent end
                if anchor and anchor ~= item.Object then
                    attached[anchor] = attached[anchor] or {}
                    table.insert(attached[anchor], item)
                    dependent[item.Object] = true
                end
            end
            table.sort(items, function(a, b)
                return a.Rank == b.Rank and a.Order < b.Order or a.Rank < b.Rank
            end)
            local position, placed = 0, {}
            local function place(item)
                if placed[item.Object] then return end
                placed[item.Object] = true
                position += 1
                item.Object.LayoutOrder = position
                if item.Rank == rank.toggle and item.Object.Name == 'ControlSpacer' then
                    item.Object.Size = UDim2.new(1, 0, 0, 1)
                end
                for _, child in ipairs(attached[item.Object] or {}) do place(child) end
            end
            for _, item in ipairs(items) do
                if not dependent[item.Object] then place(item) end
            end
            for _, item in ipairs(items) do place(item) end
            groupbox:Resize()
        end
    end
end
function Library:FlushDeferredLayouts(immediate)
    local pending = self.PendingLayouts
    self.PendingLayouts = nil
    for owner in pairs(pending or {}) do
        local function resize()
            if owner.Container and not owner.Container.Parent then
                return
            end
            owner.LayoutFlushing = true
            local ok, problem = pcall(owner.Resize, owner)
            owner.LayoutFlushing = false
            if not ok then
                error(problem)
            end
        end
        if immediate then
            local ok, problem = pcall(resize)
            if not ok then
                warn('[phowg] config layout: ' .. tostring(problem))
            end
        else
            self:QueueUIWork(owner, resize, 'layout')
        end
    end
end
function Library:RefreshVisiblePlayerDropdowns()
    local dirty = false
    for control, frame in pairs(self.PlayerDropdowns or {}) do
        if control.ListDirty and control.BuildList then
            dirty = true
            if frame.Parent and self.IsControlVisible and self:IsControlVisible(frame) and control.BuildList then
                self:QueueUIWork(control, function()
                    if frame.Parent and self:IsControlVisible(frame) then
                        control:BuildList()
                    end
                end, 'roster')
            end
        end
    end
    if dirty and self.MainVisible and not self.ConfigLoading and not self.PlayerListTimer and not self.Unloaded then
        self.PlayerListTimer = task.delay(0.2, function()
            self.PlayerListTimer = nil
            if not self.Unloaded and self.MainVisible then
                self:RefreshVisiblePlayerDropdowns()
            end
        end)
    end
end
function Library:SafeCallback(f, ...)
    if not f then
        return
    end

    if not Library.NotifyOnError then
        return f(...)
    end

    local success, event = self:RunCallback(f, ...)

    if not success then
        local _, i = event:find(':%d+: ')

        if not i then
            return Library:Notify(event)
        end

        return Library:Notify(event:sub(i + 1), 3)
    end
    return nil
end

Library.SettingsBoxes = setmetatable({}, { __mode = 'k' })
Library.DependencyHolders = setmetatable({}, { __mode = 'k' })
Library.SettingsLayers = setmetatable({}, { __mode = 'k' })
Library.PopupAnchors = setmetatable({}, { __mode = 'k' })
function Library:GetSettingsBox(frame)
    while frame do
        local box = self.SettingsBoxes[frame]
        if box then
            return box
        end
        frame = frame.Parent
    end
    return nil
end
function Library:GetSettingsLayer(frame)
    while frame do
        local layer = self.SettingsLayers[frame]
        if layer then
            return layer
        end
        frame = frame.Parent
    end
    return 0
end
function Library:IsPopupAncestor(frame, box)
    if typeof(box) == 'Instance' then
        return frame == box
    end
    while box do
        if box.Frame == frame then
            return true
        end
        box = box.ParentSettings
    end
    return false
end
function Library:ClosePopups(except)
    for frame in pairs(table.clone(self.OpenedFrames)) do
        if not self:IsPopupAncestor(frame, except) then
            local closer = self.PopupClosers and self.PopupClosers[frame]
            if closer then
                closer()
            elseif frame.Parent then
                frame.Visible = false
            end
            self.OpenedFrames[frame] = nil
        end
    end
end
table.insert(
    Library.Signals,
    InputService.InputBegan:Connect(function(input)
        if Library.ConfirmBlocker then return end
        if input.KeyCode == Enum.KeyCode.Escape then
            Library:ClosePopups()
            return
        end
        if not Library:IsClickInput(input, true) or not next(Library.OpenedFrames) then
            return
        end
        local point = input.Position
        for frame in pairs(Library.OpenedFrames) do
            local position, size = frame.AbsolutePosition, frame.AbsoluteSize
            if
                point.X >= position.X
                and point.X <= position.X + size.X
                and point.Y >= position.Y
                and point.Y <= position.Y + size.Y
            then
                return
            end
            local box = Library.SettingsBoxes[frame]
            if box then
                position, size = box.Button.AbsolutePosition, box.Button.AbsoluteSize
                if
                    point.X >= position.X
                    and point.X <= position.X + size.X
                    and point.Y >= position.Y
                    and point.Y <= position.Y + size.Y
                then
                    return
                end
            elseif Library.PopupAnchors[frame] then
                position, size = Library.PopupAnchors[frame].AbsolutePosition, Library.PopupAnchors[frame].AbsoluteSize
                if
                    point.X >= position.X
                    and point.X <= position.X + size.X
                    and point.Y >= position.Y
                    and point.Y <= position.Y + size.Y
                then
                    return
                end
            end
        end
        Library:ClosePopups()
    end)
)
Library.ControlRegistry = {}
function Library:RegisterControl(index, control, owner, label, row)
    self.ControlSequence = (self.ControlSequence or 0) + 1
    control.RegistrationSequence = self.ControlSequence
    local group = owner and (owner.ControlGroup or owner)
    control.ControlGroup = group
    local tab = group and group.RootTab
    local category = tab and tostring(tab.Name):lower() or 'other'
    if category == 'character' then
        category = 'movement'
    elseif category == 'world' then
        category = 'visuals'
    elseif category == 'ui settings' then
        category = 'interface'
    elseif ({ ['player esp'] = true, ['target & hud'] = true, ['world fx'] = true, ['on hit'] = true, ['local visuals'] = true, ['world extras'] = true })[category] then
        category = 'visuals'
    elseif category ~= 'visuals' and category ~= 'protection' then
        category = 'other'
    end
    local workspaceRow = self.FormatWorkspaceControl and self:FormatWorkspaceControl(control, owner, label, row)
    row = workspaceRow or row
    if owner then
        local previous = owner.PendingSlider
        owner.PendingSlider = nil
        if control.Type == 'Slider' and control.WorkspaceRow then
            if previous and previous.WorkspaceRow and previous.WorkspaceRow.Parent == control.WorkspaceRow.Parent then
                self:PairSliderRows(previous, control)
            else
                owner.PendingSlider = control
            end
        end
    end
    self.ControlRegistry[index] = {
        Index = index,
        Control = control,
        Label = tostring(label or index):lower(),
        Group = group,
        Tab = tab,
        Category = category,
        Row = row or control.TextLabel or control.Label or control.Container,
        Settings = self:GetSettingsBox(owner and owner.Container),
    }
    control.ControlIndex = index
    if self.SaveManager and self.SaveManager.ObserveControl then
        self.SaveManager:ObserveControl(index, control)
    end
end
function Library:JumpToControl(index)
    local entry = self.ControlRegistry[index]
    if not entry then
        return false
    end
    if entry.Tab and entry.Tab.ShowTab then
        entry.Tab:ShowTab()
    end
    if entry.ItemPage and self.WorkspaceWindow.SelectItemWorkspace then
        self.WorkspaceWindow:SelectItemWorkspace(entry.ItemPage)
    end
    if entry.Group and entry.Group.Show then
        entry.Group:Show()
    end
    local chain, settings = {}, entry.Settings
    while settings do
        chain[#chain + 1] = settings
        settings = settings.ParentSettings
    end
    for i = #chain, 1, -1 do
        chain[i]:Open()
    end
    local row = entry.Row
    if typeof(row) ~= 'Instance' or not row.Parent then
        return false
    end
    local ancestor, hidden = row.Parent, nil
    while ancestor do
        if self.DependencyHolders[ancestor] and not ancestor.Visible then
            hidden = self.DependencyHolders[ancestor]
        end
        ancestor = ancestor.Parent
    end
    if hidden then
        for _, dependency in ipairs(hidden.Dependencies) do
            local control, value = dependency[1], dependency[2]
            if control.Type == 'Toggle' and control.Value ~= value and control.TextLabel then
                row = control.TextLabel
                self:Notify('This setting is hidden by "' .. row.Text .. '".', 3)
                break
            end
        end
    end
    local parent = row.Parent
    while parent do
        if parent:IsA('ScrollingFrame') then
            parent.CanvasPosition = Vector2.new(
                parent.CanvasPosition.X,
                math.max(
                    0,
                    parent.CanvasPosition.Y
                        + (row.AbsolutePosition.Y - parent.AbsolutePosition.Y) / math.max(self.UIScale or 1, 0.01)
                        - 20
                )
            )
            break
        end
        parent = parent.Parent
    end
    local highlight = self:Create('Frame', {
        Name = 'SearchHighlight',
        Parent = row,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = self.AccentColor,
        BackgroundTransparency = 0.8,
        BorderSizePixel = 0,
        ZIndex = 20,
        Active = false,
    })
    task.delay(0.5, function()
        if not highlight.Parent then
            return
        end
        self:AnimateControl(highlight, { BackgroundTransparency = 1 })
        task.delay(0.2, function()
            if highlight.Parent then
                highlight:Destroy()
            end
        end)
    end)
    return true
end
function Library:AttemptSave(index, control)
    if Library.SuppressSave then
        return
    end
    Library.ConfigDirty = true
    if self.SaveManager and self.SaveManager.OnControlChanged then
        self.SaveManager:OnControlChanged(index, control)
    end
end

function Library:Create(Class, Properties)
    local _Instance = Class

    if type(Class) == 'string' then
        _Instance = Instance.new(Class)
    end

    local layer = Properties.SettingsLayer or self:GetSettingsLayer(Properties.Parent)
    if Properties.PopupAnchor then
        local anchorLayer = self:GetSettingsLayer(Properties.PopupAnchor)
        if anchorLayer > 0 then
            layer = anchorLayer + 50
        end
        self.PopupAnchors[_Instance] = Properties.PopupAnchor
    end
    if layer > 0 then
        self.SettingsLayers[_Instance] = layer
    end
    for Property, Value in next, Properties do
        if Property == 'SettingsLayer' or Property == 'PopupAnchor' then
        elseif Property == 'ZIndex' and layer > 0 then
            _Instance.ZIndex = Value >= layer and Value or Value + layer
        else
            if Property == 'CornerRadius' then
                Value = UDim.new(0, 0)
            end
            _Instance[Property] = Value
        end
    end
    if _Instance:IsA('UICorner') then
        _Instance.CornerRadius = UDim.new(0, 0)
    end
    if layer > 0 and not Properties.ZIndex and _Instance:IsA('GuiObject') then
        _Instance.ZIndex = layer + 1
    end

    if _Instance:IsA('TextLabel') or _Instance:IsA('TextButton') or _Instance:IsA('TextBox') then
        local baseSize = self.BaseTextSizes[_Instance]
            or math.max(10, _Instance.TextSize <= 16 and math.min(12, _Instance.TextSize) or _Instance.TextSize)
        self.BaseTextSizes[_Instance] = baseSize
        _Instance.TextSize = math.clamp(baseSize + self.UIFontSize - 12, 10, 32)
        if Library.UIFontName == 'JetBrains Mono Nerd' then
            _Instance.Font = Enum.Font.RobotoMono
            if Library.NerdFontFace then
                pcall(function()
                    _Instance.FontFace = Library.NerdFontFace
                end)
            end
        else
            _Instance.Font = Library.Font
        end
    end
    return _Instance
end

function Library:ApplyTextStroke(instance)
    instance.TextStrokeTransparency = 1
end

Library.ControlTweens = {}
Library.ControlTweenGoals = {}
function Library:AnimateControl(Target, Properties, Duration, Delay)
    local Previous = Library.ControlTweens[Target]
    local Goal = Library.ControlTweenGoals[Target]
    if Previous and Goal and not Library.ReducedMotion then
        local SameGoal = true
        for Property, Value in pairs(Properties) do
            if Goal[Property] ~= Value then
                SameGoal = false
                break
            end
        end
        if SameGoal then
            for Property in pairs(Goal) do
                if Properties[Property] == nil then
                    SameGoal = false
                    break
                end
            end
        end
        if SameGoal then
            return
        end
    end
    if Previous then
        Previous:Cancel()
        Library.ControlTweens[Target] = nil
    end
    Library.ControlTweenGoals[Target] = nil
    local Changed = false
    for Property, Value in pairs(Properties) do
        if Target[Property] ~= Value then
            Changed = true
            break
        end
    end
    if not Changed then
        return
    end
    if Library.ReducedMotion then
        for Property, Value in pairs(Properties) do
            Target[Property] = Value
        end
        return
    end
    local Tween = TweenService:Create(
        Target,
        TweenInfo.new(Duration or 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, Delay or 0),
        Properties
    )
    Library.ControlTweens[Target] = Tween
    Library.ControlTweenGoals[Target] = table.clone(Properties)
    Tween.Completed:Once(function()
        if Library.ControlTweens[Target] == Tween then
            Library.ControlTweens[Target] = nil
            Library.ControlTweenGoals[Target] = nil
        end
    end)
    Tween:Play()
end
function Library:AnimateTabPage(page, button)
    if self.ReducedMotion or self.ConfigLoading or self.ControlsReady == false or not self.MainVisible then
        page.GroupTransparency = 0
        return
    end
    page.GroupTransparency = 0.18
    self:AnimateControl(page, { GroupTransparency = 0 }, 0.08)
    if button then
        local sweep = button:FindFirstChild('TabSweep')
        if not sweep then
            sweep = self:Create('UIGradient', {
                Name = 'TabSweep',
                Parent = button,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(185, 185, 185)),
                    ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 185, 185)),
                }),
            })
        end
        sweep.Offset = Vector2.new(-1, 0)
        self:AnimateControl(sweep, { Offset = Vector2.new(1, 0) }, 0.2)
    end
end
Library.HoverBindings = setmetatable({}, { __mode = 'k' })
function Library:OnHover(Region, Enter, Leave)
    local Binding = self.HoverBindings[Region]
    if not Binding then
        Binding = { Enter = {}, Leave = {} }
        self.HoverBindings[Region] = Binding
        Binding.EnterConnection = self:GiveSignal(Region.MouseEnter:Connect(function()
            for _, Callback in ipairs(Binding.Enter) do
                local Ok, Problem = pcall(Callback)
                if not Ok then warn(Problem) end
            end
        end))
        Binding.LeaveConnection = self:GiveSignal(Region.MouseLeave:Connect(function()
            for _, Callback in ipairs(Binding.Leave) do
                local Ok, Problem = pcall(Callback)
                if not Ok then warn(Problem) end
            end
        end))
    end
    if Enter then table.insert(Binding.Enter, Enter) end
    if Leave then table.insert(Binding.Leave, Leave) end
end
Library.ControlFocusBindings = setmetatable({}, { __mode = 'k' })
Library.FocusedControls = {}
function Library:SetControlFocus(Box)
    self.FocusedTextBox = Box
    local NextControls = {}
    local Current = Box
    while Current do
        local Callback = self.ControlFocusBindings[Current]
        if Callback then NextControls[Current] = Callback end
        Current = Current.Parent
    end
    for Control, Callback in pairs(self.FocusedControls) do
        if not NextControls[Control] then Callback(false) end
    end
    for Control, Callback in pairs(NextControls) do
        if not self.FocusedControls[Control] then Callback(true) end
    end
    self.FocusedControls = NextControls
end
function Library:StyleControl(Outer, Inner, Radius, Region)
    if self.InternalSettingsHost and Outer:IsDescendantOf(self.InternalSettingsHost) then return end
    if Inner:FindFirstChild('ControlStroke') then
        return
    end
    Outer.BorderSizePixel = 0
    Inner.BorderSizePixel = 0
    if Outer ~= Inner then
        Outer.BackgroundTransparency = 1
    end
    if Outer ~= Inner and not Region then
        Library:Create('UIStroke', {
            Name = 'ControlEdge',
            Color = Library.Black,
            Thickness = 2,
            Transparency = 0.2,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Parent = Outer,
        })
    end
    local Stroke = Library:Create('UIStroke', {
        Name = 'ControlStroke',
        Color = Inner.BorderColor3,
        Thickness = 1,
        Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = Inner,
    })
    if Library.ReferenceStyle and Inner.BackgroundTransparency < 1 and Inner.ClassName ~= 'CanvasGroup' then
        Library:Create('UIGradient', {
            Name = 'ReferenceShading',
            Rotation = 90,
            Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 210, 210)),
            Parent = Inner,
        })
    end
    local Hovered, Focused = false, false
    local function CurrentColor()
        local IdleColor = Inner.BorderColor3 == Library.Black and Library.OutlineColor or Inner.BorderColor3
        return (Hovered or Focused or Outer.BorderColor3 == Library.AccentColor) and Library.AccentColor or IdleColor
    end
    Library:AddToRegistry(Stroke, { Color = CurrentColor })
    local function UpdateColor()
        Stroke.Color = CurrentColor()
    end
    Inner:GetPropertyChangedSignal('BorderColor3'):Connect(UpdateColor)
    if Outer ~= Inner then
        Outer:GetPropertyChangedSignal('BorderColor3'):Connect(UpdateColor)
    end
    local HitRegion = Region or Outer
    Library:OnHover(HitRegion, function()
        Hovered = true
        UpdateColor()
    end, function()
        Hovered = false
        UpdateColor()
    end)
    Library.ControlFocusBindings[Inner] = function(Value)
        Focused = Value
        UpdateColor()
    end
    if not Library.ControlFocusConnected then
        Library.ControlFocusConnected = true
        Library:GiveSignal(InputService.TextBoxFocused:Connect(function(Box)
            Library:SetControlFocus(Box)
        end))
        Library:GiveSignal(InputService.TextBoxFocusReleased:Connect(function(Box)
            if Library.FocusedTextBox == Box then Library:SetControlFocus(nil) end
        end))
    end
    UpdateColor()
    return Stroke
end
function Library:GetReadableText(Background)
    local function linear(value)
        return value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    local luminance = 0.2126 * linear(Background.R) + 0.7152 * linear(Background.G) + 0.0722 * linear(Background.B)
    return (luminance + 0.05) / 0.05 >= 1.05 / (luminance + 0.05) and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end
function Library:BindChoiceStyle(Button, Label, Marker, IsSelected, Dangerous)
    local hovered, initialized = false, false
    local function selectionColor()
        return Dangerous and self.RiskColor or self.AccentColor
    end
    local function background()
        if IsSelected() then
            return selectionColor()
        end
        return hovered and self.MainColor:Lerp(self.FontColor, 0.09) or self.MainColor
    end
    local function foreground()
        if IsSelected() then
            return self:GetReadableText(selectionColor())
        end
        return Dangerous and self.RiskColor or self.FontColor
    end
    local function update(animate)
        Marker.Visible = not not IsSelected()
        if animate and initialized then
            self:AnimateControl(Button, { BackgroundColor3 = background() })
            self:AnimateControl(Label, { TextColor3 = foreground() })
        else
            Button.BackgroundColor3, Label.TextColor3 = background(), foreground()
        end
        Marker.BackgroundColor3 = foreground()
        initialized = true
    end
    self.RegistryMap[Button].Properties.BackgroundColor3 = background
    self.RegistryMap[Label].Properties.TextColor3 = foreground
    self.RegistryMap[Marker].Properties.BackgroundColor3 = foreground
    Label.Position, Label.Size = UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0)
    Marker.Position, Marker.Size = UDim2.fromOffset(3, 4), UDim2.new(0, 2, 1, -8)
    self:OnHover(Button, function()
        hovered = true
        update(true)
    end, function()
        hovered = false
        update(true)
    end)
    Button.Destroying:Connect(function()
        for _, object in ipairs({ Button, Label }) do
            local tween = self.ControlTweens[object]
            if tween then
                tween:Cancel()
            end
            self.ControlTweens[object], self.ControlTweenGoals[object] = nil, nil
        end
    end)
    return function()
        update(true)
    end
end
function Library:StyleActionButton(Outer, Inner, Label)
    local hovered, pressed = false, false
    for _, object in ipairs({ Outer, Inner }) do
        if not object:FindFirstChildOfClass('UICorner') then
            self:Create('UICorner', { CornerRadius = UDim.new(0, 0), Parent = object })
        end
    end
    local accent = self:Create('Frame', {
        Name = 'ActionAccent', BackgroundColor3 = self.AccentColor, BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.new(0, 7, 1, -2), Size = UDim2.new(1, -14, 0, 1),
        ZIndex = Inner.ZIndex + 1, Parent = Inner,
    })
    self:AddToRegistry(accent, { BackgroundColor3 = 'AccentColor' })
    local function color()
        local base = self.MainColor:Lerp(self.FontColor, 0.045)
        return base:Lerp(self.AccentColor, pressed and 0.24 or hovered and 0.12 or 0)
    end
    local position = Label and Label.Position
    local function update()
        self:AnimateControl(Inner, { BackgroundColor3 = color() })
        self:AnimateControl(accent, { BackgroundTransparency = pressed and 0 or hovered and 0.4 or 1 })
        if Label then
            self:AnimateControl(Label, { Position = position + UDim2.fromOffset(0, pressed and 1 or 0) })
        end
    end
    self.RegistryMap[Inner].Properties.BackgroundColor3 = color
    Inner.BackgroundColor3 = color()
    self:OnHover(Outer, function()
        hovered = true
        update()
    end, function()
        hovered, pressed = false, false
        update()
    end)
    Outer.InputBegan:Connect(function(input)
        if self:IsClickInput(input) then pressed = true; update() end
    end)
    Outer.InputEnded:Connect(function(input)
        if self:IsClickInput(input, true) then pressed = false; update() end
    end)
    Outer.Destroying:Connect(function()
        for _, object in ipairs({ Inner, accent, Label }) do
            local tween = self.ControlTweens[object]
            if tween then tween:Cancel() end
            self.ControlTweens[object], self.ControlTweenGoals[object] = nil, nil
        end
    end)
end
function Library:CreateSelectionMarker(Holder)
    local Marker = Library:Create('Frame', {
        Name = 'SelectionMarker',
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 1, 0, 4),
        Size = UDim2.new(0, 2, 1, -8),
        Visible = false,
        ZIndex = Holder.ZIndex + 2,
        Parent = Holder,
    })
    Library:Create('UICorner', { CornerRadius = UDim.new(0, 0), Parent = Marker })
    Library:AddToRegistry(Marker, { BackgroundColor3 = 'AccentColor' })
    return Marker
end
function Library:StopSliderDrag(save)
    local drag = self.ActiveSliderDrag
    self.ActiveSliderDrag = nil
    if drag and drag.Pending ~= nil and not self.Unloaded then
        if save and drag.Pending ~= drag.Control.Value then
            drag.Control:SetValue(drag.Pending)
        else
            drag.Control:Display()
        end
    end
    if drag and save and drag.Changed then
        self:AttemptSave(drag.Control.ControlIndex, drag.Control)
    end
end
function Library:UpdateSliderDrag(input)
    local drag = self.ActiveSliderDrag
    if not drag then
        return
    end
    if self.Unloaded or not self.MainVisible or not drag.Track.Parent then
        self:StopSliderDrag(false)
        return
    end
    if drag.Input.UserInputType == Enum.UserInputType.Touch and input ~= drag.Input then
        return
    end
    local x = input.Position and input.Position.X or Mouse.X
    if math.abs(x - drag.StartX) > 3 then
        drag.Control.LastNumericClick = nil
        drag.DeferUntilMoved = false
    end
    if drag.DeferUntilMoved then
        return
    end
    local track = drag.Track
    local width = math.max(1, track.AbsoluteSize.X)
    local value
    if drag.Precision then
        value = drag.StartValue + (x - drag.StartX) / width * (drag.Control.Max - drag.Control.Min) * 0.1
        value = tonumber(string.format('%.' .. math.clamp(drag.Control.Rounding or 0, 0, 10) .. 'f', value))
        value = math.clamp(value, drag.Control.Min, drag.Control.Max)
    else
        value = drag.Control:GetValueFromXOffset(math.clamp(x - track.AbsolutePosition.X, 0, width))
        local step = drag.Control.DragStep or drag.Control.Step
        if type(step) == 'number' and step > 0 then
            value = math.clamp(math.round(value / step) * step, drag.Control.Min, drag.Control.Max)
        end
    end
    if drag.Control.ApplyOnRelease then
        -- Only the shown number follows the mouse. StopSliderDrag applies it.
        local control, current = drag.Control, drag.Control.Value
        if value ~= (drag.Pending == nil and current or drag.Pending) then
            drag.Changed, drag.Pending = true, value
            control.Value = value
            control:Display()
            control.Value = current
        end
        return
    end
    if value ~= drag.Control.Value then
        drag.Changed = true
        drag.Control:SetValue(value)
    end
end
function Library:BindSliderEditor(control, entry)
    control.NumericEntry, control.NumericRestingZ = entry, entry.ZIndex
    entry.TextEditable, entry.Active = false, false
    entry.Focused:Connect(function()
        if not control.NumericEditing then
            entry:ReleaseFocus()
            return
        end
        self.FocusedSlider = control
    end)
    entry.FocusLost:Connect(function()
        control.NumericEditing, control.LastNumericClick = nil, nil
        entry.TextEditable, entry.Active, entry.ZIndex = false, false, control.NumericRestingZ
        if self.FocusedSlider == control then
            self.FocusedSlider = nil
        end
    end)
end
function Library:BeginSliderEdit(control)
    local entry = control.NumericEntry
    if not entry or not entry.Parent or self.Unloaded then
        return
    end
    self:StopSliderDrag(true)
    control.NumericEditing, control.LastNumericClick = true, nil
    entry.TextEditable, entry.Active = true, true
    entry.ZIndex = math.max(control.NumericRestingZ, control.HitArea.ZIndex) + 1
    entry.Text = tostring(control.Value)
    task.defer(function()
        if control.NumericEditing and entry.Parent and not self.Unloaded and self.MainVisible then
            entry:CaptureFocus()
        end
    end)
end
-- Every control row carries its own margin, so one gap between rows keeps spacing even.
Library.RowGap = 2
function Library:MeasureRows(container)
    local height, count = 0, 0
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA('GuiObject') and child.Visible then
            height += child.Size.Y.Offset
            count += 1
        end
    end
    return height + math.max(0, count - 1) * self.RowGap
end
function Library:InsetRow(outer)
    if not self.ClassicEnabled then
        return
    end
    local edge = outer:FindFirstChild('ControlEdge')
    if edge then edge:Destroy() end
    self:Create('UIPadding', {
        Name = 'RowInset',
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 2),
        PaddingLeft = UDim.new(0, 1),
        PaddingRight = UDim.new(0, 1),
        Parent = outer,
    })
end
function Library:PairSliderRows(first, second)
    if first.SliderPair or not first.WorkspaceRow or not second.WorkspaceRow then
        return second
    end
    local left, right = first.WorkspaceRow, second.WorkspaceRow
    local container, owner = left.Parent, first.Groupbox
    if not container or right.Parent ~= container then
        return second
    end
    local ordered, lastOrder = {}, 0
    local children = container:GetChildren()
    for _, child in ipairs(children) do
        if child:IsA('GuiObject') then
            lastOrder = math.max(lastOrder, child.LayoutOrder)
        end
    end
    for index, child in ipairs(children) do
        if child:IsA('GuiObject') then
            local order = child.LayoutOrder == 0 and lastOrder + index or child.LayoutOrder
            ordered[#ordered + 1] = { Object = child, Index = index, Order = order }
        end
    end
    table.sort(ordered, function(a, b)
        return a.Order == b.Order and a.Index < b.Index or a.Order < b.Order
    end)
    for index, item in ipairs(ordered) do
        item.Object.LayoutOrder = index
    end
    local leftIndex, rightIndex
    for index, item in ipairs(ordered) do
        if item.Object == left then leftIndex = index end
        if item.Object == right then rightIndex = index end
    end
    if leftIndex and rightIndex and leftIndex < rightIndex then
        for index = leftIndex + 1, rightIndex - 1 do
            local spacer = ordered[index].Object
            if spacer.Name == 'ControlSpacer' and spacer.Size.Y.Offset <= 3 then spacer:Destroy() end
        end
        local kept = false
        for index = leftIndex - 1, 1, -1 do
            local spacer = ordered[index].Object
            if spacer.Name ~= 'ControlSpacer' or spacer.Size.Y.Offset > 3 then break end
            if kept then spacer:Destroy() else spacer.Size = UDim2.new(1, 0, 0, 2); kept = true end
        end
        kept = false
        for index = rightIndex + 1, #ordered do
            local spacer = ordered[index].Object
            if spacer.Name ~= 'ControlSpacer' or spacer.Size.Y.Offset > 3 then break end
            if kept then spacer:Destroy() else spacer.Size = UDim2.new(1, 0, 0, 2); kept = true end
        end
    end
    local pair = self:Create('Frame', {
        Name = 'SliderRow',
        Parent = container,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = left.LayoutOrder,
        ZIndex = left.ZIndex,
    })
    pair:SetAttribute('SortClass', first.Type == 'Slider' and 'slider' or 'other')
    first.SliderPair, second.SliderPair = pair, pair
    left.Parent, right.Parent = pair, pair
    left.Position, right.Position = UDim2.fromOffset(0, 0), UDim2.new(0.5, 4, 0, 0)
    left.Size, right.Size = UDim2.new(0.5, -4, 0, left.Size.Y.Offset), UDim2.new(0.5, -4, 0, right.Size.Y.Offset)
    for _, row in ipairs({ left, right }) do
        local reflow = self.WorkspaceRows and self.WorkspaceRows[row]
        if reflow then
            reflow()
        end
    end
    pair.Size = UDim2.new(1, 0, 0, math.max(left.Size.Y.Offset, right.Size.Y.Offset))
    if owner and owner.Resize then
        owner:Resize()
    end
    return second
end

function Library:BindSliderInput(control, track)
    control.Track = track
    local hit = self:Create('TextButton', {
        Name = 'SliderHitArea',
        Parent = track.Parent,
        BackgroundTransparency = 1,
        Text = '',
        AutoButtonColor = false,
        Active = true,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(track.Size.X.Scale, track.Size.X.Offset, 1, 0),
        ZIndex = 13,
    })
    control.HitArea = hit
    track:GetPropertyChangedSignal('Size'):Connect(function()
        hit.Size = UDim2.new(track.Size.X.Scale, track.Size.X.Offset, 1, 0)
    end)
    hit.InputBegan:Connect(function(input)
        if not self:IsClickInput(input) or self.Unloaded or self:MouseIsOverOpenedFrame(hit) then
            return
        end
        local point = input.Position or Vector2.new(Mouse.X, Mouse.Y)
        local entry = control.NumericEntry
        local overNumber = entry
            and point.X >= entry.AbsolutePosition.X
            and point.X <= entry.AbsolutePosition.X + entry.AbsoluteSize.X
            and point.Y >= entry.AbsolutePosition.Y
            and point.Y <= entry.AbsolutePosition.Y + entry.AbsoluteSize.Y
        local last = control.LastNumericClick
        if
            overNumber
            and last
            and last.Kind == input.UserInputType
            and os.clock() - last.At <= 0.3
            and math.abs(point.X - last.X) <= 6
            and math.abs(point.Y - last.Y) <= 6
        then
            self:BeginSliderEdit(control)
            return
        end
        control.LastNumericClick = overNumber
                and { At = os.clock(), X = point.X, Y = point.Y, Kind = input.UserInputType }
            or nil
        self:StopSliderDrag(true)
        local focused = InputService:GetFocusedTextBox()
        if focused then
            focused:ReleaseFocus()
        end
        local precision = InputService:IsKeyDown(Enum.KeyCode.LeftShift)
            or InputService:IsKeyDown(Enum.KeyCode.RightShift)
        self.ActiveSliderDrag = {
            Control = control,
            Track = track,
            Input = input,
            StartX = input.Position and input.Position.X or Mouse.X,
            StartValue = control.Value,
            Precision = precision,
            Changed = false,
            DeferUntilMoved = overNumber == true,
        }
        self:UpdateSliderDrag(input)
    end)
    if self.SliderInputBound then
        return
    end
    self.SliderInputBound = true
    self:GiveSignal(InputService.InputChanged:Connect(function(input)
        if
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            self:UpdateSliderDrag(input)
        end
    end))
    self:GiveSignal(InputService.InputEnded:Connect(function(input)
        local drag = self.ActiveSliderDrag
        if
            drag
            and (
                input == drag.Input
                or input.UserInputType == Enum.UserInputType.MouseButton1
                    and drag.Input.UserInputType == Enum.UserInputType.MouseButton1
            )
        then
            self:StopSliderDrag(true)
        end
    end))
    self:GiveSignal(InputService.InputBegan:Connect(function(input)
        local slider = self.FocusedSlider
        local entry = slider and slider.NumericEntry
        if not entry or not entry:IsFocused() or self.Unloaded then
            return
        end
        local key, direction = input.KeyCode, nil
        if key == Enum.KeyCode.Up then
            direction = 1
        elseif key == Enum.KeyCode.Down then
            direction = -1
        end
        if key == Enum.KeyCode.Escape then
            entry.Text = tostring(slider.Value)
            entry:ReleaseFocus()
            return
        end
        local value = tonumber(entry.Text) or slider.Value
        if direction then
            local multiplier = InputService:IsKeyDown(Enum.KeyCode.LeftShift)
                or InputService:IsKeyDown(Enum.KeyCode.RightShift)
            value = value + direction * (slider.Step or 10 ^ -(slider.Rounding or 0)) * (multiplier and 10 or 1)
        elseif key == Enum.KeyCode.Home then
            value = slider.Min
        elseif key == Enum.KeyCode.End then
            value = slider.Max
        else
            return
        end
        slider:SetValue(value)
        entry.Text = tostring(slider.Value)
        self:AttemptSave(slider.ControlIndex, slider)
    end))
end

function Library:StyleSlider(Outer, Inner, Fill)
    Library:StyleControl(Outer, Inner, 4)
    Fill.BorderSizePixel = 0
    Library:Create('UICorner', { CornerRadius = UDim.new(0, 0), Parent = Fill })
    Library:Create('UIGradient', {
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 180)),
        Rotation = 90,
        Parent = Fill,
    })
    local Handle = Library:Create('Frame', {
        Name = 'SliderHandle',
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = Library.ClassicEnabled and UDim2.fromOffset(0, 0) or UDim2.fromOffset(3, 9),
        BackgroundColor3 = Library.FontColor,
        BorderSizePixel = 0,
        BorderColor3 = Library.Black,
        ZIndex = Fill.ZIndex + 1,
        Parent = Fill,
    })
    if not Library.ClassicEnabled then
        Library:Create('UICorner', { CornerRadius = UDim.new(0, 0), Parent = Handle })
    end
    Library:AddToRegistry(Handle, { BackgroundColor3 = 'FontColor' })
end
function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create('TextLabel', {
        BackgroundTransparency = 1,
        Font = Library.Font,
        TextColor3 = Library.FontColor,
        TextSize = 12,
        TextStrokeTransparency = 0,
    })

    Library:ApplyTextStroke(_Instance)

    Library:AddToRegistry(_Instance, {
        TextColor3 = 'FontColor',
    }, IsHud)

    return Library:Create(_Instance, Properties)
end

Library.ClickInputs = {
    [Enum.UserInputType.MouseButton1] = true,
    [Enum.UserInputType.Touch] = true,
}

Library.ConsumedInputs = setmetatable({}, { __mode = 'k' })
function Library:ConsumeInput(Input)
    Library.ConsumedInputs[Input] = true
end
function Library:IsClickInput(Input, AllowConsumed)
    return not Library.ConfirmBlocker
        and Library.ClickInputs[Input.UserInputType] == true
        and (AllowConsumed or not Library.ConsumedInputs[Input])
end

function Library:TrackTouch(Input)
    local Touch = nil
    local EndConn = nil

    if Input.UserInputType == Enum.UserInputType.Touch then
        Touch = Input

        EndConn = InputService.TouchEnded:Connect(function(Ended)
            if Ended == Touch then
                Touch = nil
            end
        end)
    end

    local function GetTouch()
        return Touch
    end

    local function StopTouch()
        if EndConn then
            EndConn:Disconnect()
            EndConn = nil
        end
    end

    return GetTouch, StopTouch
end

Library.NeonBorders = {}
function Library:UpdateNeonBorder(Border)
    return Border.Holder.Parent ~= nil and Border.Overlay.Parent ~= nil
end
function Library:DestroyNeonBorder(Border)
    Library.NeonBorders[Border] = nil
    if Border.Base then
        Library:RemoveFromRegistry(Border.Base)
    end
    if Border.Overlay then
        Border.Overlay:Destroy()
    end
end
function Library:CreateNeonBorder(Holder, ZIndex)
    local Overlay = Library:Create('Frame', {
        Name = 'AccentBorder',
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = ZIndex or 10,
        Parent = Holder,
    })
    local Base = Library:Create('UIStroke', {
        Color = Library.AccentColor,
        Thickness = 1,
        Transparency = 0.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        LineJoinMode = Enum.LineJoinMode.Miter,
        Parent = Overlay,
    })
    Library:AddToRegistry(Base, { Color = 'AccentColor' })
    local Border = { Holder = Holder, Overlay = Overlay, Base = Base, Segments = {} }
    Library.NeonBorders[Border] = true
    Holder.Destroying:Once(function()
        Library:DestroyNeonBorder(Border)
    end)
    return Border
end
function Library:MakeDraggable(GuiObject, Cutoff, OnMoved)
    GuiObject.Active = true

    GuiObject.InputBegan:Connect(function(Input)
        if
            Library:IsClickInput(Input)
            and not Library:MouseIsOverOpenedFrame()
            and not InputService:GetFocusedTextBox()
        then
            local StartPos = Input.Position
            local ObjPos =
                Vector2.new(StartPos.X - GuiObject.AbsolutePosition.X, StartPos.Y - GuiObject.AbsolutePosition.Y)

            if ObjPos.Y > (Cutoff or 40) then
                return
            end

            local GetTouch, StopTouch = Library:TrackTouch(Input)
            local StartPointerX = GetTouch() and StartPos.X or Mouse.X
            local StartPointerY = GetTouch() and StartPos.Y or Mouse.Y
            local function Held()
                return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil
            end
            while Held() and not Library.Unloaded and Library:IsClickInput(Input) do
                local Active = GetTouch()
                local PX, PY = Active and Active.Position.X or Mouse.X, Active and Active.Position.Y or Mouse.Y
                if math.abs(PX - StartPointerX) + math.abs(PY - StartPointerY) > 4 then
                    break
                end
                RenderStepped:Wait()
            end
            if
                not Held()
                or Library.Unloaded
                or not Library:IsClickInput(Input)
                or InputService:GetFocusedTextBox()
            then
                StopTouch()
                return
            end

            local dragScale = math.max(Library.UIScale or 1, 0.01)
            local dragSize = GuiObject.AbsoluteSize / dragScale
            local Ghost = Library:Create('Frame', {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = UDim2.fromOffset(dragSize.X, dragSize.Y),
                Position = GuiObject.Position,
                AnchorPoint = GuiObject.AnchorPoint,
                ZIndex = 1000,
                Parent = ScreenGui,
            })

            local GhostBorder = Library:CreateNeonBorder(Ghost, 1001)

            Library:Create('UIScale', {
                Scale = Library.UIScale or 1,
                Parent = Ghost,
            })

            GuiObject.Visible = false

            local NewPos = GuiObject.Position

            while
                Ghost.Parent
                and GuiObject.Parent
                and not Library.Unloaded
                and (InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil)
            do
                local Active = GetTouch()
                local PX = Active and Active.Position.X or Mouse.X
                local PY = Active and Active.Position.Y or Mouse.Y

                local x = PX - ObjPos.X + (dragSize.X * dragScale * GuiObject.AnchorPoint.X)
                local y = PY - ObjPos.Y + (dragSize.Y * dragScale * GuiObject.AnchorPoint.Y)
                if NewPos.X.Scale ~= 0 or NewPos.Y.Scale ~= 0 or NewPos.X.Offset ~= x or NewPos.Y.Offset ~= y then
                    NewPos = UDim2.fromOffset(x, y)
                    Ghost.Position = NewPos
                end

                RenderStepped:Wait()
            end

            StopTouch()
            if GuiObject.Parent and not Library.Unloaded then
                GuiObject.Position = NewPos
                if OnMoved then pcall(OnMoved, NewPos) end
            end
            Library:DestroyNeonBorder(GhostBorder)
            Ghost:Destroy()
            if GuiObject.Parent and not Library.Unloaded then
                GuiObject.Visible = true
            end
        end
    end)
end

function Library:HideTooltip()
    if self.TooltipConnection then
        self.TooltipConnection:Disconnect()
        self.TooltipConnection = nil
    end
    self.TooltipOwner = nil
    if self.TooltipContainer then
        self.TooltipContainer.Visible = false
    end
end

function Library:ResolveControlTooltip(index, info, owner)
    if type(info.Tooltip) == 'string' then
        return info.Tooltip
    end
    local text = self.ControlTooltips and self.ControlTooltips[index]
    if text then
        return text
    end
    local name = tostring(index):lower()
    local group = owner and (owner.ControlGroup or owner)
    local context = group and tostring(group.Name):lower() or ''
    local label = tostring(info.Text or ''):lower()
    if name:find('predict', 1, true) or label:find('predict', 1, true) or context == 'resolver' then
        return 'Controls motion prediction for '
            .. tostring(info.Text or index)
            .. '. More lead aims further ahead; abrupt turns and replication gaps can reduce accuracy.'
    end
    if name:find('strafe', 1, true) or label:find('strafe', 1, true) or context == 'strafe' then
        return 'Controls '
            .. tostring(info.Text or index)
            .. ' for the active strafe. These settings move your character and can be visible to other players.'
    end
    if info.Risky or info.Dangerous then
        return 'Enables '
            .. tostring(info.Text or index)
            .. '. This action can interrupt your session; review its dependent settings before enabling it.'
    end
    return nil
end
function Library:SetTooltipsEnabled(enabled)
    self.TooltipsEnabled = enabled == true
    if not self.TooltipsEnabled then
        self:HideTooltip()
    end
end

function Library:Confirm(Info)
    Info = type(Info) == 'table' and Info or {}
    if self.ConfirmBlocker then return false end
    local holder = self.WindowHolder
    if not holder or not holder.Parent then
        return false
    end
    self:ClosePopups()
    self:HideTooltip()
    self:StopSliderDrag(true)
    if self.WorkspaceWindow and self.WorkspaceWindow.StopMovement then self.WorkspaceWindow:StopMovement() end
    local focused = InputService:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(ScreenGui) then focused:ReleaseFocus() end
    local closed = false
    local blocker = self:Create('TextButton', {
        Name = 'ConfirmBlocker', Parent = ScreenGui, Text = '', AutoButtonColor = false,
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = true, Modal = true, ZIndex = 400,
    })
    self.ConfirmBlocker = blocker
    local dialog = self:Create('Frame', {
        Name = 'ConfirmDialog',
        Parent = holder,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 401,
    })
    self.ConfirmDialog = dialog
    dialog.Destroying:Connect(function()
        closed = true
        if self.ConfirmDialog == dialog then
            self.ConfirmDialog = nil
        end
        if self.ConfirmBlocker == blocker then self.ConfirmBlocker = nil end
        if blocker.Parent then blocker:Destroy() end
    end)
    TweenService:Create(blocker, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.42 }):Play()

    local description = tostring(Info.Description or Info.Text or '')
    local scale = math.max(self.UIScale or 1, 0.01)
    local panelWidth = math.clamp(holder.AbsoluteSize.X / scale - 16, 200, 360)
    local _, textHeight = self:GetTextBounds(description, self.Font, 13, Vector2.new(panelWidth - 36, 100000))
    local maxHeight = math.max(178, holder.AbsoluteSize.Y / scale - 16)
    local panelHeight = math.clamp(textHeight + 110, 178, maxHeight)
    local panel = self:Create('Frame', {
        Name = 'Panel',
        Parent = dialog,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(panelWidth, panelHeight),
        BackgroundColor3 = self.MainColor,
        BorderSizePixel = 0,
        ZIndex = 402,
    })
    local Pop = self:Create('UIScale', { Name = 'ConfirmPop', Parent = panel, Scale = Library.ReducedMotion and 1 or 0.92 })
    if not Library.ReducedMotion then
        TweenService:Create(Pop, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end
    self:Create('UIStroke', {
        Parent = panel,
        Color = self.RiskColor,
        Transparency = 0.3,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    self:Create('Frame', {
        Name = 'AccentBar',
        Parent = panel,
        BackgroundColor3 = self.RiskColor,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 403,
    })
    local Head = self:CreateLabel({
        Parent = panel,
        Position = UDim2.fromOffset(18, 15),
        Size = UDim2.new(1, -36, 0, 20),
        Text = utf8.char(9888, 65039) .. '  ' .. tostring(Info.Title or 'confirmation'),
        TextSize = 14,
        TextColor3 = self.RiskColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 403,
    })
    Library:RemoveFromRegistry(Head)
    Head.TextColor3 = self.RiskColor
    Library:AddToRegistry(Head, { TextColor3 = 'RiskColor' })
    self:CreateLabel({
        Name = 'Description', Parent = panel,
        Position = UDim2.fromOffset(18, 47), Size = UDim2.new(1, -36, 1, -105),
        Text = description,
        TextSize = 13,
        TextScaled = textHeight > panelHeight - 105,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 404,
    })

    local function close(result)
        if closed then
            return
        end
        closed = true
        if self.ConfirmDialog == dialog then
            self.ConfirmDialog = nil
        end
        if not Library.ReducedMotion then
            TweenService:Create(Pop, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.92 }):Play()
            TweenService:Create(blocker, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
        end
        task.delay(Library.ReducedMotion and 0 or 0.15, function()
            if dialog.Parent then
                dialog:Destroy()
            end
        end)
        if Info.OnClose then
            Info.OnClose(result)
        end
    end

    local function makeButton(text, position, accent)
        local object = self:Create('TextButton', {
            Parent = panel,
            Position = position,
            Size = UDim2.fromOffset(76, 28),
            Text = text,
            Font = self.Font,
            TextSize = 12,
            TextColor3 = accent and self.RiskColor or self.FontColor,
            BackgroundColor3 = accent and self.RiskColor or self.MainColor,
            BackgroundTransparency = accent and 0.78 or 0.35,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 404,
        })
        self:Create('UIStroke', {
            Parent = object,
            Color = accent and self.RiskColor or self.OutlineColor,
            Transparency = 0.2,
            Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        })
        self:OnHighlight(object, object, { BackgroundTransparency = accent and 0.78 or 0.35 }, { BackgroundTransparency = accent and 0.6 or 0.18 })
        return object
    end

    local no = makeButton('cancel', UDim2.new(1, -184, 1, -44), false)
    local yes = makeButton('enable', UDim2.new(1, -96, 1, -44), true)
    yes.Activated:Connect(function()
        if not self.Unloaded then
            close(true)
        end
    end)
    no.Activated:Connect(function()
        if not self.Unloaded then
            close(false)
        end
    end)
    return true
end

function Library:AddToolTip(InfoStr, HoverInstance)
    Library:OnHover(HoverInstance, function()
        if
            not Library.TooltipsEnabled
            or Library.Unloaded
            or not HoverInstance.Parent
            or Library:MouseIsOverOpenedFrame(HoverInstance)
        then
            return
        end
        Library:HideTooltip()
        if not Library.TooltipContainer then
            Library.TooltipContainer = Library:Create('Frame', {
                Name = 'LibraryTooltip',
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                ZIndex = 100,
                Parent = Library.ScreenGui,
                Visible = false,
            })
            Library.TooltipLabel = Library:CreateLabel({
                Position = UDim2.fromOffset(3, 1),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 101,
                Parent = Library.TooltipContainer,
            })
            Library:AddToRegistry(
                Library.TooltipContainer,
                { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }
            )
        end
        local X, Y = Library:GetTextBounds(InfoStr, Library.Font, 14)
        local Tooltip = Library.TooltipContainer
        Tooltip.Size = UDim2.fromOffset(X + 5, Y + 4)
        Library.TooltipLabel.Size, Library.TooltipLabel.Text = UDim2.fromOffset(X, Y), InfoStr
        Library.TooltipOwner = HoverInstance
        Tooltip.Position, Tooltip.Visible = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12), true
        Library.TooltipConnection = RunService.Heartbeat:Connect(function()
            if
                not Library.TooltipsEnabled
                or Library.Unloaded
                or not HoverInstance.Parent
                or Library.MainVisible == false
                or (Library.IsControlVisible and not Library:IsControlVisible(HoverInstance))
            then
                Library:HideTooltip()
                return
            end
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end)
    end, function()
        if Library.TooltipOwner == HoverInstance then
            Library:HideTooltip()
        end
    end)
end

function Library:OnHighlight(HighlightInstance, GuiObject, Properties, PropertiesDefault)
    Library:OnHover(HighlightInstance, function()
        local Reg = Library.RegistryMap[GuiObject]

        for Property, ColorIdx in next, Properties do
            GuiObject[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end, function()
        local Reg = Library.RegistryMap[GuiObject]

        for Property, ColorIdx in next, PropertiesDefault do
            GuiObject[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end)
end

function Library:MouseIsOverOpenedFrame(region)
    if self.ConfirmBlocker then return true end
    local box = region and self:GetSettingsBox(region)
    for frame in pairs(self.OpenedFrames) do
        if not self:IsPopupAncestor(frame, box) then
            local position, size = frame.AbsolutePosition, frame.AbsoluteSize
            if
                Mouse.X >= position.X
                and Mouse.X <= position.X + size.X
                and Mouse.Y >= position.Y
                and Mouse.Y <= position.Y + size.Y
            then
                return true
            end
        end
    end
    return false
end

function Library:IsMouseOverFrame(Frame)
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize

    if
        Mouse.X >= AbsPos.X
        and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y
        and Mouse.Y <= AbsPos.Y + AbsSize.Y
    then
        return true
    end
    return false
end

local function search_token_score(token, haystack)
    local at = haystack:find(token, 1, true)
    if at then
        if at == 1 then
            return haystack == token and 1200 or 900
        end
        local previous = haystack:sub(at - 1, at - 1)
        if previous == ' ' or previous == '/' or previous == '_' or previous == '-' or previous == '.' then
            return 700
        end
        return math.max(150, 500 - at * 4)
    end
    local position, gaps = 1, 0
    for index = 1, #token do
        local found = haystack:find(token:sub(index, index), position, true)
        if not found then return nil end
        gaps = gaps + (found - position)
        position = found + 1
    end
    return math.max(20, 140 - gaps * 2)
end

function Library:DropdownSearchMatches(values, query, labelForValue, batch)
    local queries = {}
    if batch and query:find(',', 1, true) then
        for term in query:gmatch('[^,]+') do
            term = term:match('^%s*(.-)%s*$')
            if term ~= '' then queries[#queries + 1] = term end
        end
    else
        queries[1] = query
    end
    local ordered, best, chosen = {}, {}, {}
    for _, value in ipairs(values) do
        local label = labelForValue(value)
        local highest
        for index, term in ipairs(queries) do
            local score = term == '' and 0 or self:ScoreSearch(term, label, '', tostring(value))
            if tostring(value):lower() == term then score = 1000000 end
            if score then
                highest = math.max(highest or -math.huge, score)
                local previous = best[index]
                if not previous or score > previous[3] or score == previous[3] and tostring(value) < tostring(previous[1]) then
                    best[index] = { value, label, score }
                end
            end
        end
        if highest then ordered[#ordered + 1] = { value, label, highest } end
    end
    if query ~= '' then
        table.sort(ordered, function(a, b)
            if a[3] ~= b[3] then return a[3] > b[3] end
            return a[2] < b[2]
        end)
    end
    for _, match in pairs(best) do chosen[match[1]] = true end
    return ordered, chosen
end

function Library:ScoreSearch(query, label, path, id)
    query = tostring(query or ''):lower():match('^%s*(.-)%s*$')
    if query == '' then return 0 end
    local tokens = {}
    for token in query:gmatch('%S+') do tokens[#tokens + 1] = token end
    if #tokens == 0 then return 0 end
    local label_text, path_text, id_text =
        tostring(label or ''):lower(), tostring(path or ''):lower(), tostring(id or ''):lower()
    local total = 0
    for _, token in ipairs(tokens) do
        local best = search_token_score(token, label_text)
        if best then best = best * 3 end
        local path_score = search_token_score(token, path_text)
        if path_score and (not best or path_score > best) then best = path_score end
        local id_score = search_token_score(token, id_text)
        if id_score and (not best or id_score > best) then best = id_score end
        if not best then return nil end
        total = total + best
    end
    return total
end

function Library:UpdateDependencyBoxes(control)
    local boxes = control and self.Dependents and self.Dependents[control] or not control and self.DependencyBoxes or {}
    for _, Depbox in pairs(boxes) do
        Depbox:Update()
    end
end

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB
end

Library.TextBoundsCache = {}
Library.TextBoundsCacheCount = 0
Library.TextBoundsKeys, Library.TextBoundsNext = {}, 1
Library.TextBoundsResolution = Vector2.new(1920, 1080)
Library.UnboundedTextResolution = Vector2.new(math.huge, math.huge)
function Library:GetTextBounds(Text, textFont, Size, Resolution)
    Text, Resolution = tostring(Text), Resolution or self.TextBoundsResolution
    local Key = tostring(textFont)
        .. '/'
        .. tostring(Size)
        .. '/'
        .. tostring(Resolution.X)
        .. '/'
        .. tostring(Resolution.Y)
        .. '/'
        .. Text
    local Cached = self.TextBoundsCache[Key]
    if Cached then
        return Cached.X, Cached.Y
    end
    local OK, Bounds = pcall(TextService.GetTextSize, TextService, Text, Size, textFont, Resolution)
    if not OK or typeof(Bounds) ~= 'Vector2' then
        local Width = math.min(#Text * Size * 0.55, math.max(Resolution.X, 1))
        return Width, math.max(Size + 2, math.ceil(#Text * Size * 0.55 / math.max(Resolution.X, 1)) * (Size + 2))
    end
    local index = self.TextBoundsNext
    local old = self.TextBoundsKeys[index]
    if old then
        self.TextBoundsCache[old] = nil
    else
        self.TextBoundsCacheCount += 1
    end
    self.TextBoundsKeys[index] = Key
    self.TextBoundsNext = index % 2048 + 1
    self.TextBoundsCache[Key] = Bounds
    return Bounds.X, Bounds.Y
end
function Library:FitText(instance, width, floorSize)
    if not instance or instance.Text == '' then
        return
    end
    local scale = math.max(self.UIScale or 1, 0.01)
    local available = (width or instance.AbsoluteSize.X / scale) - 4
    if available <= 0 then
        return
    end
    local floor = floorSize or 9
    local size = math.max(instance.TextSize, floor)
    while size > floor and self:GetTextBounds(instance.Text, instance.Font, size) > available do
        size -= 1
    end
    instance.TextSize = size
end
function Library:DeferStartupLayout(Owner)
    if self.ConfigLoading and not Owner.LayoutFlushing then
        self.PendingLayouts = self.PendingLayouts or {}
        self.PendingLayouts[Owner] = true
        return true
    end
    if self.ControlsReady ~= false or Owner.LayoutFlushing then
        return false
    end
    if not Owner.LayoutPending then
        Owner.LayoutPending = true
        task.defer(function()
            Owner.LayoutPending = false
            if self.Unloaded then
                return
            end
            Owner.LayoutFlushing = true
            Owner:Resize()
            Owner.LayoutFlushing = false
        end)
    end
    return true
end

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color)
    return Color3.fromHSV(H, S, V / 1.5)
end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

function Library:AddToRegistry(GuiObject, Properties, IsHud)
    local Idx = #Library.Registry + 1
    local Data = {
        Instance = GuiObject,
        Properties = Properties,
        Idx = Idx,
    }

    table.insert(Library.Registry, Data)
    Library.RegistryMap[GuiObject] = Data

    if IsHud then
        table.insert(Library.HudRegistry, Data)
    end
end

function Library:RemoveFromRegistry(GuiObject)
    local Data = Library.RegistryMap[GuiObject]

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx)
            end
        end

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx)
            end
        end

        Library.RegistryMap[GuiObject] = nil
    end
end

function Library:FinishThemeTransition()
    local transition = self.ThemeTransition
    self.ThemeTransition = nil
    if not transition then
        return
    end
    if transition.Connection then
        transition.Connection:Disconnect()
    end
    for _, item in ipairs(transition.Items) do
        if item.Instance.Parent then
            item.Instance[item.Property] = item.Target
        end
    end
end
function Library:UpdateColorsUsingRegistry()
    local previous = self.ThemeTransition
    if previous and previous.Connection then
        previous.Connection:Disconnect()
    end
    self.ThemeTransition = nil
    local items = {}
    local animate = not self.ReducedMotion
        and self.MainVisible
        and self.ControlsReady ~= false
        and not self.ConfigLoading
    for _, object in ipairs(self.Registry) do
        if object.Instance.Parent then
            for property, colorIndex in pairs(object.Properties) do
                local color = type(colorIndex) == 'function' and colorIndex() or self[colorIndex]
                if color ~= nil and object.Instance[property] ~= color then
                    if animate and typeof(color) == 'Color3' and typeof(object.Instance[property]) == 'Color3' then
                        items[#items + 1] = {
                            Instance = object.Instance,
                            Property = property,
                            Start = object.Instance[property],
                            Target = color,
                        }
                    else
                        object.Instance[property] = color
                    end
                end
            end
        end
    end
    if #items == 0 then
        return
    end
    local transition = { Items = items, At = os.clock(), LastDraw = 0 }
    self.ThemeTransition = transition
    transition.Connection = RunService.RenderStepped:Connect(function()
        if self.Unloaded or self.ThemeTransition ~= transition then
            transition.Connection:Disconnect()
            return
        end
        local now = os.clock()
        local progress = math.clamp((now - transition.At) / 0.25, 0, 1)
        if self.ReducedMotion or not self.MainVisible or progress >= 1 then
            self:FinishThemeTransition()
            return
        end
        if now - transition.LastDraw < 1 / 30 then
            return
        end
        transition.LastDraw = now
        local eased = 1 - (1 - progress) ^ 3
        for _, item in ipairs(items) do
            if item.Instance.Parent then
                item.Instance[item.Property] = item.Start:Lerp(item.Target, eased)
            end
        end
    end)
    self:GiveSignal(transition.Connection)
end

function Library:GiveSignal(Signal)
    if not Signal then
        return
    end
    self.SignalSet = self.SignalSet or setmetatable({}, { __mode = 'k' })
    if self.SignalSet[Signal] then
        return Signal
    end
    if self.Unloaded then
        Signal:Disconnect()
        return Signal
    end
    if #self.Signals >= (self.NextSignalSweep or 256) then
        self:CompactSignals()
    end
    self.SignalSet[Signal] = true
    table.insert(Library.Signals, Signal)
    return Signal
end
function Library:CompactSignals()
    local write = 1
    for _, signal in ipairs(self.Signals) do
        if signal.Connected ~= false then
            self.Signals[write] = signal
            write += 1
        elseif self.SignalSet then
            self.SignalSet[signal] = nil
        end
    end
    for index = #self.Signals, write, -1 do
        self.Signals[index] = nil
    end
    self.NextSignalSweep = #self.Signals + 256
end

function Library:Unload()
    if self.UnloadFinished or self.Unloading then
        return
    end
    self.Unloading = true
    local errors = {}
    local function run(callback, ...)
        if type(callback) ~= 'function' then
            return
        end
        local ok, problem = pcall(callback, ...)
        if not ok then
            errors[#errors + 1] = tostring(problem)
        end
    end
    run(self.FinishThemeTransition, self)
    for _, box in ipairs(self.DependencyBoxes or {}) do
        if box.Tween then
            run(box.Tween.Cancel, box.Tween)
            box.Tween = nil
        end
    end
    run(self.StopSliderDrag, self, false)
    if self.WorkspaceWindow then
        run(self.WorkspaceWindow.StopMovement, self.WorkspaceWindow)
    end
    run(self.ClosePlayerInspector, self, true)
    run(self.StopPlayerView, self)
    self.Unloaded = true
    local worker = self.UIWork and self.UIWork.Worker
    if worker and worker ~= coroutine.running() then
        run(task.cancel, worker)
    end
    self.UIWork, self.PendingLayouts = nil, nil
    for _, job in pairs(self.ConfigCallbackJobs or {}) do
        if job.Thread and job.Thread ~= coroutine.running() then
            run(task.cancel, job.Thread)
        end
    end
    self.ConfigCallbackJobs = nil
    self.ThumbQueue, self.ThumbPending = {}, {}
    self.ThumbHead, self.ThumbTail = 1, 0
    if self.PlayerBrowserTimer then
        run(task.cancel, self.PlayerBrowserTimer)
        self.PlayerBrowserTimer = nil
    end
    if self.PlayerListTimer then
        run(task.cancel, self.PlayerListTimer)
        self.PlayerListTimer = nil
    end
    run(self.HideTooltip, self)
    self.CustomCursorEnabled = false
    run(self.RefreshCustomCursor, self)
    run(self.RestoreMouseIcon, self)
    for handle in pairs(self.ProgressNotifications or {}) do
        run(handle.Complete, handle)
    end
    for target, tween in pairs(self.ControlTweens or {}) do
        run(tween.Cancel, tween)
        self.ControlTweens[target] = nil
    end
    table.clear(self.ControlTweenGoals or {})
    if self.NeonConnection then
        run(self.NeonConnection.Disconnect, self.NeonConnection)
    end
    self.NeonConnection = nil
    table.clear(self.NeonBorders or {})
    for index = #(self.Signals or {}), 1, -1 do
        local connection = table.remove(self.Signals, index)
        run(connection.Disconnect, connection)
    end
    table.clear(self.SignalSet or {})
    table.clear(self.HoverBindings or {})
    table.clear(self.ControlFocusBindings or {})
    table.clear(self.FocusedControls or {})
    self.FocusedTextBox = nil
    table.clear(self.AnimatedGradients or {})
    self.GradientConnection = nil
    for _, callback in ipairs(self.UnloadCallbacks or {}) do
        run(callback)
    end
    self.UnloadCallbacks = nil
    run(ScreenGui.Destroy, ScreenGui)
    self.Dependents, self.DependencyBoxes = nil, {}
    self.Registry, self.RegistryMap, self.ControlRegistry, self.HudRegistry = {}, {}, {}, {}
    self.PopupAnchors, self.PopupOwners, self.PopupClosers, self.OpenedFrames = {}, {}, {}, {}
    self.TextBoundsCache, self.TextBoundsKeys = {}, {}
    self.InternalSettingsHost = nil
    table.clear(self.Toggles or {})
    table.clear(self.Options or {})
    self.UnloadErrors, self.UnloadFinished, self.Unloading = errors, true, nil
    for _, problem in ipairs(errors) do
        warn('[phowg] unload: ' .. problem)
    end
end
function Library:OnUnload(callback)
    assert(type(callback) == 'function', 'unload callback must be a function')
    if self.Unloaded then
        local ok, problem = pcall(callback)
        if not ok then
            warn('[phowg] unload: ' .. tostring(problem))
        end
        return
    end
    self.UnloadCallbacks = self.UnloadCallbacks or {}
    self.UnloadCallbacks[#self.UnloadCallbacks + 1] = callback
end
Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(GuiObject)
    local Hover = Library.HoverBindings[GuiObject]
    if Hover then
        Hover.EnterConnection:Disconnect()
        Hover.LeaveConnection:Disconnect()
        Library.HoverBindings[GuiObject] = nil
    end
    if Library.FocusedTextBox == GuiObject then Library:SetControlFocus(nil) end
    Library.ControlFocusBindings[GuiObject] = nil
    Library.FocusedControls[GuiObject] = nil
    if Library.RegistryMap[GuiObject] then
        Library:RemoveFromRegistry(GuiObject)
    end
end))

function Library:GetPopupPosition(position, anchorSize, popupSize, viewport)
    local margin, gap = 8, 4
    local right, bottom = viewport.X - popupSize.X - margin, viewport.Y - popupSize.Y - margin
    local leftX, rightX = position.X, position.X + anchorSize.X - popupSize.X
    local below, above = position.Y + anchorSize.Y + gap, position.Y - popupSize.Y - gap
    local sideY = math.clamp(position.Y, margin, math.max(margin, bottom))
    local candidates = {
        Vector2.new(leftX, below), Vector2.new(rightX, below),
        Vector2.new(leftX, above), Vector2.new(rightX, above),
        Vector2.new(position.X + anchorSize.X + gap, sideY), Vector2.new(position.X - popupSize.X - gap, sideY),
    }
    local best, overflow = candidates[1], math.huge
    for _, candidate in ipairs(candidates) do
        local clipped = math.max(0, margin - candidate.X) + math.max(0, candidate.X - right)
            + math.max(0, margin - candidate.Y) + math.max(0, candidate.Y - bottom)
        if clipped == 0 then return UDim2.fromOffset(candidate.X, candidate.Y) end
        if clipped < overflow then best, overflow = candidate, clipped end
    end
    return UDim2.fromOffset(math.clamp(best.X, margin, math.max(margin, right)),
        math.clamp(best.Y, margin, math.max(margin, bottom)))
end
function Library:BindPopupPosition(Anchor, Popup, Update)
    self.PopupAnchors[Popup] = Anchor
    self.PopupOwners = self.PopupOwners or {}
    self.PopupClosers = self.PopupClosers or {}
    self.PopupOwners[Popup] = Anchor
    self.PopupClosers[Popup] = self.PopupClosers[Popup] or function()
        Popup.Visible = false
    end
    local Connections = {}
    local function Disconnect()
        for _, Connection in ipairs(Connections) do
            Connection:Disconnect()
        end
        table.clear(Connections)
    end
    local function Refresh()
        if not Popup.Visible or not Popup.Parent or not Anchor.Parent or Library.Unloaded then
            return
        end
        local Current = Anchor
        local Position, Size = Anchor.AbsolutePosition, Anchor.AbsoluteSize
        while Current do
            if Current:IsA('GuiObject') then
                local Clipped = false
                if Current:IsA('ScrollingFrame') then
                    local Bounds, BoundsSize = Current.AbsolutePosition, Current.AbsoluteSize
                    Clipped = Position.X + Size.X <= Bounds.X
                        or Position.X >= Bounds.X + BoundsSize.X
                        or Position.Y + Size.Y <= Bounds.Y
                        or Position.Y >= Bounds.Y + BoundsSize.Y
                end
                if not Current.Visible or Clipped then
                    Popup.Visible = false
                    Library.OpenedFrames[Popup] = nil
                    return
                end
            end
            Current = Current.Parent
        end
        Update()
    end
    local function Sync()
        Disconnect()
        self.OpenedFrames[Popup] = Popup.Visible and true or nil
        local box = self.SettingsBoxes[Popup]
        if box and not Popup.Visible then
            box:Close()
        end
        if Popup.Visible then
            Connections[1] = Anchor:GetPropertyChangedSignal('AbsolutePosition'):Connect(Refresh)
            Connections[2] = Anchor:GetPropertyChangedSignal('AbsoluteSize'):Connect(Refresh)
            Connections[3] = ScreenGui:GetPropertyChangedSignal('AbsoluteSize'):Connect(Refresh)
            Connections[4] = Popup:GetPropertyChangedSignal('AbsoluteSize'):Connect(Refresh)
            Refresh()
        end
    end
    Popup:GetPropertyChangedSignal('Visible'):Connect(Sync)
    Popup.Destroying:Once(Disconnect)
    Anchor.Destroying:Once(function()
        Disconnect()
        Popup.Visible = false
        Library.OpenedFrames[Popup] = nil
    end)
    Sync()
end
Library.CustomCursorEnabled = false
Library.CustomCursorAlways = false
Library.CustomCursorStyle = 'cross'
Library.CustomCursorSize = 20
Library.CustomCursorColor = Color3.new(1, 1, 1)
Library.CustomCursorTextEnabled = false
Library.CustomCursorText = ''
Library.CustomCursorTextX = 0
Library.CustomCursorTextY = 0
Library.CustomCursorStyles = { 'cross', 'crosshair', 'dot', 'ring', 'diamond', 'arrow' }
Library.MouseIconRequests = {}
function Library:SetMouseIconHidden(Owner, Hidden)
    Hidden = Hidden == true and not Library.Unloaded
    if Hidden then
        if Library.MouseIconOriginal == nil then
            Library.MouseIconOriginal = InputService.MouseIconEnabled
        end
        Library.MouseIconRequests[Owner] = true
    else
        Library.MouseIconRequests[Owner] = nil
    end
    if next(Library.MouseIconRequests) then
        InputService.MouseIconEnabled = false
    elseif Library.MouseIconOriginal ~= nil then
        InputService.MouseIconEnabled = Library.MouseIconOriginal
        Library.MouseIconOriginal = nil
    end
end
function Library:RestoreMouseIcon()
    table.clear(Library.MouseIconRequests)
    if Library.MouseIconOriginal ~= nil then
        InputService.MouseIconEnabled = Library.MouseIconOriginal
        Library.MouseIconOriginal = nil
    end
end
function Library:BuildCustomCursor()
    local Cursor = self.CustomCursor
    if not Cursor then
        return
    end
    local Style, Size, Color = self.CustomCursorStyle, self.CustomCursorSize, self.CustomCursorColor
    if self.CursorBuiltStyle == Style and self.CursorBuiltSize == Size then
        if self.CursorBuiltColor ~= Color then
            for _, tint in ipairs(self.CursorTintNodes or {}) do tint.Object[tint.Property] = Color end
            self.CursorBuiltColor = Color
        end
        return
    end
    for _, Child in ipairs(Cursor:GetChildren()) do
        Child:Destroy()
    end
    self.CursorBuiltStyle, self.CursorBuiltSize, self.CursorBuiltColor = Style, Size, Color
    self.CursorTintNodes = {}
    Cursor.Size = UDim2.fromOffset(Size, Size)
    Cursor.AnchorPoint = Style == 'arrow' and Vector2.zero or Vector2.new(0.5, 0.5)
    local function Shape(Properties, Tint)
        Properties.Parent, Properties.Active, Properties.BorderSizePixel, Properties.ZIndex =
            Cursor, false, 0, Properties.ZIndex or 10000
        local Object = self:Create('Frame', Properties)
        if Tint then self.CursorTintNodes[#self.CursorTintNodes + 1] = { Object = Object, Property = 'BackgroundColor3' } end
        return Object
    end
    local function Line(X1, Y1, X2, Y2)
        local DX, DY = X2 - X1, Y2 - Y1
        local Length, Angle = math.sqrt(DX * DX + DY * DY), math.deg(math.atan2(DY, DX))
        for _, Outline in ipairs({ true, false }) do
            Shape({
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset((X1 + X2) * 0.5, (Y1 + Y2) * 0.5),
                Size = UDim2.fromOffset(Length, Outline and 3 or 1),
                Rotation = Angle,
                BackgroundColor3 = Outline and Color3.new(0, 0, 0) or Color,
                ZIndex = Outline and 10000 or 10001,
            }, not Outline)
        end
    end
    local function Circle(Diameter, Hollow)
        local Object = Shape({
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(Diameter, Diameter),
            BackgroundColor3 = Color,
            BackgroundTransparency = Hollow and 1 or 0,
        }, true)
        self:Create('UICorner', { CornerRadius = UDim.new(0, 0), Parent = Object })
        local Stroke = self:Create(
            'UIStroke',
            { Color = Hollow and Color or Color3.new(0, 0, 0), Thickness = Hollow and 1.5 or 1, Parent = Object }
        )
        if Hollow then self.CursorTintNodes[#self.CursorTintNodes + 1] = { Object = Stroke, Property = 'Color' } end
    end
    local Half, Gap = Size * 0.5, math.max(2, math.floor(Size * 0.15))
    if Style == 'cross' then
        Line(0, Half, Size, Half)
        Line(Half, 0, Half, Size)
    elseif Style == 'crosshair' then
        Line(0, Half, Half - Gap, Half)
        Line(Half + Gap, Half, Size, Half)
        Line(Half, 0, Half, Half - Gap)
        Line(Half, Half + Gap, Half, Size)
    elseif Style == 'dot' then
        Circle(math.max(3, math.floor(Size * 0.25)), false)
    elseif Style == 'ring' then
        Circle(Size - 2, true)
    elseif Style == 'diamond' then
        Line(Half, 1, Size - 1, Half)
        Line(Size - 1, Half, Half, Size - 1)
        Line(Half, Size - 1, 1, Half)
        Line(1, Half, Half, 1)
    elseif Style == 'arrow' then
        local Scale = Size / 32
        local Points = { { 0, 0 }, { 0, 29 }, { 8, 22 }, { 14, 37 }, { 20, 34 }, { 14, 20 }, { 26, 20 } }
        local Height = 37 * Scale
        local Rows = math.clamp(math.ceil(Height * 2), 32, 128)
        local Step = Height / Rows
        for Index, Point in ipairs(Points) do
            local Next = Points[Index % #Points + 1]
            Line(Point[1] * Scale, Point[2] * Scale, Next[1] * Scale, Next[2] * Scale)
        end
        local Intersections = {}
        for Row = 0, Rows - 1 do
            table.clear(Intersections)
            local Y = (Row + 0.5) * Step / Scale
            for Index, Point in ipairs(Points) do
                local Next = Points[Index % #Points + 1]
                if (Point[2] <= Y and Next[2] > Y) or (Next[2] <= Y and Point[2] > Y) then
                    Intersections[#Intersections + 1] = Point[1] + (Y - Point[2]) * (Next[1] - Point[1]) / (Next[2] - Point[2])
                end
            end
            table.sort(Intersections)
            for Index = 1, #Intersections - 1, 2 do
                local Left, Right = Intersections[Index] * Scale, Intersections[Index + 1] * Scale
                Shape({
                    Position = UDim2.fromOffset(Left, Row * Step),
                    Size = UDim2.fromOffset(Right - Left, Step + 0.04),
                    BackgroundColor3 = Color, ZIndex = 10001,
                }, true)
            end
        end
    end
end
function Library:RefreshCustomCursorText()
    local Cursor = self.CustomCursor
    if not Cursor then
        return
    end
    local Label = Cursor:FindFirstChild('CustomCursorText')
    local Visible = self.CustomCursorTextEnabled and self.CustomCursorText ~= ''
    if Visible and not Label then
        Label = self:Create('TextLabel', {
            Name = 'CustomCursorText',
            AnchorPoint = Vector2.new(0.5, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            TextSize = 12,
            Font = self.Font,
            TextStrokeColor3 = Color3.new(0, 0, 0),
            TextStrokeTransparency = 0,
            RichText = false,
            ZIndex = 10002,
            Parent = Cursor,
        })
    end
    if Label then
        Label.Visible = Visible == true
        Label.Text = self.CustomCursorText
        Label.TextColor3 = self.CustomCursorColor
        Label.Position = UDim2.fromOffset(
            self.CustomCursorSize * 0.5 + self.CustomCursorTextX,
            self.CustomCursorSize + 4 + self.CustomCursorTextY
        )
    end
end
function Library:SetCustomCursorText(Enabled, Text, X, Y)
    if Enabled ~= nil then
        self.CustomCursorTextEnabled = Enabled == true
    end
    if Text ~= nil then
        self.CustomCursorText = type(Text) == 'string' and Text or ''
    end
    if type(X) == 'number' and X == X then
        self.CustomCursorTextX = math.clamp(X, -200, 200)
    end
    if type(Y) == 'number' and Y == Y then
        self.CustomCursorTextY = math.clamp(Y, -200, 200)
    end
    self:RefreshCustomCursorText()
end
function Library:RefreshCustomCursor()
    local Visible = self.CustomCursorEnabled
        and not self.VisualSafeMode
        and not self.Unloaded
        and (self.CustomCursorAlways or self.MainVisible == true)
    if Visible and not self.CustomCursor then
        self.CustomCursor = self:Create('Frame', {
            Name = 'CustomCursor',
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(20, 20),
            Active = false,
            ZIndex = 10000,
            Parent = ScreenGui,
        })
    end
    if self.CustomCursor then
        if Visible then
            self:BuildCustomCursor()
            self:RefreshCustomCursorText()
            self.CustomCursor.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
        end
        self.CustomCursor.Visible = Visible == true
    end
    self:SetMouseIconHidden('custom cursor', Visible == true)
    if Visible and not self.CustomCursorConnection then
        self.CustomCursorConnection = InputService.InputChanged:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseMovement and self.CustomCursor then
                self.CustomCursor.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
            end
        end)
        self:GiveSignal(self.CustomCursorConnection)
    elseif not Visible and self.CustomCursorConnection then
        self.CustomCursorConnection:Disconnect()
        local Index = table.find(self.Signals, self.CustomCursorConnection)
        if Index then
            table.remove(self.Signals, Index)
        end
        self.CustomCursorConnection = nil
    end
end
function Library:SetCustomCursor(Enabled)
    self.CustomCursorEnabled = Enabled == true
    self:RefreshCustomCursor()
end
function Library:SetCustomCursorAlways(Enabled)
    self.CustomCursorAlways = Enabled == true
    self:RefreshCustomCursor()
end
function Library:SetCustomCursorStyle(Style)
    if not table.find(self.CustomCursorStyles, Style) then
        Style = 'cross'
    end
    self.CustomCursorStyle = Style
    self:RefreshCustomCursor()
end
function Library:SetCustomCursorSize(Size)
    self.CustomCursorSize = math.clamp(tonumber(Size) or 20, 12, 36)
    self:RefreshCustomCursor()
end
function Library:SetCustomCursorColor(Color)
    if typeof(Color) ~= 'Color3' then
        return
    end
    self.CustomCursorColor = Color
    self:RefreshCustomCursor()
end
Library.AnimatedGradients = setmetatable({}, { __mode = 'k' })
Library.GradientColors = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 30, 30)),
    ColorSequenceKeypoint.new(0.25, Color3.fromRGB(120, 120, 120)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 250, 250)),
    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(180, 180, 180)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 30, 30)),
})
function Library:SetGradientColors(First, Second, Highlight)
    if typeof(First) ~= 'Color3' or typeof(Second) ~= 'Color3' or typeof(Highlight) ~= 'Color3' then
        return
    end
    self.GradientColors = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 30, 30)),
        ColorSequenceKeypoint.new(0.25, First),
        ColorSequenceKeypoint.new(0.5, Highlight),
        ColorSequenceKeypoint.new(0.75, Second),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 30, 30)),
    })
    for gradient in pairs(self.AnimatedGradients) do
        if gradient.Parent then
            gradient.Color = self.GradientColors
        end
    end
end
function Library:RegisterAnimatedGradient(Gradient, Surface, Border)
    self.AnimatedGradients[Gradient] = { Surface = Surface, Border = Border == true }
    Gradient.Color = self.GradientColors
    if self.GradientConnection then
        return Gradient
    end
    local visibility = {}
    local function visible(object)
        if not object or object == ScreenGui then return true end
        local cached = visibility[object]
        if cached ~= nil then return cached end
        local result = (not object:IsA('GuiObject') or object.Visible) and visible(object.Parent)
        visibility[object] = result
        return result
    end
    local elapsed, sampleTime, sampleFrames = 0, 0, 0
    self.GradientConnection = RenderStepped:Connect(function(delta)
        if Library.Unloaded then
            return
        end
        if Library.TrackIndicatorFPS then
            sampleTime += delta
            sampleFrames += 1
            if sampleTime >= 0.5 then
                Library.IndicatorFPS = sampleFrames / sampleTime
                sampleTime, sampleFrames = 0, 0
            end
        else
            sampleTime, sampleFrames = 0, 0
        end
        if Library.WindowInteracting then
            return
        end
        elapsed += delta
        if elapsed < 1 / 30 then
            return
        end
        elapsed = 0
        table.clear(visibility)
        local phase = os.clock() * (Library.GradientSpeed or 0.35)
        for gradient, entry in pairs(Library.AnimatedGradients) do
            local surface = entry.Surface
            if not gradient.Parent or not surface.Parent then
                Library.AnimatedGradients[gradient] = nil
            else
                if visible(surface) then
                    local animate = not Library.ReducedMotion and Library.GradientAnimation ~= false
                    if entry.Border then
                        local rotation = animate and (phase * 45) % 360 or 0
                        if gradient.Rotation ~= rotation then
                            gradient.Rotation = rotation
                        end
                    else
                        local offset = Vector2.new(animate and math.sin(phase) * 0.45 or 0, 0)
                        if gradient.Offset ~= offset then
                            gradient.Offset = offset
                        end
                    end
                end
            end
        end
    end)
    self:GiveSignal(self.GradientConnection)
    return Gradient
end
function Library:StyleIndicator(Panel)
    Panel.BackgroundColor3, Panel.BorderSizePixel = self.MainColor, 0
    self:AddToRegistry(Panel, { BackgroundColor3 = 'MainColor' }, true)
    local edge = self:Create('UIStroke', {
        Name = 'IndicatorBorder', Color = self.OutlineColor, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = Panel,
    })
    self:AddToRegistry(edge, { Color = 'OutlineColor' }, true)
    self:Create('UIGradient', {
        Name = 'PanelShading', Rotation = 90,
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(210, 210, 210)), Parent = Panel,
    })
    local inset = self:Create('Frame', {
        Name = 'InsetBorder', BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
        ZIndex = Panel.ZIndex + 1, Parent = Panel,
    })
    self:Create('UIStroke', {
        Color = self.Black, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inset,
    })
    local accent = self:Create('Frame', {
        Name = 'HeaderLine', BackgroundColor3 = self.AccentColor, BorderSizePixel = 0,
        Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 0, 1),
        ZIndex = Panel.ZIndex + 2, Parent = Panel,
    })
    self:AddToRegistry(accent, { BackgroundColor3 = 'AccentColor' }, true)
    return edge
end

function Library:QueueKeybindLayout()
    if Library.KeybindLayoutPending or Library.Unloaded then
        return
    end
    Library.KeybindLayoutPending = true
    task.defer(function()
        Library.KeybindLayoutPending = false
        if Library.Unloaded or not Library.KeybindFrame or not Library.KeybindFrame.Parent then
            return
        end
        local Height, Width, Count = 0, Library.KeybindMinimumWidth or 176, 0
        for _, Row in ipairs(Library.KeybindContainer:GetChildren()) do
            if Row:IsA('Frame') and Row.Visible then
                Count = Count + 1
                Height = Height + Row.Size.Y.Offset
                local name = Row:FindFirstChild('Name')
                if name then
                    name.Position, name.Size = UDim2.fromOffset(0, 0), UDim2.new(1, -94, 1, 0)
                    local binding = Row:FindFirstChild('Binding')
                    local modeWidth = binding and binding.Visible and binding.TextBounds.X + 10 or 0
                    Width = math.max(Width, math.min(440, name.TextBounds.X + modeWidth + 14))
                end
            end
        end
        Library.KeybindVisibleRows = Count
        if Library.KeybindCountLabel then
            Library.KeybindCountLabel.Text = tostring(Count) .. ' binds'
        end
        Library.KeybindFrame.Size = UDim2.fromOffset(math.ceil(Width), Height + 28)
        Library:RefreshKeybindVisibility()
    end)
end
local BaseAddons = {}

do
    local Funcs = {}

    function Funcs:AddColorPicker(Idx, Info)
        if self.EnsureAddonLayout then self:EnsureAddonLayout() end
        Info = table.clone(Info)
        if not Info.ThemeColor then
            Info.Default = Color3.new(1, 1, 1)
        end
        local ToggleLabel = self.TextLabel
        -- local Container = self.Container;

        assert(Info.Default, 'AddColorPicker: Missing default value.')

        local ColorPicker: { [string]: any } = {
            Value = Info.Default,
            Transparency = Info.Transparency or 0,
            Type = 'ColorPicker',
            Title = type(Info.Title) == 'string' and Info.Title or 'Color picker',
            Callback = Info.Callback or function(Color) end,
        }

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color3.toHSV(Color)

            ColorPicker.Hue = H
            ColorPicker.Sat = S
            ColorPicker.Vib = V
        end

        ColorPicker:SetHSVFromRGB(ColorPicker.Value)
        ColorPicker.RgbEnabled = false
        ColorPicker.RgbConn = nil
        ColorPicker.ChromaSpeed = 1

        local DisplayFrame = Library:Create('Frame', {
            BackgroundColor3 = ColorPicker.Value,
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value),
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(0, 24, 0, 10),
            ZIndex = 6,
            Parent = ToggleLabel,
        })

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        local _CheckerFrame = Library:Create('ImageLabel', {
            BorderSizePixel = 0,
            Size = UDim2.new(1, -1, 1, -1),
            ZIndex = 5,
            Image = 'http://www.roblox.com/asset/?id=12977615774',
            Visible = Info.Transparency ~= nil,
            BackgroundTransparency = 1,
            Parent = DisplayFrame,
        })

        -- Keep the checkerboard and color at a fixed size; alpha changes only the tint.
        DisplayFrame.BackgroundTransparency = 1
        _CheckerFrame.Size = UDim2.fromScale(1, 1)
        local ColorPreview = Library:Create('Frame', {
            Name = 'ColorPreview', BackgroundColor3 = ColorPicker.Value,
            BackgroundTransparency = ColorPicker.Transparency, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = DisplayFrame,
        })

        -- 1/16/23
        -- Rewrote this to be placed inside the Library ScreenGui
        -- There was some issue which caused RelativeOffset to be way off
        -- Thus the color picker would never show

        local PickerFrameOuter = Library:Create('Frame', {
            Name = 'Color',
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, 295),
            Visible = false,
            ZIndex = 15,
            PopupAnchor = DisplayFrame,
            Parent = ScreenGui,
        })

        local PickerFitScale = Library:Create('UIScale', { Scale = 1, Parent = PickerFrameOuter })
        local function UpdatePickerPosition()
            local viewport = ScreenGui.AbsoluteSize
            local fit = math.max(0.05, math.min(1, (viewport.X - 16) / 230, (viewport.Y - 16) / 295))
            if PickerFitScale.Scale ~= fit then PickerFitScale.Scale = fit end
            PickerFrameOuter.Position = Library:GetPopupPosition(
                DisplayFrame.AbsolutePosition - ScreenGui.AbsolutePosition, DisplayFrame.AbsoluteSize,
                Vector2.new(230, 295) * fit, viewport)
        end
        Library:BindPopupPosition(DisplayFrame, PickerFrameOuter, UpdatePickerPosition)

        local PickerFrameInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 16,
            Parent = PickerFrameOuter,
        })
        Library:StyleControl(PickerFrameOuter, PickerFrameInner, 4)

        local Highlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 2),
            ZIndex = 17,
            Parent = PickerFrameInner,
        })

        local SatVibMapOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.new(0, 4, 0, 25),
            Size = UDim2.new(0, 200, 0, 200),
            ZIndex = 17,
            Parent = PickerFrameInner,
        })

        local SatVibMapInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Parent = SatVibMapOuter,
        })

        local SatVibMap = Library:Create('ImageLabel', {
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Image = 'rbxassetid://4155801252',
            Parent = SatVibMapInner,
        })

        local CursorOuter = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(0, 6, 0, 6),
            BackgroundTransparency = 1,
            Image = 'http://www.roblox.com/asset/?id=9619665977',
            ImageColor3 = Color3.new(0, 0, 0),
            ZIndex = 19,
            Parent = SatVibMap,
        })

        local _CursorInner = Library:Create('ImageLabel', {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
            Image = 'http://www.roblox.com/asset/?id=9619665977',
            ZIndex = 20,
            Parent = CursorOuter,
        })

        local HueSelectorOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.new(0, 208, 0, 25),
            Size = UDim2.new(0, 15, 0, 200),
            ZIndex = 17,
            Parent = PickerFrameInner,
        })

        local HueSelectorInner = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Parent = HueSelectorOuter,
        })

        local HueCursor = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            AnchorPoint = Vector2.new(0, 0.5),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 18,
            Parent = HueSelectorInner,
        })

        local HueBoxOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromOffset(4, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner,
        })

        local HueBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Parent = HueBoxOuter,
        })
        Library:StyleControl(HueBoxOuter, HueBoxInner, 4)

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
            }),
            Rotation = 90,
            Parent = HueBoxInner,
        })

        local HueBox = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, -5, 1, 0),
            Font = Library.Font,
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
            PlaceholderText = 'hex color',
            Text = '#ffffff',
            TextColor3 = Library.FontColor,
            TextSize = 14,
            TextStrokeTransparency = 0,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 20,
            Parent = HueBoxInner,
        })

        Library:ApplyTextStroke(HueBox)

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner,
        })

        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild('TextBox'), {
            Text = '255, 255, 255',
            PlaceholderText = 'rgb color',
            TextColor3 = Library.FontColor,
        })

        local ChromaOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.new(1, -60, 0, 5),
            Size = UDim2.new(0, 54, 0, 14),
            ZIndex = 19,
            Parent = PickerFrameInner,
        })

        local ChromaInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 20,
            Parent = ChromaOuter,
        })
        Library:StyleControl(ChromaOuter, ChromaInner, 4)

        Library:AddToRegistry(ChromaInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local ChromaLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = 12,
            Text = 'chroma',
            ZIndex = 21,
            Parent = ChromaInner,
        })

        Library:OnHighlight(ChromaOuter, ChromaOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        local TransRow = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(4, 251),
            Size = UDim2.new(1, -8, 0, 15),
            ZIndex = 18,
            Parent = PickerFrameInner,
        })

        local TransOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Parent = TransRow,
        })

        local TransInner = Library:Create('Frame', {
            BackgroundColor3 = ColorPicker.Value,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 19,
            Parent = TransOuter,
        })
        Library:StyleControl(TransOuter, TransInner, 4)

        Library:AddToRegistry(TransInner, { BorderColor3 = 'OutlineColor' })

        Library:Create('ImageLabel', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Image = 'http://www.roblox.com/asset/?id=12978095818',
            ZIndex = 20,
            Parent = TransInner,
        })

        local TransCursor = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            AnchorPoint = Vector2.new(0.5, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            ZIndex = 21,
            Parent = TransInner,
        })

        local SpeedRow = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(4, 270),
            Size = UDim2.new(1, -8, 0, 13),
            ZIndex = 18,
            Parent = PickerFrameInner,
        })

        local SpeedOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 18,
            Parent = SpeedRow,
        })

        local SpeedInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 19,
            Parent = SpeedOuter,
        })
        Library:StyleControl(SpeedOuter, SpeedInner, 4)

        Library:AddToRegistry(SpeedInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local SpeedFill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderColor3 = Library.AccentColorDark,
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 20,
            Parent = SpeedInner,
        })

        Library:AddToRegistry(SpeedFill, {
            BackgroundColor3 = 'AccentColor',
            BorderColor3 = 'AccentColorDark',
        })

        local SpeedHide = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel = 0,
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            ZIndex = 21,
            Parent = SpeedFill,
        })

        Library:AddToRegistry(SpeedHide, {
            BackgroundColor3 = 'AccentColor',
        })

        local SpeedLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = 12,
            ZIndex = 22,
            Parent = SpeedInner,
        })

        Library:OnHighlight(SpeedOuter, SpeedOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        local function UpdateSpeed()
            SpeedLabel.Text = 'speed: ' .. tostring(ColorPicker.ChromaSpeed)
            local X = math.ceil(Library:MapValue(ColorPicker.ChromaSpeed, 1, 5, 0, 222))
            SpeedFill.Size = UDim2.new(0, X, 1, 0)
            SpeedHide.Visible = not (X == 222 or X == 0)
        end
        ColorPicker.UpdateChromaSpeed = UpdateSpeed

        SpeedInner.InputBegan:Connect(function(Input)
            if not Library:IsClickInput(Input) then
                return
            end

            local mPos = Input.Position.X
            local gPos = SpeedFill.Size.X.Offset
            local Diff = mPos - (SpeedFill.AbsolutePosition.X + gPos)
            local GetTouch, StopTouch = Library:TrackTouch(Input)

            while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil do
                local Active = GetTouch()
                local nMPos = Active and Active.Position.X or Mouse.X
                local nX = math.clamp(gPos + (nMPos - mPos) + Diff, 0, 222)
                local nValue = math.clamp(math.floor(Library:MapValue(nX, 0, 222, 1, 5) + 0.5), 1, 5)
                if nValue ~= ColorPicker.ChromaSpeed then
                    ColorPicker.ChromaSpeed = nValue
                    UpdateSpeed()
                end
                RenderStepped:Wait()
            end

            StopTouch()
            Library:AttemptSave(Idx, ColorPicker)
        end)

        UpdateSpeed()

        local function UpdateChromaBtn()
            local Map = Library.RegistryMap[ChromaLabel]
            if ColorPicker.RgbEnabled then
                ChromaInner.BackgroundColor3 = Library.AccentColor
                ChromaInner.BorderColor3 = Library.AccentColorDark
                Library.RegistryMap[ChromaInner].Properties.BackgroundColor3 = 'AccentColor'
                Library.RegistryMap[ChromaInner].Properties.BorderColor3 = 'AccentColorDark'
                ChromaLabel.TextColor3 = Color3.new(1, 1, 1)
                if Map then
                    Map.Properties.TextColor3 = Color3.new(1, 1, 1)
                end
            else
                ChromaInner.BackgroundColor3 = Library.MainColor
                ChromaInner.BorderColor3 = Library.OutlineColor
                Library.RegistryMap[ChromaInner].Properties.BackgroundColor3 = 'MainColor'
                Library.RegistryMap[ChromaInner].Properties.BorderColor3 = 'OutlineColor'
                ChromaLabel.TextColor3 = Library.FontColor
                if Map then
                    Map.Properties.TextColor3 = 'FontColor'
                end
            end
        end

        local UpdateRgbBtn = UpdateChromaBtn
        local function UpdateGradBtn() end
        local function StopGrad() end
        local function StopRgb()
            Library:SetChromaEnabled(ColorPicker, false)
        end
        local function StartRgb()
            if Library.ReducedMotion then
                return
            end
            Library:SetChromaEnabled(ColorPicker, true)
        end
        ColorPicker.UpdateChromaBtn = UpdateChromaBtn
        ColorPicker.StopRgb = StopRgb
        ColorPicker.StartRgb = StartRgb
        table.insert(Library.ChromaPickers, ColorPicker)
        local colorGroup = self.ControlGroup
            or self.Owner and (self.Owner.ControlGroup or self.Owner)
            or Library.CurrentGroupbox
        if colorGroup and colorGroup.ColorPickers then
            table.insert(colorGroup.ColorPickers, ColorPicker)
            ColorPicker.Groupbox = colorGroup
            if colorGroup.ChromaBtn then
                colorGroup.ChromaBtn.Visible = true
            end
        end
        ChromaOuter.InputBegan:Connect(function(Input)
            if not Library:IsClickInput(Input) then
                return
            end
            Library:SetChromaEnabled(ColorPicker, not ColorPicker.RgbEnabled)
            Library:AttemptSave(Idx, ColorPicker)
        end)

        TransInner.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) then
                if ColorPicker.RgbEnabled then
                    ColorPicker.RgbEnabled = false
                    StopRgb()
                    UpdateChromaBtn()
                end

                local GetTouch, StopTouch = Library:TrackTouch(Input)

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil do
                    local Active = GetTouch()
                    local PX = Active and Active.Position.X or Mouse.X
                    local MinX = TransInner.AbsolutePosition.X
                    local MaxX = MinX + TransInner.AbsoluteSize.X
                    local MouseX = math.clamp(PX, MinX, MaxX)
                    if MaxX > MinX then
                        ColorPicker.Transparency = math.clamp(1 - ((MouseX - MinX) / (MaxX - MinX)), 0, 1)
                        ColorPicker:Display()
                    end

                    RenderStepped:Wait()
                end

                StopTouch()
                Library:AttemptSave(Idx, ColorPicker)
            end
        end)

        UpdateChromaBtn()

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor

        if false and Info.Transparency then
            TransparencyBoxOuter = Library:Create('Frame', {
                BorderColor3 = Color3.new(0, 0, 0),
                Position = UDim2.fromOffset(4, 251),
                Size = UDim2.new(1, -8, 0, 15),
                ZIndex = 19,
                Parent = PickerFrameInner,
            })

            TransparencyBoxInner = Library:Create('Frame', {
                BackgroundColor3 = ColorPicker.Value,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 19,
                Parent = TransparencyBoxOuter,
            })

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = 'OutlineColor' })

            Library:Create('ImageLabel', {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 1, 0),
                Image = 'http://www.roblox.com/asset/?id=12978095818',
                ZIndex = 20,
                Parent = TransparencyBoxInner,
            })

            TransparencyCursor = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(1, 1, 1),
                AnchorPoint = Vector2.new(0.5, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.new(0, 1, 1, 0),
                ZIndex = 21,
                Parent = TransparencyBoxInner,
            })
        end

        local _DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14),
            Position = UDim2.fromOffset(5, 5),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextSize = 14,
            Text = ColorPicker.Title, --Info.Default;
            TextWrapped = false,
            ZIndex = 16,
            Parent = PickerFrameInner,
        })

        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create('Frame', {
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                PopupAnchor = DisplayFrame,
                Parent = ScreenGui,
            })

            ContextMenu.Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 15,
                Parent = ContextMenu.Container,
            })

            Library:Create('UIListLayout', {
                Name = 'Layout',
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = ContextMenu.Inner,
            })

            Library:Create('UIPadding', {
                Name = 'Padding',
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            })

            local function updateMenuPosition()
                ContextMenu.Container.Position = Library:GetPopupPosition(
                    DisplayFrame.AbsolutePosition - ScreenGui.AbsolutePosition, DisplayFrame.AbsoluteSize,
                    ContextMenu.Container.AbsoluteSize, ScreenGui.AbsoluteSize)
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA('TextLabel') then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size =
                    UDim2.fromOffset(menuWidth + 8, ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4)
            end

            Library:BindPopupPosition(DisplayFrame, ContextMenu.Container, updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = 'BackgroundColor',
                BorderColor3 = 'OutlineColor',
            })

            function ContextMenu:Show()
                Library:ClosePopups(Library:GetSettingsBox(DisplayFrame))
                self.Container.Visible = true
            end

            function ContextMenu:Hide()
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if type(Callback) ~= 'function' then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false,
                    Size = UDim2.new(1, 0, 0, 15),
                    TextSize = 13,
                    Text = Str,
                    ZIndex = 16,
                    Parent = self.Inner,
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                Library:OnHighlight(Button, Button, { TextColor3 = 'AccentColor' }, { TextColor3 = 'FontColor' })

                Button.InputBegan:Connect(function(Input)
                    if not Library:IsClickInput(Input) then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption('Copy color', function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify('Copied color!', 2)
            end)

            ContextMenu:AddOption('Paste color', function()
                if not Library.ColorClipboard then
                    return Library:Notify('You have not copied a color!', 2)
                end
                ColorPicker:SetValueRGB(Library.ColorClipboard)
                return nil
            end)

            ContextMenu:AddOption('Copy HEX', function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify('Copied hex code to clipboard!', 2)
            end)

            ContextMenu:AddOption('Copy RGB', function()
                pcall(
                    setclipboard,
                    table.concat({
                        math.floor(ColorPicker.Value.R * 255),
                        math.floor(ColorPicker.Value.G * 255),
                        math.floor(ColorPicker.Value.B * 255),
                    }, ', ')
                )
                Library:Notify('Copied RGB values to clipboard!', 2)
            end)
        end

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })
        Library:AddToRegistry(Highlight, { BackgroundColor3 = 'AccentColor' })
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        Library:AddToRegistry(RgbBox, { TextColor3 = 'FontColor' })
        Library:AddToRegistry(HueBox, { TextColor3 = 'FontColor' })

        local SequenceTable = {}

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
        end

        local _HueSelectorGradient = Library:Create('UIGradient', {
            Color = ColorSequence.new(SequenceTable),
            Rotation = 90,
            Parent = HueSelectorInner,
        })

        HueBox.FocusLost:Connect(function(enter)
            if ColorPicker.RgbEnabled then
                ColorPicker.RgbEnabled = false
                StopRgb()
                UpdateRgbBtn()
            end

            if ColorPicker.GradientEnabled then
                ColorPicker.GradientEnabled = false
                StopGrad()
                UpdateGradBtn()
            end

            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == 'Color3' then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if ColorPicker.RgbEnabled then
                ColorPicker.RgbEnabled = false
                StopRgb()
                UpdateRgbBtn()
            end

            if ColorPicker.GradientEnabled then
                ColorPicker.GradientEnabled = false
                StopGrad()
                UpdateGradBtn()
            end

            if enter then
                local r, g, b = RgbBox.Text:match('(%d+),%s*(%d+),%s*(%d+)')
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        local function UpdatePickerVisuals()
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0)
            end

            TransInner.BackgroundColor3 = ColorPicker.Value
            TransCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0)

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0)
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0)

            HueBox.Text = '#' .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({
                math.floor(ColorPicker.Value.R * 255),
                math.floor(ColorPicker.Value.G * 255),
                math.floor(ColorPicker.Value.B * 255),
            }, ', ')
        end
        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
            Library:Create(ColorPreview, {
                BackgroundColor3 = ColorPicker.Value,
                BackgroundTransparency = ColorPicker.Transparency,
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value),
            })
            if PickerFrameOuter.Visible then
                UpdatePickerVisuals()
            end
            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value, ColorPicker.Transparency)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value, ColorPicker.Transparency)
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
            Func(ColorPicker.Value, ColorPicker.Transparency)
        end

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == 'Color' then
                    Frame.Visible = false
                    Library.OpenedFrames[Frame] = nil
                end
            end

            UpdatePickerVisuals()
            UpdatePickerPosition()
            PickerFrameOuter.Visible = true
            Library.OpenedFrames[PickerFrameOuter] = true
        end

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false
            Library.OpenedFrames[PickerFrameOuter] = nil
        end

        function ColorPicker:SetValue(HSV, Transparency)
            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

            if Transparency ~= nil then ColorPicker.Transparency = math.clamp(Transparency, 0, 1) end
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            if Transparency ~= nil then ColorPicker.Transparency = math.clamp(Transparency, 0, 1) end
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()
        end

        SatVibMap.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) then
                if ColorPicker.RgbEnabled then
                    ColorPicker.RgbEnabled = false
                    StopRgb()
                    UpdateRgbBtn()
                end

                if ColorPicker.GradientEnabled then
                    ColorPicker.GradientEnabled = false
                    StopGrad()
                    UpdateGradBtn()
                end

                local GetTouch, StopTouch = Library:TrackTouch(Input)

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil do
                    local Active = GetTouch()
                    local PX = Active and Active.Position.X or Mouse.X
                    local PY = Active and Active.Position.Y or Mouse.Y
                    local MinX = SatVibMap.AbsolutePosition.X
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X
                    local MouseX = math.clamp(PX, MinX, MaxX)

                    local MinY = SatVibMap.AbsolutePosition.Y
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y
                    local MouseY = math.clamp(PY, MinY, MaxY)

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX)
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RenderStepped:Wait()
                end

                StopTouch()
                Library:AttemptSave(Idx, ColorPicker)
            end
        end)

        HueSelectorInner.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) then
                if ColorPicker.RgbEnabled then
                    ColorPicker.RgbEnabled = false
                    StopRgb()
                    UpdateRgbBtn()
                end

                if ColorPicker.GradientEnabled then
                    ColorPicker.GradientEnabled = false
                    StopGrad()
                    UpdateGradBtn()
                end

                local GetTouch, StopTouch = Library:TrackTouch(Input)

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil do
                    local Active = GetTouch()
                    local PY = Active and Active.Position.Y or Mouse.Y
                    local MinY = HueSelectorInner.AbsolutePosition.Y
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y
                    local MouseY = math.clamp(PY, MinY, MaxY)

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RenderStepped:Wait()
                end

                StopTouch()
                Library:AttemptSave(Idx, ColorPicker)
            end
        end)

        DisplayFrame.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) and not Library:MouseIsOverOpenedFrame(DisplayFrame) then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end
            elseif
                Input.UserInputType == Enum.UserInputType.MouseButton2
                and not Library:MouseIsOverOpenedFrame(DisplayFrame)
            then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end)

        if TransparencyBoxInner then
            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if Library:IsClickInput(Input) then
                    if ColorPicker.RgbEnabled then
                        ColorPicker.RgbEnabled = false
                        StopRgb()
                        UpdateRgbBtn()
                    end

                    if ColorPicker.GradientEnabled then
                        ColorPicker.GradientEnabled = false
                        StopGrad()
                        UpdateGradBtn()
                    end

                    local GetTouch, StopTouch = Library:TrackTouch(Input)

                    while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or GetTouch() ~= nil do
                        local Active = GetTouch()
                        local PX = Active and Active.Position.X or Mouse.X
                        local MinX = TransparencyBoxInner.AbsolutePosition.X
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X
                        local MouseX = math.clamp(PX, MinX, MaxX)

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX))

                        ColorPicker:Display()

                        RenderStepped:Wait()
                    end

                    StopTouch()
                    Library:AttemptSave(Idx, ColorPicker)
                end
            end)
        end

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if
                ContextMenu.Container.Visible
                and (Library:IsClickInput(Input) or Input.UserInputType == Enum.UserInputType.MouseButton2)
            then
                if
                    not Library:IsMouseOverFrame(ContextMenu.Container) and not Library:IsMouseOverFrame(DisplayFrame)
                then
                    ContextMenu:Hide()
                end
            end
        end))

        ColorPicker:Display()
        ColorPicker.DisplayFrame = DisplayFrame

        Options[Idx] = ColorPicker
        Library:RegisterControl(Idx, ColorPicker, self, Info.Text, self.TextLabel)

        return self
    end

    function Funcs:AddKeyPicker(Idx, Info)
        if self.EnsureAddonLayout then self:EnsureAddonLayout() end
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        local _Container = self.Container

        assert(Info.Default, 'AddKeyPicker: Missing default value.')

        local KeyPicker: { [string]: any } = {
            Value = Info.Default,
            Toggled = false,
            Mode = Info.Mode or 'Toggle', -- Always, Toggle, Hold
            Type = 'KeyPicker',
            Callback = Info.Callback or function(Value) end,
            ChangedCallback = Info.ChangedCallback or function(New) end,

            SyncToggleState = Info.SyncToggleState or false,
            AllowWhileTyping = Info.AllowWhileTyping or false,
        }

        if KeyPicker.SyncToggleState then
            Info.Modes = { 'Toggle' }
            Info.Mode = 'Toggle'
        end

        local PickOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(0, 26, 0, 13),
            ZIndex = 6,
            Parent = ToggleLabel,
        })

        local PickInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 7,
            Parent = PickOuter,
        })
        Library:StyleControl(PickOuter, PickInner, 4)

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = 'BackgroundColor',
            BorderColor3 = 'OutlineColor',
        })

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = Library.UIFontSize,
            Text = Info.Default,
            TextWrapped = true,
            ZIndex = 8,
            Parent = PickInner,
        })
        DisplayLabel.TextWrapped = false
        ToggleLabel.ClipsDescendants = false
        local function ResizeChip()
            local Text = DisplayLabel.Text
            if Text == '' or Text:match('^%.+$') then
                Text = 'None'
            end
            local Width = Library:GetTextBounds(Text, DisplayLabel.Font, DisplayLabel.TextSize)
            PickOuter.Size = UDim2.new(0, math.clamp(math.ceil(Width) + 10, 26, 96), 0, 13)
        end
        DisplayLabel:GetPropertyChangedSignal('Text'):Connect(ResizeChip)
        DisplayLabel:GetPropertyChangedSignal('Font'):Connect(ResizeChip)
        ResizeChip()

        local ModeSelectOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromOffset(
                ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4,
                ToggleLabel.AbsolutePosition.Y + 1
            ),
            Size = UDim2.new(0, 60, 0, 45 + 2),
            Visible = false,
            ZIndex = 14,
            PopupAnchor = PickOuter,
            Parent = ScreenGui,
        })

        Library:BindPopupPosition(ToggleLabel, ModeSelectOuter, function()
            ModeSelectOuter.Position = UDim2.fromOffset(
                ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4,
                ToggleLabel.AbsolutePosition.Y + 1
            )
        end)

        local ModeSelectInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 15,
            Parent = ModeSelectOuter,
        })
        Library:StyleControl(ModeSelectOuter, ModeSelectInner, 4)

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = 'BackgroundColor',
            BorderColor3 = 'OutlineColor',
        })

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ModeSelectInner,
        })

local KeyRow = Library:Create('Frame', {
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 15),
    Visible = false,
    ZIndex = 110,
    Parent = Library.KeybindContainer,
})
local KeyName = Library:CreateLabel({
    Name = 'Name',
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, -94, 1, 0),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 111,
    Parent = KeyRow,
}, true)
Library:RemoveFromRegistry(KeyName)
KeyName.Font = Library.Font
if Library.UIFontName == 'JetBrains Mono Nerd' and Library.NerdFontFace then
    pcall(function()
        KeyName.FontFace = Library.NerdFontFace
    end)
end
KeyName.TextColor3 = Color3.fromRGB(225, 225, 230)
KeyPicker.Row = KeyRow
KeyPicker.NameLabel = KeyName

local KeyBinding = Library:CreateLabel({
    Visible = false,
    Name = 'Binding',
    AnchorPoint = Vector2.new(1, 0),
    BackgroundTransparency = 1,
    Position = UDim2.fromScale(1, 0),
    Size = UDim2.new(0, 88, 1, 0),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 111,
    Parent = KeyRow,
})
KeyBinding.Font = Library.Font
if Library.UIFontName == 'JetBrains Mono Nerd' and Library.NerdFontFace then
    pcall(function()
        KeyBinding.FontFace = Library.NerdFontFace
    end)
end
KeyBinding.TextColor3 = Color3.fromRGB(150, 150, 155)
local KeyState = Library:Create('Frame', {
    Visible = false,
    Name = 'State',
    Position = UDim2.fromOffset(0, 7),
    Size = UDim2.fromOffset(4, 4),
    BorderSizePixel = 0,
    BackgroundColor3 = Library.AccentColor,
    ZIndex = 111,
    Parent = KeyRow,
})
Library:AddToRegistry(KeyState, { BackgroundColor3 = 'AccentColor' })
        local Modes = Info.Modes or { 'Always', 'Toggle', 'Hold' }
        local ModeButtons = {}

        for Idx, Mode in next, Modes do
            local ModeButton = {}

            local Label = Library:CreateLabel({
                Active = false,
                Size = UDim2.new(1, 0, 0, 15),
                TextSize = 13,
                Text = Mode,
                ZIndex = 16,
                Parent = ModeSelectInner,
            })

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Label.TextColor3 = Library.AccentColor
                Library.RegistryMap[Label].Properties.TextColor3 = 'AccentColor'

                ModeSelectOuter.Visible = false
                if KeyPicker.Update then
                    KeyPicker:Update()
                end
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Label.TextColor3 = Library.FontColor
                Library.RegistryMap[Label].Properties.TextColor3 = 'FontColor'
            end

            Label.InputBegan:Connect(function(Input)
                if Library:IsClickInput(Input) then
                    Library:ConsumeInput(Input)
                    ModeButton:Select()
                    Library:AttemptSave(Idx, KeyPicker)
                end
            end)

            if Mode == KeyPicker.Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

function KeyPicker:Update()
    if Info.NoUI then
        return
    end
    local State = KeyPicker:GetState()
    local RawName = tostring(Info.Text or 'bind')
    local Key = tostring(KeyPicker.Value or 'None')
    if
        KeyPicker.DisplayState == State
        and KeyPicker.DisplayMode == KeyPicker.Mode
        and KeyPicker.DisplayName == RawName
        and KeyPicker.DisplayKey == Key
        and KeyPicker.DisplayInactive == Library.KeybindShowInactive
    then
        return
    end
    KeyPicker.DisplayInactive = Library.KeybindShowInactive
    KeyPicker.DisplayState, KeyPicker.DisplayMode, KeyPicker.DisplayName, KeyPicker.DisplayKey =
        State, KeyPicker.Mode, RawName, Key
    KeyName.Text = RawName:lower() .. ' - ' .. Key:lower()
    KeyBinding.Text = '[' .. tostring(KeyPicker.Mode):lower() .. ']'
    KeyBinding.Visible = true
    KeyRow.Visible = (State == true or Library.KeybindShowInactive == true)
        and ((Key ~= 'None' and Key ~= '') or KeyPicker.Mode == 'Always')
    KeyName.TextTransparency = State and 0 or 0.5
    KeyBinding.TextTransparency = State and 0.15 or 0.6
    KeyState.BackgroundTransparency = State and 0 or 0.75
    Library:QueueKeybindLayout()
end
        function KeyPicker:GetState()
            if ParentObj and ParentObj.Type == 'Toggle' and not ParentObj.Value then
                return false
            end

            if KeyPicker.Mode == 'Always' then
                return true
            end

            if not KeyPicker.AllowWhileTyping and InputService:GetFocusedTextBox() then
                return false
            end

            if KeyPicker.Mode == 'Hold' then
                if KeyPicker.Value == 'None' then
                    return false
                end

                local Key = KeyPicker.Value

                if Key == 'MB1' or Key == 'MB2' then
                    return Key == 'MB1' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                        or Key == 'MB2' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                else
                    return InputService:IsKeyDown(Enum.KeyCode[KeyPicker.Value])
                end
            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:SetValue(Data)
            if type(Data) ~= 'table' then
                return
            end
            local Key, Mode = Data[1], Data[2]
            if type(Key) ~= 'string' or Key == '' then
                Key = 'None'
            end
            DisplayLabel.Text = Key
            KeyPicker.Value = Key
            if Mode ~= nil and ModeButtons[Mode] ~= nil then
                ModeButtons[Mode]:Select()
            end
            KeyPicker:Update()
        end

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:DoClick()
            if ParentObj.Type == 'Toggle' and KeyPicker.SyncToggleState then
                ParentObj:SetValue(not ParentObj.Value)
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)
        end

        local Picking = false

        PickOuter.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) and not Library:MouseIsOverOpenedFrame(PickOuter) then
                if Picking or Library.Unloaded or Library.Unloading then return end
                Picking = true

                DisplayLabel.Text = ''

                local Break, Event, Destroying
                local Text = ''
                local function finishPicking()
                    Break = true
                    Picking = false
                    if Event then Event:Disconnect(); Event = nil end
                    if Destroying then Destroying:Disconnect(); Destroying = nil end
                end
                Destroying = PickOuter.Destroying:Connect(finishPicking)

                task.spawn(function()
                    while not Break and not Library.Unloaded and not Library.Unloading and PickOuter.Parent do
                        if Text == '...' then
                            Text = ''
                        end

                        Text = Text .. '.'
                        DisplayLabel.Text = Text

                        task.wait(0.4)
                    end
                end)

                task.wait(0.2)

                if Break or Library.Unloaded or Library.Unloading or not PickOuter.Parent then
                    finishPicking()
                    return
                end
                Event = Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
                    if Library.Unloaded or Library.Unloading then finishPicking(); return end
                    if Library.ConfirmBlocker then return end
                    local Key

                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        Key = Input.KeyCode.Name
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                        Key = 'MB1'
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                        Key = 'MB2'
                    end

                    if not Key then return end
                    finishPicking()

                    DisplayLabel.Text = Key
                    KeyPicker.Value = Key

                    Library:SafeCallback(KeyPicker.ChangedCallback, Input.KeyCode or Input.UserInputType)
                    Library:SafeCallback(KeyPicker.Changed, Input.KeyCode or Input.UserInputType)

                    Library:AttemptSave(Idx, KeyPicker)

                end))
            elseif
                Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame(PickOuter)
            then
                Library:ClosePopups(Library:GetSettingsBox(PickOuter))
                ModeSelectOuter.Visible = true
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed)
            if Library.ConfirmBlocker then return end
            local BindInput = Input.UserInputType == Enum.UserInputType.Keyboard
                or Input.UserInputType == Enum.UserInputType.MouseButton1
                or Input.UserInputType == Enum.UserInputType.MouseButton2
            if not Picking and BindInput then
                local Typing = Processed or InputService:GetFocusedTextBox() ~= nil

                if (not Typing) or KeyPicker.AllowWhileTyping then
                    if KeyPicker.Mode == 'Toggle' then
                        local ParentOff = ParentObj
                            and ParentObj.Type == 'Toggle'
                            and not ParentObj.Value
                            and not KeyPicker.SyncToggleState
                        if not ParentOff then
                            local Key = KeyPicker.Value

                            if Key == 'MB1' or Key == 'MB2' then
                                if
                                    Key == 'MB1' and Input.UserInputType == Enum.UserInputType.MouseButton1
                                    or Key == 'MB2' and Input.UserInputType == Enum.UserInputType.MouseButton2
                                then
                                    KeyPicker.Toggled = not KeyPicker.Toggled
                                    KeyPicker:DoClick()
                                end
                            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                                if Input.KeyCode.Name == Key then
                                    KeyPicker.Toggled = not KeyPicker.Toggled
                                    KeyPicker:DoClick()
                                end
                            end
                        end
                    end
                end

                KeyPicker:Update()
            end

            if ModeSelectOuter.Visible and Library:IsClickInput(Input) then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize
                local P = Input.Position

                if
                    P.X < AbsPos.X
                    or P.X > AbsPos.X + AbsSize.X
                    or P.Y < (AbsPos.Y - 20 - 1)
                    or P.Y > AbsPos.Y + AbsSize.Y
                then
                    ModeSelectOuter.Visible = false
                end
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if
                not Picking
                and (
                    Input.UserInputType == Enum.UserInputType.Keyboard
                    or Input.UserInputType == Enum.UserInputType.MouseButton1
                    or Input.UserInputType == Enum.UserInputType.MouseButton2
                )
            then
                KeyPicker:Update()
            end
        end))

        KeyPicker:Update()

        Options[Idx] = KeyPicker
        Library:RegisterControl(Idx, KeyPicker, self, Info.Text, self.TextLabel)

        return self
    end

    function Funcs:AddButton(Idx, Info)
        if self.EnsureAddonLayout then self:EnsureAddonLayout() end
        local ParentObj = self
        local ToggleLabel = self.TextLabel

        local Text
        local Func
        local Tooltip

        if type(Idx) == 'table' then
            Text = Idx.Text
            Func = Idx.Func
            Tooltip = Idx.Tooltip
        elseif type(Idx) == 'string' and type(Info) == 'function' then
            Text = Idx
            Func = Info
        elseif type(Idx) == 'string' and type(Info) == 'table' then
            Text = Idx
            Func = Info.Func
            Tooltip = Info.Tooltip
        end

        assert(type(Text) == 'string', 'AddButton: Missing `Text` string.')
        Text = Text:lower()
        assert(type(Func) == 'function', 'AddButton: `Func` callback is missing.')

        local XSize = select(1, Library:GetTextBounds(Text, Library.Font, 13)) + 12

        if XSize < 28 then
            XSize = 28
        end

        local ButtonOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(0, XSize, 0, 15),
            ZIndex = 6,
            Parent = ToggleLabel,
        })

        local ButtonInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 7,
            Parent = ButtonOuter,
        })
        Library:StyleControl(ButtonOuter, ButtonInner, 4)

        Library:AddToRegistry(ButtonInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local ButtonLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = 13,
            Text = Text,
            ZIndex = 8,
            Parent = ButtonInner,
        })

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
            }),
            Rotation = 90,
            Parent = ButtonInner,
        })

        Library:OnHighlight(ButtonOuter, ButtonOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
        Library:StyleActionButton(ButtonOuter, ButtonInner, ButtonLabel)

        if type(Tooltip) == 'string' then
            Library:AddToolTip(Tooltip, ButtonOuter)
        end

        ButtonOuter.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) and not Library:MouseIsOverOpenedFrame(ButtonOuter) then
                Library:SafeCallback(Func)
            end
        end)

        local Button: { [string]: any } = {
            Type = 'Button',
            Outer = ButtonOuter,
            Inner = ButtonInner,
            Label = ButtonLabel,
            Func = Func,
        }

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, Button)
        end

        return ParentObj
    end

    function Funcs:AddSettings(info)
        return self.Owner:AddSettingsBox(self, info)
    end

    -- Mount a dropdown as a right-side addon on this control (toggle on the left,
    -- dropdown on the right of it, on a single compact row).
    function Funcs:AddDropdown(Idx, Info)
        local Control = self
        local Groupbox = Control.Owner
        assert(Groupbox and Groupbox.Container, 'AddDropdown: this control has no owner groupbox.')

        Info = table.clone(Info)
        Info.Compact = true
        local AddonWidth = Info.AddonWidth or 132
        Info.AddonWidth = nil

        local Container = Groupbox.Container
        local existing = {}
        for _, child in ipairs(Container:GetChildren()) do
            existing[child] = true
        end

        -- Build a plain dropdown without the workspace label/field row wrapper, so
        -- only its field exists to lift into the addon slot.
        local prevWorkspace = Library.WorkspaceEnabled
        Library.WorkspaceEnabled = false
        local ok, Dropdown = pcall(Groupbox.AddDropdown, Groupbox, Idx, Info)
        Library.WorkspaceEnabled = prevWorkspace
        if not ok then error(Dropdown, 2) end

        local Field = Dropdown.DropdownOuter
        for _, child in ipairs(Container:GetChildren()) do
            if not existing[child] and child ~= Field then
                child:Destroy()
            end
        end

        if Control.EnsureAddonLayout then
            Control:EnsureAddonLayout()
        end
        Control.TextLabel.ClipsDescendants = false
        Field.Parent = Control.TextLabel
        Field.LayoutOrder = -1
        local FieldInner = Field:FindFirstChildWhichIsA('Frame')
        if FieldInner then
            local edge = Field:FindFirstChild('ControlEdge')
            if edge then edge:Destroy() end
            FieldInner.Position, FieldInner.Size = UDim2.fromOffset(1, 1), UDim2.new(1, -2, 1, -2)
        end

        local function reflow()
            local height = math.max(16, Library.UIFontSize + 3)
            Field.Size = UDim2.fromOffset(AddonWidth, height)
            if Control.ToggleOuter then
                Control.ToggleOuter.Size = UDim2.new(1, 0, 0, height + 2)
            elseif Control.TextLabel then
                Control.TextLabel.Size = UDim2.new(1, 0, 0, height + 2)
            end
            if Groupbox.Resize then
                Groupbox:Resize()
            end
        end
        Library.WorkspaceRows = Library.WorkspaceRows or setmetatable({}, { __mode = 'k' })
        Library.WorkspaceRows[Field] = reflow
        reflow()

        Dropdown.AddonHost, Control.HasDropdown = Control, true
        return Dropdown
    end

    BaseAddons.__index = Funcs
end

local BaseGroupbox = {}

do
    local Funcs = {}

    function Funcs:AddBlank(Size)
        if Library.ClassicEnabled then
            return
        end
        local Groupbox = self
        local Container = Groupbox.Container

        Library:Create('Frame', {
            Name = 'ControlSpacer',
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Size),
            ZIndex = 1,
            Parent = Container,
        })
    end

    function Funcs:AddLabel(Text, DoesWrap)
        self.PendingSlider = nil
        local Label: { [string]: any } = {}

        local Groupbox = self
        local Container = Groupbox.Container

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15),
            TextSize = 14,
            Text = Text,
            TextWrapped = DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 5,
            Parent = Container,
        })

        local measuredWidth
        local function resizeWrapped()
            if Library.Unloaded or not TextLabel.Parent then
                return
            end
            local absoluteSize = TextLabel.AbsoluteSize
            if typeof(absoluteSize) ~= 'Vector2' then
                return
            end
            local width = absoluteSize.X / math.max(Library.UIScale or 1, 0.01)
            if width < 80 then
                width = 300
            end
            measuredWidth = width
            local height =
                select(2, Library:GetTextBounds(TextLabel.Text, Library.Font, 14, Vector2.new(width, math.huge)))
            TextLabel.Size = UDim2.new(1, 0, 0, math.max(Library.ClassicEnabled and 16 or Library.WorkspaceEnabled and 20 or 15, height))
        end
        if DoesWrap then
            resizeWrapped()
            Library:GiveSignal(TextLabel:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
                if Library.Unloaded or not TextLabel.Parent then
                    return
                end
                local absoluteSize = TextLabel.AbsoluteSize
                if typeof(absoluteSize) ~= 'Vector2' then
                    return
                end
                local width = absoluteSize.X / math.max(Library.UIScale or 1, 0.01)
                if width >= 80 and math.abs(width - (measuredWidth or 0)) > 1 then
                    resizeWrapped()
                    Groupbox:Resize()
                end
            end))
        else
            Library:Create('UIListLayout', {
                Padding = UDim.new(0, 4),
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = TextLabel,
            })
        end

        Label.TextLabel = TextLabel
        Label.Container = Container
        Label.ControlGroup = Groupbox

        function Label:SetText(Text)
            TextLabel.Text = Text

            if DoesWrap then
                resizeWrapped()
            end

            Groupbox:Resize()
        end

        if not DoesWrap then
            setmetatable(Label, BaseAddons)
        end

        Groupbox:AddBlank(4)
        Groupbox:Resize()

        return Label
    end

    function Funcs:AddButton(...)
        -- TODO: Eventually redo this
        local Button: { [string]: any } = {}
        local function ProcessButtonParams(Class, Obj, ...)
            local Props = select(1, ...)
            if type(Props) == 'table' then
                Obj.Text = Props.Text
                Obj.Func = Props.Func
                Obj.DoubleClick = Props.DoubleClick
                Obj.Tooltip = Props.Tooltip
            else
                Obj.Text = select(1, ...)
                Obj.Func = select(2, ...)
            end

            if Obj.Text ~= nil then
                Obj.Text = tostring(Obj.Text):lower()
            end

            assert(type(Obj.Func) == 'function', 'AddButton: `Func` callback is missing.')
        end

        ProcessButtonParams('Button', Button, ...)

        local Groupbox = self
        local Container = Groupbox.Container

        local function CreateBaseButton(Button)
            local Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.new(1, -4, 0, 24),
                ZIndex = 5,
                SettingsLayer = Library:GetSettingsLayer(Container),
            })

            local Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 6,
                Parent = Outer,
            })
            Library:StyleControl(Outer, Inner, 4)

            local Label = Library:CreateLabel({
                Position = UDim2.new(0, 6, 0, 0),
                Size = UDim2.new(1, -12, 1, 0),
                TextSize = 14,
                TextWrapped = false,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = Button.Text,
                ZIndex = 6,
                Parent = Inner,
            })

            if not Inner:FindFirstChildOfClass('UIGradient') then
                Library:Create('UIGradient', {
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
                    }),
                    Rotation = 90,
                    Parent = Inner,
                })
            end

            Library:AddToRegistry(Outer, {
                BorderColor3 = 'Black',
            })

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = 'MainColor',
                BorderColor3 = 'OutlineColor',
            })

            Library:OnHighlight(Outer, Outer, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

            Library:StyleActionButton(Outer, Inner, Label)
            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new('BindableEvent')
                local finished = false
                local function Resolve(value)
                    if finished then
                        return
                    end
                    finished = true
                    bindable:Fire(value)
                end
                local connection = event:Once(function(...)
                    Resolve(type(validator) == 'function' and validator(...) or false)
                end)
                task.delay(timeout, function()
                    Resolve(false)
                end)
                local result = bindable.Event:Wait()
                connection:Disconnect()
                bindable:Destroy()
                return result
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame(Button.Outer) then
                    return false
                end

                if not Library:IsClickInput(Input) then
                    return false
                end

                return true
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if not ValidateClick(Input) then
                    return
                end
                if Button.Locked then
                    return
                end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'AccentColor' })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = 'are you sure?'
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'FontColor' })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, 'Locked', false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddTooltip(tooltip)
            if type(tooltip) == 'string' then
                Library:AddToolTip(tooltip, self.Outer)
            end
            return self
        end

        function Button:AddButton(...)
            local SubButton = {}

            ProcessButtonParams('SubButton', SubButton, ...)

            self.Outer.Size = UDim2.new(0.5, -4, 0, 24)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 4, 0, 0)
            SubButton.Outer.Size = UDim2.fromScale(1, 1)
            SubButton.Outer.Parent = self.Outer

            function SubButton:AddTooltip(tooltip)
                if type(tooltip) == 'string' then
                    Library:AddToolTip(tooltip, self.Outer)
                end
                return SubButton
            end

            if type(SubButton.Tooltip) == 'string' then
                SubButton:AddTooltip(SubButton.Tooltip)
            end

            InitEvents(SubButton)
            return SubButton
        end

        if type(Button.Tooltip) == 'string' then
            Button:AddTooltip(Button.Tooltip)
        end

        Groupbox:AddBlank(4)
        Groupbox:Resize()

        return Button
    end

    function Funcs:AddDivider()
        self.PendingSlider = nil
        local Groupbox = self
        local Container = self.Container

        local _Divider = {
            Type = 'Divider',
        }

        Groupbox:AddBlank(2)
        local DividerOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, 0, 0, Library.ClassicEnabled and 9 or 5),
            ZIndex = 5,
            Parent = Container,
        })

        local DividerInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 6,
            Parent = DividerOuter,
        })
        Library:StyleControl(DividerOuter, DividerInner, 4)
        Library:InsetRow(DividerOuter)

        Library:AddToRegistry(DividerOuter, {
            BorderColor3 = 'Black',
        })

        Library:AddToRegistry(DividerInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        Groupbox:AddBlank(9)
        Groupbox:Resize()
    end

    function Funcs:AddInput(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Textbox: { [string]: any } = {
            Value = Info.Default or '',
            Numeric = Info.Numeric or false,
            Finished = Info.Finished or false,
            Type = 'Input',
            Callback = Info.Callback or function(Value) end,
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15),
            TextSize = 14,
            Text = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 5,
            Parent = Container,
        })

        Groupbox:AddBlank(1)

        local TextBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, -4, 0, 20),
            ZIndex = 5,
            Parent = Container,
        })

        local TextBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 6,
            Parent = TextBoxOuter,
        })
        Library:StyleControl(TextBoxOuter, TextBoxInner, 4)

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        Library:OnHighlight(TextBoxOuter, TextBoxOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, TextBoxOuter)
        end

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
            }),
            Rotation = 90,
            Parent = TextBoxInner,
        })

        local InputContainer = Library:Create('Frame', {
            BackgroundTransparency = 1,
            ClipsDescendants = true,

            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, -5, 1, 0),

            ZIndex = 7,
            Parent = TextBoxInner,
        })

        local Box = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            ClearTextOnFocus = false,

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font,
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
            PlaceholderText = Info.Placeholder or '',

            Text = Info.Default or '',
            TextColor3 = Library.FontColor,
            TextSize = 14,
            TextStrokeTransparency = 0,
            TextXAlignment = Enum.TextXAlignment.Left,

            ZIndex = 7,
            Parent = InputContainer,
        })

        Library:ApplyTextStroke(Box)

        function Textbox:SetValue(Text)
            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Textbox.Numeric then
                if (not tonumber(Text)) and Text:len() > 0 then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text
            Box.Text = Text

            Library:SafeCallback(Textbox.Callback, Textbox.Value)
            Library:SafeCallback(Textbox.Changed, Textbox.Value)
        end

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter and not Info.CommitOnBlur then
                    return
                end

                Textbox:SetValue(Box.Text)
                Library:AttemptSave(Idx, Textbox)
            end)
        else
            Box:GetPropertyChangedSignal('Text'):Connect(function()
                Textbox:SetValue(Box.Text)
                Library:AttemptSave(Idx, Textbox)
            end)
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = InputContainer.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor - 1)
                    local width = Library:GetTextBounds(subtext, Box.Font, Box.TextSize, Library.UnboundedTextResolution)

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING - width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal - width - PADDING - 1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal('Text'):Connect(Update)
        Box:GetPropertyChangedSignal('CursorPosition'):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Library:AddToRegistry(Box, {
            TextColor3 = 'FontColor',
        })

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func
            Func(Textbox.Value)
        end

        function Textbox:OnEnter(Func)
            Box.FocusLost:Connect(function(enter)
                if enter then
                    Func(Textbox.Value)
                end
            end)
        end

        Groupbox:AddBlank(4)
        Groupbox:Resize()

        Options[Idx] = Textbox
        Library:RegisterControl(Idx, Textbox, Groupbox, Info.Text, InputLabel)

        return Textbox
    end

    function Funcs:AddToggle(Idx, Info)
        Info.Default = false
        Info.Tooltip = Library:ResolveControlTooltip(Idx, Info, self)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        Info.Text = tostring(Info.Text):lower()

        local Toggle: { [string]: any } = {
            Value = Info.Default or false,
            Type = 'Toggle',

            Callback = Info.Callback or function(Value) end,
            Addons = {},
            Risky = Info.Risky,
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local ToggleOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, -4, 0, 16),
            ZIndex = 5,
            Parent = Container,
        })
        ToggleOuter:SetAttribute('SortClass', 'toggle')

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = 'Black',
        })

        local ToggleInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 1, 0.5, 0),
            Size = UDim2.fromOffset(10, 10),
            ZIndex = 6,
            Parent = ToggleOuter,
        })

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.fromOffset(24, 0),
            TextTransparency = 1,
            ClipsDescendants = true,
            TextSize = Library.UIFontSize,
            Text = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
            Parent = ToggleOuter,
        })
        for _, Child in ipairs(ToggleLabel:GetChildren()) do
            if Child:IsA('UIStroke') then
                Child.Transparency = 1
            end
        end
        local ToggleText = Library:CreateLabel({
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.fromOffset(24, 0),
            Text = Info.Text,
            TextSize = Library.UIFontSize,
            TextWrapped = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
            Parent = ToggleOuter,
        })
        Library.RegistryMap[ToggleText].Properties.TextColor3 = function()
            return ToggleLabel.TextColor3
        end
        for _, Property in ipairs({ 'Text', 'TextColor3', 'Font', 'TextSize' }) do
            ToggleLabel:GetPropertyChangedSignal(Property):Connect(function()
                ToggleText[Property] = ToggleLabel[Property]
            end)
        end
        ToggleText.Position = UDim2.fromOffset(15, 0)
        local AddonLayout = Library:Create('UIListLayout', {
            Padding = UDim.new(0, 4),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ToggleLabel,
        })

        local ToggleRegion = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 8,
            Parent = ToggleOuter,
        })
        local function UpdateToggleLayout()
            local Scale = math.max(Library.UIScale or 1, 0.01)
            local Width = ToggleOuter.AbsoluteSize.X / Scale
            local AddonWidth = AddonLayout.AbsoluteContentSize.X / Scale
            local Reserved = AddonWidth > 0 and math.ceil(AddonWidth) + 6 or 0
            ToggleText.Size = UDim2.new(0, math.max(0, Width - 15 - Reserved), 1, 0)
            ToggleRegion.Position = UDim2.fromOffset(15, 0)
            ToggleRegion.Size = UDim2.new(0, math.max(0, Width - 15 - Reserved), 1, 0)
        end
        ToggleText.Size = UDim2.new(1, -15, 1, 0)
        ToggleRegion.Position = UDim2.fromOffset(15, 0)
        ToggleRegion.Size = UDim2.new(1, -15, 1, 0)
        function Toggle:EnsureAddonLayout()
            if self.AddonLayoutConnected then return end
            self.AddonLayoutConnected = true
            ToggleOuter:GetPropertyChangedSignal('AbsoluteSize'):Connect(UpdateToggleLayout)
            AddonLayout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(UpdateToggleLayout)
            task.defer(function()
                if ToggleOuter.Parent then UpdateToggleLayout() end
            end)
        end
        Library:StyleControl(ToggleOuter, ToggleInner, 2, ToggleRegion)
        local ToggleThumb = Library:CreateLabel({
            Name = 'ClassicCheck',
            Text = '',
            Font = Enum.Font.GothamBold,
            TextColor3 = Library.BackgroundColor,
            TextSize = 12,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 7,
            Parent = ToggleInner,
        })
        Library:AddToRegistry(ToggleThumb, { TextColor3 = 'BackgroundColor' })
        local TogglePop = Library:Create('UIScale', { Name = 'TogglePop', Parent = ToggleInner, Scale = 1 })
        local function PlayPop()
            if Library.ReducedMotion or not TogglePop.Parent then
                TogglePop.Scale = 1
                return
            end
            TweenService:Create(TogglePop, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.28 }):Play()
            task.delay(0.11, function()
                if TogglePop.Parent then
                    TweenService:Create(TogglePop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end)
        end
        Library:OnHighlight(ToggleRegion, ToggleOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, ToggleRegion)
        end

        function Toggle:Display()
            -- Display also runs on theme refreshes, so the pop is only played when the
            -- value actually moved.
            local Moved = Toggle.ShownValue ~= nil and Toggle.ShownValue ~= Toggle.Value
            Toggle.ShownValue = Toggle.Value
            Library:AnimateControl(ToggleInner, {
                BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.MainColor,
                BorderColor3 = Toggle.Value and Library.AccentColorDark or Library.OutlineColor,
            })

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and 'AccentColor' or 'MainColor'
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and 'AccentColorDark'
                or 'OutlineColor'
            Library:AnimateControl(ToggleThumb, { TextTransparency = Toggle.Value and 0 or 1 }, 0.2)
            if Moved then
                PlayPop()
            end
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func
            Func(Toggle.Value)
        end

        function Toggle:SetValue(Bool, Restoring)
            Bool = not not Bool
            if
                Bool
                and Toggle.Dangerous
                and not Toggle.Value
                and not Restoring
                and not Library.ConfigLoading
                and not Library.ConfirmBypass
            then
                Library:Confirm({
                    Title = 'enable ' .. tostring(Info.Text or Idx) .. '?',
                    Description = Toggle.RiskDescription or Library.RiskDescriptions[Idx]
                        or 'This setting may be noticeable to other players. Do you want to enable it?',
                    OnClose = function(result)
                        if result then
                            Library.ConfirmBypass = true
                            Toggle:SetValue(true)
                            Library.ConfirmBypass = nil
                        end
                    end,
                })
                return
            end

            Toggle.Value = Bool
            Toggle:Display()

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == 'KeyPicker' then
                    if Addon.SyncToggleState then
                        Addon.Toggled = Bool
                    end
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value, Restoring)
            Library:SafeCallback(Toggle.Changed, Toggle.Value)
            Library:UpdateDependencyBoxes(Toggle)
        end

        local function flipSwitch(Input)
            if Library:IsClickInput(Input) and not Library:MouseIsOverOpenedFrame(ToggleRegion) then
                Toggle:SetValue(not Toggle.Value)
                Library:AttemptSave(Idx, Toggle)
            end
        end
        ToggleRegion.InputBegan:Connect(flipSwitch)
        ToggleInner.InputBegan:Connect(flipSwitch)

        local IsDangerous = Info.Dangerous or Info.Risky
        Toggle.Dangerous = IsDangerous and true or false
        Toggle.RiskDescription = Info.RiskDescription or Info.ConfirmationDescription
        function Toggle:SetRiskDescription(description)
            self.RiskDescription = type(description) == 'string' and description or nil
        end
        if IsDangerous then
            Library:RemoveFromRegistry(ToggleLabel)
            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = 'RiskColor' })
            local Warn = Library:Create('Frame', {
                Name = 'RiskBadge',
                BackgroundColor3 = Library.RiskColor,
                BorderSizePixel = 0,
                Size = UDim2.fromOffset(14, 14),
                ZIndex = 6,
                Parent = ToggleLabel,
            })
            Library:Create('Frame', {
                Name = 'RiskShade',
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 0.72,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 4),
                ZIndex = 7,
                Parent = Warn,
            })
            local WarnMark = Library:CreateLabel({
                Name = 'RiskMark',
                Size = UDim2.fromScale(1, 1),
                Text = '!',
                TextSize = 12,
                Font = Enum.Font.GothamBold,
                TextColor3 = Library.MainColor,
                ZIndex = 8,
                Parent = Warn,
            })
            Library:AddToRegistry(Warn, { BackgroundColor3 = 'RiskColor' })
            Library:AddToRegistry(WarnMark, { TextColor3 = 'MainColor' })
            Toggle.WarnLabel = Warn
            Toggle:EnsureAddonLayout()
            function Toggle:SetDangerous(v)
                Toggle.Dangerous = v and true or false
                if v then
                    ToggleLabel.TextColor3 = Library.RiskColor
                    Library.RegistryMap[ToggleLabel].Properties.TextColor3 = 'RiskColor'
                    Warn.Visible = true
                else
                    ToggleLabel.TextColor3 = Library.FontColor
                    Library.RegistryMap[ToggleLabel].Properties.TextColor3 = 'FontColor'
                    Warn.Visible = false
                end
            end
        end

        Toggle:Display()
        Groupbox:AddBlank(Info.BlankSize or 1)
        Groupbox:Resize()

        Toggle.TextLabel = ToggleLabel
        Toggle.VisualTextLabel = ToggleText
        Toggle.Container = Container
        Toggle.Owner = Groupbox
        Toggle.ToggleOuter = ToggleOuter
        Library.WorkspaceRows = Library.WorkspaceRows or setmetatable({}, { __mode = 'k' })
        Library.WorkspaceRows[ToggleOuter] = function()
            if not Toggle.HasDropdown then
                ToggleOuter.Size = UDim2.new(1, 0, 0, math.max(16, Library.UIFontSize + 4))
            end
        end
        Library.WorkspaceRows[ToggleOuter]()
        setmetatable(Toggle, BaseAddons)

        Toggles[Idx] = Toggle
        Library:RegisterControl(Idx, Toggle, Groupbox, Info.Text, ToggleLabel)

        Library:UpdateDependencyBoxes(Toggle)

        return Toggle
    end

    function Funcs:AddSlider(Idx, Info)
        Info.Tooltip = Library:ResolveControlTooltip(Idx, Info, self)
        assert(Info.Default, 'AddSlider: Missing default value.')
        assert(Info.Text, 'AddSlider: Missing slider text.')
        assert(Info.Min, 'AddSlider: Missing minimum value.')
        assert(Info.Max, 'AddSlider: Missing maximum value.')
        assert(Info.Rounding, 'AddSlider: Missing rounding value.')

        Info.Text = tostring(Info.Text):lower()
        local suffix = tostring(Info.Suffix or '')
        local preciseInput = suffix:find('%', 1, true) or suffix:find('px', 1, true)
            or suffix:find('studs', 1, true) or suffix:find('\u{00B0}', 1, true)
            or Info.Text == 'rotation' or Info.Text == 'pitch' or Info.Text == 'yaw' or Info.Text == 'roll'
        if preciseInput then
            Info.Rounding = math.max(Info.Rounding, 3)
            if Info.Step == nil then Info.Step = 1 end
        end


        local Slider: { [string]: any } = {
            Value = Info.Default,
            Default = Info.Default,
            Min = Info.Min,
            Max = Info.Max,
            Rounding = Info.Rounding,
            Step = type(Info.Step) == 'number' and Info.Step > 0 and Info.Step
                or (Info.Max - Info.Min >= 10 and 1 or 10 ^ -math.clamp(Info.Rounding, 0, 10)),
            DragStep = type(Info.DragStep) == 'number' and Info.DragStep > 0 and Info.DragStep or nil,
            ApplyOnRelease = Info.ApplyOnRelease == true,
            Suffix = Info.Suffix or '',
            Text = Info.Text,
            MaxSize = 232,
            Type = 'Slider',
            Callback = Info.Callback or function(Value) end,
        }

        local Groupbox = self
        local Container = Groupbox.Container

        if not Info.Compact then
            Slider.Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10),
                TextSize = 14,
                Text = Info.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                ZIndex = 5,
                Parent = Container,
            })

            Groupbox:AddBlank(3)
        end

        local SliderOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, -4, 0, 13),
            ZIndex = 5,
            Parent = Container,
        })
        SliderOuter:SetAttribute('SortClass', 'slider')

        Slider.Outer = SliderOuter
        Slider.Container = Container
        Slider.Groupbox = Groupbox

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = 'Black',
        })

        local SliderInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 6,
            Parent = SliderOuter,
        })

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local function GetTrackWidth()
            local Width = SliderInner.AbsoluteSize.X
            if Width > 0 then
                Slider.MaxSize = Width
            end
            return Slider.MaxSize
        end
        SliderInner:GetPropertyChangedSignal('AbsoluteSize'):Connect(GetTrackWidth)
        GetTrackWidth()

        local Fill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderColor3 = Library.AccentColorDark,
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 7,
            Parent = SliderInner,
        })

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = 'AccentColor',
            BorderColor3 = 'AccentColorDark',
        })
        Library:StyleSlider(SliderOuter, SliderInner, Fill)

        local HideBorderRight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            ZIndex = 8,
            Parent = Fill,
        })

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = 'AccentColor',
        })

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0),
            TextSize = 14,
            Text = 'infinite',
            ZIndex = 9,
            Parent = SliderInner,
        })

        Library:OnHighlight(SliderOuter, SliderOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, SliderOuter)
        end

        function Slider:UpdateColors()
            Fill.BackgroundColor3 = Library.AccentColor
            Fill.BorderColor3 = Library.AccentColorDark
        end

        function Slider:Display()
            local Suffix = Info.Suffix or ''

            if Info.Compact then
                DisplayLabel.Text = Info.Text .. ': ' .. Slider.Value .. Suffix
            elseif Info.HideMax then
                DisplayLabel.Text = string.format('%s', Slider.Value .. Suffix)
            else
                DisplayLabel.Text = string.format('%s/%s', Slider.Value .. Suffix, Slider.Max .. Suffix)
            end

            local Ratio = math.clamp(Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, 1), 0, 1)
            Fill.Size = UDim2.fromScale(Ratio, 1)

            HideBorderRight.Visible = Ratio > 0 and Ratio < 1
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func
            Func(Slider.Value)
        end

        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value)
            end

            return tonumber(string.format('%.' .. Slider.Rounding .. 'f', Value))
        end

        function Slider:GetValueFromXOffset(X)
            return Round(Library:MapValue(X, 0, GetTrackWidth(), Slider.Min, Slider.Max))
        end

        function Slider:SetValue(Str)
            local Num = tonumber(Str)

            if not Num or Num ~= Num or math.abs(Num) == math.huge then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)
            Num = math.clamp(
                tonumber(string.format('%.' .. math.clamp(Slider.Rounding or 0, 0, 10) .. 'f', Num)) or Num,
                Slider.Min,
                Slider.Max
            )

            Slider.Value = Num
            Slider:Display()

            Library:SafeCallback(Slider.Callback, Slider.Value)
            Library:SafeCallback(Slider.Changed, Slider.Value)
        end

        Library:BindSliderInput(Slider, SliderInner)

        function Slider:AddSlider(Idx, Info)
            Info.Tooltip = Library:ResolveControlTooltip(Idx, Info, Slider.Groupbox)
            if Library.WorkspaceEnabled then
                return Library:PairSliderRows(Slider, Slider.Groupbox:AddSlider(Idx, Info))
            end
            assert(Info.Default, 'AddSlider: Missing default value.')
            assert(Info.Text, 'AddSlider: Missing slider text.')
            assert(Info.Min, 'AddSlider: Missing minimum value.')
            assert(Info.Max, 'AddSlider: Missing maximum value.')
            assert(Info.Rounding, 'AddSlider: Missing rounding value.')

            Info.Text = tostring(Info.Text):lower()

            local Slider2: { [string]: any } = {
                Value = Info.Default,
                Min = Info.Min,
                Max = Info.Max,
                Rounding = Info.Rounding,
                Step = type(Info.Step) == 'number' and Info.Step > 0 and Info.Step
                    or (Info.Max - Info.Min >= 10 and 1 or 10 ^ -math.clamp(Info.Rounding, 0, 10)),
                DragStep = type(Info.DragStep) == 'number' and Info.DragStep > 0 and Info.DragStep or nil,
                ApplyOnRelease = Info.ApplyOnRelease == true,
                Suffix = Info.Suffix or '',
                Text = Info.Text,
                MaxSize = 116,
                Type = 'Slider',
                Callback = Info.Callback or function(Value) end,
            }

            local FirstOuter = Slider.Outer
            local FirstLabel = Slider.Label
            local PairContainer = Slider.Container
            local PairGroupbox = Slider.Groupbox
            local Labeled = (FirstLabel ~= nil) or not Info.Compact

            local Row = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, Labeled and 26 or 13),
                ZIndex = 5,
                Parent = PairContainer,
            })

            local Left = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 0, 0, 0),
                Size = UDim2.new(0.5, -2, 1, 0),
                ZIndex = 5,
                Parent = Row,
            })

            local Right = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 2, 0, 0),
                Size = UDim2.new(0.5, -2, 1, 0),
                ZIndex = 5,
                Parent = Row,
            })

            if FirstLabel then
                FirstLabel.Parent = Left
            end

            FirstOuter.Parent = Left
            FirstOuter.Size = UDim2.new(1, 0, 0, 13)

            FirstOuter.Position = UDim2.fromOffset(0, Labeled and 13 or 0)
            Slider:Display()

            if not Info.Compact then
                Library:CreateLabel({
                    Size = UDim2.new(1, 0, 0, 10),
                    TextSize = 14,
                    Text = Info.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Bottom,
                    ZIndex = 5,
                    Parent = Right,
                })
            end

            local S2Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Position = UDim2.new(0, 0, 0, Labeled and 13 or 0),
                Size = UDim2.new(1, 0, 0, 13),
                ZIndex = 5,
                Parent = Right,
            })

            Library:AddToRegistry(S2Outer, {
                BorderColor3 = 'Black',
            })

            local S2Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 6,
                Parent = S2Outer,
            })

            Library:AddToRegistry(S2Inner, {
                BackgroundColor3 = 'MainColor',
                BorderColor3 = 'OutlineColor',
            })

            local function GetTrackWidth2()
                local Width = S2Inner.AbsoluteSize.X
                if Width > 0 then
                    Slider2.MaxSize = Width
                end
                return Slider2.MaxSize
            end
            S2Inner:GetPropertyChangedSignal('AbsoluteSize'):Connect(GetTrackWidth2)
            GetTrackWidth2()

            local S2Fill = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor,
                BorderColor3 = Library.AccentColorDark,
                Size = UDim2.new(0, 0, 1, 0),
                ZIndex = 7,
                Parent = S2Inner,
            })

            Library:AddToRegistry(S2Fill, {
                BackgroundColor3 = 'AccentColor',
                BorderColor3 = 'AccentColorDark',
            })
            Library:StyleSlider(S2Outer, S2Inner, S2Fill)

            local S2Hide = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.new(0, 1, 1, 0),
                ZIndex = 8,
                Parent = S2Fill,
            })

            Library:AddToRegistry(S2Hide, {
                BackgroundColor3 = 'AccentColor',
            })

            local S2Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0),
                TextSize = 14,
                Text = 'infinite',
                ZIndex = 9,
                Parent = S2Inner,
            })

            Library:OnHighlight(S2Outer, S2Outer, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

            if type(Info.Tooltip) == 'string' then
                Library:AddToolTip(Info.Tooltip, S2Outer)
            end

            function Slider2:UpdateColors()
                S2Fill.BackgroundColor3 = Library.AccentColor
                S2Fill.BorderColor3 = Library.AccentColorDark
            end

            function Slider2:Display()
                local Suffix = Info.Suffix or ''

                if Info.Compact then
                    S2Label.Text = Info.Text .. ': ' .. Slider2.Value .. Suffix
                elseif Info.HideMax then
                    S2Label.Text = string.format('%s', Slider2.Value .. Suffix)
                else
                    S2Label.Text = string.format('%s/%s', Slider2.Value .. Suffix, Slider2.Max .. Suffix)
                end

                local Ratio = math.clamp(Library:MapValue(Slider2.Value, Slider2.Min, Slider2.Max, 0, 1), 0, 1)
                S2Fill.Size = UDim2.fromScale(Ratio, 1)

                S2Hide.Visible = Ratio > 0 and Ratio < 1
            end

            function Slider2:OnChanged(Func)
                Slider2.Changed = Func
                Func(Slider2.Value)
            end

            local function Round2(Value)
                if Slider2.Rounding == 0 then
                    return math.floor(Value)
                end

                return tonumber(string.format('%.' .. Slider2.Rounding .. 'f', Value))
            end

            function Slider2:GetValueFromXOffset(X)
                return Round2(Library:MapValue(X, 0, GetTrackWidth2(), Slider2.Min, Slider2.Max))
            end

            function Slider2:SetValue(Str)
                local Num = tonumber(Str)

                if not Num or Num ~= Num or math.abs(Num) == math.huge then
                    return
                end

                Num = math.clamp(Num, Slider2.Min, Slider2.Max)
                Num = math.clamp(
                    tonumber(string.format('%.' .. math.clamp(Slider2.Rounding or 0, 0, 10) .. 'f', Num)) or Num,
                    Slider2.Min,
                    Slider2.Max
                )

                Slider2.Value = Num
                Slider2:Display()

                Library:SafeCallback(Slider2.Callback, Slider2.Value)
                Library:SafeCallback(Slider2.Changed, Slider2.Value)
            end

            Slider2.Outer = S2Outer
            Library:BindSliderInput(Slider2, S2Inner)

            Slider2.Outer = S2Outer
            Slider2.Container = PairContainer
            Slider2.Groupbox = PairGroupbox

            Slider2:Display()
            PairGroupbox:AddBlank(4)
            PairGroupbox:Resize()

            Options[Idx] = Slider2
            Library:RegisterControl(Idx, Slider2, PairGroupbox, Info.Text, S2Outer)

            return Slider2
        end

        Slider:Display()
        Groupbox:AddBlank(Info.BlankSize or 2)
        Groupbox:Resize()

        Options[Idx] = Slider
        Library:RegisterControl(Idx, Slider, Groupbox, Info.Text, Slider.Label or Slider.Outer)

        return Slider
    end

    function Funcs:AddDropdown(Idx, Info)
        Info = table.clone(Info)
        -- A named default is what a single choice returns to when nothing is selected. AllowNull keeps it blank.
        local Fallback = not Info.AllowNull and not Info.SpecialType and type(Info.Default) == 'string' and Info.Default or nil
        Info.Default = nil
        Info.AllowNull = true
        Info.Tooltip = Library:ResolveControlTooltip(Idx, Info, self)
        if Info.SpecialType == 'Player' then
            Info.Values = GetPlayersString()
            Info.AllowNull = true
        elseif Info.SpecialType == 'Team' then
            Info.Values = GetTeamsString()
            Info.AllowNull = true
        end

        assert(Info.Values, 'AddDropdown: Missing dropdown value list.')
        assert(
            Info.AllowNull or Info.Default,
            'AddDropdown: Missing default value. Pass `AllowNull` as true if this was intentional.'
        )

        if not Info.Text then
            Info.Compact = true
        end

        local Dropdown: { [string]: any } = {
            Values = Info.Values,
            Value = Info.Multi and {} or nil,
            Multi = Info.Multi,
            Type = 'Dropdown',
            Fallback = Fallback,
            SpecialType = Info.SpecialType, -- can be either 'Player' or 'Team'
            Callback = Info.Callback or function(Value) end,
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local RelativeOffset = 0

        if not Info.Compact then
            local _DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10),
                TextSize = 14,
                Text = Info.Text and tostring(Info.Text):lower(),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                ZIndex = 5,
                Parent = Container,
            })

            Groupbox:AddBlank(3)
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA('UIListLayout') then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, -4, 0, 20),
            ZIndex = 5,
            Parent = Container,
        })
        Dropdown.DropdownOuter, Dropdown.Groupbox = DropdownOuter, Groupbox

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = 'Black',
        })

        local DropdownInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 6,
            Parent = DropdownOuter,
        })
        Library:StyleControl(DropdownOuter, DropdownInner, 4)

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local DropdownArrow = Library:Create(Library.ClassicEnabled and 'Frame' or 'ImageLabel', {
            Name = 'DropdownArrow',
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -16, 0.5, 0),
            Size = UDim2.new(0, 12, 0, 12),
            ZIndex = 8,
            Parent = DropdownInner,
        })
        if Library.ClassicEnabled then
            Library:CreateLabel({
                Parent = DropdownArrow,
                Text = '+',
                TextSize = 12,
                Position = UDim2.fromOffset(0, -1),
                Size = UDim2.fromScale(1, 1),
                ZIndex = 9,
            })
        else
            DropdownArrow.Image = 'http://www.roblox.com/asset/?id=6282522798'
        end

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, Info.SpecialType == 'Player' and 20 or 5, 0, 0),
            Size = UDim2.new(1, Info.SpecialType == 'Player' and -40 or -25, 1, 0),
            TextSize = 14,
            Text = '--',
            TextXAlignment = Info.SpecialType == 'Player' and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            TextWrapped = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 7,
            Parent = DropdownInner,
        })
        Library:OnHighlight(DropdownOuter, DropdownOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, DropdownOuter)
        end

        local MAX_DROPDOWN_ITEMS = math.clamp(math.floor(tonumber(Info.MaxVisibleItems) or 8), 1, 50)

        local ListOuter = Library:Create('CanvasGroup', {
            Name = 'DropdownPopup',
            GroupTransparency = 0,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            ZIndex = 20,
            Visible = false,
            PopupAnchor = DropdownOuter,
            Parent = ScreenGui,
        })
        local PopupScale = Library:ApplyScaleTo(ListOuter)

        local ListHeight, ListWidth = MAX_DROPDOWN_ITEMS * 20 + 2, nil
        local function RecalculateListPosition()
            local scale = math.max(PopupScale.Scale, 0.01)
            local Position, Size = Library:GetDropdownLayout(
                DropdownOuter.AbsolutePosition - ScreenGui.AbsolutePosition,
                Vector2.new(math.max(DropdownOuter.AbsoluteSize.X, (ListWidth or 0) * scale), DropdownOuter.AbsoluteSize.Y),
                ListHeight * scale,
                ScreenGui.AbsoluteSize
            )
            ListOuter.Position = Position
            ListOuter.Size = UDim2.fromOffset(Size.X.Offset / scale, Size.Y.Offset / scale)
        end

        local function RecalculateListSize(YSize)
            ListHeight = YSize or ListHeight
            RecalculateListPosition()
        end

        RecalculateListPosition()
        RecalculateListSize()
        PopupScale:GetPropertyChangedSignal('Scale'):Connect(RecalculateListPosition)

        Library:BindPopupPosition(DropdownOuter, ListOuter, RecalculateListPosition)

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 21,
            Parent = ListOuter,
        })
        Library:StyleControl(ListOuter, ListInner, 4)

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 21,
            Parent = ListInner,

            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',

            ScrollBarThickness = 0,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = 'AccentColor',
        })

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 0),
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = Scrolling,
        })

        local RefreshCustomBox
        local Buttons = {}
        local BuiltValues = {}

        function Dropdown:Display()
            for _, Button in pairs(Buttons) do
                Button:UpdateButton()
            end
            local Values = Dropdown.Values
            local Str = ''
            if Info.Multi then
                local SelectedValues = {}
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        SelectedValues[#SelectedValues + 1] = Info.SpecialType == 'Player' and player_dropdown_text(Value) or tostring(Value)
                    end
                end
                Str = table.concat(SelectedValues, ', ')
            else
                Str = Dropdown.Value and (Info.SpecialType == 'Player' and player_dropdown_text(Dropdown.Value) or Dropdown.Value) or ''
            end
            ItemList.Text = Info.SpecialType == 'Player' and (Str == '' and '--' or Str)
                or tostring(Str == '' and '--' or Str):lower()
            if Info.Dangerous then
                ItemList.TextColor3 = Library.RiskColor
                Library.RegistryMap[ItemList].Properties.TextColor3 = 'RiskColor'
            end
            RefreshCustomBox()
        end

        local CustomKey = nil

        for _, V in next, Dropdown.Values do
            if type(V) == 'string' and V:lower() == 'custom' then
                CustomKey = V
                break
            end
        end

        local CustomOuter = nil
        local CustomBox = nil

        if CustomKey ~= nil then
            CustomOuter = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.new(1, -4, 0, 20),
                Visible = false,
                ZIndex = 5,
                Parent = Container,
            })

            local CustomInner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 6,
                Parent = CustomOuter,
            })
            Library:StyleControl(CustomOuter, CustomInner, 4)

            Library:AddToRegistry(CustomInner, {
                BackgroundColor3 = 'MainColor',
                BorderColor3 = 'OutlineColor',
            })

            Library:OnHighlight(CustomOuter, CustomOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

            CustomBox = Library:Create('TextBox', {
                BackgroundTransparency = 1,
                ClearTextOnFocus = false,
                Position = UDim2.new(0, 5, 0, 0),
                Size = UDim2.new(1, -10, 1, 0),
                Font = Library.Font,
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
                PlaceholderText = 'custom value...',
                Text = '',
                TextColor3 = Library.FontColor,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 7,
                Parent = CustomInner,
            })

            Library:ApplyTextStroke(CustomBox)

            Library:AddToRegistry(CustomBox, {
                TextColor3 = 'FontColor',
            })

            CustomBox:GetPropertyChangedSignal('Text'):Connect(function()
                if Info.Multi and Dropdown.Value[CustomKey] or (not Info.Multi) and Dropdown.Value == CustomKey then
                    Library:SafeCallback(Dropdown.Callback, CustomBox.Text ~= '' and CustomBox.Text or CustomKey)
                    Library:AttemptSave(Idx, Dropdown)
                end
            end)
        end

        RefreshCustomBox = function()
            if CustomOuter == nil then
                return
            end

            local Show = false

            if Info.Multi then
                Show = Dropdown.Value[CustomKey] == true
            else
                Show = Dropdown.Value == CustomKey
            end

            CustomOuter.Visible = Show

            if Show and not Info.Multi and CustomBox.Text ~= '' then
                ItemList.Text = CustomBox.Text
            end

            Groupbox:Resize()
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList(Opening)
            if not Opening and not ListOuter.Visible then
                Dropdown.ListDirty = true
                Dropdown:Display()
                Library:UpdateDependencyBoxes(Dropdown)
                return
            end
            Dropdown.ListDirty = false
            local Values = Dropdown.Values
            table.clear(Buttons)
            BuiltValues = table.clone(Values)

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA('UIListLayout') then
                    Element:Destroy()
                end
            end

            local Count = 0

            for Idx, Value in next, Values do
                local Table = {}

                Count = Count + 1

                local Button = Library:Create('TextButton', {
                    Name = tostring(Value),
                    Text = '',
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor,
                    BorderColor3 = Library.OutlineColor,
                    BorderMode = Enum.BorderMode.Middle,
                    Size = UDim2.new(1, -1, 0, 20),
                    LayoutOrder = Count,
                    ZIndex = 23,
                    Active = true,
                    Parent = Scrolling,
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor',
                    BorderColor3 = 'OutlineColor',
                })

                local ButtonLabel = Library:CreateLabel({
                    Active = false,
                    Size = UDim2.new(1, -6, 1, 0),
                    Position = UDim2.new(0, 6, 0, 0),
                    TextSize = 14,
                    Text = Info.SpecialType == 'Player' and player_dropdown_text(Value) or tostring(Value):lower(),
                    TextXAlignment = Info.SpecialType == 'Player' and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 25,
                    Parent = Button,
                })

                Library:OnHighlight(
                    Button,
                    Button,
                    { BorderColor3 = 'AccentColor', ZIndex = 24 },
                    { BorderColor3 = 'OutlineColor', ZIndex = 23 }
                )
                if not Library.ClassicEnabled then
                    Library:StyleControl(Button, Button, 3)
                else
                    Button.BorderSizePixel = 0
                end
                local SelectionMarker = Library:CreateSelectionMarker(Button)

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                local DangerousMap = Info.DangerousOptions or Info.DangerousMap or {}
                local IsDangerousOption = Info.Dangerous and true or DangerousMap[Value] == true
                if Info.DangerousValues and Info.DangerousValues[Value] then
                    IsDangerousOption = true
                end
                local UpdateChoice = Library:BindChoiceStyle(Button, ButtonLabel, SelectionMarker, function()
                    return Selected
                end, IsDangerousOption)
                function Table:UpdateButton()
                    if Info.SpecialType == 'Player' then ButtonLabel.Text = player_dropdown_text(Value) end
                    Selected = Info.Multi and Dropdown.Value[Value] or not Info.Multi and Dropdown.Value == Value
                    UpdateChoice()
                end

                Button.Activated:Connect(function()
                    local Try = not Selected

                    if Dropdown:GetActiveValues() == 1 and not Try and not Info.AllowNull then
                    else
                        if Info.Multi then
                            Selected = Try

                            if Selected then
                                Dropdown.Value[Value] = true
                            else
                                Dropdown.Value[Value] = nil
                            end
                        else
                            Selected = Try

                            if Selected then
                                Dropdown.Value = Value
                            else
                                Dropdown.Value = Library:GetDropdownFallback(Dropdown)
                            end
                        end

                        Dropdown:Display()
                        Library:UpdateDependencyBoxes(Dropdown)
                        if not Info.Multi then
                            Dropdown:CloseDropdown()
                        end

                        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                        Library:AttemptSave(Idx, Dropdown)
                    end
                end)

                Table:UpdateButton()

                Buttons[Button] = Table
            end

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * 20) + 1)

            local Widest = 0
            for Button in next, Buttons do
                local ButtonLabel = Button:FindFirstChildWhichIsA('TextLabel')
                if ButtonLabel then
                    Widest = math.max(
                        Widest,
                        Library:GetTextBounds(ButtonLabel.Text, ButtonLabel.Font, ButtonLabel.TextSize) + 16
                    )
                end
            end
            ListWidth = Widest > 1 and math.ceil(Widest) or nil

            local Y = math.clamp(Count * 20, 0, MAX_DROPDOWN_ITEMS * 20) + 1
            RecalculateListSize(Y)
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
                local Unchanged = #NewValues == #BuiltValues
                if Unchanged then
                    for Index, Value in ipairs(NewValues) do
                        if BuiltValues[Index] ~= Value then
                            Unchanged = false
                            break
                        end
                    end
                end
                if Unchanged then
                    Dropdown:Display()
                    Library:UpdateDependencyBoxes(Dropdown)
                    return
                end
            end

            if Dropdown.SpecialType == 'Player' and not ListOuter.Visible then
                Dropdown.ListDirty = true
                return
            end
            Dropdown:BuildDropdownList()
        end

        function Dropdown:OpenDropdown()
            Library:ClosePopups(ListOuter)
            if Dropdown.ListDirty then
                Dropdown:BuildDropdownList(true)
            end
            RecalculateListPosition()
            ListOuter.Visible = true
            Library.OpenedFrames[ListOuter] = true
            ListOuter.GroupTransparency = Library.ReducedMotion and 0 or 0.2
            Library:AnimateControl(ListOuter, { GroupTransparency = 0 })
            Library:AnimateControl(DropdownArrow, { Rotation = 180 })
        end

        function Dropdown:CloseDropdown()
            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
            Library:AnimateControl(DropdownArrow, { Rotation = 0 })
        end
        Library.PopupClosers = Library.PopupClosers or {}
        Library.PopupClosers[ListOuter] = function()
            Dropdown:CloseDropdown()
        end
        Dropdown.Outer, Dropdown.Inner, Dropdown.Arrow, Dropdown.ListOuter, Dropdown.ItemList =
            DropdownOuter, DropdownInner, DropdownArrow, ListOuter, ItemList

        function Dropdown:SetMulti(Multi, Value)
            Multi = Multi == true
            if self.Multi == Multi then
                return
            end
            self:CloseDropdown()
            Info.Multi, self.Multi = Multi, Multi
            self:SetValue(Value == nil and self.Value or Value, true)
            self:BuildDropdownList()
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func
            Func(Dropdown.Value)
        end

        function Dropdown:SetValue(Val, Silent)
            if Dropdown.Multi then
                local nTable = {}
                if type(Val) == 'string' then
                    if table.find(Dropdown.Values, Val) then
                        nTable[Val] = true
                    end
                elseif type(Val) == 'table' then
                    for Value, Bool in next, Val do
                        local key = Value
                        local isActive = Bool
                        if type(Value) == 'number' then
                            key = Bool
                            isActive = true
                        end
                        if type(key) == 'string' and table.find(Dropdown.Values, key) and isActive then
                            nTable[key] = true
                        end
                    end
                end
                Dropdown.Value = nTable
            else
                if (not Val) or (type(Val) == 'table' and next(Val) == nil) then
                    Dropdown.Value = Library:GetDropdownFallback(Dropdown)
                elseif type(Val) == 'string' and table.find(Dropdown.Values, Val) then
                    Dropdown.Value = Val
                elseif type(Val) == 'table' then
                    for k, v in next, Val do
                        if type(v) == 'string' and table.find(Dropdown.Values, v) then
                            Dropdown.Value = v
                            break
                        end
                        if type(k) == 'string' and table.find(Dropdown.Values, k) and v then
                            Dropdown.Value = k
                            break
                        end
                    end
                end
            end
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
            if not Silent then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Library:IsClickInput(Input) and not Library:MouseIsOverOpenedFrame(DropdownOuter) then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)



        Dropdown:BuildDropdownList()
        Dropdown:Display()
        Library:UpdateDependencyBoxes(Dropdown)

        local Defaults = {}
        if not Info.Multi and Dropdown.Value == nil and Dropdown.Fallback then
            Dropdown.Value = Library:GetDropdownFallback(Dropdown)
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        if type(Info.Default) == 'string' then
            local DefaultIndex = table.find(Dropdown.Values, Info.Default)
            if DefaultIndex then
                table.insert(Defaults, DefaultIndex)
            end
        elseif type(Info.Default) == 'table' then
            for _, Value in next, Info.Default do
                local DefaultIndex = table.find(Dropdown.Values, Value)
                if DefaultIndex then
                    table.insert(Defaults, DefaultIndex)
                end
            end
        elseif type(Info.Default) == 'number' and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if not Info.Multi then
                    break
                end
            end

            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        Groupbox:AddBlank(Info.BlankSize or 2)
        Groupbox:Resize()

        if Info.SpecialType == 'Player' then
            Library.PlayerDropdowns = Library.PlayerDropdowns or setmetatable({}, { __mode = 'k' })
            Library.PlayerDropdowns[Dropdown] = ListOuter
        end
        Options[Idx] = Dropdown
        Library:RegisterControl(Idx, Dropdown, Groupbox, Info.Text, DropdownOuter)

        -- Pair a second dropdown beside this one (two half-width dropdowns on one row).
        function Dropdown:AddDropdown(Idx2, Info2)
            return Library:PairSliderRows(Dropdown, Groupbox:AddDropdown(Idx2, Info2))
        end

        return Dropdown
    end

    function Funcs:AddSearchDropdown(Idx, Info)
        Info = table.clone(Info)
        -- A named default is what a single choice returns to when nothing is selected. AllowNull keeps it blank.
        local Fallback = not Info.AllowNull and not Info.SpecialType and type(Info.Default) == 'string' and Info.Default or nil
        Info.Default = nil
        Info.AllowNull = true
        if Info.SpecialType == 'Player' then
            Info.Values = GetPlayersString()
            Info.AllowNull = true
        elseif Info.SpecialType == 'Team' then
            Info.Values = GetTeamsString()
            Info.AllowNull = true
        end

        assert(Info.Values, 'AddSearchDropdown: Missing dropdown value list.')
        assert(
            Info.AllowNull or Info.Default,
            'AddSearchDropdown: Missing default value. Pass `AllowNull` as true if this was intentional.'
        )

        if not Info.Text then
            Info.Compact = true
        end

        local MaxVisible = Info.MaxVisibleItems or 10

        if type(MaxVisible) ~= 'number' or MaxVisible < 1 then
            MaxVisible = 10
        end

        local Dropdown: { [string]: any } = {
            Values = Info.Values,
            Value = Info.Multi and {} or nil,
            Multi = Info.Multi,
            Type = 'Dropdown',
            Fallback = Fallback,
            SpecialType = Info.SpecialType,
            Callback = Info.Callback or function(Value) end,
            Filtered = {},
            Highlight = nil,
        }

        local Groupbox = self
        local Container = Groupbox.Container

        if not Info.Compact then
            local _DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10),
                TextSize = 14,
                Text = Info.Text and tostring(Info.Text):lower(),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                ZIndex = 5,
                Parent = Container,
            })

            Groupbox:AddBlank(3)
        end

        local ListOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.new(1, -4, 0, 44),
            ZIndex = 5,
            Parent = Container,
        })

        Library:AddToRegistry(ListOuter, {
            BorderColor3 = 'Black',
        })

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 6,
            Parent = ListOuter,
        })
        Library:StyleControl(ListOuter, ListInner, 4)

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
        })

        Library:OnHighlight(ListOuter, ListOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, ListOuter)
        end

        local SearchOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(1, 0, 0, 20),
            ZIndex = 6,
            Parent = ListInner,
        })

        local SearchInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 7,
            Parent = SearchOuter,
        })
        Library:StyleControl(SearchOuter, SearchInner, 4)

        Library:AddToRegistry(SearchInner, {
            BackgroundColor3 = 'BackgroundColor',
            BorderColor3 = 'OutlineColor',
        })

        local SearchBox = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            ClearTextOnFocus = false,
            Position = UDim2.new(0, 5, 0, 0),
            Size = UDim2.new(1, -10, 1, 0),
            Font = Library.Font,
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
            PlaceholderText = 'search...',
            Text = '',
            TextColor3 = Library.FontColor,
            TextSize = 14,
            TextXAlignment = Info.SpecialType == 'Player' and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            ZIndex = 8,
            Parent = SearchInner,
        })

        Library:ApplyTextStroke(SearchBox)

        Library:AddToRegistry(SearchBox, {
            TextColor3 = 'FontColor',
        })

        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Position = UDim2.new(0, 0, 0, 21),
            Size = UDim2.new(1, 0, 1, -21),
            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',

            ScrollBarThickness = 0,
            ScrollBarImageColor3 = Library.AccentColor,
            ZIndex = 6,
            Parent = ListInner,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = 'AccentColor',
        })

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 0),
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = Scrolling,
        })

        local RowTables = {}
        local RowByValue = {}

        local function RefreshHeight(Count)
            local Shown = math.min(Count, MaxVisible)
            ListOuter.Size = UDim2.new(1, -4, 0, 20 + 1 + Shown * 20 + 1)
            Dropdown.ClassicListHeight = 20 + 1 + Shown * 20 + 1
            if Dropdown.ClassicReflow then
                Dropdown.ClassicReflow()
            end
            Groupbox:Resize()
        end

        local RefreshCustomBox

        function Dropdown:Display()
            for _, Table in next, RowTables do
                Table:UpdateButton()
            end

            RefreshCustomBox()
        end

        local CustomKey = nil

        for _, V in next, Dropdown.Values do
            if type(V) == 'string' and V:lower() == 'custom' then
                CustomKey = V
                break
            end
        end

        local CustomOuter = nil
        local CustomBox = nil

        if CustomKey ~= nil then
            CustomOuter = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.new(1, -4, 0, 20),
                Visible = false,
                ZIndex = 5,
                Parent = Container,
            })

            local CustomInner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 6,
                Parent = CustomOuter,
            })
            Library:StyleControl(CustomOuter, CustomInner, 4)

            Library:AddToRegistry(CustomInner, {
                BackgroundColor3 = 'MainColor',
                BorderColor3 = 'OutlineColor',
            })

            Library:OnHighlight(CustomOuter, CustomOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })

            CustomBox = Library:Create('TextBox', {
                BackgroundTransparency = 1,
                ClearTextOnFocus = false,
                Position = UDim2.new(0, 5, 0, 0),
                Size = UDim2.new(1, -10, 1, 0),
                Font = Library.Font,
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
                PlaceholderText = 'custom value...',
                Text = '',
                TextColor3 = Library.FontColor,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 7,
                Parent = CustomInner,
            })

            Library:ApplyTextStroke(CustomBox)

            Library:AddToRegistry(CustomBox, {
                TextColor3 = 'FontColor',
            })

            CustomBox:GetPropertyChangedSignal('Text'):Connect(function()
                if Info.Multi and Dropdown.Value[CustomKey] or (not Info.Multi) and Dropdown.Value == CustomKey then
                    Library:SafeCallback(Dropdown.Callback, CustomBox.Text ~= '' and CustomBox.Text or CustomKey)
                    Library:AttemptSave(Idx, Dropdown)
                end
            end)
        end

        RefreshCustomBox = function()
            if CustomOuter == nil then
                return
            end

            local Show = false

            if Info.Multi then
                Show = Dropdown.Value[CustomKey] == true
            else
                Show = Dropdown.Value == CustomKey
            end

            CustomOuter.Visible = Show
            Groupbox:Resize()
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildList()
            Dropdown.ListDirty = false
            local previous = RowByValue
            RowTables, RowByValue = {}, {}
            Dropdown.Filtered = {}

            local Query = SearchBox.Text:lower():match('^%s*(.-)%s*$')
            local Count = 0
            local Ordered = Library:DropdownSearchMatches(Dropdown.Values, Query, function(Value)
                return Info.SpecialType == 'Player' and player_dropdown_text(Value) or tostring(Value)
            end, Info.BatchSearch and Info.Multi)
            for _, match in ipairs(Ordered) do
                local Value = match[1]
                Count = Count + 1
                table.insert(Dropdown.Filtered, Value)

                local Table = previous[Value]
                if Table and Table.Button and Table.Button.Parent then
                    Table.Button.LayoutOrder = Count
                    RowTables[Table.Button], RowByValue[Value] = Table, Table
                    Table:UpdateButton()
                else
                    Table = {}
                    local Selected = false

                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    local Button = Library:Create('TextButton', {
                        Name = tostring(Value),
                        Text = '',
                        AutoButtonColor = false,
                        BackgroundColor3 = Library.MainColor,
                        BorderColor3 = Library.OutlineColor,
                        BorderMode = Enum.BorderMode.Middle,
                        Size = UDim2.new(1, -1, 0, 20),
                        ZIndex = 7,
                        Active = true,
                        Parent = Scrolling,
                    })

                    Library:AddToRegistry(Button, {
                        BackgroundColor3 = 'MainColor',
                        BorderColor3 = 'OutlineColor',
                    })

                    local ButtonLabel = Library:CreateLabel({
                        Active = false,
                        Size = UDim2.new(1, -6, 1, 0),
                        Position = UDim2.new(0, 6, 0, 0),
                        TextSize = 14,
                        Text = Info.SpecialType == 'Player' and player_dropdown_text(Value) or tostring(Value):lower(),
                        TextXAlignment = Info.SpecialType == 'Player' and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        ZIndex = 8,
                        Parent = Button,
                    })

                    Library:OnHighlight(
                        Button,
                        Button,
                        { BorderColor3 = 'AccentColor', ZIndex = 8 },
                        { BorderColor3 = 'OutlineColor', ZIndex = 7 }
                    )
                    if not Library.ClassicEnabled then
                        Library:StyleControl(Button, Button, 3)
                    else
                        Button.BorderSizePixel = 0
                    end
                    local SelectionMarker = Library:CreateSelectionMarker(Button)

                    local UpdateChoice = Library:BindChoiceStyle(Button, ButtonLabel, SelectionMarker, function()
                        return Selected
                    end, false)
                    function Table:UpdateButton()
                        if Library.Unloaded or Library.Unloading or not Button.Parent then return end
                        if Info.SpecialType == 'Player' then ButtonLabel.Text = player_dropdown_text(Value) end
                        Selected = Info.Multi and Dropdown.Value[Value]
                            or not Info.Multi and Dropdown.Value == Value
                        UpdateChoice()

                        if Dropdown.Highlight == Value and not Selected then
                            Button.BorderColor3 = Library.AccentColor
                            local registry = Library.RegistryMap[Button]
                            if registry then
                                registry.Properties.BorderColor3 = 'AccentColor'
                            else
                                Library:AddToRegistry(Button, { BorderColor3 = 'AccentColor' })
                            end
                        elseif not Selected then
                            Button.BorderColor3 = Library.OutlineColor
                            local registry = Library.RegistryMap[Button]
                            if registry then
                                registry.Properties.BorderColor3 = 'OutlineColor'
                            else
                                Library:AddToRegistry(Button, { BorderColor3 = 'OutlineColor' })
                            end
                        end
                    end

                    function Table:Activate()
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and not Try and not Info.AllowNull then
                            return
                        end

                        if Info.Multi then
                            Selected = Try

                            if Selected then
                                Dropdown.Value[Value] = true
                            else
                                Dropdown.Value[Value] = nil
                            end
                        else
                            Selected = Try

                            if Selected then
                                Dropdown.Value = Value
                            else
                                Dropdown.Value = Library:GetDropdownFallback(Dropdown)
                            end
                        end

                        Table:UpdateButton()
                        Dropdown:Display()
                        Library:UpdateDependencyBoxes(Dropdown)

                        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                        Library:AttemptSave(Idx, Dropdown)
                    end

                    Button.Activated:Connect(function()
                        Table:Activate()
                    end)

                    Table:UpdateButton()

                    Table.Button = Button
                    Button.LayoutOrder = Count
                    RowTables[Button] = Table
                    RowByValue[Value] = Table
                end
            end

            for value, row in pairs(previous) do
                if not RowByValue[value] and row.Button then
                    row.Button:Destroy()
                end
            end
            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * 20) + 1)
            RefreshHeight(Count)

            if Dropdown.Highlight == nil or RowByValue[Dropdown.Highlight] == nil then
                Dropdown.Highlight = Dropdown.Filtered[1]
            end

            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        function Dropdown:MoveHighlight(Dir)
            local List = Dropdown.Filtered

            if #List == 0 then
                return
            end

            local Idx = 1

            for i, V in next, List do
                if V == Dropdown.Highlight then
                    Idx = i
                    break
                end
            end

            Idx = math.clamp(Idx + Dir, 1, #List)
            Dropdown.Highlight = List[Idx]
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
            Scrolling.CanvasPosition = Vector2.new(0, (Idx - 1) * 20)
        end

        function Dropdown:ActivateHighlight()
            local query = SearchBox.Text:lower():match('^%s*(.-)%s*$')
            if Info.BatchSearch and Info.Multi and query:find(',', 1, true) then
                local _, matches = Library:DropdownSearchMatches(Dropdown.Values, query, function(value)
                    return Info.SpecialType == 'Player' and player_dropdown_text(value) or tostring(value)
                end, true)
                local selected = table.clone(Dropdown.Value)
                for value in pairs(matches) do selected[value] = true end
                Dropdown:SetValue(selected)
                Library:AttemptSave(Idx, Dropdown)
                return
            end
            local Table = Dropdown.Highlight and RowByValue[Dropdown.Highlight]

            if Table then
                Table:Activate()
            end
        end

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if not SearchBox:IsFocused() then
                return
            end

            if Input.KeyCode == Enum.KeyCode.Up then
                Dropdown:MoveHighlight(-1)
            elseif Input.KeyCode == Enum.KeyCode.Down then
                Dropdown:MoveHighlight(1)
            elseif Input.KeyCode == Enum.KeyCode.Return or Input.KeyCode == Enum.KeyCode.KeypadEnter then
                Dropdown:ActivateHighlight()
            end
        end))

        local UpdatingSearch = false

        function Dropdown:SetValues(NewValues, ResetSearch)
            if NewValues then
                Dropdown.Values = NewValues
            end

            if ResetSearch then
                UpdatingSearch = true
                SearchBox.Text = ''
                UpdatingSearch = false
                Dropdown.Highlight = nil
                Scrolling.CanvasPosition = Vector2.new(0, 0)
            end

            if Library.ConfigLoading or Library.IsControlVisible and not Library:IsControlVisible(ListOuter) then
                Dropdown.ListDirty = true
                return
            end
            Library:QueueUIWork(Dropdown, function()
                if ListOuter.Parent and (not Library.IsControlVisible or Library:IsControlVisible(ListOuter)) then
                    Dropdown:BuildList()
                else
                    Dropdown.ListDirty = true
                end
            end, 'roster')
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func
            Func(Dropdown.Value)
        end

        function Dropdown:SetValue(Val, Silent)
            if Dropdown.Multi then
                local nTable = {}
                if type(Val) == 'string' then
                    if table.find(Dropdown.Values, Val) then
                        nTable[Val] = true
                    end
                elseif type(Val) == 'table' then
                    for Value, Bool in next, Val do
                        local key = Value
                        local isActive = Bool
                        if type(Value) == 'number' then
                            key = Bool
                            isActive = true
                        end
                        if type(key) == 'string' and table.find(Dropdown.Values, key) and isActive then
                            nTable[key] = true
                        end
                    end
                end
                Dropdown.Value = nTable
            else
                if (not Val) or (type(Val) == 'table' and next(Val) == nil) then
                    Dropdown.Value = Library:GetDropdownFallback(Dropdown)
                elseif type(Val) == 'string' and table.find(Dropdown.Values, Val) then
                    Dropdown.Value = Val
                elseif type(Val) == 'table' then
                    for k, v in next, Val do
                        if type(v) == 'string' and table.find(Dropdown.Values, v) then
                            Dropdown.Value = v
                            break
                        end
                        if type(k) == 'string' and table.find(Dropdown.Values, k) and v then
                            Dropdown.Value = k
                            break
                        end
                    end
                end
            end
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
            if not Silent then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        SearchBox:GetPropertyChangedSignal('Text'):Connect(function()
            if not UpdatingSearch then
                Dropdown:BuildList()
            end
        end)

        Dropdown:BuildList()

        local Defaults = {}
        if not Info.Multi and Dropdown.Value == nil and Dropdown.Fallback then
            Dropdown.Value = Library:GetDropdownFallback(Dropdown)
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        if type(Info.Default) == 'string' then
            local DefaultIndex = table.find(Dropdown.Values, Info.Default)
            if DefaultIndex then
                table.insert(Defaults, DefaultIndex)
            end
        elseif type(Info.Default) == 'table' then
            for _, Value in next, Info.Default do
                local DefaultIndex = table.find(Dropdown.Values, Value)
                if DefaultIndex then
                    table.insert(Defaults, DefaultIndex)
                end
            end
        elseif type(Info.Default) == 'number' and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if not Info.Multi then
                    break
                end
            end

            Dropdown:BuildList()
            Dropdown:Display()
            Library:UpdateDependencyBoxes(Dropdown)
        end

        Groupbox:AddBlank(Info.BlankSize or 2)
        Groupbox:Resize()

        if Info.SpecialType == 'Player' then
            Library.PlayerDropdowns = Library.PlayerDropdowns or setmetatable({}, { __mode = 'k' })
            Library.PlayerDropdowns[Dropdown] = ListOuter
        end
        Options[Idx] = Dropdown
        Library:RegisterControl(Idx, Dropdown, Groupbox, Info.Text, ListOuter)

        return Dropdown
    end

    function Funcs:AddSettingsBox(toggle, info)
        assert(toggle and toggle.Type == 'Toggle', 'AddSettingsBox: toggle required')
        if toggle.Settings then
            return toggle.Settings
        end
        local box = self:AddDependencyBox()
        box:SetupDependencies({ { toggle, true } })
        toggle.Settings = box
        return box
    end

    function Funcs:AddDependencyBox()
        self.PendingSlider = nil
        local Depbox: { [string]: any } = {
            Dependencies = {},
            DependencyDepth = (self.DependencyDepth or 0) + 1,
        }
        local Groupbox = self
        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            Parent = Groupbox.Container,
        })
        local Frame = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = Holder,
        })
        local Layout = Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, Library.RowGap),
            Parent = Frame,
        })
        function Depbox:Resize(immediate)
            local height = Library:MeasureRows(Frame)
            Frame.Size = UDim2.new(1, 0, 0, height)
            local expanded = self.Expanded == true and height > 0
            local target = expanded and height or 0
            if self.TargetHeight == target and Holder.Visible == expanded and not immediate then
                return
            end
            self.TargetHeight = target
            Holder.Size = UDim2.new(1, 0, 0, target)
            Holder.Visible = expanded
            Groupbox:Resize()
        end
        Library:GiveSignal(Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Depbox:Resize()
        end))
        Library:GiveSignal(Holder:GetPropertyChangedSignal('Size'):Connect(function()
            Groupbox:Resize()
        end))
        Library:GiveSignal(Holder:GetPropertyChangedSignal('Visible'):Connect(function()
            if not Holder.Visible then
                for popup in pairs(table.clone(Library.OpenedFrames)) do
                    local anchor = Library.PopupAnchors[popup]
                    if anchor and anchor:IsDescendantOf(Holder) then
                        local close = Library.PopupClosers and Library.PopupClosers[popup]
                        if close then
                            close()
                        elseif popup.Parent then
                            popup.Visible = false
                        end
                        Library.OpenedFrames[popup] = nil
                    end
                end
            end
            if Library.PrunePopups then
                Library:PrunePopups()
            end
        end))
        function Depbox:Update(immediate)
            local expanded = true
            for _, dependency in ipairs(self.Dependencies) do
                local element, value = dependency[1], dependency[2]
                if element.Value ~= value then
                    expanded = false
                    break
                end
            end
            self.Expanded = expanded
            self:Resize(immediate)
        end
        function Depbox:SetupDependencies(dependencies)
            for _, dependency in ipairs(dependencies) do
                assert(type(dependency) == 'table', 'SetupDependencies: invalid dependency')
                assert(dependency[1], 'SetupDependencies: missing control')
                assert(dependency[2] ~= nil, 'SetupDependencies: missing value')
            end
            Library.Dependents = Library.Dependents or setmetatable({}, { __mode = 'k' })
            for _, dependency in ipairs(self.Dependencies) do
                local list = Library.Dependents[dependency[1]]
                if list then list[self] = nil end
            end
            self.Dependencies = dependencies
            for _, dependency in ipairs(dependencies) do
                local control = dependency[1]
                local list = Library.Dependents[control]
                if not list then list = setmetatable({}, { __mode = 'k' }) Library.Dependents[control] = list end
                list[self] = self
            end
            self:Update(true)
        end
        Depbox.Container, Depbox.Holder, Depbox.ParentGroupbox = Frame, Holder, self
        Library.DependencyHolders[Holder] = Depbox
        Depbox.ControlGroup, Depbox.RootTab = self.ControlGroup or self, self.RootTab
        setmetatable(Depbox, BaseGroupbox)
        table.insert(Library.DependencyBoxes, Depbox)
        return Depbox
    end

    BaseGroupbox.__index = Funcs
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return Funcs[Key](...)
    end
end

Library.UIScale = 1
Library.ScaleObjects = {}
Library.ReducedMotion = false
Library.NotifyDuration = 5
Library.StreamerMode = 'Off'
Library.StreamerNames = {}
Library.UIFontName = 'Ubuntu'
Library.UIFonts = {
    'Monospace',
    'SourceSans',
    'JetBrains Mono Nerd',
    'RobotoMono',
    'GothamMedium',
    'Gotham',
    'GothamBold',
    'GothamBlack',
    'Arial',
    'Legacy',
    'Code',
}
do
    local seen = {}
    for _, name in ipairs(Library.UIFonts) do
        seen[name] = true
    end
    for _, font in ipairs(Enum.Font:GetEnumItems()) do
        if font.Name ~= 'Unknown' and not seen[font.Name] then
            Library.UIFonts[#Library.UIFonts + 1] = font.Name
            seen[font.Name] = true
        end
    end
end

Library.GameNameLabels = setmetatable({}, { __mode = 'k' })
local function GameNameIdentity()
    return tostring(game.GameId or 0) .. ':' .. tostring(game.PlaceId or 0)
end
local function CleanGameName(Name)
    if type(Name) ~= 'string' then
        return
    end
    Name = Name:gsub('%c', ' '):match('^%s*(.-)%s*$')
    local lower = Name:lower()
    if
        Name == ''
        or lower == 'ugc'
        or lower == 'game'
        or lower == 'datamodel'
        or lower == 'roblox'
        or lower == 'loading game...'
    then
        return
    end
    return Name
end
function Library:UpdateGameNameLabels(Name)
    for label, prefix in pairs(self.GameNameLabels) do
        if label.Parent then
            label.Text = prefix .. Name
        else
            self.GameNameLabels[label] = nil
        end
    end
end
function Library:GetGameName()
    local key = GameNameIdentity()
    local state = self.GameNameState
    if not state or state.Key ~= key then
        local name
        if self.GameNameCacheKey == key or not self.GameNameCacheKey and not state then
            name = CleanGameName(self.GameNameCache)
        end
        state = { Key = key, Name = name, Priority = 0, Attempts = 0, RetryAt = 0, Loading = false, Complete = false }
        self.GameNameState = state
        self.GameNameCache, self.GameNameCacheKey, self.GameNameSource = name, key, nil
    end
    local function fallback()
        if state.Name then
            return state.Name
        end
        if (tonumber(game.PlaceId) or 0) <= 0 then
            return 'Roblox Studio'
        end
        return (state.Attempts == 0 or state.Loading and state.Attempts == 1) and 'Loading game...'
            or ('Game #' .. tostring(game.PlaceId))
    end
    if self.Unloaded or state.Loading or state.Complete or state.Attempts >= 3 or os.clock() < state.RetryAt then
        return fallback()
    end
    local placeId, universeId = tonumber(game.PlaceId) or 0, tonumber(game.GameId) or 0
    if placeId <= 0 then
        state.Complete = true
        return fallback()
    end
    state.Loading = true
    state.Attempts += 1
    task.spawn(function()
        local function current()
            return not self.Unloaded and self.GameNameState == state and GameNameIdentity() == key
        end
        local function publish(name, priority, source)
            name = CleanGameName(name)
            if not name or not current() or priority < state.Priority then
                return false
            end
            state.Name, state.Priority = name, priority
            self.GameNameCache, self.GameNameCacheKey, self.GameNameSource = name, key, source
            self:UpdateGameNameLabels(name)
            return true
        end
        local function placeName(id)
            local market = game:GetService('MarketplaceService')
            for _, method in ipairs({ 'GetProductInfoAsync', 'GetProductInfo' }) do
                if not current() then
                    return
                end
                local ok, info = pcall(function()
                    return market[method](market, id, Enum.InfoType.Asset)
                end)
                local name = ok and type(info) == 'table' and CleanGameName(info.Name)
                if name then
                    return name
                end
            end
            return nil
        end
        local ok, name = pcall(placeName, placeId)
        if ok then
            publish(name, 1, 'place')
        end
        if universeId > 0 and current() then
            local url = 'https://games.roblox.com/v1/games?universeIds=' .. string.format('%.0f', universeId)
            local fetched, body = pcall(function()
                return game:HttpGet(url)
            end)
            if not fetched or type(body) ~= 'string' then
                local send = request or http_request or (syn and syn.request)
                if type(send) == 'function' then
                    local sent, response = pcall(send, { Url = url, Method = 'GET' })
                    local status = sent
                        and type(response) == 'table'
                        and tonumber(response.StatusCode or response.Status)
                    if status and status >= 200 and status < 300 and type(response.Body) == 'string' then
                        body = response.Body
                        fetched = true
                    end
                end
            end
            if fetched and type(body) == 'string' and current() then
                local decoded, data = pcall(function()
                    return game:GetService('HttpService'):JSONDecode(body)
                end)
                if decoded and type(data) == 'table' and type(data.data) == 'table' then
                    for _, experience in ipairs(data.data) do
                        if type(experience) == 'table' and tonumber(experience.id) == universeId then
                            if publish(experience.name, 2, 'experience') then
                                state.Complete = true
                            else
                                local rootId = tonumber(experience.rootPlaceId)
                                    or (type(experience.rootPlace) == 'table' and tonumber(experience.rootPlace.id))
                                if rootId and rootId > 0 and rootId ~= placeId then
                                    local rootOk, rootName = pcall(placeName, rootId)
                                    if rootOk and publish(rootName, 2, 'root place') then
                                        state.Complete = true
                                    end
                                end
                            end
                            break
                        end
                    end
                end
            end
        elseif state.Name then
            state.Complete = true
        end
        if not current() then
            return
        end
        state.Loading = false
        state.RetryAt = os.clock() + (state.Attempts == 1 and 5 or 20)
        self:UpdateGameNameLabels(fallback())
    end)
    return fallback()
end
function Library:BindGameName(Label, Prefix)
    self.GameNameLabels[Label] = Prefix or ''
    Label.Text = (Prefix or '') .. self:GetGameName()
    return Label
end

function Library:PlayerDisplayName(Target)
    if Library.StreamerMode == 'Off' then
        return Target.DisplayName .. ' (@' .. Target.Name .. ')'
    end

    if Library.StreamerMode == 'Others' and Target == LocalPlayer then
        return Target.DisplayName .. ' (@' .. Target.Name .. ')'
    end

    return Library.StreamerNames[Target.UserId] or 'Player'
end

function Library:SetUIFontSize(value)
    if self.Unloaded or self.Unloading then return end
    value = tonumber(value)
    if not value or value ~= value then
        return
    end
    self.UIFontSize = math.clamp(math.round(value), 10, 16)
    for object, baseSize in pairs(self.BaseTextSizes) do
        if object.Parent then
            pcall(function()
                object.TextSize = math.clamp(baseSize + self.UIFontSize - 12, 10, 32)
            end)
        end
    end
    table.clear(self.TextBoundsCache)
    self.TextBoundsCacheCount = 0
    for row, reflow in pairs(self.WorkspaceRows or {}) do
        if row.Parent then
            reflow()
        end
    end
    for _, box in ipairs(self.Groupboxes) do
        box:Resize()
    end
    if self.WorkspaceWindow and self.WorkspaceWindow.RefreshTabLayout then
        self.WorkspaceWindow.RefreshTabLayout()
    end
    if self.KeybindContainer then
        self:QueueKeybindLayout()
    end
    if self.RefreshNotifications then
        self:RefreshNotifications()
    end
end
function Library:SetReducedMotion(enabled)
    self.ReducedMotion = enabled == true
    if not self.ReducedMotion then
        return
    end
    self:FinishThemeTransition()
    for target, animation in pairs(self.ControlTweens) do
        animation:Cancel()
        local goals = self.ControlTweenGoals[target]
        if target.Parent and goals then
            for property, value in pairs(goals) do
                target[property] = value
            end
        end
        self.ControlTweens[target] = nil
        self.ControlTweenGoals[target] = nil
    end
    for _, box in ipairs(self.DependencyBoxes) do
        box:Update(true)
    end
end
function Library:SetUIFont(Name)
    if self.Unloaded or self.Unloading then return end
    local nerd = Name == 'JetBrains Mono Nerd'
    local mono = Name == 'Monospace'
    local valid, font = pcall(function()
        return nerd and Enum.Font.RobotoMono or mono and Enum.Font.Code or Enum.Font[Name]
    end)
    if not valid or not font then
        return
    end
    self.Font, self.UIFontName = font, Name
    for _, object in ipairs(ScreenGui:GetDescendants()) do
        if (object:IsA('TextLabel') or object:IsA('TextButton') or object:IsA('TextBox'))
            and not object:GetAttribute('PhowgFixedFont') then
            object.Font = font
            if nerd and self.NerdFontFace then
                pcall(function()
                    object.FontFace = self.NerdFontFace
                end)
            end
        end
    end
    table.clear(self.TextBoundsCache)
    self.TextBoundsCacheCount = 0
    if self.WorkspaceWindow and self.WorkspaceWindow.RefreshTabLayout then
        self.WorkspaceWindow.RefreshTabLayout()
    end
    if self.KeybindContainer then
        self:QueueKeybindLayout()
    end
    if self.WatermarkText then
        self:SetWatermark(self.WatermarkText.Text)
    end
    if self.RefreshNotifications then
        self:RefreshNotifications()
    end
    if nerd and not self.NerdFontFace then
        task.defer(function()
            if not self.Unloaded then
                self:LoadNerdFont()
            end
        end)
    end
end
function Library:LoadNerdFont()
    if self.NerdFontLoading or self.NerdFontFace or self.Unloaded then
        return
    end
    local asset = getcustomasset or getsynasset
    if
        type(asset) ~= 'function'
        or type(writefile) ~= 'function'
        or type(readfile) ~= 'function'
        or type(isfile) ~= 'function'
        or type(makefolder) ~= 'function'
        or not Font
    then
        return
    end
    self.NerdFontLoading = true
    local ok, face = pcall(function()
        for _, folder in ipairs({
            'PhowgHosted',
            'PhowgHosted/DaHood',
            'PhowgHosted/DaHood/cache',
            'PhowgHosted/DaHood/cache/fonts',
        }) do
            pcall(makefolder, folder)
        end
        local runtime = getgenv().PhowgRuntimeAssets or {}
        local path = runtime['assets/fonts/JetBrainsMonoNLNerdFontMono-Regular.ttf'] or 'PhowgHosted/DaHood/cache/fonts/JetBrainsMonoNLNerdFontMono-Regular.ttf'
        if not isfile(path) then
            local reader = getgenv().PhowgRuntimeReadAsset
            local bytes = reader and reader('assets/fonts/JetBrainsMonoNLNerdFontMono-Regular.ttf')
            assert(type(bytes) == 'string' and #bytes > 100000, 'font unavailable')
            writefile(path, bytes)
        end
        if not isfile('PhowgHosted/DaHood/cache/fonts/OFL.txt') then
            writefile(
                'PhowgHosted/DaHood/cache/fonts/OFL.txt',
                [=[Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.
]=]
            )
        end
        local manifest = {
            name = 'JetBrains Mono Nerd',
            faces = { { name = 'Regular', weight = 400, style = 'normal', assetId = asset(path) } },
        }
        local family = 'PhowgHosted/DaHood/cache/fonts/JetBrainsMonoNerd.json'
        local encoded = game:GetService('HttpService'):JSONEncode(manifest)
        if not isfile(family) or readfile(family) ~= encoded then
            writefile(family, encoded)
        end
        local loaded = Font.new(asset(family), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        if type(TextService.GetFamilyInfoAsync) == 'function' then
            local info = TextService:GetFamilyInfoAsync(loaded.Family)
            assert(type(info) == 'table', 'font family unavailable')
        end
        return loaded
    end)
    self.NerdFontLoading = false
    if ok and face and not self.Unloaded then
        self.NerdFontFace = face
        if self.UIFontName == 'JetBrains Mono Nerd' then
            self:SetUIFont('JetBrains Mono Nerd')
        end
    end
end
function Library:SetUIScale(Scale)
    Library.UIScale = Scale

    for _, S in next, Library.ScaleObjects do
        S.Scale = Scale
    end
    if Library.PlayerInspector and Library.PlayerInspector.Resize then
        Library.PlayerInspector.Resize()
    end
    if Library.RefreshNotifications then
        Library:RefreshNotifications()
    end
end

function Library:ApplyScaleTo(Gui)
    local S = Library:Create('UIScale', {
        Scale = Library.UIScale or 1,
        Parent = Gui,
    })

    table.insert(Library.ScaleObjects, S)

    return S
end

-- < Create other UI elements >
do
    local notificationGui = Instance.new('ScreenGui')
    ProtectGui(notificationGui)
    notificationGui.Name = 'LinoriaNotifications'
    notificationGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
    notificationGui.IgnoreGuiInset = ScreenGui.IgnoreGuiInset
    notificationGui.DisplayOrder = ScreenGui.DisplayOrder - 1
    notificationGui.ResetOnSpawn = false
    notificationGui.Parent = ScreenGui.Parent
    Library:GiveSignal(notificationGui.DescendantRemoving:Connect(function(object)
        local hover = Library.HoverBindings[object]
        if hover then
            hover.EnterConnection:Disconnect()
            hover.LeaveConnection:Disconnect()
            Library.HoverBindings[object] = nil
        end
        if Library.FocusedTextBox == object then Library:SetControlFocus(nil) end
        Library.ControlFocusBindings[object] = nil
        Library.FocusedControls[object] = nil
        if Library.RegistryMap[object] then Library:RemoveFromRegistry(object) end
    end))
    ScreenGui.Destroying:Connect(function()
        notificationGui:Destroy()
    end)
    Library.NotificationArea = Library:Create('Frame', {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -200),
        Size = UDim2.new(0, 300, 0, 200),
        ZIndex = 100,
        Parent = notificationGui,
    })

    Library:ApplyScaleTo(Library.NotificationArea)

    Library.NotificationLayout = Library:Create('UIListLayout', {
        Padding = UDim.new(0, 4),
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Library.NotificationArea,
    })

    local WatermarkOuter = Library:Create('Frame', {
        Name = 'Watermark',
        Position = UDim2.fromOffset(14, 12),
        Size = UDim2.fromOffset(0, 24),
        AutomaticSize = Enum.AutomaticSize.X,
        ClipsDescendants = false,
        Visible = false,
        ZIndex = 200,
        Parent = ScreenGui,
    })
    Library:StyleIndicator(WatermarkOuter)
    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.fromOffset(8, 2),
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        TextWrapped = false,
        TextTruncate = Enum.TextTruncate.None,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 203,
        Parent = WatermarkOuter,
    })
    Library:Create('UIPadding', { Name = 'TextPadding', Parent = WatermarkLabel, PaddingRight = UDim.new(0, 8) })
    Library.Watermark, Library.WatermarkText = WatermarkOuter, WatermarkLabel
    Library:MakeDraggable(WatermarkOuter)
    Library.WatermarkScale = Library:ApplyScaleTo(WatermarkOuter)

    local KeybindOuter = Library:Create('Frame', {
        Name = 'KeybindIndicator',
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 14, 0.5, 0),
        Size = UDim2.fromOffset(176, 28),
        Visible = false,
        ZIndex = 100,
        Parent = ScreenGui,
    })
    Library:StyleIndicator(KeybindOuter)
    local heading = Library:CreateLabel({
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 3),
        Size = UDim2.new(1, 0, 0, 18),
        TextSize = 12,
        TextColor3 = Color3.fromRGB(225, 225, 225),
        TextXAlignment = Enum.TextXAlignment.Center,
        Text = 'keybinds',
        ZIndex = 104,
        Parent = KeybindOuter,
    })
    Library.KeybindCountLabel = Library:CreateLabel({
        Visible = false,
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 10), Size = UDim2.fromOffset(64, 17),
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
        TextTransparency = 0.4, Text = '0 binds', ZIndex = 104, Parent = KeybindOuter,
    })
    Library:Create('Frame', { Parent = KeybindOuter, Position = UDim2.fromOffset(1, 22),
        Size = UDim2.new(1, -2, 0, 1), BorderSizePixel = 0, BackgroundColor3 = Library.OutlineColor, ZIndex = 102 })
    local KeybindContainer = Library:Create('Frame', {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(6, 25),
        Size = UDim2.new(1, -12, 1, -28),
        ZIndex = 103,
        Parent = KeybindOuter,
    })
    Library:Create('UIListLayout', {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = KeybindContainer,
    })
    Library.KeybindFrame, Library.KeybindContainer, Library.KeybindHeading = KeybindOuter, KeybindContainer, heading
    Library.SerializeIndicatorPosition = function(Position)
        return string.format('%.4f,%.4f,%.4f,%.4f',
            Position.X.Scale, Position.X.Offset, Position.Y.Scale, Position.Y.Offset)
    end
    -- Hidden Input option: SaveManager round-trips it without any UI control.
    Library.KeybindIndicatorPosition = {
        Type = 'Input',
        Value = '',
        SetValue = function(self, Value)
            self.Value = type(Value) == 'string' and Value or ''
            local parts = {}
            for part in self.Value:gmatch('[^,]+') do
                parts[#parts + 1] = tonumber(part)
            end
            if #parts ~= 4 then return end
            for _, number in ipairs(parts) do
                if not number or number ~= number or math.abs(number) == math.huge then return end
            end
            if Library.KeybindFrame then
                Library.KeybindFrame.Position = UDim2.new(parts[1], parts[2], parts[3], parts[4])
            end
        end,
    }
    Options.KeybindIndicatorPosition = Library.KeybindIndicatorPosition
    Library:MakeDraggable(KeybindOuter, nil, function(Position)
        Library.KeybindIndicatorPosition.Value = Library.SerializeIndicatorPosition(Position)
    end)
    Library.KeybindScale = Library:ApplyScaleTo(KeybindOuter)
end

Library.ToolbarPanels = {}
Library.Spectating = nil
Library.ThumbnailCache = Library.ThumbnailCache or {}
Library.ServerSortMode, Library.ServerSortDesc = 'Players', true
function Library:HideToolbarPanels()
    if self.WorkspaceWindow and self.WorkspaceWindow.HideCustomPanels then
        self.WorkspaceWindow.HideCustomPanels()
    end
    self.OpenToolbarPanel = nil
end

function Library:SetWatermarkVisibility(Bool)
    Library.Watermark.Visible = Bool
end

function Library:SetWatermark(Text)
    Library.WatermarkText.Text = tostring(Text or 'phowg host')
end
function Library:SetIndicatorOpacity(Opacity)
    self.IndicatorOpacity = math.clamp(tonumber(Opacity) or 1, 0.1, 1)
    self.Watermark.BackgroundTransparency, self.KeybindFrame.BackgroundTransparency =
        1 - self.IndicatorOpacity, 1 - self.IndicatorOpacity
end
function Library:ResetIndicators()
    self.Watermark.Position = UDim2.fromOffset(14, 12)
    self.KeybindFrame.Position = UDim2.new(0, 14, 0.5, 0)
    local position = Options.KeybindIndicatorPosition
    if position and self.SerializeIndicatorPosition then
        position.Value = self.SerializeIndicatorPosition(self.KeybindFrame.Position)
    end
end
function Library:SetKeybindShowInactive(Enabled)
    self.KeybindShowInactive = Enabled == true
    for _, option in pairs(Options) do
        if option.Type == 'KeyPicker' and option.Update then
            option:Update()
        end
    end
end

Library.NotificationStyle = 'Default'
Library.NotificationPosition = 'Bottom'
Library.KeybindIndicatorEnabled = false

function Library:SetKeybindIndicator(Bool)
    Library.KeybindIndicatorEnabled = Bool
    Library:RefreshKeybindVisibility()
end

function Library:RefreshKeybindVisibility()
    if not Library.KeybindFrame or not Library.KeybindContainer then
        return
    end

    if Library.VisualSafeMode or not Library.KeybindIndicatorEnabled then
        Library.KeybindFrame.Visible = false
        return
    end

    Library.KeybindFrame.Visible = (Library.KeybindVisibleRows or 0) > 0
end

function Library:SetNotificationStyle(style)
    local styles = { ['default'] = 'Default', ['white hat hacker'] = 'white hat hacker',
        ['juju'] = 'Juju', ['juju success'] = 'Juju success', ['juju alert'] = 'Juju alert', ['juju error'] = 'Juju error',
        ['gamesense'] = 'Gamesense', ['gamesensical'] = 'Gamesensical', ['simple'] = 'Simple' }
    self.NotificationStyle = styles[tostring(style):lower()] or 'Default'
    for entry in pairs(self.NotificationEntries or {}) do
        if not entry.Closed then
            entry.Style, entry.Dirty = self.NotificationStyle, true
            entry:Update(entry.RawText, entry.Fraction)
        end
    end
end

function Library:SetNotificationPosition(Position)
    local choices = { 'Bottom', 'Top', 'Bottom Left', 'Bottom Right', 'Top Left', 'Top Right' }
    self.NotificationPosition = table.find(choices, Position) and Position or 'Bottom'
    if self.RefreshNotifications then
        self:RefreshNotifications()
    end
end

function Library:AddNotificationBorder(Holder)
    Holder.ClipsDescendants = false
    return Library:CreateNeonBorder(Holder, 110)
end

Library.ProgressNotifications = {}
function Library:NotificationMessage(text)
    local plain = tostring(text or ''):lower()
        :gsub('[%c%s]+', ' ')
        :match('^%s*(.-)%s*$')
        :gsub('^%[neuro%.net%]%s*', '')
        :gsub('^%[phowg host%]%s*', '')
    return '[phowg host] ' .. plain
end
Library.NotificationEntries = {}
Library.NotificationSequence = 0
Library.NotificationLimit = 6
function Library:SetNotificationLimit(value)
    value = tonumber(value)
    if not value or value ~= value or math.abs(value) == math.huge then return end
    self.NotificationLimit = math.clamp(math.round(value), 1, 32)
    self:RefreshNotifications()
end
local function NotificationText(Text, Style)
    local Plain = Library:NotificationMessage(Text)
    if Style == 'white hat hacker' then
        Plain = '> [ phowg host ] ' .. Plain:gsub('^%[phowg host%]%s*', '')
        return Plain:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'), Plain
    end
    if Style == 'Simple' then
        Plain = '> ' .. Plain:gsub('^%[phowg host%]%s*', '')
    end
    local Safe = Plain:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;')
    if Style == 'Simple' or Style == 'Gamesensical' then
        local index = 0
        local accent = Library.AccentColor
        local color = string.format('#%02X%02X%02X', math.round(accent.R * 255), math.round(accent.G * 255), math.round(accent.B * 255))
        local rich = Safe:gsub('%S+', function(word)
            index += 1
            if (Style == 'Simple' and index % 2 == 0) or (Style == 'Gamesensical' and (index == 2 or index == 5 or index == 7)) then
                return '<font color="' .. color .. '">' .. word .. '</font>'
            end
            return word
        end)
        return rich, Plain
    end
    local Prefix, Body = Safe:match('^(%[[^%]]+%])%s*(.*)$')
    Prefix, Body = Prefix or '', Body or Safe
    Body = Body:gsub('unsynced', '<font color="#C86173">unsynced</font>')
    Body = Body:gsub('(landed on )(.+)( for [%d%.]+ damage)', '%1<font color="#83BD80">%2</font>%3')
    Body = Body:gsub('^(hit )(.+)( for [%d%.]+ damage)', '%1<font color="#83BD80">%2</font>%3')
    return '<font color="#A0A0A8">' .. Prefix .. '</font> ' .. Body, Plain
end
function Library:RefreshNotifications()
    if self.Unloaded or self.NotificationRefreshQueued then return end
    for entry in pairs(self.NotificationEntries or {}) do entry.Dirty = true end
    self.NotificationRefreshQueued = true
    task.defer(function()
        self.NotificationRefreshQueued = false
        if not self.Unloaded then self:ReflowNotifications() end
    end)
end
function Library:ReflowNotifications()
    if self.Unloaded or self.NotificationReflowing or not self.NotificationArea then
        return
    end
    self.NotificationReflowing = true
    local screen = ScreenGui.AbsoluteSize
    if screen.X < 100 or screen.Y < 100 then
        screen = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    end
    local scale = math.max(self.UIScale or 1, 0.01)
    local position = self.NotificationPosition or 'Bottom'
    local top = position:find('Top', 1, true) ~= nil
    local margin = top and math.min(60, screen.Y * 0.1) or math.min(125, screen.Y * 0.25 + 5) + 15
    local maxWidth = math.max(80, math.min(720, (screen.X - 32) / scale))
    local maxHeight = math.max(40, (screen.Y - margin - 16) / scale)
    local left, right = position:find('Left', 1, true), position:find('Right', 1, true)
    local area, layout = self.NotificationArea, self.NotificationLayout
    area.AnchorPoint = Vector2.new(left and 0 or right and 1 or 0.5, top and 0 or 1)
    area.Position = UDim2.new(
        left and 0 or right and 1 or 0.5,
        left and 16 or right and -16 or 0,
        top and 0 or 1,
        top and margin or -margin
    )
    area.Size = UDim2.fromOffset(maxWidth, maxHeight)
    layout.HorizontalAlignment = left and Enum.HorizontalAlignment.Left
        or right and Enum.HorizontalAlignment.Right
        or Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
    layout.Padding = UDim.new(0, 4)
    local entries = {}
    for entry in pairs(self.NotificationEntries) do
        if entry.Closed or not entry.Frame.Parent then
            self.NotificationEntries[entry] = nil
        else
            entries[#entries + 1] = entry
        end
    end
    table.sort(entries, function(a, b)
        if a.Priority ~= b.Priority then return a.Priority == true end
        return a.Order > b.Order
    end)
    self.NotificationCount = #entries
    local transient = 0
    for _, entry in ipairs(entries) do
        if not entry.Persistent then
            transient += 1
            if transient > 32 then
                entry:Destroy()
            end
        end
    end
    local used, visible = 0, 0
    for _, entry in ipairs(entries) do
        if not entry.Closed then
            if visible >= (self.NotificationLimit or 6) then
                entry.Frame.Visible = false
                continue
            end
            local hasProgress = type(entry.Fraction) == 'number'
            if
                entry.Dirty
                or entry.LayoutWidth ~= maxWidth
                or entry.LayoutHeight ~= maxHeight
                or entry.MeasuredFont ~= entry.Label.FontFace
                or entry.MeasuredSize ~= entry.Label.TextSize
            then
                local catWidth = entry.Style == 'white hat hacker' and math.ceil(self:GetTextBounds(entry.Cat.Text, entry.Cat.Font, entry.Cat.TextSize)) or 0
                local iconWidth = entry.Style:sub(1, 4) == 'Juju' and 21 or 0
                local extra = (entry.CanDismiss and 20 or 0) + (catWidth > 0 and catWidth + 6 or 0) + iconWidth
                local natural = self:GetTextBounds(entry.Plain, entry.Label.Font, entry.Label.TextSize)
                local rendered = entry.Label.TextBounds.X / scale
                if rendered > 0 then natural = math.max(natural, rendered) end
                local minimum = entry.Actions and 240 or 100
                local width = math.clamp(math.ceil(natural) + 16 + extra, math.min(minimum, maxWidth), maxWidth)
                local footer = (hasProgress and 4 or 0) + (entry.Actions and 26 or 0)
                local body = math.max(16, math.ceil(entry.Label.TextSize) + 4)
                local height = body + 8 + footer
                entry.Frame.Size = UDim2.fromOffset(width, height)
                entry.Label.Position, entry.Label.Size = UDim2.fromOffset(8 + iconWidth, 4), UDim2.new(1, -16 - extra, 0, body)
                entry.Icon.Position = UDim2.fromOffset(8, 4)
                entry.Icon.Size = UDim2.fromOffset(16, body)
                entry.Cat.Position = UDim2.new(1, -8 - (entry.CanDismiss and 20 or 0), 0, 4)
                entry.Cat.Size = UDim2.fromOffset(catWidth, body)
                if entry.Track then
                    entry.Track.Visible = hasProgress
                    entry.Track.Position = UDim2.fromOffset(8, body + 7)
                end
                if entry.Actions then
                    entry.Actions.Position = UDim2.fromOffset(8, body + 8 + (hasProgress and 4 or 0))
                end
                entry.Height, entry.LayoutWidth, entry.LayoutHeight, entry.MeasuredFont, entry.MeasuredSize, entry.Dirty =
                    height, maxWidth, maxHeight, entry.Label.FontFace, entry.Label.TextSize, false
            end
            if hasProgress then
                entry.Fill.Size = UDim2.fromScale(entry.Fraction, 1)
            end
            local gap = visible > 0 and 4 or 0
            local show = visible < (self.NotificationLimit or 6) and used + gap + entry.Height <= maxHeight
            local wasVisible = entry.Frame.Visible
            entry.Frame.Visible = show
            if show and not wasVisible and not entry.Introduced and not entry.Closing then
                entry.Introduced = true
                entry:Animate(true)
            end
            if show then
                used += entry.Height + gap
                visible += 1
            end
        end
    end
    self.NotificationReflowing = false
end
function Library:BuildNotification(Text, Style, CanDismiss, WithActions, Priority)
    if self.Unloaded then
        return
    end
    local entry: { [string]: any } = {
        Closed = false,
        Closing = false,
        Style = (Style == 'Gamesense' or Style == 'Gamesensical' or Style == 'Simple') and Style or (self.NotificationStyle or 'Default'),
        CanDismiss = CanDismiss == true,
        Persistent = Style == 'Progress' or WithActions == true,
        Priority = Priority == true,
    }
    self.NotificationSequence += 1
    entry.Order = self.NotificationSequence
    local holder = self:Create('Frame', {
        Name = 'NotificationSlot',
        Visible = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = self.NotificationArea,
        Size = UDim2.fromOffset(100, 24),
        ClipsDescendants = false,
        ZIndex = 100,
        LayoutOrder = entry.Priority and -entry.Order or entry.Order,
    })
    local outer = self:Create('CanvasGroup', {
        Name = 'Notification',
        Parent = holder,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromOffset(0, 0),
        GroupTransparency = self.ReducedMotion and 0 or 1,
        BackgroundColor3 = Color3.fromRGB(17, 17, 22),
        BorderSizePixel = 0,
        ClipsDescendants = false,
        ZIndex = 100,
    })
    entry.Frame = holder
    entry.Scale = self:Create('UIScale', { Parent = outer, Scale = self.ReducedMotion and 1 or 0.94 })
    self:StyleIndicator(outer)
    entry.Edge = outer:FindFirstChild('IndicatorBorder')
    entry.Inset = outer:FindFirstChild('InsetBorder')
    entry.Shading = outer:FindFirstChild('PanelShading')
    if entry.Priority and entry.Edge then
        self:RemoveFromRegistry(entry.Edge)
        entry.Edge.Thickness = 3
        entry.Edge.Color = Color3.fromRGB(255, 185, 75)
    end
    entry.Accent = outer:FindFirstChild('HeaderLine')
    entry.Label = self:CreateLabel({
        Name = 'Message',
        Parent = outer,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(8, 4),
        Size = UDim2.new(1, -16, 0, 16),
        TextSize = 12,
        TextColor3 = Color3.fromRGB(225, 225, 225),
        RichText = true,
        TextWrapped = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 102,
    })
    entry.Label.TextSize = 12
    entry.Cat = self:CreateLabel({
        Name = 'Cat', Parent = outer, BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(32, 16),
        Text = '\u{25E3}_\u{25E2}', TextSize = 12, Font = Enum.Font.Code,
        TextColor3 = self.AccentColor, TextXAlignment = Enum.TextXAlignment.Right,
        TextYAlignment = Enum.TextYAlignment.Center, Visible = entry.Style == 'white hat hacker', ZIndex = 102,
    })
    entry.Cat:SetAttribute('PhowgFixedFont', true)
    entry.Cat.Font = Enum.Font.Code
    self:AddToRegistry(entry.Cat, { TextColor3 = 'AccentColor' }, true)
    entry.Icon = self:CreateLabel({
        Name = 'JujuIcon', Parent = outer, BackgroundTransparency = 1,
        Size = UDim2.fromOffset(16, 16), TextSize = 14, Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
        Visible = false, ZIndex = 102,
    })
    entry.Track = self:Create('Frame', {
        Name = 'Progress',
        Parent = outer,
        Position = UDim2.fromOffset(8, 23),
        Size = UDim2.new(1, -16, 0, 2),
        BackgroundColor3 = self.MainColor,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 101,
    })
    entry.Fill = self:Create('Frame', {
        Parent = entry.Track,
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = self.AccentColor,
        BorderSizePixel = 0,
        ZIndex = 102,
    })
    self:AddToRegistry(entry.Track, { BackgroundColor3 = 'MainColor' }, true)
    self:AddToRegistry(entry.Fill, { BackgroundColor3 = 'AccentColor' }, true)
    if WithActions then
        entry.Actions = self:Create('Frame', {
            Name = 'Actions',
            Parent = outer,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, -16, 0, 24),
            ZIndex = 103,
        })
    end
    function entry:Update(NewText, Fraction)
        if self.Closed or not outer.Parent or Library.Unloaded then
            return
        end
        local rich, plain = NotificationText(NewText, self.Style)
        local fraction = type(Fraction) == 'number'
                and Fraction == Fraction
                and math.abs(Fraction) < math.huge
                and math.clamp(Fraction, 0, 1)
            or nil
        if self.Plain ~= nil and self.RawText == NewText and self.Fraction == fraction and self.RenderedStyle == self.Style then return end
        self.RenderedStyle = self.Style
        self.Cat.Visible = self.Style == 'white hat hacker'
        self.Icon.Visible = self.Style:sub(1, 4) == 'Juju'
        local simple = self.Style == 'Simple'
        local gamesensical = self.Style == 'Gamesensical'
        outer.BackgroundTransparency = simple and 1 or 0
        if self.Edge then self.Edge.Enabled = not simple and not gamesensical end
        if self.Inset then self.Inset.Visible = not simple and not gamesensical end
        if self.Accent then self.Accent.Visible = not simple and not gamesensical end
        if self.Shading then self.Shading.Enabled = not simple end
        self.Label.TextStrokeTransparency = (simple or gamesensical) and 0 or 1
        if self.Icon.Visible then
            local kind = self.Style:sub(6):lower()
            if kind == '' then
                local message = tostring(NewText):lower()
                kind = (message:find('fail', 1, true) or message:find('error', 1, true)) and 'error'
                    or (message:find('warn', 1, true) or message:find('unable', 1, true)) and 'alert' or 'success'
            end
            self.Icon.Text = kind == 'error' and 'x' or kind == 'alert' and '!' or '+'
            self.Icon.TextColor3 = kind == 'error' and Color3.fromRGB(255, 60, 63)
                or kind == 'alert' and Color3.fromRGB(255, 225, 0) or Color3.fromRGB(174, 255, 0)
        end
        self.Dirty = self.Dirty or self.Plain ~= plain or (self.Fraction ~= nil) ~= (fraction ~= nil)
        self.RawText = NewText
        self.Label.RichText = true
        self.Label.Text, self.Plain, self.Fraction = rich, plain, fraction
        Library:RefreshNotifications()
    end
    function entry:Animate(show)
        if self.Closed or not outer.Parent then return end
        for _, tween in ipairs(self.Tweens or {}) do tween:Cancel() end
        self.Tweens = {}
        if Library.ReducedMotion or not holder.Visible then
            outer.GroupTransparency, self.Scale.Scale = show and 0 or 1, 1
            outer.Position = UDim2.fromOffset(0, 0)
            return
        end
        local direction = Library.NotificationPosition or 'Bottom'
        local horizontal = direction:find('Left', 1, true) and -22
            or direction:find('Right', 1, true) and 22
            or 0
        local slide = UDim2.fromOffset(horizontal,
            horizontal == 0 and (direction:find('Top', 1, true) and -14 or 14) or 0)
        local animateScale = (Library.NotificationCount or 0) <= 8
        if show then
            outer.GroupTransparency, self.Scale.Scale, outer.Position = 1, animateScale and 0.9 or 1, slide
        end
        local fade = TweenInfo.new(show and 0.18 or 0.16, Enum.EasingStyle.Quad,
            show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
        local motion = TweenInfo.new(show and 0.34 or 0.18, show and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad,
            show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
        local settle = TweenInfo.new(show and 0.34 or 0.18,
            show and Enum.EasingStyle.Back or Enum.EasingStyle.Quad,
            show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
        self.Tweens = {
            TweenService:Create(outer, fade, { GroupTransparency = show and 0 or 1 }),
            TweenService:Create(outer, motion, { Position = show and UDim2.fromOffset(0, 0) or slide }),
        }
        if animateScale then
            self.Tweens[#self.Tweens + 1] = TweenService:Create(self.Scale, settle, { Scale = show and 1 or 0.94 })
        end
        for _, tween in ipairs(self.Tweens) do tween:Play() end
    end
    function entry:Destroy()
        if self.Closed then
            return
        end
        self.Closed = true
        if self.Timer and self.Timer ~= coroutine.running() then
            pcall(task.cancel, self.Timer)
        end
        self.Timer = nil
        for _, tween in ipairs(self.Tweens or {}) do tween:Cancel() end
        self.Tweens = nil
        holder:Destroy()
    end
    function entry:Close()
        if self.Closed or self.Closing then
            return
        end
        self.Closing = true
        if Library.ReducedMotion or not holder.Visible then
            self:Destroy()
            return
        end
        if self.Timer and self.Timer ~= coroutine.running() then pcall(task.cancel, self.Timer) end
        self:Animate(false)
        self.Timer = task.delay(0.2, function()
            self.Timer = nil
            self:Destroy()
        end)
    end
    function entry:Expire(Time)
        local seconds = tonumber(Time) or Library.NotifyDuration or 5
        if seconds ~= seconds or math.abs(seconds) == math.huge then
            seconds = 5
        end
        self.Timer = task.delay(math.clamp(seconds, 0.2, 120), function()
            self.Timer = nil
            self:Close()
        end)
    end
    if entry.CanDismiss then
        entry.CloseButton = self:Create('TextButton', {
            Name = 'Dismiss',
            Parent = outer,
            Position = UDim2.new(1, -20, 0, 4),
            Size = UDim2.fromOffset(16, 16),
            Text = 'Ã—',
            TextSize = 14,
            Font = self.Font,
            TextColor3 = self.FontColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 104,
        })
        entry.CloseButton.TextSize = 14
        entry.CloseButton.Activated:Connect(function()
            entry:Close()
        end)
    end
    outer.Destroying:Connect(function()
        entry.Closed = true
        if entry.Timer and entry.Timer ~= coroutine.running() then
            pcall(task.cancel, entry.Timer)
        end
        entry.Timer = nil
        for _, tween in ipairs(entry.Tweens or {}) do tween:Cancel() end
        entry.Tweens = nil
        Library.NotificationEntries[entry] = nil
        Library:RefreshNotifications()
    end)
    self.NotificationEntries[entry] = true
    entry:Update(Text)
    return entry
end
function Library:NotifyProgress(Text, Progress, CanDismiss)
    local entry = self:BuildNotification(Text, 'Progress', CanDismiss)
    if not entry then
        return
    end
    entry.Frame.Name = 'ProgressNotification'
    local Handle = { Closed = false, Frame = entry.Frame, Label = entry.Label, Fill = entry.Fill, Entry = entry }
    function Handle:Update(NewText, Fraction)
        if not self.Closed then
            entry:Update(NewText, Fraction)
        end
    end
    function Handle:Complete()
        if self.Closed then
            return
        end
        self.Closed = true
        Library.ProgressNotifications[self] = nil
        if Library.Unloaded then entry:Destroy() else entry:Close() end
    end
    Handle.Destroy = Handle.Complete
    entry.Frame.Destroying:Connect(function()
        Handle.Closed = true
        Library.ProgressNotifications[Handle] = nil
    end)
    self.ProgressNotifications[Handle] = true
    Handle:Update(Text, Progress)
    return Handle
end
function Library:NotifyGamesense(Text, Time)
    local entry = self:BuildNotification(Text, 'Gamesense')
    if entry then
        entry:Expire(Time)
        return entry.Frame
    end
    return nil
end
function Library:NotifySimple(Text, Time)
    local entry = self:BuildNotification(Text, 'Simple')
    if entry then
        entry:Expire(Time)
        return entry.Frame
    end
    return nil
end
function Library:NotifyGamesensical(Text, Time)
    local entry = self:BuildNotification(Text, 'Gamesensical')
    if entry then
        entry:Expire(Time)
        return entry.Frame
    end
    return nil
end
function Library:Notify(Text, Time, Priority)
    if self.Unloaded then
        return
    end
    local entry = self:BuildNotification(Text, self.NotificationStyle, nil, nil, Priority)
    if entry then
        entry:Expire(Time)
        return entry.Frame
    end
    return nil
end
Library:GiveSignal(ScreenGui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
    Library:RefreshNotifications()
end))
Library:RefreshNotifications()

Library.ThumbnailCache = Library.ThumbnailCache or {}
Library.ThumbActive = 0
Library.ThumbQueue, Library.ThumbPending = {}, {}
Library.ThumbHead, Library.ThumbTail = 1, 0
function Library:PumpThumbs()
    if self.Unloaded or self.ThumbPumping then return end
    self.ThumbPumping = true
    while self.ThumbActive < 6 and self.ThumbHead <= self.ThumbTail do
        local job = self.ThumbQueue[self.ThumbHead]
        self.ThumbQueue[self.ThumbHead] = nil
        self.ThumbHead += 1
        self.ThumbActive += 1
        task.spawn(function()
            local ok, th = pcall(function()
                return Players:GetUserThumbnailAsync(job.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
            end)
            if self.ThumbPending[job.UserId] == job then self.ThumbPending[job.UserId] = nil end
            if not self.Unloaded and ok and type(th) == 'string' and th ~= '' then
                self.ThumbnailCache[job.UserId] = th
                for avatar in pairs(job.Avatars) do if avatar.Parent then avatar.Image = th end end
            end
            self.ThumbActive -= 1
            self:PumpThumbs()
        end)
    end
    if self.ThumbHead > self.ThumbTail then
        self.ThumbHead, self.ThumbTail = 1, 0
    end
    self.ThumbPumping = false
end
function Library:FetchThumbnail(userId, avatar)
    if self.Unloaded then return end
    local cached = self.ThumbnailCache[userId]
    if cached then
        if avatar.Parent then avatar.Image = cached end
        return
    end
    local job = self.ThumbPending[userId]
    if job then job.Avatars[avatar] = true; return end
    job = { UserId = userId, Avatars = { [avatar] = true } }
    self.ThumbPending[userId] = job
    self.ThumbTail += 1
    self.ThumbQueue[self.ThumbTail] = job
    self:PumpThumbs()
end
function Library:SchedulePlayerRefresh()
    if Library.PlayerRefreshDue then
        return
    end
    Library.PlayerRefreshDue = true
    task.delay(0.25, function()
        Library.PlayerRefreshDue = nil
        if Library.PlayerRefreshFns then
            for _, fn in next, Library.PlayerRefreshFns do
                pcall(fn)
            end
        end
    end)
end
Library.PlayerContextMenu = nil
Library.PlayerJoinTimes = Library.PlayerJoinTimes or {}
Library.SilentWhitelist = Library.SilentWhitelist or {}
Library.StickyWhitelist = Library.StickyWhitelist or {}
Library.IsraelWhitelist = Library.IsraelWhitelist or {}
Library.IsraelProtected = Library.IsraelProtected or {}
function Library:GetCrewName(player)
    local ok, crew = pcall(function()
        local df = player:FindFirstChild('DataFolder')
        if not df then
            return nil
        end
        local info = df:FindFirstChild('Information')
        local c = (info and info:FindFirstChild('Crew')) or df:FindFirstChild('Crew')
        return c and c.Value or nil
    end)
    if not ok or not crew or tostring(crew) == '' or tostring(crew) == '0' then
        return nil
    end
    return tostring(crew)
end
function Library:GetCrewGroupName(crewId)
    local num = tonumber(crewId)
    if not num then
        return tostring(crewId)
    end
    Library.CrewNameCache = Library.CrewNameCache or {}
    if Library.CrewNameCache[num] then
        return Library.CrewNameCache[num]
    end
    local pd = Library.PhongData or (getgenv and getgenv().PhowgData) or nil
    if pd and pd.CrewNameCache and pd.CrewNameCache[num] then
        Library.CrewNameCache[num] = pd.CrewNameCache[num]
        return pd.CrewNameCache[num]
    end
    Library.CrewResolving = Library.CrewResolving or {}
    if not Library.CrewResolving[num] then
        Library.CrewResolving[num] = true
        task.spawn(function()
            local ok, info = pcall(function()
                return game:GetService('GroupService'):GetGroupInfoAsync(num)
            end)
            if ok and info and info.Name then
                Library.CrewNameCache[num] = info.Name
                if pd and pd.CrewNameCache then
                    pd.CrewNameCache[num] = info.Name
                end
            else
                Library.CrewNameCache[num] = tostring(num)
            end
            Library.CrewResolving[num] = nil
            Library:SchedulePlayerRefresh()
        end)
    end
    return tostring(crewId)
end
function Library:GetCrewDisplayWithCount(player)
    local crewId = Library:GetCrewName(player)
    if not crewId then
        return 'No Crew'
    end
    local count = 0
    for _, p in ipairs(Players:GetPlayers()) do
        local cid = Library:GetCrewName(p)
        if cid == crewId then
            count = count + 1
        end
    end
    return Library:GetCrewGroupName(crewId) .. ' (' .. tostring(count) .. ')'
end
function Library:FormatJoinedTime(plr)
    local joinAt = Library.PlayerJoinTimes[plr] or Library.PlayerJoinTimes[plr.UserId]
    if not joinAt then
        local pd = Library.PhongData or (getgenv and getgenv().PhowgData) or (getgenv and getgenv().Data) or nil
        if pd and pd.PlayerJoinAt and pd.PlayerJoinAt[plr] then
            joinAt = pd.PlayerJoinAt[plr]
        end
    end
    if not joinAt then
        return 'Joined just now'
    end
    local elapsed = math.max(0, math.floor(tick() - joinAt))
    local h = math.floor(elapsed / 3600)
    local m = math.floor((elapsed % 3600) / 60)
    local s = elapsed % 60
    return string.format('Joined %02d:%02d:%02d ago', h, m, s)
end
function Library:IsRageWhitelisted(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Options and Options.whitelist_select and Options.whitelist_select.Value then
        local v = Options.whitelist_select.Value
        if type(v) == 'table' and v[player.Name] then
            return true
        end
    end
    if Library.PhongData and Library.PhongData.RageWhitelist and Library.PhongData.RageWhitelist[player] then
        return true
    end
    if getgenv().Data and getgenv().Data.RageWhitelist and getgenv().Data.RageWhitelist[player] then
        return true
    end
    return false
end
function Library:IsSilentWhitelisted(player)
    return Library.SilentWhitelist[player] == true
end
function Library:IsStickyWhitelisted(player)
    return Library.StickyWhitelist[player] == true
end
function Library:IsIsraelWhitelisted(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Options and Options.israel_whitelist_select and Options.israel_whitelist_select.Value then
        local v = Options.israel_whitelist_select.Value
        if type(v) == 'table' and v[player.Name] then
            return true
        end
    end
    if Library.IsraelWhitelist[player] then
        return true
    end
    if Library.PhongData and Library.PhongData.IsraelWhitelist and Library.PhongData.IsraelWhitelist[player] then
        return true
    end
    if getgenv().Data and getgenv().Data.IsraelWhitelist and getgenv().Data.IsraelWhitelist[player] then
        return true
    end
    return false
end
function Library:IsProtectedByIsrael(player)
    return Library.IsraelProtected[player] == true
        or Library:IsIsraelWhitelisted(player)
            and (Toggles and Toggles.israel_whitelist_protect and Toggles.israel_whitelist_protect.Value)
end
function Library:TeleportToPlayer(target)
    local char = LocalPlayer.Character
    local tchar = target.Character
    if char and tchar and tchar:FindFirstChild('HumanoidRootPart') and char:FindFirstChild('HumanoidRootPart') then
        char.HumanoidRootPart.CFrame = tchar.HumanoidRootPart.CFrame + Vector3.new(0, 3, 3)
        Library:Notify('Teleported to ' .. target.Name, 2)
    else
        Library:Notify('Cannot teleport', 2)
    end
end
function Library:ToggleRageWhitelist(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Library:IsRageWhitelisted(player) then
        if Options and Options.whitelist_select then
            local cur = Options.whitelist_select.Value or {}
            local dict = {}
            for k, v in pairs(cur) do
                if k ~= player.Name then
                    dict[k] = v
                end
            end
            Options.whitelist_select:SetValue(dict)
        end
        if Library.PhongData and Library.PhongData.RageWhitelist then
            Library.PhongData.RageWhitelist[player] = nil
        end
        if getgenv().Data and getgenv().Data.RageWhitelist then
            getgenv().Data.RageWhitelist[player] = nil
        end
        Library:Notify('Unwhitelisted ' .. player.Name .. ' from ragebot', 2)
    else
        Library:WhitelistRagebot(player)
    end
end
function Library:WhitelistRagebot(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Options and Options.whitelist_select then
        local cur = Options.whitelist_select.Value or {}
        local dict = {}
        for k, v in pairs(cur) do
            dict[k] = v
        end
        dict[player.Name] = true
        Options.whitelist_select:SetValue(dict)
    end
    if Library.PhongData and Library.PhongData.RageWhitelist ~= nil then
        Library.PhongData.RageWhitelist[player] = true
    end
    if getgenv().Data and getgenv().Data.RageWhitelist ~= nil then
        getgenv().Data.RageWhitelist[player] = true
    end
end
function Library:ToggleSilentWhitelist(player)
    if Library:IsSilentWhitelisted(player) then
        Library.SilentWhitelist[player] = nil
        Library:Notify('Unwhitelisted ' .. player.Name .. ' from silent aim', 2)
    else
        Library:WhitelistSilent(player)
    end
end
function Library:WhitelistSilent(player)
    Library.SilentWhitelist[player] = true
    if Library.OnSilentWhitelist then
        Library.OnSilentWhitelist(player)
    end
end
function Library:ToggleStickyWhitelist(player)
    if Library:IsStickyWhitelisted(player) then
        Library.StickyWhitelist[player] = nil
        Library:Notify('Unwhitelisted ' .. player.Name .. ' from sticky aim', 2)
    else
        Library:WhitelistSticky(player)
    end
end
function Library:WhitelistSticky(player)
    Library.StickyWhitelist[player] = true
    if Library.OnStickyWhitelist then
        Library.OnStickyWhitelist(player)
    end
end
function Library:ToggleIsraelWhitelist(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Library:IsIsraelWhitelisted(player) then
        if Options and Options.israel_whitelist_select then
            local cur = Options.israel_whitelist_select.Value or {}
            local dict = {}
            for k, v in pairs(cur) do
                if k ~= player.Name then
                    dict[k] = v
                end
            end
            Options.israel_whitelist_select:SetValue(dict)
        end
        Library.IsraelWhitelist[player] = nil
        if Library.PhongData and Library.PhongData.IsraelWhitelist then
            Library.PhongData.IsraelWhitelist[player] = nil
        end
        if getgenv().Data and getgenv().Data.IsraelWhitelist then
            getgenv().Data.IsraelWhitelist[player] = nil
        end
        Library:Notify('Unwhitelisted ' .. player.Name .. ' from israel support', 2)
    else
        Library:WhitelistIsrael(player)
    end
end
function Library:WhitelistIsrael(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Options and Options.israel_whitelist_select then
        local cur = Options.israel_whitelist_select.Value or {}
        local dict = {}
        for k, v in pairs(cur) do
            dict[k] = v
        end
        dict[player.Name] = true
        Options.israel_whitelist_select:SetValue(dict)
    else
        Library.IsraelWhitelist[player] = true
    end
    if Library.PhongData and Library.PhongData.IsraelWhitelist ~= nil then
        Library.PhongData.IsraelWhitelist[player] = true
    end
    if Library.ScriptData and Library.ScriptData.IsraelWhitelist ~= nil then
        Library.ScriptData.IsraelWhitelist[player] = true
    end
end
function Library:ToggleProtectByIsrael(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    if Library.IsraelProtected[player] then
        Library.IsraelProtected[player] = nil
        Library.IsraelWhitelist[player] = nil
        if Library.PhongData and Library.PhongData.IsraelWhitelist then
            Library.PhongData.IsraelWhitelist[player] = nil
        end
        if Options and Options.israel_whitelist_select then
            local cur = Options.israel_whitelist_select.Value or {}
            local dict = {}
            for k, v in pairs(cur) do
                if k ~= player.Name then
                    dict[k] = v
                end
            end
            Options.israel_whitelist_select:SetValue(dict)
        end
        Library:Notify('Unprotected ' .. player.Name .. ' from israel', 2)
    else
        Library:ProtectByIsrael(player)
    end
end
function Library:ProtectByIsrael(player)
    Library.IsraelProtected[player] = true
    Library.IsraelWhitelist[player] = true
    if Library.PhongData and Library.PhongData.IsraelWhitelist ~= nil then
        Library.PhongData.IsraelWhitelist[player] = true
    end
    if Options and Options.israel_whitelist_select then
        local cur = Options.israel_whitelist_select.Value or {}
        local dict = {}
        for k, v in pairs(cur) do
            dict[k] = v
        end
        dict[player.Name] = true
        Options.israel_whitelist_select:SetValue(dict)
    end
    if Toggles and Toggles.israel_whitelist_protect then
        Toggles.israel_whitelist_protect:SetValue(true)
    end
    if Toggles and Toggles.punishment_enabled then
        Toggles.punishment_enabled:SetValue(true)
    end
    if Library.ScriptData and Library.ScriptData.IsraelWhitelist ~= nil then
        Library.ScriptData.IsraelWhitelist[player] = true
    end
end
function Library:IsFullyWhitelisted(player)
    if Library.FullWhitelist and Library.FullWhitelist[player] then
        return true
    end
    if Library.SilentWhitelist and Library.SilentWhitelist[player] then
        return true
    end
    if Library.StickyWhitelist and Library.StickyWhitelist[player] then
        return true
    end
    if Library:IsIsraelWhitelisted(player) then
        return true
    end
    if Library:IsRageWhitelisted(player) then
        return true
    end
    return false
end
function Library:WhitelistFully(player, quiet)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    Library.FullWhitelist = Library.FullWhitelist or {}
    Library.FullWhitelist[player] = true
    Library:WhitelistRagebot(player)
    Library:WhitelistSilent(player)
    Library:WhitelistSticky(player)
    Library:WhitelistIsrael(player)
    local pd = Library.PhongData or (getgenv and (getgenv().PhowgData or getgenv().Data)) or nil
    if pd then
        pd.FullWhitelist = pd.FullWhitelist or {}
        pd.FullWhitelist[player] = true
        pd.RageWhitelist = pd.RageWhitelist or {}
        pd.RageWhitelist[player] = true
        pd.IsraelWhitelist = pd.IsraelWhitelist or {}
        pd.IsraelWhitelist[player] = true
        if pd.SilentAimStickyTargets then
            pd.SilentAimStickyTargets[player] = nil
        end
        if pd.LockedTargets then
            pd.LockedTargets[player] = nil
        end
        if pd.DropdownTargets then
            pd.DropdownTargets[player] = nil
        end
        if pd.SingleLockedTarget == player then
            pd.SingleLockedTarget = nil
        end
        if pd.CurrentActionTarget == player then
            pd.CurrentActionTarget = nil
        end
        if pd.CurrentMainTarget == player then
            pd.CurrentMainTarget = nil
        end
        pd.TargetListCache = nil
    end
    local pf = getgenv and getgenv().PhowgFunc or nil
    if pf then
        if pf.updatetargetlabel then
            pcall(pf.updatetargetlabel)
        end
        if pf.updatetracers then
            pcall(pf.updatetracers)
        end
    end
    if Library.OnSilentWhitelist then
        Library.OnSilentWhitelist(player)
    end
    if Library.OnStickyWhitelist then
        Library.OnStickyWhitelist(player)
    end
    if not quiet then
        Library:Notify('whitelisted fully ' .. player.Name, 2)
    end
end
function Library:WhitelistCrew(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    local cid = Library:GetCrewName(player)
    if not cid then
        Library:WhitelistFully(player)
        return
    end
    local pd = Library.PhongData or (getgenv and (getgenv().PhowgData or getgenv().Data)) or nil
    if pd then
        pd.WhitelistedCrews = pd.WhitelistedCrews or {}
        pd.WhitelistedCrews[tostring(cid)] = true
    end
    local members = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if Library:GetCrewName(p) == cid then
            members[#members + 1] = p
        end
    end
    for _, p in ipairs(members) do
        Library:WhitelistFully(p, #members > 1)
    end
    if #members > 1 then
        Library:Notify('whitelisted crew ' .. tostring(Library:GetCrewGroupName(cid)), 2)
    end
end
function Library:UnwhitelistFully(player, quiet)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    Library.FullWhitelist = Library.FullWhitelist or {}
    Library.FullWhitelist[player] = nil
    Library.SilentWhitelist = Library.SilentWhitelist or {}
    Library.SilentWhitelist[player] = nil
    Library.StickyWhitelist = Library.StickyWhitelist or {}
    Library.StickyWhitelist[player] = nil
    Library.IsraelWhitelist = Library.IsraelWhitelist or {}
    Library.IsraelWhitelist[player] = nil
    if Options and Options.whitelist_select then
        local cur = Options.whitelist_select.Value or {}
        local dict = {}
        for k, v in pairs(cur) do
            if k ~= player.Name then
                dict[k] = v
            end
        end
        Options.whitelist_select:SetValue(dict)
    end
    if Options and Options.israel_whitelist_select then
        local cur = Options.israel_whitelist_select.Value or {}
        local dict = {}
        for k, v in pairs(cur) do
            if k ~= player.Name then
                dict[k] = v
            end
        end
        Options.israel_whitelist_select:SetValue(dict)
    end
    if Library.ScriptData and Library.ScriptData.IsraelWhitelist then
        Library.ScriptData.IsraelWhitelist[player] = nil
    end
    local pd = Library.PhongData or (getgenv and (getgenv().PhowgData or getgenv().Data)) or nil
    if pd then
        if pd.FullWhitelist then
            pd.FullWhitelist[player] = nil
        end
        if pd.RageWhitelist then
            pd.RageWhitelist[player] = nil
        end
        if pd.IsraelWhitelist then
            pd.IsraelWhitelist[player] = nil
        end
        if pd.SilentAimStickyTargets then
            pd.SilentAimStickyTargets[player] = nil
        end
        if pd.SilentAimStickyTarget == player then
            pd.SilentAimStickyTarget = nil
        end
        if pd.SilentAimTarget == player then
            pd.SilentAimTarget = nil
            pd.SilentAimPos = nil
            pd.SilentAimHitPart = nil
        end
        if pd.LockedTargets then
            pd.LockedTargets[player] = nil
        end
        if pd.DropdownTargets then
            pd.DropdownTargets[player] = nil
        end
        if pd.AssistLockedTarget == player then
            pd.AssistLockedTarget = nil
            pd.AssistAimPos = nil
            pd.AssistAimPart = nil
        end
        if pd.SingleLockedTarget == player then
            pd.SingleLockedTarget = nil
        end
        if pd.CurrentActionTarget == player then
            pd.CurrentActionTarget = nil
        end
        if pd.CurrentMainTarget == player then
            pd.CurrentMainTarget = nil
        end
        pd.TargetListCache = nil
    end
    if Library.OnSilentWhitelist then
        pcall(Library.OnSilentWhitelist, player)
    end
    if Library.OnStickyWhitelist then
        pcall(Library.OnStickyWhitelist, player)
    end
    local pf = getgenv and getgenv().PhowgFunc or nil
    if pf then
        if pf.purgesilentwhitelisted then
            pcall(pf.purgesilentwhitelisted)
        end
        if pf.updatetargetlabel then
            pcall(pf.updatetargetlabel)
        end
        if pf.updatetracers then
            pcall(pf.updatetracers)
        end
    end
    if not quiet then
        Library:Notify('unwhitelisted ' .. player.Name, 2)
    end
end
function Library:UnwhitelistCrew(player)
    Options = Options or (getgenv and getgenv().Options) or nil
    Toggles = Toggles or (getgenv and getgenv().Toggles) or nil
    local cid = Library:GetCrewName(player)
    if not cid then
        Library:UnwhitelistFully(player)
        return
    end
    local pd = Library.PhongData or (getgenv and (getgenv().PhowgData or getgenv().Data)) or nil
    if pd and pd.WhitelistedCrews then
        pd.WhitelistedCrews[tostring(cid)] = nil
        pd.TargetListCache = nil
    end
    local members = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if Library:GetCrewName(p) == cid then
            members[#members + 1] = p
        end
    end
    for _, p in ipairs(members) do
        Library:UnwhitelistFully(p, #members > 1)
    end
    if #members > 1 then
        Library:Notify('unwhitelisted crew ' .. tostring(Library:GetCrewGroupName(cid)), 2)
    end
end
function Library:StopPlayerView()
    for _, connection in ipairs(self.PlayerViewConnections or {}) do
        connection:Disconnect()
    end
    self.PlayerViewConnections = nil
    self.Spectating = nil
    local camera = workspace.CurrentCamera
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass('Humanoid')
    if camera and humanoid then
        camera.CameraSubject = humanoid
    end
end
function Library:StartPlayerView(target)
    local humanoid = target.Character and target.Character:FindFirstChildOfClass('Humanoid')
    if not humanoid or not workspace.CurrentCamera then
        self:Notify('Player has no character to view', 2)
        return
    end
    self:StopPlayerView()
    self.Spectating = target
    workspace.CurrentCamera.CameraSubject = humanoid
    local elapsed = 0
    self.PlayerViewConnections = {
        RunService.Heartbeat:Connect(function(delta)
            elapsed = elapsed + delta
            if elapsed < 0.25 then
                return
            end
            elapsed = 0
            if self.Unloaded or target.Parent ~= Players then
                self:StopPlayerView()
                return
            end
            local subject = target.Character and target.Character:FindFirstChildOfClass('Humanoid')
            local camera = workspace.CurrentCamera
            if camera and subject and camera.CameraSubject ~= subject then
                camera.CameraSubject = subject
            end
        end),
        Players.PlayerRemoving:Connect(function(player)
            if player == target then
                self:StopPlayerView()
            end
        end),
    }
end
function Library:SetPlayerInspectorMenuVisible(visible)
    local state = self.PlayerInspector
    if not state or state.Closing or not state.Frame.Parent then
        return
    end
    state.Suspended = not visible
    if state.Tween then
        state.Tween:Cancel()
        state.Tween = nil
    end
    local tween = self.ControlTweens[state.Frame]
    if tween then
        tween:Cancel()
        self.ControlTweens[state.Frame] = nil
        self.ControlTweenGoals[state.Frame] = nil
    end
    state.Frame.Visible = visible
    if state.DetailFrame then
        state.DetailFrame.Visible = visible
    end
    if not visible then
        return
    end
    if state.Resize then
        state.Resize()
    end
    if state.Destination then
        state.Frame.Position = state.Destination
    end
    state.Frame.GroupTransparency = self.ReducedMotion and 0 or 0.2
    self:AnimateControl(state.Frame, { GroupTransparency = 0 })
    if state.Refresh then
        self:SafeCallback(state.Refresh)
    end
end
function Library:ClosePlayerInspector(immediate)
    local state = self.PlayerInspector
    if not state or state.Closing then
        return
    end
    state.Closing = true
    if state.DetailFrame and state.DetailFrame.Parent then
        state.DetailFrame.Visible = false
    end
    if state.Tween then
        state.Tween:Cancel()
    end
    if immediate or self.ReducedMotion then
        state.Frame:Destroy()
        return
    end
    state.Tween = TweenService:Create(
        state.Frame,
        TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
        { Position = UDim2.new(1, state.Frame.AbsoluteSize.X + 24, 0, 16), GroupTransparency = 1 }
    )
    state.Tween:Play()
    task.delay(0.23, function()
        if state.Frame.Parent then
            state.Frame:Destroy()
        end
    end)
end
function Library:GetPlayerInspectorProtection(player)
    self.PlayerProtectionCache = self.PlayerProtectionCache or setmetatable({}, { __mode = 'k' })
    local entry = self.PlayerProtectionCache[player]
    local pd = self.PhongData
    local pf = getgenv and getgenv().PhowgFunc
    if not pd or not pd.Shield or not pf or not pf.load_protection_groups then
        return 'Protection unavailable'
    end
    if not entry then
        entry = { Record = { Memberships = {}, Roles = {} }, RetryAt = 0, Loading = false }
        self.PlayerProtectionCache[player] = entry
    end
    local record = pd.ShieldChecks and pd.ShieldChecks[player] or entry.Record
    if not record.GroupsLoaded and not entry.Loading and tick() >= entry.RetryAt then
        entry.Loading = true
        task.spawn(function()
            local ok, loaded = pcall(pf.load_protection_groups, pf, player, record)
            entry.Loading, entry.RetryAt = false, tick() + 10
            entry.Failed = not ok or not loaded
        end)
    end
    local flags, seen = {}, {}
    local function add(value)
        if not seen[value] then
            seen[value] = true
            flags[#flags + 1] = value
        end
    end
    if pd.Shield.MarkedIds and pd.Shield.MarkedIds[player.UserId] then
        add('Marked reporter')
    end
    for id, group in pairs(pd.Shield.KickGroups or {}) do
        if record.Memberships[tonumber(id)] then
            add(tostring(type(group) == 'table' and group.Name or id))
        end
    end
    for id, group in pairs(pd.Shield.ModGroups or {}) do
        if type(group) == 'table' and record.Memberships[tonumber(id)] then
            local role = record.Roles[tonumber(id)]
            if group.Kick or type(group.Forbidden) == 'table' and table.find(group.Forbidden, role) then
                add(tostring(group.Name or id) .. (role and ' / ' .. role or ''))
            end
        end
    end
    if #flags > 0 then
        return table.concat(flags, '\n')
    end
    return record.GroupsLoaded and 'No protection flags'
        or entry.Failed and 'Group check unavailable'
        or 'Checking staff roles...'
end
function Library:GetPlayerIntelligenceRows(player)
    local rows, full = {}, {}
    local function display(value)
        if value == nil then
            return 'not replicated'
        end
        if type(value) == 'boolean' then
            return value and 'on' or 'off'
        end
        if typeof(value) == 'Instance' then
            return value:GetFullName()
        end
        local text = tostring(value)
        if not utf8.len(text) then
            text = text:gsub('[^%w%p%s]', function(byte)
                return ('\\x%02X'):format(string.byte(byte))
            end)
        end
        return text
    end
    local function add(key, value)
        local text = key .. ': ' .. display(value)
        full[#full + 1] = text
        local boundary = utf8.offset(text, 513)
        rows[#rows + 1] = boundary and text:sub(1, boundary - 1) .. ' [copy info for full value]' or text
    end
    local function heading(text)
        rows[#rows + 1] = ''
        rows[#rows + 1] = text
        full[#full + 1] = '\n' .. text
    end
    heading('IDENTITY')
    add('username', player.Name)
    add('display name', player.DisplayName)
    add('user id', player.UserId)
    add('account age (days)', player.AccountAge)
    add('team', player.Team and player.Team.Name or 'none')
    heading('GAME SETTINGS')
    for _, name in ipairs({
        'AutoShoot',
        'Slide',
        'AutoReload',
        'AutoRun',
        'LegacyShooting',
        'LegacyWalk',
        'MacroHold',
        'MacroKey',
        'MacroSpeed',
        'AimSensitivity',
        'TouchSensitivity',
        'FOV',
        'GunFX',
        'GunSounds',
        'SkinAnimations',
        'ExplosionShake',
        'LowGFX',
        'Shadows',
        'BoomBox',
        'Vehicles',
        'FlamePitch',
        'AntiFling',
        'NoSeat',
        'Passenger',
        'KeybindHints',
        'HitMarkers',
        'CooldownIndicators',
        'PartyInvites',
        'TeamPings',
        'EloDisplay',
        'Stats',
        'NameEmoji',
        'LowerKnife',
    }) do
        local value = player:GetAttribute(name)
        if value == nil and name == 'LowGFX' then
            value = player:GetAttribute('LOWGFX')
        end
        add(name, value)
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass('Humanoid')
    if humanoid then
        heading('CHARACTER STATE')
        for _, name in ipairs({
            'Health',
            'MaxHealth',
            'WalkSpeed',
            'JumpPower',
            'JumpHeight',
            'HipHeight',
            'Sit',
            'PlatformStand',
            'AutoRotate',
            'MoveDirection',
            'FloorMaterial',
            'RigType',
        }) do
            add(name, humanoid[name])
        end
        add('state', humanoid:GetState())
    end
    local function attributes(node, name)
        if not node then
            return
        end
        heading(name)
        local values, names = node:GetAttributes(), {}
        for key in pairs(values) do
            names[#names + 1] = key
        end
        table.sort(names)
        if #names == 0 then
            rows[#rows + 1] = 'none replicated'
        end
        for _, key in ipairs(names) do
            add(key, values[key])
        end
    end
    attributes(player, 'PLAYER ATTRIBUTES')
    attributes(character, 'CHARACTER ATTRIBUTES')
    attributes(humanoid, 'HUMANOID ATTRIBUTES')
    local function values(node, prefix, depth)
        if not node or depth > 3 then
            return
        end
        local children = node:GetChildren()
        table.sort(children, function(a, b)
            return a.Name < b.Name
        end)
        for _, child in ipairs(children) do
            local key = prefix == '' and child.Name or prefix .. '.' .. child.Name
            if child:IsA('ValueBase') then
                add(key, child.Value)
            elseif child:IsA('Folder') then
                values(child, key, depth + 1)
            end
        end
    end
    heading('BODY EFFECTS')
    values(character and character:FindFirstChild('BodyEffects'), '', 0)
    heading('REPLICATED PLAYER DATA')
    values(player:FindFirstChild('DataFolder'), '', 0)
    return rows, table.concat(full, '\n')
end
function Library:CreateInspectorInventory(state, target, inventory, controls, body, title, label)
    local controller = { Records = {}, ContainerConnections = {}, LayoutDirty = true, Sequence = 0 }
    local function disconnect(connections)
        for _, connection in pairs(connections) do
            connection:Disconnect()
        end
        table.clear(connections)
    end
    local function listen(connections, signal, callback)
        local shared = getgenv and getgenv().PhowgSharedConnect
        local connection = shared and shared(signal, callback, target, 'inspector inventory') or signal:Connect(callback)
        connections[#connections + 1] = connection
        return connection
    end
    local function destroyRow(record)
        if not record.Row then
            return
        end
        self:RemoveFromRegistry(record.Row)
        self:RemoveFromRegistry(record.NameLabel)
        self:RemoveFromRegistry(record.AmmoLabel)
        record.Row:Destroy()
        record.Row, record.NameLabel, record.AmmoLabel = nil, nil, nil
        controller.LayoutDirty = true
    end
    local function bindValues(record)
        local tool = record.Tool
        local ammo, maximum = tool:FindFirstChild('Ammo'), tool:FindFirstChild('MaxAmmo')
        if ammo and not ammo:IsA('ValueBase') then
            ammo = nil
        end
        if maximum and not maximum:IsA('ValueBase') then
            maximum = nil
        end
        if record.Ammo == ammo and record.Maximum == maximum then
            return
        end
        disconnect(record.ValueConnections)
        record.Ammo, record.Maximum, record.Dirty = ammo, maximum, true
        controller.LayoutDirty = true
        for _, value in pairs({ ammo, maximum }) do
            listen(record.ValueConnections, value:GetPropertyChangedSignal('Value'), function()
                record.Dirty = true
            end)
        end
    end
    local function observe(tool)
        if not tool:IsA('Tool') then
            return
        end
        local record = controller.Records[tool]
        if record then
            record.Dirty = true
            return
        end
        controller.Sequence += 1
        record = { Tool = tool, Connections = {}, ValueConnections = {}, Dirty = true, Sequence = controller.Sequence }
        controller.Records[tool] = record
        listen(record.Connections, tool.ChildAdded, function(child)
            if child.Name == 'Ammo' or child.Name == 'MaxAmmo' then
                bindValues(record)
            end
        end)
        listen(record.Connections, tool.ChildRemoved, function(child)
            if child == record.Ammo or child == record.Maximum then
                bindValues(record)
            end
        end)
        listen(record.Connections, tool:GetPropertyChangedSignal('Name'), function()
            record.Dirty = true
            controller.LayoutDirty = true
        end)
        listen(record.Connections, tool:GetAttributeChangedSignal('MaxAmmo'), function()
            record.Dirty = true
        end)
        bindValues(record)
        controller.LayoutDirty = true
    end
    local function remove(record)
        disconnect(record.Connections)
        disconnect(record.ValueConnections)
        destroyRow(record)
        controller.Records[record.Tool] = nil
    end
    local function bindContainers()
        local character, backpack = target.Character, target:FindFirstChildOfClass('Backpack')
        if controller.Character == character and controller.Backpack == backpack then
            return
        end
        disconnect(controller.ContainerConnections)
        controller.Character, controller.Backpack = character, backpack
        for _, container in pairs({ character, backpack }) do
            listen(controller.ContainerConnections, container.ChildAdded, observe)
            listen(controller.ContainerConnections, container.ChildRemoved, function(tool)
                local record = controller.Records[tool]
                if record then
                    record.Dirty = true
                    controller.LayoutDirty = true
                end
            end)
            for _, tool in ipairs(container:GetChildren()) do
                observe(tool)
            end
        end
        controller.LayoutDirty = true
    end
    function controller:Refresh()
        if self.Closed or state.Closing then
            return
        end
        bindContainers()
        local data = Library.PhongData
        local esp = data and data.ESPInstance or getgenv and getgenv().ESP
        local themeChanged = self.Accent ~= Library.AccentColor
            or self.Font ~= Library.FontColor
            or self.Outline ~= Library.OutlineColor
            or self.ESP ~= esp
        self.Accent, self.Font, self.Outline, self.ESP =
            Library.AccentColor, Library.FontColor, Library.OutlineColor, esp
        for tool, record in pairs(self.Records) do
            if not tool.Parent or tool.Parent ~= self.Character and tool.Parent ~= self.Backpack then
                remove(record)
            elseif not record.Ammo then
                destroyRow(record)
            elseif record.Dirty or themeChanged or not record.Row then
                record.Dirty = false
                local equipped = tool.Parent == self.Character
                local amount = tonumber(record.Ammo.Value) or 0
                local maximum = record.Maximum and record.Maximum.Value or tool:GetAttribute('MaxAmmo')
                local text = tostring(record.Ammo.Value) .. ' / ' .. tostring(maximum or '?')
                local fraction = math.clamp(amount / math.max(1, tonumber(maximum) or 1), 0, 1)
                if not record.Row then
                    local row = Library:Create('Frame', {
                        Parent = inventory,
                        BackgroundColor3 = Library.MainColor,
                        BorderSizePixel = 0,
                        Size = UDim2.new(1, 0, 0, 54),
                        ZIndex = 313,
                    })
                    Library:AddToRegistry(row, { BackgroundColor3 = 'MainColor' })
                    record.Row = row
                    record.Bar = Library:Create(
                        'Frame',
                        { Parent = row, BorderSizePixel = 0, Position = UDim2.fromOffset(90, 49), ZIndex = 314 }
                    )
                    record.Edge = Library:Create('Frame', {
                        Parent = row,
                        BorderSizePixel = 0,
                        Position = UDim2.fromOffset(0, 7),
                        Size = UDim2.new(0, 2, 1, -14),
                        ZIndex = 314,
                    })
                    record.Icon = Library:Create('ImageLabel', {
                        Parent = row,
                        BackgroundTransparency = 1,
                        ScaleType = Enum.ScaleType.Fit,
                        Position = UDim2.fromOffset(9, 10),
                        Size = UDim2.fromOffset(70, 34),
                        ZIndex = 314,
                    })
                    record.NameLabel = label(row, '', 7, 18, 12)
                    record.NameLabel.Position, record.NameLabel.Size = UDim2.fromOffset(90, 7), UDim2.new(1, -98, 0, 18)
                    record.AmmoLabel = label(row, '', 29, 16, 11)
                    record.AmmoLabel.Position, record.AmmoLabel.Size, record.AmmoLabel.TextTransparency =
                        UDim2.fromOffset(90, 29), UDim2.new(1, -98, 0, 16), 0.35
                    self.LayoutDirty = true
                end
                if record.DisplayName ~= tool.Name or themeChanged then
                    record.DisplayName = tool.Name
                    record.Icon.Image = esp and esp.GetWeaponIconAsset and esp:GetWeaponIconAsset(tool.Name) or ''
                end
                local name = tool.Name .. (equipped and '  / held' or '')
                if record.NameLabel.Text ~= name then
                    record.NameLabel.Text = name
                end
                if record.AmmoLabel.Text ~= text then
                    record.AmmoLabel.Text = text
                end
                local size = UDim2.new(fraction, -98 * fraction, 0, 2)
                if record.Bar.Size ~= size then
                    record.Bar.Size = size
                end
                record.Bar.BackgroundColor3 = equipped and Library.AccentColor or Library.FontColor
                record.Bar.BackgroundTransparency = equipped and 0.1 or 0.65
                record.Edge.BackgroundColor3 = equipped and Library.AccentColor or Library.OutlineColor
            end
        end
        if not self.LayoutDirty then
            return
        end
        self.LayoutDirty = false
        local rows = {}
        for _, record in pairs(self.Records) do
            if record.Row then
                rows[#rows + 1] = record
            end
        end
        table.sort(rows, function(a, b)
            if a.Tool.Name ~= b.Tool.Name then
                return a.Tool.Name < b.Tool.Name
            end
            return a.Sequence < b.Sequence
        end)
        for index, record in ipairs(rows) do
            record.Row.Position = UDim2.fromOffset(0, (index - 1) * 60)
        end
        title.Text = 'weapon inventory  /  ' .. #rows .. ' weapons'
        if not self.Empty then
            self.Empty = label(inventory, 'No replicated weapons', 0, 24)
            self.Empty.TextTransparency = 0.4
        end
        self.Empty.Visible = #rows == 0
        local height = math.max(38, #rows * 60)
        if state.InventoryHeight ~= height then
            state.InventoryHeight = height
            inventory.Size = UDim2.new(1, -28, 0, height)
            controls.Position = UDim2.fromOffset(0, 290 + height)
            body.CanvasSize = UDim2.fromOffset(0, 668 + height)
        end
    end
    function controller:Destroy()
        if self.Closed then
            return
        end
        self.Closed = true
        disconnect(self.ContainerConnections)
        for _, record in pairs(self.Records) do
            remove(record)
        end
        if self.Empty then
            Library:RemoveFromRegistry(self.Empty)
            self.Empty:Destroy()
        end
    end
    return controller
end

function Library:GetPlayerLabel(player)
    local id = tostring(player.UserId)
    return self.PlayerLabels and self.PlayerLabels[id] or self.PlayerAutoLabels and self.PlayerAutoLabels[id] or 'neutral'
end
Library["SetPlayerLabel"] = function(self, player, label)
    if not player or player["Parent"] ~= Players then
        return false
    end
    if label ~= 'friendly' and label ~= 'neutral' and label ~= 'enemy' and label ~= 'automatic' then
        return false
    end
    self["PlayerLabels"] = self["PlayerLabels"] or {}
    local id = tostring(player["UserId"])
    local value = label ~= 'automatic' and label or nil
    if self["PlayerLabels"][id] == value then
        return false
    end
    self["PlayerLabels"][id] = value
    if self["UpdatePlayerCombatStatus"] then
        local status = self["GetCachedPlayerCombatStatus"] and self:GetCachedPlayerCombatStatus(player)
        self:UpdatePlayerCombatStatus(player, status)
    end
    self:SchedulePlayerRefresh()
    return true
end

function Library:CyclePlayerLabel(player)
    local current = self["PlayerLabels"] and self["PlayerLabels"][tostring(player["UserId"])]
    self:SetPlayerLabel(player, ({ automatic = 'friendly', friendly = 'enemy', enemy = 'neutral' })[current or 'automatic'] or 'automatic')
    return self:GetPlayerLabel(player)
end
function Library:ShowPlayerContextMenu(target, _position)
    if self.Unloaded or not target or target.Parent ~= Players then
        return
    end
    self:ClosePopups()
    self:ClosePlayerInspector(true)
    local state: { [string]: any } = { Target = target, Connections = {}, Buttons = {}, Closing = false }
    local scale = math.max(self.UIScale or 1, 0.01)
    local width = math.min(384, math.max(160, (ScreenGui.AbsoluteSize.X - 48) / (scale * 2)))
    local height = math.max(160, (ScreenGui.AbsoluteSize.Y - 32) / scale)
    local host = self.PlayerInspectorHost
    local docked = false
    local parent = docked and host or ScreenGui
    if docked then
        width, height = 320, host.AbsoluteSize.Y / scale
    end
    local frame = self:Create('CanvasGroup', {
        GroupTransparency = self.ReducedMotion and 0 or 1,
        Name = 'PlayerInspector',
        Parent = parent,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, width * scale + 24, 0, 16),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = self.BackgroundColor,
        BorderSizePixel = 0,
        ZIndex = 310,
        Active = true,
    })
    self:AddToRegistry(frame, { BackgroundColor3 = 'BackgroundColor' })
    self:Create('UICorner', { Parent = frame, CornerRadius = UDim.new(0, 0) })
    local panelStroke =
        self:Create('UIStroke', { Parent = frame, Color = self.OutlineColor, Thickness = 1, Transparency = 0.2 })
    self:AddToRegistry(panelStroke, { Color = 'OutlineColor' })
    if not docked then
        self:ApplyScaleTo(frame)
    end
    state.Docked = docked
    state.Frame, self.PlayerInspector = frame, state
    local destination = docked and UDim2.new(1, 0, 0, 0) or UDim2.new(1, -16, 0, 16)
    state.Destination = destination
    if docked and self.PlayerWorkspaceResize then
        self.PlayerWorkspaceResize()
    end
    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        state.Connections[#state.Connections + 1] = connection
        return connection
    end
    connect(frame.Destroying, function()
        state.Closing = true
        if state.InventoryController then
            state.InventoryController:Destroy()
        end
        if state.DetailFrame and not state.DetailDestroyed and state.DetailFrame.Parent then
            state.DetailFrame:Destroy()
        end
        if state.Tween then
            state.Tween:Cancel()
        end
        local controlTween = self.ControlTweens[frame]
        if controlTween then
            controlTween:Cancel()
        end
        self.ControlTweens[frame], self.ControlTweenGoals[frame] = nil, nil
        for _, connection in ipairs(state.Connections) do
            connection:Disconnect()
        end
        if self.PlayerInspector == state then
            self.PlayerInspector = nil
            if self.PlayerWorkspaceResize then
                self.PlayerWorkspaceResize()
            end
        end
        for i = #self.ScaleObjects, 1, -1 do
            if self.ScaleObjects[i].Parent == frame or self.ScaleObjects[i].Parent == state.DetailFrame then
                table.remove(self.ScaleObjects, i)
            end
        end
    end)
    local strip = self:Create('Frame', {
        Parent = frame,
        BackgroundColor3 = self.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 0, 2),
        ZIndex = 311,
    })
    self:AddToRegistry(strip, { BackgroundColor3 = 'AccentColor' })
    local function label(parent, value, y, h, size)
        return self:CreateLabel({
            Parent = parent,
            Text = value,
            TextSize = size or 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.fromOffset(14, y),
            Size = UDim2.new(1, -28, 0, h),
            ZIndex = 313,
        })
    end
    local function card(parent, y, h)
        local object = self:Create('Frame', {
            Parent = parent,
            BackgroundColor3 = self.MainColor,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(14, y),
            Size = UDim2.new(1, -28, 0, h),
            ZIndex = 312,
        })
        self:AddToRegistry(object, { BackgroundColor3 = 'MainColor' })
        self:Create('UICorner', { Parent = object, CornerRadius = UDim.new(0, 0) })
        local stroke =
            self:Create('UIStroke', { Parent = object, Color = self.OutlineColor, Thickness = 1, Transparency = 0.5 })
        self:AddToRegistry(stroke, { Color = 'OutlineColor' })
        return object
    end
    local function section(parent, value, y)
        local text = label(parent, value, y, 18, 10)
        text.TextTransparency = 0.4
        return text
    end
    label(frame, 'PLAYER INTELLIGENCE', 13, 22, 11).TextTransparency = 0.35
    local close = self:Create('TextButton', {
        Parent = frame,
        Text = utf8.char(215),
        Font = self.Font,
        TextSize = 21,
        TextColor3 = self.FontColor,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -42, 0, 8),
        Size = UDim2.fromOffset(32, 30),
        ZIndex = 314,
    })
    self:AddToRegistry(close, { TextColor3 = 'FontColor' })
    connect(close.Activated, function()
        self:ClosePlayerInspector()
    end)
    local avatar = self:Create('ImageLabel', {
        Parent = frame,
        BackgroundColor3 = self.MainColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 47),
        Size = UDim2.fromOffset(72, 72),
        ZIndex = 312,
    })
    self:AddToRegistry(avatar, { BackgroundColor3 = 'MainColor' })
    self:Create('UICorner', { Parent = avatar, CornerRadius = UDim.new(0, 0) })
    local avatarStroke =
        self:Create('UIStroke', { Parent = avatar, Color = self.AccentColor, Thickness = 1, Transparency = 0.5 })
    self:AddToRegistry(avatarStroke, { Color = 'AccentColor' })
    self:FetchThumbnail(target.UserId, avatar)
    local title = label(frame, '', 48, 27, 20)
    title.Position, title.Size = UDim2.fromOffset(102, 48), UDim2.new(1, -118, 0, 27)
    local username = label(frame, '@' .. target.Name, 78, 19, 12)
    username.Position, username.Size, username.TextTransparency =
        UDim2.fromOffset(102, 78), UDim2.new(1, -118, 0, 19), 0.4
    local crew = label(frame, '', 103, 18, 10)
    crew.Position, crew.Size, crew.TextTransparency = UDim2.fromOffset(102, 103), UDim2.new(1, -118, 0, 18), 0.4
    local country = label(frame, '', 130, 20, 12)
    country.Position, country.Size = UDim2.fromOffset(16, 130), UDim2.new(0.68, -22, 0, 20)
    local device = label(frame, '', 130, 20, 10)
    device.Position, device.Size, device.TextXAlignment, device.TextTransparency =
        UDim2.new(0.68, 0, 0, 130), UDim2.new(0.32, -16, 0, 20), Enum.TextXAlignment.Right, 0.35
    local body = self:Create('ScrollingFrame', {
        Parent = frame,
        Position = UDim2.fromOffset(0, 210),
        Size = UDim2.new(1, 0, 1, -246),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = self.AccentColor,
        CanvasSize = UDim2.fromOffset(0, 730),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 312,
    })
    self:AddToRegistry(body, { ScrollBarImageColor3 = 'AccentColor' })
    local footer = label(frame, 'LIVE PROFILE  /  UPDATES AUTOMATICALLY', 0, 20, 9)
    footer.Position, footer.Size, footer.TextTransparency = UDim2.new(0, 16, 1, -27), UDim2.new(1, -32, 0, 20), 0.5
    section(body, 'AIM ACCURACY', 0)
    local accuracyCard = card(body, 25, 73)
    local divider = self:Create('Frame', {
        Parent = accuracyCard,
        BackgroundColor3 = self.OutlineColor,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Position = UDim2.new(0.5, 0, 0, 13),
        Size = UDim2.new(0, 1, 1, -26),
        ZIndex = 313,
    })
    self:AddToRegistry(divider, { BackgroundColor3 = 'OutlineColor' })
    local accuracy = label(accuracyCard, '', 8, 32, 25)
    accuracy.Size = UDim2.new(0.5, -24, 0, 32)
    local accuracyAll = label(accuracyCard, '', 8, 32, 25)
    accuracyAll.Position, accuracyAll.Size = UDim2.new(0.5, 14, 0, 8), UDim2.new(0.5, -24, 0, 32)
    local serverCaption = label(accuracyCard, 'THIS SERVER', 46, 16, 9)
    serverCaption.Size, serverCaption.TextTransparency = UDim2.new(0.5, -24, 0, 16), 0.45
    local serverTrack = self:Create('Frame', {
        Parent = accuracyCard,
        BackgroundColor3 = self.OutlineColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(14, 40),
        Size = UDim2.new(0.5, -28, 0, 2),
        ZIndex = 313,
    })
    local allTrack = self:Create('Frame', {
        Parent = accuracyCard,
        BackgroundColor3 = self.OutlineColor,
        BorderSizePixel = 0,
        Position = UDim2.new(0.5, 14, 0, 40),
        Size = UDim2.new(0.5, -28, 0, 2),
        ZIndex = 313,
    })
    local serverFill = self:Create('Frame', {
        Parent = serverTrack,
        BackgroundColor3 = self.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 314,
    })
    local allFill = self:Create('Frame', {
        Parent = allTrack,
        BackgroundColor3 = self.AccentColor,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 314,
    })
    self:AddToRegistry(serverTrack, { BackgroundColor3 = 'OutlineColor' })
    self:AddToRegistry(allTrack, { BackgroundColor3 = 'OutlineColor' })
    self:AddToRegistry(serverFill, { BackgroundColor3 = 'AccentColor' })
    self:AddToRegistry(allFill, { BackgroundColor3 = 'AccentColor' })
    local allCaption = label(accuracyCard, 'ALL TIME', 46, 16, 9)
    allCaption.Position, allCaption.Size, allCaption.TextTransparency =
        UDim2.new(0.5, 14, 0, 46), UDim2.new(0.5, -24, 0, 16), 0.45
    section(body, 'PROTECTION & REPUTATION', 114)
    local reputation = card(body, 139, 94)
    local statusDot = self:Create('Frame', {
        Parent = reputation,
        BackgroundColor3 = self.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 16),
        Size = UDim2.fromOffset(6, 6),
        ZIndex = 314,
    })
    self:Create('UICorner', { Parent = statusDot, CornerRadius = UDim.new(0, 0) })
    local detection = label(reputation, '', 8, 22, 12)
    detection.Position, detection.Size = UDim2.fromOffset(26, 8), UDim2.new(1, -38, 0, 22)
    local protection = label(reputation, '', 38, 45, 11)
    protection.TextWrapped, protection.TextTruncate, protection.TextTransparency = true, Enum.TextTruncate.None, 0.3
    local inventoryTitle = section(body, 'WEAPON INVENTORY', 249)
    local inventory = self:Create('Frame', {
        Parent = body,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 274),
        Size = UDim2.new(1, -28, 0, 40),
        ZIndex = 313,
    })
    local controls = self:Create('Frame', {
        Parent = body,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 330),
        Size = UDim2.new(1, 0, 0, 368),
        ZIndex = 313,
    })
    section(controls, 'WHITELISTS & SUPPORT', 0)
    local columns = {
        [238] = { 162, 0 },
        [272] = { 162, 1 },
        [314] = { 28, 0 },
        [348] = { 28, 1 },
        [382] = { 68, 0 },
        [416] = { 68, 1 },
        [450] = { 108, 0 },
        [484] = { 108, 1 },
        [518] = { 148 },
        [560] = { 198, 0 },
        [594] = { 198, 1 },
        [628] = { 238, 0 },
        [662] = { 238, 1 },
        [696] = { 300, 0 },
        [730] = { 300, 1 },
        [764] = { 340, 0 },
        [798] = { 340, 1 },
    }
    local function action(name, y, callback, active)
        local cell = columns[y]
        local object = self:Create('TextButton', {
            Parent = (y == 238 or y == 272) and frame or controls,
            Text = tostring(name):lower(),
            Font = self.Font,
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = self.FontColor,
            BackgroundColor3 = self.MainColor,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Position = UDim2.fromOffset(14, y),
            Size = UDim2.new(1, -28, 0, 34),
            ZIndex = 314,
        })
        if cell then
            local column = cell[2]
            object.Position = UDim2.new((column or 0) * 0.5, column == 1 and 3 or 14, 0, cell[1])
            if column ~= nil then
                object.Size = UDim2.new(0.5, -17, 0, 34)
            end
        end
        self:AddToRegistry(object, { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor' })
        self:Create(
            'UIPadding',
            { Parent = object, PaddingLeft = UDim.new(0, active and 18 or 8), PaddingRight = UDim.new(0, 8) }
        )
        self:Create('UICorner', { Parent = object, CornerRadius = UDim.new(0, 0) })
        local stroke =
            self:Create('UIStroke', { Parent = object, Color = self.OutlineColor, Transparency = 0.35, Thickness = 1 })
        self:AddToRegistry(stroke, { Color = 'OutlineColor' })
        connect(object.MouseEnter, function()
            self:AnimateControl(object, { BackgroundColor3 = self.AccentColor:Lerp(self.MainColor, 0.8) })
        end)
        connect(object.MouseLeave, function()
            self:AnimateControl(object, { BackgroundColor3 = self.MainColor })
        end)
        connect(object.Activated, function()
            if state.Closing or target.Parent ~= Players then
                return
            end
            self:SafeCallback(callback)
            if state.Refresh then
                state.Refresh()
            end
            self:AttemptSave()
        end)
        if active then
            local dot = self:Create('Frame', {
                Parent = object,
                BackgroundColor3 = self.OutlineColor,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(9, 14),
                Size = UDim2.fromOffset(5, 5),
                ZIndex = 315,
            })
            self:Create('UICorner', { Parent = dot, CornerRadius = UDim.new(0, 0) })
            state.Buttons[#state.Buttons + 1] =
                { Object = object, Name = name, Active = active, Dot = dot, Stroke = stroke }
        end
        return object
    end
    local view = action('view', 238, function()
        if self.Spectating == target then
            self:StopPlayerView()
            return
        end
        self:StartPlayerView(target)
    end)
    action('go to', 272, function()
        self:TeleportToPlayer(target)
    end)
    action('whitelist player', 314, function()
        if self:IsFullyWhitelisted(target) then
            self:UnwhitelistFully(target)
        else
            self:WhitelistFully(target)
        end
    end, function()
        return self:IsFullyWhitelisted(target)
    end)
    action('whitelist crew', 348, function()
        local id = self:GetCrewName(target)
        local pd = self.PhongData
        if id and pd and pd.WhitelistedCrews and pd.WhitelistedCrews[tostring(id)] then
            self:UnwhitelistCrew(target)
        else
            self:WhitelistCrew(target)
        end
    end, function()
        local id, pd = self:GetCrewName(target), self.PhongData
        return id and pd and pd.WhitelistedCrews and pd.WhitelistedCrews[tostring(id)] == true
    end)
    action('ragebot whitelist', 382, function()
        self:ToggleRageWhitelist(target)
    end, function()
        return self:IsRageWhitelisted(target)
    end)
    action('silent aim whitelist', 416, function()
        self:ToggleSilentWhitelist(target)
    end, function()
        return self:IsSilentWhitelisted(target)
    end)
    action('sticky aim whitelist', 450, function()
        self:ToggleStickyWhitelist(target)
    end, function()
        return self:IsStickyWhitelisted(target)
    end)
    action('support whitelist', 484, function()
        self:ToggleIsraelWhitelist(target)
    end, function()
        return self:IsIsraelWhitelisted(target)
    end)
    action('support protection', 518, function()
        self:ToggleProtectByIsrael(target)
    end, function()
        return self:IsProtectedByIsrael(target)
    end)
    action('copy username', 560, function()
        if type(setclipboard) == 'function' then
            setclipboard(target.Name)
        end
    end)
    action('copy display name', 594, function()
        if type(setclipboard) == 'function' then
            setclipboard(target.DisplayName)
        end
    end)
    action('copy profile link', 628, function()
        if type(setclipboard) == 'function' then setclipboard('https://www.roblox.com/users/' .. target.UserId .. '/profile') end
    end)
    action('copy crew link', 662, function()
        local id = tonumber(self:GetCrewName(target))
        if id and id > 0 and type(setclipboard) == 'function' then
            setclipboard('https://www.roblox.com/communities/' .. id)
        end
    end)
    section(controls, 'PLAYER LABEL', 278)
    local label_id = tostring(target["UserId"])
    local labels = { 'friendly', 'neutral', 'enemy', 'automatic' }
    local label_positions = { 696, 730, 764, 798 }
    for index, label in ipairs(labels) do
        action(label, label_positions[index], function()
            self:SetPlayerLabel(target, label)
        end, function()
            local current = self["PlayerLabels"] and self["PlayerLabels"][label_id]
            return (current or 'automatic') == label
        end)
    end
    local detail = self:Create('CanvasGroup', {
        Name = 'PlayerInspectorDetails',
        Parent = ScreenGui,
        Position = UDim2.fromOffset(16, 16),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = self.BackgroundColor,
        BorderSizePixel = 0,
        ZIndex = 310,
        Active = true,
    })
    state.DetailFrame = detail
    self:ApplyScaleTo(detail)
    self:AddToRegistry(detail, { BackgroundColor3 = 'BackgroundColor' })
    local detailStroke =
        self:Create('UIStroke', { Parent = detail, Color = self.OutlineColor, Thickness = 1, Transparency = 0.2 })
    self:AddToRegistry(detailStroke, { Color = 'OutlineColor' })
    local detailStrip = self:Create('Frame', {
        Parent = detail,
        BackgroundColor3 = self.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 0, 2),
        ZIndex = 311,
    })
    self:AddToRegistry(detailStrip, { BackgroundColor3 = 'AccentColor' })
    label(detail, 'PLAYER DETAILS', 13, 22, 11).TextTransparency = 0.35
    local detailName = label(detail, '', 43, 24, 15)
    local detailClose = self:Create('TextButton', {
        Parent = detail,
        Text = utf8.char(215),
        Font = self.Font,
        TextSize = 21,
        TextColor3 = self.FontColor,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -42, 0, 8),
        Size = UDim2.fromOffset(32, 30),
        ZIndex = 314,
    })
    self:AddToRegistry(detailClose, { TextColor3 = 'FontColor' })
    connect(detailClose.Activated, function()
        self:ClosePlayerInspector()
    end)
    connect(detail.Destroying, function()
        state.DetailDestroyed = true
        if not state.Closing then
            self:ClosePlayerInspector(true)
        end
    end)
    local detailBody = self:Create('ScrollingFrame', {
        Parent = detail,
        Position = UDim2.fromOffset(0, 82),
        Size = UDim2.new(1, 0, 1, -94),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = self.AccentColor,
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 312,
    })
    self:AddToRegistry(detailBody, { ScrollBarImageColor3 = 'AccentColor' })
    local infoTitle = section(detailBody, 'REPLICATED PLAYER INFO', 0)
    local info = label(detailBody, '', 26, 0, 11)
    info.TextWrapped, info.TextTruncate, info.AutomaticSize = true, Enum.TextTruncate.None, Enum.AutomaticSize.Y
    local copyInfo = self:Create('TextButton', {
        Parent = detailBody,
        Text = 'copy info',
        Font = self.Font,
        TextSize = 11,
        TextColor3 = self.FontColor,
        BackgroundColor3 = self.MainColor,
        BorderColor3 = self.OutlineColor,
        Size = UDim2.fromOffset(80, 20),
        ZIndex = 314,
    })
    self:AddToRegistry(
        copyInfo,
        { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }
    )
    connect(copyInfo.Activated, function()
        if type(setclipboard) == 'function' then
            setclipboard(state.InfoText or '')
        end
    end)
    state.InfoDirty = true
    connect(target.AttributeChanged, function()
        state.InfoDirty = true
    end)
    connect(target.DescendantAdded, function()
        state.InfoDirty = true
    end)
    connect(target.DescendantRemoving, function()
        state.InfoDirty = true
    end)
    local function infoLayout()
        local top = 0
        infoTitle.Position = UDim2.fromOffset(14, top)
        info.Position = UDim2.fromOffset(14, top + 26)
        copyInfo.Position = UDim2.new(1, -94, 0, top)
        local infoHeight = math.max(18, info.AbsoluteSize.Y / math.max(self.UIScale or 1, 0.01))
        detailBody.CanvasSize = UDim2.fromOffset(0, top + 42 + infoHeight)
    end
    connect(info:GetPropertyChangedSignal('AbsoluteSize'), infoLayout)
    local function stat(name)
        local folder = target:FindFirstChild('DataFolder')
        local value = folder and folder:FindFirstChild(name)
        return tonumber(target:GetAttribute(name)) or value and value:IsA('ValueBase') and tonumber(value.Value)
    end
    local function percent(hits, shots)
        hits, shots = stat(hits), stat(shots)
        return hits and shots and shots > 0 and string.format('%.1f%%', math.clamp(hits / shots * 100, 0, 100)) or 'N/A'
    end
    state.InventoryController =
        self:CreateInspectorInventory(state, target, inventory, controls, body, inventoryTitle, label)
    local function refresh()
        if state.Closing or self.Unloaded then
            return
        end
        if target.Parent ~= Players then
            self:ClosePlayerInspector(true)
            return
        end
        title.Text = self.StreamerMode == 'Off' and target.DisplayName or self:PlayerDisplayName(target)
        username.Text = self.StreamerMode == 'Off' and '@' .. target.Name or 'Identity hidden'
        detailName.Text = title.Text .. ' / ' .. username.Text
        if self.ThumbnailCache[target.UserId] then
            avatar.Image = self.ThumbnailCache[target.UserId]
        end
        country.Text = self:GetPlayerCountryName(target)
        device.Text = tostring(target:GetAttribute('Device') or 'Unknown'):upper()
        accuracy.Text = percent('ShotLand', 'ShotTotal')
        accuracyAll.Text = percent('AimLandAllTime', 'AimShotsAllTime')
        self:AnimateControl(
            serverFill,
            { Size = UDim2.fromScale((tonumber(accuracy.Text:match('[%d.]+')) or 0) / 100, 1) }
        )
        self:AnimateControl(
            allFill,
            { Size = UDim2.fromScale((tonumber(accuracyAll.Text:match('[%d.]+')) or 0) / 100, 1) }
        )
        crew.Text = self:GetCrewDisplayWithCount(target)
        local wanted = getgenv and getgenv().PhowgGetWanted
        local value = wanted and wanted(target)
        footer.Text = self:FormatJoinedTime(target) .. (value ~= nil and '  /  wanted ' .. tostring(value) or '  /  LIVE PROFILE')
        local protectionText = self:GetPlayerInspectorProtection(target)
        local protectionLines = string.split(protectionText, '\n')
        if #protectionLines > 3 then
            protectionText = protectionLines[1]
                .. '\n'
                .. protectionLines[2]
                .. '\n+'
                .. (#protectionLines - 2)
                .. ' more protection flags'
        end
        protection.Text = protectionText
        local flag = stat('LockFlagged') or 0
        local statuses = { 'not sure', 'suspected', 'flagged', 'bannable' }
        detection.Text = 'lockflagged  /  ' .. (flag >= 1 and statuses[math.min(4, math.floor(flag))] or 'Not flagged')
        detection.TextColor3 = flag >= 2 and Color3.fromRGB(235, 116, 116) or self.FontColor
        statusDot.BackgroundColor3 = flag >= 2 and Color3.fromRGB(235, 116, 116)
            or flag == 1 and Color3.fromRGB(225, 184, 99)
            or self.AccentColor
        view.Text = self.Spectating == target and 'unview' or 'view'
        for _, item in ipairs(state.Buttons) do
            local active = item.Active()
            item.Dot.BackgroundColor3 = active and self.AccentColor or self.OutlineColor
            item.Stroke.Color = active and self.AccentColor or self.OutlineColor
            item.Stroke.Transparency = active and 0.2 or 0.6
        end
        state.InventoryController:Refresh()
        if state.InfoCharacter ~= target.Character then
            for _, connection in ipairs(state.InfoCharacterConnections or {}) do
                connection:Disconnect()
                local index = table.find(state.Connections, connection)
                if index then
                    table.remove(state.Connections, index)
                end
            end
            state.InfoCharacter, state.InfoCharacterConnections, state.InfoDirty = target.Character, {}, true
            if target.Character then
                for _, signal in ipairs({
                    target.Character.AttributeChanged,
                    target.Character.DescendantAdded,
                    target.Character.DescendantRemoving,
                }) do
                    state.InfoCharacterConnections[#state.InfoCharacterConnections + 1] = connect(signal, function()
                        state.InfoDirty = true
                    end)
                end
            end
        end
        if state.InfoDirty or tick() >= (state.InfoAt or 0) then
            state.InfoDirty, state.InfoAt = false, tick() + 1
            local rows, text = self:GetPlayerIntelligenceRows(target)
            local content = table.concat(rows, '\n')
            state.InfoText = text
            if info.Text ~= content then
                info.Text = content
            end
        end
        infoLayout()
    end
    state.Refresh = refresh
    refresh()
    local elapsed = 0
    connect(RunService.Heartbeat, function(delta)
        elapsed = elapsed + delta
        if elapsed < 0.25 then
            return
        end
        elapsed = 0
        if self.Unloaded then
            self:ClosePlayerInspector(true)
            return
        end
        if not self.MainVisible or state.Suspended or state.Docked and not host.Visible then
            return
        end
        self:SafeCallback(refresh)
    end)
    connect(Players.PlayerRemoving, function(player)
        if player == target then
            if self.Spectating == target then
                self:StopPlayerView()
            end
            self:ClosePlayerInspector(true)
        end
    end)
    state.Detach = function()
        if not state.Docked or state.Closing then
            return
        end
        if state.Tween then
            state.Tween:Cancel()
            state.Tween = nil
        end
        state.Docked = false
        frame.Parent = ScreenGui
        self:ApplyScaleTo(frame)
        state.Destination = UDim2.new(1, -16, 0, 16)
        frame.Position = state.Destination
        frame.GroupTransparency = 0
        if self.PlayerWorkspaceResize then
            self.PlayerWorkspaceResize()
        end
        if state.Resize then
            state.Resize()
        end
    end
    state.Resize = function()
        local currentScale = math.max(self.UIScale or 1, 0.01)
        local panelWidth = math.min(384, math.max(160, (ScreenGui.AbsoluteSize.X - 48) / (currentScale * 2)))
        local panelHeight = math.max(160, (ScreenGui.AbsoluteSize.Y - 32) / currentScale)
        frame.Size, detail.Size = UDim2.fromOffset(panelWidth, panelHeight), UDim2.fromOffset(panelWidth, panelHeight)
        detail.Position = UDim2.fromOffset(16, 16)
        frame.Position = UDim2.new(1, -16, 0, 16)
        infoLayout()
    end
    connect(ScreenGui:GetPropertyChangedSignal('AbsoluteSize'), state.Resize)
    if host then
        connect(host:GetPropertyChangedSignal('AbsoluteSize'), state.Resize)
    end
    if self.ReducedMotion then
        frame.Position, frame.GroupTransparency = destination, 0
    else
        state.Tween = TweenService:Create(
            frame,
            TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
            { Position = destination, GroupTransparency = 0 }
        )
        state.Tween:Play()
    end
end

function Library:GetPlayerCountryName(player)
    local value = player and player:GetAttribute('Country')
    if type(value) ~= 'string' or value == '' then
        local folder = player and player:FindFirstChild('DataFolder')
        local country = folder and folder:FindFirstChild('Country')
        value = country and country:IsA('ValueBase') and country.Value or nil
    end
    if type(value) ~= 'string' or value:match('^%s*$') then return 'Unknown' end
    local code = value:upper():match('^%s*([A-Z][A-Z])%s*$')
    if not code then return value:match('^%s*(.-)%s*$') end
    local data = self.PhongData or self.ScriptData
    local names = data and data.NotificationCountries
    if names and names[code] then return names[code] end
    local esp = data and data.ESPInstance or getgenv and getgenv().ESP
    return esp and esp.GetCountryName and esp:GetCountryName(code) or 'Unknown'
end
function Library:GetPlayerStat(player, name)
    if not player then return nil end
    local folder = player:FindFirstChild('DataFolder')
    local value = folder and folder:FindFirstChild(name)
    local number = tonumber(player:GetAttribute(name)) or value and value:IsA('ValueBase') and tonumber(value.Value)
    if number == nil then
        local sources = self.PlayerStatisticSources and self.PlayerStatisticSources[player]
        for _, source in ipairs(sources and sources[name] or {}) do
            if source.Name == name and source:IsDescendantOf(player) then
                number = tonumber(source.Value)
                if number ~= nil then break end
            end
        end
    end
    return type(number) == 'number' and number == number and math.abs(number) ~= math.huge and number or nil
end
function Library:GetPlayerRisk(player)
    if not player then return false, false, nil, nil, 0 end
    local hits, shots = self:GetPlayerStat(player, 'ShotLand'), self:GetPlayerStat(player, 'ShotTotal')
    local allHits, allShots = self:GetPlayerStat(player, 'AimLandAllTime'), self:GetPlayerStat(player, 'AimShotsAllTime')
    local server = hits and shots and shots > 0 and math.clamp(hits / shots * 100, 0, 100) or nil
    local all = allHits and allShots and allShots > 0 and math.clamp(allHits / allShots * 100, 0, 100) or nil
    local observation = self.PhongData and self.PhongData.AimRisk and self.PhongData.AimRisk[player]
    local flag = self:GetPlayerStat(player, 'LockFlagged') or 0
    return (server ~= nil and server > 50 or all ~= nil and all > 50),
        observation ~= nil and observation.Suspected == true or flag >= 2, server, all, flag
end
function Library:BuildCustomPanels(Window, TabContainer)
    Window.CustomPanels, Window.RefreshCustom = {}, {}
    local teleport, http = game:GetService('TeleportService'), game:GetService('HttpService')
    local function panel(name)
        local object = self:Create('Frame', {
            Name = 'Classic' .. name,
            Parent = TabContainer,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 4,
        })
        Window.CustomPanels[name] = object
        return object
    end
    local function text(parent, name, value, position, size)
        return self:CreateLabel({
            Name = name,
            Parent = parent,
            Text = name == 'Name' and value or tostring(value):lower(),
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = position,
            Size = size,
            ZIndex = 7,
        })
    end
    local function button(parent, name, value, position, size, callback)
        local object = self:Create('TextButton', {
            Name = name,
            Parent = parent,
            Text = tostring(value):lower(),
            Font = self.Font,
            TextSize = 12,
            TextColor3 = self.FontColor,
            BackgroundColor3 = self.MainColor,
            BorderColor3 = self.OutlineColor,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Position = position,
            Size = size,
            ZIndex = 8,
        })
        self:AddToRegistry(
            object,
            { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }
        )
        self:StyleControl(object, object, 1)
        object.Activated:Connect(function()
            if not self.Unloaded and not self:MouseIsOverOpenedFrame(object) then
                self:SafeCallback(callback)
            end
        end)
        return object
    end
    local function input(parent, name, placeholder, position, size)
        local object = self:Create('TextBox', {
            Name = name,
            Parent = parent,
            Text = '',
            PlaceholderText = tostring(placeholder):lower(),
            ClearTextOnFocus = false,
            Font = self.Font,
            TextSize = 13,
            TextColor3 = self.FontColor,
            PlaceholderColor3 = self.FontColor,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundColor3 = self.MainColor,
            BorderColor3 = self.OutlineColor,
            BorderSizePixel = 0,
            Position = position,
            Size = size,
            ZIndex = 8,
        })
        self:AddToRegistry(object, {
            TextColor3 = 'FontColor',
            BackgroundColor3 = 'MainColor',
            BorderColor3 = 'OutlineColor',
            PlaceholderColor3 = 'FontColor',
        })
        self:Create('UIPadding', { Parent = object, PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
        self:StyleControl(object, object, 1)
        return object
    end
    local function list(parent, name, top, bottom, gap)
        local object = self:Create('ScrollingFrame', {
            Name = name,
            Parent = parent,
            Position = UDim2.fromOffset(0, top),
            Size = UDim2.new(1, 0, 1, -top - bottom),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            ScrollBarImageColor3 = self.OutlineColor,
            CanvasSize = UDim2.fromOffset(0, 0),
            ZIndex = 5,
        })
        self:AddToRegistry(object, { ScrollBarImageColor3 = 'OutlineColor' })
        local layout = self:Create(
            'UIListLayout',
            { Parent = object, Padding = UDim.new(0, gap or 4), SortOrder = Enum.SortOrder.LayoutOrder }
        )
        local function resize()
            object.CanvasSize =
                UDim2.fromOffset(0, layout.AbsoluteContentSize.Y / math.max(self.UIScale or 1, 0.01) + 4)
        end
        layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(resize)
        return object, resize
    end
    local function clear(object)
        for _, child in ipairs(object:GetChildren()) do
            if child:IsA('GuiObject') then
                child:Destroy()
            end
        end
    end
    local function doTeleport(id)
        local ok, problem = pcall(function()
            if id then
                teleport:TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer)
            else
                teleport:Teleport(game.PlaceId, LocalPlayer)
            end
        end)
        if not ok then
            self:Notify('Teleport failed: ' .. tostring(problem), 4)
        end
    end
    local playersPanel, serversPanel, executor = panel('Players'), panel('Servers'), panel('Executor')
    local builders, built = {}, {}
    Window.UtilityBuilt = built
    local state = { Rows = {}, Seen = {}, Token = 0, Requesting = false, Cursor = nil, Loaded = false }
    Window.ServerBrowser = state
    for _, player in ipairs(Players:GetPlayers()) do
        self.PlayerJoinTimes[player] = self.PlayerJoinTimes[player] or tick()
        self.PlayerJoinTimes[player.UserId] = self.PlayerJoinTimes[player.UserId] or self.PlayerJoinTimes[player]
    end
    builders.Players = function()
        local search = input(
            playersPanel,
            'PlayerSearch',
            'Search name or display name...',
            UDim2.fromOffset(0, 0),
            UDim2.new(1, 0, 0, 30)
        )
        local count = text(playersPanel, 'PlayerCount', 'Players', UDim2.fromOffset(0, 36), UDim2.new(1, 0, 0, 22))
        local playerList, resizePlayers = list(playersPanel, 'PlayerList', 94, 0, 3)
        self.PlayerInspectorHost = playersPanel
        local filter, filterButtons, playerRows = 'All', {}, {}
        local labelFilter, labelFilterButton = 'any', nil
        self.PlayerWorkspaceResize = function()
            local docked = self.PlayerInspector and self.PlayerInspector.Docked and not self.PlayerInspector.Closing
            local inset = docked and 332 or 0
            search.Size = UDim2.new(1, -inset, 0, 30)
            count.Size = UDim2.new(1, -inset, 0, 22)
            playerList.Size = UDim2.new(1, -inset, 1, -94)
            local width = math.max(0, math.min(96, ((playersPanel.AbsoluteSize.X / math.max(self.UIScale or 1, 0.01)) - inset) / 5))
            for index, kind in ipairs({ 'All', 'Protected', 'Flagged', 'Risky' }) do
                local control = filterButtons[kind]
                control.Position, control.Size = UDim2.fromOffset((index - 1) * width, 62), UDim2.fromOffset(math.max(1, width - 5), 24)
            end
            labelFilterButton.Position = UDim2.fromOffset(4 * width, 62)
            labelFilterButton.Size = UDim2.fromOffset(math.max(1, width - 5), 24)
            for player, row in pairs(playerRows) do
                local selected = self.PlayerInspector and self.PlayerInspector.Target == player
                row.Marker.Visible = selected == true
                row.NameLabel.TextColor3 = selected and self.AccentColor or self.FontColor
                local registry = self.RegistryMap[row.NameLabel]
                if registry then
                    registry.Properties.TextColor3 = selected and 'AccentColor' or 'FontColor'
                end
            end
        end
        local function protected(player)
            return self:IsRageWhitelisted(player)
                or self:IsSilentWhitelisted(player)
                or self:IsStickyWhitelisted(player)
                or self:IsProtectedByIsrael(player)
        end
        local function flagged(player)
            local _, suspicious = self:GetPlayerRisk(player)
            return suspicious
        end
        local function allowedPlayer(player)
            if labelFilter ~= 'any' and self:GetPlayerLabel(player) ~= labelFilter then return false end
            return filter == 'All'
                or filter == 'Protected' and protected(player)
                or filter == 'Flagged' and flagged(player)
                or filter == 'Risky' and self:GetPlayerRisk(player)
        end
        self["UpdatePlayerCombatStatus"] = function(library, player, status)
            local row = playerRows[player]
            if not row or not row["Details"] then
                return
            end
            local prefix = library:GetPlayerLabel(player) .. ' | '
            local value = prefix .. (status and status .. ' | ' or '') .. row["DetailsSuffix"]
            if row["Details"]["Text"] ~= value then
                row["Details"]["Text"] = value
            end
        end
        local function refresh_player_details(player, row, members)
            local crew = self:GetCrewName(player)
            local crew_name = crew and self:GetCrewGroupName(crew) .. ' (' .. tostring(members[crew]) .. ')' or 'no crew'
            row["DetailsSuffix"] = crew_name .. ' | ' .. self:FormatJoinedTime(player)
            local status = self["GetCachedPlayerCombatStatus"] and self:GetCachedPlayerCombatStatus(player)
            self:UpdatePlayerCombatStatus(player, status)
        end
        local function toggle_profile(player, position)
            local inspector = self["PlayerInspector"]
            if inspector and inspector["Target"] == player then
                self:ClosePlayerInspector()
                return
            end
            self:ShowPlayerContextMenu(player, position)
        end
        local function updateRisk(row, player)
            local high, suspicious, server, all = self:GetPlayerRisk(player)
            if row.RiskHigh == high and row.RiskSuspicious == suspicious and row.ServerAccuracy == server
                and row.AllAccuracy == all and row.RiskAccent == self.AccentColor
                and row.RiskNormal == self.FontColor and row.RiskWarning == self.RiskColor then return end
            row.RiskHigh, row.RiskSuspicious, row.ServerAccuracy, row.AllAccuracy = high, suspicious, server, all
            row.RiskAccent, row.RiskNormal, row.RiskWarning = self.AccentColor, self.FontColor, self.RiskColor
            local accuracy = (server and string.format('%.1f%%', server) or '--') .. ' / '
                .. (all and string.format('%.1f%%', all) or '--')
            row.Accuracy.Text = suspicious and 'suspected | ' .. accuracy or 'a: ' .. accuracy
            row.Accuracy.TextColor3 = suspicious and self.RiskColor or high and self.AccentColor or self.FontColor
        end
        local function refreshPlayers()
            if self.Unloaded then
                return
            end
            local previous = playerRows
            playerRows = {}
            local empty = playerList:FindFirstChild('EmptyPlayers')
            if empty then
                empty:Destroy()
            end
            local query = search.Text:lower():match('^%s*(.-)%s*$')
            local rows, members = Players:GetPlayers(), {}
            table.sort(rows, function(a, b)
                if filter == 'Risky' then
                    local _, _, sa, aa = self:GetPlayerRisk(a)
                    local _, _, sb, ab = self:GetPlayerRisk(b)
                    local ra, rb = math.max(sa or 0, aa or 0), math.max(sb or 0, ab or 0)
                    if ra ~= rb then return ra > rb end
                end
                return a.Name:lower() < b.Name:lower()
            end)
            self.StreamerNames = {}
            for i, player in ipairs(rows) do
                self.StreamerNames[player.UserId] = 'Player' .. i
                local crew = self:GetCrewName(player)
                if crew then
                    members[crew] = (members[crew] or 0) + 1
                end
            end
            local shown = 0
            for _, player in ipairs(rows) do
                local matches = query == ''
                    or player.Name:lower():find(query, 1, true)
                    or player.DisplayName:lower():find(query, 1, true)
                local allowed = allowedPlayer(player)
                if matches and allowed then
                    shown = shown + 1
                    local existing = previous[player]
                    if existing and existing.Row and existing.Row.Parent then
                        existing.Row.LayoutOrder = shown
                        existing.NameLabel.Text = self.StreamerMode == 'Off'
                                and (player.DisplayName .. ' @' .. player.Name)
                            or self:PlayerDisplayName(player)
                        existing.Country.Text = self:GetPlayerCountryName(player)
                        updateRisk(existing, player)
                        playerRows[player] = existing
                        refresh_player_details(player, existing, members)
                    else
                        local row = self:Create('Frame', {
                            Name = 'Player_' .. player.UserId,
                            Parent = playerList,
                            Size = UDim2.new(1, -6, 0, 44),
                            BackgroundColor3 = self.MainColor,
                            BorderColor3 = self.OutlineColor,
                            BorderSizePixel = 0,
                            ZIndex = 6,
                        })
                        self:AddToRegistry(row, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
                        self:StyleControl(row, row, 1)
                        local avatar = self:Create('ImageLabel', {
                            Parent = row,
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(7, 5),
                            Size = UDim2.fromOffset(34, 34),
                            ZIndex = 7,
                        })
                        self:FetchThumbnail(player.UserId, avatar)
                        local display = self:PlayerDisplayName(player)
                        if self.StreamerMode == 'Off' then
                            display = player.DisplayName .. ' @' .. player.Name
                        end
                        local nameLabel = text(row, 'Name', display, UDim2.fromOffset(49, 3), UDim2.new(1, -247, 0, 20))
                        local marker = self:Create('Frame', {
                            Parent = row,
                            BackgroundColor3 = self.AccentColor,
                            BorderSizePixel = 0,
                            Position = UDim2.fromOffset(0, 6),
                            Size = UDim2.new(0, 2, 1, -12),
                            Visible = false,
                            ZIndex = 8,
                        })
                        self:AddToRegistry(marker, { BackgroundColor3 = 'AccentColor' })
                        local country = self:GetPlayerCountryName(player)
                        local countryLabel =
                            text(row, 'Country', country, UDim2.new(1, -188, 0, 4), UDim2.fromOffset(176, 16))
                        countryLabel.Text, countryLabel.TextSize = country, 11
                        countryLabel.TextXAlignment, countryLabel.TextTransparency = Enum.TextXAlignment.Right, 0.35
                        row.LayoutOrder = shown
                        playerRows[player] = {
                            Row = row,
                            Marker = marker,
                            NameLabel = nameLabel,
                            Country = countryLabel,
                            Accuracy = text(row, 'Accuracy', '', UDim2.new(1, -230, 0, 25), UDim2.fromOffset(218, 16)),
                        }
                        playerRows[player].Accuracy.TextXAlignment = Enum.TextXAlignment.Right
                        playerRows[player].Accuracy.TextSize = 11
                        updateRisk(playerRows[player], player)
                        self:AddToolTip('accuracy: this server / all time. a risk flag is not proof of cheating.', playerRows[player].Accuracy)
                        local details = text(row, 'Details', '', UDim2.fromOffset(49, 24), UDim2.new(1, -290, 0, 16))
                        details["TextTransparency"] = 0.35
                        playerRows[player]["Details"] = details
                        refresh_player_details(player, playerRows[player], members)
                        local hit = self:Create('TextButton', {
                            Parent = row,
                            BackgroundTransparency = 1,
                            Text = '',
                            Size = UDim2.fromScale(1, 1),
                            ZIndex = 9,
                        })
                        hit.InputBegan:Connect(function(event)
                            if self:MouseIsOverOpenedFrame(row) then
                                return
                            end
                            if event.UserInputType == Enum.UserInputType.MouseButton2 then
                                toggle_profile(player, Vector2.new(event.Position.X, event.Position.Y))
                            end
                        end)
                        hit.Activated:Connect(function()
                            if not self:MouseIsOverOpenedFrame(row) then
                                toggle_profile(player)
                            end
                        end)
                    end
                end
            end
            for player, row in pairs(previous) do
                if not playerRows[player] and row.Row then
                    row.Row:Destroy()
                end
            end
            count.Text = 'players: ' .. shown .. ' / ' .. #rows .. (filter == 'Risky' and ' | accuracy above 50% in either period' or ' | accuracy: server / all time')
            if shown == 0 then
                text(playerList, 'EmptyPlayers', 'No matching players', UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 28))
            end
            resizePlayers()
            self.PlayerWorkspaceResize()
        end
        for i, kind in ipairs({ 'All', 'Protected', 'Flagged', 'Risky' }) do
            local object = button(
                playersPanel,
                'Filter' .. kind,
                kind,
                UDim2.fromOffset((i - 1) * 96, 62),
                UDim2.fromOffset(90, 24),
                function()
                    filter = kind
                    for value, item in pairs(filterButtons) do
                        item.TextColor3 = value == kind and self.AccentColor or self.FontColor
                        self.RegistryMap[item].Properties.TextColor3 = value == kind and 'AccentColor' or 'FontColor'
                    end
                    refreshPlayers()
                end
            )
            filterButtons[kind] = object
        end
        labelFilterButton = button(playersPanel, 'FilterLabel', 'label: any', UDim2.fromOffset(384, 62),
            UDim2.fromOffset(90, 24), function()
                labelFilter = ({ any = 'friendly', friendly = 'enemy', enemy = 'neutral', neutral = 'any' })[labelFilter]
                labelFilterButton.Text = 'label: ' .. labelFilter
                refreshPlayers()
            end)
        filterButtons.All.TextColor3 = self.AccentColor
        self.RegistryMap[filterButtons.All].Properties.TextColor3 = 'AccentColor'
        for _, player in ipairs(Players:GetPlayers()) do
            self.PlayerJoinTimes[player] = self.PlayerJoinTimes[player] or tick()
            self.PlayerJoinTimes[player.UserId] = self.PlayerJoinTimes[player.UserId] or self.PlayerJoinTimes[player]
        end
        self:AddToolTip('Click a player to open or close their profile.', playerList)
        Window.RefreshCustom.Players = refreshPlayers
        local pending = false
        local function queuePlayers()
            if pending or self.Unloaded then
                return
            end
            pending = true
            task.delay(0.1, function()
                pending = false
                if playersPanel.Visible and self.MainVisible and not self.Unloaded then
                    self:QueueUIWork(playersPanel, refreshPlayers)
                end
            end)
        end
        local function schedulePlayerRefresh()
            self.PlayerBrowserTimer = task.delay(60, function()
                self.PlayerBrowserTimer = nil
                if self.Unloaded then return end
                if playersPanel.Visible and self.MainVisible then
                    self:QueueUIWork(playersPanel, refreshPlayers)
                end
                schedulePlayerRefresh()
            end)
        end
        schedulePlayerRefresh()
        local watchedStats, watchedPlayers = {
            ShotLand = true, ShotTotal = true, AimLandAllTime = true, AimShotsAllTime = true,
            LockFlagged = true, Country = true,
        }, {}
        self.PlayerStatisticSources = self.PlayerStatisticSources or setmetatable({}, { __mode = 'k' })
        local function refreshStatistics(player)
            if self.Unloaded then return end
            local row = playerRows[player]
            if row then
                updateRisk(row, player)
                local country = self:GetPlayerCountryName(player)
                if row.Country.Text ~= country then row.Country.Text = country end
            end
            if filter == 'Risky' or filter == 'Flagged' then queuePlayers() end
        end
        local function unwatchStatistics(player)
            local state = watchedPlayers[player]
            if not state then return end
            watchedPlayers[player] = nil
            self.PlayerStatisticSources[player] = nil
            for _, connection in pairs(state.Connections) do connection:Disconnect() end
            for _, connection in pairs(state.Values) do connection:Disconnect() end
        end
        local function watchStatistics(player)
            if watchedPlayers[player] then return end
            local state = { Connections = {}, Values = {}, Sources = {} }
            watchedPlayers[player] = state
            self.PlayerStatisticSources[player] = state.Sources
            local seeding = true
            local shared = getgenv and getgenv().PhowgSharedConnect
            local function listen(signal, callback, channel, owner)
                return shared and shared(signal, callback, player, 'player list statistics', 0, channel, owner)
                    or signal:Connect(callback)
            end
            local function changed()
                if watchedPlayers[player] == state then refreshStatistics(player) end
            end
            local function add(node)
                if not watchedStats[node.Name] or not node:IsA('ValueBase') or state.Values[node] then return end
                local sources = state.Sources[node.Name] or {}
                state.Sources[node.Name] = sources
                sources[#sources + 1] = node
                state.Values[node] = listen(node:GetPropertyChangedSignal('Value'), changed, 'property/Value', node)
                if not seeding then changed() end
            end
            state.Connections.Attributes = listen(player.AttributeChanged, function(key)
                if watchedStats[key] then changed() end
            end, 'event/AttributeChanged', player)
            state.Connections.Added = listen(player.DescendantAdded, add, 'event/DescendantAdded', player)
            state.Connections.Removed = listen(player.DescendantRemoving, function(node)
                local connection = state.Values[node]
                if connection then
                    connection:Disconnect(); state.Values[node] = nil
                    for _, sources in pairs(state.Sources) do
                        local index = table.find(sources, node)
                        if index then table.remove(sources, index) end
                    end
                    task.defer(changed)
                end
            end, 'event/DescendantRemoving', player)
            for _, node in ipairs(player:GetDescendants()) do add(node) end
            seeding = false
            changed()
        end
        for _, player in ipairs(Players:GetPlayers()) do watchStatistics(player) end
        self:GiveSignal({ Connected = true, Disconnect = function(connection)
            connection.Connected = false
            for player in pairs(watchedPlayers) do unwatchStatistics(player) end
        end })
        search:GetPropertyChangedSignal('Text'):Connect(queuePlayers)
        self.PlayerRefreshFns = self.PlayerRefreshFns or {}
        table.insert(self.PlayerRefreshFns, queuePlayers)
        self:GiveSignal(Players.PlayerAdded:Connect(function(player)
            watchStatistics(player)
            self.PlayerJoinTimes[player], self.PlayerJoinTimes[player.UserId] = tick(), tick()
            queuePlayers()
        end))
        self:GiveSignal(Players.PlayerRemoving:Connect(function(player)
            unwatchStatistics(player)
            if self.Spectating == player then
                self:StopPlayerView()
            end
            queuePlayers()
        end))
    end
    builders.Servers = function()
        local serverCount =
            text(serversPanel, 'ServerCount', 'Public server browser', UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 24))
        local serverList, resizeServers = list(serversPanel, 'ServerList', 118, 0, 4)
        local status = text(
            serversPanel,
            'ScanStatus',
            'Select Scan to load public servers',
            UDim2.fromOffset(0, 90),
            UDim2.new(1, -215, 0, 22)
        )
        button(serversPanel, 'CopyJoin', 'Copy join script', UDim2.new(1, -208, 0, 90), UDim2.fromOffset(104, 22), function()
            if type(setclipboard) ~= 'function' or game.JobId == '' then return end
            setclipboard(string.format("game:GetService('TeleportService'):TeleportToPlaceInstance(%d, %q, game:GetService('Players').LocalPlayer)", game.PlaceId, game.JobId))
            status.Text = 'join script copied'
        end)
        local scan, more, render, start
        button(serversPanel, 'Rejoin', 'Rejoin', UDim2.fromOffset(0, 30), UDim2.new(0.32, -4, 0, 28), function()
            doTeleport(game.JobId)
        end)
        button(serversPanel, 'Hop', 'Server hop', UDim2.new(0.32, 2, 0, 30), UDim2.new(0.34, -4, 0, 28), function()
            doTeleport()
        end)
        scan = button(serversPanel, 'Scan', 'Scan', UDim2.new(0.66, 2, 0, 30), UDim2.new(0.34, -2, 0, 28), function()
            if state.Requesting then
                state.Token = state.Token + 1
                state.Requesting = false
                scan.Text = 'scan'
                status.Text = 'scan cancelled'
                return
            end
            start(false)
        end)
        local sortMode, sortDirection
        sortMode = button(
            serversPanel,
            'SortMode',
            'Sort: Players',
            UDim2.fromOffset(0, 64),
            UDim2.new(0.5, -3, 0, 22),
            function()
                self.ServerSortMode = self.ServerSortMode == 'Players' and 'Ping' or 'Players'
                render()
            end
        )
        sortDirection = button(
            serversPanel,
            'SortDirection',
            'Descending',
            UDim2.new(0.5, 3, 0, 64),
            UDim2.new(0.5, -3, 0, 22),
            function()
                self.ServerSortDesc = not self.ServerSortDesc
                render()
            end
        )
        more = button(
            serversPanel,
            'LoadMore',
            'Load more',
            UDim2.new(1, -92, 0, 90),
            UDim2.fromOffset(92, 22),
            function()
                if not state.Requesting and state.Cursor then
                    start(true)
                end
            end
        )
        more.Visible = false
        render = function()
            if self.Unloaded then
                return
            end
            clear(serverList)
            sortMode.Text = 'sort: ' .. self.ServerSortMode
            sortDirection.Text = self.ServerSortDesc and 'Descending' or 'Ascending'
            local rows = table.clone(state.Rows)
            table.sort(rows, function(a, b)
                if self.ServerSortMode == 'Ping' and (a.ping == nil) ~= (b.ping == nil) then
                    return a.ping ~= nil
                end
                local av = self.ServerSortMode == 'Ping' and (a.ping or math.huge) or a.playing
                local bv = self.ServerSortMode == 'Ping' and (b.ping or math.huge) or b.playing
                if av == bv then
                    return a.id < b.id
                end
                return self.ServerSortDesc and av > bv or not self.ServerSortDesc and av < bv
            end)
            for _, server in ipairs(rows) do
                local row = self:Create('Frame', {
                    Name = 'Server_' .. server.id,
                    Parent = serverList,
                    Size = UDim2.new(1, -6, 0, 40),
                    BackgroundColor3 = self.MainColor,
                    BorderColor3 = self.OutlineColor,
                    BorderSizePixel = 0,
                    ZIndex = 6,
                })
                self:AddToRegistry(row, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
                self:StyleControl(row, row, 1)
                local current = server.id == game.JobId
                local details = server.playing
                    .. '/'
                    .. server.maxPlayers
                    .. ' players | '
                    .. (server.ping and math.floor(server.ping) .. ' ms' or 'Ping unavailable')
                    .. (server.fps and ' | ' .. math.floor(server.fps) .. ' FPS' or '')
                    .. (current and ' | Current' or '')
                text(row, 'Details', details, UDim2.fromOffset(8, 0), UDim2.new(1, -116, 1, 0))
                button(row, 'CopyId', 'ID', UDim2.new(1, -102, 0, 7), UDim2.fromOffset(40, 26), function()
                    pcall(setclipboard, server.id)
                    self:Notify('Copied JobId', 2)
                end)
                if not current then
                    button(row, 'Join', 'Join', UDim2.new(1, -56, 0, 7), UDim2.fromOffset(48, 26), function()
                        doTeleport(server.id)
                    end)
                end
            end
            if #rows == 0 then
                text(
                    serverList,
                    'EmptyServers',
                    state.Loaded and 'No public servers returned' or 'No server results yet',
                    UDim2.fromOffset(0, 0),
                    UDim2.new(1, 0, 0, 28)
                )
            end
            more.Visible = state.Cursor ~= nil and not state.Requesting
            resizeServers()
        end
        start = function(append)
            if state.Requesting or self.Unloaded then
                return
            end
            state.Token = state.Token + 1
            local token, cursor = state.Token, append and state.Cursor or nil
            state.Requesting, state.Error = true, nil
            scan.Text, status.Text, more.Visible = 'Cancel', 'Scanning public servers...', false
            task.spawn(function()
                local rows, seen, cursors =
                    append and table.clone(state.Rows) or {}, append and table.clone(state.Seen) or {}, {}
                if cursor then
                    cursors[cursor] = true
                end
                for page = 1, 5 do
                    if token ~= state.Token or self.Unloaded then
                        return
                    end
                    local url = 'https://games.roblox.com/v1/games/'
                        .. game.PlaceId
                        .. '/servers/Public?sortOrder=Desc&limit=100'
                    if cursor then
                        url = url .. '&cursor=' .. http:UrlEncode(cursor)
                    end
                    local data, problem
                    for attempt = 1, 3 do
                        if token ~= state.Token or self.Unloaded then
                            return
                        end
                        local ok, result = pcall(function()
                            local response = game:HttpGet(url)
                            local decoded = http:JSONDecode(response)
                            assert(
                                type(decoded) == 'table' and type(decoded.data) == 'table',
                                'Invalid server response'
                            )
                            return decoded
                        end)
                        if ok then
                            data = result
                            break
                        end
                        problem = tostring(result)
                        if attempt < 3 then
                            task.wait(attempt * 0.5)
                        end
                    end
                    if token ~= state.Token or self.Unloaded then
                        return
                    end
                    if not data then
                        state.Requesting, state.Error = false, problem
                        scan.Text = 'retry'
                        status.Text = 'scan failed; select retry'
                            .. (#state.Rows > 0 and ' | Previous results kept' or '')
                        more.Visible = state.Cursor ~= nil
                        return
                    end
                    for _, server in ipairs(data.data) do
                        if
                            type(server) == 'table'
                            and type(server.id) == 'string'
                            and server.id ~= ''
                            and type(server.playing) == 'number'
                            and type(server.maxPlayers) == 'number'
                            and server.playing >= 0
                            and server.maxPlayers > 0
                            and not seen[server.id]
                        then
                            seen[server.id] = true
                            rows[#rows + 1] = {
                                id = server.id,
                                playing = server.playing,
                                maxPlayers = server.maxPlayers,
                                ping = type(server.ping) == 'number' and server.ping >= 0 and server.ping or nil,
                                fps = type(server.fps) == 'number' and server.fps >= 0 and server.fps or nil,
                            }
                        end
                    end
                    cursor = type(data.nextPageCursor) == 'string' and data.nextPageCursor ~= '' and data.nextPageCursor
                        or nil
                    if cursor and cursors[cursor] then
                        cursor = nil
                    end
                    if cursor then
                        cursors[cursor] = true
                    end
                    state.Rows, state.Seen, state.Cursor, state.Loaded = rows, seen, cursor, true
                    render()
                    status.Text = 'scanning... ' .. #rows .. ' servers'
                    if not cursor then
                        break
                    end
                end
                if token ~= state.Token or self.Unloaded then
                    return
                end
                state.Requesting = false
                scan.Text, status.Text =
                    'scan', #state.Rows .. ' servers' .. (state.Cursor and ' | More available' or ' | Scan complete')
                render()
            end)
        end
        Window.ScanServers, Window.RenderServers = start, render
        Window.RefreshCustom.Servers = function()
            serverCount.Text = 'current server: '
                .. #Players:GetPlayers()
                .. '/'
                .. tostring(Players.MaxPlayers or '?')
                .. ' players'
            render()
            if not state.Loaded and not state.Requesting then
                start(false)
            end
        end
    end
    builders.Executor = function()
        local info, resizeInfo = list(executor, 'ExecutorInfo', 0, 0, 5)
        local function infoRow(name, value)
            local label = text(info, name, value, UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 26))
            label.TextWrapped = true
            return label
        end
        self:BindGameName(infoRow('Game', ''), 'Game: ')
        infoRow('PlaceId', 'Place ID: ' .. game.PlaceId)
        local job = infoRow('JobId', 'Job ID: ' .. tostring(game.JobId))
        job.Size = UDim2.new(1, -6, 0, 42)
        local playerCount = infoRow('PlayerCount', 'Players: ...')
        local executorName = 'Unknown'
        pcall(function()
            if identifyexecutor then
                executorName = tostring((identifyexecutor()))
            end
        end)
        infoRow('ExecutorName', 'Executor: ' .. executorName)
        local fps, ping = infoRow('FPS', 'FPS: ...'), infoRow('Ping', 'Ping: ...')
        button(info, 'CopyPlaceId', 'Copy Place ID', UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 28), function()
            pcall(setclipboard, tostring(game.PlaceId))
            self:Notify('Copied PlaceId', 2)
        end)
        button(info, 'CopyJobId', 'Copy Job ID', UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 28), function()
            pcall(setclipboard, tostring(game.JobId))
            self:Notify('Copied JobId', 2)
        end)
        local join = input(info, 'JoinJobId', 'Paste Job ID...', UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 30))
        button(info, 'JoinJobIdButton', 'Join Job ID', UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 28), function()
            local id = join.Text:match('^%s*(.-)%s*$')
            if id == '' then
                self:Notify('Paste a JobId first', 2)
            else
                doTeleport(id)
            end
        end)
        Window.RefreshCustom.Executor = function()
            playerCount.Text = 'players: ' .. #Players:GetPlayers() .. '/' .. tostring(Players.MaxPlayers or '?')
            resizeInfo()
        end
        local statsConnection, elapsed, frames = nil, 0, 0
        executor:GetPropertyChangedSignal('Visible'):Connect(function()
            if statsConnection then
                statsConnection:Disconnect()
                statsConnection = nil
            end
            elapsed, frames = 0, 0
            if not executor.Visible or self.Unloaded then
                return
            end
            statsConnection = RunService.RenderStepped:Connect(function(delta)
                elapsed, frames = elapsed + delta, frames + 1
                if elapsed < 0.5 then
                    return
                end
                fps.Text = 'fps: ' .. math.floor(frames / elapsed)
                local value
                pcall(function()
                    value = game:GetService('Stats').Network.ServerStatsItem['Data Ping']:GetValue()
                end)
                ping.Text = value and 'Ping: ' .. math.floor(value) .. ' ms' or 'Ping: unavailable'
                elapsed, frames = 0, 0
            end)
        end)
        executor.Destroying:Connect(function()
            if statsConnection then
                statsConnection:Disconnect()
                statsConnection = nil
            end
        end)
    end
    function Window.EnsureCustomPanel(name)
        if self.Unloaded then
            return false
        end
        if built[name] then
            return true
        end
        local build = builders[name]
        if not build then
            return false
        end
        built[name] = true
        build()
        return true
    end
    Window.ScanServers = function(append)
        Window.EnsureCustomPanel('Servers')
        return Window.ScanServers(append)
    end
    Window.RenderServers = function()
        Window.EnsureCustomPanel('Servers')
        return Window.RenderServers()
    end
    function Window.HideCustomPanels()
        local inspector = self.PlayerInspector
        if inspector and inspector.Detach and not inspector.Closing then
            inspector.Detach()
        end
        for _, object in pairs(Window.CustomPanels) do
            object.Visible = false
        end
        Window.CustomPanel, Library.OpenToolbarPanel = nil, nil
    end
    self.ToolbarPanels = Window.CustomPanels
    function self:RenderServerList()
        Window.EnsureCustomPanel('Servers')
        Window.RenderServers()
    end
    function self:UpdateSortButtons()
        Window.EnsureCustomPanel('Servers')
        Window.RenderServers()
    end
    function self.RefreshToolbarPanel(name)
        Window.EnsureCustomPanel(name)
        local callback = Window.RefreshCustom[name]
        if callback then
            callback()
        end
    end
end

function Library:BuildUtilityTab(name)
    local window = self.WorkspaceWindow
    return window and window.EnsureCustomPanel and window.EnsureCustomPanel(name) or false
end

function Library:GetDropdownLayout(Position: Vector2, ControlSize: Vector2, RequestedHeight: number, Viewport: Vector2)
    local Width = math.min(math.max(0, ControlSize.X), math.max(0, Viewport.X - 16))
    local Height = math.min(math.max(1, RequestedHeight), math.max(1, Viewport.Y - 16))
    local X = math.clamp(Position.X, 8, math.max(8, Viewport.X - Width - 8))
    local Y = (Position.Y :: number) + (ControlSize.Y :: number) + 4
    local Above = (Position.Y :: number) - Height - 4
    if Y + Height > Viewport.Y - 8 and Above >= 8 then
        Y = Above
    end
    Y = math.clamp(Y, 8, math.max(8, Viewport.Y - Height - 8))
    return UDim2.fromOffset(X, Y), UDim2.fromOffset(Width, Height)
end
function Library:CalculateTabWidths(AvailableWidth, NaturalWidths, RequestedPadding)
    local Count = #NaturalWidths
    if Count == 0 then
        return {}, 0
    end
    local Available = math.max(0, math.floor(AvailableWidth))
    local Padding = Count > 1
            and math.min(math.max(0, math.floor(RequestedPadding or 0)), math.floor(Available * 0.08 / (Count - 1)))
        or 0
    local Budget = math.max(0, Available - Padding * (Count - 1))
    local Total = 0
    for _, Width in ipairs(NaturalWidths) do
        Total = Total + math.max(1, Width)
    end
    local Widths, Used, Cumulative = {}, 0, 0
    for Index, Width in ipairs(NaturalWidths) do
        local Natural = math.max(1, Width)
        local Share = Total <= Budget and (Natural + (Budget - Total) / Count) or (Natural / Total * Budget)
        Cumulative = Cumulative + Share
        local Edge = Index == Count and Budget or math.min(Budget, math.floor(Cumulative))
        Widths[Index] = math.max(0, Edge - Used)
        Used = Edge
    end
    return Widths, Padding
end
function Library:CreateResetIcon(parent)
    local icon = self:Create('Frame', {
        Name = 'ResetIcon',
        Parent = parent,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundTransparency = 1,
        ZIndex = parent.ZIndex + 1,
    })
    local function line(x1, y1, x2, y2)
        local dx, dy = x2 - x1, y2 - y1
        local segment = self:Create('Frame', {
            Parent = icon,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
            Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 0.5, 1.4),
            Rotation = math.deg(math.atan2(dy, dx)),
            BackgroundColor3 = self.FontColor,
            BorderSizePixel = 0,
            ZIndex = icon.ZIndex,
        })
        self:AddToRegistry(segment, { BackgroundColor3 = 'FontColor' })
    end
    for i = 0, 9 do
        local a, b = math.rad(-135 + i * 27), math.rad(-135 + (i + 1) * 27)
        line(7 + math.cos(a) * 4.5, 7 + math.sin(a) * 4.5, 7 + math.cos(b) * 4.5, 7 + math.sin(b) * 4.5)
    end
    local x, y = 7 + math.cos(math.rad(135)) * 4.5, 7 + math.sin(math.rad(135)) * 4.5
    line(x, y, x + 3.5, y + 0.1)
    line(x, y, x + 0.1, y - 3.5)
    return icon
end

function Library:VisiblePreviewBounds(model)
    local lower, upper
    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA('BasePart') and part.Transparency < 1 then
            local cf, size = part.CFrame, part.Size
            local radius = ((cf.XVector * size.X):Abs() + (cf.YVector * size.Y):Abs() + (cf.ZVector * size.Z):Abs()) / 2
            local first, last = part.Position - radius, part.Position + radius
            if lower then
                lower = lower:Min(first)
                upper = upper:Max(last)
            else
                lower, upper = first, last
            end
        end
    end
    if not lower then
        return nil, nil
    end
    return (lower + upper) / 2, upper - lower
end
function Library:CreateWeaponWorkspace(owner, provider, selected, choose, summary)
    local state: { [string]: any } = { Connections = {}, Angle = 0, Zoom = 1, Elapsed = 0, Views = {} }
    local holder = self:Create('Frame', {
        Name = 'WeaponWorkspace',
        Parent = owner.Container,
        Size = UDim2.new(1, 0, 0, 430),
        BackgroundTransparency = 1,
        ZIndex = 5,
    })
    local title = self:CreateLabel({
        Parent = holder,
        Text = '',
        Position = UDim2.fromOffset(6, 4),
        Size = UDim2.new(1, -100, 0, 26),
        TextSize = 18,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    local subtitle = self:CreateLabel({
        Parent = holder,
        Text = 'drag to rotate  /  scroll to zoom',
        Position = UDim2.fromOffset(6, 32),
        Size = UDim2.new(1, -12, 0, 18),
        TextSize = 10,
        TextTransparency = 0.4,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 7,
    })
    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        state.Connections[#state.Connections + 1] = connection
        return connection
    end
    local function view(parent, position, size, name)
        local viewport = self:Create('ViewportFrame', {
            Name = name,
            Parent = parent,
            Position = position,
            Size = size,
            Active = name == 'SelectedSkinPreview',
            BackgroundColor3 = self.MainColor,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            Ambient = Color3.fromRGB(170, 178, 185),
            LightColor = Color3.fromRGB(255, 245, 225),
            LightDirection = Vector3.new(-1, -2, -3),
            ZIndex = parent.ZIndex + 1,
        })
        self:AddToRegistry(viewport, { BackgroundColor3 = 'MainColor' })
        self:StyleControl(viewport, viewport, 3)
        local world = self:Create('WorldModel', { Parent = viewport })
        local camera = self:Create('Camera', { Parent = viewport, FieldOfView = 35 })
        viewport.CurrentCamera = camera
        local record: { [string]: any } = { Viewport = viewport, World = world, Camera = camera }
        state.Views[#state.Views + 1] = record
        return record
    end
    local main = view(holder, UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 240), 'SelectedSkinPreview')
    local function releaseScroll()
        if state.Scroll then
            state.Scroll.ScrollingEnabled = state.ScrollEnabled
            state.Scroll = nil
        end
    end
    connect(main.Viewport.MouseEnter, function()
        if owner.Scroll and not state.Scroll then
            state.Scroll, state.ScrollEnabled = owner.Scroll, owner.Scroll.ScrollingEnabled
            owner.Scroll.ScrollingEnabled = false
        end
    end)
    connect(main.Viewport.MouseLeave, releaseScroll)
    local unavailable = self:CreateLabel({
        Parent = main.Viewport,
        Text = '',
        Size = UDim2.fromScale(1, 1),
        TextSize = 12,
        TextWrapped = true,
        ZIndex = 8,
    })
    local function cameraFit(record, angle, zoom)
        if not record.Size then
            return
        end
        local size = record.Size
        local aspect = math.max(0.2, record.Viewport.AbsoluteSize.X / math.max(1, record.Viewport.AbsoluteSize.Y))
        local halfFov = math.rad(record.Camera.FieldOfView / 2)
        local distance = math.max(size.Y, size.X / aspect, size.Z) / (2 * math.tan(halfFov)) + size.Magnitude * 0.4
        if record == main then
            distance = distance * 1.6
        end
        local eye = Vector3.new(math.sin(angle) * distance, distance * 0.16, math.cos(angle) * distance) * zoom
        record.Camera.CFrame = CFrame.lookAt(eye, Vector3.zero)
    end
    local function load(record, weapon, skin)
        record.World:ClearAllChildren()
        record.Size = nil
        local ok, model, reason = pcall(provider, weapon, skin)
        if not ok or not model then
            return false, ok and reason or 'Preview unavailable'
        end
        model.Parent = record.World
        local center, size = self:VisiblePreviewBounds(model)
        if not center then
            model:Destroy()
            return false, 'No visible geometry in this skin'
        end
        local basis = model:GetAttribute('PhowgPreviewBasis')
        local rotation = typeof(basis) == 'CFrame' and basis:Inverse() or CFrame.new()
        model:PivotTo(rotation * CFrame.new(-center) * model:GetPivot())
        local _, framedSize = self:VisiblePreviewBounds(model)
        record.Size = framedSize or size
        cameraFit(record, 0.35, 1)
        return true
    end
    local tiles = {}
    for i = 1, 3 do
        local tile = self:Create('TextButton', {
            Name = 'SkinTile',
            Parent = holder,
            Position = UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 306),
            Size = UDim2.new(1 / 3, -6, 0, 84),
            BackgroundColor3 = self.MainColor,
            BorderSizePixel = 0,
            Text = '',
            AutoButtonColor = false,
            ZIndex = 7,
        })
        self:AddToRegistry(tile, { BackgroundColor3 = 'MainColor' })
        self:StyleControl(tile, tile, 3)
        local record = view(tile, UDim2.fromOffset(3, 3), UDim2.new(1, -6, 0, 55), 'SkinThumbnail')
        local caption = self:CreateLabel({
            Parent = tile,
            Position = UDim2.fromOffset(5, 60),
            Size = UDim2.new(1, -10, 0, 18),
            Text = '',
            TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 9,
        })
        tiles[i] = { Button = tile, View = record, Caption = caption }
        connect(tile.Activated, function()
            if not self.Unloaded and not self:MouseIsOverOpenedFrame(tile) and tiles[i].Skin then
                choose(tiles[i].Skin)
            end
        end)
    end
    local loadout = self:CreateLabel({
        Parent = holder,
        Text = '',
        Position = UDim2.fromOffset(6, 398),
        Size = UDim2.new(1, -12, 0, 30),
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
    })
    local reset = self:Create('TextButton', {
        Parent = holder,
        Position = UDim2.new(1, -84, 0, 5),
        Size = UDim2.fromOffset(78, 24),
        Text = 'reset view',
        Font = self.Font,
        TextSize = 11,
        TextColor3 = self.FontColor,
        BackgroundColor3 = self.MainColor,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        ZIndex = 8,
    })
    self:AddToRegistry(reset, { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor' })
    self:StyleControl(reset, reset, 3)
    connect(reset.Activated, function()
        state.Angle, state.Zoom = 0, 1
    end)
    state.Refresh = function()
        if self.Unloaded or not holder.Parent then
            return
        end
        local weapon, skin, names, token, metadata = selected()
        state.Token, state.Dirty = token, false
        title.Text = tostring(metadata and metadata.DisplayName or skin or 'Default')
            .. ' '
            .. tostring(weapon or ''):gsub('[%[%]]', '')
        subtitle.Text = (metadata and metadata.Rarity and tostring(metadata.Rarity) .. '  /  ' or '')
            .. 'Drag to rotate  /  scroll to zoom'
        local ok, reason = load(main, weapon, skin)
        unavailable.Text, unavailable.Visible = tostring(reason or 'Model not available in this client'), not ok
        state.Angle, state.Zoom = 0.35, 1
        local index = table.find(names or {}, skin) or 1
        local choices = { 1, index > 1 and index or 2, index + 1 }
        local seen = {}
        for i, tile in ipairs(tiles) do
            local name = names and names[choices[i]]
            if name and seen[name] then
                name = nil
            end
            if name then
                seen[name] = true
            end
            tile.Skin, tile.Button.Visible = name, name ~= nil
            tile.Caption.Text = name or ''
            tile.Caption.TextColor3 = name == skin and self.AccentColor or self.FontColor
            self.RegistryMap[tile.Caption].Properties.TextColor3 = name == skin and 'AccentColor' or 'FontColor'
            tile.View.World:ClearAllChildren()
            tile.View.Size = nil
            if name then
                load(tile.View, weapon, name)
            end
        end
        main.Viewport.BackgroundTransparency = self.ReducedMotion and 0.15 or 0.65
        self:AnimateControl(main.Viewport, { BackgroundTransparency = 0.15 })
    end
    state.QueueRefresh = function()
        state.Dirty = true
        if state.Pending or self.Unloaded then
            return
        end
        state.Pending = true
        task.defer(function()
            state.Pending = false
            if
                holder.Parent
                and not self.Unloaded
                and self.MainVisible
                and owner.Holder.Visible
                and owner.RootTab.TabFrame.Visible
            then
                state.Refresh()
            end
        end)
    end
    connect(main.Viewport.InputBegan, function(input)
        if self:IsClickInput(input) and not self:MouseIsOverOpenedFrame(main.Viewport) then
            state.Drag = input
            state.DragX, state.StartAngle = input.Position.X, state.Angle
            self:ConsumeInput(input)
        end
    end)
    connect(InputService.InputChanged, function(input)
        if state.Drag and (input == state.Drag or input.UserInputType == Enum.UserInputType.MouseMovement) then
            state.Angle = state.StartAngle + (input.Position.X - state.DragX) * 0.012
        end
    end)
    connect(InputService.InputEnded, function(input)
        if input == state.Drag then
            state.Drag = nil
        end
    end)
    connect(InputService.WindowFocusReleased, function()
        state.Drag = nil
        releaseScroll()
    end)
    connect(main.Viewport.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            state.Zoom = math.clamp(state.Zoom - input.Position.Z * 0.08, 0.7, 2)
        end
    end)
    connect(RunService.Heartbeat, function(delta)
        local tab = owner.RootTab
        if self.Unloaded or not self.MainVisible or not owner.Holder.Visible or not tab.TabFrame.Visible then
            state.Drag = nil
            releaseScroll()
            return
        end
        state.Elapsed = state.Elapsed + delta
        if state.Elapsed < 1 / 30 then
            return
        end
        local elapsed = state.Elapsed
        state.Elapsed = 0
        local _, _, _, token = selected()
        if state.Dirty or state.Token ~= token then
            state.Refresh()
        end
        if not state.Drag and not self.ReducedMotion then
            state.Angle = state.Angle + math.min(elapsed, 0.1) * 0.12
        end
        cameraFit(main, state.Angle, state.Zoom)
        state.SummaryAt = (state.SummaryAt or 0) + elapsed
        if state.SummaryAt >= 0.5 then
            state.SummaryAt = 0
            loadout.Text = summary and summary() or ''
        end
    end)
    holder.Destroying:Connect(function()
        releaseScroll()
        for _, connection in ipairs(state.Connections) do
            connection:Disconnect()
        end
    end)
    self:GiveSignal({
        Disconnect = function()
            if holder.Parent then
                holder:Destroy()
            end
        end,
    })
    owner:Resize()
    return state
end

function Library:FormatClassicControl(control, owner, text, anchor)
    local container = owner.Container
    local field = control.Type == 'Slider' and control.Outer or anchor
    local caption = control.Label
    if control.Type == 'Input' then
        caption = anchor
        local following = false
        for _, child in ipairs(container:GetChildren()) do
            if child == anchor then
                following = true
            elseif following and child:IsA('Frame') and child:FindFirstChildWhichIsA('Frame') then
                field = child
                break
            end
        end
    elseif not caption then
        local previous
        for _, child in ipairs(container:GetChildren()) do
            if child == anchor then
                caption = previous
                break
            end
            if child:IsA('TextLabel') then
                previous = child
            end
        end
        if caption and caption.Text ~= text then
            caption = nil
        end
    end
    if not field or field.Parent ~= container then
        return
    end
    local searchList = control.Type == 'Dropdown' and control.Filtered ~= nil
    local fieldInner = control.Type ~= 'Slider' and field:FindFirstChildWhichIsA('Frame')
    if fieldInner then
        local edge = field:FindFirstChild('ControlEdge')
        if edge then edge:Destroy() end
        fieldInner.Position, fieldInner.Size = UDim2.fromOffset(1, 1), UDim2.new(1, -2, 1, -2)
    end
    local row = self:Create('Frame', {
        Name = 'ClassicControlRow',
        Parent = container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = 5,
    })
    if not caption then
        caption = self:CreateLabel({
            Text = text or '',
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
        })
    end
    caption.Parent, caption.TextTruncate, caption.TextYAlignment =
        row, Enum.TextTruncate.AtEnd, Enum.TextYAlignment.Center
    field.Parent, field.AnchorPoint = row, Vector2.zero
    field.BackgroundTransparency = 1
    control.WorkspaceStyled, control.WorkspaceRow = true, row
    local sync_entry
    if control.Type == 'Slider' then
        local inner = field:FindFirstChildWhichIsA('Frame')
        local display = inner and inner:FindFirstChildWhichIsA('TextLabel')
        if inner then
            inner.Position, inner.Size = UDim2.fromOffset(1, 1), UDim2.new(1, -2, 1, -2)
            inner.BorderSizePixel = 0
            local stroke = inner:FindFirstChild('ControlStroke')
            if stroke then
                stroke.Transparency = 0
            end
        end
        if display then
            display.Visible = false
        end
        local entry = self:Create('TextBox', {
            Name = 'SliderValue',
            Parent = field,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            Text = control.Text .. ': ' .. tostring(control.Value) .. control.Suffix,
            TextXAlignment = Enum.TextXAlignment.Center,
            ClearTextOnFocus = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = self.Font,
            TextSize = Library.UIFontSize,
            TextColor3 = self.FontColor,
            BackgroundColor3 = self.MainColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 12,
        })
        self:AddToRegistry(entry, { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor' })
        local editorStroke = self:Create(
            'UIStroke',
            { Name = 'NumericFocus', Parent = entry, Color = self.AccentColor, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        )
        self:AddToRegistry(editorStroke, { Color = 'AccentColor' })
        self:Create('UICorner', { Parent = entry, CornerRadius = UDim.new(0, 0) })
        sync_entry = function(force)
            local text = control.Text .. ': ' .. tostring(control.Value) .. control.Suffix
            if not force and entry.Text == text then
                return
            end
            entry.Text = text
            entry.TextSize = Library.UIFontSize
            local available = field.AbsoluteSize.X / math.max(Library.UIScale or 1, 0.01)
            if available <= 0 then
                return
            end
            local limit = math.max(available, 40)
            local width = math.clamp(self:GetTextBounds(text, entry.Font, entry.TextSize) + 14, 40, limit)
            entry.Size = UDim2.new(0, width, 1, 0)
            entry.Position = UDim2.new(0.5, -width / 2, 0, 0)
        end
        local original = control.Display
        function control:Display()
            original(self)
            if not entry:IsFocused() then
                sync_entry()
            end
        end
        entry.Focused:Connect(function()
            Library.FocusedSlider = control
            entry.Text = tostring(control.Value)
            entry.BackgroundTransparency = 0.25
            editorStroke.Transparency = 0
        end)
        entry.FocusLost:Connect(function()
            if Library.FocusedSlider == control then
                Library.FocusedSlider = nil
            end
            entry.BackgroundTransparency = 1
            editorStroke.Transparency = 1
            local value = tonumber(entry.Text)
            if value and value == value and math.abs(value) ~= math.huge then
                value = tonumber(string.format('%.' .. math.clamp(control.Rounding or 0, 0, 10) .. 'f', value))
                if value ~= control.Value then
                    control:SetValue(value)
                    Library:AttemptSave(control.ControlIndex, control)
                end
            end
            sync_entry()
        end)
        self:BindSliderEditor(control, entry)
        local reset = self:Create('TextButton', {
            Name = 'ResetSlider',
            Parent = field,
            Position = UDim2.new(1, -22, 0, 0),
            Size = UDim2.fromOffset(22, 22),
            Text = '',
            Font = self.Font,
            TextSize = 16,
            TextColor3 = self.FontColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 12,
        })
        self:CreateResetIcon(reset)
        reset.Visible = false
        self:AddToRegistry(reset, { TextColor3 = 'FontColor' })
        reset.Activated:Connect(function()
            if Library.Unloaded or Library:MouseIsOverOpenedFrame(reset) then
                return
            end
            Library:StopSliderDrag(true)
            if entry:IsFocused() then
                entry:ReleaseFocus()
            end
            control:SetValue(control.Default or control.Min)
            Library:AttemptSave(control.ControlIndex, control)
        end)
    end
    self.WorkspaceRows = self.WorkspaceRows or setmetatable({}, { __mode = 'k' })
    local function reflow()
        local scale = math.max(Library.UIScale or 1, 0.01)
        local slider = control.Type == 'Slider'
        local captionHeight = slider and 0 or math.max(13, Library.UIFontSize + 1)
        local height = searchList and (control.ClassicListHeight or 120)
            or math.max(slider and 16 or 18, Library.UIFontSize + 4)
        row.Size =
            UDim2.new(control.SliderPair and 0.5 or 1, control.SliderPair and -4 or 0, 0, captionHeight + height + (slider and 4 or 3))
        caption.Position, caption.Size, caption.TextSize =
            UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, captionHeight), Library.UIFontSize
        field.Position = UDim2.fromOffset(0, captionHeight + 1)
        field.Size = UDim2.new(1, 0, 0, height)
        if slider then
            caption.Visible = false
            field.Position, field.Size = UDim2.fromOffset(0, 2), UDim2.new(1, 0, 0, height)
            if sync_entry then
                sync_entry(true)
            end
        end
        if control.SliderPair then
            local pairHeight = 0
            for _, child in ipairs(control.SliderPair:GetChildren()) do
                if child:IsA('GuiObject') then
                    pairHeight = math.max(pairHeight, child.Size.Y.Offset)
                end
            end
            control.SliderPair.Size = UDim2.new(1, 0, 0, pairHeight)
        end
        if owner.Resize then
            owner:Resize()
        end
    end
    control.ClassicReflow, self.WorkspaceRows[row] = reflow, reflow
    local lastWidth
    row:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
        if lastWidth == row.AbsoluteSize.X then
            return
        end
        lastWidth = row.AbsoluteSize.X
        reflow()
    end)
    reflow()
    return row
end

function Library:FormatWorkspaceControl(control, owner, text, anchor)
    if not self.WorkspaceEnabled or not owner or not owner.Container or not anchor or control.WorkspaceStyled then
        return
    end
    if control.Type ~= 'Input' and control.Type ~= 'Dropdown' and control.Type ~= 'Slider' then
        return
    end
    if self.ClassicEnabled then
        return self:FormatClassicControl(control, owner, text, anchor)
    end
    local container = owner.Container
    local field = control.Type == 'Slider' and control.Outer or anchor
    local caption = control.Label
    if control.Type == 'Input' then
        caption = anchor
        local following = false
        for _, child in ipairs(container:GetChildren()) do
            if child == anchor then
                following = true
            elseif following and child:IsA('Frame') and child:FindFirstChildWhichIsA('Frame') then
                field = child
                break
            end
        end
    elseif not caption then
        local previous
        for _, child in ipairs(container:GetChildren()) do
            if child == anchor then
                caption = previous
                break
            end
            if child:IsA('TextLabel') then
                previous = child
            end
        end
        if caption and caption.Text ~= text then
            caption = nil
        end
    end
    if field.Parent ~= container then
        return
    end
    local searchList = control.Type == 'Dropdown' and control.Filtered ~= nil
    local row = self:Create('Frame', {
        Name = 'WorkspaceControlRow',
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, searchList and 78 or control.Type == 'Slider' and 54 or 44),
        ZIndex = 5,
        Parent = container,
    })
    if not caption then
        caption = self:CreateLabel({
            Text = text or '',
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
        })
    end
    caption.Parent, caption.TextTruncate = row, Enum.TextTruncate.AtEnd
    caption.Position, caption.Size = UDim2.fromOffset(0, 0), UDim2.new(0.43, -12, 1, -1)
    caption.TextYAlignment = Enum.TextYAlignment.Center
    field.Parent, field.AnchorPoint = row, Vector2.zero
    field.BackgroundTransparency = 1
    field.Position, field.Size =
        UDim2.new(0.43, 0, 0, 6), UDim2.new(0.57, -4, 0, searchList and 64 or control.Type == 'Slider' and 40 or 32)
    control.WorkspaceStyled, control.WorkspaceRow = true, row
    for _, descendant in ipairs(field:GetDescendants()) do
        if descendant:IsA('UIGradient') then
            descendant:Destroy()
        end
    end
    if control.Type == 'Slider' then
        local inner = field:FindFirstChildWhichIsA('Frame')
        local display = inner and inner:FindFirstChildWhichIsA('TextLabel')
        if inner and display then
            inner.Position, inner.Size = UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 5)
            display.Parent, display.Position, display.Size = field, UDim2.fromOffset(0, 0), UDim2.new(1, -76, 0, 20)
            display.TextXAlignment, display.TextSize = Enum.TextXAlignment.Left, Library.UIFontSize
            local entry = self:Create('TextBox', {
                Name = 'SliderValue',
                Parent = field,
                Position = UDim2.new(1, -66, 0, -1),
                Size = UDim2.fromOffset(66, 24),
                Text = tostring(control.Value),
                ClearTextOnFocus = false,
                Font = self.Font,
                TextSize = 12,
                TextColor3 = self.FontColor,
                BackgroundColor3 = self.MainColor,
                BorderColor3 = self.OutlineColor,
                BorderSizePixel = 0,
                ZIndex = 12,
            })
            self:AddToRegistry(
                entry,
                { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }
            )
            self:StyleControl(entry, entry, 5)
            local displayOriginal = control.Display
            function control:Display()
                displayOriginal(self)
                if not entry:IsFocused() then
                    entry.Text = tostring(self.Value)
                end
            end
            entry.FocusLost:Connect(function()
                local value = tonumber(entry.Text)
                if value and value == value and math.abs(value) ~= math.huge then
                    value = tonumber(string.format('%.' .. math.clamp(control.Rounding or 0, 0, 10) .. 'f', value))
                    control:SetValue(value)
                    Library:AttemptSave()
                end
                entry.Text = tostring(control.Value)
            end)
            self:BindSliderEditor(control, entry)
        end
    end
    local separator = self:Create('Frame', {
        Parent = row,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = self.OutlineColor,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 4,
    })
    self:AddToRegistry(separator, { BackgroundColor3 = 'OutlineColor' })
    separator.Visible = not Library.ClassicEnabled
    self.WorkspaceRows = self.WorkspaceRows or setmetatable({}, { __mode = 'k' })
    local function reflow()
        local scale = math.max(Library.UIScale or 1, 0.01)
        local compact = control.SliderPair ~= nil
            or row.AbsoluteSize.X / scale < (Library.ClassicEnabled and 270 or 360)
        row.Size = UDim2.new(
            control.SliderPair and 0.5 or 1,
            control.SliderPair and -4 or 0,
            0,
            compact and (searchList and 96 or control.Type == 'Slider' and 76 or 66)
                or (searchList and 78 or control.Type == 'Slider' and 54 or 44)
        )
        caption.Size = compact and UDim2.new(1, 0, 0, 22) or UDim2.new(0.43, -12, 1, -1)
        field.Position = compact and UDim2.fromOffset(0, 26) or UDim2.new(0.43, 0, 0, 6)
        field.Size = UDim2.new(compact and 1 or 0.57, -4, 0, searchList and 64 or control.Type == 'Slider' and 40 or 32)
        if owner.Resize then
            owner:Resize()
        end
    end
    self.WorkspaceRows[row] = reflow
    local lastWidth
    row:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
        local width = row.AbsoluteSize.X
        if lastWidth == width then
            return
        end
        lastWidth = width
        reflow()
    end)
    reflow()
    if owner.Resize then
        owner:Resize()
    end
    return row
end

do
    local originalButton, originalLabel = BaseGroupbox.__index.AddButton, BaseGroupbox.__index.AddLabel
    function BaseGroupbox.__index:AddButton(...)
        local result = originalButton(self, ...)
        if Library.WorkspaceEnabled then
            local height = Library.ClassicEnabled and 26 or 30
            result.Outer.Name = 'ActionButton'
            result.Outer.Size = UDim2.new(1, 0, 0, height)
            Library:InsetRow(result.Outer)
            result.Label.TextSize = Library.UIFontSize + (Library.ClassicEnabled and 0 or 2)
            result.AddButton = function(item, ...)
                local row = item.ButtonRow
                if not row then
                    row = Library:Create('Frame', {
                        Name = 'ButtonRow',
                        Parent = item.Outer.Parent,
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Size = UDim2.new(1, 0, 0, height),
                        ZIndex = item.Outer.ZIndex,
                        LayoutOrder = item.Outer.LayoutOrder,
                    })
                    item.Outer.Parent = row
                    row:SetAttribute('Buttons', 1)
                    item.ButtonRow = row
                end
                local second = originalButton(self, ...)
                second.Outer.Parent, second.ButtonRow = row, row
                Library:InsetRow(second.Outer)
                second.Label.TextSize = Library.UIFontSize + (Library.ClassicEnabled and 0 or 2)
                second.AddButton = item.AddButton
                local buttons = {}
                for _, child in ipairs(row:GetChildren()) do
                    if child:IsA('Frame') then
                        buttons[#buttons + 1] = child
                    end
                end
                local count = #buttons
                for index, child in ipairs(buttons) do
                    child.Position = UDim2.new((index - 1) / count, (index - 1) * 4 / count, 0, 0)
                    child.Size = UDim2.new(1 / count, -4 * (count - 1) / count, 1, 0)
                end
                row:SetAttribute('Buttons', count)
                self:Resize()
                return second
            end
            self:Resize()
        end
        return result
    end
    function BaseGroupbox.__index:AddSectionButton(...)
        local owner = self
        local holder = self.Holder or self.Container and self.Container.Parent
        assert(holder, 'AddSectionButton: section holder is unavailable.')
        if not self.HeaderActions then
            self.HeaderActions = Library:Create('Frame', {
                Name = 'SectionActions',
                Parent = holder,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -6, 0, 2),
                Size = UDim2.fromOffset(0, 18),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 8,
            })
            self.HeaderButtons = {}
            local reflowing = false
            self.ReflowHeaderButtons = function()
                if reflowing then
                    return
                end
                reflowing = true
                local available = math.max(40, holder.AbsoluteSize.X / math.max(Library.UIScale or 1, 0.01) - 110)
                local total = 0
                for _, item in ipairs(owner.HeaderButtons) do
                    item.HeaderWidth =
                        math.clamp(select(1, Library:GetTextBounds(item.Label.Text, Library.Font, 12)) + 24, 48, 120)
                    total += item.HeaderWidth
                end
                local gaps = math.max(0, #owner.HeaderButtons - 1) * 5
                local ratio = math.min(1, math.max(1, available - gaps) / math.max(total, 1))
                local x = 0
                for _, item in ipairs(owner.HeaderButtons) do
                    local width = item.HeaderWidth * ratio
                    item.Outer.Position = UDim2.fromOffset(x, 0)
                    item.Outer.Size = UDim2.fromOffset(width, 18)
                    x += width + 5
                end
                owner.HeaderActionsWidth = math.max(0, x - 5)
                owner.HeaderActions.Size = UDim2.fromOffset(owner.HeaderActionsWidth, 18)
                reflowing = false
                owner:Resize()
            end
            Library:GiveSignal(holder:GetPropertyChangedSignal('AbsoluteSize'):Connect(self.ReflowHeaderButtons))
        end
        local proxy = setmetatable(
            { Container = self.HeaderActions, AddBlank = function() end, Resize = function() end },
            { __index = self }
        )
        local result = BaseGroupbox.__index.AddButton(proxy, ...)
        result.Outer.Name = 'SectionActionButton'
        local inset = result.Outer:FindFirstChild('RowInset')
        if inset then inset:Destroy() end
        result.Label.TextSize = Library.UIFontSize
        self.HeaderButtons[#self.HeaderButtons + 1] = result
        result.AddButton = function(_, ...)
            return owner:AddSectionButton(...)
        end
        function result:SetText(text)
            self.Text = tostring(text)
            self.Label.Text = self.Text
            owner.ReflowHeaderButtons()
            return self
        end
        self.ReflowHeaderButtons()
        return result
    end
    BaseGroupbox.__index.AddHeaderButton = BaseGroupbox.__index.AddSectionButton
    function BaseGroupbox.__index:AddLabel(text, wrap)
        local result = originalLabel(self, text, wrap)
        if Library.WorkspaceEnabled then
            result.TextLabel.Size = UDim2.new(1, 0, 0, math.max(16, result.TextLabel.Size.Y.Offset))
            local set = result.SetText
            result.SetText = function(item, value)
                set(item, value)
                item.TextLabel.Size = UDim2.new(1, 0, 0, math.max(16, item.TextLabel.Size.Y.Offset))
                self:Resize()
            end
            self:Resize()
        end
        return result
    end
end

do
    local images: { [string]: string } = {
        ['main'] = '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',
        ['ragebot'] = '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',
        ['visuals'] = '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',
        ['character'] = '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',
        ['items'] = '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',
        ['world'] = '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',
        ['miscellaneous'] = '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',
        ['ui settings'] = 'iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAADWklEQVR4nO2dXW7UMBRGvzvNUEC0CLEKdsE7QoiF8NA32ABiO+wAVsErgmeEBCN+FDoXecZRozZqO07se+N8R0qjTMcTx8eZ3NixByCEEEIIIaQ4kppQVZPSiojCGTpwLB7zuTg0sZIdgozI2IOE9KFWbTzVLlU9BhAWjcezW4vIj/h/yZnf5sDMdpkJhf8JwEkv49cmje/5CeBJWOc+sJtQ1bWItADOALwB8C+WxxbASlU/Ani5f+sur+F1WwE9QmE+AnA/YX/ZT+sDuQfgdKAiPQfwHsCLKGGVQ8JqRNo2Znob19ct3XtCGm9se3nr5zlsP4sSdmKChKl3PuYDJXHJiqrK0JJwLOsSEiY3ao2I6NCS+HHZJVQlQPe1/URVT3tLtx0iHXcSqhCgF18xXXT2FcCXuP4c12dd9ONJQhUCBqKzENU8jOtuO0Q7Y8gioTYBQ9FZfxveJNQoQDJHX5NKqFFACa5ICDdpKW1HFDCRhBBtBRGHSqCA8RL+RgmvYlPFQc07FDCeUIah4O+kJibjCeWYdLdNAcZQgDEUYExqh4xn2t7dr/T6ILL0aI2lNgEC4PGl19a9hjp3VCFALtr7/8T+3X7T866PF8CHuH0OR1QhoENEwk3RO1xDrs71VKoScEN7/7m3wq9SgOwfNZkNFgLWsZZKeNbDYP/9fJiH4qUFhA7yb/BBG/6o6mZJAu6q6tvYgiip7ScTcRQjoqdxe1WzgK6N/DiGiR45Wso1oHVY8KtFXYQN9ukWNsYZQwHGUIAxFGAMBRhDAcZQgDEUYAwFGEMBxlCAMSXbgtyMjr8lUpsAbwO0XVBKwG6OiJmcBRLz2c0hMWsB3dNpm26OCAc9YbcpkzBvxOvYedTmbEIveQZ8F5FfcI7GSURU9Xdt14DwFILM4AxYq2pbKkIsGgXFmuV6NirdnwLFnpjhfYAxFGAMBRhDAcZQgDEUYAwFGEMBxlCAMRRgDAUYQwHGUIAxFGAMBRhDAcY0Cxwf7Gr8cLPA8cGuxg83Cxwf7Gr8cG4BcxgfbDp+uFnw+GAX44eLXoQL7ms2MAw1hgKMoQBjKMCYZsL5OZdKG9fb0r+kd3l+zqWyHjMvaTPh/JxLZet5XlKS8QedeWM1g3lJCSGEEEIIwVX+AwyQU6EKofFKAAAAAElFTkSuQmCC',
        ['protection'] = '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',
        ['players'] = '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',
        ['servers'] = 'iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAADAUlEQVR4nO2au44TMRSG/7PJcqdA9DwJBT0SQjwEPS0vQMc78AxQIgESDS0FvAXFCq0WheRHjmwxG02WuTg5xv4/KRpldueSc8aeY/sDhBBCCOGCTT2Q5GneW6mCjZmtvW+iaUieHKwFkEz/fx3ACwDXRt1dvWwALAB8NrP3IQlmFvYdpgsieRvAzynHVs4awFMze0dyMaQ7spFP/934NWy/xi3nvEsqgrFHOAfwAMCPsNPMwv69LP95VtLiSe4A+LaTBAX+MisANwE8N7NXsVAJ+6YnoEMI9j0At3r+duVFKmYB4KQnTjeGnmBMAlKgGT/dC6skvcygF/CUBFin20l9/y8Ar+M2fL+yz6voyV8DeBQ/67hvNGMT0MeFmb1Eg5A8jwlIZahLAozkfQBnDbWA09gdh8JkFjkSEFiZ2apTMVUNScTfO7iv38eoYbPIjxLgjBLgjBLgjBLgTK4qKJSi20FaqBAawDpT88WUoWmKonpIbn9vjjI0y0AsTNKRXDY0EFuS/B1nPuedaMaxqQmG0eD3RgKfSA9aWBmcNRk5NgF9Ta67UCMOOBtqscn1PektPf1dbE8swpJtnjI0vmzCTN8FgC/xoqH/Sy/dVoOPnRikOIT4fBzaEgaVUmmBmeRDAB8yVk818tbMngw1I8YsyqckPAbwZs9yXKtsYiw+AXgWW0OQtJjbC9pmlWSofBT8v2xXB83sbEdk8De/WoMjR8hTxSzpKD20sBhVHbKj8yI72hvZ0T7Iji4E2dGOyI4uANnRR0Z2dKHIjj4wsqNLQHa0H7KjPZEdXRGa23dGCXBGCXBGCXBGdvQ0ZEd7IjvaH9nRzsiOLhzZ0UdCdrQzsqMLRHa0A7KjnZEdXQqyox2RHf0fIjs6L7KjvZEd7YPs6EKQHe2I7OgCkB19ZGRHF4rs6AMjO7oEZEf7ITvaE9nRFSE10RklwBklwBklwBnZ0dOQHe2J7Gh/ZEc7Izu6cGRHHwnZ0c7Iji4Q2dEOyI52RnZ0KciOdkR2tBAYyR85NDW3KZMG6wAAAABJRU5ErkJggg==',
        ['executor'] = 'iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAADq0lEQVR4nO2cy2oUQRSGz5lLXHgJRPFBXLnIRoiQi0E34nO4VjBbEZ/BF3CVCwhBTXwaEbITSZzLLyeewuMwmUxmuqqT9P9BU5NJdbpz/q5TXX9VtwghhBBCCCGEEEIIIYQQQgghhJDris6zM4CWFad/SPW0JIXw4Mef5xKTXAAAbS+fA9ix4Pv2nygkAwA6Xi4DOMFfTIS2CZB+TzKQ0owH+5sH/5eXu6kFpBZCKiSlGAD3Aex50Pte/vZyH8CK1+9WefzGE/L+oxD8gX+OYth3616XImQSYTUEPJVGzwWw7yhC5k54HcDRGBFMAIpQqCUseecb+4FRETa87o2sJ9VgEdrniNALIlgnzgFbVXhAW+eIkPqGNyF9ccBWUIRhEGI3DNhalZ1E0zlDhL4HP4lwTBHKiNABsB1SUBIhtgy2hBxEQw7AZhgXDM4RoZPlhJpKuEPaCCPms0RoxX1IdSJ0w4Btkgj79I/qE6Ef+gpaF5lFSOkoBt6gf1S4JdA/qgP6R5cA+keXAPpHV9Q/Ei59qd0/ukk7u4x/hBH/KImw5ftwnjnTagsF8ATA9xETL6WjHwBup30qPYmmg2DGAfgyZrA29EVgi16HAmQYpD0G8NkDPhgZKRuHNq9M0y7fCHkw5sqP88rLXpeuaUajrheCH32jNKnP4Bd2SY/oklZMWh805WTNktfllV/xdOXGNNOVwuBXQwh8x9cHpVw/OCv4XLqS13Lgaokag388Msrt88qv3/Hc9vTEFXMVBT8Fc5qFu5tBMFoMFQS/HQI67dL19vyykzjAWvH1PpOCv+51aS8X9nUY/Evi63QrP5EmQl+nRujr1AR9neq48H233V6q6tCnEV+JyGsRsc9DEUmPHfVExHL8nog8Da+0sTpZQP19yiDn/zfuXRH0dUq2AA++bfdE5IOI2H38iYgs+Pd2ldsV0C555Ye+6KWI1PEscmr5B6p6mDJEiXdFjFs6UtTXwb8WuYj6eTtLKpz62SxVtQC3VfUrgDUR+ehXXGoZpvozVd1JrzIr+BoziMiRiNzxzyU9pdTf/Zxl5ws9HOciLKjqJwDvRGTLT6Dlwd9zkQZSnq5vpQVIx56ptc/ydKKNcO2A70XkoYisisiai9JVVROkDnq+1dECjGERASytmKVggQbwQkQeqOqB5f0ag68icremY6ecf2uWnXWeDjDl+Gw9/5Q04i5owoiYXv4cXJsZKDRhJEwIIYQQQgghhBBCCCGEEEKIXDX+ACF+cihnNxosAAAAAElFTkSuQmCC',
        ['weapon'] = 'iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAEeklEQVR4nO2bPY8cRRCG37rbs419dxIicoL4IQRISCROLCR+AgRIBKQ2OYEl/oMjiPmQCBACyQmEBPAjkBBYyB/s7byo1tW+8d7s3nztzUzP+0hzo+3bme6p6q6qrqkFhBBCCCGEEEIIIYQQQgghhBBCCCGE6B2r+0WSR/13P3kKM1sNPYhZQ/JgbyuAZPr/dQCfArjWpbOMKAAcAnhkZj+4EszM2/ZjgkjeAvBvmw4yZwXgrpl9S/KwjTmyS2b/SXz0829xZhPfkTEMi/AEwJsA/vJGM/P22iwu3JW0uMkxgN83lCDBv8oSwGsAPjKzzyNQ8bb2Cijhwn4dwM2K/zXqJCMOARxUyOlG2xvuUkASNOMod6yQ9FVaOeA6CrCS2Um2/zmAL+LsnxvZvAnP/BWAd+JYRVtnLlNAFc/M7B5mCMknoYAUhg6iACP5BoDHM1oBR2GOPTDplTYKcJZmtixFTFlDEvG8rW39Njpto0V3pICBkQIGpq0PcEe8DlHdPta6oKOv4HlicAjS82JMTjht0GrTJmHFFw/u151hIEiun3cfTrhVGOopCpKLmmHoegNnZo9d+E2UwPMo64zk8YAmc0HyLPI+/d64wXfTEnRB/NFg9q9nDclfATyomz9nCD8U/RmAj+O9xBCkiXa971TMZQqoElI5Td2E9wC8S/IugO92rQSe+xdX9pcA7mCGuSCLJVc109s41FX09xWA2/6Ch9s3covY+HwSwn/aJePYI1WO2MfvL6xaccGmxrL3PMczAL9Ep27/ktNtIvyUzFs70rjWFVF3B30tZlfyN+VjCMoySOP3sfzUdiVsdWpm5tnO+yH8owoB1Dku3Lbh+LhjjDaCw+XyjZl9H35t1YsJKkUrj8JmP9zyMmIXPsDjjrO12Phcfh06ZDKwCFn8DOD9sBhFrz4glOBadYf5VgPhJ6GcRLSU3iM3gi8ccdnup2X/H4AP4uF9TL3H5nWGl0LrNNa9JSXb1r2QvEnyH3covoGJg9F2Gt+xiuvWbSRPSP5Zcf3fMeNGQdcd8qX7AI/XG3aSVkDXWNm2RD7efuqKGPp9hM/6rjO/1kasSSeRO19PVXSn2NK+ij4655iGRtnQgZmiAgpkxMEEBX0rpwKxMSvgxoagk0J+9F16hMiTtv9jVcAizh/GRm4ZinipgNiljyYUzU0B21ZAonXia4xM0QcUyIgxK2AWTFEBBTJiqmFoNoxSAazOhPpYn0cYmt1K6I1SNvO0aTaU9TKhRyOoE8p7BWB3JlQm6IooGrZPkrGugNnQtjSxK9tqSy0+2xxm/5AK2FZbyvUfcjmHTOhQCthVW2qlF/qbmdDDjUxoFqvhKhXQpLbUSr/HsrICPBMaoagUUIM+a0uxj+rknFdA19pSq7gmOwX0Hob2WFvKPmswZ0UqnCL5tkc07Iev455Z7V32FtKl+n+Sd1rWll6owYzVUOTwLjix15g6hYsdfl7EK6vBzJW+TAYzyX5uciUP1VV4plkvhBBCCCGEEEIIIYQQQgghBKbJ//D6hHP8fepfAAAAAElFTkSuQmCC',
    }
    local paths = {
        ['main'] = { { 24, 2, 24, 12 }, { 24, 36, 24, 46 }, { 2, 24, 12, 24 }, { 36, 24, 46, 24 } },
        ['ragebot'] = { { 24, 2, 24, 12 }, { 24, 36, 24, 46 }, { 2, 24, 12, 24 }, { 36, 24, 46, 24 } },
        ['visuals'] = { { 3, 24, 11, 15, 24, 10, 37, 15, 45, 24, 37, 33, 24, 38, 11, 33, 3, 24 } },
        ['character'] = {
            { 22, 15, 16, 20, 10, 20 },
            { 21, 16, 31, 19, 36, 13 },
            { 23, 17, 18, 28, 28, 32, 25, 43 },
            {
                18,
                28,
                13,
                38,
                5,
                38,
            },
        },
        ['items'] = { { 9, 38, 12, 42, 17, 39, 30, 24, 34, 18, 42, 5, 28, 13, 15, 29, 9, 38 }, { 12, 25, 23, 34 } },
        ['world'] = {
            { 24, 5, 16, 12, 13, 24, 16, 36, 24, 43, 32, 36, 35, 24, 32, 12, 24, 5 },
            { 5, 24, 43, 24 },
            {
                24,
                5,
                24,
                43,
            },
        },
        ['miscellaneous'] = {
            { 24, 5, 24, 12 },
            { 24, 36, 24, 43 },
            { 5, 24, 12, 24 },
            { 36, 24, 43, 24 },
            { 10, 10, 15, 15 },
            { 33, 33, 38, 38 },
            { 10, 38, 15, 33 },
            { 33, 15, 38, 10 },
        },
        ['ui settings'] = {
            { 8, 5, 35, 5, 41, 11, 41, 43, 7, 43, 7, 5 },
            { 15, 5, 15, 17, 32, 17, 32, 5 },
            {
                14,
                29,
                34,
                29,
                34,
                42,
                14,
                42,
            },
        },
        ['protection'] = {
            { 24, 4, 40, 10, 38, 27, 32, 37, 24, 44, 16, 37, 10, 27, 8, 10, 24, 4 },
            {
                16,
                23,
                22,
                29,
                33,
                17,
            },
        },
        ['players'] = { { 7, 42, 7, 34, 12, 29, 24, 29, 29, 34, 29, 42 }, { 30, 26, 36, 26, 42, 31, 42, 40 } },
        ['servers'] = {
            { 7, 5, 41, 5, 41, 14, 7, 14, 7, 5 },
            { 7, 20, 41, 20, 41, 29, 7, 29, 7, 20 },
            {
                7,
                35,
                41,
                35,
                41,
                44,
                7,
                44,
                7,
                35,
            },
        },
        ['executor'] = { { 7, 12, 20, 24, 7, 36 }, { 25, 36, 41, 36 } },
        ['weapon'] = { { 5, 14, 39, 14, 39, 22, 21, 22, 20, 36, 13, 36, 13, 22, 5, 22, 5, 14 } },
    }
    local circles = {
        ['main'] = { { 24, 24, 15, 3 } },
        ['ragebot'] = { { 24, 24, 15, 3 }, { 24, 24, 4, 2 } },
        ['visuals'] = { { 24, 24, 7, 0 } },
        ['character'] = { { 28, 7, 5, 0 } },
        ['world'] = { { 24, 24, 19, 3 } },
        ['miscellaneous'] = { { 24, 24, 15, 6 }, { 24, 24, 6, 2 } },
        ['players'] = { { 18, 16, 8, 0 }, { 35, 15, 6, 0 } },
    }
    local cache = getgenv().PhowgClassicIconAssets
    if type(cache) ~= 'table' or cache.Revision ~= 10 then
        cache = { Revision = 10 }
        getgenv().PhowgClassicIconAssets = cache
    end
    local alphabet, codes = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/', {}
    for i = 1, #alphabet do
        codes[alphabet:byte(i)] = i - 1
    end
    local function asset(name)
        if cache[name] ~= nil then
            return cache[name] or nil
        end
        cache[name] = false
        local register = getcustomasset or getsynasset
        if
            type(register) ~= 'function'
            or type(writefile) ~= 'function'
            or type(makefolder) ~= 'function'
            or type(isfolder) ~= 'function'
        then
            return nil
        end
        local ok, result = pcall(function()
            for _, folder in ipairs({
                'PhowgHosted',
                'PhowgHosted/DaHood',
                'PhowgHosted/DaHood/cache',
                'PhowgHosted/DaHood/cache/icons',
            }) do
                if not isfolder(folder) then
                    makefolder(folder)
                end
            end
            local leaf = 'classic-v10-' .. name:gsub(' ', '-') .. '.png'
            local runtime = getgenv().PhowgRuntimeAssets or {}
            local file = runtime['assets/icons/' .. leaf] or 'PhowgHosted/DaHood/cache/icons/' .. leaf
            if type(isfile) ~= 'function' or not isfile(file) then
                local legacy = 'PhowgHosted/UIIcons/' .. leaf
                local okLegacy, bytes = false, nil
                if type(readfile) == 'function' then
                    okLegacy, bytes = pcall(readfile, legacy)
                end
                if okLegacy and type(bytes) == 'string' and #bytes > 0 then
                    writefile(file, bytes)
                else
                    local encoded, decoded = images[name], {}
                    for i = 1, #encoded, 4 do
                        local a, b, c, d = encoded:byte(i, i + 3)
                        local value = (codes[a] or 0) * 262144
                            + (codes[b] or 0) * 4096
                            + (codes[c] or 0) * 64
                            + (codes[d] or 0)
                        decoded[#decoded + 1] = string.char(math.floor(value / 65536))
                        if c ~= 61 then
                            decoded[#decoded + 1] = string.char(math.floor(value / 256) % 256)
                        end
                        if d ~= 61 then
                            decoded[#decoded + 1] = string.char(value % 256)
                        end
                    end
                    writefile(file, table.concat(decoded))
                end
            end
            return register(file)
        end)
        if ok and type(result) == 'string' and result ~= '' then
            cache[name] = result
            return result
        end
        return nil
    end
    function Library:CreateClassicIcon(parent, kind, size)
        kind = tostring(kind):lower()
        if not paths[kind] then
            kind = 'miscellaneous'
        end
        local icon = self:Create('Frame', {
            Name = 'NavigationIcon',
            Parent = parent,
            Position = UDim2.new(0.5, -size / 2, 0, 20),
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            ZIndex = 6,
        })
        local source = asset(kind)
        if source then
            local image = self:Create('ImageLabel', {
                Name = 'IconImage',
                Parent = icon,
                BackgroundTransparency = 1,
                Image = source,
                ImageColor3 = self.FontColor,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 6,
            })
            self:AddToRegistry(image, { ImageColor3 = 'FontColor' })
        else
            local ratio = size / 48
            for _, points in ipairs(paths[kind]) do
                for i = 1, #points - 2, 2 do
                    local x, y, nx, ny =
                        points[i] * ratio, points[i + 1] * ratio, points[i + 2] * ratio, points[i + 3] * ratio
                    local dx, dy = nx - x, ny - y
                    local line = self:Create('Frame', {
                        Parent = icon,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromOffset((x + nx) / 2, (y + ny) / 2),
                        Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 3 * ratio),
                        Rotation = math.deg(math.atan2(dy, dx)),
                        BackgroundColor3 = self.FontColor,
                        BorderSizePixel = 0,
                        ZIndex = 6,
                    })
                    self:AddToRegistry(line, { BackgroundColor3 = 'FontColor' })
                end
            end
            for _, circle in ipairs(circles[kind] or {}) do
                local x, y, radius, width = table.unpack(circle)
                local ring = self:Create('Frame', {
                    Parent = icon,
                    Position = UDim2.fromOffset((x - radius) * ratio, (y - radius) * ratio),
                    Size = UDim2.fromOffset(radius * 2 * ratio, radius * 2 * ratio),
                    BackgroundColor3 = self.FontColor,
                    BackgroundTransparency = width == 0 and 0 or 1,
                    BorderSizePixel = 0,
                    ZIndex = 6,
                })
                self:Create('UICorner', { Parent = ring, CornerRadius = UDim.new(0, 0) })
                if width == 0 then
                    self:AddToRegistry(ring, { BackgroundColor3 = 'FontColor' })
                else
                    local stroke =
                        self:Create('UIStroke', { Parent = ring, Color = self.FontColor, Thickness = width * ratio })
                    self:AddToRegistry(stroke, { Color = 'FontColor' })
                end
            end
        end
        return icon
    end
end

function Library:BindWindowMovement(window, header, resizeButton, fit)
    local outer = window.Holder
    local action, connection
    local update
    local function stop(commit)
        if commit and action then
            update()
        end
        local finished = action
        local Moved = commit and finished ~= nil and finished.Target ~= nil
        action = nil
        self.WindowInteracting = false
        if connection then
            connection:Disconnect()
            connection = nil
        end
        if finished and finished.Outline then
            self:DestroyNeonBorder(finished.Border)
            finished.Outline:Destroy()
            if outer.Parent and not self.Unloaded then
                if Moved then outer.Position = finished.Target end
                outer.Visible = self.MainVisible == true
            end
        end
        if Moved and outer.Parent then
            if window.OnMoved then
                window.OnMoved(outer.Position)
            end
            if self.OnWindowMoved then
                self:SafeCallback(self.OnWindowMoved, outer.Position)
            end
        end
    end
    function window:StopMovement()
        stop(false)
    end
    update = function()
        if not action then
            return
        end
        if self.Unloaded or not self.MainVisible or not outer.Parent then
            stop(false)
            return
        end
        -- The window is hidden while it moves, so do not rely on InputEnded alone.
        local held = action.Input
        if not action.Ended and (held.UserInputType == Enum.UserInputType.Touch
                and held.UserInputState == Enum.UserInputState.End
            or held.UserInputType ~= Enum.UserInputType.Touch
                and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
            action.Ended = true
            stop(true)
            return
        end
        if not action.Dirty then
            return
        end
        action.Dirty = false
        local delta = action.Latest - action.Pointer
        if action.Resize then
            local scale = math.max(window.ScaleObject.Scale, 0.01)
            outer.Size =
                UDim2.fromOffset(action.Size.X.Offset + delta.X / scale, action.Size.Y.Offset + delta.Y / scale)
            if window.DockBottomRight then window.PreferredSize = outer.Size end
            fit()
        else
            if not action.Outline then
                if math.abs(delta.X) + math.abs(delta.Y) <= 4 then
                    return
                end
                self:ClosePopups()
                self:HideTooltip()
                action.Outline = self:Create('Frame', {
                    Name = 'WindowDragOutline',
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(outer.AbsoluteSize.X, outer.AbsoluteSize.Y),
                    Position = outer.Position,
                    ZIndex = 1000,
                    Parent = ScreenGui,
                })
                action.Border = self:CreateNeonBorder(action.Outline, 1001)
                outer.Visible = false
            end
            local screen = ScreenGui.AbsoluteSize
            local scale = math.max(window.ScaleObject.Scale, 0.01)
            local x = action.Position.X.Scale * screen.X + action.Position.X.Offset + delta.X
            local y = action.Position.Y.Scale * screen.Y + action.Position.Y.Offset + delta.Y
            local position = UDim2.fromOffset(
                math.clamp(x, 8, math.max(8, screen.X - outer.Size.X.Offset * scale - 8)),
                math.clamp(y, 8, math.max(8, screen.Y - outer.Size.Y.Offset * scale - 8))
            )
            if action.Target ~= position then
                action.Target, action.Outline.Position = position, position
            end
        end
    end
    local function begin(input, resizing)
        if not self:IsClickInput(input) or self:MouseIsOverOpenedFrame() or InputService:GetFocusedTextBox() then
            return
        end
        stop(false)
        if not resizing then window.UserMoved = true end
        action = {
            Input = input,
            Pointer = input.Position,
            Latest = input.Position,
            Position = outer.Position,
            Size = outer.Size,
            Resize = resizing,
        }
        self.WindowInteracting = true
        self:ConsumeInput(input)
        connection = RenderStepped:Connect(update)
    end
    header.InputBegan:Connect(function(input)
        begin(input, false)
    end)
    resizeButton.InputBegan:Connect(function(input)
        begin(input, true)
    end)
    self:GiveSignal(InputService.InputChanged:Connect(function(input)
        if
            not action
            or input ~= action.Input
                and (action.Input.UserInputType == Enum.UserInputType.Touch or input.UserInputType ~= Enum.UserInputType.MouseMovement)
        then
            return
        end
        action.Latest, action.Dirty = input.Position, true
    end))
    self:GiveSignal(InputService.InputEnded:Connect(function(input)
        if action and (input == action.Input
            or input.UserInputType == Enum.UserInputType.MouseButton1
                and action.Input.UserInputType == Enum.UserInputType.MouseButton1) then
            action.Ended = true
            stop(true)
        end
    end))
    self:GiveSignal(InputService.WindowFocusReleased:Connect(function()
        if action then action.Ended = true end
        stop(true)
    end))
end

function Library:CreateWindow(...)
    local args = { ... }
    local config = type(args[1]) == 'table' and table.clone(args[1]) or { Title = args[1], AutoShow = args[2] }
    local window: { [string]: any } =
        { Tabs = {}, TabSequence = 0, Title = tostring(config.Title or 'phowg host'), Workspace = true, Classic = true,
            DockBottomRight = config.Dock == 'bottom right' or config.Dock == 'top right',
            DockTopRight = config.Dock == 'top right' }
    Library.WorkspaceWindow = window
    local function frame(class, properties, colors)
        local object = Library:Create(class, properties)
        if colors then
            Library:AddToRegistry(object, colors)
        end
        return object
    end
    local function label(parent, text, position, size, textSize)
        return Library:CreateLabel({
            Parent = parent,
            Text = tostring(text):lower(),
            Position = position,
            Size = size,
            TextSize = textSize or 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 5,
        })
    end
    local function button(parent, text, size, callback)
        local object = frame('TextButton', {
            Parent = parent,
            Text = tostring(text):lower(),
            Size = size,
            BackgroundColor3 = Library.MainColor,
            BorderSizePixel = 0,
            TextColor3 = Library.FontColor,
            TextSize = 13,
            Font = Library.Font,
            AutoButtonColor = false,
            ZIndex = 5,
        }, { BackgroundColor3 = 'MainColor', TextColor3 = 'FontColor' })
        Library:StyleControl(object, object, 7)
        object.Activated:Connect(function()
            if not Library.Unloaded then
                callback()
            end
        end)
        return object
    end
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local requested = typeof(config.Size) == 'UDim2' and config.Size or UDim2.fromOffset(620, 650)
    window.PreferredSize = config.Dock and requested or nil
    local outer = frame('CanvasGroup', {
        Name = 'ClassicWindow',
        Parent = ScreenGui,
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(
            math.min(requested.X.Offset, viewport.X - 24),
            math.min(requested.Y.Offset, viewport.Y - 24)
        ),
        Position = typeof(config.Position) == 'UDim2' and config.Position or UDim2.fromOffset(
            math.max(8, viewport.X - requested.X.Offset - 16),
            math.max(8, (viewport.Y - requested.Y.Offset) * 0.5)
        ),
        Visible = false,
        GroupTransparency = 0,
        ZIndex = 1,
    }, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })
    Library:StyleControl(outer, outer, 8)
    outer.BorderSizePixel = 0
    local oldStroke = outer:FindFirstChild('ControlStroke')
    if oldStroke then
        oldStroke.Enabled = false
    end
    local border = frame('UIStroke', {
        Name = 'WindowBorder',
        Parent = outer,
        Color = Library.AccentColor,
        Thickness = 1,
        Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, { Color = 'AccentColor' })
    local borderGradient = frame('UIGradient', {
        Name = 'BorderGradient',
        Parent = border,
        Rotation = 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 100, 100)),
            ColorSequenceKeypoint.new(0.3, Color3.fromRGB(180, 180, 180)),
            ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
            ColorSequenceKeypoint.new(0.7, Color3.fromRGB(180, 180, 180)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 100, 100)),
        }),
    })
    window.AnimatedBorder, window.BorderGradient = border, borderGradient
    Library:RegisterAnimatedGradient(borderGradient, outer, true)
    local innerBorder = frame('Frame', {
        Name = 'WindowInset',
        Parent = outer,
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.new(1, -6, 1, -6),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        BorderColor3 = Library.OutlineColor,
        ZIndex = 2,
    }, { BorderColor3 = 'OutlineColor' })
    frame('UICorner', { Parent = innerBorder, CornerRadius = UDim.new(0, 0) })
    frame('UIStroke', {
        Parent = innerBorder,
        Color = Library.OutlineColor,
        Transparency = 0.35,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, { Color = 'OutlineColor' })
    window.Holder, window.ScaleObject = outer, Library:ApplyScaleTo(outer)
    Library.WindowHolder = outer
    if config.Center and not window.DockBottomRight then
        outer.Position =
            UDim2.fromOffset((viewport.X - outer.Size.X.Offset) / 2, (viewport.Y - outer.Size.Y.Offset) / 2)
    end
    local rainbow = frame('Frame', {
        Name = 'ClassicRainbow',
        Parent = outer,
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 10,
    })
    frame('UIGradient', {
        Parent = rainbow,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(207, 91, 222)),
            ColorSequenceKeypoint.new(0.25, Color3.fromRGB(226, 204, 106)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(92, 215, 143)),
            ColorSequenceKeypoint.new(0.75, Color3.fromRGB(75, 183, 220)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(125, 94, 224)),
        }),
    })
    rainbow.Visible = false
    local header = frame('Frame', {
        Name = 'ClassicHeader',
        Parent = outer,
        Position = UDim2.fromOffset(0, 1),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 9,
    })
    local title = label(header, window.Title, UDim2.fromOffset(12, 0), UDim2.new(1, -330, 1, 0), 14)
    local searchOuter = frame('Frame', {
        Name = 'ClassicSearch',
        Parent = header,
        Position = UDim2.new(1, -274, 0, 6),
        Size = UDim2.fromOffset(230, 22),
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })
    Library:StyleControl(searchOuter, searchOuter, 1)
    local search = frame('TextBox', {
        Parent = searchOuter,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -16, 1, 0),
        Text = '',
        PlaceholderText = 'search settings...',
        ClearTextOnFocus = false,
        Font = Library.Font,
        TextSize = 12,
        TextColor3 = Library.FontColor,
        PlaceholderColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, { TextColor3 = 'FontColor', PlaceholderColor3 = 'FontColor' })
    local close = button(header, utf8.char(215), UDim2.fromOffset(22, 22), function()
        Library:Toggle()
    end)
    close.Position = UDim2.new(1, -32, 0, 6)
    title.Visible = true
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    local notice = label(header, '', UDim2.new(0.60, 0, 0, 0), UDim2.new(0.40, -10, 1, 0), 12)
    window.GameLabel = notice
    notice.TextColor3 = Color3.fromRGB(211, 66, 72)
    Library:RemoveFromRegistry(notice)
    Library:BindGameName(notice)
    notice.TextXAlignment = Enum.TextXAlignment.Right
    searchOuter.Visible = false
    close.Visible = false
    local nav = frame('ScrollingFrame', {
        Name = 'ClassicNavigation',
        Parent = outer,
        Position = UDim2.fromOffset(8, 24),
        Size = UDim2.new(1, -16, 0, 22),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = Library.OutlineColor,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ZIndex = 3,
    }, { ScrollBarImageColor3 = 'OutlineColor' })
    frame('Frame', {
        Parent = outer,
        Position = UDim2.fromOffset(8, 47),
        Size = UDim2.new(1, -16, 0, 1),
        BackgroundColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, { BackgroundColor3 = 'OutlineColor' })
    local navLayout = frame('UIListLayout', {
        Parent = nav,
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    local sectionHost = frame('Frame', {
        Name = 'ClassicSections',
        Parent = outer,
        Position = UDim2.fromOffset(8, 48),
        Size = UDim2.new(1, -16, 0, 20),
        BackgroundTransparency = 1,
        ZIndex = 4,
    })
    local utilityHeading = label(sectionHost, '', UDim2.fromOffset(4, 0), UDim2.fromScale(1, 1), 14)
    utilityHeading.Visible = false
    frame('Frame', {
        Parent = outer,
        Position = UDim2.fromOffset(8, 69),
        Size = UDim2.new(1, -16, 0, 1),
        BackgroundColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, { BackgroundColor3 = 'OutlineColor' })
    local memberships, navigationGroups = {}, {}
    local function selectNav(object, selected)
        if Library.Unloaded or Library.Unloading or not object or not object.Parent then return end
        if memberships[object] then
            local key = selected and 'AccentColor' or 'FontColor'
            Library:AnimateControl(object, { TextTransparency = selected and 0 or 0.2 })
            object.TextColor3 = Library[key]
            local registry = Library.RegistryMap[object]
            if registry then
                registry.Properties.TextColor3 = key
            else
                Library:AddToRegistry(object, { TextColor3 = key })
            end
            return
        end
        if selected then
            local scale = math.max(Library.UIScale or 1, 0.01)
            local x = (object.AbsolutePosition.X - nav.AbsolutePosition.X) / scale + nav.CanvasPosition.X
            local width, visibleWidth = object.AbsoluteSize.X / scale, nav.AbsoluteSize.X / scale
            if x < nav.CanvasPosition.X then
                nav.CanvasPosition = Vector2.new(math.max(0, x - 4), 0)
            elseif x + width > nav.CanvasPosition.X + visibleWidth then
                nav.CanvasPosition = Vector2.new(math.max(0, x + width - visibleWidth + 4), 0)
            end
        end
        local key = selected and 'AccentColor' or 'FontColor'
        local caption = object:FindFirstChild('NavigationLabel')
        if caption then
            Library:AnimateControl(caption, { TextTransparency = selected and 0 or 0.2 })
            caption.TextColor3 = Library[key]
            Library.RegistryMap[caption].Properties.TextColor3 = key
        end
        local icon = object:FindFirstChild('NavigationIcon')
        if icon then
            for _, child in ipairs(icon:GetDescendants()) do
                local property = child:IsA('UIStroke') and 'Color'
                    or child:IsA('ImageLabel') and 'ImageColor3'
                    or child:IsA('Frame') and child.BackgroundTransparency == 0 and 'BackgroundColor3'
                if property and Library.RegistryMap[child] then
                    child[property] = Library[key]
                    Library.RegistryMap[child].Properties[property] = key
                end
            end
        end
    end
    local function makeRootNav(name, callback, order)
        local object = button(nav, '', UDim2.fromOffset(78, 24), callback)
        object.LayoutOrder = order
        local caption = label(object, tostring(name):lower(), UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), 12)
        caption.Name, caption.TextXAlignment = 'NavigationLabel', Enum.TextXAlignment.Center
        local marker = Library:CreateSelectionMarker(object)
        marker.Visible = false
        marker.Size = UDim2.new(1, 0, 0, 1)
        marker.Position = UDim2.new(0, 0, 1, -1)
        return object, marker
    end
    local groupInfo = {
        main = { 'Combat', 'Combat', 1 },
        ragebot = { 'Combat', 'Combat', 1 },
        character = { 'Combat', 'Combat', 1 },
        ['israel support'] = { 'Combat', 'Combat', 1 },
        visuals = { 'Visuals', 'Visuals', 2 },
        ['player esp'] = { 'Visuals', 'Visuals', 2 },
        ['target & hud'] = { 'Visuals', 'Visuals', 2 },
        ['world fx'] = { 'Visuals', 'Visuals', 2 },
        ['world extras'] = { 'Visuals', 'Visuals', 2 },
        ['on hit'] = { 'Visuals', 'Visuals', 2 },
        ['local visuals'] = { 'Visuals', 'Visuals', 2 },
        world = { 'Visuals', 'Visuals', 2 },
        items = { 'Utility', 'Utility', 3 },
        shop = { 'Utility', 'Utility', 3 },
        loadout = { 'Utility', 'Utility', 3 },
        avatar = { 'Utility', 'Utility', 3 },
        miscellaneous = { 'Utility', 'Utility', 3 },
        players = { 'Utility', 'Utility', 3 },
        servers = { 'Utility', 'Utility', 3 },
        executor = { 'Utility', 'Utility', 3 },
        protection = { 'Misc', 'Misc', 4 },
        neckgrab = { 'Misc', 'Misc', 4 },
        ['ui settings'] = { 'Settings', 'Settings', 5 },
        profiles = { 'Settings', 'Settings', 5 },
        configs = { 'Settings', 'Settings', 5 },
    }
    function window:SelectNavigationPage(object)
        local membership = memberships[object]
        if not membership then
            return
        end
        local selected = membership.Group
        selected.Last = object
        self.NavigationPage = object
        for _, group in pairs(navigationGroups) do
            local active = group == selected
            group.Strip.Visible, group.Marker.Visible = active, active
            selectNav(group.Button, active)
            for _, entry in ipairs(group.Pages) do
                entry.Marker.Visible = entry.Button == object
                selectNav(entry.Button, entry.Button == object)
            end
        end
        utilityHeading.Visible = false
        for _, tab in pairs(self.Tabs) do
            tab.SectionBar.Visible = false
        end
    end
    local function makeNav(name, callback, order)
        local info = groupInfo[tostring(name):lower()] or { tostring(name), tostring(name), order }
        local group = navigationGroups[info[1]]
        if not group then
            group = { Pages = {} }
            navigationGroups[info[1]] = group
            group.Button, group.Marker = makeRootNav(info[2], function()
                local selected = group.Last or group.Pages[1] and group.Pages[1].Button
                if selected and window.NavigationPage ~= selected then
                    memberships[selected].Callback()
                end
            end, info[3])
            group.Button.NavigationLabel.Text = tostring(info[1]):lower()
            group.Strip = frame('ScrollingFrame', {
                Name = 'CategoryPages',
                Parent = sectionHost,
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 0,
                ScrollBarImageColor3 = Library.OutlineColor,
                ScrollingDirection = Enum.ScrollingDirection.X,
                CanvasSize = UDim2.fromOffset(0, 0),
                Visible = false,
                ZIndex = 8,
            }, { ScrollBarImageColor3 = 'OutlineColor' })
            group.Layout = frame('UIListLayout', {
                Parent = group.Strip,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 4),
                SortOrder = Enum.SortOrder.LayoutOrder,
            })
            group.Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                group.Strip.CanvasSize =
                    UDim2.fromOffset(group.Layout.AbsoluteContentSize.X / math.max(Library.UIScale or 1, 0.01), 0)
            end)
        end
        local width = math.clamp(select(1, Library:GetTextBounds(tostring(name), Library.Font, 12)) + 18, 56, 160)
        local object = frame('TextButton', {
            Name = tostring(name),
            Parent = group.Strip,
            Text = tostring(name):lower(),
            Font = Library.Font,
            TextSize = 12,
            TextColor3 = Library.FontColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = order,
            Size = UDim2.fromOffset(width, 20),
            ZIndex = 9,
        }, { TextColor3 = 'FontColor' })
        local caption = label(object, tostring(name):lower(), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 14)
        caption.Name, caption.Visible = 'NavigationLabel', false
        local marker = Library:CreateSelectionMarker(object)
        marker.Position, marker.Size, marker.Visible = UDim2.new(0, 4, 1, -1), UDim2.new(1, -8, 0, 1), false
        memberships[object] = { Group = group, Callback = callback }
        group.Pages[#group.Pages + 1] = { Button = object, Marker = marker }
        object.Activated:Connect(function()
            if not Library.Unloaded then
                callback()
            end
        end)
        return object, marker
    end
    window.NavigationGroups = navigationGroups
    local footer = frame('Frame', {
        Name = 'ClassicFooter',
        Parent = outer,
        Position = UDim2.new(0, 0, 1, -48),
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundColor3 = Library.MainColor,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, { BackgroundColor3 = 'MainColor' })
    frame('Frame', {
        Parent = footer,
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, { BackgroundColor3 = 'OutlineColor' })
    searchOuter.Parent = footer
    window.FooterBar, Library.WindowFooterBar = footer, footer
    local status = label(footer, 'Classic | Ready', UDim2.fromOffset(12, 0), UDim2.new(1, -180, 1, 0), 11)
    local profileStatus = label(footer, '', UDim2.new(1, -180, 0, 0), UDim2.fromOffset(164, 32), 11)
    profileStatus.Visible = false
    profileStatus.TextXAlignment = Enum.TextXAlignment.Right
    local body = frame('Frame', {
        Name = 'ClassicBody',
        Parent = outer,
        Position = UDim2.fromOffset(8, 70),
        Size = UDim2.new(1, -16, 1, -78),
        BackgroundTransparency = 1,
        ZIndex = 2,
    })
    local rail = frame('Frame', {
        Name = 'ClassicWeaponRail',
        Parent = body,
        Size = UDim2.new(0, 120, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 3,
    })
    local railTitle = label(rail, 'PROFILES', UDim2.fromOffset(2, 0), UDim2.new(1, -30, 0, 22), 10)
    local weaponList = frame('ScrollingFrame', {
        Name = 'WeaponProfiles',
        Parent = rail,
        Position = UDim2.fromOffset(0, 28),
        Size = UDim2.new(1, 0, 1, -28),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = Library.OutlineColor,
        CanvasSize = UDim2.fromOffset(0, 0),
        ZIndex = 4,
    }, { ScrollBarImageColor3 = 'OutlineColor' })
    local weaponLayout =
        frame('UIListLayout', { Parent = weaponList, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
    local divider = frame('Frame', {
        Parent = body,
        Position = UDim2.fromOffset(188, 0),
        Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = Library.OutlineColor,
        Visible = false,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, { BackgroundColor3 = 'OutlineColor' })
    local content = frame('Frame', {
        Name = 'ClassicContent',
        Parent = body,
        Position = UDim2.fromOffset(0, 4),
        Size = UDim2.new(1, 0, 1, -4),
        BackgroundTransparency = 1,
        ZIndex = 3,
    })
    window.WeaponRail = rail
    local pageHost =
        frame('Frame', { Parent = content, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
    Library:BuildCustomPanels(window, pageHost)
    window.FooterButtons, window.UtilityMarkers = {}, {}
    function window.FooterSetActive(kind)
        for name, marker in pairs(window.UtilityMarkers) do
            marker.Visible = name == kind
            selectNav(window.FooterButtons[name].Outer, name == kind)
        end
        status.Text = kind and 'Classic | ' .. kind or 'Classic | Ready'
    end
    function window:ShowUtility(kind)
        Library:ClosePopups()
        if kind == 'Settings' then
            if self.UITab then
                self.UITab:ShowTab()
            end
            return
        end
        if kind == 'Protection' then
            if self.ProtectionTab then
                self.ProtectionTab:ShowTab()
            end
            return
        end
        if self.CustomPanel == kind then
            self.HideCustomPanels()
            if self.LastTab then
                self.LastTab:ShowTab()
            end
            return
        end
        local panel = self.CustomPanels[kind]
        if not panel or not Library:BuildUtilityTab(kind) then
            return
        end
        for _, tab in pairs(self.Tabs) do
            tab:HideTab()
        end
        self.HideCustomPanels()
        panel.Visible, self.CustomPanel, Library.OpenToolbarPanel = true, kind, kind
        self.FooterSetActive(kind)
        self:SelectNavigationPage(self.FooterButtons[kind].Outer)
        if self.RefreshTabLayout then
            self.RefreshTabLayout()
        end
        local refresh = self.RefreshCustom[kind]
        if refresh then
            refresh()
        end
    end
    for i, kind in ipairs({ 'Players', 'Servers', 'Executor' }) do
        local object, marker = makeNav(kind, function()
            window:ShowUtility(kind)
        end, 100 + i)
        window.FooterButtons[kind], window.UtilityMarkers[kind] = { Outer = object, Inner = object }, marker
    end
    function Library:ShowToolbarPanel(kind)
        if not self.MainVisible then
            self:Toggle()
        end
        window:ShowUtility(kind)
    end
    window.WeaponRows = {}
    function window:UpdateSelectedWeapon(value)
        self.SelectedWeapon = value
        profileStatus.Text = tostring(value or ''):gsub('[%[%]]', '')
        for weapon, row in pairs(self.WeaponRows) do
            local selected = weapon == value
            row.Marker.Visible = selected
            Library:AnimateControl(row.Button, { BackgroundTransparency = selected and 0 or 0.6 })
            if self.WeaponDescription then
                row.Description.Text = tostring(self.WeaponDescription(weapon) or 'Default')
            end
        end
    end
    function window:RefreshWeaponIcons()
        for weapon, row in pairs(self.WeaponRows) do
            local asset = self.WeaponIconProvider and self.WeaponIconProvider(weapon)
            row.Image.Image, row.Image.Visible, row.Fallback.Visible = asset or '', asset ~= nil, asset == nil
        end
    end
    function window:SetWeaponProfiles(values, iconProvider, onSelect, selected, description)
        for _, child in ipairs(weaponList:GetChildren()) do
            if child:IsA('GuiObject') then
                child:Destroy()
            end
        end
        self.WeaponRows, self.WeaponIconProvider, self.WeaponDescription = {}, iconProvider, description
        for i, weapon in ipairs(values) do
            if type(weapon) == 'string' and not self.WeaponRows[weapon] then
                local row = button(weaponList, '', UDim2.new(1, -4, 0, 68), function()
                    if self.SelectedWeapon ~= weapon then
                        onSelect(weapon)
                    end
                end)
                row.Name, row.LayoutOrder = 'Weapon_' .. weapon, i
                Library:AddToolTip(weapon:gsub('[%[%]]', ''), row)
                local image = frame('ImageLabel', {
                    Parent = row,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0.5, -28, 0, 5),
                    Size = UDim2.fromOffset(56, 27),
                    ScaleType = Enum.ScaleType.Fit,
                    ImageColor3 = Library.FontColor,
                    ZIndex = 7,
                }, { ImageColor3 = 'FontColor' })
                local fallback = frame('Frame', {
                    Parent = row,
                    Position = UDim2.new(0.5, -28, 0, 5),
                    Size = UDim2.fromOffset(56, 27),
                    BackgroundTransparency = 1,
                    ZIndex = 7,
                })
                local f = Library:CreateClassicIcon(fallback, 'weapon', 26)
                f.Position = UDim2.fromOffset(6, 0)
                local caption =
                    label(row, weapon:gsub('[%[%]]', ''), UDim2.fromOffset(4, 34), UDim2.new(1, -8, 0, 16), 11)
                caption.TextXAlignment = Enum.TextXAlignment.Center
                local descriptionLabel = label(row, '', UDim2.fromOffset(4, 51), UDim2.new(1, -8, 0, 13), 9)
                descriptionLabel.TextXAlignment = Enum.TextXAlignment.Center
                descriptionLabel.TextTransparency = 0.3
                local marker = Library:CreateSelectionMarker(row)
                self.WeaponRows[weapon] = {
                    Button = row,
                    Image = image,
                    Fallback = fallback,
                    Caption = caption,
                    Description = descriptionLabel,
                    Marker = marker,
                }
            end
        end
        weaponList.CanvasSize =
            UDim2.fromOffset(0, weaponLayout.AbsoluteContentSize.Y / math.max(Library.UIScale or 1, 0.01) + 4)
        self:UpdateSelectedWeapon(selected)
        self:RefreshWeaponIcons()
    end
    local iconRefresh = button(rail, '', UDim2.fromOffset(22, 20), function()
        window:RefreshWeaponIcons()
    end)
    iconRefresh.Name = 'RefreshWeaponIcons'
    Library:CreateResetIcon(iconRefresh)
    iconRefresh.Position = UDim2.new(1, -24, 0, 0)
    Library:AddToolTip('Refresh weapon icons', iconRefresh)
    function window:BindConfigManager(manager)
        if Library.ReferenceStyle then
            self.ConfigManager = manager
            return
        end
        local option = Options.SaveManager_ConfigList
        if self.ConfigManager or not manager or not option then
            return
        end
        self.ConfigManager = manager
        status.Visible = false
        local caption = label(footer, 'saved config', UDim2.fromOffset(18, 10), UDim2.fromOffset(96, 28), 11)
        local picker = button(footer, '', UDim2.fromOffset(220, 28), function() end)
        picker.Name, picker.Position = 'CurrentConfig', UDim2.fromOffset(118, 10)
        local selected = label(picker, '', UDim2.fromOffset(8, 0), UDim2.new(1, -28, 1, 0), 14)
        label(picker, utf8.char(9662), UDim2.new(1, -20, 0, 0), UDim2.fromOffset(16, 28), 12)
        local popup = frame('CanvasGroup', {
            Name = 'ConfigPopup',
            Parent = ScreenGui,
            PopupAnchor = picker,
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(220, 0),
            Visible = false,
            GroupTransparency = 0,
            ZIndex = 30,
        }, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        Library:StyleControl(popup, popup, 1)
        local configSearch = frame('TextBox', {
            Name = 'ConfigSearch',
            Parent = popup,
            Position = UDim2.fromOffset(8, 3),
            Size = UDim2.new(1, -16, 0, 28),
            Text = '',
            PlaceholderText = 'search configs...',
            ClearTextOnFocus = false,
            Font = Library.Font,
            TextSize = 13,
            TextColor3 = Library.FontColor,
            PlaceholderColor3 = Library.FontColor,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 33,
        }, { TextColor3 = 'FontColor', PlaceholderColor3 = 'FontColor' })
        local list = frame('ScrollingFrame', {
            Parent = popup,
            Position = UDim2.fromOffset(0, 32),
            Size = UDim2.new(1, 0, 1, -32),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            ScrollBarImageColor3 = Library.AccentColor,
            CanvasSize = UDim2.fromOffset(0, 0),
            ZIndex = 31,
        }, { ScrollBarImageColor3 = 'AccentColor' })
        local function closePopup()
            popup.Visible = false
            Library.OpenedFrames[popup] = nil
        end
        Library.PopupClosers[popup] = closePopup
        local popupHeight = 24
        local function positionPopup()
            popup.Position, popup.Size = Library:GetDropdownLayout(
                picker.AbsolutePosition - ScreenGui.AbsolutePosition,
                picker.AbsoluteSize,
                popupHeight * math.max(Library.UIScale or 1, 0.01),
                ScreenGui.AbsoluteSize
            )
        end
        Library:BindPopupPosition(picker, popup, positionPopup)
        local function refreshCaption()
            selected.Text = tostring(option.Value or 'Select config') .. (self.ConfigDirty and ' *' or '')
        end
        local setValue = option.SetValue
        option.SetValue = function(item, ...)
            local result = setValue(item, ...)
            refreshCaption()
            return result
        end
        local function buildConfigList()
            local query = configSearch.Text:lower():match('^%s*(.-)%s*$')
            local values
            if manager.GetFilteredConfigList then
                values = manager:GetFilteredConfigList(query)
            else
                values = {}
                for _, name in ipairs(manager:RefreshConfigList()) do
                    if query == '' or name:lower():find(query, 1, true) then
                        values[#values + 1] = name
                    end
                end
            end
            for _, child in ipairs(list:GetChildren()) do
                child:Destroy()
            end
            local scale = math.max(Library.UIScale or 1, 0.01)
            configSearch.Position, configSearch.Size, configSearch.TextSize =
                UDim2.fromOffset(8 * scale, 3 * scale), UDim2.new(1, -16 * scale, 0, 28 * scale), 13 * scale
            list.Position, list.Size = UDim2.fromOffset(0, 32 * scale), UDim2.new(1, 0, 1, -32 * scale)
            for i, name in ipairs(values) do
                local row = frame('TextButton', {
                    Name = name,
                    Parent = list,
                    Text = tostring(name):lower(),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Library.Font,
                    TextSize = 14 * scale,
                    TextColor3 = option.Value == name and Library.AccentColor or Library.FontColor,
                    BackgroundColor3 = Library.MainColor,
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                    Position = UDim2.fromOffset(0, (i - 1) * 24 * scale),
                    Size = UDim2.new(1, -4, 0, 24 * scale),
                    ZIndex = 32,
                }, {
                    BackgroundColor3 = 'MainColor',
                    TextColor3 = option.Value == name and 'AccentColor' or 'FontColor',
                })
                frame('UIPadding', { Parent = row, PaddingLeft = UDim.new(0, 8) })
                row.Activated:Connect(function()
                    option:SetValue(name)
                    closePopup()
                end)
            end
            if #values == 0 then
                local empty = label(
                    list,
                    query == '' and 'No saved configs' or 'No matching configs',
                    UDim2.fromOffset(8 * scale, 0),
                    UDim2.fromScale(1, 1),
                    13 * scale
                )
                empty.ZIndex = 32
            end
            popupHeight = 32 + math.max(24, math.min(#values, 8) * 24)
            list.CanvasSize = UDim2.fromOffset(0, #values * 24 * scale)
            positionPopup()
        end
        configSearch:GetPropertyChangedSignal('Text'):Connect(function()
            if popup.Visible then
                buildConfigList()
            end
        end)
        picker.Activated:Connect(function()
            if popup.Visible then
                closePopup()
                return
            end
            Library:ClosePopups(popup)
            option:SetValues(manager:RefreshConfigList())
            configSearch.Text = ''
            buildConfigList()
            popup.Visible, Library.OpenedFrames[popup] = true, true
            popup.GroupTransparency = Library.ReducedMotion and 0 or 0.2
            Library:AnimateControl(popup, { GroupTransparency = 0 })
        end)
        Library:GiveSignal(InputService.InputBegan:Connect(function(input)
            if not popup.Visible or not Library:IsClickInput(input) then
                return
            end
            local point = input.Position
            local function over(object)
                local pos, size = object.AbsolutePosition, object.AbsoluteSize
                return point.X >= pos.X and point.X <= pos.X + size.X and point.Y >= pos.Y and point.Y <= pos.Y + size.Y
            end
            if not over(popup) and not over(picker) then
                closePopup()
            end
        end))
        local save = button(footer, 'Save', UDim2.fromOffset(72, 28), function()
            local name = option.Value or (Options.SaveManager_ConfigName and Options.SaveManager_ConfigName.Value)
            local ok, problem = manager:Save(name)
            Library:Notify(ok and 'Config saved' or tostring(problem), 3)
            if ok then
                option:SetValues(manager:RefreshConfigList())
                option:SetValue(name)
            end
        end)
        save.Position = UDim2.new(1, -272, 0, 10)
        save.TextColor3 = Library.AccentColor
        Library.RegistryMap[save].Properties.TextColor3 = 'AccentColor'
        save.BorderColor3 = Library.AccentColor
        Library.RegistryMap[save].Properties.BorderColor3 = 'AccentColor'
        local load = button(footer, 'Load', UDim2.fromOffset(72, 28), function()
            local ok, problem = manager:Load(
                option.Value,
                false,
                Options.SaveManager_Categories and Options.SaveManager_Categories.Value
            )
            Library:Notify(ok and 'Config loaded' or tostring(problem), 3)
        end)
        load.Position = UDim2.new(1, -192, 0, 10)
        local settings = button(footer, 'Manage', UDim2.fromOffset(72, 28), function()
            if window.UITab then
                window.UITab:ShowTab()
            end
        end)
        settings.Position = UDim2.new(1, -112, 0, 10)
        Library:AddToolTip('Save changes to the selected configuration', save)
        Library:AddToolTip('Load the selected configuration', load)
        Library:AddToolTip('Manage saved configurations and autoload', settings)
        frame('Frame', {
            Parent = footer,
            Position = UDim2.new(1, -284, 0, 14),
            Size = UDim2.fromOffset(1, 20),
            BackgroundColor3 = Library.OutlineColor,
            BorderSizePixel = 0,
            ZIndex = 4,
        }, { BackgroundColor3 = 'OutlineColor' })
        self.ConfigPicker, self.ConfigCaption, self.ConfigPopup, self.ConfigSearch =
            picker, caption, popup, configSearch
        if manager.RegisterStatusListener then
            local disconnect = manager:RegisterStatusListener(function(text, dirty)
                self.ConfigStatusText, self.ConfigDirty = text, dirty
                caption.Text = dirty and 'Unsaved changes' or 'Saved config'
                caption.TextColor3 = dirty and Library.AccentColor or Library.FontColor
                caption.TextTransparency = dirty and 0 or 0.25
                if Library.RegistryMap[caption] then
                    Library.RegistryMap[caption].Properties.TextColor3 = dirty and 'AccentColor' or 'FontColor'
                end
                selected.Text = tostring(option.Value or 'Select config') .. (dirty and ' *' or '')
            end)
            if type(disconnect) == 'function' then
                popup.Destroying:Connect(disconnect)
            end
        end
        refreshCaption()
        if self.RefreshTabLayout then
            self.RefreshTabLayout()
        end
    end

    local results = frame('ScrollingFrame', {
        Name = 'WorkspaceSearchResults',
        Parent = ScreenGui,
        Visible = false,
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(380, 100),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 300,
        Active = true,
    }, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
    Library:StyleControl(results, results, 8)
    Library:ApplyScaleTo(results)
    frame('UIListLayout', { Parent = results, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder })
    local function positionResults()
        local scale = math.max(Library.UIScale or 1, 0.01)
        local screen = ScreenGui.AbsoluteSize
        local width = math.min(430, math.max(140, (screen.X - 24) / scale))
        local height = math.min(results.CanvasSize.Y.Offset, math.max(60, (screen.Y - 32) / scale), 300)
        results.Size = UDim2.fromOffset(width, height)
        local point = searchOuter.AbsolutePosition - ScreenGui.AbsolutePosition
        local y = point.Y + searchOuter.AbsoluteSize.Y + 8
        if y + height * scale > screen.Y - 8 then
            y = point.Y - height * scale - 8
        end
        results.Position = UDim2.fromOffset(
            math.clamp(point.X, 8, math.max(8, screen.X - width * scale - 8)),
            math.clamp(y, 8, math.max(8, screen.Y - height * scale - 8))
        )
    end
    Library:BindPopupPosition(searchOuter, results, positionResults)
    local searchRevision = 0
    local function updateSearch()
        for _, child in ipairs(results:GetChildren()) do
            if child:IsA('GuiObject') then
                child:Destroy()
            end
        end
        local query = search.Text:lower():match('^%s*(.-)%s*$')
        if query == '' or not Library.MainVisible then
            results.Visible = false
            return
        end
        local matches = {}
        for index, entry in pairs(Library.ControlRegistry) do
            local tab = tostring(entry.Tab and entry.Tab.Name or '')
            local group = tostring(entry.Group and entry.Group.Name or '')
            local name = tostring(entry.Label or '')
            local path = tab .. ' / ' .. group
            local score = entry.Searchable ~= false and Library:ScoreSearch(query, name, path, tostring(index))
            if score then
                matches[#matches + 1] = {
                    Index = index,
                    Score = score,
                    Text = path .. ' / ' .. name,
                    Label = name,
                    Path = path,
                }
            end
        end
        table.sort(matches, function(a, b)
            if a.Score ~= b.Score then return a.Score > b.Score end
            if a.Label ~= b.Label then return a.Label < b.Label end
            return tostring(a.Index) < tostring(b.Index)
        end)
        for i = 1, math.min(#matches, 40) do
            local entry = matches[i]
            local hit = button(results, '', UDim2.new(1, -6, 0, 42), function()
                search.Text = ''
                search:ReleaseFocus()
                results.Visible = false
                Library:JumpToControl(entry.Index)
            end)
            hit.Name, hit.ZIndex, hit.LayoutOrder, hit.TextXAlignment, hit.TextTruncate =
                tostring(entry.Index), 301, i, Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
            local settingName = label(hit, entry.Label, UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 20), 14)
            settingName.Name, settingName.ZIndex, settingName.TextTransparency = 'SettingName', 302, 0
            local path = label(hit, entry.Path, UDim2.fromOffset(10, 24), UDim2.new(1, -20, 0, 15), 11)
            path.Name, path.ZIndex, path.TextTransparency = 'SettingPath', 302, 0.25
            Library:OnHighlight(hit, hit, { BackgroundColor3 = 'BackgroundColor' }, { BackgroundColor3 = 'MainColor' })
            frame('UIPadding', { Parent = hit, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
            Library:AddToolTip(entry.Text, hit)
        end
        if #matches > 40 then
            local more = label(results, '+' .. (#matches - 40) .. ' more, refine the search',
                UDim2.fromOffset(10, 0), UDim2.new(1, -20, 0, 28), 12)
            more.ZIndex, more.TextTransparency, more.LayoutOrder = 302, 0.35, 41
        end
        if #matches == 0 then
            local empty = label(results, 'No matching settings', UDim2.fromOffset(10, 0), UDim2.new(1, -20, 0, 36), 13)
            empty.ZIndex = 302
        end
        local shown = math.min(#matches, 40)
        results.CanvasSize = UDim2.fromOffset(0, math.max(36, shown * 44 + (#matches > 40 and 30 or 0)))
        Library:ClosePopups(results)
        results.Visible = true
        positionResults()
    end
    search:GetPropertyChangedSignal('Text'):Connect(function()
        searchRevision = searchRevision + 1
        local revision = searchRevision
        task.delay(0.08, function()
            if revision == searchRevision and not Library.Unloaded then
                updateSearch()
            end
        end)
    end)
    search.Focused:Connect(updateSearch)
    function window:SetWindowTitle(value)
        local text = tostring(value or ''):gsub('%c', ''):match('^%s*(.-)%s*$')
        local length = utf8.len(text)
        if text:lower() == 'neuro.net' then
            text = 'phowg host'
        end
        if not length or length == 0 then
            text = tostring(config.Title or 'phowg host')
        elseif length > 64 then
            text = text:sub(1, utf8.offset(text, 65) - 1)
        end
        self.Title, title.Text = text, text
        return text
    end
    local function updateCanvas(scroll, layout)
        local scale = math.max(Library.UIScale or 1, 0.01)
        scroll.CanvasSize = UDim2.fromOffset(layout.AbsoluteContentSize.X / scale + 4, 0)
    end
    navLayout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
        updateCanvas(nav, navLayout)
    end)
    function window:AddTab(name)
        local tab: { [string]: any } =
            { Name = name, Groupboxes = {}, Tabboxes = {}, Sections = {}, Boxes = {}, Sequence = self.TabSequence + 1 }
        local sectionBar = frame('ScrollingFrame', {
            Name = 'SectionNavigation',
            Parent = sectionHost,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            ScrollBarImageColor3 = Library.OutlineColor,
            ScrollingDirection = Enum.ScrollingDirection.X,
            CanvasSize = UDim2.fromOffset(0, 0),
            Visible = false,
            ZIndex = 5,
        }, { ScrollBarImageColor3 = 'OutlineColor' })
        local sectionLayout = frame('UIListLayout', {
            Parent = sectionBar,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
        sectionLayout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            updateCanvas(sectionBar, sectionLayout)
        end)
        tab.SectionBar = sectionBar
        self.TabSequence = tab.Sequence
        local page = frame('CanvasGroup', {
            Name = 'ClassicPage',
            Parent = pageHost,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            GroupTransparency = 0,
            ZIndex = 3,
        })
        local scroll = frame('Frame', {
            Name = 'ClassicSettings',
            Parent = page,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 4,
        })
        local function columnScroll(name)
            return frame('ScrollingFrame', {
                Name = name,
                Parent = scroll,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.fromOffset(0, 0),
                ScrollBarThickness = 0,
                ScrollBarImageColor3 = Library.OutlineColor,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                Active = true,
                ZIndex = 4,
            }, { ScrollBarImageColor3 = 'OutlineColor' })
        end
        local leftScroll, rightScroll = columnScroll('LeftSettingsScroll'), columnScroll('RightSettingsScroll')
        local left = frame('Frame', {
            Name = 'LeftColumn',
            Parent = leftScroll,
            Position = UDim2.fromOffset(1, 2),
            Size = UDim2.new(1, -4, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 4,
        })
        local right = frame('Frame', {
            Name = 'RightColumn',
            Parent = rightScroll,
            Position = UDim2.fromOffset(1, 2),
            Size = UDim2.new(1, -4, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 4,
        })
        local layouts = {
            frame('UIListLayout', { Parent = left, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
            frame('UIListLayout', { Parent = right, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
        }
        tab.TabFrame, tab.LeftSide, tab.RightSide, tab.Scroll = page, left, right, leftScroll
        tab.LeftScroll, tab.RightScroll = leftScroll, rightScroll
        local navButton, marker = makeNav(name, function()
            tab:ShowTab()
        end, tab.Sequence)
        tab.TabButton, tab.TextLabel, tab.Blocker = navButton, navButton:FindFirstChild('NavigationLabel'), marker
        function tab:Resize()
            if Library:DeferStartupLayout(self) then
                return
            end
            local function height(column)
                local total, count = 0, 0
                for _, child in ipairs(column.GetChildren(column) or {}) do
                    if child:IsA('GuiObject') and child.Visible then
                        total = total + child.Size.Y.Offset
                        count = count + 1
                    end
                end
                return total + math.max(0, count - 1) * 6
            end
            local lh, rh = height(left), height(right)
            local stacked = false
            left.Size, right.Size = UDim2.new(1, -4, 0, lh), UDim2.new(1, -4, 0, rh)
            if stacked then
                local both = lh > 0 and rh > 0
                leftScroll.Position, leftScroll.Size =
                    UDim2.fromOffset(0, 0), UDim2.new(1, 0, both and 0.5 or 1, both and -5 or 0)
                rightScroll.Position, rightScroll.Size =
                    UDim2.new(0, 0, both and 0.5 or 0, both and 5 or 0),
                    UDim2.new(1, 0, both and 0.5 or 1, both and -5 or 0)
            else
                local single = lh == 0 or rh == 0
                local fraction = self.ItemPage == 'skins' and 0.56 or 0.5
                leftScroll.Position, leftScroll.Size =
                    UDim2.fromOffset(0, 0), UDim2.new(single and 1 or fraction, single and 0 or -3, 1, 0)
                rightScroll.Position, rightScroll.Size =
                    UDim2.new(single and 0 or fraction, single and 0 or 3, 0, 0),
                    UDim2.new(single and 1 or 1 - fraction, single and 0 or -3, 1, 0)
            end
            leftScroll.Visible, rightScroll.Visible = lh > 0, rh > 0
            leftScroll.CanvasSize, rightScroll.CanvasSize = UDim2.fromOffset(0, lh + 6), UDim2.fromOffset(0, rh + 6)
        end
        for _, layout in ipairs(layouts) do
            layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                tab:Resize()
            end)
        end
        for _, column in ipairs({ leftScroll, rightScroll }) do
            column:GetPropertyChangedSignal('CanvasPosition'):Connect(function()
                if Library.PrunePopups then
                    Library:PrunePopups()
                end
            end)
        end
        function tab:ShowTab()
            Library:ClosePopups()
            window.HideCustomPanels()
            local changed = window.ActiveTab ~= self
            for _, other in pairs(window.Tabs) do
                if other ~= self then
                    other:HideTab()
                end
            end
            window.ActiveTab, window.LastTab = self, self
            page.Visible, marker.Visible = true, true
            Library:RefreshVisiblePlayerDropdowns()
            window:SelectNavigationPage(navButton)
            selectNav(navButton, true)
            window.FooterSetActive(nil)
            if window.RefreshTabLayout then
                window.RefreshTabLayout()
            end
            self:Resize()
            if changed then
                Library:AnimateTabPage(page, navButton)
            end
        end
        function tab:HideTab()
            if window.ActiveTab == self then
                window.ActiveTab = nil
            end
            page.Visible, marker.Visible = false, false
            sectionBar.Visible = false
            selectNav(navButton, false)
            Library:AnimateControl(navButton, { BackgroundTransparency = 1 })
        end
        function tab:SetLayoutOrder(order)
            navButton.LayoutOrder = order
        end
        local function group(name, parent, box)
            local section: { [string]: any } = {
                Name = name,
                RootTab = tab,
                ColorPickers = {},
                ChromaOn = false,
                ParentTabbox = box,
                Scroll = box and box.Scroll or (parent == left and leftScroll or rightScroll),
            }
            local internal = tostring(tab.Name):lower() == 'miscellaneous' and ({
                ['silent aim settings'] = true, ['aim assist settings'] = true, ['sticky aim settings'] = true,
                ['kill aura settings'] = true, ['gun settings'] = true, ['client compatibility'] = true,
            })[tostring(name):lower()]
            if internal and not Library.InternalSettingsHost then
                Library.InternalSettingsHost = frame('Frame', { Name = 'InternalSettings', Visible = false,
                    BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = ScreenGui })
            end
            local holder = frame('Frame', {
                Name = 'ClassicGroupbox',
                Parent = internal and Library.InternalSettingsHost or parent,
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundColor3 = Library.BackgroundColor,
                BorderColor3 = Library.OutlineColor,
                BorderSizePixel = 0,
                ZIndex = 4,
            }, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })
            holder.BackgroundColor3, holder.BackgroundTransparency, holder.BorderSizePixel = Library.MainColor, 0, 0
            Library:AddToRegistry(holder, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
            frame('UICorner', { Parent = holder, CornerRadius = UDim.new(0, 0) })
            frame('UIStroke', {
                Parent = holder,
                Color = Library.OutlineColor,
                Transparency = 0,
                Thickness = 1,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }, { Color = 'OutlineColor' })
            local rule = frame('Frame', {
                Name = 'SectionRule',
                Parent = holder,
                Position = UDim2.fromOffset(1, 0),
                Size = UDim2.new(1, -2, 0, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                ZIndex = 5,
            })
            rule.BackgroundColor3 = Library.AccentColor
            Library:AddToRegistry(rule, { BackgroundColor3 = 'AccentColor' })
            local naturalWidth = select(1, Library:GetTextBounds(tostring(name), Library.Font, 13))
            local sectionLabel =
                label(holder, tostring(name):lower(), UDim2.fromOffset(6, 3), UDim2.new(1, -12, 0, 16), Library.UIFontSize)
            sectionLabel.AnchorPoint, sectionLabel.TextXAlignment = Vector2.zero, Enum.TextXAlignment.Center
            sectionLabel.BackgroundTransparency = 1
            local chroma = button(holder, 'RGB', UDim2.fromOffset(28, 14), function()
                Library:SetGroupChroma(section, not section.ChromaOn)
                Library:AttemptSave()
            end)
            chroma.Position, chroma.Visible = UDim2.new(1, -34, 0, 3), false
            local container = frame('Frame', {
                Parent = holder,
                Position = UDim2.fromOffset(6, 21),
                Size = UDim2.new(1, -12, 0, 0),
                BackgroundTransparency = 1,
                ZIndex = 5,
            })
            local layout = frame('UIListLayout', { Parent = container, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, Library.RowGap) })
            section.Container, section.Holder, section.TextLabel = container, holder, sectionLabel
            section.ChromaBtn, section.ChromaBtnInner, section.ChromaBtnLabel = chroma, chroma, chroma
            setmetatable(section, BaseGroupbox)
            function section:Resize()
                if Library:DeferStartupLayout(self) then
                    return
                end
                sectionLabel.Size = UDim2.new(1, -12 - (chroma.Visible and 32 or 0) - (self.HeaderActionsWidth or 0), 0, math.max(16, Library.UIFontSize + 3))
                sectionLabel.TextSize = Library.UIFontSize
                naturalWidth = select(1, Library:GetTextBounds(tostring(name), Library.Font, sectionLabel.TextSize))
                Library:FitText(sectionLabel, sectionLabel.Size.X.Offset, 8)
                if self.SectionButton then
                    self.SectionButton.Size = UDim2.fromOffset(math.clamp(naturalWidth + 32, 100, 220), 30)
                    self.SectionButton.TextSize = 14
                    Library:FitText(self.SectionButton, self.SectionButton.Size.X.Offset, 8)
                end
                local headerHeight = math.max(21, Library.UIFontSize + 9)
                container.Position = UDim2.fromOffset(6, headerHeight)
                local height = Library:MeasureRows(container)
                container.Size, holder.Size = UDim2.new(1, -12, 0, height), UDim2.new(1, 0, 0, height + headerHeight + 5)
                if box then
                    box:Resize()
                else
                    tab:Resize()
                end
            end
            function section:Show()
                if box then
                    box:Select(self)
                else
                    holder.Visible = true
                    self:Resize()
                end
            end
            function section:Hide()
                holder.Visible = false
                if box then
                    box:Resize()
                else
                    tab:Resize()
                end
            end
            function section:SetChroma(value)
                Library:SetGroupChroma(self, value)
            end
            layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                section:Resize()
            end)
            tab.Sections[#tab.Sections + 1] = section
            local sectionButton = frame('TextButton', {
                Name = tostring(name),
                Parent = sectionBar,
                Text = tostring(name):lower(),
                Font = Library.Font,
                TextSize = 14,
                TextColor3 = Library.FontColor,
                BackgroundColor3 = Library.MainColor,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Size = UDim2.fromOffset(math.clamp(naturalWidth + 32, 100, 220), 30),
                LayoutOrder = #tab.Sections,
                ZIndex = 6,
            }, { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor' })
            sectionButton.Activated:Connect(function()
                tab:ShowTab()
                if box then
                    box:Select(section)
                end
                local scale = math.max(Library.UIScale or 1, 0.01)
                local sectionScroll = section.Scroll
                sectionScroll.CanvasPosition = Vector2.new(
                    0,
                    math.max(
                        0,
                        sectionScroll.CanvasPosition.Y
                            + (holder.AbsolutePosition.Y - sectionScroll.AbsolutePosition.Y) / scale
                            - 8
                    )
                )
                for _, other in ipairs(tab.Sections) do
                    local selected = other == section
                    other.SectionButton.BackgroundTransparency = selected and 0 or 1
                    other.SectionButton.TextColor3 = selected and Library.AccentColor or Library.FontColor
                    Library.RegistryMap[other.SectionButton].Properties.TextColor3 = selected and 'AccentColor'
                        or 'FontColor'
                end
            end)
            section.SectionButton = sectionButton
            holder:GetPropertyChangedSignal('LayoutOrder'):Connect(function()
                sectionButton.LayoutOrder = holder.LayoutOrder
            end)
            if #tab.Sections == 1 then
                sectionButton.BackgroundTransparency = 0
                sectionButton.TextColor3 = Library.AccentColor
                Library.RegistryMap[sectionButton].Properties.TextColor3 = 'AccentColor'
            end
            Library.Groupboxes[#Library.Groupboxes + 1] = section
            Library.CurrentGroupbox = section
            return section
        end
        function tab:AddGroupbox(info)
            local item = group(info.Name, info.Side == 2 and right or left)
            self.Groupboxes[info.Name] = item
            local lower = tostring(self.Name):lower()
            if (lower == 'ui settings' or lower == 'ui' or lower == 'settings') and not self.ClassicDefaults then
                self.ClassicDefaults = true
                item:AddDropdown('NotificationStyle', {
                    Text = 'notification style',
                    Values = { 'Default', 'white hat hacker', 'Gamesense', 'Gamesensical', 'Simple', 'Juju', 'Juju success', 'Juju alert', 'Juju error' },
                    Default = Library.NotificationStyle or 'Default',
                    Callback = function(value)
                        Library:SetNotificationStyle(value)
                    end,
                })
                item:AddDropdown('NotificationPosition', {
                    Text = 'notification position',
                    Values = { 'Bottom', 'Top', 'Bottom Left', 'Bottom Right', 'Top Left', 'Top Right' },
                    Default = Library.NotificationPosition or 'Bottom',
                    Callback = function(value)
                        Library:SetNotificationPosition(value)
                    end,
                })
                item:AddSlider('NotificationLimit', {
                    Text = 'max notifs',
                    Default = Library.NotificationLimit or 6,
                    Min = 1,
                    Max = 32,
                    Rounding = 0,
                    Callback = function(value)
                        Library:SetNotificationLimit(value)
                    end,
                })
                item:AddSlider('UIScale', {
                    Text = 'ui scale',
                    Default = 100,
                    Min = 75,
                    Max = 150,
                    Rounding = 0,
                    Suffix = '%',
                    Callback = function(value)
                        Library:SetUIScale(value / 100)
                    end,
                })
                item:AddToggle('ReducedMotion', {
                    Text = 'reduced motion',
                    Default = false,
                    Callback = function(value)
                        Library:SetReducedMotion(value)
                    end,
                })
            end
            item:Resize()
            return item
        end
        function tab:AddLeftGroupbox(name)
            return self:AddGroupbox({ Name = name, Side = 1 })
        end
        function tab:AddRightGroupbox(name)
            return self:AddGroupbox({ Name = name, Side = 2 })
        end
        function tab:AddTabbox(info)
            local root = self
            local box: { [string]: any } = {
                Tabs = {},
                RootTab = root,
                TabSequence = 0,
                Flat = true,
                Pages = {},
                PageOrder = {},
                Groups = {},
            }
            box.Holder, box.Container = info.Side == 2 and right or left, info.Side == 2 and right or left
            box.Scroll = info.Side == 2 and rightScroll or leftScroll
            if info.Contained then
                box.Holder = frame('Frame', {
                    Name = info.Name or 'tabbed category', Parent = box.Container,
                    BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
                    LayoutOrder = info.Order or 30,
                })
                box.Container = box.Holder
                frame('UIListLayout', { Parent = box.Container, SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 2) })
            end
            function box:Resize()
                if self.Header then
                    local count = math.max(1, #self.PageOrder)
                    local gap = 4
                    local width = self.Header.AbsoluteSize.X / math.max(Library.UIScale or 1, 0.01)
                    for _, pageName in ipairs(self.PageOrder) do
                        local button = self.Pages[pageName].Button
                        button.Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, 26)
                        button.TextSize = Library.UIFontSize
                        Library:FitText(button, math.max(1, (width - gap * (count - 1)) / count - 8), 8)
                    end
                    self.Header.CanvasSize = UDim2.fromOffset(0, 0)
                    self.Header.CanvasPosition = Vector2.zero
                end
                if info.Contained then
                    local height, count = 0, 0
                    for _, child in ipairs(box.Container:GetChildren()) do
                        if child:IsA('GuiObject') and child.Visible then
                            height += child.Size.Y.Offset
                            count += 1
                        end
                    end
                    box.Holder.Size = UDim2.new(1, 0, 0, height + math.max(0, count - 1) * 2)
                end
                root:Resize()
            end
            function box:EnsurePage(name)
                local existing = self.Pages[name]
                if existing then
                    return existing
                end
                local entry: { [string]: any } = { Name = name, Groups = {} }
                self.Pages[name] = entry
                self.PageOrder[#self.PageOrder + 1] = name
                local width = select(1, Library:GetTextBounds(name, Library.Font, Library.UIFontSize))
                local selector = frame('TextButton', {
                    Parent = self.Header,
                    Text = name,
                    Font = Library.Font,
                    TextSize = Library.UIFontSize,
                    TextColor3 = Library.FontColor,
                    BackgroundColor3 = Library.MainColor,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                    Size = UDim2.fromOffset(math.max(64, width + 20), 26),
                    LayoutOrder = #self.PageOrder,
                    ZIndex = 6,
                }, { TextColor3 = 'FontColor', BackgroundColor3 = 'MainColor' })
                entry.Button = selector
                selector.Activated:Connect(function()
                    self:Select(name)
                end)
                return entry
            end
            function box:SetTabbed(enabled, pages)
                assert(not next(self.Tabs), 'SetTabbed must be called before adding sections')
                self.Tabbed, self.Flat = enabled == true, enabled ~= true
                if not self.Tabbed then
                    return self
                end
                self.Header = frame('ScrollingFrame', {
                    Name = tostring(info.Name or 'sections') .. ' tabs',
                    Parent = self.Container,
                    Size = UDim2.new(1, 0, 0, 30),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ScrollBarThickness = 0,
                    ScrollBarImageColor3 = Library.OutlineColor,
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    ScrollingEnabled = false,
                    CanvasSize = UDim2.fromOffset(0, 0),
                    LayoutOrder = -100,
                    Active = true,
                    ZIndex = 5,
                }, { ScrollBarImageColor3 = 'OutlineColor' })
                self.HeaderLayout = frame('UIListLayout', {
                    Parent = self.Header,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 4),
                })
                self.HeaderLayout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                    self:Resize()
                end)
                self.Header:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() self:Resize() end)
                for _, name in ipairs(pages or {}) do
                    self:EnsurePage(name)
                end
                return self
            end
            function box:Select(selected)
                if not self.Tabbed then
                    self.ActiveTab = selected
                    if selected then
                        selected.Holder.Visible = true
                        selected:Resize()
                    end
                    return
                end
                local name = type(selected) == 'string' and selected or selected and selected.TabPage
                local entry = self.Pages[name]
                if not entry then
                    return
                end
                local changed = self.ActivePage ~= name
                if changed then
                    Library:ClosePopups()
                end
                self.ActivePage = name
                self.ActiveTab = entry.Groups[1]
                for _, pageName in ipairs(self.PageOrder) do
                    local pageEntry = self.Pages[pageName]
                    local visible = pageName == name
                    pageEntry.Button.BackgroundTransparency = visible and 0.1 or 1
                    pageEntry.Button.TextColor3 = visible and Library.AccentColor or Library.FontColor
                    Library.RegistryMap[pageEntry.Button].Properties.TextColor3 = visible and 'AccentColor'
                        or 'FontColor'
                    for _, item in ipairs(pageEntry.Groups) do
                        item.Holder.Visible = visible
                        item.SectionButton.Visible = visible
                    end
                end
                if changed then
                    Library:AnimateTabPage(root.TabFrame, entry.Button)
                end
                local scale = math.max(Library.UIScale or 1, 0.01)
                local x = (entry.Button.AbsolutePosition.X - self.Header.AbsolutePosition.X) / scale
                    + self.Header.CanvasPosition.X
                local width = entry.Button.AbsoluteSize.X / scale
                local visibleWidth = self.Header.AbsoluteSize.X / scale
                if x < self.Header.CanvasPosition.X then
                    self.Header.CanvasPosition = Vector2.new(math.max(0, x - 4), 0)
                elseif x + width > self.Header.CanvasPosition.X + visibleWidth then
                    self.Header.CanvasPosition = Vector2.new(math.max(0, x + width - visibleWidth + 4), 0)
                end
                self:Resize()
            end
            function box:AddPageGroup(pageName, name, side)
                assert(self.Tabbed, 'AddPageGroup requires selectable tabs')
                local entry = self:EnsurePage(pageName)
                local item = group(name or pageName, info.Contained and box.Container or ((side or info.Side) == 2 and right or left), self)
                item.TabPage = pageName
                entry.Groups[#entry.Groups + 1] = item
                self.Groups[#self.Groups + 1] = item
                root.Groupboxes[name or pageName] = item
                self:Select(self.ActivePage or pageName)
                item:Resize()
                return item
            end
            function box:AddTab(name, sectionName)
                self.TabSequence += 1
                local item
                if self.Tabbed then
                    item = self:AddPageGroup(name, sectionName or name)
                else
                    item = root:AddGroupbox({ Name = sectionName or name, Side = info.Side })
                    item.FlatSection = true
                end
                self.Tabs[name] = item
                self.ActiveTab = self.ActiveTab or item
                return item
            end
            root.Tabboxes[info.Name or ''] = box
            root.Boxes[#root.Boxes + 1] = box
            return box
        end
        function tab:AddLeftTabbox(name)
            return self:AddTabbox({ Name = name, Side = 1 })
        end
        function tab:AddRightTabbox(name)
            return self:AddTabbox({ Name = name, Side = 2 })
        end
        self.Tabs[name] = tab
        local lower = tostring(name):lower()
        if lower == 'ui settings' or lower == 'ui' then
            self.UITab = tab
        end
        if lower == 'protection' then
            self.ProtectionTab = tab
        end
        if not self.ActiveTab then
            tab:ShowTab()
        end
        if self.RefreshTabLayout then
            self.RefreshTabLayout()
        end
        return tab
    end

    function window:ConfigureItemWorkspace(tab, preview, skins, shop, loadout, avatar)
        local previous = loadout.RootTab
        loadout.Holder.Parent, loadout.RootTab, loadout.Scroll = tab.RightSide, tab, tab.RightScroll
        loadout.Holder:GetPropertyChangedSignal('Size'):Connect(function()
            tab:Resize()
        end)
        local avatars = avatar.Holder and { avatar } or avatar
        local pages = { skins = { preview, skins }, shop = { shop }, loadout = { loadout }, avatar = avatars }
        local all = { preview, skins, shop, loadout }
        for _, group in ipairs(avatars) do all[#all + 1] = group end
        local buttons = { skins = tab.TabButton }
        tab.TabButton.Text = 'skins'
        tab.TabButton.Name = 'skins'
        tab.ItemPage = 'skins'
        for index, entry in pairs(Library.ControlRegistry) do
            for name, groups in pairs(pages) do
                for _, group in ipairs(groups) do
                    if entry.Row and entry.Row:IsDescendantOf(group.Holder) then
                        entry.Tab, entry.ItemPage = tab, name
                        if name == 'avatar' then
                            entry.Category = 'visuals'
                        end
                        if entry.Group then
                            entry.Group.RootTab, entry.Group.Scroll = tab, group.Scroll
                        end
                    end
                end
            end
        end
        local originalShow = tab.ShowTab
        function tab:ShowTab()
            originalShow(self)
            window:SelectItemWorkspace('skins', true)
        end
        function window:SelectItemWorkspace(name, alreadyShown)
            if not pages[name] then
                return
            end
            tab.ItemPage = name
            if not alreadyShown then
                originalShow(tab)
            end
            for _, group in ipairs(all) do
                group.Holder.Visible = table.find(pages[name], group) ~= nil
            end
            if buttons[name] and window.ActiveTab == tab then
                self:SelectNavigationPage(buttons[name])
            end
            tab:Resize()
        end
        for i, name in ipairs({ 'shop', 'loadout', 'avatar' }) do
            buttons[name] = makeNav(name, function()
                window:SelectItemWorkspace(name)
            end, 20 + i)
        end
        self:SelectItemWorkspace('skins', true)
        if previous then
            previous:Resize()
        end
    end

    local lastWidth, lastScale, lastSidebar, lastHeight, lastStacked
    -- The game name takes whatever room the title leaves, then shrinks if it still doesn't fit.
    local function fitGameName()
        if Library.Unloaded or Library.Unloading or not notice.Parent then return end
        local titleWidth = math.min(select(1, Library:GetTextBounds(title.Text, title.Font, title.TextSize)), title.Size.X.Offset + outer.Size.X.Offset)
        local room = math.max(104, outer.Size.X.Offset - 134 - 8 - math.ceil(titleWidth) - 12)
        notice.Position, notice.Size = UDim2.new(1, -134 - room, 0, 0), UDim2.fromOffset(room, 20)
        notice.TextSize = Library.UIFontSize
        Library:FitText(notice, room, 8)
    end
    for _, object in ipairs({ notice, title }) do
        for _, property in ipairs({ 'Text', 'Font' }) do
            Library:GiveSignal(object:GetPropertyChangedSignal(property):Connect(fitGameName))
        end
    end
    local function fit()
        if Library.Unloaded or Library.Unloading or not outer.Parent or not searchOuter.Parent then return end
        local screen = ScreenGui.AbsoluteSize
        if screen.X < 100 or screen.Y < 100 then
            return
        end
        local scale = math.max(window.ScaleObject.Scale, 0.01)
        local preferred = window.PreferredSize or outer.Size
        local width = math.clamp(
            preferred.X.Offset,
            math.min(500, (screen.X - 16) / scale),
            math.max(1, (screen.X - 16) / scale)
        )
        local height = math.clamp(
            preferred.Y.Offset,
            math.min(420, (screen.Y - 16) / scale),
            math.max(1, (screen.Y - 16) / scale)
        )
        outer.Size = UDim2.fromOffset(width, height)
        if window.DockBottomRight and not window.UserMoved then
            outer.Position = window.DockTopRight and UDim2.new(1, -width * scale - 8, 0, 8)
                or UDim2.new(1, -width * scale - 8, 1, -height * scale - 8)
        else
            if config.Dock == 'left' and not window.UserMoved and typeof(config.Position) == 'UDim2' then
                outer.Position = config.Position
            end
            local x = outer.Position.X.Scale * screen.X + outer.Position.X.Offset
            local y = outer.Position.Y.Scale * screen.Y + outer.Position.Y.Offset
            outer.Position = UDim2.fromOffset(
                math.clamp(x, 8, math.max(8, screen.X - width * scale - 8)),
                math.clamp(y, 8, math.max(8, screen.Y - height * scale - 8))
            )
        end
        local showRail = width >= 900
            and window.ActiveTab ~= nil
            and tostring(window.ActiveTab.Name):lower() == 'items'
            and window.CustomPanel == nil
        rail.Visible, divider.Visible = showRail, showRail
        profileStatus.Visible = showRail
        local sidebar = width < 960 and 96 or 120
        rail.Size = UDim2.new(0, sidebar, 1, 0)
        divider.Position = UDim2.fromOffset(sidebar + 12, 0)
        local inset = showRail and sidebar + 24 or 0
        content.Position, content.Size = UDim2.fromOffset(inset, 4), UDim2.new(1, -inset, 1, -4)
        railTitle.Text = sidebar < 140 and 'WEAPONS' or 'PROFILES'
        local stackedFooter = false
        footer.Visible = false
        body.Position, body.Size = UDim2.fromOffset(8, 70), UDim2.new(1, -16, 1, -78)
        searchOuter.Visible, close.Visible, profileStatus.Visible = true, false, false
        searchOuter.Parent, searchOuter.Position, searchOuter.Size =
            outer, UDim2.new(1, -126, 0, 3), UDim2.fromOffset(100, 16)
        search.PlaceholderText, search.TextSize = 'Search...', Library.UIFontSize
        nav.Size = UDim2.new(1, -16, 0, 22)
        title.Position, title.Size = UDim2.fromOffset(8, 0), UDim2.new(1, -250, 1, 0)
        fitGameName()
        close.Position, close.Size = UDim2.new(1, -22, 0, 2), UDim2.fromOffset(16, 16)
        close.Visible = true
        local navButtons = {}
        for _, child in ipairs(nav:GetChildren()) do
            if child:IsA('TextButton') then
                navButtons[#navButtons + 1] = child
            end
        end
        local tabWidth = math.max(48, (width - 16 - math.max(0, #navButtons - 1) * 2) / math.max(1, #navButtons))
        for _, object in ipairs(navButtons) do
            object.Size = UDim2.fromOffset(tabWidth, 22)
        end
        updateCanvas(nav, navLayout)
        weaponList.CanvasSize = UDim2.fromOffset(0, weaponLayout.AbsoluteContentSize.Y / scale + 4)
        if
            width ~= lastWidth
            or height ~= lastHeight
            or scale ~= lastScale
            or inset ~= lastSidebar
            or stackedFooter ~= lastStacked
        then
            lastWidth, lastScale, lastSidebar, lastHeight, lastStacked = width, scale, inset, height, stackedFooter
            for _, group in ipairs(Library.Groupboxes) do
                if group.RootTab and group.Resize then
                    group:Resize()
                end
            end
            for row, reflow in pairs(Library.WorkspaceRows or {}) do
                if row.Parent then
                    reflow()
                end
            end
            for _, tab in pairs(window.Tabs) do
                tab:Resize()
            end
        end
    end
    window.RefreshTabLayout = fit
    local resizeButton = frame('TextButton', {
        Name = 'ClassicResize',
        Parent = outer,
        Text = '',
        Font = Library.Font,
        TextSize = 16,
        TextColor3 = Library.FontColor,
        TextTransparency = 0.5,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -20, 1, -20),
        AutoButtonColor = false,
        ZIndex = 20,
    }, { TextColor3 = 'FontColor' })
    for index = 1, 2 do
        frame('Frame', {
            Parent = resizeButton,
            Position = UDim2.fromOffset(6 + index * 3, 12),
            Size = UDim2.fromOffset(8 - index * 2, 1),
            Rotation = -45,
            BorderSizePixel = 0,
            BackgroundColor3 = Library.OutlineColor,
            ZIndex = 21,
        }, { BackgroundColor3 = 'OutlineColor' })
    end
    self:BindWindowMovement(window, header, resizeButton, fit)
    window.OnMoved = function(Position)
        config.Position = Position
    end
    function Library:GetWindowPosition()
        return outer.Position
    end
    function Library:SetWindowPosition(Position)
        if typeof(Position) ~= 'UDim2' or not outer.Parent then
            return
        end
        local screen = ScreenGui.AbsoluteSize
        local scale = math.max(window.ScaleObject.Scale, 0.01)
        local x = Position.X.Scale * screen.X + Position.X.Offset
        local y = Position.Y.Scale * screen.Y + Position.Y.Offset
        config.Position = UDim2.fromOffset(
            math.clamp(x, 8, math.max(8, screen.X - outer.Size.X.Offset * scale - 8)),
            math.clamp(y, 8, math.max(8, screen.Y - outer.Size.Y.Offset * scale - 8))
        )
        window.UserMoved = false
        fit()
    end
    Library:GiveSignal(ScreenGui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
        window:StopMovement()
        window.UserMoved = false
        fit()
    end))
    Library:GiveSignal(window.ScaleObject:GetPropertyChangedSignal('Scale'):Connect(fit))
    local modal = frame('TextButton', {
        Parent = ScreenGui,
        BackgroundTransparency = 1,
        Text = '',
        Size = UDim2.fromOffset(0, 0),
        Modal = false,
        Visible = true,
    })
    local toggled = false
    function Library:Toggle()
        if self.Unloaded or self.ConfirmBlocker then
            return
        end
        self:HideTooltip()
        toggled = not toggled
        if not toggled then
            self:StopSliderDrag(true)
        end
        self.MainVisible, modal.Modal = toggled, toggled
        window:StopMovement()
        self:ClosePopups()
        window.FooterSetActive(nil)
        self:RefreshCustomCursor()
        if toggled then
            if not window.CustomPanel and not window.ActiveTab and window.LastTab then
                window.LastTab:ShowTab()
            end
            fit()
            if window.OpenTween then window.OpenTween:Cancel() end
            outer.GroupTransparency, outer.Visible = 0, true
            if not self.ReducedMotion then
                local position = outer.Position
                outer.Position, outer.GroupTransparency = position + UDim2.fromOffset(0, -6), 0.25
                window.OpenTween = TweenService:Create(outer, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Position = position, GroupTransparency = 0,
                })
                window.OpenTween:Play()
            end
            self:RefreshVisiblePlayerDropdowns()
        else
            if window.OpenTween then window.OpenTween:Cancel(); window.OpenTween = nil end
            outer.GroupTransparency, outer.Visible = 0, false
        end
        self:SetPlayerInspectorMenuVisible(toggled)
    end
    Library:GiveSignal(InputService.InputBegan:Connect(function(input, processed)
        if Library.ConfirmBlocker then return end
        if input.KeyCode == Enum.KeyCode.Escape and search:IsFocused() then
            search.Text = ''
            search:ReleaseFocus()
            results.Visible = false
            return
        end
        if processed or InputService:GetFocusedTextBox() then
            return
        end
        local key = Library.ToggleKeybind
        if type(key) == 'table' and key.Type == 'KeyPicker' then
            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == key.Value then
                Library:Toggle()
            end
        elseif input.KeyCode == Enum.KeyCode.RightControl or input.KeyCode == Enum.KeyCode.RightShift then
            Library:Toggle()
        end
    end))
    fit()
    if config.AutoShow and not self.Unloaded then
        self:Toggle(true)
    end
    return window
end

local PlayerChangePending = false
local function OnPlayerChange()
    if PlayerChangePending or Library.Unloaded then
        return
    end
    PlayerChangePending = true
    task.delay(0.1, function()
        PlayerChangePending = false
        if Library.Unloaded then
            return
        end
        local PlayerList = GetPlayersString()
        for control in pairs(Library.PlayerDropdowns or {}) do
            control:SetValues(PlayerList)
        end
        Library:RefreshVisiblePlayerDropdowns()
    end)
end

Library:GiveSignal(Players.PlayerAdded:Connect(function(player)
    Library.PlayerJoinTimes[player], Library.PlayerJoinTimes[player.UserId] = tick(), tick()
    OnPlayerChange()
end))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

task.defer(function()
    if not Library.Unloaded and Library.UIFontName == 'JetBrains Mono Nerd' then
        Library:LoadNerdFont()
    end
end)
getgenv().Library = Library
return Library

