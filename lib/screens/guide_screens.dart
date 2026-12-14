import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';
import '../services/marketplace.dart';
import '../widgets/common.dart';

class GuideToursScreen extends StatelessWidget {
  const GuideToursScreen(
    this.service,
    this.guide, {
    required this.now,
    super.key,
  });
  final Marketplace service;
  final Profile guide;
  final DateTime now;

  Future<void> _create(BuildContext context) async {
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => _TourForm(service, guide)),
    );
    if (id != null && context.mounted) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => _DatesScreen(service, id)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageHeading('Moje ture'),
      ActionButton(
        label: 'Ustvari turo',
        icon: Icons.add,
        onPressed: () => _create(context),
      ),
      space(16),
      Live<List<Tour>>(
        watch: () => service.tours(guide),
        builder: (tours) {
          if (tours.isEmpty) {
            return const EmptyState(
              Icons.route_outlined,
              'Ustvarite svojo prvo turo.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final tour in tours) ...[
                _GuideTour(service, guide, tour, now),
                space(),
              ],
            ],
          );
        },
      ),
    ],
  );
}

class _GuideTour extends StatelessWidget {
  const _GuideTour(this.service, this.guide, this.tour, this.now);
  final Marketplace service;
  final Profile guide;
  final Tour tour;
  final DateTime now;

  Future<void> _toggle(BuildContext context) async {
    final deactivate = tour.active;
    final action = deactivate ? 'Umakni iz ponudbe' : 'Objavi turo';
    final confirmed = await confirmAction(
      context,
      '$action?',
      deactivate
          ? 'Turisti te ture ne bodo več videli.'
          : 'Turisti bodo lahko videli to turo in rezervirali proste termine.',
      action,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await service.setTourActive(tour.id, !tour.active);
      if (context.mounted) {
        notifyUser(
          context,
          deactivate ? 'Tura je umaknjena.' : 'Tura je objavljena.',
        );
      }
    } catch (error) {
      if (context.mounted) notifyUser(context, errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(categoryIcon(tour.details.category)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tour.details.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('${tour.details.city} · ${tour.details.category.label}'),
                  space(4),
                  Text(
                    tour.active ? 'Objavljeno' : 'Umaknjeno',
                    style: TextStyle(
                      color: tour.active ? emerald : muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        space(),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => _DatesScreen(service, tour.id),
                ),
              ),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Termini'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push<String>(
                context,
                MaterialPageRoute(
                  builder: (_) => _TourForm(service, guide, tour: tour),
                ),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Uredi'),
            ),
          ],
        ),
        if (tour.active && !tour.canDeactivateAt(now))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Umik bo na voljo, ko se zaključijo zasedeni termini.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: muted),
            ),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _toggle(context),
              child: Text(tour.active ? 'Umakni iz ponudbe' : 'Objavi turo'),
            ),
          ),
      ],
    ),
  );
}

class _TourForm extends StatefulWidget {
  const _TourForm(this.service, this.guide, {this.tour});
  final Marketplace service;
  final Profile guide;
  final Tour? tour;

  @override
  State<_TourForm> createState() => _TourFormState();
}

class _TourFormState extends State<_TourForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.tour?.details.title);
  late final _description = TextEditingController(
    text: widget.tour?.details.description,
  );
  late final _city = TextEditingController(text: widget.tour?.details.city);
  late final _price = TextEditingController(
    text: widget.tour == null
        ? null
        : (widget.tour!.details.price / 100)
              .toStringAsFixed(2)
              .replaceAll('.', ','),
  );
  late final _duration = TextEditingController(
    text: widget.tour?.details.minutes.toString(),
  );
  late TourCategory _category =
      widget.tour?.details.category ?? TourCategory.other;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _city.dispose();
    _price.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final id = await widget.service.saveTour(
        widget.guide,
        TourDraft(
          title: _title.text.trim(),
          description: _description.text.trim(),
          city: _city.text.trim(),
          category: _category,
          price: parsePrice(_price.text)!,
          minutes: int.parse(_duration.text.trim()),
        ),
        id: widget.tour?.id,
      );
      if (mounted) {
        notifyUser(context, 'Tura je shranjena.');
        Navigator.pop(context, id);
      }
    } catch (error) {
      if (mounted) notifyUser(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _length(String? value, int min, int max) {
    final length = value?.trim().length ?? 0;
    return length < min || length > max
        ? 'Vnesite od $min do $max znakov.'
        : null;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.tour == null ? 'Nova tura' : 'Uredi turo'),
      ),
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            TextFormField(
              controller: _title,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Naslov ture'),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => _length(value, 3, 90),
            ),
            space(),
            TextFormField(
              controller: _description,
              enabled: !_busy,
              minLines: 4,
              maxLines: 7,
              decoration: const InputDecoration(labelText: 'Opis'),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => _length(value, 10, 1500),
            ),
            space(),
            TextFormField(
              controller: _city,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Mesto'),
              textCapitalization: TextCapitalization.words,
              validator: (value) => _length(value, 2, 60),
            ),
            space(),
            DropdownButtonFormField<TourCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kategorija'),
              items: [
                for (final category in TourCategory.values)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category.label),
                  ),
              ],
              onChanged: _busy ? null : (value) => _category = value!,
            ),
            space(),
            TextFormField(
              controller: _price,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Cena na osebo',
                suffixText: '€',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => parsePrice(value ?? '') == null
                  ? 'Vnesite znesek od 0,01 do 10.000,00 €.'
                  : null,
            ),
            space(),
            TextFormField(
              controller: _duration,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Trajanje v minutah',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                final minutes = int.tryParse(value?.trim() ?? '');
                return minutes == null || minutes < 1 || minutes > 1440
                    ? 'Vnesite od 1 do 1440 minut.'
                    : null;
              },
            ),
            space(18),
            ActionButton(
              label: 'Shrani turo',
              icon: Icons.check,
              busy: _busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    ),
  );
}

