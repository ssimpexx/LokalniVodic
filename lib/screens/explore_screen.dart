import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';
import '../services/marketplace.dart';
import '../widgets/common.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen(
    this.service,
    this.profile, {
    required this.now,
    super.key,
  });
  final Marketplace service;
  final Profile profile;
  final DateTime now;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  TourFilters _filters = const TourFilters();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _selectFilters(List<Tour> tours) async {
    final cities = <String, String>{};
    for (final tour in tours) {
      cities.putIfAbsent(
        searchable(tour.details.city),
        () => tour.details.city,
      );
    }
    final selected = _filters.city;
    if (selected != null) {
      cities.putIfAbsent(searchable(selected), () => selected);
    }
    final options = cities.values.toList()..sort();
    final result = await Navigator.of(context).push<TourFilters>(
      MaterialPageRoute(builder: (_) => _FilterScreen(_filters, options)),
    );
    if (mounted && result != null) setState(() => _filters = result);
  }

  void _reset() => setState(() {
    _search.clear();
    _filters = const TourFilters();
  });

  Widget _results(
    List<Tour> tours,
    List<TourSlot> slots,
    Map<String, Ratings> ratings,
  ) {
    final shown = _filters.apply(tours, slots, _search.text, widget.now);
    if (shown.isEmpty) {
      return EmptyState(
        Icons.travel_explore_outlined,
        _filters.count > 0 || _search.text.trim().isNotEmpty
            ? 'Za izbrane filtre ni razpoložljivih tur.'
            : 'Trenutno ni objavljenih tur.',
        action: _filters.count > 0 || _search.text.isNotEmpty
            ? TextButton(
                onPressed: _reset,
                child: const Text('Ponastavi filtre'),
              )
            : null,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final tour in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TourCard(
              tour,
              ratings[tour.id] ?? const Ratings.empty(),
              onOpen: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => TourDetailsScreen(
                    widget.service,
                    widget.profile,
                    tour.id,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageHeading('Objavljene ture'),
      Live<List<Tour>>(
        watch: () => widget.service.tours(widget.profile),
        builder: (tours) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Naslov ture ali mesto',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Počisti iskanje',
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 56,
                  child: IconButton.filledTonal(
                    tooltip: 'Filtri',
                    onPressed: () => _selectFilters(tours),
                    icon: Badge(
                      isLabelVisible: _filters.count > 0,
                      label: Text('${_filters.count}'),
                      child: const Icon(Icons.tune),
                    ),
                  ),
                ),
              ],
            ),
            if (_filters.count > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _reset,
                  child: const Text('Ponastavi filtre'),
                ),
              ),
            space(12),
            if (tours.isEmpty)
              _results(tours, const [], const {})
            else
              Live<List<Review>>(
                watch: () => widget.service.reviews(),
                compact: true,
                builder: (reviews) {
                  final ratings = Ratings.byTour(reviews);
                  if (_filters.date == null) {
                    return _results(tours, const [], ratings);
                  }
                  return Live<List<TourSlot>>(
                    watch: () => widget.service.slots(),
                    compact: true,
                    builder: (slots) => _results(tours, slots, ratings),
                  );
                },
              ),
          ],
        ),
      ),
    ],
  );
}

