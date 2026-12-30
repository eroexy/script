-- Services 
local Tween = game:GetService("TweenService")
local Players = game:GetService("Players")
local InputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local Rs = game:GetService("RunService")
local TextService = game:GetService("TextService")
local HTTP = game:GetService("HttpService")

local Player = Players.LocalPlayer

local Kortonic = {}
local Connection = {}
local Do = {}
Kortonic.OnClosed = nil :: (() -> ())?

Kortonic.Config = {
    Folder = "Kortonic",
    File = "__KortonicSaveFile",
    AutoSave = true,
    Loading = true,
    SaveDelay = 0,
}

Kortonic.Toggles = {}
Kortonic.Dropdowns = {}
Kortonic.Inputs = {}
Kortonic.Keybinds = {}
Kortonic.Sliders = {}
Kortonic.ColorPickers = {}

local Accent = Color3.fromRGB(36, 96, 200)

local OnlineFetchIcons, OnlineIcons = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/notpoiu/Molto/refs/heads/main/source.lua"))()
end)

if OnlineFetchIcons and OnlineIcons then
    OnlineIcons.SetProvider("lucide")
end

local Active = {}
Do.Tween = function(instance, properties, duration)
	if Active[instance] then
		Active[instance]:Cancel()
	end

	local tween = Tween:Create(
		instance,
		TweenInfo.new(duration or 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		properties
	)

	Active[instance] = tween
	tween.Completed:Once(function()
		if Active[instance] == tween then
			Active[instance] = nil
		end
	end)

	tween:Play()
	return tween
end

Do.Hover = function(instance, stroke)
    table.insert(Connection,instance.MouseEnter:Connect(function()
        Do.Tween(stroke, { Transparency = 0 }, 0.5)
    end))

    table.insert(Connection, instance.MouseLeave:Connect(function()
        Do.Tween(stroke, { Transparency = 1 }, 0.5)
    end))
end

Do.HoverFill = function(instance, color, transparency)
    instance.BackgroundColor3 = color

    table.insert(Connection, instance.MouseEnter:Connect(function()
        Do.Tween(instance, { BackgroundTransparency = transparency or 0.85 }, 0.25)
    end))

    table.insert(Connection, instance.MouseLeave:Connect(function()
        Do.Tween(instance, { BackgroundTransparency = 1 }, 0.25)
    end))
end

Do.Drag = function(obj, dragArea, slow)
	local dragging = false
	local dragStart, startPos
	local tween

	dragArea = dragArea or obj
	dragArea.Active = true

	table.insert(Connection, dragArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = obj.Position
		end
	end))

	table.insert(Connection, InputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	table.insert(Connection, InputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)

			if slow then
				if tween then
					tween:Cancel()
				end

				tween = Tween:Create(obj, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = position})
				tween:Play()
			else
				obj.Position = position
			end
		end
	end))
end

Do.ApplyIcon = function(ImageLabel, Icon)
    ImageLabel.ImageRectSize = Vector2.zero
    ImageLabel.ImageRectOffset = Vector2.zero

    if type(Icon) == "table" then
        local Img = Icon.Image or Icon[1]

        if type(Img) == "number" or (type(Img) == "string" and Img:match("^%d+$")) then
            Img = "rbxassetid://" .. tostring(Img)
        end

        ImageLabel.Image = Img or ""
        ImageLabel.ImageRectOffset = Icon.Offset or Vector2.zero
        ImageLabel.ImageRectSize = Icon.Size or Vector2.zero
        return
    end

    if type(Icon) == "number" or (type(Icon) == "string" and Icon:match("^%d+$")) then
        ImageLabel.Image = "rbxassetid://" .. tostring(Icon)
        return
    end

    if type(Icon) ~= "string" or Icon == "" then
        ImageLabel.Image = ""
        return
    end

    if Icon:find("rbx", 1, true) or Icon:find("http", 1, true) then
        ImageLabel.Image = Icon
        return
    end

    if OnlineFetchIcons and OnlineIcons then
        local Ok, Asset = pcall(OnlineIcons.GetAsset, Icon)

        if Ok and Asset then
            ImageLabel.Image = Asset.Url
            ImageLabel.ImageRectSize = Asset.ImageRectSize
            ImageLabel.ImageRectOffset = Asset.ImageRectOffset
            return
        end
    end

    ImageLabel.Image = Icon
end

local KeybindRegistry = {}

Do.FindConflicts = function(KeyName, Self)
    local Found = {}

    if KeyName == "None" then return Found end

    for _, Entry in ipairs(KeybindRegistry) do
        if Entry ~= Self and Entry.GetKey() == KeyName then
            table.insert(Found, Entry)
        end
    end

    return Found
end

local SaveQueued = false

function Kortonic:GetPath()
    return self.Config.Folder .. "/" .. self.Config.File .. ".json"
end

function Kortonic:SaveConfig()
    if not (writefile and makefolder and isfolder) then return false end

    local Data = { Toggles = {}, Dropdowns = {}, Sliders = {}, Inputs = {}, Keybinds = {}, ColorPickers = {} }

    for Name, Toggle in pairs(self.Toggles) do
        Data.Toggles[Name] = Toggle:GetValue()
    end

	for Name, Bind in pairs(self.Keybinds) do
	    Data.Keybinds[Name] = { Key = Bind.Value, Mode = Bind.Mode }
	end

    for Name, Dropdown in pairs(self.Dropdowns) do
        if not Dropdown.IsPlayer then
            Data.Dropdowns[Name] = Dropdown:GetActiveValues()
        end
    end

    for Name, Slider in pairs(self.Sliders) do
        Data.Sliders[Name] = Slider.Value
    end

    for Name, Input in pairs(self.Inputs) do
        Data.Inputs[Name] = Input.Value
    end

	for Name, Picker in pairs(self.ColorPickers) do
	    Data.ColorPickers[Name] = {
	        Color = Picker:GetValue():ToHex()
	    }
	end

    if not isfolder(self.Config.Folder) then
        makefolder(self.Config.Folder)
    end

    writefile(self:GetPath(), HTTP:JSONEncode(Data))
    return true
end

function Kortonic:LoadConfig()
    local Config = self.Config
    Config.Loading = true

    if not (readfile and isfile and isfile(self:GetPath())) then
        Config.Loading = false
        return false
    end

    local Ok, Data = pcall(function()
        return HTTP:JSONDecode(readfile(self:GetPath()))
    end)

    if not Ok or type(Data) ~= "table" then
        Config.Loading = false
        return false
    end

    for Name, Value in pairs(Data.Toggles or {}) do
        local Toggle = self.Toggles[Name]
        if Toggle then Toggle:SetValue(Value) end
    end

    for Name, Bind in pairs(Data.Keybinds or {}) do
	    local Keybind = self.Keybinds[Name]
	    if Keybind and type(Bind) == "table" then
	        Keybind:SetValue(Bind.Key)
	        Keybind:SetMode(Bind.Mode)
	    end
	end

    for Name, Value in pairs(Data.Dropdowns or {}) do
        local Dropdown = self.Dropdowns[Name]
        if Dropdown then
            if type(Dropdown.Value) == "table" then
                Dropdown:SetValue(Value)
            else
                Dropdown:SetValue(Value[1])
            end
        end
    end

    for Name, Value in pairs(Data.Sliders or {}) do
        local Slider = self.Sliders[Name]
        if Slider then Slider:SetValue(Value) end
    end

    for Name, Value in pairs(Data.Inputs or {}) do
        local Input = self.Inputs[Name]
        if Input then Input:SetValue(Value) end
    end

    for Name, Value in pairs(Data.ColorPickers or {}) do
        local Picker = self.ColorPickers[Name]
        if Picker and type(Value) == "table" then
            local HexOk, Color = pcall(Color3.fromHex, tostring(Value.Color))
            if HexOk then Picker:SetValue(Color, Value.Transparency) end
        end
    end

    Config.Loading = false
    return true
end

function Kortonic:Initialize()
    local Success, Result = pcall(self.LoadConfig, self)

    self.Config.Loading = false

    if not Success then
        warn("[Kortonic] Load error:", Result)
        return
    end

    if not Result then
        print("[Kortonic] No existing config found, creating one")
        self:QueueSave()
    else
        print("[Kortonic] Loaded:", self:GetPath())
    end
end

function Kortonic:QueueSave()
    local Config = self.Config

    if Config.Loading or not Config.AutoSave then
        return
    end

    local function Save()
        local Success, Result = pcall(self.SaveConfig, self)

        if not Success then
            warn("[Kortonic] Save error:", Result)
        elseif not Result then
            warn("[Kortonic] Filesystem functions unavailable")
        else
            print("[Kortonic] Saved:", self:GetPath())
        end
    end

    local Delay = Config.SaveDelay or 0

    if Delay <= 0 then
        Save()
        return
    end

    if Config.SaveQueued then
        return
    end

    Config.SaveQueued = true

    task.delay(Delay, function()
        Config.SaveQueued = false
        Save()
    end)
end

local SavedCache

function Kortonic:GetSaved()
    if SavedCache ~= nil then return SavedCache or nil end

    SavedCache = false

    if readfile and isfile and isfile(self:GetPath()) then
        local Ok, Data = pcall(function()
            return HTTP:JSONDecode(readfile(self:GetPath()))
        end)

        if Ok and type(Data) == "table" then
            SavedCache = Data
        end
    end

    return SavedCache or nil
end

