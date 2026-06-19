import 'package:pico/pico.dart';

/// Root application state.
///
/// Sprint 0: trivial counter to prove Pico wiring.
/// Will be replaced with real models (collections, requests, environments)
/// in later sprints.
typedef AppState = ({
  int picoProbe, // temporary — proves Pico wiring; safe to remove later
});

/// Global Pico store.
final appStore = Store<AppState>((picoProbe: 0));

/// Trivial action to verify Pico reactivity / hot-reload.
void incrementProbe() {
  appStore.set((s) => (picoProbe: s.picoProbe + 1));
}
