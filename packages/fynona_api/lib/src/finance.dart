import 'package:dio/dio.dart';

import 'account.dart';
import 'gen/fynona_api.dart';
import 'transport.dart';

/// Profile and money-account calls that need the `ETag` of the resource
/// (API-23), which the generated client does not expose. The rest of the
/// profile and account calls go through `api.profiles` and `api.accounts`.
extension FinanceCalls on ApiTransport {
  /// `GET /v1/profiles/{id}` with its version.
  Future<Versioned<FinanceProfile>> getFinanceProfile(String id) => _versioned(
    (dio) => dio.get<Object?>(_profilePath(id)),
    FinanceProfile.fromJson,
  );

  /// `PATCH /v1/profiles/{id}` against the version [etag]: rename, archive
  /// or unarchive (DOM-6); `412 precondition.failed` when it changed since.
  Future<Versioned<FinanceProfile>> updateFinanceProfile(
    String id,
    FinanceProfileUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.patch<Object?>(
      _profilePath(id),
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    FinanceProfile.fromJson,
  );

  /// `GET /v1/accounts/{id}` with its version.
  Future<Versioned<Account>> getMoneyAccount(String id) =>
      _versioned((dio) => dio.get<Object?>(_accountPath(id)), Account.fromJson);

  /// `PATCH /v1/accounts/{id}` against the version [etag]: rename, archive
  /// or unarchive, or the commodity set of a manual account; `412
  /// precondition.failed` when it changed since, `409
  /// account.commodity_in_use` when a removed commodity has postings.
  Future<Versioned<Account>> updateMoneyAccount(
    String id,
    AccountUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.patch<Object?>(
      _accountPath(id),
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    Account.fromJson,
  );

  /// `GET /v1/transactions/{id}` with its version.
  Future<Versioned<Transaction>> getVersionedTransaction(String id) =>
      _versioned(
        (dio) => dio.get<Object?>(_transactionPath(id)),
        Transaction.fromJson,
      );

  /// `PATCH /v1/transactions/{id}` against the version [etag]: category and
  /// note of any operation; amount, kind, date and texts of a manual one
  /// (DOM-15). `422` for what the operation does not allow.
  Future<Versioned<Transaction>> updateVersionedTransaction(
    String id,
    TransactionUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.patch<Object?>(
      _transactionPath(id),
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    Transaction.fromJson,
  );

  /// `GET /v1/categories/{id}` with its version.
  Future<Versioned<Category>> getVersionedCategory(String id) => _versioned(
    (dio) => dio.get<Object?>(_categoryPath(id)),
    Category.fromJson,
  );

  /// `PATCH /v1/categories/{id}` against the version [etag]: rename a user
  /// category; a system one is `422`.
  Future<Versioned<Category>> updateVersionedCategory(
    String id,
    CategoryUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.patch<Object?>(
      _categoryPath(id),
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    Category.fromJson,
  );

  /// `GET /v1/category-rules/{id}` with its version.
  Future<Versioned<CategoryRule>> getVersionedCategoryRule(String id) =>
      _versioned(
        (dio) => dio.get<Object?>(_rulePath(id)),
        CategoryRule.fromJson,
      );

  /// `PATCH /v1/category-rules/{id}` against the version [etag]: category,
  /// criteria (all replaced) or priority (DOM-32).
  Future<Versioned<CategoryRule>> updateVersionedCategoryRule(
    String id,
    CategoryRuleUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.patch<Object?>(
      _rulePath(id),
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    CategoryRule.fromJson,
  );

  /// `GET /v1/dashboard?scope=` with its version (CLI-50): [scope] is `all`
  /// or a profile id; a default layout answers `ETag` `"1"`.
  Future<Versioned<Dashboard>> getVersionedDashboard(String scope) =>
      _versioned(
        (dio) =>
            dio.get<Object?>(_dashboardPath, queryParameters: {'scope': scope}),
        Dashboard.fromJson,
      );

  /// `PUT /v1/dashboard?scope=` against the version [etag]: the new widgets
  /// in display order; `412 precondition.failed` when it changed since.
  Future<Versioned<Dashboard>> updateVersionedDashboard(
    String scope,
    DashboardUpdate update, {
    required String? etag,
  }) => _versioned(
    (dio) => dio.put<Object?>(
      _dashboardPath,
      queryParameters: {'scope': scope},
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
    Dashboard.fromJson,
  );

  Future<Versioned<T>> _versioned<T>(
    Future<Response<Object?>> Function(Dio dio) request,
    T Function(Map<String, Object?> json) decode,
  ) => call((_) async {
    final response = await request(dio);
    return Versioned(
      decode(response.data! as Map<String, Object?>),
      response.headers.value('etag'),
    );
  });
}

/// The `file` part of `POST /v1/imports` (DOM-16): a statement's [bytes]
/// under its [filename].
MultipartFile statementPart(List<int> bytes, String filename) =>
    MultipartFile.fromBytes(bytes, filename: filename);

const _dashboardPath = '/v1/dashboard';

String _profilePath(String id) => '/v1/profiles/${Uri.encodeComponent(id)}';

String _accountPath(String id) => '/v1/accounts/${Uri.encodeComponent(id)}';

String _transactionPath(String id) =>
    '/v1/transactions/${Uri.encodeComponent(id)}';

String _categoryPath(String id) => '/v1/categories/${Uri.encodeComponent(id)}';

String _rulePath(String id) => '/v1/category-rules/${Uri.encodeComponent(id)}';
