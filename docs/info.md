## How it works

As a guitar nerd, I knew I needed a niche device to play music, so I built a simple theremin.
<img width="150" height="125" alt="image" src="https://github.com/user-attachments/assets/36737729-adf1-4d7f-8f4a-e9f0cab38efe" />





This project implements a digital theremin using an ultrasonic distance sensor and a piezoelectric buzzer. The ultrasonic sensor measures the distance to a user's hand by sending a trigger pulse and receiving an ECHO pulse whose duration corresponds to the measured distance.

The design operates with a 100 kHz clock. It generates a 20 µs trigger pulse every 100 ms and synchronizes the incoming ECHO signal before measuring its duration.

The measured ECHO pulse duration determines one of six selectable audio pitches. The design generates square-wave audio signals using different bits of its internal timer, avoiding the need for a separate audio oscillator. The selected tone is output through the AUDIO pin to drive a piezo buzzer.

Moving a hand closer to or farther from the sensor changes the measured distance and therefore changes the pitch.

## How to test

1. Connect an ultrasonic distance sensor to the project:
   - ECHO to `ui_in[0]`
   - TRIG to `uo_out[0]`
2. Connect a piezoelectric buzzer between `uo_out[1]` and GND.
3. Provide the required clock and reset signals.
4. Power the ultrasonic sensor using its required supply voltage.
5. Move your hand toward and away from the sensor.
6. Listen for changes in the buzzer's pitch as the measured distance changes.

The project uses six discrete pitch levels rather than continuously varying frequencies.

## External hardware

- Ultrasonic distance sensor (such as an HC-SR04)
- Piezoelectric buzzer
- Appropriate power supply for the ultrasonic sensor
- Common ground between the sensor, buzzer, and chip

**Pin assignments:**

| Chip pin | Connection |
|---|---|
| `ui_in[0]` | Ultrasonic sensor ECHO |
| `uo_out[0]` | Ultrasonic sensor TRIG |
| `uo_out[1]` | Piezo buzzer signal |
| GND | Common ground |
