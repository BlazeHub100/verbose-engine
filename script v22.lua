local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- ตัวแปรหลักสำหรับพิกัดและวิถีกระสุน
local CurrentTargetPos: Vector3? = nil
local SelectedTargetModel: Model? = nil
local SilentAimEnabled = true
local WallbangEnabled = true

-- ค่าจูนความแม่นยำ (ลดปัญหายิงต่ำ/ติดขอบตอนยืน)
local PREDICTION_TIME = 0.08
local HEIGHT_OFFSET = Vector3.new(0, 0.35, 0)

-- ทำให้ UI และปุ่มลากย้ายได้ทั้งมือถือและคอม
local function makeDraggable(guiObject: GuiObject)
	local dragging = false
	local dragStart: Vector2? = nil
	local startPos: UDim2? = nil

	guiObject.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = guiObject.Position
		end
	end)

	guiObject.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging or not dragStart or not startPos then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			guiObject.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- สร้าง ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BotSelectorSilentAimUI"
screenGui.ResetOnSpawn = false
pcall(function() screenGui.Parent = CoreGui end)
if not screenGui.Parent then
	screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- ปุ่มเปิด-ปิด UI (ลากได้)
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleButton"
toggleBtn.Size = UDim2.fromOffset(128, 38)
toggleBtn.Position = UDim2.fromOffset(20, 110)
toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
toggleBtn.TextColor3 = Color3.fromRGB(240, 244, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.Text = "เปิด / ปิด UI"
toggleBtn.BorderSizePixel = 0
toggleBtn.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 10)
toggleCorner.Parent = toggleBtn

local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = Color3.fromRGB(80, 145, 255)
toggleStroke.Thickness = 1.2
toggleStroke.Parent = toggleBtn

makeDraggable(toggleBtn)

-- หน้าต่าง UI หลัก (ลากได้)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = UDim2.fromOffset(300, 340)
mainFrame.Position = UDim2.fromOffset(160, 110)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 23, 31)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 14)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(58, 68, 92)
mainStroke.Thickness = 1.2
mainStroke.Parent = mainFrame

makeDraggable(mainFrame)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -20, 0, 26)
titleLabel.Position = UDim2.fromOffset(10, 8)
titleLabel.BackgroundTransparency = 1
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.Text = "BOT / NPC TARGET SELECTOR"
titleLabel.Parent = mainFrame

-- กล่องแสดงชื่อที่เลือก + พิกัดสด
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 64)
statusLabel.Position = UDim2.fromOffset(10, 38)
statusLabel.BackgroundColor3 = Color3.fromRGB(29, 34, 46)
statusLabel.TextColor3 = Color3.fromRGB(205, 215, 235)
statusLabel.Font = Enum.Font.Code
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Text = "เป้าหมายที่เลือก: ยังไม่ได้เลือก\nพิกัด: -"
statusLabel.Parent = mainFrame

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 8)
statusCorner.Parent = statusLabel

-- หัวข้อรายการบอท/NPC
local listHeader = Instance.new("TextLabel")
listHeader.Size = UDim2.new(1, -20, 0, 20)
listHeader.Position = UDim2.fromOffset(10, 108)
listHeader.BackgroundTransparency = 1
listHeader.TextXAlignment = Enum.TextXAlignment.Left
listHeader.TextColor3 = Color3.fromRGB(160, 175, 205)
listHeader.Font = Enum.Font.GothamBold
listHeader.TextSize = 11
listHeader.Text = "รายชื่อ Bot / NPC ในแมพ (แตะเพื่อเลือก):"
listHeader.Parent = mainFrame

-- รายการบอท/NPC แบบเลื่อนได้
local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -20, 0, 122)
listScroll.Position = UDim2.fromOffset(10, 130)
listScroll.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 5
listScroll.CanvasSize = UDim2.fromOffset(0, 0)
listScroll.Parent = mainFrame

local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = listScroll

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listScroll

local listPadding = Instance.new("UIPadding")
listPadding.PaddingTop = UDim.new(0, 4)
listPadding.PaddingBottom = UDim.new(0, 4)
listPadding.PaddingLeft = UDim.new(0, 4)
listPadding.PaddingRight = UDim.new(0, 4)
listPadding.Parent = listScroll

