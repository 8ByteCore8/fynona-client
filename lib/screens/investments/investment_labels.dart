import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../../l10n/gen/app_localizations.dart';

/// The name of an instrument class (DOM-70); an unknown one shows its code.
String instrumentClassLabel(AppLocalizations l, InstrumentClass value) =>
    switch (value) {
      InstrumentClassKnown(:final value) => switch (value) {
        InstrumentClassValue.stock => l.instrumentClassStock,
        InstrumentClassValue.bond => l.instrumentClassBond,
        InstrumentClassValue.etf => l.instrumentClassEtf,
        InstrumentClassValue.fund => l.instrumentClassFund,
        InstrumentClassValue.metal => l.instrumentClassMetal,
        InstrumentClassValue.crypto => l.instrumentClassCrypto,
        InstrumentClassValue.other => l.instrumentClassOther,
      },
      InstrumentClassUnknown(:final rawValue) => rawValue,
    };

/// The name of an investment operation type (DOM-72); an unknown one shows
/// its code.
String investmentTypeLabel(AppLocalizations l, InvestmentOperationType type) =>
    switch (type) {
      InvestmentOperationTypeKnown(:final value) => switch (value) {
        InvestmentOperationTypeValue.buy => l.investmentTypeBuy,
        InvestmentOperationTypeValue.sell => l.investmentTypeSell,
        InvestmentOperationTypeValue.dividend => l.investmentTypeDividend,
        InvestmentOperationTypeValue.split => l.investmentTypeSplit,
      },
      InvestmentOperationTypeUnknown(:final rawValue) => rawValue,
    };

/// The name of a price source (DOM-73); a provider is named as it is.
String priceSourceLabel(AppLocalizations l, String source) => switch (source) {
  'manual' => l.priceSourceManual,
  'nbu' => l.priceSourceNbu,
  'global_setting' => l.priceSourceGlobal,
  'identity' => l.priceSourceIdentity,
  'coinbase' => 'Coinbase',
  'coingecko' => 'CoinGecko',
  _ => source,
};

/// How a holding is named: its instrument's name and ticker, else the
/// commodity code (a currency).
String holdingName(Instrument? instrument, String commodity) {
  if (instrument == null) return commodity;
  final ticker = instrument.ticker;
  return ticker == null || ticker == instrument.name
      ? instrument.name
      : '${instrument.name} ($ticker)';
}
