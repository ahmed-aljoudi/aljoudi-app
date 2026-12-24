/// السمع: من الصوت (١٦ ألف عيّنة بالثانية) لطيف «ميل» مثل Whisper، ومن
/// مخرجات النموذج للحروف الصوتية مع ثقة كل حرف ووقته. منقول من
/// inference.py لنموذج Tajweed v2 (Apache-2.0).
library;

import 'dart:math' as math;
import 'dart:typed_data';

const sampleRate = 16000;
const _nFft = 400, _hop = 160, _bins = _nFft ~/ 2 + 1, nMels = 80;

/// الصمت اللي ينضاف قبل وبعد (مقاطع التدريب تبدي وتخلص بسكوت)
const leadSamples = 6400;

/// أكثر شي يسمعه النموذج بمرة وحدة: ٣٠ ثانية (٣٠٠٠ إطار)
const maxFrames = 3000;

Float32List? _window;
Float64List? _cos, _sin;
Float32List? _mel;

void _init() {
  if (_window != null) return;
  final win = Float32List(_nFft);
  for (var n = 0; n < _nFft; n++) {
    win[n] = 0.5 - 0.5 * math.cos(2 * math.pi * n / _nFft);
  }
  final c = Float64List(_bins * _nFft), s = Float64List(_bins * _nFft);
  for (var k = 0; k < _bins; k++) {
    for (var n = 0; n < _nFft; n++) {
      final a = 2 * math.pi * ((k * n) % _nFft) / _nFft;
      c[k * _nFft + n] = math.cos(a);
      s[k * _nFft + n] = math.sin(a);
    }
  }
  _window = win;
  _cos = c;
  _sin = s;
  _mel = melFilters();
}

/// مرشّحات ميل بطريقة Slaney (نفس faster-whisper)
Float32List melFilters() {
  final fft = [for (var k = 0; k < _bins; k++) k * sampleRate / _nFft];
  const maxMel = 45.245640471924965;
  const fSp = 200.0 / 3;
  const minLogHz = 1000.0, minLogMel = minLogHz / fSp;
  final logstep = math.log(6.4) / 27.0;
  final freqs = <double>[];
  for (var i = 0; i < nMels + 2; i++) {
    final m = maxMel * i / (nMels + 1);
    freqs.add(
      m >= minLogMel ? minLogHz * math.exp(logstep * (m - minLogMel)) : fSp * m,
    );
  }
  final w = Float32List(nMels * _bins);
  for (var i = 0; i < nMels; i++) {
    final enorm = 2.0 / (freqs[i + 2] - freqs[i]);
    for (var k = 0; k < _bins; k++) {
      final lower = -(freqs[i] - fft[k]) / (freqs[i + 1] - freqs[i]);
      final upper = (freqs[i + 2] - fft[k]) / (freqs[i + 2] - freqs[i + 1]);
      final v = math.max(0.0, math.min(lower, upper));
      w[i * _bins + k] = v * enorm;
    }
  }
  return w;
}

/// إطار ميل واحد [t] (قبل التطبيع، لوغاريتم عشري) من [x] بنفس طريقة
/// [logMel]. المتابعة المباشرة تحسب بس الإطارات الجديدة وتخلّي القديمة.
Float64List logMelFrame(Float32List x, int t) {
  _init();
  final win = _window!, cs = _cos!, sn = _sin!, mel = _mel!;
  final len = x.length;
  const pad = _nFft ~/ 2;
  final frame = Float64List(_nFft);
  final o = t * _hop;
  for (var n = 0; n < _nFft; n++) {
    var j = o + n - pad;
    if (j < 0) j = -j;
    if (j >= len) j = 2 * (len - 1) - j;
    frame[n] = x[j] * win[n];
  }
  final power = Float64List(_bins);
  for (var k = 0; k < _bins; k++) {
    var re = 0.0, im = 0.0;
    final base = k * _nFft;
    for (var n = 0; n < _nFft; n++) {
      re += frame[n] * cs[base + n];
      im -= frame[n] * sn[base + n];
    }
    power[k] = re * re + im * im;
  }
  final out = Float64List(nMels);
  for (var m = 0; m < nMels; m++) {
    var v = 0.0;
    final base = m * _bins;
    for (var k = 0; k < _bins; k++) {
      final f = mel[base + k];
      if (f != 0) v += f * power[k];
    }
    out[m] = math.log(v < 1e-10 ? 1e-10 : v) / math.ln10;
  }
  return out;
}

