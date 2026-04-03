import 'dart:io';

class StatusItem {
  final Uri uri;
  final String name;
  final bool isVideo;
  final DateTime lastModified;
  final bool isSaved;
  final String? localPath;
  
  StatusItem({
    required this.uri,
    required this.name,
    required this.isVideo,
    required this.lastModified,
    this.isSaved = false,
    this.localPath,
  });

  factory StatusItem.fromCachedPath(String path) {
    final file = File(path);
    final name = path.split(Platform.pathSeparator).last;
    return StatusItem(
      uri: file.uri,
      name: name,
      isVideo: name.endsWith('.mp4') || name.endsWith('.gif'),
      lastModified: file.existsSync() ? file.lastModifiedSync() : DateTime.now(),
      isSaved: false,
      localPath: path,
    );
  }

  factory StatusItem.fromFile(File file) {
    final name = file.path.split(Platform.pathSeparator).last;
    return StatusItem(
      uri: file.uri,
      name: name,
      isVideo: name.endsWith('.mp4') || name.endsWith('.gif'),
      lastModified: file.lastModifiedSync(),
      isSaved: true,
      localPath: file.path,
    );
  }

  StatusItem copyWith({
    Uri? uri,
    String? name,
    bool? isVideo,
    DateTime? lastModified,
    bool? isSaved,
    String? localPath,
  }) {
    return StatusItem(
      uri: uri ?? this.uri,
      name: name ?? this.name,
      isVideo: isVideo ?? this.isVideo,
      lastModified: lastModified ?? this.lastModified,
      isSaved: isSaved ?? this.isSaved,
      localPath: localPath ?? this.localPath,
    );
  }
}