-- ปุ่มเปิด-ปิดเบี่ยงวิถีกระสุน
local silentBtn = Instance.new("TextButton")
silentBtn.Size = UDim2.new(1, -20, 0, 32)
silentBtn.Position = UDim2.fromOffset(10, 260)
silentBtn.BackgroundColor3 = Color3.fromRGB(36, 168, 108)
silentBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
silentBtn.Font = Enum.Font.GothamBold
silentBtn.TextSize = 12
silentBtn.Text = "เบี่ยงวิถีกระสุนไปหาตัวที่เลือก: เปิด"
silentBtn.BorderSizePixel = 0
silentBtn.Parent = mainFrame

local silentCorner = Instance.new("UICorner")
silentCorner.CornerRadius = UDim.new(0, 8)
silentCorner.Parent = silentBtn

-- ปุ่มเปิด-ปิดยิงทะลุ
local wallBtn = Instance.new("TextButton")
wallBtn.Size = UDim2.new(1, -20, 0, 32)
wallBtn.Position = UDim2.fromOffset(10, 298)
wallBtn.BackgroundColor3 = Color3.fromRGB(185, 110, 32)
wallBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
wallBtn.Font = Enum.Font.GothamBold
wallBtn.TextSize = 12
wallBtn.Text = "ยิงทะลุ (Wallbang): เปิด"
wallBtn.BorderSizePixel = 0
wallBtn.Parent = mainFrame

local wallCorner = Instance.new("UICorner")
wallCorner.CornerRadius = UDim.new(0, 8)
wallCorner.Parent = wallBtn

toggleBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
end)

silentBtn.MouseButton1Click:Connect(function()
	SilentAimEnabled = not SilentAimEnabled
	silentBtn.Text = SilentAimEnabled and "เบี่ยงวิถีกระสุนไปหาตัวที่เลือก: เปิด" or "เบี่ยงวิถีกระสุนไปหาตัวที่เลือก: ปิด"
	silentBtn.BackgroundColor3 = SilentAimEnabled and Color3.fromRGB(36, 168, 108) or Color3.fromRGB(75, 80, 95)
end)

wallBtn.MouseButton1Click:Connect(function()
	WallbangEnabled = not WallbangEnabled
	wallBtn.Text = WallbangEnabled and "ยิงทะลุ (Wallbang): เปิด" or "ยิงทะลุ (Wallbang): ปิด"
	wallBtn.BackgroundColor3 = WallbangEnabled and Color3.fromRGB(185, 110, 32) or Color3.fromRGB(75, 80, 95)
end)

-- ตรวจชิ้นส่วนเป้าหมายเฉพาะ Bot / NPC ที่ยังมีชีวิตอยู่
local function getValidBotOrNpcPart(model: Instance?): BasePart?
	if not model or not model:IsA("Model") or not model.Parent then return nil end
	if LocalPlayer.Character and model == LocalPlayer.Character then return nil end
	if Players:GetPlayerFromCharacter(model) then return nil end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return nil end

	local part = model:FindFirstChild("Head")
		or model:FindFirstChild("Hitbox_Torso")
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")

	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

-- สแกนหา Bot / NPC ทั้งแมพที่ยังมีชีวิต
local function getAllAliveBotsAndNpcs(): {Model}
	local results = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
			if getValidBotOrNpcPart(obj) then
				table.insert(results, obj)
			end
		end
	end
	return results
end

-- จัดการปุ่มรายชื่อใน ScrollingFrame (ตายแล้วลบออก / เกิดใหม่เพิ่มเข้าทันที)
local entryButtons: {[Model]: TextButton} = {}

