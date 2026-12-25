-- точки відносно Handle (вперед = -Z)
return {
	Pistol  = {cap = 12, auto = true,  mag = "Mesh2", slide = "Mesh3", well = Vector3.new(0, -0.1, 0.02),  rack = Vector3.new(0, 0.48, 0.2)},
	Rifle   = {cap = 30, auto = true,  well = Vector3.new(0, -0.25, -0.7), rack = Vector3.new(0, 0.3, 0.15)},
	Shotgun = {cap = 6,  auto = false, shells = true, pump = true, well = Vector3.new(0, -0.05, -0.6), rack = Vector3.new(0, 0.05, -1.7)},
	Sniper  = {cap = 5,  auto = false, mag = "Mesh2", slide = "Mesh3", pump = true, well = Vector3.new(-0.02, 0, -0.86), rack = Vector3.new(0.1, 0.17, -0.45)},
}
