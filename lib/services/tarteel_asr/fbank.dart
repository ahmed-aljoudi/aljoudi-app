/// مدخل نموذج quran-asr-tiny (رخصة MIT، Abdou على Hugging Face):
/// ٨٠ مرشّح «ميل» بطريقة Kaldi بالضبط مثل sherpa-onnx (نافذة povey ٢٥ مللي،
/// خطوة ١٠ مللي، شيل المعدل، تقوية ٠.٩٧، FFT بـ٥١٢، من ٢٠ لحد ٧٦٠٠ هرتز،
/// لوغاريتم طبيعي، والأطراف بالانعكاس). منقول من quran_asr/features.py،
/// وتأكدنا إنه يطلّع نفس الكلام اللي يطلّعه sherpa-onnx.
library;

import 'dart:math' as math;
import 'dart:typed_data';

const asrSampleRate = 16000;
const asrBins = 80;
const _shift = 160, _length = 400, _fft = 512, _half = _fft ~/ 2;
const double _eps = 1.1920928955078125e-07; // float32 epsilon

Float32List? _win;
Float32List? _banks; // [80 × 256]
Float64List? _cosT, _sinT;
Int32List? _rev;

double _mel(double f) => 1127.0 * math.log(1.0 + f / 700.0);

void _init() {
  if (_win != null) return;
  final w = Float32List(_length);
  for (var i = 0; i < _length; i++) {
    w[i] = math
        .pow(0.5 - 0.5 * math.cos(2 * math.pi * i / (_length - 1)), 0.85)
        .toDouble();
  }
  final b = Float32List(asrBins * _half);
  const width = asrSampleRate / _fft;
  final lo = _mel(20.0), hi = _mel(asrSampleRate / 2 - 400.0);
  final d = (hi - lo) / (asrBins + 1);
  for (var m = 0; m < asrBins; m++) {
    final l = lo + m * d, c = lo + (m + 1) * d, r = lo + (m + 2) * d;
    for (var i = 0; i < _half; i++) {
      final x = _mel(width * i);
      if (l < x && x < r) {
        b[m * _half + i] = x <= c ? (x - l) / (c - l) : (r - x) / (r - c);
      }
    }
  }
  final ct = Float64List(_half), st = Float64List(_half);
  for (var k = 0; k < _half; k++) {
    ct[k] = math.cos(2 * math.pi * k / _fft);
    st[k] = -math.sin(2 * math.pi * k / _fft);
  }
  final rev = Int32List(_fft);
  for (var i = 0; i < _fft; i++) {
    var x = i, y = 0;
    for (var j = 0; j < 9; j++) {
      y = (y << 1) | (x & 1);
      x >>= 1;
    }
    rev[i] = y;
  }
  _win = w;
  _banks = b;
  _cosT = ct;
  _sinT = st;
  _rev = rev;
}

/// عدد الإطارات لعدد عيّنات
int asrFrames(int samples) => (samples + _shift ~/ 2) ~/ _shift;

/// [samples] بين -١ و١ (١٦ ألف بالثانية). يرجّع [frames × 80] مسطّحة.
Float32List asrFbank(Float32List samples) {
  _init();
  final n = samples.length;
  final t = asrFrames(n);
  final out = Float32List(t * asrBins);
  if (n == 0) return out;
  final win = _win!, banks = _banks!, ct = _cosT!, st = _sinT!, rev = _rev!;
  final frame = Float64List(_length);
  final re = Float64List(_fft), im = Float64List(_fft);
  final power = Float64List(_half);
  for (var f = 0; f < t; f++) {
    final start = f * _shift + _shift ~/ 2 - _length ~/ 2;
    var sum = 0.0;
    for (var i = 0; i < _length; i++) {
      var j = start + i;
      if (j < 0) j = -j - 1;
      if (j >= n) j = 2 * n - 1 - j;
      if (j < 0) j = 0;
      if (j > n - 1) j = n - 1;
      // نحسب بدقة float32 مثل الأصل
      frame[i] = samples[j];
      sum += frame[i];
    }
    final mean = sum / _length;
    for (var i = 0; i < _length; i++) {
      frame[i] -= mean;
    }
    // تقوية الترددات العالية (pre-emphasis)
    for (var i = _length - 1; i >= 1; i--) {
      frame[i] = frame[i] - 0.97 * frame[i - 1];
    }
    frame[0] = frame[0] * (1 - 0.97);
    for (var i = 0; i < _fft; i++) {
      final src = rev[i];
      re[i] = src < _length ? frame[src] * win[src] : 0.0;
      im[i] = 0.0;
    }
    // FFT (radix-2)
    for (var size = 2; size <= _fft; size <<= 1) {
      final halfSize = size >> 1;
      final step = _fft ~/ size;
      for (var i = 0; i < _fft; i += size) {
        for (var k = 0; k < halfSize; k++) {
          final c = ct[k * step], s = st[k * step];
          final a = i + k, b = a + halfSize;
          final tr = re[b] * c - im[b] * s;
          final ti = re[b] * s + im[b] * c;
          re[b] = re[a] - tr;
          im[b] = im[a] - ti;
          re[a] += tr;
          im[a] += ti;
        }
      }
    }
    for (var k = 0; k < _half; k++) {
      power[k] = re[k] * re[k] + im[k] * im[k];
    }
    final o = f * asrBins;
    for (var m = 0; m < asrBins; m++) {
      var v = 0.0;
      final base = m * _half;
      for (var k = 0; k < _half; k++) {
        final w = banks[base + k];
        if (w != 0) v += w * power[k];
      }
      out[o + m] = math.log(v < _eps ? _eps : v);
    }
  }
  return out;
}

/// حروف النموذج بالترتيب (tokens.txt): ٠ = الفراغ، ٣٠ = فاصل الكلمات
const asrTokens = [
  '', 'ء', 'ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', //
  'ص', 'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  ' ',
];

/// أفضل مسار CTC: [logProbs] مسطّحة [frames × 31]
String asrDecode(List<double> logProbs, int frames) {
  final classes = asrTokens.length;
  final out = StringBuffer();
  var prev = 0;
  for (var t = 0; t < frames; t++) {
    final o = t * classes;
    if (o + classes > logProbs.length) break;
    var best = 0;
    for (var c = 1; c < classes; c++) {
      if (logProbs[o + c] > logProbs[o + best]) best = c;
    }
    if (best != prev && best != 0) out.write(asrTokens[best]);
    prev = best;
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
