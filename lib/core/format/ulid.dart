import 'dart:math';

const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
final _random = Random.secure();

/// A 26-character id that sorts by time, the kind the server uses. Made on
/// the phone so that something new has its id before the server hears of it.
String ulid([DateTime? at]) {
  var ms = (at ?? DateTime.now()).millisecondsSinceEpoch;
  final time = List.filled(10, '0');
  for (var i = 9; i >= 0; i--) {
    time[i] = _alphabet[ms % 32];
    ms ~/= 32;
  }
  return time.join() +
      [for (var i = 0; i < 16; i++) _alphabet[_random.nextInt(32)]].join();
}
