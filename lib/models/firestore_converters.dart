import 'package:cloud_firestore/cloud_firestore.dart';

DateTime firestoreDateTimeFromJson(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.parse(value);
  throw FormatException('Expected a Firestore Timestamp or ISO-8601 date.');
}

Timestamp firestoreDateTimeToJson(DateTime value) {
  return Timestamp.fromDate(value);
}
