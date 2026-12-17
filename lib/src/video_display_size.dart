import 'dart:math' as math;
import 'dart:ui';

import 'package:media_kit/media_kit.dart';
import 'package:video_player/video_player.dart';

/// 读取视频编码分辨率（w/h），用于元数据与画质标签，避免 dw/dh 缩放尺寸误判。
Size? resolveMediaKitVideoEncodedSize(VideoParams params) {
  final int? encodedWidth = params.w;
  final int? encodedHeight = params.h;
  if (_isPositiveDimension(encodedWidth) &&
      _isPositiveDimension(encodedHeight)) {
    return Size(encodedWidth!.toDouble(), encodedHeight!.toDouble());
  }

  final int? displayWidth = params.dw;
  final int? displayHeight = params.dh;
  if (_isPositiveDimension(displayWidth) &&
      _isPositiveDimension(displayHeight)) {
    return Size(displayWidth!.toDouble(), displayHeight!.toDouble());
  }

  final double? aspect = params.aspect;
  if (_isPositiveDimension(encodedWidth) &&
      aspect != null &&
      aspect.isFinite &&
      aspect > 0) {
    final double derivedHeight = encodedWidth! / aspect;
    if (derivedHeight.isFinite && derivedHeight > 0) {
      return Size(encodedWidth.toDouble(), derivedHeight);
    }
  }

  return null;
}

Size? resolveMediaKitVideoDisplaySize(VideoParams params) {
  final int? displayWidth = params.dw;
  final int? displayHeight = params.dh;
  if (_isPositiveDimension(displayWidth) &&
      _isPositiveDimension(displayHeight)) {
    return Size(displayWidth!.toDouble(), displayHeight!.toDouble());
  }

  final int? encodedWidth = params.w;
  final int? encodedHeight = params.h;
  final double? aspect = params.aspect;
  if (_isPositiveDimension(encodedWidth) &&
      aspect != null &&
      aspect.isFinite &&
      aspect > 0) {
    final double displayHeight = encodedWidth! / aspect;
    if (displayHeight.isFinite && displayHeight > 0) {
      return Size(encodedWidth.toDouble(), displayHeight);
    }
  }

  if (_isPositiveDimension(encodedWidth) &&
      _isPositiveDimension(encodedHeight)) {
    return Size(encodedWidth!.toDouble(), encodedHeight!.toDouble());
  }

  return null;
}

Size? resolveSystemVideoDisplaySize(VideoPlayerValue value) {
  if (!value.isInitialized) return null;
  final size = value.size;
  if (size.width <= 0 || size.height <= 0) return null;
  return size;
}

/// 入库用的视频宽高。长边来自编码像素，方向来自显示比例。
///
/// 没有编码宽高时返回 null，不用可能被缩小的 dw/dh。
({int width, int height})? orientedVideoStorageSize(VideoParams params) {
  final int? encodedWidth = params.w;
  final int? encodedHeight = params.h;
  if (!_isPositiveDimension(encodedWidth) ||
      !_isPositiveDimension(encodedHeight)) {
    return null;
  }

  final int sourceWidth = encodedWidth!;
  final int sourceHeight = encodedHeight!;
  final Size? display = resolveMediaKitVideoDisplaySize(params);
  if (display == null || display.width <= 0 || display.height <= 0) {
    return (width: sourceWidth, height: sourceHeight);
  }

  final int effectiveRotate = params.rotate ?? 0;
  final double displayWidth;
  final double displayHeight;
  if (effectiveRotate != 0 && effectiveRotate != 180) {
    displayWidth = display.height;
    displayHeight = display.width;
  } else {
    displayWidth = display.width;
    displayHeight = display.height;
  }

  final double aspect = displayWidth / displayHeight;
  if (!aspect.isFinite || aspect <= 0) {
    return (width: sourceWidth, height: sourceHeight);
  }

  final int longEdge = sourceWidth > sourceHeight ? sourceWidth : sourceHeight;
  final int width;
  final int height;
  if (aspect >= 1) {
    width = longEdge;
    height = math.max(1, (longEdge / aspect).round());
  } else {
    height = longEdge;
    width = math.max(1, (longEdge * aspect).round());
  }

  final bool sameOrientation =
      (sourceWidth >= sourceHeight) == (width >= height);
  if (sameOrientation &&
      (width - sourceWidth).abs() <= 1 &&
      (height - sourceHeight).abs() <= 1) {
    return (width: sourceWidth, height: sourceHeight);
  }
  return (width: width, height: height);
}

bool _isPositiveDimension(int? value) => value != null && value > 0;
