/// Extrait l'identifiant d'une vidéo YouTube (watch, shorts, youtu.be) ; null sinon.
String? youtubeId(String? url) {
  if (url == null || url.isEmpty) return null;
  final RegExp pattern = RegExp(r'(?:youtube\.com/watch\?(?:.*&)?v=|youtube\.com/shorts/|youtu\.be/)([\w-]{11})');
  final RegExpMatch? match = pattern.firstMatch(url);
  return match?.group(1);
}

/// Miniature d'une vidéo YouTube, ou null si l'URL n'est pas YouTube.
String? youtubeThumbnail(String? url) {
  final String? id = youtubeId(url);
  return id == null ? null : 'https://img.youtube.com/vi/$id/hqdefault.jpg';
}
