import 'package:dio/dio.dart';

import 'account.dart';
import 'gen/fynona_api.dart';
import 'transport.dart';

/// `/v1/devices`: the app installations of the caller's sessions (M7).
const devicesPath = '/v1/devices';

/// `/v1/notification-preferences`: one switch per kind and the large-inflow
/// threshold, versioned by `ETag` (M7, API-23).
const notificationPreferencesPath = '/v1/notification-preferences';

/// `/v1/notifications`: the caller's notification inbox (M7).
const notificationsPath = '/v1/notifications';

/// `/v1/notifications/read-all`: marks every unread notification read.
const notificationsReadAllPath = '$notificationsPath/read-all';

/// The route of the installation [installId].
String devicePath(String installId) =>
    '$devicesPath/${Uri.encodeComponent(installId)}';

/// The route that marks the notification [id] read.
String notificationReadPath(String id) =>
    '$notificationsPath/${Uri.encodeComponent(id)}/read';

/// Device, notification-preference and inbox calls without an explicit
/// `Idempotency-Key` (the transport adds one, API-20) and with the `ETag`
/// of the preferences, which the generated client does not expose.
extension NotificationCalls on ApiTransport {
  /// `GET /v1/notifications`: one page of the inbox, newest first, from
  /// [cursor] (null is the first page); only unread ones when [unread]. The
  /// server renders `title` and `body` in [language] (`uk`, `ru`, `en`).
  Future<NotificationList> listNotifications({
    String? cursor,
    int? limit,
    bool? unread,
    String? language,
  }) => call((_) async {
    final response = await dio.get<Object?>(
      notificationsPath,
      queryParameters: {'limit': ?limit, 'cursor': ?cursor, 'unread': ?unread},
      options: Options(headers: {'Accept-Language': ?language}),
    );
    return NotificationList.fromJson(response.data! as Map<String, Object?>);
  });

  /// `POST /v1/notifications/{id}/read`: a notification read before keeps
  /// its first read time; another user's or an unknown one is `404`.
  Future<void> markNotificationRead(String id) =>
      call((_) => dio.post<Object?>(notificationReadPath(id)));

  /// `POST /v1/notifications/read-all`: every unread notification is read.
  Future<void> markAllNotificationsRead() =>
      call((_) => dio.post<Object?>(notificationsReadAllPath));

  /// `GET /v1/devices`: the caller's devices, most recently registered first.
  Future<List<Device>> listDevices() => call((_) async {
    final response = await dio.get<Object?>(devicesPath);
    return DeviceList.fromJson(response.data! as Map<String, Object?>).items;
  });

  /// `PUT /v1/devices/{install_id}`: registers this installation for the
  /// session, or replaces its registration (the body is the whole state: a
  /// null push token removes the stored one).
  Future<Device> registerDevice(
    String installId,
    DeviceRegistration registration,
  ) => call((_) async {
    final response = await dio.put<Object?>(
      devicePath(installId),
      data: registration.toJson(),
    );
    return Device.fromJson(response.data! as Map<String, Object?>);
  });

  /// `DELETE /v1/devices/{install_id}`: this installation gets no more
  /// pushes; another user's or an unknown one is `404`.
  Future<void> unregisterDevice(String installId) =>
      call((_) => dio.delete<Object?>(devicePath(installId)));

  /// `GET /v1/notification-preferences` with its version.
  Future<Versioned<NotificationPreferences>> getNotificationPreferences() =>
      _preferences((dio) => dio.get<Object?>(notificationPreferencesPath));

  /// `PATCH /v1/notification-preferences` against the version [etag]
  /// (`412 precondition.failed` when they changed since). An empty
  /// threshold `amount` removes the threshold.
  Future<Versioned<NotificationPreferences>> updateNotificationPreferences(
    NotificationPreferencesUpdate update, {
    required String? etag,
  }) => _preferences(
    (dio) => dio.patch<Object?>(
      notificationPreferencesPath,
      data: update.toJson(),
      options: Options(headers: {'If-Match': ?etag}),
    ),
  );

  Future<Versioned<NotificationPreferences>> _preferences(
    Future<Response<Object?>> Function(Dio dio) request,
  ) => call((_) async {
    final response = await request(dio);
    return Versioned(
      NotificationPreferences.fromJson(response.data! as Map<String, Object?>),
      response.headers.value('etag'),
    );
  });
}
