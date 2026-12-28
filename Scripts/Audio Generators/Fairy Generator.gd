extends AudioStreamPlayer

func generate(data: Dictionary):
	var notes: PackedInt32Array = data.notes
	var nps: float = data.nps
	_generate_sample(notes, nps)
	
func _generate_sample(notes: PackedInt32Array, nps: float = 12):
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.loop_mode = AudioStreamWAV.LOOP_DISABLED
	sample.stereo = false
	sample.mix_rate = 44100
	
	var delta := nps / sample.mix_rate
		
	var phase_time := 0.0
	
	var raw_values := PackedFloat32Array()
	var beat_time := 0.0
	while beat_time < len(notes):
		var value := 0.0

		value += _sinwave_gen(phase_time, _chirp_amplitude(fmod(beat_time, 1)))
		
		raw_values.append(value * 0.5)
		
		var note := notes[int(beat_time)]
		var octave := note / 12 + 5
		note = note % 12
		
		var phase_delta := Persistent.base_scale[note] / sample.mix_rate
		phase_delta *= pow(2, octave)
		phase_time = fmod(phase_time + phase_delta, 1.0)
		
		beat_time += delta
	
	var echo0_values := _echo_filter(raw_values, 8, int(2 / delta), 0.5)
	raw_values = _mix_in(echo0_values, raw_values, 0.5, 0.5)
	
	# Compress
	var values := PackedByteArray()
	for raw_value in raw_values:
		var compressed := int(clamp(raw_value / 2, -0.5, 0.5) * 0xffff)
		values.append(compressed & 0xff)
		values.append(compressed >> 8 & 0xff)
	
	sample.data = values
	set_deferred(&"stream", sample)

func _chirp_amplitude(t: float, peak: float = 0.9) -> float:
	if t > peak:
		return (1 - t) / (1 - peak)
	else:
		return t / peak

func _sinwave_gen(phase: float, amplitude: float) -> float:
	return sin(phase * TAU) * amplitude
	
func _echo_filter(values: PackedFloat32Array, count: int, delay: int, decay: float) -> PackedFloat32Array:
	var original_length := len(values)
	var delayed_values := PackedFloat32Array()
	delayed_values.resize(original_length + delay * count)
	
	for i in len(delayed_values):
		delayed_values[i] = 0
		
	for i in original_length:
		delayed_values[i + delay] = (delayed_values[i] + values[i]) * decay
		
	for i in len(delayed_values) - original_length - delay:
		delayed_values[i + original_length + delay] = delayed_values[i + original_length] * decay
	
	return delayed_values

func _mix_in(values0: PackedFloat32Array, values1: PackedFloat32Array, gain0: float, gain1: float) -> PackedFloat32Array:
	var mixed_values := PackedFloat32Array()
	
	mixed_values.resize(len(values0))
	
	for i in len(values1):
		mixed_values[i] = values0[i] * gain0 + values1[i] * gain1
		
	for i in len(values0) - len(values1):
		mixed_values[i + len(values1)] = values0[i + len(values1)] * gain0
		
	return mixed_values