function Kortonic:CreateWindow(Info)
    -- Screen GUI inide CoreGUI

    local SG = Instance.new("ScreenGui", game.CoreGui)
    SG.Name = "Kortonic"
    SG.IgnoreGuiInset = true
    SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SG.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
    SG.DisplayOrder = 999999

    local Window = {}

    local ActiveDialog

    local function ShowDialog(Info)
        Info = Info or {}

        if ActiveDialog then
            ActiveDialog:Close(true)
        end

        local Dialog = {}
        local Closing = false
        local Conns = {}

        local Overlay = Instance.new("TextButton")
        Overlay.AutoButtonColor = false
        Overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        Overlay.BackgroundTransparency = 1
        Overlay.BorderSizePixel = 0
        Overlay.Size = UDim2.fromScale(1, 1)
        Overlay.Text = ""
        Overlay.ZIndex = 200
        Overlay.Parent = SG

        local Panel = Instance.new("CanvasGroup")
        Panel.Active = true
        Panel.AnchorPoint = Vector2.new(0.5, 0.5)
        Panel.AutomaticSize = Enum.AutomaticSize.Y
        Panel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        Panel.BorderSizePixel = 0
        Panel.GroupTransparency = 1
        Panel.Position = UDim2.fromScale(0.5, 0.5)
        Panel.Size = UDim2.fromOffset(Info.Width or 460, 0)
        Panel.Parent = Overlay

        local PanelScale = Instance.new("UIScale")
        PanelScale.Scale = 0.8
        PanelScale.Parent = Panel

        local PanelCorner = Instance.new("UICorner")
        PanelCorner.CornerRadius = UDim.new(0, 12)
        PanelCorner.Parent = Panel

        local PanelStroke = Instance.new("UIStroke")
        PanelStroke.Color = Color3.fromRGB(50, 50, 50)
        PanelStroke.Transparency = 1
        PanelStroke.Parent = Panel

        local PanelPadding = Instance.new("UIPadding")
        PanelPadding.PaddingTop = UDim.new(0, 20)
        PanelPadding.PaddingBottom = UDim.new(0, 18)
        PanelPadding.PaddingLeft = UDim.new(0, 22)
        PanelPadding.PaddingRight = UDim.new(0, 22)
        PanelPadding.Parent = Panel

        local PanelLayout = Instance.new("UIListLayout")
        PanelLayout.SortOrder = Enum.SortOrder.LayoutOrder
        PanelLayout.Padding = UDim.new(0, 10)
        PanelLayout.Parent = Panel

        local TitleLabel = Instance.new("TextLabel")
        TitleLabel.BackgroundTransparency = 1
        TitleLabel.BorderSizePixel = 0
        TitleLabel.LayoutOrder = 1
        TitleLabel.Size = UDim2.new(1, 0, 0, 26)
        TitleLabel.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
        TitleLabel.Text = Info.Title or "Dialog"
        TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        TitleLabel.TextSize = 24
        TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
        TitleLabel.RichText = true
        TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
        TitleLabel.Parent = Panel

        local DescriptionLabel = Instance.new("TextLabel")
        DescriptionLabel.AutomaticSize = Enum.AutomaticSize.Y
        DescriptionLabel.BackgroundTransparency = 1
        DescriptionLabel.BorderSizePixel = 0
        DescriptionLabel.LayoutOrder = 2
        DescriptionLabel.Size = UDim2.new(1, 0, 0, 0)
        DescriptionLabel.FontFace = Font.fromEnum(Enum.Font.SourceSans)
        DescriptionLabel.Text = Info.Description or ""
        DescriptionLabel.TextColor3 = Color3.fromRGB(190, 190, 190)
        DescriptionLabel.TextSize = 18
        DescriptionLabel.TextWrapped = true
        DescriptionLabel.RichText = true
        DescriptionLabel.TextXAlignment = Enum.TextXAlignment.Left
        DescriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
        DescriptionLabel.Visible = (Info.Description or "") ~= ""
        DescriptionLabel.Parent = Panel

        local DividerLine = Instance.new("Frame")
        DividerLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        DividerLine.BorderSizePixel = 0
        DividerLine.LayoutOrder = 3
        DividerLine.Size = UDim2.new(1, 0, 0, 1)
        DividerLine.Parent = Panel

        local ButtonRow = Instance.new("Frame")
        ButtonRow.BackgroundTransparency = 1
        ButtonRow.BorderSizePixel = 0
        ButtonRow.LayoutOrder = 4
        ButtonRow.Size = UDim2.new(1, 0, 0, 36)
        ButtonRow.Parent = Panel

        local ButtonLayout = Instance.new("UIListLayout")
        ButtonLayout.FillDirection = Enum.FillDirection.Horizontal
        ButtonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        ButtonLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        ButtonLayout.SortOrder = Enum.SortOrder.LayoutOrder
        ButtonLayout.Padding = UDim.new(0, 8)
        ButtonLayout.Parent = ButtonRow

        function Dialog:Close(Instant)
            if Closing then return end
            Closing = true

            if ActiveDialog == Dialog then
                ActiveDialog = nil
            end

            for _, Conn in ipairs(Conns) do
                Conn:Disconnect()
            end

            if Instant then
                Overlay:Destroy()
                return
            end

            Do.Tween(Overlay, { BackgroundTransparency = 1 }, 0.35)
            Do.Tween(PanelStroke, { Transparency = 1 }, 0.35)
            Do.Tween(PanelScale, { Scale = 0.8 }, 0.35)
            Do.Tween(Panel, { GroupTransparency = 1 }, 0.35).Completed:Once(function()
                Overlay:Destroy()
            end)
        end

        local function Dismiss()
            if Closing then return end
            Dialog:Close()

            if Info.OnDismiss then
                task.spawn(Info.OnDismiss)
            end
        end

        local Buttons = Info.Buttons or { { Text = "OK", Primary = true } }

        for Index, Data in ipairs(Buttons) do
            local Primary = Data.Primary == true

            local Btn = Instance.new("TextButton")
            Btn.AutoButtonColor = false
            Btn.AutomaticSize = Enum.AutomaticSize.X
            Btn.BackgroundColor3 = Primary and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 150)
            Btn.BackgroundTransparency = Primary and 0 or 1
            Btn.BorderSizePixel = 0
            Btn.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
            Btn.LayoutOrder = Index
            Btn.Size = UDim2.fromOffset(0, 28)
            Btn.Text = Data.Text or "Button"
            Btn.TextColor3 = Primary and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(255, 255, 255)
            Btn.TextSize = 15
            Btn.Parent = ButtonRow

            local BtnPadding = Instance.new("UIPadding")
            BtnPadding.PaddingLeft = UDim.new(0, 14)
            BtnPadding.PaddingRight = UDim.new(0, 14)
            BtnPadding.Parent = Btn

            local BtnCorner = Instance.new("UICorner")
            BtnCorner.CornerRadius = UDim.new(0, 4)
            BtnCorner.Parent = Btn

            local BtnStroke = Instance.new("UIStroke")
            BtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            BtnStroke.Color = Color3.fromRGB(50, 50, 50)
            BtnStroke.Parent = Btn

            table.insert(Conns, Btn.MouseEnter:Connect(function()
                if Primary then
                    Do.Tween(Btn, { BackgroundColor3 = Color3.fromRGB(225, 225, 225) }, 0.25)
                else
                    Do.Tween(Btn, { BackgroundTransparency = 0.85 }, 0.25)
                end
            end))

            table.insert(Conns, Btn.MouseLeave:Connect(function()
                if Primary then
                    Do.Tween(Btn, { BackgroundColor3 = Color3.fromRGB(255, 255, 255) }, 0.25)
                else
                    Do.Tween(Btn, { BackgroundTransparency = 1 }, 0.25)
                end
            end))

            table.insert(Conns, Btn.Activated:Connect(function()
                if Closing then return end
                Dialog:Close()

                if Data.Callback then
                    task.spawn(Data.Callback)
                end
            end))
        end

        if Info.OutsideClickDismiss then
            table.insert(Conns, Overlay.Activated:Connect(Dismiss))
        end

        table.insert(Conns, InputService.InputBegan:Connect(function(Input)
            if Input.KeyCode == Enum.KeyCode.Escape then
                Dismiss()
            end
        end))

        Do.Tween(Overlay, { BackgroundTransparency = 0.5 }, 0.3)
        Do.Tween(PanelStroke, { Transparency = 0 }, 0.4)
        Do.Tween(PanelScale, { Scale = 1 }, 0.4)
        Do.Tween(Panel, { GroupTransparency = 0 }, 0.3)

        ActiveDialog = Dialog
        return Dialog
    end

    function Window:Dialog(Info)
        return ShowDialog(Info)
    end

    -- Window
    local WindowFrame = Instance.new("Frame")
    WindowFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    WindowFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    WindowFrame.BackgroundTransparency = Info.WindowTransparency or 0.15
    WindowFrame.Position = UDim2.fromScale(0.5, 0.5)
    WindowFrame.Size = Info.WindowSize or UDim2.fromOffset(650, 450)
    WindowFrame.Parent = SG
    WindowFrame.Active = true

	if Info.Footer and Info.Footer ~= "" then
	    local FooterDividerLine = Instance.new("Frame")
	    FooterDividerLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	    FooterDividerLine.BorderSizePixel = 0
	    FooterDividerLine.AnchorPoint = Vector2.new(0.5, 0.5)
	    FooterDividerLine.Position = UDim2.new(0.5, 0, 1, -19)
	    FooterDividerLine.Size = UDim2.new(1, 0, 0, 1)
	    FooterDividerLine.Parent = WindowFrame
	
	    local FooterText = Instance.new("TextLabel")
	    FooterText.AutomaticSize = Enum.AutomaticSize.X
	    FooterText.BackgroundTransparency = 1
	    FooterText.BorderSizePixel = 0
	    FooterText.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
	    FooterText.RichText = true
	    FooterText.AnchorPoint = Vector2.new(0.5, 0)
	    FooterText.Position = UDim2.new(0.5, 0, 1, -19)
	    FooterText.Size = UDim2.fromOffset(0, 18)
	    FooterText.Text = Info.Footer
	    FooterText.TextColor3 = Color3.fromRGB(255, 255, 255)
	    FooterText.TextSize = 14
	    FooterText.Parent = WindowFrame
	end

    local Unlock = Instance.new("TextButton")
    Unlock.BackgroundTransparency = 1
    Unlock.Size = UDim2.fromOffset(0, 0)
    Unlock.Text = ""
    Unlock.Modal = false
    Unlock.Parent = SG

	if Info.CustomCursor then
	    local Cursor = Instance.new("ImageLabel")
	    Cursor.AnchorPoint = Vector2.new(0.5, 0.5)
	    Cursor.BackgroundTransparency = 1
	    Cursor.Size = UDim2.fromOffset(18, 18)
	    Cursor.ImageColor3 = Color3.fromRGB(215, 215, 215)
	    Cursor.Visible = false
	    Cursor.ZIndex = 1000
	    Cursor.Parent = SG
	
	    Do.ApplyIcon(Cursor, "plus")
	
	    local CursorWasActive = false
	
	    local function ApplyCursor()
	        local Show = WindowFrame.Visible
	
	        Unlock.Modal = Show
	        Cursor.Visible = Show
	
	        if Show then
	            CursorWasActive = true
	            InputService.MouseIconEnabled = false
	        elseif CursorWasActive then
	            CursorWasActive = false
	            InputService.MouseIconEnabled = false
	        end
	    end
	
	    table.insert(Connection, WindowFrame:GetPropertyChangedSignal("Visible"):Connect(ApplyCursor))
	
	    table.insert(Connection, Rs.RenderStepped:Connect(function()
	        if not WindowFrame.Visible then return end
	
	        InputService.MouseIconEnabled = false
	
	        local Pos = InputService:GetMouseLocation()
	        Cursor.Position = UDim2.fromOffset(Pos.X, Pos.Y)
	    end))
	end

    table.insert(Connection, InputService.InputBegan:Connect(function(i, Game)
        if Game then return end
        if i.KeyCode == Info.ToggleKey then
            WindowFrame.Visible = not WindowFrame.Visible
        end
    end))

    local WindowCorner = Instance.new("UICorner")
    WindowCorner.CornerRadius = UDim.new(0, 12)
    WindowCorner.Parent = WindowFrame

    local WindowOutline = Instance.new("UIStroke")
    WindowOutline.Color = Color3.fromRGB(50, 50, 50)
    WindowOutline.Parent = WindowFrame

    local SearchEnabled = Info.Search == true
    local SearchEntries = {}
    local RegisterSearch = function() end
    local SidebarWidth = 50

    local Topbar = Instance.new("Frame")
    Topbar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    Topbar.BackgroundTransparency = 1
    Topbar.BorderSizePixel = 0
    Topbar.Size = UDim2.new(1, 0, 0, 50)
    Topbar.Parent = WindowFrame

    Do.Drag(WindowFrame, Topbar, false)

    local TopbarCorner = Instance.new("UICorner")
    TopbarCorner.CornerRadius = UDim.new(0, 12)
    TopbarCorner.BottomRightRadius = UDim.new(0, 0)
    TopbarCorner.BottomLeftRadius = UDim.new(0, 0)
    TopbarCorner.Parent = Topbar

    local TopbarLine = Instance.new("Frame")
    TopbarLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    TopbarLine.BorderSizePixel = 0
    TopbarLine.Position = UDim2.fromOffset(0, 50)
    TopbarLine.Size = UDim2.new(1, 0, 0, 1)
    TopbarLine.ZIndex = 2
    TopbarLine.Parent = WindowFrame

    local TopbarAccent = Instance.new("Frame")
    TopbarAccent.BackgroundColor3 = Accent
    TopbarAccent.BorderSizePixel = 0
    TopbarAccent.Position = UDim2.fromOffset(0, 50)
    TopbarAccent.Size = UDim2.new(1, 0, 0, 1)
    TopbarAccent.ZIndex = 3
    TopbarAccent.Parent = WindowFrame

    local TopbarAccentFade = Instance.new("UIGradient")
    TopbarAccentFade.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.15, 0),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(0.85, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    TopbarAccentFade.Parent = TopbarAccent

    local SidebarDivider = Instance.new("Frame")
    SidebarDivider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    SidebarDivider.BorderSizePixel = 0
    SidebarDivider.Position = UDim2.fromOffset(SidebarWidth, 40)
    SidebarDivider.Size = UDim2.new(0, 1, 1, -60)
    SidebarDivider.ZIndex = 2
    SidebarDivider.Parent = WindowFrame

    local TopbarLayout = Instance.new("UIListLayout")
    TopbarLayout.FillDirection = Enum.FillDirection.Horizontal
    TopbarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    TopbarLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TopbarLayout.Padding = UDim.new(0, 5)
    TopbarLayout.Parent = Topbar

    local Content1 = Instance.new("Frame")
    Content1.BackgroundTransparency = 1
    Content1.BorderSizePixel = 0
    Content1.LayoutOrder = 1
    Content1.Size = UDim2.new(1, SearchEnabled and -400 or -110, 1, 0)
    Content1.Parent = Topbar

    local Content1Layout = Instance.new("UIListLayout")
    Content1Layout.FillDirection = Enum.FillDirection.Horizontal
    Content1Layout.VerticalAlignment = Enum.VerticalAlignment.Center
    Content1Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Content1Layout.Padding = UDim.new(0, 10)
    Content1Layout.Parent = Content1

    local Content1Padding = Instance.new("UIPadding")
    Content1Padding.PaddingLeft = UDim.new(0, 12)
    Content1Padding.Parent = Content1

    local Icon = Instance.new("ImageLabel")
    Icon.BackgroundTransparency = 1
    Icon.BorderSizePixel = 0
    Icon.LayoutOrder = 1
    Icon.Size = UDim2.fromOffset(28, 28)
    Icon.Parent = Content1

    local hubIcon = Info.HubIcon

    if hubIcon then
        Do.ApplyIcon(Icon, hubIcon)
    else
        Icon:Destroy()
    end

	local WindowTitle = Info.Title

    local HeaderDivider = Instance.new("Frame")
    HeaderDivider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    HeaderDivider.BorderSizePixel = 0
    HeaderDivider.LayoutOrder = 2
    HeaderDivider.Size = UDim2.fromOffset(1, 51)
    HeaderDivider.Visible = hubIcon ~= nil
    HeaderDivider.Parent = Content1

    local HeaderText = Instance.new("Frame")
    HeaderText.AutomaticSize = Enum.AutomaticSize.X
    HeaderText.BackgroundTransparency = 1
    HeaderText.BorderSizePixel = 0
    HeaderText.LayoutOrder = 3
    HeaderText.Size = UDim2.new(0, 0, 1, 0)
    HeaderText.Parent = Content1

    local HeaderLayout = Instance.new("UIListLayout")
    HeaderLayout.SortOrder = Enum.SortOrder.LayoutOrder
    HeaderLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    HeaderLayout.Padding = UDim.new(0, 0)
    HeaderLayout.Parent = HeaderText

    local HeaderTitle = Instance.new("TextLabel")
    HeaderTitle.AutomaticSize = Enum.AutomaticSize.X
    HeaderTitle.BackgroundTransparency = 1
    HeaderTitle.BorderSizePixel = 0
    HeaderTitle.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
    HeaderTitle.LayoutOrder = 1
    HeaderTitle.RichText = true
    HeaderTitle.Size = UDim2.fromOffset(0, 18)
    HeaderTitle.Text = Info.Title or ""
    HeaderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    HeaderTitle.TextSize = 17
    HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
    HeaderTitle.Parent = HeaderText

    local HeaderDesc = Instance.new("TextLabel")
    HeaderDesc.AutomaticSize = Enum.AutomaticSize.X
    HeaderDesc.BackgroundTransparency = 1
    HeaderDesc.BorderSizePixel = 0
    HeaderDesc.FontFace = Font.fromEnum(Enum.Font.SourceSans)
    HeaderDesc.LayoutOrder = 2
    HeaderDesc.RichText = true
    HeaderDesc.Size = UDim2.fromOffset(0, 15)
    HeaderDesc.Text = ""
    HeaderDesc.TextColor3 = Color3.fromRGB(140, 140, 140)
    HeaderDesc.TextSize = 14
    HeaderDesc.TextXAlignment = Enum.TextXAlignment.Left
    HeaderDesc.Visible = false
    HeaderDesc.Parent = HeaderText

    local function SetHeader(Name, Desc)
        HeaderTitle.Text = Name or WindowTitle or ""
        HeaderDesc.Text = Desc or ""
        HeaderDesc.Visible = Desc ~= nil and Desc ~= ""

        HeaderTitle.TextTransparency = 1
        HeaderDesc.TextTransparency = 1
        Do.Tween(HeaderTitle, { TextTransparency = 0 }, 0.35)
        Do.Tween(HeaderDesc, { TextTransparency = 0 }, 0.35)
    end

    if SearchEnabled then
        RegisterSearch = function(Entry)
            table.insert(SearchEntries, Entry)
        end

        local SearchFrame = Instance.new("Frame")
        SearchFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        SearchFrame.BackgroundTransparency = 0.3
        SearchFrame.BorderSizePixel = 0
        SearchFrame.LayoutOrder = 2
        SearchFrame.Size = UDim2.fromOffset(280, 26)
        SearchFrame.Parent = Topbar

        local SearchCorner = Instance.new("UICorner")
        SearchCorner.CornerRadius = UDim.new(0, 4)
        SearchCorner.Parent = SearchFrame

        local SearchStroke = Instance.new("UIStroke")
        SearchStroke.Color = Color3.fromRGB(50, 50, 50)
        SearchStroke.Parent = SearchFrame

        local SearchIcon = Instance.new("ImageLabel")
        SearchIcon.AnchorPoint = Vector2.new(0, 0.5)
        SearchIcon.BackgroundTransparency = 1
        SearchIcon.BorderSizePixel = 0
        SearchIcon.Position = UDim2.new(0, 14, 0.5, 0)
        SearchIcon.Size = UDim2.fromOffset(14, 14)
        SearchIcon.ImageColor3 = Color3.fromRGB(150, 150, 150)
        SearchIcon.Parent = SearchFrame

        Do.ApplyIcon(SearchIcon, "search")

        local SearchBox = Instance.new("TextBox")
        SearchBox.BackgroundTransparency = 1
        SearchBox.BorderSizePixel = 0
        SearchBox.ClearTextOnFocus = false
        SearchBox.FontFace = Font.fromEnum(Enum.Font.SourceSans)
        SearchBox.PlaceholderColor3 = Color3.fromRGB(50, 50, 50)
        SearchBox.PlaceholderText = "Search..."
        SearchBox.Position = UDim2.fromOffset(36, 0)
        SearchBox.Size = UDim2.new(1, -46, 1, 0)
        SearchBox.Text = ""
        SearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
        SearchBox.TextSize = 15
        SearchBox.TextXAlignment = Enum.TextXAlignment.Left
        SearchBox.TextTruncate = Enum.TextTruncate.AtEnd
        SearchBox.Parent = SearchFrame

        local Results = Instance.new("Frame")
        Results.AutomaticSize = Enum.AutomaticSize.Y
        Results.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        Results.BorderSizePixel = 0
        Results.Size = UDim2.fromOffset(280, 0)
        Results.Visible = false
        Results.ZIndex = 50
        Results.Parent = WindowFrame

        local ResultsCorner = Instance.new("UICorner")
        ResultsCorner.CornerRadius = UDim.new(0, 4)
        ResultsCorner.Parent = Results

        local ResultsStroke = Instance.new("UIStroke")
        ResultsStroke.Color = Color3.fromRGB(50, 50, 50)
        ResultsStroke.Parent = Results

        local ResultsPadding = Instance.new("UIPadding")
        ResultsPadding.PaddingTop = UDim.new(0, 4)
        ResultsPadding.PaddingBottom = UDim.new(0, 4)
        ResultsPadding.PaddingLeft = UDim.new(0, 4)
        ResultsPadding.PaddingRight = UDim.new(0, 4)
        ResultsPadding.Parent = Results

        local ResultsLayout = Instance.new("UIListLayout")
        ResultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
        ResultsLayout.Padding = UDim.new(0, 2)
        ResultsLayout.Parent = Results

        local Current = {}

        local function Jump(Entry)
            SearchBox.Text = ""
            Results.Visible = false
            SearchBox:ReleaseFocus()

            Entry.Tab:SetActive()

            if Entry.OnJump then pcall(Entry.OnJump) end

            task.spawn(function()
                task.wait()

                local Side = Entry.Frame.Parent

                if Side and Side:IsA("ScrollingFrame") then
                    local Y = Entry.Frame.AbsolutePosition.Y - Side.AbsolutePosition.Y + Side.CanvasPosition.Y - 8
                    Do.Tween(Side, { CanvasPosition = Vector2.new(0, math.max(Y, 0)) }, 0.4)
                end

                Do.Tween(Entry.Stroke, { Color = Accent }, 0.3)
                task.wait(1)
                Do.Tween(Entry.Stroke, { Color = Color3.fromRGB(50, 50, 50) }, 0.5)
            end)
        end

        local function Refresh()
            for _, Obj in ipairs(Results:GetChildren()) do
                if Obj:IsA("TextButton") or Obj:IsA("TextLabel") then Obj:Destroy() end
            end

            Current = {}

            local Query = (SearchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", ""))

            if Query == "" then
                Results.Visible = false
                return
            end

            for _, Entry in ipairs(SearchEntries) do
                local Start = Entry.Text:lower():find(Query, 1, true)

                if Start then
                    Entry.Score = Start == 1 and 1 or 2
                    table.insert(Current, Entry)
                end
            end

            table.sort(Current, function(a, b)
                if a.Score ~= b.Score then return a.Score < b.Score end
                return a.Text:lower() < b.Text:lower()
            end)

            for Index = #Current, 7, -1 do
                table.remove(Current, Index)
            end

            Results.Position = UDim2.fromOffset(
                SearchFrame.AbsolutePosition.X + SearchFrame.AbsoluteSize.X - 280 - WindowFrame.AbsolutePosition.X,
                SearchFrame.AbsolutePosition.Y + SearchFrame.AbsoluteSize.Y + 6 - WindowFrame.AbsolutePosition.Y
            )

            if #Current == 0 then
                local Empty = Instance.new("TextLabel")
                Empty.BackgroundTransparency = 1
                Empty.BorderSizePixel = 0
                Empty.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                Empty.Size = UDim2.new(1, 0, 0, 28)
                Empty.Text = "No results"
                Empty.TextColor3 = Color3.fromRGB(50, 50, 50)
                Empty.TextSize = 15
                Empty.ZIndex = 51
                Empty.Parent = Results
            end

            for Index, Entry in ipairs(Current) do
                local Row = Instance.new("TextButton")
                Row.AutoButtonColor = false
                Row.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
                Row.BackgroundTransparency = Index == 1 and 0.85 or 1
                Row.BorderSizePixel = 0
                Row.LayoutOrder = Index
                Row.Size = UDim2.new(1, 0, 0, 36)
                Row.Text = ""
                Row.ZIndex = 51
                Row.Parent = Results

                local RowCorner = Instance.new("UICorner")
                RowCorner.CornerRadius = UDim.new(0, 6)
                RowCorner.Parent = Row

                local RowTitle = Instance.new("TextLabel")
                RowTitle.BackgroundTransparency = 1
                RowTitle.BorderSizePixel = 0
                RowTitle.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
                RowTitle.Position = UDim2.fromOffset(8, 3)
                RowTitle.Size = UDim2.new(1, -16, 0, 16)
                RowTitle.Text = Entry.Text
                RowTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
                RowTitle.TextSize = 15
                RowTitle.TextTruncate = Enum.TextTruncate.AtEnd
                RowTitle.TextXAlignment = Enum.TextXAlignment.Left
                RowTitle.ZIndex = 52
                RowTitle.Parent = Row

                local RowPath = Instance.new("TextLabel")
                RowPath.BackgroundTransparency = 1
                RowPath.BorderSizePixel = 0
                RowPath.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                RowPath.Position = UDim2.fromOffset(8, 19)
                RowPath.Size = UDim2.new(1, -16, 0, 14)
                RowPath.Text = Entry.Path
                RowPath.TextColor3 = Color3.fromRGB(140, 140, 140)
                RowPath.TextSize = 13
                RowPath.TextTruncate = Enum.TextTruncate.AtEnd
                RowPath.TextXAlignment = Enum.TextXAlignment.Left
                RowPath.ZIndex = 52
                RowPath.Parent = Row

                Row.MouseEnter:Connect(function()
                    Do.Tween(Row, { BackgroundTransparency = 0.85 }, 0.2)
                end)

                Row.MouseLeave:Connect(function()
                    Do.Tween(Row, { BackgroundTransparency = 1 }, 0.2)
                end)

                Row.Activated:Connect(function()
                    Jump(Entry)
                end)
            end

            Results.Visible = true
        end

        table.insert(Connection, SearchBox:GetPropertyChangedSignal("Text"):Connect(Refresh))

        table.insert(Connection, SearchBox.Focused:Connect(function()
            Do.Tween(SearchStroke, { Color = Accent }, 0.3)
            Refresh()
        end))

        table.insert(Connection, SearchBox.FocusLost:Connect(function(Enter)
            Do.Tween(SearchStroke, { Color = Color3.fromRGB(50, 50, 50) }, 0.3)

            if Enter and Current[1] then
                Jump(Current[1])
                return
            end

            task.delay(0.2, function()
                if not SearchBox:IsFocused() then
                    Results.Visible = false
                end
            end)
        end))
    end

    local Content2 = Instance.new("Frame")
    Content2.BackgroundTransparency = 1
    Content2.BorderSizePixel = 0
    Content2.LayoutOrder = 3
    Content2.Size = UDim2.fromOffset(105, 40)
    Content2.Parent = Topbar

    local Content2Layout = Instance.new("UIListLayout")
    Content2Layout.FillDirection = Enum.FillDirection.Horizontal
    Content2Layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    Content2Layout.VerticalAlignment = Enum.VerticalAlignment.Center
    Content2Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Content2Layout.Padding = UDim.new(0, 3)
    Content2Layout.Parent = Content2

    local Content2Padding = Instance.new("UIPadding")
    Content2Padding.PaddingRight = UDim.new(0, 8)
    Content2Padding.Parent = Content2

    local Minimize = Instance.new("Frame")
    Minimize.BackgroundTransparency = 1
    Minimize.BorderSizePixel = 0
    Minimize.LayoutOrder = 1
    Minimize.Size = UDim2.fromOffset(30, 30)
    Minimize.Parent = Content2

    local MinimizeCorner = Instance.new("UICorner")
    MinimizeCorner.CornerRadius = UDim.new(0, 6)
    MinimizeCorner.Parent = Minimize

    local Image = Instance.new("ImageLabel")
    Image.AnchorPoint = Vector2.new(0.5, 0.5)
    Image.BackgroundTransparency = 1
    Image.BorderSizePixel = 0
    Image.Position = UDim2.fromScale(0.5, 0.5)
    Image.Size = UDim2.new(1, -15, 1, -15)
    Image.Image = "rbxassetid://10734896206"
    Image.Parent = Minimize

    local BTN = Instance.new("TextButton")
    BTN.BackgroundTransparency = 1
    BTN.Size = UDim2.fromScale(1, 1)
    BTN.Text = ""
    BTN.Parent = Minimize

    table.insert(Connection, BTN.Activated:Connect(function()
        WindowFrame.Visible = false
        Do.Tween(Minimize, { BackgroundTransparency = 1 }, 0.01)
    end))

    Do.HoverFill(Minimize, Color3.fromRGB(150, 150, 150), 0.85)

    local Resize = Instance.new("Frame")
    Resize.BackgroundTransparency = 1
    Resize.BorderSizePixel = 0
    Resize.LayoutOrder = 2
    Resize.Size = UDim2.fromOffset(30, 30)
    Resize.Parent = Content2

    local ResizeCorner = Instance.new("UICorner")
    ResizeCorner.CornerRadius = UDim.new(0, 6)
    ResizeCorner.Parent = Resize

    local Image2 = Instance.new("ImageLabel")
    Image2.AnchorPoint = Vector2.new(0.5, 0.5)
    Image2.BackgroundTransparency = 1
    Image2.BorderSizePixel = 0
    Image2.Position = UDim2.fromScale(0.5, 0.5)
    Image2.Size = UDim2.fromOffset(18, 18)
    Image2.Image = "rbxassetid://10734965702"
    Image2.Parent = Resize

    local BTN2 = Instance.new("TextButton")
    BTN2.BackgroundTransparency = 1
    BTN2.Size = UDim2.fromScale(1, 1)
    BTN2.Text = ""
    BTN2.Parent = Resize

    local OriginalSize = Info.WindowSize or UDim2.fromOffset(650, 450)
    local IsFullScreen = false

    table.insert(Connection, BTN2.Activated:Connect(function()
        IsFullScreen = not IsFullScreen

        Do.Tween(WindowFrame, {
            Size = IsFullScreen and UDim2.fromScale(0.8, 0.8) or OriginalSize,
            Position = UDim2.fromScale(0.5, 0.5),
        }, 0.5)
    end))

    Do.HoverFill(Resize, Color3.fromRGB(150, 150, 150), 0.85)

    local Close = Instance.new("Frame")
    Close.BackgroundTransparency = 1
    Close.BorderSizePixel = 0
    Close.LayoutOrder = 3
    Close.Size = UDim2.fromOffset(30, 30)
    Close.Parent = Content2

    local CloseCorner = Instance.new("UICorner")
    CloseCorner.CornerRadius = UDim.new(0, 6)
    CloseCorner.Parent = Close

    local Image3 = Instance.new("ImageLabel")
    Image3.AnchorPoint = Vector2.new(0.5, 0.5)
    Image3.BackgroundTransparency = 1
    Image3.BorderSizePixel = 0
    Image3.Position = UDim2.fromScale(0.5, 0.5)
    Image3.Size = UDim2.fromOffset(20, 20)
    Image3.Image = "rbxassetid://10747384394"
    Image3.Parent = Close

    local BTN3 = Instance.new("TextButton")
    BTN3.BackgroundTransparency = 1
    BTN3.Size = UDim2.fromScale(1, 1)
    BTN3.Text = ""
    BTN3.Parent = Close

    table.insert(Connection, BTN3.Activated:Connect(function()
        Kortonic.Config.Loading = true

        for _, Toggle in pairs(Kortonic.Toggles) do
            Toggle:SetValue(false)
        end

        SG:Destroy()
		InputService.MouseIconEnabled = true

        for _, conn in ipairs(Connection) do
            conn:Disconnect()
        end

        table.clear(Connection)
        table.clear(KeybindRegistry)

		if Kortonic.OnClosed then
		    task.spawn(Kortonic.OnClosed)
		end
    end))

    Do.HoverFill(Close, Color3.fromRGB(255, 80, 80), 0.75)

    local LeftContent = Instance.new("Frame")
    LeftContent.BackgroundTransparency = 1
    LeftContent.BorderSizePixel = 0
    LeftContent.Position = UDim2.fromOffset(0, 51)
    LeftContent.Size = UDim2.new(0, SidebarWidth, 1, -66)
    LeftContent.Parent = WindowFrame

    local LeftContentLayout = Instance.new("UIListLayout")
    LeftContentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    LeftContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
    LeftContentLayout.Padding = UDim.new(0, 0)
    LeftContentLayout.Parent = LeftContent

    local TabContent = Instance.new("ScrollingFrame")
    TabContent.Active = true
    TabContent.BackgroundTransparency = 1
    TabContent.BorderSizePixel = 0
    TabContent.LayoutOrder = 2
    TabContent.Size = UDim2.new(1, 0, 1, -50)
    TabContent.CanvasSize = UDim2.fromScale(0, 0)
    TabContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
    TabContent.ScrollBarThickness = 0
    TabContent.Parent = LeftContent

    local TabLayout = Instance.new("UIListLayout")
    TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabLayout.Padding = UDim.new(0, 0)
    TabLayout.Parent = TabContent

    local LocalPlayer = Instance.new("Frame")
    LocalPlayer.BackgroundTransparency = 1
    LocalPlayer.BorderSizePixel = 0
    LocalPlayer.LayoutOrder = 3
    LocalPlayer.Size = UDim2.new(1, 0, 0, 50)
    LocalPlayer.Parent = LeftContent

    local LocalPlayerLine = Instance.new("Frame")
    LocalPlayerLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    LocalPlayerLine.BorderSizePixel = 0
    LocalPlayerLine.Size = UDim2.new(1, 0, 0, 1)
    LocalPlayerLine.Parent = LocalPlayer

    local LocalPlayerBTN = Instance.new("TextButton")
    LocalPlayerBTN.BackgroundTransparency = 1
    LocalPlayerBTN.Size = UDim2.fromScale(1, 1)
    LocalPlayerBTN.Text = ""
    LocalPlayerBTN.Parent = LocalPlayer

    local PlayerInfoOpen = false

    table.insert(Connection, LocalPlayerBTN.Activated:Connect(function()
        if PlayerInfoOpen then return end

        PlayerInfoOpen = true

        local Overlay = Instance.new("TextButton")
        Overlay.AutoButtonColor = false
        Overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        Overlay.BackgroundTransparency = 1
        Overlay.BorderSizePixel = 0
        Overlay.Size = UDim2.fromScale(1, 1)
        Overlay.Text = ""
        Overlay.Parent = SG

        local UserPanel = Instance.new("CanvasGroup")
        UserPanel.AnchorPoint = Vector2.new(0.5, 0.5)
        UserPanel.Position = UDim2.fromScale(0.5, 0.5)
        UserPanel.Size = UDim2.fromOffset(340, 300)
        UserPanel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        UserPanel.BorderSizePixel = 0
        UserPanel.GroupTransparency = 1
        UserPanel.Parent = Overlay

        local PanelScale = Instance.new("UIScale")
        PanelScale.Scale = 0.8
        PanelScale.Parent = UserPanel

        local PanelCorner = Instance.new("UICorner")
        PanelCorner.CornerRadius = UDim.new(0, 8)
        PanelCorner.Parent = UserPanel

        local PanelStroke = Instance.new("UIStroke")
        PanelStroke.Color = Color3.fromRGB(50, 50, 50)
        PanelStroke.Parent = UserPanel

        local Avatar = Instance.new("ImageLabel")
        Avatar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        Avatar.BorderSizePixel = 0
        Avatar.Position = UDim2.fromOffset(20, 20)
        Avatar.Size = UDim2.fromOffset(80, 80)
        Avatar.Parent = UserPanel

        local AvatarCorner = Instance.new("UICorner")
        AvatarCorner.CornerRadius = UDim.new(1, 0)
        AvatarCorner.Parent = Avatar

        local DisplayNameLabel = Instance.new("TextLabel")
        DisplayNameLabel.BackgroundTransparency = 1
        DisplayNameLabel.Position = UDim2.fromOffset(115, 32)
        DisplayNameLabel.Size = UDim2.new(1, -165, 0, 26)
        DisplayNameLabel.Text = Player.DisplayName
        DisplayNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        DisplayNameLabel.TextSize = 22
        DisplayNameLabel.Font = Enum.Font.GothamBold
        DisplayNameLabel.TextXAlignment = Enum.TextXAlignment.Left
        DisplayNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
        DisplayNameLabel.Parent = UserPanel

        local UsernameLabel = Instance.new("TextLabel")
        UsernameLabel.BackgroundTransparency = 1
        UsernameLabel.Position = UDim2.fromOffset(115, 60)
        UsernameLabel.Size = UDim2.new(1, -165, 0, 20)
        UsernameLabel.Text = "@" .. Player.Name
        UsernameLabel.TextColor3 = Color3.fromRGB(160, 160, 160)
        UsernameLabel.TextSize = 15
        UsernameLabel.Font = Enum.Font.Gotham
        UsernameLabel.TextXAlignment = Enum.TextXAlignment.Left
        UsernameLabel.TextTruncate = Enum.TextTruncate.AtEnd
        UsernameLabel.Parent = UserPanel

        local Divider = Instance.new("Frame")
        Divider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        Divider.BorderSizePixel = 0
        Divider.Position = UDim2.fromOffset(20, 118)
        Divider.Size = UDim2.new(1, -40, 0, 1)
        Divider.Parent = UserPanel

        local UserIdTitle = Instance.new("TextLabel")
        UserIdTitle.BackgroundTransparency = 1
        UserIdTitle.Position = UDim2.fromOffset(20, 132)
        UserIdTitle.Size = UDim2.fromOffset(130, 24)
        UserIdTitle.Text = "User ID"
        UserIdTitle.TextColor3 = Color3.fromRGB(160, 160, 160)
        UserIdTitle.TextSize = 15
        UserIdTitle.Font = Enum.Font.Gotham
        UserIdTitle.TextXAlignment = Enum.TextXAlignment.Left
        UserIdTitle.Parent = UserPanel

        local UserIdValue = Instance.new("TextLabel")
        UserIdValue.BackgroundTransparency = 1
        UserIdValue.Position = UDim2.fromOffset(150, 132)
        UserIdValue.Size = UDim2.new(1, -170, 0, 24)
        UserIdValue.Text = tostring(Player.UserId)
        UserIdValue.TextColor3 = Color3.fromRGB(255, 255, 255)
        UserIdValue.TextSize = 15
        UserIdValue.Font = Enum.Font.GothamMedium
        UserIdValue.TextXAlignment = Enum.TextXAlignment.Right
        UserIdValue.TextTruncate = Enum.TextTruncate.AtEnd
        UserIdValue.Parent = UserPanel

        local AgeTitle = Instance.new("TextLabel")
        AgeTitle.BackgroundTransparency = 1
        AgeTitle.Position = UDim2.fromOffset(20, 168)
        AgeTitle.Size = UDim2.fromOffset(130, 24)
        AgeTitle.Text = "Account Age"
        AgeTitle.TextColor3 = Color3.fromRGB(160, 160, 160)
        AgeTitle.TextSize = 15
        AgeTitle.Font = Enum.Font.Gotham
        AgeTitle.TextXAlignment = Enum.TextXAlignment.Left
        AgeTitle.Parent = UserPanel

        local AgeValue = Instance.new("TextLabel")
        AgeValue.BackgroundTransparency = 1
        AgeValue.Position = UDim2.fromOffset(150, 168)
        AgeValue.Size = UDim2.new(1, -170, 0, 24)
        AgeValue.Text = Player.AccountAge .. " days"
        AgeValue.TextColor3 = Color3.fromRGB(255, 255, 255)
        AgeValue.TextSize = 15
        AgeValue.Font = Enum.Font.GothamMedium
        AgeValue.TextXAlignment = Enum.TextXAlignment.Right
        AgeValue.TextTruncate = Enum.TextTruncate.AtEnd
        AgeValue.Parent = UserPanel

        local MembershipTitle = Instance.new("TextLabel")
        MembershipTitle.BackgroundTransparency = 1
        MembershipTitle.Position = UDim2.fromOffset(20, 204)
        MembershipTitle.Size = UDim2.fromOffset(130, 24)
        MembershipTitle.Text = "Membership"
        MembershipTitle.TextColor3 = Color3.fromRGB(160, 160, 160)
        MembershipTitle.TextSize = 15
        MembershipTitle.Font = Enum.Font.Gotham
        MembershipTitle.TextXAlignment = Enum.TextXAlignment.Left
        MembershipTitle.Parent = UserPanel

        local MembershipValue = Instance.new("TextLabel")
        MembershipValue.BackgroundTransparency = 1
        MembershipValue.Position = UDim2.fromOffset(150, 204)
        MembershipValue.Size = UDim2.new(1, -170, 0, 24)
        MembershipValue.Text = Info.UserMembership or "N/A"
        MembershipValue.TextColor3 = Color3.fromRGB(255, 255, 255)
        MembershipValue.TextSize = 15
        MembershipValue.Font = Enum.Font.GothamMedium
        MembershipValue.TextXAlignment = Enum.TextXAlignment.Right
        MembershipValue.TextTruncate = Enum.TextTruncate.AtEnd
        MembershipValue.Parent = UserPanel

        local PingTitle = Instance.new("TextLabel")
        PingTitle.BackgroundTransparency = 1
        PingTitle.Position = UDim2.fromOffset(20, 240)
        PingTitle.Size = UDim2.fromOffset(130, 24)
        PingTitle.Text = "Ping"
        PingTitle.TextColor3 = Color3.fromRGB(160, 160, 160)
        PingTitle.TextSize = 15
        PingTitle.Font = Enum.Font.Gotham
        PingTitle.TextXAlignment = Enum.TextXAlignment.Left
        PingTitle.Parent = UserPanel

        local PingValue = Instance.new("TextLabel")
        PingValue.BackgroundTransparency = 1
        PingValue.Position = UDim2.fromOffset(150, 240)
        PingValue.Size = UDim2.new(1, -170, 0, 24)
        PingValue.Text = "-- ms"
        PingValue.TextColor3 = Color3.fromRGB(255, 255, 255)
        PingValue.TextSize = 15
        PingValue.Font = Enum.Font.GothamMedium
        PingValue.TextXAlignment = Enum.TextXAlignment.Right
        PingValue.TextTruncate = Enum.TextTruncate.AtEnd
        PingValue.Parent = UserPanel

        task.spawn(function()
            local ok, image = pcall(function()
                return Players:GetUserThumbnailAsync(
                    Player.UserId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size150x150
                )
            end)
            if ok and Avatar.Parent then
                Avatar.Image = image
            end
        end)

        local Closing = false

        task.spawn(function()
            while not Closing and UserPanel.Parent do
                local ok, ping = pcall(function()
                    return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                end)

                if ok and type(ping) == "number" then
                    local rounded = math.floor(ping + 0.5)
                    local color = Color3.fromRGB(80, 220, 120)

                    if rounded >= 150 then
                        color = Color3.fromRGB(255, 80, 80)
                    elseif rounded >= 80 then
                        color = Color3.fromRGB(255, 200, 60)
                    end

                    PingValue.Text = rounded .. " ms"
                    Do.Tween(PingValue, { TextColor3 = color }, 0.4)
                end

                task.wait(0.5)
            end
        end)

        local function Close()
            if Closing then
                return
            end
            Closing = true

            Do.Tween(Overlay, { BackgroundTransparency = 1 }, 0.45)
            Do.Tween(PanelStroke, { Transparency = 1 }, 0.45)
            Do.Tween(PanelScale, { Scale = 0.8 }, 0.45)
            Do.Tween(UserPanel, { GroupTransparency = 1 }, 0.45).Completed:Once(function()
                Overlay:Destroy()
                PlayerInfoOpen = false
            end)
        end

        table.insert(Connection, Overlay.Activated:Connect(Close))

        Do.Tween(Overlay, { BackgroundTransparency = 0.5 }, 0.3)
        Do.Tween(PanelScale, { Scale = 1 }, 0.4)
        Do.Tween(UserPanel, { GroupTransparency = 0 }, 0.3)
    end))

    local PlayerCharacter = Instance.new("ViewportFrame")
    PlayerCharacter.AnchorPoint = Vector2.new(0.5, 0.5)
    PlayerCharacter.BackgroundTransparency = 1
    PlayerCharacter.Position = UDim2.fromScale(0.5, 0.5)
    PlayerCharacter.Size = UDim2.fromOffset(40, 39)
    PlayerCharacter.Parent = LocalPlayer

    local World = Instance.new("WorldModel", PlayerCharacter)

    local Camera = Instance.new("Camera", PlayerCharacter)
    PlayerCharacter.CurrentCamera = Camera

    local SyncConnection
	local BuildId = 0
	
	local function UpdateCharacter()
	    BuildId += 1
	    local Id = BuildId
	
	    if SyncConnection then
	        SyncConnection:Disconnect()
	        SyncConnection = nil
	    end
	
	    World:ClearAllChildren()
	
	    local Character = Player.Character or Player.CharacterAdded:Wait()
	    if Id ~= BuildId then return end
	
	    local Root = Character:WaitForChild("HumanoidRootPart", 10)
	    if not Root or Id ~= BuildId then return end
	
	    while Id == BuildId and Character.Parent and not Player:HasAppearanceLoaded() do
            task.wait(0.05)
        end

        if Id ~= BuildId or not Character.Parent then return end

        local Humanoid = Character:FindFirstChildOfClass("Humanoid")

        if Humanoid then
            local Success = pcall(function()
                Humanoid:GetAppliedDescription()
            end)

            if not Success then
                task.wait(0.05)
            end
        end

        task.wait(0.05)

        if Id ~= BuildId or not Character.Parent then return end
	
	    for _, Object in ipairs(Character:GetDescendants()) do
	        Object.Archivable = true
	    end
        
	    Character.Archivable = true
	
	    local Clone = Character:Clone()
	    if not Clone then return end
	    Clone.Parent = World
	
	    local Parts = {}
	    local OriginalDescendants = Character:GetDescendants()
	    local CloneDescendants = Clone:GetDescendants()
	
	    for i, Object in ipairs(CloneDescendants) do
	        local Original = OriginalDescendants[i]
	
	        if Object:IsA("BasePart") and Original and Original:IsA("BasePart") then
	            Object.Anchored = true
	            Object.CanCollide = false
	            Object.CanTouch = false
	            Object.CanQuery = false
	            Parts[#Parts + 1] = { Original, Object }
	        elseif Object:IsA("Script") or Object:IsA("LocalScript") then
	            Object:Destroy()
	        end
	    end

        for _, Object in ipairs(Clone:GetDescendants()) do
            if Object:IsA("Sound") then
                Object.Volume = 0
            end
        end
	
	    SyncConnection = Rs.PreRender:Connect(function()
	        if not Character.Parent or not Clone.Parent or not Root.Parent then return end
	
	        local Offset = CFrame.new(-Root.Position)
	
	        for _, Data in ipairs(Parts) do
	            local Original, Copy = Data[1], Data[2]
	
	            if Original.Parent and Copy.Parent then
	                Copy.CFrame = Offset * Original.CFrame
	            end
	        end
	
	        local Head = Character:FindFirstChild("Head")
	
	        if Head then
	            local Target = Offset:PointToWorldSpace(Head.Position)
	            Camera.CFrame = CFrame.lookAt(Target + Head.CFrame.LookVector * 3, Target)
	        end
	    end)
	
	    table.insert(Connection, SyncConnection)
	end
	
	task.spawn(UpdateCharacter)
	
	table.insert(Connection, Player.CharacterAdded:Connect(function()
	    task.spawn(UpdateCharacter)
	end))

    local RightContent = Instance.new("Frame")
    RightContent.BackgroundTransparency = 1
    RightContent.BorderSizePixel = 0
    RightContent.Position = UDim2.fromOffset(SidebarWidth + 1, 51)
    RightContent.Size = UDim2.new(1, -(SidebarWidth + 1), 1, -71)
    RightContent.Parent = WindowFrame

    local SelectedTab = nil
    local TabWindow = nil

    function Window:AddTab(Info)
        local Tab = {}
        local TabInfo = Info

        local TabFrame = Instance.new("Frame")
        TabFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TabFrame.BackgroundTransparency = 1
        TabFrame.Size = UDim2.new(1, 0, 0, 45)
        TabFrame.Parent = TabContent

        local SelectedLine = Instance.new("Frame")
        SelectedLine.BackgroundColor3 = Color3.fromRGB(36, 96, 200)
        SelectedLine.BorderSizePixel = 0
        SelectedLine.AnchorPoint = Vector2.new(1, 0.5)
        SelectedLine.Position = UDim2.new(0, 3.5, 0.5, 0)
        SelectedLine.Size = UDim2.new(0, 2.5, 0, 0)
        SelectedLine.Parent = TabFrame

        local TabIcon = Instance.new("ImageLabel")
        TabIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        TabIcon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TabIcon.BackgroundTransparency = 1
        TabIcon.BorderSizePixel = 0
        TabIcon.Position = UDim2.fromScale(0.5, 0.5)
        TabIcon.Size = UDim2.fromOffset(20, 20)
        TabIcon.Image = Info.Icon or "rbxassetid://10734975486"
        TabIcon.Parent = TabFrame

        if OnlineFetchIcons and OnlineIcons and Info.Icon then
			local Success, Asset = pcall(OnlineIcons.GetAsset, Info.Icon)

			if Success and Asset then
				TabIcon.Image = Asset.Url
				TabIcon.ImageRectSize = Asset.ImageRectSize
				TabIcon.ImageRectOffset = Asset.ImageRectOffset
			else
				TabIcon.Image = Info.Icon
			end
		else
			TabIcon.Image = Info.Icon
		end

        if not Info.Icon then TabIcon:Destroy() end
        
        local BTN = Instance.new("TextButton")
        BTN.BackgroundTransparency = 1
        BTN.Size = UDim2.fromScale(1, 1)
        BTN.Text = ""
        BTN.Parent = TabFrame

        local TabContents = Instance.new("Frame")
        TabContents.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TabContents.BackgroundTransparency = 1
        TabContents.Size = UDim2.fromScale(1, 1)
        TabContents.Parent = RightContent
        TabContents.Visible = false

        local TabSideLeft = Instance.new("ScrollingFrame")
        TabSideLeft.Active = true
        TabSideLeft.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TabSideLeft.BackgroundTransparency = 1
        TabSideLeft.Size = UDim2.fromScale(0.5, 1)
        TabSideLeft.CanvasSize = UDim2.fromScale(0, 0)
        TabSideLeft.AutomaticCanvasSize = Enum.AutomaticSize.Y
        TabSideLeft.ScrollBarThickness = 0
        TabSideLeft.Parent = TabContents

        local LeftSidePadding = Instance.new("UIPadding")
        LeftSidePadding.PaddingTop = UDim.new(0, 8)
        LeftSidePadding.PaddingBottom = UDim.new(0, 8)
        LeftSidePadding.PaddingLeft = UDim.new(0, 8)
        LeftSidePadding.PaddingRight = UDim.new(0, 4)
        LeftSidePadding.Parent = TabSideLeft

        local LeftSideLayout = Instance.new("UIListLayout")
        LeftSideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        LeftSideLayout.SortOrder = Enum.SortOrder.LayoutOrder
        LeftSideLayout.Padding = UDim.new(0, 8)
        LeftSideLayout.Parent = TabSideLeft

        local TabSideRight = Instance.new("ScrollingFrame")
        TabSideRight.Active = true
        TabSideRight.AnchorPoint = Vector2.new(1, 0)
        TabSideRight.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        TabSideRight.BackgroundTransparency = 1
        TabSideRight.Position = UDim2.fromScale(1, 0)
        TabSideRight.Size = UDim2.fromScale(0.5, 1)
        TabSideRight.CanvasSize = UDim2.fromScale(0, 0)
        TabSideRight.AutomaticCanvasSize = Enum.AutomaticSize.Y
        TabSideRight.ScrollBarThickness = 0
        TabSideRight.Parent = TabContents

        local RightSidePadding = Instance.new("UIPadding")
        RightSidePadding.PaddingTop = UDim.new(0, 8)
        RightSidePadding.PaddingBottom = UDim.new(0, 8)
        RightSidePadding.PaddingLeft = UDim.new(0, 4)
        RightSidePadding.PaddingRight = UDim.new(0, 8)
        RightSidePadding.Parent = TabSideRight

        local RightSideLayout = Instance.new("UIListLayout")
        RightSideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        RightSideLayout.SortOrder = Enum.SortOrder.LayoutOrder
        RightSideLayout.Padding = UDim.new(0, 8)
        RightSideLayout.Parent = TabSideRight

        function Tab:AddGroupBox(Info)

            local GroupBox = {}

            local GroupBoxFrame = Instance.new("Frame")
            GroupBoxFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            GroupBoxFrame.BackgroundTransparency = 1
            GroupBoxFrame.BorderSizePixel = 0
            GroupBoxFrame.Size = UDim2.fromScale(1, 0)
            GroupBoxFrame.AutomaticSize = Enum.AutomaticSize.Y
            GroupBoxFrame.Parent = Info.Embed and Info.Embed.Page or (Info.Side == "Left" and TabSideLeft or TabSideRight)
            GroupBoxFrame.ClipsDescendants = true

            local GroupBoxOutline = Instance.new("UIStroke")
            GroupBoxOutline.Color = Color3.fromRGB(50, 50, 50)
            GroupBoxOutline.Parent = GroupBoxFrame

            local GroupBoxCorner = Instance.new("UICorner")
            GroupBoxCorner.CornerRadius = UDim.new(0, 4)
            GroupBoxCorner.Parent = GroupBoxFrame

            local Topbar = Instance.new("Frame")
            Topbar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Topbar.BackgroundTransparency = 1
            Topbar.BorderSizePixel = 0
            Topbar.Size = UDim2.new(1, 0, 0, 31)
            Topbar.Parent = GroupBoxFrame

            local TopbarCorner = Instance.new("UICorner")
            TopbarCorner.CornerRadius = UDim.new(0, 4)
            TopbarCorner.BottomRightRadius = GroupBoxFrame.AbsoluteSize.Y > 31 and UDim.new(0, 0) or UDim.new(0, 4)
            TopbarCorner.BottomLeftRadius = GroupBoxFrame.AbsoluteSize.Y > 31 and UDim.new(0, 0) or UDim.new(0, 4)
            TopbarCorner.Parent = Topbar

            table.insert(Connection, GroupBoxFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                TopbarCorner.BottomRightRadius = GroupBoxFrame.AbsoluteSize.Y > 31 and UDim.new(0, 0) or UDim.new(0, 4)
                TopbarCorner.BottomLeftRadius = GroupBoxFrame.AbsoluteSize.Y > 31 and UDim.new(0, 0) or UDim.new(0, 4)
            end))

            local TopbarOutline = Instance.new("UIStroke")
            TopbarOutline.Color = Color3.fromRGB(50, 50, 50)
            TopbarOutline.Parent = Topbar

            local Content1 = Instance.new("Frame")
            Content1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Content1.BackgroundTransparency = 1
            Content1.BorderSizePixel = 0
            Content1.Size = UDim2.new(1, -40, 1, 0)
            Content1.Parent = Topbar

            local Content1Layout = Instance.new("UIListLayout")
            Content1Layout.FillDirection = Enum.FillDirection.Horizontal
            Content1Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            Content1Layout.VerticalAlignment = Enum.VerticalAlignment.Center
            Content1Layout.SortOrder = Enum.SortOrder.LayoutOrder
            Content1Layout.Padding = UDim.new(0, 5)
            Content1Layout.Parent = Content1

            local Icon = Instance.new("ImageLabel")
            Icon.AnchorPoint = Vector2.new(0.5, 0.5)
            Icon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Icon.BackgroundTransparency = 1
            Icon.BorderSizePixel = 0
            Icon.Position = UDim2.fromScale(0.08, 0.5)
            Icon.Size = UDim2.fromOffset(18, 18)
            Icon.Parent = Content1

            if Info.Icon then
			    Do.ApplyIcon(Icon, Info.Icon)
			else
			    Icon:Destroy()
			end

            local Text = Instance.new("TextLabel")
            Text.AnchorPoint = Vector2.new(0, 0.5)
            Text.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Text.BackgroundTransparency = 1
            Text.BorderSizePixel = 0
            Text.Position = UDim2.new(0, 35, 0.5, 0)
            Text.Size = UDim2.new(1, -40, 0, 18)
            Text.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
            Text.Text = Info.Text or "GroupBox"
            Text.TextColor3 = Color3.fromRGB(255, 255, 255)
            Text.TextScaled = true
            Text.TextWrapped = true
            Text.TextXAlignment = Info.Icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
            Text.Parent = Content1

            local Content2 = Instance.new("Frame")
            Content2.AnchorPoint = Vector2.new(1, 0)
            Content2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Content2.BackgroundTransparency = 1
            Content2.BorderSizePixel = 0
            Content2.Position = UDim2.fromScale(1, 0)
            Content2.Size = UDim2.new(0, 40, 1, 0)
            Content2.Parent = Topbar

            local Content = Instance.new("Frame")
            Content.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Content.BackgroundTransparency = 1
            Content.BorderSizePixel = 0
            Content.Position = UDim2.fromOffset(0, 31)
            Content.Size = UDim2.fromScale(1, 0)
            Content.AutomaticSize = Enum.AutomaticSize.Y
            Content.ClipsDescendants = true
            Content.Parent = GroupBoxFrame

            local ContentLayout = Instance.new("UIListLayout")
            ContentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            ContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
            ContentLayout.Padding = UDim.new(0, 5)
            ContentLayout.Parent = Content

            local ContentPadding = Instance.new("UIPadding")
            ContentPadding.PaddingTop = UDim.new(0, ContentLayout.AbsoluteContentSize.Y > 0 and 6 or 0) 
            ContentPadding.PaddingBottom = UDim.new(0, ContentLayout.AbsoluteContentSize.Y > 0 and 6 or 0)
            ContentPadding.PaddingLeft = UDim.new(0, 6)
            ContentPadding.PaddingRight = UDim.new(0, 6)
			ContentPadding.PaddingTop = UDim.new(0, 2)
            ContentPadding.PaddingBottom = UDim.new(0, 2)
            ContentPadding.Parent = Content

            local Arrow = Instance.new("ImageLabel")
            Arrow.AnchorPoint = Vector2.new(0.5, 0.5)
            Arrow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            Arrow.BackgroundTransparency = 1
            Arrow.BorderSizePixel = 0
            Arrow.Position = UDim2.fromScale(0.5, 0.5)
            Arrow.Size = UDim2.fromOffset(25, 25)
            Arrow.Image = "rbxassetid://10709791437"
            Arrow.Rotation = Content.Visible and 90 or 270
            Arrow.Parent = Content2

            local ArrowBTN = Instance.new("TextButton")
            ArrowBTN.BackgroundTransparency = 1
            ArrowBTN.Size = UDim2.fromScale(1, 1)
            ArrowBTN.Text = ""
            ArrowBTN.ZIndex = 5
            ArrowBTN.Parent = Arrow

            local Open = true
            local FrameTween, ContentTween

            if Info.Embed then
                GroupBoxOutline.Enabled = false
                GroupBoxCorner.CornerRadius = UDim.new(0, 0)
                Topbar.Visible = false
                Content.Position = UDim2.fromOffset(0, 0)
            end

            Content.ClipsDescendants = true

            local function GetContentHeight()
                return ContentLayout.AbsoluteContentSize.Y + ContentPadding.PaddingTop.Offset + ContentPadding.PaddingBottom.Offset
            end

            table.insert(Connection, ContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                local PadSize = ContentLayout.AbsoluteContentSize.Y > 0 and 6 or 0
                ContentPadding.PaddingTop = UDim.new(0, PadSize)
                ContentPadding.PaddingBottom = UDim.new(0, PadSize)
            end))

            local function SetOpen(State)
                Open = State

                if FrameTween then FrameTween:Cancel() end
                if ContentTween then ContentTween:Cancel() end

                Do.Tween(Arrow, { Rotation = Open and 90 or 270 }, 0.3)

                local FrameStartY = GroupBoxFrame.AbsoluteSize.Y
                local ContentStartY = Content.Visible and Content.AbsoluteSize.Y or 0

                GroupBoxFrame.AutomaticSize = Enum.AutomaticSize.None
                GroupBoxFrame.Size = UDim2.new(1, 0, 0, FrameStartY)
                Content.AutomaticSize = Enum.AutomaticSize.None
                Content.Size = UDim2.new(1, 0, 0, ContentStartY)

                if Open then
                    Content.Visible = true
                end

                local ContentTargetY = Open and GetContentHeight() or 0
                local FrameTargetY = 31 + ContentTargetY

                FrameTween = Do.Tween(GroupBoxFrame, { Size = UDim2.new(1, 0, 0, FrameTargetY) }, 0.55)
                ContentTween = Do.Tween(Content, { Size = UDim2.new(1, 0, 0, ContentTargetY) }, 0.55)

                FrameTween.Completed:Once(function(PlaybackState)
                    if PlaybackState ~= Enum.PlaybackState.Completed or Open ~= State then return end

                    if Open then
                        GroupBoxFrame.AutomaticSize = Enum.AutomaticSize.Y
                        GroupBoxFrame.Size = UDim2.fromScale(1, 0)
                        Content.AutomaticSize = Enum.AutomaticSize.Y
                        Content.Size = UDim2.fromScale(1, 0)
                    else
                        Content.Visible = false
                        Content.Size = UDim2.new(1, 0, 0, 0)
                        GroupBoxFrame.Size = UDim2.new(1, 0, 0, 31)
                    end
                end)
            end

            table.insert(Connection, ArrowBTN.Activated:Connect(function()
                SetOpen(not Open)
            end))

            function GroupBox:SetVisible(v)
                GroupBoxFrame.Visible = v
            end

            function GroupBox:SetText(v)
                Text.Text = v
            end

            local function BuildColorPicker(Owner, RightHolder, Table)
                local ColorPicker = {}
                local Value = Table.Default or Color3.fromRGB(255, 255, 255)
                local Hue, Saturation, Brightness = Value:ToHSV()
                local DraggingArea, DraggingHue = false, false
                local Connections = {}
                local PopupUI = nil

                if Table.Name then
                    local Saved = Kortonic:GetSaved()
                    local SavedData = Saved and Saved.ColorPickers and Saved.ColorPickers[Table.Name]

                    if type(SavedData) == "table" then
                        local Ok, Color = pcall(Color3.fromHex, tostring(SavedData.Color))

                        if Ok then
                            Value = Color
                            Hue, Saturation, Brightness = Value:ToHSV()
                        end
                    end
                end

                local function Connect(Signal)
                    table.insert(Connections, Signal)
                    table.insert(Connection, Signal)
                    return Signal
                end

                local Fill = Instance.new("Frame")
                Fill.BackgroundColor3 = Value
                Fill.BorderSizePixel = 0
                Fill.LayoutOrder = 1
                Fill.Size = UDim2.fromOffset(18, 18)
                Fill.ZIndex = 3
                Fill.Parent = RightHolder

                local FillCorner = Instance.new("UICorner")
                FillCorner.CornerRadius = UDim.new(0, 4)
                FillCorner.Parent = Fill

                local FillStroke = Instance.new("UIStroke")
                FillStroke.Color = Color3.fromRGB(50, 50, 50)
                FillStroke.Thickness = 1
                FillStroke.Parent = Fill

                local FillButton = Instance.new("TextButton")
                FillButton.Active = true
                FillButton.AutoButtonColor = false
                FillButton.BackgroundTransparency = 1
                FillButton.Size = UDim2.fromScale(1, 1)
                FillButton.Text = ""
                FillButton.ZIndex = 4
                FillButton.Parent = Fill

                local function Fire(Callback)
                    if Callback and Table.Callback then
                        local RGB = string.format(
                            "%d, %d, %d",
                            math.round(Value.R * 255),
                            math.round(Value.G * 255),
                            math.round(Value.B * 255)
                        )

                        local R, G, B = RGB:match("(%d+), (%d+), (%d+)")
                        task.spawn(Table.Callback, Color3.fromRGB(tonumber(R), tonumber(G), tonumber(B)))
                    end

                    if Table.Name then
                        Kortonic:QueueSave()
                    end
                end

                local function UpdateColor(Callback)
                    local HSVColor = Color3.fromHSV(Hue, Saturation, Brightness)
                    local R = math.round(HSVColor.R * 255)
                    local G = math.round(HSVColor.G * 255)
                    local B = math.round(HSVColor.B * 255)

                    Value = Color3.fromRGB(R, G, B)
                    ColorPicker.Value = Value
                    Fill.BackgroundColor3 = Value

                    if PopupUI then
                        PopupUI.ColorArea.BackgroundColor3 = Color3.fromHSV(Hue, 1, 1)
                        PopupUI.Selector.Position = UDim2.fromScale(Saturation, 1 - Brightness)
                        PopupUI.HueSelector.Position = UDim2.fromScale(0.5, Hue)

                        if not PopupUI.HexBox:IsFocused() then
                            PopupUI.HexBox.Text = string.format("#%02X%02X%02X", R, G, B)
                        end

                        if not PopupUI.RGBBox:IsFocused() then
                            PopupUI.RGBBox.Text = string.format("%d, %d, %d", R, G, B)
                        end
                    end

                    if Callback then
                        Fire(Value)
                    end
                end

                local function UpdateArea(Input)
                    if not PopupUI then return end

                    local AreaPosition = PopupUI.ColorArea.AbsolutePosition
                    local AreaSize = PopupUI.ColorArea.AbsoluteSize

                    Saturation = math.clamp((Input.Position.X - AreaPosition.X) / math.max(AreaSize.X, 1), 0, 1)
                    Brightness = 1 - math.clamp((Input.Position.Y - AreaPosition.Y) / math.max(AreaSize.Y, 1), 0, 1)

                    UpdateColor(true)
                end

                local function UpdateHue(Input)
                    if not PopupUI then return end

                    local BarPosition = PopupUI.HueBar.AbsolutePosition
                    local BarSize = PopupUI.HueBar.AbsoluteSize

                    Hue = math.clamp((Input.Position.Y - BarPosition.Y) / math.max(BarSize.Y, 1), 0, 1)

                    UpdateColor(true)
                end

                local function Close()
                    if not PopupUI then return end

                    local Current = PopupUI
                    PopupUI = nil
                    DraggingArea = false
                    DraggingHue = false

                    Do.Tween(Current.Scale, { Scale = 0.9 }, 0.25)
                    Do.Tween(Current.Stroke, { Transparency = 1 }, 0.25)
                    Do.Tween(Current.Panel, { GroupTransparency = 1 }, 0.25).Completed:Once(function()
                        Current.Overlay:Destroy()
                    end)
                end

                local function OpenPopup()
                    if PopupUI then return end

                    local Width, Height = 220, 200

                    local Overlay = Instance.new("TextButton")
                    Overlay.AutoButtonColor = false
                    Overlay.BackgroundTransparency = 1
                    Overlay.BorderSizePixel = 0
                    Overlay.Size = UDim2.fromScale(1, 1)
                    Overlay.Text = ""
                    Overlay.ZIndex = 50
                    Overlay.Parent = SG

                    local Panel = Instance.new("CanvasGroup")
                    Panel.Active = true
                    Panel.AnchorPoint = Vector2.new(0.5, 0.5)
                    Panel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
                    Panel.BorderSizePixel = 0
                    Panel.GroupTransparency = 1
                    Panel.Size = UDim2.fromOffset(Width, Height)
                    Panel.Parent = Overlay

                    local PanelScale = Instance.new("UIScale")
                    PanelScale.Scale = 0.9
                    PanelScale.Parent = Panel

                    local PanelCorner = Instance.new("UICorner")
                    PanelCorner.CornerRadius = UDim.new(0, 4)
                    PanelCorner.Parent = Panel

                    local PanelStroke = Instance.new("UIStroke")
                    PanelStroke.Color = Color3.fromRGB(50, 50, 50)
                    PanelStroke.Transparency = 1
                    PanelStroke.Parent = Panel

                    local PanelPadding = Instance.new("UIPadding")
                    PanelPadding.PaddingTop = UDim.new(0, 10)
                    PanelPadding.PaddingBottom = UDim.new(0, 10)
                    PanelPadding.PaddingLeft = UDim.new(0, 10)
                    PanelPadding.PaddingRight = UDim.new(0, 10)
                    PanelPadding.Parent = Panel

                    local ColorArea = Instance.new("Frame")
                    ColorArea.Active = true
                    ColorArea.BackgroundColor3 = Color3.fromHSV(Hue, 1, 1)
                    ColorArea.BorderSizePixel = 0
                    ColorArea.Size = UDim2.fromOffset(170, 100)
                    ColorArea.ZIndex = 51
                    ColorArea.Parent = Panel

                    local AreaCorner = Instance.new("UICorner")
                    AreaCorner.CornerRadius = UDim.new(0, 3)
                    AreaCorner.Parent = ColorArea

                    local WhiteOverlay = Instance.new("Frame")
                    WhiteOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    WhiteOverlay.BorderSizePixel = 0
                    WhiteOverlay.Size = UDim2.fromScale(1, 1)
                    WhiteOverlay.ZIndex = 52
                    WhiteOverlay.Parent = ColorArea

                    local WhiteCorner = Instance.new("UICorner")
                    WhiteCorner.CornerRadius = UDim.new(0, 3)
                    WhiteCorner.Parent = WhiteOverlay

                    local WhiteGradient = Instance.new("UIGradient")
                    WhiteGradient.Rotation = 0
                    WhiteGradient.Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                    WhiteGradient.Parent = WhiteOverlay

                    local BlackOverlay = Instance.new("Frame")
                    BlackOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
                    BlackOverlay.BorderSizePixel = 0
                    BlackOverlay.Size = UDim2.fromScale(1, 1)
                    BlackOverlay.ZIndex = 53
                    BlackOverlay.Parent = ColorArea

                    local BlackCorner = Instance.new("UICorner")
                    BlackCorner.CornerRadius = UDim.new(0, 3)
                    BlackCorner.Parent = BlackOverlay

                    local BlackGradient = Instance.new("UIGradient")
                    BlackGradient.Rotation = 90
                    BlackGradient.Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    })
                    BlackGradient.Parent = BlackOverlay

                    local Selector = Instance.new("Frame")
                    Selector.AnchorPoint = Vector2.new(0.5, 0.5)
                    Selector.BackgroundTransparency = 1
                    Selector.BorderSizePixel = 0
                    Selector.Position = UDim2.fromScale(Saturation, 1 - Brightness)
                    Selector.Size = UDim2.fromOffset(10, 10)
                    Selector.ZIndex = 54
                    Selector.Parent = ColorArea

                    local SelectorCorner = Instance.new("UICorner")
                    SelectorCorner.CornerRadius = UDim.new(1, 0)
                    SelectorCorner.Parent = Selector

                    local SelectorStroke = Instance.new("UIStroke")
                    SelectorStroke.Color = Color3.fromRGB(255, 255, 255)
                    SelectorStroke.Thickness = 2
                    SelectorStroke.Parent = Selector

                    local HueBar = Instance.new("Frame")
                    HueBar.Active = true
                    HueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    HueBar.BorderSizePixel = 0
                    HueBar.Position = UDim2.fromOffset(180, 0)
                    HueBar.Size = UDim2.fromOffset(16, 100)
                    HueBar.ZIndex = 51
                    HueBar.Parent = Panel

                    local HueBarCorner = Instance.new("UICorner")
                    HueBarCorner.CornerRadius = UDim.new(0, 3)
                    HueBarCorner.Parent = HueBar

                    local HueKeys = {}

                    for Index = 0, 6 do
                        table.insert(HueKeys, ColorSequenceKeypoint.new(Index / 6, Color3.fromHSV(Index / 6, 1, 1)))
                    end

                    local HueGradient = Instance.new("UIGradient")
                    HueGradient.Rotation = 90
                    HueGradient.Color = ColorSequence.new(HueKeys)
                    HueGradient.Parent = HueBar

                    local HueSelector = Instance.new("Frame")
                    HueSelector.AnchorPoint = Vector2.new(0.5, 0.5)
                    HueSelector.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    HueSelector.BorderSizePixel = 0
                    HueSelector.Position = UDim2.fromScale(0.5, Hue)
                    HueSelector.Size = UDim2.fromOffset(22, 3)
                    HueSelector.ZIndex = 54
                    HueSelector.Parent = HueBar

                    local HueSelectorCorner = Instance.new("UICorner")
                    HueSelectorCorner.CornerRadius = UDim.new(0, 2)
                    HueSelectorCorner.Parent = HueSelector

                    local HueSelectorStroke = Instance.new("UIStroke")
                    HueSelectorStroke.Color = Color3.fromRGB(35, 35, 35)
                    HueSelectorStroke.Parent = HueSelector

                    local Divider = Instance.new("Frame")
                    Divider.BackgroundColor3 = Color3.fromRGB(65, 65, 65)
                    Divider.BorderSizePixel = 0
                    Divider.Position = UDim2.fromOffset(0, 110)
                    Divider.Size = UDim2.new(1, 0, 0, 1)
                    Divider.ZIndex = 51
                    Divider.Parent = Panel

                    local InputHolder = Instance.new("Frame")
                    InputHolder.BackgroundTransparency = 1
                    InputHolder.Position = UDim2.fromOffset(0, 120)
                    InputHolder.Size = UDim2.new(1, 0, 0, 26)
                    InputHolder.ZIndex = 51
                    InputHolder.Parent = Panel

                    local InputLayout = Instance.new("UIListLayout")
                    InputLayout.FillDirection = Enum.FillDirection.Horizontal
                    InputLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
                    InputLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                    InputLayout.SortOrder = Enum.SortOrder.LayoutOrder
                    InputLayout.Padding = UDim.new(0, 8)
                    InputLayout.Parent = InputHolder

                    local HexBox = Instance.new("TextBox")
                    HexBox.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    HexBox.BorderSizePixel = 0
                    HexBox.ClearTextOnFocus = false
                    HexBox.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                    HexBox.LayoutOrder = 1
                    HexBox.PlaceholderColor3 = Color3.fromRGB(50, 50, 50)
                    HexBox.PlaceholderText = "#FFFFFF"
                    HexBox.Size = UDim2.new(0.48, -4, 0, 26)
                    HexBox.Text = ""
                    HexBox.TextColor3 = Color3.fromRGB(170, 170, 170)
                    HexBox.TextSize = 17
                    HexBox.ZIndex = 52
                    HexBox.Parent = InputHolder

                    local HexCorner = Instance.new("UICorner")
                    HexCorner.CornerRadius = UDim.new(0, 4)
                    HexCorner.Parent = HexBox

                    local RGBBox = Instance.new("TextBox")
                    RGBBox.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    RGBBox.BorderSizePixel = 0
                    RGBBox.ClearTextOnFocus = false
                    RGBBox.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                    RGBBox.LayoutOrder = 2
                    RGBBox.PlaceholderColor3 = Color3.fromRGB(50, 50, 50)
                    RGBBox.PlaceholderText = "255, 255, 255"
                    RGBBox.Size = UDim2.new(0.52, -4, 0, 26)
                    RGBBox.Text = ""
                    RGBBox.TextColor3 = Color3.fromRGB(170, 170, 170)
                    RGBBox.TextSize = 17
                    RGBBox.ZIndex = 52
                    RGBBox.Parent = InputHolder

                    local RGBCorner = Instance.new("UICorner")
                    RGBCorner.CornerRadius = UDim.new(0, 4)
                    RGBCorner.Parent = RGBBox

                    local MenuText = Instance.new("TextLabel")
                    MenuText.AnchorPoint = Vector2.new(0, 1)
                    MenuText.BackgroundTransparency = 1
                    MenuText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                    MenuText.Position = UDim2.fromScale(0, 1)
                    MenuText.Size = UDim2.new(1, 0, 0, 25)
                    MenuText.Text = Table.Text or "Color Picker!"
                    MenuText.TextColor3 = Color3.fromRGB(170, 170, 170)
                    MenuText.TextSize = 17
                    MenuText.RichText = true
                    MenuText.TextXAlignment = Enum.TextXAlignment.Center
                    MenuText.TextYAlignment = Enum.TextYAlignment.Center
                    MenuText.ZIndex = 51
                    MenuText.Parent = Panel

                    local Screen = SG.AbsoluteSize
                    local Origin = Overlay.AbsolutePosition
                    local PX = Fill.AbsolutePosition.X + Fill.AbsoluteSize.X - Width - Origin.X
                    local PY = Fill.AbsolutePosition.Y + Fill.AbsoluteSize.Y + 4 - Origin.Y

                    if PY + Height > Screen.Y - 4 then
                        PY = Fill.AbsolutePosition.Y - Height - 4 - Origin.Y
                    end

                    PX = math.clamp(PX, 4, math.max(Screen.X - Width - 4, 4))
                    PY = math.max(PY, 4)

                    Panel.Position = UDim2.fromOffset(PX + Width / 2, PY + Height / 2)

                    PopupUI = {
                        Overlay = Overlay,
                        Panel = Panel,
                        Scale = PanelScale,
                        Stroke = PanelStroke,
                        ColorArea = ColorArea,
                        Selector = Selector,
                        HueBar = HueBar,
                        HueSelector = HueSelector,
                        HexBox = HexBox,
                        RGBBox = RGBBox,
                    }

                    local PopupConnections = {}

                    table.insert(PopupConnections, ColorArea.InputBegan:Connect(function(Input)
                        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                            DraggingArea = true
                            UpdateArea(Input)
                        end
                    end))

                    table.insert(PopupConnections, HueBar.InputBegan:Connect(function(Input)
                        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                            DraggingHue = true
                            UpdateHue(Input)
                        end
                    end))

                    table.insert(PopupConnections, HexBox.Focused:Connect(function()
                        Do.Tween(HexBox, { TextColor3 = Color3.fromRGB(255, 255, 255) }, 0.3)
                    end))

                    table.insert(PopupConnections, HexBox.FocusLost:Connect(function()
                        Do.Tween(HexBox, { TextColor3 = Color3.fromRGB(170, 170, 170) }, 0.3)

                        local Hex = (HexBox.Text:gsub("[^%x]", ""))

                        if #Hex == 6 then
                            local R = tonumber(Hex:sub(1, 2), 16)
                            local G = tonumber(Hex:sub(3, 4), 16)
                            local B = tonumber(Hex:sub(5, 6), 16)

                            Hue, Saturation, Brightness = Color3.fromRGB(R, G, B):ToHSV()
                        end

                        UpdateColor(true)
                    end))

                    table.insert(PopupConnections, RGBBox.Focused:Connect(function()
                        Do.Tween(RGBBox, { TextColor3 = Color3.fromRGB(255, 255, 255) }, 0.3)
                    end))

                    table.insert(PopupConnections, RGBBox.FocusLost:Connect(function()
                        Do.Tween(RGBBox, { TextColor3 = Color3.fromRGB(170, 170, 170) }, 0.3)

                        local R, G, B = RGBBox.Text:match("^%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*$")

                        if R and G and B then
                            R, G, B = tonumber(R), tonumber(G), tonumber(B)

                            if R <= 255 and G <= 255 and B <= 255 then
                                Hue, Saturation, Brightness = Color3.fromRGB(R, G, B):ToHSV()
                            end
                        end

                        UpdateColor(true)
                    end))

                    table.insert(PopupConnections, Overlay.Activated:Connect(Close))
                    table.insert(PopupConnections, Overlay.MouseButton2Click:Connect(Close))

                    for _, PopupConnection in ipairs(PopupConnections) do
                        table.insert(Connection, PopupConnection)
                    end

                    Fire(Value)

                    Do.Tween(PanelScale, { Scale = 1 }, 0.35)
                    Do.Tween(PanelStroke, { Transparency = 0 }, 0.3)
                    Do.Tween(Panel, { GroupTransparency = 0 }, 0.25)
                end

                Connect(FillButton.Activated:Connect(function()
                    if PopupUI then
                        Close()
                    else
                        OpenPopup()
                    end
                end))

                Connect(InputService.InputChanged:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch then
                        if DraggingArea then
                            UpdateArea(Input)
                        elseif DraggingHue then
                            UpdateHue(Input)
                        end
                    end
                end))

                Connect(InputService.InputEnded:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                        DraggingArea = false
                        DraggingHue = false
                    end
                end))

                Connect(WindowFrame:GetPropertyChangedSignal("Visible"):Connect(function()
                    if not WindowFrame.Visible then
                        Close()
                    end
                end))

                function ColorPicker:SetValue(R, G, B)
                    local Color

                    if typeof(R) == "Color3" then
                        Color = R
                    elseif typeof(R) == "number" and typeof(G) == "number" and typeof(B) == "number" then
                        Color = Color3.fromRGB(R, G, B)
                    else
                        return
                    end

                    Value = Color
                    Hue, Saturation, Brightness = Color:ToHSV()
                    UpdateColor(true)
                end

                function ColorPicker:GetValue()
                    return Color3.fromRGB(
                        math.round(Value.R * 255),
                        math.round(Value.G * 255),
                        math.round(Value.B * 255)
                    )
                end

                function ColorPicker:SetText(v)
                    Table.Text = tostring(v)

                    if PopupUI then
                        for _, Child in ipairs(PopupUI.Panel:GetChildren()) do
                            if Child:IsA("TextLabel") then
                                Child.Text = Table.Text
                            end
                        end
                    end
                end

                function ColorPicker:SetVisible(v)
                    Fill.Visible = v == true

                    if not v then
                        Close()
                    end
                end

                function ColorPicker:Destroy()
                    Close()

                    for _, Item in ipairs(Connections) do
                        Item:Disconnect()
                    end

                    if Table.Name then
                        Kortonic.ColorPickers[Table.Name] = nil
                    end

                    Fill:Destroy()
                end

                if Table.Name then
                    Kortonic.ColorPickers = Kortonic.ColorPickers or {}
                    Kortonic.ColorPickers[Table.Name] = ColorPicker
                end

                Fire(Value)

                return ColorPicker
            end

            function GroupBox:AddToggle(Name, Info)
                if type(Name) == "table" then
                    Info = Name
                    Name = nil
                end

                Info = Info or {}

                local Toggle = {}

                function Toggle:AddColorPicker(Name, Table)
                    if type(Name) == "table" then
                        Table = Name
                        Name = nil
                    end

                    Table = table.clone(Table or {})

                    if Name then
                        Table.Name = Name
                    end

                    local Picker = BuildColorPicker(Toggle, Toggle.Right, Table)

                    Toggle.ColorPicker = Picker

                    function Picker:AddColorPicker(...)
                        return Toggle:AddColorPicker(...)
                    end

                    function Picker:AddKeybind(...)
                        return Toggle:AddKeybind(...)
                    end

                    return Picker
                end

                local State = Info.Default == true

				if Name then
				    local Saved = Kortonic:GetSaved()
				    local SavedValue = Saved and Saved.Toggles and Saved.Toggles[Name]
				
				    if type(SavedValue) == "boolean" then
				        State = SavedValue
				    end
				end

                local Disabled = Info.Disabled == true
                local KeybindHook

                local Off = Color3.fromRGB(40, 40, 40)
                local BoxSize = 16
                local Gap = 8

                local ToggleFrame = Instance.new("Frame")
                ToggleFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                ToggleFrame.BackgroundTransparency = 1
                ToggleFrame.BorderSizePixel = 0
                ToggleFrame.Size = UDim2.new(1, 0, 0, 20)
                ToggleFrame.Parent = Content

                local ToggleCorner = Instance.new("UICorner")
                ToggleCorner.CornerRadius = UDim.new(0, 4)
                ToggleCorner.Parent = ToggleFrame

                local TogglePadding = Instance.new("UIPadding")
                TogglePadding.PaddingLeft = UDim.new(0, 6)
                TogglePadding.PaddingRight = UDim.new(0, 6)
                TogglePadding.Parent = ToggleFrame

                local Box = Instance.new("Frame")
                Box.AnchorPoint = Vector2.new(0, 0.5)
                Box.BackgroundColor3 = State and Accent or Off
                Box.BorderSizePixel = 0
                Box.Position = UDim2.fromScale(0, 0.5)
                Box.Size = UDim2.fromOffset(BoxSize, BoxSize)
                Box.Parent = ToggleFrame

                local BoxCorner = Instance.new("UICorner")
                BoxCorner.CornerRadius = UDim.new(0, 4)
                BoxCorner.Parent = Box

                local BoxOutline = Instance.new("UIStroke")
                BoxOutline.Color = Color3.fromRGB(50, 50, 50)
                BoxOutline.Thickness = 1.5
                BoxOutline.Parent = Box

                local Check = Instance.new("ImageLabel")
                Check.AnchorPoint = Vector2.new(0.5, 0.5)
                Check.BackgroundTransparency = 1
                Check.BorderSizePixel = 0
                Check.Position = UDim2.fromScale(0.5, 0.5)
                Check.Size = State and UDim2.fromOffset(12, 12) or UDim2.fromOffset(0, 0)
                Check.Image = "rbxassetid://10709790644"
                Check.ImageColor3 = Color3.fromRGB(255, 255, 255)
                Check.ImageTransparency = State and 0 or 1
                Check.Parent = Box

                local TextLeft = BoxSize + Gap
                local ToggleIcon

                if Info.Icon then
                    ToggleIcon = Instance.new("ImageLabel")
                    ToggleIcon.AnchorPoint = Vector2.new(0, 0.5)
                    ToggleIcon.BackgroundTransparency = 1
                    ToggleIcon.BorderSizePixel = 0
                    ToggleIcon.Position = UDim2.new(0, TextLeft, 0.5, 0)
                    ToggleIcon.Size = UDim2.fromOffset(18, 18)
                    ToggleIcon.Parent = ToggleFrame

                    local Success, Asset
                    if OnlineFetchIcons and OnlineIcons then
                        Success, Asset = pcall(OnlineIcons.GetAsset, Info.Icon)
                    end

                    if Success and Asset then
                        ToggleIcon.Image = Asset.Url
                        ToggleIcon.ImageRectSize = Asset.ImageRectSize
                        ToggleIcon.ImageRectOffset = Asset.ImageRectOffset
                    else
                        ToggleIcon.Image = Info.Icon
                    end

                    TextLeft = TextLeft + 18 + 6
                end

                local ToggleText = Instance.new("TextLabel")
                ToggleText.AnchorPoint = Vector2.new(0, 0.5)
                ToggleText.BackgroundTransparency = 1
                ToggleText.BorderSizePixel = 0
                ToggleText.Position = UDim2.new(0, TextLeft, 0.5, 0)
                ToggleText.Size = UDim2.new(1, -TextLeft, 0, 18)
                ToggleText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                ToggleText.Text = Info.Text or Name or "Toggle"
                ToggleText.TextColor3 = State and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
                ToggleText.TextSize = 15
                ToggleText.TextTruncate = Enum.TextTruncate.AtEnd
                ToggleText.RichText = true
                ToggleText.TextXAlignment = Enum.TextXAlignment.Left
                ToggleText.TextYAlignment = Enum.TextYAlignment.Center
                ToggleText.Parent = ToggleFrame

                local ToggleBTN = Instance.new("TextButton")
                ToggleBTN.BackgroundTransparency = 1
                ToggleBTN.BorderSizePixel = 0
                ToggleBTN.Size = UDim2.fromScale(1, 1)
                ToggleBTN.Text = ""
                ToggleBTN.ZIndex = 2
                ToggleBTN.Parent = ToggleFrame

                local Right = Instance.new("Frame")
                Right.AnchorPoint = Vector2.new(1, 0.5)
                Right.AutomaticSize = Enum.AutomaticSize.X
                Right.BackgroundTransparency = 1
                Right.BorderSizePixel = 0
                Right.Position = UDim2.fromScale(1, 0.5)
                Right.Size = UDim2.fromOffset(0, 20)
                Right.ZIndex = 3
                Right.Parent = ToggleFrame

                local RightLayout = Instance.new("UIListLayout")
                RightLayout.FillDirection = Enum.FillDirection.Horizontal
                RightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
                RightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                RightLayout.SortOrder = Enum.SortOrder.LayoutOrder
                RightLayout.Padding = UDim.new(0, 4)
                RightLayout.Parent = Right

                Toggle.Right = Right

                local function LayoutText()
                    local Width = Right.AbsoluteSize.X
                    ToggleText.Size = UDim2.new(1, -(TextLeft + Width + (Width > 0 and 8 or 0)), 0, 18)
                end

                table.insert(Connection, Right:GetPropertyChangedSignal("AbsoluteSize"):Connect(LayoutText))

                local function Render()
                    Do.Tween(Check, {
                        Size = State and UDim2.fromOffset(12, 12) or UDim2.fromOffset(0, 0),
                        ImageTransparency = State and 0 or 1,
                    }, 0.3)

                    Do.Tween(Box, { BackgroundColor3 = State and Accent or Off }, 0.3)
                    Do.Tween(ToggleText, { TextColor3 = State and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200) }, 0.3)
                end

                local function Set(Value)
                    Value = Value == true
                    if State == Value then return end

                    State = Value
                    Render()

                    if KeybindHook then
                        KeybindHook(State)
                    end

                    if Info.Callback then
                        task.spawn(Info.Callback, State)
                    end

                    Kortonic:QueueSave()
                end

                local function ApplyDisabled()
                    local Alpha = Disabled and 0.5 or 0

                    ToggleText.TextTransparency = Alpha
                    Box.BackgroundTransparency = Alpha
                    BoxOutline.Transparency = Alpha

                    if State then
                        Check.ImageTransparency = Alpha
                    end

                    if ToggleIcon then
                        ToggleIcon.ImageTransparency = Alpha
                    end
                end

                ApplyDisabled()

                table.insert(Connection, ToggleBTN.Activated:Connect(function()
                    if Disabled then return end
                    Set(not State)
                end))

                function Toggle:SetDisabled(v)
                    Disabled = v == true
                    ApplyDisabled()
                end

                function Toggle:SetValue(Value) Set(Value) end
                function Toggle:GetValue() return State end
                function Toggle:SetText(v) ToggleText.Text = v end
                function Toggle:SetVisible(v) ToggleFrame.Visible = v == true end

                Toggle.Keybind = nil

                function Toggle:AddKeybind(Name, KInfo)
				    if Toggle.Keybind then
				        return Toggle.Keybind
				    end
				
				    if type(Name) == "table" then
				        KInfo = Name
				        Name = nil
				    end
				
				    KInfo = KInfo or {}
				
				    local Keybind = {}
				    local Modes = { "Always", "Toggle", "Hold", "Press", "Release" }
				    local MouseNames = {
				        [Enum.UserInputType.MouseButton1] = "MB1",
				        [Enum.UserInputType.MouseButton2] = "MB2",
				        [Enum.UserInputType.MouseButton3] = "MB3",
				    }
				
				    local Sync = KInfo.SyncToggleState == true
				    local Picking, Hovering = false, false
				    local Active = false
				    local Holding, HoldId = false, 0
				    local Key, Mode = "None", "Toggle"
				    local ClickedFuncs, ChangedFuncs = {}, {}
				    local CloseMenu
				
				    local function Parse(v)
				        if typeof(v) == "EnumItem" then
				            local T = tostring(v.EnumType)
				            if T == "KeyCode" then return v.Name end
				            if T == "UserInputType" then return MouseNames[v] or "None" end
				        elseif type(v) == "string" then
				            if v:upper():match("^MB[123]$") then return v:upper() end
				
				            local Ok, KC = pcall(function() return Enum.KeyCode[v] end)
				            if Ok and KC then return KC.Name end
				        end
				
				        return "None"
				    end
				
				    local function ParseMode(m)
				        for _, ModeName in ipairs(Modes) do
				            if tostring(m):lower() == ModeName:lower() then return ModeName end
				        end
				
				        return nil
				    end
				
				    Key = Parse(KInfo.Default)
				    Mode = ParseMode(KInfo.Mode) or "Toggle"
				
				    local Saved = Kortonic:GetSaved()
				    local SavedBind = Name and Saved and Saved.Keybinds and Saved.Keybinds[Name]
				
				    if type(SavedBind) == "table" then
				        Key = Parse(SavedBind.Key)
				        Mode = ParseMode(SavedBind.Mode) or Mode
				    end
				
				    Keybind.Value = Key
				    Keybind.Mode = Mode
				
				    local KeyFrame = Instance.new("Frame")
                    KeyFrame.AutomaticSize = Enum.AutomaticSize.X
                    KeyFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    KeyFrame.BorderSizePixel = 0
                    KeyFrame.LayoutOrder = 2
                    KeyFrame.Size = UDim2.fromOffset(0, 20)
                    KeyFrame.ZIndex = 3
                    KeyFrame.Parent = Right
				
				    local KeyConstraint = Instance.new("UISizeConstraint")
				    KeyConstraint.MinSize = Vector2.new(20, 20)
				    KeyConstraint.Parent = KeyFrame
				
				    local KeyLayout = Instance.new("UIListLayout")
				    KeyLayout.FillDirection = Enum.FillDirection.Horizontal
				    KeyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				    KeyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
				    KeyLayout.Parent = KeyFrame
				
				    local KeyCorner = Instance.new("UICorner")
				    KeyCorner.CornerRadius = UDim.new(0, 4)
				    KeyCorner.Parent = KeyFrame
				
				    local KeyStroke = Instance.new("UIStroke")
				    KeyStroke.Color = Color3.fromRGB(50, 50, 50)
				    KeyStroke.Parent = KeyFrame
				
				    local KeyBtn = Instance.new("TextButton")
                    KeyBtn.AnchorPoint = Vector2.new(0.5, 0.5)
                    KeyBtn.Position = UDim2.fromScale(0.5, 0.5)
                    KeyBtn.AutomaticSize = Enum.AutomaticSize.X
                    KeyBtn.AutoButtonColor = false
                    KeyBtn.BackgroundTransparency = 1
                    KeyBtn.BorderSizePixel = 0
                    KeyBtn.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                    KeyBtn.Size = UDim2.new(0, 0, 1, 0)
                    KeyBtn.Text = Key
                    KeyBtn.TextColor3 = Color3.fromRGB(170, 170, 170)
                    KeyBtn.TextSize = 14
                    KeyBtn.TextWrapped = false
                    KeyBtn.TextXAlignment = Enum.TextXAlignment.Center
                    KeyBtn.TextYAlignment = Enum.TextYAlignment.Center
                    KeyBtn.ZIndex = 4
                    KeyBtn.Parent = KeyFrame
				
				    local KeyPadding = Instance.new("UIPadding")
				    KeyPadding.PaddingLeft = UDim.new(0, 6)
				    KeyPadding.PaddingRight = UDim.new(0, 6)
				    KeyPadding.Parent = KeyBtn
				
				    local function Layout()
                        LayoutText()
                    end
				
				    table.insert(Connection, KeyFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(Layout))
				    Layout()
				
				    local function Display()
				        KeyBtn.Text = Picking and "..." or Key
				        Do.Tween(KeyBtn, { TextColor3 = Picking and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 170) }, 0.25)
				        Do.Tween(KeyStroke, { Color = Picking and Accent or Color3.fromRGB(50, 50, 50) }, 0.25)
				    end
				
				    local function Current()
				        return Sync and State or Active
				    end
				
				    local function FireCallback(v)
				        if KInfo.Callback then
				            task.spawn(KInfo.Callback, v)
				        end
				    end
				
				    local function Apply(v)
				        if Sync then
				            if not Disabled then Set(v) end
				        elseif Active ~= v then
				            Active = v
				            FireCallback(v)
				        end
				    end
				
				    if Sync then
				        KeybindHook = FireCallback
				    end
				
				    local function StartHold()
				        if Holding then return end
				        Holding = true
				        HoldId += 1
				        local Id = HoldId
				
				        if Sync then
				            Apply(true)
				            return
				        end
				
				        Active = true
				
				        task.spawn(function()
				            while Holding and Id == HoldId do
				                FireCallback(true)
				                task.wait(KInfo.HoldInterval or 0)
				            end
				        end)
				    end
				
				    local function StopHold()
				        if not Holding then return end
				        Holding = false
				        HoldId += 1
				
				        if Sync then
				            Apply(false)
				            return
				        end
				
				        Active = false
				        FireCallback(false)
				    end
				
				    local function FireChanged()
				        Kortonic:QueueSave()
				        if KInfo.ChangedCallback then
				            task.spawn(KInfo.ChangedCallback, Key, Mode)
				        end
				
				        for _, Func in ipairs(ChangedFuncs) do
				            task.spawn(Func, Key, Mode)
				        end
				    end
				
				    local function Pressed()
				        if KInfo.Clicked then
				            task.spawn(KInfo.Clicked)
				        end
				
				        for _, Func in ipairs(ClickedFuncs) do
				            task.spawn(Func)
				        end
				
				        if Mode == "Toggle" then
				            Apply(not Current())
				        elseif Mode == "Hold" then
				            StartHold()
				        elseif Mode == "Press" then
				            FireCallback(true)
				        end
				    end
				
				    local function Released()
				        if Mode == "Hold" then
				            StopHold()
				        elseif Mode == "Release" then
				            FireCallback(true)
				        end
				    end
				
				    local function Matches(Input)
				        if Key == "None" then return false end
				
				        if Input.UserInputType == Enum.UserInputType.Keyboard then
				            return Input.KeyCode.Name == Key
				        end
				
				        return MouseNames[Input.UserInputType] == Key
				    end
				
				    local function SetKey(NewKey, Silent)
				        StopHold()
				
				        Key = Parse(NewKey)
				        Keybind.Value = Key
				        Display()
				
				        if not Silent then FireChanged() end
				    end
				
				    local function SetMode(NewMode, Silent)
				        NewMode = ParseMode(NewMode)
				        if not NewMode or NewMode == Mode then return end
				
				        local Old = Mode
				
				        if Old == "Hold" then StopHold() end
				
				        Mode = NewMode
				        Keybind.Mode = Mode
				
				        if Mode == "Always" then
				            Apply(true)
				        elseif Old == "Always" then
				            Apply(false)
				        end
				
				        if not Silent then FireChanged() end
				    end

                    local Entry = { Keybind = Keybind }

				    function Entry.GetKey() return Key end
				    function Entry.GetName() return ToggleText.Text end
				    function Entry.Clear() Keybind:SetKey("None") end

				    table.insert(KeybindRegistry, Entry)

				    local function TryAssign(NewKey)
				        NewKey = Parse(NewKey)

				        local Conflicts = Do.FindConflicts(NewKey, Entry)

				        if #Conflicts == 0 then
				            SetKey(NewKey)
				            return
				        end

				        Display()

				        local Names = {}
				        for _, C in ipairs(Conflicts) do
				            table.insert(Names, C.GetName())
				        end

				        ShowDialog({
				            Title = "Keybind already assigned",
				            Description = "This binding is also assigned to: " .. table.concat(Names, ", ") .. ". What would you like to do?",
				            OutsideClickDismiss = true,
				            Buttons = {
				                { Text = "Cancel" },
				                {
				                    Text = "Replace",
				                    Primary = true,
				                    Callback = function()
				                        for _, C in ipairs(Conflicts) do C.Clear() end
				                        SetKey(NewKey)
				                    end,
				                },
				                { Text = "Keep Both", Callback = function() SetKey(NewKey) end },
				            },
				        })
				    end
				
				    local function OpenMenu()
				        if CloseMenu then return end
				
				        local Overlay = Instance.new("TextButton")
				        Overlay.AutoButtonColor = false
				        Overlay.BackgroundTransparency = 1
				        Overlay.BorderSizePixel = 0
				        Overlay.Size = UDim2.fromScale(1, 1)
				        Overlay.Text = ""
				        Overlay.ZIndex = 50
				        Overlay.Parent = SG
				
				        local Origin = Overlay.AbsolutePosition
				
				        local Menu = Instance.new("Frame")
				        Menu.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
				        Menu.BorderSizePixel = 0
				        Menu.Position = UDim2.fromOffset(
				            KeyFrame.AbsolutePosition.X + KeyFrame.AbsoluteSize.X - 90 - Origin.X,
				            KeyFrame.AbsolutePosition.Y + KeyFrame.AbsoluteSize.Y + 4 - Origin.Y
				        )
				        Menu.Size = UDim2.fromOffset(90, #Modes * 22 + (#Modes - 1) * 2 + 8)
				        Menu.ZIndex = 51
				        Menu.Parent = Overlay
				
				        local MenuCorner = Instance.new("UICorner")
				        MenuCorner.CornerRadius = UDim.new(0, 4)
				        MenuCorner.Parent = Menu
				
				        local MenuStroke = Instance.new("UIStroke")
				        MenuStroke.Color = Color3.fromRGB(50, 50, 50)
				        MenuStroke.Parent = Menu
				
				        local MenuPadding = Instance.new("UIPadding")
				        MenuPadding.PaddingTop = UDim.new(0, 4)
				        MenuPadding.PaddingBottom = UDim.new(0, 4)
				        MenuPadding.PaddingLeft = UDim.new(0, 4)
				        MenuPadding.PaddingRight = UDim.new(0, 4)
				        MenuPadding.Parent = Menu
				
				        local MenuLayout = Instance.new("UIListLayout")
				        MenuLayout.SortOrder = Enum.SortOrder.LayoutOrder
				        MenuLayout.Padding = UDim.new(0, 2)
				        MenuLayout.Parent = Menu
				
				        for Index, ModeName in ipairs(Modes) do
				            local Selected = ModeName == Mode
				
				            local Row = Instance.new("TextButton")
				            Row.AutoButtonColor = false
				            Row.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
				            Row.BackgroundTransparency = Selected and 0.8 or 1
				            Row.BorderSizePixel = 0
				            Row.FontFace = Font.fromEnum(Enum.Font.SourceSans)
				            Row.LayoutOrder = Index
				            Row.Size = UDim2.new(1, 0, 0, 22)
				            Row.Text = ModeName
				            Row.TextColor3 = Selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
				            Row.TextSize = 14
				            Row.TextXAlignment = Enum.TextXAlignment.Left
				            Row.TextYAlignment = Enum.TextYAlignment.Center
				            Row.ZIndex = 52
				            Row.Parent = Menu
				
				            local RowCorner = Instance.new("UICorner")
				            RowCorner.CornerRadius = UDim.new(0, 4)
				            RowCorner.Parent = Row
				
				            local RowPadding = Instance.new("UIPadding")
				            RowPadding.PaddingLeft = UDim.new(0, 8)
				            RowPadding.Parent = Row
				
				            Row.MouseEnter:Connect(function()
				                if ModeName ~= Mode then Do.Tween(Row, { BackgroundTransparency = 0.9 }, 0.2) end
				            end)
				
				            Row.MouseLeave:Connect(function()
				                if ModeName ~= Mode then Do.Tween(Row, { BackgroundTransparency = 1 }, 0.2) end
				            end)
				
				            Row.Activated:Connect(function()
				                SetMode(ModeName)
				                CloseMenu()
				            end)
				        end
				
				        CloseMenu = function()
				            CloseMenu = nil
				            Overlay:Destroy()
				        end
				
				        Overlay.Activated:Connect(function() CloseMenu() end)
				        Overlay.MouseButton2Click:Connect(function() CloseMenu() end)
				    end
				
				    table.insert(Connection, KeyBtn.MouseEnter:Connect(function() Hovering = true end))
				    table.insert(Connection, KeyBtn.MouseLeave:Connect(function() Hovering = false end))
				
				    table.insert(Connection, KeyBtn.Activated:Connect(function()
				        Picking = not Picking
				        Display()
				    end))
				
				    table.insert(Connection, KeyBtn.MouseButton2Click:Connect(function()
				        Picking = false
				        Display()
				        OpenMenu()
				    end))
				
				    table.insert(Connection, InputService.InputBegan:Connect(function(Input, Processed)
				        if Picking then
				            local KeyName
				
				            if Input.UserInputType == Enum.UserInputType.Keyboard then
				                local Cancel = Input.KeyCode == Enum.KeyCode.Escape or Input.KeyCode == Enum.KeyCode.Backspace
				                KeyName = Cancel and "None" or Input.KeyCode.Name
				            elseif MouseNames[Input.UserInputType] then
				                if Hovering and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.MouseButton2) then
				                    return
				                end
				
				                KeyName = MouseNames[Input.UserInputType]
				            else
				                return
				            end
				
				            Picking = false
				            TryAssign(KeyName)
				            return
				        end
				
				        if Processed or not Matches(Input) then return end
				
				        Pressed()
				    end))
				
				    table.insert(Connection, InputService.InputEnded:Connect(function(Input)
				        if Picking or not Matches(Input) then return end
				
				        Released()
				    end))
				
				    if Mode == "Always" then Apply(true) end
				
				    function Keybind:GetState() return Current() end
				
				    function Keybind:SetValue(Data)
				        SetKey(Data, true)
				    end
				
				    function Keybind:SetMode(m) SetMode(m) end
				    function Keybind:SetKey(k) SetKey(k) end
				    function Keybind:SetVisible(v) KeyFrame.Visible = v == true end
				
				    function Keybind:OnClick(Func)
				        if type(Func) == "function" then table.insert(ClickedFuncs, Func) end
				    end
				
				    function Keybind:OnChanged(Func)
				        if type(Func) == "function" then table.insert(ChangedFuncs, Func) end
				    end

                    function Keybind:AddColorPicker(Name, Table)
                        return Toggle:AddColorPicker(Name, Table)
                    end
				
				    Toggle.Keybind = Keybind
				
				    if Name then
				        Kortonic.Keybinds[Name] = Keybind
                        Kortonic[Name] = Keybind
				    end
				
				    return Keybind
				end

                if Name then
                    Kortonic.Toggles[Name] = Toggle
                    Kortonic[Name] = Toggle
                end

                if State and Info.Callback then
                    task.defer(Info.Callback, State)
                end

                return Toggle
            end

            -- Button
            function GroupBox:AddButton(Info)
                local Button = {}

                local Disabled = Info.Disabled == true

                local ButtonFrame = Instance.new("Frame", Content)
                ButtonFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                ButtonFrame.Size = UDim2.new(1, -8, 0, 20)

                local ContentHolder = Instance.new("Frame", ButtonFrame)
                ContentHolder.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                ContentHolder.BackgroundTransparency = 1
                ContentHolder.Size = UDim2.new(1, 0, 1, 0)

                local BTN = Instance.new("TextButton", ButtonFrame)
                BTN.BackgroundTransparency = 1
                BTN.BorderSizePixel = 0
                BTN.Size = UDim2.new(1, 0, 1, 0)
                BTN.Text = ""
                BTN.TextTransparency = 1
                BTN.ZIndex = 2

                local ButtonLayout = Instance.new("UIListLayout", ContentHolder)
                ButtonLayout.FillDirection = Enum.FillDirection.Horizontal
                ButtonLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                ButtonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
                ButtonLayout.SortOrder = Enum.SortOrder.LayoutOrder
                ButtonLayout.Padding = UDim.new(0, 8)

                local ButtonCorner = Instance.new("UICorner", ButtonFrame)
                ButtonCorner.CornerRadius = UDim.new(0, 4)

                local ButtonOutline = Instance.new("UIStroke")
                ButtonOutline.Color = Color3.fromRGB(50, 50, 50)
                ButtonOutline.Parent = ButtonFrame

                local ButtonIcon

                if Info.Icon then
                    ButtonIcon = Instance.new("ImageLabel", ContentHolder)
                    ButtonIcon.BackgroundTransparency = 1
                    ButtonIcon.Size = UDim2.fromOffset(12, 12)
                    ButtonIcon.LayoutOrder = 1

                    if OnlineFetchIcons and OnlineIcons and Info.Icon then
                        local Success, Asset = pcall(OnlineIcons.GetAsset, Info.Icon)

                        if Success and Asset then
                            ButtonIcon.Image = Asset.Url
                            ButtonIcon.ImageRectSize = Asset.ImageRectSize
                            ButtonIcon.ImageRectOffset = Asset.ImageRectOffset
                        else
                            ButtonIcon.Image = Info.Icon
                        end
                    else
                        ButtonIcon:Destroy()
                    end
                end

                local ButtonText = Instance.new("TextLabel", ContentHolder)
                ButtonText.AutomaticSize = Enum.AutomaticSize.X
                ButtonText.BackgroundTransparency = 1
                ButtonText.Size = UDim2.new(0, 0, 0, 12)
                ButtonText.TextColor3 = Color3.fromRGB(255, 255, 255)
                ButtonText.Text = Info.Text or "Button!"
                ButtonText.TextScaled = true
				ButtonText.RichText = true
                ButtonText.TextSize = 14
                ButtonText.TextXAlignment = Enum.TextXAlignment.Left
                ButtonText.LayoutOrder = 2

                BTN.Activated:Connect(function()
                    if Disabled then return end

                    if Info.Callback then
                        Info.Callback()
                    end

                    Do.Tween(ButtonOutline, {Transparency = 0.2}, 0.15).Completed:Wait()
                    Do.Tween(ButtonOutline, {Transparency = 0}, 0.15)
                end)

                local function ApplyDisabled()
                    local Alpha = Disabled and 0.5 or 0

                    ButtonText.TextTransparency = Alpha
                    ButtonOutline.Transparency = Alpha

                    if ButtonIcon then
                        ButtonIcon.ImageTransparency = Alpha
                    end
                end

                ApplyDisabled()

                function Button:SetText(v)
                    ButtonText.Text = v
                end

                function Button:SetIcon(v)
                    if not ButtonIcon then return end
                    Do.ApplyIcon(ButtonIcon, v)
                    ButtonIcon.Visible = v ~= nil and v ~= ""
                end

                function Button:SetVisible(v)
                    ButtonFrame.Visible = v
                end

                function Button:SetDisabled(v)
                    Disabled = v == true
                    ApplyDisabled()
                end

                return Button
            end

            function GroupBox:AddPlayerCard(Info)
                local PlayerCard = {}

                local UserService = game:GetService("UserService")

                local PlayerFrame = Instance.new("Frame")
                PlayerFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                PlayerFrame.BackgroundTransparency = 1
                PlayerFrame.BorderSizePixel = 0
                PlayerFrame.Size = UDim2.new(1, 0, 0, 60)
                PlayerFrame.AutomaticSize = Enum.AutomaticSize.Y
                PlayerFrame.Parent = Content

                local PlayerCorner = Instance.new("UICorner")
                PlayerCorner.CornerRadius = UDim.new(0, 4)
                PlayerCorner.Parent = PlayerFrame

                local PlayerOutline = Instance.new("UIStroke")
                PlayerOutline.Color = Color3.fromRGB(50, 50, 50)
                PlayerOutline.Parent = PlayerFrame

                local PlayerPadding = Instance.new("UIPadding")
                PlayerPadding.PaddingTop = UDim.new(0, 8)
                PlayerPadding.PaddingBottom = UDim.new(0, 8)
                PlayerPadding.PaddingLeft = UDim.new(0, 8)
                PlayerPadding.PaddingRight = UDim.new(0, 8)
                PlayerPadding.Parent = PlayerFrame

                local AvatarImage = Instance.new("ImageLabel")
                AvatarImage.AnchorPoint = Vector2.new(0, 0.5)
                AvatarImage.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                AvatarImage.BorderSizePixel = 0
                AvatarImage.Position = UDim2.fromScale(0, 0.5)
                AvatarImage.Size = UDim2.fromOffset(44, 44)
                AvatarImage.Parent = PlayerFrame

                local AvatarCorner = Instance.new("UICorner")
                AvatarCorner.CornerRadius = UDim.new(0, 4)
                AvatarCorner.Parent = AvatarImage

                local AvatarOutline = Instance.new("UIStroke")
                AvatarOutline.Color = Color3.fromRGB(50, 50, 50)
                AvatarOutline.Parent = AvatarImage

                local TextHolder = Instance.new("Frame")
                TextHolder.BackgroundTransparency = 1
                TextHolder.BorderSizePixel = 0
                TextHolder.Position = UDim2.fromOffset(54, 0)
                TextHolder.Size = UDim2.new(1, -54, 0, 0)
                TextHolder.AutomaticSize = Enum.AutomaticSize.Y
                TextHolder.Parent = PlayerFrame

                local TextLayout = Instance.new("UIListLayout")
                TextLayout.SortOrder = Enum.SortOrder.LayoutOrder
                TextLayout.Padding = UDim.new(0, 2)
                TextLayout.Parent = TextHolder

                local NameLabel = Instance.new("TextLabel")
                NameLabel.BackgroundTransparency = 1
                NameLabel.BorderSizePixel = 0
                NameLabel.LayoutOrder = 1
                NameLabel.Size = UDim2.new(1, 0, 0, 13)
                NameLabel.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
                NameLabel.Text = "N/A"
                NameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                NameLabel.TextSize = 15
                NameLabel.TextXAlignment = Enum.TextXAlignment.Left
                NameLabel.TextTruncate = Enum.TextTruncate.AtEnd
                NameLabel.RichText = true
                NameLabel.Parent = TextHolder

                local DescriptionLabel = Instance.new("TextLabel")
                DescriptionLabel.BackgroundTransparency = 1
                DescriptionLabel.BorderSizePixel = 0
                DescriptionLabel.LayoutOrder = 2
                DescriptionLabel.Size = UDim2.new(1, 0, 0, 0)
                DescriptionLabel.AutomaticSize = Enum.AutomaticSize.Y
                DescriptionLabel.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                DescriptionLabel.Text = Info.Description or ""
                DescriptionLabel.TextColor3 = Color3.fromRGB(160, 160, 160)
                DescriptionLabel.TextSize = 15
                DescriptionLabel.TextWrapped = true
                DescriptionLabel.RichText = true
                DescriptionLabel.TextXAlignment = Enum.TextXAlignment.Left
                DescriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
                DescriptionLabel.Parent = TextHolder

                local CurrentUserId
                local Token = 0

                function PlayerCard:SetPlayer(UserId)
                    Token = Token + 1
                    local Id = Token

                    CurrentUserId = UserId
                    AvatarImage.Image = ""

                    task.spawn(function()
                        local Username, DisplayName

                        local Ok, Infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, { UserId })
                        local UserInfo = Ok and Infos and Infos[1]

                        if UserInfo then
                            Username, DisplayName = UserInfo.Username, UserInfo.DisplayName
                        else
                            local NameOk, Name = pcall(Players.GetNameFromUserIdAsync, Players, UserId)
                            Username = NameOk and Name or tostring(UserId)
                            DisplayName = Username
                        end

                        if Id ~= Token or not PlayerFrame.Parent then return end

                        NameLabel.Text = "@" .. Username .. " | " .. DisplayName

                        local ImgOk, Image = pcall(function()
                            return Players:GetUserThumbnailAsync(
                                UserId,
                                Enum.ThumbnailType.HeadShot,
                                Enum.ThumbnailSize.Size100x100
                            )
                        end)

                        if ImgOk and Id == Token and AvatarImage.Parent then
                            AvatarImage.Image = Image
                        end
                    end)
                end

                function PlayerCard:SetDescription(v)
                    DescriptionLabel.Text = v or ""
                    DescriptionLabel.Visible = v ~= nil and v ~= ""
                end

                function PlayerCard:GetUserId()
                    return CurrentUserId
                end

                function PlayerCard:SetVisible(v)
                    PlayerFrame.Visible = v
                end

                PlayerCard:SetPlayer(Info.ID or Player.UserId)

                return PlayerCard
            end

            function GroupBox:AddLabel(...)
			    local First = select(1, ...)
			    local Second = select(2, ...)
			
			    local Data = {}
			
			    if typeof(First) == "table" or typeof(Second) == "table" then
			        local Params = typeof(First) == "table" and First or Second
			        Data.Text = Params.Text or ""
			        Data.DoesWrap = Params.DoesWrap or false
			        Data.Position = Params.Position
			        Data.Visible = if typeof(Params.Visible) == "boolean" then Params.Visible else true
			        Data.Idx = typeof(Second) == "table" and First or nil
			    else
			        Data.Text = First or ""
			        Data.DoesWrap = Second or false
			        Data.Visible = true
			        Data.Idx = select(3, ...)
			    end
			
			    local Label = {
                    Text = Data.Text,
                    DoesWrap = Data.DoesWrap,
                    Visible = Data.Visible,
                    Type = "Label",
                    Destroyed = false,
                    Keybind = nil :: any,
                    ColorPicker = nil :: any,
                }
			
			    local Alignments = {
			        Left = Enum.TextXAlignment.Left,
			        Center = Enum.TextXAlignment.Center,
			        Right = Enum.TextXAlignment.Right,
			    }
			
			    local FrameHeight = 20
			    local TextLeft = 0
			    local KeyOffset = 0
			    local CurrentHeight = FrameHeight
			
			    local LabelFrame = Instance.new("Frame")
			    LabelFrame.BackgroundTransparency = 1
			    LabelFrame.BorderSizePixel = 0
			    LabelFrame.Size = UDim2.new(1, 0, 0, FrameHeight)
			    LabelFrame.Visible = Label.Visible
			    LabelFrame.Parent = Content
			
			    local LabelFramePadding = Instance.new("UIPadding")
			    LabelFramePadding.PaddingLeft = UDim.new(0, 8)
			    LabelFramePadding.PaddingRight = UDim.new(0, 8)
			    LabelFramePadding.Parent = LabelFrame
			
			    local LabelText = Instance.new("TextLabel")
			    LabelText.AnchorPoint = Vector2.new(0, 0.5)
			    LabelText.BackgroundTransparency = 1
			    LabelText.BorderSizePixel = 0
			    LabelText.Position = UDim2.new(0, TextLeft, 0.5, 0)
			    LabelText.Size = UDim2.new(1, -TextLeft, 0, 18)
			    LabelText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
			    LabelText.Text = Label.Text
			    LabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
			    LabelText.TextSize = 15
			    LabelText.RichText = true
			    LabelText.TextWrapped = Label.DoesWrap
			    LabelText.TextXAlignment = Alignments[Data.Position] or Enum.TextXAlignment.Left
			    LabelText.TextYAlignment = Enum.TextYAlignment.Center
			    LabelText.Parent = LabelFrame

                local Right = Instance.new("Frame")
                Right.AnchorPoint = Vector2.new(1, 0.5)
                Right.AutomaticSize = Enum.AutomaticSize.X
                Right.BackgroundTransparency = 1
                Right.BorderSizePixel = 0
                Right.Position = UDim2.fromScale(1, 0.5)
                Right.Size = UDim2.fromOffset(0, 20)
                Right.ZIndex = 3
                Right.Parent = LabelFrame

                local RightLayout = Instance.new("UIListLayout")
                RightLayout.FillDirection = Enum.FillDirection.Horizontal
                RightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
                RightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                RightLayout.SortOrder = Enum.SortOrder.LayoutOrder
                RightLayout.Padding = UDim.new(0, 4)
                RightLayout.Parent = Right

                Label.Right = Right
			
			    local function SetHeight(Height)
			        CurrentHeight = Height
			        LabelFrame.Size = UDim2.new(1, 0, 0, Height)
			        LabelText.Size = UDim2.new(1, -(TextLeft + KeyOffset), 0, Label.DoesWrap and Height or 18)
			    end
			
			    local function Refresh()
			        if not Label.DoesWrap then
			            SetHeight(FrameHeight)
			            return
			        end
			
			        local Width = LabelText.AbsoluteSize.X
			        if Width <= 0 then return end
			
			        local Params = Instance.new("GetTextBoundsParams")
			        Params.Text = Label.Text
			        Params.RichText = true
			        Params.Font = LabelText.FontFace
			        Params.Size = LabelText.TextSize
			        Params.Width = Width
			
			        local Bounds = TextService:GetTextBoundsAsync(Params)
			        Params:Destroy()
			
			        SetHeight(math.max(FrameHeight, math.ceil(Bounds.Y) + 4))
			    end
			
			    local _SizeConnection
			
			    if Label.DoesWrap then
			        local LastWidth = LabelText.AbsoluteSize.X
			
			        _SizeConnection = LabelText:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			            if LabelText.AbsoluteSize.X == LastWidth then return end
			            LastWidth = LabelText.AbsoluteSize.X
			            Refresh()
			        end)
			
			        table.insert(Connection, _SizeConnection)
			
			        Refresh()
			    end

                local function RightChanged()
                    local Width = Right.AbsoluteSize.X
                    KeyOffset = Width > 0 and Width + 8 or 0
                    Refresh()
                    SetHeight(CurrentHeight)
                end

                table.insert(Connection, Right:GetPropertyChangedSignal("AbsoluteSize"):Connect(RightChanged))
			
			    function Label:SetText(v)
			        Label.Text = v
			        LabelText.Text = v
			        Refresh()
			    end
			
			    function Label:SetSize(v)
			        LabelText.TextSize = v
			        Refresh()
			    end
			
			    function Label:SetPosition(v)
			        LabelText.TextXAlignment = Alignments[v] or Enum.TextXAlignment.Left
			    end
			
			    function Label:SetVisible(v)
			        Label.Visible = v
			        LabelFrame.Visible = v
			    end
			
			    Label.TextLabel = LabelText
			    Label.Frame = LabelFrame
			
			    Kortonic.Labels = Kortonic.Labels or {}
			
			    if Data.Idx then
			        Kortonic.Labels[Data.Idx] = Label
			    end

               function Label:AddColorPicker(Name, Table)
                    if type(Name) == "table" then
                        Table = Name
                        Name = nil
                    end

                    Table = table.clone(Table or {})

                    if Name then
                        Table.Name = Name
                    end

                    local Picker = BuildColorPicker(Label, Label.Right, Table)

                    Label.ColorPicker = Picker

                    function Picker:AddColorPicker(...)
                        return Label:AddColorPicker(...)
                    end

                    function Picker:AddKeybind(...)
                        return Label:AddKeybind(...)
                    end

                    return Picker
                end
			
			    function Label:AddKeybind(Name, KInfo)
				    if Label.Keybind then
				        return Label.Keybind
				    end
				
				    if type(Name) == "table" then
				        KInfo = Name
				        Name = nil
				    end
				
				    KInfo = KInfo or {}
				
				    local Keybind = {}
				    local Modes = { "Always", "Toggle", "Hold", "Press", "Release" }
				
				    local MouseNames = {
				        [Enum.UserInputType.MouseButton1] = "MB1",
				        [Enum.UserInputType.MouseButton2] = "MB2",
				        [Enum.UserInputType.MouseButton3] = "MB3",
				    }
				
				    local Picking, Hovering = false, false
				    local Active = false
				    local Holding, HoldId = false, 0
				    local Key, Mode = "None", "Toggle"
				    local ClickedFuncs, ChangedFuncs = {}, {}
				    local CloseMenu
				
				    local function Parse(v)
				        if typeof(v) == "EnumItem" then
				            local T = tostring(v.EnumType)
				            if T == "KeyCode" then return v.Name end
				            if T == "UserInputType" then return MouseNames[v] or "None" end
				        elseif type(v) == "string" then
				            if v:upper():match("^MB[123]$") then return v:upper() end
				
				            local Ok, KC = pcall(function() return Enum.KeyCode[v] end)
				            if Ok and KC then return KC.Name end
				        end
				
				        return "None"
				    end
				
				    local function ParseMode(m)
				        for _, ModeName in ipairs(Modes) do
				            if tostring(m):lower() == ModeName:lower() then return ModeName end
				        end
				
				        return nil
				    end
				
				    Key = Parse(KInfo.Default)
				    Mode = ParseMode(KInfo.Mode) or "Toggle"
				
				    local Saved = Kortonic:GetSaved()
				    local SavedBind = Name and Saved and Saved.Keybinds and Saved.Keybinds[Name]
				
				    if type(SavedBind) == "table" then
				        Key = Parse(SavedBind.Key)
				        Mode = ParseMode(SavedBind.Mode) or Mode
				    end
				
				    Keybind.Value = Key
				    Keybind.Mode = Mode
				
				    local KeyFrame = Instance.new("Frame")
                    KeyFrame.AutomaticSize = Enum.AutomaticSize.X
                    KeyFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                    KeyFrame.BorderSizePixel = 0
                    KeyFrame.LayoutOrder = 2
                    KeyFrame.Size = UDim2.fromOffset(0, 19)
                    KeyFrame.ZIndex = 3
                    KeyFrame.Parent = Right
				
				    local KeyConstraint = Instance.new("UISizeConstraint")
				    KeyConstraint.MinSize = Vector2.new(19, 19)
				    KeyConstraint.Parent = KeyFrame
				
				    local KeyLayout = Instance.new("UIListLayout")
				    KeyLayout.FillDirection = Enum.FillDirection.Horizontal
				    KeyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				    KeyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
				    KeyLayout.Parent = KeyFrame
				
				    local KeyCorner = Instance.new("UICorner")
				    KeyCorner.CornerRadius = UDim.new(0, 4)
				    KeyCorner.Parent = KeyFrame
				
				    local KeyStroke = Instance.new("UIStroke")
				    KeyStroke.Color = Color3.fromRGB(50, 50, 50)
				    KeyStroke.Parent = KeyFrame
				
				    local KeyBtn = Instance.new("TextButton")
                    KeyBtn.AnchorPoint = Vector2.new(0.5, 0.5)
                    KeyBtn.Position = UDim2.fromScale(0.5, 0.5)
                    KeyBtn.AutomaticSize = Enum.AutomaticSize.X
                    KeyBtn.AutoButtonColor = false
                    KeyBtn.BackgroundTransparency = 1
                    KeyBtn.BorderSizePixel = 0
                    KeyBtn.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                    KeyBtn.Size = UDim2.new(0, 0, 1, 0)
                    KeyBtn.Text = Key
                    KeyBtn.TextColor3 = Color3.fromRGB(170, 170, 170)
                    KeyBtn.TextSize = 14
                    KeyBtn.TextWrapped = false
                    KeyBtn.TextXAlignment = Enum.TextXAlignment.Center
                    KeyBtn.TextYAlignment = Enum.TextYAlignment.Center
                    KeyBtn.ZIndex = 4
                    KeyBtn.Parent = KeyFrame
				
				    local KeyPadding = Instance.new("UIPadding")
				    KeyPadding.PaddingLeft = UDim.new(0, 6)
				    KeyPadding.PaddingRight = UDim.new(0, 6)
				    KeyPadding.Parent = KeyBtn
				
				    local function Layout()
                        RightChanged()
                    end
				
				    Layout()
				
				    local function Display()
				        KeyBtn.Text = Picking and "..." or Key
				
				        Do.Tween(KeyBtn, {
				            TextColor3 = Picking and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 170)
				        }, 0.25)
				
				        Do.Tween(KeyStroke, {
				            Color = Picking and Accent or Color3.fromRGB(50, 50, 50)
				        }, 0.25)
				    end
				
				    local function FireCallback(v)
				        if KInfo.Callback then
				            task.spawn(KInfo.Callback, v)
				        end
				    end
				
				    local function Apply(v)
				        if Active == v then return end
				
				        Active = v
				        FireCallback(v)
				    end
				
				    local function StartHold()
				        if Holding then return end
				        Holding = true
				        HoldId += 1
				        local Id = HoldId
				
				        Active = true
				
				        task.spawn(function()
				            while Holding and Id == HoldId do
				                FireCallback(true)
				                task.wait(KInfo.HoldInterval or 0)
				            end
				        end)
				    end
				
				    local function StopHold()
				        if not Holding then return end
				        Holding = false
				        HoldId += 1
				        Active = false
				        FireCallback(false)
				    end
				
				    local function FireChanged()
				        Kortonic:QueueSave()
				
				        if KInfo.ChangedCallback then
				            task.spawn(KInfo.ChangedCallback, Key, Mode)
				        end
				
				        for _, Func in ipairs(ChangedFuncs) do
				            task.spawn(Func, Key, Mode)
				        end
				    end
				
				    local function Pressed()
				        if not Label.Visible then return end
				
				        if KInfo.Clicked then
				            task.spawn(KInfo.Clicked)
				        end
				
				        for _, Func in ipairs(ClickedFuncs) do
				            task.spawn(Func)
				        end
				
				        if Mode == "Toggle" then
				            Apply(not Active)
				        elseif Mode == "Hold" then
				            StartHold()
				        elseif Mode == "Press" then
				            FireCallback(true)
				        end
				    end
				
				    local function Released()
				        if Mode == "Hold" then
				            StopHold()
				        elseif Mode == "Release" then
				            if not Label.Visible then return end
				            FireCallback(true)
				        end
				    end
				
				    local function Matches(Input)
				        if Key == "None" then return false end
				
				        if Input.UserInputType == Enum.UserInputType.Keyboard then
				            return Input.KeyCode.Name == Key
				        end
				
				        return MouseNames[Input.UserInputType] == Key
				    end
				
				    local function SetKey(NewKey, Silent)
				        StopHold()
				
				        Key = Parse(NewKey)
				        Keybind.Value = Key
				        Display()
				
				        if not Silent then
				            FireChanged()
				        end
				    end
				
				    local function SetMode(NewMode, Silent)
				        NewMode = ParseMode(NewMode)
				
				        if not NewMode or NewMode == Mode then return end
				
				        local Old = Mode
				
				        if Old == "Hold" then StopHold() end
				
				        Mode = NewMode
				        Keybind.Mode = Mode
				
				        if Mode == "Always" then
				            Apply(true)
				        else
				            Apply(false)
				        end
				
				        if not Silent then
				            FireChanged()
				        end
				    end

                    local Entry = { Keybind = Keybind }

				    function Entry.GetKey() return Key end
				    function Entry.GetName() return LabelText.Text end
				    function Entry.Clear() Keybind:SetKey("None") end

				    table.insert(KeybindRegistry, Entry)

				    local function TryAssign(NewKey)
				        NewKey = Parse(NewKey)

				        local Conflicts = Do.FindConflicts(NewKey, Entry)

				        if #Conflicts == 0 then
				            SetKey(NewKey)
				            return
				        end

				        Display()

				        local Names = {}
				        for _, C in ipairs(Conflicts) do
				            table.insert(Names, C.GetName())
				        end

				        ShowDialog({
				            Title = "Keybind already assigned",
				            Description = "This binding is also assigned to: " .. table.concat(Names, ", ") .. ". What would you like to do?",
				            OutsideClickDismiss = true,
				            Buttons = {
				                { Text = "Cancel" },
				                {
				                    Text = "Replace",
				                    Primary = true,
				                    Callback = function()
				                        for _, C in ipairs(Conflicts) do C.Clear() end
				                        SetKey(NewKey)
				                    end,
				                },
				                { Text = "Keep Both", Callback = function() SetKey(NewKey) end },
				            },
				        })
				    end
				
				    local function OpenMenu()
				        if CloseMenu then return end
				
				        local Overlay = Instance.new("TextButton")
				        Overlay.AutoButtonColor = false
				        Overlay.BackgroundTransparency = 1
				        Overlay.BorderSizePixel = 0
				        Overlay.Size = UDim2.fromScale(1, 1)
				        Overlay.Text = ""
				        Overlay.ZIndex = 50
				        Overlay.Parent = SG
				
				        local Origin = Overlay.AbsolutePosition
				
				        local Menu = Instance.new("Frame")
				        Menu.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
				        Menu.BorderSizePixel = 0
				        Menu.Position = UDim2.fromOffset(
				            KeyFrame.AbsolutePosition.X + KeyFrame.AbsoluteSize.X - 90 - Origin.X,
				            KeyFrame.AbsolutePosition.Y + KeyFrame.AbsoluteSize.Y + 4 - Origin.Y
				        )
				        Menu.Size = UDim2.fromOffset(90, #Modes * 22 + (#Modes - 1) * 2 + 8)
				        Menu.ZIndex = 51
				        Menu.Parent = Overlay
				
				        local MenuCorner = Instance.new("UICorner")
				        MenuCorner.CornerRadius = UDim.new(0, 4)
				        MenuCorner.Parent = Menu
				
				        local MenuStroke = Instance.new("UIStroke")
				        MenuStroke.Color = Color3.fromRGB(50, 50, 50)
				        MenuStroke.Parent = Menu
				
				        local MenuPadding = Instance.new("UIPadding")
				        MenuPadding.PaddingTop = UDim.new(0, 4)
				        MenuPadding.PaddingBottom = UDim.new(0, 4)
				        MenuPadding.PaddingLeft = UDim.new(0, 4)
				        MenuPadding.PaddingRight = UDim.new(0, 4)
				        MenuPadding.Parent = Menu
				
				        local MenuLayout = Instance.new("UIListLayout")
				        MenuLayout.SortOrder = Enum.SortOrder.LayoutOrder
				        MenuLayout.Padding = UDim.new(0, 2)
				        MenuLayout.Parent = Menu
				
				        for Index, ModeName in ipairs(Modes) do
				            local Selected = ModeName == Mode
				
				            local Row = Instance.new("TextButton")
				            Row.AutoButtonColor = false
				            Row.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
				            Row.BackgroundTransparency = Selected and 0.8 or 1
				            Row.BorderSizePixel = 0
				            Row.FontFace = Font.fromEnum(Enum.Font.SourceSans)
				            Row.LayoutOrder = Index
				            Row.Size = UDim2.new(1, 0, 0, 22)
				            Row.Text = ModeName
				            Row.TextColor3 = Selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
				            Row.TextSize = 14
				            Row.TextXAlignment = Enum.TextXAlignment.Left
				            Row.TextYAlignment = Enum.TextYAlignment.Center
				            Row.ZIndex = 52
				            Row.Parent = Menu
				
				            local RowCorner = Instance.new("UICorner")
				            RowCorner.CornerRadius = UDim.new(0, 4)
				            RowCorner.Parent = Row
				
				            local RowPadding = Instance.new("UIPadding")
				            RowPadding.PaddingLeft = UDim.new(0, 8)
				            RowPadding.Parent = Row
				
				            Row.MouseEnter:Connect(function()
				                if ModeName ~= Mode then
				                    Do.Tween(Row, { BackgroundTransparency = 0.9 }, 0.2)
				                end
				            end)
				
				            Row.MouseLeave:Connect(function()
				                if ModeName ~= Mode then
				                    Do.Tween(Row, { BackgroundTransparency = 1 }, 0.2)
				                end
				            end)
				
				            Row.Activated:Connect(function()
				                SetMode(ModeName)
				                CloseMenu()
				            end)
				        end
				
				        CloseMenu = function()
				            CloseMenu = nil
				            Overlay:Destroy()
				        end
				
				        Overlay.Activated:Connect(function()
				            CloseMenu()
				        end)
				
				        Overlay.MouseButton2Click:Connect(function()
				            CloseMenu()
				        end)
				    end
				
				    table.insert(Connection, KeyBtn.MouseEnter:Connect(function()
				        Hovering = true
				    end))
				
				    table.insert(Connection, KeyBtn.MouseLeave:Connect(function()
				        Hovering = false
				    end))
				
				    table.insert(Connection, KeyBtn.Activated:Connect(function()
				        Picking = not Picking
				        Display()
				    end))
				
				    table.insert(Connection, KeyBtn.MouseButton2Click:Connect(function()
				        Picking = false
				        Display()
				        OpenMenu()
				    end))
				
				    table.insert(Connection, InputService.InputBegan:Connect(function(Input, Processed)
				        if Picking then
				            local KeyName
				
				            if Input.UserInputType == Enum.UserInputType.Keyboard then
				                local Cancel = Input.KeyCode == Enum.KeyCode.Escape or Input.KeyCode == Enum.KeyCode.Backspace
				                KeyName = Cancel and "None" or Input.KeyCode.Name
				            elseif MouseNames[Input.UserInputType] then
				                if Hovering and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.MouseButton2) then
				                    return
				                end
				
				                KeyName = MouseNames[Input.UserInputType]
				            else
				                return
				            end
				
				            Picking = false
				            TryAssign(KeyName)
				            return
				        end
				
				        if Processed or not Matches(Input) then return end
				
				        Pressed()
				    end))
				
				    table.insert(Connection, InputService.InputEnded:Connect(function(Input)
				        if Picking or not Matches(Input) then return end
				
				        Released()
				    end))
				
				    if Mode == "Always" then
				        Apply(true)
				    end
				
				    function Keybind:GetState()
				        return Active
				    end
				
				    function Keybind:Reset()
				        StopHold()
				        Apply(false)
				    end
				
				    function Keybind:SetValue(Data)
				        SetKey(Data, true)
				    end
				
				    function Keybind:SetMode(m)
				        SetMode(m)
				    end
				
				    function Keybind:SetKey(k)
				        SetKey(k)
				    end
				
				    function Keybind:SetVisible(v)
				        KeyFrame.Visible = v == true
				    end
				
				    function Keybind:OnClick(Func)
				        if type(Func) == "function" then
				            table.insert(ClickedFuncs, Func)
				        end
				    end
				
				    function Keybind:OnChanged(Func)
				        if type(Func) == "function" then
				            table.insert(ChangedFuncs, Func)
				        end
				    end

                    function Keybind:AddColorPicker(Name, Table)
                        return Label:AddColorPicker(Name, Table)
                    end

				    Label.Keybind = Keybind
				
				    if Name then
				        Kortonic.Keybinds[Name] = Keybind
				        Kortonic[Name] = Keybind
				    end
				
				    return Keybind
				end
			
			    return Label
			end

            function GroupBox:AddParagraph(Info)
                local Paragraph = {}

                local Alignments = {
                    Left = Enum.TextXAlignment.Left,
                    Center = Enum.TextXAlignment.Center,
                    Right = Enum.TextXAlignment.Right,
                }

                local ParagraphFrame = Instance.new("Frame")
                ParagraphFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                ParagraphFrame.BackgroundTransparency = 1
                ParagraphFrame.BorderSizePixel = 0
                ParagraphFrame.Size = UDim2.new(1, -8, 0, 0)
                ParagraphFrame.AutomaticSize = Enum.AutomaticSize.Y
                ParagraphFrame.Parent = Content

                local ParagraphCorner = Instance.new("UICorner")
                ParagraphCorner.CornerRadius = UDim.new(0, 4)
                ParagraphCorner.Parent = ParagraphFrame

                local ParagraphOutline = Instance.new("UIStroke")
                ParagraphOutline.Color = Color3.fromRGB(50, 50, 50)
                ParagraphOutline.Parent = ParagraphFrame

                local ParagraphPadding = Instance.new("UIPadding")
                ParagraphPadding.PaddingTop = UDim.new(0, 6)
                ParagraphPadding.PaddingBottom = UDim.new(0, 6)
                ParagraphPadding.PaddingLeft = UDim.new(0, 8)
                ParagraphPadding.PaddingRight = UDim.new(0, 8)
                ParagraphPadding.Parent = ParagraphFrame

                local ParagraphText = Instance.new("TextLabel")
                ParagraphText.BackgroundTransparency = 1
                ParagraphText.BorderSizePixel = 0
                ParagraphText.Size = UDim2.new(1, 0, 0, 0)
                ParagraphText.AutomaticSize = Enum.AutomaticSize.Y
                ParagraphText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                ParagraphText.Text = Info.Text or "Paragraph"
                ParagraphText.TextColor3 = Color3.fromRGB(255, 255, 255)
                ParagraphText.TextSize = 16
                ParagraphText.TextWrapped = true
                ParagraphText.RichText = true
                ParagraphText.TextXAlignment = Alignments[Info.Position] or Enum.TextXAlignment.Left
                ParagraphText.TextYAlignment = Enum.TextYAlignment.Top
                ParagraphText.Parent = ParagraphFrame

                function Paragraph:SetText(v)
                    ParagraphText.Text = v
                end

                function Paragraph:SetPosition(v)
                    ParagraphText.TextXAlignment = Alignments[v] or Enum.TextXAlignment.Left
                end

                function Paragraph:SetVisible(v)
                    ParagraphFrame.Visible = v
                end

                return Paragraph
            end

            function GroupBox:AddPortrait(Info)
                local Portrait = {}

                local PortraitFrame

                if not Info.BackgroundImage then
                    PortraitFrame = Instance.new("Frame")
                    PortraitFrame.BackgroundColor3 = Info.BackgroundColor or Color3.fromRGB(30, 30, 30)
                    PortraitFrame.BackgroundTransparency = 0
                else
                    PortraitFrame = Instance.new("ImageLabel")
                    PortraitFrame.BackgroundTransparency = 1
                    PortraitFrame.Image = Info.BackgroundImage
                    PortraitFrame.ScaleType = Enum.ScaleType.Crop
                end

                PortraitFrame.BorderSizePixel = 0
                PortraitFrame.Size = UDim2.new(1, 0, 0, 180)
                PortraitFrame.ClipsDescendants = true
                PortraitFrame.Parent = Content

                local PortraitCorner = Instance.new("UICorner")
                PortraitCorner.CornerRadius = UDim.new(0, 4)
                PortraitCorner.Parent = PortraitFrame

                local PortraitOutline = Instance.new("UIStroke")
                PortraitOutline.Color = Color3.fromRGB(50, 50, 50)
                PortraitOutline.Parent = PortraitFrame

                local PortraitImage = Instance.new("ImageLabel")
                PortraitImage.BackgroundTransparency = 1
                PortraitImage.BorderSizePixel = 0
                PortraitImage.Size = UDim2.fromScale(1, 1)
                PortraitImage.Image = Info.Image or ""
                PortraitImage.ScaleType = Enum.ScaleType.Crop
                PortraitImage.Parent = PortraitFrame

                local PortraitImageCorner = Instance.new("UICorner")
                PortraitImageCorner.CornerRadius = UDim.new(0, 4)
                PortraitImageCorner.Parent = PortraitImage

                function Portrait:SetImage(v)
                    PortraitImage.Image = v
                end

                function Portrait:SetBackgroundImage(v)
                    if not PortraitFrame:IsA("ImageLabel") then return end
                    PortraitFrame.Image = v
                end

                function Portrait:SetBackgroundColor(v)
                    if PortraitFrame:IsA("ImageLabel") then return end
                    PortraitFrame.BackgroundColor3 = v
                end

                return Portrait
            end

            function GroupBox:AddViewport(Info)
                local Viewport = {}

                local ViewportHolder = Instance.new("Frame")
                ViewportHolder.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                ViewportHolder.BorderSizePixel = 0
                ViewportHolder.Size = UDim2.new(1, 0, 0, 180)
                ViewportHolder.ClipsDescendants = true
                ViewportHolder.Parent = Content

                local ViewportCorner = Instance.new("UICorner")
                ViewportCorner.CornerRadius = UDim.new(0, 4)
                ViewportCorner.Parent = ViewportHolder

                local ViewportOutline = Instance.new("UIStroke")
                ViewportOutline.Color = Color3.fromRGB(50, 50, 50)
                ViewportOutline.Parent = ViewportHolder

                local ViewportFrame = Instance.new("ViewportFrame")
                ViewportFrame.BackgroundTransparency = 1
                ViewportFrame.BorderSizePixel = 0
                ViewportFrame.Size = UDim2.fromScale(1, 1)
                ViewportFrame.Ambient = Color3.fromRGB(200, 200, 200)
                ViewportFrame.LightColor = Color3.fromRGB(255, 255, 255)
                ViewportFrame.LightDirection = Vector3.new(-1, -1, -1)
                ViewportFrame.Parent = ViewportHolder

                local WorldModel = Instance.new("WorldModel")
                WorldModel.Parent = ViewportFrame

                local ViewportCamera = Instance.new("Camera")
                ViewportCamera.FieldOfView = 50
                ViewportCamera.Parent = ViewportFrame
                ViewportFrame.CurrentCamera = ViewportCamera

                local DragBTN = Instance.new("TextButton")
                DragBTN.BackgroundTransparency = 1
                DragBTN.BorderSizePixel = 0
                DragBTN.Size = UDim2.fromScale(1, 1)
                DragBTN.Text = ""
                DragBTN.ZIndex = 2
                DragBTN.Parent = ViewportHolder

                local Yaw, Pitch, Zoom, Distance = math.pi, 0, 1, 10
                local Dragging, LastPosition = false, Vector2.zero
                local Source, Clone, Main = nil, nil, nil
                local Pairs, PlayerConnections, Token = {}, {}, 0
                local Pending, Building, LastBuild, Tracked = false, false, 0, {}

                table.insert(Connection, DragBTN.InputBegan:Connect(function(Input)
                    if not Info.CameraEnabled then return end

                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                        Dragging = true
                        LastPosition = Vector2.new(Input.Position.X, Input.Position.Y)
                    end
                end))

                table.insert(Connection, InputService.InputEnded:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then Dragging = false end
                end))

                table.insert(Connection, InputService.InputChanged:Connect(function(Input)
                    if Dragging and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
                        local Position = Vector2.new(Input.Position.X, Input.Position.Y)
                        local Delta = Position - LastPosition
                        LastPosition = Position
                        Yaw = Yaw - Delta.X * 0.01
                        Pitch = math.clamp(Pitch - Delta.Y * 0.01, -1.2, 1.2)
                    end
                end))

                table.insert(Connection, DragBTN.MouseWheelForward:Connect(function()
                    if Info.CameraEnabled then Zoom = math.clamp(Zoom * 0.9, 0.05, 3) end
                end))

                table.insert(Connection, DragBTN.MouseWheelBackward:Connect(function()
                    if Info.CameraEnabled then Zoom = math.clamp(Zoom * 1.1, 0.05, 3) end
                end))

                table.insert(Connection, Rs.PreRender:Connect(function()
                    if not Clone or not Main or not Main.Parent then return end

                    if Info.UpdateModel and Source and Source:IsDescendantOf(game) then
                        for _, Pair in ipairs(Pairs) do
                            if Pair[1].Parent and Pair[2].Parent then
                                Pair[2].CFrame = Pair[1].CFrame
                            end
                        end
                    end

                    local Center = Main.Position
                    local Rotation = CFrame.fromOrientation(Pitch, Yaw, 0)
                    local CameraDistance = Distance * Zoom

                    ViewportCamera.CFrame = CFrame.lookAt(Center - Rotation.LookVector * CameraDistance, Center)
                end))

                local function Build(Target, Keep)
                    if Clone then Clone:Destroy() end

                    Clone, Source, Main, Pairs = nil, nil, nil, {}
                    Tracked = {}

                    if not Target then return end

                    local IsContainer = Target:IsA("Workspace") or Target:IsA("Folder")
                    local Roots = {}

                    if IsContainer then
                        for _, Child in ipairs(Target:GetChildren()) do
                            if not Child:IsA("Terrain") and not Child:IsA("Camera") then
                                table.insert(Roots, Child)
                            end
                        end
                    else
                        Roots[1] = Target
                    end

                    for _, Root in ipairs(Roots) do
                        Root.Archivable = true
                        for _, Descendant in ipairs(Root:GetDescendants()) do Descendant.Archivable = true end
                    end

                    local ToDestroy = {}

                    local function Link(SourceObject, CloneObject)
                        if SourceObject.ClassName ~= CloneObject.ClassName then return end

                        if SourceObject:IsA("BasePart") then
                            Tracked[SourceObject] = true
                            table.insert(Pairs, { SourceObject, CloneObject })
                        elseif SourceObject:IsA("LuaSourceContainer") or SourceObject:IsA("Sound") then
                            table.insert(ToDestroy, CloneObject)
                            return
                        end

                        local SourceChildren = SourceObject:GetChildren()
                        local CloneChildren = CloneObject:GetChildren()

                        for i, SourceChild in ipairs(SourceChildren) do
                            local CloneChild = CloneChildren[i]
                            if CloneChild and CloneChild.Name == SourceChild.Name then
                                Link(SourceChild, CloneChild)
                            end
                        end
                    end

                    local NewClone

                    if IsContainer then
                        NewClone = Instance.new("Model")

                        for _, Root in ipairs(Roots) do
                            local RootClone = Root:Clone()
                            if RootClone then
                                RootClone.Parent = NewClone
                                Link(Root, RootClone)
                            end
                        end
                    else
                        NewClone = Target:Clone()
                        if NewClone then Link(Target, NewClone) end
                    end

                    if not NewClone then return end

                    if not IsContainer and not Info.UpdateModel then
                        local CloneHuman = NewClone:WaitForChild("Humanoid", 5)
                        local CloneHead = NewClone:WaitForChild("Head", 5)
                        if CloneHuman and CloneHead then
                            CloneHuman.PlatformStand = true
                        end
                    end

                    for _, Object in ipairs(ToDestroy) do Object:Destroy() end

                    for _, Object in ipairs(NewClone:GetDescendants()) do
                        if Object:IsA("BasePart") then Object.Anchored = true end
                    end

                    if NewClone:IsA("BasePart") then NewClone.Anchored = true end

                    if #Pairs == 0 then
                        NewClone:Destroy()
                        return
                    end

                    Main = NewClone:IsA("BasePart") and NewClone or NewClone:IsA("Model") and NewClone.PrimaryPart

                    if not Main then
                        local Center = NewClone:IsA("Model") and NewClone:GetBoundingBox().Position or Pairs[1][2].Position
                        local Closest = math.huge

                        for _, Pair in ipairs(Pairs) do
                            local Magnitude = (Pair[2].Position - Center).Magnitude
                            if Magnitude < Closest then Closest, Main = Magnitude, Pair[2] end
                        end
                    end

                    if not Keep then ViewportFrame.ImageTransparency = 1 end
                    NewClone.Parent = WorldModel

                    if not Keep then
                        local Size = NewClone:IsA("Model") and NewClone:GetExtentsSize() or Main.Size
                        Distance = (Size.Magnitude / 2) / math.sin(math.rad(ViewportCamera.FieldOfView / 2))
                        Zoom = 1
                    end

                    Source, Clone = Target, NewClone

                    if not Keep then
                        Do.Tween(ViewportFrame, { ImageTransparency = 0 }, 0.3)
                    end
                end

                local function VisiblePart(Part)
                    return Part:IsA("BasePart") and Part.Transparency < 1
                end

                local function IsVisual(Object)
                    if Object:IsA("BasePart") then
                        return Object.Transparency < 1
                    end

                    if Object:IsA("Model") then
                        for _, Descendant in ipairs(Object:GetDescendants()) do
                            if VisiblePart(Descendant) then return true end
                        end
                        return false
                    end

                    if Object:IsA("DataModelMesh") then
                        return Object.Parent ~= nil and VisiblePart(Object.Parent)
                    end

                    if Object:IsA("Decal") or Object:IsA("Texture") then
                        return Object.Transparency < 1 and Object.Parent ~= nil and VisiblePart(Object.Parent)
                    end

                    if Object:IsA("SurfaceAppearance") then
                        return Object.Parent ~= nil and VisiblePart(Object.Parent)
                    end

                    return false
                end

                local function Queue(Id, Target)
                    if Pending then return end

                    Pending = true

                    local Delay = math.max(0.25, 1 - (os.clock() - LastBuild))

                    task.delay(Delay, function()
                        Pending = false

                        if Id ~= Token then return end

                        if Building then
                            Queue(Id, Target)
                            return
                        end

                        Building = true
                        pcall(Build, Target, true)
                        Building = false
                        LastBuild = os.clock()
                    end)
                end

                local function Watch(Id, Target)
                    local function Added(Object)
                        if Object:IsA("Terrain") or Object:IsA("Camera") then return end
                        if Object:FindFirstAncestorOfClass("Camera") then return end
                        if not IsVisual(Object) then return end

                        Queue(Id, Target)
                    end

                    local function Removed(Object)
                        if not Object:IsA("BasePart") then return end
                        if not Tracked[Object] then return end

                        Queue(Id, Target)
                    end

                    local AddedConnection = Target.DescendantAdded:Connect(Added)
                    local RemovedConnection = Target.DescendantRemoving:Connect(Removed)

                    table.insert(PlayerConnections, AddedConnection)
                    table.insert(PlayerConnections, RemovedConnection)
                    table.insert(Connection, AddedConnection)
                    table.insert(Connection, RemovedConnection)
                end

                function Viewport:SetInstance(Target)
                    Token = Token + 1
                    local Id = Token

                    Pending = false

                    for _, Connected in ipairs(PlayerConnections) do Connected:Disconnect() end
                    PlayerConnections = {}

                    Build(nil)

                    local Player = Target and (Target:IsA("Player") and Target or game:GetService("Players"):GetPlayerFromCharacter(Target))

                    if not Player and Target then
                        Build(Target)
                        Watch(Id, Target)
                    end

                    local function Load(Character)
                        if not Character or not Character:WaitForChild("HumanoidRootPart", 5) then return end
                        repeat task.wait() until Character:FindFirstChild("Handle", true) and Player:HasAppearanceLoaded()
                        if Id == Token and Player.Character == Character then
                            Build(Character)
                            Watch(Id, Character)
                        end
                    end

                    if Player then
                        table.insert(PlayerConnections, Player.CharacterAdded:Connect(function(Character)
                            task.spawn(Load, Character)
                        end))
                        table.insert(PlayerConnections, Player.CharacterRemoving:Connect(function() Build(nil) end))

                        for _, Connected in ipairs(PlayerConnections) do table.insert(Connection, Connected) end

                        task.spawn(Load, Player.Character)
                    end
                end

                function Viewport:SetUpdateModel(State) Info.UpdateModel = State == true end

                function Viewport:SetCameraEnabled(State)
                    Info.CameraEnabled = State == true
                    if not Info.CameraEnabled then Dragging = false end
                end

                function Viewport:SetVisible(State) ViewportHolder.Visible = State end

                if Info.Instance then Viewport:SetInstance(Info.Instance) end

                return Viewport
            end

            function GroupBox:AddDropdown(Name, Info)
                if type(Name) == "table" then
                    Info = Name
                    Name = nil
                end

                Info = Info or {}

                local Dropdown = {}

                local Multi = Info.Multi == true
                local Searchable = Info.Searchable == true
                local IsPlayer = Info.SpecialType == "Player"
                local MaxRows = Info.MaxVisibleDropdownItems or 8
                local Disabled = Info.Disabled == true

                local Entries, Lookup = {}, {}
                local DisabledRaw = Info.DisabledValues and table.clone(Info.DisabledValues) or {}
                local DisabledSet = {}
                local Images = Info.ValueImages and table.clone(Info.ValueImages) or {}
                local Thumbs = {}
                local Changed = {}
                local Rows = {}
                local RowConnections = {}

                local SelectedKey
                local SelectedMap = {}
                local Open = false
                local ListHeight = 22
                local ListY = Searchable and 61 or 33

                Dropdown.Values = Info.Values and table.clone(Info.Values) or {}
                Dropdown.Value = Multi and {} or nil
                Dropdown.IsPlayer = IsPlayer

                local DropdownFrame = Instance.new("Frame")
                DropdownFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                DropdownFrame.BackgroundTransparency = 1
                DropdownFrame.BorderSizePixel = 0
                DropdownFrame.ClipsDescendants = true
                DropdownFrame.Size = UDim2.new(1, -8, 0, 26)
                DropdownFrame.ClipsDescendants = true
                DropdownFrame.Visible = Info.Visible ~= false
                DropdownFrame.Parent = Content

                local DropdownCorner = Instance.new("UICorner")
                DropdownCorner.CornerRadius = UDim.new(0, 4)
                DropdownCorner.Parent = DropdownFrame

                local DropdownOutline = Instance.new("UIStroke")
                DropdownOutline.Color = Color3.fromRGB(50, 50, 50)
                DropdownOutline.Parent = DropdownFrame

                local Header = Instance.new("Frame")
                Header.BackgroundTransparency = 1
                Header.BorderSizePixel = 0
                Header.Size = UDim2.new(1, 0, 0, 26)
                Header.Parent = DropdownFrame

                local TextLeft = Info.Icon and 32 or 8

                if Info.Icon then
                    local DropdownIcon = Instance.new("ImageLabel")
                    DropdownIcon.AnchorPoint = Vector2.new(0, 0.5)
                    DropdownIcon.BackgroundTransparency = 1
                    DropdownIcon.BorderSizePixel = 0
                    DropdownIcon.Position = UDim2.new(0, 8, 0.5, 0)
                    DropdownIcon.Size = UDim2.fromOffset(18, 18)
                    DropdownIcon.Parent = Header

                    if OnlineFetchIcons and OnlineIcons then
                        local Success, Asset = pcall(OnlineIcons.GetAsset, Info.Icon)

                        if Success and Asset then
                            DropdownIcon.Image = Asset.Url
                            DropdownIcon.ImageRectSize = Asset.ImageRectSize
                            DropdownIcon.ImageRectOffset = Asset.ImageRectOffset
                        else
                            DropdownIcon.Image = Info.Icon
                        end
                    else
                        DropdownIcon.Image = Info.Icon
                    end
                end

                local DropdownText = Instance.new("TextLabel")
                DropdownText.BackgroundTransparency = 1
                DropdownText.BorderSizePixel = 0
                DropdownText.Position = UDim2.fromOffset(TextLeft, 0)
                DropdownText.Size = UDim2.new(0.5, -TextLeft, 1, 0)
                DropdownText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                DropdownText.Text = Info.Text or "Dropdown"
                DropdownText.TextColor3 = Color3.fromRGB(255, 255, 255)
                DropdownText.TextSize = 16
                DropdownText.TextTruncate = Enum.TextTruncate.AtEnd
                DropdownText.RichText = true
                DropdownText.TextXAlignment = Enum.TextXAlignment.Left
                DropdownText.Parent = Header

                local ValueText = Instance.new("TextLabel")
                ValueText.AnchorPoint = Vector2.new(1, 0)
                ValueText.BackgroundTransparency = 1
                ValueText.BorderSizePixel = 0
                ValueText.Position = UDim2.new(1, -28, 0, 0)
                ValueText.Size = UDim2.new(0.5, -28, 1, 0)
                ValueText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                ValueText.Text = "None"
                ValueText.TextColor3 = Color3.fromRGB(50, 50, 50)
                ValueText.TextSize = 14
                ValueText.TextTruncate = Enum.TextTruncate.AtEnd
                ValueText.RichText = true
                ValueText.TextXAlignment = Enum.TextXAlignment.Right
                ValueText.Parent = Header

                local Arrow = Instance.new("ImageLabel")
                Arrow.AnchorPoint = Vector2.new(1, 0.5)
                Arrow.BackgroundTransparency = 1
                Arrow.BorderSizePixel = 0
                Arrow.Position = UDim2.new(1, -4, 0.5, 0)
                Arrow.Size = UDim2.fromOffset(20, 20)
                Arrow.Image = "rbxassetid://10709791437"
                Arrow.ImageColor3 = Color3.fromRGB(255, 255, 255)
                Arrow.Rotation = 270
                Arrow.Parent = Header

                local HeaderBTN = Instance.new("TextButton")
                HeaderBTN.BackgroundTransparency = 1
                HeaderBTN.BorderSizePixel = 0
                HeaderBTN.Size = UDim2.fromScale(1, 1)
                HeaderBTN.Text = ""
                HeaderBTN.ZIndex = 2
                HeaderBTN.Parent = Header

                local HeaderLine = Instance.new("Frame")
                HeaderLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                HeaderLine.BorderSizePixel = 0
                HeaderLine.Position = UDim2.fromOffset(0, 26)
                HeaderLine.Size = UDim2.new(1, 0, 0, 1)
                HeaderLine.Parent = DropdownFrame

                local SearchTextBox = Instance.new("TextBox")
                SearchTextBox.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                SearchTextBox.BorderSizePixel = 0
                SearchTextBox.ClearTextOnFocus = false
                SearchTextBox.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                SearchTextBox.PlaceholderColor3 = Color3.fromRGB(50, 50, 50)
                SearchTextBox.PlaceholderText = "Search..."
                SearchTextBox.Position = UDim2.fromOffset(6, 33)
                SearchTextBox.Size = UDim2.new(1, -12, 0, 24)
                SearchTextBox.Text = ""
                SearchTextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
                SearchTextBox.TextSize = 15
                SearchTextBox.TextXAlignment = Enum.TextXAlignment.Left
                SearchTextBox.Visible = Searchable
                SearchTextBox.Parent = DropdownFrame

                local SearchCorner = Instance.new("UICorner")
                SearchCorner.CornerRadius = UDim.new(0, 4)
                SearchCorner.Parent = SearchTextBox

                local SearchPadding = Instance.new("UIPadding")
                SearchPadding.PaddingLeft = UDim.new(0, 8)
                SearchPadding.PaddingRight = UDim.new(0, 8)
                SearchPadding.Parent = SearchTextBox

                local ListFrame = Instance.new("ScrollingFrame")
                ListFrame.Active = true
                ListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
                ListFrame.BackgroundTransparency = 1
                ListFrame.BorderSizePixel = 0
                ListFrame.CanvasSize = UDim2.fromScale(0, 0)
                ListFrame.Position = UDim2.fromOffset(6, ListY)
                ListFrame.ScrollBarImageColor3 = Color3.fromRGB(50, 50, 50)
                ListFrame.ScrollBarThickness = 3
                ListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
                ListFrame.Size = UDim2.new(1, -12, 0, ListHeight)
                ListFrame.Parent = DropdownFrame

                local ListLayout = Instance.new("UIListLayout")
                ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
                ListLayout.Padding = UDim.new(0, 2)
                ListLayout.Parent = ListFrame

                local Select, Close

                local function Resolve(Value)
                    if Value == nil then return nil end
                    if Lookup[Value] then return Value end

                    if type(Value) == "number" then
                        local Index = 0

                        for _, E in ipairs(Entries) do
                            if not E.Divider then
                                Index += 1
                                if Index == Value then return E.Key end
                            end
                        end
                    end

                    for _, E in ipairs(Entries) do
                        if not E.Divider and E.Label == Value then return E.Key end
                    end

                    return nil
                end

                local function ToMap(Value)
                    local Map = {}

                    if type(Value) == "table" then
                        if Value[1] ~= nil then
                            for _, X in ipairs(Value) do
                                local K = Resolve(X)
                                if K ~= nil then Map[K] = true end
                            end
                        else
                            for X, On in pairs(Value) do
                                if On then
                                    local K = Resolve(X)
                                    if K ~= nil then Map[K] = true end
                                end
                            end
                        end
                    elseif Value ~= nil then
                        local K = Resolve(Value)
                        if K ~= nil then Map[K] = true end
                    end

                    return Map
                end

                local function Normalize(Exclude)
                    table.clear(Entries)
                    table.clear(Lookup)

                    if IsPlayer then
                        local List = {}

                        for _, P in ipairs(Players:GetPlayers()) do
                            if P ~= Exclude and not (Info.ExcludeLocalPlayer and P == Player) then
                                table.insert(List, P)
                            end
                        end

                        table.sort(List, function(a, b)
                            return a.Name:lower() < b.Name:lower()
                        end)

                        for _, P in ipairs(List) do
                            local E = { Key = P, Label = "@" .. P.Name .. " | " .. P.DisplayName, UserId = P.UserId }
                            table.insert(Entries, E)
                            Lookup[P] = E
                        end
                    elseif Dropdown.Values[1] ~= nil then
                        for _, V in ipairs(Dropdown.Values) do
                            local E = { Key = V, Label = tostring(V) }
                            table.insert(Entries, E)
                            Lookup[V] = E
                        end
                    else
                        local Keys = {}

                        for K in pairs(Dropdown.Values) do
                            table.insert(Keys, K)
                        end

                        table.sort(Keys, function(a, b)
                            return tostring(Dropdown.Values[a]):lower() < tostring(Dropdown.Values[b]):lower()
                        end)

                        for _, K in ipairs(Keys) do
                            local E = { Key = K, Label = tostring(Dropdown.Values[K]) }
                            table.insert(Entries, E)
                            Lookup[K] = E
                        end
                    end

                    table.clear(DisabledSet)

                    for _, D in ipairs(DisabledRaw) do
                        local K = Resolve(D)
                        if K ~= nil then DisabledSet[K] = true end
                    end
                end

                local function Prune()
                    local Pruned = false

                    if Multi then
                        for K in pairs(SelectedMap) do
                            if not Lookup[K] then
                                SelectedMap[K] = nil
                                Pruned = true
                            end
                        end
                    elseif SelectedKey ~= nil and not Lookup[SelectedKey] then
                        SelectedKey = nil
                        Pruned = true
                    end

                    return Pruned
                end

                local function EnsureSelection()
                    if Multi or SelectedKey ~= nil then return end

                    for _, E in ipairs(Entries) do
                        if not E.Divider and not DisabledSet[E.Key] then
                            SelectedKey = E.Key
                            return
                        end
                    end
                end

                local function Sync()
                    Dropdown.Value = Multi and table.clone(SelectedMap) or SelectedKey
                end

                local function Fire()
                    if Info.Callback then
                        task.spawn(Info.Callback, Dropdown.Value)
                    end

                    for _, Func in ipairs(Changed) do
                        task.spawn(Func, Dropdown.Value)
                    end
                    Kortonic:QueueSave()
                end

                local function IsSelected(Key)
                    if Multi then return SelectedMap[Key] == true end
                    return SelectedKey == Key
                end

                local function Format(Label, Mode)
                    local Func = Info.FormatValue

                    if Mode == "Display" and Info.FormatDisplayValue then Func = Info.FormatDisplayValue end
                    if Mode == "List" and Info.FormatListValue then Func = Info.FormatListValue end

                    if Func then
                        local Ok, Result = pcall(Func, Label)
                        if Ok and Result ~= nil then return tostring(Result) end
                    end

                    return Label
                end

                local function UpdateDisplay()
                    local Labels = {}

                    if Multi then
                        for _, E in ipairs(Entries) do
                            if not E.Divider and SelectedMap[E.Key] then
                                table.insert(Labels, Format(E.Label, "Display"))
                            end
                        end
                    elseif SelectedKey ~= nil and Lookup[SelectedKey] then
                        table.insert(Labels, Format(Lookup[SelectedKey].Label, "Display"))
                    end

                    ValueText.Text = #Labels > 0 and table.concat(Labels, ", ") or "None"
                    Do.Tween(ValueText, { TextColor3 = #Labels > 0 and Color3.fromRGB(170, 170, 170) or Color3.fromRGB(50, 50, 50) }, 0.25)
                end

                local function Paint()
                    for Key, R in pairs(Rows) do
                        local Selected = IsSelected(Key)

                        Do.Tween(R.Row, { BackgroundTransparency = Selected and 0.8 or 1 }, 0.25)
                        Do.Tween(R.Check, { ImageTransparency = Selected and 0 or 1 }, 0.25)
                        Do.Tween(R.Label, {
                            TextColor3 = Selected and Color3.fromRGB(255, 255, 255) or R.Disabled and Color3.fromRGB(110, 110, 110) or Color3.fromRGB(200, 200, 200),
                        }, 0.25)
                    end
                end

                local function ApplyDisabled()
                    DropdownText.TextTransparency = Disabled and 0.5 or 0
                    ValueText.TextTransparency = Disabled and 0.5 or 0
                    Arrow.ImageTransparency = Disabled and 0.5 or 0
                end

                local function Resize(Duration)
                    local Target = Open and (ListY + ListHeight + 6) or 26
                    Do.Tween(DropdownFrame, { Size = UDim2.new(1, -8, 0, Target) }, Duration or 0.4)
                end

                local function Refresh()
                    for _, C in ipairs(RowConnections) do
                        C:Disconnect()
                    end

                    table.clear(RowConnections)
                    table.clear(Rows)

                    for _, Obj in ipairs(ListFrame:GetChildren()) do
                        if not Obj:IsA("UIListLayout") then Obj:Destroy() end
                    end

                    local Order = Entries

                    if not Info.KeepDisabledValuePosition then
                        Order = {}

                        local Enabled, Off = {}, {}

                        local function Flush()
                            for _, V in ipairs(Enabled) do table.insert(Order, V) end
                            for _, V in ipairs(Off) do table.insert(Order, V) end
                            table.clear(Enabled)
                            table.clear(Off)
                        end

                        for _, E in ipairs(Entries) do
                            if E.Divider then
                                Flush()
                                table.insert(Order, E)
                            elseif DisabledSet[E.Key] then
                                table.insert(Off, E)
                            else
                                table.insert(Enabled, E)
                            end
                        end

                        Flush()
                    end

                    local Query = Searchable and SearchTextBox.Text:lower() or ""
                    local Items = {}
                    local Pending

                    for _, E in ipairs(Order) do
                        if E.Divider then
                            Pending = E
                        elseif Query == "" or Format(E.Label, "List"):lower():find(Query, 1, true) then
                            if Pending then
                                table.insert(Items, Pending)
                                Pending = nil
                            end

                            table.insert(Items, E)
                        end
                    end

                    local Total = -2

                    for _, E in ipairs(Items) do
                        Total += (E.Divider and (E.Title and 18 or 8) or 22) + 2
                    end

                    if #Items == 0 then Total = 22 end

                    local MaxHeight = MaxRows * 24 - 2
                    local RowWidth = Total > MaxHeight and -8 or 0

                    ListHeight = math.min(Total, MaxHeight)
                    ListFrame.Size = UDim2.new(1, -12, 0, ListHeight)
                    ListFrame.CanvasPosition = Vector2.zero

                    if #Items == 0 then
                        local EmptyText = Instance.new("TextLabel")
                        EmptyText.BackgroundTransparency = 1
                        EmptyText.BorderSizePixel = 0
                        EmptyText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                        EmptyText.Size = UDim2.new(1, 0, 0, 22)
                        EmptyText.Text = Query == "" and "No values" or "No results"
                        EmptyText.TextColor3 = Color3.fromRGB(50, 50, 50)
                        EmptyText.TextSize = 15
                        EmptyText.Parent = ListFrame
                    end

                    for Index, E in ipairs(Items) do
                        if E.Divider then
                            local DividerFrame = Instance.new("Frame")
                            DividerFrame.BackgroundTransparency = 1
                            DividerFrame.BorderSizePixel = 0
                            DividerFrame.LayoutOrder = Index
                            DividerFrame.Size = UDim2.new(1, RowWidth, 0, E.Title and 18 or 8)
                            DividerFrame.Parent = ListFrame

                            local DividerLine = Instance.new("Frame")
                            DividerLine.AnchorPoint = E.Title and Vector2.new(0, 1) or Vector2.new(0, 0.5)
                            DividerLine.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                            DividerLine.BorderSizePixel = 0
                            DividerLine.Position = E.Title and UDim2.fromScale(0, 1) or UDim2.fromScale(0, 0.5)
                            DividerLine.Size = UDim2.new(1, 0, 0, 1)
                            DividerLine.Parent = DividerFrame

                            if E.Title then
                                local DividerText = Instance.new("TextLabel")
                                DividerText.BackgroundTransparency = 1
                                DividerText.BorderSizePixel = 0
                                DividerText.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
                                DividerText.Position = UDim2.fromOffset(4, 0)
                                DividerText.Size = UDim2.new(1, -4, 1, -3)
                                DividerText.Text = E.Title
                                DividerText.TextColor3 = Color3.fromRGB(140, 140, 140)
                                DividerText.TextSize = 13
                                DividerText.TextXAlignment = Enum.TextXAlignment.Left
                                DividerText.Parent = DividerFrame
                            end
                        else
                            local Selected = IsSelected(E.Key)
                            local Off = DisabledSet[E.Key] == true

                            local Row = Instance.new("TextButton")
                            Row.AutoButtonColor = false
                            Row.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
                            Row.BackgroundTransparency = Selected and 0.8 or 1
                            Row.BorderSizePixel = 0
                            Row.LayoutOrder = Index
                            Row.Size = UDim2.new(1, RowWidth, 0, 22)
                            Row.Text = ""
                            Row.Parent = ListFrame

                            local RowCorner = Instance.new("UICorner")
                            RowCorner.CornerRadius = UDim.new(0, 4)
                            RowCorner.Parent = Row

                            local TextLeft = 8
                            local ImageId = Images[E.Key] or Images[E.Label]

                            if ImageId or (IsPlayer and Info.EnablePlayerImages) then
                                local RowImage = Instance.new("ImageLabel")
                                RowImage.AnchorPoint = Vector2.new(0, 0.5)
                                RowImage.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                                RowImage.BackgroundTransparency = 1
                                RowImage.BorderSizePixel = 0
                                RowImage.Position = UDim2.new(0, 6, 0.5, 0)
                                RowImage.Size = UDim2.fromOffset(16, 16)
                                RowImage.Parent = Row

                                if ImageId then
								    Do.ApplyIcon(RowImage, ImageId)
								else
								    RowImage.ImageRectOffset = Vector2.zero
								    RowImage.ImageRectSize = Vector2.zero
								    RowImage.Image = Thumbs[E.UserId] or ""
								end

                                TextLeft = 28

                                if not ImageId and E.UserId and not Thumbs[E.UserId] then
                                    task.spawn(function()
                                        local Ok, Image = pcall(
                                            Players.GetUserThumbnailAsync,
                                            Players,
                                            E.UserId,
                                            Enum.ThumbnailType.HeadShot,
                                            Enum.ThumbnailSize.Size48x48
                                        )

                                        if Ok then
                                            Thumbs[E.UserId] = Image
                                            if RowImage.Parent then RowImage.Image = Image end
                                        end
                                    end)
                                end
                            end

                            local RowLabel = Instance.new("TextLabel")
                            RowLabel.AnchorPoint = Vector2.new(0, 0.5)
                            RowLabel.BackgroundTransparency = 1
                            RowLabel.BorderSizePixel = 0
                            RowLabel.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                            RowLabel.Position = UDim2.new(0, TextLeft, 0.5, 0)
                            RowLabel.RichText = true
                            RowLabel.Size = UDim2.new(1, -(TextLeft + 22), 0, 16)
                            RowLabel.Text = Format(E.Label, "List")
                            RowLabel.TextColor3 = Selected and Color3.fromRGB(255, 255, 255) or Off and Color3.fromRGB(110, 110, 110) or Color3.fromRGB(200, 200, 200)
                            RowLabel.TextSize = 14
                            RowLabel.TextTruncate = Enum.TextTruncate.AtEnd
                            RowLabel.TextXAlignment = Enum.TextXAlignment.Left
                            RowLabel.Parent = Row

                            local RowCheck = Instance.new("ImageLabel")
                            RowCheck.AnchorPoint = Vector2.new(1, 0.5)
                            RowCheck.BackgroundTransparency = 1
                            RowCheck.BorderSizePixel = 0
                            RowCheck.Image = "rbxassetid://10709790644"
                            RowCheck.ImageTransparency = Selected and 0 or 1
                            RowCheck.Position = UDim2.new(1, -6, 0.5, 0)
                            RowCheck.Size = UDim2.fromOffset(14, 14)
                            RowCheck.Parent = Row

                            Rows[E.Key] = { Row = Row, Label = RowLabel, Check = RowCheck, Disabled = Off }

                            table.insert(RowConnections, Row.MouseEnter:Connect(function()
                                if Off or IsSelected(E.Key) then return end
                                Do.Tween(Row, { BackgroundTransparency = 0.9 }, 0.2)
                            end))

                            table.insert(RowConnections, Row.MouseLeave:Connect(function()
                                if Off or IsSelected(E.Key) then return end
                                Do.Tween(Row, { BackgroundTransparency = 1 }, 0.2)
                            end))

                            table.insert(RowConnections, Row.Activated:Connect(function()
                                if Off then return end
                                Select(E.Key)
                            end))
                        end
                    end

                    if Open then Resize(0.25) end
                end

                Select = function(Key)
                    if Multi then
                        SelectedMap[Key] = not SelectedMap[Key] or nil
                    elseif SelectedKey ~= Key then
                        SelectedKey = Key
                    else
                        Close()
                        return
                    end

                    Sync()
                    Paint()
                    UpdateDisplay()
                    Fire()

                    if not Multi then Close() end
                end

                Close = function()
                    if not Open then return end

                    Open = false
                    Do.Tween(Arrow, { Rotation = 270 }, 0.3)
                    Resize(0.4)
                end

                local function OpenDropdown()
                    if Open or Disabled then return end

                    Open = true

                    if Searchable then SearchTextBox.Text = "" end

                    Refresh()
                    Do.Tween(Arrow, { Rotation = 90 }, 0.3)
                    Resize(0.4)
                end

                table.insert(Connection, HeaderBTN.Activated:Connect(function()
                    if Open then Close() else OpenDropdown() end
                end))

                if Searchable then
                    table.insert(Connection, SearchTextBox:GetPropertyChangedSignal("Text"):Connect(Refresh))
                end

                if IsPlayer then
                    table.insert(Connection, Players.PlayerAdded:Connect(function()
                        Normalize()
                        EnsureSelection()
                        Sync()
                        UpdateDisplay()
                        Refresh()
                    end))

                    table.insert(Connection, Players.PlayerRemoving:Connect(function(Leaving)
                        Normalize(Leaving)

                        local Pruned = Prune()
                        EnsureSelection()

                        Sync()
                        UpdateDisplay()
                        Refresh()

                        if Pruned then Fire() end
                    end))
                end

                Normalize()

                if Info.Default ~= nil then
                    if Multi then
                        SelectedMap = ToMap(Info.Default)
                    else
                        SelectedKey = Resolve(Info.Default)
                    end
                end

                EnsureSelection()
                Sync()
                UpdateDisplay()
                Refresh()
                ApplyDisabled()

                function Dropdown:SetValue(Value)
                    if Multi then
                        local NewMap = ToMap(Value)
                        local Same = true

                        for K in pairs(NewMap) do
                            if not SelectedMap[K] then Same = false end
                        end

                        for K in pairs(SelectedMap) do
                            if not NewMap[K] then Same = false end
                        end

                        if Same then return end
                        SelectedMap = NewMap
                    else
                        local NewKey = Resolve(Value)
                        if NewKey == SelectedKey then return end
                        SelectedKey = NewKey
                    end

                    Sync()
                    Paint()
                    UpdateDisplay()
                    Fire()
                end

                function Dropdown:SetValues(Values)
                    Dropdown.Values = table.clone(Values or {})
                    Normalize()

                    local Pruned = Prune()

                    Sync()
                    UpdateDisplay()
                    Refresh()

                    if Pruned then Fire() end
                end

                function Dropdown:AddValues(Values)
                    if type(Values) ~= "table" then
                        Values = {Values}
                    end

                    local IsList = Dropdown.Values[1] ~= nil or next(Dropdown.Values) == nil
                    local AddIsList = Values[1] ~= nil

                    if IsList and AddIsList then
                        for _, V in ipairs(Values) do
                            table.insert(Dropdown.Values, V)
                        end
                    else
                        if IsList then
                            local Converted = {}

                            for _, V in ipairs(Dropdown.Values) do
                                if type(V) ~= "table" then
                                    Converted[V] = tostring(V)
                                end
                            end

                            Dropdown.Values = Converted
                        end

                        if AddIsList then
                            for _, V in ipairs(Values) do
                                if type(V) ~= "table" then
                                    Dropdown.Values[V] = tostring(V)
                                end
                            end
                        else
                            for K, V in pairs(Values) do
                                Dropdown.Values[K] = V
                            end
                        end
                    end

                    Normalize()
                    UpdateDisplay()
                    Refresh()
                end

                function Dropdown:SetDisabledValues(Values)
                    DisabledRaw = table.clone(Values or {})
                    Normalize()
                    Refresh()
                end

                function Dropdown:AddDisabledValues(Values)
                    if type(Values) ~= "table" then
                        Values = {Values}
                    end

                    for _, V in ipairs(Values) do
                        table.insert(DisabledRaw, V)
                    end

                    Normalize()
                    Refresh()
                end

                function Dropdown:SetValueImages(NewImages)
                    table.clear(Images)

                    for K, V in pairs(NewImages or {}) do
                        Images[K] = V
                    end

                    Refresh()
                end

                function Dropdown:AddValueImages(NewImages)
                    for K, V in pairs(NewImages or {}) do
                        Images[K] = V
                    end

                    Refresh()
                end

                function Dropdown:SetText(Text)
                    DropdownText.Text = Text
                end

                function Dropdown:SetDisabled(State)
                    Disabled = State == true
                    ApplyDisabled()

                    if Disabled then
                        Close()
                    end
                end

                function Dropdown:SetVisible(State)
                    DropdownFrame.Visible = State == true
                end

                function Dropdown:GetActiveValues(CountOnly)
                    local Result = {}

                    if Multi then
                        for _, E in ipairs(Entries) do
                            if not E.Divider and SelectedMap[E.Key] then
                                table.insert(Result, E.Key)
                            end
                        end
                    elseif SelectedKey ~= nil then
                        Result[1] = SelectedKey
                    end

                    return CountOnly and #Result or Result
                end

                function Dropdown:OnChanged(Func)
                    if type(Func) == "function" then
                        table.insert(Changed, Func)
                    end
                end

                local HasDefault = Multi and next(SelectedMap) ~= nil or (not Multi and SelectedKey ~= nil)

                if HasDefault then
                    task.defer(Fire)
                end

                if Name then
                    Kortonic.Dropdowns[Name] = Dropdown
                    Kortonic[Name] = Dropdown
                end

                return Dropdown
            end

            function GroupBox:AddSlider(Name, Info)
                if type(Name) == "table" then
                    Info = Name
                    Name = nil
                end

                Info = Info or {}

                local Slider = {}

                local Min = Info.Min or 0
                local Max = Info.Max or 100
                local Rounding = Info.Rounding or 0
                local Prefix = Info.Prefix or ""
                local Suffix = Info.Suffix or ""
                local Compact = Info.Compact == true
                local HideMax = Info.HideMax == true
                local Disabled = Info.Disabled == true
                local Label = Info.Text or "Slider"
                local Changed = {}
                local Dragging = false

                local function Round(v)
				    return tonumber(string.format("%." .. Rounding .. "f", v))
				end

                local Value = Round(math.clamp(Info.Default or Min, Min, Max))
                Slider.Value = Value

                local function Alpha()
                    if Max == Min then return 0 end
                    return math.clamp((Value - Min) / (Max - Min), 0, 1)
                end

				local function Fmt(v)
				    local str = tostring(Round(v))
				
				    if str:find("%.") then
				        str = str:gsub("0+$", ""):gsub("%.$", "")
				    end
				
				    return str
				end

                local SliderFrame = Instance.new("Frame")
                SliderFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                SliderFrame.BackgroundTransparency = 1
                SliderFrame.BorderSizePixel = 0
                SliderFrame.Size = Compact and UDim2.new(1, -8, 0, 18) or UDim2.new(1, 0, 0, 44)
                SliderFrame.Visible = Info.Visible ~= false
                SliderFrame.Parent = Content

                local SliderCorner = Instance.new("UICorner")
                SliderCorner.CornerRadius = UDim.new(0, 4)
                SliderCorner.Parent = SliderFrame

                local SliderText = Instance.new("TextLabel")
                SliderText.BackgroundTransparency = 1
                SliderText.BorderSizePixel = 0
                SliderText.AnchorPoint = Vector2.new(0, 1)
                SliderText.Position = UDim2.new(0, 8, 1, -22)
                SliderText.Size = UDim2.new(1, -16, 0, 14)
                SliderText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                SliderText.Text = Label
                SliderText.TextColor3 = Color3.fromRGB(255, 255, 255)
                SliderText.TextSize = 14
                SliderText.TextTruncate = Enum.TextTruncate.AtEnd
                SliderText.RichText = true
                SliderText.TextXAlignment = Enum.TextXAlignment.Left
                SliderText.Visible = not Compact
                SliderText.Parent = SliderFrame

                local Bar = Instance.new("Frame")
                Bar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                Bar.BorderSizePixel = 0
                Bar.ClipsDescendants = true
                Bar.AnchorPoint = Compact and Vector2.new(0, 0) or Vector2.new(0, 1)
                Bar.Position = Compact and UDim2.fromScale(0, 0) or UDim2.new(0, 8, 1, -4)
                Bar.Size = Compact and UDim2.fromScale(1, 1) or UDim2.new(1, -8, 0, 15)
                Bar.Parent = SliderFrame

                local BarCorner = Instance.new("UICorner")
                BarCorner.CornerRadius = UDim.new(0, 4)
                BarCorner.Parent = Bar

                local BarOutline = Instance.new("UIStroke")
                BarOutline.Color = Color3.fromRGB(50, 50, 50)
                BarOutline.Parent = Bar

                local Fill = Instance.new("Frame")
                Fill.BackgroundColor3 = Accent
                Fill.BorderSizePixel = 0
                Fill.Size = UDim2.fromScale(Alpha(), 1)
                Fill.Parent = Bar

                local FillCorner = Instance.new("UICorner")
                FillCorner.CornerRadius = UDim.new(0, 4)
                FillCorner.Parent = Fill

                local ValueText = Instance.new("TextLabel")
                ValueText.BackgroundTransparency = 1
                ValueText.BorderSizePixel = 0
                ValueText.Size = UDim2.fromScale(1, 1)
                ValueText.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
                ValueText.TextColor3 = Color3.fromRGB(255, 255, 255)
                ValueText.TextSize = 14
                ValueText.RichText = true
                ValueText.TextXAlignment = Enum.TextXAlignment.Center
                ValueText.ZIndex = 2
                ValueText.Parent = Bar

                local Hit = Instance.new("TextButton")
                Hit.BackgroundTransparency = 1
                Hit.BorderSizePixel = 0
                Hit.Size = UDim2.fromScale(1, 1)
                Hit.Text = ""
                Hit.ZIndex = 3
                Hit.Parent = Bar

                local function UpdateText()
				    local str
				
				    if Compact then
				        str = Label .. ": " .. Prefix .. Fmt(Value) .. Suffix
				    elseif HideMax then
				        str = Prefix .. Fmt(Value) .. Suffix
				    else
				        str = Prefix .. Fmt(Value) .. Suffix .. "/" .. Prefix .. Fmt(Max) .. Suffix
				    end
				
				    ValueText.Text = str
				end

                local function ApplyDisabled()
                    local a = Disabled and 0.5 or 0
                    SliderText.TextTransparency = a
                    ValueText.TextTransparency = a
                    Fill.BackgroundTransparency = a
                    BarOutline.Transparency = a
                end

                local function Fire()
                    Slider.Value = Value

                    if Info.Callback then
                        task.spawn(Info.Callback, Value)
                    end

                    for _, Func in ipairs(Changed) do
                        task.spawn(Func, Value)
                    end
                    Kortonic:QueueSave()
                end

                local function Render(Duration)
                    UpdateText()
                    Do.Tween(Fill, { Size = UDim2.fromScale(Alpha(), 1) }, Duration or 0.12)
                end

                local function SetValue(v, Silent)
                    v = Round(math.clamp(v, Min, Max))
                    if v == Value then return end

                    Value = v
                    Render()

                    if not Silent then Fire() end
                end

                local function FromMouse(PosX)
                    local a = math.clamp((PosX - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
                    SetValue(Min + (Max - Min) * a)
                end

                table.insert(Connection, Hit.InputBegan:Connect(function(Input)
                    if Disabled then return end

                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                        Dragging = true
                        FromMouse(Input.Position.X)
                    end
                end))

                table.insert(Connection, InputService.InputChanged:Connect(function(Input)
                    if not Dragging or Disabled then return end

                    if Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch then
                        FromMouse(Input.Position.X)
                    end
                end))

                table.insert(Connection, InputService.InputEnded:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                        Dragging = false
                    end
                end))

                UpdateText()
                ApplyDisabled()

                function Slider:SetValue(v) 
                    SetValue(v) 
                end

                function Slider:SetMax(v)
                    Max = v
                    Value = Round(math.clamp(Value, Min, Max))
                    Render(0.2)
                    Slider.Value = Value
                end

                function Slider:SetMin(v)
                    Min = v
                    Value = Round(math.clamp(Value, Min, Max))
                    Render(0.2)
                    Slider.Value = Value
                end

                function 
                    Slider:SetPrefix(v) Prefix = v or ""; UpdateText() 
                end
                
                function 
                    Slider:SetSuffix(v) Suffix = v or ""; UpdateText() 
                end

                function Slider:SetText(v)
                    Label = v
                    SliderText.Text = v
                    UpdateText()
                end

                function Slider:SetDisabled(v)
                    Disabled = v == true
                    if Disabled then Dragging = false end
                    ApplyDisabled()
                end

                function Slider:SetVisible(v)
                    SliderFrame.Visible = v == true
                end

                function Slider:OnChanged(Func)
                    if type(Func) == "function" then
                        table.insert(Changed, Func)
                    end
                end

                if Info.Default ~= nil then
                    task.defer(Fire)
                end

                if Name then
                    Kortonic.Sliders[Name] = Slider
                    Kortonic[Name] = Slider
                end

                return Slider
            end

            function GroupBox:AddInput(Name, Info)
                if type(Name) == "table" then
                    Info = Name
                    Name = nil
                end

                Info = Info or {}

                local Input = {}

                local Numeric = Info.Numeric == true
                local Finished = Info.Finished == true
                local ClearOnFocus = Info.ClearTextOnFocus ~= false
                local AllowEmpty = Info.AllowEmpty ~= false
                local EmptyReset = Info.EmptyReset or ""
                local Compact = Info.Compact == true
                local MaxLength = Info.MaxLength
                local Disabled = Info.Disabled == true
                local Label = Info.Text or "Input"
                local Changed = {}
                local Guard = false

                local IdleText = Color3.fromRGB(170, 170, 170)
                local ActiveText = Color3.fromRGB(255, 255, 255)

                local function Clean(str)
                    str = tostring(str or "")

                    if Numeric then
                        str = str:gsub("[^%d%.%-]", "")
                        local neg = str:sub(1, 1) == "-"
                        str = str:gsub("%-", "")
                        local int, dec = str:match("^(%d*)%.?(.*)$")
                        local hasDot = str:find("%.") ~= nil
                        dec = dec:gsub("%.", "")
                        str = (neg and "-" or "") .. int .. (hasDot and "." .. dec or "")
                    end

                    if MaxLength and #str > MaxLength then
                        str = str:sub(1, MaxLength)
                    end

                    return str
                end

                Input.Value = Clean(Info.Default or "")

                local InputFrame = Instance.new("Frame")
                InputFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                InputFrame.BackgroundTransparency = 1
                InputFrame.BorderSizePixel = 0
                InputFrame.Size = Compact and UDim2.new(1, 0, 0, 18) or UDim2.new(1, 0, 0, 44)
                InputFrame.Visible = Info.Visible ~= false
                InputFrame.Parent = Content

                local Padding = Instance.new("UIPadding")
                Padding.PaddingBottom = UDim.new(0, 22)
                Padding.Parent = InputFrame

                local InputCorner = Instance.new("UICorner")
                InputCorner.CornerRadius = UDim.new(0, 4)
                InputCorner.Parent = InputFrame

                local InputText = Instance.new("TextLabel")
                InputText.BackgroundTransparency = 1
                InputText.BorderSizePixel = 0
                InputText.Position = UDim2.fromOffset(8, 3)
                InputText.Size = UDim2.new(1, -8, 0, 14)
                InputText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                InputText.Text = Label
                InputText.TextColor3 = Color3.fromRGB(255, 255, 255)
                InputText.TextSize = 14
                InputText.TextTruncate = Enum.TextTruncate.AtEnd
                InputText.RichText = true
                InputText.TextXAlignment = Enum.TextXAlignment.Left
                InputText.Visible = not Compact
                InputText.Parent = InputFrame

                local Holder = Instance.new("Frame")
                Holder.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
                Holder.BorderSizePixel = 0
                Holder.ClipsDescendants = true
                Holder.Position = Compact and UDim2.fromOffset(4, 4) or UDim2.fromOffset(4, 23)
                Holder.Size = Compact and UDim2.new(1, -8, 0, 18) or UDim2.new(1, -8, 0, 20)
                Holder.Parent = InputFrame

                local HolderCorner = Instance.new("UICorner")
                HolderCorner.CornerRadius = UDim.new(0, 4)
                HolderCorner.Parent = Holder

                local HolderOutline = Instance.new("UIStroke")
                HolderOutline.Color = Color3.fromRGB(50, 50, 50)
                HolderOutline.Parent = Holder

                local PrefixText = Instance.new("TextLabel")
                PrefixText.BackgroundTransparency = 1
                PrefixText.BorderSizePixel = 0
                PrefixText.Position = UDim2.fromOffset(6, 0)
                PrefixText.Size = UDim2.new(0, 0, 1, 0)
                PrefixText.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                PrefixText.Text = Label .. ":"
                PrefixText.TextColor3 = IdleText
                PrefixText.TextSize = 14
                PrefixText.RichText = true
                PrefixText.TextXAlignment = Enum.TextXAlignment.Left
                PrefixText.Visible = Compact
                PrefixText.Parent = Holder

                local TextBox = Instance.new("TextBox")
                TextBox.BackgroundTransparency = 1
                TextBox.BorderSizePixel = 0
                TextBox.ClearTextOnFocus = ClearOnFocus
                TextBox.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                TextBox.PlaceholderColor3 = Color3.fromRGB(50, 50, 50)
                TextBox.PlaceholderText = Info.Placeholder or ""
                TextBox.Size = UDim2.fromScale(1, 1)
                TextBox.Text = Input.Value
                TextBox.TextColor3 = IdleText
                TextBox.TextSize = 14
                TextBox.TextTruncate = Enum.TextTruncate.AtEnd
                TextBox.TextXAlignment = Enum.TextXAlignment.Left
                TextBox.TextEditable = not Disabled
                TextBox.Parent = Holder

                local TextBoxPadding = Instance.new("UIPadding")
                TextBoxPadding.PaddingLeft = UDim.new(0, Compact and 0 or 6)
                TextBoxPadding.PaddingRight = UDim.new(0, 6)
                TextBoxPadding.Parent = TextBox

                local function Layout()
                    if not Compact then return end

                    local w = PrefixText.TextBounds.X
                    PrefixText.Size = UDim2.new(0, w, 1, 0)
                    TextBox.Position = UDim2.fromOffset(6 + w + 4, 0)
                    TextBox.Size = UDim2.new(1, -(6 + w + 4), 1, 0)
                end

                if Compact then
                    table.insert(Connection, PrefixText:GetPropertyChangedSignal("TextBounds"):Connect(Layout))
                    Layout()
                end

                local function ApplyDisabled()
                    local a = Disabled and 0.5 or 0
                    InputText.TextTransparency = a
                    PrefixText.TextTransparency = a
                    TextBox.TextTransparency = a
                    TextBox.PlaceholderColor3 = Disabled and Color3.fromRGB(80, 80, 80) or Color3.fromRGB(50, 50, 50)
                    HolderOutline.Transparency = a
                    TextBox.TextEditable = not Disabled
                end

                local function Fire()
                    Input.Value = TextBox.Text

                    if Info.Callback then
                        task.spawn(Info.Callback, Input.Value)
                    end

                    for _, Func in ipairs(Changed) do
                        task.spawn(Func, Input.Value)
                    end
                    Kortonic:QueueSave()
                end

                local function SetText(str, Silent)
                    str = Clean(str)

                    Guard = true
                    TextBox.Text = str
                    Guard = false

                    if str == Input.Value then return end
                    Input.Value = str

                    if not Silent then Fire() end
                end

                table.insert(Connection, TextBox.Focused:Connect(function()
                    if Disabled then
                        TextBox:ReleaseFocus()
                        return
                    end

                    Do.Tween(HolderOutline, { Color = Accent }, 0.3)
                    Do.Tween(Holder, { BackgroundColor3 = Color3.fromRGB(48, 48, 48) }, 0.3)
                    Do.Tween(TextBox, { TextColor3 = ActiveText }, 0.3)
                    Do.Tween(PrefixText, { TextColor3 = ActiveText }, 0.3)
                end))

                table.insert(Connection, TextBox:GetPropertyChangedSignal("Text"):Connect(function()
                    if Guard then return end

                    local cleaned = Clean(TextBox.Text)

                    if cleaned ~= TextBox.Text then
                        Guard = true
                        TextBox.Text = cleaned
                        Guard = false
                    end

                    if not Finished then
                        if cleaned == Input.Value then return end
                        Input.Value = cleaned
                        Fire()
                    end
                end))

                table.insert(Connection, TextBox.FocusLost:Connect(function(EnterPressed)
                    Do.Tween(HolderOutline, { Color = Color3.fromRGB(50, 50, 50) }, 0.3)
                    Do.Tween(Holder, { BackgroundColor3 = Color3.fromRGB(40, 40, 40) }, 0.3)
                    Do.Tween(TextBox, { TextColor3 = IdleText }, 0.3)
                    Do.Tween(PrefixText, { TextColor3 = IdleText }, 0.3)

                    if TextBox.Text == "" and not AllowEmpty then
                        SetText(EmptyReset)
                        return
                    end

                    if Finished then
                        if EnterPressed then
                            Input.Value = TextBox.Text
                            Fire()
                        else
                            Guard = true
                            TextBox.Text = Input.Value
                            Guard = false
                        end
                    end
                end))

                ApplyDisabled()

                function Input:SetValue(v) SetText(v) end
                function Input:GetValue() return Input.Value end
                function Input:GetNumber() return tonumber(Input.Value) end
                function Input:SetPlaceholder(v) TextBox.PlaceholderText = v or "" end
                function Input:SetNumeric(v) Numeric = v == true; SetText(TextBox.Text) end
                function Input:SetMaxLength(v) MaxLength = v; SetText(TextBox.Text) end
                function Input:SetVisible(v) InputFrame.Visible = v == true end

                function Input:SetText(v)
                    Label = v
                    InputText.Text = v
                    PrefixText.Text = v .. ":"
                    Layout()
                end

                function Input:SetDisabled(v)
                    Disabled = v == true
                    if Disabled then TextBox:ReleaseFocus() end
                    ApplyDisabled()
                end

                function Input:OnChanged(Func)
                    if type(Func) == "function" then
                        table.insert(Changed, Func)
                    end
                end

                if Info.Default ~= nil then
                    task.defer(Fire)
                end

                if Name then
                    Kortonic.Inputs[Name] = Input
                    Kortonic[Name] = Input
                end

                return Input
            end

            function GroupBox:AddDivider(Info)
                local Divider = {}

                local Label = Info
                if type(Info) == "table" then
                    Label = Info.Text
                end
                Label = Label or ""

                local LineColor = Color3.fromRGB(50, 50, 50)
                local Gap = 8

                local DividerFrame = Instance.new("Frame")
                DividerFrame.BackgroundTransparency = 1
                DividerFrame.BorderSizePixel = 0
                DividerFrame.Size = UDim2.new(1, 0, 0, 10)
                DividerFrame.Parent = Content

                local SideLeft = Instance.new("Frame")
                SideLeft.AnchorPoint = Vector2.new(0, 0.5)
                SideLeft.BackgroundColor3 = LineColor
                SideLeft.BorderSizePixel = 0
                SideLeft.Position = UDim2.fromScale(0, 0.5)
                SideLeft.Size = UDim2.new(1, 0, 0, 1)
                SideLeft.Parent = DividerFrame

                local SideRight = Instance.new("Frame")
                SideRight.AnchorPoint = Vector2.new(1, 0.5)
                SideRight.BackgroundColor3 = LineColor
                SideRight.BorderSizePixel = 0
                SideRight.Position = UDim2.fromScale(1, 0.5)
                SideRight.Size = UDim2.new(0, 0, 0, 1)
                SideRight.Visible = false
                SideRight.Parent = DividerFrame

                local Text = Instance.new("TextLabel")
                Text.AnchorPoint = Vector2.new(0.5, 0.5)
                Text.AutomaticSize = Enum.AutomaticSize.X
                Text.BackgroundTransparency = 1
                Text.BorderSizePixel = 0
                Text.FontFace = Font.fromEnum(Enum.Font.SourceSans)
                Text.Position = UDim2.fromScale(0.5, 0.5)
                Text.RichText = true
                Text.Size = UDim2.new(0, 0, 1, 0)
                Text.Text = Label
                Text.TextColor3 = Color3.fromRGB(255, 255, 255)
                Text.TextSize = 13
                Text.TextTransparency = 0.3
                Text.TextXAlignment = Enum.TextXAlignment.Center
                Text.TextYAlignment = Enum.TextYAlignment.Center
                Text.Visible = Label ~= ""
                Text.ZIndex = 2
                Text.Parent = DividerFrame

                local function UpdateLines()
                    local HasText = Text.Text ~= ""

                    Text.Visible = HasText
                    DividerFrame.Size = UDim2.new(1, 0, 0, HasText and 16 or 8)

                    if HasText then
                        local Width = math.max(0, (DividerFrame.AbsoluteSize.X - Text.AbsoluteSize.X) / 2 - Gap)

                        SideLeft.Size = UDim2.new(0, Width, 0, 1)
                        SideRight.Size = UDim2.new(0, Width, 0, 1)
                        SideRight.Visible = true
                    else
                        SideLeft.Size = UDim2.new(1, 0, 0, 1)
                        SideRight.Visible = false
                    end
                end

                table.insert(Connection, Text:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateLines))
                table.insert(Connection, DividerFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateLines))
                table.insert(Connection, Text:GetPropertyChangedSignal("Text"):Connect(UpdateLines))

                UpdateLines()

                function Divider:SetText(v)
                    Text.Text = v or ""
                end

                function Divider:SetVisible(v)
                    DividerFrame.Visible = v == true
                end

                return Divider
            end

            if SearchEnabled then
                local Methods = { "AddToggle", "AddButton", "AddSlider", "AddDropdown", "AddInput", "AddLabel" }

                for _, Method in ipairs(Methods) do
                    local Original = GroupBox[Method]

                    GroupBox[Method] = function(self, ...)
                        local Result = Original(self, ...)
                        local Args = { ... }
                        local Text

                        for _, Arg in ipairs(Args) do
                            if type(Arg) == "table" and type(Arg.Text) == "string" then
                                Text = Arg.Text
                                break
                            end
                        end

                        if not Text and type(Args[1]) == "string" then
                            Text = Args[1]
                        end

                        if Text and Text ~= "" then
                            Text = Text:gsub("<[^>]+>", "")

                            pcall(RegisterSearch, {
                                Text = Text,
                                Path = ((TabInfo and TabInfo.Text) or "Tab") .. " › " .. (Info.Text or "GroupBox"),
                                Tab = Tab,
                                Frame = Info.Embed and Info.Embed.Frame or GroupBoxFrame,
                                Stroke = Info.Embed and Info.Embed.Stroke or GroupBoxOutline,
                                OnJump = Info.Embed and Info.Embed.Select or nil,
                            })
                        end

                        return Result
                    end
                end
            end

            return GroupBox
        end

        function Tab:AddTabbox(Info)
            Info = Info or {}

            local Tabbox = {}
            local Tabs = {}
            local Selected
            local Open = Info.Minimized ~= true
            local Animating = false
            local PagesTween

            local MaxTabs = 4
            local OpenRotation, ClosedRotation = 90, 270
            local Idle = Color3.fromRGB(160, 160, 160)
            local Active = Color3.fromRGB(255, 255, 255)
            local Line = Color3.fromRGB(50, 50, 50)

            local TabboxFrame = Instance.new("Frame")
            TabboxFrame.BackgroundTransparency = 1
            TabboxFrame.BorderSizePixel = 0
            TabboxFrame.Size = UDim2.fromScale(1, 0)
            TabboxFrame.AutomaticSize = Enum.AutomaticSize.Y
            TabboxFrame.ClipsDescendants = true
            TabboxFrame.Parent = Info.Side == "Left" and TabSideLeft or TabSideRight

            local TabboxOutline = Instance.new("UIStroke")
            TabboxOutline.Color = Color3.fromRGB(50, 50, 50)
            TabboxOutline.Parent = TabboxFrame

            local TabboxCorner = Instance.new("UICorner")
            TabboxCorner.CornerRadius = UDim.new(0, 4)
            TabboxCorner.Parent = TabboxFrame

            local TabboxLayout = Instance.new("UIListLayout")
            TabboxLayout.SortOrder = Enum.SortOrder.LayoutOrder
            TabboxLayout.Parent = TabboxFrame

            local TabBar = Instance.new("Frame")
            TabBar.BackgroundTransparency = 1
            TabBar.BorderSizePixel = 0
            TabBar.LayoutOrder = 1
            TabBar.Size = UDim2.new(1, 0, 0, 31)
            TabBar.Parent = TabboxFrame

            local TabHolder = Instance.new("Frame")
            TabHolder.BackgroundTransparency = 1
            TabHolder.BorderSizePixel = 0
            TabHolder.Size = UDim2.fromScale(1, 1)
            TabHolder.Parent = TabBar

            local TabHolderLayout = Instance.new("UIListLayout")
            TabHolderLayout.FillDirection = Enum.FillDirection.Horizontal
            TabHolderLayout.SortOrder = Enum.SortOrder.LayoutOrder
            TabHolderLayout.Parent = TabHolder

            local TabBarLine = Instance.new("Frame")
            TabBarLine.AnchorPoint = Vector2.new(0, 1)
            TabBarLine.BackgroundColor3 = Line
            TabBarLine.BorderSizePixel = 0
            TabBarLine.Position = UDim2.fromScale(0, 1)
            TabBarLine.Size = UDim2.new(1, 0, 0, 1)
            TabBarLine.ZIndex = 3
            TabBarLine.Parent = TabBar

            local Pages = Instance.new("Frame")
            Pages.BackgroundTransparency = 1
            Pages.BorderSizePixel = 0
            Pages.ClipsDescendants = true
            Pages.LayoutOrder = 2
            Pages.Size = UDim2.fromScale(1, 0)
            Pages.AutomaticSize = Enum.AutomaticSize.Y
            Pages.Parent = TabboxFrame

            local PagesLayout = Instance.new("UIListLayout")
            PagesLayout.SortOrder = Enum.SortOrder.LayoutOrder
            PagesLayout.Parent = Pages

            if not Open then
                Pages.AutomaticSize = Enum.AutomaticSize.None
                Pages.Size = UDim2.new(1, 0, 0, 0)
            end

            local Footer = Instance.new("Frame")
            Footer.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
            Footer.BackgroundTransparency = 1
            Footer.BorderSizePixel = 0
            Footer.LayoutOrder = 3
            Footer.Size = UDim2.new(1, 0, 0, 20)
            Footer.Parent = TabboxFrame

            local FooterLine = Instance.new("Frame")
            FooterLine.BackgroundColor3 = Line
            FooterLine.BorderSizePixel = 0
            FooterLine.Size = UDim2.new(1, 0, 0, 1)
            FooterLine.ZIndex = 3
            FooterLine.Parent = Footer

            local Arrow = Instance.new("ImageLabel")
            Arrow.AnchorPoint = Vector2.new(0.5, 0.5)
            Arrow.BackgroundTransparency = 1
            Arrow.BorderSizePixel = 0
            Arrow.Position = UDim2.fromScale(0.5, 0.5)
            Arrow.Size = UDim2.fromOffset(20, 20)
            Arrow.Image = "rbxassetid://10709791437"
            Arrow.Rotation = Open and OpenRotation or ClosedRotation
            Arrow.Parent = Footer

            local FooterBTN = Instance.new("TextButton")
            FooterBTN.BackgroundTransparency = 1
            FooterBTN.BorderSizePixel = 0
            FooterBTN.Size = UDim2.fromScale(1, 1)
            FooterBTN.Text = ""
            FooterBTN.ZIndex = 5
            FooterBTN.Parent = Footer

            Do.HoverFill(Footer, Color3.fromRGB(150, 150, 150), 0.9)

            local function SetOpen(State)
                State = State == true
                if Open == State then return end
                Open = State

                Do.Tween(Arrow, { Rotation = Open and OpenRotation or ClosedRotation }, 0.3)

                local StartY = Pages.AbsoluteSize.Y
                Pages.AutomaticSize = Enum.AutomaticSize.None
                Pages.Size = UDim2.new(1, 0, 0, StartY)

                local Target = (Open and Selected) and Selected.Page.AbsoluteSize.Y or 0

                Animating = true
                PagesTween = Do.Tween(Pages, { Size = UDim2.new(1, 0, 0, Target) }, 0.55)

                PagesTween.Completed:Once(function(PlaybackState)
                    if PlaybackState ~= Enum.PlaybackState.Completed or Open ~= State then return end

                    Animating = false

                    if Open then
                        Pages.AutomaticSize = Enum.AutomaticSize.Y
                        Pages.Size = UDim2.fromScale(1, 0)
                    end
                end)
            end

            table.insert(Connection, FooterBTN.Activated:Connect(function()
                SetOpen(not Open)
            end))

            local function Relayout()
                local Shown = {}

                for _, T in ipairs(Tabs) do
                    if T.Button.Visible then
                        table.insert(Shown, T)
                    end
                end

                for _, T in ipairs(Shown) do
                    T.Button.Size = UDim2.new(1 / #Shown, 0, 1, 0)
                end
            end

            local function Paint(T, State)
                local Color = State and Active or Idle

                Do.Tween(T.Button, { BackgroundTransparency = State and 0.8 or 1 }, 0.25)
                Do.Tween(T.Label, { TextColor3 = Color }, 0.25)

                if T.Icon then
                    Do.Tween(T.Icon, { ImageColor3 = Color }, 0.25)
                end

                Do.Tween(T.Underline, { Size = State and UDim2.new(1, 0, 0, 2) or UDim2.new(0, 0, 0, 2) }, 0.3)
            end

            local function SelectTab(T)
                if Selected == T then return end

                if Animating and Open then
                    if PagesTween then PagesTween:Cancel() end
                    Animating = false
                    Pages.AutomaticSize = Enum.AutomaticSize.Y
                    Pages.Size = UDim2.fromScale(1, 0)
                end

                if Selected then
                    Selected.Page.Visible = false
                    Paint(Selected, false)
                end

                Selected = T
                T.Page.Visible = true
                Paint(T, true)
            end

            local function Activate(T)
                SelectTab(T)

                if not Open then
                    task.spawn(function()
                        Rs.Heartbeat:Wait()
                        SetOpen(true)
                    end)
                end
            end

            function Tabbox:AddTab(TabInfo)
                if #Tabs >= MaxTabs then
                    error("Tabbox supports a maximum of " .. MaxTabs .. " tabs", 2)
                end

                if type(TabInfo) == "string" then
                    TabInfo = { Text = TabInfo }
                end

                TabInfo = TabInfo or {}

                local Index = #Tabs + 1
                local Name = TabInfo.Text or ("Tab " .. Index)
                local T = { Icon = nil :: any }

                local Page = Instance.new("Frame")
                Page.BackgroundTransparency = 1
                Page.BorderSizePixel = 0
                Page.LayoutOrder = Index
                Page.Size = UDim2.fromScale(1, 0)
                Page.AutomaticSize = Enum.AutomaticSize.Y
                Page.Visible = false
                Page.Parent = Pages

                local Button = Instance.new("TextButton")
                Button.AutoButtonColor = false
                Button.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
                Button.BackgroundTransparency = 1
                Button.BorderSizePixel = 0
                Button.LayoutOrder = Index
                Button.Size = UDim2.fromScale(1, 1)
                Button.Text = ""
                Button.Parent = TabHolder

                local Underline = Instance.new("Frame")
                Underline.AnchorPoint = Vector2.new(0.5, 1)
                Underline.BackgroundColor3 = Accent
                Underline.BorderSizePixel = 0
                Underline.Position = UDim2.fromScale(0.5, 1)
                Underline.Size = UDim2.new(0, 0, 0, 2)
                Underline.ZIndex = 4
                Underline.Parent = Button

                local Holder = Instance.new("Frame")
                Holder.AnchorPoint = Vector2.new(0.5, 0.5)
                Holder.AutomaticSize = Enum.AutomaticSize.X
                Holder.BackgroundTransparency = 1
                Holder.BorderSizePixel = 0
                Holder.Position = UDim2.fromScale(0.5, 0.5)
                Holder.Size = UDim2.fromScale(0, 1)
                Holder.Parent = Button

                local HolderLayout = Instance.new("UIListLayout")
                HolderLayout.FillDirection = Enum.FillDirection.Horizontal
                HolderLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                HolderLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
                HolderLayout.SortOrder = Enum.SortOrder.LayoutOrder
                HolderLayout.Padding = UDim.new(0, 6)
                HolderLayout.Parent = Holder

                local Label = Instance.new("TextLabel")
                Label.AnchorPoint = Vector2.new(0.5, 0.5)
                Label.BackgroundTransparency = 1
                Label.BorderSizePixel = 0
                Label.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
                Label.Position = UDim2.new(0.5, 0, 0.5, -1.5)
                Label.RichText = true
                Label.Size = UDim2.new(1, -16, 0, 20)
                Label.Text = Name
                Label.TextColor3 = Idle
                Label.TextSize = 15
                Label.TextTruncate = Enum.TextTruncate.AtEnd
                Label.TextXAlignment = Enum.TextXAlignment.Center
                Label.Parent = Button

                T.Page, T.Button, T.Underline, T.Label = Page, Button, Underline, Label

                local function Constrain()
                    local Reserve = T.Icon and 34 or 8
                    Label.Size = UDim2.new(1, -(Reserve * 2), 0, 20)
                end

                local function SetIcon(v)
                    if v == nil or v == "" then
                        if T.Icon then
                            T.Icon:Destroy()
                            T.Icon = nil
                        end

                        Constrain()
                        return
                    end

                    if not T.Icon then
                        local Img = Instance.new("ImageLabel")
                        Img.AnchorPoint = Vector2.new(0, 0.5)
                        Img.BackgroundTransparency = 1
                        Img.BorderSizePixel = 0
                        Img.Position = UDim2.new(0, 8, 0.5, 0)
                        Img.Size = UDim2.fromOffset(20, 20)
                        Img.ImageColor3 = Selected == T and Active or Idle
                        Img.Parent = Button
                        T.Icon = Img
                    end

                    Do.ApplyIcon(T.Icon, v)
                    Constrain()
                end

                SetIcon(TabInfo.Icon)

                table.insert(Tabs, T)
                Relayout()

                table.insert(Connection, Button.MouseEnter:Connect(function()
                    if Selected ~= T then
                        Do.Tween(Button, { BackgroundTransparency = 0.9 }, 0.2)
                    end
                end))

                table.insert(Connection, Button.MouseLeave:Connect(function()
                    if Selected ~= T then
                        Do.Tween(Button, { BackgroundTransparency = 1 }, 0.2)
                    end
                end))

                table.insert(Connection, Button.Activated:Connect(function()
                    Activate(T)
                end))

                local Box = Tab:AddGroupBox({
                    Text = Name,
                    Embed = {
                        Page = Page,
                        Frame = TabboxFrame,
                        Stroke = TabboxOutline,
                        Select = function() Activate(T) end,
                    },
                })

                function Box:SetText(v)
                    Label.Text = v
                end

                function Box:SetIcon(v)
                    SetIcon(v)
                end

                function Box:SetVisible(v)
                    Button.Visible = v == true
                    Relayout()

                    if not Button.Visible and Selected == T then
                        for _, Other in ipairs(Tabs) do
                            if Other.Button.Visible then
                                SelectTab(Other)
                                break
                            end
                        end
                    end
                end

                function Box:Select()
                    Activate(T)
                end

                if not Selected then
                    SelectTab(T)
                end

                return Box
            end

            function Tabbox:SetOpen(v) SetOpen(v) end
            function Tabbox:GetOpen() return Open end
            function Tabbox:SetVisible(v) TabboxFrame.Visible = v == true end

            return Tabbox
        end

        function Tab:SetVisible(v)
            TabFrame.Visible = v
        end

        function Tab:SetIcon(v)
            if OnlineFetchIcons and OnlineIcons and v then
                local Success, Asset = pcall(OnlineIcons.GetAsset, v)

                if Success and Asset then
                    TabIcon.Image = Asset.Url
                    TabIcon.ImageRectSize = Asset.ImageRectSize
                    TabIcon.ImageRectOffset = Asset.ImageRectOffset
                else
                    TabIcon.Image = v
                end
            else
                TabIcon.Image = v
            end
        end

        function Tab:SetActive()
            if TabWindow then TabWindow.Visible = false end

            if SelectedTab then
                SelectedTab.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                SelectedTab.BackgroundTransparency = 1
            end

            SelectedTab = TabFrame
            TabWindow = TabContents
            TabContents.Visible = true
            SelectedTab.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
            SelectedTab.BackgroundTransparency = 0.8

            SetHeader(Info.Text or "Tab", Info.Description)
        end

        table.insert(Connection, TabFrame:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
            if TabFrame.BackgroundTransparency < 0.9 then
                SelectedLine.Size = UDim2.new(0, 2.5, 0, 0)
                Do.Tween(SelectedLine, { Size = UDim2.new(0, 2.5, 1, -12) }, 0.5)
            else
                Do.Tween(SelectedLine, { Size = UDim2.new(0, 2.5, 0, 0) }, 0.3)
            end
        end))

        table.insert(Connection, BTN.Activated:Connect(function()
            if SelectedTab == TabFrame then return end
            Tab:SetActive()
        end))

        if not SelectedTab then
            Tab:SetActive()
        end

        return Tab
    end

    local NotifyOrder = 0
    local NotifyAccent = Color3.fromRGB(36, 96, 200)

    local NotifyList = Instance.new("Frame")
    NotifyList.AnchorPoint = Vector2.new(1, 0)
    NotifyList.BackgroundTransparency = 1
    NotifyList.BorderSizePixel = 0
    NotifyList.Position = UDim2.new(1, -12, 0, 12)
    NotifyList.Size = UDim2.new(0, 300, 1, -24)
    NotifyList.ZIndex = 100
    NotifyList.Parent = SG

    local NotifyLayout = Instance.new("UIListLayout")
    NotifyLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NotifyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    NotifyLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    NotifyLayout.Padding = UDim.new(0, 6)
    NotifyLayout.Parent = NotifyList

    function Window:Notify(Info, LegacyTime, LegacySound)
        if type(Info) ~= "table" then
            Info = { Description = tostring(Info), Time = LegacyTime, SoundId = LegacySound }
        end

        local Notification = {}
        local Destroyed = false

        local Title = Info.Title or ""
        local Description = Info.Description or ""
        local Steps = type(Info.Steps) == "number" and Info.Steps or nil
        local Step = 0
        local BigIcon = Info.BigIcon == true
        local Duration

        if typeof(Info.Time) == "Instance" or Info.Persist == true then
            Duration = nil
        elseif type(Info.Time) == "number" then
            Duration = Info.Time
        elseif not Steps then
            Duration = 5
        end

        NotifyOrder += 1

        local Holder = Instance.new("Frame")
        Holder.BackgroundTransparency = 1
        Holder.BorderSizePixel = 0
        Holder.LayoutOrder = NotifyOrder
        Holder.Size = UDim2.new(1, 0, 0, 0)
        Holder.AutomaticSize = Enum.AutomaticSize.Y
        Holder.Parent = NotifyList

        local Card = Instance.new("CanvasGroup")
        Card.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        Card.BackgroundTransparency = 0.05
        Card.BorderSizePixel = 0
        Card.GroupTransparency = 1
        Card.Position = UDim2.fromOffset(40, 0)
        Card.Size = UDim2.new(1, 0, 0, 0)
        Card.AutomaticSize = Enum.AutomaticSize.Y
        Card.Parent = Holder

        local CardCorner = Instance.new("UICorner")
        CardCorner.CornerRadius = UDim.new(0, 6)
        CardCorner.Parent = Card

        local CardStroke = Instance.new("UIStroke")
        CardStroke.Color = Color3.fromRGB(50, 50, 50)
        CardStroke.Transparency = 1
        CardStroke.Parent = Card

        local CardLayout = Instance.new("UIListLayout")
        CardLayout.SortOrder = Enum.SortOrder.LayoutOrder
        CardLayout.Parent = Card

        local Content = Instance.new("Frame")
        Content.BackgroundTransparency = 1
        Content.BorderSizePixel = 0
        Content.LayoutOrder = 1
        Content.Size = UDim2.new(1, 0, 0, 0)
        Content.AutomaticSize = Enum.AutomaticSize.Y
        Content.Parent = Card

        local ContentPadding = Instance.new("UIPadding")
        ContentPadding.PaddingTop = UDim.new(0, 8)
        ContentPadding.PaddingBottom = UDim.new(0, 8)
        ContentPadding.PaddingLeft = UDim.new(0, 8)
        ContentPadding.PaddingRight = UDim.new(0, 8)
        ContentPadding.Parent = Content

        local ContentLayout = Instance.new("UIListLayout")
        ContentLayout.FillDirection = Enum.FillDirection.Horizontal
        ContentLayout.SortOrder = Enum.SortOrder.LayoutOrder
        ContentLayout.Padding = UDim.new(0, 8)
        ContentLayout.Parent = Content

        local BigImage
        local SmallImage

        if Info.Icon and BigIcon then
            BigImage = Instance.new("ImageLabel")
            BigImage.BackgroundTransparency = 1
            BigImage.BorderSizePixel = 0
            BigImage.LayoutOrder = 1
            BigImage.Size = UDim2.fromOffset(30, 30)
            BigImage.ImageColor3 = Info.IconColor or Color3.fromRGB(255, 255, 255)
            BigImage.Parent = Content

            Do.ApplyIcon(BigImage, Info.Icon)
        end

        local TextHolder = Instance.new("Frame")
        TextHolder.BackgroundTransparency = 1
        TextHolder.BorderSizePixel = 0
        TextHolder.LayoutOrder = 2
        TextHolder.Size = BigImage and UDim2.new(1, -38, 0, 0) or UDim2.new(1, 0, 0, 0)
        TextHolder.AutomaticSize = Enum.AutomaticSize.Y
        TextHolder.Parent = Content

        local TextLayout = Instance.new("UIListLayout")
        TextLayout.SortOrder = Enum.SortOrder.LayoutOrder
        TextLayout.Padding = UDim.new(0, 2)
        TextLayout.Parent = TextHolder

        local TitleRow = Instance.new("Frame")
        TitleRow.BackgroundTransparency = 1
        TitleRow.BorderSizePixel = 0
        TitleRow.LayoutOrder = 1
        TitleRow.Size = UDim2.new(1, 0, 0, 18)
        TitleRow.Parent = TextHolder

        local TitleLeft = 0

        if Info.Icon and not BigIcon then
            SmallImage = Instance.new("ImageLabel")
            SmallImage.AnchorPoint = Vector2.new(0, 0.5)
            SmallImage.BackgroundTransparency = 1
            SmallImage.BorderSizePixel = 0
            SmallImage.Position = UDim2.fromScale(0, 0.5)
            SmallImage.Size = UDim2.fromOffset(16, 16)
            SmallImage.ImageColor3 = Info.IconColor or Color3.fromRGB(255, 255, 255)
            SmallImage.Parent = TitleRow

            Do.ApplyIcon(SmallImage, Info.Icon)

            TitleLeft = 22
        end

        local TitleLabel = Instance.new("TextLabel")
        TitleLabel.BackgroundTransparency = 1
        TitleLabel.BorderSizePixel = 0
        TitleLabel.Position = UDim2.fromOffset(TitleLeft, 0)
        TitleLabel.Size = UDim2.new(1, -TitleLeft, 1, 0)
        TitleLabel.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
        TitleLabel.Text = Title
        TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        TitleLabel.TextSize = 16
        TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
        TitleLabel.RichText = true
        TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
        TitleLabel.Parent = TitleRow

        local DescriptionLabel = Instance.new("TextLabel")
        DescriptionLabel.BackgroundTransparency = 1
        DescriptionLabel.BorderSizePixel = 0
        DescriptionLabel.LayoutOrder = 2
        DescriptionLabel.Size = UDim2.new(1, 0, 0, 0)
        DescriptionLabel.AutomaticSize = Enum.AutomaticSize.Y
        DescriptionLabel.FontFace = Font.fromEnum(Enum.Font.SourceSans)
        DescriptionLabel.Text = Description
        DescriptionLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
        DescriptionLabel.TextSize = 14
        DescriptionLabel.TextWrapped = true
        DescriptionLabel.RichText = true
        DescriptionLabel.TextXAlignment = Enum.TextXAlignment.Left
        DescriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
        DescriptionLabel.Parent = TextHolder

        local BarHolder = Instance.new("Frame")
        BarHolder.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        BarHolder.BorderSizePixel = 0
        BarHolder.LayoutOrder = 2
        BarHolder.Size = UDim2.new(1, 0, 0, 3)
        BarHolder.Parent = Card

        local Fill = Instance.new("Frame")
        Fill.BackgroundColor3 = NotifyAccent
        Fill.BorderSizePixel = 0
        Fill.Size = Steps and UDim2.fromScale(0, 1) or UDim2.fromScale(1, 1)
        Fill.Parent = BarHolder

        BarHolder.Visible = Steps ~= nil or Duration ~= nil

        local function UpdateVisibility()
            TitleRow.Visible = Title ~= "" or SmallImage ~= nil
            DescriptionLabel.Visible = Description ~= ""
        end

        UpdateVisibility()

        local TimerTween

        function Notification:Destroy()
            if Destroyed then return end
            Destroyed = true

            if TimerTween then
                TimerTween:Cancel()
            end

            Do.Tween(CardStroke, { Transparency = 1 }, 0.3)
            Do.Tween(Card, {
                Position = UDim2.fromOffset(40, 0),
                GroupTransparency = 1,
            }, 0.35).Completed:Once(function()
                if not Holder.Parent then return end

                Holder.AutomaticSize = Enum.AutomaticSize.None
                Holder.Size = UDim2.new(1, 0, 0, Holder.AbsoluteSize.Y)
                Holder.ClipsDescendants = true

                Do.Tween(Holder, { Size = UDim2.new(1, 0, 0, 0) }, 0.25).Completed:Once(function()
                    Holder:Destroy()
                end)
            end)
        end

        function Notification:ChangeTitle(v)
            Title = v or ""
            TitleLabel.Text = Title
            UpdateVisibility()
        end

        function Notification:ChangeDescription(v)
            Description = v or ""
            DescriptionLabel.Text = Description
            UpdateVisibility()
        end

        function Notification:ChangeStep(v)
            if not Steps then return end

            Step = math.clamp(v, 0, Steps)
            Do.Tween(Fill, { Size = UDim2.fromScale(Step / math.max(Steps, 1), 1) }, 0.35)
        end

        function Notification:ChangeIcon(v)
            local Target = BigImage or SmallImage

            if Target then
                Do.ApplyIcon(Target, v)
            end
        end

        if Info.SoundId then
            local SoundId = tostring(Info.SoundId)

            if SoundId:match("^%d+$") then
                SoundId = "rbxassetid://" .. SoundId
            end

            local Sound = Instance.new("Sound")
            Sound.SoundId = SoundId
            Sound.Volume = 1
            Sound.Parent = SG
            Sound:Play()
            Sound.Ended:Once(function() Sound:Destroy() end)
            task.delay(10, function() Sound:Destroy() end)
        end

        Do.Tween(CardStroke, { Transparency = 0 }, 0.4)
        Do.Tween(Card, {
            Position = UDim2.fromOffset(0, 0),
            GroupTransparency = 0,
        }, 0.5)

        if Duration then
            if not Steps then
                TimerTween = Tween:Create(Fill, TweenInfo.new(Duration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
                TimerTween:Play()
            end

            task.delay(Duration, function()
                Notification:Destroy()
            end)
        end

        if typeof(Info.Time) == "Instance" then
            Info.Time.Destroying:Once(function()
                Notification:Destroy()
            end)
        end

        return Notification
    end

	function Window:AddDraggableLabel(Info)
        if type(Info) ~= "table" then
            Info = { Text = tostring(Info or "Label") }
        end

        local Label = {}

        local Frame = Instance.new("Frame")
        Frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        Frame.BackgroundTransparency = 0.15
        Frame.BorderSizePixel = 0
        Frame.Position = Info.Position or UDim2.fromOffset(12, 60)
        Frame.Size = UDim2.fromOffset(0, 30)
        Frame.Visible = Info.Visible ~= false
        Frame.ZIndex = 5
        Frame.Parent = Kortonic.SG

        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(0, 6)
        Corner.Parent = Frame

        local Stroke = Instance.new("UIStroke")
        Stroke.Color = Color3.fromRGB(50, 50, 50)
        Stroke.Parent = Frame

        local Content = Instance.new("Frame")
        Content.AutomaticSize = Enum.AutomaticSize.X
        Content.BackgroundTransparency = 1
        Content.Size = UDim2.fromOffset(0, 30)
        Content.Parent = Frame

        local Padding = Instance.new("UIPadding")
        Padding.PaddingLeft = UDim.new(0, 10)
        Padding.PaddingRight = UDim.new(0, 10)
        Padding.Parent = Content

        local Layout = Instance.new("UIListLayout")
        Layout.FillDirection = Enum.FillDirection.Horizontal
        Layout.VerticalAlignment = Enum.VerticalAlignment.Center
        Layout.SortOrder = Enum.SortOrder.LayoutOrder
        Layout.Padding = UDim.new(0, 6)
        Layout.Parent = Content

        local Icon = Instance.new("ImageLabel")
        Icon.BackgroundTransparency = 1
        Icon.LayoutOrder = 1
        Icon.Size = UDim2.fromOffset(16, 16)
        Icon.Parent = Content

        local Text = Instance.new("TextLabel")
        Text.AutomaticSize = Enum.AutomaticSize.X
        Text.BackgroundTransparency = 1
        Text.LayoutOrder = 2
        Text.Size = UDim2.fromOffset(0, 18)
        Text.FontFace = Font.fromEnum(Enum.Font.SourceSansBold)
        Text.RichText = true
        Text.Text = Info.Text or "Label"
        Text.TextColor3 = Color3.fromRGB(255, 255, 255)
        Text.TextSize = 15
        Text.Parent = Content

        local Line = Instance.new("Frame")
        Line.AnchorPoint = Vector2.new(0, 1)
        Line.BackgroundColor3 = Accent
        Line.BorderSizePixel = 0
        Line.Position = UDim2.fromScale(0, 1)
        Line.Size = UDim2.new(1, 0, 0, 1)
        Line.Parent = Frame

        local Fade = Instance.new("UIGradient")
        Fade.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.15, 0),
            NumberSequenceKeypoint.new(0.85, 0),
            NumberSequenceKeypoint.new(1, 1),
        })
        Fade.Parent = Line

        local function Fit()
            Frame.Size = UDim2.fromOffset(Content.AbsoluteSize.X, 30)
        end

        local Start = #Connection
        table.insert(Connection, Content:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit))
        Do.Drag(Frame, Frame, false)
        local Mine = { table.unpack(Connection, Start + 1) }

        function Label:SetText(v)
            Text.Text = tostring(v)
        end

        function Label:SetIcon(v)
            Icon.Visible = v ~= nil and v ~= ""
            if Icon.Visible then
                Do.ApplyIcon(Icon, v)
            end
        end

        function Label:SetVisible(v)
            Frame.Visible = v == true
        end

        function Label:Destroy()
            for _, Conn in ipairs(Mine) do
                Conn:Disconnect()
            end
            Frame:Destroy()
        end

        Label:SetIcon(Info.Icon)
        Fit()

        return Label
    end

	if Info.CustomCursor then
    	ApplyCursor()
	end

    return Window
end

return Kortonic
