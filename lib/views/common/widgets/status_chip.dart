// lib/views/common/widgets/status_chip.dart
//
// Renk + ikon + yazı ile bir durumu gösteren küçük etiket.
//
// Durum yalnızca renkle anlatılmaz; ikon ve yazı da eşlik eder, böylece
// renk körü kullanıcılar için de anlaşılır kalır. Etiket durumu bilmez:
// neyi, hangi renkle göstereceği dışarıdan verilir. Bu sayede doz
// durumlarında, ilaç son kullanma uyarılarında ve başka yerlerde
// aynen yeniden kullanılabilir.

import 'package:flutter/material.dart';

import '../../../core/theme/status_colors.dart';

/// Yuvarlak köşeli, ikonlu durum etiketi.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.colors,
  });

  /// Etiketin üzerinde yazan metin (yerelleştirilmiş olmalı).
  final String label;

  /// Metnin yanında gösterilen ikon.
  final IconData icon;

  /// Zemin ve yazı/ikon renkleri (genellikle StatusColors içinden gelir).
  final StatusColorPair colors;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: colors.foreground,
          fontWeight: FontWeight.w600,
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: colors.foreground),
          const SizedBox(width: 6),
          Text(label, style: textStyle),
        ],
      ),
    );
  }
}