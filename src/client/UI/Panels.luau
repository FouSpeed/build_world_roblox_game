--!strict
-- Fenêtres ouvertes par le joueur : boutique du marchand, mes machines et renaissance.
-- Elles affichent les prix ; le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local Kit = require(script.Parent.Kit)

export type Panels = {
	openShop: (self: Panels) -> (),
	openMachines: (self: Panels) -> (),
	openRebirth: (self: Panels) -> (),
	refresh: (self: Panels) -> (),
	close: (self: Panels) -> (),
	current: (self: Panels) -> string?,
}

type Row = {
	title: string,
	detail: string?,
	button: string?,
	color: Color3?,
	run: (() -> ())?,
}

local Panels = {}

-- `place` démarre la pose d'une machine rangée.
function Panels.new(place: (id: number) -> ()): Panels
	local gui = Kit.screen("Panels", 3)
	local root = Kit.root(gui)

	local window = Kit.frame(root, UDim2.fromOffset(580, 420), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	window.BackgroundTransparency = 0.02
	window.Active = true
	window.Visible = false
	local title = Kit.label(window, UDim2.new(1, -90, 0, 52), UDim2.fromOffset(20, 6), 30)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -24, 1, -76)
	list.Position = UDim2.fromOffset(12, 64)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local opened: string? = nil
	local signature = ""

	local function close()
		opened = nil
		window.Visible = false
	end

	local closeButton = Kit.button(window, UDim2.fromOffset(52, 48), UDim2.new(1, -62, 0, 8), Kit.Colors.Red, close)
	closeButton.Text = "X"

	local function addRows(rows: { Row })
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, row in rows do
			local isHeading = row.detail == nil and row.button == nil
			local line = Kit.frame(list, UDim2.new(1, -12, 0, if isHeading then 34 else 76), UDim2.new())
			line.LayoutOrder = index
			line.BackgroundColor3 = Kit.Colors.PanelLight
			line.BackgroundTransparency = if isHeading then 1 else 0
			local width = if row.button then -190 else -24
			local name = Kit.label(line, UDim2.new(1, width, 0, 28), UDim2.fromOffset(12, if isHeading then 4 else 8), 22)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Text = row.title
			if row.detail then
				local detail = Kit.label(line, UDim2.new(1, width, 0, 36), UDim2.fromOffset(12, 37), 17)
				detail.TextXAlignment = Enum.TextXAlignment.Left
				detail.TextYAlignment = Enum.TextYAlignment.Top
				detail.TextColor3 = Kit.Colors.Soft
				detail.Text = row.detail
			end
			if row.button then
				local button = Kit.button(
					line,
					UDim2.fromOffset(160, 60),
					UDim2.new(1, -168, 0, 8),
					row.color or Kit.Colors.Grey,
					row.run or function() end
				)
				button.Text = row.button
				button.TextSize = 21
			end
		end
	end

	local function planetKey(): string
		return PlanetCatalog.Planets[ClientState.data.planet].Key
	end

	local function priceButton(price: number?, action: () -> ()): (string, Color3, () -> ())
		if not price then
			return Locale.text("button.max"), Kit.Colors.Grey, function() end
		end
		local affordable = ClientState.data.coins >= price
		return Locale.text("price", { n = price }), if affordable then Kit.Colors.Green else Kit.Colors.Grey, action
	end

	local function shopRows(): { Row }
		local data = ClientState.data
		local rows: { Row } = {}

		local capacity = Economy.bagCapacity(data)
		local bagPrice = Economy.bagPrice(data)
		local text, color, run = priceButton(bagPrice, function()
			ClientState.send("upgradeBag")
		end)
		table.insert(rows, {
			title = Locale.text("shop.bag"),
			detail = if bagPrice
				then Locale.text("shop.bag.desc", {
					now = capacity,
					next = Economy.bagCapacityAt(data.bagLevel + 1, data.rebirths),
				})
				else Locale.text("shop.bag.max", { now = capacity }),
			button = text,
			color = color,
			run = run,
		})

		table.insert(rows, { title = Locale.text("shop.section.buy") })
		for _, kind in GameConfig.ShopOrder do
			local price = Economy.machinePrice(data, kind)
			local buyText, buyColor, buy = priceButton(price, function()
				ClientState.send("buy", kind)
			end)
			table.insert(rows, {
				title = Locale.machineName(kind, planetKey()),
				detail = Locale.text(`machine.{kind}.desc`)
					.. "  "
					.. Locale.text("shop.owned", {
						n = Economy.owned(data, kind),
						max = GameConfig.Machines[kind].MaxOwned,
					}),
				button = buyText,
				color = buyColor,
				run = buy,
			})
		end

		table.insert(rows, { title = Locale.text("shop.section.upgrade") })
		for _, machine in data.machines do
			local id = machine.id
			local price = Economy.upgradePrice(machine.kind, machine.level)
			local upgradeText, upgradeColor, upgrade = priceButton(price, function()
				ClientState.send("upgradeMachine", id)
			end)
			table.insert(rows, {
				title = Locale.text("shop.upgrade", {
					name = Locale.machineName(machine.kind, planetKey()),
					level = machine.level,
				}),
				detail = Locale.text(`machine.{machine.kind}.desc`),
				button = upgradeText,
				color = upgradeColor,
				run = upgrade,
			})
		end
		return rows
	end

	local function machineRows(): { Row }
		local rows: { Row } = {}
		local stored = 0
		for _, machine in ClientState.data.machines do
			local id = machine.id
			local inBag = machine.tile == 0
			if inBag then
				stored += 1
			end
			table.insert(rows, {
				title = `{Locale.machineName(machine.kind, planetKey())} · {Locale.text("machine.level", { n = machine.level })}`,
				detail = Locale.text(if inBag then "menu.stored" else "menu.placed"),
				button = Locale.text(if inBag then "button.put" else "button.pickup"),
				color = if inBag then Kit.Colors.Green else Kit.Colors.Blue,
				run = function()
					if inBag then
						close()
						place(id)
					else
						ClientState.send("pickUpMachine", id)
					end
				end,
			})
		end
		if stored == 0 and #ClientState.data.machines <= 1 then
			table.insert(rows, { title = "", detail = Locale.text("menu.empty") })
		end
		return rows
	end

	-- Ne reconstruit la liste que si quelque chose d'affiché a changé, pour ne pas
	-- gêner un défilement ou un appui en cours.
	local function currentSignature(): string
		local data = ClientState.data
		local parts = { opened or "", tostring(data.bagLevel) }
		for _, kind in GameConfig.ShopOrder do
			local price = Economy.machinePrice(data, kind)
			table.insert(parts, tostring(price ~= nil and data.coins >= price))
		end
		local bagPrice = Economy.bagPrice(data)
		table.insert(parts, tostring(bagPrice ~= nil and data.coins >= bagPrice))
		for _, machine in data.machines do
			local price = Economy.upgradePrice(machine.kind, machine.level)
			table.insert(
				parts,
				`{machine.id}:{machine.level}:{machine.tile}:{price ~= nil and data.coins >= price}`
			)
		end
		return table.concat(parts, "|")
	end

	local function refresh()
		if opened ~= "shop" and opened ~= "machines" then
			return
		end
		local wanted = currentSignature()
		if wanted == signature then
			return
		end
		signature = wanted
		addRows(if opened == "shop" then shopRows() else machineRows())
	end

	local confirm = Kit.frame(window, UDim2.new(1, -32, 1, -80), UDim2.fromOffset(16, 66))
	confirm.BackgroundColor3 = Kit.Colors.PanelLight
	confirm.Visible = false
	local body = Kit.label(confirm, UDim2.new(1, -32, 1, -100), UDim2.fromOffset(16, 10), 22)
	local yes = Kit.button(confirm, UDim2.new(0.5, -20, 0, 68), UDim2.new(0, 14, 1, -82), Kit.Colors.Green, function()
		ClientState.send("rebirth")
		close()
	end)
	yes.Text = Locale.text("button.confirm")
	local later = Kit.button(confirm, UDim2.new(0.5, -20, 0, 68), UDim2.new(0.5, 6, 1, -82), Kit.Colors.Grey, close)
	later.Text = Locale.text("button.later")

	local function open(name: string, titleKey: string)
		opened = name
		signature = ""
		title.Text = Locale.text(titleKey)
		list.Visible = name ~= "rebirth"
		confirm.Visible = name == "rebirth"
		list.CanvasPosition = Vector2.zero
		window.Visible = true
		refresh()
	end

	return {
		openShop = function(_)
			open("shop", "shop.title")
		end,
		openMachines = function(_)
			open("machines", "menu.title")
		end,
		openRebirth = function(_)
			local next = PlanetCatalog.Planets[ClientState.data.planet + 1]
			if not next then
				return
			end
			body.Text = Locale.text("rebirth.body", { planet = Locale.text(`planet.{next.Key}`) })
			open("rebirth", "rebirth.title")
		end,
		refresh = function(_)
			refresh()
		end,
		close = function(_)
			close()
		end,
		current = function(_)
			return opened
		end,
	}
end

return Panels
