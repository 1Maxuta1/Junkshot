--!strict
--[[
	TrailStyles: how every trail cosmetic (CosmeticsConfig category "Aura") looks. The server
	builds it (CosmeticsService), the shop draws a preview from the same colors.

	Cheap on purpose: a few Trail objects and one or two small particle emitters per player.
	Clients switch the particles off while standing still and with Lite graphics, and cycle the
	colors of the rainbow trail (client/CompanionController).

	  Bands      ribbons: from High to Low (studs from the torso's middle), its colors and the
	             seconds it stays; Rainbow = the clients cycle its hue (Hue = its start)
	  Particles  Texture "sparkle" | "fire" | "smoke", Rate, Size, Life, Speed, Rise (up/down)
]]

export type Band = { High: number, Low: number, Colors: { Color3 }, Life: number, Fade: number, Rainbow: boolean?, Hue: number? }
export type Particles = { Texture: string, Colors: { Color3 }, Rate: number, Size: number, Life: number, Speed: number, Rise: number, Height: number }
export type Style = { Bands: { Band }, Particles: { Particles } }

local rgb = Color3.fromRGB
local white = rgb(255, 255, 255)

local function band(high: number, low: number, life: number, fade: number, ...: Color3): Band
	return { High = high, Low = low, Colors = { ... }, Life = life, Fade = fade }
end

local function rainbow(high: number, low: number, hue: number, life: number): Band
	return {
		High = high, Low = low, Life = life, Fade = 0.15, Rainbow = true, Hue = hue,
		Colors = { Color3.fromHSV(hue, 0.85, 1), Color3.fromHSV((hue + 0.18) % 1, 0.85, 1) },
	}
end

local TrailStyles: { [string]: Style } = {
	-- 49: one ice ribbon with a white edge and slowly falling snow
	aura_frost = {
		Bands = {
			band(0.55, -0.55, 0.7, 0.3, rgb(190, 240, 255), rgb(80, 160, 255)),
			band(0.7, 0.55, 0.6, 0.1, white, rgb(190, 235, 255)),
		},
		Particles = {
			{ Texture = "sparkle", Colors = { white, rgb(170, 225, 255) }, Rate = 6, Size = 0.28, Life = 1.2, Speed = 0.6, Rise = -3, Height = 0.4 },
		},
	},
	-- 99: two fire ribbons with a hot core, embers rising
	aura_flame = {
		Bands = {
			band(0.9, 0.1, 0.6, 0.2, rgb(255, 230, 90), rgb(255, 90, 30)),
			band(-0.1, -1.0, 0.75, 0.2, rgb(255, 130, 30), rgb(190, 20, 20)),
			band(0.16, -0.12, 0.45, 0, white, rgb(255, 200, 60)),
		},
		Particles = {
			{ Texture = "fire", Colors = { rgb(255, 220, 90), rgb(255, 60, 20) }, Rate = 8, Size = 0.9, Life = 0.5, Speed = 0.8, Rise = 4, Height = -0.4 },
			{ Texture = "sparkle", Colors = { rgb(255, 210, 80), rgb(255, 90, 30) }, Rate = 6, Size = 0.22, Life = 1.1, Speed = 1.6, Rise = 5, Height = 0.2 },
		},
	},
	-- Aurora Pass
	aura_northern_lights = {
		Bands = {
			band(1.25, 0.5, 0.9, 0.35, rgb(110, 255, 200), rgb(70, 190, 255)),
			band(0.35, -0.45, 1.05, 0.35, rgb(90, 200, 255), rgb(150, 120, 255)),
			band(-0.6, -1.5, 0.85, 0.4, rgb(175, 120, 255), rgb(255, 110, 220)),
			band(0.47, 0.37, 0.8, 0.05, white, rgb(150, 255, 230)),
		},
		Particles = {
			{ Texture = "sparkle", Colors = { rgb(130, 255, 215), rgb(180, 120, 255) }, Rate = 7, Size = 0.35, Life = 1.2, Speed = 1, Rise = 0.5, Height = 0 },
		},
	},
	-- 149: deep space ribbons, bright core, twinkling stars and a soft nebula
	aura_galaxy = {
		Bands = {
			band(1.35, 0.55, 1.1, 0.25, rgb(80, 60, 255), rgb(30, 10, 90)),
			band(0.4, -0.35, 1.3, 0.2, rgb(210, 80, 255), rgb(60, 20, 160)),
			band(-0.5, -1.45, 1.0, 0.25, rgb(255, 90, 180), rgb(90, 20, 130)),
			band(0.1, -0.02, 1.2, 0, white, rgb(120, 220, 255)),
			band(0.98, 0.9, 0.9, 0, rgb(150, 230, 255), rgb(120, 80, 255)),
		},
		Particles = {
			{ Texture = "sparkle", Colors = { white, rgb(255, 220, 130) }, Rate = 9, Size = 0.4, Life = 1.4, Speed = 1.2, Rise = 0, Height = 0.1 },
			{ Texture = "smoke", Colors = { rgb(150, 70, 255), rgb(50, 90, 255) }, Rate = 5, Size = 1.6, Life = 0.9, Speed = 0.3, Rise = 0, Height = -0.2 },
		},
	},
	-- 299: seven rainbow ribbons that change color, a white core and golden sparks
	aura_rainbow = {
		Bands = {
			rainbow(1.55, 1.15, 0, 1.0),
			rainbow(1.1, 0.7, 0.14, 1.15),
			rainbow(0.65, 0.25, 0.28, 1.3),
			rainbow(0.2, -0.2, 0.42, 1.45),
			rainbow(-0.25, -0.65, 0.56, 1.3),
			rainbow(-0.7, -1.1, 0.7, 1.15),
			rainbow(-1.15, -1.55, 0.84, 1.0),
			band(0.05, -0.05, 1.5, 0, white, rgb(255, 240, 190)),
		},
		Particles = {
			{ Texture = "sparkle", Colors = { rgb(255, 215, 80), white }, Rate = 12, Size = 0.5, Life = 1.3, Speed = 2, Rise = 1, Height = 0.3 },
			{ Texture = "sparkle", Colors = { rgb(255, 120, 200), rgb(120, 220, 255) }, Rate = 7, Size = 0.3, Life = 1.6, Speed = 1, Rise = -2, Height = -1.4 },
		},
	},
}

return TrailStyles
