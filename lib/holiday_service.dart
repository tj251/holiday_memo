import 'dart:convert';
import 'package:http/http.dart' as http;

class HolidayService {
  static const String apiKey =
      String.fromEnvironment('HOLIDAY_API_KEY');

  static Future<Map<int, String>> getHolidays(
    int year,
    int month,
  ) async {
    if (apiKey.isEmpty) {
      throw Exception('API 인증키가 설정되지 않았습니다.');
    }

    final uri = Uri.https(
      'apis.data.go.kr',
      '/B090041/openapi/service/SpcdeInfoService/getRestDeInfo',
      {
        'serviceKey': apiKey,
        'solYear': year.toString(),
        'solMonth': month.toString().padLeft(2, '0'),
        '_type': 'json',
        'numOfRows': '100',
      },
    );

    final response = await http
        .get(uri)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('HTTP 오류: ${response.statusCode}');
    }

    final data = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    final result = data['response'];

    if (result['header']['resultCode'].toString() != '00') {
      throw Exception('공휴일 API 응답 오류');
    }

    final body = result['body'];

    if (body['totalCount'].toString() == '0') {
      return {};
    }

    final items = body['items'];

    if (items == null || items is! Map) {
      return {};
    }

    final raw = items['item'];

    final List list = raw is List
        ? raw
        : raw is Map
            ? [raw]
            : [];

    final Map<int, String> holidays = {};

    for (final item in list) {
      if (item['isHoliday'] != 'Y') continue;

      final date = item['locdate'].toString();
      final day = int.parse(date.substring(6, 8));
      final name = item['dateName'].toString();

      holidays[day] = holidays.containsKey(day)
          ? '${holidays[day]}, $name'
          : name;
    }

    return holidays;
  }
}