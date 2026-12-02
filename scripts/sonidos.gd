extends Node
## Genera efectos de sonido cortos en memoria (AudioStreamWAV), sin archivos externos.
## Usa AudioStreamPlayer3D para eventos del mundo (audio espacial en VR) y AudioStreamPlayer para el jugador.

const FRECUENCIA_MUESTREO := 22050

var _wav_salto: AudioStreamWAV
var _wav_credito: AudioStreamWAV
var _wav_trampolin: AudioStreamWAV
var _wav_checkpoint: AudioStreamWAV
var _wav_meta: AudioStreamWAV
var _wav_reaparecer: AudioStreamWAV

var _reproductor_ui: AudioStreamPlayer
var _reproductores_3d: Array[AudioStreamPlayer3D] = []
var _indice_3d := 0


func _ready() -> void:
	_wav_salto = _crear_barrido(240.0, 440.0, 0.10, 0.25)
	_wav_reaparecer = _crear_barrido(420.0, 220.0, 0.16, 0.22)
	_wav_trampolin = _crear_barrido(170.0, 620.0, 0.26, 0.35)
	_wav_credito = _crear_notas(PackedFloat32Array([1046.5, 1318.5]), 0.08, 0.28)
	_wav_checkpoint = _crear_notas(PackedFloat32Array([659.25, 830.61, 987.77]), 0.09, 0.28)
	_wav_meta = _crear_notas(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.14, 0.32)

	_reproductor_ui = AudioStreamPlayer.new()
	_reproductor_ui.volume_db = -8.0
	add_child(_reproductor_ui)

	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.volume_db = -6.0
		p.unit_size = 12.0
		add_child(p)
		_reproductores_3d.append(p)


func reproducir_salto() -> void:
	_reproductor_ui.stream = _wav_salto
	_reproductor_ui.play()


func reproducir_reaparecer() -> void:
	_reproductor_ui.stream = _wav_reaparecer
	_reproductor_ui.play()


func reproducir_credito(posicion: Vector3) -> void:
	_tocar_3d(_wav_credito, posicion)


func reproducir_trampolin(posicion: Vector3) -> void:
	_tocar_3d(_wav_trampolin, posicion)


func reproducir_punto_control(posicion: Vector3) -> void:
	_tocar_3d(_wav_checkpoint, posicion)


func reproducir_meta(posicion: Vector3) -> void:
	_tocar_3d(_wav_meta, posicion)


func _tocar_3d(wav: AudioStreamWAV, posicion: Vector3) -> void:
	var p := _reproductores_3d[_indice_3d]
	_indice_3d = (_indice_3d + 1) % _reproductores_3d.size()
	p.global_position = posicion
	p.stream = wav
	p.play()


func _crear_barrido(f_ini: float, f_fin: float, duracion: float, volumen: float) -> AudioStreamWAV:
	var muestras := int(FRECUENCIA_MUESTREO * duracion)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var fase := 0.0
	for i in muestras:
		var t := float(i) / float(muestras)
		var freq := lerpf(f_ini, f_fin, t)
		fase += TAU * freq / float(FRECUENCIA_MUESTREO)
		var envolvente := sin(PI * t)
		var valor := int(clampf(sin(fase) * envolvente * volumen, -1.0, 1.0) * 32767.0)
		datos.encode_s16(i * 2, valor)
	return _empaquetar_wav(datos)


func _crear_notas(frecuencias: PackedFloat32Array, duracion_nota: float, volumen: float) -> AudioStreamWAV:
	var muestras_nota := int(FRECUENCIA_MUESTREO * duracion_nota)
	var total := muestras_nota * frecuencias.size()
	var datos := PackedByteArray()
	datos.resize(total * 2)
	var offset := 0
	for freq in frecuencias:
		for i in muestras_nota:
			var t := float(i) / float(muestras_nota)
			var envolvente := (1.0 - t) * minf(t * 20.0, 1.0)
			var onda := sin(TAU * freq * float(i) / float(FRECUENCIA_MUESTREO))
			var valor := int(clampf(onda * envolvente * volumen, -1.0, 1.0) * 32767.0)
			datos.encode_s16((offset + i) * 2, valor)
		offset += muestras_nota
	return _empaquetar_wav(datos)


func _empaquetar_wav(datos: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = FRECUENCIA_MUESTREO
	wav.stereo = false
	wav.data = datos
	return wav
