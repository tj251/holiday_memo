import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MemoService {
  static CollectionReference<Map<String, dynamic>> get collection {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('memos');
  }

  // 날짜를 문자열로 변환
  static String dateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // CREATE: 일정 및 메모 등록
  static Future<void> addMemo(
    DateTime date,
    String title,
    String memo,
  ) async {
    await collection.add({
      'date': dateKey(date),
      'title': title,
      'memo': memo,
      'favorite': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // READ: 선택한 날짜의 메모 실시간 조회
  static Stream<QuerySnapshot<Map<String, dynamic>>> getMemos(
    DateTime date,
  ) {
    return collection
        .where('date', isEqualTo: dateKey(date))
        .snapshots();
  }

  // READ: 모든 즐겨찾기 조회
  static Stream<QuerySnapshot<Map<String, dynamic>>> getFavorites() {
    return collection
        .where('favorite', isEqualTo: true)
        .snapshots();
  }

  // UPDATE: 일정 및 메모 수정
  static Future<void> updateMemo(
    String id,
    String title,
    String memo,
  ) async {
    await collection.doc(id).update({
      'title': title,
      'memo': memo,
    });
  }

  // UPDATE: 즐겨찾기 설정 및 해제
  static Future<void> toggleFavorite(
    String id,
    bool currentValue,
  ) async {
    await collection.doc(id).update({
      'favorite': !currentValue,
    });
  }

  // DELETE: 일정 및 메모 삭제
  static Future<void> deleteMemo(String id) async {
    await collection.doc(id).delete();
  }
}