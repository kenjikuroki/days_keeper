import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'dart:io';

import 'package:intl/intl.dart'; // Added for DateFormat
import 'package:home_widget/home_widget.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/counter_item.dart';
import 'add_edit_screen.dart'; // SizedBox is not exported from here so normal import is fine, but if it causes issues check export
// Actually, SizedBox is likely exposed via add_edit_screen if it exports material.
// But add_edit_screen.dart defines a Class and imports material. It doesn't export.
// The error says "imported from both ...". Wait. 
// Ah, did I export in SettingsCard? No.
// Sometimes if a file has library directive...
// The error: 'SizedBox' is imported from .../add_edit_screen.dart AND .../basic.dart.
// This implies AddEditScreen MIGHT hold a top level definition?
// No, looking at AddEditScreen file content... it imports notification_service.dart.
// The problem might be in 'lib/screens/add_edit_screen.dart' having a stray top-level SizedBox?
// Or maybe I should just use `hide SizedBox` on the import line in home_screen.dart if AddEditScreen somehow exports it (unlikely unless export used).
// Let's assume AddEditScreen is standard. 
// Wait, looking at previous errors: "lib/screens/home_screen.dart:53:27: ... 'SizedBox' is imported from both ...".
// This happens if I ACCIDENTALLY defined `class SizedBox` inside `add_edit_screen.dart` OR `settings_card.dart` and imported it.
// Checking `settings_card.dart`... I defined `SettingsCard`, `SettingsRow`, `SectionHeader`.
// Checking `add_edit_screen.dart`... I see standard imports.
// Maybe I messed up the file content in previous step?
// The syntax error logs showed extensive breakage.
// Let's fix home_screen imports carefully.

