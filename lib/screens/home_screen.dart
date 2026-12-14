import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';
import '../services/marketplace.dart';
import '../widgets/common.dart';
import 'booking_screens.dart';
import 'explore_screen.dart';
import 'guide_screens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen(this.service, this.profile, {super.key});
  final Marketplace service;
  final Profile profile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selected = 0;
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

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final service = widget.service;
    final guide = profile.role == Role.guide;
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Brand()),
      body: IndexedStack(
        index: _selected,
        children: [
          if (guide)
            GuideToursScreen(service, profile, now: now)
          else
            ExploreScreen(service, profile, now: now),
          BookingsScreen(service, profile, now: now),
          _ProfileScreen(service, profile),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        onDestinationSelected: (index) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _selected = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: guide ? 'Moje ture' : 'Razišči',
          ),
          const NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Rezervacije',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _ProfileScreen extends StatefulWidget {
  const _ProfileScreen(this.service, this.profile);
  final Marketplace service;
  final Profile profile;

  @override
  State<_ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<_ProfileScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() operation, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
      if (mounted && done != null) notifyUser(context, done);
    } catch (error) {
      if (mounted) notifyUser(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return PageBody(
      children: [
        const PageHeading('Profil'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(Icons.person_outline),
              space(),
              Text(profile.name, style: Theme.of(context).textTheme.titleLarge),
              space(4),
              Text(profile.email),
              space(6),
              Text(
                profile.role.label,
                style: const TextStyle(
                  color: emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        space(16),
        if (profile.role == Role.guide) ...[
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Brand()),
                  body: GuideReviewsScreen(widget.service, profile),
                ),
              ),
            ),
            icon: const Icon(Icons.star_outline),
            label: const Text('Ocene'),
          ),
          space(8),
        ],
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(widget.service.signOut),
          icon: const Icon(Icons.logout),
          label: const Text('Odjava'),
        ),
        if (kDebugMode &&
            const bool.fromEnvironment('DEMO_TOOLS') &&
            profile.role == Role.guide) ...[
          space(10),
          ActionButton(
            label: 'Dodaj vzorčne ture',
            icon: Icons.add,
            busy: _busy,
            onPressed: () => _run(
              () => widget.service.seedDemo(profile),
              done: 'Vzorčne ture so dodane.',
            ),
          ),
        ],
      ],
    );
  }
}