class _TourCard extends StatelessWidget {
  const _TourCard(this.tour, this.ratings, {required this.onOpen});
  final Tour tour;
  final Ratings ratings;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final details = tour.details;
    final theme = Theme.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(categoryIcon(details.category)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(details.title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      '${details.city} · ${details.category.label}',
                      style: const TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          space(),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              Metric(Icons.schedule_outlined, '${details.minutes} min'),
              if (ratings.count > 0)
                Metric(
                  Icons.star_outline,
                  '${ratingText(ratings.average)} (${ratings.count})',
                ),
            ],
          ),
          space(),
          const Divider(height: 1),
          space(),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                '${money(details.price)} / osebo',
                style: theme.textTheme.titleMedium?.copyWith(color: pine),
              ),
              FilledButton.tonal(
                onPressed: onOpen,
                child: const Text('Podrobnosti'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterScreen extends StatefulWidget {
  const _FilterScreen(this.initial, this.cities);
  final TourFilters initial;
  final List<String> cities;

  @override
  State<_FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<_FilterScreen> {
  final _form = GlobalKey<FormState>();
  late String _city = widget.cities.firstWhere(
    (city) => searchable(city) == searchable(widget.initial.city ?? ''),
    orElse: () => '',
  );
  late String _category = widget.initial.category?.name ?? '';
  late DateTime? _date = widget.initial.date;
  late final _price = TextEditingController(
    text: widget.initial.maxPrice == null
        ? ''
        : (widget.initial.maxPrice! / 100)
              .toStringAsFixed(2)
              .replaceAll('.', ','),
  );

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      TourFilters(
        city: _city.isEmpty ? null : _city,
        category: _category.isEmpty
            ? null
            : TourCategory.values.byName(_category),
        maxPrice: parsePrice(_price.text),
        date: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Filtri')),
    body: Form(
      key: _form,
      child: PageBody(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _city,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Mesto'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Vsa mesta')),
              for (final city in widget.cities)
                DropdownMenuItem(
                  value: city,
                  child: Text(city, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => _city = value!,
          ),
          space(),
          DropdownButtonFormField<String>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kategorija'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Vse kategorije')),
              for (final category in TourCategory.values)
                DropdownMenuItem(
                  value: category.name,
                  child: Text(category.label),
                ),
            ],
            onChanged: (value) => _category = value!,
          ),
          space(),
          TextFormField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Najvišja cena',
              suffixText: '€',
            ),
            validator: (value) =>
                (value?.trim().isNotEmpty ?? false) &&
                    parsePrice(value!) == null
                ? 'Vnesite veljaven znesek.'
                : null,
          ),
          space(),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () async {
              final selected = await selectDate(context, initial: _date);
              if (mounted && selected != null) setState(() => _date = selected);
            },
            label: Text(_date == null ? 'Datum' : shortDate(_date!)),
          ),
          if (_date != null)
            TextButton(
              onPressed: () => setState(() => _date = null),
              child: const Text('Odstrani datum'),
            ),
          space(18),
          ActionButton(
            label: 'Uporabi filtre',
            icon: Icons.check,
            onPressed: _apply,
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, const TourFilters()),
            child: const Text('Ponastavi filtre'),
          ),
        ],
      ),
    ),
  );
}

class TourDetailsScreen extends StatefulWidget {
  const TourDetailsScreen(this.service, this.profile, this.tourId, {super.key});
  final Marketplace service;
  final Profile profile;
  final String tourId;

  @override
  State<TourDetailsScreen> createState() => _TourDetailsScreenState();
}

class _TourDetailsScreenState extends State<TourDetailsScreen> {
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 15),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Widget _slots(Tour tour, List<TourSlot> slots) {
    final now = DateTime.now();
    final upcoming = slots.where((slot) => slot.start.isAfter(now)).toList();
    if (upcoming.isEmpty) {
      return const EmptyState(
        Icons.event_busy_outlined,
        'Ni prihajajočih terminov.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final slot in upcoming) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  dateAndTime(slot.start),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                space(4),
                Text('Prosta mesta: ${slot.remaining} / ${slot.capacity}'),
                space(8),
                if (slot.bookableAt(now))
                  ActionButton(
                    label: 'Rezerviraj',
                    icon: Icons.event_available_outlined,
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _PartyScreen(
                          widget.service,
                          widget.profile,
                          tour,
                          slot,
                        ),
                      ),
                    ),
                  )
                else
                  const Text('Termin je poln.', style: TextStyle(color: muted)),
              ],
            ),
          ),
          space(),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Podrobnosti ture')),
    body: Live<Tour?>(
      watch: () => widget.service.tour(widget.tourId),
      builder: (tour) {
        if (tour == null || !tour.active) {
          return const EmptyState(
            Icons.explore_off_outlined,
            'Tura ni več na voljo.',
          );
        }
        final details = tour.details;
        return PageBody(
          children: [
            ListingHero(
              title: details.title,
              subtitle: '${details.city} · ${details.category.label}',
              icon: categoryIcon(details.category),
            ),
            space(16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Metric(Icons.person_outline, 'Vodnik: ${tour.guideName}'),
                  space(8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Metric(
                        Icons.schedule_outlined,
                        '${details.minutes} minut',
                      ),
                      Metric(
                        Icons.payments_outlined,
                        '${money(details.price)} na osebo',
                      ),
                    ],
                  ),
                  space(16),
                  Text('Opis', style: Theme.of(context).textTheme.titleMedium),
                  space(4),
                  Text(details.description),
                ],
              ),
            ),
            space(20),
            const PageHeading('Termini'),
            Live<List<TourSlot>>(
              watch: () => widget.service.slots(tourId: tour.id),
              compact: true,
              builder: (slots) => _slots(tour, slots),
            ),
            space(16),
            Live<List<Review>>(
              watch: () => widget.service.reviews(tourId: tour.id),
              compact: true,
              builder: (reviews) {
                final summary =
                    Ratings.byTour(reviews)[tour.id] ?? const Ratings.empty();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeading(
                      'Ocene',
                      subtitle: summary.count == 0
                          ? null
                          : 'Povprečje ${ratingText(summary.average)} / 5 · Število ocen: ${summary.count}',
                    ),
                    if (reviews.isEmpty)
                      const EmptyState(
                        Icons.star_border,
                        'Za to turo še ni ocen.',
                      )
                    else
                      for (final review in reviews) ...[
                        ReviewCard(review),
                        space(),
                      ],
                  ],
                );
              },
            ),
          ],
        );
      },
    ),
  );
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {this.showTitle = false, super.key});
  final Review review;
  final bool showTitle;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(review.title, style: Theme.of(context).textTheme.titleMedium),
          space(6),
        ],
        Semantics(
          label: 'Ocena ${review.rating} od 5',
          excludeSemantics: true,
          child: Wrap(
            children: [
              for (int index = 0; index < 5; index++)
                Icon(
                  index < review.rating ? Icons.star : Icons.star_border,
                  color: const Color(0xFF91621A),
                  size: 21,
                ),
            ],
          ),
        ),
        if (review.comment.isNotEmpty) ...[space(8), Text(review.comment)],
        if (review.createdAt case final date?) ...[
          space(8),
          Text(
            shortDate(inLjubljana(date)),
            style: const TextStyle(color: muted),
          ),
        ],
      ],
    ),
  );
}