local function refreshBotList()
	local aliveList = getAllAliveBotsAndNpcs()
	local aliveSet: {[Model]: boolean} = {}

	for _, botModel in ipairs(aliveList) do
		aliveSet[botModel] = true

		if not entryButtons[botModel] then
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 28)
			btn.BackgroundColor3 = Color3.fromRGB(38, 44, 58)
			btn.TextColor3 = Color3.fromRGB(235, 240, 255)
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.BorderSizePixel = 0
			btn.Parent = listScroll

			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = btn

			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 8)
			pad.Parent = btn

			btn.MouseButton1Click:Connect(function()
				if SelectedTargetModel == botModel then
					SelectedTargetModel = nil
					CurrentTargetPos = nil
				else
					SelectedTargetModel = botModel
				end
			end)

			entryButtons[botModel] = btn
		end

		local btn = entryButtons[botModel]
		local hum = botModel:FindFirstChildOfClass("Humanoid")
		local hpText = hum and string.format(" (HP: %d)", math.floor(hum.Health)) or ""
		local isSelected = (SelectedTargetModel == botModel)

		btn.Text = (isSelected and "▶ [กำลังล็อก] " or "   ") .. botModel.Name .. hpText
		btn.BackgroundColor3 = isSelected and Color3.fromRGB(48, 122, 235) or Color3.fromRGB(38, 44, 58)
	end

	-- ลบปุ่มของตัวที่ตายหรือหายไปออกจากลิสต์ทันที
	for model, btn in pairs(entryButtons) do
		if not aliveSet[model] then
			btn:Destroy()
			entryButtons[model] = nil
			if SelectedTargetModel == model then
				SelectedTargetModel = nil
				CurrentTargetPos = nil
			end
		end
	end

	listScroll.CanvasSize = UDim2.fromOffset(0, listLayout.AbsoluteContentSize.Y + 8)
end

-- อัปเดตลิสต์และพิกัดสดทุกเฟรม
local scanTimer = 0
RunService.RenderStepped:Connect(function(dt)
	scanTimer += dt
	if scanTimer >= 0.2 then
		scanTimer = 0
		refreshBotList()
	end

	local part = getValidBotOrNpcPart(SelectedTargetModel)
	if SelectedTargetModel and part then
		local velocity = part.AssemblyLinearVelocity
		CurrentTargetPos = part.Position + HEIGHT_OFFSET + (velocity * PREDICTION_TIME)

		statusLabel.Text = string.format(
			"เป้าหมายที่เลือก: %s\nพิกัด: %.1f, %.1f, %.1f",
			SelectedTargetModel.Name,
			CurrentTargetPos.X,
			CurrentTargetPos.Y,
			CurrentTargetPos.Z
		)
	else
		if SelectedTargetModel then
			SelectedTargetModel = nil
			refreshBotList()
		end
		CurrentTargetPos = nil
		statusLabel.Text = "เป้าหมายที่เลือก: ยังไม่ได้เลือก (แตะชื่อด้านล่าง)\nพิกัด: -"
	end
end)

-- โค้ดดักจับและเบี่ยงวิถีกระสุน (Raycast Hook)
if hookmetamethod and getnamecallmethod then
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		local method = getnamecallmethod()
		local args = {...}

		if not checkcaller() and SilentAimEnabled and CurrentTargetPos then
			if self == workspace and method == "Raycast" then
				local origin = args[1]
				if typeof(origin) == "Vector3" then
					-- ยกจุดปล่อยลำแสงขึ้นเล็กน้อยเพื่อลดการติดขอบเวลาไม่ได้กระโดด
					local adjustedOrigin = origin + Vector3.new(0, 0.25, 0)
					args[1] = adjustedOrigin
					args[2] = (CurrentTargetPos - adjustedOrigin).Unit * 1000

					if WallbangEnabled and typeof(args[3]) == "RaycastParams" then
						local params: RaycastParams = args[3]
						params.FilterType = Enum.RaycastFilterType.Include
						if SelectedTargetModel then
							params.FilterDescendantsInstances = {SelectedTargetModel}
						end
					end
					return oldNamecall(self, unpack(args))
				end
			elseif self == workspace and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist") then
				local oldRay = args[1]
				if typeof(oldRay) == "Ray" then
					local adjustedOrigin = oldRay.Origin + Vector3.new(0, 0.25, 0)
					args[1] = Ray.new(adjustedOrigin, (CurrentTargetPos - adjustedOrigin).Unit * 1000)
					return oldNamecall(self, unpack(args))
				end
			end
		end

		return oldNamecall(self, ...)
	end)
end