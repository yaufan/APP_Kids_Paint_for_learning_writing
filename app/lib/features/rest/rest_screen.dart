import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/providers.dart';
import '../../core/sounds.dart';
import '../parent/parent_gate.dart';
import '../pet/pet_view.dart';

/// The play time is up (docs/design.md 「每天時間到了」): night falls on the
/// pet's home, the pet yawns and curls up under its blanket, and the child
/// is sent off to write on real paper: 「換你去做了！去拿筆在紙上寫寫看吧」.
/// Only a parent (through the gate) or an hour's wait lets play go on
/// (RestGuard).
class RestScreen extends ConsumerStatefulWidget {
  const RestScreen({super.key});

  @override
  ConsumerState<RestScreen> createState() => _RestScreenState();
}

class _RestScreenState extends ConsumerState<RestScreen> with HushOnLeave {
  late final Sounds _sounds;

  @override
  void initState() {
    super.initState();
    _sounds = ref.read(soundsProvider);
    _sounds.hold(this, Music.sleep);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sounds.play(Sfx.yawn);
      speak(ref, '${_title()}${Strings.restLine}');
    });
  }

  @override
  void dispose() {
    _sounds.release(this);
    super.dispose();
  }

  String _title() {
    final g = ref.read(gameProvider);
    return Strings.restTitle(g.hatched ? (g.name ?? g.species?.zh) : null);
  }

  Future<void> _parent() async {
    if (!await showParentGate(context) || !mounted) return;
    ParentPass.take();
    ref.read(gameProvider.notifier).change((g, now) => g.playOn(now));
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider);
    final species = g.species;
    final art = species == null ? null : ref.watch(petArtProvider)[species];
    return BackKey(
      child: Scaffold(
        backgroundColor: Book.night,
        body: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final pad = MediaQuery.paddingOf(context);
          final petW = math.min(w * 0.5, h * 0.27);
          return Stack(children: [
            if (species != null) Positioned.fill(child: Art('homes/${species.name}', fit: BoxFit.cover)),
            Positioned.fill(child: ColoredBox(color: Book.night.withValues(alpha: 0.7))),
            Positioned(right: w * 0.08, top: pad.top + 18, width: w * 0.2, height: w * 0.2, child: const Art('items/moon')),
            for (final (x, y, s) in [(0.1, 0.06, 22.0), (0.32, 0.12, 16.0), (0.56, 0.05, 20.0), (0.2, 0.24, 14.0), (0.66, 0.2, 14.0)])
              Positioned(
                left: w * x,
                top: pad.top + h * y,
                width: s,
                height: s,
                child: Breathing(amount: 0.18, period: Duration(milliseconds: 1600 + (x * 3000).round()), child: const Art('items/star')),
              ),
            // The pet asleep (or its egg) under the blanket, with its Z z z.
            if (art != null)
              Positioned(
                left: w / 2 - petW / 2,
                bottom: pad.bottom + 92,
                width: petW,
                height: petW * art.size.height / art.size.width,
                child: Stack(clipBehavior: Clip.none, children: [
                  if (g.hatched && g.name != null) ...[
                    Positioned.fill(child: Breathing(amount: 0.015, child: PetView(art: art, width: petW, mood: Mood.sleep, bib: false))),
                    Positioned(left: -petW * 0.08, right: -petW * 0.08, bottom: 0, height: petW * art.size.height / art.size.width * 0.48, child: const Art('items/blanket', fit: BoxFit.fill)),
                  ] else
                    Positioned.fill(child: Art('eggs/${species!.name}')),
                  Positioned(right: -petW * 0.2, top: -petW * 0.2, width: petW * 0.36, height: petW * 0.36, child: const Breathing(amount: 0.08, child: Art('items/zzz'))),
                ]),
              ),
            // What to do now.
            Positioned(
              left: 20,
              right: 20,
              top: pad.top + h * 0.22,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Wash(
                    color: Book.paper,
                    line: Book.paperGrain,
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_title(), textAlign: TextAlign.center, style: TextStyle(fontSize: math.min(28, w * 0.07), fontWeight: FontWeight.w700, color: Book.lilacLine)),
                      const SizedBox(height: 8),
                      Row(children: [
                        const SizedBox(width: 72, height: 72, child: Art('items/paper_pencil')),
                        const SizedBox(width: 10),
                        Expanded(child: Text(Strings.restLine, key: const ValueKey('rest-line'), style: TextStyle(fontSize: math.min(21, w * 0.055), height: 1.45, fontWeight: FontWeight.w700, color: Book.ink))),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
            // Only a parent lets play go on now.
            Positioned(
              left: 0,
              right: 0,
              bottom: pad.bottom + 18,
              child: Center(
                child: Semantics(
                  container: true,
                  button: true,
                  label: Strings.restParent,
                  excludeSemantics: true,
                  onTap: _parent,
                  child: Pressable(
                    onTap: _parent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(color: Book.paper.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(24), border: Border.all(color: Book.paperGrain)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.lock_outline_rounded, color: Book.inkSoft, size: 20),
                        SizedBox(width: 6),
                        Text(Strings.restParent, style: TextStyle(fontSize: 16, color: Book.inkSoft)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}
