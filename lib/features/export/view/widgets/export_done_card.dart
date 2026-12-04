import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/widgets/success_lottie.dart';

/// "Exported N entries" with the saved location and a share button.
class ExportDoneCard extends StatelessWidget {
  const ExportDoneCard({
    super.key,
    required this.path,
    required this.count,
    required this.localPath,
  });

  final String path;
  final int count;
  final String localPath;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(p.radius),
        border: p.outlineWidth > 0
            ? Border.all(color: p.outline, width: p.outlineWidth)
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SuccessLottie(size: 64),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Exported $count ${count == 1 ? 'entry' : 'entries'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(path, style: TextStyle(color: p.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                files: [XFile(localPath, mimeType: 'text/csv')],
                subject: 'RemoteWard feedback export',
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Share or open'),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.95);
  }
}
