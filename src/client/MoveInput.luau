--!strict
-- Lit les commandes de déplacement par défaut de Roblox (clavier, joystick tactile,
-- manette) pour les appliquer ensuite sur la sphère.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

export type MoveInput = {
	read: (self: MoveInput, humanoid: Humanoid) -> (Vector3, boolean, boolean),
}

local MoveInput = {}

function MoveInput.new(): MoveInput
	local playerScripts = localPlayer:WaitForChild("PlayerScripts")
	local playerModule = require(playerScripts:WaitForChild("PlayerModule")) :: any
	local controls = playerModule:GetControls()

	local jumpPressed = false
	UserInputService.JumpRequest:Connect(function()
		jumpPressed = true
	end)

	return {
		-- Renvoie la direction voulue par rapport à la caméra (X à droite, Z vers l'arrière),
		-- l'état maintenu du saut et un nouvel appui depuis la dernière lecture.
		read = function(_, humanoid: Humanoid)
			local move: Vector3 = controls:GetMoveVector()
			if move.Magnitude > 1 then
				move = move.Unit
			end
			local pressed = jumpPressed
			jumpPressed = false
			return move, humanoid.Jump, pressed
		end,
	}
end

return MoveInput
