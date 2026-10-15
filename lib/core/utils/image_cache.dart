import 'package:flutter/material.dart';

/// Physical pixel width to decode/cache banner images at, so we don't keep
/// full-resolution bitmaps in memory while scrolling the feed.
int bannerCacheWidth(BuildContext context) {
  final media = MediaQuery.of(context);
  return (media.size.width * media.devicePixelRatio).round();
}
