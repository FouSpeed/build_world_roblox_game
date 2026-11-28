--!strict
-- Anime le personnage selon l'état calculé par PlanetMotor. Le script "Animate" par défaut
-- dépend de la physique du Humanoid, désactivée sur la planète : on reprend ses animations
-- (donc celles de l'avatar du joueur) et on les joue nous-mêmes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared.Config.MovementConfig)
local PlanetMotor = require(Shared.Movement.PlanetMotor)

local settings = MovementConfig.Animation

local NAMES = { "idle", "walk", "run", "jump", "fall" }
local FALL_SPEED = 8 -- vitesse de descente à partir de laquelle on joue la chute

export type CharacterAnimator = {
	update: (self: CharacterAnimator, state: PlanetMotor.State) -> (),
	destroy: (self: CharacterAnimator) -> (),
}

local CharacterAnimator = {}

function CharacterAnimator.new(character: Model, humanoid: Humanoid): CharacterAnimator
	local tracks: { [string]: AnimationTrack } = {}
	local current: AnimationTrack? = nil
	local destroyed = false
	local disabled: BaseScript? = nil

	task.spawn(function()
		local animator = humanoid:WaitForChild("Animator", 10)
		local animate = character:WaitForChild("Animate", 10)
		if destroyed or not (animator and animator:IsA("Animator")) then
			return
		end
		if not animate then
			warn("Script Animate introuvable : le personnage ne sera pas animé.")
			return
		end
		if animate:IsA("BaseScript") then
			animate.Enabled = false
			disabled = animate
		end
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
		for _, name in NAMES do
			local folder = animate:WaitForChild(name, 5)
			local animation = folder and folder:FindFirstChildWhichIsA("Animation")
			if animation and not destroyed then
				local track = animator:LoadAnimation(animation)
				track.Looped = name ~= "jump"
				track.Priority = if name == "idle"
					then Enum.AnimationPriority.Idle
					else Enum.AnimationPriority.Movement
				tracks[name] = track
			end
		end
	end)

	local function play(name: string, speed: number)
		local track = tracks[name]
		if not track then
			return
		end
		if current ~= track then
			if current then
				current:Stop(settings.FadeTime)
			end
			current = track
			track:Play(settings.FadeTime)
		end
		track:AdjustSpeed(speed)
	end

	return {
		update = function(_, state: PlanetMotor.State)
			local speed = state.velocity.Magnitude
			if not state.grounded then
				play(if state.verticalSpeed < -FALL_SPEED then "fall" else "jump", 1)
			elseif speed > settings.RunThreshold then
				play("run", speed / settings.RunReferenceSpeed)
			elseif speed > 0.5 then
				play("walk", speed / settings.WalkReferenceSpeed)
			else
				play("idle", 1)
			end
		end,
		destroy = function(_)
			destroyed = true
			for _, track in tracks do
				track:Stop(0)
			end
			if disabled then
				disabled.Enabled = true -- Roblox reprend les animations sur l'île
			end
		end,
	}
end

return CharacterAnimator
