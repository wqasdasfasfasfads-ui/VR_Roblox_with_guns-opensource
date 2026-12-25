return {
	Pistol  = {cap = 12, dmg = 25,  rate = 0.3,  n = 1, spread = 1, auto = true,  mag = "Mesh2", slide = "Mesh3", well = Vector3.new(0, -0.1, 0.02),  rack = Vector3.new(0, 0.48, 0.2)},
	Rifle   = {cap = 30, dmg = 20,  rate = 0.11, n = 1, spread = 2, auto = true,  well = Vector3.new(0, -0.25, -0.7), rack = Vector3.new(0, 0.3, 0.15)},
	Shotgun = {cap = 6,  dmg = 14,  rate = 0.9,  n = 8, spread = 5, auto = false, shells = true, pump = true, well = Vector3.new(0, -0.05, -0.6), rack = Vector3.new(0, 0.05, -1.7)},
	Sniper  = {cap = 5,  dmg = 100, rate = 1.4,  n = 1, spread = 0, auto = false, mag = "Mesh2", slide = "Mesh3", pump = true, well = Vector3.new(-0.02, 0, -0.86), rack = Vector3.new(0.1, 0.17, -0.45)},
}
