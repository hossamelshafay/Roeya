part of 'studio_select.dart';

class _SelectionPanel<T> extends StatefulWidget {
  const _SelectionPanel({
    required this.label,
    required this.options,
    required this.value,
    required this.icon,
  });
  final String label;
  final List<StudioOption<T>> options;
  final T? value;
  final IconData icon;
  @override
  State<_SelectionPanel<T>> createState() => _SelectionPanelState<T>();
}

class _SelectionPanelState<T> extends State<_SelectionPanel<T>> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final ar = Directionality.of(context) == TextDirection.rtl;
    final visible = widget.options
        .where(
          (option) => option.label.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: colors.line),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .78,
                maxWidth: 640,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 34,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        children: [
                          Icon(widget.icon, color: colors.gold),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.label,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .closeButtonTooltip,
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    if (widget.options.length > 8)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: TextField(
                          onChanged: (value) => setState(() => query = value),
                          decoration: InputDecoration(
                            hintText: ar ? 'بحث' : 'Search',
                            prefixIcon: const Icon(Icons.search_rounded),
                          ),
                        ),
                      ),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        itemCount: visible.isEmpty ? 1 : visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          if (visible.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(ar ? 'لا توجد نتائج' : 'No matches'),
                            );
                          }
                          final option = visible[index];
                          final selected = option.value == widget.value;
                          return Semantics(
                            selected: selected,
                            child: Material(
                              color: selected
                                  ? colors.sunken
                                  : colors.surface.withValues(alpha: .6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: BorderSide(
                                  color: selected
                                      ? colors.gold.withValues(alpha: .5)
                                      : Colors.transparent,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => Navigator.pop(context, option),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 17,
                                  ),
                                  child: Row(
                                    children: [
                                      if (option.color case final color?)
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: colors.line,
                                            ),
                                          ),
                                        )
                                      else
                                        Icon(
                                          option.icon ?? widget.icon,
                                          size: 21,
                                          color: selected
                                              ? colors.gold
                                              : colors.muted,
                                        ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          option.label,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Icon(
                                        selected
                                            ? Icons.check_circle_rounded
                                            : Icons.circle_outlined,
                                        color: selected
                                            ? colors.gold
                                            : colors.line,
                                        size: 22,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color? studioOptionColor(String value) {
  if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    return Color(0xFF000000 | int.parse(value.substring(1), radix: 16));
  }
  return const <String, Color>{
    'red': Color(0xFFC85F52),
    'black': Color(0xFF272724),
    'neon': Color(0xFFB7E958),
    'pink': Color(0xFFE9ABBA),
    'orange': Color(0xFFDC934C),
    'purple': Color(0xFF9D80B4),
    'yellow': Color(0xFFE8CA67),
    'white': Color(0xFFFFFEF7),
    'blue': Color(0xFF7499BA),
    'green': Color(0xFF8C9D7E),
    'grey': Color(0xFF96938D),
    'gray': Color(0xFF96938D),
    'beige': Color(0xFFDCC8AE),
    'brown': Color(0xFF927455),
  }[value.toLowerCase()];
}
