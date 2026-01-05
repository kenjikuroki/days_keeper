import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart'; // Added for Segmented Control
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../models/counter_item.dart';
import '../widgets/settings_card.dart'; // Added
import '../services/notification_service.dart';

class AddEditScreen extends StatefulWidget {
  final CounterItem? item;
  const AddEditScreen({super.key, this.item});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _title;
  late DateTime _selectedDate;
  bool _isCountUp = true;
  String? _imagePath;
  bool _enableReminder = false;
  List<int> _reminderDaysBefore = [];
  bool _isAnnual = false;
  
  // Title controller to track changes for validation
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _title = widget.item?.title ?? '';
    _selectedDate = widget.item?.startDate ?? DateTime.now();
    _isCountUp = widget.item?.isCountUp ?? true;
    _imagePath = widget.item?.imagePath;
    _enableReminder = widget.item?.enableReminder ?? false;
    _reminderDaysBefore = List.from(widget.item?.reminderDaysBefore ?? []);
    _isAnnual = widget.item?.isAnnual ?? false;
    
    _titleController = TextEditingController(text: _title);
    _titleController.addListener(() {
      setState(() {
        _title = _titleController.text;
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  // 画像選択ロジック
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _imagePath = pickedFile.path;
      });
    }
  }

  // 日付選択
  void _pickDate() async {
    final now = DateTime.now();
    // カウントアップなら今日まで、カウントダウンなら未来もOK
    final lastDate = _isCountUp ? now : DateTime(2100);
    
    // initialDate が lastDate を超えないように調整
    final initialDate = _selectedDate.isAfter(lastDate) ? lastDate : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: lastDate,
      locale: const Locale('ja'),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF6E5BFF), // Purple accent
              onPrimary: Colors.white,
              surface: Color(0xFF141A28),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      }
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }
  
  // 時刻設定（通知用）は今回は固定（朝9時）とするが、UI的には将来拡張可能
  // ...

  void _saveForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final box = Hive.box<CounterItem>('counters');
      CounterItem itemToSave;

      // widget.itemが存在し、かつHiveに保存済み(isInBox)の場合のみ「更新」とする
      // テンプレートから来た場合は widget.item はあるが isInBox は false なので「新規作成」に流す
      if (widget.item != null && widget.item!.isInBox) {
        widget.item!.title = _title;
        widget.item!.startDate = _selectedDate;
        widget.item!.isCountUp = _isCountUp;
        widget.item!.imagePath = _imagePath;
        widget.item!.enableReminder = _enableReminder;
        widget.item!.reminderDaysBefore = _reminderDaysBefore;
        widget.item!.isAnnual = false; // Deprecated
        widget.item!.save();
        itemToSave = widget.item!;
      } else {
        itemToSave = CounterItem(
          title: _title,
          startDate: _selectedDate,
          isCountUp: _isCountUp,
          imagePath: _imagePath,
          enableReminder: _enableReminder,
          reminderDaysBefore: _reminderDaysBefore,
          isAnnual: false, // Deprecated/Removed
        );
        await box.add(itemToSave);
      }
      
      // リマインダーのスケジュール登録
      final notificationService = NotificationService();
      // まずこのアイテムに関連する古い通知をキャンセル（簡易的にアイテムキーを使ってID管理していると仮定）
      // ※注: 厳密には複数の通知IDを使っているので、単純なID管理では足りない可能性があるが、
      // 今回は `item.key.hashCode` をベースに offset を足して管理する簡易実装とする
      
      final baseId = itemToSave.key.hashCode; 
      // 0〜10までのoffsetをキャンセル（十分な幅）
      for(int i=0; i<=10; i++) {
         await notificationService.cancelNotification(baseId + i);
      }

      if (_enableReminder) {
         // Notification Logic
         // Count Down: Prior Warnings (Target - N days)
         // Count Up: Milestones (Start + N days)
         
         for (final dayOffset in _reminderDaysBefore) {
            // Handle Daily (-1)
            if (dayOffset == -1) {
              await notificationService.scheduleDailyNotification(
                id: baseId + 999, // Specific ID for daily
                title: '「$_title」の継続確認',
                body: '今日も1日積み上げましょう！',
                time: const TimeOfDay(hour: 9, minute: 0),
              );
              continue; 
            }

            DateTime scheduleDate;
            String bodyText = 'Days Keeper リマインダー';
            String titleText;

            if (_isCountUp) {
               // Count Up: Schedule N days AFTER start
               scheduleDate = _selectedDate.add(Duration(days: dayOffset));
               titleText = '「$_title」から$dayOffset日が経過しました！';
            } else {
               // Count Down: Schedule N days BEFORE target
               scheduleDate = _selectedDate.subtract(Duration(days: dayOffset));
               titleText = dayOffset == 0 ? '今日は「$_title」です！' : '「$_title」まであと$dayOffset日です';
            }
            
            // Set time to 9:00 AM
            scheduleDate = DateTime(scheduleDate.year, scheduleDate.month, scheduleDate.day, 9, 0);

            // Only schedule if in future
            if (scheduleDate.isAfter(DateTime.now())) {
               await notificationService.scheduleNotification(
                 id: baseId + dayOffset, 
                 title: titleText,
                 body: bodyText,
                 scheduledDate: scheduleDate,
               );
            }
         }
      }

      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Trim title to avoid saving just spaces
    final bool isTitleValid = _title.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF070A12), // App Background
      appBar: AppBar(
        title: Text(
          widget.item == null ? '新規作成' : '編集',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.check, 
              // Valid: White (100%), Invalid: White (30%) - distinct state
              color: isTitleValid ? Colors.white : Colors.white.withOpacity(0.3),
            ), 
            onPressed: isTitleValid ? _saveForm : null,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==========================
                // Card 1: Mode Segment
                // ==========================
                const SectionHeader(title: 'モード'),
                SettingsCard(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl<bool>(
                          groupValue: _isCountUp,
                          thumbColor: const Color(0xFF5B56D6), // Deep Violet (沈んだ紫)
                          backgroundColor: Colors.transparent,
                          children: {
                            true: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                              child: Text(
                                'カウントアップ', 
                                style: TextStyle(
                                  color: _isCountUp ? Colors.white : Colors.white.withOpacity(0.75), // Unselected 75%
                                ),
                              ),
                            ),
                            false: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                              child: Text(
                                'カウントダウン', 
                                style: TextStyle(
                                  color: !_isCountUp ? Colors.white : Colors.white.withOpacity(0.75),
                                ),
                              ),
                            ),
                          },
                          onValueChanged: (bool? value) {
                            if (value != null) {
                              setState(() {
                                _isCountUp = value;
                                if (_isCountUp && _selectedDate.isAfter(DateTime.now())) {
                                  _selectedDate = DateTime.now();
                                }
                              });
                            }
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(
                          _isCountUp 
                              ? '開始日からの日数をカウントします' 
                              : '目標日までの残り日数をカウントします',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ==========================
                // Card 2: Main Info
                // ==========================
                const SectionHeader(title: '基本情報'),
                SettingsCard(
                  child: Column(
                    children: [
                      // Title
                      SettingsRow(
                        title: 'タイトル',
                        trailing: Expanded(
                          child: TextFormField(
                            controller: _titleController,
                            textAlign: TextAlign.right,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: '例：ダイエット開始', // Concrete example
                              hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)), // Very subtle
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (value) => value == null || value.isEmpty ? '必須です' : null,
                          ),
                        ),
                      ),
                      Divider(height: 1, color: Colors.white.withOpacity(0.06)),
                      // Date
                      SettingsRow(
                        title: '日付',
                        onTap: _pickDate,
                        trailing: Text(
                          DateFormat('yyyy/MM/dd').format(_selectedDate),
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ==========================
                // Card 3: Appearance & Notification
                // ==========================
                const SectionHeader(title: '設定・通知'),
                SettingsCard(
                  child: Column(
                    children: [
                      // Image
                      SettingsRow(
                        title: '背景画像',
                        subtitle: const Text('任意（未選択でデフォルト）'),
                        onTap: _pickImage,
                        showChevron: true, // Chevron for iOS feel
                        trailing: _imagePath != null
                            ? Container(
                                width: 50, // Slightly smaller thumb
                                height: 32,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  image: DecorationImage(
                                    image: FileImage(File(_imagePath!)),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              )
                            : Text(
                                '未選択', 
                                style: TextStyle(color: Colors.white.withOpacity(0.5)),
                              ),
                      ),
                      Divider(height: 1, color: Colors.white.withOpacity(0.06)),
                      
                      // Notification Toggle
                      SettingsRow(
                        title: '通知',
                        trailing: Transform.scale(
                          scale: 0.8,
                          child: CupertinoSwitch(
                            value: _enableReminder,
                            activeColor: const Color(0xFF5B56D6), // Match Segment Deep Violet
                            onChanged: (val) {
                              setState(() {
                                _enableReminder = val;
                              });
                            },
                          ),
                        ),
                      ),

                      // Animated Notification Details
                      AnimatedSize(
                        duration: const Duration(milliseconds: 500), // Slower for emphasized "Nyutto"
                        curve: Curves.fastOutSlowIn, // More dramatic ease
                        alignment: Alignment.topCenter,
                        child: _enableReminder
                            ? Column(
                                children: [
                                  Divider(height: 1, color: Colors.white.withOpacity(0.06)),
                                  // Days Chips
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: (_isCountUp 
                                            // Count Up options
                                            ? [-1, 3, 7, 14, 30, 50, 60, 100] 
                                            // Count Down options (Warning)
                                            : [0, 1, 3, 7, 14, 30, 50] // Added 14, 30, 50
                                        ).map((day) {
                                          final isSelected = _reminderDaysBefore.contains(day);
                                          return ChoiceChip(
                                            label: Text(
                                              _getReminderLabel(day, _isCountUp),
                                              style: TextStyle(
                                                color: isSelected ? Colors.white : Colors.white70,
                                                fontSize: 12,
                                              ),
                                            ),
                                            selected: isSelected,
                                            selectedColor: const Color(0xFF5B56D6), // Match Deep Violet
                                            backgroundColor: Colors.white.withOpacity(0.05),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                            onSelected: (selected) {
                                              setState(() {
                                                if (selected) {
                                                  _reminderDaysBefore.add(day);
                                                } else {
                                                  _reminderDaysBefore.remove(day);
                                                }
                                              });
                                            },
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox(width: double.infinity, height: 0), // Fix: Maintain width to prevent horizontal "opening" effect
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getReminderLabel(int day, bool isCountUp) {
    if (isCountUp) {
      return day == -1 ? '毎日' : '$day日経過'; // -1 is Daily
    } else {
      return day == 0 ? '当日' : '$day日前';
    }
  }

  // NOTE: Logic in _saveForm must be updated to handle -1
}
