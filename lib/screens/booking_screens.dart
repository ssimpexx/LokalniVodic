import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';
import '../services/marketplace.dart';
import '../widgets/common.dart';
import 'explore_screen.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen(
    this.service,
    this.profile, {
    required this.now,
    super.key,
  });
  final Marketplace service;
  final Profile profile;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final guide = profile.role == Role.guide;
    return PageBody(
      children: [
        PageHeading(guide ? 'Rezervacije' : 'Moje rezervacije'),
        Live<List<Booking>>(
          watch: () => service.bookings(profile),
          builder: (bookings) {
            if (bookings.isEmpty) {
              return EmptyState(
                Icons.confirmation_number_outlined,
                guide
                    ? 'Za vaše ture še ni rezervacij.'
                    : 'Za zdaj še nimate rezervacij.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final booking in bookings) ...[
                  _BookingCard(
                    service,
                    profile,
                    booking,
                    now,
                    key: ValueKey(booking.id),
                  ),
                  space(),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BookingCard extends StatefulWidget {
  const _BookingCard(
    this.service,
    this.profile,
    this.booking,
    this.now, {
    super.key,
  });
  final Marketplace service;
  final Profile profile;
  final Booking booking;
  final DateTime now;

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  bool _busy = false;

  Future<void> _change(BookingStatus next) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final booking = widget.booking;
      if (next == BookingStatus.cancelled || next == BookingStatus.rejected) {
        final cancel = next == BookingStatus.cancelled;
        final confirmed = await confirmAction(
          context,
          cancel ? 'Prekličem rezervacijo?' : 'Zavrnem rezervacijo?',
          'Mesta se bodo sprostila in plačilo bo označeno kot simulirano vračilo.',
          cancel ? 'Prekliči rezervacijo' : 'Zavrni',
        );
        if (!mounted || !confirmed) return;
      }
      await widget.service.changeBooking(widget.profile, booking.id, next);
      if (mounted) notifyUser(context, 'Rezervacija je posodobljena.');
    } catch (error) {
      if (mounted) notifyUser(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final guide = widget.profile.role == Role.guide;
    final now = widget.now;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(booking.title, style: Theme.of(context).textTheme.titleLarge),
          space(5),
          Metric(Icons.calendar_today_outlined, dateAndTime(booking.start)),
          if (guide) ...[
            space(5),
            Metric(Icons.person_outline, 'Turist: ${booking.touristName}'),
          ],
          space(6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Metric(Icons.groups_outlined, 'Število oseb: ${booking.people}'),
              Metric(Icons.payments_outlined, money(booking.total)),
            ],
          ),
          space(10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusLabel(booking.status),
              Text(booking.payment.label, style: const TextStyle(color: muted)),
            ],
          ),
          if (guide && booking.canDecideAt(now)) ...[
            space(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionButton(
                  label: 'Potrdi',
                  icon: Icons.check,
                  busy: _busy,
                  onPressed: () => _change(BookingStatus.confirmed),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _change(BookingStatus.rejected),
                  child: const Text('Zavrni'),
                ),
              ],
            ),
          ],
          if (!guide && booking.canCancelAt(now)) ...[
            space(),
            OutlinedButton(
              onPressed: _busy ? null : () => _change(BookingStatus.cancelled),
              child: Text(_busy ? 'Posodabljanje …' : 'Prekliči rezervacijo'),
            ),
          ],
          if (!guide && booking.canReviewAt(now)) ...[
            space(),
            ActionButton(
              label: 'Oceni turo',
              icon: Icons.star_border,
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      _ReviewForm(widget.service, widget.profile, booking),
                ),
              ),
            ),
          ],
          if (!guide && booking.reviewed) ...[
            space(8),
            const Metric(Icons.star_outline, 'Tura je ocenjena.'),
          ],
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel(this.status);
  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, ink) = switch (status) {
      BookingStatus.pending => (
        const Color(0xFFFFEBD1),
        const Color(0xFF754611),
      ),
      BookingStatus.confirmed => (mint, pine),
      BookingStatus.cancelled => (
        const Color(0xFFE8ECE9),
        const Color(0xFF394740),
      ),
      BookingStatus.rejected => (
        const Color(0xFFFAE5E0),
        const Color(0xFF8B3629),
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          status.label,
          style: TextStyle(color: ink, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class GuideReviewsScreen extends StatelessWidget {
  const GuideReviewsScreen(this.service, this.guide, {super.key});
  final Marketplace service;
  final Profile guide;

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageHeading('Ocene'),
      Live<List<Review>>(
        watch: () => service.reviews(guideId: guide.id),
        builder: (reviews) {
          if (reviews.isEmpty) {
            return const EmptyState(
              Icons.star_border,
              'Vaše ture še nimajo ocen.',
            );
          }
          final summary = reviews.fold(
            const Ratings.empty(),
            (summary, review) => summary.add(review.rating),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Metric(
                  Icons.star_outline,
                  'Povprečje ${ratingText(summary.average)} / 5 · Število ocen: ${summary.count}',
                ),
              ),
              space(),
              for (final review in reviews) ...[
                ReviewCard(review, showTitle: true),
                space(),
              ],
            ],
          );
        },
      ),
    ],
  );
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm(this.service, this.tourist, this.booking);
  final Marketplace service;
  final Profile tourist;
  final Booking booking;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  final _comment = TextEditingController();
  int _rating = 0;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || _rating == 0) return;
    setState(() => _busy = true);
    try {
      await widget.service.addReview(
        widget.tourist,
        widget.booking.id,
        _rating,
        _comment.text.trim(),
      );
      if (mounted) {
        notifyUser(context, 'Ocena je objavljena.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) notifyUser(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Oceni turo')),
      body: PageBody(
        children: [
          PageHeading(
            widget.booking.title,
            subtitle: dateAndTime(widget.booking.start),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Izberite oceno od 1 do 5 zvezdic.'),
                space(),
                Wrap(
                  children: [
                    for (int rating = 1; rating <= 5; rating++)
                      IconButton(
                        tooltip: 'Ocena $rating od 5',
                        onPressed: _busy
                            ? null
                            : () => setState(() => _rating = rating),
                        icon: Icon(
                          rating <= _rating ? Icons.star : Icons.star_border,
                        ),
                        color: const Color(0xFF91621A),
                      ),
                  ],
                ),
                space(),
                TextField(
                  controller: _comment,
                  enabled: !_busy,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Komentar (neobvezno)',
                  ),
                ),
                space(),
                ActionButton(
                  label: 'Objavi oceno',
                  icon: Icons.check,
                  busy: _busy,
                  onPressed: _rating == 0 ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
