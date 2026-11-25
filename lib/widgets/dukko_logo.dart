import 'package:material_ui/material_ui.dart';

import '../core/constants/app_assets.dart';
import '../core/constants/app_strings.dart';

class DukkoLogo extends StatelessWidget {
  const DukkoLogo({super.key, this.size = 144});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.logo,
      width: size,
      height: size,
      semanticLabel: AppStrings.appName,
      fit: BoxFit.contain,
    );
  }
}
