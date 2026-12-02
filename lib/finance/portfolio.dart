import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import 'overview.dart';

/// The target allocation of an investment profile's portfolio and its
/// current allocation, valued by the server in the profile's base currency
/// (DOM-75).
final portfolioProvider = FutureProvider.autoDispose.family<Portfolio, String>((
  ref,
  profile,
) async {
  final transport = ref.watch(apiTransportProvider);
  return transport.call(
    (api) => api.investments.getPortfolioTargets(id: profile),
  );
}, retry: noRetry);

/// A target weight as the user may type it: a percent with at most four
/// decimals, a comma read as the point.
final _weightPattern = RegExp(r'^[0-9]+(\.[0-9]{1,4})?$');

/// The weight typed in [text]; null when it is not a percent with at most
/// four decimals (DOM-75).
WireDecimal? parseWeight(String text) {
  final wire = text.trim().replaceAll(' ', '').replaceAll(',', '.');
  return _weightPattern.hasMatch(wire) ? WireDecimal.parse(wire) : null;
}

/// The exact sum of target [weights] at their largest scale, in decimal
/// arithmetic (never a double), so 33.33 + 33.33 + 33.33 is 99.99.
WireDecimal weightSum(Iterable<WireDecimal> weights) {
  final list = weights.toList();
  final scale = list.fold(0, (s, w) => w.scale > s ? w.scale : s);
  final sum = list.fold(
    BigInt.zero,
    (s, w) => s + w.unscaledValue * BigInt.from(10).pow(scale - w.scale),
  );
  final digits = sum.abs().toString().padLeft(scale + 1, '0');
  final point = digits.length - scale;
  return WireDecimal.parse(
    [
      if (sum.isNegative) '-',
      digits.substring(0, point),
      if (scale > 0) '.${digits.substring(point)}',
    ].join(),
  );
}

/// Whether target weights summing to [sum] may be saved: exactly 100.
bool isFullAllocation(WireDecimal sum) =>
    sum.compareTo(WireDecimal.parse('100')) == 0;