/// طيف ميل اللوغاريتمي: [80 × frames] (صف لكل ميل)، frames = عدد العيّنات ÷ ١٦٠
(Float32List, int) logMel(Float32List x) {
  _init();
  final win = _window!, cs = _cos!, sn = _sin!, mel = _mel!;
  final len = x.length;
  final frames = len ~/ _hop;
  const pad = _nFft ~/ 2;
  double at(int i) {
    // padding بالانعكاس مثل numpy (reflect)
    var j = i - pad;
    if (j < 0) j = -j;
    if (j >= len) j = 2 * (len - 1) - j;
    return x[j];
  }

  final out = Float32List(nMels * frames);
  final frame = Float64List(_nFft);
  final power = Float64List(_bins);
  var mx = -double.infinity;
  for (var t = 0; t < frames; t++) {
    final o = t * _hop;
    for (var n = 0; n < _nFft; n++) {
      frame[n] = at(o + n) * win[n];
    }
    for (var k = 0; k < _bins; k++) {
      var re = 0.0, im = 0.0;
      final base = k * _nFft;
      for (var n = 0; n < _nFft; n++) {
        re += frame[n] * cs[base + n];
        im -= frame[n] * sn[base + n];
      }
      power[k] = re * re + im * im;
    }
    for (var m = 0; m < nMels; m++) {
      var v = 0.0;
      final base = m * _bins;
      for (var k = 0; k < _bins; k++) {
        final f = mel[base + k];
        if (f != 0) v += f * power[k];
      }
      final l = math.log(v < 1e-10 ? 1e-10 : v) / math.ln10;
      out[m * frames + t] = l;
      if (l > mx) mx = l;
    }
  }
  final floor = mx - 8.0;
  for (var i = 0; i < out.length; i++) {
    final v = out[i] < floor ? floor : out[i];
    out[i] = (v + 4.0) / 4.0;
  }
  return (out, frames);
}

/// يجهّز مدخل النموذج: سكوت قبل وبعد، ميل، وعدد إطارات زوجي (لحد ٣٠٠٠)
(Float32List mel, int frames, int samples) modelInput(Float32List audio) {
  final a = Float32List(audio.length + 2 * leadSamples)
    ..setRange(leadSamples, leadSamples + audio.length, audio);
  final (m, f) = logMel(a);
  var use = f ~/ 2 * 2;
  if (use > maxFrames) use = maxFrames;
  if (use == f) return (m, f, a.length);
  final cut = Float32List(nMels * use);
  for (var i = 0; i < nMels; i++) {
    cut.setRange(i * use, (i + 1) * use, m, i * f);
  }
  return (cut, use, a.length);
}

/// اللي سمعه النموذج: الحروف الصوتية، ثقة كل حرف، ووقته (ثانية) + نهاية الأخير
class Heard {
  const Heard(this.text, this.probs, this.times);
  final String text;
  final List<double> probs;
  final List<double> times;
}

/// أفضل مسار CTC (الفراغ = ٠، المكرر ينضم)
Heard decodeCtc(
  List<double> logprobs,
  int frames,
  List<String> phonemes,
  int samples,
) {
  final classes = logprobs.length ~/ frames;
  final step = samples / sampleRate / frames;
  const lead = leadSamples / sampleRate;
  final out = StringBuffer();
  final probs = <double>[], times = <double>[];
  final f32 = Float32List(1);
  var prev = 0, last = -1;
  for (var t = 0; t < frames; t++) {
    final o = t * classes;
    var best = 0;
    for (var c = 1; c < classes; c++) {
      if (logprobs[o + c] > logprobs[o + best]) best = c;
    }
    if (best != 0) last = t;
    if (best != prev && best != 0) {
      out.write(phonemes[best - 1]);
      f32[0] = math.exp(logprobs[o + best]);
      probs.add(f32[0]);
      times.add((t + 0.5) * step - lead);
    }
    prev = best;
  }
  times.add(last >= 0 ? (last + 1) * step - lead : 0.0);
  return Heard(out.toString(), probs, times);
}
