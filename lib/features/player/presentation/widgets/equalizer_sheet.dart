import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/core/theme/app_colors.dart';
import 'package:music_app/features/player/presentation/providers/equalizer_provider.dart';

class EqualizerSheet extends ConsumerWidget {
  const EqualizerSheet({super.key});

  static const _frequencies = ['60', '230', '910', '3.6k', '14k'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equalizer = ref.watch(equalizerProvider);
    final notifier = ref.read(equalizerProvider.notifier);

    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.72,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFF121212),
          borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Column(
          children: [
            Container(width: 40, height: 4, color: Colors.white24),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Equalizador',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Switch(
                  value: equalizer.enabled && equalizer.available,
                  activeThumbColor: AppColors.primary,
                  onChanged: equalizer.available ? notifier.setEnabled : null,
                ),
              ],
            ),
            if (!equalizer.available)
              const Expanded(
                child: Center(
                  child: Text(
                    'O equalizador não está disponível neste aparelho.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: EqualizerNotifier.presets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final name =
                        EqualizerNotifier.presets.keys.elementAt(index);
                    return ChoiceChip(
                      label: Text(name),
                      selected: equalizer.preset == name,
                      onSelected: (_) => notifier.applyPreset(name),
                      selectedColor: AppColors.primary,
                      backgroundColor: Colors.white10,
                      labelStyle: TextStyle(
                        color: equalizer.preset == name
                            ? Colors.black
                            : Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: BorderSide.none,
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Personalize cada frequência',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(equalizer.levels.length, (index) {
                    final level = equalizer.levels[index];
                    return SizedBox(
                      width: 58,
                      child: Column(
                        children: [
                          Expanded(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Slider(
                                min: -10,
                                max: 10,
                                divisions: 40,
                                value: level,
                                activeColor: AppColors.primary,
                                inactiveColor: Colors.white12,
                                onChanged: equalizer.enabled
                                    ? (value) => notifier.setBand(index, value)
                                    : null,
                              ),
                            ),
                          ),
                          Text(
                            '${level > 0 ? '+' : ''}${level.toStringAsFixed(1)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _frequencies[index],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            'Hz',
                            style:
                                TextStyle(color: Colors.white38, fontSize: 10),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              TextButton.icon(
                onPressed: notifier.reset,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Redefinir'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
