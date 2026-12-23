/// Host names in their ASCII form (RFC 3492 punycode), so that two hosts
/// that look alike can be told apart and compared.
///
/// This is not full IDNA: labels are lowercased but not normalized, which
/// is enough to compare hosts and to show where a link really goes without
/// shipping Unicode tables.
abstract final class Punycode {
  static const int _base = 36;
  static const int _tMin = 1;
  static const int _tMax = 26;
  static const int _skew = 38;
  static const int _damp = 700;
  static const int _initialBias = 72;
  static const int _initialN = 128;

  /// Returns [host] with every non-ASCII label written as `xn--…`, in
  /// lowercase. Percent-encoded labels, as `Uri.host` gives them, are
  /// decoded first.
  ///
  /// `mіbanco.com`, with a Cyrillic `і`, becomes `xn--mbanco-pvf.com`.
  static String toAsciiHost(String host) {
    var decoded = host;
    if (host.contains('%')) {
      try {
        decoded = Uri.decodeComponent(host);
      } on ArgumentError {
        return host.toLowerCase();
      }
    }
    return decoded
        .toLowerCase()
        .split('.')
        .map((label) => _isAscii(label) ? label : 'xn--${encode(label)}')
        .join('.');
  }

  /// Encodes one label with the punycode algorithm, without the `xn--`
  /// prefix: `bücher` becomes `bcher-kva`.
  static String encode(String label) {
    final input = label.runes.toList(growable: false);
    final output = StringBuffer();
    for (final c in input) {
      if (c < 0x80) output.writeCharCode(c);
    }
    final basic = output.length;
    var handled = basic;
    if (basic > 0) output.write('-');

    var n = _initialN;
    var delta = 0;
    var bias = _initialBias;
    while (handled < input.length) {
      var next = 0x10FFFF + 1;
      for (final c in input) {
        if (c >= n && c < next) next = c;
      }
      delta += (next - n) * (handled + 1);
      n = next;
      for (final c in input) {
        if (c < n) delta++;
        if (c != n) continue;
        var q = delta;
        for (var k = _base;; k += _base) {
          final t = k <= bias
              ? _tMin
              : k >= bias + _tMax
                  ? _tMax
                  : k - bias;
          if (q < t) break;
          output.writeCharCode(_digit(t + (q - t) % (_base - t)));
          q = (q - t) ~/ (_base - t);
        }
        output.writeCharCode(_digit(q));
        bias = _adapt(delta, handled + 1, first: handled == basic);
        delta = 0;
        handled++;
      }
      delta++;
      n++;
    }
    return output.toString();
  }

  static int _digit(int d) => d < 26 ? 0x61 + d : 0x30 + d - 26;

  static int _adapt(int delta, int points, {required bool first}) {
    var d = first ? delta ~/ _damp : delta ~/ 2;
    d += d ~/ points;
    var k = 0;
    while (d > ((_base - _tMin) * _tMax) ~/ 2) {
      d ~/= _base - _tMin;
      k += _base;
    }
    return k + ((_base - _tMin + 1) * d) ~/ (d + _skew);
  }

  static bool _isAscii(String text) => text.codeUnits.every((c) => c < 0x80);
}
