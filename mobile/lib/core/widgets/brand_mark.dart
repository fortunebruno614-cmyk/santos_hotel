import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.light = false,
    this.compact = false,
    this.showHotel = true,
  });

  final bool light;
  final bool compact;
  final bool showHotel;

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : AppColors.forest;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Santo',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: compact ? 23 : 30,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -1,
                  color: color,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Container(
                  width: compact ? 5 : 7,
                  height: compact ? 5 : 7,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showHotel)
          Padding(
            padding: EdgeInsets.only(top: compact ? 3 : 5),
            child: Text(
              'H O T E L',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: compact ? 6.5 : 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
                color: light ? Colors.white70 : AppColors.muted,
              ),
            ),
          ),
      ],
    );
  }
}