class _PartyScreen extends StatefulWidget {
  const _PartyScreen(this.service, this.profile, this.tour, this.slot);
  final Marketplace service;
  final Profile profile;
  final Tour tour;
  final TourSlot slot;

  @override
  State<_PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<_PartyScreen> {
  int _people = 1;

  Future<void> _continue() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _PaymentScreen(
          widget.service,
          widget.profile,
          widget.tour,
          widget.slot,
          _people,
        ),
      ),
    );
    if (mounted && success == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.slot.remaining;
    return Scaffold(
      appBar: AppBar(title: const Text('Rezervacija')),
      body: PageBody(
        children: [
          PageHeading(
            widget.tour.details.title,
            subtitle: dateAndTime(widget.slot.start),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: _people,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  decoration: const InputDecoration(labelText: 'Število oseb'),
                  items: [
                    for (var people = 1; people <= remaining; people++)
                      DropdownMenuItem(value: people, child: Text('$people')),
                  ],
                  onChanged: (people) => setState(() => _people = people!),
                ),
                space(),
                _Total(widget.tour.details.price, _people),
              ],
            ),
          ),
          space(18),
          ActionButton(
            label: 'Nadaljuj na plačilo',
            icon: Icons.arrow_forward,
            onPressed: _continue,
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.price, this.people);
  final int price, people;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$people × ${money(price)} na osebo'),
      space(4),
      Text(
        'Skupaj ${money(price * people)}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ],
  );
}

class _PaymentScreen extends StatefulWidget {
  const _PaymentScreen(
    this.service,
    this.profile,
    this.tour,
    this.slot,
    this.people,
  );
  final Marketplace service;
  final Profile profile;
  final Tour tour;
  final TourSlot slot;
  final int people;

  @override
  State<_PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<_PaymentScreen> {
  late final _id = widget.service.newBookingId();
  bool _busy = false;
  bool _success = false;
  String? _error;

  Future<void> _pay() async {
    if (_busy || _success) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      await widget.service.book(
        widget.profile,
        widget.tour,
        widget.slot,
        widget.people,
        _id,
      );
      if (mounted) setState(() => _success = true);
    } catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Simulirano plačilo')),
      body: PageBody(
        children: [
          PageHeading(
            widget.tour.details.title,
            subtitle: dateAndTime(widget.slot.start),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Število oseb: ${widget.people}'),
                space(8),
                _Total(widget.tour.details.price, widget.people),
              ],
            ),
          ),
          space(),
          if (_success) ...[
            const Panel(
              child: Metric(
                Icons.check_circle_outline,
                'Plačilo je simulirano. Rezervacija čaka na potrditev vodnika.',
              ),
            ),
            space(),
            ActionButton(
              label: 'Nazaj na turo',
              onPressed: () => Navigator.pop(context, true),
              icon: Icons.check,
            ),
          ] else ...[
            const Text(
              'Plačilo je namenjeno prikazu. Dejanskega bremenjenja ni.',
            ),
            if (_error != null) ...[
              space(),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            space(18),
            ActionButton(
              label: 'Simuliraj plačilo',
              busy: _busy,
              onPressed: _pay,
              icon: Icons.payments_outlined,
            ),
          ],
        ],
      ),
    ),
  );
}
