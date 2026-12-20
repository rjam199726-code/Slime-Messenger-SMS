import 'package:flutter/services.dart';

class SmsThread {
  const SmsThread({required this.threadId, required this.address, required this.displayName, required this.snippet, required this.date, this.unread = 0});
  final int threadId;
  final String address;
  final String displayName;
  final String snippet;
  final int date;
  final int unread;
  factory SmsThread.fromMap(Map<dynamic, dynamic> m) => SmsThread(
    threadId: (m['threadId'] as num).toInt(), address: m['address'] as String? ?? '',
    displayName: m['displayName'] as String? ?? m['address'] as String? ?? '', snippet: m['snippet'] as String? ?? '', date: (m['date'] as num?)?.toInt() ?? 0, unread: (m['unread'] as num?)?.toInt() ?? 0);
}
class SmsMessage {
  const SmsMessage({required this.body, required this.sentByMe, required this.date});
  final String body;
  final bool sentByMe;
  final int date;
  factory SmsMessage.fromMap(Map<dynamic, dynamic> m) => SmsMessage(
    body: m['body'] as String? ?? '', sentByMe: const [2, 5, 6].contains((m['type'] as num?)?.toInt()),
    date: (m['date'] as num?)?.toInt() ?? 0);
}
class SmsService {
  static const _channel = MethodChannel('com.rjam.slime_messenger/sms');
  Future<bool> isDefaultSmsApp() async => await _channel.invokeMethod<bool>('isDefaultSmsApp') ?? false;
  Future<bool> requestDefaultSmsRole() async => await _channel.invokeMethod<bool>('requestDefaultSmsRole') ?? false;
  Future<void> requestContactsPermission() => _channel.invokeMethod('requestContactsPermission');
  Future<List<SmsThread>> getThreads() async {
    final rows = await _channel.invokeListMethod<dynamic>('getThreads') ?? [];
    return rows.map((e) => SmsThread.fromMap(Map<dynamic, dynamic>.from(e as Map))).toList();
  }
  Future<List<SmsMessage>> getMessages(int threadId) async {
    final rows = await _channel.invokeListMethod<dynamic>('getMessages', {'threadId': threadId}) ?? [];
    return rows.map((e) => SmsMessage.fromMap(Map<dynamic, dynamic>.from(e as Map))).toList();
  }
  Future<void> sendSms(String address, String body) => _channel.invokeMethod('sendSms', {'address': address, 'body': body});
}
