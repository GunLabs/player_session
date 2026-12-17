/// 定义媒体播放器支持的视频格式信息。
class PlayerSupportedFormats {
  PlayerSupportedFormats._();

  /// 可直接播放的视频文件扩展名（全部为小写，不含点号）。
  static const List<String> videoFileExtensions = <String>[
    'mp4',
    'mov',
    'm4v',
    'mkv',
    'avi',
    'wmv',
    'flv',
    'webm',
    'ts',
    'm2ts',
    '3gp',
  ];

  /// 文件选择器使用的扩展名列表，包含大小写变体以兼容平台过滤逻辑。
  static final List<String> videoFilePickerExtensions =
      _buildVideoFilePickerExtensions();

  /// 视频格式对应的常见 MIME 类型（用于部分平台的过滤能力）。
  static const List<String> videoMimeTypes = <String>[
    'video/mp4',
    'video/quicktime',
    'video/x-m4v',
    'video/x-matroska',
    'video/x-msvideo',
    'video/x-ms-wmv',
    'video/x-flv',
    'video/webm',
    'video/mp2t',
    'video/3gpp',
  ];

  /// Apple 平台使用的统一类型标识符（UTType），确保文档选择器只展示视频文件。
  static const List<String> videoUniformTypeIdentifiers = <String>[
    'public.movie',
    'public.audiovisual-content',
  ];

  static final Set<String> _videoExtensionsSet =
      videoFileExtensions.map((String item) => item.toLowerCase()).toSet();

  /// 判断扩展名（可含或不含点号）是否为支持的视频格式。
  static bool isVideoExtensionSupported(String extension) {
    if (extension.isEmpty) {
      return false;
    }
    final String normalized =
        extension.startsWith('.') ? extension.substring(1) : extension;
    return _videoExtensionsSet.contains(normalized.toLowerCase());
  }

  /// 以点号开头并用逗号拼接的文件选择器 accept 列表。
  static String videoFileInputAcceptList() {
    return videoFileExtensions
        .map((String ext) => '.${ext.toLowerCase()}')
        .join(',');
  }

  /// 用于展示的格式列表，例如 “MP4、MOV、M4V”。
  static String videoFormatsLabel({String separator = '、'}) {
    return videoFileExtensions
        .map((String ext) => ext.toUpperCase())
        .join(separator);
  }

  static List<String> _buildVideoFilePickerExtensions() {
    final List<String> variants = <String>[];
    final Set<String> seen = <String>{};

    void addVariant(String value) {
      if (seen.add(value)) {
        variants.add(value);
      }
    }

    for (final String ext in videoFileExtensions) {
      addVariant(ext.toLowerCase());
      addVariant(ext.toUpperCase());
    }

    return List<String>.unmodifiable(variants);
  }
}
