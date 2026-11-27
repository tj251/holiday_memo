import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'holiday_service.dart';
import 'memo_section.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime currentMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  DateTime selectedDate = DateTime.now();

  Map<int, String> holidays = {};

  bool loading = true;
  String? errorMessage;
  int requestId = 0;

  @override
  void initState() {
    super.initState();
    loadHolidays();
  }

  Future<void> loadHolidays() async {
    final id = ++requestId;

    setState(() {
      loading = true;
      errorMessage = null;
      holidays = {};
    });

    try {
      final result = await HolidayService.getHolidays(
        currentMonth.year,
        currentMonth.month,
      );

      if (!mounted || id != requestId) return;

      setState(() {
        holidays = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted || id != requestId) return;

      setState(() {
        errorMessage = '공휴일 정보를 불러오지 못했습니다.';
        loading = false;
      });

      debugPrint('공휴일 API 조회 실패: ${e.runtimeType}');
    }
  }

  void changeMonth(int amount) {
    setState(() {
      currentMonth = DateTime(
        currentMonth.year,
        currentMonth.month + amount,
      );

      selectedDate = currentMonth;
    });

    loadHolidays();
  }

  @override
  Widget build(BuildContext context) {
    final year = currentMonth.year;
    final month = currentMonth.month;

    final firstDay = DateTime(year, month, 1);
    final offset = firstDay.weekday % 7;
    final lastDay = DateTime(year, month + 1, 0).day;

    final cellCount = ((offset + lastDay + 6) ~/ 7) * 7;

    final holidayDays = holidays.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('나만의 공휴일 달력'),
        actions: [
          IconButton(
            tooltip: '로그아웃',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => changeMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    '$year년 $month월',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => changeMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: ['일', '월', '화', '수', '목', '금', '토']
                    .asMap()
                    .entries
                    .map(
                      (entry) => Expanded(
                        child: Center(
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: entry.key == 0
                                  ? Colors.red
                                  : entry.key == 6
                                      ? Colors.blue
                                      : null,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 10),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 1.1,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: cellCount,
                itemBuilder: (context, index) {
                  final day = index - offset + 1;

                  if (day < 1 || day > lastDay) {
                    return const SizedBox();
                  }

                  final date = DateTime(year, month, day);
                  final isHoliday = holidays.containsKey(day);
                  final isSelected =
                      DateUtils.isSameDay(date, selectedDate);

                  final color =
                      isHoliday || date.weekday == DateTime.sunday
                          ? Colors.red
                          : date.weekday == DateTime.saturday
                              ? Colors.blue
                              : null;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        selectedDate = date;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.blue.withAlpha(30)
                            : isHoliday
                                ? Colors.red.withAlpha(15)
                                : null,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? Colors.blue
                              : Colors.grey.withAlpha(60),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (isHoliday)
                            Flexible(
                              child: Text(
                                holidays[day]!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              const Text(
                '이번 달 공휴일',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              if (loading)
                const Center(
                  child: CircularProgressIndicator(),
                )
              else if (errorMessage != null)
                Column(
                  children: [
                    Text(errorMessage!),
                    TextButton(
                      onPressed: loadHolidays,
                      child: const Text('다시 조회'),
                    ),
                  ],
                )
              else if (holidays.isEmpty)
                const Text('이번 달에는 별도 공휴일이 없습니다.')
              else
                ...holidayDays.map(
                  (day) => Card(
                    child: ListTile(
                      leading: Text(
                        '$month/$day',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      title: Text(holidays[day]!),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              const Divider(),

              Text(
                '선택한 날짜: '
                '${selectedDate.year}년 '
                '${selectedDate.month}월 '
                '${selectedDate.day}일',
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 8),

              MemoSection(
                key: ValueKey(
                  '${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
                ),
                selectedDate: selectedDate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}