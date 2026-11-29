import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

/// A statement file the user picked: its name and contents.
typedef StatementFile = ({String name, Uint8List bytes});

/// Lets the user pick a statement file (CSV or Privat24 XLSX).
abstract interface class StatementPicker {
  /// The picked file; null when the user cancelled.
  Future<StatementFile?> pick();
}

/// The platform's own file dialog: the system picker on Android and iOS,
/// the desktop dialog on Linux, macOS and Windows, a file input on the web.
final class PlatformStatementPicker implements StatementPicker {
  const PlatformStatementPicker();

  @override
  Future<StatementFile?> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx'],
    );
    final file = files.firstOrNull;
    if (file == null) return null;
    return (name: file.name, bytes: await file.readAsBytes());
  }
}

final statementPickerProvider = Provider<StatementPicker>(
  (ref) => const PlatformStatementPicker(),
);

/// The format a file is read in, by its name: `.xlsx` is a Privat24
/// statement, anything else CSV.
ImportFormat formatOfFile(String name) => name.toLowerCase().endsWith('.xlsx')
    ? ImportFormat.privat24Xlsx
    : ImportFormat.csv;

/// The CSV columns a user can map (ImportMapping), by their wire names.
enum MappingColumn {
  date('date_column'),
  amount('amount_column'),
  debit('debit_column'),
  credit('credit_column'),
  currency('currency_column'),
  description('description_column'),
  counterparty('counterparty_column'),
  externalId('external_id_column');

  const MappingColumn(this.wire);

  final String wire;

  /// The column [mapping] puts here; null when the file has none.
  String? of(ImportMapping mapping) => switch (this) {
    date => mapping.dateColumn,
    amount => mapping.amountColumn,
    debit => mapping.debitColumn,
    credit => mapping.creditColumn,
    currency => mapping.currencyColumn,
    description => mapping.descriptionColumn,
    counterparty => mapping.counterpartyColumn,
    externalId => mapping.externalIdColumn,
  };
}
