import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game.dart';
import 'glyphs.dart';
import 'pet_art.dart';
import 'sounds.dart';
import 'store.dart';
import 'voice.dart';

/// What time it is (tests and screenshots set it).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// These are read before the app starts (main.dart) and given here.
final storeProvider = Provider<GameStore>((ref) => MemoryStore());
final savedGameProvider = Provider<Game>((ref) => const Game());
final glyphBookProvider = Provider<GlyphBook>((ref) => throw UnimplementedError('loaded in main'));
final petArtProvider = Provider<PetArtBook>((ref) => throw UnimplementedError('loaded in main'));

final soundsProvider = Provider<Sounds>((ref) => const SilentSounds());
final voiceProvider = Provider<Voice>((ref) => const SilentVoice());

/// The game; every change is saved straight away.
final gameProvider = NotifierProvider<GameNotifier, Game>(GameNotifier.new);

class GameNotifier extends Notifier<Game> {
  @override
  Game build() => ref.read(savedGameProvider);

  DateTime get now => ref.read(clockProvider)();

  void change(Game Function(Game g, DateTime now) f) {
    final next = f(state, now);
    if (identical(next, state)) return;
    state = next;
    ref.read(storeProvider).write(next.toJson());
  }

  void settings(Settings Function(Settings s) f) => change((g, _) => g.copyWith(settings: f(g.settings)));
}

/// A simple on/off flag shared by the screens and the play-time keeper.
class Flag extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

/// The app is in the background: nothing is said (RestGuard sets it).
final hiddenProvider = NotifierProvider<Flag, bool>(Flag.new);

/// Whether a letter is being written: when the play time is up, it may be
/// finished first (at most [RestGuard.finishLetter]). The screen writing it
/// holds it, so a screen going away cannot let go of the next one's letter.
final busyProvider = Provider<Busy>((ref) => Busy());

class Busy {
  Object? _owner;

  bool get busy => _owner != null;

  /// [owner] is writing a letter.
  void start(Object owner) => _owner = owner;

  /// [owner]'s letter is done (or it went away); another screen's goes on.
  void end(Object owner) {
    if (identical(_owner, owner)) _owner = null;
  }
}
