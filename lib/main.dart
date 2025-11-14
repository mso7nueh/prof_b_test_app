import 'package:flutter/material.dart';

void main() {
  runApp(MyApp(repository: SessionRepository()));
}

class Session {
  Session(this.date, this.customer, this.amount);

  final DateTime date;
  final String customer;
  final int amount;
}

class SessionRepository {
  Future<List<Session>> fetch() {
    return Future.value([
      Session(DateTime(2025, 7, 1), 'Customer A', 100),
      Session(DateTime(2025, 7, 1), 'Customer B', 200),
      Session(DateTime(2025, 7, 1), 'Customer C', 300),
      Session(DateTime(2025, 7, 2), 'Customer D', 300),
      Session(DateTime(2025, 7, 2), 'Customer E', 300),
      Session(DateTime(2025, 7, 2), 'Customer F', 300),
      Session(DateTime(2025, 7, 2), 'Customer A', 300),
      Session(DateTime(2025, 7, 3), 'Customer B', 300),
    ]);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.repository});

  final SessionRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      home: ReportScreen(repository: repository),
    );
  }
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.repository});

  final SessionRepository repository;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  List<Session> _sessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final sessions = await widget.repository.fetch();
    setState(() {
      _sessions = sessions;
      _isLoading = false;
    });
  }

  Map<DateTime, List<Session>> _groupByDate() {
    final grouped = <DateTime, List<Session>>{};
    for (final session in _sessions) {
      final date = DateTime(session.date.year, session.date.month, session.date.day);
      grouped.putIfAbsent(date, () => []).add(session);
    }
    return grouped;
  }

  String _formatDate(DateTime date) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    return '$weekday, $month ${date.day}, ${date.year}';
  }

  int _calculateTotal(List<Session> sessions) {
    return sessions.fold(0, (sum, session) => sum + session.amount);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final groupedSessions = _groupByDate();
    final sortedDates = groupedSessions.keys.toList()..sort((a, b) => a.compareTo(b));

    final items = <_ListItem>[];
    for (final date in sortedDates) {
      final sessions = groupedSessions[date]!;
      final sortedSessions = List<Session>.from(sessions)
        ..sort((a, b) {
          final nameCompare = a.customer.compareTo(b.customer);
          if (nameCompare != 0) return nameCompare;
          return a.amount.compareTo(b.amount);
        });
      final total = _calculateTotal(sortedSessions);

      items.add(_ListItem(type: _ListItemType.dateHeader, date: date));
      for (final session in sortedSessions) {
        items.add(_ListItem(type: _ListItemType.customer, session: session));
      }
      items.add(_ListItem(type: _ListItemType.total, total: total));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16.0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = items[index];
                  final isFirst = index == 0;
                  final nextItem = index < items.length - 1 ? items[index + 1] : null;
                  final prevItem = index > 0 ? items[index - 1] : null;

                  switch (item.type) {
                    case _ListItemType.dateHeader:
                      return Padding(
                        padding: EdgeInsets.only(top: isFirst ? 0.0 : 24.0, bottom: 12.0, left: 16, right: 16),
                        child: _DateHeader(date: item.date!, formatDate: _formatDate),
                      );
                    case _ListItemType.customer:
                      final isFirstCustomer = prevItem?.type == _ListItemType.dateHeader;
                      final isLastCustomer = nextItem?.type == _ListItemType.total;

                      return _CustomerCard(
                        customer: item.session!.customer,
                        amount: item.session!.amount,
                        isFirst: isFirstCustomer,
                        isLast: isLastCustomer,
                        showDivider: !isLastCustomer,
                      );
                    case _ListItemType.total:
                      return Padding(
                        padding: EdgeInsets.only(bottom: nextItem?.type == _ListItemType.dateHeader ? 0.0 : 8.0, left: 16, right: 16, top: 8),
                        child: _TotalText(total: item.total!),
                      );
                  }
                }, childCount: items.length),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ListItemType { dateHeader, customer, total }

class _ListItem {
  _ListItem({required this.type, this.date, this.session, this.total});

  final _ListItemType type;
  final DateTime? date;
  final Session? session;
  final int? total;
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date, required this.formatDate});

  final DateTime date;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Date:',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF333333), fontFamily: 'sans-serif'),
        ),
        Text(
          formatDate(date),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF333333), fontFamily: 'sans-serif'),
        ),
      ],
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer, required this.amount, required this.isFirst, required this.isLast, required this.showDivider});

  final String customer;
  final int amount;
  final bool isFirst;
  final bool isLast;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    BorderRadius borderRadius;
    if (isFirst && isLast) {
      borderRadius = BorderRadius.circular(4.0);
    } else if (isFirst) {
      borderRadius = const BorderRadius.only(topLeft: Radius.circular(4.0), topRight: Radius.circular(4.0));
    } else if (isLast) {
      borderRadius = const BorderRadius.only(bottomLeft: Radius.circular(4.0), bottomRight: Radius.circular(4.0));
    } else {
      borderRadius = BorderRadius.zero;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: borderRadius,
        border: showDivider ? const Border(bottom: BorderSide(color: Color(0xFFE0E0E0), width: 1)) : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            customer,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF333333), fontFamily: 'sans-serif'),
          ),
          Text(
            amount.toString(),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF333333), fontFamily: 'sans-serif'),
          ),
        ],
      ),
    );
  }
}

class _TotalText extends StatelessWidget {
  const _TotalText({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Total',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF333333), fontFamily: 'sans-serif'),
        ),
        Text(
          total.toString(),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF333333), fontFamily: 'sans-serif'),
        ),
      ],
    );
  }
}
