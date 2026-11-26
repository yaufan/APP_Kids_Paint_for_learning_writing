import 'dart:async';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:letter_pets/app/app.dart';
import 'package:letter_pets/app/strings.dart';
import 'package:letter_pets/core/game.dart';
import 'package:letter_pets/core/pets.dart';
import 'package:letter_pets/core/sounds.dart';
import 'package:letter_pets/core/voice.dart';
import 'package:letter_pets/features/write/glyph_painter.dart';

import 'helpers.dart';

/// A voice that takes as long as the test says: each line is "being said"
/// until [finish].
class HoldingVoice extends RecordingVoice {
  Completer<void>? _line;

  @override
  Future<void> say(String zh, {String? en}) {
    super.say(zh, en: en);
    _line?.complete();
    final c = _line = Completer<void>();
    return c.future;
  }

  void finish() {
    _line?.complete();
    _line = null;
  }
}

/// 0.2.2: what the review of the sibling apps found, checked here: the play
/// time (with the pet getting sleepy), the back key, the voice between
/// screens, midnight, the small phone and the parent gate.
void main() {
  final morning = DateTime(2026, 11, 9, 10);
  const pet = Game(storyRead: true, species: Species.bunny, hatched: true, name: '棉花');

  group('play time', () {
    testWidgets('after the minutes a parent set, the pet gets sleepy and sends the child to paper', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      app.now = app.now.add(const Duration(minutes: 14));
      await app.settle(2600);
      expect(app.location, '/home');
      app.now = app.now.add(const Duration(minutes: 1, seconds: 10));
      await app.settle(2600);
      expect(app.location, '/rest');
      expect(find.byKey(const ValueKey('rest-line')), findsOneWidget);
      expect(app.voice.said.last, '${Strings.restTitle('棉花')}${Strings.restLine}');
      expect(app.sounds.played, contains(Sfx.yawn));
      expect(app.sounds.music, Music.sleep);
      expect(app.game.restSince, isNotNull);
      // Away from it does not help: still resting, and the back key stays.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await app.settle(400);
      expect(app.location, '/rest');
      // An hour later the pet is awake again.
      app.now = app.now.add(const Duration(minutes: 61));
      await app.settle(2600);
      expect(app.location, '/home');
      expect(app.game.restSince, isNull);
      await app.end();
    });

    testWidgets('the parent sets 10, 15, 20 or 30 minutes', (tester) async {
      final app = await TestApp.start(tester, game: pet.copyWith(settings: const Settings(minutes: 30)), now: morning);
      app.now = app.now.add(const Duration(minutes: 20));
      await app.settle(2600);
      expect(app.location, '/home');
      app.now = app.now.add(const Duration(minutes: 11));
      await app.settle(2600);
      expect(app.location, '/rest');
      expect(Settings.fromJson({'minutes': 7}).minutes, 15, reason: 'only the four choices');
      await app.end();
    });

    testWidgets('parent mode and the gate are not play time', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      app.now = app.now.add(const Duration(minutes: 10));
      await app.settle(2600);
      // The gate, left open a while (the parent looking for their glasses).
      await app.tapLabel(Strings.parent, ms: 600);
      expect(find.text(Strings.parentGateTitle), findsOneWidget);
      app.now = app.now.add(const Duration(minutes: 3));
      await app.settle(2600);
      expect(find.text(Strings.parentGateTitle), findsOneWidget);
      await app.answerGate();
      expect(app.location, '/parent');
      app.now = app.now.add(const Duration(minutes: 4));
      await app.settle(2600);
      expect(app.location, '/parent');
      await tester.tap(find.byTooltip(Strings.back));
      await app.settle(2600);
      expect(app.location, '/home', reason: '10 of the 15 minutes played');
      app.now = app.now.add(const Duration(minutes: 6));
      await app.settle(2600);
      expect(app.location, '/rest');
      await app.end();
    });

    testWidgets('the background is not play time; ten minutes away is a new sitting', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      app.now = app.now.add(const Duration(minutes: 12));
      await app.settle(2600);
      app.hide();
      app.now = app.now.add(const Duration(minutes: 8));
      await app.settle(2600);
      app.show();
      await app.settle(2600);
      expect(app.location, '/home', reason: '8 minutes in the background are not play');
      app.now = app.now.add(const Duration(minutes: 4));
      await app.settle(2600);
      expect(app.location, '/rest', reason: '12 + 4 minutes played');
      await app.end();

      final again = await TestApp.start(tester, game: pet, now: morning);
      again.now = again.now.add(const Duration(minutes: 12));
      await again.settle(2600);
      again.hide();
      again.now = again.now.add(const Duration(minutes: 10));
      again.show();
      await again.settle(2600);
      again.now = again.now.add(const Duration(minutes: 4));
      await again.settle(2600);
      expect(again.location, '/home', reason: 'ten minutes away was a rest: a new sitting');
      await again.end();
    });

    testWidgets('a phone clock moved back gives no extra time', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      app.now = app.now.add(const Duration(minutes: 12));
      await app.settle(2600);
      app.now = app.now.subtract(const Duration(hours: 2));
      await app.settle(2600);
      expect(app.location, '/home');
      app.now = app.now.add(const Duration(minutes: 4));
      await app.settle(2600);
      expect(app.location, '/rest');
      await app.end();
    });

    testWidgets('closing the app and opening it again soon goes on with the sitting', (tester) async {
      // Played 12 minutes, closed 5 minutes ago: 3 more.
      final soon = pet.copyWith(sitting: Sitting(const Duration(minutes: 12), morning.subtract(const Duration(minutes: 5))));
      final app = await TestApp.start(tester, game: soon, now: morning);
      app.now = app.now.add(const Duration(minutes: 2));
      await app.settle(2600);
      expect(app.location, '/home');
      app.now = app.now.add(const Duration(minutes: 1, seconds: 10));
      await app.settle(2600);
      expect(app.location, '/rest');
      await app.end();

      // Closed 11 minutes ago: that was a rest.
      final later = pet.copyWith(sitting: Sitting(const Duration(minutes: 12), morning.subtract(const Duration(minutes: 11))));
      final again = await TestApp.start(tester, game: later, now: morning);
      again.now = again.now.add(const Duration(minutes: 4));
      await again.settle(2600);
      expect(again.location, '/home');
      expect(again.game.sitting!.played, lessThan(const Duration(minutes: 5)), reason: 'saved as it goes');
      await again.end();
    });

    testWidgets('the rest goes on after the app is closed, and a clock moved back does not end it', (tester) async {
      final app = await TestApp.start(tester, game: pet.copyWith(restSince: morning.subtract(const Duration(minutes: 10))), now: morning);
      expect(app.location, '/rest');
      app.go('/home');
      await app.settle(2600);
      expect(app.location, '/rest');
      app.now = app.now.subtract(const Duration(days: 1));
      await app.settle(2600);
      expect(app.location, '/rest', reason: 'moving the clock back does not wake the pet');
      app.now = app.now.add(const Duration(minutes: 61));
      await app.settle(2600);
      expect(app.location, '/home', reason: 'but it is never more than an hour');
      await app.end();
    });

    testWidgets('a parent can let play go on, through the gate', (tester) async {
      final app = await TestApp.start(tester, game: pet.copyWith(restSince: morning), now: morning);
      expect(app.location, '/rest');
      await app.tapLabel(Strings.restParent, ms: 600);
      expect(find.text(Strings.parentGateTitle), findsOneWidget);
      await app.answerGate();
      expect(app.location, '/home');
      expect(app.game.restSince, isNull);
      app.go('/parent');
      await app.settle();
      expect(app.location, '/home', reason: 'no pass left over from the gate');
      app.now = app.now.add(const Duration(minutes: 14));
      await app.settle(2600);
      expect(app.location, '/home', reason: 'a new sitting');
      await app.end();
    });

    testWidgets('a letter being written is finished first, at most a minute', (tester) async {
      final t = glyphBook.byId['T']!;
      final app = await TestApp.start(tester, game: pet.copyWith(glyphs: {'T': const GlyphProgress(best: 1, right: 1)}), now: morning);
      app.go('/write/T');
      await app.settle(600);
      final page = tester.getRect(find.byKey(const ValueKey('page')));
      final fit = GlyphFit(t, page.size);
      final g = await tester.startGesture(page.topLeft + fit.toScreen(t.strokes[0].first));
      for (final p in t.strokes[0].skip(1)) {
        await g.moveTo(page.topLeft + fit.toScreen(p));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      app.now = app.now.add(const Duration(minutes: 15, seconds: 10));
      await app.settle(2600);
      expect(app.location, '/write/T', reason: 'half a T: it may be finished');
      app.now = app.now.add(const Duration(minutes: 1));
      await app.settle(2600);
      expect(app.location, '/rest');
      await app.end();
    });
  });

  group('the back key', () {
    testWidgets('never closes the app; it goes where the screen\'s own back button goes', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      expect(await tester.binding.handlePopRoute(), isTrue, reason: 'home: nothing');
      await app.settle();
      expect(app.location, '/home');
      await app.tapLabel(Strings.write, ms: 600);
      expect(app.location, '/letters');
      await tester.tap(find.bySemanticsLabel(glyphBook.all.first.zh).first);
      await app.settle(600);
      expect(app.location, startsWith('/write/'));
      expect(await tester.binding.handlePopRoute(), isTrue);
      await app.settle(600);
      expect(app.location, '/letters');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await app.settle(600);
      expect(app.location, '/home');
      for (final label in [Strings.book, Strings.find]) {
        await app.tapLabel(label, ms: 600);
        expect(app.location, isNot('/home'));
        expect(await tester.binding.handlePopRoute(), isTrue);
        await app.settle(600);
        expect(app.location, '/home');
      }
      await app.tapLabel(Strings.parent, ms: 600);
      await app.answerGate();
      expect(app.location, '/parent');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await app.settle(600);
      expect(app.location, '/home');
      await app.end();
    });

    testWidgets('the first page of the story stays put too', (tester) async {
      final app = await TestApp.start(tester, now: morning);
      expect(app.location, '/story');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await app.settle();
      expect(app.location, '/story');
      await app.end();
    });
  });

  group('the voice', () {
    testWidgets('「下一個」: the old letter does not cut off the new letter\'s name', (tester) async {
      final app = await TestApp.start(tester, game: pet.copyWith(glyphs: {'T': const GlyphProgress(best: 1, right: 1)}), now: morning);
      // As from the home or the letters: pushed, so 「下一個」 slides the next one in over it.
      app.container.read(routerProvider).push('/write/T');
      await app.settle(600);
      final t = glyphBook.byId['T']!;
      final page = tester.getRect(find.byKey(const ValueKey('page')));
      final fit = GlyphFit(t, page.size);
      for (final s in t.strokes) {
        final g = await tester.startGesture(page.topLeft + fit.toScreen(s.first));
        for (final p in s.skip(1)) {
          await g.moveTo(page.topLeft + fit.toScreen(p));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await tester.pump(const Duration(milliseconds: 100));
      }
      await app.settle(600);
      expect(find.text(Strings.great), findsWidgets);
      final stops = app.voice.stops;
      await app.tapLabel(Strings.next, ms: 1500);
      final next = glyphBook.all[glyphBook.all.indexWhere((x) => x.id == 'T') + 1];
      expect(app.location, '/write/${Uri.encodeComponent(next.id)}');
      expect(app.voice.said.last, contains(Strings.sayZh(next)));
      expect(app.voice.stops, stops, reason: 'nothing stopped the new line');
      await app.end();
    });

    testWidgets('watching waits until the letter\'s name has been said', (tester) async {
      final voice = HoldingVoice();
      final l = glyphBook.byId['L']!;
      final app = await TestApp.start(tester, game: pet, now: morning, voice: voice);
      app.go('/write/L');
      await app.settle(600);
      WritePainter painter() => tester.widget<CustomPaint>(find.byKey(const ValueKey('page'))).painter! as WritePainter;
      expect(painter().step, Step.watch);
      expect(voice.said.last, '${Strings.sayZh(l)}|${Strings.sayEn(l)}');
      await app.settle(3000);
      expect(painter().step, Step.watch, reason: 'drawn, but 「L, lion」 is still being said');
      voice.finish();
      await app.settle(1000);
      expect(painter().step, Step.tap);
      await app.end();
    });

    testWidgets('a tap right after the last star does nothing wrong', (tester) async {
      final l = glyphBook.byId['L']!;
      final app = await TestApp.start(tester, game: pet, now: morning);
      app.go('/write/L');
      await app.settle(600);
      await tester.tap(find.bySemanticsLabel(Strings.stepTap));
      await app.settle(300);
      final page = tester.getRect(find.byKey(const ValueKey('page')));
      final star = page.topLeft + GlyphFit(l, page.size).toScreen(l.strokes[0].first);
      await tester.tapAt(star);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(star);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await app.settle(800);
      expect((tester.widget<CustomPaint>(find.byKey(const ValueKey('page'))).painter! as WritePainter).step, Step.trace);
      await app.end();
    });

    testWidgets('nothing is said while the app is in the background', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      await app.tapLabel(Strings.find, ms: 600);
      final stops = app.voice.stops;
      app.hide();
      await tester.pump();
      expect(app.voice.stops, greaterThan(stops), reason: 'the line being said stops');
      final said = app.voice.said.length;
      await tester.tap(find.bySemanticsLabel(Strings.home).first, warnIfMissed: false);
      await app.settle(2000);
      expect(app.voice.said.length, said);
      app.show();
      await app.end();
    });
  });

  group('midnight', () {
    testWidgets('a new day brings new tasks, and today\'s feast opens', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning.add(const Duration(hours: 10)));
      final day1 = app.game.taskDay;
      expect(day1, dayOf(app.now));
      // Yesterday's feast, had.
      app.change((g) => g.copyWith(days: {dayOf(app.now): const DayLog(right: 5)}));
      await app.settle(600);
      await app.tapLabel(Strings.feast, ms: 600);
      expect(app.game.today(app.now).feast, isTrue);
      // Left in the background all night (not closed).
      app.hide();
      app.now = app.now.add(const Duration(hours: 12));
      await app.settle(600);
      app.show();
      await app.settle(2000);
      expect(app.game.taskDay, dayOf(app.now));
      expect(app.game.taskDay, isNot(day1));
      // Five letters today: today's feast.
      app.change((g) => g.copyWith(days: {...g.days, dayOf(app.now): const DayLog(right: 5)}));
      await app.settle(5000);
      await app.tapLabel(Strings.feast, ms: 600);
      expect(app.game.today(app.now).feast, isTrue);
      await app.end();
    });

    test('a parent who changes how many tasks changes today\'s too', () {
      final order = [for (final g in glyphBook.all) g.id];
      final three = pet.withTasks(morning, order);
      final one = three.copyWith(settings: const Settings(dailyTasks: 1)).withTasks(morning, order);
      expect(one.tasks, three.tasks.take(1));
      final five = three.copyWith(settings: const Settings(dailyTasks: 5)).withTasks(morning, order);
      expect(five.tasks.length, 5);
      expect(five.tasks.take(3), three.tasks);
    });
  });

  testWidgets('a small phone: 找字母 is not under the care tools, with five tasks and a reward', (tester) async {
    final game = pet.copyWith(settings: const Settings(dailyTasks: 5)).addReward(RewardGoal.right, 10, '去公園', 'park');
    final app = await TestApp.start(tester, game: game, size: const Size(1080, 1920), ratio: 3, now: morning);
    await app.settle(600);
    final findButton = tester.getRect(find.bySemanticsLabel(Strings.find).first);
    final feed = tester.getRect(find.bySemanticsLabel(Strings.careName('feed')).first);
    expect(findButton.bottom, lessThanOrEqualTo(feed.top));
    expect(findButton.bottom, lessThanOrEqualTo(640));
    await app.end();
  });

  group('the parent gate', () {
    Future<void> wrong(TestApp app) async {
      final before = app.game.gate;
      for (var i = 0; i < 2 && identical(app.game.gate, before); i++) {
        await app.tester.tap(find.byKey(const ValueKey('gate-key-0')));
        await app.tester.pump();
      }
    }

    testWidgets('locks for longer each time, and stays locked when the app is opened again', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      await app.tapLabel(Strings.parent, ms: 600);
      for (var i = 0; i < 3; i++) {
        await wrong(app);
      }
      expect(app.game.gate.locked(app.now), isTrue);
      expect(app.game.gate.until, app.now.add(const Duration(minutes: 1)));
      final saved = Game.fromJson(app.store.saved, app.now);
      await app.end();

      final again = await TestApp.start(tester, game: saved, now: morning);
      await again.tapLabel(Strings.parent, ms: 600);
      expect(find.text(Strings.gateWait(60)), findsOneWidget, reason: 'still locked after closing the app');
      again.now = again.now.add(const Duration(minutes: 1, seconds: 1));
      await again.settle(1200);
      for (var i = 0; i < 3; i++) {
        await wrong(again);
      }
      expect(again.game.gate.until, again.now.add(const Duration(minutes: 5)));
      again.now = again.now.add(const Duration(minutes: 5, seconds: 1));
      await again.settle(1200);
      expect(find.text(Strings.parentGateTitle), findsNothing, reason: 'five minutes without a touch: it shut');
      await again.tapLabel(Strings.parent, ms: 600);
      await again.answerGate();
      expect(again.location, '/parent');
      expect(again.game.gate.level, 0, reason: 'a right answer starts again');
      await again.end();
    });

    test('the lock grows 1, 5, 15 minutes, and a clock moved back cannot make it endless', () {
      var lock = const GateLock();
      for (final m in [1, 5, 15, 15]) {
        for (var i = 0; i < 3; i++) {
          lock = lock.wrong(morning);
        }
        expect(lock.until, morning.add(Duration(minutes: m)));
      }
      final back = morning.subtract(const Duration(days: 1));
      expect(lock.locked(back), isTrue);
      expect(lock.settled(back).until, back.add(const Duration(minutes: 15)));
    });

    testWidgets('it shuts when the app goes to the background, and after five minutes alone', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      await app.tapLabel(Strings.parent, ms: 600);
      expect(find.text(Strings.parentGateTitle), findsOneWidget);
      app.hide();
      await app.settle(600);
      app.show();
      await app.settle(600);
      expect(find.text(Strings.parentGateTitle), findsNothing);
      await app.tapLabel(Strings.parent, ms: 600);
      app.now = app.now.add(const Duration(minutes: 5));
      await app.settle(1600);
      expect(find.text(Strings.parentGateTitle), findsNothing);
      await app.end();
    });

    testWidgets('parent mode shuts too, and the gate has to be passed again', (tester) async {
      final app = await TestApp.start(tester, game: pet, now: morning);
      await app.tapLabel(Strings.parent, ms: 600);
      await app.answerGate();
      expect(app.location, '/parent');
      app.hide();
      await app.settle(600);
      app.show();
      await app.settle(600);
      expect(app.location, '/home');
      app.go('/parent');
      await app.settle();
      expect(app.location, '/home');

      await app.tapLabel(Strings.parent, ms: 600);
      await app.answerGate();
      expect(app.location, '/parent');
      app.now = app.now.add(const Duration(minutes: 5, seconds: 2));
      await app.settle(2600);
      expect(app.location, '/home');
      await app.end();
    });
  });

  test('sounds play on the media stream and never take the focus', () {
    final effects = soundContext(music: false), music = soundContext(music: true);
    for (final c in [effects, music]) {
      expect(c.android.usageType.name, isNot('notificationRingtone'));
      expect(c.android.audioFocus.name, 'none');
      expect(c.iOS.category.name, 'ambient');
    }
    expect(effects.android.usageType.name, 'game');
    expect(music.android.usageType.name, 'media');
  });

  test('the rest is saved', () {
    final g = pet.rest(morning);
    final back = Game.fromJson(g.toJson(), morning);
    expect(back.restSince, morning);
    expect(back.resting(morning.add(const Duration(minutes: 59))), isTrue);
    expect(back.resting(morning.add(const Duration(minutes: 61))), isFalse);
    expect(back.resting(morning.subtract(const Duration(hours: 3))), isTrue, reason: 'a clock moved back does not end it');
    expect(RestGuard.finishLetter, const Duration(minutes: 1));
  });
}
