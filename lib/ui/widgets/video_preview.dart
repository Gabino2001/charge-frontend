import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/youtube.dart';
import '../../state/toast.dart';

/// Ouvre une URL dans le lecteur / navigateur externe.
Future<void> openUrl(String url) async {
  final Uri? uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
  if (uri == null) {
    AppToast.error('Lien invalide.');
    return;
  }
  final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) AppToast.error('Impossible d’ouvrir la vidéo.');
}

/// Aperçu d'une vidéo de démonstration : miniature YouTube (ou bouton générique) qui ouvre le lien.
class VideoPreview extends StatelessWidget {
  const VideoPreview({super.key, required this.url, this.label = 'Voir la démo'});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    final String? thumb = youtubeThumbnail(url);
    if (thumb == null) {
      return OutlinedButton.icon(
        onPressed: () => openUrl(url),
        icon: const Icon(Icons.play_circle_outline_rounded),
        label: Text(label.toUpperCase()),
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
      );
    }
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () => openUrl(url),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Image.network(
                  thumb,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) => Container(color: AppColors.surfaceAlt),
                ),
                Container(color: AppColors.ink.o(0.35)),
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: AppColors.red, shape: BoxShape.circle, boxShadow: <BoxShadow>[BoxShadow(color: AppColors.ink.o(0.5), blurRadius: 12)]),
                    child: const Icon(Icons.play_arrow_rounded, size: 34, color: AppColors.chalk),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Text(label.toUpperCase(), style: AppText.display(12, letterSpacing: 1.2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
