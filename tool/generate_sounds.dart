import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 22050;

double tone(double time, double frequency) =>
    sin(2 * pi * frequency * time) + 0.18 * sin(4 * pi * frequency * time);

void writeWave(String name, double seconds, double Function(double) sample) {
  final count = (seconds * sampleRate).round();
  final data = ByteData(44 + count * 2);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + count * 2, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, count * 2, Endian.little);
  for (var i = 0; i < count; i++) {
    data.setInt16(
      44 + i * 2,
      (sample(i / sampleRate).clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }
  File('assets/sounds/$name.wav').writeAsBytesSync(data.buffer.asUint8List());
}

double bell(double t, double frequency, double duration) {
  if (t < 0 || t >= duration) return 0;
  return tone(t, frequency) *
      min(t / 0.015, 1) *
      exp(-4 * t / duration) *
      min((duration - t) / 0.04, 1);
}

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  writeWave('click', 0.12, (t) => 0.22 * bell(t, 660, 0.12));
  writeWave(
    'snap',
    0.24,
    (t) => 0.2 * bell(t, 523.25, 0.24) + 0.12 * bell(t - 0.045, 783.99, 0.18),
  );
  writeWave('win', 1.5, (t) {
    var value = 0.0;
    const notes = [523.25, 659.25, 783.99, 1046.5];
    for (var i = 0; i < notes.length; i++) {
      value += 0.16 * bell(t - i * 0.18, notes[i], 0.9);
    }
    return value;
  });
  // 24 saniyelik döngü; sınırı aşan notalar başta devam eder.
  const notes = [
    261.63,
    329.63,
    392.0,
    329.63,
    220.0,
    261.63,
    329.63,
    392.0,
    174.61,
    261.63,
    349.23,
    261.63,
    196.0,
    293.66,
    392.0,
    293.66,
  ];
  writeWave('music', 24, (t) {
    var value = 0.0;
    for (var i = 0; i < notes.length; i++) {
      final age = (t - i * 1.5 + 24) % 24;
      value += 0.12 * bell(age, notes[i], 3.8);
      value += 0.055 * bell(age, notes[i] / 2, 4.5);
    }
    return value;
  });
}
