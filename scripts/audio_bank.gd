extends RefCounted
# Loads the real CC0 recordings fetched at build time (res://audio/*.ogg or *.wav).
# If a download failed in the build and the file is missing, the caller's
# generated fallback stream is used instead, so the game always has sound.

var cache: Dictionary = {}


func stream(sound_name: String, fallback, loop: bool = false):
    if cache.has(sound_name):
        return cache[sound_name]
    for ext in ["ogg", "wav"]:
        var path := "res://audio/%s.%s" % [sound_name, ext]
        if ResourceLoader.exists(path):
            var s = load(path)
            if s != null:
                if loop:
                    if s is AudioStreamOggVorbis:
                        s.loop = true
                    elif s is AudioStreamWAV:
                        s.loop_mode = AudioStreamWAV.LOOP_FORWARD
                        s.loop_begin = 0
                        var bytes_per_frame := 2
                        if s.format == AudioStreamWAV.FORMAT_8_BITS:
                            bytes_per_frame = 1
                        if s.stereo:
                            bytes_per_frame = bytes_per_frame * 2
                        s.loop_end = int(s.data.size() / bytes_per_frame)
                cache[sound_name] = s
                return s
    return fallback
