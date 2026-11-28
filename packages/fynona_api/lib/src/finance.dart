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
  /// or unarchive; `412 precondition.failed` when it changed since.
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

String _profilePath(String id) => '/v1/profiles/${Uri.encodeComponent(id)}';

String _accountPath(String id) => '/v1/accounts/${Uri.encodeComponent(id)}';
