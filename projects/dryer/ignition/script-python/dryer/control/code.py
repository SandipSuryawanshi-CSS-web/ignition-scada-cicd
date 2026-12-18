# Dryer project library script: dryer.control
# Keep logic here so CI can lint it and views/tags stay thin.

def tempInRange(tempC, setpointC, toleranceC=5.0):
	"""True when dryer temperature is within tolerance of setpoint."""
	return abs(tempC - setpointC) <= toleranceC