import 'add_edit_screen.dart';
import '../widgets/template_grid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isEditing = false;

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (_isEditing) _toggleEditMode();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Days Keeper',
            style: GoogleFonts.inter(
              fontSize: 28, 
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4, 
            ),
          ),
          actions: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _isEditing
                  ? IconButton(
                      key: const ValueKey('check'),
                      icon: const Icon(Icons.check),
                      onPressed: _toggleEditMode,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        body: ValueListenableBuilder<Box<CounterItem>>(
          valueListenable: Hive.box<CounterItem>('counters').listenable(),
          builder: (context, box, _) {
            var items = box.values.toList().cast<CounterItem>();

            // sort by order
            items.sort((a, b) {
              if (a.order == null && b.order == null) return 0;
              if (a.order == null) return 1;
              if (b.order == null) return -1;
              return a.order!.compareTo(b.order!);
            });

            if (items.isEmpty) {
              return SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40.0), // 60 -> 40 (上に寄せる)
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                       // ロゴやウェルカムメッセージがあればここに追加できる
                       const TemplateGrid(),
                    ],
                  ),
                ),
              );
            }

            // Update widget data if needed (logic from original code)
             Future.microtask(() => _updateWidget(items.first));

            return ReorderableListView(
              buildDefaultDragHandles: false,
              onReorder: (oldIndex, newIndex) {
                 if (oldIndex < newIndex) newIndex -= 1;
                 final item = items.removeAt(oldIndex);
                 items.insert(newIndex, item);
                 
                 // Persist order
                 for (int i = 0; i < items.length; i++) {
                   items[i].order = i;
                   items[i].save();
                 }
                 // Update widget immediately with the new first item
                 _updateWidget(items.first);
              },
              children: [
                for (int index = 0; index < items.length; index++)
                  _buildItem(context, items[index], index)
              ],
            );
          },
        ),
        floatingActionButton: !_isEditing ? FloatingActionButton(
          backgroundColor: const Color(0xFF4C3AA6), // #4C3AA6 (指定された沈んだ紫)
          foregroundColor: Colors.white.withOpacity(0.9), // アイコンも少し馴染ませる
          elevation: 2, // 影も少し抑える
          shape: const CircleBorder(), // 真ん丸明示
          child: const Icon(Icons.add),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const AddEditScreen()),
            );
          },
        ) : null,
      ),
    );
  }

  Widget _buildItem(BuildContext context, CounterItem item, int index) {
    final cardContent = _buildCardContent(item);

    return Container(
      key: ValueKey(item.key),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: GestureDetector(
        onLongPress: () {
          if (!_isEditing) _toggleEditMode();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // While editing, we allow drag start from anywhere on the card
            if (_isEditing)
              ReorderableDragStartListener(
                index: index,
                child: cardContent,
              )
            else
              // Normal mode: Allow Swipe to delete and Tap to edit
              Slidable(
                endActionPane: ActionPane(
                  motion: const ScrollMotion(),
                  children: [
                    SlidableAction(
                      onPressed: (context) => item.delete(),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      icon: Icons.delete,
                      label: '削除',
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                     Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => AddEditScreen(item: item)),
                      );
                  },
                  child: cardContent
                ),
              ),

            // Delete badge with fade animation
            Positioned(
              left: -8,
              top: -8,
              child: IgnorePointer(
                ignoring: !_isEditing,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _isEditing ? 1.0 : 0.0,
                  child: GestureDetector(
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('削除しますか？'),
                          content: Text('「${item.title}」を削除してもよろしいですか？'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('キャンセル'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('削除', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        await item.delete();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.grey,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardContent(CounterItem item) {
    final days = _calculateDays(item.startDate);
    final label = item.isCountUp ? '経過' : '残り'; // 日本語化
    final dateText = DateFormat('yyyy/MM/dd').format(item.startDate);
    final dateLabel = item.isCountUp ? '$dateText から' : '$dateText まで';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // 12 -> 16 (Premium curve)
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          // Gradient for non-image cards
          gradient: item.imagePath == null
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1B1E22), Color(0xFF15171A)], // Subtle 2% gradient
                )
              : null,
          color: item.imagePath != null ? const Color(0xFF1E1E1E) : null,
          image: item.imagePath != null
              ? DecorationImage(
                  image: FileImage(File(item.imagePath!)),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(0.4),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        padding: const EdgeInsets.all(20), // 16 -> 20 (More breathing room)
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.inter( // OleoScript -> Inter (Cleaner/Premium) or keep Oleo if user likes script?
                      // User didn't explicitly say change font, but "Premium/Apple" implies cleaner sans-serif.
                      // However, OleoScript was likely chosen for style. I'll stick to Inter for title to match Header, or keep Oleo?
                      // User said "DAYS SINCE" English feels "borrowed". The Title font might be okay as display.
                      // But let's check recent changes. I changed AppTitle to Inter.
                      // I will use GoogleFonts.inter for consistency with "Premium" request unless specifically asked for script.
                      // Actually, let's keep it safe and use Inter for "Premium/Quiet". Oleo is quite decorative.
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        const Shadow(blurRadius: 4, color: Colors.black45)
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w500,
                      shadows: [Shadow(blurRadius: 2, color: Colors.black45)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateLabel,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.55),
                      shadows: const [Shadow(blurRadius: 2, color: Colors.black45)],
                    ),
                  ),
                ],
              ),
            ),
            Column( // Align number bottom-right or center? Row handles it.
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$days',
                  style: TextStyle(
                    fontSize: 48, // Big number
                    fontWeight: FontWeight.bold,
                    color: Colors.white.withOpacity(0.92), // Opacity 0.92
                    letterSpacing: -1.0, // Tighten number
                    shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _calculateDays(DateTime date) {
    final now = DateTime.now();
    final d1 = DateTime(date.year, date.month, date.day);
    final d2 = DateTime(now.year, now.month, now.day);
    return d2.difference(d1).inDays.abs();
  }

  Future<void> _updateWidget(CounterItem? firstItem) async {
    if (firstItem == null) return;
    try {
      final days = _calculateDays(firstItem.startDate);
      final label = firstItem.isCountUp ? 'DAYS SINCE' : 'DAYS UNTIL';
      const groupId = 'group.com.yourname.daysKeeper'; 
      
      // グローバル設定も一応しておく
      await HomeWidget.setAppGroupId(groupId);

      // JSON変換用のリスト作成（近い順にソートして上位4件）
      // 注: 元のitemsリストは並び替え済みなのでコピーを使う
      var allItems = Hive.box<CounterItem>('counters').values.toList().cast<CounterItem>();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      // 近い順（絶対値）にソート
      allItems.sort((a, b) {
        final dateA = DateTime(a.startDate.year, a.startDate.month, a.startDate.day);
        final dateB = DateTime(b.startDate.year, b.startDate.month, b.startDate.day);
        final diffA = dateA.difference(today).inDays.abs();
        final diffB = dateB.difference(today).inDays.abs();
        return diffA.compareTo(diffB);
      });

      final topItems = allItems.take(4).toList();
      
      // JSON形式に変換
      // primitiveな型しか扱えないため文字列化して渡す
      String itemsJson = topItems.map((item) {
          final d = DateTime(item.startDate.year, item.startDate.month, item.startDate.day);
          final diff = today.difference(d).inDays.abs();
          return '{'
            '"title": "${item.title.replaceAll('"', '\\"')}",'
            '"days": "$diff",'
            '"label": "${item.isCountUp ? 'DAYS SINCE' : 'DAYS UNTIL'}",'
            '"isCountUp": ${item.isCountUp}'
          '}';
      }).toList().toString(); // List<String>のtoStringは "[...]" 形式になるが、中身がJSONオブジェクト文字列ではないため手動構築の方が安全
      
      // 手動でJSON配列文字列を構築
      itemsJson = '[' + topItems.map((item) {
          final d = DateTime(item.startDate.year, item.startDate.month, item.startDate.day);
          final diff = today.difference(d).inDays.abs();
          // エスケープ処理（簡易）
          final safeTitle = item.title.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
          return '{"title":"$safeTitle","days":"$diff","label":"${item.isCountUp ? 'DAYS SINCE' : 'DAYS UNTIL'}","isCountUp":${item.isCountUp}}';
      }).join(',') + ']';

      await HomeWidget.saveWidgetData<String>('items_json', itemsJson);


      // データの保存（appGroupIdは setAppGroupId で設定済み）
      await HomeWidget.saveWidgetData<String>('title', firstItem.title);
      await HomeWidget.saveWidgetData<String>('days', days.toString());
      await HomeWidget.saveWidgetData<String>('label', label);
      // Pass isCountUp status for improved widget logic
      await HomeWidget.saveWidgetData<bool>('isCountUp', firstItem.isCountUp);

      if (firstItem.imagePath != null) {
        // キャッシュ対策として再度ユニークなキーを使用
        final uniqueKey = 'widget_background_${DateTime.now().millisecondsSinceEpoch}';
        await HomeWidget.renderFlutterWidget(
          Image.file(File(firstItem.imagePath!), fit: BoxFit.cover),
          key: uniqueKey, 
          logicalSize: const Size(400, 400), 
        );
        // Swift側には拡張子付きのファイル名を渡す
        await HomeWidget.saveWidgetData<String>('filename', '$uniqueKey.png');
      } else {
        // 画像がない場合はクリアする
        await HomeWidget.saveWidgetData<String>('filename', null);
      }

      await HomeWidget.updateWidget(
        name: 'DaysKeeperWidget',
        iOSName: 'DaysKeeperWidget',
        androidName: 'CounterWidgetProvider',
      );
    } catch (e) {
      debugPrint('Error updating widget: $e');
    }
  }
}
