# A bell made with Web Audio, so there is no sound file to ship.
audio = null

window.Bell =
  # Browsers only allow sound after a click, so call this from one.
  prepare: ->
    AudioContext = window.AudioContext or window.webkitAudioContext
    audio or= new AudioContext() if AudioContext
    audio?.resume()

  ring: ->
    return unless audio
    audio.resume()
    for strike in [0..2]
      at = audio.currentTime + strike
      # Overtones above the main note are what make it sound like a bell.
      for [frequency, volume, seconds] in [[880, 0.3, 2.5], [1760, 0.15, 1.5], [2640, 0.08, 1], [4752, 0.04, 0.5]]
        tone = audio.createOscillator()
        gain = audio.createGain()
        tone.frequency.value = frequency
        gain.gain.setValueAtTime volume, at
        gain.gain.exponentialRampToValueAtTime 0.0001, at + seconds
        tone.connect gain
        gain.connect audio.destination
        tone.start at
        tone.stop at + seconds
    return
