import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AdaptiveLoadingIndicator extends StatelessWidget {
  const AdaptiveLoadingIndicator({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.macOS) {
      return SizedBox(
        width: size,
        height: size,
        child: const CupertinoActivityIndicator(),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: const CircularProgressIndicator.adaptive(strokeWidth: 2.2),
    );
  }
}
