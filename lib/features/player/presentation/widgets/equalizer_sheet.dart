import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/player/presentation/providers/equalizer_provider.dart';

class EqualizerSheet extends ConsumerWidget {
  const EqualizerSheet({super.key});
  static const frequencies = ['60', '230', '910', '3.6k', '14k'];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(equalizerProvider);
    final notifier = ref.read(equalizerProvider.notifier);
    return SafeArea(
        child: Container(
            height: MediaQuery.sizeOf(context).height * .72,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
                color: Color(0xFF121212),
                borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
            child: Column(children: [
              Row(children: [
                const Expanded(
                    child: Text('Equalizador',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700))),
                Switch(
                    value: state.enabled && state.available,
                    activeThumbColor: AppColors.primary,
                    onChanged: state.available ? notifier.setEnabled : null)
              ]),
              if (!state.available)
                const Expanded(
                    child: Center(
                        child: Text('Equalizador indisponível neste aparelho.',
                            style: TextStyle(color: Colors.white54))))
              else ...[
                SizedBox(
                    height: 52,
                    child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: EqualizerNotifier.presets.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final name =
                              EqualizerNotifier.presets.keys.elementAt(i);
                          return ChoiceChip(
                              label: Text(name),
                              selected: state.preset == name,
                              onSelected: (_) => notifier.applyPreset(name),
                              selectedColor: AppColors.primary,
                              backgroundColor: Colors.white10,
                              labelStyle: TextStyle(
                                  color: state.preset == name
                                      ? Colors.black
                                      : Colors.white70),
                              side: BorderSide.none);
                        })),
                const Text('Personalize cada frequência',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
                Expanded(
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(5, (i) {
                          final level = state.levels[i];
                          return SizedBox(
                              width: 58,
                              child: Column(children: [
                                Expanded(
                                    child: RotatedBox(
                                        quarterTurns: 3,
                                        child: Slider(
                                            min: -10,
                                            max: 10,
                                            divisions: 40,
                                            value: level,
                                            activeColor: AppColors.primary,
                                            onChanged: state.enabled
                                                ? (v) => notifier.setBand(i, v)
                                                : null))),
                                Text(
                                    '${level > 0 ? '+' : ''}${level.toStringAsFixed(1)}',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11)),
                                Text(frequencies[i],
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                                const Text('Hz',
                                    style: TextStyle(
                                        color: Colors.white38, fontSize: 10))
                              ]));
                        }))),
                TextButton.icon(
                    onPressed: notifier.reset,
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Redefinir')),
              ]
            ])));
  }
}
