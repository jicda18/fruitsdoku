// Formato del cronómetro: m:ss por debajo de una hora y h:mm:ss desde una
// hora. Los segundos se truncan.
String formatElapsed(Duration d) {
  final totalSeconds = d.isNegative ? 0 : d.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  if (hours == 0) return '$minutes:$seconds';
  return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
}
