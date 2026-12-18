import 'package:flutter/foundation.dart';

import '../../../shadcn_flutter.dart';

/// Closes an overlay when the route it was opened from is asked to pop.
///
/// Popovers and sheets are not routes. Without this, the system back button
/// (and Escape in a dialog) pops the route under an open popover or sheet, so
/// a dialog with an open select closes and loses what was typed in it. While
/// the overlay is open this entry holds that pop back and closes the overlay
/// instead. When the route goes away anyway, the overlay goes with it.
///
/// Several overlays can be open over one route, such as a select in a sheet.
/// Back then closes the newest one only.
class OverlayPopEntry extends PopEntry<Object?> {
  /// The entries registered on each route, the newest last.
  static final Expando<List<OverlayPopEntry>> _entriesOf = Expando();

  /// The route the overlay was opened from.
  final ModalRoute<Object?> route;

  /// Whether back closes the overlay. When `false`, back does nothing while
  /// the overlay is open, like a press on its barrier.
  final bool dismissible;

  /// Closes the overlay. Receives the result of the pop that was held back,
  /// and `null` when the route itself was popped: that result belongs to the
  /// route.
  final ValueChanged<Object?> onClose;

  /// Whether the route can pop. Turns `true` once the overlay is closing, or
  /// stays `false` until [unregister] to hold back until it is gone.
  @override
  final ValueListenable<bool> canPopNotifier;

  OverlayPopEntry._({
    required this.route,
    required this.dismissible,
    required this.onClose,
    required this.canPopNotifier,
  });

  /// Registers an overlay that is opened from [context].
  ///
  /// Returns `null` when [context] is not on a route, so there is nothing to
  /// hold back. Call [unregister] once the overlay is gone.
  static OverlayPopEntry? register(
    BuildContext context, {
    required bool dismissible,
    required ValueChanged<Object?> onClose,
    ValueListenable<bool>? canPopNotifier,
  }) {
    final route = routeOf(context);
    if (route == null || !route.isActive) return null;
    final entry = OverlayPopEntry._(
      route: route,
      dismissible: dismissible,
      onClose: onClose,
      canPopNotifier: canPopNotifier ?? ValueNotifier(false),
    );
    (_entriesOf[route] ??= []).add(entry);
    route.registerPopEntry(entry);
    return entry;
  }

  /// The route that [context] is on.
  ///
  /// The content of an overlay sits above the routes and has none of its own:
  /// for that, this is the route the overlay was opened from.
  static ModalRoute<Object?>? routeOf(BuildContext context) {
    return ModalRoute.of(context) ??
        Data.maybeFind<_OverlayRoute>(context)?.route;
  }

  /// Tells overlays opened from within [child] that they belong to [route].
  static Widget wrapContent(ModalRoute<Object?>? route, Widget child) {
    if (route == null) return child;
    return Data<_OverlayRoute>.inherit(
      data: _OverlayRoute(route),
      child: child,
    );
  }

  bool get _isNewestOpen {
    final open = _entriesOf[route]!.where((e) => !e.canPopNotifier.value);
    return open.isNotEmpty && identical(open.last, this);
  }

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (didPop) {
      onClose(null);
    } else if (dismissible && _isNewestOpen) {
      onClose(result);
    }
  }

  /// Stops holding back the route. Must not be called from [onClose] itself,
  /// because the route is going over its entries at that moment.
  void unregister() {
    _entriesOf[route]?.remove(this);
    route.unregisterPopEntry(this);
  }
}

/// The route an overlay was opened from, for the content of that overlay.
class _OverlayRoute {
  final ModalRoute<Object?> route;

  const _OverlayRoute(this.route);

  @override
  bool operator ==(Object other) =>
      other is _OverlayRoute && other.route == route;

  @override
  int get hashCode => route.hashCode;
}
