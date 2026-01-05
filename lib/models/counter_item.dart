import 'package:hive/hive.dart';

part 'counter_item.g.dart';

@HiveType(typeId: 0)
class CounterItem extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  DateTime startDate;

  @HiveField(2)
  bool isCountUp; // true: 経過日数, false: カウントダウン

  @HiveField(3)
  String? imagePath; // 背景画像用（将来拡張用）

  @HiveField(4)
  int? order;

  @HiveField(5)
  bool enableReminder;

  @HiveField(6)
  List<int> reminderDaysBefore; // 0=当日, 1=前日, 3=3日前...

  @HiveField(7)
  bool isAnnual;

  CounterItem({
    required this.title,
    required this.startDate,
    this.isCountUp = true,
    this.imagePath,
    this.enableReminder = false,
    this.reminderDaysBefore = const [],
    this.isAnnual = false,
  });
}
