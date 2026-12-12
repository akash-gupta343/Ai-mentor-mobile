import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class SplashGateScreen extends StatelessWidget {
  const SplashGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.scaffoldCanvas,
    );
  }
}
