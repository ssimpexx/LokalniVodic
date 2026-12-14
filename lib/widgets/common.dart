import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';

const pine = Color(0xFF123D33);
const emerald = Color(0xFF167157);
const mint = Color(0xFFE0F2E8);
const muted = Color(0xFF51645B);
const page = Color(0xFFF7F9F6);

ThemeData guideTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: emerald,
    surface: page,
    primary: emerald,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  return base.copyWith(
    scaffoldBackgroundColor: page,
    textTheme: base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: page,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mint,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFDEE7DF)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD3DFD7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: emerald, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

IconData categoryIcon(TourCategory category) => switch (category) {
  TourCategory.food => Icons.restaurant_outlined,
  TourCategory.history => Icons.account_balance_outlined,
  TourCategory.culture => Icons.palette_outlined,
  TourCategory.nature => Icons.landscape_outlined,
  TourCategory.other => Icons.explore_outlined,
};

class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const IconTile(
        Icons.explore_outlined,
        size: 38,
        color: pine,
        ink: Colors.white,
      ),
      const SizedBox(width: 10),
      Text(
        'LokalniVodič',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(color: pine),
      ),
    ],
  );
}

class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    this.size = 48,
    this.color = mint,
    this.ink = pine,
    super.key,
  });

  final IconData icon;
  final double size;
  final Color color, ink;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * .29),
    ),
    alignment: Alignment.center,
    child: Icon(icon, color: ink, size: size * .55),
  );
}

class PageBody extends StatelessWidget {
  const PageBody({required this.children, this.bottom = 24, super.key});
  final List<Widget> children;
  final double bottom;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {this.subtitle, super.key});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(subtitle!, style: const TextStyle(color: muted)),
      ],
      const SizedBox(height: 16),
    ],
  );
}

class Panel extends StatelessWidget {
  const Panel({required this.child, this.padding = 16, super.key});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.message, {this.action, super.key});
  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTile(icon, size: 50),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class Live<T> extends StatefulWidget {
  const Live({
    required this.watch,
    required this.builder,
    this.compact = false,
    super.key,
  });
  final Stream<T> Function() watch;
  final Widget Function(T value) builder;
  final bool compact;

  @override
  State<Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<Live<T>> {
  late Stream<T> stream = widget.watch();

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
    stream: stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: EmptyState(
            Icons.error_outline,
            errorMessage(snapshot.error!),
            action: OutlinedButton(
              onPressed: () => setState(() => stream = widget.watch()),
              child: const Text('Poskusi znova'),
            ),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting &&
          !snapshot.hasData) {
        final loader = Center(
          child: Padding(
            padding: EdgeInsets.all(widget.compact ? 14 : 28),
            child: const CircularProgressIndicator(),
          ),
        );
        return loader;
      }
      return widget.builder(snapshot.data as T);
    },
  );
}

class ActionButton extends StatelessWidget {
  const ActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    super.key,
  });
  final String label;
  final bool busy;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: busy ? null : onPressed,
    icon: busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : icon == null
        ? null
        : Icon(icon),
    label: Text(label),
  );
}

void notifyUser(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Nazaj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<DateTime?> selectDate(BuildContext context, {DateTime? initial}) {
  final today = inLjubljana(DateTime.now());
  final first = DateTime(today.year, today.month, today.day);
  final last = DateTime(today.year + 2, today.month, today.day);
  final selected =
      initial == null || initial.isBefore(first) || initial.isAfter(last)
      ? first
      : initial;
  return showDatePicker(
    context: context,
    firstDate: first,
    lastDate: last,
    initialDate: selected,
    helpText: 'Izberite datum',
  );
}

class Metric extends StatelessWidget {
  const Metric(this.icon, this.label, {super.key});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 5),
            child: Icon(icon, size: 17, color: emerald),
          ),
        ),
        TextSpan(text: label),
      ],
    ),
    style: const TextStyle(color: muted),
  );
}

class ListingHero extends StatelessWidget {
  const ListingHero({
    required this.title,
    required this.subtitle,
    required this.icon,
    super.key,
  });
  final String title, subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: pine)),
        Positioned(
          right: -20,
          bottom: -42,
          child: ExcludeSemantics(
            child: Icon(icon, color: const Color(0xFF316757), size: 190),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 27, 32, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(color: Colors.white, height: 1.09),
              ),
              const SizedBox(height: 10),
              Text(subtitle, style: const TextStyle(color: Color(0xFFD3EAE0))),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget space([double height = 12]) => SizedBox(height: height);
