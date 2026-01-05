import 'package:flutter/material.dart';

class TemplateTile extends StatelessWidget {
  const TemplateTile({
    super.key,
    required this.title,
    required this.icon,
    this.iconColor = Colors.white, // デフォルトは白
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16), // 角丸 18->16 (シャープに)
        onTap: onTap,
        splashColor: const Color(0xFF6E5BFF).withOpacity(0.15),
        highlightColor: const Color(0xFF6E5BFF).withOpacity(0.05),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF141A28),
            borderRadius: BorderRadius.circular(16), // 18->16
            border: Border.all(
              color: Colors.white.withOpacity(0.04), // 0.05->0.04 (さらに薄く)
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18), // 0.25->0.18 (優しすぎない影)
                blurRadius: 10, // 14->10 (少し締める)
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF6E5BFF), 
                ),
                child: Icon(icon, color: iconColor, size: 16), // iconColor適用
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.92),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.white.withOpacity(0.24), // 0.25 -> 0.24 (微調整)
                size: 20, 
              ),
            ],
          ),
        ),
      ),
    );
  }
}
