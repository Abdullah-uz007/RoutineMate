import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A surface with an ink outline and a hard offset shadow.
/// When tappable it "presses" down into its shadow.
class BoldBox extends StatefulWidget {
  const BoldBox({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.radius = 20,
    this.depth = 4,
    this.padding = const EdgeInsets.all(16),
    this.borderWidth = 2,
    this.clip = false,
  });

  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  final double depth;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final bool clip;

  @override
  State<BoldBox> createState() => _BoldBoxState();
}

class _BoldBoxState extends State<BoldBox> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    final d = _down ? 0.0 : widget.depth;
    final radius = BorderRadius.circular(widget.radius);
    Widget content = Padding(padding: widget.padding, child: widget.child);
    if (widget.clip) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius - widget.borderWidth),
        child: content,
      );
    }
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, widget.depth - d, 0),
      decoration: BoxDecoration(
        color: widget.color ?? c.card,
        borderRadius: radius,
        border: Border.all(color: c.line, width: widget.borderWidth),
        boxShadow: [
          if (d > 0) BoxShadow(color: c.shadow, offset: Offset(0, d)),
        ],
      ),
      child: content,
    );
    if (widget.onTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: box,
    );
  }
}

/// Big, chunky call-to-action button.
class BoldButton extends StatelessWidget {
  const BoldButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color = AppTheme.tomato,
    this.foreground = AppTheme.ink,
    this.loading = false,
    this.height = 58,
    this.expand = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final bool loading;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null ? 0.55 : 1,
        child: BoldBox(
          color: color,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            height: height - 4,
            width: expand ? double.infinity : null,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: foreground,
                    ),
                  )
                else ...[
                  if (icon != null) ...[
                    Icon(icon, color: foreground, size: 22),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTheme.display,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: foreground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round outlined icon button.
class BoldIconButton extends StatelessWidget {
  const BoldIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
    this.iconColor,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: BoldBox(
          color: color,
          radius: size / 2,
          depth: 3,
          padding: EdgeInsets.zero,
          onTap: onPressed,
          child: SizedBox(
            width: size - 4,
            height: size - 4,
            child: Icon(icon, size: size * 0.46, color: iconColor ?? c.text),
          ),
        ),
      ),
    );
  }
}

/// Small static label with an outline.
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.text,
    this.color,
    this.textColor,
    this.icon,
  });

  final String text;
  final Color? color;
  final Color? textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    final fg = textColor ?? (color == null ? c.text : AppTheme.ink);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: color == null ? c.line : AppTheme.ink,
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Selectable chip used in forms (days, icons, categories).
class BoldChoice extends StatelessWidget {
  const BoldChoice({
    super.key,
    required this.child,
    required this.selected,
    required this.onTap,
    this.selectedColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.radius = 14,
  });

  final Widget child;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: padding,
          transform: Matrix4.translationValues(0, selected ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: selected ? (selectedColor ?? c.text) : c.card,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: c.line, width: 2),
            boxShadow: [
              if (!selected)
                BoxShadow(color: c.shadow, offset: const Offset(0, 3)),
            ],
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected
                  ? (selectedColor == null ? c.paper : AppTheme.ink)
                  : c.text,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Big screen title with a small uppercase kicker above it.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.kicker,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(4, 14, 4, 14),
  });

  final String title;
  final String? kicker;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kicker != null)
                  Text(
                    kicker!.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: c.muted,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(title, style: Theme.of(context).textTheme.headlineLarge),
              ],
            ),
          ),
          for (final a in actions) ...[const SizedBox(width: 10), a],
        ],
      ),
    );
  }
}

/// Section title with optional trailing widget.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Monday-to-Sunday selector shared by Today and Schedule.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selectedDate,
    required this.onSelect,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelect;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    final now = DateTime.now();
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );
    return Row(
      children: List.generate(7, (i) {
        final date = DateTime(monday.year, monday.month, monday.day + i);
        final selected =
            date.year == selectedDate.year &&
            date.month == selectedDate.month &&
            date.day == selectedDate.day;
        final today =
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Semantics(
              button: true,
              selected: selected,
              label: 'Day ${date.day}',
              child: GestureDetector(
                onTap: () => onSelect(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  transform: Matrix4.translationValues(0, selected ? 3 : 0, 0),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.sunflower : c.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line, width: 2),
                    boxShadow: [
                      if (!selected)
                        BoxShadow(color: c.shadow, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        _letters[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppTheme.ink : c.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontFamily: AppTheme.display,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: selected ? AppTheme.ink : c.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: today
                              ? (selected ? AppTheme.ink : AppTheme.tomato)
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Big round check button.
class CheckBubble extends StatelessWidget {
  const CheckBubble({
    super.key,
    required this.checked,
    this.onTap,
    this.size = 42,
  });

  final bool checked;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    return Semantics(
      checked: checked,
      button: true,
      label: checked ? 'Mark as not done' : 'Mark as done',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? AppTheme.leaf : c.card,
            border: Border.all(color: c.line, width: 2),
          ),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            scale: checked ? 1 : 0,
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

/// Emoji in a coloured, outlined square.
class EmojiTile extends StatelessWidget {
  const EmojiTile({
    super.key,
    required this.emoji,
    required this.color,
    this.size = 50,
  });

  final String emoji;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.48)),
    );
  }
}

/// Floating bottom navigation bar.
class BoldNavBar extends StatelessWidget {
  const BoldNavBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.items,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final c = RM.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bar = dark ? c.card : AppTheme.ink;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          height: 70,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: bar,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: c.line, width: 2),
            boxShadow: [
              BoxShadow(
                color: c.shadow.withValues(alpha: dark ? 1 : 0.25),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i == index
                              ? AppTheme.sunflower
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: i == index
                              ? Border.all(color: AppTheme.ink, width: 2)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              i == index ? items[i].$2 : items[i].$1,
                              size: 22,
                              color: i == index
                                  ? AppTheme.ink
                                  : AppTheme.paper.withValues(alpha: 0.75),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[i].$3,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: i == index
                                    ? AppTheme.ink
                                    : AppTheme.paper.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
