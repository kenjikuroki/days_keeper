import 'package:flutter/material.dart';
import '../models/counter_item.dart';
import '../screens/add_edit_screen.dart';

import 'template_tile.dart';

class TemplateItem {
  final String title;
  final IconData icon;
  final bool isCountUp;

  TemplateItem({
    required this.title,
    required this.icon,
    required this.isCountUp,
  });
}

class TemplateGrid extends StatelessWidget {
  const TemplateGrid({super.key});

  @override
  Widget build(BuildContext context) {
    // テンプレート定義
    final templates = [
      TemplateItem(
        title: '禁煙開始', 
        icon: Icons.smoke_free, 
        isCountUp: true,
      ),
      TemplateItem(
        title: '禁酒開始', 
        icon: Icons.local_bar_outlined, 
        isCountUp: true,
      ),
      TemplateItem(
        title: '筋トレ開始', 
        icon: Icons.fitness_center, 
        isCountUp: true,
      ),
      TemplateItem(
        title: '勉強開始', 
        icon: Icons.menu_book, 
        isCountUp: true,
      ),
      TemplateItem(
        title: '付き合ってから', 
        icon: Icons.favorite_border, 
        isCountUp: true,
      ),
      TemplateItem(
        title: '旅行の日', 
        icon: Icons.flight_takeoff, 
        isCountUp: false,
      ),
      TemplateItem(
        title: '受験の日', 
        icon: Icons.school_outlined, 
        isCountUp: false,
      ),
      TemplateItem(
        title: '出産予定日', 
        icon: Icons.child_friendly_outlined, 
        isCountUp: false,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text(
            '人気のテンプレートから始める',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white54, // opacity 0.54-0.55
              letterSpacing: 0.2, 
            ),
          ),
        ),
        Flexible(
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 2.7,
            ),
            itemCount: templates.length,
            itemBuilder: (context, index) {
              final template = templates[index];
              // 重要カテゴリ（禁煙・禁酒）は白100%、それ以外は白85%
              // 禁煙開始, 禁酒開始
              final isHighPriority = index <= 1; 

              return TemplateTile(
                title: template.title,
                icon: template.icon,
                iconColor: isHighPriority ? Colors.white : Colors.white.withOpacity(0.85),
                onTap: () {
                  // テンプレートから一時的なアイテムを作成して編集画面へ
                  final newItem = CounterItem(
                    title: template.title,
                    startDate: DateTime.now(),
                    isCountUp: template.isCountUp,
                  );
                  
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => AddEditScreen(item: newItem),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
