import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Logo « CHARGE. » avec le point rouge.
class Brand extends StatelessWidget {
  const Brand({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(text: 'CHARGE', style: AppText.display(size, letterSpacing: 1.4)),
          TextSpan(text: '.', style: AppText.display(size, color: AppColors.red)),
        ],
      ),
    );
  }
}

/// Limite la largeur du contenu sur tablette / web et le centre.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}

/// Carte standard : fond « surface », bordure fine, coins arrondis, effet au toucher optionnel.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(16),
    this.accent,
    this.color,
    this.margin,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  /// Couleur d'un liseré à gauche (statut).
  final Color? accent;
  final Color? color;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppTheme.radius);
    Widget content = Padding(padding: padding, child: child);
    if (accent != null) {
      content = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(width: 4, color: accent),
            Expanded(child: Padding(padding: padding, child: child)),
          ],
        ),
      );
    }
    final Widget card = Material(
      color: color ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: (onTap == null && onLongPress == null)
          ? content
          : InkWell(onTap: onTap, onLongPress: onLongPress, child: content),
    );
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}

/// Titre de section en capitales espacées, avec action optionnelle.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(4, 24, 4, 10)});

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Expanded(child: Text(title.toUpperCase(), style: AppText.overline())),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Écran / zone vide : icône, message et action optionnelle.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.color = AppColors.steel});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: color.o(0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 34, color: color),
            ),
            const SizedBox(height: 20),
            Text(title, textAlign: TextAlign.center, style: AppText.display(20)),
            if (message != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.steel, height: 1.45)),
            ],
            if (action != null) ...<Widget>[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

/// Erreur de chargement avec bouton « Réessayer ».
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      color: AppColors.red,
      title: 'Oups, ça n’a pas chargé',
      message: message,
      action: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('RÉESSAYER'),
      ),
    );
  }
}

/// Bloc gris qui pulse pendant le chargement.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width, this.radius = 8});

  final double height;
  final double? width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? child) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: Color.lerp(AppColors.surfaceAlt, AppColors.border, _c.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Liste de cartes « squelette » affichée au premier chargement.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.itemHeight = 88});

  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: count,
      separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) => Skeleton(height: itemHeight, radius: AppTheme.radius),
    );
  }
}

/// Bouton plein avec indicateur de chargement.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color? color;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Widget child = loading
        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.chalk))
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[Icon(icon, size: 20), const SizedBox(width: 10)],
              Flexible(child: Text(label.toUpperCase(), overflow: TextOverflow.ellipsis)),
            ],
          );
    final Widget button = FilledButton(
      onPressed: loading ? null : onPressed,
      style: color == null ? null : FilledButton.styleFrom(backgroundColor: color),
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Pastille avatar avec initiales.
class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 44, this.color = AppColors.blue});

  final String initials;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.o(0.18),
        shape: BoxShape.circle,
        border: Border.all(color: color.o(0.5), width: 1.4),
      ),
      child: Text(initials, style: AppText.display(size * 0.38, color: AppColors.chalk, letterSpacing: 0.4)),
    );
  }
}

/// Petite étiquette arrondie (paramètre d'exercice, statut…).
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.icon, this.color = AppColors.steel, this.filled = false, this.mono = false});

  final String label;
  final IconData? icon;
  final Color color;
  final bool filled;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = mono
        ? AppText.mono(11, color: filled ? AppColors.chalk : color)
        : AppText.body(12, color: filled ? AppColors.chalk : color, weight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color : color.o(0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[Icon(icon, size: 14, color: filled ? AppColors.chalk : color), const SizedBox(width: 5)],
          Flexible(child: Text(label, style: style, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// Barre de progression arrondie.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.color = AppColors.green, this.height = 8});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        color: color,
        backgroundColor: AppColors.surfaceAlt,
      ),
    );
  }
}

/// Dialogue de confirmation. Renvoie true si l'utilisateur confirme.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmer',
  bool destructive = false,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius), side: const BorderSide(color: AppColors.border)),
      title: Text(title, style: AppText.display(20)),
      content: Text(message, style: AppText.body(14, color: AppColors.steel, height: 1.45)),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? AppColors.red : AppColors.blue,
            minimumSize: const Size(96, 44),
          ),
          child: Text(confirmLabel.toUpperCase(), style: AppText.display(14, letterSpacing: 0.8)),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Feuille modale qui gère le clavier et les zones sûres.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (BuildContext ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: builder(ctx),
    ),
  );
}

/// Convertit un texte de formulaire en entier (null si vide ou invalide).
int? parseInt(String? s) {
  if (s == null) return null;
  return int.tryParse(s.trim());
}

/// Convertit un texte de formulaire en nombre à virgule (accepte « , » ou « . »).
double? parseDouble(String? s) {
  if (s == null) return null;
  return double.tryParse(s.trim().replaceAll(',', '.'));
}
