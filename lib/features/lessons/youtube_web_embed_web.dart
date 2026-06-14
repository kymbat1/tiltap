// ignore: avoid_web_libraries_in_flutter
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredViews = {};

Widget buildYoutubeWebEmbed(String videoId) {
  final viewType = 'youtube-embed-$videoId';

  if (!_registeredViews.contains(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src =
            'https://www.youtube-nocookie.com/embed/$videoId?rel=0&modestbranding=1&playsinline=1'
        ..title = 'YouTube video player'
        ..allow =
            'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share'
        ..allowFullscreen = true
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';

      return iframe;
    });
    _registeredViews.add(viewType);
  }

  return HtmlElementView(viewType: viewType);
}
