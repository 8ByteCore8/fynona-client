import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../profiles/profile_labels.dart';
import 'operation_labels.dart';

const receiptKey = ValueKey('receipt');
const receiptTotalKey = ValueKey('receipt-total');
const receiptFiscalCodeKey = ValueKey('receipt-fiscal-code');
const receiptPaymentsKey = ValueKey('receipt-payments');

ValueKey<String> receiptRowKey(String id) => ValueKey('receipt-row-$id');

/// The name of a receipt type (DOM-54); an unknown one shows its code.
String receiptTypeLabel(AppLocalizations l, ReceiptType type) => switch (type) {
  ReceiptTypeKnown(:final value) => switch (value) {
    ReceiptTypeValue.sell => l.receiptTypeSell,
    ReceiptTypeValue.return2 => l.receiptTypeReturn,
    ReceiptTypeValue.serviceIn => l.receiptTypeServiceIn,
    ReceiptTypeValue.serviceOut => l.receiptTypeServiceOut,
  },
  ReceiptTypeUnknown(:final rawValue) => rawValue,
};

/// One payment of a receipt: its method and amount as the server wrote it,
/// with the card details the terminal gave.
String receiptPaymentLine(
  AppLocalizations l,
  ReceiptPayment payment,
  String currency,
) => [
  switch (payment.method) {
    ReceiptPaymentMethodKnown(value: ReceiptPaymentMethodValue.cash) =>
      l.receiptMethodCash,
    ReceiptPaymentMethodKnown(value: ReceiptPaymentMethodValue.card) =>
      l.receiptMethodCard,
    ReceiptPaymentMethodUnknown(:final rawValue) => rawValue,
  },
  '${payment.amount} $currency',
  if (payment.cardMask case final mask? when mask.isNotEmpty) mask,
  if (payment.rrn case final rrn? when rrn.isNotEmpty) '${l.acquiringRrn} $rrn',
].join(' · ');

/// The fiscal receipt attached to an operation (DOM-53, DOM-55): its type
/// and total, the fiscal number and the breakdown by payment.
class ReceiptSection extends StatelessWidget {
  const ReceiptSection({super.key, required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final currency = receipt.total.currency;
    return Column(
      key: receiptKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.receiptTitle),
        ListTile(
          key: receiptTotalKey,
          title: Text(l.receiptTotal),
          subtitle: Text(
            [
              formatMoney(receipt.total),
              receiptTypeLabel(l, receipt.type),
            ].join(' · '),
          ),
        ),
        ListTile(
          key: receiptFiscalCodeKey,
          title: Text(l.receiptFiscalCode),
          subtitle: Text(
            receipt.fiscalCode.isEmpty
                ? l.operationNoValue
                : receipt.fiscalCode,
          ),
        ),
        ListTile(
          key: receiptPaymentsKey,
          title: Text(l.receiptPayments),
          subtitle: Text(
            receipt.payments.isEmpty
                ? l.operationNoValue
                : [
                    for (final p in receipt.payments)
                      receiptPaymentLine(l, p, currency),
                  ].join('\n'),
          ),
        ),
      ],
    );
  }
}

/// A receipt whose card payment no acquiring payment matched yet, in
/// Звірка (DOM-53): total, type, fiscal number and its card payments. A
/// receipt with a cash part opens that operation.
class UnmatchedReceiptRow extends StatelessWidget {
  const UnmatchedReceiptRow({super.key, required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final currency = receipt.total.currency;
    final operationId = receipt.operationId;
    final cards = [
      for (final p in receipt.payments)
        if (p.method == ReceiptPaymentMethod.card && p.operationId == null)
          receiptPaymentLine(l, p, currency),
    ];
    return MergeSemantics(
      key: receiptRowKey(receipt.id),
      child: ListTile(
        leading: const Icon(Icons.receipt_long_rounded),
        title: Text(
          [
            receiptTypeLabel(l, receipt.type),
            formatMoney(receipt.total),
          ].join(' · '),
          style: FynonaTypography.rowTitle.copyWith(
            color: amountColor(c, receipt.total),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        subtitle: Text(
          [
            [
              formatDateTime(context, receipt.occurredAt),
              if (receipt.fiscalCode.isNotEmpty) receipt.fiscalCode,
            ].join(' · '),
            ...cards,
          ].join('\n'),
          style: FynonaTypography.caption.copyWith(color: c.contentSecondary),
        ),
        onTap: operationId == null
            ? null
            : () => context.go(operationPath(operationId)),
      ),
    );
  }
}
