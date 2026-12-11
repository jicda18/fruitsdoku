// Huella de un tablero: FNV-1a de 32 bits sobre board.join(",") en UTF-8, en
// hexadecimal con 8 dígitos y minúsculas. Debe dar lo mismo que `boardFingerprint`
// de app/lib/logic/fingerprint.dart.
export const BoardFingerprint = (board: number[]): string => {
  let hash = 0x811c9dc5;
  // Los ids de región son dígitos y comas: cada carácter es un solo byte en UTF-8.
  for (const char of board.join(",")) {
    hash ^= char.charCodeAt(0);
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash.toString(16).padStart(8, "0");
};
