import 'dart:convert';

// Huella de un tablero: FNV-1a de 32 bits sobre board.join(",") en UTF-8,
// en hexadecimal con 8 dígitos y minúsculas.
//
// Se implementa a mano (y no con hashCode) para que sea estable entre
// plataformas y versiones de Dart. La multiplicación por el primo se separa en
// dos partes para no pasar de 2^53 en Web, donde los enteros son doubles.
String boardFingerprint(List<int> board) {
  const modulo = 0x100000000;
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(board.join(','))) {
    hash ^= byte;
    // hash * 0x01000193 = hash * 0x193 + hash * 2^24 (mod 2^32)
    hash = (hash * 0x193 + (hash & 0xff) * 0x1000000) % modulo;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