class _DatesScreen extends StatelessWidget {
  const _DatesScreen(this.service, this.tourId);
  final Marketplace service;
  final String tourId;

  Future<void> _remove(BuildContext context, TourSlot slot) async {
    final confirmed = await confirmAction(
      context,
      'Odstranim termin?',
      dateAndTime(slot.start),
      'Odstrani termin',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await service.removeSlot(slot.id);
      if (context.mounted) notifyUser(context, 'Termin je odstranjen.');
    } catch (error) {
      if (context.mounted) notifyUser(context, errorMessage(error));
    }
  }

  void _form(BuildContext context, {TourSlot? slot}) => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => _SlotForm(service, tourId, slot: slot)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Termini')),
    body: Live<Tour?>(
      watch: () => service.tour(tourId),
      builder: (tour) {
        if (tour == null) {
          return const EmptyState(
            Icons.event_busy_outlined,
            'Ture ni mogoče najti.',
          );
        }
        return PageBody(
          children: [
            PageHeading(tour.details.title, subtitle: 'Upravljanje terminov'),
            ActionButton(
              label: 'Dodaj termin',
              icon: Icons.add,
              onPressed: () => _form(context),
            ),
            space(16),
            Live<List<TourSlot>>(
              watch: () => service.slots(tourId: tourId),
              builder: (slots) {
                final now = DateTime.now();
                if (slots.isEmpty) {
                  return const EmptyState(
                    Icons.event_outlined,
                    'Tura še nima terminov.',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final slot in slots) ...[
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dateAndTime(slot.start),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            space(4),
                            Text(
                              'Prosta mesta: ${slot.remaining} / ${slot.capacity}',
                            ),
                            space(4),
                            if (!slot.start.isAfter(now))
                              const Text('Pretekli termin'),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (slot.start.isAfter(now))
                                  TextButton.icon(
                                    onPressed: () => _form(context, slot: slot),
                                    icon: const Icon(Icons.edit_outlined),
                                    label: const Text('Uredi'),
                                  ),
                                if (slot.reserved == 0)
                                  TextButton.icon(
                                    onPressed: () => _remove(context, slot),
                                    icon: const Icon(Icons.delete_outline),
                                    label: const Text('Odstrani'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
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

class _SlotForm extends StatefulWidget {
  const _SlotForm(this.service, this.tourId, {this.slot});
  final Marketplace service;
  final String tourId;
  final TourSlot? slot;

  @override
  State<_SlotForm> createState() => _SlotFormState();
}

class _SlotFormState extends State<_SlotForm> {
  final _form = GlobalKey<FormState>();
  late final _capacity = TextEditingController(
    text: widget.slot?.capacity.toString(),
  );
  late DateTime? _date = widget.slot == null
      ? null
      : inLjubljana(widget.slot!.start);
  late TimeOfDay? _time = _date == null ? null : TimeOfDay.fromDateTime(_date!);
  bool _busy = false;
  String? _error;
  bool get _locked => (widget.slot?.reserved ?? 0) > 0;

  @override
  void dispose() {
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final date = _date;
    final time = _time;
    if (date == null || time == null) {
      setState(() => _error = 'Izberite datum in uro začetka.');
      return;
    }
    final start = _locked
        ? widget.slot!.start
        : slotTime(date, time.hour, time.minute);
    if (start == null || !start.isAfter(DateTime.now())) {
      setState(() => _error = 'Izberite veljaven termin v prihodnosti.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await widget.service.saveSlot(
        widget.tourId,
        start,
        int.parse(_capacity.text.trim()),
        id: widget.slot?.id,
      );
      if (mounted) {
        notifyUser(context, 'Termin je shranjen.');
        Navigator.pop(context);
      }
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
      appBar: AppBar(
        title: Text(widget.slot == null ? 'Nov termin' : 'Uredi termin'),
      ),
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            OutlinedButton.icon(
              onPressed: _locked || _busy
                  ? null
                  : () async {
                      final date = await selectDate(context, initial: _date);
                      if (mounted && date != null) setState(() => _date = date);
                    },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_date == null ? 'Datum' : shortDate(_date!)),
            ),
            space(),
            OutlinedButton.icon(
              onPressed: _locked || _busy
                  ? null
                  : () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime:
                            _time ?? const TimeOfDay(hour: 15, minute: 0),
                        helpText: 'Izberite uro začetka',
                      );
                      if (mounted && time != null) setState(() => _time = time);
                    },
              icon: const Icon(Icons.schedule_outlined),
              label: Text(
                _time == null ? 'Ura začetka' : _time!.format(context),
              ),
            ),
            space(8),
            Text(
              'Časovni pas: Ljubljana',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_locked) ...[
              space(6),
              const Text(
                'Termin z rezervacijami lahko spremenite le pri številu udeležencev.',
              ),
            ],
            space(),
            TextFormField(
              controller: _capacity,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Največje število udeležencev',
              ),
              validator: (value) {
                final capacity = int.tryParse(value?.trim() ?? '');
                if (capacity == null || capacity < 1 || capacity > 999) {
                  return 'Vnesite od 1 do 999 udeležencev.';
                }
                if (capacity < (widget.slot?.reserved ?? 0)) {
                  return 'Na terminu je že več rezerviranih mest.';
                }
                return null;
              },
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
              label: 'Shrani termin',
              icon: Icons.check,
              busy: _busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    ),
  );
}
