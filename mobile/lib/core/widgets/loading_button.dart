import 'package:material_ui/material_ui.dart';

class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.expand = true,
    this.outlined = false,
    this.tone,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool expand;
  final bool outlined;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 19),
        if (loading || icon != null) const SizedBox(width: 9),
        Flexible(
          child: Text(
            loading ? 'Please wait…' : label,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final style = tone == null
        ? null
        : (outlined
              ? OutlinedButton.styleFrom(foregroundColor: tone)
              : FilledButton.styleFrom(backgroundColor: tone));
    final button = outlined
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: style,
            child: child,
          )
        : FilledButton(
            onPressed: loading ? null : onPressed,
            style: style,
            child: child,
          );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
